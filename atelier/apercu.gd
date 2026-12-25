extends SceneTree
func _initialize():
	call_deferred("show_models")

func show_models():
	var cam=Camera3D.new()
	root.add_child(cam)
	cam.position=Vector3(0,1.1,-3.1)
	cam.look_at(Vector3(0,.96,0))
	cam.fov=38
	var light=DirectionalLight3D.new()
	root.add_child(light)
	light.rotation_degrees=Vector3(-32,155,0)
	var env=Environment.new()
	env.background_mode=Environment.BG_COLOR
	env.background_color=Color('9c8982')
	env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color=Color.WHITE
	env.ambient_light_energy=.43
	cam.environment=env
	for i in 4:
		var a=load('res://acteur.gd').new()
		root.add_child(a)
		a.setup(i,Vector3(1.35-i*.9,0,0))
		if i==0: print(a.anim.get_animation_list())
		a.rotation.y=[0,PI,PI/3,0][i]
		a.play(['Idle_Loop','Jog_Fwd_Loop','Walk_Loop','Punch_Jab'][i])
		a.anim.seek(.34,true)
		a.anim.pause()
	await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_jpg('../atelier/personnages.jpg',.95)
	quit()
