use std::collections::HashSet;

use crate::{
    helpers,
    pointer_analysis::{AbstrLoc, PointerAnalysis},
};

pub struct MemoryLeak<'bleh> {
    ptr_analysis: &'bleh PointerAnalysis<'bleh>,
}

impl<'bleh> MemoryLeak<'bleh> {
    pub fn new(ptr_analysis: &'bleh PointerAnalysis<'bleh>) -> MemoryLeak<'bleh> {
        MemoryLeak { ptr_analysis }
    }

    pub fn flag_mem_leaks(&self) {
        let all_maybe_freed_objects = self
            .ptr_analysis
            .instructions
            .iter()
            .filter_map(|(_, func, _, instr)| {
                let llvm_ir::Instruction::Call(call) = instr else {
                    return None;
                };
                helpers::is_free(call).then(|| (func, &call.arguments[0].0))
            })
            .flat_map(|(func, freed_pointer)| {
                if let Some(variable) = helpers::variable_from_operand(freed_pointer, func)
                    && let Some(variable_pts_to_set) = self
                        .ptr_analysis
                        .graph
                        .get(&variable)
                        .map(|s| s.iter().cloned().collect::<Vec<_>>())
                {
                    variable_pts_to_set
                } else {
                    vec![]
                }
            })
            .collect::<HashSet<_>>();

        let mut leaked_objects = vec![];
        for (_, region) in self.ptr_analysis.dynamic_memory_objects.iter() {
            if matches!(region, AbstrLoc::MallocPoint(..))
                && !all_maybe_freed_objects.contains(&region)
            {
                leaked_objects.push(region)
            }
        }

        let warnings = leaked_objects
            .into_iter()
            .map(|obj| format!("    - {obj:?}"))
            .collect::<Vec<_>>();

        if !warnings.is_empty() {
            println!(
                "WARNING! There exists no path where the following heap allocations are freed:"
            );
            for warning in warnings {
                println!("{warning}");
            }
        } else {
            println!("No memory leaks detected!");
        }

      
    }
}
