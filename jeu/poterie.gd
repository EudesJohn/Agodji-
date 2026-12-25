extends RefCounted

# Profils en coupe, de la base au fond intérieur, en unités de rayon.
const PROFILS=[
	[Vector2(.46,0),Vector2(.55,.09),Vector2(.88,.56),Vector2(1,.98),Vector2(.99,1.19),Vector2(.88,1.54),Vector2(.65,1.76),Vector2(.43,1.91),Vector2(.42,2.14),Vector2(.52,2.19),Vector2(.51,2.28),Vector2(.37,2.28),Vector2(.34,1.89),Vector2(.82,1.48),Vector2(.9,.98),Vector2(.48,.22),Vector2(0,.2)],
	[Vector2(.44,0),Vector2(.51,.09),Vector2(.81,.25),Vector2(.98,.55),Vector2(1,.69),Vector2(.93,.72),Vector2(.86,.54),Vector2(.72,.33),Vector2(.42,.17),Vector2(0,.14)],
	[Vector2(.52,0),Vector2(.61,.11),Vector2(.93,.49),Vector2(1,.86),Vector2(.94,1.15),Vector2(.74,1.32),Vector2(.77,1.43),Vector2(.64,1.43),Vector2(.62,1.26),Vector2(.85,1.07),Vector2(.9,.87),Vector2(.5,.18),Vector2(0,.16)]]
var formes={}

func forme(type:int):
	if formes.has(type): return formes[type]
	var outil=SurfaceTool.new()
	outil.begin(Mesh.PRIMITIVE_TRIANGLES)
	var lignes=PROFILS[type].duplicate()
	var tons=[Color('974123'),Color('83391e'),Color('593028')]
	# Deux traits de kaolin fictifs, réservés aux jarres de la famille.
	if type==0:
		for h in [1.45,1.38,1.32,1.25]:
			lignes.insert(5,Vector2(lerpf(.99,.88,(h-1.19)/.35),h))
	for j in range(1,lignes.size()):
		var couleur=tons[type]
		if type==0 and j in [6,8]: couleur=Color('ffe6ab')
		if j>=[16,6,8][type]: couleur=couleur.darkened(.5)
		for i in 36:
			for coin in [0,3,1,0,2,3]:
				var p=lignes[j-1+coin%2]
				var a=TAU*(i+(coin>>1))/36.
				var r=p.x*(1.+.009*sin(3.*a+p.y)+.005*cos(5.*a))
				outil.set_color(couleur.darkened(.045*(1.+sin(p.y*27.+a))))
				outil.add_vertex(Vector3(r*cos(a),p.y,r*sin(a)))
	outil.generate_normals()
	outil.index()
	var mesh=outil.commit()
	var mat=StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo=true
	mat.vertex_color_is_srgb=true
	mat.albedo_texture=preload('res://art/usure.jpg')
	mat.uv1_triplanar=true
	mat.uv1_scale=Vector3.ONE*.74
	mat.roughness=.93
	mesh.surface_set_material(0,mat)
	formes[type]=mesh
	return mesh

func poser(monde,p:Vector3,type:int,rayon:float):
	var vase=MeshInstance3D.new()
	vase.mesh=forme(type)
	vase.scale=Vector3.ONE*rayon
	vase.position=p
	monde.add_child(vase)
	return vase

func installer(monde,centre:Vector3):
	for i in 16:
		var p=centre+Vector3((i-7.5)*.23,1.22,1.24)
		var hauteur=.27+.025*cos(i*1.8)
		monde.block(p,Vector3(.233,hauteur,.025),'rouge',false)
		monde.block(p+Vector3(0,-hauteur*.31,.016),Vector3(.232,.023,.008),'chaux',false)
		if i%2==0:
			monde.block(p+Vector3(0,.029,.016),Vector3(.081,.081,.008),'ocre',false,Vector3(0,0,PI/4))
	for x in [-1.18,-.62,.91,1.31]:
		poser(monde,centre+Vector3(x,0,-.17),2,.24 if x<0 else .19)
	for i in 3:
		poser(monde,centre+Vector3(.05,.061*i,.24),1,.245)
	for x in [-1.27,-.82,-.42,.61,1.09]:
		poser(monde,centre+Vector3(x,0,.32),1,.176)
	for x in [-.25,.28]:
		poser(monde,centre+Vector3(x,0,-.21),0,.25)
	for x in [-1.23,1.23]:
		poser(monde,centre+Vector3(x,-.72,.88),0,.36)
		monde.collider(centre+Vector3(x,-.32,.88),Vector3(.49,.8,.49),true)
