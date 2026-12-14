# Design

## Goals

1. **Sculpture**: plot dancers' positions over time as 3D forms, time going up.
2. **Search**: find dances with particular properties (for example low jerk).

Proofs are optional. The code is written so they are possible later, but it does
not depend on Mathlib.

## Model

**Dancers** are `(couple, role)`. Inside a minor set `couple` is local (0 = 1s,
1 = 2s, …), so triple minor (0–2) and squares (0–3) use the same type. In a
whole set it is a global id.

**Pose** = floor position + facing angle. Facing is *unwrapped* (never reduced
mod 2π), so its total change is the dancer's spin. `nearestAngle` keeps it
continuous when a figure asks for a target direction.

**Hands** are `Contact`s: a dancer's hand on another dancer's hand, shoulder or
back. Figures report which contacts are held at each beat.

**Figures** (`Contra.Figure`) turn the starting poses of a group into a
`Segment`: each moved dancer's pose over the figure's beats, plus contacts.
Figures derive their end positions from where people start (for example a swing
opens out onto the two spots the pair started on, lark on the left), rather than
from a fixed grid, so they work in any formation that makes geometric sense.
`Figure.par` runs figures for different dancers at the same time.

**Dance** = formation + list of `(part, figure)` steps. `Timeline.run` lays them
out in time. `Dance.checkDupleImproper` checks one time through progresses
correctly.

**Whole set**: `simulateDupleImproper` runs a duple-minor dance for many times
through, including neutral couples at the ends, who cross over when they switch
between 1s and 2s. Triple minor and squares will need their own versions of this
(it is the only duple-specific piece apart from the formation itself).

## Sculpture export

`writeObj` sweeps a pointed pentagonal cross-section along each dancer's path,
turned to their facing, so the twist of the solid shows spin. Contacts become
thin struts between the solids (which would also help hold a 3D print
together). OBJ is written Y-up for Blender: floor `(x, y)` at beat `t` appears in
Blender as `(x, y, t · zPerBeat)`.

## Motion and jerk

Every motion currently uses the Flash–Hogan minimum-jerk rest-to-rest profile
`10s³ − 15s⁴ + 6s⁵` within each piece (`ease`). So dancers come to rest between
pieces, which is smooth but unrealistic.

Plan:

- **Smoothing**: treat each figure's poses at chosen beats as via-points, and
  fit the curve that minimizes ∫‖x‴‖² through all of them. That curve is a
  quintic spline (C⁴ at the via-points). The dance repeats with a shift, so
  the boundary conditions are periodic up to the progression, which gives a
  cyclic banded linear system.
- **Cost**: raw jerk is dominated by swings (steady circular motion has jerk
  rω³, roughly 90 m/s³ for a buzz swing versus about 10 m/s³ for walking
  across the set), so minimizing it mostly removes swings. Better candidates:
  *excess jerk* (the jerk added by joining figures, relative to each figure's
  own motion) or jerk measured in the co-moving frame of a swing or star.
- Facing gets the same treatment (angular jerk).

## Data files

Figures and dances live in `data/` (see `data/README.md`):

- `figures.toml` maps figure names to a motion model written in Lean
  (`kind`), a usual length, tuning numbers and a caller's template. Several
  names can share a kind with different numbers.
- `dances/*.dance` is a line-per-figure format meant for transcribing:
  `[PART] [BEATS] FIGURE [key=value ...]`, with `key: value` header lines. The
  formation is named in the header, and the loader checks the result (phrase
  lengths, figure preconditions, progression).

No standard machine-readable format for contra choreography seems to exist.
The Caller's Box (ibiblio.org/contradance/thecallersbox) has per-dance JSON
exports in a caller-oriented notation; an importer would map its figure names
onto ours.

The caller's words come from the templates: `contra` prints a calling card,
and writes `<dance>.calls.tsv` (beat, height, part, call) next to the OBJ,
which `scripts/obj_to_blend.py` turns into text labels beside the sculpture.
Calls are timed at the start of each figure; real callers prompt a few beats
ahead.

## Search (planned)

Search the symbolic level: from the current formation, try the figures whose
preconditions hold; prune on phrase alignment and reachability of the
progression; score with the kinematic cost.
