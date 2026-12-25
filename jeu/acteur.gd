extends CharacterBody3D

const COSTUMES = [
	["ba9488","273955","272531","903421","20191a","b59982","281714","be995f"],
	["c59d8c","ac542d","28485a","d58d43","241d19","bca08b","231c17","eaca92"],
	["fff0db","ccb896","504233","37465c","241c1a","aa927f","281c18","593929"],
	["d7b3a5","8c3325","45332f","392826","231b19","ac9689","251816","b18a5b"]]
var avatar: Node3D
var anim: AnimationPlayer
var hp := 100
var stun := 0.0
var action := 0.0
var push := Vector3.ZERO
var home: Vector3
var role: int
var appui=-1
var derniers_pas={}
var pas_spatial:AudioStreamPlayer3D
var pieds=[]
var arme: Node3D
var corps:MeshInstance3D
var ouverte:Mesh
var fermee:Mesh
var en_garde=false
var ecoute=false
var regard=Vector3.ZERO

func setup(id:int, point:Vector3):
	role=id
	home=point
	position=point
	avatar=load("res://art/%s.glb" % ['senami','marchande','male','male'][id]).instantiate()
	add_child(avatar)
	avatar.rotation.y=PI
	avatar.scale=Vector3.ONE*[0.966,0.922,0.995,1.023][id]
	var mesh:MeshInstance3D=avatar.find_children("*","MeshInstance3D")[0]
	corps=mesh
	for i in mesh.mesh.get_surface_count():
		var m=mesh.mesh.surface_get_material(i).duplicate()
		if id in [0,1]:
			m.metallic=0.
			m.roughness=.96
			mesh.set_surface_override_material(i,m)
			continue
		m.albedo_color=Color(COSTUMES[id][i])
		m.roughness=.56 if i==0 else .9
		m.cull_mode=BaseMaterial3D.CULL_DISABLED
		mesh.set_surface_override_material(i,m)
	anim=avatar.find_children("*","AnimationPlayer")[0]
	for clip in anim.get_animation_list():
		if clip in ["Idle","Idle_Talking","Jog_Fwd","Sprint","Walk","Jump","Sword_Idle"]:
			anim.get_animation(clip).loop_mode=Animation.LOOP_LINEAR
	play("Idle_Loop")
	var col=CollisionShape3D.new()
	col.shape=CapsuleShape3D.new()
	col.shape.radius=0.32
	col.shape.height=1.7
	col.position.y=.86
	add_child(col)
	collision_layer=2
	collision_mask=3
	floor_snap_length=.16
	var rig=avatar.find_children('*','Skeleton3D',true,false)[0]
	var mouvement=preload('res://souplesse.gd').new()
	mouvement.acteur=self
	rig.add_child(mouvement)
	var plane=PlaneMesh.new()
	plane.size=Vector2(.46,.68)
	plane.material=ShaderMaterial.new()
	plane.material.shader=preload('res://contact.gdshader')
	for cote in ['L','R']:
		var ombre=MeshInstance3D.new()
		ombre.mesh=plane
		ombre.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(ombre)
		pieds.append([rig.find_bone('DEF-foot.'+cote),ombre])
	rig.skeleton_updated.connect(appuis.bind(rig))

func appuis(rig):
	for pied in pieds:
		var p=to_local(rig.to_global(rig.get_bone_global_pose(pied[0]).origin))
		var ombre=pied[1]
		var hauteur=p.y+global_position.y
		ombre.visible=hauteur<.32 and avatar.visible
		if ombre.visible:
			ombre.position=Vector3(p.x,.015-global_position.y,p.z-.06)
			ombre.scale=Vector3.ONE*clampf((.33-hauteur)*4.,.08,1.)

func armer():
	var skeletons=avatar.find_children("*","Skeleton3D",true,false)
	if skeletons.is_empty():
		push_error("Squelette absent : arme non attachée")
		return
	# Évite la double déconnexion de BoneAttachment3D dans l'export Godot 4.3.
	var squelette:Skeleton3D=skeletons[0]
	var index_main=squelette.find_bone("DEF-hand.R")
	if index_main<0:
		push_error("Main droite absente du squelette")
		return
	var att=Node3D.new()
	att.name="AttacheSabre"
	squelette.add_child(att)
	var suivre=func(): att.transform=squelette.get_bone_global_pose(index_main)
	squelette.skeleton_updated.connect(suivre)
	suivre.call()
	arme=load("res://art/sabre.glb").instantiate()
	arme.name="Sabre"
	arme.hide()
	att.add_child(arme)
	ouverte=corps.mesh
	fermee=preload('res://paume.gd').fermer(ouverte,role==0)
	arme.rotation.x=PI/2
	arme.position=Vector3(-.024,.064,-.118) if role==0 else Vector3(-.047,.151,-.058)
	arme.visibility_changed.connect(actualiser_main)

func actualiser_main():
	corps.mesh=fermee if arme.visible else ouverte

func play(clip:String,rate:=1.0,force:=false):
	clip=clip.trim_suffix("_Loop")
	if force or anim.current_animation!=clip:
		anim.play(clip,.075 if force else .18,rate)

func face(dir:Vector3,dt:float):
	if dir.length_squared()>.005:
		rotation.y=lerp_angle(rotation.y,atan2(-dir.x,-dir.z),minf(1,dt*16))

func hit(amount:int,dir:Vector3):
	hp=maxi(0,hp-amount)
	push=dir*2.4
	stun=.32
	action=0
	play("Hit_Chest" if hp>0 else "Death01",1.25,true)
	if hp==0:
		collision_layer=0
		collision_mask=1

func step(v:Vector3,dt:float,rest:="Idle_Loop"):
	en_garde=rest=='Sword_Idle'
	stun=maxf(stun-dt,0)
	action=maxf(action-dt,0)
	if hp<=0 or stun>0: v=Vector3.ZERO
	velocity.x=move_toward(velocity.x,v.x,dt*28)
	velocity.z=move_toward(velocity.z,v.z,dt*28)
	velocity.y=maxf(-12,velocity.y-20*dt)
	velocity+=push
	move_and_slide()
	velocity-=push
	push=push.move_toward(Vector3.ZERO,dt*12)
	if hp>0 and stun==0 and action==0:
		if not is_on_floor(): play("Jump_Loop")
		elif velocity.length()>4.4: play("Sprint_Loop")
		elif velocity.length()>2.1: play("Jog_Fwd_Loop")
		elif velocity.length()>.1: play("Walk_Loop")
		elif arme and arme.visible: play('Sword_Idle',1.18 if rest=='Sword_Idle' else .86)
		elif rest in ["Punch_Enter","Sword_Idle"]:
			if anim.assigned_animation!=rest: play(rest,1.6)
		else: play(rest)
