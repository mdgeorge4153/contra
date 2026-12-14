import Contra

open Contra

def usage : String := "usage: contra [options]
  --dance NAME     dance file data/dances/NAME.dance (default sampler)
  --data DIR       data folder (default data)
  --out PATH       OBJ file to write (default out/<dance>.obj); the calls go
                   next to it in <dance>.calls.tsv
  --times N        times through the dance (default 2)
  --couples N      couples in the set (default: enough to be wider than tall)
  --rise DEG       climb angle of a swinging dancer's path, sets the
                   vertical scale (default 30)
  --samples N      samples per beat (default 8)"

structure Opts where
  dance : String := "sampler"
  data : String := "data"
  out : Option String := none
  times : Nat := 2
  couples : Option Nat := none
  rise : Nat := 30
  samples : Nat := 8

partial def parse (o : Opts) : List String → Except String Opts
  | [] => .ok o
  | "--dance" :: v :: rest => parse { o with dance := v } rest
  | "--data" :: v :: rest => parse { o with data := v } rest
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

def orFail {α} (what : String) : Except String α → IO α
  | .ok a => pure a
  | .error e => throw (IO.userError s!"{what}: {e}")

def run (o : Opts) : IO Unit := do
  let dataDir : System.FilePath := o.data
  let libPath := dataDir / "figures.toml"
  let lib ← orFail libPath.toString (loadLibrary (← IO.FS.readFile libPath))
  let dancePath := dataDir / "dances" / s!"{o.dance}.dance"
  unless ← dancePath.pathExists do
    let names := (← (dataDir / "dances").readDir).toList.filterMap fun e =>
      if e.path.extension == some "dance" then e.path.fileStem else none
    throw (IO.userError s!"no dance file {dancePath}; available: {", ".intercalate names}")
  let spec ← orFail dancePath.toString (Data.parseDance (← IO.FS.readFile dancePath))
  let dance ← orFail dancePath.toString (buildDance lib spec)
  let geom : SetGeom := {}
  let spins ← orFail dance.name (dance.checkDupleImproper geom)
  IO.println s!"{dance.name} ({dance.formation.name})\n"
  IO.print dance.callingCard
  IO.println "\nProgresses correctly. Spin per time through (turns, + = counterclockwise):"
  IO.println ("  " ++ "  ".intercalate (spins.map fun (d, s) => s!"{d} {Data.showNumber s}"))
  -- Vertical scale: a swinging dancer moves about 2π · turns-per-beat · hold-radius
  -- meters per beat; climb at `rise` degrees relative to that.
  let swingParams : Figures.Params := ((lib.find? (·.kind == "swing")).map (·.params)).getD []
  let swingSpeed := tau * swingParams.get "turns-per-beat" 0.45 * swingParams.get "hold-radius" 0.22
  let zPerBeat := swingSpeed * Float.tan (o.rise.toFloat * pi / 180)
  let height := o.times.toFloat * dance.beats * zPerBeat
  let couples := o.couples.getD (max 4 ((1.2 * height / geom.along).ceil.toUInt64.toNat + 1))
  let cfg : SetConfig := { couples, cycles := o.times, geom, samplesPerBeat := o.samples }
  let out : System.FilePath := o.out.getD s!"out/{o.dance}.obj"
  let frames ← orFail "simulation" (simulateDupleImproper dance cfg)
  if let some dir := out.parent then IO.FS.createDirAll dir
  writeObj out frames { zPerBeat }
  let callsPath := out.withExtension "calls.tsv"
  let rows := dance.callTimes o.times |>.map fun (beat, part, call) =>
    s!"{beat}\t{beat * zPerBeat}\t{part}\t{call}"
  IO.FS.writeFile callsPath ("beat\tz\tpart\tcall\n" ++ "\n".intercalate rows ++ "\n")
  let length := (couples - 1).toFloat * geom.along
  IO.println s!"\nwrote {out} and {callsPath}"
  IO.println s!"  {couples} couples, {o.times} times through, {zPerBeat} m per beat"
  IO.println s!"  about {length.round} m long (set) by {height.round} m tall"

def main (args : List String) : IO UInt32 := do
  if args.contains "-h" || args.contains "--help" then
    IO.println usage
    return 0
  match parse {} args with
  | .error e =>
    IO.eprintln s!"{e}\n{usage}"
    return 1
  | .ok o =>
    try
      run o
      return 0
    catch e =>
      IO.eprintln e
      return 1
