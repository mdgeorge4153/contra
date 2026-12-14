"""Convert a contra OBJ sculpture into a ready-to-open .blend file.

Usage:
    blender -b --python scripts/obj_to_blend.py -- IN.obj OUT.blend [PREVIEW.png]

Imports the OBJ (time runs up Blender's Z axis), adds the caller's calls as
text labels if IN.calls.tsv exists, adds a sun and a camera framing the
sculpture, and saves OUT.blend. If PREVIEW.png is given, also
renders a quick CPU preview to that path.
"""
import csv
import math
import os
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

# The calls, if `contra` wrote them next to the OBJ: one text label per call,
# at the height where its figure starts, standing just past the top of the set
# and facing the camera's side.
calls_path = os.path.splitext(src)[0] + ".calls.tsv"
labels = []
if os.path.exists(calls_path):
    corners = [o.matrix_world @ Vector(c) for o in meshes for c in o.bound_box]
    top_y = max(c.y for c in corners)
    ink = bpy.data.materials.new("call")
    ink.diffuse_color = (0.05, 0.05, 0.05, 1)
    size = 0.6
    with open(calls_path) as f:
        rows = list(csv.DictReader(f, delimiter="\t"))
    # Calls that start too close together to read share one line.
    lines = []  # [z, part, text]
    for row in rows:
        z = float(row["z"])
        if lines and z - lines[-1][0] < 1.2 * size:
            part = "" if row["part"] == lines[-1][1] else f"{row['part']}  "
            lines[-1][2] += f" · {part}{row['call']}"
            lines[-1][1] = row["part"]
        else:
            lines.append([z, row["part"], f"{row['part']}  {row['call']}"])
    for i, (z, _, text) in enumerate(lines):
        curve = bpy.data.curves.new(f"call {i}", type="FONT")
        curve.body = text
        curve.size = size
        curve.extrude = 0.02
        curve.materials.append(ink)
        label = bpy.data.objects.new(f"call {i}: {text}", curve)
        label.location = (0, top_y + 2.0, z)
        label.rotation_euler = (math.radians(90), 0, math.radians(90))
        scene.collection.objects.link(label)
        labels.append(label)
    bpy.context.view_layer.update()

# Bounding box of the whole sculpture (and labels), in world coordinates.
corners = [o.matrix_world @ Vector(c) for o in meshes + labels for c in o.bound_box]
lo = Vector(min(c[i] for c in corners) for i in range(3))
hi = Vector(max(c[i] for c in corners) for i in range(3))
center = (lo + hi) / 2
size = max(hi - lo)

sun = bpy.data.objects.new("Sun", bpy.data.lights.new("Sun", type="SUN"))
sun.data.energy = 3
sun.rotation_euler = (math.radians(50), 0, math.radians(30))
scene.collection.objects.link(sun)

# Look at the long side of the set (along Y), slightly from above and to one side.
ext = hi - lo
wide = ext.y >= ext.z
scene.render.resolution_x, scene.render.resolution_y = (1600, 1000) if wide else (1000, 1400)
cam = bpy.data.objects.new("Camera", bpy.data.cameras.new("Camera"))
scene.collection.objects.link(cam)
scene.camera = cam
cam.data.sensor_fit = "AUTO"
fov = cam.data.angle  # along the longer image side
aspect = scene.render.resolution_x / scene.render.resolution_y
need_h = max(ext.y, ext.z * aspect) if wide else max(ext.z, ext.y / aspect)
dist = 0.55 * need_h / math.tan(fov / 2) + ext.x
direction = Vector((1.0, -0.35, 0.25)).normalized()
cam.location = center + direction * dist
cam.rotation_euler = (center - cam.location).to_track_quat("-Z", "Y").to_euler()
cam.data.clip_end = dist * 4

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
    scene.render.filepath = preview
    bpy.ops.render.render(write_still=True)
    print(f"rendered {preview}")
