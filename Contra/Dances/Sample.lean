import Contra.Dance
import Contra.Figures

/-!
# A sample dance

A plain duple improper dance made of standard figures, written to exercise the
library. It is not a transcription of any published dance.
-/

namespace Contra.Dances
open Figures

private def L1 : Dancer := ⟨0, .lark⟩
private def R1 : Dancer := ⟨0, .robin⟩
private def L2 : Dancer := ⟨1, .lark⟩
private def R2 : Dancer := ⟨1, .robin⟩

def sample : Dance where
  name := "Sample (test dance)"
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

end Contra.Dances
