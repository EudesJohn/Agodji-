extends RefCounted

# Variante locale de la pose de repos. Les deux maillages sont dépourvus
# de pondération sur les phalanges. Conserver les UV et les poids du poignet.
static func fermer(source:Mesh,senami:bool)->ArrayMesh:
	var resultat=ArrayMesh.new()
	var debut=.803 if senami else .89
	var rayon=.029 if senami else .038
	for surface in source.get_surface_count():
		var arrays=source.surface_get_arrays(surface)
		var points=arrays[Mesh.ARRAY_VERTEX]
		var normales=arrays[Mesh.ARRAY_NORMAL]
		for i in points.size():
			var p=points[i]
			if not senami and -p.x>.84 and p.z>-.005:
				var rapprochement=smoothstep(.84,.92,-p.x)*smoothstep(-.005,.055,p.z)
				p+=Vector3(.012,-.025,-.048)*rapprochement
				points[i]=p
			if -p.x<=debut: continue
			var pouce=smoothstep(-.061,-.037,p.z) if senami else smoothstep(.006,.032,p.z)
			pouce*=1.-smoothstep(.015,.05,-p.x-debut)
			var arc=(-p.x-debut)/rayon
			var angle=minf(arc,3.65)
			var centre=1.447 if senami else 1.432
			var r=rayon+clampf(p.y-centre,-.015,.018)
			var courbe=Vector3(-debut-r*sin(angle),centre-rayon+r*cos(angle),p.z)
			var opposition=Vector3(p.x+.014,p.y-.019,p.z-.026)
			points[i]=p.lerp(courbe.lerp(opposition,pouce),smoothstep(0.,.42,arc))
			normales[i]=normales[i].rotated(Vector3.BACK,angle*(1.-pouce))
		arrays[Mesh.ARRAY_VERTEX]=points
		arrays[Mesh.ARRAY_NORMAL]=normales
		resultat.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
		resultat.surface_set_material(surface,source.surface_get_material(surface))
	return resultat
