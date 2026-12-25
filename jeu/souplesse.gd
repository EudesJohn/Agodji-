extends SkeletonModifier3D

const HAUTEUR_YEUX=1.55
const CLIPS_REGARD=['Idle','Idle_Talking','Walk','Jog_Fwd']

var acteur
var os={}
var temps=0.
var allure=0.
var tension=0.
var parole=0.
var libre=1.
var protection=0.
var duree_ecoute=0.
var vers_acteur:Transform3D
var avant_tete:Vector3
var yeux:Vector3
var visee=Vector2.ZERO

func _ready():
	var rig=get_skeleton()
	for i in rig.get_bone_count(): os[rig.get_bone_name(i).trim_prefix('DEF-')]=i
	temps=acteur.role*1.71
	# L'avatar est retourné et mis à l'échelle ; l'axe du crâne n'est pas -Z.
	vers_acteur=acteur.global_transform.affine_inverse()*rig.global_transform
	var dans_tete=(vers_acteur*rig.get_bone_global_rest(os.head)).basis.orthonormalized().inverse()
	avant_tete=dans_tete*Vector3.FORWARD
	yeux=dans_tete*Vector3(0,.09,-.08)

func tourner(nom,angles):
	var rig=get_skeleton()
	var i=os[nom]
	rig.set_bone_pose_rotation(i,rig.get_bone_pose_rotation(i)*Quaternion.from_euler(angles*libre))

func regarder(disponible,dt,poids):
	var suivre=disponible and acteur.regard!=Vector3.ZERO
	if not suivre and visee==Vector2.ZERO: return
	var rig=get_skeleton()
	var tete=vers_acteur*rig.get_bone_global_pose(os.head)
	var avant=tete.basis*avant_tete
	var lacet=atan2(-avant.x,-avant.z)
	var souhait=Vector2.ZERO
	if suivre:
		# La cible désigne les pieds dans le monde. Partir des yeux animés,
		# y compris quand le clip incline déjà la tête vers le sol.
		var direction=acteur.to_local(acteur.regard+Vector3.UP*HAUTEUR_YEUX)-tete*yeux
		var distance=Vector2(direction.x,direction.z).length()
		if direction.z<0. and distance>.2:
			var horizontal=atan2(-direction.x,-direction.z)-lacet
			var hauteur=clampf(atan2(direction.y,distance),-.25,.25)
			var vertical=hauteur-atan2(avant.y,Vector2(avant.x,avant.z).length())
			souhait=Vector2(clampf(horizontal,-.45,.45),clampf(vertical,-.38,.4))
			# Laisser filer la cible lorsqu'elle passe à hauteur de l'épaule.
			souhait*=smoothstep(0.,.45,-direction.z/distance)
	if disponible:
		visee+=((souhait-visee)*poids).limit_length(3.2*dt)
	else:
		# Céder la place au geste pendant son fondu d'entrée.
		visee=visee.move_toward(Vector2.ZERO,8.*dt)
	if visee.length_squared()<.000001:
		visee=Vector2.ZERO
		return
	# Même correction dans le repère de l'acteur, partagée entre les deux os.
	var droite=Vector3.RIGHT.rotated(Vector3.UP,lacet)
	var rotation=Quaternion(Vector3.UP,visee.x)*Quaternion(droite,visee.y)
	var demi=Quaternion.IDENTITY.slerp(rotation,.5)
	for i in [os.head,os.neck]:
		var axe=(vers_acteur.basis*rig.get_bone_global_pose(i).basis).get_rotation_quaternion()
		var locale=axe.inverse()*demi*axe
		rig.set_bone_pose_rotation(i,(rig.get_bone_pose_rotation(i)*locale).normalized())

func _process_modification():
	if acteur.hp<=0 or not acteur.anim.active:
		visee=Vector2.ZERO
		return
	var dt=minf(get_process_delta_time(),.05)
	temps+=dt
	var poids=1.-exp(-10.*dt)
	var clip=acteur.anim.current_animation
	allure=lerpf(allure,clampf(Vector2(acteur.velocity.x,acteur.velocity.z).length()/4.,0.,1.),poids)
	var arme_visible=acteur.arme!=null and acteur.arme.visible
	tension=lerpf(tension,float(arme_visible),poids)
	parole=lerpf(parole,float(clip=='Idle_Talking'),poids)
	protection=lerpf(protection,float(acteur.en_garde),1.-exp(-16.*dt))
	var occupe=acteur.action>0 or acteur.stun>0 or clip=='Jump'
	libre=move_toward(libre,0. if occupe else 1.,dt*(15. if occupe else 6.))
	if libre==0.:
		visee=Vector2.ZERO
		return
	var souffle=sin(temps*2.15)
	duree_ecoute=duree_ecoute+dt if acteur.ecoute else 0.
	var signe_tete=0.
	if acteur.ecoute:
		var cycle=fmod(duree_ecoute,[5.6,4.8,6.2,5.6][acteur.role])
		cycle-=acteur.role*.17
		signe_tete=smoothstep(.38,.61,cycle)*(1.-smoothstep(.61,1.03,cycle))
	var repos=1.-allure
	var phase=TAU*acteur.anim.current_animation_position/maxf(.01,acteur.anim.current_animation_length)
	var balancement=sin(phase)*allure
	tourner('spine.002',Vector3(.021*souffle-.045*allure,.063*balancement,.022*sin(temps*1.45)*repos))
	tourner('neck',Vector3(-.012*souffle,.065*sin(temps*1.32)*repos,-.025*balancement))
	regarder(not occupe and not arme_visible and not acteur.en_garde and clip in CLIPS_REGARD,dt,poids)
	# L'acquiescement et la parole restent lisibles par-dessus le regard.
	if signe_tete>0. or parole>.001:
		tourner('neck',Vector3(.034*parole*sin(temps*6.)+.14*signe_tete,0,.045*signe_tete))
	for cote in ['.R','.L']:
		var signe=1. if cote=='.R' else -1.
		var pas=signe*allure*sin(phase-.48)
		var geste=parole*(.5+.5*sin(temps*3.+signe))
		var pli=.14+.045*sin(temps*2.-signe)+.32*geste+.17*pas+.62*protection
		if cote=='.R' and clip!='Sword_Idle': pli+=.42*tension
		tourner('shoulder'+cote,Vector3(.024*souffle,.018*signe*repos,.036*pas))
		tourner('upper_arm'+cote,Vector3(-.055*pas,.07*signe*geste,.055*signe*repos))
		tourner('forearm'+cote,Vector3(pli,.043*signe*sin(temps*2.1),0))
		tourner('hand'+cote,Vector3(.056*signe*allure*sin(phase-.93),0,.045*sin(temps*2.4-signe)))
