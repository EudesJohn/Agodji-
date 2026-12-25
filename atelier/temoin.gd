extends SceneTree

func _initialize(): call_deferred('run')

func capture(nom):
	for i in 5: await RenderingServer.frame_post_draw
	var image=root.get_texture().get_image()
	image.resize(1080,roundi(1080.*image.get_height()/image.get_width()),Image.INTERPOLATE_LANCZOS)
	image.save_jpg('../atelier/temoin_'+nom+'.jpg',.94)

func run():
	var g=load('res://cour.tscn').instantiate()
	g.auto_pause=false
	root.add_child(g)
	g.monde.quality(1)
	g.ui.controls.tactile=true
	g.partie='user://temoin.cfg'
	await capture('accueil')
	g.commencer(0)
	g.intro=0.
	await capture('place')
	var controles=g.ui.controls
	if controles.centres.has('Frapper') or controles.centres.has('Parler'):
		quit(1)
		return
	g.jeu=false
	g.ui.hud.hide()
	g.ui.controls.hide()
	g.cam.position=Vector3(-4.6,1.45,7.35)
	g.cam.look_at(Vector3(-5,1.1,4))
	await capture('etoffes')
	g.hero.position=Vector3(-2.5,0,6.8)
	g.cam.yaw=.68
	g.cam.placer(g.hero,g.duel,Vector2.ZERO,1.)
	g.reprendre()
	await RenderingServer.frame_post_draw
	if not controles.centres.has('Parler'):
		push_error('Commande de dialogue absente')
		quit(1)
		return
	var toucher=InputEventScreenTouch.new()
	toucher.position=controles.centres['Parler']
	toucher.pressed=true
	controles._input(toucher)
	if g.jeu or g.ui.titre.text!='Adjovi':
		quit(1)
		return
	print('OK interaction tactile au marché')
	await create_timer(.45).timeout
	await capture('dialogue')
	g.cam.quitter_dialogue(g.hero)
	root.size=Vector2i(1280,720)
	await process_frame
	g.cam.cadrer(g.hero,g.adjovi)
	await capture('dialogue_16_9')
	for player in g.sons.get_children(): player.stop()
	await create_timer(.25).timeout
	g.queue_free()
	await process_frame
	await process_frame
	quit()
