import Contra.Dance
import Contra.Figures

/-!
# Sample dances

Plain duple improper dances made of standard figures, written to exercise the
library. They are not transcriptions of any published dances.
-/

namespace Contra.Dances
open Figures

private def L1 : Dancer := ⟨0, .lark⟩
private def R1 : Dancer := ⟨0, .robin⟩
private def L2 : Dancer := ⟨1, .lark⟩
private def R2 : Dancer := ⟨1, .robin⟩

def chainStar : Dance where
  name := "Chain and star (test dance)"
  formation := dupleImproper
  steps := [
    ⟨"A1", (balance L1 R2).par (balance L2 R1)⟩,
    ⟨"A1", (swing L1 R2 12).par (swing L2 R1 12)⟩,
    ⟨"A2", longLines⟩,
    ⟨"A2", circleLeft 3⟩,
    ⟨"B1", (balance L1 R1).par (balance L2 R2)⟩,
    ⟨"B1", (swing L1 R1 12).par (swing L2 R2 12)⟩,
    ⟨"B2", chain .robin⟩,
    ⟨"B2", star .left 1 7⟩,
    ⟨"B2", faceAlongLine 1⟩
  ]

def heyAllemande : Dance where
  name := "Hey and allemande (test dance)"
  formation := dupleImproper
  steps := [
    ⟨"A1", (balance L1 R2).par (balance L2 R1)⟩,
    ⟨"A1", (swing L1 R2 12).par (swing L2 R1 12)⟩,
    ⟨"A2", chain .robin⟩,
    ⟨"A2", hey .robin .right 0.5 8⟩,
    ⟨"B1", (balance L1 R1).par (balance L2 R2)⟩,
    ⟨"B1", (swing L1 R1 12).par (swing L2 R2 12)⟩,
    ⟨"B2", allemande L1 L2 .left 1.5⟩,
    ⟨"B2", longLines 7⟩,
    ⟨"B2", faceAlongLine 1⟩
  ]

/-- Uses every figure implemented so far. Positions, with the 1s starting at the
top (NE = lark 1, NW = robin 1):

* A1: long lines; larks (on a diagonal) allemande left 1½ and swap, leaving
  partners side by side.
* A2: partner balance and swing, ending lark on the left, facing across.
* B1: robins chain; robins start a half hey, which sends everyone to the
  opposite corner: now the 1s are one place down, the 2s one place up.
* B2: circle left half way and star left half way cancel out; face new
  neighbors. -/
def sampler : Dance where
  name := "Sampler (test dance)"
  formation := dupleImproper
  steps := [
    ⟨"A1", longLines⟩,
    ⟨"A1", allemande L1 L2 .left 1.5⟩,
    ⟨"A2", (balance L1 R1).par (balance L2 R2)⟩,
    ⟨"A2", (swing L1 R1 12).par (swing L2 R2 12)⟩,
    ⟨"B1", chain .robin⟩,
    ⟨"B1", hey .robin .right 0.5 8⟩,
    ⟨"B2", circleLeft 2⟩,
    ⟨"B2", star .left 0.5 7⟩,
    ⟨"B2", faceAlongLine 1⟩
  ]

/-- Sample dances by command-line name. The first is the default. -/
def all : List (String × Dance) :=
  [("sampler", sampler), ("hey", heyAllemande), ("chain-star", chainStar)]

end Contra.Dances
