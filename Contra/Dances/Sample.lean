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

/-- Sample dances by command-line name. -/
def all : List (String × Dance) := [("hey", heyAllemande), ("chain-star", chainStar)]

end Contra.Dances
