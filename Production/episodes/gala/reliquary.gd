extends RefCounted
## Hand-inked iron and charred wood. Motion and amount are independent of
## the painted plates so a rebind or DPI change never stretches the engraving.
const INK=Color("090707")
const BONE=Color("e5d9c0")
const DRY=Color("9a1c19")
const LOW=Color("b52622")
const ROOT="res://art/ui/gala_dd/dd2_"
const PRINTS=["crown_spine","hp_rail","pistol","bullet_full","bullet_empty","diamond_sigil"]
var prints:Array[Texture2D]=[]

var shown:=0.
var help:=[1.,1.,1.]
var p
var face:=SystemFont.new()
var u:=1.
var previous:=100.
var number:=8
var echo:=0.
var swell:=0.
var quiet:=false
var gleam:=0.
var last:=0.
var clock:=0.

func _init():
	face.font_names=PackedStringArray(["Cambria","Georgia","Constantia","Times New Roman"])
	face.font_weight=700
	for id in PRINTS:
		var img=Image.new()
		var src=ROOT+id+".png"
		if img.load_png_from_buffer(FileAccess.get_file_as_bytes(src))!=OK:
			push_error("Missing drawing "+src)
			return
		img.fix_alpha_edges()
		img.generate_mipmaps(false)
		prints.append(ImageTexture.create_from_image(img))

func tick(b,dt:float,calm:bool):
	quiet=calm
	clock=b.time
	if not b.active or clock<last:
		previous=b.health
		number=b.rounds
		echo=.0
		gleam=.0
		swell=.0
		help=[1.,1.,1.]
	var opacity=1.-smoothstep(3.48,4.52,clock)
	shown=0.
	var trained=[b.reloads>0,b.used_aim,b.shot_count>0]
	for i in 3:
		var goal=0. if trained[i] or b.shot_count>0 else opacity*(1.-smoothstep(.06,.8,b.aim))
		help[i]=move_toward(help[i],goal,dt*4.9)
		shown=maxf(shown,help[i])
	if number!=b.rounds:
		if number>b.rounds:swell=1.
		else:gleam=1.
		number=b.rounds
	if b.pain>.78:echo=.57
	echo=move_toward(echo,.0,dt)
	if echo<=.0 or previous<b.health:previous=move_toward(previous,b.health,dt*81.)
	swell=move_toward(swell,.0,dt*3.47)
	gleam=move_toward(gleam,.0,dt*4.6)
	last=clock

func _print(i:int,at:Vector2,w:float,ink:=Color.WHITE):
	var tex=prints[i]
	var size=tex.get_size()*(w*u/tex.get_width())
	p.draw_texture_rect(tex,Rect2(at*u-size*.5,size),false,ink)

func _type(font:Font,at:Vector2,line:String,px:int,paper:Color):
	var baseline=at*u
	baseline.x-=.5*font.get_string_size(line,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x
	baseline.y+=.5*(font.get_ascent(px)-font.get_descent(px))
	baseline=baseline.round()
	p.draw_string_outline(font,baseline+Vector2(0,1),line,HORIZONTAL_ALIGNMENT_LEFT,-1,px,maxi(2,roundi((4. if font==face else 2.)*u)),Color(INK,paper.a))
	p.draw_string(font,baseline,line,HORIZONTAL_ALIGNMENT_LEFT,-1,px,paper)

func _health(life:float,hue:Color):
	if life<=.0:return
	var to=-145.+290.*clampf(life*.01,.0,1.)
	p.draw_line(Vector2(-145.,30.)*u,Vector2(to,30.)*u,hue,12.85*u)

func _frame(b,origin:Vector2):
	# The six woodcut silhouettes share only an optical baseline, never a box.
	_print(0,Vector2(0.,-19.),430.)
	_print(1,Vector2(0.,30.),408.)
	if previous>b.health:_health(previous,BONE)
	_health(b.health,DRY.lerp(LOW,b.pain*.619))
	for k in range(1,5):
		var x=-145.+58.*k
		p.draw_line(Vector2(x,23.)*u,Vector2(x,37.)*u,INK,1.63*u,true)
	var jump=.0 if quiet else gleam*gleam
	p.draw_set_transform(origin+Vector2(-140.,-64.-2.*jump)*u,deg_to_rad(-7.))
	_print(2,Vector2.ZERO,98.)
	p.draw_set_transform(origin)
	var px=maxi(15,roundi((52.+2.76*swell)*u))
	_type(face,Vector2(-27.,-102.-2.23*jump),"%02d"%number,px,LOW if number<=2 else BONE)
	for j in b.CAP:
		var lit=1. if j<number else .0
		var age=.0
		if b.loading>.0 and j>=number:
			lit=smoothstep(.0,1.,((b.loading-.227)/.646)*(b.CAP-number)-(j-number))
			age=sin(lit*PI)
		var pos=Vector2(29.+j*20.,-62.)
		if lit<1.:_print(4,pos,16.84,Color(Color.WHITE,.72))
		if lit<=.0:continue
		if not quiet:pos.y-=age*4.+(jump*3.1 if j==number-1 else .0)
		_print(3,pos,14.7,Color(Color.WHITE,lit))

func _keys(g):
	if shown<=.0:return
	var px=maxi(10,roundi(18.6*u))
	var keys=["retry","lens","action"]
	var actions=["key.5.reload","key.5.aim","key.5.shot"]
	for i in 3:
		var amount=help[i]
		if amount<=.0:continue
		var code=g.host.controls.keys[keys[i]]
		var key:String=g.key(keys[i])
		if code in [-MOUSE_BUTTON_RIGHT,-MOUSE_BUTTON_LEFT]:key=key.left(1)
		var label=g.host.line(actions[i])
		var pos=Vector2(65.+i*124.,.0)
		var kw=p.typeface.get_string_size(key,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x/u
		var cap_px=maxi(7,roundi(px*minf(1.,24./maxf(kw,1.))))
		_print(5,pos,46.,Color(Color.WHITE,amount))
		_type(p.typeface,pos,key,cap_px,Color(BONE,amount))
		_type(p.typeface,pos+Vector2(51.,0.),label,px,Color(Color("afa48e"),amount))

func draw(hud,g,b):
	if prints.size()!=PRINTS.size():return
	p=hud
	u=minf(p.size.x/1920.,p.size.y/1080.)
	var at=p.size-Vector2(249.,76.)*u
	if not quiet:at+=Vector2(gleam*-2.1,(swell-gleam)*1.47+b.pain*2.9)*u
	p.draw_set_transform(at.round())
	_frame(b,at.round())
	p.draw_set_transform(Vector2(.0,p.size.y-61.*u).round())
	_keys(g)
	p.draw_set_transform(Vector2.ZERO)
	p=null
