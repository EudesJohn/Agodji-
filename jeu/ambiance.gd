extends Node

var musique=AudioStreamPlayer.new()
var pistes={}
var fondu:Tween
var vent=AudioStreamPlayer.new()
var fx={}
var tracks={}
var courant=''
var pas_volume=2
var banques={}
var dernier={}
var pas_joues=0
var tissus=AudioStreamPlayer.new()
var froissements=[]

func _ready():
	add_child(tissus)
	for nom in ['cloth','cloth-heavy']:
		froissements.append(load('res://sons/'+nom+'.wav'))
	for nom in ['accueil','place','urgence','vent']:
		var s=load('res://sons/'+nom+'.wav')
		s.loop_mode=AudioStreamWAV.LOOP_FORWARD
		s.loop_end=int(s.get_length()*s.mix_rate)
		tracks[nom]=s
	for nom in ['accueil','place','urgence']:
		var piste=musique if nom=='accueil' else AudioStreamPlayer.new()
		add_child(piste)
		piste.stream=tracks[nom]
		piste.volume_db=-60
		pistes[nom]=piste
	add_child(vent)
	vent.stream=tracks.vent
	vent.volume_db=-24
	vent.play()
	for sol in ['dirt','grass','sand','wood']:
		banques[sol]=[]
		for i in (3 if sol in ['grass','sand'] else 2):
			var p=AudioStreamPlayer.new()
			p.stream=load('res://sons/%s_footstep.%d.ogg'%[sol,i+1])
			add_child(p)
			banques[sol].append(p)
	for nom in ['elan','impact','appel']:
		var p=AudioStreamPlayer.new()
		add_child(p)
		p.stream=load('res://sons/'+nom+'.wav')
		p.volume_db=-15 if nom=='appel' else -11
		fx[nom]=p

func theme(nom):
	if courant==nom: return
	if fondu: fondu.kill()
	courant=nom
	musique=pistes[nom]
	if not musique.playing: musique.play()
	fondu=create_tween().set_parallel()
	for piste in pistes.values():
		if not piste.playing: continue
		var volume=(-30 if nom=='place' else -19) if piste==musique else -60
		fondu.tween_property(piste,'volume_db',float(volume),.85)
		if piste!=musique: fondu.tween_callback(piste.stop).set_delay(.85)

func son(nom):
	fx[nom].pitch_scale=randf_range(.93,1.08)
	fx[nom].play()

func pas(hero,proche=true):
	var anim=hero.anim
	if pas_volume==0 or not hero.is_on_floor() or hero.get_real_velocity().length()<.45 or anim.current_animation not in ['Walk','Jog_Fwd','Sprint']:
		hero.appui=-1
		return
	var phase=fposmod(anim.current_animation_position/anim.current_animation_length+.11,1.)
	var pied=int(phase*2)
	if pied==hero.appui: return
	hero.appui=pied
	var x=absf(hero.position.x)
	var z=hero.position.z
	var sol='dirt'
	if x>9 and z> -12 or (x>5 and z< -15): sol='wood'
	elif x>7 or z>17: sol='grass'
	elif absf(z+13)<2.4 or absf(z-5)<2.8: sol='sand'
	var historique=dernier if proche else hero.derniers_pas
	var choix=banques[sol].duplicate()
	choix.erase(historique.get(sol))
	var p=choix.pick_random()
	historique[sol]=p
	if not proche:
		if not hero.pas_spatial:
			hero.pas_spatial=AudioStreamPlayer3D.new()
			hero.pas_spatial.unit_size=2.
			hero.pas_spatial.max_distance=13.
			hero.add_child(hero.pas_spatial)
		hero.pas_spatial.stream=p.stream
		p=hero.pas_spatial
	p.volume_db={'dirt':-9,'grass':-6,'sand':-21,'wood':-20}[sol]+(pas_volume-2)*6+randf_range(-1.5,1.)
	if not proche: p.volume_db-=4
	if anim.current_animation=='Walk': p.volume_db-=3
	p.pitch_scale=randf_range(.92,1.045)
	p.play(.0 if sol=='wood' else .027)
	if proche:
		pas_joues+=1
		if pied==1 and anim.current_animation!='Walk' and not tissus.playing:
			tissus.stream=froissements[1 if anim.current_animation=='Sprint' else 0]
			tissus.volume_db=-22+(pas_volume-2)*5
			tissus.pitch_scale=randf_range(.9,1.07)
			tissus.play()
