extends Control

const TYPE=preload("res://ui/cinema_type.gd")
const PAPER=preload("res://ui/leader.gdshader")
var label:=""
var shot:=0
var still:=false
var tick:=.0
var goal:=.0
var needle:=.0
var fade:=false
var frames:=0
var accent:=Color.WHITE
var last:=0
var started:=0
var peaks:PackedInt32Array=[]
var plate:=ColorRect.new()
var pigment:=ShaderMaterial.new()

func install(deck:Node):
	var screen:=CanvasLayer.new()
	screen.layer=112
	deck.add_child(screen)
	screen.add_child(self)
	process_mode=Node.PROCESS_MODE_ALWAYS
	mouse_filter=MOUSE_FILTER_STOP
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(plate)
	plate.show_behind_parent=true
	plate.mouse_filter=MOUSE_FILTER_IGNORE
	plate.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	pigment.shader=PAPER
	plate.material=pigment
	hide()

func start(n:int,title:String,still_frame:bool):
	shot=n
	label=title
	still=still_frame
	tick=.0
	goal=.0
	needle=.0
	fade=false
	frames=0
	last=Time.get_ticks_msec()
	started=last
	peaks.clear()
	accent=Color(TYPE.A[n]).lerp(Color("ffcc98"),.22)
	pigment.set_shader_parameter("dye",accent)
	pigment.set_shader_parameter("still",still)
	pigment.set_shader_parameter("surface",size)
	pigment.set_shader_parameter("clock",.0)
	modulate.a=1.
	show()
	queue_redraw()

func finish():
	goal=1.
	while needle<.994 and is_inside_tree():await get_tree().process_frame
	fade=true
	while modulate.a>0. and is_inside_tree():await get_tree().process_frame
	hide()
	peaks.sort()
	if not peaks.is_empty() and "--quiet" in OS.get_cmdline_user_args():
		print("LOADED ",shot," frames=",frames," elapsed_ms=",last-started," p95_ms=",peaks[floori((peaks.size()-1)*.95)]," max_ms=",peaks[-1])

func _process(dt:float):
	if not visible:return
	frames+=1
	var now:=Time.get_ticks_msec()
	peaks.append(now-last)
	if now-last>=90 and "--quiet" in OS.get_cmdline_user_args():
		print("REEL_GAP ",now-last," @",snappedf(goal,.001))
	last=now
	tick+=minf(.066,dt)
	pigment.set_shader_parameter("clock",tick)
	needle=move_toward(needle,goal,dt*(1.95 if goal==1. else .54))
	if fade:modulate.a=maxf(.0,modulate.a-dt*(7. if still else 3.15))
	queue_redraw()

func _type(font:Font,center:Vector2,line:String,px:int,dye:Color):
	var start:=center+Vector2(-font.get_string_size(line,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x,font.get_ascent(px)-font.get_descent(px))*.5
	draw_string(font,start.round(),line,HORIZONTAL_ALIGNMENT_LEFT,-1,px,dye)

func _draw():
	var u:=minf(size.x/1600.,size.y/900.)
	var loc:=size*.5
	var gold:=Color("ffe2b5")
	var t:=tick if not still else 1.
	var ink:=Color(accent,.34)
	var w:=size.x/u
	draw_set_transform(loc,.0,Vector2.ONE*u)
	# A strip advances and settles once per frame of film.
	var beat:=t*2.12
	var travel:=(floorf(beat)+smoothstep(.0,.31,fmod(beat,1.)))*40.
	for side:float in [-1.,1.]:
		var y:=size.y*.5/u-34.
		draw_line(Vector2(-w*.5,side*(y-24.)),Vector2(w*.5,side*(y-24.)),Color(accent,.215),1.)
		for i in range(-ceili(w/80.)-1,ceili(w/80.)+1):
			var x:=40.*i+fmod(travel,40.)-10.
			draw_rect(Rect2(x,side*y-6.,18.,12.),Color(accent,.059+.055*sin(x*.004+t*.482)))
	var dial:=Vector2(-225.,-5.)
	var spin:=t*TAU/3.6
	for r:float in [130.,141.]:draw_arc(dial,r,.0,TAU,160,ink,1.,true)
	for i in 60:
		var ray:=Vector2.UP.rotated(i*TAU/60.)
		draw_line(dial+ray*(115. if i%5==0 else 122.),dial+ray*126.,Color(accent,.46 if i%5==0 else .27),1.4,true)
	draw_arc(dial,141.,spin-.19,spin+.08,24,accent,3.,true)
	draw_arc(dial,141.,spin+PI-.06,spin+PI+.06,16,gold,3.,true)
	draw_line(dial+Vector2(-169.,.0),dial+Vector2(169.,.0),Color(accent,.188),1.)
	draw_line(dial+Vector2(.0,-166.),dial+Vector2(.0,166.),Color(accent,.188),1.)
	_type(TYPE.face(1,"number"),dial+Vector2(3.,-6.),"%02d"%shot,115,Color("ffebcb"))
	var appear:=smoothstep(.0,.32,t)
	var spot:=Vector2(152.+19.*(1.-appear),-7.)
	var fs:=TYPE.face(shot,"name")
	var title_px:=mini(76,int(4980./maxf(.01,fs.get_string_size(label,HORIZONTAL_ALIGNMENT_LEFT,-1,12).x)))
	_type(fs,spot,label,title_px,Color(Color("fff0d9"),appear))
	var unit:=TYPE.face(1,"number")
	_type(unit,spot-Vector2(0.,76.),"3 5  M M     /     %02d"%shot,17,Color(accent,.83))
	var origin:=spot+Vector2(-188.,88.)
	draw_line(origin,origin+Vector2.RIGHT*376.,Color(accent,.21),1.)
	var p:=origin+Vector2.RIGHT*needle*376.
	draw_line(origin,p,Color(accent,.94),2.)
	draw_circle(p,3.,gold,true,-1.,true)
	draw_set_transform(Vector2.ZERO)
