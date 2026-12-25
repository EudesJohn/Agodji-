extends RefCounted

# Décentrer le motif sans incliner les verticales ni déplacer le point de vue.
static func _viser(direction:Vector3,angle:float,portrait:bool)->Basis:
	var azimut=atan2(direction.x,direction.z)
	if portrait:
		return Basis.from_euler(Vector3(-asin(direction.y)-angle,azimut,0.))
	var pente=direction.y/cos(angle)
	if absf(pente)>1.: # Vue presque à la verticale : plus d'horizon à maintenir.
		return Basis.looking_at(-direction,Vector3.FORWARD)*Basis(Vector3.UP,angle)
	var inclinaison=-asin(pente)
	azimut+=atan2(tan(angle),cos(inclinaison))
	return Basis.from_euler(Vector3(inclinaison,azimut,0.))

static func cadrer(cam,hero,point:Vector3,depuis:Vector3,largeur:float)->bool:
	if largeur<=0. or not is_finite(largeur) or not point.is_finite() or not depuis.is_finite() or depuis.is_zero_approx(): return false
	var taille=cam.get_viewport().get_visible_rect().size
	var portrait=taille.y>taille.x
	var panneau=minf(530.,taille.y*.47) if portrait else 652.
	var libre=taille-(Vector2.DOWN if portrait else Vector2.RIGHT)*panneau
	var pixels=minf(libre.x*.64,libre.y*.55)
	if pixels<=0.: return false
	var dimension=taille.y if cam.keep_aspect==Camera3D.KEEP_HEIGHT else taille.x
	var espace=cam.get_world_3d().direct_space_state
	# Le quartier partage un seul corps statique. Seules les formes qui contiennent
	# le motif lui-même peuvent traverser le champ, jamais le corps entier.
	var centre=PhysicsPointQueryParameters3D.new()
	centre.position=point
	centre.collision_mask=1
	var coeur=espace.intersect_point(centre)
	var sonde=PhysicsShapeQueryParameters3D.new()
	sonde.collision_mask=3 # Décor et autres personnages.
	sonde.exclude=[hero.get_rid()]
	sonde.shape=cam.camera_probe
	var champ=PhysicsShapeQueryParameters3D.new()
	champ.collision_mask=sonde.collision_mask
	champ.exclude=sonde.exclude
	var volume=ConvexPolygonShape3D.new()
	champ.shape=volume
	var r=largeur*.5
	# Raccourcir la focale avec le recul pour conserver la taille du détail.
	for facteur in [2.75,2.1,1.65]:
		var focale=pixels*facteur
		var angle=atan2(panneau*.5,focale)
		var recul=largeur*facteur/cos(angle)
		if recul*cos(angle)-r<=cam.near or recul+r>=cam.far: continue
		volume.points=PackedVector3Array([Vector3(-r,-r,0),Vector3(r,-r,0),Vector3(r,r,0),Vector3(-r,r,0),Vector3(0,0,recul)])
		for ecart in [0.,18.,-18.,36.,-36.]:
			var direction=depuis.normalized().rotated(Vector3.UP,deg_to_rad(ecart))
			var oeil=point+direction*recul
			sonde.transform=Transform3D(Basis.IDENTITY,oeil)
			if not espace.intersect_shape(sonde,1).is_empty(): continue
			var haut=Vector3.UP if absf(direction.y)<.99 else Vector3.FORWARD
			champ.transform=Transform3D(Basis.looking_at(-direction,haut),point)
			var libre_vue=true
			for obstacle in espace.intersect_shape(champ):
				if obstacle not in coeur:
					libre_vue=false
					break
			if not libre_vue: continue
			if cam.avant_dialogue.is_empty():
				cam.avant_dialogue={'pose':cam.transform,'fov':cam.fov,'visible':hero.avatar.visible}
			cam.global_transform=Transform3D(_viser(direction,angle,portrait),oeil)
			cam.fov=rad_to_deg(2.*atan2(dimension*.5,focale))
			var pied=Vector2(hero.global_position.x,hero.global_position.z)
			var proche=Geometry2D.get_closest_point_to_segment(pied,Vector2(point.x,point.z),Vector2(oeil.x,oeil.z))
			if pied.distance_to(proche)<r+.55: hero.avatar.hide()
			cam.reflet.global_position=point+direction*minf(recul,1.6)+Vector3.UP*.85
			cam.reflet.show()
			return true
	return false
