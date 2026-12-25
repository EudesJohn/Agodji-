extends Node3D

var sun=DirectionalLight3D.new()
var grid=AStarGrid2D.new()
var mats={}
var batches={}
var solid=StaticBody3D.new()
var trees=[]
var rng=RandomNumberGenerator.new()
var env=Environment.new()
var plantes=[]
var props={}
var jars=[]

var poterie=preload('res://poterie.gd').new()

func _ready():
	rng.seed=1892
	add_child(solid)
	grid.region=Rect2i(-40,-44,81,89)
	grid.cell_size=Vector2(.5,.5)
	grid.diagonal_mode=AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	grid.update()
	var world=WorldEnvironment.new()
	var sky=PanoramaSkyMaterial.new()
	sky.panorama=preload("res://art/ciel.jpg")
	world.environment=env
	env.sky=Sky.new()
	env.sky.sky_material=sky
	env.background_mode=Environment.BG_SKY
	env.background_energy_multiplier=1.3
	env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color=Color('d2dfec')
	env.ambient_light_energy=.58
	env.fog_light_color=Color('f3ddbf')
	env.fog_density=.0028
	env.fog_enabled=true
	add_child(world)
	add_child(sun)
	sun.rotation_degrees=Vector3(-26,-61,0)
	sun.light_color=Color('ffe4c2')
	sun.light_energy=1.08
	sun.shadow_enabled=true
	sun.shadow_bias=.06
	var piste=ShaderMaterial.new()
	piste.shader=preload('res://piste.gdshader')
	var cartes={'graviers':'solColor','terre':'poussiere','relief':'solNormalGL','passage':'passage'}
	for key in cartes:
		piste.set_shader_parameter(key,load('res://art/'+cartes[key]+'.jpg'))
	mats.sol=piste
	for kind in ['terre','bois','toit']:
		var m=StandardMaterial3D.new()
		var tex={'terre':'laterite','bois':'boisColor','toit':'chaume'}[kind]
		m.albedo_texture=load('res://art/'+tex+'.jpg')
		m.normal_enabled=true
		m.normal_texture=load('res://art/'+('boisNormalGL' if kind=='bois' else tex+'_n')+'.jpg')
		m.normal_scale=.7
		m.roughness=.97
		m.texture_filter=BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
		m.uv1_triplanar=true
		m.uv1_world_triplanar=true
		m.uv1_scale=Vector3.ONE*{'terre':.33,'bois':.68,'toit':.43}[kind]
		m.albedo_color=Color({'terre':'e9d7cc','bois':'987058','toit':'dfcaaa'}[kind])
		mats[kind]=m
	for item in [['ocre','d59e65'],['chaux','ffe2af'],['rouge','a53b23'],['ombre','774431'],['indigo','314050']]:
		var m=mats.terre.duplicate()
		m.albedo_texture=preload('res://art/usure.jpg')
		m.albedo_color=Color(item[1])
		mats[item[0]]=m
	block(Vector3(0,-.22,0),Vector3(110,.44,110),'sol',false)
	collider(Vector3(0,-.22,0),Vector3(110,.44,110),false)
	for s in [-1,1]:
		wall(s*19,0,.65,42,2.75)
		wall(0,s*21,39,.65,2.7)
		wall(s*10.5,-13,17,.6,2.65)
		wall(s*2.2,-13,.9,2,3.3)
		for z in [-9,1,11]: house(s*13,z,8,6)
		for z in [-5,7,16]: tree(s*rng.randf_range(6.8,8.5),z,rng.randf_range(1.1,1.7))
		for i in 5: tree(s*rng.randf_range(19.8,25),i*10-19,1.9)
	for i in 8: tree(i*5-18,-22-rng.randf_range(0,4),rng.randf_range(1.5,2.4))
	for x in [-10,10]: house(x,-18,9,4)
	block(Vector3(0,3.18,-13),Vector3(5.6,.56,2.4),'rouge')
	roof(0,-13,6.5,4.3,3.42)
	for i in [-3,-2,-1,1,2,3]:
		var x=signi(i)*(abs(i)*2.3+1)
		block(Vector3(x,1.55,-12.66),Vector3(1.55,1.07,.12),'chaux',false)
		block(Vector3(x,1.55,-12.57),Vector3(.65,.65,.09),'rouge',false,Vector3(0,0,.785))
		block(Vector3(x,1.55,-12.51),Vector3(.32,.32,.08),'indigo',false,Vector3(0,0,.785))
	for p in [Vector2(-5,4),Vector2(6,11),Vector2(6,-9)]: stall(p.x,p.y)
	for i in 42:
		var x=rng.randf_range(-18,18)
		var z=rng.randf_range(-19,19)
		if absf(x)<5.2: continue
		if absf(x)>8.5 and absf(x)<17.5: continue
		var k=rng.randf_range(.55,1.14)
		prop('buisson',Vector3(x,0,z),k,rng.randf_range(0,TAU))
	for i in 320:
		var x=rng.randf_range(-18,18)
		var z=rng.randf_range(-19,19)
		if absf(x)<4.7 and absf(z)<17: continue
		if absf(x)>9 and absf(x)<17 and z<15: continue
		prop('herbe',Vector3(x,-.025,z),rng.randf_range(.7,2.3),rng.randf_range(0,TAU))
	preload('res://abords.gd').new().installer(self)
	for key in props:
		var src=load('res://art/'+key+'.glb').instantiate()
		var child=src.find_children('*','MeshInstance3D')[0]
		var mm=MultiMesh.new()
		mm.transform_format=MultiMesh.TRANSFORM_3D
		mm.mesh=child.mesh
		if key=='herbe':
			var mat=mm.mesh.surface_get_material(0)
			mat.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
			mat.alpha_scissor_threshold=.36
		mm.instance_count=props[key].size()
		for i in mm.instance_count: mm.set_instance_transform(i,props[key][i]*child.transform)
		var renderer=MultiMeshInstance3D.new()
		renderer.multimesh=mm
		if key in ['herbe','buisson']:
			plantes.append(renderer)
			renderer.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(renderer)
		src.free()
	for i in 32:
		var x=rng.randf_range(-17,17)
		var z=rng.randf_range(-12,18)
		if absf(x)>7: jar(x,z,rng.randf_range(.2,.43))
	for key in batches:
		var mm=MultiMesh.new()
		mm.transform_format=MultiMesh.TRANSFORM_3D
		mm.mesh=BoxMesh.new()
		mm.mesh.material=mats[key]
		mm.instance_count=batches[key].size()
		for i in mm.instance_count: mm.set_instance_transform(i,batches[key][i])
		var renderer=MultiMeshInstance3D.new()
		renderer.multimesh=mm
		add_child(renderer)

func block(p:Vector3,size:Vector3,kind:String,collision:=true,rot:=Vector3.ZERO):
	if not batches.has(kind): batches[kind]=[]
	batches[kind].append(Transform3D(Basis.from_euler(rot)*Basis.from_scale(size),p))
	if collision: collider(p,size,p.y-size.y*.5<1.75)

func collider(p:Vector3,size:Vector3,nav:bool):
	var col=CollisionShape3D.new()
	col.shape=BoxShape3D.new()
	col.shape.size=size
	col.position=p
	solid.add_child(col)
	if nav:
		var a=Vector2(p.x,p.z)*2
		var d=Vector2(size.x,size.z)+Vector2.ONE*.94
		var start=Vector2i((a-d).ceil())
		grid.fill_solid_region(Rect2i(start,Vector2i((a+d).floor())-start+Vector2i.ONE).intersection(grid.region))

func wall(x,z,w,d,h):
	block(Vector3(x,h*.5,z),Vector3(w,h,d),'terre')
	block(Vector3(x,h,z),Vector3(w+.08,.14,d+.08),'ocre',false)
	block(Vector3(x,.21,z),Vector3(w+.06,.42,d+.06),'ombre',false)

func roof(x,z,w,d,h):
	for s in [-1,1]:
		block(Vector3(x,h+d*.074,z+s*d*.25),Vector3(w,.23,d*.555),'toit',false,Vector3(.32*s,0,0))
		collider(Vector3(x,h+d*.074,z+s*d*.25),Vector3(w,.3,d*.555),false)
		solid.get_child(-1).rotation.x=.32*s
		for i in 6:
			block(Vector3(x,h-.08+i*.048,z+s*(d*.5-i*.14)),Vector3(w+.14,.105,.27),'toit',false,Vector3(.32*s,0,0))
		var count=ceili(w/.146)
		for i in count:
			var u=x-w*.5+(i+.5)*w/count
			var l=.34+.077*sin(u*12)+.038*cos(u*35)
			block(Vector3(u,h-.094,z+s*d*.5),Vector3(w/count+.018,.118,l),'toit',false,Vector3(.42*s,.045*sin(i*32),.04*cos(i*14)))
		for i in int(w/.58):
			block(Vector3(x-w*.5+.38+i*.58,h-.205,z+s*(d*.5-.16)),Vector3(.083,.115,.49),'bois',false,Vector3(.32*s,0,0))
	block(Vector3(x,h+d*.153,z),Vector3(w,.27,.36),'toit',false)
	block(Vector3(x,h-.21,z),Vector3(w-.25,.15,d-.3),'bois')

func house(x,z,w,d):
	var h=rng.randf_range(2.34,2.75)
	block(Vector3(x,.006,z),Vector3(w,.01,d),'bois',false)
	wall(x,z-d*.5,w,.32,h)
	for s in [-1,1]:
		wall(x+s*w*.5,z,.32,d,h)
		wall(x+s*(w*.25+.42),z+d*.5,w*.5-.84,.34,h)
		for t in [1.4,w*.5-.2]:
			block(Vector3(x+s*t,h*.5,z+d*.5+1),Vector3(.14,h,.14),'bois')
		block(Vector3(x+s*1.72,1.32,z+d*.5+.19),Vector3(1,.9,.07),'bois',false)
		# Volets en retrait et linteaux sur les façades de la place.
		for dz in [-1.45,1.28]:
			var centre=Vector3(x+s*(w*.5+.19),1.48,z+dz)
			block(centre,Vector3(.07,.89,1.09),'ombre',false)
			for i in 7:
				block(centre+Vector3(.05,0,(i-3)*.14),Vector3(.072,.82,.12),'bois',false)
			for t in [-1,1]:
				block(centre+Vector3(.05,t*.48,0),Vector3(.23,.115,1.33),'bois',false)
				block(centre+Vector3(.08,t*.24,0),Vector3(.09,.08,1.05),'bois',false)
		jar(x+s*2.8,z+d*.5+.6,.33)
	block(Vector3(x,h-.18,z+d*.5),Vector3(w,.34,.42),'ocre')
	roof(x,z+.5,w+1.34,d+2.4,h+.15)

func stall(x,z):
	for s in [-1,1]:
		for t in [-1,1]:
			var h=2.22-t*.11
			block(Vector3(x+s*1.62,h*.5,z+t*.91),Vector3(.086,h,.086),'bois')
			block(Vector3(x+s*1.38,.28,z+t*.44),Vector3(.115,.56,.115),'bois',false)
		block(Vector3(x,2.18-s*.11,z+s*.91),Vector3(3.43,.085,.09),'bois',false)
		block(Vector3(x,.49,z+s*.44),Vector3(2.8,.14,.07),'bois',false)
	var toile='rouge' if z<0 else 'indigo'
	for i in 9: block(Vector3(x-1.64+i*.41,2.25,z),Vector3(.417,.06,2.53),toile if i%3 else 'chaux',false,Vector3(.12,0,0))
	collider(Vector3(x,2.25,z),Vector3(3.7,.095,2.53),false)
	solid.get_child(-1).rotation.x=.12
	block(Vector3(x,.64,z),Vector3(3.23,.16,1.16),'bois')
	if x<0:
		preload('res://etoffes.gd').installer(self,Vector3(x,.72,z))
	elif z<0:
		poterie.installer(self,Vector3(x,.72,z))
		return
	for i in 4:
		var p=Vector3(x-1.16+i*.76,.72,z)
		var angle=rng.randf_range(-.25,.25)
		if x<0: continue
		prop('panier',p,1.58,angle)
		if i%2==0:
			for j in 3: prop('bananes',p+Vector3((j-1)*.13,.095,0),1.13,j*.65)
		else:
			for j in 13:
				prop('tubercule',p+Vector3(.16*cos(j*2.4),.105+.045*(j%3),.106*sin(j*2.4)),1.29,j*2.4)
	for s in [-1,1]: jar(x+s*1.23,z+(.97 if x<0 else .79),.3)

func prop(key,p,k,yaw):
	if not props.has(key): props[key]=[]
	props[key].append(Transform3D(Basis(Vector3.UP,yaw).scaled(Vector3.ONE*k),p))

func pottery():
	var st=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var profile=[Vector2(.42,0),Vector2(.53,.09),Vector2(.84,.48),Vector2(.98,.83),Vector2(1.,1.1),Vector2(.95,1.37),Vector2(.78,1.61),Vector2(.48,1.84),Vector2(.45,1.98),Vector2(.54,2.05),Vector2(.55,2.13),Vector2(.43,2.16),Vector2(.4,2.04),Vector2(.38,1.86),Vector2(.84,1.36),Vector2(.09,.3)]
	for j in range(1,profile.size()):
		for i in 28:
			for offset in [0,3,1,0,2,3]:
				var p=profile[j-1+offset%2]
				var a=TAU*(i+(offset>>1))/28.
				st.add_vertex(Vector3(p.x*cos(a),p.y,p.x*sin(a)))
	st.generate_normals()
	st.index()
	var mesh=st.commit()
	mesh.surface_set_material(0,mats.ombre)
	jars.append(mesh)

func jar(x,z,r,y=0.0):
	var v=MeshInstance3D.new()
	if jars.is_empty(): pottery()
	v.mesh=jars[0]
	v.scale=Vector3(r,r*1.17,r)
	v.position=Vector3(x,y,z)
	add_child(v)
	var rim=MeshInstance3D.new()
	rim.mesh=TorusMesh.new()
	rim.mesh.rings=14
	rim.mesh.ring_segments=6
	rim.mesh.material=mats.ocre
	rim.position=Vector3(x,y+2.46*r,z)
	rim.scale=Vector3(r*.58,r*.23,r*.58)
	add_child(rim)

func tree(x,z,k):
	var t=preload('res://art/arbre.glb').instantiate()
	t.position=Vector3(x,-.06,z)
	t.rotation.y=rng.randf()*TAU
	t.scale=Vector3.ONE*k
	add_child(t)
	trees.append(t)
	if absf(x)<18 and absf(z)<20: collider(Vector3(x,1,z),Vector3(.42,2,.42),true)

func quality(level:int):
	for p in plantes: p.multimesh.visible_instance_count=int(p.multimesh.instance_count*[.25,.56,.85,1.][level])
	sun.shadow_enabled=level>0
	sun.directional_shadow_max_distance=[0,15,27,46][level]
	env.fog_enabled=level>0
	for t in trees: t.visible=level>=2 or t.position.length()<18 or (level==1 and t.get_index()%2==0)
	get_viewport().scaling_3d_scale=[.58,.72,.88,1.0][level]
	Engine.max_fps=[30,45,60,60][level]

func route(a:Vector3,b:Vector3):
	var start=Vector2i(roundi(a.x*2),roundi(a.z*2))
	var end=Vector2i(roundi(b.x*2),roundi(b.z*2))
	if not grid.is_in_boundsv(start) or not grid.is_in_boundsv(end): return Vector3.ZERO
	var path=grid.get_point_path(start,end,true)
	if path.size()<2: return (b-a).slide(Vector3.UP).normalized()
	var p=path[mini(2,path.size()-1)]
	return (Vector3(p.x,a.y,p.y)-a).normalized()
