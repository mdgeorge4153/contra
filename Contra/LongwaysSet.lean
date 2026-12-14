import Contra.Dance
import Contra.Figures

/-!
# Simulating a whole longways set

Runs a duple-minor dance many times through a set of `couples` couples,
including the neutral couples waiting out at the ends, who cross over when
they change between being 1s and 2s.
-/

namespace Contra

structure SetConfig where
  couples : Nat := 6
  cycles : Nat := 3
  geom : SetGeom := {}
  samplesPerBeat : Nat := 4

/-- Index of a global dancer in a `Frame`. -/
def Dancer.index (d : Dancer) : Nat := 2 * d.couple + (if d.role == .lark then 0 else 1)

def Dancer.ofIndex (i : Nat) : Dancer := ⟨i / 2, if i % 2 == 0 then .lark else .robin⟩

/-- Everyone's pose, and the hand contacts, at one moment. -/
structure Frame where
  beat : Float
  /-- Indexed by `Dancer.index`. -/
  poses : Array Pose
  contacts : List Contact
deriving Inhabited

/-- A group dancing together for one time through: a minor set or a neutral
couple. Its timeline uses local dancer ids and local `y`. -/
private structure Actor where
  timeline : Timeline
  toGlobal : Dancer → Dancer
  toLocal : Dancer → Dancer
  yOffset : Float
  members : List Dancer

def simulateDupleImproper (dance : Dance) (cfg : SetConfig) : Except String (Array Frame) := do
  if dance.formation.couplesPerSet != 2 then throw "not a duple minor dance"
  let n := cfg.couples
  let g := cfg.geom
  let B := dance.beats
  let figs := dance.steps.map (·.figure)
  let spb := cfg.samplesPerBeat.toFloat
  let mut places : Array Nat := Array.range n
  -- Whether each couple is currently crossed over as 1s.
  let mut ones : Array Bool := (Array.range n).map (· % 2 == 0)
  let mut poses : Array Pose := (Array.range (2 * n)).map fun i =>
    let d := Dancer.ofIndex i
    dupleImproperPose g d.couple (d.couple % 2 == 0) d.role
  let mut frames : Array Frame := #[]
  for k in [0:cfg.cycles] do
    let mut coupleAt : Array Nat := Array.replicate n 0
    for c in [0:n] do
      coupleAt := coupleAt.set! places[c]! c
    let mut actors : Array Actor := #[]
    let mut dancing : Array Bool := Array.replicate n false
    let mut p := k % 2
    while p + 1 < n do
      let top := coupleAt[p]!
      let bot := coupleAt[p + 1]!
      let y0 := -(p.toFloat * g.along)
      let toGlobal := fun (d : Dancer) => { d with couple := if d.couple == 0 then top else bot }
      let toLocal := fun (d : Dancer) => { d with couple := if d.couple == top then 0 else 1 }
      let members : List Dancer := [⟨top, .lark⟩, ⟨top, .robin⟩, ⟨bot, .lark⟩, ⟨bot, .robin⟩]
      let start := members.map fun d => (toLocal d, poses[d.index]!.shiftY (-y0))
      let tl ← (Timeline.run figs start).mapError fun e => s!"time {k + 1}, place {p}: {e}"
      actors := actors.push { timeline := tl, toGlobal, toLocal, yOffset := y0, members }
      dancing := (dancing.set! top true).set! bot true
      places := (places.set! top (p + 1)).set! bot p
      ones := (ones.set! top true).set! bot false
      p := p + 2
    for c in [0:n] do
      if !dancing[c]! then
        let nextOnes := places[c]! % 2 == (k + 1) % 2
        let finish : Vec2 := if nextOnes then ⟨0, -1⟩ else ⟨0, 1⟩
        let members : List Dancer := [⟨c, .lark⟩, ⟨c, .robin⟩]
        let toLocal := fun (d : Dancer) => { d with couple := 0 }
        let toGlobal := fun (d : Dancer) => { d with couple := c }
        let start := members.map fun d => (toLocal d, poses[d.index]!)
        let tl ← Timeline.run [Figures.neutral B (nextOnes != ones[c]!) finish] start
        actors := actors.push { timeline := tl, toGlobal, toLocal, yOffset := 0, members }
        ones := ones.set! c nextOnes
    let samples := (B * spb).round.toUInt64.toNat + (if k + 1 == cfg.cycles then 1 else 0)
    for j in [0:samples] do
      let t := j.toFloat / spb
      let mut fp : Array Pose := Array.replicate (2 * n) default
      let mut cs : List Contact := []
      for a in actors do
        for d in a.members do
          let lp := (a.timeline.poseAt (a.toLocal d) t).getD default
          fp := fp.set! d.index (lp.shiftY a.yOffset)
        cs := cs ++ (a.timeline.contactsAt t).map (·.mapDancers a.toGlobal)
      frames := frames.push { beat := k.toFloat * B + t, poses := fp, contacts := cs }
    for a in actors do
      for d in a.members do
        let lp := (a.timeline.endPoses.pose? (a.toLocal d)).getD default
        poses := poses.set! d.index (lp.shiftY a.yOffset)
  pure frames

end Contra
