"""Krok 1: zjednoduší tvar z TripoSG a rozbalí ho do textury.

Spouští ho tools/build_squirrel_model.sh.
Osy předlohy: x dopředu (čumák), y nahoru, z k divákovi (pravý bok). V Blenderu se veverka dívá na -Y.
"""
import math
import sys
from pathlib import Path

import bpy
import numpy as np

SHAPE, WORK = Path(sys.argv[-2]), Path(sys.argv[-1])
FACES, UV_ANGLE = 12000, 45

bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=str(SHAPE))
body = next(o for o in bpy.context.scene.objects if o.type == "MESH")
bpy.context.view_layer.objects.active = body
body.select_set(True)
body.data.transform(body.matrix_world)
body.matrix_world.identity()
points = np.array([v.co for v in body.data.vertices])
points -= (points.min(0) + points.max(0)) / 2
# Import z glTF dal (x, -z, y), model pro hru se má dívat dopředu na +z.
x, y, z = points[:, 0], points[:, 2], -points[:, 1]
body.data.vertices.foreach_set("co", np.stack([-z, -x, y], -1).ravel())
bpy.ops.object.mode_set(mode="EDIT")
bpy.ops.mesh.select_all(action="SELECT")
bpy.ops.mesh.remove_doubles(threshold=0.0005)
bpy.ops.object.mode_set(mode="OBJECT")
for kind, settings in (
    ("SMOOTH", {"factor": 0.5, "iterations": 6}),
    ("DECIMATE", {"ratio": FACES / len(body.data.polygons)}),
):
    modifier = body.modifiers.new(kind, kind)
    for key, value in settings.items():
        setattr(modifier, key, value)
    bpy.ops.object.modifier_apply(modifier=modifier.name)
bpy.ops.object.mode_set(mode="EDIT")
bpy.ops.mesh.select_all(action="SELECT")
bpy.ops.mesh.normals_make_consistent(inside=False)
bpy.ops.object.mode_set(mode="OBJECT")
bpy.ops.object.shade_smooth()
while body.data.uv_layers:
    body.data.uv_layers.remove(body.data.uv_layers[0])
bpy.ops.object.mode_set(mode="EDIT")
bpy.ops.mesh.select_all(action="SELECT")
bpy.ops.uv.smart_project(angle_limit=math.radians(UV_ANGLE), island_margin=0.004)
bpy.ops.object.mode_set(mode="OBJECT")
mesh = body.data
mesh.calc_loop_triangles()
back = lambda a: np.stack([-a[:, 1], a[:, 2], -a[:, 0]], -1)
np.savez(
    WORK / "mesh.npz",
    points=back(np.array([v.co for v in mesh.vertices])),
    normals=back(np.array([v.normal for v in mesh.vertices])),
    uv=np.array([loop.uv for loop in mesh.uv_layers.active.data]),
    loops=np.array([t.loops for t in mesh.loop_triangles]),
    corners=np.array([t.vertices for t in mesh.loop_triangles]),
)
body.name = mesh.name = "squirrel"
mesh.materials.clear()
bpy.ops.wm.save_as_mainfile(filepath=str(WORK / "mesh.blend"))
print("TROJÚHELNÍKŮ", len(mesh.loop_triangles))
