extends SceneTree

var erreurs=0
var cam=Camera3D.new()

func _initialize(): call_deferred('run')

func capture(nom,position,cible,angle):
	cam.fov=angle
	cam.position=position
	cam.look_at(cible)
	for i in 3: await RenderingServer.frame_post_draw
	if root.get_texture().get_image().save_jpg('../atelier/pignons_'+nom+'.jpg',.96)!=OK:
		erreurs+=1

# Partir de chaque peau et s'arrêter à mi-épaisseur : le revers d'une
# autre face ne doit pas pouvoir masquer une erreur de sens.
func visible(faces,p,cote):
	var origine=p+Vector3.RIGHT*cote*.32
	for i in range(0,faces.size(),3):
		var a=faces[i]
		var b=faces[i+1]
		var c=faces[i+2]
		if (c-a).cross(b-a).x*cote<=0: continue
		if Geometry3D.segment_intersects_triangle(origine,p,a,b,c)!=null: return true
	return false

func run():
	var monde=preload('res://quartier.gd').new()
	root.add_child(monde)
	monde.quality(3)
	root.add_child(cam)
	var outil=preload('res://pignons.gd').new()
	var pignons=monde.get_node_or_null('Pignons')
	var maisons=[]
	var collisions=monde.solid.get_child_count()
	# Un pan +Z par maison ; ignorer les franges, le faîte et le portail.
	for pan in monde.batches.toit:
		var taille=pan.basis.get_scale()
		if not is_equal_approx(taille.y,.23) or pan.basis.z.y>=0 or is_zero_approx(pan.origin.x): continue
		var largeur=taille.z/.555
		var w=taille.x-1.34
		var d=largeur-2.4
		var x=pan.origin.x
		var z=pan.origin.z-largeur*.25-.5
		var h=pan.origin.y-largeur*.074-.15
		maisons.append([Vector3(x,h,z),w,d,pan*Vector3(0,-.5,-.35)])
		if not pignons: outil.maison(monde,x,z,w,d,h)
	if not pignons:
		outil.installer(monde)
		pignons=monde.get_node_or_null('Pignons')
	if maisons.size()!=8 or not pignons or collisions!=monde.solid.get_child_count():
		push_error('Maisons, lot de pignons ou collisions incorrects')
		quit(1)
		return
	var faces=pignons.mesh.get_faces()
	for maison in maisons:
		var p=maison[0]
		var d=maison[2]
		# Contrôler la terre sous le faîte et les deux retours de bois.
		var sondes=[maison[3]-Vector3.UP*.14,p+Vector3(0,.06,-d*.5-.17),p+Vector3(0,.1,d*.5+.8)]
		for s in [-1,1]:
			for cote in [-1,1]:
				for sonde in sondes:
					var point=sonde+Vector3.RIGHT*s*maison[1]*.5
					if not visible(faces,point,cote):
						print('Face absente ou inversée ',point,' côté ',cote)
						erreurs+=1
		if is_equal_approx(p.x,13.) and is_equal_approx(p.z,11.):
			await capture('combles',p+Vector3(-1.5,.34,.5),p+Vector3(4,.45,.5),46.)
	pignons.hide()
	await capture('avant',Vector3(2,1.65,9),Vector3(9,2.35,11.5),44.)
	pignons.show()
	await capture('exterieur',Vector3(2,1.65,9),Vector3(9,2.35,11.5),44.)
	await capture('nord',Vector3(.2,1.64,-16.4),Vector3(-5.5,2.35,-17.5),44.)
	await capture('place',Vector3(-2,1.65,6),Vector3(10,2.15,1),52.)
	print('Pignons : ',maisons.size(),' maisons, ',pignons.mesh.get_surface_count(),' surfaces, ',faces.size()/3,' triangles, erreurs ',erreurs)
	quit(erreurs)
