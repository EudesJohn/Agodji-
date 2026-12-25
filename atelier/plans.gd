extends SceneTree

func _initialize(): call_deferred('run')

func run():
	var g=load('res://cour.tscn').instantiate()
	g.auto_pause=false
	root.add_child(g)
	g.partie='user://plans_test.cfg'
	g.commencer(2)
	var erreurs=0
	for a in [g.adjovi,g.kossi]:
		for d in [Vector3(.95,0,1.1),Vector3(0,0,2.35),Vector3(1.7,0,0),Vector3(-1.2,0,1.2)]:
			g.hero.position=a.position+d
			for i in 5: await physics_frame
			var pose=g.cam.transform
			g.interagir()
			for i in 16: await physics_frame
			await RenderingServer.frame_post_draw
			var ok=not g.jeu and g.hero.ecoute and not g.cam.avant_dialogue.is_empty()
			var cadre=g.ui.liste.get_parent().get_global_rect()
			for acteur in [a,g.hero]:
				var p=g.cam.unproject_position(acteur.position+Vector3.UP*1.55)
				var degage=p.y<cadre.position.y-24 if root.size.y>root.size.x else p.x>cadre.end.x+40
				ok=ok and degage and root.get_visible_rect().grow(-40).has_point(p)
			if is_equal_approx(d.x,.95):
				if root.get_texture().get_image().save_jpg('../atelier/plan_%d_%d.jpg'%[a.role,root.size.x],.94)!=OK: erreurs+=1
			g.reprendre()
			if not ok or not g.cam.transform.is_equal_approx(pose):
				print('Échec ',a.role,d)
				erreurs+=1
	for lecteur in g.sons.get_children(): lecteur.stop()
	await create_timer(.3).timeout
	print('Plans sur huit, erreurs ',erreurs)
	quit(erreurs)
