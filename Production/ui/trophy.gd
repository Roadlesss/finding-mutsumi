extends Control
const PIN=preload("res://ui/rosette.gd")
const STYLE=preload("res://ui/objective.gd")
const FX=preload("res://vfx/motes.gd")
const LIFE:=4.36
var paper:Control
var icon:TextureRect
var panel:=Control.new()
var host
var banner
var title_face:SystemFont
var regular:Font
var small:Font
var motion:Tween
var elapsed:=0.
var travel:=0.
var mode:=1
var show_for:=0.
var token:=""
var headline:=""
var caption:=""
var width:=450.
var issued:=false
var stopped:=false
var timer:=0.
var active:=false
var leave:=0.
var size_hint:=17
var size_title:=27

func setup(source):
	host=source.game
	banner=source
	regular=source.font
	small=source.small
	title_face=SystemFont.new()
	title_face.font_names=source.font.font_names
	title_face.font_weight=800
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	paper=PIN.surface(self,PIN.RIBBON)
	icon=PIN.surface(self,PIN.MEDAL) as TextureRect
	add_child(panel)
	panel.mouse_filter=Control.MOUSE_FILTER_IGNORE
	panel.draw.connect(_ink)
	modulate.a=0.

func _look()->int:
	if host.chapter==2 and is_instance_valid(host.live) and host.live.school_lights and host.live.school_lights.blackout:return 9
	return clampi(host.chapter,1,8)

func launch(id:String,words:Array):
	mode=_look()
	active=true
	issued=false
	stopped=false
	headline=words[0]
	caption=words[1]
	token=id
	size_hint=17
	size_title=27
	width=clampf(144.+regular.get_string_size(caption,HORIZONTAL_ALIGNMENT_LEFT,-1,17).x,387.,525.)
	while size_hint>13 and regular.get_string_size(caption,HORIZONTAL_ALIGNMENT_LEFT,-1,size_hint).x>width-140.:size_hint-=1
	while size_title>17 and title_face.get_string_size(headline,HORIZONTAL_ALIGNMENT_LEFT,-1,size_title).x>width-140.:size_title-=1
	elapsed=0.
	timer=0.
	travel=0.
	show_for=LIFE
	leave=0.
	if motion:motion.kill()
	var quiet=mode==9 or host.controls.prefs.reduced
	motion=create_tween().set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	motion.pause()
	motion.tween_property(self,"travel",1.,.48).set_trans(Tween.TRANS_CUBIC if quiet else Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	motion.tween_interval(3.5)
	motion.tween_property(self,"leave",1.,.38).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)

func advance(dt:float,allowed:bool):
	if not active:return
	if not allowed:
		timer=maxf(0.,timer-dt*10.)
		modulate.a=minf(timer,modulate.a)
		return
	timer=minf(1.,timer+dt*8.)
	elapsed+=dt
	mode=_look()
	show_for=maxf(0.,LIFE-elapsed)
	if motion.is_valid():motion.custom_step(dt)
	var quiet=host.controls.prefs.reduced or mode==9
	var sc=clampf(minf(banner.size.x/1500.,banner.size.y/875.),.72,2.1)
	var beat=0.
	if mode==9 and not host.controls.prefs.reduced:beat=host.live.school_lights.pulse*host.live.school_lights.danger
	var amt=clampf(travel,0.,1.)
	scale=Vector2.ONE*sc*(1.-.092*leave)
	size=Vector2(width,107.)
	pivot_offset=Vector2(width,54.)
	paper.size=size
	panel.size=size
	var margin:float=maxf(28.,banner.size.x*.033)
	position=Vector2(banner.size.x-margin-width+((1.-travel)*width+leave*81.)*(.158 if quiet else .948)*sc,banner.size.y*.047+27.*(sc-1.)-beat*1.35)
	var shine=-1. if quiet else (elapsed-.401)*1.34
	PIN.plate(paper,mode,size,amt,shine)
	paper.material.set_shader_parameter("stress",beat)
	var icon_p=Vector2(63.,53.)
	var radius=49.*(1. if quiet else 1.+.08*sin(elapsed*PI*4.)*exp(-elapsed*1.82))
	icon.size=Vector2.ONE*radius*2.
	icon.position=icon_p-.5*icon.size
	PIN.place(icon,token,mode,false,.0 if quiet else elapsed,.91*(1.-smoothstep(.01,.20,absf(shine-.133))))
	panel.queue_redraw()
	modulate.a=timer*amt*(1.-leave)
	if not issued and modulate.a>0.:
		issued=true
		if is_instance_valid(host.foley) and host.foley.has_method("medal"):host.foley.medal()
	if elapsed>=LIFE:
		active=false
		modulate.a=0.

func _ink():
	if not active:return
	var palette=STYLE.THEME[mode]
	var fg=Color(palette[2])
	var accent=Color(palette[1])
	var dark=mode==9
	var quiet=host.controls.prefs.reduced or dark
	var x=119.
	var travel_text=clampf((elapsed-.04)*4.7,0.,1.)
	var mark=host.line("award.unlock")
	if icon.texture and not quiet:PIN.flourish(panel,mode,Vector2(63.,53.),40.,elapsed,travel_text)
	var left=x+(.0 if quiet else pow(1.-travel_text,3.)*31.)
	panel.draw_string(regular,Vector2(left,26.),mark,HORIZONTAL_ALIGNMENT_LEFT,-1,15,accent)
	var o=Vector2(left,26.)+Vector2(regular.get_string_size(mark,HORIZONTAL_ALIGNMENT_LEFT,-1,15).x+11.,-5.)
	panel.draw_line(o,Vector2(width-20.,o.y),Color(accent,.4),.8,true)
	if mode==5 or mode==3:
		for k in 3:
			var p=o+Vector2(k*7.,0.)
			panel.draw_colored_polygon(PackedVector2Array([p-Vector2(0,2.2),p-Vector2(2.2,0),p+Vector2(0,2.2),p+Vector2(2.2,0)]),accent)
	panel.draw_string(title_face,Vector2(left,59.),headline,HORIZONTAL_ALIGNMENT_LEFT,-1,size_title,fg)
	panel.draw_string(regular,Vector2(left,85.),caption,HORIZONTAL_ALIGNMENT_LEFT,-1,size_hint,Color(fg,.91))
	if mode==6:
		var y=9.+fposmod(elapsed*.84,1.)*88.
		panel.draw_line(Vector2(x,y),Vector2(width-29.,y),Color(accent,.34),1.3,true)
	if mode==7:
		for i in 22:
			var at=Vector2(width-17.-i*8.,103.)
			panel.draw_line(at,at-Vector2(0,7 if i%5==0 else 4),Color(accent,.75),1.)
