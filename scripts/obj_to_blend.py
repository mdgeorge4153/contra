"""Convert a contra OBJ sculpture into a ready-to-open .blend file.

Usage:
    blender -b --python scripts/obj_to_blend.py -- IN.obj OUT.blend [PREVIEW.png]

Imports the OBJ (time runs up Blender's Z axis), adds a sun and a camera
framing the sculpture, and saves OUT.blend. If PREVIEW.png is given, also
renders a quick CPU preview to that path.
"""
import math
import sys

import bpy
from mathutils import Vector

argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
if len(argv) < 2:
    sys.exit(__doc__)
src, dst = argv[0], argv[1]
preview = argv[2] if len(argv) > 2 else None

bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.wm.obj_import(filepath=src)
scene = bpy.context.scene
meshes = [o for o in scene.objects if o.type == "MESH"]
if not meshes:
    sys.exit(f"no meshes imported from {src}")

# Bounding box of the whole sculpture, in world coordinates.
corners = [o.matrix_world @ Vector(c) for o in meshes for c in o.bound_box]
lo = Vector(min(c[i] for c in corners) for i in range(3))
hi = Vector(max(c[i] for c in corners) for i in range(3))
center = (lo + hi) / 2
size = max(hi - lo)

sun = bpy.data.objects.new("Sun", bpy.data.lights.new("Sun", type="SUN"))
sun.data.energy = 3
sun.rotation_euler = (math.radians(50), 0, math.radians(30))
scene.collection.objects.link(sun)

cam = bpy.data.objects.new("Camera", bpy.data.cameras.new("Camera"))
scene.collection.objects.link(cam)
scene.camera = cam
cam.location = center + Vector((1.6, -1.2, 0.35)) * size
cam.rotation_euler = (center - cam.location).to_track_quat("-Z", "Y").to_euler()

world = bpy.data.worlds.new("World")
world.color = (0.8, 0.8, 0.8)
scene.world = world

# No thumbnail: rendering one needs a GPU, which headless runs may lack.
bpy.context.preferences.filepaths.file_preview_type = "NONE"
bpy.ops.wm.save_as_mainfile(filepath=dst)
print(f"saved {dst}")

if preview:
    # Cycles on the CPU works without a GPU (for example over ssh or in CI).
    scene.render.engine = "CYCLES"
    scene.cycles.device = "CPU"
    scene.cycles.samples = 32
    scene.render.resolution_x, scene.render.resolution_y = 900, 1200
    scene.render.filepath = preview
    bpy.ops.render.render(write_still=True)
    print(f"rendered {preview}")
