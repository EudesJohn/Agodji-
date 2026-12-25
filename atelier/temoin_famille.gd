extends SceneTree

func _initialize(): call_deferred('run')

func run():
	var g=load('res://cour.tscn').instantiate()
	g.auto_pause=false
	root.add_child(g)
	g.partie='user://temoin_famille.cfg'
	g.commencer(0)
	g.intro=0.
	g.mission.phase=3
	g.hero.position=Vector3(-2.73,.03,4.74)
	g.kossi.position=Vector3(-1,.03,3.7)
	for i in 70: await physics_frame
	g.action('Parler')
	for i in 42: await physics_frame
	await RenderingServer.frame_post_draw
	var largeur=root.get_texture().get_width()
	root.get_texture().get_image().save_jpg('../atelier/famille_%d.jpg'%largeur,.95)
	var cadre=g.ui.liste.get_parent().get_global_rect()
	var valide=true
	for a in [g.hero,g.adjovi,g.kossi]:
		var p=g.cam.unproject_position(a.position+Vector3.UP*1.55)
		if p.x<cadre.end.x+40 or not g.cam.get_viewport().get_visible_rect().grow(-40).has_point(p):
			valide=false
			push_error('Visage hors cadre '+str(p))
	if valide: print('Trois visages dégagés en ',largeur)
	for bouton in g.ui.liste.get_children():
		if bouton is Button and bouton.is_visible_in_tree():
			bouton.pressed.emit()
			break
	if g.mission.phase!=4 or not g.jeu:
		valide=false
		push_error('Échec du départ direct')
	else: print('Départ direct confirmé')
	for player in g.sons.get_children(): player.stop()
	await create_timer(.3).timeout
	quit(0 if valide else 1)
