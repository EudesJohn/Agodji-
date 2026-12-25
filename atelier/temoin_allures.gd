extends SceneTree

const Allures=preload('res://locomotion.gd')
const DT=1./60.
# Plages d'appui de l'avant-pied (G puis D), hors attaque du talon et décollage.
const CONTACTS={'Walk':[.14,.48,.64,.98],'Jog_Fwd':[.05,.18,.56,.68],'Sprint':[.05,.20,.60,.73]}
var acteur
var anim:AnimationPlayer
var rig:Skeleton3D
var pieds=[]
var departs=[]
var erreurs=0

func _initialize(): call_deferred('run')

func verifier(ok:bool,message:String):
	if not ok:
		erreurs+=1
		print('ECHEC ',message)

func pied(cote:int) -> Vector3:
	return rig.to_global(rig.get_bone_global_pose(pieds[cote]).origin)

func phase() -> float:
	return anim.current_animation_position/anim.current_animation_length

func mesurer(clip:String):
	anim.play(clip,0.)
	var bornes=CONTACTS[clip]
	var duree=anim.current_animation_length
	var vitesses=[]
	for cote in 2:
		var t0=bornes[2*cote]*duree
		var t1=bornes[2*cote+1]*duree
		anim.seek(t0,true)
		var debut=pied(cote)
		anim.seek(t1,true)
		var fin=pied(cote)
		verifier(maxf(debut.y,fin.y)<.035,clip+' appui trop haut')
		vitesses.append((fin.z-debut.z)/(t1-t0))
	print('%s : %.3f s, appuis %s, recul G/D %.3f / %.3f m/s'%[clip,duree,bornes,vitesses[0],vitesses[1]])

# Interpoler les franchissements des mêmes repères sur un cycle stabilisé.
# Sans déplacer le corps, sa contribution au Z monde vaut -vitesse * temps.
func glisse(clip:String,vitesse:float,adapter:bool) -> float:
	anim.play('Idle',0.)
	departs.clear()
	if adapter: Allures.animer(acteur,vitesse)
	else: anim.play(clip,0.)
	var reperes=CONTACTS[clip]
	var z=[]
	var tours=0
	var temps=0.
	var ecart_max=0.
	for i in 1200:
		var cote=int(z.size()>=2)
		var avant=pied(cote).z
		var p=phase()
		if adapter: Allures.animer(acteur,vitesse)
		anim.advance(DT)
		var q=phase()
		if q<p:
			tours+=1
			if tours==1: temps=i+1.-q/(q+1.-p)
			if tours==2:
				temps=(i+1.-q/(q+1.-p)-temps)*DT
				break
		elif tours==1 and z.size()<4:
			var repere:float=reperes[z.size()]
			var fraction=inverse_lerp(p,q,repere) if q>=repere else 1.
			var position=lerpf(avant,pied(cote).z,fraction)-vitesse*(i+fraction)*DT
			if z.size()%2==1: ecart_max=maxf(ecart_max,absf(position-z.back()))
			if q>=repere: z.append(position)
	verifier(tours==2 and z.size()==4 and departs==[clip],'%s %.2f m/s : cycle ou redémarrage'%[clip,vitesse])
	if z.size()!=4: return INF
	var derive=50.*(absf(z[1]-z[0])+absf(z[3]-z[2]))
	if adapter:
		print('  %.2f m/s : %s, cycle %.3f s, dérive nette moyenne %.2f cm, écart max %.2f cm'%[vitesse,clip,temps,derive,100.*ecart_max])
		verifier(ecart_max<.05,'excursion en appui '+clip)
	return derive

func transitions():
	anim.play('Idle',0.)
	var connexions=anim.current_animation_changed.get_connections().size()
	departs.clear()
	for i in 60:
		Allures.animer(acteur,lerpf(.15,1.85,i/59.))
		anim.advance(DT)
	verifier(departs==['Walk'] and phase()>.62 and phase()<.8,'rampe analogique sans redémarrage')
	verifier(anim.current_animation_changed.get_connections().size()<=connexions+1,'accumulation de rappels')
	for vitesse in [2.09,2.12,2.09,2.35,2.09,2.12,3.25,4.41,4.38,4.6,4.39,4.41,4.05,1.8]:
		var avant=phase()
		Allures.animer(acteur,vitesse)
		verifier(int(fposmod(avant+.11,1.)*2)==int(fposmod(phase()+.11,1.)*2),'pied changé en transition')
		anim.advance(DT)
	verifier(departs==['Walk','Jog_Fwd','Sprint','Jog_Fwd','Walk'],'seuils : '+str(departs))
	print('Transitions : ',departs)
	for essai in [['Idle',1.],['Jump',1.],['Sword_Idle',1.18],['Sword_Attack',1.8],['Roll',2.56],['Idle_Talking',.88]]:
		if essai[0]=='Jump': anim.play('Walk',0.)
		Allures.animer(acteur,.25)
		anim.advance(.2)
		acteur.play(essai[0],essai[1],true)
		anim.advance(.1)
		verifier(anim.speed_scale==1. and anim.current_animation==essai[0] and is_equal_approx(anim.current_animation_position,.1*essai[1]),'cadence de '+essai[0])
	verifier(anim.current_animation_changed.get_connections().size()==connexions,'rappel résiduel')

func bloc(position:Vector3,taille:Vector3):
	var corps=StaticBody3D.new()
	var boite=CollisionShape3D.new()
	boite.shape=BoxShape3D.new()
	boite.shape.size=taille
	corps.add_child(boite)
	corps.position=position
	root.add_child(corps)

func mur():
	bloc(Vector3(0,-.5,0),Vector3(10,1,10))
	bloc(Vector3(0,1,-1.5),Vector3(10,2,1))
	for i in 60:
		await physics_frame
		acteur.velocity=Vector3(.3,-.5,-.8) if i>=20 and i<36 else Vector3(0.,-.5,-3.25)
		acteur.move_and_slide()
		var reelle=acteur.get_real_velocity()
		var v=Vector2(reelle.x,reelle.z).length()
		if acteur.is_on_floor() and v>.1: Allures.animer(acteur,v)
		else: acteur.play('Idle')
		anim.advance(DT)
		if i==30 or i==58:
			print('Mur : %.3f m/s, %s x%.3f'%[v,anim.current_animation,anim.get_playing_speed()])
			verifier(acteur.is_on_wall() and acteur.is_on_floor(),'collision sol et mur')
			if i==30: verifier(anim.current_animation=='Walk' and absf(anim.get_playing_speed()-.28)<.03,'mur oblique')
			else: verifier(anim.current_animation=='Idle' and anim.get_playing_speed()==1.,'arrêt contre le mur')

func run():
	acteur=load('res://acteur.gd').new()
	root.add_child(acteur)
	acteur.setup(0,Vector3.ZERO)
	anim=acteur.anim
	anim.callback_mode_process=AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	anim.animation_started.connect(func(clip): departs.append(String(clip)))
	rig=acteur.avatar.find_children('*','Skeleton3D',true,false)[0]
	pieds=[rig.find_bone('DEF-toe.L'),rig.find_bone('DEF-toe.R')]
	for clip in CONTACTS: mesurer(clip)
	for essai in [['Walk',.20],['Walk',.55],['Walk',1.38],['Jog_Fwd',2.56],['Jog_Fwd',3.25],['Sprint',5.65]]:
		var avant=glisse(essai[0],essai[1],false)
		var apres=glisse(essai[0],essai[1],true)
		print('    avant %.2f cm'%avant)
		verifier(apres<avant*.25 and apres<4.,'dérive '+str(essai))
	transitions()
	await mur()
	print('Allures : ',erreurs,' erreur(s)')
	quit(0 if erreurs==0 else 1)
