extends Control
var g
var reliquary=preload("res://episodes/gala/reliquary.gd").new()
var speed=preload("res://episodes/gala/slipstream.gd").new()
const WARM=Color("ffe6b9")
const DANGER=Color("ff605b")
const MINT=Color("85ffe0")
const LACQUER=Color("471327e3")
const PINK=Color("ffb090")
var typeface:=SystemFont.new()
var layer:=CanvasLayer.new()
var coating:=ColorRect.new()
var bloom:=ShaderMaterial.new()
var plate=preload("res://episodes/gala/press.gd").new()
var confetti:=CPUParticles2D.new()
var ribbon:=ColorRect.new()
var satin:=ShaderMaterial.new()
var current:=""
var words:=""
var button:=""
var sweep:Tween
var growth:=.0
var danger:=.0
var drift:=.0
var beam:=.0
var opacity:=.0

func show_in(episode):
	g=episode
	layer.layer=6
	g.add_child(layer)
	layer.add_child(self)
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	typeface.font_names=PackedStringArray(["Microsoft YaHei UI","Microsoft YaHei","Noto Sans CJK SC","SimHei"])
	typeface.font_weight=540
	add_child(coating)
	coating.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	coating.mouse_filter=Control.MOUSE_FILTER_IGNORE
	coating.show_behind_parent=true
	bloom.shader=preload("res://episodes/gala/bloom.gdshader")
	coating.material=bloom
	plate.bind(g)
	preload("res://actors/matte.gd").bind(g.cam,[bloom])
	add_child(speed)
	speed.install(g)
	add_child(ribbon)
	ribbon.mouse_filter=Control.MOUSE_FILTER_IGNORE
	ribbon.show_behind_parent=true
	satin.shader=preload("res://episodes/gala/lace.gdshader")
	ribbon.material=satin
	add_child(confetti)
	confetti.amount=14
	confetti.emitting=false
	confetti.one_shot=true
	confetti.lifetime=.689
	confetti.direction=Vector2(.731,-1.)
	confetti.spread=48.
	confetti.emission_shape=CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	confetti.emission_rect_extents=Vector2(63.,3.)
	confetti.gravity=Vector2(.0,134.)
	confetti.initial_velocity_min=41.
	confetti.initial_velocity_max=114.
	confetti.angle_min=41.
	confetti.angle_max=54.
	confetti.scale_amount_min=1.61
	confetti.scale_amount_max=3.94
	confetti.color=WARM
	var ramp=Gradient.new()
	ramp.colors=PackedColorArray([Color("ffdfa0dd"),Color("ffae7177"),Color("f6c66300")])
	ramp.offsets=PackedFloat32Array([0.,.61,1.])
	confetti.color_ramp=ramp

func _invoke(id:String,reduced:bool):
	current=id
	if sweep and sweep.is_valid():sweep.kill()
	sweep=create_tween()
	if id=="":
		sweep.tween_property(self,"opacity",.0,.127)
		return
	var event=id.get_slice("|",0)
	words=g.host.line("key."+event)
	if words.is_empty():words=g.host.line(event)
	button=g.key(id.get_slice("|",1))
	opacity=.0
	growth=.0
	sweep.set_parallel(true)
	sweep.tween_property(self,"opacity",1.,.09 if reduced else .184)
	sweep.tween_property(self,"growth",1.,.09 if reduced else .241).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	if not reduced:confetti.restart()

var font_px:=20
var u:=1.
var cap:=Vector2.ZERO
var box:=Vector2.ZERO
var indent:=.0
var total:=0.
var keyed:=.0
var raised:=.0
var last_keys:={}
var pedals:=[.0,.0]
const HINTS=preload("res://ui/action_memory.gd")
var teach=HINTS.new()
var footwork:=[HINTS.new(),HINTS.new()]
var soles:=[.0,.0]
var previous_pace:=.0
var retry_hint:=false

func _trained(name:String)->bool:
	match name:
		"5.waiter":return g.costume=="vest"
		"5.camera":return g.costume=="fur"
		"5.ride":return g.phase=="ride"
		"5.hide","5.cloth":return g.phase=="concealed"
		"5.leave":return g.phase=="emerge"
		"5.cover":return g.has_cover
		"5.disco":return g.colour
		"5.flash":return g.cooldown>4.
		"5.serve":return g.cautious
	return false

func tick(dt:float):
	if size.y<2.:return
	var reduced=bool(g.host.controls.prefs.reduced)
	reliquary.tick(g.breakout,dt,reduced)
	var prompts=g.prompt_ids()
	var id:String="" if prompts.is_empty() else prompts[0]
	var token=id.get_slice("|",0)
	if g.phase=="retry" and g.caught_by!="manual":retry_hint=true
	if token!=teach.subject and _trained(teach.subject):teach.confirm()
	var nearby=token!="" and token not in ["5.flash","5.serve"]
	var show=teach.tick(dt,token,[id.get_slice("|",1)],_trained(token),retry_hint and token!="",nearby,true)
	if token!="":retry_hint=false
	if show<.01:id=""
	if id!=current or not g.host.controls.keys==last_keys:
		_invoke(id,reduced)
		last_keys=g.host.controls.keys.duplicate()
	for i in 2:
		var command=["jump","back"][i]
		var down=g.phase=="ride" and Input.is_action_pressed(command)
		var learned=down and (g.drift>.147 if i==0 else g.pace<previous_pace-.012)
		if g.phase=="ride":
			soles[i]=footwork[i].tick(dt,["5.drift","5.brake"][i],[command],learned,g.bump>.264 or retry_hint,false,true)
		else:soles[i]=footwork[i].tick(dt,"",[])
		pedals[i]=move_toward(pedals[i],1. if down else .0,dt*(13.16 if down else 5.47))
	previous_pace=g.pace
	if g.phase=="ride":retry_hint=false
	u=clampf(minf(size.x/1440.,size.y/850.),.69,2.84)
	font_px=maxi(15,roundi(21.*u))
	speed.tick(dt,u,size,reduced)
	var w=typeface.get_string_size(words,HORIZONTAL_ALIGNMENT_LEFT,-1,font_px).x
	keyed=typeface.get_string_size(button,HORIZONTAL_ALIGNMENT_LEFT,-1,font_px).x
	total=w+keyed+28.*u
	raised=lerpf(raised,.071 if g.host.signs.remaining>.0 else 0.,1.-exp(-dt*17.))
	if g.phase=="ride":cap=Vector2(size.x-181.*u,size.y-(214.*u))
	elif teach.central:cap=Vector2(size.x*.5,size.y*(.792-.47*raised))
	else:cap=Vector2(size.x*.5,size.y*(.851-raised))
	var delay=(1.-growth)*19.*u if not reduced else .0
	cap.y+=delay
	var dim=1.
	box=Vector2(total+129.*u,62.*u)
	cap.x=clampf(cap.x,box.x*.5+8.,size.x-box.x*.5-8.)
	ribbon.size=box
	ribbon.position=cap-box*.5
	ribbon.modulate.a=opacity*dim
	satin.set_shader_parameter("weight",ribbon.modulate.a)
	ribbon.visible=opacity>.091 and dim>.005 and g.phase!="balance"
	confetti.position=cap-Vector2(.0,18.*u)
	satin.set_shader_parameter("roll",growth*1.86-.25)
	satin.set_shader_parameter("extent",box.x/box.y)
	satin.set_shader_parameter("drive",1. if g.phase=="ride" else .0)
	danger=lerpf(danger,g.alert if g.phase=="ballroom" else .0,1.-exp(-dt*8.713))
	drift=lerpf(drift,g.release if g.phase=="ride" else .0,1.-exp(-dt*13.041))
	beam=lerpf(beam,g.golden if g.has_cover else .0,1.-exp(-dt*7.921))
	var hit:float=g.bump if g.phase in ["ride","retry"] else .0
	var gleam:float=smoothstep(.0,.281,g.flare)
	if reduced:hit=.0;gleam*=.291
	bloom.set_shader_parameter("engraving",Vector2(reliquary.shown,1.) if g.phase=="terrazza" and not g.breakout.finale else Vector2.ZERO)
	bloom.set_shader_parameter("stamp",g.clock if not reduced else .0)
	bloom.set_shader_parameter("state",Vector4(.0 if reduced else drift,gleam,beam,g.conceal))
	bloom.set_shader_parameter("effects",Vector4(maxf(danger,hit),g.fade,1. if g.phase=="farewell" else .0,absf(g.skid) if not reduced and g.phase=="ride" else .0))
	queue_redraw()

func _caption(p:Vector2,text:String,tint:Color,px:int):
	var at=p-Vector2(typeface.get_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x*.5,-px*.333)
	draw_string_outline(typeface,at,text,HORIZONTAL_ALIGNMENT_LEFT,-1,px,3,Color("280d21",tint.a*.792))
	draw_string(typeface,at,text,HORIZONTAL_ALIGNMENT_LEFT,-1,px,tint)

func _crystal(p:Vector2,s:float,c:Color,spin:=.0):
	var v=Vector2.from_angle(spin)*s
	var w=v.orthogonal()*1.273
	var a=p-v
	var b=p+w
	var d=p-w
	var e=p+v
	draw_colored_polygon(PackedVector2Array([a,b,e,d]),Color(c.darkened(.426),c.a))
	draw_colored_polygon(PackedVector2Array([a,p,d]),Color(c.lightened(.66),c.a))
	draw_colored_polygon(PackedVector2Array([a,b,p]),c)
	draw_polyline(PackedVector2Array([a,b,e,d,a]),Color(WARM,c.a),maxf(.794,.89*u),true)

func _pedals(calm:bool):
	var px=maxi(15,roundi(18.86*u))
	var base=speed.ink*(1.-g.fade)*smoothstep(.145,.894,speed.type_t)
	var x=size.x-149.*u
	for i in 2:
		var b=base*soles[i]
		if b<.01:continue
		var press:float=pedals[i]
		var key=g.key(["jump","back"][i])
		var hint=g.host.line(["5.drift","5.brake"][i])
		var key_w=typeface.get_string_size(key,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x
		var word_w=typeface.get_string_size(hint,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x
		var q=Vector2(x,size.y-(238.-27.*i)*u)
		if footwork[i].central:
			q=Vector2(size.x*.5+37.*u+(i-.5)*177.*u,size.y*.771)
		q.x+=((1.-speed.type_t)*(27.+i*17.)-(3.*press if not calm else .0))*u
		var hue=Color("87f6ff") if not i else Color("ffb28e")
		var tint=Color(WARM.lerp(hue,.33+press*.67),b)
		var pin=Vector2(q.x-37.*u,q.y)
		var edge=pin+Vector2(-key_w-22.*u,.0)
		var far=pin+Vector2(word_w+24.*u,.0)
		var top=Vector2(.0,13.9*u)
		var side=Vector2(28.*u,.0)
		var wine=Color("370821",b*(.386+.127*press))
		var gap=Color("440e27",.0)
		draw_polygon(PackedVector2Array([edge-side,pin-top,far+side,pin+top]),PackedColorArray([gap,wine,gap,wine]))
		_caption(pin-Vector2(key_w*.5+14.*u,0),key,tint,px)
		_crystal(pin,u*(2.887+press*1.791),tint,.136*press)
		_caption(pin+Vector2(word_w*.5+14.*u,0),hint,Color(Color("fffdf1").lerp(hue,press*.73),b),px)
		var glint=pin+Vector2(.0,12.37*u)
		draw_line(glint-Vector2(6.*u,.0),glint-Vector2(19.*u+press*(key_w+4.*u),.0),Color(tint,b*.776),maxf(1.,u*.767),true)

func _draw():
	if not g or not g.loaded or g.gone or g.fade>.934:return
	var c=size*.5
	var t=float(g.clock)
	var calm=bool(g.host.controls.prefs.reduced)
	var phase:String=g.phase
	if phase=="balance":
		var cue=g.sudden
		var anchor=c+Vector2(0,157.*u)
		if cue.result==0:
			var progress=clampf((cue.age-cue.LEAD)/cue.WINDOW,.0,1.)
			_rescue(anchor,progress,.0,progress>.692)
			if cue.age<cue.LEAD:
				var anticipation=1.-cue.age/cue.LEAD
				draw_arc(anchor,u*(48.+31.*anticipation),-PI*.5,PI*1.5,88,Color("ffc374",1.-anticipation),2.3*u,true)
		elif cue.result>0 and cue.age-cue.at<.36:
			_rescue(anchor,1.,1.-(cue.age-cue.at)/.36,false)
		return
	if g.breakout.active:
		_escape(c,g.breakout,calm)
		return
	if phase=="ride" and speed.active:_pedals(calm)
	if phase in ["ballroom","concealed","stage","foyer"]:
		var alpha=1.-g.fade
		var breath=sin(t*2.915) if not calm else .0
		var quiet=g.hidden or g.covered or g.cautious
		var sensing=phase in ["ballroom","concealed"] and (g.near_lamp<6. or danger>.06 or quiet)
		var angst=clampf(1.-g.near_lamp/6.,.0,1.) if sensing and not quiet else .0
		var hue=(MINT if quiet else WARM.lerp(DANGER,minf(1.,danger*1.71)))
		var radius=u*(29.+5.08*angst+breath*1.197)
		if sensing or (phase=="stage" and g.has_cover):
			if phase=="stage":hue=Color("ffe885") if g.spotlight_on else Color("baceff")
			for j in 4:
				var angle=PI*.5*j
				draw_arc(c,radius,angle-.637,angle+.637,18,Color(hue,.714*alpha),1.37*u,true)
				_crystal(c+Vector2.from_angle(angle+.785)*radius,(2.453+angst*1.657)*u,Color(hue,.829*alpha),angle+.785)
			if not quiet and sensing and g.near_lamp<6.:
				var local:Vector3=g.cam.global_basis.inverse()*(g.nearest-g.pos)
				var theta=atan2(local.z,local.x)
				_crystal(c+Vector2.from_angle(theta)*(radius+8.*u),u*(4.833+angst*2.103),Color(hue,alpha),theta+PI*.5)
			var amount=clampf(danger if sensing else g.covered_secs/.643,.0,1.)
			draw_arc(c,radius+4.*u,-PI*.5,-PI*.5+TAU*amount,42,hue,2.7*u,true)
		if g.cooldown>.0 and phase=="ballroom":draw_arc(c,21.*u,-PI*.5,-PI*.5+TAU*(1.-g.cooldown/(4.12 if g.assist else 5.17)),48,Color("cfefffbd"),2.*u,true)
		_crystal(c,(4.33 if g.focus!="" else 2.189)*u,Color(hue,alpha*.881))
	if ribbon.visible:
		var k=ribbon.modulate.a*smoothstep(.16,.882,growth)
		var center=cap-Vector2(total*.5,0)
		var first=center+Vector2(keyed*.5+(1.-growth)*19.*u,.0)
		var other=center+Vector2((total+keyed+28.*u)*.5+(1.-growth)*37.*u,.0)
		_caption(first,button,Color(WARM,k),font_px)
		_caption(other,words,Color("fff2e1",k),font_px)
		_crystal(center+Vector2(keyed+14*u,.0),3.66*u,Color(PINK,k))
		if phase=="ride":return
		for i in [-1.,1.]:
			var offset=Vector2(i*(box.x*.5-28.*u),0)
			var tip=cap+offset
			var pluck=Color("adf8ff",k)
			for j in 3:
				var angle=-.663+j*.638
				var extent=Vector2(cos(angle)*i,sin(angle))*(12.+(2.-absf(j-1))*4.)*u
				var ortho=extent.orthogonal()*.11
				draw_colored_polygon(PackedVector2Array([tip,tip+extent*.421+ortho,tip+extent]),Color(pluck,k*.951))
				draw_colored_polygon(PackedVector2Array([tip,tip+extent*.421-ortho,tip+extent]),Color("498dbe",k*.763))
				draw_line(tip,tip+extent,Color(WARM,k*.82),.767*u,true)

# The last two bars are drawn on the music stave. No lock-on names or
# tutorial plates obscure the masquerade or the return sequence.
# A tightening watch with a small fleur-de-lis on the leading tooth.
# Only the mapped action is printed. It remains readable over window glass.
func _rescue(center:Vector2,used:float,stamp:float,danger0:bool):
	var ink=Color("110c12")
	var hue=Color("ff6d42") if danger0 else Color("ffcf7e")
	var pearl=Color("fff4e0")
	var success0=stamp>.0
	var strength=1. if not success0 else minf(1.,stamp*3.98)
	var growth0=(1. if not success0 else 1.+.29*(1.-stamp))*u
	var r=(32.+13.*pow(1.-used,2.))*growth0
	var c=center
	draw_circle(c,29.*growth0,Color(ink,strength*.76),true,-1.,true)
	draw_arc(c,r,-PI*.5,PI*1.5,72,Color(ink,strength*.67),5.34*u,true)
	draw_arc(c,r,-PI*.5,PI*1.5,72,Color(hue,strength*.387),.96*u,true)
	if not success0:
		var angle=-PI*.5+TAU*used
		draw_arc(c,r,angle,PI*1.5,91,pearl,2.06*u,true)
		_crystal(c+Vector2.from_angle(angle)*r,4.1*u,hue,angle)
	for side in [-1.,1.]:
		var p=c+Vector2(side*(r+17.*u),.0)
		_crystal(p,3.93*growth0,Color(hue,strength),0.)
		for top in [-1.,1.]:
			var tip=c+Vector2(side*(r+7.*u),top*8.56*u)
			draw_line(tip,p,Color(hue,strength),1.34*u,true)
			draw_line(p,p+Vector2(side*22.97*u,top*2.94*u),Color(hue,strength*.69),.96*u,true)
	if not success0:
		var label=g.key("jump")
		_caption(c,label,pearl,roundi(u*(22. if label.length()<4 else 16.)))
	else:
		draw_polyline(PackedVector2Array([c+Vector2(-11,0)*growth0,c+Vector2(-4,6)*growth0,c+Vector2(11,-9)*growth0]),Color(pearl,strength),3.*u,true)

func _escape(c:Vector2,b,calm:bool):
	if g.phase=="black_card":
		draw_rect(Rect2(Vector2.ZERO,size),Color.BLACK)
		_caption(c,g.host.line("5.friendly"),Color.WHITE,roundi(26.5*u))
		return
	if g.phase!="terrazza" or b.finale:return
	var gold=Color("ffdca0")
	var cold=Color("f1eede")
	var alert0=Color("fd6842")
	var shadow=Color("0d0712d4")
	var at=c
	var owner=b.last_hit.get("collider",null)
	var form=String(owner.get_meta("kind","")) if is_instance_valid(owner) else ""
	if b.loading>=.0:
		draw_arc(at,14.*u,-PI*.5,TAU*b.loading-PI*.5,45,gold,1.613*u,true)
	else:
		var spread=(7.7-4.93*b.aim+2.43*g.stride_fade+(4.76 if not calm else .0)*b.kick)*u
		var dye=gold if form in ["glass","link","carafe","mask"] else (alert0 if form in ["plate","friend"] else cold)
		var opacity0=1.-smoothstep(.25,.72,b.aim)
		var reticle_shadow=Color(shadow,shadow.a*opacity0)
		dye.a*=opacity0
		if opacity0>.0:
			draw_circle(at,2.42*u,reticle_shadow)
			draw_circle(at,1.29*u,dye)
		for j in 4:
			var axis=Vector2.from_angle(PI*.5*j)
			var p=at+axis*spread
			var q=p+axis*u*(6.9-3.79*b.aim)
			if opacity0>.0:
				draw_line(p,q,reticle_shadow,3.14*u,true)
				draw_line(p,q,dye,1.11*u,true)
			if b.hit>.0:
				axis=axis.rotated(PI*.25)
				draw_line(at+axis*(13.-b.hit*6.)*u,at+axis*18.*u,Color(gold,b.hit),1.71*u,true)
	if b.aim>.72 and b.loading<.0:
		# Pin lights travel with the silhouette in camera space. They do
		# not use the world ray, targeting or target highlighting.
		var power0=smoothstep(.72,.964,b.aim)
		for j in [-1.,.0,1.]:
			var dot0=Vector3(.0066*j,.07 if j==.0 else .0683,.059)
			var pixel=g.cam.unproject_position(b.view.rig.to_global(dot0))
			var hue=Color("fff8be") if j==.0 else Color("d0efc2")
			var energy=power0*(.84 if j!=.0 else 1.)*(1.-b.kick*.84)
			draw_circle(pixel,5.8*u,Color(hue,.091*energy),true,-1.,true)
			draw_circle(pixel,3.74*u,Color(hue,.224*energy),true,-1.,true)
			draw_circle(pixel,1.56*u,Color(hue,energy),true,-1.,true)
	if b.ringing>.0 or form=="friend":
		draw_arc(at,19.*u,.73,5.41,34,alert0,1.63*u,true)
		draw_line(at+Vector2(-13,-13)*u,at+Vector2(13,13)*u,alert0,1.77*u,true)
	reliquary.draw(self,g,b)
	if b.warning>.0:
		var high=clampf(b.warning,.0,1.)
		for i in [-1.,1.]:
			var arc=PI*.5*i
			draw_arc(c,33.*u,arc-.61*high,arc+.61*high,24,Color(alert0,.539+high*.426),1.52*u,true)
		_rescue(Vector2(c.x,c.y+119.*u),high,.0,true)
	elif b.slip>.082:
		_rescue(Vector2(c.x,c.y+119.*u),1.,(b.slip-.082)/.556,false)

