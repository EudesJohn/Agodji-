extends SceneTree
func _initialize(): call_deferred('run')

func run():
	var g=load('res://cour.tscn').instantiate()
	root.add_child(g)
	g.auto_pause=false
	g.ui.panel.hide()
	var planche=Image.create(1200,720,false,Image.FORMAT_RGB8)
	for i in 8:
		var a=g.hero if i<4 else g.ennemi
		if i==4: g.hero.hide()
		a.show()
		a.position=Vector3(0,0,10)
		a.rotation.y=PI
		a.arme.show()
		a.anim.active=true
		a.anim.play(['Sword_Idle','Sword_Attack','Punch_Cross','Punch_Jab'][i%4],0.)
		a.anim.seek([.4,.54,.38,.29][i%4],true)
		a.anim.pause()
		await process_frame
		await RenderingServer.frame_post_draw
		var p=a.arme.to_global(Vector3(0,.075,0))
		g.cam.position=p+Vector3(-.53,.05,-.21) if i%4==0 else Vector3(-1.2,1.3,12.6)
		g.cam.look_at(p if i%4==0 else Vector3(0,1.,10))
		g.cam.fov=36
		await RenderingServer.frame_post_draw
		var image=root.get_texture().get_image()
		image.convert(Image.FORMAT_RGB8)
		image.resize(640,360,Image.INTERPOLATE_LANCZOS)
		planche.blit_rect(image,Rect2i(170,0,300,360),Vector2i(i%4*300,360 if i>=4 else 0))
	planche.save_jpg('../atelier/poses_duel.jpg',.95)
	for lecteur in g.sons.get_children(): lecteur.stop()
	await create_timer(.3).timeout
	quit()
