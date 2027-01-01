"""Writes scenes/house.tscn from the room list below (block version). Run from the project root."""
import math

COLORS = {"wall": "0.55, 0.5, 0.45", "floor": "0.32, 0.2, 0.12", "ceil": "0.42, 0.4, 0.38",
          "door": "0.4, 0.18, 0.1", "rail": "0.25, 0.14, 0.08", "wood": "0.3, 0.17, 0.09",
          "cloth": "0.32, 0.12, 0.14", "white": "0.75, 0.76, 0.78", "green": "0.08, 0.26, 0.13",
          "card": "0.45, 0.33, 0.18"}
meshes, shapes, visuals, colliders, doors, lights = {}, {}, [], [], [], []


def res(store, prefix, key):
    store.setdefault(key, f"{prefix}{len(store)}")
    return store[key]


def xform(pos, basis="1, 0, 0, 0, 1, 0, 0, 0, 1"):
    return f"transform = Transform3D({basis}, {pos[0]:.4g}, {pos[1]:.4g}, {pos[2]:.4g})"


def solid(size, pos, mat, basis="1, 0, 0, 0, 1, 0, 0, 0, 1"):
    n = len(visuals)
    mesh = res(meshes, "m", (size, mat))
    shape = res(shapes, "s", size)
    visuals.append(f'[node name="V{n}" type="MeshInstance3D" parent="Visuals"]\n{xform(pos, basis)}\nmesh = SubResource("{mesh}")\n')
    colliders.append(f'[node name="C{n}" type="CollisionShape3D" parent="Collision"]\n{xform(pos, basis)}\nshape = SubResource("{shape}")\n')


def box(x0, x1, y0, y1, z0, z1, mat):
    size = (round(x1 - x0, 3), round(y1 - y0, 3), round(z1 - z0, 3))
    solid(size, ((x0 + x1) / 2, (y0 + y1) / 2, (z0 + z1) / 2), mat)


def door(name, axis, at, start, y, locked=False):
    # Along x: hinge at (start, at). Along z: turned -90 so the panel runs toward +z.
    pos = (start, y, at) if axis == "x" else (at, y, start)
    basis = "1, 0, 0, 0, 1, 0, 0, 0, 1" if axis == "x" else "0, 0, -1, 0, 1, 0, 1, 0, 0"
    mesh = res(meshes, "m", ((1.18, 2.38, 0.1), "door"))
    shape = res(shapes, "s", (1.16, 2.34, 0.1))
    lock = "is_locked = true\n" if locked else ""
    doors.append(f'[node name="{name}" type="AnimatableBody3D" parent="Doors"]\n{xform(pos, basis)}\nscript = ExtResource("door")\n{lock}')
    doors.append(f'[node name="Mesh" type="MeshInstance3D" parent="Doors/{name}"]\n{xform((0.6, 1.2, 0))}\nmesh = SubResource("{mesh}")\n')
    doors.append(f'[node name="Shape" type="CollisionShape3D" parent="Doors/{name}"]\n{xform((0.6, 1.2, 0))}\nshape = SubResource("{shape}")\n')


def light(name, x, y, z, rng=9.0):
    lights.append(f'[node name="{name}" type="OmniLight3D" parent="Lights"]\n{xform((x, y, z))}\nlight_color = Color(1, 0.82, 0.6, 1)\nlight_energy = 0.9\nomni_range = {rng}\n')



# name: (x0, z0, x1, z1). North is -z. Upper rooms sit at y=4.
GROUND = {
    "hall": (-18, 2, -8, 4), "coat": (-8, 0, -4, 6), "dining": (-10, -8, -2, 0),
    "kitchen": (-2, -6, 4, 0), "pantry": (4, -6, 6, 0), "study": (6, -8, 12, -2),
    "living": (-4, 0, 6, 10), "back": (6, -2, 8, 8), "present": (8, -2, 14, 4),
    "bath": (8, 4, 12, 8), "laundry": (-10, 6, -4, 10),
}
UPPER = {
    "parents": (-10, -8, -2, 0), "ubath": (-2, -6, 2, 0), "boxroom": (2, -6, 6, 0),
    "yours": (6, -8, 12, -2), "gallery": (-6, 0, 6, 2), "uphall": (6, -2, 8, 10),
    "landing": (5, 8, 8, 10), "playroom": (8, -2, 14, 4),
}

# Doorways: (axis the wall runs along, wall position, centre of the opening)
GROUND_DOORS = [
    ("z", -18, 3), ("z", -8, 3), ("x", 0, -6), ("z", -4, 3), ("x", 6, -6), ("z", -4, 7),
    ("z", -2, -3), ("x", 0, 1), ("z", 4, -3), ("z", 6, -4), ("x", -2, 7), ("z", 6, 3),
    ("z", 8, 1), ("z", 8, 6),
]
UPPER_DOORS = [
    ("x", 0, -4), ("x", 0, 0), ("x", 0, 4), ("z", -2, -3), ("z", 2, -3), ("z", 6, 1),
    ("x", -2, 7), ("z", 8, 1),
]
# Stretches with no wall: railings, and the way off the stairs.
UPPER_OPEN = [("x", 2, -4, 6), ("z", 6, 2, 10), ("x", 8, 5, 8), ("z", 5, 8, 10), ("z", 6, 8, 10)]


def subtract(spans, a, b):
    result = []
    for s, e in spans:
        if b <= s or a >= e:
            result.append((s, e))
            continue
        if a > s:
            result.append((s, a))
        if b < e:
            result.append((b, e))
    return result


def merge(spans):
    result = []
    for s, e in sorted(spans):
        if result and s <= result[-1][1]:
            result[-1] = (result[-1][0], max(result[-1][1], e))
        else:
            result.append((s, e))
    return result


def walls(rects, y, gaps, opened=(), extra=()):
    lines = {}
    for x0, z0, x1, z1 in rects:
        lines.setdefault(("x", z0), []).append((x0, x1))
        lines.setdefault(("x", z1), []).append((x0, x1))
        lines.setdefault(("z", x0), []).append((z0, z1))
        lines.setdefault(("z", x1), []).append((z0, z1))
    for axis, at, a, b in extra:
        lines.setdefault((axis, at), []).append((a, b))
    for (axis, at), spans in lines.items():
        spans = merge(spans)
        for o_axis, o_at, a, b in opened:
            if (o_axis, o_at) == (axis, at):
                spans = subtract(spans, a, b)

        def piece(s, e, y0, y1):
            if axis == "x":
                box(s, e, y0, y1, at - 0.1, at + 0.1, "wall")
            else:
                box(at - 0.1, at + 0.1, y0, y1, s, e, "wall")

        for d_axis, d_at, centre in gaps:
            if (d_axis, d_at) != (axis, at):
                continue
            if any(s <= centre - 0.6 and centre + 0.6 <= e for s, e in spans):
                spans = subtract(spans, centre - 0.6, centre + 0.6)
                piece(centre - 0.6, centre + 0.6, y + 2.4, y + 3.8)  # lintel
        for s, e in spans:
            piece(s, e, y, y + 3.8)


def floor(x0, z0, x1, z1, y, mat="floor"):
    box(x0, x1, y - 0.2, y, z0, z1, mat)


for x0, z0, x1, z1 in GROUND.values():
    floor(x0, z0, x1, z1, 0)
for x0, z0, x1, z1 in UPPER.values():
    floor(x0, z0, x1, z1, 4)
    floor(x0, z0, x1, z1, 8, "ceil")
floor(-4, 2, 6, 8, 8, "ceil")   # over the double-height living room
floor(-4, 8, 5, 10, 8, "ceil")
# Ground ceilings where nothing is upstairs
for x0, z0, x1, z1 in [(-18, 2, -8, 4), (-8, 0, -6, 6), (-6, 2, -4, 6), (-10, 6, -4, 10), (8, 4, 12, 8)]:
    floor(x0, z0, x1, z1, 4, "ceil")

walls(GROUND.values(), 0, GROUND_DOORS)
# The living room is two storeys, so its far sides need upper walls too.
walls(UPPER.values(), 4, UPPER_DOORS, UPPER_OPEN, extra=[("z", -4, 2, 10), ("x", 10, -4, 5)])

for number, (axis, at, centre) in enumerate(GROUND_DOORS):
    door("Door_%d" % (number + 1), axis, at, centre - 0.6, 0, locked=number == 0)
for number, (axis, at, centre) in enumerate(UPPER_DOORS):
    door("Door_%d" % (len(GROUND_DOORS) + number + 1), axis, at, centre - 0.6, 4)

# Stairs: 8 m long, climbing from x=-3 (ground) to x=5 (landing)
angle = math.atan2(4, 8)
c, s = math.cos(angle), math.sin(angle)
tilt = f"{c:.5f}, {-s:.5f}, 0, {s:.5f}, {c:.5f}, 0, 0, 0, 1"
length = round(math.hypot(8, 4), 3)
solid((length, 0.2, 2.0), (1 + 0.1 * s, 2 - 0.1 * c, 9.0), "floor", tilt)
# Guard on the open side. It starts above the bottom step, so there is room to turn on.
solid((round(math.hypot(7, 3.5), 3), 1.0, 0.1), (1.5 - 0.5 * s, 2.25 + 0.5 * c, 8.0), "rail", tilt)

# Railings upstairs
box(-4, 6, 4, 5, 1.95, 2.05, "rail")
box(5.95, 6.05, 4, 5, 2, 8, "rail")
box(5, 6, 4, 5, 7.95, 8.05, "rail")

# Block furniture: (x0, x1, y0, y1, z0, z1, colour). Tall pieces also break his line of sight.
FURNITURE = [
    (10.4, 11.9, 4, 4.5, -5.2, -3.2, "cloth"),    # your bed
    (-9.9, -7.9, 4, 4.55, -5.2, -2.6, "cloth"),   # parents' bed
    (-4.4, -2.4, 4, 5.0, -7.9, -7.4, "wood"),     # parents' dresser
    (-0.4, 2.8, 0, 0.9, -5.9, -5.3, "white"),     # kitchen counter
    (10.6, 11.9, 0, 0.8, -5.8, -4.2, "wood"),     # study desk
    (6.1, 6.6, 0, 2.2, -7.9, -6.0, "wood"),       # study bookshelf
    (-1.2, -0.2, 0, 0.8, 2.4, 3.4, "cloth"),      # armchair
    (4.3, 5.4, 0, 2.6, 5.6, 6.6, "green"),        # Christmas tree
    (-7.9, -7.4, 0, 1.8, 0.4, 1.6, "wood"),       # coat rack
    (-7.8, -6.2, 0, 0.9, 9.2, 9.9, "white"),      # washer and dryer
    (9.4, 10.6, 0, 0.8, 2.8, 3.9, "wood"),        # wrapping table
    (8.2, 8.8, 0, 0.9, 4.2, 5.0, "white"),        # sink
    (2.2, 3.0, 4, 5.4, -1.8, -0.9, "card"),       # stacked boxes
    (3.8, 4.4, 4, 4.7, -5.8, -5.0, "card"),
    (9.6, 10.8, 4, 4.6, -1.9, -1.2, "cloth"),     # toy chest
]
for x0, x1, y0, y1, z0, z1, mat in FURNITURE:
    box(x0, x1, y0, y1, z0, z1, mat)

for name, x, z, rng in [("HallA", -15, 3, 5), ("HallB", -11, 3, 5), ("Coat", -6, 3, 6),
        ("Dining", -6, -4, 9), ("Kitchen", 1, -3, 8), ("Pantry", 5, -3, 4), ("Study", 9, -5, 8),
        ("LivingA", -1, 4, 11), ("LivingB", 4, 6, 9), ("Back", 7, 3, 7), ("Present", 11, 1, 8),
        ("Bath", 10, 6, 6), ("Laundry", -7, 8, 7)]:
    light(name, x, 3.3, z, rng)
for name, x, z, rng in [("Parents", -6, -4, 9), ("UpperBath", 0, -3, 6), ("BoxRoom", 4, -3, 6),
        ("Yours", 9, -5, 8), ("Gallery", 0, 1, 10), ("UpHall", 7, 3, 9), ("Playroom", 11, 1, 8)]:
    light(name, x, 7.0, z, rng)

out = ['[gd_scene format=3]\n', '[ext_resource type="Script" path="res://scripts/world/door.gd" id="door"]\n']
for name, color in COLORS.items():
    out.append(f'[sub_resource type="StandardMaterial3D" id="{name}"]\nalbedo_color = Color({color}, 1)\n')
for (size, mat), rid in meshes.items():
    out.append(f'[sub_resource type="BoxMesh" id="{rid}"]\nmaterial = SubResource("{mat}")\nsize = Vector3({size[0]}, {size[1]}, {size[2]})\n')
for size, rid in shapes.items():
    out.append(f'[sub_resource type="BoxShape3D" id="{rid}"]\nsize = Vector3({size[0]}, {size[1]}, {size[2]})\n')
out.append('[node name="House" type="Node3D"]\n')
out.append('[node name="Visuals" type="Node3D" parent="."]\n')
out += visuals
out.append('[node name="Collision" type="StaticBody3D" parent="."]\n')
out += colliders
out.append('[node name="Doors" type="Node3D" parent="."]\n')
out += doors
out.append('[node name="Lights" type="Node3D" parent="."]\n')
out += lights
out.append(f'[node name="PlayerStart" type="Marker3D" parent="."]\n{xform((9.8, 4, -4.5))}\n')
open("scenes/house.tscn", "w").write("\n".join(out))
