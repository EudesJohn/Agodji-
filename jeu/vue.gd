extends Camera3D

var yaw=0.0
var pitch=-.18
var first=false
var blend=0.0
var distance=3.85
var sensitivity=1.0
var camera_probe=SphereShape3D.new()
var probe_query=PhysicsShapeQueryParameters3D.new()
var avant_dialogue={}
var reflet=OmniLight3D.new()

func cadrer_famille(hero,adjovi,kossi):
	if not plan(hero,[hero,adjovi,kossi]): cadrer(hero,adjovi)

func cadrer(hero,personne):
	return plan(hero,[hero,personne])

func plan(hero,groupe):
	var duo=groupe.size()==2
	var centre=Vector3.ZERO
	for a in groupe: centre+=a.position
	centre=centre/groupe.size()+Vector3.UP*(1.24 if duo else 1.15)
	var taille=get_viewport().get_visible_rect().size
	var panneau=minf(652.,taille.x*.55)
	var bas_cadre=taille.y*(.47 if taille.y>taille.x else .65)
	var espace=get_world_3d().direct_space_state
	var initiale=transform
	var ancien_fov=fov
	var meilleure_pose=initiale
	var meilleur=-INF
	fov=47. if duo else 43.
	var distances=[1.85,2.35,3.,3.8,4.8,6.] if duo else [2.7,3.5,4.5,5.6]
	# Les positions dépendent du trajet du joueur. Comparer les visages projetés.
	for i in 16:
		var direction=Vector3.BACK.rotated(Vector3.UP,i*TAU/16.)
		for recul in distances:
			position=centre+direction*recul+Vector3.UP*.38
			look_at(centre)
			rotate_y(atan(panneau/taille.y*tan(deg_to_rad(fov*.5))))
			var visages=[]
			var marge=taille.x
			for a in groupe:
				var tete=a.position+Vector3.UP*1.55
				if is_position_behind(tete): break
				var p=unproject_position(tete)
				if p.x<52 or p.x>taille.x-52 or p.y<72 or p.y>bas_cadre: break
				if espace.intersect_ray(PhysicsRayQueryParameters3D.create(tete,position,1)): break
				for x in visages: marge=minf(marge,absf(x-p.x))
				visages.append(p.x)
			if visages.size()!=groupe.size() or marge<100.: continue
			var score=marge-22.*recul+direction.z*24.
			if duo:
				var axe=(hero.position-groupe[1].position).normalized()
				var capacite=(taille.y-bas_cadre)*.52 if taille.y>taille.x else (taille.x-panneau)*.55
				score=minf(marge,capacite)-40.*recul-120.*absf(direction.dot(axe)-.32)
			if score>meilleur:
				meilleur=score
				meilleure_pose=transform
	transform=initiale
	fov=ancien_fov
	if meilleur==-INF: return false
	avant_dialogue={'pose':initiale,'fov':ancien_fov,'visible':hero.avatar.visible}
	hero.avatar.show()
	transform=meilleure_pose
	fov=47. if duo else 43.
	reflet.global_position=centre+(position-centre).normalized()*1.65+Vector3.UP*.85
	reflet.show()

	return true

func quitter_dialogue(hero):
	if avant_dialogue.is_empty(): return
	transform=avant_dialogue.pose
	fov=avant_dialogue.fov
	hero.avatar.visible=avant_dialogue.visible
	reflet.hide()
	avant_dialogue.clear()

func _ready():
	add_child(reflet)
	reflet.hide()
	reflet.light_color=Color('ffe7ca')
	reflet.light_energy=1.4
	reflet.omni_range=3.6
	reflet.light_specular=.25
	camera_probe.radius=.2
	probe_query.shape=camera_probe
	probe_query.collision_mask=1

func placer(hero,duel,motion,dt):
	var v=duel.rival.position-hero.position
	if duel.verrou and duel.actif:
		yaw=lerp_angle(yaw,atan2(-v.x,-v.z),minf(dt*11,1))
		pitch=lerpf(pitch,-.13,minf(dt*6,1))
	else:
		yaw-=motion.x*sensitivity
		pitch=clampf(pitch-motion.y*sensitivity,-1.04,.68)
	blend=move_toward(blend,float(first),dt*3.2)
	var t=smoothstep(0.,1.,blend)
	rotation=Vector3(pitch,yaw,0)
	var eye=hero.position+Vector3.UP*lerpf(1.26,1.58,t)
	var back=(basis.z*3.85+basis.x*.36)*(1-t)
	var ideal=back.length()
	if ideal>.05:
		probe_query.transform=Transform3D(Basis.IDENTITY,eye)
		probe_query.motion=back
		var sweep=get_world_3d().direct_space_state.cast_motion(probe_query)
		if sweep.size()==2 and sweep[0]<1.:
			ideal=maxf(0.,ideal*sweep[0]-.035)
	distance=minf(ideal,move_toward(distance,ideal,dt*22))
	position=eye+back.normalized()*distance
	near=.045
	fov=lerpf(62,76,t)
	hero.avatar.visible=distance>.54
	if first and not duel.verrou: hero.rotation.y=yaw
