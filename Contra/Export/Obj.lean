import Contra.LongwaysSet

/-!
# Wavefront OBJ export

Each dancer becomes a solid swept along their path, with time going up. The
cross-section is a pointed pentagon in the dancer's body frame, so the twist
of the solid shows which way they face and how much they spin. Hand contacts
become thin struts between the solids.

Axes: OBJ is written Y-up (Blender's default on import), so floor `(x, y)` at
time `t` becomes OBJ `(x, t, -y)` and appears in Blender as `(x, y, t)`.
-/

namespace Contra

structure ObjStyle where
  /-- Height per beat, in meters. -/
  zPerBeat : Float := 0.05
  /-- Cross-section in the body frame (`x` forward, `y` left), counterclockwise. -/
  profile : Array Vec2 := #[⟨0.13, 0⟩, ⟨0.02, 0.16⟩, ⟨-0.07, 0.13⟩, ⟨-0.07, -0.13⟩, ⟨0.02, -0.16⟩]
  /-- Distance from body center to where a hand starts. -/
  shoulder : Float := 0.16
  armWidth : Float := 0.025
  /-- Draw arms on every `armEvery`-th frame. -/
  armEvery : Nat := 1

private def vline (w : Vec2) (z : Float) : String := s!"v {w.x} {z} {-w.y}"

private def handPoint (st : ObjStyle) (p : Pose) (h : Hand) : Vec2 :=
  p.pos + (p.side h).scale st.shoulder

private def targetPoint (st : ObjStyle) (poseOf : Dancer → Pose) : Target → Vec2
  | .hand d h => handPoint st (poseOf d) h
  | .shoulder d h => (poseOf d).pos + ((poseOf d).side h).scale (0.8 * st.shoulder)
  | .back d => (poseOf d).pos - (poseOf d).forward.scale 0.06

private def mtl : String := "newmtl lark
Kd 0.20 0.40 0.85
newmtl robin
Kd 0.85 0.30 0.25
newmtl arm
Kd 0.60 0.60 0.60
"

def writeObj (path : System.FilePath) (frames : Array Frame) (st : ObjStyle := {}) : IO Unit := do
  let mtlPath := path.withExtension "mtl"
  IO.FS.writeFile mtlPath mtl
  let numDancers := if h : 0 < frames.size then frames[0].poses.size else 0
  IO.FS.withFile path .write fun h => do
    h.putStrLn s!"mtllib {mtlPath.fileName.getD "contra.mtl"}"
    let k := st.profile.size
    let nf := frames.size
    let mut base := 1
    for i in [0:numDancers] do
      let d := Dancer.ofIndex i
      h.putStrLn s!"o {d}"
      h.putStrLn s!"usemtl {d.role}"
      for f in frames do
        let p := f.poses[i]!
        for v in st.profile do
          h.putStrLn (vline (p.toWorld v) (f.beat * st.zPerBeat))
      for j in [0:nf - 1] do
        for q in [0:k] do
          let a := base + j * k + q
          let b := base + j * k + (q + 1) % k
          h.putStrLn s!"f {a} {b} {b + k} {a + k}"
      let bottom := (List.range k).reverse.map fun q => toString (base + q)
      let top := (List.range k).map fun q => toString (base + (nf - 1) * k + q)
      h.putStrLn ("f " ++ " ".intercalate bottom)
      h.putStrLn ("f " ++ " ".intercalate top)
      base := base + nf * k
    h.putStrLn "o arms"
    h.putStrLn "usemtl arm"
    for j in [0:nf] do
      if j % st.armEvery == 0 then
        let f := frames[j]!
        let z := f.beat * st.zPerBeat
        let poseOf := fun (d : Dancer) => f.poses[d.index]!
        for c in f.contacts do
          let a := handPoint st (poseOf c.dancer) c.hand
          let b := targetPoint st poseOf c.target
          let u := b - a
          if u.norm > 1e-6 then
            let nv := u.normalize.perp.scale (st.armWidth / 2)
            let dz := st.armWidth / 2
            for e in [a, b] do
              h.putStrLn (vline (e - nv) (z - dz))
              h.putStrLn (vline (e + nv) (z - dz))
              h.putStrLn (vline (e + nv) (z + dz))
              h.putStrLn (vline (e - nv) (z + dz))
            let quads : List (List Nat) :=
              [[0, 3, 2, 1], [4, 5, 6, 7], [0, 1, 5, 4], [1, 2, 6, 5], [2, 3, 7, 6], [3, 0, 4, 7]]
            for qd in quads do
              h.putStrLn ("f " ++ " ".intercalate (qd.map fun o => toString (base + o)))
            base := base + 8

end Contra
