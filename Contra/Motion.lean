import Contra.Dancer

/-!
# Figures as motions

A `Figure` is the kinematic meaning of a figure: given everyone's pose at the
start, it produces a `Segment` saying where each dancer it moves is at each beat,
and which hand contacts are held.
-/

namespace Contra

abbrev Poses := List (Dancer × Pose)

def Poses.pose? (ps : Poses) (d : Dancer) : Option Pose :=
  (ps.find? (·.1 == d)).map (·.2)

def Poses.get (ps : Poses) (d : Dancer) : Except String Pose :=
  match ps.pose? d with
  | some p => .ok p
  | none => .error s!"no dancer {d} here"

def Poses.center (ps : Poses) : Vec2 := Vec2.centroid (ps.map (·.2.pos))

structure Segment where
  /-- Pose of `d` at beat `t` into the figure, or `none` if the figure does not
  move `d` (they stay where they were). -/
  motion : Dancer → Float → Option Pose
  contacts : Float → List Contact := fun _ => []

structure Figure where
  name : String
  beats : Float
  build : Poses → Except String Segment

/-- Two figures danced at the same time by different dancers (for example both
pairs of neighbors swinging). -/
def Figure.par (f g : Figure) : Figure where
  name := s!"{f.name} / {g.name}"
  beats := max f.beats g.beats
  build ps := do
    if f.beats != g.beats then throw s!"{f.name} and {g.name} have different lengths"
    let sf ← f.build ps
    let sg ← g.build ps
    pure {
      motion := fun d t => match sf.motion d t with
        | some p => some p
        | none => sg.motion d t
      contacts := fun t => sf.contacts t ++ sg.contacts t }

end Contra
