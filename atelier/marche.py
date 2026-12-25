import bpy,math,random
from pathlib import Path
from mathutils import Vector
root=Path(__file__).resolve().parents[1]
c=root/'atelier/cc0'
out=root/'jeu/art'
for name,target,budget in [('grass_medium_01','herbe',270),('shrub_01','buisson',3500),('bananas','bananes',1000),('sweet_potato','tubercule',240),('wicker_basket_01','panier',2000)]:
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.gltf(filepath=str(c/name/(name+'.gltf')))
    obs=[o for o in bpy.context.scene.objects if o.type=='MESH']
    ob=next((o for o in obs if 'bunch' in o.name or 'mid_b' in o.name),obs[0])
    bpy.ops.object.select_all(action='DESELECT'); ob.select_set(True)
    bpy.context.view_layer.objects.active=ob
    bpy.ops.object.transform_apply(location=False,rotation=True,scale=True)
    bpy.ops.object.origin_set(type='ORIGIN_GEOMETRY',center='BOUNDS')
    ob.location=(0,0,ob.dimensions.z*.5)
    print(name,ob.dimensions[:],len(ob.data.polygons))
    if name=='shrub_01':
        import bmesh
        bm=bmesh.new();bm.from_mesh(ob.data);rng=random.Random(55)
        for v in bm.verts: v.tag=False
        for v in bm.verts:
            if v.tag: continue
            island=[]; stack=[v];v.tag=True
            while stack:
                a=stack.pop();island.append(a)
                for e in a.link_edges:
                    b=e.other_vert(a)
                    if not b.tag: b.tag=True;stack.append(b)
            if len(island)<60 and rng.random()>.09:
                for a in island: a.select=True
            else:
                for a in island: a.select=False
        bmesh.ops.delete(bm,geom=[v for v in bm.verts if v.select],context='VERTS')
        bm.to_mesh(ob.data);bm.free()
    if len(ob.data.polygons)>budget:
        m=ob.modifiers.new('Mobile','DECIMATE');m.ratio=budget/len(ob.data.polygons)
    for mat in ob.data.materials:
        bs=next(n for n in mat.node_tree.nodes if n.type=='BSDF_PRINCIPLED')
        for socket in ['Normal','Metallic','Roughness']:
            for link in list(bs.inputs[socket].links): mat.node_tree.links.remove(link)
        bs.inputs['Roughness'].default_value=.86
    for im in bpy.data.images:
        if im.size[0]>512: im.scale(512,512)
    bpy.ops.export_scene.gltf(filepath=str(out/(target+'.glb')),use_selection=True,export_apply=True)
