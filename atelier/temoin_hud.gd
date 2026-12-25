extends SceneTree

const INFO='SÈNAMI    •    12 cauris    /    1 soin(s)'
const OBJECTIF='Rejoindre Kossi aux claies de séchage'
const AIDE='Observer la jarre aux deux traits'
const COUR='Cour des teinturiers'
const PORTAIL='Portail rouge   •   sortie de la cour'
const RIVAL='Rival   100      !   Attaque    •    Esquive'
var erreurs=0
var g

func _initialize(): call_deferred('run')

func verifier(ok,raison):
	if ok: return
	erreurs+=1
	push_error(raison)

func disposition(cas):
	var ui=g.ui
	var commandes=ui.controls
	var elements={'HUDInfo':ui.get_node('HUDInfo'),'vie':ui.vie,'souffle':ui.souffle,'lieu':ui.zone,
		'objectif':ui.objectif,'combat':ui.combat,'repère':ui.marque,'aide':ui.aide}
	var vus={}
	for nom in elements:
		var e=elements[nom]
		if not e.is_visible_in_tree(): continue
		var r=e.get_global_rect()
		var contexte=cas+' / '+nom+' : '
		verifier(root.get_visible_rect().encloses(r),contexte+'hors écran')
		if e is Label: verifier(e.get_line_count()==1 and e.get_visible_line_count()==1,contexte+'texte tronqué ou replié')
		for autre in vus: verifier(not r.grow(3).intersects(vus[autre]),contexte+'contact avec '+autre)
		vus[nom]=r
		for touche in commandes.centres:
			var p=commandes.centres[touche]
			var rayon=61 if touche in ['Frapper','Parler'] else 51
			verifier(p.distance_to(p.clamp(r.position,r.end))>rayon,contexte+'touche '+touche)
		var stick=commandes.origine
		verifier(stick.distance_to(stick.clamp(r.position,r.end))>127,contexte+'joystick')

func scene(nom,lieu,cible,ennemi):
	var ui=g.ui
	var duel=ennemi!=''
	ui.controls.contexte(duel,g.hero.hp<100,not duel)
	ui.status(g.hero,47 if duel else 100,OBJECTIF,AIDE,cible,g.cam,ennemi,INFO,lieu)
	for i in 5: await RenderingServer.frame_post_draw
	var info=ui.get_node('HUDInfo')
	verifier(info.is_visible_in_tree() and info.text==INFO,nom+' : état absent')
	verifier(ui.zone.visible and ui.zone.text==lieu and ui.objectif.text==OBJECTIF,nom+' : lieu ou objectif absent')
	verifier(ui.marque.visible and ui.aide.visible and ui.aide.text==AIDE,nom+' : repère ou aide absent')
	verifier(ui.combat.visible==duel and ui.combat.text==ennemi,nom+' : état du duel')
	verifier(ui.controls.centres.has('Cible' if duel else 'Parler'),nom+' : commandes tactiles absentes')
	disposition(nom)
	var image=root.get_texture().get_image()
	var chemin='../atelier/hud_%s_%d.jpg'%[nom,root.size.x]
	verifier(image.save_jpg(chemin,.96)==OK,'Écriture '+chemin)
	print(chemin,' ',image.get_size(),' / statut ',info.get_global_rect(),' / objectif ',ui.objectif.get_global_rect())
	# Forcer une projection sur les obstacles, y compris les coins et le joystick.
	var points=ui.controls.centres.values()+[ui.controls.origine,Vector2.ZERO,ui.hud.size,
		ui.objectif.get_rect().get_center(),ui.aide.get_rect().get_center(),ui.combat.get_rect().get_center()]
	for p in points:
		var cible_test=g.cam.project_position(p,4.)-Vector3.UP*2.13
		ui.status(g.hero,47,OBJECTIF,AIDE,cible_test,g.cam,ennemi,INFO,lieu)
		disposition(nom+' / projection '+str(p))

func run():
	# Le décor réel et l'interface, sans démarrer ni sauvegarder une partie.
	g=load('res://cour.tscn').instantiate()
	g.auto_pause=false
	g.partie='user://temoin_hud.cfg'
	root.add_child(g)
	g.monde.quality(1)
	for lecteur in g.sons.get_children(): lecteur.stop()
	g.ui.controls.tactile=true
	g.ui.play()
	await physics_frame
	g.cam.placer(g.hero,g.duel,Vector2.ZERO,1.)
	await scene('cour',COUR,g.kossi.position,'')
	g.hero.position=Vector3(0,.03,-9.5)
	g.hero.hp=63
	g.ennemi.position=Vector3(.65,.03,-11.35)
	g.hero.face(g.ennemi.position-g.hero.position,1.)
	g.ennemi.face(g.hero.position-g.ennemi.position,1.)
	for acteur in [g.hero,g.ennemi]:
		acteur.arme.show()
		acteur.play('Sword_Idle',1.,true)
		acteur.anim.active=true
	g.cam.placer(g.hero,g.duel,Vector2.ZERO,1.)
	await scene('duel',PORTAIL,g.ennemi.position,RIVAL)
	g.ui.status(g.hero,47,OBJECTIF,'',null,g.cam,'',INFO)
	verifier(not g.ui.zone.visible and not g.ui.marque.visible and not g.ui.aide.visible and not g.ui.combat.visible,'Appel à huit arguments')
	g.dialogue(g.adjovi,'Adjovi','Kossi ?',{'Retour':g.reprendre})
	await RenderingServer.frame_post_draw
	verifier(not g.ui.get_node('HUDInfo').is_visible_in_tree(),'HUDInfo visible en dialogue')
	g.ui.play()
	verifier(g.ui.get_node('HUDInfo').is_visible_in_tree(),'HUDInfo absent à la reprise')
	print('Bilan HUD tactile ',root.size,' : ',erreurs,' erreur(s)')
	quit(erreurs)
