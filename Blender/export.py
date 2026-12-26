"""Export edited collections from the library, removing their display offsets."""
from pathlib import Path
import bpy
import sys

out = Path(bpy.data.filepath).parent.parent / 'GodotGame' / 'Models'
out.mkdir(parents=True, exist_ok=True)
keys = sys.argv[sys.argv.index('--')+1:] if '--' in sys.argv else []
library = bpy.context.scene.collection.children
for key in keys or library.keys():
    collection = library[key]
    anchor = collection.objects['Hull_' + key]
    offset = anchor.location.copy()
    bpy.ops.object.select_all(action='DESELECT')
    bpy.context.view_layer.objects.active = anchor
    roots = [obj for obj in collection.objects if not obj.parent]
    try:
        for obj in roots:
            obj.location -= offset
        for obj in collection.objects:
            obj.select_set(True)
        bpy.context.view_layer.update()
        bpy.ops.export_scene.gltf(
            filepath=str(out / (key + '.glb')), export_format='GLB',
            use_selection=True, export_apply=True, export_yup=True,
            export_animations=False, export_cameras=False, export_lights=False)
    finally:
        for obj in roots:
            obj.location += offset
