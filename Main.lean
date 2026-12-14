import Contra

open Contra

def usage : String := "usage: contra [options]
  --dance NAME     sample dance: sampler (default), hey, chain-star
  --out PATH       OBJ file to write (default out/<dance>.obj)
  --times N        times through the dance (default 2)
  --couples N      couples in the set (default: enough to be wider than tall)
  --rise DEG       climb angle of a swinging dancer's path, sets the
                   vertical scale (default 30)
  --samples N      samples per beat (default 8)"

structure Opts where
  dance : String := "sampler"
  out : Option String := none
  times : Nat := 2
  couples : Option Nat := none
  rise : Nat := 30
  samples : Nat := 8

partial def parse (o : Opts) : List String → Except String Opts
  | [] => .ok o
  | "--dance" :: v :: rest => parse { o with dance := v } rest
  | "--out" :: v :: rest => parse { o with out := some v } rest
  | flag :: v :: rest =>
    match v.toNat? with
    | none => .error s!"{flag} needs a whole number"
    | some n => match flag with
      | "--times" => parse { o with times := n } rest
      | "--couples" => parse { o with couples := some n } rest
      | "--rise" => parse { o with rise := n } rest
      | "--samples" => parse { o with samples := n } rest
      | _ => .error s!"unknown option {flag}"
  | [flag] => .error s!"unknown or incomplete option {flag}"

def main (args : List String) : IO UInt32 := do
  if args.contains "-h" || args.contains "--help" then
    IO.println usage
    return 0
  let o ← match parse {} args with
    | .ok o => pure o
    | .error e => IO.eprintln s!"{e}\n{usage}"; return 1
  let some dance := Dances.all.lookup o.dance
    | IO.eprintln s!"unknown dance {o.dance}\n{usage}"; return 1
  let geom : SetGeom := {}
  match dance.checkDupleImproper geom with
  | .error e =>
    IO.eprintln s!"{dance.name}: {e}"
    return 1
  | .ok spins =>
    IO.println s!"{dance.name}: progresses correctly. Spin per time through (turns, + = counterclockwise):"
    for (d, s) in spins do
      IO.println s!"  {d}: {s}"
  -- Vertical scale: a swinging dancer moves at about 2π · turnsPerBeat · holdRadius
  -- meters per beat; climb at `rise` degrees relative to that.
  let swingSpeed := tau * Figures.turnsPerBeat * Figures.holdRadius
  let zPerBeat := swingSpeed * Float.tan (o.rise.toFloat * pi / 180)
  let height := o.times.toFloat * dance.beats * zPerBeat
  let couples := o.couples.getD (max 4 ((1.2 * height / geom.along).ceil.toUInt64.toNat + 1))
  let cfg : SetConfig := { couples, cycles := o.times, geom, samplesPerBeat := o.samples }
  let out : System.FilePath := o.out.getD s!"out/{o.dance}.obj"
  match simulateDupleImproper dance cfg with
  | .error e =>
    IO.eprintln e
    return 1
  | .ok frames =>
    if let some dir := out.parent then IO.FS.createDirAll dir
    writeObj out frames { zPerBeat }
    let length := (couples - 1).toFloat * geom.along
    IO.println s!"wrote {out}: {couples} couples, {o.times} times through, {zPerBeat} m per beat"
    IO.println s!"  about {length.round} m long (set) by {height.round} m tall"
    return 0
