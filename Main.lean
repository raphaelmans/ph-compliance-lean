import OracleCli.Output

/-! Neutral dispatch. Module errors never echo unvalidated input. -/
open Lean OracleCli

def reject (code : String) (line : Nat) : IO UInt32 := do
  IO.eprintln (json% {error: $code, line: $line}).compress
  return 1

def runRecord (id raw : String) (line : Nat) : IO UInt32 := do
  match evaluate id raw with
  | .ok j => IO.println j.compress; return 0
  | .error _ => reject "invalid_input" line

def runModule (id : String) (raw : Option String) : IO UInt32 := do
  unless entries.any (fun e => e.moduleId == id && e.schemaVersion.isSome) do
    return ← reject "unsupported_module" 0
  if let some s := raw then return ← runRecord id s 1
  let stdin ← IO.getStdin
  let mut n := 0
  repeat
    let s ← stdin.getLine
    if s.isEmpty then break
    n := n + 1
    let rc ← runRecord id s n
    if rc != 0 then return rc
  return 0

def main (args : List String) : IO UInt32 := do
  match args with
  | ["--manifest"] => IO.println manifest.compress; return 0
  | ["--eval-module", id, raw] => runModule id (some raw)
  | ["--eval-module-stdin", id] => runModule id none
  | "--eval-module" :: _ | "--eval-module-stdin" :: _ | "--manifest" :: _ => reject "invalid_arguments" 0
  | _ => legacyMain args
