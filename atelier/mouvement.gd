extends SceneTree
func _initialize(): call_deferred('run')

func run():
	var g=load('res://cour.tscn').instantiate()
	root.add_child(g)
	g.auto_pause=false
	g.ui.panel.hide()
	g.monde.quality(2)
	var planche=Image.create(1200,720,false,Image.FORMAT_RGB8)
	for i in 8:
		var a=g.hero if i<6 else g.adjovi
		a.position=Vector3(0,0,10)
		if i==6: g.hero.hide()
		a.rotation.y=[PI,2.,1.57,0.,2.5,0.,PI,1.57][i]
		a.anim.active=true
		a.anim.play(['Idle','Walk','Sprint','Sprint','Jog_Fwd','Walk','Idle','Jog_Fwd'][i],0.)
		a.anim.seek(a.anim.current_animation_length*[.1,.25,.35,.7,.6,.1,.35,.6][i],true)
		a.anim.pause()
		g.cam.position=Vector3(0,1.15,12.65)
		g.cam.look_at(Vector3(0,.91,10))
		g.cam.fov=40
		await RenderingServer.frame_post_draw
		var image=root.get_texture().get_image()
		image.convert(Image.FORMAT_RGB8)
		image.resize(640,360,Image.INTERPOLATE_LANCZOS)
		planche.blit_rect(image,Rect2i(170,0,300,360),Vector2i(i%4*300,360 if i>=4 else 0))
	planche.save_jpg('../atelier/mouvement.jpg',.95)
	for p in g.sons.get_children(): p.stop()
	await create_timer(.3).timeout
	quit()
