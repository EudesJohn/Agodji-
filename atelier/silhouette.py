import bpy, sys
from pathlib import Path

work=Path(__file__).parent
bpy.ops.wm.read_factory_settings(use_empty=True)
adjovi='--adjovi' in sys.argv
source='Adjovi' if adjovi else 'Capitaine senanmi'
bpy.ops.import_scene.gltf(filepath=f'D:/Jeux Benin/Personnage 3D/{source}.glb')
ob=next(o for o in bpy.context.scene.objects if o.type=='MESH')
bpy.context.view_layer.objects.active=ob
ob.select_set(True)
bpy.ops.object.transform_apply(location=True,rotation=True,scale=True)
mod=ob.modifiers.new('Silhouette','DECIMATE')
mod.ratio=min(1,67000/len(ob.data.polygons))
bpy.ops.object.modifier_apply(modifier=mod.name)
for p in ob.data.polygons: p.use_smooth=True
for im in bpy.data.images:
    if im.size[0]>2048: im.scale(2048,2048)
nom='silhouette_adjovi.glb' if adjovi else 'silhouette.glb'
bpy.ops.export_scene.gltf(filepath=str(work/nom),export_image_format='JPEG',export_jpeg_quality=91)
