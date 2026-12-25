extends RefCounted

# Une seule surface pour les lés suspendus, les retombées et le linge plié.
const TEINTES=[Color('233a56'),Color('a64d32'),Color('e5c996'),Color('496675')]

static func installer(parent,origine):
	var st=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 4:
		var x=-1.14+i*.76
		var hauteur=[1.26,1.61,1.42,1.15][i]
		var dos=[]
		for j in 17:
			var t=j/16.
			dos.append(Vector2(1.57-hauteur*t,-.91+.07*t*t))
		le(st,x,dos,i,.67,1.)
		var devant=[Vector2(.008,-.42),Vector2(.008,.56),Vector2(.002,.58),Vector2(-.02,.597)]
		for j in range(1,13): devant.append(Vector2(-.02-j*(.03+.004*i),.597+.003*j))
		le(st,x,devant,(i+2)%4,.72,.48)
		for j in (2+i%3):
			var y=.016+j*.069
			var d=.31-.015*j
			var pli=[Vector2(y,-d),Vector2(y,d),Vector2(y+.012,d+.025),Vector2(y+.035,d+.032),Vector2(y+.06,d+.021),Vector2(y+.069,d),Vector2(y+.069,-d),Vector2(y,-d)]
			le(st,x+.026*sin(i+j),pli,(i+j)%4,.61-.026*j,0.)
	st.generate_normals()
	st.index()
	var tissu=MeshInstance3D.new()
	var mat=StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo=true
	mat.cull_mode=BaseMaterial3D.CULL_DISABLED
	mat.roughness=.98
	st.set_material(mat)
	tissu.mesh=st.commit()
	tissu.position=origine
	parent.add_child(tissu)

static func le(st,x,profil,teinte,largeur,ampleur):
	var colonnes=32 if ampleur>0 else 1
	var lignes=[]
	for j in profil.size():
		var ligne=[]
		var p=profil[j]
		for i in range(colonnes+1):
			var u=float(i)/colonnes
			var a=u*TAU*4+x+.35*p.x
			var pli=ampleur*(.032*sin(a)+.014*sin(1.7*a))
			if p.y>0: pli*=clampf(-p.x*8.,0.,1.)
			var bord=clampf(1.-absf(p.x-profil[-1].x)*3.,0.,1.)
			ligne.append(Vector3(x+(u-.5)*largeur,p.x+.017*bord*ampleur*cos(a),p.y+pli))
		lignes.append(ligne)
	for j in range(1,lignes.size()):
		for i in colonnes:
			var bande=ampleur>0 and (i in [1,30] or lignes.size()-j in [2,4])
			st.set_color(TEINTES[0 if teinte==2 else 2] if bande else TEINTES[teinte])
			for k in [0,1,3,0,3,2]: st.add_vertex(lignes[j-1+(k>>1)][i+k%2])
	# Fermer les extrémités des piles pliées.
	if ampleur==0:
		for i in 2:
			for j in range(2,lignes.size()-1):
				for k in [0,j-1+i,j-i]: st.add_vertex(lignes[k][i])
