"""Krok 2: přidá kostru, narovná zvíře do základního postoje a uloží model pro hru.

Spouští ho tools/build_four_legs_model.sh.
Předloha je v půlce kroku a má stočenou hlavu. Tady se hlava srovná dopředu a tlapky se postaví vedle sebe,
aby všechna zvířata začínala ve stejném postoji a uměla stejné pohyby.
"""
import math
import sys
from pathlib import Path

import bpy
import numpy as np
from mathutils import Vector

sys.path.insert(0, str(Path(__file__).parent))
from animals import ANIMALS
from common import smooth

NAME, WORK, OUTPUT = sys.argv[-3], Path(sys.argv[-2]), Path(sys.argv[-1])
ANIMAL = ANIMALS[NAME]
LEG_PARTS = ("upper", "lower", "paw")
place = lambda p: Vector((-p[2], -p[0], p[1]))


def skeleton_plan():
    """Kosti v póze předlohy: začátek, konec, rodič."""
    plan, last = {}, None
    for name, (start, end) in ANIMAL["bones"].items():
        plan[name] = (start, end, last)
        last = name
    for name, joints in ANIMAL["legs"].items():
        last = "chest" if name.startswith("front") else "body"
        for part, start, end in zip(LEG_PARTS, joints, joints[1:]):
            bone = f"{name[:-2]}_{part}{name[-2:]}"
            plan[bone] = (start, end, last)
            last = bone
    for name, (start, end) in ANIMAL["ears"].items():
        plan[name] = (start, end, "head")
    last = "body"
    for i, (start, end) in enumerate(zip(ANIMAL["tail"], ANIMAL["tail"][1:]), 1):
        plan[f"tail_{i}"] = (start, end, last)
        last = f"tail_{i}"
    return {name: (np.array(a, float), np.array(b, float), parent) for name, (a, b, parent) in plan.items()}


def add_rig(plan, name):
    rig = bpy.data.objects.new(name, bpy.data.armatures.new(name))
    bpy.context.scene.collection.objects.link(rig)
    bpy.ops.object.select_all(action="DESELECT")
    bpy.context.view_layer.objects.active = rig
    bpy.ops.object.mode_set(mode="EDIT")
    for bone_name, (start, end, parent) in plan.items():
        bone = rig.data.edit_bones.new(bone_name)
        bone.head, bone.tail = place(start), place(end)
        # Osa x kosti míří na levý bok, otočení kolem ní je u všech kostí předklon a záklon.
        bone.align_roll(Vector((1, 0, 0)).cross(bone.vector))
        bone.parent = rig.data.edit_bones[parent] if parent in plan else None
    bpy.ops.object.mode_set(mode="OBJECT")
    return rig


def heat_weights(body, plan, names):
    """Základ vah spočítá Blender: jen trup a nohy, hlavu, uši a ocas přidá add_ends()."""
    core = {n: b for n, b in plan.items() if n in ("body", "chest") or n.startswith(("front", "back"))}
    rig = add_rig(core, "core")
    body.select_set(True)
    rig.select_set(True)
    bpy.context.view_layer.objects.active = rig
    bpy.ops.object.parent_set(type="ARMATURE_AUTO")
    weights = np.zeros((len(body.data.vertices), len(names)))
    index = {group.index: names.index(group.name) for group in body.vertex_groups}
    for vertex in body.data.vertices:
        for item in vertex.groups:
            weights[vertex.index, index[item.group]] = item.weight
    print("BEZ VAH", int((weights.sum(1) < 0.01).sum()), "z", len(weights))
    body.parent = None
    body.modifiers.clear()
    body.vertex_groups.clear()
    bpy.data.objects.remove(rig)
    weights[weights.sum(1) < 0.01, names.index("body")] = 1
    return weights / weights.sum(1, keepdims=True)


def free_trunk(points, weights, names):
    """Nohy drží jen samy sebe: jinak by se s nimi hýbala i záda a uprostřed břicho."""
    aside = smooth(0.03, 0.11, np.abs(points[:, 2] - ANIMAL["bones"]["body"][0][2]))
    for name, joints in ANIMAL["legs"].items():
        parent = names.index("chest" if name.startswith("front") else "body")
        for part in LEG_PARTS:
            bone = names.index(f"{name[:-2]}_{part}{name[-2:]}")
            above = smooth(0.05, 0.3, points[:, 1] - joints[0][1]) if part == "upper" else 0
            lost = weights[:, bone] * (1 - aside * (1 - above))
            weights[:, bone] -= lost
            weights[:, parent] += lost
    return weights


def add_ends(points, weights, names, plan):
    """Krk a hlava podle délky krku, uši a ocas podle vzdálenosti od kosti."""
    turn, rise = math.radians(ANIMAL["head_turn"]), math.radians(ANIMAL["neck_rise"])
    way = np.array([math.cos(turn) * math.cos(rise), math.sin(rise), math.sin(turn) * math.cos(rise)])
    x, z = ANIMAL["head_cross"]
    along = (points - np.array([x, plan["neck"][1][1], z])) @ way
    above = smooth(*ANIMAL["neck_bottom"], points[:, 1])
    neck, head = smooth(*ANIMAL["neck_from"], along) * above, smooth(*ANIMAL["head_from"], along) * above

    def blend(share, name):
        weights[:] *= 1 - share[:, None]
        weights[:, names.index(name)] += share

    blend(neck, "neck")
    blend(head, "head")
    for ear in ANIMAL["ears"]:
        start, end, _ = plan[ear]
        axis = (end - start) / np.linalg.norm(end - start)
        up = (points - start) @ axis
        aside = np.linalg.norm(points - start - up[:, None] * axis, axis=1)
        blend(smooth(-0.01, 0.05, up) * (1 - smooth(*ANIMAL["ear_width"], aside)), ear)
    heights, edge = ANIMAL["tail_edge"]
    behind = np.interp(points[:, 1], heights, edge) - points[:, 0]
    aside = np.abs(points[:, 2] - ANIMAL["tail"][0][2])
    for name in (name for name in names if name.startswith("tail")):
        start, end, _ = plan[name]
        up = (points - start) @ (end - start) / np.linalg.norm(end - start)
        # Další kost začíná v kloubu a plynule přebírá, co je za ním.
        joint = 1 if name == "tail_1" else smooth(-0.05, 0.05, up)
        blend(smooth(-0.015, 0.03, behind) * (1 - smooth(*ANIMAL["tail_width"], aside)) * joint, name)
    return weights


def turned(axis, degrees, pivot, target=None):
    """Otočení kolem kloubu, který se přitom přesune na target."""
    c, s = math.cos(math.radians(degrees)), math.sin(math.radians(degrees))
    turn = np.array([[c, 0, s], [0, 1, 0], [-s, 0, c]]) if axis == "y" else np.array([[c, -s, 0], [s, c, 0], [0, 0, 1]])
    return turn, (pivot if target is None else target) - turn @ pivot


def straight_pose(plan, points, weights, names):
    """Kam se která kost pohne, aby zvíře stálo rovně: otočení a posun."""
    still = np.eye(3), np.zeros(3)
    moves = {name: still for name in plan}
    half = ANIMAL["head_turn"] / 2
    moves["neck"] = turned("y", half, plan["neck"][0])
    moved = moves["neck"][0] @ plan["head"][0] + moves["neck"][1]
    moves["head"] = turned("y", 2 * half, plan["head"][0], moved)
    for ear in ANIMAL["ears"]:
        moves[ear] = moves["head"]
    ground = points[:, 1].min()
    for name, joints in ANIMAL["legs"].items():
        bones = [f"{name[:-2]}_{part}{name[-2:]}" for part in LEG_PARTS]
        hip, knee, ankle, _ = (np.array(j, float) for j in joints)
        sole = points[weights[:, names.index(bones[2])] > 0.6][:, 1]
        goal = np.array([ANIMAL["stand"][name.startswith("back")], ankle[1] - np.percentile(sole, 3) + ground, ankle[2]])
        upper, lower = np.linalg.norm((knee - hip)[:2]), np.linalg.norm((ankle - knee)[:2])
        way = (goal - hip)[:2]
        far = min(np.linalg.norm(way), 0.999 * (upper + lower))
        bend = math.acos((upper**2 + far**2 - lower**2) / (2 * upper * far))
        first, second = knee - hip, ankle - knee
        side = np.sign(first[0] * second[1] - first[1] * second[0])
        angle = lambda v: math.atan2(v[1], v[0])
        turn_1 = math.degrees(angle(way) - side * bend - angle(first))
        moves[bones[0]] = turned("z", turn_1, hip)
        knee_now = moves[bones[0]][0] @ knee + moves[bones[0]][1]
        turn_2 = math.degrees(angle(goal - knee_now) - angle(second))
        moves[bones[1]] = turned("z", turn_2, knee, knee_now)
        moves[bones[2]] = np.eye(3), goal - ankle
        print("NOHA", name, "otočení", round(turn_1, 1), round(turn_2, 1))
    return moves


def main():
    bpy.ops.wm.open_mainfile(filepath=str(WORK / "mesh.blend"))
    body = bpy.data.objects[NAME]
    points = np.load(WORK / "mesh.npz")["points"]
    plan = skeleton_plan()
    names = list(plan)
    weights = free_trunk(points, heat_weights(body, plan, names), names)
    weights = add_ends(points, weights, names, plan)
    # Godot bere čtyři kosti na bod.
    weakest = np.sort(weights, axis=1)[:, -4][:, None]
    weights = np.where(weights >= np.maximum(weakest, 0.004), weights, 0)
    weights /= weights.sum(1, keepdims=True)

    moves = straight_pose(plan, points, weights, names)
    stood = sum(weights[:, [i]] * (points @ moves[n][0].T + moves[n][1]) for i, n in enumerate(names))
    length = np.ptp(stood[:, 0])
    size = ANIMAL["length"] / length
    # Počátek je na zemi, uprostřed mezi předními a zadními tlapkami, na ose těla.
    middle = np.array([sum(ANIMAL["stand"]) / 2, stood[:, 1].min(), plan["body"][0][2]])
    ready = lambda p: (p - middle) * size
    stood = ready(stood)
    plan = {n: (ready(moves[n][0] @ a + moves[n][1]), ready(moves[n][0] @ b + moves[n][1]), p) for n, (a, b, p) in plan.items()}
    mesh = body.data
    mesh.vertices.foreach_set("co", np.stack([-stood[:, 2], -stood[:, 0], stood[:, 1]], -1).ravel())
    mesh.update()
    normals = np.array([v.normal for v in mesh.vertices])
    np.savez(
        WORK / "rig.npz",
        points=stood / size,
        normals=np.stack([-normals[:, 1], normals[:, 2], -normals[:, 0]], -1),
        head_share=weights[:, [i for i, n in enumerate(names) if n == "head" or n.startswith("ear")]].sum(1),
        head_turn=moves["head"][0],
        head_move=moves["head"][1] - middle,
    )

    rig = add_rig(plan, "skeleton")
    body.parent = rig
    body.modifiers.new("skeleton", "ARMATURE").object = rig
    for i, name in enumerate(names):
        group = body.vertex_groups.new(name=name)
        for vertex in np.nonzero(weights[:, i])[0]:
            group.add([int(vertex)], float(weights[vertex, i]), "REPLACE")
    mesh.materials.clear()
    bpy.ops.export_scene.gltf(filepath=str(OUTPUT / f"{NAME}_model.glb"), export_format="GLB", export_animations=False)
    print("ROZMĚRY délka", *np.ptp(stood, axis=0).round(2), "(výška, šířka), nejnižší bod", stood[:, 1].min().round(3))
    # Osy hry: x na levý bok, y nahoru, z dopředu.
    for name, (a, b, parent) in plan.items():
        spot = " ".join(f"{v:6.2f}" for v in (-a[2], a[1], a[0]))
        print(f"KOST {name:15} rodič {parent or '-':14} místo {spot}  délka {np.linalg.norm(b - a):.2f}")


main()
