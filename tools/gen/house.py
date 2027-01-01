"""Writes scenes/house.tscn (block version of the reference layout). Run from the project root."""
import math

COLORS = {"wall": "0.55, 0.5, 0.45", "floor": "0.32, 0.2, 0.12", "ceil": "0.42, 0.4, 0.38",
          "door": "0.4, 0.18, 0.1", "rail": "0.25, 0.14, 0.08"}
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


def wall(axis, at, a, b, y, gaps=(), height=3.8):
    """A wall running along 'x' or 'z'. gaps = start of each 1.2 m doorway."""
    def piece(s, e, y0, y1):
        if axis == "x":
            box(s, e, y0, y1, at - 0.1, at + 0.1, "wall")
        else:
            box(at - 0.1, at + 0.1, y0, y1, s, e, "wall")
    start = a
    for gap in sorted(gaps):
        piece(start, gap, y, y + height)
        piece(gap, gap + 1.2, y + 2.4, y + height)  # lintel
        start = gap + 1.2
    piece(start, b, y, y + height)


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


# The house is 24 x 20 m on a 4 m grid (x -12..12, z -10..10).
# Floors, upper floor (open above the living room), roof
box(-12, 12, -0.2, 0, -10, 10, "floor")
box(-12, 12, 3.8, 4, -10, 0, "floor")
box(4, 12, 3.8, 4, 0, 10, "floor")
box(-12, 12, 7.8, 8, -10, 10, "ceil")

# Outer walls, both storeys in one piece. Front hall opening in the west wall.
wall("x", -10.1, -12.2, 12.2, 0, height=7.8)
wall("x", 10.1, -12.2, 12.2, 0, height=7.8)
wall("z", 12.1, -10, 10, 0, height=7.8)
wall("z", -12.1, -10, 3.0, 0, height=7.8)
wall("z", -12.1, 5.0, 10, 0, height=7.8)
box(-12.2, -12.0, 3.8, 7.8, 3.0, 5.0, "wall")

# Front hall: identical all along, so the stretch trick is invisible
box(-20.2, -12, -0.2, 0, 2.8, 5.2, "floor")
box(-20.2, -12, 3.8, 4, 2.8, 5.2, "ceil")
wall("x", 2.9, -20.2, -12.2, 0)
wall("x", 5.1, -20.2, -12.2, 0)
wall("z", -20.1, 3.0, 5.0, 0, gaps=(3.4,))

# Ground floor: dining | kitchen | study, then living | present and bathroom
wall("x", -2, -12, 12, 0, gaps=(-8.6, -0.6, 7.4))
wall("z", -4, -10, -2.1, 0, gaps=(-6.6,))
wall("z", 4, -10, -2.1, 0, gaps=(-6.6,))
wall("z", 4, -1.9, 10, 0, gaps=(1.4, 6.4))
wall("x", 6, 4.1, 12, 0)

# Upper floor: parents' room | bathroom | child's room, playroom, landing
wall("x", -2, -12, 12, 4, gaps=(-8.6, -0.6, 5.4))
wall("z", -4, -10, -2.1, 4)
wall("z", 4, -10, -2.1, 4)
wall("z", 8, -1.9, 6, 4, gaps=(1.4,))
wall("x", 6, 8, 12, 4)

door("Door_1", "z", -20.1, 3.4, 0, locked=True)
door("Door_2", "x", -2, -8.6, 0)
door("Door_3", "x", -2, -0.6, 0)
door("Door_4", "x", -2, 7.4, 0)
door("Door_5", "z", -4, -6.6, 0)
door("Door_6", "z", 4, -6.6, 0)
door("Door_7", "z", 4, 1.4, 0)
door("Door_8", "z", 4, 6.4, 0)
door("Door_9", "x", -2, -8.6, 4)
door("Door_10", "x", -2, -0.6, 4)
door("Door_11", "x", -2, 5.4, 4)
door("Door_12", "z", 8, 1.4, 4)

# Stairs: a ramp climbing from x=-4 (ground) to x=4 (upper floor)
angle = math.atan2(4, 8)
c, s = math.cos(angle), math.sin(angle)
tilt = f"{c:.5f}, {-s:.5f}, 0, {s:.5f}, {c:.5f}, 0, 0, 0, 1"
length = round(math.hypot(8, 4), 3)
solid((length, 0.2, 2.0), (0.1 * s, 2 - 0.1 * c, 9.0), "floor", tilt)
solid((length, 1.0, 0.1), (-0.5 * s, 2 + 0.5 * c, 8.0), "rail", tilt)  # guard on the open side

# Railings upstairs
box(-12, 4, 4, 5, -0.05, 0.05, "rail")
box(3.95, 4.05, 4, 5, 0, 8, "rail")

light("HallA", -14, 3.2, 4, 5.0)
light("HallB", -18, 3.2, 4, 5.0)
light("Dining", -8, 3.2, -6)
light("Kitchen", 0, 3.2, -6)
light("Study", 8, 3.2, -6)
light("LivingWest", -7, 3.4, 3, 11.0)
light("LivingEast", 0, 3.4, 3, 11.0)
light("Present", 8, 3.2, 2)
light("Bath", 8, 3.2, 8, 7.0)
light("Parents", -8, 7.0, -6)
light("UpperBath", 0, 7.0, -6)
light("Child", 8, 7.0, -6)
light("Gallery", -6, 7.0, -1, 8.0)
light("Playroom", 10, 7.0, 2, 7.0)
light("Landing", 6, 7.0, 4, 11.0)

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
out.append(f'[node name="PlayerStart" type="Marker3D" parent="."]\n{xform((-8, 0, 2))}\n')
open("scenes/house.tscn", "w").write("\n".join(out))
