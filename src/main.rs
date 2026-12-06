mod export;
mod helpers;
mod memory_leak;
mod pointer_analysis;
mod stack_escape;
use crate::stack_escape::CallGraph;
use crate::{memory_leak::MemoryLeak, pointer_analysis::*};
use anyhow as ah;
use either::Either;
use itertools::Itertools;
use std::{collections::HashMap, unreachable};

fn main() -> ah::Result<()> {
    // get file & parse llvm module object from .ll or .bc file
    let args = std::env::args().collect_vec();
    let inputs_ok = (args.len() >= 3)
        && (args[1].ends_with(".bc") || args[1].ends_with(".ll"))
        && ((args.len() == 3
            && (args[2] == "dump" || args[2] == "stack_escape" || args[2] == "mem_leak"))
            || (args.len() == 4 && args[2] == "json"));
    if !inputs_ok {
        return Err(ah::anyhow!(
            "usage: cargo run -- <.ll|.bc filename> <dump|stack_escape|mem_leak>\n       cargo run -- <.ll|.bc filename> json <output file>"
        ));
    }

    let module = if args[1].ends_with(".bc") {
        llvm_ir::Module::from_bc_path(&args[1])
    } else if args[1].ends_with(".ll") {
        llvm_ir::Module::from_ir_path(&args[1])
    } else {
        unreachable!("inputs should've been sanitized")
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

    if args[2] == "dump" {
        println!("{points_to_graph:#?}");
    } else if args[2] == "stack_escape" {
        let mut call_graph = CallGraph::new(&points_to_graph);
        call_graph.build_graph();
        call_graph.flag_stack_escapes();
    } else if args[2] == "mem_leak" {
        MemoryLeak::new(&points_to_graph).flag_mem_leaks();
    } else if args[2] == "json" {
        std::fs::write(
            &args[3],
            serde_json::to_string_pretty(&points_to_graph.to_json())?,
        )?;
    }

    Ok(())
}
