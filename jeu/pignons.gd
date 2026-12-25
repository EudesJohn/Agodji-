extends RefCounted

const ANGLE=.32
var terre:SurfaceTool
var bois:SurfaceTool

func _surface(matiere):
	var st=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(-1)
	st.set_material(matiere)
	return st

# Éventail convexe ; les faces visibles de Godot sont en sens horaire.
func _face(st,points,sens):
	for i in range(2,points.size()):
		st.add_vertex(points[0])
		st.add_vertex(points[i-1 if sens>0 else i])
		st.add_vertex(points[i if sens>0 else i-1])

# Perches légèrement coniques. Seules les pannes ont des bouts visibles.
func _perche(a:Vector3,b:Vector3,rayon:float,bouts:=false):
	var axe=(b-a).normalized()
	var u=Vector3.BACK if bouts else Vector3.RIGHT
	var v=axe.cross(u)
	var debut=[]
	var fin=[]
	for i in 6:
		var angle=(i+.25)*TAU/6.
		var bord=rayon*(u*cos(angle)+v*sin(angle))
		debut.append(a+bord)
		fin.append(b+bord*.92)
	for i in 6:
		_face(bois,[debut[i-1],fin[i-1],fin[i],debut[i]],1)
	if bouts:
		_face(bois,debut,1)
		_face(bois,fin,-1)

func maison(monde,x,z,w,d,h):
	if terre==null:
		terre=_surface(monde.mats.terre)
		bois=_surface(monde.mats.bois)
	# house décale le toit vers l'auvent. Calculer la sous-face des deux
	# pans de roof à partir de leur centre et de leur épaisseur normale.
	var centre=Vector3(x,h,z+.5)
	var largeur=d+2.4
	var pente=tan(ANGLE)
	var sommet=.15+largeur*(.074+.25*pente)-.115/cos(ANGLE)
	var haut=sommet+.025 # joint noyé dans le chaume ; base dans le plafond
	var arriere=-d*.5-.5
	var avant=d*.5-.5
	for s in [-1,1]:
		var mur=centre+Vector3.RIGHT*s*w*.5
		# Terre au droit du mur. Au-delà, fermeture légère en bois. Les
		# deux peaux se raccordent au plafond et aux rampants existants.
		for cote in [-1,1]:
			var p=mur+Vector3.RIGHT*cote*.14
			var a=p+Vector3.BACK*arriere
			var b=p+Vector3.BACK*avant
			var c=b+Vector3.UP*(haut-avant*pente)
			var e=a+Vector3.UP*(haut+arriere*pente)
			_face(terre,[a,b,c,p+Vector3.UP*haut,e],cote)
			_face(bois,[p-Vector3.BACK*haut/pente,a,e],cote)
			_face(bois,[b,p+Vector3.BACK*haut/pente,c],cote)
		var pied=mur+Vector3.RIGHT*s*.17
		_perche(pied,pied+Vector3.UP*(sommet-.16),.076)
		for t in [-1,1]:
			_perche(pied+Vector3.UP*(sommet-.045),pied+Vector3(.0,.035,t*(sommet-.08)/pente),.062)
	for i in [-1,0,1]:
		var dz=i*largeur*.22
		var rayon=.096 if i==0 else .071
		var panne=centre+Vector3(0,sommet-absf(dz)*pente-.085-rayon,dz)
		var portee=Vector3.RIGHT*(w*.5+.43+.035*sin(x+z+i))
		_perche(panne-portee,panne+portee,rayon,true)

func installer(monde):
	if terre==null: return
	var mesh=ArrayMesh.new()
	for st in [terre,bois]:
		st.generate_normals()
		st.index()
		st.commit(mesh)
	var pignons=MeshInstance3D.new()
	pignons.name='Pignons'
	pignons.mesh=mesh
	monde.add_child(pignons)
	terre=null
	bois=null
