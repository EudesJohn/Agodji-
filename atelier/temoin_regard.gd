extends SceneTree

const Acteur=preload('res://acteur.gd')
const NOMS=['Sènami','Adjovi','Kossi']
const GAUCHE=Vector3(-1.,0,-1.65)
const DROITE=Vector3(1.,0,-1.65)
var erreurs=0

func _initialize(): call_deferred('run')

func verifier(role,ok,message):
	if not ok:
		erreurs+=1
		push_error(NOMS[role]+' : '+message)

func creer(role,clip):
	var a=Acteur.new()
	root.add_child(a)
	a.setup(role,Vector3(3.,.65,-2.5))
	a.rotation.y=1.23+role*.7
	if role==0:
		# La cible gauche est à trois centimètres de l'origine : seul ZERO désactive.
		a.global_position=Vector3(.03,0,0)-a.global_basis*GAUCHE
		a.ecoute=true
	a.play(clip)
	var rig:Skeleton3D=a.avatar.find_children('*','Skeleton3D',true,false)[0]
	var tete=rig.find_bone('DEF-head')
	var mesure={'acteur':a,'angles':Vector2.ZERO,'trame':-1}
	verifier(role,tete>=0,'os DEF-head absent')
	if tete<0: return mesure
	# Projeter l'avant du visage au repos dans l'os animé, puis dans le repère
	# de l'acteur. Godot restaure la pose du clip après skeleton_updated.
	var repere=a.global_basis.inverse()*rig.global_basis
	var axe=(repere*rig.get_bone_global_rest(tete).basis).inverse()*Vector3.FORWARD
	rig.skeleton_updated.connect(func():
		var face=repere*rig.get_bone_global_pose(tete).basis*axe
		mesure.angles=Vector2(rad_to_deg(atan2(face.x,-face.z)),rad_to_deg(atan2(face.y,Vector2(face.x,face.z).length())))
		mesure.trame=Engine.get_process_frames()
	)
	return mesure

func attendre(trio,trames):
	for i in trames: await process_frame
	for m in trio:
		verifier(m.acteur.role,m.trame>=Engine.get_process_frames()-1,'mesure périmée')

func verifier_priorite(trio,clip,geste):
	for m in trio: m.acteur.play(clip,1.,true)
	await attendre(trio,18)
	for m in trio:
		verifier(m.acteur.role,m.acteur.anim.current_animation==clip,'clip absent : '+clip)
		verifier(m.acteur.role,m.angles.distance_to(trio[0].angles)<.3,'le regard concurrence '+geste)

func tester(role):
	# Même clip, même phase et mêmes gestes secondaires, y compris au retour.
	var clip='Idle_Talking' if role==1 else 'Idle'
	var neutre=creer(role,clip)
	var gauche=creer(role,clip)
	var droite=creer(role,clip)
	var trio=[neutre,gauche,droite]
	await attendre(trio,18)
	var g=gauche.acteur
	var d=droite.acteur
	g.regard=g.to_global(GAUCHE)
	d.regard=d.to_global(DROITE)
	await attendre(trio,40)
	for m in trio:
		var anim=m.acteur.anim
		verifier(role,anim.current_animation==clip and is_equal_approx(anim.current_animation_position,g.anim.current_animation_position),'clips désynchronisés')
	var lateral=Vector2(gauche.angles.x,droite.angles.x)
	var hauteur=Vector2(gauche.angles.y,droite.angles.y)
	verifier(role,lateral.x< -10. and lateral.y>10. and lateral.x> -36. and lateral.y<36.,'orientation latérale '+str(lateral))
	verifier(role,absf(hauteur.x)<7. and absf(hauteur.y)<7.,'regard hors hauteur des yeux '+str(hauteur))
	var initial=gauche.angles.distance_to(neutre.angles)
	g.regard=Vector3.ZERO
	d.regard=d.to_global(Vector3(.3,0,1.5))
	await attendre(trio,4)
	var partiel=gauche.angles.distance_to(neutre.angles)
	verifier(role,partiel>initial*.15 and partiel<initial*.95,'relâchement brusque ou absent')
	await attendre(trio,46)
	var final=gauche.angles.distance_to(neutre.angles)
	verifier(role,final<.3,'écart au neutre %.2f°'%final)
	verifier(role,droite.angles.distance_to(neutre.angles)<.3,'torsion vers une cible arrière')
	print(NOMS[role],' / ',clip,' : gauche-droite ',lateral,'°, hauteur ',hauteur,'°, retour %.2f° → %.2f° → %.2f°'%[initial,partiel,final])
	g.regard=g.to_global(Vector3(0,.45,-1.5))
	d.regard=d.to_global(Vector3(0,-.45,-1.5))
	await attendre(trio,40)
	verifier(role,gauche.angles.y>3. and droite.angles.y< -5.,'dénivelé haut/bas %.2f° / %.2f°'%[gauche.angles.y,droite.angles.y])
	g.regard=g.to_global(GAUCHE)
	d.regard=d.to_global(DROITE)
	var travail=['PickUp_Table','Interact','Fixing_Kneeling'][role]
	await verifier_priorite(trio,travail,travail)
	for m in trio: m.acteur.en_garde=true
	await verifier_priorite(trio,'Idle','la garde')
	if role==0:
		for m in trio:
			m.acteur.en_garde=false
			m.acteur.armer()
			m.acteur.arme.show()
		await verifier_priorite(trio,'Walk','la marche armée')
	for m in trio: m.acteur.queue_free()

func run():
	for role in 3: await tester(role)
	print('Regard ciblé ', 'OK' if erreurs==0 else 'ÉCHEC', ' — ',erreurs,' erreur(s)')
	quit(0 if erreurs==0 else 1)
