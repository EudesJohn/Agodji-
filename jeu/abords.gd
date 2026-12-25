extends RefCounted

const CLAIES=[Vector3(8.12,0,1.18),Vector3(-8.13,0,-1.14),Vector3(8.16,0,-10.4)]

var rng=RandomNumberGenerator.new()
var st=SurfaceTool.new()

func installer(monde):
	rng.seed=1849
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for pos in [Vector3(-8.5,0,3.5),Vector3(8.6,0,4.3),Vector3(8.4,0,-3.6),Vector3(-8.5,0,-8.4),Vector3(7.9,0,14),Vector3(-7.9,0,12.2),Vector3(-5.8,0,-12.3)]:
		bananier(pos,rng.randf_range(.88,1.34))
		bananier(pos+Vector3(.27,0,.24),.52)
		for j in 12:
			var angle=rng.randf()*TAU
			var base=pos+Vector3(cos(angle),0,sin(angle))*rng.randf_range(.26,.74)
			for i in 4: feuille(base,.22,angle+i*1.46,.48,.1)
	var plante=MeshInstance3D.new()
	var mat=ShaderMaterial.new()
	mat.shader=preload('res://feuilles.gdshader')
	st.set_material(mat)
	st.generate_normals()
	st.index()
	plante.mesh=st.commit()
	monde.add_child(plante)
	# Jarres à sécher sur des claies en bois le long des murs.
	for p in CLAIES:
		for i in 9:
			monde.block(p+Vector3(0,.068,(i-4)*.24),Vector3(.95,.085,.224),'bois',false)
		for i in 5:
			monde.jar(p.x+.18*(-1 if i%2 else 1),p.z+(i-2)*.422,rng.randf_range(.14,.26),.11)
		monde.prop('panier',p+Vector3(0,0,1.48),2.1,.3)

func bananier(pos,k):
	for i in 10:
		var a=TAU*i/10.
		var b=TAU*(i+1)/10.
		var p=pos+Vector3(cos(a),0,sin(a))*.132*k
		var q=pos+Vector3(cos(b),0,sin(b))*.132*k
		var sommet=pos+Vector3.UP*1.56*k
		st.set_color(Color('857348').darkened(rng.randf()*.35))
		quad(p,q,p.lerp(sommet,.6)+Vector3.UP*.62*k,q.lerp(sommet,.6)+Vector3.UP*.62*k)
	for i in 12:
		feuille(pos+Vector3.UP*(1.28+i*.024)*k,k,i*2.4+pos.x,.32+i*.11,1.6-i*.08)

func feuille(base,k,angle,pente,arc):
	var axe=Vector3(cos(angle),0,sin(angle))
	var cote=axe.cross(Vector3.UP)
	var couleur=Color('425729').lerp(Color('94a54b'),rng.randf())
	for s in [-1,1]:
		var centre=base
		var bord=base+cote*.008*s
		for i in range(1,13):
			var u=i/12.
			var nervure=base+k*(axe*1.48*u+Vector3.UP*(pente*1.66*u+arc*u*(1.-u*1.42)))
			var largeur=.225*pow(sin(PI*.995*u),.58)*smoothstep(0.,.35,u)
			var pointe=nervure+k*largeur*(cote*s-Vector3.UP*rng.randf_range(.18,.57))
			st.set_color(couleur.darkened(rng.randf_range(.02,.19)))
			var fente=u>.4 and rng.randf()<.25
			quad(centre,nervure,bord+axe*(.06*k if fente else 0.),pointe)
			centre=nervure
			bord=pointe

func quad(a,b,c,d):
	for v in [a,b,c,b,d,c]: st.add_vertex(v)
