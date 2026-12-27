"""
Warsaw Autonomous Asset Factory — Blender 5.3 Procedural Generator Suite
Usage:
  blender --background --python WarsawGodot4/tools/asset_factory/blender_generators.py -- <category> <output_glb> [--seed 42]

Supported categories (all 15):
  building, house_shop, road_sidewalk, streetlight, traffic_sign,
  furniture, door_window, fence, rock, tropical_vegetation,
  bridge, modular_interior, env_prop, vehicle, equipment_prop

Produces UV-mapped meshes, Principled BSDF PBR materials, simplified -colonly
collision proxies, grounded origin (Z=0 -> Y=0 in glTF), GLB export, and .meta.json.
"""

import json
import math
import os
import random
import sys
import bmesh
import bpy
from mathutils import Vector


def parse_args():
    argv = sys.argv
    if "--" not in argv:
        raise SystemExit("Missing '-- <category> <output_glb> [--seed N]'")
    args = argv[argv.index("--") + 1 :]
    if len(args) < 2:
        raise SystemExit("Usage: ... -- <category> <output_glb> [--seed N]")
    seed = 42
    if "--seed" in args:
        seed = int(args[args.index("--seed") + 1])
    return args[0], os.path.abspath(args[1]), seed


def clear_scene():
    bpy.ops.wm.read_factory_settings(use_empty=True)


def make_pbr_material(name, base_color, roughness=0.72, metallic=0.0, emission=None):
    mat = bpy.data.materials.new(name=name)
    mat.use_nodes = True
    bsdf = mat.node_tree.nodes.get("Principled BSDF")
    if bsdf:
        bsdf.inputs["Base Color"].default_value = (*base_color, 1.0)
        bsdf.inputs["Roughness"].default_value = roughness
        bsdf.inputs["Metallic"].default_value = metallic
        if emission and "Emission Color" in bsdf.inputs:
            bsdf.inputs["Emission Color"].default_value = (*emission, 1.0)
            bsdf.inputs["Emission Strength"].default_value = 2.5
    return mat


def add_box(name, loc, scale, mat, rot=(0.0, 0.0, 0.0)):
    bpy.ops.mesh.primitive_cube_add(size=1.0, location=loc, rotation=rot)
    obj = bpy.context.active_object
    obj.name = name
    obj.scale = scale
    bpy.ops.object.transform_apply(location=False, rotation=True, scale=True)
    if mat:
        obj.data.materials.append(mat)
    return obj


def add_cylinder(name, loc, radius, depth, mat, verts=16, rot=(0.0, 0.0, 0.0)):
    bpy.ops.mesh.primitive_cylinder_add(vertices=verts, radius=radius, depth=depth, location=loc, rotation=rot)
    obj = bpy.context.active_object
    obj.name = name
    bpy.ops.object.transform_apply(location=False, rotation=True, scale=True)
    if mat:
        obj.data.materials.append(mat)
    return obj


def add_uvs_to_all(mesh_objs):
    for obj in mesh_objs:
        if obj.name.endswith("-colonly"):
            continue
        bpy.ops.object.select_all(action="DESELECT")
        obj.select_set(True)
        bpy.context.view_layer.objects.active = obj
        bpy.ops.object.mode_set(mode="EDIT")
        bpy.ops.mesh.select_all(action="SELECT")
        bpy.ops.uv.smart_project(angle_limit=math.radians(66.0), island_margin=0.02)
        bpy.ops.object.mode_set(mode="OBJECT")


def build_building(rng):
    w = rng.uniform(7.5, 10.5)
    d = rng.uniform(6.5, 9.0)
    floors = rng.choice([2, 3])
    h = floors * 3.1
    stucco = make_pbr_material("StuccoWall", rng.choice([(0.89, 0.82, 0.68), (0.86, 0.72, 0.64), (0.76, 0.85, 0.88)]), 0.82)
    roof_mat = make_pbr_material("TerracottaRoof", (0.56, 0.20, 0.14), 0.74)
    trim = make_pbr_material("DarkTimber", (0.24, 0.15, 0.09), 0.78)
    glass = make_pbr_material("WindowGlass", (0.14, 0.24, 0.32), 0.12, 0.25)

    add_box("MainBlock", (0, 0, h * 0.5), (w, d, h), stucco)
    add_box("RoofOverhang", (0, 0, h + 0.25), (w + 0.9, d + 0.9, 0.45), roof_mat)
    add_box("DoorFrame", (0, -d * 0.5 - 0.06, 1.15), (1.4, 0.18, 2.3), trim)
    for f in range(floors):
        z = 1.65 + f * 3.1
        for x in (-w * 0.28, w * 0.28):
            add_box(f"Win_{f}_{x:.1f}", (x, -d * 0.5 - 0.05, z), (1.35, 0.14, 1.35), glass)
            add_box(f"Sill_{f}_{x:.1f}", (x, -d * 0.5 - 0.12, z - 0.72), (1.55, 0.24, 0.14), trim)
    if floors >= 2:
        add_box("BalconySlab", (0, -d * 0.5 - 0.65, 3.15), (w * 0.75, 1.25, 0.18), trim)
        add_box("BalconyRail", (0, -d * 0.5 - 1.22, 3.65), (w * 0.75, 0.1, 0.9), trim)


def build_house_shop(rng):
    w = rng.uniform(5.8, 7.6)
    d = rng.uniform(5.2, 6.8)
    h = 3.4
    wall = make_pbr_material("ShopWall", rng.choice([(0.92, 0.86, 0.58), (0.88, 0.74, 0.76), (0.72, 0.88, 0.84)]), 0.80)
    awning = make_pbr_material("CanopyAwning", rng.choice([(0.72, 0.16, 0.16), (0.14, 0.44, 0.28)]), 0.86)
    wood = make_pbr_material("ShopWood", (0.30, 0.18, 0.10), 0.76)
    glass = make_pbr_material("StoreGlass", (0.16, 0.26, 0.34), 0.10, 0.2)

    add_box("ShopBody", (0, 0, h * 0.5), (w, d, h), wall)
    add_box("ShopRoof", (0, 0, h + 0.32), (w + 0.7, d + 0.7, 0.55), wood)
    add_box("Awning", (0, -d * 0.5 - 0.85, 2.55), (w * 0.88, 1.7, 0.14), awning, rot=(0.24, 0.0, 0.0))
    add_box("StorefrontWindow", (-w * 0.2, -d * 0.5 - 0.05, 1.45), (w * 0.42, 0.12, 1.6), glass)
    add_box("ShopDoor", (w * 0.25, -d * 0.5 - 0.05, 1.1), (1.15, 0.14, 2.2), wood)
    add_box("Signboard", (0, -d * 0.5 - 0.14, 3.05), (w * 0.65, 0.12, 0.52), wood)


def build_road_sidewalk(rng):
    length = rng.uniform(10.0, 14.0)
    asphalt = make_pbr_material("WetAsphalt", (0.14, 0.15, 0.17), 0.36, 0.06)
    curb = make_pbr_material("ConcreteCurb", (0.58, 0.57, 0.54), 0.86)
    stripe = make_pbr_material("LaneStripe", (0.92, 0.78, 0.20), 0.55)

    add_box("RoadDeck", (0, 0, 0.08), (7.6, length, 0.16), asphalt)
    add_box("SidewalkL", (-5.0, 0, 0.16), (2.4, length, 0.32), curb)
    add_box("SidewalkR", (5.0, 0, 0.16), (2.4, length, 0.32), curb)
    add_box("CenterStripe", (0, 0, 0.168), (0.16, length * 0.55, 0.02), stripe)


def build_streetlight(_rng):
    steel = make_pbr_material("GalvSteel", (0.28, 0.30, 0.33), 0.42, 0.75)
    bulb = make_pbr_material("WarmLamp", (1.0, 0.88, 0.65), 0.15, 0.0, emission=(1.0, 0.85, 0.55))
    add_cylinder("PoleBase", (0, 0, 0.3), 0.16, 0.6, steel, 12)
    add_cylinder("PoleShaft", (0, 0, 3.1), 0.08, 5.6, steel, 12)
    add_box("LampArm", (0.75, 0, 5.82), (1.55, 0.1, 0.1), steel)
    add_box("LampHead", (1.48, 0, 5.72), (0.48, 0.28, 0.16), steel)
    add_box("LampLens", (1.48, 0, 5.62), (0.36, 0.2, 0.05), bulb)


def build_traffic_sign(rng):
    metal = make_pbr_material("SignPost", (0.42, 0.44, 0.46), 0.45, 0.8)
    face_col = rng.choice([(0.82, 0.12, 0.12), (0.94, 0.72, 0.10), (0.12, 0.38, 0.76)])
    face = make_pbr_material("SignFace", face_col, 0.35, 0.15)
    add_cylinder("Post", (0, 0, 1.35), 0.045, 2.7, metal, 10)
    add_box("SignPlate", (0, -0.05, 2.35), (0.72, 0.04, 0.72), face)


def build_furniture(_rng):
    wood = make_pbr_material("TeakWood", (0.38, 0.22, 0.11), 0.66)
    add_box("TableTop", (0, 0, 0.76), (1.6, 0.9, 0.08), wood)
    for x in (-0.68, 0.68):
        for y in (-0.34, 0.34):
            add_box(f"Leg_{x:.1f}_{y:.1f}", (x, y, 0.36), (0.08, 0.08, 0.72), wood)


def build_door_window(_rng):
    frame = make_pbr_material("DoorFrameWood", (0.28, 0.17, 0.09), 0.72)
    panel = make_pbr_material("DoorPanelWood", (0.44, 0.26, 0.14), 0.68)
    brass = make_pbr_material("BrassHandle", (0.78, 0.62, 0.22), 0.25, 0.92)
    add_box("FrameL", (-0.58, 0, 1.12), (0.12, 0.18, 2.24), frame)
    add_box("FrameR", (0.58, 0, 1.12), (0.12, 0.18, 2.24), frame)
    add_box("FrameTop", (0, 0, 2.22), (1.28, 0.18, 0.12), frame)
    add_box("DoorLeaf", (0, 0, 1.08), (1.02, 0.07, 2.12), panel)
    add_box("Handle", (0.36, -0.07, 1.0), (0.14, 0.08, 0.04), brass)


def build_fence(_rng):
    wood = make_pbr_material("CoastalFenceWood", (0.46, 0.32, 0.20), 0.85)
    for x in (-1.4, 0.0, 1.4):
        add_box(f"Post_{x:.1f}", (x, 0, 0.52), (0.14, 0.14, 1.04), wood)
    add_box("RailTop", (0, 0, 0.86), (3.0, 0.08, 0.12), wood)
    add_box("RailMid", (0, 0, 0.46), (3.0, 0.08, 0.12), wood)


def build_rock(rng):
    stone = make_pbr_material("VolcanicRock", (0.28, 0.27, 0.25), 0.92)
    bpy.ops.mesh.primitive_ico_sphere_add(subdivisions=2, radius=rng.uniform(0.75, 1.25), location=(0, 0, 0.6))
    obj = bpy.context.active_object
    obj.name = "VolcanicRock"
    bm = bmesh.new()
    bm.from_mesh(obj.data)
    for v in bm.verts:
        v.co.x *= rng.uniform(0.78, 1.22)
        v.co.y *= rng.uniform(0.78, 1.22)
        v.co.z *= rng.uniform(0.65, 1.05)
    bm.to_mesh(obj.data)
    bm.free()
    obj.data.materials.append(stone)


def build_tropical_vegetation(rng):
    trunk_mat = make_pbr_material("PalmBark", (0.36, 0.25, 0.16), 0.90)
    frond_mat = make_pbr_material("PalmFrond", (0.14, 0.42, 0.16), 0.72)
    segs = 7
    h_step = 0.78
    lean = rng.uniform(0.10, 0.22)
    top_x = 0.0
    for i in range(segs):
        x = (i * i) * lean * 0.05
        z = (i + 0.5) * h_step
        r = 0.22 - i * 0.018
        add_cylinder(f"Trunk_{i}", (x, 0, z), r, h_step + 0.08, trunk_mat, 10, rot=(0.0, lean * 0.25, 0.0))
        top_x = x
    top_z = segs * h_step
    for a in range(7):
        ang = (a / 7.0) * math.tau + rng.uniform(-0.15, 0.15)
        fx = top_x + math.cos(ang) * 1.35
        fy = math.sin(ang) * 1.35
        add_box(f"Frond_{a}", (fx, fy, top_z - 0.15), (2.7, 0.45, 0.06), frond_mat, rot=(0.0, 0.32, ang))


def build_bridge(_rng):
    wood = make_pbr_material("BridgeTimber", (0.40, 0.24, 0.14), 0.86)
    concrete = make_pbr_material("BridgePier", (0.50, 0.49, 0.46), 0.88)
    add_box("Deck", (0, 0, 1.2), (5.4, 12.0, 0.35), wood)
    for y in (-4.5, 0.0, 4.5):
        add_box(f"PierL_{y}", (-2.2, y, 0.55), (0.6, 0.6, 1.1), concrete)
        add_box(f"PierR_{y}", (2.2, y, 0.55), (0.6, 0.6, 1.1), concrete)
    add_box("RailL", (-2.55, 0, 1.82), (0.16, 12.0, 0.9), wood)
    add_box("RailR", (2.55, 0, 1.82), (0.16, 12.0, 0.9), wood)


def build_modular_interior(_rng):
    wall = make_pbr_material("InteriorPlaster", (0.88, 0.86, 0.82), 0.80)
    floor = make_pbr_material("TileFloor", (0.58, 0.44, 0.34), 0.58)
    add_box("FloorSlab", (0, 0, 0.08), (4.0, 4.0, 0.16), floor)
    add_box("BackWall", (0, 1.92, 1.58), (4.0, 0.18, 3.0), wall)
    add_box("LeftWall", (-1.92, 0, 1.58), (0.18, 4.0, 3.0), wall)
    add_box("DoorWallL", (-1.35, -1.92, 1.58), (1.3, 0.18, 3.0), wall)
    add_box("DoorWallR", (1.35, -1.92, 1.58), (1.3, 0.18, 3.0), wall)
    add_box("DoorHeader", (0, -1.92, 2.68), (1.4, 0.18, 0.8), wall)


def build_env_prop(rng):
    wood = make_pbr_material("CrateWood", (0.52, 0.35, 0.18), 0.82)
    metal = make_pbr_material("CrateStrap", (0.22, 0.24, 0.26), 0.45, 0.8)
    s = rng.uniform(0.85, 1.15)
    add_box("CrateCore", (0, 0, s * 0.5), (s, s, s), wood)
    add_box("Strap1", (0, 0, s * 0.25), (s + 0.04, s + 0.04, 0.08), metal)
    add_box("Strap2", (0, 0, s * 0.75), (s + 0.04, s + 0.04, 0.08), metal)


def build_vehicle(rng):
    body_col = rng.choice([(0.14, 0.34, 0.56), (0.64, 0.16, 0.16), (0.22, 0.46, 0.28), (0.82, 0.68, 0.22)])
    paint = make_pbr_material("CarPaint", body_col, 0.24, 0.55)
    glass = make_pbr_material("Windshield", (0.10, 0.14, 0.18), 0.08, 0.2)
    tire = make_pbr_material("RubberTire", (0.09, 0.09, 0.10), 0.88)
    chrome = make_pbr_material("ChromeBumper", (0.76, 0.78, 0.80), 0.22, 0.92)

    add_box("Chassis", (0, 0, 0.62), (1.92, 4.45, 0.68), paint)
    add_box("Cabin", (0, 0.15, 1.24), (1.72, 2.05, 0.64), paint)
    add_box("WindshieldF", (0, -0.88, 1.22), (1.62, 0.14, 0.54), glass, rot=(0.25, 0.0, 0.0))
    add_box("BumperF", (0, -2.28, 0.44), (1.96, 0.18, 0.24), chrome)
    add_box("BumperR", (0, 2.28, 0.44), (1.96, 0.18, 0.24), chrome)
    for x in (-0.96, 0.96):
        for y in (-1.38, 1.38):
            add_cylinder(f"Wheel_{x:.1f}_{y:.1f}", (x, y, 0.36), 0.36, 0.26, tire, 16, rot=(0.0, math.pi * 0.5, 0.0))


def build_equipment_prop(_rng):
    fabric = make_pbr_material("TacticalPack", (0.22, 0.26, 0.20), 0.86)
    buckle = make_pbr_material("BuckleMetal", (0.18, 0.18, 0.20), 0.4, 0.85)
    add_box("MainPack", (0, 0, 0.28), (0.38, 0.22, 0.56), fabric)
    add_box("FrontPouch", (0, -0.14, 0.20), (0.30, 0.10, 0.28), fabric)
    add_box("TopHandle", (0, 0, 0.58), (0.18, 0.05, 0.06), buckle)


GENERATORS = {
    "building": build_building,
    "house_shop": build_house_shop,
    "road_sidewalk": build_road_sidewalk,
    "streetlight": build_streetlight,
    "traffic_sign": build_traffic_sign,
    "furniture": build_furniture,
    "door_window": build_door_window,
    "fence": build_fence,
    "rock": build_rock,
    "tropical_vegetation": build_tropical_vegetation,
    "bridge": build_bridge,
    "modular_interior": build_modular_interior,
    "env_prop": build_env_prop,
    "vehicle": build_vehicle,
    "equipment_prop": build_equipment_prop,
}


def main():
    category, output_glb, seed = parse_args()
    if category not in GENERATORS:
        raise SystemExit(f"Unknown category '{category}'. Supported: {', '.join(sorted(GENERATORS.keys()))}")

    clear_scene()
    rng = random.Random(seed)
    GENERATORS[category](rng)

    mesh_objs = [o for o in bpy.context.scene.objects if o.type == "MESH"]
    add_uvs_to_all(mesh_objs)

    # Compute world bounds & ground bottom to Z=0
    min_v = Vector((float("inf"), float("inf"), float("inf")))
    max_v = Vector((float("-inf"), float("-inf"), float("-inf")))
    for obj in mesh_objs:
        for corner in obj.bound_box:
            wc = obj.matrix_world @ Vector(corner)
            min_v.x = min(min_v.x, wc.x)
            min_v.y = min(min_v.y, wc.y)
            min_v.z = min(min_v.z, wc.z)
            max_v.x = max(max_v.x, wc.x)
            max_v.y = max(max_v.y, wc.y)
            max_v.z = max(max_v.z, wc.z)
    shift = Vector(((min_v.x + max_v.x) * 0.5, (min_v.y + max_v.y) * 0.5, min_v.z))
    for obj in mesh_objs:
        obj.location -= shift

    dims = max_v - min_v
    total_tris = sum(sum(max(0, len(p.vertices) - 2) for p in o.data.polygons) for o in mesh_objs)

    # Add simplified Godot -colonly bounding collision mesh
    bpy.ops.mesh.primitive_cube_add(size=1.0, location=(0.0, 0.0, dims.z * 0.5), scale=(dims.x, dims.y, dims.z))
    col = bpy.context.active_object
    col.name = f"{category}_Bounds-colonly"

    os.makedirs(os.path.dirname(output_glb), exist_ok=True)
    bpy.ops.export_scene.gltf(
        filepath=output_glb,
        export_format="GLB",
        export_yup=True,
        export_apply=True,
        export_materials="EXPORT",
    )

    meta = {
        "category": category,
        "seed": seed,
        "output": output_glb,
        "license": "CC0-1.0 (Procedural Studio Asset)",
        "source": f"Blender 5.3 Procedural Generator ({category}, seed={seed})",
        "triangleCount": total_tris,
        "dimensionsMeters": {"x": round(dims.x, 3), "y": round(dims.z, 3), "z": round(dims.y, 3)},
        "collision": "simplified_colonly_proxy",
        "qualityRating": "procedural_modular",
        "replacementStatus": "PRODUCTION_PROCEDURAL",
    }
    meta_path = os.path.splitext(output_glb)[0] + ".meta.json"
    with open(meta_path, "w", encoding="utf-8") as f:
        json.dump(meta, f, indent=2)

    print(f"GENERATED_OK: {category} (seed={seed}, {total_tris} tris) -> {output_glb}")


if __name__ == "__main__":
    main()
