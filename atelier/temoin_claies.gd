extends SceneTree

const CLAIES=preload('res://abords.gd').CLAIES
const KOSSI=Vector3(7.3,.0,1.18)
var monde=preload('res://quartier.gd').new()
var cam=Camera3D.new()

func _initialize(): call_deferred('run')

func photo(nom,oeil,cible,fov):
	cam.position=oeil
	cam.look_at(cible)
	cam.fov=fov
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_jpg('../atelier/claies_'+nom+'.jpg',.96)

func run():
	root.add_child(monde)
	root.add_child(cam)
	monde.quality(1)
	await physics_frame
	await physics_frame
	print('RNG ',monde.rng.state)
	for p in CLAIES:
		print('=== ',p)
		for nom in monde.props:
			for t in monde.props[nom]:
				if t.origin.distance_to(p)<2.5: print(nom, ' ',t.origin, ' ',t.basis.get_scale().x)
		for m in monde.get_children():
			if m is MeshInstance3D and m.mesh==monde.jars[0] and m.position.distance_to(p)<2.5: print('jarre ', m.position, ' ',m.scale.x)
		for col in monde.solid.get_children():
			if col.position.distance_to(p)<2.5: print('collider ',col.position,' ',col.shape.size)
		await photo(str(CLAIES.find(p)),p+Vector3(-signf(p.x)*2.4,1.52,1.3),p+Vector3.UP*.46,42)
	var kossi=preload('res://acteur.gd').new()
	root.add_child(kossi)
	kossi.setup(2,KOSSI)
	kossi.face(Vector3.RIGHT,1.)
	kossi.action=5.
	kossi.anim.play('Fixing_Kneeling',0.)
	kossi.anim.advance(0.)
	var rig=kossi.avatar.find_children('*','Skeleton3D',true,false)[0]
	print(kossi.anim.current_animation_length)
	for i in 13:
		var t=i*kossi.anim.current_animation_length/12.
		kossi.anim.seek(t,true)
		var points=[]
		for nom in ['hand.L','hand.R','shin.L','shin.R','head','foot.L','foot.R']:
			points.append(rig.to_global(rig.get_bone_global_pose(rig.find_bone('DEF-'+nom)).origin))
		print('pose ',t,' ',points)
	kossi.anim.seek(kossi.anim.current_animation_length*.5,true)
	kossi.anim.pause()
	await photo('kossi',Vector3(7.48,.81,3.6),Vector3(7.55,.6,1.18),41)
	quit()
