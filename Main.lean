import Contra

open Contra

def usage : String :=
  "usage: contra [OUT.obj] [COUPLES] [TIMES_THROUGH]   (defaults: out/sample.obj 6 3)"

def main (args : List String) : IO UInt32 := do
  if args.contains "-h" || args.contains "--help" then
    IO.println usage
    return 0
  let out : System.FilePath := args.getD 0 "out/sample.obj"
  let some couples := (args.getD 1 "6").toNat? | IO.eprintln usage; return 1
  let some cycles := (args.getD 2 "3").toNat? | IO.eprintln usage; return 1
  let dance := Dances.sample
  let cfg : SetConfig := { couples, cycles }
  match dance.checkDupleImproper cfg.geom with
  | .error e =>
    IO.eprintln s!"{dance.name}: {e}"
    return 1
  | .ok spins =>
    IO.println s!"{dance.name}: progresses correctly. Spin per time through (turns, + = counterclockwise):"
    for (d, s) in spins do
      IO.println s!"  {d}: {s}"
  match simulateDupleImproper dance cfg with
  | .error e =>
    IO.eprintln e
    return 1
  | .ok frames =>
    if let some dir := out.parent then IO.FS.createDirAll dir
    writeObj out frames
    IO.println s!"wrote {out} ({frames.size} frames, {couples} couples, {cycles} times through)"
    return 0
