"""Krok 3: přidá kostru a uloží model pro hru.

Spouští ho tools/build_squirrel_model.sh, pohyby kostry dělá world/squirrel_body.gd.
"""
import sys
from pathlib import Path

import bpy
import numpy as np
from mathutils import Vector

WORK, OUTPUT = Path(sys.argv[-2]), Path(sys.argv[-1])
# Začátek a konec kosti: x dopředu, y nahoru, z k pravému boku.
BONES = {
    "body": ((-0.08, -0.12, 0), (0.24, -0.13, 0), None),
    "chest": ((0.24, -0.13, 0), (0.52, -0.1, 0), "body"),
    "head": ((0.55, -0.07, 0), (0.85, 0.02, 0), "chest"),
    "arm_l": ((0.52, -0.2, -0.12), (0.78, -0.46, -0.18), "chest"),
    "arm_r": ((0.52, -0.22, 0.12), (0.79, -0.49, 0.15), "chest"),
    "leg_l": ((0.06, -0.22, -0.12), (-0.08, -0.37, -0.16), "body"),
    "foot_l": ((-0.08, -0.37, -0.16), (-0.18, -0.5, -0.2), "leg_l"),
    "leg_r": ((0.04, -0.2, 0.12), (-0.14, -0.29, 0.17), "body"),
    "foot_r": ((-0.14, -0.29, 0.17), (-0.28, -0.44, 0.2), "leg_r"),
    "tail_1": ((-0.14, -0.03, 0), (-0.3, 0.16, 0), "body"),
    "tail_2": ((-0.3, 0.16, 0), (-0.46, 0.34, 0), "tail_1"),
    "tail_3": ((-0.46, 0.34, 0), (-0.68, 0.35, 0), "tail_2"),
    "tail_4": ((-0.68, 0.35, 0), (-0.93, 0.28, 0), "tail_3"),
}
place = lambda p: Vector((-p[2], -p[0], p[1]))


def smooth(low, high, value):
    t = np.clip((value - low) / (high - low), 0, 1)
    return t * t * (3 - 2 * t)


def main():
    bpy.ops.wm.open_mainfile(filepath=str(WORK / "mesh.blend"))
    body = bpy.data.objects["squirrel"]
    rig = bpy.data.objects.new("skeleton", bpy.data.armatures.new("skeleton"))
    bpy.context.scene.collection.objects.link(rig)
    bpy.context.view_layer.objects.active = rig
    bpy.ops.object.mode_set(mode="EDIT")
    for name, (head, tail, parent) in BONES.items():
        bone = rig.data.edit_bones.new(name)
        bone.head, bone.tail = place(head), place(tail)
        bone.parent = rig.data.edit_bones[parent] if parent else None
    bpy.ops.object.mode_set(mode="OBJECT")
    bpy.ops.object.select_all(action="DESELECT")
    body.select_set(True)
    rig.select_set(True)
    bpy.context.view_layer.objects.active = rig
    bpy.ops.object.parent_set(type="ARMATURE_AUTO")

    mesh, names = body.data, list(BONES)
    weights = np.zeros((len(mesh.vertices), len(names)))
    group_name = {group.index: names.index(group.name) for group in body.vertex_groups}
    for vertex in mesh.vertices:
        for item in vertex.groups:
            weights[vertex.index, group_name[item.group]] = item.weight
    print("BEZ VAH", int((weights.sum(1) < 0.01).sum()), "z", len(weights))
    points = np.array([v.co for v in mesh.vertices])
    x, y = -points[:, 1], points[:, 2]
    # Ocas drží jen na svých kostech a jen tam, kde opravdu je: hlava, hruď ani nohy s ním nehnou.
    along = np.stack([x + 0.14, y + 0.03], -1) @ np.array([-0.644, 0.765])
    share = smooth(-0.03, 0.09, along) * (x < 0) * (y > -0.12)
    tail = [names.index(f"tail_{i}") for i in (1, 2, 3, 4)]
    centers = np.array([[BONES[f"tail_{i}"][0][k] for k in (0, 1)] for i in (1, 2, 3, 4)] + [(-0.93, 0.28)])
    where = np.zeros(len(points))
    best = np.full(len(points), 9.0)
    for i in range(4):
        a, b = centers[i], centers[i + 1]
        t = np.clip(((np.stack([x, y], -1) - a) @ (b - a)) / ((b - a) @ (b - a)), 0, 1)
        far = np.linalg.norm(np.stack([x, y], -1) - a - t[:, None] * (b - a), axis=1)
        where = np.where(far < best, i + t, where)
        best = np.minimum(best, far)
    # Kost i drží úsek i až i+1, na kloubech se plynule střídají.
    chain = np.stack([np.clip(1 - np.abs(where - i - 0.5), 0, 1) for i in range(4)], -1)
    chain[:, 0] = np.where(where < 0.5, 1, chain[:, 0])
    chain[:, 3] = np.where(where > 3.5, 1, chain[:, 3])
    chain /= chain.sum(1, keepdims=True)
    rest = weights.copy()
    rest[:, tail] = 0
    lost = rest.sum(1) < 1e-4
    rest[lost, names.index("body")] = 1
    rest /= rest.sum(1, keepdims=True)
    weights = rest * (1 - share)[:, None]
    weights[:, tail] = chain * share[:, None]
    # Godot bere čtyři kosti na bod.
    weakest = np.sort(weights, axis=1)[:, -4][:, None]
    weights = np.where(weights >= np.maximum(weakest, 0.004), weights, 0)
    weights /= weights.sum(1, keepdims=True)
    body.vertex_groups.clear()
    for i, name in enumerate(names):
        group = body.vertex_groups.new(name=name)
        for vertex in np.nonzero(weights[:, i])[0]:
            group.add([int(vertex)], float(weights[vertex, i]), "REPLACE")
    is_tail = weights[:, tail].sum(1) > 0.5
    others = [names.index(n) for n in ("head", "chest", "arm_l", "arm_r")]
    print("OCAS", int(is_tail.sum()), "bodů, největší vliv hlavy a hrudi:", weights[is_tail][:, others].max().round(4))
    print("HLAVA", "největší vliv ocasu:", weights[weights[:, names.index("head")] > 0.5][:, tail].max().round(4))

    mesh.materials.clear()
    bpy.ops.export_scene.gltf(filepath=str(OUTPUT / "squirrel_model.glb"), export_format="GLB", export_animations=False)
    print("HOTOVO")


main()
