"""Krok 2: spojí tělo do jednoho kusu, rozbalí díly do textury, přidá druhou půlku a kostru a uloží model pro hru.

Spouští ho tools/build_mother_model.sh. Levá a pravá půlka jsou zrcadlové a mají v textuře stejné místo.
"""

import math
import sys
from pathlib import Path

import bmesh
import bpy
import numpy as np

sys.path[:0] = [str(Path(__file__).parent), str(Path(__file__).parent.parent / "four_legs")]
from common import smooth
from plan import HEAD_AXIS, HEIGHT, bones

WORK, OUTPUT = Path(sys.argv[-2]), Path(sys.argv[-1])
# Trojúhelníky levé půlky těla, ostatní díly mají počet daný stavbou.
BODY_FACES = 2150
# Díly, které jsou vlevo i vpravo. Hřebínek, zobák a prostřední pírka jsou uprostřed celé.
PAIRED = ("body", "wing", "wattle", "tail", "leg")
MIDDLE = ("comb", "beak", "tail_middle")
PARTS = PAIRED + MIDDLE
# Kolikrát víc místa mají v textuře díly, na které se hráč dívá nejvíc.
TEXTURE_SCALE = {"comb": 1.2, "beak": 1.7, "wattle": 1.3, "wing": 1.15, "leg": 0.9, "tail_middle": 0.8}
HEAD_SCALE = 1.7
MARGIN = 0.006


def to_blender(p):
    return np.stack([p[:, 0], -p[:, 2], p[:, 1]], -1)


def to_game(p):
    return np.stack([p[:, 0], p[:, 2], -p[:, 1]], -1)


def add_mesh(name, points, faces):
    mesh = bpy.data.meshes.new(name)
    mesh.from_pydata(to_blender(points).tolist(), [], faces.tolist())
    thing = bpy.data.objects.new(name, mesh)
    bpy.context.scene.collection.objects.link(thing)
    return thing


def select(*things):
    bpy.ops.object.select_all(action="DESELECT")
    for thing in things:
        thing.select_set(True)
    bpy.context.view_layer.objects.active = things[0]


def change(thing, kind, **settings):
    modifier = thing.modifiers.new(kind, kind)
    for key, value in settings.items():
        setattr(modifier, key, value)
    bpy.ops.object.modifier_apply(modifier=modifier.name)


def edit(*steps):
    bpy.ops.object.mode_set(mode="EDIT")
    bpy.ops.mesh.select_all(action="SELECT")
    for step in steps:
        step()
    bpy.ops.object.mode_set(mode="OBJECT")


def coordinates(mesh):
    values = np.zeros(len(mesh.vertices) * 3)
    mesh.vertices.foreach_get("co", values)
    return values.reshape(-1, 3)


def build_body(data):
    """Trup, krk a zadeček srostou v jeden hladký kus. Zůstane jen jeho levá půlka."""
    pieces = [add_mesh(n, data[f"{n}_points"], data[f"{n}_faces"]) for n in ("torso", "neck", "rump")]
    select(*pieces)
    bpy.ops.object.join()
    body = bpy.context.object
    body.name = "body"
    change(body, "REMESH", mode="VOXEL", voxel_size=0.013)
    change(body, "SMOOTH", factor=0.5, iterations=14)
    mesh = bmesh.new()
    mesh.from_mesh(body.data)
    whole = mesh.verts[:] + mesh.edges[:] + mesh.faces[:]
    bmesh.ops.bisect_plane(mesh, geom=whole, plane_co=(0, 0, 0), plane_no=(1, 0, 0), clear_inner=True, dist=1e-5)
    bmesh.ops.triangulate(mesh, faces=mesh.faces)
    mesh.to_mesh(body.data)
    mesh.free()
    change(body, "DECIMATE", ratio=BODY_FACES / len(body.data.polygons))
    mesh = bmesh.new()
    mesh.from_mesh(body.data)
    for vertex in mesh.verts:
        if vertex.is_boundary:
            vertex.co.x = 0
    mesh.to_mesh(body.data)
    mesh.free()
    return to_game(coordinates(body.data)), np.array([p.vertices for p in body.data.polygons])


def unwrap(points, faces, part):
    """Rozložení do textury: natočení ostrůvků podle Blenderu, větší místo pro hlavu a malé díly."""
    thing = add_mesh("half", points, faces)
    select(thing)
    edit(lambda: bpy.ops.uv.smart_project(angle_limit=math.radians(66), island_margin=MARGIN))
    mesh = thing.data
    uv = np.array([loop.uv for loop in mesh.uv_layers.active.data])
    corners = np.array([loop.vertex_index for loop in mesh.loops])
    parent = list(range(len(faces)))

    def root(i):
        while parent[i] != i:
            parent[i] = parent[parent[i]]
            i = parent[i]
        return i

    seen = {}
    for loop, spot in enumerate(uv):
        key = (corners[loop], *spot.round(5))
        if key in seen:
            parent[root(loop // 3)] = root(seen[key])
        seen[key] = loop // 3
    roots = np.array([root(i) for i in range(len(faces))])
    for island in np.unique(roots):
        mine = np.nonzero(roots == island)[0]
        middle = points[faces[mine]].mean((0, 1))
        name = PARTS[int(part[faces[mine[0], 0]])]
        is_face = name == "body" and middle[1] > 0.35 and middle[2] > 0.15
        loops = (mine[:, None] * 3 + np.arange(3)).ravel()
        uv[loops] *= HEAD_SCALE if is_face else TEXTURE_SCALE.get(name, 1)
    mesh.uv_layers.active.data.foreach_set("uv", uv.ravel())
    edit(
        lambda: bpy.ops.uv.select_all(action="SELECT"),
        lambda: bpy.ops.uv.pack_islands(margin=MARGIN, margin_method="ADD", shape_method="CONCAVE"),
    )
    print("OSTRŮVKŮ", len(np.unique(roots)))
    return np.array([loop.uv for loop in thing.data.uv_layers.active.data])


def weights_of(points, part, marks):
    """Kdo kterým bodem hýbe. Díly mimo tělo drží na svých kostech, proto se při pohybu netrhají."""
    x, y, z = points.T
    shares = {name: np.zeros(len(points)) for name in bones()}
    is_part = {name: part == i for i, name in enumerate(PARTS)}
    is_body = is_part["body"]
    # Krk se ohýbá plynule od límce nahoru, vpředu začíná níž než vzadu.
    height = y + 0.12 * (HEAD_AXIS - z)
    front = smooth(-0.24, -0.08, z)
    head = np.where(is_body, smooth(0.36, 0.56, height) * front, 0)
    neck = np.where(is_body, smooth(0.06, 0.34, height) * smooth(-0.16, 0.06, z), 0) * (1 - head)
    chest = np.where(is_body, smooth(-0.12, 0.22, z + 0.35 * y), 0) * smooth(-0.6, -0.15, y) * (1 - head - neck)
    tail = np.where(is_body, smooth(-0.32, -0.5, z - 0.25 * (y - 0.1)) * smooth(0.0, 0.16, y), 0)
    tail *= 1 - head - neck - chest
    shares["head"], shares["neck"], shares["chest"], shares["tail"] = head, neck, chest, tail
    for name in ("comb", "beak", "wattle"):
        shares["head"][is_part[name]] = 1
    # Dolní půlka zobáku se otvírá.
    lower = is_part["beak"] & (marks[:, 2] < 0.5)
    shares["head"][lower], shares["jaw"][lower] = 0, 1
    for name in ("tail", "tail_middle"):
        shares["tail"][is_part[name]] = 1
    end = smooth(-0.08, -0.32, z)
    for side, mine in (("l", x > 0), ("r", x < 0)):
        wing, leg = is_part["wing"] & mine, is_part["leg"] & mine
        shares[f"wing_{side}_1"][wing], shares[f"wing_{side}_2"][wing] = 1 - end[wing], end[wing]
        toe = marks[:, 2] > 0.5
        foot, knee = np.maximum(smooth(-0.85, -0.9, y), toe), smooth(-0.66, -0.74, y)
        shares[f"foot_{side}"][leg] = foot[leg]
        shares[f"leg_{side}_2"][leg] = (knee * (1 - foot))[leg]
        shares[f"leg_{side}_1"][leg] = ((1 - knee) * (1 - foot))[leg]
    shares["body"] += 1 - sum(shares.values())
    result = np.stack(list(shares.values()), 1)
    # Godot bere čtyři kosti na bod.
    weakest = np.sort(result, axis=1)[:, -4][:, None]
    result = np.where(result >= np.maximum(weakest, 0.004), result, 0)
    return result / result.sum(1, keepdims=True)


def add_skeleton(plan):
    rig = bpy.data.objects.new("skeleton", bpy.data.armatures.new("skeleton"))
    bpy.context.scene.collection.objects.link(rig)
    select(rig)
    bpy.ops.object.mode_set(mode="EDIT")
    for name, (spot, parent) in plan.items():
        bone = rig.data.edit_bones.new(name)
        bone.head = to_blender(spot[None])[0]
        # Všechny kosti míří nahoru, ve hře mají proto osy modelu.
        bone.tail = bone.head[0], bone.head[1], bone.head[2] + 0.1
        bone.parent = rig.data.edit_bones[parent] if parent else None
    bpy.ops.object.mode_set(mode="OBJECT")
    return rig


def main():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    data = np.load(WORK / "parts.npz")
    points, faces, marks, part, count = [], [], [], [], 0
    for index, name in enumerate(PARTS):
        if name == "body":
            some, corners = build_body(data)
            mark = np.zeros((len(some), 3))
        else:
            some, corners, mark = (data[f"{name}_{key}"] for key in ("points", "faces", "marks"))
        points.append(some)
        faces.append(corners + count)
        marks.append(mark)
        part.append(np.full(len(some), index))
        count += len(some)
        print("DÍL", name, len(corners))
    points, faces, marks, part = np.vstack(points), np.vstack(faces), np.vstack(marks), np.concatenate(part)
    uv = unwrap(points, faces, part)

    # Zrcadlová půlka se stejným místem v textuře. Tělo se sešije uprostřed.
    is_paired = np.isin(part[faces[:, 0]], [PARTS.index(name) for name in PAIRED])
    other = np.arange(count) + count
    on_seam = (part == 0) & (points[:, 0] == 0)
    other[on_seam] = np.nonzero(on_seam)[0]
    loops = np.arange(len(faces) * 3).reshape(-1, 3)
    every_face = np.vstack([faces, other[faces[is_paired]][:, ::-1]])
    every_uv = uv[np.vstack([loops, loops[is_paired][:, ::-1]])].reshape(-1, 2)
    every_point = np.vstack([points, points * [-1, 1, 1]])
    used, renamed = np.unique(every_face, return_inverse=True)
    every_face, every_point = renamed.reshape(-1, 3), every_point[used]

    plan = bones()
    weights = weights_of(every_point, np.tile(part, 2)[used], np.tile(marks, (2, 1))[used])
    low, high = every_point[:, 1].min(), every_point[:, 1].max()
    size = HEIGHT / (high - low)
    ready = lambda p: (p - [0, low, 0]) * size
    model = add_mesh("mother", ready(every_point), every_face)
    model.data.uv_layers.new(name="uv").data.foreach_set("uv", every_uv.ravel())
    model.data.shade_smooth()
    rig = add_skeleton({name: (ready(spot), parent) for name, (spot, parent) in plan.items()})
    for i, name in enumerate(plan):
        group = model.vertex_groups.new(name=name)
        for vertex in np.nonzero(weights[:, i])[0]:
            group.add([int(vertex)], float(weights[vertex, i]), "REPLACE")
    model.parent = rig
    model.modifiers.new("skeleton", "ARMATURE").object = rig
    bpy.data.objects.remove(bpy.data.objects["body"])
    bpy.data.objects.remove(bpy.data.objects["half"])
    bpy.ops.export_scene.gltf(filepath=str(OUTPUT / "mother_model.glb"), export_format="GLB", export_animations=False)
    np.savez(WORK / "mesh.npz", points=points, corners=faces, loops=loops, uv=uv, marks=marks, part=part)

    print("TROJÚHELNÍKŮ", len(every_face))
    print("ROZMĚRY šířka, výška, délka", *np.ptp(ready(every_point), axis=0).round(2), "měřítko", round(size, 4))
    for name, (spot, parent) in plan.items():
        print(f"KOST {name:9} rodič {parent or '-':9} místo", *ready(spot).round(2))


main()
