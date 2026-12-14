# contra

A Lean 4 library for reasoning about contra dances: simulating dancers'
positions, facing (spin) and hand contacts over time, exporting the paths
as 3D sculptures (time going up), and eventually searching for dances with
particular properties.

See [docs/DESIGN.md](docs/DESIGN.md).

## Making a sculpture

```
lake build
.lake/build/bin/contra                 # writes out/sampler.obj; --help for options
blender -b --python scripts/obj_to_blend.py -- out/sampler.obj out/sampler.blend [preview.png]
```

The vertical scale is set by `--rise`: the angle (default 30°) at which a
swinging dancer's path climbs. By default the set gets enough couples to make
the sculpture wider than it is tall.

Open `out/sampler.blend` with File → Open (or double-click it). Alternatively,
import the `.obj` directly with File → Import → Wavefront (.obj); File → Open
only reads `.blend` files. On macOS, `blender` is
`/Applications/Blender.app/Contents/MacOS/Blender`.
