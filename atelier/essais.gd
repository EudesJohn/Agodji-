extends SceneTree

var g
var failed=0
var draw=false
func _initialize(): call_deferred('run')

func check(ok,desc):
	print('OK ' if ok else 'ECHEC ',desc)
	if not ok: failed+=1

func frame(count):
	for i in count: await physics_frame

func choisir():
	for b in g.ui.liste.get_children():
		if b is Button and b.is_visible_in_tree():
			b.pressed.emit()
			return

func photo(n):
	if not draw: return
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_jpg('../atelier/'+n+'.jpg',.91)

func walk(to,stop=1.3):
	for i in 620:
		var d=to-g.hero.position
		if d.length()<stop: break
		var axis=Vector2(d.x,d.z).rotated(g.cam.yaw)
		g.ui.controls.axes=axis.normalized()
		await physics_frame
		if g.duel.actif: break
	g.ui.controls.axes=Vector2.ZERO
	await frame(8)
	print('Position ',g.hero.position,' vers ',to)

func fight():
	var animation_verifiee=false
	var clips={}
	for i in 1100:
		if not g.jeu or g.ennemi.hp==0: break
		if g.hero.position.distance_to(g.ennemi.position)<1.47:
			g.action('Frapper')
			if g.duel.impact>0: clips[g.hero.anim.current_animation]=true
			if g.hero.anim.current_animation=='Sword_Attack': animation_verifiee=true
		await physics_frame
	check(animation_verifiee,'animation et frappe du sabre')
	check(clips.size()==3,'trois gestes distincts dans le duel')
	check(g.hero.corps.mesh==g.hero.ouverte,'main relâchée en fin de duel')
	check(g.ennemi.hp==0 and g.hero.hp>0,'duel gagné')

func run():
	draw=DisplayServer.get_name()!='headless'
	g=load('res://cour.tscn').instantiate()
	g.auto_pause=false
	root.add_child(g)
	root.set_disable_input(true)
	g.partie='user://banc-essais.cfg'
	await frame(6)
	print(g.ui.panel.get_global_rect(),g.ui.titre.get_global_rect())
	check(g.ui.titre.get_global_rect().intersects(g.ui.panel.get_global_rect()),'menu visible')
	await photo('menu')
	var vue_menu=g.cam.transform
	var obstacle=StaticBody3D.new()
	obstacle.position=Vector3(.13,1.46,11.7)
	var obstruction=CollisionShape3D.new()
	obstruction.shape=BoxShape3D.new()
	obstruction.shape.size=Vector3(1.3,.1,.2)
	obstacle.add_child(obstruction)
	g.add_child(obstacle)
	await frame(2)
	g.cam.yaw=0.
	g.cam.pitch=0.
	g.cam.placer(g.hero,g.duel,Vector2.ZERO,1.)
	var probe=PhysicsShapeQueryParameters3D.new()
	probe.shape=SphereShape3D.new()
	probe.shape.radius=.2
	probe.transform=Transform3D(Basis.IDENTITY,g.cam.global_position)
	probe.collision_mask=1
	check(g.cam.distance<2.5 and g.get_world_3d().direct_space_state.intersect_shape(probe).is_empty(),'caméra dégagée avant l’obstacle')
	obstacle.queue_free()
	await frame(1)
	g.cam.placer(g.hero,g.duel,Vector2.ZERO,1.)
	check(g.cam.distance>3.8,'recul après le bord de toiture')
	g.cam.transform=vue_menu
	if '--court' in OS.get_cmdline_user_args():
		quit(failed)
		return
	g.commencer(0)
	g.intro=0.
	await frame(15)
	await photo('quartier')
	check(g.hero.is_on_floor() and g.hero.anim.is_playing(),'sol et squelette')
	check(g.hero.arme!=null and g.ennemi.arme!=null,'armes liées aux personnages')
	check(g.hero.anim.has_animation('Sword_Attack') and g.hero.anim.has_animation('Sword_Idle'),'animations armées')
	check(g.sons.musique.playing and g.sons.vent.playing,'pistes audio')
	g.action('Vue')
	await frame(25)
	check(g.cam.distance<.1 and not g.hero.avatar.visible,'vue subjective')
	await photo('vue')
	g.action('Vue')
	await walk(g.adjovi.position)
	check(g.sons.pas_joues>1,'sons de déplacement')
	var avant=g.cam.transform
	g.action('Parler')
	check(g.adjovi.anim.active and g.adjovi.anim.current_animation=='Idle_Talking' and not g.cam.transform.is_equal_approx(avant),'prise de parole et cadrage')
	check(not g.jeu and g.ui.titre.text=='Adjovi','dialogue du marché')
	for bouton in g.ui.liste.get_children():
		if bouton is Button and bouton.text.contains('atelier'):
			bouton.pressed.emit()
			break
	check(g.hero.ecoute and g.ui.titre.text=='Le chemin de l’atelier' and g.mission.phase==0,'indice facultatif avant le départ')
	if g.jeu:
		quit(1)
		return
	choisir()
	check(not g.hero.ecoute and g.cam.transform.is_equal_approx(avant) and not g.cam.reflet.visible,'retour au point de vue initial')
	g.commencer(0,true)
	check(g.mission.phase==1 and g.hero.position.distance_to(g.adjovi.position)<2.5,'reprise au marché')
	await walk(g.ennemi.position)
	await frame(95)
	check(g.duel.actif and g.hero.arme.visible and g.ennemi.arme.visible,'armes sorties au début du duel')
	await photo('duel')
	await fight()
	if failed>0:
		quit(1)
		return
	await walk(g.kossi.position)
	check(g.accueil_kossi,'réaction de Kossi à l’arrivée de Sènami')
	g.action('Parler')
	check(g.kossi.action==0 and g.kossi.anim.current_animation=='Idle_Talking','le dialogue prend le relais du geste')
	if not g.jeu: choisir()
	check(g.mission.phase==3,'Kossi rejoint Sènami')
	await walk(g.adjovi.position)
	check(g.kossi.pas_spatial!=null and g.kossi.pas_spatial.stream!=null,'pas spatialisés de Kossi')
	await frame(40)
	var retour_marche=g.cam.transform
	g.action('Parler')
	check(not g.jeu and g.kossi.anim.active and g.adjovi.anim.current_animation=='Interact','retrouvailles au marché')
	for bouton in g.ui.liste.get_children():
		if bouton is Button and bouton.text.contains('Écouter Kossi'):
			bouton.pressed.emit()
			break
	check(g.ui.titre.text=='Kossi' and g.adjovi.ecoute and g.mission.phase==3,'réponse facultative de Kossi')
	if not g.jeu: choisir()
	check(g.cam.transform.is_equal_approx(retour_marche) and not g.adjovi.ecoute,'reprise de la caméra après les retrouvailles')
	check(g.mission.phase==4,'famille réunie')
	await walk(Vector3(0,0,-9),.55)
	await walk(g.mission.SORTIE,1.)
	await frame(120)
	print('Famille ',g.adjovi.position,' ',g.kossi.position)
	check(g.mission.result=='victoire','fin de l’histoire')
	await photo('fin')
	if not draw or '--complet' in OS.get_cmdline_user_args():
		g.commencer(1)
		await frame(1)
		await fight()
		await frame(120)
		await fight()
		await frame(120)
		check(g.mission.result=='victoire','campagne')
		g.commencer(3)
		await frame(950)
		check(g.mission.result=='échec','défaite sans action')
		g.commencer(3)
		for i in 3:
			await fight()
			await frame(120)
		check(g.mission.result=='victoire','survie')
		g.commencer(2)
		check(g.objets.all(func(vase): return vase.visible),'trois jarres disponibles dans les maisons')
		g.hero.position=Vector3(10,0,-20.3)
		g.action('Parler')
		check(g.mission.trouvailles.is_empty() and not g.interaction_proche(),'mur de la maison entre Sènami et la jarre')
		for p in g.OBJETS:
			g.hero.position=p
			g.action('Parler')
		g.hero.position=g.kossi.position+Vector3.RIGHT
		g.action('Parler')
		check(g.mission.cauris==42 and g.mission.histoire.size()==1,'exploration et récompense')
		g.commencer(0,true)
		check(g.mission.trouvailles.size()==3 and g.mission.mode==2,'persistance de l’inventaire')
		check(g.objets.all(func(vase): return not vase.visible),'jarres récupérées absentes à la reprise')
		g.sons.pas_volume=2
		g.sons.dernier.clear()
		for pos in [Vector3(0,0,11),Vector3(0,0,6),Vector3(13,0,1),Vector3(8,0,16)]:
			g.ui.controls.axes=Vector2.ZERO
			await frame(12)
			g.hero.position=pos
			g.ui.controls.axes=Vector2.UP
			await frame(21)
		g.ui.controls.axes=Vector2.ZERO
		check(g.sons.dernier.size()==4,'quatre sols sonores')
		g.sons.pas_volume=0
		var n=g.sons.pas_joues
		g.ui.controls.axes=Vector2.DOWN
		await frame(65)
		check(g.sons.pas_joues==n,'pas désactivés')
	print('Bilan ',failed,' erreur(s)')
	for player in g.sons.get_children(): player.stop()
	await create_timer(.2).timeout
	if not draw: OS.delay_msec(250)
	quit(1 if failed else 0)
