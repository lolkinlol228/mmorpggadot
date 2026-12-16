import bpy, sys
path = sys.argv[sys.argv.index('--') + 1]
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=path)
for o in bpy.data.objects:
    print('OBJ', o.type, o.name, [m.name for m in getattr(o.data, 'materials', [])] if o.type == 'MESH' else '', tuple(round(v, 2) for v in o.dimensions))
arm = next(o for o in bpy.data.objects if o.type == 'ARMATURE')
print('BONES', [b.name for b in arm.data.bones])
for a in bpy.data.actions:
    print('ACT', a.name, tuple(int(x) for x in a.frame_range))
