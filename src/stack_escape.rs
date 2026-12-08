use crate::helpers;
use crate::pointer_analysis::{AbstrLoc, PointerAnalysis, Variable};
use either::Either;
use std::collections::{HashMap, HashSet, VecDeque};
use std::unreachable;

#[derive(Debug)]
pub struct CallGraph<'a> {
    ptr_analysis: &'a PointerAnalysis<'a>,
    pub graph: HashMap<&'a String, HashSet<&'a String>>,
}

impl<'a> CallGraph<'a> {
    pub fn new(ptr_analysis: &'a PointerAnalysis<'a>) -> CallGraph<'a> {
        Self {
            ptr_analysis,
            graph: HashMap::new(),
        }
    }

    pub fn build_graph(&mut self) {
        let graph = &mut self.graph;
        for (_, func, _, instr) in self.ptr_analysis.instructions {
            if let llvm_ir::Instruction::Call(call) = instr
                && let Either::Right(callee_operand) = &call.function
            {
                let mut potential_callees: Vec<Either<&String, &usize>> = vec![];
                if let llvm_ir::Operand::ConstantOperand(const_operand) = callee_operand
                    && let llvm_ir::Constant::GlobalReference { name, .. } = const_operand.as_ref()
                {
                    potential_callees.push(helpers::canonicalize_name(name))
                } else if let llvm_ir::Operand::LocalOperand { name, .. } = callee_operand {
                    let fptr_name = helpers::canonicalize_name(name);
                    let fptr_variable = Variable::LocalVariable(&func.name, fptr_name);
                    if let Some(pts_to_set) = self.ptr_analysis.graph.get(&fptr_variable) {
                        potential_callees.extend(
                            pts_to_set
                                .iter()
                                .filter_map(|abstr_loc| {
                                    if let AbstrLoc::Global(glob_id) = abstr_loc
                                        && self
                                            .ptr_analysis
                                            .function_memory_objects
                                            .contains(abstr_loc)
                                    {
                                        Some(glob_id)
                                    } else {
                                        None
                                    }
                                })
                                .cloned(),
                        );
                    }
                }

                graph
                    .entry(&func.name)
                    .or_default()
                    .extend(potential_callees.iter().filter_map(|callee| {
                        if let Either::Left(name) = callee {
                            Some(name)
                        } else {
                            assert!(false);
                            None
                        }
                    }))
            }
        }
    }

    pub fn dump_graph(&self) {
        for (caller, callee_set) in &self.graph {
            if callee_set.is_empty() {
                println!("{caller}: NONE FOUND")
            } else {
                println!("{caller}:");
                for callee in callee_set.iter() {
                    println!("    - {callee}")
                }
            }
        }
    }

    fn is_call_graph_descendent(&self, ancestor: &'a String, descendent: &'a String) -> bool {
        let mut visited = HashSet::new();
        let Some(mut work_queue) = self
            .graph
            .get(ancestor)
            .map(|callee_set| callee_set.iter().collect::<VecDeque<_>>())
        else {
            return false;
        };

        loop {
            match work_queue.pop_front() {
                None => break,
                Some(work) => {
                    if !visited.insert(work) {
                        continue;
                    }

                    if *work == descendent {
                        return true;
                    }

                    if let Some(work_callee_set) = self.graph.get(work) {
                        work_queue.extend(work_callee_set)
                    }
                }
            }
        }

        false
    }

    pub fn flag_stack_escapes(&self) {
        let mut escape_found = false;
        for (_, top_level_function, _, instruction) in self.ptr_analysis.instructions {
            if !matches!(
                instruction,
                llvm_ir::Instruction::Load(..) | llvm_ir::Instruction::Store(..)
            ) {
                continue;
            }

            let addr_operand_points_to_set = match instruction {
                llvm_ir::Instruction::Load(load) => {
                    if let Some(operand_var) =
                        helpers::variable_from_operand(&load.address, top_level_function)
                        && let Some(operand_var_pts_to_set) = self
                            .ptr_analysis
                            .graph
                            .get(&operand_var)
                            .map(|s| s.iter().cloned().collect::<Vec<_>>())
                    {
                        operand_var_pts_to_set
                    } else {
                        Vec::new()
                    }
                }
                llvm_ir::Instruction::Store(store) => {
                    if let Some(operand_var) =
                        helpers::variable_from_operand(&store.address, top_level_function)
                        && let Some(operand_var_pts_to_set) = self
                            .ptr_analysis
                            .graph
                            .get(&operand_var)
                            .map(|s| s.iter().cloned().collect::<Vec<_>>())
                    {
                        operand_var_pts_to_set
                    } else {
                        Vec::new()
                    }
                }
                _ => unreachable!(),
            };

            for abstract_location in addr_operand_points_to_set {
                if let AbstrLoc::StackAllocPoint(stack_parent, _) = abstract_location
                    && self.is_call_graph_descendent(&top_level_function.name, stack_parent)
                    && top_level_function.name != **stack_parent
                {
                    escape_found |= true;
                    println!(
                        "Warning! Function \"{}\" may dereference a pointer to an escaped stack object from \"{}\"",
                        &top_level_function.name, stack_parent
                    );
                }
            }
        }
        if !escape_found {
            println!("No stack ecape found!");
        }
    }
}
