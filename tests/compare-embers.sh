#!/usr/bin/env bash
# Pass a local Embers checkout containing the merged #130 revision.
set -euo pipefail
cd "$(dirname "$0")/.."
ref=dbdc0eaca144c92bd5018f30f1504f33ff36eaa6
root=${1:?Pass an absolute path to the Embers checkout}
tmp=$(mktemp -d)
trap 'rm -rf -- "$tmp"' EXIT
for file in lib.rs budget.rs; do
  git -C "$root" show "$ref:experiments/scheduler-baseline/src/$file" > "$tmp/$file"
done
rustc --edition=2021 --crate-type=lib --crate-name scheduler_baseline "$tmp/lib.rs" -o "$tmp/libscheduler_baseline.rlib"
cat > "$tmp/check.rs" <<'RS'
use scheduler_baseline::{budget::{observe_budgeted, BudgetJob}, Job};
use std::process::Command;

fn main() {
    let jobs = [9, 4, 7].map(|id| BudgetJob {
        job: Job { id, arrival: 0, work: 1 },
        budget: 1,
    });
    let choices = [None, Some(9), Some(4), Some(7)];
    for code in 0usize..64 {
        let hints = [4, 2, 0].map(|shift| choices[(code >> shift) & 3]);
        let actual = observe_budgeted(&jobs, &hints, 3, None).unwrap();
        assert!(actual.complete);
        let args = hints.map(|h| h.map_or_else(|| "-".to_owned(), |id| id.to_string()));
        let output = Command::new("/bin/bash")
            .env_clear().env("PATH", "/nonexistent")
            .args(["neural-trace.sh", "replay"]).args(&args).output().unwrap();
        assert!(output.status.success(), "{args:?}");
        let text = String::from_utf8(output.stdout).unwrap();
        let rows: Vec<_> = text.lines().skip(1).collect();
        assert_eq!(rows.len(), 3, "{args:?}");
        assert_eq!(actual.report.dispatches.len(), 3);
        let mut fallback = 0;
        for (i, &(tick, id)) in actual.report.dispatches.iter().enumerate() {
            let prefix = format!("tick={tick} hint={} selected={id} ", args[i]);
            assert!(rows[i].starts_with(&prefix), "first mismatch {args:?} expected {prefix} got {}", rows[i]);
            let accepted = hints[i] == Some(id);
            fallback += u32::from(!accepted);
            let reason = match hints[i] {
                None => "(silent, used queue)",
                Some(_) if accepted => "(accepted)",
                _ => "(unavailable, used queue)",
            };
            assert!(rows[i].ends_with(reason), "{args:?} tick {tick}: {}", rows[i]);
        }
        assert_eq!(fallback, actual.report.fallback_dispatches, "{args:?}");
    }
    println!("PASS: observe_budgeted matched 64 Bash traces, 192 dispatches and fallback counts");
}
RS
rustc --edition=2021 --extern scheduler_baseline="$tmp/libscheduler_baseline.rlib" "$tmp/check.rs" -o "$tmp/check"
"$tmp/check"
