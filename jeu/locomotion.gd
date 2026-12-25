extends RefCounted

# Milieu de l'appui G/D dans chaque demi-cycle des GLB importés.
const APPUIS={'Walk':Vector2(.25,.25),'Jog_Fwd':Vector2(.11,.12),'Sprint':Vector2(.125,.17)}

# Vitesse horizontale réellement parcourue, après move_and_slide(), au sol (> 0,10 m/s).
static func animer(acteur,vitesse:float):
	var anim:AnimationPlayer=acteur.anim
	var avant=anim.current_animation
	var clip='Walk'
	# Hystérésis autour des seuils du joystick.
	if vitesse>(4.25 if avant=='Sprint' else 4.5): clip='Sprint'
	elif vitesse>(2.0 if avant=='Jog_Fwd' or avant=='Sprint' else 2.2): clip='Jog_Fwd'

	var phase=anim.current_animation_position/anim.current_animation_length if avant in APPUIS else 0.
	var pas=fmod(phase,.5)
	var cote=int(phase>=.5)
	var centre:float=APPUIS[clip][cote]
	if avant!=clip and avant in APPUIS and pas>.05 and pas<.39:
		# Recaler le même pied, sans retraverser les repères sonores (.39 et .89).
		var origine:float=APPUIS[avant][cote]
		var bord=.05 if pas<origine else .39
		pas=remap(pas,bord,origine,bord,centre)
		phase=cote*.5+pas

	# Recul de DEF-toe en m/s à échelle 1. Le retour en l'air est plus rapide
	# pour éviter d'étirer la suspension du jog à la cadence de son appui.
	var v:float=vitesse/acteur.avatar.scale.x
	var cadence=v/(1.05 if cote==0 else 1.13)
	if clip!='Walk':
		var sprint=clip=='Sprint'
		var appui=v/(8.1 if sprint else 5.9)
		var retour=clampf(v/(3.8 if sprint else 1.9),1.4,2.)
		var ecart=minf(absf(pas-centre),.5-pas+APPUIS[clip][1-cote])
		cadence=lerpf(appui,retour,smoothstep(.08,.15,ecart))
	if avant!=clip:
		anim.play(clip,.12*cadence)
		if avant in APPUIS: anim.seek(phase*anim.current_animation_length)
	if is_equal_approx(anim.speed_scale,cadence): return
	# Réinitialisation synchrone avant la première image du clip suivant,
	# y compris pour un coup forcé ou un dialogue lancé hors de step().
	var rendre=_rendre_vitesse.bind(anim)
	if not anim.current_animation_changed.is_connected(rendre):
		anim.current_animation_changed.connect(rendre,CONNECT_ONE_SHOT)
	anim.speed_scale=cadence

static func _rendre_vitesse(_nom,anim:AnimationPlayer):
	anim.speed_scale=1.
