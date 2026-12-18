import bpy, bmesh, sys, json, os, traceback

source, output = sys.argv[sys.argv.index("--") + 1:]
def analyze():
    ext = os.path.splitext(source)[1].lower()
    if ext == ".blend":
        bpy.ops.wm.open_mainfile(filepath=source, load_ui=False, use_scripts=False)
    else:
        bpy.ops.wm.read_factory_settings(use_empty=True)
        if ext == ".obj": bpy.ops.wm.obj_import(filepath=source)
        elif ext == ".stl": bpy.ops.wm.stl_import(filepath=source)
        elif ext == ".ply": bpy.ops.wm.ply_import(filepath=source)
        elif ext == ".fbx": bpy.ops.import_scene.fbx(filepath=source)
        elif ext in (".glb", ".gltf"): bpy.ops.import_scene.gltf(filepath=source)
        else: raise ValueError("Unsupported file type: " + ext)
    scene = bpy.context.scene
    graph = bpy.context.evaluated_depsgraph_get()
    rows = []
    for obj in scene.objects:
        if obj.type != "MESH": continue
        evaluated = obj.evaluated_get(graph)
        mesh = evaluated.to_mesh()
        bm = bmesh.new()
        try:
            bm.from_mesh(mesh)
            bm.transform(evaluated.matrix_world)
            # Shift near the origin to reduce floating-point cancellation.
            if bm.verts:
                origin = next(iter(bm.verts)).co.copy()
                if origin is not None:
                    for v in bm.verts: v.co -= origin
            bm.normal_update()
            boundary = sum(e.is_boundary for e in bm.edges)
            nonmanifold = sum(not e.is_manifold and not e.is_boundary for e in bm.edges)
            winding = sum(e.is_manifold and not e.is_contiguous for e in bm.edges)
            rows.append(dict(name=obj.name, volume=bm.calc_volume(), faces=len(bm.faces),
                boundary=boundary, nonmanifold=nonmanifold, winding=winding))
        finally:
            bm.free()
            evaluated.to_mesh_clear()
    if not rows: raise ValueError("No mesh objects found in the active scene.")
    units = scene.unit_settings
    # File formats with defined metre scale get the imported Blender scale.
    meters = None if ext in (".obj", ".stl", ".ply") else (units.scale_length if units.system != "NONE" else (1.0 if ext in (".glb", ".gltf", ".fbx") else None))
    return dict(objects=rows, scene_meters_per_unit=meters, scene_unit_system=units.system,
                total=sum(r["volume"] for r in rows))
try:
    result = analyze()
except Exception:
    result = {"error": traceback.format_exc()}
with open(output, "w", encoding="utf-8") as f:
    json.dump(result, f, allow_nan=False)


