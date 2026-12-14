# contra

A Lean 4 library for reasoning about contra dances: simulating dancers'
positions, facing (spin) and hand contacts over time, exporting the paths
as 3D sculptures (time going up), and eventually searching for dances with
particular properties.

See [docs/DESIGN.md](docs/DESIGN.md).

## Making a sculpture

```
lake build
.lake/build/bin/contra out/sample.obj 6 3     # OBJ file, 6 couples, 3 times through
blender -b --python scripts/obj_to_blend.py -- out/sample.obj out/sample.blend [preview.png]
```

Open `out/sample.blend` with File → Open (or double-click it). Alternatively,
import the `.obj` directly with File → Import → Wavefront (.obj); File → Open
only reads `.blend` files. On macOS, `blender` is
`/Applications/Blender.app/Contents/MacOS/Blender`.
