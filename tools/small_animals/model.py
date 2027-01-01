"""Krok 1: slije díly z plan.py do jednoho povrchu, přidá vousky, kostru a uloží model pro hru.

Spouští ho tools/build_small_animals.sh v Blenderu.
"""
import math
import sys
from pathlib import Path

import bpy
import numpy as np
import openvdb
from mathutils import Vector

sys.path.insert(0, str(Path(__file__).parent))
from beetles import BEETLES
from plan import ANIMALS
from worm import worm

NAME, WORK, OUTPUT = sys.argv[-3], Path(sys.argv[-2]), Path(sys.argv[-1])
PLAN = (ANIMALS | BEETLES | {"worm": worm})[NAME]()
# Horní proužek textury je volný, berou si z něj barvu vousky.
HAIR_STRIP = 0.96
place = lambda p: (p[0], -p[2], p[1])


def turn_of(tilt):
    x, y, z = (math.radians(v) for v in tilt)
    rx = np.array([[1, 0, 0], [0, math.cos(x), -math.sin(x)], [0, math.sin(x), math.cos(x)]])
    ry = np.array([[math.cos(y), 0, math.sin(y)], [0, 1, 0], [-math.sin(y), 0, math.cos(y)]])
    rz = np.array([[math.cos(z), -math.sin(z), 0], [math.sin(z), math.cos(z), 0], [0, 0, 1]])
    return ry @ rx @ rz


def distance(part, points):
    if part["kind"] == "tube":
        a, b = np.array(part["a"], float), np.array(part["b"], float)
        share = np.clip((points - a) @ (b - a) / ((b - a) @ (b - a)), 0, 1)
        return np.linalg.norm(points - a - share[:, None] * (b - a), axis=1) - (part["r"][0] + share * (part["r"][1] - part["r"][0]))
    inside = (points - np.array(part["a"], float)) @ turn_of(part["tilt"])
    radii = np.array(part["r"], float)
    k0 = np.linalg.norm(inside / radii, axis=1)
    k1 = np.linalg.norm(inside / radii**2, axis=1)
    return np.where(k0 < 1e-6, -radii.min(), k0 * (k0 - 1) / np.maximum(k1, 1e-9))


def joined(first, second, blend):
    """Dva díly s oblým přechodem."""
    h = np.maximum(blend - np.abs(first - second), 0) / blend
    return np.minimum(first, second) - h * h * blend / 4


def surface(points):
    """Vzdálenost od povrchu, díly do sebe plynule přecházejí."""
    whole = None
    for part in PLAN["parts"]:
        d, k = distance(part, points), part["blend"]
        if whole is None:
            whole = d
            continue
        whole = joined(whole, d, k)
    return np.maximum(whole, PLAN["floor"] - points[:, 1])


def build_surface():
    spots = np.array([p[key] for p in PLAN["parts"] for key in ("a", "b") if key in p], float)
    size = PLAN["voxel"]
    low, high = spots.min(0) - 0.5, spots.max(0) + 0.5
    low[1] = -0.06
    shape = np.ceil((high - low) / size).astype(int)
    field = np.full(shape, 9.0, np.float32)
    axes = [low[i] + size * np.arange(shape[i]) for i in range(3)]
    for part in PLAN["parts"]:
        # Díl mění jen svoje okolí, jinde se nepočítá.
        ends = np.array([part["a"], part.get("b", part["a"])], float)
        reach = max(part["r"]) + part["blend"] + 5 * size
        box = tuple(
            slice(*np.searchsorted(axis, (ends[:, i].min() - reach, ends[:, i].max() + reach))) for i, axis in enumerate(axes)
        )
        spots = np.stack(np.meshgrid(*(axis[cut] for axis, cut in zip(axes, box)), indexing="ij"), -1)
        near = distance(part, spots.reshape(-1, 3)).reshape(spots.shape[:3])
        field[box] = joined(field[box], near, part["blend"])
    field = np.maximum(field, (PLAN["floor"] - axes[1])[None, :, None])
    grid = openvdb.FloatGrid()
    grid.background = 4.0
    grid.copyFromArray(np.clip(field / size, -4, 4))
    points, quads = grid.convertToQuads(isovalue=0.0)
    points = low + points * size
    mesh = bpy.data.meshes.new(NAME)
    mesh.from_pydata([place(p) for p in points], [], quads.tolist())
    body = bpy.data.objects.new(NAME, mesh)
    bpy.context.scene.collection.objects.link(body)
    bpy.context.view_layer.objects.active = body
    body.select_set(True)
    modifier = body.modifiers.new("fewer", "DECIMATE")
    modifier.ratio = PLAN["faces"] / (2 * len(quads))
    bpy.ops.object.modifier_apply(modifier=modifier.name)
    bpy.ops.object.mode_set(mode="EDIT")
    bpy.ops.mesh.select_all(action="SELECT")
    bpy.ops.mesh.quads_convert_to_tris()
    bpy.ops.mesh.normals_make_consistent(inside=False)
    bpy.ops.object.mode_set(mode="OBJECT")
    return body


def points_of(mesh):
    points = np.array([v.co for v in mesh.vertices])
    return np.stack([points[:, 0], points[:, 2], -points[:, 1]], -1)


def slope(points, step=0.004):
    """Kolmice k povrchu."""
    ways = [surface(points + step * axis) - surface(points - step * axis) for axis in np.eye(3)]
    way = np.stack(ways, -1)
    return way / (np.linalg.norm(way, axis=1, keepdims=True) + 1e-9)


def shares(points, key, sharpness):
    """Kolik z každého místa patří kosti nebo barvě."""
    names = list(PLAN["bones"]) if key == "bone" else sorted({p[key] for p in PLAN["parts"]})
    nearest = np.full((len(points), len(names)), 9.0)
    for part in PLAN["parts"]:
        i = names.index(part[key])
        nearest[:, i] = np.minimum(nearest[:, i], distance(part, points))
    weights = np.exp(-(nearest - nearest.min(1, keepdims=True)) / sharpness)
    if key == "bone":
        # Godot bere čtyři kosti na bod.
        weights[weights < np.maximum(np.sort(weights, 1)[:, -4][:, None], 0.03)] = 0
    return names, weights / weights.sum(1, keepdims=True)


def unwrap(body, points, weights, names):
    """Hlava se před rozbalením nafoukne, aby v textuře dostala víc místa, a pak se vrátí."""
    bones, middle, times = PLAN["boost"]
    share = weights[:, [names.index(b) for b in bones]].sum(1)[:, None]
    big = points + (times - 1) * share * (points - np.array(middle))
    mesh = body.data
    mesh.vertices.foreach_set("co", np.array([place(p) for p in big]).ravel())
    bpy.ops.object.mode_set(mode="EDIT")
    bpy.ops.mesh.select_all(action="SELECT")
    bpy.ops.uv.smart_project(angle_limit=math.radians(66), island_margin=0.004)
    bpy.ops.object.mode_set(mode="OBJECT")
    mesh.vertices.foreach_set("co", np.array([place(p) for p in points]).ravel())
    layer = mesh.uv_layers.active.data
    uv = np.array([loop.uv for loop in layer])
    uv[:, 1] *= HAIR_STRIP - 0.01
    layer.foreach_set("uv", uv.ravel())
    return uv


def add_whiskers(mesh, points, weights):
    """Každý vousek je tenký trojboký jehlan."""
    places = [tuple(v.co) for v in mesh.vertices]
    faces = [tuple(f.vertices) for f in mesh.polygons]
    uv = [tuple(loop.uv) for loop in mesh.uv_layers.active.data]
    for x, y, z, *way in PLAN["whiskers"]:
        root = points[np.argmin(np.linalg.norm(points - (x, y, z), axis=1))]
        owner = weights[[np.argmin(np.linalg.norm(points - root, axis=1))]]
        aside = np.cross(way, (0, 1, 0)) / np.linalg.norm(np.cross(way, (0, 1, 0)))
        other = np.cross(way, aside) / np.linalg.norm(way)
        first = len(places)
        for i in range(3):
            turn = math.tau * i / 3
            places.append(place(root + 0.005 * (math.cos(turn) * aside + math.sin(turn) * other)))
            faces.append((first + i, first + (i + 1) % 3, first + 3))
            uv += [(0.5, 0.982)] * 3
        places.append(place(root + way))
        weights = np.concatenate([weights, np.repeat(owner, 4, axis=0)])
    whole = bpy.data.meshes.new(NAME)
    whole.from_pydata(places, [], faces)
    whole.uv_layers.new(name="UVMap").data.foreach_set("uv", np.array(uv).ravel())
    whole.shade_smooth()
    return whole, weights


def add_rig():
    rig = bpy.data.objects.new("skeleton", bpy.data.armatures.new("skeleton"))
    bpy.context.scene.collection.objects.link(rig)
    bpy.ops.object.select_all(action="DESELECT")
    bpy.context.view_layer.objects.active = rig
    bpy.ops.object.mode_set(mode="EDIT")
    for name, (start, end, parent) in PLAN["bones"].items():
        bone = rig.data.edit_bones.new(name)
        bone.head, bone.tail = place(start), place(end)
        bone.align_roll(Vector((1, 0, 0)).cross(bone.vector))
        bone.parent = rig.data.edit_bones[parent] if parent else None
    bpy.ops.object.mode_set(mode="OBJECT")
    return rig


def main():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    body = build_surface()
    mesh = body.data
    points = points_of(mesh)
    normals = slope(points)
    names, weights = shares(points, "bone", 0.022)
    uv = unwrap(body, points, weights, names)
    corners = np.array([tuple(f.vertices) for f in mesh.polygons])
    kinds, paint = shares(points, "paint", 0.004)
    # Jak moc je místo schované mezi ostatními díly.
    open_air = np.mean([np.clip(surface(points + normals * far) / far, 0, 1) for far in (0.04, 0.1, 0.2)], axis=0)
    np.savez(
        WORK / "model.npz", points=points, normals=normals, paint=paint, kinds=kinds, open_air=open_air,
        uv=uv, loops=np.arange(len(corners) * 3).reshape(-1, 3), corners=corners,
    )
    body.data, weights = add_whiskers(mesh, points, weights)
    rig = add_rig()
    body.parent = rig
    body.modifiers.new("skeleton", "ARMATURE").object = rig
    for i, name in enumerate(names):
        group = body.vertex_groups.new(name=name)
        for vertex in np.nonzero(weights[:, i])[0]:
            group.add([int(vertex)], float(weights[vertex, i]), "REPLACE")
    bpy.ops.export_scene.gltf(filepath=str(OUTPUT / f"{NAME}_model.glb"), export_format="GLB", export_animations=False)
    print("TROJÚHELNÍKŮ", NAME, len(body.data.polygons), "ROZMĚRY", np.ptp(points, axis=0).round(2))


main()
