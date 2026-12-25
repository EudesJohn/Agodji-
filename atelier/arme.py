import bpy, math
from mathutils import Vector
from pathlib import Path

out=Path(__file__).resolve().parents[1]/'jeu/art/sabre.glb'
bpy.ops.wm.read_factory_settings(use_empty=True)

def metal(name,color,metallic,roughness):
    m=bpy.data.materials.new(name);m.diffuse_color=(*color,1);m.use_nodes=True
    p=m.node_tree.nodes.get('Principled BSDF')
    p.inputs['Base Color'].default_value=(*color,1)
    p.inputs['Metallic'].default_value=metallic
    p.inputs['Roughness'].default_value=roughness
    return m

steel=metal('Fer patiné',(0.34,.39,.37),.78,.3)
edge=metal('Tranchant',(0.68,.69,.62),.83,.24)
bronze=metal('Laiton assombri',(.34,.19,.075),.72,.37)
wood=metal('Bois sombre',(.105,.052,.026),0,.76)

# Silhouette courte et sobre, destinée à l'accessoire de combat fictif du jeu.
# L'origine reste au creux de la poignée; la lame s'étend sur l'axe Z de Blender.
stations=[(.17,.024),(.23,.029),(.43,.027),(.59,.019),(.68,.008)]
verts=[]
for z,w in stations:
    verts.extend([(-w,-.004,z),(0,-.010,z),(w,-.004,z),(0,.006,z)])
faces=[]
for j in range(len(stations)-1):
    for k in range(4): faces.append((j*4+k,j*4+(k+1)%4,(j+1)*4+(k+1)%4,(j+1)*4+k))
faces.extend([(0,3,2,1),(len(verts)-4,len(verts)-3,len(verts)-2,len(verts)-1)])
mesh=bpy.data.meshes.new('Lame courbe');mesh.from_pydata(verts,[],faces);mesh.update()
blade=bpy.data.objects.new('Lame',mesh);bpy.context.collection.objects.link(blade);blade.data.materials.append(steel);blade.data.materials.append(edge)
for p in blade.data.polygons:
    p.material_index=1 if p.index%4 in (0,2) else 0
    p.use_smooth=True

def bevel(obj,width=.004):
    mod=obj.modifiers.new('Arêtes adoucies','BEVEL');mod.width=width;mod.segments=2
    bpy.context.view_layer.objects.active=obj;bpy.ops.object.modifier_apply(modifier=mod.name)

bpy.ops.mesh.primitive_cylinder_add(vertices=12,radius=.014,depth=.145,location=(0,0,.075))
grip=bpy.context.object;grip.name='Poignée en bois';grip.data.materials.append(wood);bevel(grip,.003)

bpy.ops.mesh.primitive_uv_sphere_add(segments=16,ring_count=8,radius=1,location=(0,0,.003))
pommel=bpy.context.object;pommel.name='Pommeau';pommel.scale=(.022,.022,.021);pommel.data.materials.append(bronze)

bpy.ops.mesh.primitive_cube_add(size=1,location=(0,0,.165))
guard=bpy.context.object;guard.name='Garde';guard.dimensions=(.17,.026,.018);bpy.ops.object.transform_apply(location=False,rotation=False,scale=True)
guard.data.materials.append(bronze);bevel(guard,.006)

for z in [.032,.12]:
    bpy.ops.mesh.primitive_torus_add(major_radius=.0145,minor_radius=.0025,major_segments=12,minor_segments=6,location=(0,0,z))
    ring=bpy.context.object;ring.name='Bague de poignée';ring.data.materials.append(bronze)

# Exporter la poignée comme origine donne un point d'attache stable dans Godot.
bpy.ops.object.select_all(action='SELECT')
bpy.context.view_layer.objects.active=blade
bpy.ops.export_scene.gltf(filepath=str(out),export_format='GLB',use_selection=True,export_apply=True,export_yup=True)
print('Arme exportée :',out)
