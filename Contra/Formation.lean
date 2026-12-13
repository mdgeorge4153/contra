import Contra.Motion

/-!
# Set geometry and formations
-/

namespace Contra

/-- Spacing of a longways set, in meters. -/
structure SetGeom where
  /-- Distance between the two lines. -/
  across : Float := 1.6
  /-- Distance between neighboring places along a line. -/
  along : Float := 1.3
deriving Repr, Inhabited

/-- Floor position of `place` (0 = top of the set) on one side. -/
def SetGeom.spot (g : SetGeom) (place : Nat) (rightSide : Bool) : Vec2 :=
  ⟨if rightSide then g.across / 2 else -g.across / 2, -(place.toFloat * g.along)⟩

/-- Starting position of one minor set. `couplesPerSet` is 2 for duple minor,
3 for triple minor, 4 for a square. -/
structure Formation where
  name : String
  couplesPerSet : Nat
  start : SetGeom → Poses

/-- Pose of a dancer in duple improper at a given place. The 1s (`ones`) are
crossed over (lark on the right) and face down; the 2s are proper and face up. -/
def dupleImproperPose (g : SetGeom) (place : Nat) (ones : Bool) (r : Role) : Pose :=
  { pos := g.spot place ((r == .lark) == ones)
    facing := if ones then -pi / 2 else pi / 2 }

def dupleImproper : Formation where
  name := "duple improper"
  couplesPerSet := 2
  start g := [0, 1].flatMap fun c =>
    [Role.lark, Role.robin].map fun r =>
      (⟨c, r⟩, dupleImproperPose g c (c == 0) r)

end Contra
