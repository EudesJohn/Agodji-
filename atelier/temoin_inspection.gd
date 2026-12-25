extends SceneTree

const Inspection=preload('res://inspection.gd')
const Acteur=preload('res://acteur.gd')
const JARRE=Vector3(8.12,.47,1.18)
const ETOFFE=Vector3(5.4,1.3,-29.)
const BOIS=preload('res://art/boisColor.jpg')
const TERRE=preload('res://art/laterite.jpg')
var cam=preload('res://vue.gd').new()
var ui=preload('res://interface.gd').new()
var hero=Acteur.new()
var decor=StaticBody3D.new()
var jarre:MeshInstance3D
var erreurs=0

func _initialize(): call_deferred('run')

func verifier(ok,message):
	if not ok:
		erreurs+=1
		push_error(message)

func boite(p,dimensions,texture=null):
	var col=CollisionShape3D.new()
	col.shape=BoxShape3D.new()
	col.shape.size=dimensions
	col.position=p
	decor.add_child(col)
	if texture:
		var bloc=MeshInstance3D.new()
		bloc.mesh=BoxMesh.new()
		bloc.mesh.size=dimensions
		var mat=StandardMaterial3D.new()
		mat.albedo_texture=texture
		mat.uv1_triplanar=true
		mat.uv1_scale=Vector3.ONE*(.5 if texture==TERRE else 1.)
		mat.roughness=.95
		bloc.mesh.material=mat
		col.add_child(bloc)
	return col

func installer():
	var soleil=DirectionalLight3D.new()
	soleil.rotation_degrees=Vector3(-36,-58,0)
	soleil.light_color=Color('ffe5c5')
	soleil.shadow_enabled=true
	soleil.directional_shadow_max_distance=14.
	root.add_child(soleil)
	cam.environment=Environment.new()
	cam.environment.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	cam.environment.ambient_light_color=Color('d2dfec')
	cam.environment.ambient_light_energy=.65
	root.add_child(decor)
	boite(Vector3(6,-.06,-14),Vector3(20,.12,48),TERRE)
	boite(JARRE+Vector3(.85,1,0),Vector3(.2,3.,12),TERRE)
	for i in range(-6,7):
		boite(JARRE+Vector3(0,-.45,.21*i),Vector3(.96,.04,.202),BOIS)
	var poterie=preload('res://poterie.gd').new()
	jarre=poterie.poser(decor,JARRE+Vector3.DOWN*.43,0,.325)
	boite(JARRE+Vector3.DOWN*.06,Vector3(.49,.74,.49))
	for s in [-1,1]: poterie.poser(decor,JARRE+Vector3(.15,-.43,s*.65),2,.23)
	var etal=Node3D.new()
	etal.position=ETOFFE
	etal.rotation.y=-PI*.5
	decor.add_child(etal)
	preload('res://etoffes.gd').installer(etal,Vector3(.38,-.77,.89))
	boite(ETOFFE+Vector3(.68,.45,0),Vector3(.2,3.6,12.),TERRE)
	boite(ETOFFE+Vector3(-.89,-.85,.38),Vector3(1.16,.16,3.2),BOIS)
	boite(ETOFFE+Vector3(.055,.82,.38),Vector3(.1,.12,3.35),BOIS)

func projection(nom,point,largeur):
	var taille=root.get_visible_rect().size
	var panneau=ui.boite_page.get_global_rect()
	var libre=root.get_visible_rect()
	if taille.y>taille.x:
		libre.size.y=minf(panneau.position.y,ui.centre_page.get_global_rect().position.y)
	else:
		libre.position.x=maxf(652.,panneau.end.x)
		libre.size.x=taille.x-libre.position.x
	var centre=cam.unproject_position(point)
	verifier(centre.distance_to(libre.get_center())<2.,nom+' : centre décalé '+str(centre))
	var limites=Rect2(centre,Vector2.ZERO)
	if point==JARRE:
		for sommet in jarre.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]:
			limites=limites.expand(cam.unproject_position(jarre.to_global(sommet)))
	else:
		for z in [-largeur*.5,largeur*.5]:
			for y in [-.81,.81]: limites=limites.expand(cam.unproject_position(point+Vector3(0,y,z)))
	verifier(libre.grow(-28).encloses(limites),nom+' : détail coupé '+str(limites))
	verifier(limites.size.x>minf(libre.size.x,libre.size.y)*.46,nom+' : détail trop petit')
	var vue=PhysicsRayQueryParameters3D.create(point,cam.global_position,3,[hero.get_rid()])
	verifier(not cam.is_position_behind(point) and cam.get_world_3d().direct_space_state.intersect_ray(vue).is_empty(),nom+' : axe obstrué')
	print(nom,' : centre ',centre,', limites ',limites,', recul %.2f m'%point.distance_to(cam.global_position))

func essayer(nom,point,largeur,depuis,attendu=true):
	var pose=cam.transform
	var fov=cam.fov
	var visible=hero.avatar.visible
	var angles=Vector2(cam.yaw,cam.pitch)
	var texte='Deux traits clairs entourent la jarre, juste au-dessus de la panse.' if point==JARRE else 'Sènami reconnaît la bordure claire des étoffes de sa tante.'
	ui.page('Les jarres de Kossi' if point==JARRE else 'Les étoffes d’Adjovi',texte,{'Retour':cam.quitter_dialogue.bind(hero)})
	var ok=Inspection.cadrer(cam,hero,point,depuis,largeur)
	verifier(ok==attendu,nom+' : résultat inattendu')
	verifier(Vector2(cam.yaw,cam.pitch)==angles,nom+' : rotation de jeu modifiée')
	if ok:
		verifier(not cam.avant_dialogue.is_empty() and not hero.avatar.visible,nom+' : avatar ou sauvegarde')
		var axe=point.direction_to(cam.global_position)
		if nom in ['obstacle','tiers']: verifier(axe.dot(depuis)<.99,nom+' : pas de contournement')
		else: verifier(axe.dot(depuis)>.999,nom+' : direction demandée perdue')
		await process_frame
		await process_frame
		projection(nom,point,largeur)
		if DisplayServer.get_name()!='headless' and nom in ['jarre','etoffe','obstacle']:
			await RenderingServer.frame_post_draw
			var chemin='../atelier/inspection_%s_%d.jpg'%[nom,root.size.x]
			verifier(root.get_texture().get_image().save_jpg(chemin,.95)==OK,nom+' : capture')
		cam.quitter_dialogue(hero)
	verifier(cam.avant_dialogue.is_empty() and not cam.reflet.visible,nom+' : plan encore actif')
	verifier(cam.transform.is_equal_approx(pose) and is_equal_approx(cam.fov,fov) and hero.avatar.visible==visible,nom+' : retour incomplet')

func run():
	root.add_child(cam)
	root.add_child(ui)
	root.add_child(hero)
	hero.setup(0,Vector3(7.25,0,1.18))
	hero.anim.active=false
	cam.yaw=1.13
	cam.pitch=-.27
	cam.position=Vector3(4,1.9,2.1)
	cam.rotation=Vector3(cam.pitch,cam.yaw,0)
	cam.fov=62.
	installer()
	await physics_frame
	await physics_frame
	var axe=Vector3(-1,.22,0).normalized()
	await essayer('jarre',JARRE,.65,axe)
	hero.avatar.hide()
	await essayer('etoffe',ETOFFE,1.25,Vector3(-1,.1,0).normalized())
	hero.avatar.show()
	# Le poteau entame le bord du motif sans couper le rayon central.
	var poteau=boite(JARRE+Vector3(-.84,.3,.145),Vector3(.12,1.6,.095),BOIS)
	await physics_frame
	await essayer('obstacle',JARRE,.65,axe)
	poteau.queue_free()
	var tiers=Acteur.new()
	root.add_child(tiers)
	tiers.setup(2,Vector3(7.08,0,1.18))
	await physics_frame
	await essayer('tiers',JARRE,.65,axe)
	verifier(tiers.avatar.visible,'Tiers masqué')
	tiers.queue_free()
	boite(JARRE+Vector3.LEFT*.65,Vector3(.12,4.,6.),TERRE)
	await physics_frame
	await essayer('mur',JARRE,.65,axe,false)
	print('Inspection ',root.size,' : ',erreurs,' erreur(s)')
	quit(erreurs)
