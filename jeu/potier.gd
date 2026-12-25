extends RefCounted

# Les deux albédo sont préparés une fois. Ni lecture de la texture importée,
# ni projection en espace monde : le tissu suit les UV et les plis du GLB.
static var _tunique:Texture2D
static var _ceinture:Texture2D

static func habiller(acteur):
	if acteur.role!=2: return
	var corps:MeshInstance3D=acteur.corps
	for i in corps.mesh.get_surface_count():
		var nom=corps.mesh.surface_get_material(i).resource_name
		# Le matériau « Bord » est également utilisé sur les oreilles.
		if nom not in ['Tunique','Ceinture']: continue
		var source=corps.get_active_material(i)
		if not source is StandardMaterial3D: continue
		var haut=nom=='Tunique'
		if haut and not _tunique: _tunique=_tisser(true)
		if not haut and not _ceinture: _ceinture=_tisser(false)
		var tissu=_tunique if haut else _ceinture
		if source.albedo_texture==tissu: continue
		var mat:StandardMaterial3D=source.duplicate()
		mat.albedo_texture=tissu
		mat.albedo_color=Color.WHITE
		mat.metallic=0.
		mat.metallic_specular=.12
		mat.roughness=.98
		if haut:
			# UV de la tunique : (-.567, -2.848) à (.629, -1.542).
			# Un seul lé, pour ne pas répéter le bas sur les épaules.
			mat.uv1_scale=Vector3(.75,.72,1.)
			mat.uv1_offset=Vector3(.48,2.08,0.)
		corps.set_surface_override_material(i,mat)

static func _tisser(haut:bool)->Texture2D:
	var rng=RandomNumberGenerator.new()
	rng.seed=1892
	var piece=Image.create(64,64,false,Image.FORMAT_RGB8)
	var fond=Color('cdbd9f') if haut else Color('354357')
	for x in 64:
		var chaine=rng.randf_range(.955,1.035)
		if haut:
			if x in [10,14]: chaine*=.79
			elif x in [11,12,13]: chaine*=.93
		for y in 64:
			var fil=fond
			if not haut:
				# Deux fils écrus au bas de la ceinture, comme sur les jarres.
				if y in [47,51]: fil=Color('ae9673')
				elif y in [48,52]: fil=Color('726756')
				elif y in [2,46,53,62]: fil=Color('283441')
			var trame=.955 if (x+y)%2==0 else 1.045
			piece.set_pixel(x,y,fil*(chaine*trame+rng.randf_range(-.06,.06)))
	var toile=Image.create(384,320 if haut else 64,false,Image.FORMAT_RGB8)
	for y in range(0,toile.get_height(),64):
		for x in range(0,toile.get_width(),64):
			toile.blit_rect(piece,Rect2i(0,0,64,64),Vector2i(x,y))
	var grain=FastNoiseLite.new()
	grain.frequency=.13
	grain.fractal_octaves=3
	if haut:
		# Barbotine essuyée près de la taille, quelques éclats plus hauts.
		_trace(toile,grain,Vector2(207,261),Vector2(30,14),-.92,Color('b0744c68'))
		_trace(toile,grain,Vector2(199,255),Vector2(26,4),-.83,Color('9f5838bd'))
		_trace(toile,grain,Vector2(207,261),Vector2(29,5),-.93,Color('a86037c2'))
		_trace(toile,grain,Vector2(217,262),Vector2(18,3),-1.03,Color('aa6c478c'))
		_trace(toile,grain,Vector2(110,273),Vector2(19,9),.48,Color('ad6a428f'))
		_trace(toile,grain,Vector2(106,267),Vector2(11,3),.4,Color('9b543797'))
		for p in [Vector2(193,225),Vector2(168,250),Vector2(134,258),Vector2(103,230),Vector2(149,198)]:
			_trace(toile,grain,p,Vector2(2.4,3.4),.2,Color('9f5939bd'))
			_trace(toile,grain,p+Vector2(-4,-6),Vector2(1.4,1.6),0.,Color('a06040aa'))
	else:
		# Sur le fond indigo, le dépôt sec est plus clair.
		_trace(toile,grain,Vector2(312,17),Vector2(14,6),-.83,Color('c4936b72'))
		_trace(toile,grain,Vector2(317,18),Vector2(10,2),-1.,Color('d5aa8371'))
		_trace(toile,grain,Vector2(266,24),Vector2(6,3),.5,Color('c6997554'))
	toile.generate_mipmaps()
	return ImageTexture.create_from_image(toile)

static func _trace(toile:Image,grain:FastNoiseLite,centre:Vector2,rayons:Vector2,angle:float,terre:Color):
	var axe=Vector2.from_angle(angle)
	var largeur=axe.orthogonal()
	var marge=1.35*(axe.abs()*rayons.x+largeur.abs()*rayons.y)
	var zone=Rect2i((centre-marge).floor(),(marge*2.).ceil()+Vector2.ONE)
	zone=zone.intersection(Rect2i(Vector2i.ZERO,toile.get_size()))
	for y in range(zone.position.y,zone.end.y):
		for x in range(zone.position.x,zone.end.x):
			var p=Vector2(x,y)-centre
			var u=p.dot(axe)/rayons.x
			var v=p.dot(largeur)/rayons.y+.25*u*u
			var d=u*u+v*v
			if d>1.7: continue
			var fibres=grain.get_noise_2d(x,y)
			var bord=1.-smoothstep(.45,1.12,d+fibres*.88)
			var depot=clampf(.78+fibres+grain.get_noise_2d(x*5,y*5)*.85,0.,1.)
			toile.set_pixel(x,y,toile.get_pixel(x,y).lerp(terre,bord*depot*terre.a))
