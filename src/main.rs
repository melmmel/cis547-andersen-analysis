mod helpers;
use anyhow as ah;
use core::fmt;
use either::Either;
use itertools::Itertools;
use std::collections::{HashMap, HashSet};

/// This type is used as a key into the points-to set map.
#[derive(Hash, PartialEq, Eq, Debug)]
pub enum Variable<'a> {
    /// Global pointer variables can be identified by their name alone (if its an object) or by a String (if it's a function)
    GlobalVariable(Either<&'a String, &'a usize>),

    /// We need to localize function-local variables into their functions.
    /// The String represents a function name, and Name is the name of the variable
    LocalVariable(&'a String, Either<&'a String, &'a usize>),

    /// When we load / store pointers from / into pointers-to-pointers, we
    /// need to track the points-to sets of abstract locations themselves.
    /// Hence, we add abstract locations as keys into the map.
    AbstractLocation(&'a AbstrLoc<'a>),
}

/// This type is used to represent the entries in each
/// points-to set (where each set is the value in the points-to map).
/// So, a pointer variable or dereferenced pointer-to-pointer variable
/// might point to a function, a global, a heap allocation region, or a
/// stack allocation region.
#[derive(PartialEq, Eq, Hash, Debug, Clone)]
pub enum AbstrLoc<'a> {
    /// Represents global object variable name
    Global(Either<&'a String, &'a usize>),

    /// String represents function name, and Either represents destination of malloc(..) call
    /// We use function-variable combinations as a unique identifier for this allocation point.
    MallocPoint(&'a String, Either<&'a String, &'a usize>),

    /// String represents function name, and "name" represents destination of alloca(..) instr.
    /// We use function-variable combinations as a unique identifier for this allocation point.
    StackAllocPoint(&'a String, Either<&'a String, &'a usize>),
}

impl<'a> AbstrLoc<'a> {
    /// Generate an AbstrLoc object representing a stack allocation. Must provide
    /// the parent function (in which the stack alloc occurs), along with the alloca
    /// object itself.
    fn from_alloca(
        func: &'a llvm_ir::Function,
        alloca: &'a llvm_ir::instruction::Alloca,
    ) -> AbstrLoc<'a> {
        AbstrLoc::StackAllocPoint(&func.name, helpers::canonicalize_name(&alloca.dest))
    }

    /// Generate an AbstrLoc object representing a malloc site. Must provide
    /// the parent function (in which the heap alloc occurs), along with the malloc
    /// call object itself.
    fn from_malloc(
        func: &'a llvm_ir::Function,
        malloc_call: &'a llvm_ir::instruction::Call,
    ) -> ah::Result<AbstrLoc<'a>> {
        let malloc_dest =
            helpers::canonicalize_name(malloc_call.dest.as_ref().ok_or_else(|| {
                ah::anyhow!("Couldn't find a destination variable for this `malloc` call!")
            })?);
        Ok(AbstrLoc::MallocPoint(&func.name, malloc_dest))
    }
}

pub struct Privileges<'a> {
    can_call: HashSet<&'a String>,
    can_return: HashSet<&'a String>,
    can_read: HashSet<&'a AbstrLoc<'a>>,
    can_write: HashSet<&'a AbstrLoc<'a>>,
}

impl<'a> Privileges<'a> {
    pub fn new() -> Privileges<'a> {
        Privileges {
            can_call: HashSet::new(),
            can_return: HashSet::new(),
            can_read: HashSet::new(),
            can_write: HashSet::new(),
        }
    }
}

pub struct PointerAnalysis<'a> {
    pub module: &'a llvm_ir::Module,
    pub instructions: &'a Vec<(
        usize,
        &'a llvm_ir::Function,
        &'a llvm_ir::BasicBlock,
        &'a llvm_ir::Instruction,
    )>,
    pub graph: HashMap<Variable<'a>, HashSet<&'a AbstrLoc<'a>>>,
    pub dynamic_memory_objects: &'a HashMap<usize, AbstrLoc<'a>>,
    pub function_memory_objects: &'a Vec<AbstrLoc<'a>>,
    pub function_decl_memory_objects: &'a Vec<AbstrLoc<'a>>,
    pub global_memory_objects: &'a Vec<AbstrLoc<'a>>,
    pub functions: HashSet<&'a AbstrLoc<'a>>,
}

impl<'a> fmt::Debug for PointerAnalysis<'a> {
    fn fmt(&self, f: &mut std::fmt::Formatter<'_>) -> std::fmt::Result {
        f.debug_struct("PointerAnalysis")
            .field("graph", &self.graph)
            .finish()
    }
}

impl<'a> PointerAnalysis<'a> {
    /// This function instantiates an object representing the pointer analysis results.
    /// It does not yet contain any points-to information; for that, you must call `build_graph`.
    /// In order to avoid excessive cloning during the building of the points-to graph, we
    /// instantiate all of the objects representing abstract locations up front. Then,
    /// the points-to sets can just reference these objects instead of copying them.
    pub fn new(
        module: &'a llvm_ir::Module,
        instructions: &'a Vec<(
            usize,
            &'a llvm_ir::Function,
            &'a llvm_ir::BasicBlock,
            &'a llvm_ir::Instruction,
        )>,
        dynamic_memory_objects: &'a HashMap<usize, AbstrLoc<'a>>,
        function_memory_objects: &'a Vec<AbstrLoc<'a>>,
        function_decl_memory_objects: &'a Vec<AbstrLoc<'a>>,
        global_memory_objects: &'a Vec<AbstrLoc<'a>>,
    ) -> PointerAnalysis<'a> {
        Self {
            module,
            instructions,
            graph: HashMap::new(),
            dynamic_memory_objects,
            function_memory_objects,
            function_decl_memory_objects,
            global_memory_objects,
            functions: function_decl_memory_objects
                .iter()
                .chain(function_memory_objects)
                .collect(),
        }
    }

    /// Given the name of a local pointer variable, this function will return a mutable reference
    /// to the points-to set of that variable. If the variable is unmapped in the map, then
    /// we insert the map.
    pub fn query_local_mut(
        &mut self,
        func: &'a llvm_ir::Function,
        name: &'a llvm_ir::Name,
    ) -> &mut HashSet<&'a AbstrLoc<'a>> {
        let name_var = Variable::LocalVariable(&func.name, helpers::canonicalize_name(name));
        self.graph.entry(name_var).or_default()
    }

    /// This function initializes the points-to map with initial information about globals.
    /// Specifically, we map global variable names to global memory locations. Then, for each
    /// of these memory locations, we also add points-to information when the memory itself
    /// contains references to other memory locations. This is field insensitive! (for now)
    fn initialize_map_with_globals(&mut self) -> ah::Result<()> {
        let map = &mut self.graph;
        for (i, func) in self.module.functions.iter().enumerate() {
            let pts_to_set = map
                .entry(Variable::GlobalVariable(Either::Left(&func.name)))
                .or_default();

            let abstr_loc = &self.function_memory_objects[i];
            pts_to_set.insert(abstr_loc);
        }

        for (i, func_decl) in self.module.func_declarations.iter().enumerate() {
            let pts_to_set = map
                .entry(Variable::GlobalVariable(Either::Left(&func_decl.name)))
                .or_default();
            let abstr_loc = &self.function_decl_memory_objects[i];
            pts_to_set.insert(abstr_loc);
        }

        for (i, glob) in self.module.global_vars.iter().enumerate() {
            let pts_to_set = map
                .entry(Variable::GlobalVariable(helpers::canonicalize_name(
                    &glob.name,
                )))
                .or_default();
            let abstr_loc = &self.global_memory_objects[i];
            pts_to_set.insert(abstr_loc);

            // now, for the global memory region G, we go through its initial values
            // and find references to other globals (functions, function decls, global objects).
            // if we find them, we add a points-to edge from G to that object
            if let Some(initial_memory) = &glob.initializer {
                // get the map for G
                let mem_location_pts_to_set = map
                    .entry(Variable::AbstractLocation(abstr_loc))
                    .or_default();

                // find references to other global objects in this memory region
                let references_in_mem_location = helpers::gather_all_global_refs(initial_memory)?;

                let abstr_locations_of_references = references_in_mem_location
                    .into_iter()
                    .map(|name| {
                        let canonicalized_name = helpers::canonicalize_name(name);
                        let abstr_loc = self
                            .global_memory_objects
                            .iter()
                            .chain(self.function_decl_memory_objects)
                            .chain(self.function_memory_objects)
                            .find(|abstr_loc| {
                                if let AbstrLoc::Global(abstr_loc_name) = abstr_loc {
                                    &canonicalized_name == abstr_loc_name
                                } else {
                                    false
                                }
                            })
                            .ok_or_else(|| {
                                ah::anyhow!(
                                    "Couldn't find the abstract location for the global name"
                                )
                            })?;

                        Ok(abstr_loc)
                    })
                    .collect::<ah::Result<Vec<_>>>()?;

                mem_location_pts_to_set.extend(abstr_locations_of_references);
            }
        }
        Ok(())
    }

    pub fn build_graph(&mut self) -> ah::Result<()> {
        self.initialize_map_with_globals()?;
        loop {
            let mut changed = false;
            for (idx, f, bb, instr) in self.instructions {
                // on the first instruction in this basic block, deal with returns of pointers
                if let llvm_ir::Terminator::Ret(ret) = &bb.term
                    && matches!(f.return_type.as_ref(), llvm_ir::Type::PointerType { .. })
                {
                    let return_operand = ret.return_operand.as_ref().unwrap();
                    let calls_to_this_callee = self
                        .instructions
                        .iter()
                        .filter_map(|(_, maybe_caller, _, maybe_call)| {
                            let llvm_ir::Instruction::Call(call) = maybe_call else {
                                return None;
                            };

                            let Either::Right(function) = &call.function else {
                                return None;
                            };

                            // gather all functions that may be called at this point
                            let functions_maybe_called = match function {
                                llvm_ir::Operand::ConstantOperand(const_operand) => {
                                    if let llvm_ir::Constant::GlobalReference { name, .. } =
                                        const_operand.as_ref()
                                    {
                                        let direct_callee = helpers::canonicalize_name(name);
                                        Ok(vec![direct_callee])
                                    } else {
                                        Err(ah::anyhow!("Uncaught case for a direct call"))
                                    }
                                }
                                llvm_ir::Operand::LocalOperand { name, .. } => {
                                    let fptr_name = helpers::canonicalize_name(name);
                                    let fptr_variable =
                                        Variable::LocalVariable(&maybe_caller.name, fptr_name);
                                    if let Some(pts_to_set) = self.graph.get(&fptr_variable) {
                                        let functions = pts_to_set
                                            .iter()
                                            .filter_map(|abstr_loc| {
                                                if let AbstrLoc::Global(glob_id) = abstr_loc
                                                    && self
                                                        .function_memory_objects
                                                        .contains(abstr_loc)
                                                {
                                                    Some(glob_id)
                                                } else {
                                                    None
                                                }
                                            })
                                            .cloned()
                                            .collect_vec();

                                        Ok(functions)
                                    } else {
                                        Ok(vec![])
                                    }
                                }
                                llvm_ir::Operand::MetadataOperand => {
                                    Err(ah::anyhow!("Call instruction invoked a MetadataOperand?"))
                                }
                            }
                            .unwrap();

                            // this call instruction may call the function we're returning from
                            let return_edge_exists =
                                functions_maybe_called.iter().any(|function_maybe_called| {
                                    if let Either::Left(function_maybe_called_name) =
                                        function_maybe_called
                                    {
                                        *function_maybe_called_name == &f.name
                                    } else {
                                        false
                                    }
                                });

                            if return_edge_exists {
                                Some((call, maybe_caller))
                            } else {
                                None
                            }
                        })
                        .collect_vec();

                    for (call_instr, caller) in calls_to_this_callee {
                        if let Some(operand_var) = helpers::variable_from_operand(return_operand, f)
                            && let Some(operand_var_pts_to_set) = self
                                .graph
                                .get(&operand_var)
                                .map(|s| s.iter().cloned().collect_vec())
                        {
                            let Some(dest) = &call_instr.dest else {
                                continue;
                            };
                            let dest_pts_to_set = self.query_local_mut(caller, dest);
                            let orig_len = dest_pts_to_set.len();
                            dest_pts_to_set.extend(operand_var_pts_to_set);
                            let new_len = dest_pts_to_set.len();
                            changed |= new_len > orig_len
                        }
                    }
                }

                // now process this instruction's potential constraints
                match instr {
                    llvm_ir::Instruction::Alloca(alloca) => {
                        let ptr_var = Variable::LocalVariable(
                            &f.name,
                            helpers::canonicalize_name(&alloca.dest),
                        );
                        let var_pts_to_set = self.graph.entry(ptr_var).or_default();

                        let Some(alloca_abstr_loc) = self.dynamic_memory_objects.get(idx) else {
                            return Err(ah::anyhow!(
                                "Couldn't find the abstract memory location for alloca instruction {instr:?}!"
                            ));
                        };
                        changed |= var_pts_to_set.insert(alloca_abstr_loc);
                    }
                    llvm_ir::Instruction::GetElementPtr(gep) => {
                        // get the stuff pointed to by the operand and put it into the
                        // set of stuff ponted to by the destination. this is conservative;
                        // revisit for field-senstivie analysis later
                        if let Some(operand_var) = helpers::variable_from_operand(&gep.address, f)
                            && let Some(operand_var_pts_to_set) = self
                                .graph
                                .get(&operand_var)
                                .map(|s| s.iter().cloned().collect_vec())
                        {
                            // condition for whether the dest set changed is length difference
                            let dest_pts_to_set = self.query_local_mut(f, &gep.dest);
                            let orig_len = dest_pts_to_set.len();
                            dest_pts_to_set.extend(operand_var_pts_to_set);
                            let new_len = dest_pts_to_set.len();
                            changed |= new_len > orig_len
                        }
                    }
                    llvm_ir::Instruction::BitCast(bitc) => {
                        // Do the same thing with BitCast as we did above with GEP
                        if let Some(operand_var) = helpers::variable_from_operand(&bitc.operand, f)
                            && let Some(operand_var_pts_to_set) = self
                                .graph
                                .get(&operand_var)
                                .map(|s| s.iter().cloned().collect_vec())
                        {
                            // condition for whether the dest set changed is length difference
                            let dest_pts_to_set = self.query_local_mut(f, &bitc.dest);
                            let orig_len = dest_pts_to_set.len();
                            dest_pts_to_set.extend(operand_var_pts_to_set);
                            let new_len = dest_pts_to_set.len();
                            changed |= new_len > orig_len
                        }
                    }
                    llvm_ir::Instruction::Phi(phi) => {
                        for (operand, _) in &phi.incoming_values {
                            if let Some(operand_var) = helpers::variable_from_operand(operand, f)
                                && let Some(operand_var_pts_to_set) = self
                                    .graph
                                    .get(&operand_var)
                                    .map(|s| s.iter().cloned().collect_vec())
                            {
                                let dest_pts_to_set = self.query_local_mut(f, &phi.dest);
                                let orig_len = dest_pts_to_set.len();
                                dest_pts_to_set.extend(operand_var_pts_to_set);
                                let new_len = dest_pts_to_set.len();
                                changed |= new_len > orig_len;
                            }
                        }
                    }
                    llvm_ir::Instruction::Select(select) => {
                        // if let llvm_ir::PointerType {..} = select.true_value.t

                        let operands = [&select.true_value, &select.false_value];
                        for operand in operands {
                            if let Some(operand_var) = helpers::variable_from_operand(operand, f)
                                && let Some(operand_var_pts_to_set) = self
                                    .graph
                                    .get(&operand_var)
                                    .map(|s| s.iter().cloned().collect_vec())
                            {
                                let dest_pts_to_set = self.query_local_mut(f, &select.dest);
                                let orig_len = dest_pts_to_set.len();
                                dest_pts_to_set.extend(operand_var_pts_to_set);
                                let new_len = dest_pts_to_set.len();
                                changed |= new_len > orig_len;
                            }
                        }
                    }
                    llvm_ir::Instruction::Load(load) => {
                        // obviously the operand we're loading from is a pointer, so we expect
                        // it to have a points-to set (or maybe it's currently unmapped but will
                        // eventually get a set). however, we only want the destination's set
                        // to get updated if the destination is a pointer itself. we don't want
                        // to pollute the map with a points-to entry for an integer, for example.

                        if let llvm_ir::Type::PointerType { .. } = load.loaded_ty.as_ref()
                            && let Some(operand_var) =
                                helpers::variable_from_operand(&load.address, f)
                            && let Some(operand_var_pts_to_set) =
                                self.graph.get(&operand_var).map(|s| s.iter().collect_vec())
                        {
                            // load constraint says that every location pointed to by
                            // every element of the operand's points-to set should be
                            // flowed into the destination pointer
                            let points_to_of_deref_of_operand = operand_var_pts_to_set
                                .iter()
                                .filter_map(|abstr_loc| {
                                    self.graph
                                        .get(&Variable::AbstractLocation(abstr_loc))
                                        .map(|abstr_loc_pts_to_set| abstr_loc_pts_to_set.iter())
                                })
                                .flatten()
                                .cloned()
                                .collect_vec();

                            let dest_pts_to_set = self.query_local_mut(f, &load.dest);
                            let orig_len = dest_pts_to_set.len();
                            dest_pts_to_set.extend(points_to_of_deref_of_operand);
                            let new_len = dest_pts_to_set.len();
                            changed |= new_len > orig_len;
                        }
                    }
                    llvm_ir::Instruction::Store(store) => {
                        // it's not easy to get the type of the value being stored, so our condition
                        // for flowing the points-to set of the value operand into the dereference of the
                        // address operand is if the value operand is mapped at all. as we mentioned above,
                        // it should never be the case that a non-pointer variable (e.g. int) has a points-to set,
                        // so this method should work
                        if let Some(value_operand) = helpers::variable_from_operand(&store.value, f)
                            && let Some(value_operand_pts_to_set) = self
                                .graph
                                .get(&value_operand)
                                .map(|s| s.iter().cloned().collect_vec())
                            && let Some(address_variable) =
                                helpers::variable_from_operand(&store.address, f)
                        {
                            let address_variable_pts_to_set =
                                self.graph.entry(address_variable).or_default().clone();

                            for mem_location in address_variable_pts_to_set {
                                let og_set = self
                                    .graph
                                    .entry(Variable::AbstractLocation(mem_location))
                                    .or_default();
                                let og_len = og_set.len();
                                og_set.extend(value_operand_pts_to_set.clone());
                                let new_len = og_set.len();

                                changed |= new_len > og_len;
                            }
                        }
                    }
                    llvm_ir::Instruction::Call(call) => {
                        // if this is a malloc call, we don't need to flow any information to arguments;
                        // we just register a new abstract object and move on
                        if helpers::is_malloc(call) {
                            let Some(call_dest) = &call.dest else {
                                continue;
                            };

                            let ptr_var = Variable::LocalVariable(
                                &f.name,
                                helpers::canonicalize_name(call_dest),
                            );
                            let var_pts_to_set = self.graph.entry(ptr_var).or_default();

                            let Some(alloca_abstr_loc) = self.dynamic_memory_objects.get(idx)
                            else {
                                return Err(ah::anyhow!(
                                    "Couldn't find the abstract memory location for malloc call {instr:?}!"
                                ));
                            };
                            changed |= var_pts_to_set.insert(alloca_abstr_loc);
                            continue;
                        }

                        if let Either::Right(function) = &call.function {
                            // gather all the functions that may be called at this call site;
                            // we take into account the fact that calls can be indirect
                            let functions_maybe_called = match function {
                                llvm_ir::Operand::ConstantOperand(const_operand) => {
                                    if let llvm_ir::Constant::GlobalReference { name, .. } =
                                        const_operand.as_ref()
                                    {
                                        let direct_callee = helpers::canonicalize_name(name);
                                        Ok(vec![direct_callee])
                                    } else {
                                        Err(ah::anyhow!("Uncaught case for a direct call"))
                                    }
                                }
                                llvm_ir::Operand::LocalOperand { name, .. } => {
                                    let fptr_name = helpers::canonicalize_name(name);
                                    let fptr_variable = Variable::LocalVariable(&f.name, fptr_name);
                                    if let Some(pts_to_set) = self.graph.get(&fptr_variable) {
                                        let functions = pts_to_set
                                            .iter()
                                            .filter_map(|abstr_loc| {
                                                if let AbstrLoc::Global(glob_id) = abstr_loc
                                                    && self
                                                        .function_memory_objects
                                                        .contains(abstr_loc)
                                                {
                                                    Some(glob_id)
                                                } else {
                                                    None
                                                }
                                            })
                                            .cloned()
                                            .collect_vec();

                                        Ok(functions)
                                    } else {
                                        Ok(vec![])
                                    }
                                }
                                llvm_ir::Operand::MetadataOperand => {
                                    Err(ah::anyhow!("Call instruction invoked a MetadataOperand?"))
                                }
                            }?;

                            // for each such maybe-callee, we propagate the point-to set of each argument
                            // to its corresponding parameter in the called function. we ignore parameters
                            // with non-pointer types
                            let call_args = &call.arguments;
                            for callee in functions_maybe_called {
                                if let Either::Left(callee_name) = callee
                                    && let Some(callee_function_obj) = self
                                        .module
                                        .functions
                                        .iter()
                                        .find(|f| &f.name == callee_name)
                                {
                                    for (param, (arg, _)) in
                                        callee_function_obj.parameters.iter().zip(call_args)
                                    {
                                        let llvm_ir::Type::PointerType { .. } = param.ty.as_ref()
                                        else {
                                            continue;
                                        };

                                        if let Some(operand_var) =
                                            helpers::variable_from_operand(arg, f)
                                            && let Some(arg_pts_to_set) = self
                                                .graph
                                                .get(&operand_var)
                                                .map(|s| s.iter().cloned().collect_vec())
                                        {
                                            // condition for whether the dest set changed is length difference
                                            let param_pts_to_set = self
                                                .query_local_mut(callee_function_obj, &param.name);
                                            let orig_len = param_pts_to_set.len();
                                            param_pts_to_set.extend(arg_pts_to_set);
                                            let new_len = param_pts_to_set.len();
                                            changed |= new_len > orig_len
                                        };
                                    }
                                }
                            }
                        }
                    }
                    _ => (),
                }
            }

            if !changed {
                break;
            }
        }

        Ok(())
    }

    pub fn build_protect_privileges(&self) -> ah::Result<HashMap<&'a String, Privileges<'a>>> {
        let ptr_graph = &self.graph;
        let mut privs = HashMap::new();
        for (_, f, _, instr) in self.instructions {
            match instr {
                llvm_ir::Instruction::Call(call) => {
                    if let Either::Right(callee) = &call.function {
                        // gather all the functions that may be called at this call site;
                        // we take into account the fact that calls can be indirect
                        let functions_maybe_called = match callee {
                            llvm_ir::Operand::ConstantOperand(const_operand) => {
                                if let llvm_ir::Constant::GlobalReference { name, .. } =
                                    const_operand.as_ref()
                                {
                                    let direct_callee = helpers::canonicalize_name(name);
                                    Ok(vec![direct_callee])
                                } else {
                                    Err(ah::anyhow!("Uncaught case for a direct call"))
                                }
                            }
                            llvm_ir::Operand::LocalOperand { name, .. } => {
                                let fptr_name = helpers::canonicalize_name(name);
                                let fptr_variable = Variable::LocalVariable(&f.name, fptr_name);
                                if let Some(pts_to_set) = self.graph.get(&fptr_variable) {
                                    let functions = pts_to_set
                                        .iter()
                                        .filter_map(|abstr_loc| {
                                            if let AbstrLoc::Global(glob_id) = abstr_loc
                                                && self.function_memory_objects.contains(abstr_loc)
                                            {
                                                Some(glob_id)
                                            } else {
                                                None
                                            }
                                        })
                                        .cloned()
                                        .collect_vec();

                                    Ok(functions)
                                } else {
                                    Ok(vec![])
                                }
                            }
                            llvm_ir::Operand::MetadataOperand => {
                                Err(ah::anyhow!("Call instruction invoked a MetadataOperand?"))
                            }
                        }?;

                        for callee in functions_maybe_called {
                            if let Either::Left(callee_name) = callee {
                                privs
                                    .entry(&f.name)
                                    .or_insert(Privileges::new())
                                    .can_call
                                    .insert(callee_name);
                            }
                        }
                    }
                }
                llvm_ir::Instruction::Load(ld) => {
                    if let Some(operand_var) = helpers::variable_from_operand(&ld.address, f)
                        && let Some(operand_var_pts_to_set) = self
                            .graph
                            .get(&operand_var)
                            .map(|s| s.iter().cloned().collect_vec())
                    {
                        privs
                            .entry(&f.name)
                            .or_insert(Privileges::new())
                            .can_read
                            .extend(operand_var_pts_to_set);
                    }
                }
                llvm_ir::Instruction::Store(st) => {
                    if let Some(operand_var) = helpers::variable_from_operand(&st.address, f)
                        && let Some(operand_var_pts_to_set) = self
                            .graph
                            .get(&operand_var)
                            .map(|s| s.iter().cloned().collect_vec())
                    {
                        privs
                            .entry(&f.name)
                            .or_insert(Privileges::new())
                            .can_read
                            .extend(operand_var_pts_to_set);
                    }
                }
                _ => (),
            }
        }

        Ok(privs)
    }
}

fn main() -> ah::Result<()> {
    // get file & parse llvm module object from .ll or .bc file
    let args = std::env::args().collect_vec();
    if args.len() != 2 {
        return Err(ah::anyhow!("usage: cargo run -- <.ll|.bc filename>"));
    }

    let module = if args[1].ends_with(".bc") {
        llvm_ir::Module::from_bc_path(&args[1])
    } else if args[1].ends_with(".ll") {
        llvm_ir::Module::from_ir_path(&args[1])
    } else {
        return Err(ah::anyhow!("usage: cargo run -- <.ll|.bc filename>"));
    }
    .map_err(|e| ah::anyhow!("{e}"))?;

    // since we're not mutating the file, we can just gather all the memory locations
    // (globals, functions, function declarations, stack & heap objects) up front
    // so we can pass references around in the points-to sets instead of allocations
    let instructions = helpers::iter_instrs(&module);
    let dynamic_memory_objects = instructions
        .iter()
        .filter_map(|(idx, func, _, instr)| match instr {
            llvm_ir::Instruction::Alloca(alloca) => {
                Some(Ok((*idx, AbstrLoc::from_alloca(func, &alloca))))
            }
            llvm_ir::Instruction::Call(call) => {
                helpers::is_malloc(call).then(|| Ok((*idx, AbstrLoc::from_malloc(func, call)?)))
            }
            _ => None,
        })
        .collect::<ah::Result<HashMap<_, _>>>()?;

    let function_memory_objects = module
        .functions
        .iter()
        .map(|func| AbstrLoc::Global(Either::Left(&func.name)))
        .collect_vec();

    let function_decl_memory_objects = module
        .func_declarations
        .iter()
        .map(|func_decl| AbstrLoc::Global(Either::Left(&func_decl.name)))
        .collect_vec();

    let global_memory_objects = module
        .global_vars
        .iter()
        .map(|glob| AbstrLoc::Global(helpers::canonicalize_name(&glob.name)))
        .collect_vec();

    let mut points_to_graph = PointerAnalysis::new(
        &module,
        &instructions,
        &dynamic_memory_objects,
        &function_memory_objects,
        &function_decl_memory_objects,
        &global_memory_objects,
    );
    points_to_graph.build_graph()?;
    println!("{points_to_graph:#?}");

    if false {
        let privs = points_to_graph.build_protect_privileges()?;
        for (f, privs) in privs {
            println!("{f}");
            println!("    can_call:");
            privs
                .can_call
                .iter()
                .for_each(|callee| println!("        - {callee}"));

            println!("    can_read:");
            privs
                .can_read
                .iter()
                .for_each(|obj| println!("        - {obj:?}"));
            println!("    can_write:");
            privs
                .can_read
                .iter()
                .for_each(|obj| println!("        - {obj:?}"));
        }
    }

    Ok(())
}
