extends SceneTree

func _initialize(): call_deferred('run')

func run():
	if DisplayServer.get_name()=='headless':
		quit(1)
		return
	var cam=Camera3D.new()
	root.add_child(cam)
	cam.fov=20
	var light=DirectionalLight3D.new()
	root.add_child(light)
	light.rotation_degrees=Vector3(-25,155,0)
	var env=Environment.new()
	env.background_mode=Environment.BG_COLOR
	env.background_color=Color('746259')
	env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color=Color.WHITE
	env.ambient_light_energy=.52
	cam.environment=env
	for i in 4:
		var a=load('res://acteur.gd').new()
		root.add_child(a)
		a.setup(i,Vector3((1.5-i)*.25,0,0))
		a.avatar.scale=Vector3.ONE
		a.rotation.y=[0,.82,0,-.82][i]
		a.anim.seek(.34,true)
		a.anim.pause()
	cam.position=Vector3(0,1.55,-1.81)
	cam.look_at(Vector3(0,1.55,0))
	cam.fov=19
	await process_frame
	await RenderingServer.frame_post_draw
	var img=root.get_texture().get_image()
	var crop=img.get_region(Rect2i(0,135,1280,390))
	quit(crop.save_jpg('../atelier/portraits.jpg',.98))
