extends RefCounted

# Pressed flowers on rice paper until the lights go, narrow photometer marks in the dark.
var active:=""
var showing:=""
var reminder:=""
var label:=""
var icon:=""
var shown:=.0
var age:=.0
var timer:=.0
var old:=0.
var last:=""
var teach=preload("res://ui/action_memory.gd").new()
var hue:=Color("f5b4bb")
var pine:=Color("173335")
var grain:=PackedVector2Array()
var plate:ColorRect
var particles:CPUParticles2D
var stream:ShaderMaterial
var ease:Tween
var spring:=0.
var crossed:=.0
var last_dark:=false
var clock:=.0
var reduce:=false

func install(g):
	reduce=g.controls.prefs.reduced
	plate=ColorRect.new()
	plate.mouse_filter=Control.MOUSE_FILTER_IGNORE
	plate.color=Color.WHITE
	g.overlay.shade.add_child(plate)
	stream=ShaderMaterial.new()
	stream.shader=preload("res://prologue/bookmark_glow.gdshader")
	plate.material=stream
	particles=CPUParticles2D.new()
	particles.emitting=false
	particles.one_shot=true
	particles.amount=11
	particles.explosiveness=.936
	particles.gravity=Vector2(21.,76.)
	particles.direction=Vector2(.88,-.31)
	particles.spread=71.
	particles.lifetime=.64
	particles.initial_velocity_min=21.
	particles.initial_velocity_max=98.
	particles.angle_min=-1.
	particles.angle_max=153.
	particles.angular_velocity_min=-216.
	particles.angular_velocity_max=236.
	particles.scale_amount_min=1.147
	particles.scale_amount_max=3.916
	var dots=Image.create(13,13,false,Image.FORMAT_RGBA8)
	for j in 13:
		for i in 13:
			var v=Vector2(i-6,j-6)/6.
			var radial=clampf(1.-v.length(),0.,1.)
			dots.set_pixel(i,j,Color(1.,1.,1.,radial*radial))
	particles.texture=ImageTexture.create_from_image(dots)
	var fall=Gradient.new()
	fall.colors=PackedColorArray([Color(1.,1.,1.,.72),Color(1.,1.,1.,0.)])
	particles.color_ramp=fall
	g.overlay.shade.add_child(particles)

func _wipe(direction:float):
	stream.set_shader_parameter("stripe",direction)

func _open(g):
	if not plate:return
	if ease and ease.is_valid():ease.kill()
	ease=plate.create_tween().set_parallel(true)
	var dark0=g.school_lights.blackout
	spring=1. if reduce else .0
	crossed=.0
	clock=.0
	last_dark=dark0
	_wipe(.0)
	stream.set_shader_parameter("after_dark",1. if dark0 else .0)
	stream.set_shader_parameter("crossed",.0)
	if reduce:return
	ease.tween_property(self,"spring",1.,.231 if dark0 else .424).set_trans(Tween.TRANS_CUBIC if dark0 else Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	ease.tween_method(_wipe,.0,1.,.631 if dark0 else .796).set_trans(Tween.TRANS_SINE)

func _shut(g):
	if showing=="" or showing!=teach.subject:return
	var action=g.low and showing in ["2.cover","2.sky_duck","2.slide"]
	var success=action or (showing=="2.sky_bridge" and g.lens) or (showing in ["2.sky_jump","2.vault"] and g.player.velocity.y>.5)
	success=success or (showing=="2.greet" and g.school_lights.countdown>=0.) or (showing=="2.lead" and g.school.pursuit.following)
	success=success or (showing=="2.toy" and g.school.penguin.held) or (showing=="2.throw" and not g.school.penguin.held)
	success=success or (showing=="2.broadcast" and g.school.asked) or (showing=="2.close" and g.school.trapped) or (showing=="2.stun" and g.school.pursuit.freeze>0.)
	success=success or (showing=="2.reel" and g.school.props.keepsakes.cooldown>.0) or (showing=="2.project" and g.school.props.held) or (showing=="2.give" and g.school.props.returned)
	success=success or (showing=="2.enter" and g.school_lights.locker_active) or (showing=="2.exit_box" and not g.school_lights.locker_active)
	if not success:return
	teach.confirm()
	if not plate or reduce or shown<.47 or last_dark!=g.school_lights.blackout:return
	if ease and ease.is_valid():ease.kill()
	ease=plate.create_tween().set_parallel(true)
	ease.tween_property(self,"crossed",1.,.191).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	ease.tween_property(self,"spring",.932,.169).set_trans(Tween.TRANS_SINE)
	particles.color=Color("a1f7c4" if last_dark else "f49b95")
	particles.amount=5 if last_dark else 12
	particles.position=plate.position+Vector2(plate.size.x*.854,plate.size.y*.44)
	particles.restart()
	particles.emitting=true

func _init():
	var rng=RandomNumberGenerator.new()
	rng.seed=1704
	for i in 48:grain.append(Vector2(rng.randf(),rng.randf()))

func after_loss(at:Vector3,passage):
	reminder="2.stun"
	if not passage.rung:return
	var row=passage.hurdles
	if at.z<row.JUMP+1.84:reminder="2.vault"
	elif at.z<row.DUCK+1.76:reminder="2.slide"
	elif at.z>101.37:reminder="2.close"

var lesson:=""
var focus_token:=""
var quiet:=.0
const FIRST={
	"2.breathe":"key.2.breathe","2.under":"key.2.under","2.pull_shut":"key.2.pull_shut",
	"2.sky_jump":"2.sky_jump","2.sky_bridge":"2.sky_bridge","2.sky_duck":"2.sky_duck",
	"2.cover":"2.cover","2.enter":"key.2.enter","2.exit_box":"key.2.exit_box",
	"2.lead":"key.2.lead","2.toy":"2.toy","2.throw":"2.throw","2.stun":"key.2.stun",
	"2.project":"key.2.project","2.give":"key.2.give","2.broadcast":"2.broadcast",
	"2.escape":"key.2.escape","2.vault":"key.2.vault","2.slide":"key.2.slide","2.close":"2.close"
}

func _observed(g,token:String)->bool:
	var s=g.school
	match token:
		"2.sky_jump":return g.player.velocity.y>.5
		"2.sky_bridge":return g.lens
		"2.sky_duck":return g.low
		"2.cover":return g.flags.has("hide_learned")
		"2.lead":return s.pursuit.engaged and s.pursuit.following
		"2.toy":return s.penguin.held
		"2.throw":return s.penguin.toss_age>.0
		"2.stun":return s.pursuit.freeze>.0
		"2.project":return s.props.held or s.props.returned
		"2.give":return s.props.returned
		"2.broadcast":return s.asked
		"2.escape":return Input.is_action_pressed("sprint") and g.player.velocity.length()>4.
		"2.vault":return s.garden.annex.hurdles.vault
		"2.slide":return s.garden.annex.hurdles.slide
		"2.close":return s.trapped
	return false

func _lesson(g,token:String,action:String,dt:float):
	# Remember a gesture only when the simulation accepted it. If the item
	# leaves reach or gets occluded, a later approach still gets full teaching.
	if focus_token!="" and _observed(g,focus_token):g.flags["learned:"+focus_token]=true
	focus_token=token if FIRST.has(token) else ""
	if focus_token!="" and _observed(g,focus_token):g.flags["learned:"+focus_token]=true
	if focus_token!="" and not g.flags.has("learned:"+focus_token):
		lesson=FIRST[focus_token]+"|"+action
		quiet=.29
	else:
		lesson=""
		quiet=maxf(.0,quiet-dt)

func tick(g,msg:Array,dt:float):
	timer+=dt
	clock+=dt
	if not g.host:return
	if not plate:install(g)
	stream.set_shader_parameter("fade",shown)
	stream.set_shader_parameter("crossed",crossed)
	stream.set_shader_parameter("pulse",g.school_lights.pulse*g.school_lights.danger)
	if showing!="" and last_dark!=g.school_lights.blackout:
		showing=""
		shown=.0
		stream.set_shader_parameter("fade",.0)
	var token:String=msg[0] if not msg.is_empty() and msg[1]!="" else ""
	_lesson(g,token,msg[1] if token!="" else "",dt)
	if token!=teach.subject:_shut(g)
	var nearby=token!="" and token not in ["2.throw","2.sky_duck","2.sky_bridge","2.sky_jump","2.escape","2.cover","2.slide","2.vault","2.stun"]
	var commands=[] if token=="" else [msg[1]]
	var done=(token=="2.sky_jump" and g.player.velocity.y>.5) or (token=="2.escape" and Input.is_action_pressed("sprint"))
	var repeat_hint=reminder!="" and token==reminder
	if repeat_hint:reminder=""
	var strength=teach.tick(dt,token,commands,done,repeat_hint or g.school.stumble>.0 or g.school.fallen>.0,nearby)
	active=token if strength>.01 and quiet<=.0 else ""
	if quiet>.0:
		plate.hide()
		particles.hide()
		showing=""
		shown=.0
		return
	plate.show()
	particles.show()
	if active!=last:
		old=.0
		last=active
	old+=dt
	if active!=showing:
		shown=move_toward(shown,.0,dt*(4.74 if crossed>.0 else 6.816))
		if shown<=.0 and old>.078:
			showing=active
			age=.0
			label=g.host.line("key."+showing) if showing!="" else ""
			if showing!="" and label.is_empty():label=g.host.line(showing)
			icon=g.prompt_label(msg[1]) if showing!="" and msg[1]!="" else ""
			if showing!="":_open(g)
	else:
		age+=dt
		shown=move_toward(shown,strength if showing!="" else .0,dt*5.72)

func _petal(c,at:Vector2,r:float,angle:float,ink:Color):
	var p:=PackedVector2Array()
	for k in range(18):
		var a=TAU*k/18.
		var y=sin(a)*.435
		var x=(1.-cos(a))*.5
		x*=1.-.189*pow(absf(cos(a*.5)),.5) if absf(a-PI)>.13 else .735
		var q=Vector2(x,y*(.49+.44*x))
		p.append(at+q.rotated(angle)*r)
	c.draw_colored_polygon(p,ink)
	c.draw_line(at,at+Vector2(.641*r,.012*r).rotated(angle),Color("ad565d",ink.a*.493),.89,true)

func _bloom(c,at:Vector2,r:float,angle:float,alpha:float):
	c.draw_circle(at,r*.41,Color("bc646c",alpha*.7))
	for i in 5:
		var a=TAU*float(i)/5.+angle
		_petal(c,at,r*(.969+.02*i),a,Color("fdaeb3" if i%2 else "f8c6c3",alpha))
		c.draw_circle(at+Vector2(.224*r,0).rotated(a),r*.063,Color("984d5d",alpha))
	c.draw_circle(at,r*.117,Color("fee2a5",alpha))

func _leaf(c,at:Vector2,length:float,angle:float,color:Color):
	var points:=PackedVector2Array()
	for u in [Vector2(-.06,.0),Vector2(.28,-.164),Vector2(.56,-.15),Vector2(1.,.0),Vector2(.497,.14),Vector2(.27,.085)]:points.append(at+u.rotated(angle)*length)
	c.draw_colored_polygon(points,color)
	c.draw_line(at,at+Vector2(length*.85,0).rotated(angle),Color("cebc78",color.a),.8,true)

func _paper(c,at:Vector2,w:float,h:float,scale0:float,opacity:float):
	var x:=at.x
	var y:=at.y
	var z:=h*.5
	var notch:=scale0*13.
	var stamp:=PackedVector2Array([Vector2(x,y-z*.945),Vector2(x+w,y-z),Vector2(x+w-notch,y),Vector2(x+w,y+z),Vector2(x,y+.963*z)])
	var cast0:=PackedVector2Array()
	for v in stamp:cast0.append(v+Vector2(-.32,3.21)*scale0)
	c.draw_colored_polygon(cast0,Color("664b44",opacity*.22))
	c.draw_colored_polygon(stamp,Color("fff5db",opacity*.941))
	for side in [-1.,1.]:
		c.draw_line(Vector2(x+.72,y+side*z*.837),Vector2(x+w-6.,y+side*z*.889),Color("b58169",opacity*.689),1.,true)
		c.draw_line(Vector2(x+w-notch-3.,y),Vector2(x+w-5.,y+side*z*.85),Color("bb9673",opacity*.536),1.,true)
	for v in grain:
		var pt=Vector2(x+v.x*(w-notch),y+z*1.57*(v.y-.5))
		c.draw_line(pt,pt+Vector2(4.47,-.21),Color("ae6447",opacity*.141),.53,true)
	c.draw_line(Vector2(x+.16,y-z),Vector2(x+.16,y+z),Color("b44c54",opacity),3.*scale0,true)
	var p=Vector2(x,y)
	_leaf(c,p,scale0*23.,-.898,Color("669387",opacity))
	_leaf(c,p,scale0*26.,3.492,Color("497f71",opacity))
	_leaf(c,p+Vector2(2.,5.),scale0*25.,1.215,Color("86a18f",opacity))
	_bloom(c,p,scale0*19.6,.237+.07*sin(timer*1.448),opacity)
	_bloom(c,p+Vector2(12.,8.)*scale0,scale0*8.82,-.53,opacity)
	_petal(c,Vector2(x+w-22.*scale0,y+z*.415),scale0*11.06,-.749,Color("ef929b",opacity*.836))

func _vhs(c,at:Vector2,w:float,h:float,scale0:float,opacity:float,low:bool):
	var col=Color("9cdfbe" if showing!="2.wait" else "ed9973",opacity)
	var start=at-Vector2(.0,h*.5)
	var span=Rect2(start,Vector2(w,h))
	c.draw_rect(span,Color("051d20",opacity*.736))
	for k in int(h/4.):
		var a=start+Vector2(.0,4.*k)
		c.draw_line(a,a+Vector2(w,.0),Color("436a54",opacity*.134),.8,true)
	for i in [-1,1]:
		var edge=at+Vector2(w if i>0 else .0,0)
		c.draw_line(edge-Vector2(0,h*.429),edge+Vector2(0,h*.429),Color(col,opacity*.58),1.,true)
		for j in [-1.,1.]:
			var tip=edge+Vector2(0,h*.44*j)
			c.draw_line(tip,tip-Vector2(i*7.67*scale0,0),col,1.3,true)
			c.draw_line(tip,tip-Vector2(0,j*6.07*scale0),col,1.3,true)
	if low:
		for i in 4:
			var brush=at+Vector2(w+3.+4.*i,.0)
			var length=3.214+1.63*sin(timer*2.84+.934*i)
			c.draw_line(brush-Vector2(0,length),brush+Vector2(.0,length),Color(col,opacity*(1.-i*.216)),1.4,true)

func draw(g,c,mid:Vector2,dim:Vector2,blackout:bool):
	if not plate or showing=="" or label.is_empty() or shown<=.0:return
	var font:Font=g.overlay.f
	var px:int=clampi(int(dim.y*.019),14,22)
	var scale0:float=px/18.
	var keys=font.get_string_size(icon,HORIZONTAL_ALIGNMENT_LEFT,-1,px)
	var length0=font.get_string_size(label,HORIZONTAL_ALIGNMENT_LEFT,-1,px)
	var side:float=keys.x+24.*scale0 if icon!="" else 0.
	var w:float=ceilf(length0.x+side+(36. if blackout else 66.)*scale0)
	var h:float=ceilf((33.5 if blackout else 42.)*scale0)
	var y:=roundf(dim.y*.817)
	var spring0:float=clampf(spring,.0,1.167)
	w*=.971+.029*spring0
	h*=.941+.059*spring0
	var opacity:=smoothstep(.02,.972,shown)
	var d:=0. if g.controls.prefs.reduced else pow(1.-shown,2.)
	var at:=Vector2(roundf(maxf(12.,dim.x-w-36.*scale0)+13.*(1.-spring0)),roundf(y+8.137*d))
	if blackout:at+=Vector2(-.958,-2.392)*g.school_lights.recoil*scale0
	plate.position=at-Vector2(0,h*.5)
	plate.size=Vector2(w,h)
	if blackout:_vhs(c,at,w,h,scale0,opacity,g.low)
	else:_paper(c,at,w,h,scale0,opacity)
	var ink=Color("ecd4a3" if blackout else "6d373a",opacity)
	if showing=="2.wait":ink=Color("ffb19c",opacity)
	var pen=at+Vector2((17. if blackout else 29.)*scale0,roundf(.5*(font.get_ascent(px)-font.get_descent(px))))
	if icon!="":
		var cap=Rect2(pen.x-5.*scale0,at.y-12.*scale0,keys.x+13.*scale0,24.*scale0)
		var color0=Color("94e1bb" if blackout else "c8636e",opacity)
		c.draw_rect(cap,Color(color0,opacity*(.086 if blackout else .148)))
		c.draw_rect(cap,color0,false,1.,true)
		c.draw_string(font,(pen+Vector2(scale0,0)).round(),icon,HORIZONTAL_ALIGNMENT_LEFT,-1,px,Color("bbf3cf" if blackout else "813444",opacity))
		pen.x+=side
	c.draw_string(font,pen.round(),label,HORIZONTAL_ALIGNMENT_LEFT,-1,px,Color("edf7ee",opacity) if blackout and showing!="2.wait" else ink)
