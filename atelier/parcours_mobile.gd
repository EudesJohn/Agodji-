extends SceneTree

var erreurs=0
var jeu
var touches

func _initialize(): call_deferred('run')

func verifier(ok,nom):
	print('OK ' if ok else 'ECHEC ',nom)
	if not ok:
		erreurs+=1
		print('  trame=',Engine.get_physics_frames(),' jeu=',jeu.jeu,' doigts=',touches.doigts,' axes=',touches.move_axis(),' position=',jeu.hero.position,' vue=',jeu.cam.first,' transition=',jeu.cam.blend,' angles=',Vector2(jeu.cam.yaw,jeu.cam.pitch))

func toucher(id,p,appui=true):
	var e=InputEventScreenTouch.new()
	e.index=id
	e.position=p
	e.pressed=appui
	touches._input(e)

func glisser(id,p,delta):
	var e=InputEventScreenDrag.new()
	e.index=id
	e.position=p
	e.relative=delta
	touches._input(e)

func bouton(nom):
	var p=touches.centres[nom]
	toucher(7,p)
	toucher(7,p,false)

func attendre(n):
	for i in n: await physics_frame
	if DisplayServer.get_name()!='headless': await RenderingServer.frame_post_draw

func run():
	jeu=load('res://cour.tscn').instantiate()
	jeu.auto_pause=false
	root.add_child(jeu)
	jeu.partie='user://test_mobile_abomey.cfg'
	jeu.cam.sensitivity=1.
	touches=jeu.ui.controls
	touches.tactile=true
	if '--reprise' in OS.get_cmdline_user_args():
		jeu.commencer(0,true)
		await attendre(8)
		verifier(jeu.cam.first and absf(jeu.cam.pitch-.03)<.001 and absf(jeu.cam.yaw-.28)<.001 and jeu.hero.position.distance_to(jeu.adjovi.position)<1.6,'reprise après fermeture de Godot')
		await finir()
		return
	jeu.commencer(0)
	jeu.intro=0.
	verifier(touches.centres.has('Vue') and touches.origine.y>0,'commandes disponibles avant le premier rendu')
	await attendre(8)
	if not touches.centres.has('Vue'):
		await finir()
		return
	var o=touches.origine
	toucher(1,o+Vector2(0,-62))
	toucher(2,o+Vector2(45,0))
	toucher(2,o,false)
	verifier(touches.axes.y<-.7,'le joystick reste au premier doigt')
	glisser(1,o+Vector2(0,-4),Vector2.DOWN*58)
	verifier(touches.axes.is_zero_approx(),'aucun déplacement au centre')
	glisser(1,o+Vector2(0,-72),Vector2.UP*68)
	var regard=Vector2(856,300)
	toucher(3,regard)
	glisser(3,regard+Vector2(-56,-42),Vector2(-56,-42))
	var avant=jeu.hero.position
	await attendre(12)
	verifier(jeu.hero.position.distance_to(avant)>.3 and jeu.cam.yaw>.15,'regard et marche simultanés')
	toucher(1,o,false)
	toucher(3,regard,false)
	bouton('Vue')
	await attendre(24)
	verifier(jeu.cam.first and not jeu.hero.avatar.visible,'vue subjective tactile')
	jeu.hero.position=jeu.adjovi.position+Vector3(.95,0,1.1)
	await attendre(10)
	var inclinaison=jeu.cam.pitch
	var position=jeu.hero.position
	var cap=jeu.cam.yaw
	bouton('Parler')
	verifier(not jeu.jeu and jeu.ui.titre.text=='Adjovi' and touches.doigts.is_empty(),'conversation libère les doigts')
	jeu.reprendre()
	verifier(jeu.sauver(),'sauvegarde locale')
	jeu.commencer(0,true)
	await attendre(6)
	verifier(jeu.cam.first and is_equal_approx(jeu.cam.yaw,cap) and is_equal_approx(jeu.cam.pitch,inclinaison) and jeu.hero.position.distance_to(position)<.08,'reprise du point de vue complet au marché')
	bouton('Vue')
	await attendre(24)
	verifier(jeu.hero.avatar.visible and not jeu.cam.first,'retour au personnage')
	await finir()

func finir():
	for lecteur in jeu.sons.get_children(): lecteur.stop()
	await create_timer(.3).timeout
	print('Bilan mobile ',erreurs,' erreur(s)')
	quit(erreurs)
