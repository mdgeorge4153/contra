import Contra.Dance
import Contra.Figures
import Contra.Data.Toml
import Contra.Data.DanceFile

/-!
# Building dances from data

`data/figures.toml` describes the figures: which motion model (`kind`) each
uses, its usual length, tuning numbers, and the caller's words. Dance files
(`data/dances/*.dance`) list figures with their arguments. This module turns
the two into a `Dance`.
-/

namespace Contra
open Data Figures

structure FigureDef where
  name : String
  kind : String
  beats : Float
  call : String
  params : Params

def FigureDef.ofTable (name : String) (t : Table) : Except String FigureDef := do
  let str := fun (k d : String) => ((t.lookup k).map Value.asString).getD d
  let beats ← match t.lookup "beats" with
    | some (.num b) => pure b
    | _ => throw s!"figure {name}: needs `beats = <number>`"
  let params := t.filterMap fun
    | (k, .num x) => if k == "beats" then none else some (k, x)
    | _ => none
  pure { name, kind := str "kind" name, beats, call := str "call" name, params }

def loadLibrary (src : String) : Except String (List FigureDef) := do
  (← parseToml src).mapM fun (n, t) => FigureDef.ofTable n t

/-- Dancers of a duple minor set, by name. -/
private def L1 : Dancer := ⟨0, .lark⟩
private def R1 : Dancer := ⟨0, .robin⟩
private def L2 : Dancer := ⟨1, .lark⟩
private def R2 : Dancer := ⟨1, .robin⟩

private def dancerOfName (s : String) : Option Dancer :=
  match s.toList with
  | [r, n] =>
    let role := if r == 'L' then some Role.lark else if r == 'R' then some Role.robin else none
    match role, n.toString.toNat? with
    | some role, some k => if k ≥ 1 then some ⟨k - 1, role⟩ else none
    | _, _ => none
  | _ => none

/-- Groups named by `who=`, and how the caller says it. Explicit groups look like
`L1+R2` or `L1+R2,L2+R1`. -/
def resolveWho (who : String) : Except String (List (List Dancer) × String) :=
  match who with
  | "partners" => .ok ([[L1, R1], [L2, R2]], "partners")
  | "neighbors" => .ok ([[L1, R2], [L2, R1]], "neighbors")
  | "larks" => .ok ([[L1, L2]], "larks")
  | "robins" => .ok ([[R1, R2]], "robins")
  | "ones" => .ok ([[L1, R1]], "ones")
  | "twos" => .ok ([[L2, R2]], "twos")
  | "all" => .ok ([[L1, R1, L2, R2]], "everyone")
  | _ => do
    let groups ← (who.splitOn ",").mapM fun g => (g.splitOn "+").mapM fun n =>
      match dancerOfName n with
      | some d => .ok d
      | none => .error s!"unknown dancer `{n}` in who={who}"
    pure (groups, " and ".intercalate ((who.splitOn ",").map fun g => " & ".intercalate (g.splitOn "+")))

private def parseHand : String → Except String Hand
  | "left" => .ok .left
  | "right" => .ok .right
  | h => .error s!"hand must be left or right, not `{h}`"

private def roleOfWho : String → Except String Role
  | "larks" => .ok .lark
  | "robins" => .ok .robin
  | w => .error s!"who must be larks or robins here, not `{w}`"

private def pairs (fig : String) (groups : List (List Dancer)) : Except String (List (Dancer × Dancer)) :=
  groups.mapM fun
    | [a, b] => .ok (a, b)
    | g => .error s!"{fig} needs pairs of dancers, got {g.length}"

private def parAll (fs : List Figure) : Except String Figure :=
  match fs with
  | [] => .error "no dancers"
  | f :: rest => .ok (rest.foldl Figure.par f)

/-- Build one step of a dance file. -/
def buildStep (lib : List FigureDef) (s : StepSpec) : Except String Step := do
  let some fd := lib.find? (·.name == s.figure)
    | throw s!"unknown figure `{s.figure}` (known: {", ".intercalate (lib.map (·.name))})"
  let beats := s.beats.getD fd.beats
  let arg := fun (k : String) => s.args.lookup k
  let num := fun (k : String) (d : Float) => do
    match arg k with
    | none => pure d
    | some v => match parseNumber v with
      | some x => pure x
      | none => throw s!"{k} must be a number, not `{v}`"
  -- Numeric arguments that name a parameter override the library's value.
  let params : Params := (s.args.filterMap fun (k, v) =>
      if (fd.params.lookup k).isSome then (parseNumber v).map (k, ·) else none) ++ fd.params
  let whoArg := arg "who"
  let who := fun (_ : Unit) => match whoArg with
    | some w => resolveWho w
    | none => throw "needs who=…"
  let handName := (arg "hand").getD "right"
  let vars0 : List (String × String) := [("hand", handName), ("beats", showNumber beats)]
  let (figure, vars) ← match fd.kind with
    | "balance" => do
      let (gs, wt) ← who ()
      let f ← parAll ((← pairs "balance" gs).map fun (a, b) => balance a b beats params)
      pure (f, [("who", wt)])
    | "swing" => do
      let (gs, wt) ← who ()
      let finish ← match (arg "face").getD "across" with
        | "across" => pure Finish.across
        | "up" => pure .up
        | "down" => pure .down
        | f => throw s!"face must be across, up or down, not `{f}`"
      let f ← parAll ((← pairs "swing" gs).map fun (a, b) => swing a b beats finish params)
      pure (f, [("who", wt)])
    | "allemande" => do
      let (gs, wt) ← who ()
      let hand ← parseHand handName
      let turns ← num "turns" 1
      let f ← parAll ((← pairs "allemande" gs).map fun (a, b) => allemande a b hand turns beats params)
      pure (f, [("who", wt), ("turns", showNumber turns)])
    | "chain" => do
      let w := whoArg.getD "robins"
      pure (chain (← roleOfWho w) beats params, [("who", w)])
    | "hey" => do
      let w := whoArg.getD "robins"
      let shoulder := (arg "shoulder").getD "right"
      let amount ← num "amount" 1
      let extent := if amount == 0.5 then "half hey" else if amount == 1 then "full hey"
        else s!"{showNumber amount} hey"
      pure (hey (← roleOfWho w) (← parseHand shoulder) amount beats params,
        [("who", w), ("shoulder", shoulder), ("extent", extent)])
    | "long-lines" => pure (longLines beats params, [])
    | "circle" => do
      let places ← num "places" 3
      let amount := match places with
        | 2 => "half way" | 3 => "¾" | 4 => "once around" | _ => s!"{showNumber places} places"
      pure (circleLeft places.toUInt64.toNat beats, [("places", showNumber places), ("amount", amount)])
    | "star" => do
      let hand ← parseHand handName
      let turns ← num "turns" 1
      let amount := if turns == 1 then "once around" else showNumber turns
      pure (star hand turns beats params, [("turns", showNumber turns), ("amount", amount)])
    | "face-new-neighbors" => pure (faceAlongLine beats, [])
    | k => throw s!"figure {fd.name}: unknown kind `{k}`"
  let call := capitalize (fill fd.call (vars ++ vars0))
  pure { part := s.part, figure := { figure with name := call }, call }

/-- Formations, by the name used in dance files. -/
def formations : List (String × Formation) := [("duple improper", dupleImproper)]

def buildDance (lib : List FigureDef) (spec : DanceSpec) : Except String Dance := do
  let fname := (spec.get? "formation").getD "duple improper"
  let some formation := formations.lookup fname
    | throw s!"unknown formation `{fname}`"
  let steps ← spec.steps.mapM fun s =>
    (buildStep lib s).mapError fun e => s!"line {s.line} ({s.figure}): {e}"
  pure { name := (spec.get? "title").getD "untitled", formation, steps }

/-- The caller's card: each part and the calls in it, with beat counts. -/
def Dance.callingCard (d : Dance) : String := Id.run do
  let mut out := ""
  let mut last := ""
  for s in d.steps do
    let label := if s.part == last then "  " else s.part
    last := s.part
    let b := showNumber s.figure.beats
    out := out ++ s!"{label}  {"".pushn ' ' (3 - b.length)}{b}  {s.call}\n"
  return out

/-- Every call with the beat its figure starts, for `times` times through. -/
def Dance.callTimes (d : Dance) (times : Nat) : List (Float × String × String) := Id.run do
  let mut out := #[]
  let mut t := 0.0
  for _ in [0:times] do
    for s in d.steps do
      out := out.push (t, s.part, s.call)
      t := t + s.figure.beats
  return out.toList

end Contra
