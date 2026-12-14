import Contra.Formation

/-!
# Dances and timelines
-/

namespace Contra

structure Step where
  /-- Part of the tune: "A1", "B2", … -/
  part : String
  figure : Figure
  /-- What the caller says for this step. -/
  call : String := figure.name

structure Dance where
  name : String
  formation : Formation
  steps : List Step

def Dance.beats (d : Dance) : Float := d.steps.foldl (fun acc s => acc + s.figure.beats) 0

structure Placed where
  start : Float
  figure : Figure
  startPoses : Poses
  seg : Segment

/-- Figures laid out in time, from a given starting position. -/
structure Timeline where
  placed : Array Placed
  startPoses : Poses
  endPoses : Poses
  beats : Float

namespace Timeline

def run (figs : List Figure) (poses : Poses) : Except String Timeline := do
  let mut t := 0.0
  let mut cur := poses
  let mut placed := #[]
  for f in figs do
    let seg ← (f.build cur).mapError fun e => s!"{f.name}: {e}"
    placed := placed.push { start := t, figure := f, startPoses := cur, seg }
    cur := cur.map fun (d, p) => (d, (seg.motion d f.beats).getD p)
    t := t + f.beats
  pure { placed, startPoses := poses, endPoses := cur, beats := t }

/-- The figure being danced at beat `t`. -/
def placedAt? (tl : Timeline) (t : Float) : Option Placed :=
  tl.placed.foldl (fun acc p => if p.start ≤ t then some p else acc) none

def poseAt (tl : Timeline) (d : Dancer) (t : Float) : Option Pose :=
  if t ≥ tl.beats then tl.endPoses.pose? d
  else match tl.placedAt? t with
    | some p => (p.seg.motion d (t - p.start)).orElse fun _ => p.startPoses.pose? d
    | none => tl.startPoses.pose? d

def contactsAt (tl : Timeline) (t : Float) : List Contact :=
  if t ≥ tl.beats then []
  else match tl.placedAt? t with
    | some p => p.seg.contacts (t - p.start)
    | none => []

end Timeline

/-- One time through the dance for a single minor set, from the formation's
starting position. -/
def Dance.run (d : Dance) (g : SetGeom) : Except String Timeline :=
  Timeline.run (d.steps.map (·.figure)) (d.formation.start g)

/-- Check that one time through a duple improper dance progresses correctly:
the 1s end one place down and the 2s one place up, facing their new neighbors.
Returns each dancer's spin (net turns, counterclockwise positive). -/
def Dance.checkDupleImproper (d : Dance) (g : SetGeom) : Except String (List (Dancer × Float)) := do
  if d.beats != 64 then throw s!"dance is {d.beats} beats, not 64"
  let tl ← d.run g
  for (dn, p) in tl.endPoses do
    let ones := dn.couple == 0
    let want := dupleImproperPose g (if ones then 1 else 0) ones dn.role
    let dAngle := (fmod (p.facing - want.facing + pi) tau - pi).abs
    if (p.pos - want.pos).norm > 1e-6 ∨ dAngle > 1e-6 then
      throw s!"{dn} ends at {p.pos} facing {p.facing}, expected {want.pos} facing {want.facing}"
  pure <| tl.endPoses.map fun (dn, p) =>
    let p0 := (tl.startPoses.pose? dn).getD p
    (dn, (p.facing - p0.facing) / tau)

end Contra
