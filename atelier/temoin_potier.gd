extends SceneTree

const Potier=preload('res://potier.gd')
var erreurs=0

func _initialize(): call_deferred('run')

func verifier(ok:bool,message:String):
	if not ok:
		erreurs+=1
		push_error(message)

func acteur(role:int):
	var a=load('res://acteur.gd').new()
	root.add_child(a)
	a.setup(role,Vector3(.36 if role==2 else -.36,0,0))
	# Même pose de référence, sans le balancement spécifique à chaque rôle.
	for enfant in a.corps.get_node(a.corps.skeleton).get_children():
		if enfant is SkeletonModifier3D: enfant.active=false
	return a

func etat(mat):
	return [mat,mat.albedo_texture,mat.albedo_color,mat.metallic,mat.metallic_specular,mat.roughness,mat.uv1_scale,mat.uv1_offset]

func poser(a,clip:String,phase:float):
	a.anim.play(clip,0.)
	a.anim.seek(a.anim.current_animation_length*phase,true)
	a.anim.pause()

# Godot 4.3 : utiliser les matrices réellement envoyées au rendu, en espace
# local pour comparer les deux acteurs malgré leur différence de taille.
func deformer(corps:MeshInstance3D,surface:int)->PackedVector3Array:
	var rid=corps.get_skin_reference().get_skeleton()
	var poses=[]
	for i in corps.skin.get_bind_count():
		poses.append(RenderingServer.skeleton_bone_get_transform(rid,i))
	var arr=corps.mesh.surface_get_arrays(surface)
	var points:PackedVector3Array=arr[Mesh.ARRAY_VERTEX]
	var os:PackedInt32Array=arr[Mesh.ARRAY_BONES]
	var poids:PackedFloat32Array=arr[Mesh.ARRAY_WEIGHTS]
	for i in points.size():
		var p=Vector3.ZERO
		for j in range(i*4,i*4+4):
			if poids[j]>0.: p+=(poses[os[j]]*points[i])*poids[j]
		points[i]=p
	return points

func studio():
	var cam=Camera3D.new()
	root.add_child(cam)
	var env=Environment.new()
	env.background_mode=Environment.BG_COLOR
	env.background_color=Color('7f6959')
	env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color=Color('d2dfec')
	env.ambient_light_energy=.58
	cam.environment=env
	var soleil=DirectionalLight3D.new()
	root.add_child(soleil)
	soleil.rotation_degrees=Vector3(-30,136,0)
	soleil.light_color=Color('ffe4c2')
	soleil.light_energy=1.08
	return cam

func photo(nom:String):
	await RenderingServer.frame_post_draw
	var image=root.get_texture().get_image()
	verifier(image.save_jpg('../atelier/potier_'+nom+'.jpg',.98)==OK,'Capture '+nom)

func run():
	if DisplayServer.get_name()=='headless':
		push_error('Témoin du potier : ouvrir une fenêtre pour lire le squelette de rendu.')
		quit(1)
		return
	var cam=studio()
	var inconnu=acteur(3)
	var source=inconnu.corps.mesh
	var avant=[]
	for i in source.get_surface_count():
		avant.append([etat(source.surface_get_material(i)),etat(inconnu.corps.get_active_material(i))])
	var kossi=acteur(2)
	var haut=source.surface_find_by_name('Tunique')
	var taille=source.surface_find_by_name('Ceinture')
	if haut<0 or taille<0:
		push_error('Surfaces du costume absentes')
		quit(1)
		return
	if kossi.corps.get_active_material(haut).albedo_texture==source.surface_get_material(haut).albedo_texture:
		var debut=Time.get_ticks_usec()
		Potier.habiller(kossi)
		print('Préparation du coton : ',(Time.get_ticks_usec()-debut)*.001,' ms')
	verifier(kossi.corps.mesh==source and inconnu.corps.mesh==source,'Maillage remplacé')
	verifier(kossi.corps.get_skin_reference()!=inconnu.corps.get_skin_reference(),'Squelettes confondus')
	for i in source.get_surface_count():
		var mat=kossi.corps.get_active_material(i)
		verifier(avant[i]==[etat(source.surface_get_material(i)),etat(inconnu.corps.get_active_material(i))],'Altération du GLB ou de l’inconnu : '+str(i))
		if i in [haut,taille]:
			verifier(mat.albedo_texture!=source.surface_get_material(i).albedo_texture and mat.roughness>.95 and mat.metallic==0.,'Tissu non appliqué : '+str(i))
		else:
			verifier(mat.albedo_texture==source.surface_get_material(i).albedo_texture,'Texture hors costume : '+str(i))
	var repos={}
	for clip in ['Idle_Talking','Sprint']:
		for a in [kossi,inconnu]: poser(a,clip,.23)
		await process_frame
		await RenderingServer.frame_post_draw
		for i in [haut,taille]:
			var points=deformer(kossi.corps,i)
			verifier(points==deformer(inconnu.corps,i),'Déformation différente : '+clip+' '+str(i))
			if not repos.has(i):
				repos[i]=points
				continue
			var maximum=0.
			for j in points.size(): maximum=maxf(maximum,points[j].distance_to(repos[i][j]))
			verifier(maximum>.02,'Costume figé : '+str(i))
			print(source.surface_get_name(i),' : ',points.size(),' sommets, déplacement max ',snappedf(maximum,.001),' m')
	for a in [kossi,inconnu]: poser(a,'Idle',.23)
	kossi.rotation.y=.32
	inconnu.rotation.y=-.32
	cam.position=Vector3(0,1.43,-2.3)
	cam.look_at(Vector3(0,1.32,0))
	cam.fov=26.
	await photo('comparaison')
	inconnu.hide()
	kossi.position=Vector3.ZERO
	kossi.rotation.y=.62
	cam.position=Vector3(0,1.33,-1.85)
	cam.look_at(Vector3(0,1.19,0))
	cam.fov=22.
	await photo('detail')
	print('Témoin potier : ',erreurs,' erreur(s)')
	quit(erreurs)
