extends CanvasLayer

var panel=ColorRect.new()
var hud=Control.new()
var liste=VBoxContainer.new()
var controls=preload('res://commandes.gd').new()
var titre:Label
var texte:Label
var zone:Label
var objectif:Label
var aide:Label
var marque:Label
var combat:Label
var vie:ProgressBar
var souffle:ProgressBar
var format_hud=Vector2.ZERO
var bas_entete=0.
const MARGE_HUD=60.
const LARGEUR_ETAT=328.
const BORD_ACTIONS=424.
var alerte=ColorRect.new()
var centre_page:CenterContainer
var boite_page:PanelContainer
const OR=Color('ffda92')
const CREME=Color('fff2d5')

func style(c:Color,edge:=Color.TRANSPARENT):
	var s=StyleBoxFlat.new()
	s.bg_color=c
	s.set_corner_radius_all(5)
	s.border_color=edge
	s.set_border_width_all(1)
	s.content_margin_left=16
	s.content_margin_right=16
	s.content_margin_top=6
	s.content_margin_bottom=6
	return s

func label(parent,px,color=CREME):
	var l=Label.new()
	parent.add_child(l)
	l.add_theme_font_size_override('font_size',px)
	l.add_theme_color_override('font_color',color)
	l.add_theme_color_override('font_shadow_color',Color('160c08ee'))
	l.add_theme_constant_override('shadow_offset_y',2)
	l.mouse_filter=Control.MOUSE_FILTER_IGNORE
	return l

func bar(hauteur,c):
	var b=ProgressBar.new()
	hud.add_child(b)
	b.mouse_filter=Control.MOUSE_FILTER_IGNORE
	b.show_percentage=false
	var fond=StyleBoxFlat.new()
	fond.set_corner_radius_all(3)
	fond.bg_color=Color('170f0ed9')
	var plein=fond.duplicate()
	plein.bg_color=Color(c)
	b.add_theme_stylebox_override('background',fond)
	b.add_theme_stylebox_override('fill',plein)
	b.size=Vector2(308,hauteur)
	return b

func creer_hud():
	# Une seule ombre pour garder les textes lisibles devant le ciel.
	var voile=TextureRect.new()
	var degrade=GradientTexture2D.new()
	degrade.width=2
	degrade.height=144
	degrade.fill_to=Vector2.DOWN
	degrade.gradient=Gradient.new()
	degrade.gradient.colors=PackedColorArray([Color('100d0bd9'),Color('100d0b00')])
	voile.texture=degrade
	voile.mouse_filter=Control.MOUSE_FILTER_IGNORE
	hud.add_child(voile)
	voile.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	info_label()
	vie=bar(10,'e35f44')
	souffle=bar(6,'f5c86f')
	zone=label(hud,18,OR)
	zone.draw.connect(orner_lieu)
	objectif=label(hud,23)
	combat=label(hud,20)
	combat.add_theme_stylebox_override('normal',style(Color('561c11e6')))
	aide=label(hud,20,OR)
	aide.add_theme_stylebox_override('normal',style(Color('19130ed6')))
	marque=label(hud,18,OR)
	var fond=style(Color('20140edb'))
	fond.set_content_margin_all(5)
	fond.content_margin_left=10
	fond.content_margin_right=10
	marque.add_theme_stylebox_override('normal',fond)
	for l in [zone,objectif,combat,aide]: l.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER

func orner_lieu():
	for cote in [-1,1]:
		var p=zone.size*.5+Vector2(cote*(zone.size.x*.5+14),0)
		zone.draw_line(p,p+Vector2(cote*34,0),Color('ffda9299'),1.)
		zone.draw_colored_polygon([p+Vector2.UP*3,p+Vector2.RIGHT*3,p+Vector2.DOWN*3,p+Vector2.LEFT*3],OR)

func _ready():
	add_child(hud)
	hud.mouse_filter=Control.MOUSE_FILTER_IGNORE
	hud.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	hud.add_child(alerte)
	alerte.mouse_filter=Control.MOUSE_FILTER_IGNORE
	alerte.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	alerte.color=Color(1,0,0,0)
	creer_hud()
	add_child(controls)
	add_child(panel)
	panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	panel.color=Color('0d070542')
	centre_page=CenterContainer.new()
	panel.add_child(centre_page)
	boite_page=PanelContainer.new()
	centre_page.add_child(boite_page)
	boite_page.add_theme_stylebox_override('panel',style(Color('1d110ef2'),Color('ba8645')))
	boite_page.add_child(liste)
	liste.add_theme_constant_override('separation',9)
	var bande=label(liste,16,OR)
	bande.text='◆   A B O M E Y    /    D A H O M E Y                                 1 8 9 2'
	titre=label(liste,38)
	texte=label(liste,21,Color('efd6b4'))
	texte.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	texte.custom_minimum_size.x=555
	get_viewport().size_changed.connect(agencer_page)
	agencer_page()

func agencer_page():
	if not is_instance_valid(centre_page) or not is_instance_valid(boite_page): return
	var taille=get_viewport().get_visible_rect().size
	if taille.y>taille.x:
		centre_page.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
		centre_page.offset_left=16
		centre_page.offset_right=-16
		centre_page.offset_top=-minf(530.,taille.y*.47)
		centre_page.offset_bottom=-16
		boite_page.custom_minimum_size.x=maxf(288.,taille.x-32.)
		texte.custom_minimum_size.x=taille.x-80.
	else:
		centre_page.set_anchors_and_offsets_preset(Control.PRESET_LEFT_WIDE)
		centre_page.offset_left=52
		centre_page.offset_right=minf(652.,taille.x*.55)
		centre_page.offset_top=0
		centre_page.offset_bottom=0
		boite_page.custom_minimum_size.x=minf(600.,taille.x-90.)
		texte.custom_minimum_size.x=minf(555.,taille.x-132.)

func page(heading,body,options):
	controls.capture(false)
	hud.hide()
	panel.show()
	titre.text=heading
	texte.text=body
	for i in range(liste.get_child_count()-1,2,-1):
		var child=liste.get_child(i)
		child.hide()
		child.queue_free()
	var first=true
	for caption in options:
		var b=Button.new()
		b.text=caption
		b.custom_minimum_size.y=52
		b.add_theme_font_size_override('font_size',21)
		b.add_theme_color_override('font_color',CREME)
		b.add_theme_stylebox_override('normal',style(Color('923a21') if first else Color('38231c')))
		b.add_theme_stylebox_override('hover',style(Color('b4532b')))
		b.add_theme_stylebox_override('focus',style(Color('00000000'),OR))
		liste.add_child(b)
		b.pressed.connect(options[caption])
		if first: b.grab_focus()
		first=false
	panel.get_child(0).queue_sort()

func play():
	panel.hide()
	hud.show()
	controls.capture(true)

func info_label():
	if has_node('HUDInfo'): return
	var l=label(self,18,CREME)
	l.name='HUDInfo'
	l.position=Vector2(MARGE_HUD,26)
	l.visible=hud.visible
	hud.visibility_changed.connect(func(): l.visible=hud.visible)

func ajuster(l:Label,valeur:String,largeur:float):
	l.text=valeur
	l.autowrap_mode=TextServer.AUTOWRAP_OFF
	l.reset_size()
	if l.size.x>largeur:
		l.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
		l.size=Vector2(largeur,0)

func centrer(l:Label,valeur:String,largeur:float,y:float):
	ajuster(l,valeur,largeur)
	l.visible=valeur!=''
	l.position=Vector2(roundf((hud.size.x-l.size.x)*.5),y)
	return y+l.size.y if l.visible else y

func agencer_hud(task,hint,enemy,info,lieu):
	format_hud=hud.size
	ajuster($HUDInfo,info,LARGEUR_ETAT)
	vie.visible=info!=''
	souffle.visible=vie.visible
	vie.position=Vector2(MARGE_HUD,$HUDInfo.get_rect().end.y+8)
	souffle.position=vie.position+Vector2(0,vie.size.y+5)
	var largeur=hud.size.x-2.*(MARGE_HUD+LARGEUR_ETAT+16.)
	var y=centrer(zone,lieu,largeur-96.,22.)
	bas_entete=centrer(objectif,task,largeur,y+2. if zone.visible else 32.)
	bas_entete=centrer(combat,enemy,largeur,bas_entete+8.)
	var marge=BORD_ACTIONS if controls.tactile else MARGE_HUD
	centrer(aide,hint,hud.size.x-2.*marge,0.)
	aide.position.y=hud.size.y-aide.size.y-40.

func placer_marque(hero,target,cam):
	var s=hud.size
	var p=target+Vector3.UP*2.13
	var v=Vector2(s.x if cam.to_local(p).x>0 else 0,s.y*.46) if cam.is_position_behind(p) else cam.unproject_position(p)
	var symbole='◀' if v.x<MARGE_HUD else ('▶' if v.x>s.x-MARGE_HUD else '◆')
	marque.text='%s  %d m' % [symbole,roundi(hero.position.distance_to(target))]
	marque.reset_size()
	var x=clampf(v.x-marque.size.x*.5,MARGE_HUD,s.x-MARGE_HUD-marque.size.x)
	var haut=maxf(136.,bas_entete+12.)
	var bas=minf(s.y-140.,aide.position.y-12.)
	# Réserver aussi les rayons tactiles avant le premier tracé de commandes.gd.
	if controls.tactile:
		if controls.blesse and x<166.: haut=maxf(haut,260.) # Soin
		if x<380.: bas=minf(bas,s.y-310.) # Courir et joystick
		if x+marque.size.x>s.x-BORD_ACTIONS:
			bas=minf(bas,s.y-(380. if controls.combat else 292.)) # Cible ou Esquive
	marque.position=Vector2(x,clampf(v.y-marque.size.y*.5,haut,bas-marque.size.y)).round()

func status(hero,energy,task,hint,target,cam,enemy,info,lieu=''):
	vie.value=hero.hp
	souffle.value=energy
	if hint==lieu: hint=''
	if format_hud!=hud.size or task!=objectif.text or hint!=aide.text or enemy!=combat.text or info!=$HUDInfo.text or lieu!=zone.text:
		agencer_hud(task,hint,enemy,info,lieu)
	marque.visible=target!=null
	if marque.visible: placer_marque(hero,target,cam)
