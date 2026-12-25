extends SceneTree

func _initialize(): call_deferred('run')

func run():
	var g=load('res://cour.tscn').instantiate()
	g.auto_pause=false
	root.add_child(g)
	g.partie='user://temoin_kossi.cfg'
	g.commencer(2)
	g.hero.position=Vector3(3.9,.03,-3.7)
	for i in 43: await physics_frame
	g.jeu=false
	g.ui.hud.hide()
	g.ui.controls.hide()
	g.cam.position=Vector3(3.15,1.55,-4.32)
	g.cam.look_at(Vector3(5.78,1.09,-8.36))
	g.cam.fov=42
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_jpg('../atelier/atelier_kossi.jpg',.95)
	for player in g.sons.get_children(): player.stop()
	await create_timer(.3).timeout
	quit()
