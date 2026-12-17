import OracleCli.Output

/-! Neutral dispatch. Module and scenario errors never echo unvalidated input. -/
open Lean OracleCli

def reject (code : String) (line : Nat) : IO UInt32 := do
  IO.eprintln (json% {error: $code, line: $line}).compress
  return 1

def runRecord (evalFn : String → String → Decode Json) (id raw : String) (line : Nat) : IO UInt32 := do
  match evalFn id raw with
  | .ok j => IO.println j.compress; return 0
  | .error _ => reject "invalid_input" line

def runStream (evalFn : String → String → Decode Json) (id : String) (raw : Option String) : IO UInt32 := do
  if let some s := raw then return ← runRecord evalFn id s 1
  let stdin ← IO.getStdin
  let mut n := 0
  repeat
    let s ← stdin.getLine
    if s.isEmpty then break
    n := n + 1
    let rc ← runRecord evalFn id s n
    if rc != 0 then return rc
  return 0

def runModule (id : String) (raw : Option String) : IO UInt32 := do
  unless entries.any (fun e => e.moduleId == id && e.schemaVersion.isSome) do
    return ← reject "unsupported_module" 0
  runStream evaluate id raw

def runScenario (id : String) (raw : Option String) : IO UInt32 := do
  unless scenarioEntries.any (fun s => s.scenarioId == id) do
    return ← reject "unsupported_scenario" 0
  runStream evaluateScenario id raw

def main (args : List String) : IO UInt32 := do
  match args with
  | ["--manifest"] => IO.println manifest.compress; return 0
  | ["--eval-module", id, raw] => runModule id (some raw)
  | ["--eval-module-stdin", id] => runModule id none
  | ["--eval-scenario", id, raw] => runScenario id (some raw)
  | ["--eval-scenario-stdin", id] => runScenario id none
  | "--eval-module" :: _ | "--eval-module-stdin" :: _ | "--eval-scenario" :: _
    | "--eval-scenario-stdin" :: _ | "--manifest" :: _ => reject "invalid_arguments" 0
  | _ => legacyMain args
