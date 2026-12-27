"""
Warsaw Autonomous Asset Processor (Blender 5.3+ Background Script)
Usage:
  blender --background --python WarsawGodot4/tools/blender_process_asset.py -- <input_path> <output_glb> [--lod] [--col]

Normalizes transforms, grounds origin to Z=0 (Y=0 in glTF), optionally builds a
simplified bounding collision mesh (-colonly) and decimated LOD1, exports Godot-ready
GLB, and emits a sibling .meta.json report for ASSET_REGISTRY.json.
"""

import json
import os
import sys
import bpy
from mathutils import Vector


def parse_args():
    argv = sys.argv
    if "--" not in argv:
        raise SystemExit("Missing '-- <input_path> <output_glb>' arguments.")
    args = argv[argv.index("--") + 1 :]
    if len(args) < 2:
        raise SystemExit("Usage: ... -- <input_path> <output_glb> [--lod] [--col]")
    return {
        "input_path": os.path.abspath(args[0]),
        "output_glb": os.path.abspath(args[1]),
        "gen_lod": "--lod" in args[2:],
        "gen_col": "--col" in args[2:],
    }


def clear_scene():
    bpy.ops.wm.read_factory_settings(use_empty=True)


def import_source(path):
    ext = os.path.splitext(path)[1].lower()
    if ext == ".blend":
        bpy.ops.wm.open_mainfile(filepath=path)
    elif ext in (".glb", ".gltf"):
        bpy.ops.import_scene.gltf(filepath=path)
    elif ext == ".fbx":
        bpy.ops.import_scene.fbx(filepath=path)
    elif ext == ".obj":
        bpy.ops.wm.obj_import(filepath=path)
    else:
        raise SystemExit(f"Unsupported input format: {ext}")


def compute_world_bounds(mesh_objs):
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
    return min_v, max_v


def main():
    cfg = parse_args()
    clear_scene()
    import_source(cfg["input_path"])

    mesh_objs = [o for o in bpy.context.scene.objects if o.type == "MESH"]
    if not mesh_objs:
        raise SystemExit(f"No mesh objects found in {cfg['input_path']}")

    # Apply transforms and ground bottom to Z=0 (which maps to Y=0 in glTF)
    bpy.ops.object.select_all(action="DESELECT")
    for obj in mesh_objs:
        obj.select_set(True)
    bpy.context.view_layer.objects.active = mesh_objs[0]
    bpy.ops.object.transform_apply(location=False, rotation=True, scale=True)

    min_v, max_v = compute_world_bounds(mesh_objs)
    center_xy = Vector(((min_v.x + max_v.x) * 0.5, (min_v.y + max_v.y) * 0.5, min_v.z))
    for obj in mesh_objs:
        if obj.parent is None:
            obj.location -= center_xy

    total_tris = sum(
        sum(max(0, len(p.vertices) - 2) for p in obj.data.polygons)
        for obj in mesh_objs
    )
    dims = max_v - min_v

    # Optional simplified Godot collision proxy (-colonly)
    if cfg["gen_col"]:
        bpy.ops.mesh.primitive_cube_add(
            size=1.0,
            location=(0.0, 0.0, dims.z * 0.5),
            scale=(dims.x, dims.y, dims.z),
        )
        col_obj = bpy.context.active_object
        col_obj.name = "AssetBounds-colonly"

    # Optional decimated LOD1 mesh if polygon count is substantial
    has_lod = False
    if cfg["gen_lod"] and total_tris > 1500:
        for obj in list(mesh_objs):
            lod = obj.copy()
            lod.data = obj.data.copy()
            lod.name = f"{obj.name}_LOD1"
            bpy.context.collection.objects.link(lod)
            mod = lod.modifiers.new(name="LODDecimate", type="DECIMATE")
            mod.ratio = 0.45
            has_lod = True

    os.makedirs(os.path.dirname(cfg["output_glb"]), exist_ok=True)
    bpy.ops.export_scene.gltf(
        filepath=cfg["output_glb"],
        export_format="GLB",
        export_yup=True,
        export_apply=True,
        export_materials="EXPORT",
    )

    meta = {
        "source": cfg["input_path"],
        "output": cfg["output_glb"],
        "meshCount": len(mesh_objs),
        "triangleCount": total_tris,
        "dimensionsMeters": {
            "x": round(dims.x, 3),
            "y": round(dims.z, 3),
            "z": round(dims.y, 3),
        },
        "hasCollisionProxy": cfg["gen_col"],
        "hasLOD1": has_lod,
        "blenderVersion": bpy.app.version_string,
    }
    meta_path = os.path.splitext(cfg["output_glb"])[0] + ".meta.json"
    with open(meta_path, "w", encoding="utf-8") as f:
        json.dump(meta, f, indent=2)

    print(f"PROCESSED_OK: {cfg['output_glb']} ({total_tris} tris)")


if __name__ == "__main__":
    main()
