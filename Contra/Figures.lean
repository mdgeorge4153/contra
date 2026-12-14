import Contra.Motion

/-!
# Figures

Each figure is a simple geometric model: rigid rotations, straight or curved
walks, and turns, each timed with the minimum-jerk `ease` profile. Every piece
starts and stops at rest, which is not how people dance; smoothing across
figure boundaries is future work (see docs/DESIGN.md).
-/

namespace Contra
namespace Figures

/-- Tuning numbers for a figure, by name (see `data/figures.toml`). Each figure
falls back to its own default for a missing name. -/
abbrev Params := List (String × Float)

def Params.get (p : Params) (key : String) (default : Float) : Float :=
  (p.lookup key).getD default

/-- Which way a couple faces when a swing ends. -/
inductive Finish where
  /-- Toward the center line of the set. -/
  | across
  | up
  | down

def Finish.dir : Finish → (mid center : Vec2) → Vec2
  | .across, m, c => ⟨sign (c.x - m.x), 0⟩
  | .up, _, _ => ⟨0, 1⟩
  | .down, _, _ => ⟨0, -1⟩

/-- `a` and `b` face each other and balance: forward and back, swaying right
then left. -/
def balance (a b : Dancer) (beats : Float := 4) (p : Params := []) : Figure where
  name := s!"{a} & {b} balance"
  beats := beats
  build ps := do
    let pa ← ps.get a
    let pb ← ps.get b
    let mv := fun (q : Pose) (other : Vec2) (t : Float) =>
      let dir := (other - q.pos).normalize
      let f1 := nearestAngle q.facing dir.angle
      let h := beats / 2
      let qb := beats / 4
      let fwd := p.get "forward" 0.15 * (window t 0 h - window t h beats)
      let sway := p.get "sway" 0.08 *
        (window t 0 qb - 2 * window t qb (3 * qb) + window t (3 * qb) beats)
      ({ pos := q.pos + dir.scale fwd - dir.perp.scale sway
         facing := flerp q.facing f1 (window t 0 0.5) } : Pose)
    pure {
      motion := fun d t =>
        if d == a then some (mv pa pb.pos t)
        else if d == b then some (mv pb pa.pos t)
        else none }

/-- Swing. The pair steps into a hold, turns clockwise about their midpoint, and
opens out onto the two spots they started on: lark on the left, both facing
`finish`. -/
def swing (lark robin : Dancer) (beats : Float := 8) (finish : Finish := .across)
    (p : Params := []) : Figure where
  name := s!"{lark} & {robin} swing"
  beats := beats
  build ps := do
    if beats < 3 then throw "a swing needs at least 3 beats"
    let turnsPerBeat := p.get "turns-per-beat" 0.45
    let holdRadius := p.get "hold-radius" 0.22
    let pl ← ps.get lark
    let pr ← ps.get robin
    let m := Vec2.midpoint pl.pos pr.pos
    let fDir := finish.dir m ps.center
    let lf := fDir.perp
    let (le, re) :=
      if (pl.pos - m).dot lf ≥ (pr.pos - m).dot lf then (pl.pos, pr.pos) else (pr.pos, pl.pos)
    -- Angle of the lark → robin axis, at the start and at the end.
    let a0 := (pr.pos - pl.pos).angle
    let a1 := (re - le).angle
    let base := fmod (a0 - a1) tau
    let n := max 0 (Float.round ((beats - 2) * turnsPerBeat - base / tau))
    let total := base + tau * n          -- clockwise rotation
    let lh := nearestAngle pl.facing a0  -- lark faces robin in the hold
    let rh := nearestAngle pr.facing (a0 + pi)
    let hold := fun (isLark : Bool) (a : Float) =>
      let off := (Vec2.ofAngle a).scale holdRadius
      if isLark then m - off else m + off
    let mv := fun (isLark : Bool) (t : Float) =>
      let (p0, h0, final, turn) :=
        if isLark then (pl, lh, le, pi / 2) else (pr, rh, re, -pi / 2)
      if t < 1 then
        let s := window t 0 1
        ({ pos := Vec2.lerp p0.pos (hold isLark a0) s, facing := flerp p0.facing h0 s } : Pose)
      else if t < beats - 1 then
        let da := total * window t 1 (beats - 1)
        { pos := hold isLark (a0 - da), facing := h0 - da }
      else
        let s := window t (beats - 1) beats
        { pos := Vec2.lerp (hold isLark (a0 - total)) final s
          facing := h0 - total + turn * s }
    pure {
      motion := fun d t =>
        if d == lark then some (mv true t)
        else if d == robin then some (mv false t)
        else none
      contacts := fun t =>
        if 0.5 ≤ t ∧ t ≤ beats - 0.5 then
          [⟨lark, .right, .back robin⟩,
           ⟨robin, .left, .shoulder lark .right⟩,
           ⟨lark, .left, .hand robin .right⟩]
        else [] }

/-- Long lines forward and back: everyone turns to face across, walks forward
`dist` and back, holding hands with the person beside them on their side. -/
def longLines (beats : Float := 8) (p : Params := []) : Figure where
  name := "long lines forward & back"
  beats := beats
  build ps := do
    let dist := p.get "distance" 0.4
    let c := ps.center
    let h := beats / 2
    let across := fun (p : Pose) => (⟨sign (c.x - p.pos.x), 0⟩ : Vec2)
    let held : List Contact := ps.flatMap fun (a, pa) => ps.filterMap fun (b, pb) =>
      if a != b ∧ sign (pa.pos.x - c.x) == sign (pb.pos.x - c.x)
          ∧ (pb.pos - pa.pos).dot (across pa).perp > 0
      then some ⟨a, .left, .hand b .right⟩ else none
    pure {
      motion := fun d t => (ps.pose? d).map fun q =>
        let dir := across q
        let out := dist * (window t 0 (h - 0.5) - window t h (beats - 0.5))
        { pos := q.pos + dir.scale out
          facing := flerp q.facing (nearestAngle q.facing dir.angle) (window t 0 1) }
      contacts := fun t => if 1 ≤ t ∧ t < beats - 0.5 then held else [] }

/-- Everyone in the group circles left (clockwise seen from above) by `places`
positions, facing the center. -/
def circleLeft (places : Nat) (beats : Float := 8) : Figure where
  name := s!"circle left {places} places"
  beats := beats
  build ps := do
    let c := ps.center
    -- Clockwise order is decreasing angle about the center.
    let cw := (ps.map fun (d, p) => (d, p, (p.pos - c).angle, (p.pos - c).norm)).toArray
      |>.qsort (fun a b => a.2.2.1 > b.2.2.1)
    let n := cw.size
    if n == 0 then throw "nobody to circle"
    let rows := (List.range n).map fun i =>
      let (d, p, θ, r) := cw[i]!
      let (_, _, θt, _) := cw[(i + places) % n]!
      let δ := fmod (θ - θt) tau + tau * (places / n).toFloat
      let (nb, _, _, _) := cw[(i + 1) % n]!  -- the dancer on my left
      (d, p, θ, r, δ, nb)
    pure {
      motion := fun d t => (rows.find? (·.1 == d)).map fun (_, p, θ, r, δ, _) =>
        let θt := θ - δ * window t 0 beats
        let fin := nearestAngle p.facing (θ + pi)
        { pos := c + (Vec2.ofAngle θt).scale r
          facing := flerp p.facing fin (window t 0 1) + (θt - θ) }
      contacts := fun t =>
        if t ≤ beats - 0.5 then rows.map fun (d, _, _, _, _, nb) => ⟨d, .left, .hand nb .right⟩
        else [] }

/-- The dancers `who` turn about their center holding `hand` (counterclockwise
for left hands, clockwise for right), facing along the turn. During the first
beat each moves from distance `r` to `radius r` from the center, and back out
during the last beat. -/
private def turnAbout (name : String) (who : Poses → List Dancer) (hand : Hand)
    (turns beats : Float) (radius : Float → Float) : Figure where
  name := name
  beats := beats
  build ps := do
    let ds := who ps
    let group := ps.filter fun (d, _) => ds.contains d
    if group.length < 2 then throw s!"{name}: needs at least two dancers"
    let c := Poses.center group
    let sgn : Float := if hand == .left then 1 else -1
    let ord := (group.map fun (d, p) => (d, p, (p.pos - c).angle, (p.pos - c).norm)).toArray
      |>.qsort (fun a b => sgn * a.2.2.1 < sgn * b.2.2.1)
    let n := ord.size
    let rows := (List.range n).map fun i =>
      let (d, p, θ, r) := ord[i]!
      let (ahead, _, _, _) := ord[(i + 1) % n]!
      (d, p, θ, r, ahead)
    pure {
      motion := fun d t => (rows.find? (·.1 == d)).map fun (_, p, θ, r, _) =>
        let θt := θ + sgn * tau * turns * window t 0 beats
        let rt := r + (radius r - r) * (window t 0 1 - window t (beats - 1) beats)
        let fin := nearestAngle p.facing (θ + sgn * pi / 2)
        { pos := c + (Vec2.ofAngle θt).scale rt
          facing := flerp p.facing fin (window t 0 1) + (θt - θ) }
      contacts := fun t =>
        if 0.5 ≤ t ∧ t ≤ beats - 0.5 then rows.map fun (d, _, _, _, a) => ⟨d, hand, .hand a hand⟩
        else [] }

/-- A star with the given hand in the center: counterclockwise for a left-hand
star, clockwise for a right-hand star. -/
def star (hand : Hand) (turns : Float := 1) (beats : Float := 8) (p : Params := []) : Figure :=
  turnAbout s!"star {if hand == .left then "left" else "right"}" (·.map (·.1)) hand turns beats
    (· - p.get "inward" 0.25)

/-- `a` and `b` allemande by `hand` for `turns` full turns (1.5 swaps them). -/
def allemande (a b : Dancer) (hand : Hand) (turns : Float) (beats : Float := 8)
    (p : Params := []) : Figure :=
  turnAbout s!"{a} & {b} allemande {if hand == .left then "left" else "right"} {turns}"
    (fun _ => [a, b]) hand turns beats (fun _ => p.get "radius" 0.3)

/-- Hey for four, from couples facing across (four dancers at the corners of a
rectangle). The two `starters`, on a diagonal, pass `shoulder` shoulders in the
middle first; passes then alternate shoulders. `fraction` 1 is a full hey
(everyone returns home), 0.5 a half hey (everyone ends on the opposite corner).

Everyone follows one closed track, a quarter of a cycle apart:
`x = −a cos φ`, `y = −(β sin 3φ + γ sin φ)`. The parameters put the
corners at the dancers' spots, and the middle passes `pass-offset` from the
center line. Mirroring the track and reversing direction give the four
combinations of which diagonal starts and which shoulder. -/
def hey (starters : Role) (shoulder : Hand := .right) (fraction : Float := 1)
    (beats : Float := 16) (p : Params := []) : Figure where
  name := s!"{if fraction < 1 then "half " else ""}hey, {starters}s pass {if shoulder == .right then "right" else "left"}"
  beats := beats
  build ps := do
    if ps.length != 4 then throw "a hey for four needs four dancers"
    let passOffset := p.get "pass-offset" 0.25
    let c := ps.center
    let halfX := ps.foldl (fun acc (_, p) => acc + (p.pos.x - c.x).abs) 0 / 4
    let halfY := ps.foldl (fun acc (_, p) => acc + (p.pos.y - c.y).abs) 0 / 4
    let a := halfX * Float.sqrt 2
    let cornerY := halfY * Float.sqrt 2
    let β := (cornerY + passOffset) / 2
    let γ := (cornerY - passOffset) / 2
    let curve := fun (sx φ : Float) =>
      c + (⟨-sx * a * Float.cos φ, -(β * Float.sin (3 * φ) + γ * Float.sin φ)⟩ : Vec2)
    let deriv := fun (sx φ : Float) =>
      (⟨sx * a * Float.sin φ, -(3 * β * Float.cos (3 * φ) + γ * Float.cos φ)⟩ : Vec2)
    let corners : List Float := [1, 3, 5, 7].map (· * pi / 4)
    let assign := fun (sx : Float) => ps.map fun (d, p) =>
      let φ0 := corners.foldl (init := pi / 4) fun best φ =>
        if (curve sx φ - p.pos).norm < (curve sx best - p.pos).norm then φ else best
      (d, p, φ0)
    -- The starters must reach the middle first, passing on the requested side.
    let valid := fun (sx dir : Float) (rows : List (Dancer × Pose × Float)) =>
      (rows.map (·.2.2)).eraseDups.length == 4 && rows.all fun (d, _, φ0) =>
        if d.role != starters then true else
        let φs := φ0 + dir * pi / 4
        let me := curve sx φs
        let v := (deriv sx φs).scale dir
        let other := c + (c - me)
        let side := v.x * (other.y - me.y) - v.y * (other.x - me.x)
        decide ((Float.cos φs).abs < 1e-6) &&
          (if shoulder == .right then decide (side < 0) else decide (side > 0))
    let variants := [(1.0, 1.0), (1.0, -1.0), (-1.0, 1.0), (-1.0, -1.0)].map fun (sx, dir) =>
      (sx, dir, assign sx)
    let some (sx, dir, rows) := variants.find? fun (sx, dir, rows) => valid sx dir rows
      | throw s!"hey: the {starters}s must be on a diagonal of a rectangle"
    let total := dir * fraction * tau
    let n := 512
    -- Facing follows the direction of travel; tabulate it so it unwraps continuously.
    let tables := rows.map fun (d, p, φ0) =>
      let tab := Id.run do
        let mut arr : Array Float := #[]
        let mut prev := p.facing
        for i in [0:n + 1] do
          let φ := φ0 + total * window (i.toFloat * beats / n.toFloat) 0 beats
          let ang := nearestAngle prev ((deriv sx φ).scale dir).angle
          arr := arr.push ang
          prev := ang
        arr
      (d, p, φ0, tab)
    let lookup := fun (tab : Array Float) (t : Float) =>
      let x := clamp01 (t / beats) * n.toFloat
      let i := min (x.floor.toUInt64.toNat) (n - 1)
      flerp tab[i]! tab[i + 1]! (x - i.toFloat)
    pure {
      motion := fun d t => (tables.find? (·.1 == d)).map fun (_, p, φ0, tab) =>
        let f := lookup tab t
        { pos := curve sx (φ0 + total * window t 0 beats)
          facing := f + (p.facing - tab[0]!) * (1 - window t 0 1) } }

/-- Chain: the two dancers of role `role` cross the set, passing right shoulders,
and are courtesy-turned by the dancers on the other side. They end in each
other's starting spots. -/
def chain (role : Role := .robin) (beats : Float := 8) (p : Params := []) : Figure where
  name := s!"{role}s chain"
  beats := beats
  build ps := do
    let courtesyRadius := p.get "courtesy-radius" 0.25
    let passOffset := p.get "pass-offset" 0.2
    let c := ps.center
    match ps.filter (·.1.role == role), ps.filter (·.1.role != role) with
    | [(c1, p1), (c2, p2)], [(t1, q1), (t2, q2)] =>
      let side := fun (v : Vec2) => decide (v.x ≥ c.x)
      -- Each chainer goes to the turner on the other side of the set.
      let (ta, qa, tb, qb) ←
        if side q1.pos != side p1.pos ∧ side q2.pos != side p2.pos then pure (t1, q1, t2, q2)
        else if side q2.pos != side p1.pos ∧ side q1.pos != side p2.pos then pure (t2, q2, t1, q1)
        else throw "chain: cannot pair chainers with dancers across the set"
      let h := beats / 2
      let outAngle := fun (q : Pose) => (⟨sign (q.pos.x - c.x), 0⟩ : Vec2).angle
      -- The courtesy turn: rotate a half turn counterclockwise about the couple's
      -- center, drawing in to `courtesyRadius` half way so the couple stays near
      -- their side of the set.
      let wheel := fun (s : Float) (v : Vec2) =>
        let r := v.norm
        let k := if r == 0 then 1 else (r - (r - min r courtesyRadius) * Float.sin (pi * s)) / r
        (Vec2.rotate (pi * s) v).scale k
      -- Chainer: cross to the turner's spot (facing out), then wheel 180°
      -- counterclockwise with the turner onto `final`.
      let chainerMv := fun (p q : Pose) (final : Vec2) (t : Float) =>
        let fo := nearestAngle p.facing (outAngle q)
        if t < h then
          let s := window t 0 h
          let via := c + (q.pos - p.pos).normalize.perp.scale passOffset
          let ctrl := via.scale 2 - Vec2.midpoint p.pos q.pos
          ({ pos := Vec2.bezier2 p.pos ctrl q.pos s, facing := flerp p.facing fo s } : Pose)
        else
          let s := window t h beats
          let m := Vec2.midpoint q.pos final
          { pos := m + wheel s (q.pos - m), facing := fo + pi * s }
      -- Turner: step to where the chainer will end, turning right to face out,
      -- then wheel back.
      let turnerMv := fun (q : Pose) (final : Vec2) (t : Float) =>
        let fo := q.facing - fmod (q.facing - outAngle q) tau
        if t < h then
          let s := window t 0 h
          ({ pos := Vec2.lerp q.pos final s, facing := flerp q.facing fo s } : Pose)
        else
          let s := window t h beats
          let m := Vec2.midpoint q.pos final
          { pos := m + wheel s (final - m), facing := fo + pi * s }
      pure {
        motion := fun d t =>
          if d == c1 then some (chainerMv p1 qa p2.pos t)
          else if d == c2 then some (chainerMv p2 qb p1.pos t)
          else if d == ta then some (turnerMv qa p2.pos t)
          else if d == tb then some (turnerMv qb p1.pos t)
          else none
        contacts := fun t =>
          (if 0.25 * h ≤ t ∧ t ≤ 0.75 * h then [⟨c1, .right, .hand c2 .right⟩] else []) ++
          (if h - 0.5 ≤ t then
            [⟨ta, .right, .back c1⟩, ⟨ta, .left, .hand c1 .left⟩,
             ⟨tb, .right, .back c2⟩, ⟨tb, .left, .hand c2 .left⟩]
          else []) }
    | _, _ => throw "a chain needs exactly two chainers and two others"

/-- Everyone turns to face along their line, away from the middle of the group:
toward their new neighbors after progressing. -/
def faceAlongLine (beats : Float := 1) : Figure where
  name := "face new neighbors"
  beats := beats
  build ps := do
    let c := ps.center
    pure {
      motion := fun d t => (ps.pose? d).map fun p =>
        let fin := nearestAngle p.facing (if p.pos.y ≥ c.y then pi / 2 else -pi / 2)
        { p with facing := flerp p.facing fin (window t 0 beats) } }

/-- A couple waiting out at the end of the set: they face each other, cross
over if their role is changing (passing right shoulders), then face `finish`. -/
def neutral (beats : Float) (cross : Bool) (finish : Vec2) : Figure where
  name := "neutral"
  beats := beats
  build ps := do
    let mv := fun (p : Pose) (other : Vec2) (t : Float) =>
      let fa := nearestAngle p.facing (other - p.pos).angle
      let fin := nearestAngle fa finish.angle
      let facing :=
        if t < 2 then flerp p.facing fa (window t 0 2)
        else flerp fa fin (window t (beats - 2) beats)
      let pos :=
        if cross then
          let via := Vec2.midpoint p.pos other + (other - p.pos).normalize.perp.scale 0.15
          let ctrl := via.scale 2 - Vec2.midpoint p.pos other
          Vec2.bezier2 p.pos ctrl other (window t (beats - 8) (beats - 2))
        else p.pos
      ({ pos, facing } : Pose)
    match ps with
    | [(a, pa), (b, pb)] => pure {
        motion := fun d t =>
          if d == a then some (mv pa pb.pos t)
          else if d == b then some (mv pb pa.pos t)
          else none }
    | _ => throw "a neutral couple has two dancers"

end Figures
end Contra
