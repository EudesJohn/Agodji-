extends SceneTree

const COUR=Vector2(0,-29)
const ETOFFES=Vector2(3.85,-29)
const PLACE=Vector2(0,4)
const PORTE_Z=-21.
var g

func _initialize(): call_deferred('run')

func frame(n):
	for i in n: await physics_frame

func relacher():
	g.ui.controls.axes=Vector2.ZERO
	g.ui.controls.doigts.erase(1)

func echec(message):
	print('ECHEC ',message,' | trame=',Engine.get_physics_frames(),' mode=',g.mission.mode,
		' phase=',g.mission.phase,' jeu=',g.jeu,' duel=',g.duel.actif,' position=',g.hero.position,
		' axes=',g.ui.controls.axes,' vitesse=',g.hero.velocity,' mur=',g.hero.is_on_wall())
	relacher()
	return false

func walk(cible:Vector2,etape:String,fermee=false):
	var precedente=INF
	for i in 900:
		if Engine.get_physics_frames()>=3300: return echec(etape+' : délai global dépassé')
		if not g.jeu or g.duel.actif or g.mission.mode!=(0 if fermee else 2) or g.mission.phase!=0:
			return echec(etape+' : état de mission inattendu')
		var p:Vector3=g.hero.position
		var d=cible-Vector2(p.x,p.z)
		if absf(p.z-PORTE_Z)<1. and absf(p.x)>.1: return echec(etape+' : hors de l’axe de la porte')
		if fermee and p.z<PORTE_Z: return echec(etape+' : porte franchie en histoire')
		if d.length()<.04:
			relacher()
			await frame(8)
			if not g.hero.is_on_floor() or g.hero.position.distance_to(Vector3(cible.x,0,cible.y))>.12:
				return echec(etape+' : arrêt instable vers '+str(cible))
			print('OK ',etape,' ',g.hero.position)
			return true
		# Exiger un contact frontal persistant, pas seulement une position proche de la porte.
		if i%30==0:
			if d.length()>=precedente-.01:
				if fermee and p.z<=PORTE_Z+1. and g.hero.is_on_wall() and g.hero.get_wall_normal().z>.8:
					relacher()
					print('OK ',etape,' : porte fermée, mission au départ ',p)
					return true
				return echec(etape+' : bloqué vers '+str(cible))
			precedente=d.length()
		if d.length()>1.5: g.ui.controls.doigts[1]='Courir'
		else: g.ui.controls.doigts.erase(1)
		g.ui.controls.axes=d.rotated(g.cam.yaw).limit_length()
		await physics_frame
	return echec(etape+' : délai dépassé vers '+str(cible))

func exploration():
	g.commencer(2)
	await frame(8)
	if not await walk(COUR,'Exploration depuis le départ'): return false
	if not await walk(ETOFFES,'Devant les étoffes'): return false
	var sauvegardee:Vector3=g.hero.position
	if not g.sauver(): return echec('Sauvegarde impossible : '+g.partie)
	g.commencer(0,true)
	await frame(8)
	if not g.jeu or g.mission.mode!=2 or not g.hero.is_on_floor() or g.hero.position.distance_to(sauvegardee)>.06:
		return echec('Reprise attendue en exploration à '+str(sauvegardee))
	print('OK reprise devant les étoffes ',g.hero.position)
	if not await walk(COUR,'Libre circulation après reprise'): return false
	if not await walk(PLACE,'Retour par la porte nord'): return false
	if not await walk(Vector2(-1,4),'Marché'): return false
	if not await walk(PLACE,'Retour dans l’axe'): return false
	return await walk(COUR,'Deuxième traversée vers le nord')

func run():
	g=load('res://cour.tscn').instantiate()
	g.auto_pause=false
	g.partie='user://traversee_essai.cfg'
	root.set_disable_input(true)
	root.add_child(g)
	await frame(6)
	var libre=await exploration()
	g.commencer(0)
	await frame(8)
	var histoire=await walk(COUR,'Histoire depuis le départ',true)
	var erreurs=int(not libre)+int(not histoire)
	print('Bilan traversée ',erreurs,' erreur(s)')
	for lecteur in g.sons.get_children(): lecteur.stop()
	await create_timer(.2).timeout
	if DisplayServer.get_name()=='headless': OS.delay_msec(250)
	quit(1 if erreurs else 0)
