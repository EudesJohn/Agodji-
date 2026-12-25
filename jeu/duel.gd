extends RefCounted

signal son(nom:String)
var heros
var rival
var garde=false
var verrou=false
var energie=100.0
var esquive=0.0
var fuite=Vector3.ZERO
var impact=0.0
var frappe=0.0
var combo=0
var chaine=0.0
var delai=.7
var parade=0.0
var actif=false
var alerte=0.0
var difficulte=1.0
const GESTES=[
	{ 'nom':'Élan','clip':'Sword_Attack','vitesse':1.8,'temps':.30,'duree':.79,'points':19,'cout':13,'distance':1.8 },
	{ 'nom':'Revers','clip':'Punch_Cross','vitesse':1.42,'temps':.27,'duree':.68,'points':24,'cout':14,'distance':1.52 },
	{ 'nom':'Percée','clip':'Punch_Jab','vitesse':1.33,'temps':.22,'duree':.61,'points':31,'cout':16,'distance':1.33 }]
var technique=''
var attente=0.
var tour=0

func _init(h,r):
	heros=h
	rival=r

func agir(nom,dir):
	if heros.hp<=0 or heros.stun>0: return
	if nom=='Cible':
		verrou=actif and not verrou
		return
	if not heros.is_on_floor(): return
	if heros.action>0:
		if nom=='Frapper' and actif and chaine>0 and heros.action<.16: attente=.18
		return
	if nom=='Esquive' and energie>=22:
		esquive=.5
		chaine=0.
		attente=0.
		technique='Esquive'
		energie-=22
		fuite=dir if dir.length()>.2 else heros.basis.z
		heros.action=.57
		heros.play('Roll',2.56,true)
		son.emit('elan')
	elif nom=='Frapper' and actif:
		var choix=2 if garde else ((combo+1)%3 if chaine>0 else 0)
		var geste=GESTES[choix]
		if energie<geste.cout: return
		if heros.position.distance_to(rival.position)<2.5: heros.face(rival.position-heros.position,1)
		combo=choix
		technique=geste.nom
		impact=geste.temps
		heros.action=geste.duree
		chaine=heros.action+.43
		heros.play(geste.clip,geste.vitesse,true)
		energie-=geste.cout
		attente=0.
		son.emit('elan')
	elif nom=='Saut' and energie>=12:
		heros.velocity.y=6.0
		energie-=12

func avancer(dt,defense,course):
	chaine=maxf(0,chaine-dt)
	esquive=maxf(0,esquive-dt)
	alerte=maxf(0,alerte-dt)
	parade=maxf(0,parade-dt)
	attente=maxf(0,attente-dt)
	if attente>0 and heros.action<=0: agir('Frapper',Vector3.ZERO)
	var protegee=actif and defense and heros.action<=0 and energie>=6 and heros.stun==0
	if protegee and not garde: parade=.19
	garde=protegee
	if course: energie=maxf(0,energie-dt*13)
	elif heros.action==0 and not garde: energie=minf(100,energie+dt*19)
	if impact>0:
		impact-=dt
		var v=rival.position-heros.position
		if impact<=0 and actif and v.length()<GESTES[combo].distance and -heros.basis.z.dot(v.normalized())>.4:
			rival.hit(GESTES[combo].points,v.normalized())
			son.emit('impact')
			frappe=0
			delai=.38
			if rival.hp<=0:
				actif=false
				verrou=false
	if not actif: return
	delai-=dt
	var diff=heros.position-rival.position
	var dist=diff.length()
	if frappe>0:
		frappe-=dt
		if frappe<=0 and dist<1.63 and esquive<=0:
			son.emit('impact')
			if garde and parade>0:
				rival.hit(9,-diff.normalized())
				delai=1.4
			elif garde: energie=maxf(0,energie-14)
			else:
				heros.hit(roundi(17*difficulte),diff.normalized())
				impact=0
				attente=0.
				chaine=0.
				alerte=.27
	elif delai<=0 and dist<1.27 and rival.stun<=0:
		var geste=GESTES[tour%3]
		tour+=1
		frappe=geste.temps*1.55
		delai=1.58/difficulte
		rival.action=geste.duree*1.55
		rival.play(geste.clip,geste.vitesse/1.55,true)
		son.emit('elan')
	if rival.hp<=0:
		actif=false
		verrou=false
