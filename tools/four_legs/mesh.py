"""Krok 1: zjednoduší tvar z TripoSG a rozbalí ho do textury.

Spouští ho tools/build_four_legs_model.sh.
Osy předlohy: x dopředu (čumák), y nahoru, z k divákovi (pravý bok). V Blenderu se zvíře dívá na -Y.
"""
import math
import sys
from pathlib import Path

import bpy
import numpy as np

sys.path.insert(0, str(Path(__file__).parent))
from animals import ANIMALS
from common import head_side, project, spots_of_faces

NAME, SHAPE, WORK = sys.argv[-3], Path(sys.argv[-2]), Path(sys.argv[-1])
ANIMAL = ANIMALS[NAME]
FACES, UV_ANGLE = 12000, 66
# Obličej je vidět nejvíc, v textuře má proto víc místa.
HEAD_SCALE = 1.7
PICTURE_SIZE = 1024


def load():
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
    return body


def edit(*steps):
    bpy.ops.object.mode_set(mode="EDIT")
    bpy.ops.mesh.select_all(action="SELECT")
    for step in steps:
        step()
    bpy.ops.object.mode_set(mode="OBJECT")


def flatten_eyes(body):
    """Oči jsou v tvaru jen hluboké škvíry a obrázek by se v nich lámal. Vyhladí je, oko je namalované."""
    mesh = body.data
    points = np.array([v.co for v in mesh.vertices])
    points = np.stack([-points[:, 1], points[:, 2], -points[:, 0]], -1)
    side, normal = head_side(points, ANIMAL)
    near = np.where((side > 0)[:, None], points, points - 2 * side[:, None] * normal)
    u, v, _ = project(near, ANIMAL["camera"])
    middle, size, _ = ANIMAL["eye"]
    away = np.hypot(u * PICTURE_SIZE - middle[0], v * PICTURE_SIZE - middle[1]) / max(size)
    # Jen líc hlavy: na stejném místě obrázku je za okem ještě temeno a záda.
    forward = (near - [ANIMAL["head_cross"][0], 0, ANIMAL["head_cross"][1]]) @ np.array([normal[2], 0, -normal[0]])
    share = np.clip(1.7 - away, 0, 1) * (forward > ANIMAL["head_from"][1])
    group = body.vertex_groups.new(name="eyes")
    for vertex in np.nonzero(share)[0]:
        group.add([int(vertex)], float(share[vertex]), "REPLACE")
    modifier = body.modifiers.new("eyes", "SMOOTH")
    modifier.factor, modifier.iterations, modifier.vertex_group = 0.5, 150, "eyes"
    bpy.ops.object.modifier_apply(modifier=modifier.name)
    body.vertex_groups.clear()


def simplify(body):
    edit(lambda: bpy.ops.mesh.remove_doubles(threshold=0.0005))
    flatten_eyes(body)
    for kind, settings in (
        ("SMOOTH", {"factor": 0.5, "iterations": 6}),
        ("DECIMATE", {"ratio": FACES / len(body.data.polygons)}),
    ):
        modifier = body.modifiers.new(kind, kind)
        for key, value in settings.items():
            setattr(modifier, key, value)
        bpy.ops.object.modifier_apply(modifier=modifier.name)
    edit(lambda: bpy.ops.mesh.normals_make_consistent(inside=False))
    bpy.ops.object.shade_smooth()


def overlapping(mesh):
    """Trojúhelníky, které v textuře leží přes jiné: měly by jeho barvu a dělaly by tmavé tečky."""
    mesh.calc_loop_triangles()
    uv = np.array([loop.uv for loop in mesh.uv_layers.active.data])
    used, found = np.zeros((2048, 2048), bool), set()
    for face, x, y, share in spots_of_faces(uv, np.array([t.loops for t in mesh.loop_triangles]), 2048):
        inside = share.min(-1) > 0.02
        if inside.any() and used[y, x][inside].mean() > 0.1:
            found.add(mesh.loop_triangles[face].polygon_index)
        used[y[inside], x[inside]] = True
    return found


def unwrap(body):
    while body.data.uv_layers:
        body.data.uv_layers.remove(body.data.uv_layers[0])
    edit(lambda: bpy.ops.uv.smart_project(angle_limit=math.radians(UV_ANGLE), island_margin=0.004))
    for angle in (30, 5):
        wrong = overlapping(body.data)
        print("PŘES SEBE", len(wrong))
        if not wrong:
            break
        edit(lambda: bpy.ops.mesh.select_mode(type="FACE"), lambda: bpy.ops.mesh.select_all(action="DESELECT"))
        for face in body.data.polygons:
            face.select = face.index in wrong
        bpy.ops.object.mode_set(mode="EDIT")
        bpy.ops.uv.smart_project(angle_limit=math.radians(angle), island_margin=0.004)
        bpy.ops.mesh.select_all(action="SELECT")
        bpy.ops.uv.select_all(action="SELECT")
        bpy.ops.uv.average_islands_scale()
        bpy.ops.uv.pack_islands(margin=0.002, margin_method="ADD", shape_method="AABB")
        bpy.ops.object.mode_set(mode="OBJECT")
    mesh = body.data
    turn, (x, z) = math.radians(ANIMAL["head_turn"]), ANIMAL["head_cross"]
    points = np.array([v.co for v in mesh.vertices])
    along = (-points[:, 1] - x) * math.cos(turn) + (-points[:, 0] - z) * math.sin(turn)
    is_head = (along > ANIMAL["head_from"][1]) & (points[:, 2] > ANIMAL["neck_bottom"][1])
    # Zvětší se jen celé ostrůvky, které leží na hlavě.
    uv = mesh.uv_layers.active.data
    spots = np.array([loop.uv for loop in uv])
    parent = list(range(len(mesh.polygons)))

    def root(i):
        while parent[i] != i:
            parent[i] = parent[parent[i]]
            i = parent[i]
        return i

    seen = {}
    for face in mesh.polygons:
        for loop in face.loop_indices:
            key = (mesh.loops[loop].vertex_index, *spots[loop].round(5))
            if key in seen:
                parent[root(face.index)] = root(seen[key])
            seen[key] = face.index
    islands = {}
    for face in mesh.polygons:
        islands.setdefault(root(face.index), []).append(face)
    for faces in islands.values():
        if np.mean([is_head[list(face.vertices)].mean() for face in faces]) > 0.5:
            for face in faces:
                for loop in face.loop_indices:
                    uv[loop].uv = spots[loop] * HEAD_SCALE
    print("OSTRŮVKŮ", len(islands))
    edit(
        lambda: bpy.ops.uv.select_all(action="SELECT"),
        lambda: bpy.ops.uv.pack_islands(margin=0.005, margin_method="ADD", shape_method="CONCAVE"),
    )


def main():
    body = load()
    simplify(body)
    unwrap(body)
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
    body.name = mesh.name = NAME
    mesh.materials.clear()
    bpy.ops.wm.save_as_mainfile(filepath=str(WORK / "mesh.blend"))
    print("TROJÚHELNÍKŮ", len(mesh.loop_triangles))


main()
