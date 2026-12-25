import bpy, math, random
from pathlib import Path
out=Path(__file__).resolve().parents[1]/'jeu/art'
bpy.ops.wm.read_factory_settings(use_empty=True)
sky=bpy.data.images.load(str(Path(__file__).parent/'cc0/sky.hdr'))
scene=bpy.context.scene
scene.view_settings.view_transform='AgX'
scene.view_settings.exposure=-1.7
scene.render.image_settings.file_format='JPEG'
sky.save_render(str(out/'ciel.jpg'))
src=Path('D:/Jeux Benin/agojie-autonome/assets/pc_reference/vegetation/tree_small_02_canopy_v002.glb')
bpy.ops.import_scene.gltf(filepath=str(src))
for ob in bpy.context.scene.objects:
    if ob.type=='MESH':
        print(ob.name,ob.dimensions[:],ob.location[:],len(ob.data.polygons))
        for m in ob.data.materials: print(m.name)
        if len(ob.data.polygons)>9000:
            mod=ob.modifiers.new('Mobile','DECIMATE');mod.ratio=.39
for im in bpy.data.images:
    if im!=sky and im.size[0]>512: im.scale(512,512)
bpy.ops.export_scene.gltf(filepath=str(out/'arbre.glb'),export_apply=True)
