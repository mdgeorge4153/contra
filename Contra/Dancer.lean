import Contra.Geometry

/-!
# Dancers, poses and hand contacts
-/

namespace Contra

inductive Role where
  | lark
  | robin
deriving Repr, BEq, DecidableEq, Inhabited, Hashable

def Role.other : Role → Role
  | .lark => .robin
  | .robin => .lark

instance : ToString Role := ⟨fun | .lark => "lark" | .robin => "robin"⟩

/-- A dancer, identified by couple and role. What `couple` means depends on
context: inside a minor set it is the local couple (0 = the 1s, 1 = the 2s, and
so on, so triple minor uses 0–2 and a square uses 0–3); in a whole set it is a
global couple id. -/
structure Dancer where
  couple : Nat
  role : Role
deriving Repr, BEq, DecidableEq, Inhabited, Hashable

def Dancer.partner (d : Dancer) : Dancer := { d with role := d.role.other }

instance : ToString Dancer :=
  ⟨fun d => s!"{if d.role == .lark then "L" else "R"}{d.couple + 1}"⟩

inductive Hand where
  | left
  | right
deriving Repr, BEq, DecidableEq, Inhabited

/-- What a hand is touching. -/
inductive Target where
  | hand (d : Dancer) (h : Hand)
  /-- `d`'s shoulder on side `h`. -/
  | shoulder (d : Dancer) (h : Hand)
  | back (d : Dancer)
deriving Repr, BEq, Inhabited

def Target.mapDancers (f : Dancer → Dancer) : Target → Target
  | .hand d h => .hand (f d) h
  | .shoulder d h => .shoulder (f d) h
  | .back d => .back (f d)

/-- `dancer`'s `hand` is on `target`. -/
structure Contact where
  dancer : Dancer
  hand : Hand
  target : Target
deriving Repr, BEq, Inhabited

def Contact.mapDancers (f : Dancer → Dancer) (c : Contact) : Contact :=
  { c with dancer := f c.dancer, target := c.target.mapDancers f }

/-- Where a dancer is and which way they face. `facing` is unwrapped: it is not
reduced mod 2π, so its total change over a dance is the dancer's spin. -/
structure Pose where
  pos : Vec2
  facing : Float
deriving Repr, Inhabited

namespace Pose
def forward (p : Pose) : Vec2 := Vec2.ofAngle p.facing
def leftDir (p : Pose) : Vec2 := Vec2.ofAngle (p.facing + pi / 2)
def side (p : Pose) : Hand → Vec2
  | .left => p.leftDir
  | .right => -p.leftDir
/-- Map a point in the dancer's body frame (`x` forward, `y` left) to the floor. -/
def toWorld (p : Pose) (v : Vec2) : Vec2 := p.pos + Vec2.rotate p.facing v
def shiftY (p : Pose) (dy : Float) : Pose := { p with pos := p.pos + ⟨0, dy⟩ }
end Pose

end Contra
