/-!
# Geometry

Floor coordinates: `x` runs across the set (`+x` is the right-hand side when
facing the band), `y` runs along the set (`+y` is toward the band, "up").
Angles are in radians, counterclockwise from `+x`.
-/

namespace Contra

def pi : Float := 3.141592653589793
def tau : Float := 2 * pi

def clamp01 (s : Float) : Float :=
  if s < 0 then 0 else if s > 1 then 1 else s

def flerp (a b s : Float) : Float := a + (b - a) * s

/-- `a mod m`, always in `[0, m)` for `m > 0`. -/
def fmod (a m : Float) : Float := a - m * Float.floor (a / m)

def sign (x : Float) : Float := if x < 0 then -1 else 1

/-- Minimum-jerk (Flash–Hogan) rest-to-rest profile on `[0, 1]`:
`10s³ − 15s⁴ + 6s⁵`. Zero velocity and acceleration at both ends. -/
def ease (s : Float) : Float :=
  let s := clamp01 s
  s * s * s * (10 - 15 * s + 6 * s * s)

/-- `ease` over the time window `[a, b]`: 0 before `a`, 1 after `b`. -/
def window (t a b : Float) : Float :=
  if b ≤ a then (if t < a then 0 else 1) else ease ((t - a) / (b - a))

/-- The angle equal to `target` (mod 2π) that is nearest to `cur`. Used to keep
facing angles unwrapped, so that accumulated spin is preserved. -/
def nearestAngle (cur target : Float) : Float :=
  target + tau * Float.round ((cur - target) / tau)

structure Vec2 where
  x : Float
  y : Float
deriving Repr, Inhabited

namespace Vec2

instance : Add Vec2 := ⟨fun a b => ⟨a.x + b.x, a.y + b.y⟩⟩
instance : Sub Vec2 := ⟨fun a b => ⟨a.x - b.x, a.y - b.y⟩⟩
instance : Neg Vec2 := ⟨fun a => ⟨-a.x, -a.y⟩⟩
instance : ToString Vec2 := ⟨fun a => s!"({a.x}, {a.y})"⟩

def zero : Vec2 := ⟨0, 0⟩
def scale (a : Vec2) (k : Float) : Vec2 := ⟨k * a.x, k * a.y⟩
def dot (a b : Vec2) : Float := a.x * b.x + a.y * b.y
def norm (a : Vec2) : Float := Float.sqrt (a.dot a)
def normalize (a : Vec2) : Vec2 :=
  let n := a.norm
  if n == 0 then a else a.scale (1 / n)
def angle (a : Vec2) : Float := Float.atan2 a.y a.x
def ofAngle (θ : Float) : Vec2 := ⟨Float.cos θ, Float.sin θ⟩
def rotate (θ : Float) (a : Vec2) : Vec2 :=
  let c := Float.cos θ
  let s := Float.sin θ
  ⟨c * a.x - s * a.y, s * a.x + c * a.y⟩
/-- Rotate 90° counterclockwise: the direction to the left of `a`. -/
def perp (a : Vec2) : Vec2 := ⟨-a.y, a.x⟩
def lerp (a b : Vec2) (s : Float) : Vec2 := a + (b - a).scale s
def midpoint (a b : Vec2) : Vec2 := (a + b).scale 0.5
def centroid (ps : List Vec2) : Vec2 :=
  if ps.isEmpty then zero else (ps.foldl (· + ·) zero).scale (1 / ps.length.toFloat)
/-- Quadratic Bézier curve. -/
def bezier2 (p0 p1 p2 : Vec2) (s : Float) : Vec2 :=
  let u := 1 - s
  p0.scale (u * u) + p1.scale (2 * u * s) + p2.scale (s * s)

end Vec2
end Contra
