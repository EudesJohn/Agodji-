extends Control

signal commande(nom:String)
var tactile=OS.has_feature('mobile') or DisplayServer.is_touchscreen_available()
var doigts={}
var axes=Vector2.ZERO
var regard=Vector2.ZERO
var active=false
var centres={}
var origine=Vector2.ZERO
var combat=false
var blesse=false
var interaction=false

func contexte(danger,soin,proximite):
	if combat==danger and blesse==soin and interaction==proximite: return
	combat=danger
	blesse=soin
	interaction=proximite
	queue_redraw()
const NOMS=['Frapper','Garde','Esquive','Parler','Courir','Saut','Vue','Pause','Cible','Soin']
const KEYS={KEY_E:'Parler',KEY_V:'Vue',KEY_ESCAPE:'Pause',KEY_SPACE:'Esquive',KEY_F:'Cible',KEY_H:'Soin',KEY_J:'Saut',KEY_F5:'Sauver',KEY_TAB:'Journal',KEY_R:'Frapper'}
const PAD={JOY_BUTTON_A:'Parler',JOY_BUTTON_B:'Esquive',JOY_BUTTON_X:'Frapper',JOY_BUTTON_Y:'Vue',JOY_BUTTON_START:'Pause',JOY_BUTTON_RIGHT_STICK:'Cible',JOY_BUTTON_DPAD_UP:'Soin',JOY_BUTTON_RIGHT_SHOULDER:'Saut'}

func _ready():
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter=MOUSE_FILTER_IGNORE

func capture(enabled):
	active=enabled
	visible=active
	doigts.clear()
	axes=Vector2.ZERO
	regard=Vector2.ZERO
	Input.mouse_mode=Input.MOUSE_MODE_CAPTURED if enabled and not tactile else Input.MOUSE_MODE_VISIBLE
	queue_redraw()

func _draw():
	if not tactile: return
	origine=Vector2(176,size.y-151)
	var c=Vector2(size.x-155,size.y-134)
	var pts=[c,c+Vector2(-130,38),c+Vector2(-85,-92),c+Vector2(38,-142),origine+Vector2(138,-93),c+Vector2(-205,-61),Vector2(size.x-188,72),Vector2(size.x-79,72),c+Vector2(-190,-180),Vector2(102,197)]
	centres.clear()
	draw_circle(origine,86,Color('14141655'))
	draw_arc(origine,86,0,TAU,64,Color('fff0c89c'),1.5,true)
	draw_circle(origine+axes*72,34,Color('fff3cfab'))
	for i in pts.size():
		if not combat and NOMS[i] in ['Cible','Garde','Frapper']: continue
		if NOMS[i]=='Soin' and not blesse: continue
		if NOMS[i]=='Parler' and (combat or not interaction): continue
		var p=pts[i]
		if not combat and NOMS[i]=='Parler': p=c
		var accent=NOMS[i] in ['Frapper','Parler']
		var r=52 if accent else 40
		centres[NOMS[i]]=p
		draw_circle(p,r,Color('914720db') if doigts.values().has(NOMS[i]) or accent else Color('16161599'))
		draw_arc(p,r,0,TAU,48,Color('f5cc87') if accent else Color('ffeed2a0'),1.5,true)
		draw_string_outline(ThemeDB.fallback_font,p+Vector2(-60,6),NOMS[i],HORIZONTAL_ALIGNMENT_CENTER,120,18,3,Color('19120d'))
		draw_string(ThemeDB.fallback_font,p+Vector2(-60,6),NOMS[i],HORIZONTAL_ALIGNMENT_CENTER,120,18)

func direction_stick(p:Vector2)->Vector2:
	var delta=p-origine
	return delta.normalized()*clampf((delta.length()-10.)/62.,0.,1.)

func _input(e):
	if not active: return
	if e is InputEventKey and e.pressed and not e.echo and KEYS.has(e.keycode): commande.emit(KEYS[e.keycode])
	if e is InputEventJoypadButton and e.pressed and PAD.has(e.button_index): commande.emit(PAD[e.button_index])
	if not tactile and e is InputEventMouseMotion: regard+=e.relative*.0033
	if not tactile and e is InputEventMouseButton and e.pressed and e.button_index==1: commande.emit('Frapper')
	if e is InputEventScreenTouch:
		if e.pressed and not e.canceled:
			var key='camera'
			for k in centres:
				if e.position.distance_to(centres[k])<(61 if k=='Frapper' else 51): key=k
			if key=='camera' and e.position.distance_to(origine)<127:
				key='stick'
			if doigts.values().has(key): return
			if key=='stick': axes=direction_stick(e.position)
			doigts[e.index]=key
			if centres.has(key): commande.emit(key)
		else:
			if doigts.get(e.index)=='stick': axes=Vector2.ZERO
			doigts.erase(e.index)
		queue_redraw()
	if e is InputEventScreenDrag:
		match doigts.get(e.index):
			'stick':
				axes=direction_stick(e.position)
				queue_redraw()
			'camera': regard+=e.relative*.005

func key(k): return int(Input.is_key_pressed(k))

func move_axis():
	var pad=Vector2(Input.get_joy_axis(0,JOY_AXIS_LEFT_X),Input.get_joy_axis(0,JOY_AXIS_LEFT_Y))
	if pad.length()<.2: pad=Vector2.ZERO
	return (axes+pad+Vector2(key(KEY_D)+key(KEY_RIGHT)-key(KEY_Q)-key(KEY_A)-key(KEY_LEFT),key(KEY_S)+key(KEY_DOWN)-key(KEY_Z)-key(KEY_W)-key(KEY_UP))).limit_length()

func held(k):
	if doigts.values().has(k): return true
	if k=='Courir': return key(KEY_SHIFT) or Input.is_joy_button_pressed(0,JOY_BUTTON_LEFT_STICK)
	return Input.is_mouse_button_pressed(2) or key(KEY_G) or Input.is_joy_button_pressed(0,JOY_BUTTON_LEFT_SHOULDER)

func look_axis(dt):
	var joy=Vector2(Input.get_joy_axis(0,JOY_AXIS_RIGHT_X),Input.get_joy_axis(0,JOY_AXIS_RIGHT_Y))
	var v=regard
	regard=Vector2.ZERO
	if joy.length()>.2: v+=joy*dt*2.6
	return v
