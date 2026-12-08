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
            && (args[2] == "raw_dump"
                || args[2] == "stack_escape"
                || args[2] == "mem_leak"
                || args[2] == "call_graph"
                || args[2] == "ablation"))
            || (args.len() == 4 && args[2] == "json"));
    if !inputs_ok {
        return Err(ah::anyhow!(
            "usage: cargo run -- <.ll|.bc filename> <raw_dump|stack_escape|mem_leak|call_graph|ablation>\n       cargo run -- <.ll|.bc filename> json <output file>"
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

    points_to_graph.build_graph(false, false)?;
    if args[2] == "raw_dump" {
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
    } else if args[2] == "call_graph" {
        let mut graph = CallGraph::new(&points_to_graph);
        graph.build_graph();
        graph.dump_graph();
    } else if args[2] == "ablation" {
        let mut points_to_graph_no_return_constraint = PointerAnalysis::new(
            &module,
            &instructions,
            &dynamic_memory_objects,
            &function_memory_objects,
            &function_decl_memory_objects,
            &global_memory_objects,
        );
        points_to_graph_no_return_constraint.build_graph(true, false)?;

        let mut points_to_graph_no_call_constraint = PointerAnalysis::new(
            &module,
            &instructions,
            &dynamic_memory_objects,
            &function_memory_objects,
            &function_decl_memory_objects,
            &global_memory_objects,
        );
        points_to_graph_no_call_constraint.build_graph(false, true)?;

        let mut points_to_graph_neither_constraint = PointerAnalysis::new(
            &module,
            &instructions,
            &dynamic_memory_objects,
            &function_memory_objects,
            &function_decl_memory_objects,
            &global_memory_objects,
        );
        points_to_graph_neither_constraint.build_graph(true, true)?;

        let mut study = HashMap::new();
        for (var, pts_to_set) in &points_to_graph.graph {
            let sound_size = pts_to_set.len();
            let unsound_size_no_ret = points_to_graph_no_return_constraint
                .graph
                .get(var)
                .map(|s| s.len())
                .unwrap_or(0);

            let unsound_size_no_call = points_to_graph_no_call_constraint
                .graph
                .get(var)
                .map(|s| s.len())
                .unwrap_or(0);

            let unsound_size_neither = points_to_graph_neither_constraint
                .graph
                .get(var)
                .map(|s| s.len())
                .unwrap_or(0);

            study.entry(var).or_insert((
                sound_size as f64,
                unsound_size_no_ret as f64,
                unsound_size_no_call as f64,
                unsound_size_neither as f64,
            ));
        }

        let mut num_elts = 0;
        let mut avg_difference = (0_f64, 0_f64, 0_f64);
        for (og, no_ret, no_call, neither) in study.values() {
            assert!(og >= no_ret && og >= no_call && og >= neither);
            if *og > 0_f64 {
                avg_difference.0 += (og - no_ret) / og;
                avg_difference.1 += (og - no_call) / og;
                avg_difference.2 += (og - neither) / og;
                num_elts += 1;
            }
        }

        println!(
            "Removing Ret constraints, avg decrease in points-to set: {}%",
            (avg_difference.0 / (num_elts as f64)) * 100_f64
        );
        println!(
            "Removing Call constraints, avg decrease in points-to set: {}%",
            avg_difference.1 / (num_elts as f64)* 100_f64
        );
        println!(
            "Removing Both constraints, avg decrease in points-to set: {}%",
            avg_difference.2 / (num_elts as f64)* 100_f64
        );
    }

    Ok(())
}
