extends RefCounted

const SORTIE=Vector3(0,0,-16)
const MODES=['Histoire','Campagne militaire','Exploration libre','Défi de survie']
const TACHES=['Retrouver Adjovi au marché','Protéger Kossi près de l’atelier','Parler à Kossi','Revenir auprès d’Adjovi','Guider la famille au-delà du portail','La cour des absents  •  Épilogue']
var mode=0
var phase=0
var manche=1
var temps=90.0
var cauris=12
var soins=1
var trouvailles=[]
var histoire=[]
var famille=[]
var fichier='user://parcours.cfg'
var result=''
var gate=Vector3(0,0,7)

func objectif():
	match mode:
		1: return 'Tenir le marché   •   assaut %d / 2' % manche
		2:
			if trouvailles.size()==3: return 'Rapporter les jarres à Kossi' if histoire.is_empty() else 'Exploration libre   •   Jarres remises'
			return 'Explorer la cour   •   poteries retrouvées %d / 3' % trouvailles.size()
		3: return 'Survie   •   duel %d / 3    •    %d s' % [manche,ceili(temps)]
	return TACHES[phase]

func retenir():
	histoire.append(objectif())
	phase+=1

func sauver(hero,duel,vue,yaw,pitch):
	if hero.hp<=0 or result!='': return false
	var cfg=ConfigFile.new()
	var data={'mode':mode,'phase':phase,'manche':manche,'temps':temps,'cauris':cauris,'soins':soins,'trouvailles':trouvailles,'histoire':histoire,'vue':vue,'yaw':yaw,'energie':duel.energie}
	for key in data: cfg.set_value('partie',key,data[key])
	cfg.set_value('partie','pitch',pitch)
	for a in famille:
		cfg.set_value('acteur'+str(a.role),'position',a.position)
		cfg.set_value('acteur'+str(a.role),'orientation',a.rotation.y)
		cfg.set_value('acteur'+str(a.role),'hp',a.hp)
	var temp=fichier+'.tmp'
	if cfg.save(temp)!=OK: return false
	return DirAccess.rename_absolute(temp,fichier)==OK

func charger():
	var cfg=ConfigFile.new()
	if cfg.load(fichier)!=OK: return null
	if cfg.get_value('partie','mode',-1) not in [0,1,2,3]: return null
	if cfg.get_value('partie','phase',-1) not in range(TACHES.size()): return null
	for k in ['mode','phase','manche','temps','cauris','soins','trouvailles','histoire']:
		set(k,cfg.get_value('partie',k,get(k)))
	for a in famille:
		var section='acteur'+str(a.role)
		a.position=cfg.get_value(section,'position',a.home)
		a.rotation.y=cfg.get_value(section,'orientation',a.rotation.y)
		a.hp=cfg.get_value(section,'hp',100)
		if a.hp==0:
			a.collision_layer=0
			a.collision_mask=1
			a.play('Death01')
			a.anim.seek(a.anim.current_animation_length-.01,true)
	return cfg
