//! JSON export of the points-to results, for analyses that run as separate
//! programs (e.g. the double-free checker).
//!
//! Format:
//! {
//!   "registers": {
//!     "<function>": { "%<register>": ["<object>", ...], ... },
//!     ...
//!   }
//! }
//!
//! Objects are written as:
//!   "heap:<function>:%<malloc result register>"
//!   "stack:<function>:%<alloca register>"
//!   "global:@<name>"            (global variables and functions)
//!
//! Register names use the same names llvm_ir gives them, so a program that
//! parses the same .ll file with llvm_ir can look them up directly.
//! Maps are sorted (BTreeMap/BTreeSet) so the output is identical across runs.

use crate::pointer_analysis::{AbstrLoc, PointerAnalysis, Variable};
use either::Either;
use std::collections::{BTreeMap, BTreeSet};

/// "%name" for a named register, "%3" for a numbered one.
fn register_name(name: &Either<&String, &usize>) -> String {
    match name {
        Either::Left(s) => format!("%{s}"),
        Either::Right(n) => format!("%{n}"),
    }
}

fn object_name(obj: &AbstrLoc) -> String {
    match obj {
        AbstrLoc::MallocPoint(f, name) => format!("heap:{f}:{}", register_name(name)),
        AbstrLoc::StackAllocPoint(f, name) => format!("stack:{f}:{}", register_name(name)),
        AbstrLoc::Global(name) => match name {
            Either::Left(s) => format!("global:@{s}"),
            Either::Right(n) => format!("global:@{n}"),
        },
    }
}

impl<'a> PointerAnalysis<'a> {
    /// The points-to sets of all registers, as JSON (see the module comment).
    pub fn to_json(&self) -> serde_json::Value {
        let mut registers: BTreeMap<String, BTreeMap<String, BTreeSet<String>>> = BTreeMap::new();
        for (var, objects) in &self.graph {
            if let Variable::LocalVariable(function, name) = var {
                registers
                    .entry(function.to_string())
                    .or_default()
                    .entry(register_name(name))
                    .or_default()
                    .extend(objects.iter().map(|obj| object_name(obj)));
            }
        }
        serde_json::json!({ "registers": registers })
    }
}
