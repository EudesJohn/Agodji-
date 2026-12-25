extends Node3D

const Acteur=preload('res://acteur.gd')
const Mission=preload('res://mission.gd')
const Duel=preload('res://duel.gd')
const PROFILS=['Faible','Moyen','Élevé','Ultra']
const OBJETS=[Vector3(-13,0,1),Vector3(13,0,11),Vector3(10,0,-18)]
var monde=preload('res://quartier.gd').new()
var ui=preload('res://interface.gd').new()
var sons=preload('res://ambiance.gd').new()
var cam=preload('res://vue.gd').new()
var mission=Mission.new()
var hero
var adjovi
var kossi
var ennemi
var duel
var niveau=1 if OS.has_feature('mobile') else 2
var audio=true
var jeu=false
var en_cours=false
var horloge=0.
var chemins={}
var objets=[]
var prochaine=0.
var notification=''
var reste=0.
var partie='user://parcours.cfg'
var config=ConfigFile.new()
var intro=0.
var auto_pause=true
var accueil_kossi=false
var lieu_courant=''

func _ready():
	add_child(monde)
	add_child(cam)
	add_child(sons)
	add_child(ui)
	ui.info_label()
	ui.controls.commande.connect(action)
	config.load('user://options.cfg')
	niveau=config.get_value('options','niveau',niveau)
	audio=config.get_value('options','audio',true)
	sons.pas_volume=config.get_value('options','pas',2)
	cam.sensitivity=config.get_value('options','sens',1.)
	regler()
	for p in OBJETS:
		var vase=monde.poterie.poser(monde,p,0,.44)
		vase.hide()
		objets.append(vase)
	creer(0)
	accueil()

func regler():
	monde.quality(niveau)
	cam.far=[34,46,65,90][niveau]
	AudioServer.set_bus_mute(0,not audio)

func creer(mode):
	accueil_kossi=false
	for a in mission.famille:
		a.hide()
		a.collision_layer=0
		a.collision_mask=0
		a.queue_free()
	mission=Mission.new()
	mission.fichier=partie
	mission.mode=mode
	var positions=[Vector3(0,.03,10),Vector3(-3.4,.03,5.7),Vector3(5,.03,-6.9),Vector3(3.5,.03,-5)]
	for i in 4:
		var a=Acteur.new()
		add_child(a)
		a.setup(i,positions[i])
		mission.famille.append(a)
		if i>0: a.rotation.y=PI
	hero=mission.famille[0]
	adjovi=mission.famille[1]
	kossi=mission.famille[2]
	ennemi=mission.famille[3]
	duel=Duel.new(hero,ennemi)
	hero.armer()
	ennemi.armer()
	duel.son.connect(sons.son)
	cam.yaw=0.
	cam.pitch=-.18
	cam.first=false
	cam.blend=0.
	cam.distance=3.85
	prochaine=0.
	reste=0.
	lieu_courant=''
	chemins.clear()
	horloge=0.
	intro=0.

func commencer(mode,reprise=false):
	creer(mode)
	if reprise:
		var cfg=mission.charger()
		if cfg==null:
			page('Reprise impossible','La sauvegarde est illisible.',{'Retour':accueil})
			return
		cam.first=cfg.get_value('partie','vue',false)
		cam.yaw=cfg.get_value('partie','yaw',0.)
		cam.pitch=clampf(cfg.get_value('partie','pitch',-.18),-1.04,.68)
		duel.energie=cfg.get_value('partie','energie',100.)
	else:
		if mode==1 or mode==3: ennemi.position=Vector3(0,.03,3)
		if mode==2: ennemi.position=Vector3(7,.03,14)
	if mission.mode==2:
		ennemi.visible=false
		ennemi.collision_layer=0
		ennemi.collision_mask=1
	for i in objets.size():
		objets[i].visible=mission.mode==2 and not mission.trouvailles.has(i)
	duel.difficulte=1.+(mission.manche-1)*.18
	en_cours=true
	cam.placer(hero,duel,Vector2.ZERO,1.)
	if not reprise: sauver()
	if mission.mode==0 and not reprise: intro=3.5
	reprendre()

func sauver():
	return mission.sauver(hero,duel,cam.first,cam.yaw,cam.pitch)

func page(t,body,options):
	hero.ecoute=false
	cam.quitter_dialogue(hero)
	jeu=false
	for a in mission.famille: a.anim.active=false
	ui.page(t,body,options)

func accueil():
	en_cours=false
	sons.theme('accueil')
	var opts={}
	if FileAccess.file_exists(partie): opts['Continuer']=commencer.bind(0,true)
	opts.merge({'Nouvelle partie':prologue,'Choisir un mode':modes,'Paramètres':options,'Crédits et sources':credits,'Quitter':fin_application})
	page('ABOMEY   WARRIOR','LA COUR DES ABSENTS     ◆     Novembre 1892',opts)
	cam.position=Vector3(-2.3,1.55,6.8)
	cam.look_at(Vector3(-4.7,1.16,5.78))
	adjovi.anim.active=true
	adjovi.face(cam.position-adjovi.position,1.)

func fin_application(): get_tree().quit()

func prologue():
	page('La cour des absents','Après les combats de Cana, les troupes françaises avancent vers Abomey. Sènami, une Agojié, revient au marché chercher les siens.\n\nLes lieux et les personnages de cet épisode sont fictifs. Une nouvelle partie remplace la progression en cours.',{'Entrer dans Abomey':commencer.bind(0),'Retour':accueil})

func modes():
	page('Choisir un mode','Chaque départ remplace le point de reprise.',{'Histoire   /   La cour des absents':prologue,'Campagne militaire   /   Deux assauts':commencer.bind(1),'Exploration libre   /   Les jarres de Kossi':commencer.bind(2),'Survie   /   Trois duels en 90 secondes':commencer.bind(3),'Retour':accueil})

func credits():
	page('Crédits et sources','Godot Engine • godotengine.org/license\nCC0 • MakeHuman, Quaternius, ambientCG, Poly Haven. Musique de synthèse originale.\nPas sur sable • worthahep88, CC0.\nPas sur terre, herbe et bois • Mito551, Minetest Game, fichiers originaux CC BY-SA 3.0\ncreativecommons.org/licenses/by-sa/3.0/\n\nUNESCO, Palais royaux d’Abomey. S. B. Alpern sur les Agojié, Robin Law sur la traite, Meilan Solly sur la guerre de 1892. Costumes provisoires.',{'Retour':accueil})

func options():
	page('Paramètres','Sélectionnez une ligne pour changer sa valeur.',{'Graphismes   /   '+PROFILS[niveau]:changer.bind(0),'Son   /   '+('Activé' if audio else 'Coupé'):changer.bind(1),'Bruits de pas   /   '+['Coupés','Légers','Discrets','Présents'][sons.pas_volume]:changer.bind(3),'Caméra   /   %.2f ×'%cam.sensitivity:changer.bind(2),'Retour':pause if en_cours else accueil})

func changer(i):
	if i==0: niveau=(niveau+1)%4
	if i==1: audio=not audio
	if i==2: cam.sensitivity=.5 if cam.sensitivity>=1.5 else cam.sensitivity+.25
	if i==3: sons.pas_volume=(sons.pas_volume+1)%4
	config.set_value('options','pas',sons.pas_volume)
	regler()
	config.set_value('options','niveau',niveau)
	config.set_value('options','audio',audio)
	config.set_value('options','sens',cam.sensitivity)
	config.save('user://options.cfg')
	options()

func pause():
	page('Halte',mission.objectif(),{'Reprendre':reprendre,'Journal et inventaire':journal,'Sauvegarder':manuel,'Commandes':aide,'Paramètres':options,'Accueil':accueil})

func journal():
	page('Journal',mission.objectif()+'\n\n'+str(mission.cauris)+' cauris    •    '+str(mission.soins)+' soins\n\n'+('\n'.join(mission.histoire) if mission.histoire else 'Aucun objectif terminé.'),{'Retour':pause})

func manuel():
	page('Progression','Partie sauvegardée.' if sauver() else 'Sauvegarde impossible.',{'Retour':pause})

func aide():
	page('Commandes','Glissez à droite pour regarder. Maintenez Courir ou Garde et utilisez le joystick gauche.\n\nZQSD ou WASD • déplacement\nMaj • courir     J • sauter     E • interagir\nClic gauche • frapper     Clic droit • garde\nEspace • esquiver     F • cibler     H • soin\nV • changer de vue     F5 • sauvegarder\nTab • journal     Échap • pause',{'Retour':pause})

func reprendre():
	hero.ecoute=false
	kossi.ecoute=false
	adjovi.ecoute=false
	for a in [hero,adjovi,kossi]: a.regard=Vector3.ZERO
	adjovi.anim.clear_queue()
	cam.quitter_dialogue(hero)
	ui.controls.contexte(duel.actif,hero.hp<100,interaction_proche())
	for a in mission.famille: a.anim.active=true
	jeu=true
	ui.play()
	sons.theme('urgence' if duel.actif else 'place')

func _notification(what):
	if auto_pause and what in [NOTIFICATION_APPLICATION_PAUSED,NOTIFICATION_WM_GO_BACK_REQUEST,NOTIFICATION_WM_WINDOW_FOCUS_OUT] and jeu:
		if what==NOTIFICATION_APPLICATION_PAUSED: sauver()
		pause()

func _unhandled_key_input(event):
	if not jeu and event.is_pressed() and not event.is_echo() and event.keycode==KEY_ESCAPE:
		if en_cours and mission.result=='': reprendre()
		else: accueil()

func signaler(s):
	notification=s
	reste=2.7

func lieu(pos:Vector3):
	if pos.z<-12.1: return 'Portail rouge   •   sortie de la cour'
	if pos.distance_to(Vector3(-5,0,4))<4.8: return 'Marché des étoffes'
	if pos.distance_to(Vector3(6,0,-9))<4.7 or (pos.x>2.5 and pos.z<-3.2): return 'Atelier et jarres'
	if pos.z>7.2: return 'Entrée de la cour'
	return 'Place intérieure'

func actualiser_lieu():
	var nouveau=lieu(hero.position)
	if nouveau==lieu_courant: return
	lieu_courant=nouveau
	if horloge>.2: signaler(nouveau)

func action(nom):
	if not jeu: return
	if nom=='Pause':
		get_viewport().set_input_as_handled()
		pause()
		return
	if intro>0: intro=0.
	match nom:
		'Journal': journal()
		'Vue': cam.first=not cam.first
		'Sauver': signaler('Sauvegarde effectuée' if sauver() else 'Échec de la sauvegarde')
		'Parler': interagir()
		'Soin':
			if mission.soins>0 and hero.hp<100:
				mission.soins-=1
				hero.hp=mini(100,hero.hp+42)
				sons.son('appel')
			else: signaler('Aucun soin disponible' if mission.soins==0 else 'Santé maximale')
		_: duel.agir(nom,direction())

func direction():
	var axis=ui.controls.move_axis()
	return Vector3(axis.x,0,axis.y).rotated(Vector3.UP,cam.yaw)

func avancer():
	mission.retenir()
	sons.son('appel')
	sauver()
	reprendre()

func dialogue(personne,titre,texte,reponses):
	page(titre,texte,reponses)
	personne.action=0.
	personne.regard=hero.position
	cam.cadrer(hero,personne)
	personne.face(hero.position-personne.position,1.)
	personne.anim.active=true
	personne.play('Idle_Talking_Loop',.88)
	if hero.is_on_floor() and hero.action<=0:
		hero.ecoute=true
		hero.face(personne.position-hero.position,1.)
		hero.anim.active=true
		hero.play('Idle_Loop')

func jarre_accessible(i):
	if mission.trouvailles.has(i) or hero.position.distance_to(OBJETS[i])>=2.4: return false
	var rayon=PhysicsRayQueryParameters3D.create(hero.position+Vector3.UP,OBJETS[i]+Vector3.UP*.55,1)
	return get_world_3d().direct_space_state.intersect_ray(rayon).is_empty()

func retrouvailles():
	page('Adjovi','« Kossi ! J’ai fait deux fois le tour du marché pour te chercher. »\n\n« Nous pouvons partir ensemble. Quand les soldats du royaume ont ramené des captifs ici, combien de familles ont pu en faire autant ? »',{'Les conduire au portail':avancer,'Écouter Kossi':reponse_kossi})
	cam.cadrer_famille(hero,adjovi,kossi)
	for a in [hero,adjovi,kossi]:
		a.anim.active=true
		a.action=0.
		a.regard=(kossi.position if a==adjovi else adjovi.position)
		a.face((kossi.position if a==adjovi else adjovi.position)-a.position,1.)
		a.ecoute=a!=adjovi
		a.play('Idle' if a!=adjovi else 'Interact',1.,true)
	adjovi.anim.queue('Idle_Talking')

func reponse_kossi():
	adjovi.anim.clear_queue()
	adjovi.play('Idle')
	adjovi.ecoute=true
	kossi.ecoute=false
	kossi.play('Idle_Talking',.92)
	hero.face(kossi.position-hero.position,1.)
	ui.page('Kossi','« Je sais, je te dois encore deux jarres. Je les referai. »\n\nIl regarde sa sœur.\n\n« Cette fois, je marche avec toi. »',{'Les conduire au portail':avancer})

func interaction_proche():
	if hero.position.distance_to(adjovi.position)<2.55: return true
	if (mission.mode==2 or (mission.mode==0 and mission.phase==2)) and hero.position.distance_to(kossi.position)<2.55: return true
	if mission.mode==2:
		for i in OBJETS.size():
			if jarre_accessible(i): return true
	return false

func interagir():
	if duel.actif: return
	var a=hero.position.distance_to(adjovi.position)<2.55
	var k=hero.position.distance_to(kossi.position)<2.55
	if mission.mode==0:
		if a and mission.phase==0:
			dialogue(adjovi,'Adjovi','« Sènami ! J’ai compté les nôtres deux fois. Kossi manque toujours. Il est parti chercher ses jarres près du portail. J’ai entendu des cris. »',{'Je vais le retrouver.':avancer,'Comment reconnaître son atelier ?':indice_atelier})
			return
		if k and mission.phase==2:
			dialogue(kossi,'Kossi','« Il voulait nos réserves. J’aurais dû laisser les jarres… Ma sœur est restée seule au marché. Ramène-moi près d’elle. »',{'Suis-moi.':avancer})
			return
		if a and mission.phase==3:
			if kossi.position.distance_to(adjovi.position)>1.95:
				signaler('Attendez que Kossi vous rejoigne.')
				return
			retrouvailles()
			return
	if mission.mode==2:
		for i in OBJETS.size():
			if jarre_accessible(i):
				mission.trouvailles.append(i)
				objets[i].hide()
				hero.play('PickUp_Table',1.5,true)
				hero.action=.82
				mission.cauris+=4
				signaler('Jarres de Kossi   %d / 3    •    +4 cauris'%mission.trouvailles.size())
				sons.son('appel')
				sauver()
				return
	if a:
		var choix={}
		if mission.cauris>=6: choix['Acheter un soin pour 6 cauris']=acheter
		choix['Retour']=reprendre
		dialogue(adjovi,'Marché   /   Adjovi','« Le passage vers la cour est au nord. J’ai des provisions si tu veux reprendre des forces. »\n\nBourse • %d cauris'%mission.cauris,choix)
	elif k and mission.mode==2:
		if mission.trouvailles.size()==3 and mission.histoire.is_empty():
			mission.histoire.append('Les jarres de Kossi   •   terminée')
			mission.cauris+=18
			sauver()
			dialogue(kossi,'Les jarres de Kossi','« Les trois sont intactes ! Prends ces 18 cauris. »',{'Explorer encore':reprendre})
		elif not mission.histoire.is_empty():
			dialogue(kossi,'Kossi','« Les trois sont là. Regarde les deux traits blancs sur la terre rouge. C’est comme ça qu’Adjovi reconnaît mes jarres, même de loin. »',{'Retour':reprendre})
		else: dialogue(kossi,'Kossi','« Tu vois les deux traits blancs sur mes jarres ? J’en ai laissé de pareilles dans les maisons. Passe sous les auvents. Il m’en manque encore %d. »'%(3-mission.trouvailles.size()),{'Retour':reprendre})
	else: signaler('Rapprochez-vous du repère.')

func indice_atelier():
	dialogue(adjovi,'Le chemin de l’atelier','« Remonte la place vers le portail. Sur ta droite, cherche la toile rouge et les jarres aux deux traits blancs. Kossi me doit encore deux de ces jarres. Rappelle-le-lui quand tu le verras. »',{'Je vais le retrouver.':avancer})

func acheter():
	mission.soins+=1
	mission.cauris-=6
	sauver()
	reprendre()

func cible():
	match mission.mode:
		0: return [adjovi.position,ennemi.position,kossi.position,adjovi.position,Mission.SORTIE,null][mission.phase]
		2:
			for i in OBJETS.size():
				if not mission.trouvailles.has(i): return OBJETS[i]
			return kossi.position if mission.histoire.is_empty() else null
	return ennemi.position

func fin(victoire):
	mission.result='victoire' if victoire else 'échec'
	var text='Les deux proches ont franchi le passage. Le 17 novembre 1892, les troupes françaises prennent Abomey. L’histoire de Sènami est une fiction.' if mission.mode==0 else 'La place a tenu. Assauts remportés • %d'%mission.manche
	if victoire:
		sons.son('appel')
		page('Mission accomplie',text,{'Rejouer':commencer.bind(mission.mode),'Choisir un mode':modes,'Accueil':accueil})
	else:
		page('Temps écoulé' if mission.temps<=0 else 'Défaite','Votre progression est conservée au dernier point de reprise.',{'Réessayer':commencer.bind(0,true),'Recommencer':commencer.bind(mission.mode),'Accueil':accueil})

func progression(dt):
	if hero.hp<=0:
		fin(false)
		return
	if mission.mode==3:
		mission.temps-=dt
		if mission.temps<=0:
			fin(false)
			return
	if mission.mode==0:
		if mission.phase==5:
			fin(true)
			return
		if mission.phase==1 and ennemi.hp<=0:
			mission.cauris+=8
			avancer()
		if mission.phase==4 and hero.position.distance_to(Mission.SORTIE)<2.5:
			if maxf(adjovi.position.z,kossi.position.z)<-13.1:
				mission.retenir()
				sauver()
				fin(true)
			else: signaler('Attendez les deux membres de la famille.')
	elif mission.mode!=2 and ennemi.hp<=0:
		prochaine+=dt
		if prochaine>1.6:
			if mission.manche>=(2 if mission.mode==1 else 3):
				fin(true)
				return
			mission.manche+=1
			mission.cauris+=6
			ennemi.hp=100
			ennemi.collision_layer=2
			ennemi.collision_mask=3
			ennemi.position=Vector3(0,0,-6 if hero.position.z>0 else 7)
			duel.difficulte+=.18
			prochaine=0.
			sauver()

func guider(a,goal,dt,speed,stop):
	var d=goal-a.position
	var v=Vector3.ZERO
	if d.length()>stop and a.action<=0 and a.stun<=0:
		if not chemins.has(a) or chemins[a][0]<horloge:
			var query=PhysicsRayQueryParameters3D.create(a.position+Vector3.UP,goal+Vector3.UP,1)
			var path=d.slide(Vector3.UP).normalized() if get_world_3d().direct_space_state.intersect_ray(query).is_empty() else monde.route(a.position,goal)
			chemins[a]=[horloge+.13,path]
		v=chemins[a][1]*speed
		a.face(v,dt)
	elif a.position.distance_to(hero.position)<4: a.face(hero.position-a.position,dt)
	a.step(v,dt)
	sons.pas(a,false)

func habitants(dt):
	var follow=mission.mode==0 and mission.phase>=3
	var dest=hero.position
	if follow and hero.position.z< -12: dest=Vector3(0,0,-16.4)
	if follow and mission.phase==3 and hero.position.distance_to(adjovi.position)<3.4:
		var accueil=adjovi.position+Vector3(1.12,0,.18)
		if hero.position.distance_to(accueil)<.87: accueil=adjovi.position+Vector3(.05,0,1.12)
		guider(kossi,accueil,dt,3.2,.26)
		if kossi.position.distance_to(accueil)<.3: kossi.face(adjovi.position-kossi.position,dt)
	elif follow:
		guider(kossi,dest+Vector3(.62,0,0),dt,3.65,1.05)
	else:
		guider(kossi,kossi.home,dt,1.36,.32)
		var distance=kossi.position.distance_to(hero.position)
		if distance>6.: accueil_kossi=false
		if mission.mode==2 or (mission.mode==0 and mission.phase==2):
			if distance<4. and not accueil_kossi and kossi.is_on_floor():
				accueil_kossi=true
				kossi.action=1.58
				kossi.play('Idle_Talking',1.1,true)
			elif distance>4.5 and kossi.action<=0:
				kossi.face(Vector3(.5,0,-1.),dt*.22)
	if follow and mission.phase>=4:
		guider(adjovi,dest-Vector3(.62,0,0),dt,3.5,1.05)
	elif duel.actif and ennemi.position.distance_to(adjovi.position)<4:
		guider(adjovi,Vector3(-4,0,10),dt,3.,.6)
	else:
		guider(adjovi,adjovi.home,dt,1.45,.36)
		if adjovi.position.distance_to(adjovi.home)<.36 and adjovi.position.distance_to(hero.position)>=4.:
			adjovi.face(Vector3(.7,0,.7),dt*.24)
	if duel.actif:
		guider(ennemi,hero.position,dt,2.56*duel.difficulte,1.04)
	else: ennemi.step(Vector3.ZERO,dt)
	for a in [adjovi,kossi]:
		if a.action<=0 and a.position.distance_to(hero.position)<5.2: a.regard=hero.position
		elif a.action<=0: a.regard=Vector3.ZERO

func _physics_process(dt):
	if not jeu: return
	if intro>0:
		intro=maxf(0,intro-dt)
		var t=smoothstep(0.,1.,1.-intro/3.5)
		cam.position=Vector3(4,5.6,16).lerp(Vector3(.36,1.95,13.79),t)
		cam.look_at(Vector3(0,1.26,10))
		ui.status(hero,100,'Abomey    ◆    Novembre 1892','La cour des absents',null,cam,'','')
		if ui.controls.move_axis().length()>.1: intro=0
		return
	horloge+=dt
	reste-=dt
	var distance=hero.position.distance_to(ennemi.position)
	var menace=ennemi.hp>0 and (mission.mode in [1,3] or (mission.mode==0 and mission.phase==1 and (duel.actif or distance<6.5)))
	if menace and not duel.actif:
		duel.verrou=true
		duel.actif=true
	sons.theme('urgence' if duel.actif else 'place')
	var axis=direction()
	var run=ui.controls.held('Courir') and axis.length()>.2 and duel.energie>2 and hero.action<=0
	duel.avancer(dt,ui.controls.held('Garde'),run)
	hero.arme.visible=duel.actif and hero.hp>0
	ennemi.arme.visible=duel.actif and ennemi.hp>0
	var velocity=axis*(5.65 if run else 3.25)
	if duel.garde: velocity=axis*1.38
	if hero.action>0: velocity*=.24
	if duel.esquive>0: velocity=duel.fuite.normalized()*5.8
	if duel.verrou and duel.actif: hero.face(ennemi.position-hero.position,dt)
	elif not cam.first and hero.action<=0: hero.face(axis,dt)
	hero.step(velocity,dt,'Sword_Idle' if duel.garde else 'Idle_Loop')
	sons.pas(hero)
	habitants(dt)
	cam.placer(hero,duel,ui.controls.look_axis(dt),dt)
	actualiser_lieu()
	progression(dt)
	if not jeu: return
	var hint='' if ui.controls.tactile else 'E  Interagir    •    V  Vue    •    Maj  Courir    •    Échap  Menu'
	ui.controls.contexte(duel.actif,hero.hp<100,interaction_proche())
	var enemy=''
	if duel.actif:
		enemy='Rival   %d   %s'%[ennemi.hp,'   !   Attaque' if duel.frappe>0 else ('   ◆   Garde' if duel.garde else '')]
		if hero.action>0: enemy+='    •    '+duel.technique
		if not ui.controls.tactile: hint='Clic gauche  Enchaîner    •    Clic droit  Garde    •    Garde + frappe  Percée    •    Espace  Esquive'
	elif cible()!=null and hero.position.distance_to(cible())<2.45 and mission.phase!=4:
		hint='Parler  •  Interagir' if ui.controls.tactile else 'E   /   Interagir'
	ui.alerte.color.a=duel.alerte
	ui.status(hero,duel.energie,mission.objectif(),notification if reste>0 else hint,cible(),cam,enemy,'SÈNAMI    •    %s    •    %d cauris    /    %d soin(s)'%[lieu_courant,mission.cauris,mission.soins])
