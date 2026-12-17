extends RefCounted
# Projected instruments. All animation uses the flight clock so that a paused
# encounter is a true still, including the afterimage of the last impact.
const BOOK=preload("res://wording.gd")
const CYAN:=Color("62ebff")
const HOT:=Color("ff405a")
const CHARGE:=Color("ffc769")
const WHITE:=Color("efffff")
const INK:=Color("021026")
const TEAL:=Color("158fae")
const MIST:=Color("98cee7")
const NUM_FACE:="res://episodes/orbit/fonts/ChakraPetch-BoldItalic.ttf"
const KEY_FACE:="res://episodes/orbit/fonts/ChakraPetch-Medium.ttf"
var numeric:Font
var desc:Font
var latin:Font
var glass:GradientTexture2D
var glint:GradientTexture2D
var ink:Control
var clock:=0.
var motion:=true
var last_t:=-1.
var engage:=0.
var opened:=0.
var text_t:=0.
var lost:=20.
var shaken:=20.
var returned:=20.
var boost:=20.
var reveal:=20.
var last_section:=-1
var last_pattern:=-1
var last_hp:=-1
var last_ship:=-1.
var last_reserve:=1.
var last_combo:=-1
var last_pulse:=0.
var count:=0
var held_hp:=0.
var held_hull:=0.
var shown_hull:=0.
var phases:=0
var seen:=""
var soft:=Vector2.ZERO
var lock_ready:=false
var anchor_side:=-1
var show_target:=0.
var strike:=Vector2.ZERO

func _face(path:String)->Font:
	var face:=FontFile.new()
	var data:=FileAccess.get_file_as_bytes(path)
	if data.size()>0:
		face.data=data
		face.subpixel_positioning=TextServer.SUBPIXEL_POSITIONING_ONE_QUARTER
		face.hinting=TextServer.HINTING_LIGHT
		return face
	return ThemeDB.fallback_font
func _lens(core:Color,light:bool)->GradientTexture2D:
	var ramp:=Gradient.new()
	ramp.offsets=PackedFloat32Array([0.,.18,.35,.52,.76,1.])
	ramp.colors=PackedColorArray([Color(core,1.),Color(core,.74 if light else .95),Color(core,.37 if light else .79),Color(core,.154 if light else .53),Color(core,.036 if light else .18),Color(core,0)])
	var out:=GradientTexture2D.new()
	out.gradient=ramp
	out.fill=GradientTexture2D.FILL_RADIAL
	out.fill_from=Vector2(.5,.5)
	out.fill_to=Vector2(1.,.5)
	out.width=256
	out.height=144
	return out
func _init():
	numeric=_face(NUM_FACE)
	latin=_face(KEY_FACE)
	var cn:=SystemFont.new()
	cn.font_names=PackedStringArray(["Microsoft YaHei UI","Microsoft YaHei","SimHei"])
	cn.font_weight=610
	desc=cn
	glass=_lens(INK,false)
	glint=_lens(Color.WHITE,true)

func _smoke(p:Vector2,w:float,h:float,a:float=.67):
	ink.draw_texture_rect(glass,Rect2(p-Vector2(w,h)*.5,Vector2(w,h)),false,Color(Color.WHITE,a))
func _lume(p:Vector2,w:float,h:float,col:Color,a:float=.73):
	ink.draw_texture_rect(glint,Rect2(p-Vector2(w,h)*.5,Vector2(w,h)),false,Color(col,a))

func _text(f:Font,t:String,p:Vector2,s:int,col:Color,stretch:=Vector2.ONE,a:=1.,edge:=2):
	if t=="" or a<.009:return
	var w:=f.get_string_size(t,HORIZONTAL_ALIGNMENT_LEFT,-1,s).x
	var ab:=(f.get_ascent(s)-f.get_descent(s))*.5
	var at:=Vector2(-.5*w,ab).round()
	ink.draw_set_transform(p.round(),0.,stretch)
	if edge>0:
		ink.draw_string_outline(f,at+Vector2.DOWN,t,HORIZONTAL_ALIGNMENT_LEFT,-1,s,edge,Color(INK,.679*a))
	ink.draw_string(f,at,t,HORIZONTAL_ALIGNMENT_LEFT,-1,s,Color(col,a))
	ink.draw_set_transform(Vector2.ZERO)
func _line(a:Vector2,b:Vector2,col:Color,w:=1.,alpha:=1.):
	if alpha<.005 or a.distance_squared_to(b)<.01:return
	ink.draw_line(a,b,Color(col,alpha),w,true)
func _hair(p:Vector2,end:Vector2,col:Color,w:=1.,alpha:=1.):
	_line(p,end,INK,w+2.2,.625*alpha)
	_line(p,end,col,w,alpha)
func _arc(p:Vector2,r:float,start:float,span:float,col:Color,width:float=1.,a:float=1.,shadow:=false):
	if absf(span)<.006 or r<.4 or a<.004:return
	var steps:=clampi(ceili(absf(span)*sqrt(r)*1.55),5,110)
	if shadow:ink.draw_arc(p,r,start,start+span,steps,Color(INK,.74*a),width+2.2,true)
	ink.draw_arc(p,r,start,start+span,steps,Color(col,a),width,true)
func _pulse(p:Vector2,size:float,col:Color,a:=1.):
	_lume(p,size*3.5,size*.68,col,a*.89)
	_lume(p,size*.33,size*1.59,col,a*.87)
	ink.draw_circle(p,clampf(size/15.,1.,4.),Color(WHITE,a),true,-1.,true)
func _tick(p:Vector2,r0:float,r1:float,angle:float,col:Color,w:float=1.,a:float=1.):
	var v:=Vector2.from_angle(angle)
	_line(p+v*r0,p+v*r1,col,w,a)
func _ease(t:float,length:float,delay:=0.)->float:
	if not motion:return 1.
	return Tween.interpolate_value(.0,1.,clampf(t-delay,.0,length),length,Tween.TRANS_BACK,Tween.EASE_OUT)
func _kick(t:float,amt:float=1.)->Vector2:
	if not motion:return Vector2.ONE
	var x:=clampf(t/.31,.0,1.)
	var v:=sin(x*TAU*1.31)*pow(1.-x,2.)*amt
	return Vector2(1.-v*.25,1.+v*.54)
func _shake(dt:float)->Vector2:
	if not motion or dt>.24:return Vector2.ZERO
	return Vector2(sin(dt*123.),cos(dt*170.1))*4.3*pow(1.-dt/.24,2.)
var controls_guide:=preload("res://ui/action_memory.gd").new()
var hint_amount:=.0
var repeated_hurt:=.0

func _operation_teach(g,dt:float):
	var available:Array=[]
	var tokens:=str(g.readout).split(" ",false)
	for key in ["action","lens","sprint","alt_action","extra","jump","crouch","forward","left","right","back"]:
		var label:String=g.key(key)
		if not label.is_empty() and (label in tokens or label in g.readout.split("   ",false)):available.append(key)
	var phase_key:=str(g.section)+"/"+",".join(available)
	var valid:bool=("action" in available and g.action_cd>0.) or ("jump" in available and g.air>0.) or ("sprint" in available and g.dash_t>0.) or ("lens" in available and g.block_cd>0.)
	for move in ["left","right","forward","back","extra","crouch","alt_action"]:
		if move in available and Input.is_action_just_pressed(move):valid=true
	var slip:=false
	if g.section==3:
		repeated_hurt=maxf(0.,repeated_hurt-dt)
		if g.hp<last_hp:
			slip=repeated_hurt>0.
			repeated_hurt=6.0
		valid=valid or g.burst_time>last_pulse+.005 or g.combo_count>last_combo
		if g.action_name=="advance":phase_key+="/flight"
	if g.readout.strip_edges().is_empty() or available.is_empty():
		hint_amount=controls_guide.tick(dt,"",[])
		return
	hint_amount=controls_guide.tick(dt,phase_key,available,valid,slip,available.has("extra"),true)

func _age(g):
	ink=g.banner
	motion=not g.steady
	clock=g.clock
	var dt:=clampf(clock-last_t,0.,.1)
	var first:bool=g.section!=last_section or clock<last_t
	last_t=clock
	if first:
		last_section=g.section
		last_hp=g.hp
		last_combo=g.combo_count
		held_hp=g.hp
		last_ship=-1.
		last_pattern=-2
		opened=0.
		engage=0.
		lock_ready=false
		seen=""
		dt=0.
	opened+=dt
	engage+=dt
	text_t+=dt
	lost+=dt
	shaken+=dt
	returned+=dt
	boost+=dt
	reveal+=dt
	if not g.hud_line.is_empty() and g.readout!=g.hud_line:
		g.readout=g.hud_line
		g.hint_fade=.998 if g.steady else .846
	if seen!=g.readout:
		seen=g.readout
		text_t=0.
	_operation_teach(g,dt)
	if g.section!=3:return
	var pattern:int=4 if g.action_name=="advance" else g.phase
	if pattern!=last_pattern:
		engage=0.
		last_pattern=pattern
		lock_ready=false
		held_hull=g.hull_now
		shown_hull=g.hull_now
		last_ship=held_hull
	if g.hp<last_hp:
		lost=0.
		held_hp=maxf(held_hp,float(last_hp))
	if g.hull_now<last_ship-.0001:
		shaken=0.
		held_hull=maxf(held_hull,last_ship)
	if g.hull_now>last_ship:shown_hull=g.hull_now
	if g.stamina_level-last_reserve>.1 or (g.stamina_level>=.999 and last_reserve<.999):boost=0.
	if g.burst_time>last_pulse+.005 or g.combo_count>last_combo:
		if returned>.095:
			returned=0.
			strike=g.cam.unproject_position(g.pos+Vector3.UP*1.25)
		count=maxi(g.combo_count,1)
	if g.action_name in ["down","reel","finish"]:
		if phases==0:reveal=0.
		phases=1
	else:phases=0
	if shaken>.195:held_hull=move_toward(held_hull,g.hull_now,dt*84.)
	if lost>.2:held_hp=move_toward(held_hp,g.hp,dt*4.9)
	shown_hull=lerpf(shown_hull,float(g.hull_now),1.-exp(-dt*26.))
	held_hp=maxf(g.hp,held_hp)
	held_hull=maxf(g.hull_now,held_hull)
	last_hp=g.hp
	last_ship=g.hull_now
	last_combo=g.combo_count
	last_pulse=g.burst_time
	last_reserve=g.stamina_level

# Keel projection, in the same bow-up orientation as the assault carrier.
func _fleet(p:Vector2,a:float,hue:Color):
	var unfold:=_ease(engage,.22,.094)
	for side in [-1.,1.]:
		var v:=Vector2(side*unfold,1.)
		var wing:=PackedVector2Array()
		for xy in [Vector2(1,-14),Vector2(18,12),Vector2(12,11),Vector2(6,6),Vector2(4,10),Vector2(1,7)]:
			wing.append(p+xy*v)
		if unfold>.002:
			ink.draw_colored_polygon(wing,Color(hue,.38*a))
			ink.draw_polyline(wing,Color(hue,a),1.47,true)
		_line(p+Vector2(4,-4)*v,p+Vector2(7,4)*v,WHITE,1.33,a)
		_line(p+Vector2(8,3)*v,p+Vector2(14,10)*v,hue,1.22,a)
	_line(p-Vector2(0,9),p+Vector2(0,11),WHITE,1.7,a)

func _hull(g,r:Vector2):
	var root:=Vector2(r.x*.5,51.)
	var w:=clampf(r.x*.301,371.,521.)
	var a:=1. if not motion else smoothstep(0.,.12,engage)
	var main:=_ease(engage,.16)
	var second:=_ease(engage,.203,.044)
	var lift:=_ease(engage,.177,.078)
	var tier:=clampi(g.phase,1,3)
	var shock:=1.-smoothstep(.01,.246,shaken)
	var hot:=phases>0
	var tint:=CHARGE if hot else (HOT if tier==3 else (Color("dddfff") if tier==2 else CYAN))
	var here:=root+Vector2(0.,-19.*(1.-main))+_shake(shaken)*.41
	var l:=here.x-w*.5
	var o:=Vector2(l,here.y+6.)
	_smoke(here,w+231.,143.,a*.94)
	_lume(here+Vector2(0,7),w*1.33,43.,tint,a*.33)
	_fleet(Vector2(l+13.,here.y-11.-18.*(1.-second)),a,tint)
	var label:=BOOK.text("6.enemy")
	if g.action_name=="advance":label=BOOK.text("6.pursuit")
	var labelw:=desc.get_string_size(label,HORIZONTAL_ALIGNMENT_LEFT,-1,20).x
	var x:=l+40.+labelw*.5
	var y:=here.y-12.-7.*(1.-lift)
	_text(desc,label,Vector2(x,y),20,WHITE,Vector2.ONE,clampf(lift,0.,1.),3)
	var count_r:=Vector2(l+w,y)
	if g.action_name=="advance":
		_pursuit(g,o,w,a)
		return
	if g.phase==0:
		_line(o,o+Vector2(w*main,0.),MIST,1.13,a)
		for i in 2:
			var ready:bool=i<g.reflected
			var mid:=count_r-Vector2(39.-26.*i,0.)
			_arc(mid,8.4,-1.33,5.8,CYAN if ready else MIST,1.8,a,true)
			if ready:_pulse(mid,18.,CYAN,a)
		return
	var gauge:=clampf(g.hull_now*.01,.0,1.)
	var inked:=minf(main,gauge)
	var stage_in:=clampf(second,.0,1.)
	var hull_color:=tint.lerp(WHITE,shock)
	var end:=o+Vector2(inked*w,.0)
	# Pressure gauge, interrupted at ten percent intervals.
	_line(o,o+Vector2(w*main,0.),INK,9.,a*.89)
	_line(o,o+Vector2(w*main,0.),MIST,4.,a*.247)
	if held_hull*.01>inked and main>=.997:
		_line(end,o+Vector2(w*held_hull*.01,0.),WHITE.lerp(HOT,shock*.91),5.33,a)
	_line(o,end,hull_color,4.3,a)
	_line(o+Vector2.UP,end+Vector2.UP,Color.WHITE,.77,a*.71)
	for i in 11:
		var d:=i*.1
		if d>main:break
		var pt:=o+Vector2(w*d,0)
		_line(pt-Vector2(0.,2.42),pt+Vector2(0.,2.42),INK,1.57,.94*a)
		if i%5==0:_line(pt-Vector2(0.,6.4),pt+Vector2.UP*3.,WHITE,1.05,.76*a)
	if inked>.008:_pulse(end,13.+shock*21.,hull_color,a*(.31+shock*.68))
	if motion and engage>.04 and engage<.46:
		_pulse(o+Vector2(w*smoothstep(.04,.46,engage),0.),36.,CYAN,a*(1.-smoothstep(.37,.46,engage)))
	# Bronze overload ticks fill with each perfect return, reset after a break.
	var surge:=1.-smoothstep(.0,.29,returned)
	var level:=clampf(g.poise*.01,.0,1.)
	var streak:=1.-smoothstep(.04,.39,reveal)
	for i in 40:
		if i*.025>stage_in:break
		var pt:=o+Vector2(w*(float(i)+.5)*.025,8.)
		var lit:=float(i)<level*40. or hot
		var size:=4.4 if i%5==0 else 2.46
		if lit:size+=surge*1.6+streak*2.3
		var ti:=CHARGE.lerp(WHITE,surge) if lit else MIST
		_line(pt,pt+Vector2(0.,size),ti,w*.025-2.72,a*(1. if lit else .428))
	if hot or surge>0.:_lume(o+Vector2(w*level,10),106.,27.,CHARGE,a*(.52+surge*.38))
	var val:="%02d"%ceili(shown_hull)
	var mid:=count_r-Vector2(16. if val.length()<3 else 26.,1.)
	_text(numeric,val,mid,31,hull_color,_kick(shaken,.63),clampf(lift,.0,1.),3)
	var grade:=count_r-Vector2(79.,0.)
	for i in 3:
		var p:=grade+Vector2(i*7.,0.)
		_hair(p-Vector2(0,4.6),p+Vector2(0,4.6),tint if i<tier else MIST,3.1,a*(1. if i<tier else .45))
	if g.action_name=="constellation":
		_text(numeric,"×"+str(g.nebula.countered),o+Vector2(w+38.,3.),26,CYAN,Vector2.ONE,a)
	if g.phase>0 and g.action_name not in ["advance","finish"]:
		var cam_tag:String="视角：锁定首领  [中键 / V 切换自由视角]" if g.cam_locked else "视角：自由视角  [中键 / V 锁定首领]"
		_text(desc,cam_tag,Vector2(here.x,here.y+28.),14,MIST if g.cam_locked else CYAN,Vector2.ONE,a*.88,2)
	if motion and shock>0.:_lume(end,72.+shock*45.,17.,WHITE,shock*.71)

func _pursuit(g,o:Vector2,w:float,a:float):
	var leg=g.pursuit
	var n:int=leg.launches.size()
	var step:float=(w-14.)/float(maxi(1,n-1))
	var at:=o+Vector2(7.,6.)
	_hair(at,at+Vector2(w-14.,0.),MIST,1.,.73*a)
	_text(numeric,"×"+str(leg.count),o+Vector2(w-85.,-17.),22,CYAN,Vector2.ONE,a)
	_text(numeric,"×"+str(leg.bonus),o+Vector2(w-20.,-17.),22,CHARGE,Vector2.ONE,a)
	for i in n:
		var pt:=at+Vector2(i*step,0.)
		var result:int=leg.results[i] if i<leg.results.size() else 0
		var active:bool=result==0 and i==leg.fired_at
		var tint:=MIST if result==0 else (CYAN if result==2 else (WHITE if result==1 else HOT))
		ink.draw_circle(pt,6.6,Color(INK,a),true,-1,true)
		_arc(pt,5.6,-PI*.5,TAU,tint,2.,a,true)
		if result!=0:ink.draw_circle(pt,3.,Color(tint,a),true,-1,true)
		if active:
			var prog:=clampf(leg.age/(leg.pace*.784),.0,1.)
			_arc(pt,9.1,-PI*.5,TAU*prog,CYAN if g.block_cd>0. else (CHARGE if prog<.746 else HOT),2.3,a,true)
			_pulse(pt,14.,HOT,a)
		if result==2:_lume(pt,37.,24.,CYAN,.735*a)

# A concentric instrument offset from the action. Outer segments are health.
# The shorter nested arc indicates the spendable reserve and the parry lock.
func _reactor(g,r:Vector2):
	var entry:=_ease(opened,.194)
	var ticks:=clampf(_ease(opened,.238,.043),.0,1.)
	var face:=_ease(opened,.234,.089)
	var a:=clampf(entry,0.,1.)
	var p:=r-Vector2(123.-(1.-entry)*109.,91.)+_shake(lost)
	var blast:=1.-smoothstep(.013,.37,returned)
	var hurt:=1.-smoothstep(.012,.32,lost)
	var fill:=1.-smoothstep(.0,.31,boost)
	var level:int=maxi(g.health_limit,1)
	var tint:=HOT if g.hp<2 else CYAN
	var radius:=54.+(blast*5.+hurt*4.)*float(motion)
	var start:=2.585
	var span:=4.03
	var segment:=span/level
	_smoke(p,278.,225.,.9*a)
	_lume(p,193.,105.,tint,.155*a)
	var t:float=g.clock
	var vibr:=.55+.45*cos(t*12.) if motion else .5
	var hurt_tone:=HOT.lerp(WHITE,clampf(vibr*hurt,.0,1.))
	_arc(p,radius+11.,start,span*a,MIST,.873,a*.596,true)
	for i in 49:
		var f:=i/48.
		if f>ticks:break
		var rad:=start+span*f
		_tick(p,radius+7.,radius+(15. if i%6==0 else 10.4),rad,WHITE if i%6==0 else CYAN,1.7 if i%6==0 else 1.,a*(1. if i%6==0 else .64))
	for i in level:
		var origin:=start+segment*i+.038
		var extent:=maxf(0.,minf(segment-.076,ticks*span-i*segment))
		if extent<.005:continue
		_arc(p,radius,origin,extent,MIST,6.2,.38*a,true)
		if i>=g.hp:
			if held_hp>i:
				_arc(p,radius,origin,extent*clampf(held_hp-i,0.,1.),WHITE.lerp(hurt_tone,hurt),6.46,a)
			continue
		_arc(p,radius,origin,extent,tint.lerp(WHITE,blast),5.82,a)
		_arc(p,radius+2.,origin,extent,WHITE,1.02,.861*a)
		if hurt>.035:_arc(p,radius+6.,origin,extent,HOT,1.+hurt,hurt)
	var available:=clampf(g.stamina_level,0.,1.)
	_arc(p,radius-10.,start,span*ticks,MIST,2.8,.33*a,true)
	_arc(p,radius-10.,start,span*minf(ticks,available),CHARGE if available<.24 else WHITE,2.73,a)
	if ticks>.92:
		_pulse(p+Vector2.from_angle(start+span*available)*(radius-10.),11.+16.*fill,CYAN,a*(.386+.594*fill))
	for i in 3:
		_tick(p,radius-12.5,radius-7.3,start+span*.25*(i+1),INK,1.95,a)
	if g.block_cd>0. or g.parry_cd>0. or blast>.0:
		var frac:=1.-clampf(g.parry_cd/.487,.0,1.)
		_arc(p,radius-18.,start,span*frac,CYAN if g.block_cd>0. or blast>0. else CHARGE,1.9,a)
	if motion and (blast>0. or hurt>0.):
		var d:=maxf(blast,hurt)
		_arc(p,radius+13.+28.*(1.-d),start,span,CYAN if blast>hurt else HOT,2.,d*.87)
		_lume(p,236.,183.,CYAN if blast>hurt else HOT,d*.53)
	var lead:=p+Vector2(-9.,-3.+7.*(1.-face))
	_text(numeric,str(maxi(0,g.hp)),lead,49,hurt_tone if hurt>0. or g.hp<2 else WHITE,_kick(lost),clampf(face,.0,1.),3)
	_text(latin,"/"+str(level),p+Vector2(19.,6.),18,MIST,Vector2.ONE,clampf(face,0.,1.),2)
	if g.combo_count<=0:return
	var chain:=p+Vector2(0.,34.)
	var pop:=clampf(face,0.,1.)
	for side in [-1.,1.]:
		_line(chain+Vector2(side*21.,.5),chain+Vector2(side*43.,.5),MIST,1.28,pop*.79)
		_line(chain+Vector2(side*43.,.5),chain+Vector2(side*54.,-8.),MIST,1.28,pop*.79)
	_text(numeric,"×"+str(g.combo_count),chain,21,CYAN.lerp(WHITE,blast),_kick(returned),pop,2)

func _target(g,r:Vector2):
	if g.action_name in ["advance","finish","snag","constellation","handoff"] or not g.rig.visible:
		lock_ready=false
		return
	var t:=clampf(g.incoming,.0,1.)
	var side_fire:bool=g.action_name in ["hammer","sweep"] and not g.touched
	var dual:bool=g.action_name=="smash" and not g.touched
	var idx:int=g.arm_side if side_fire else -1
	var aim_at:Vector3=g.tempest.point()
	if idx>=0 and idx<g.tempest.nav.size():aim_at=g.tempest.nav[idx].global_position
	if g.action_name=="bolt":
		aim_at=g.blade_shot.global_position
		t=0. if g.deflected else 1.-smoothstep(.68,5.91,aim_at.distance_to(g.pos+Vector3.UP*.983))
	if g.cam.is_position_behind(aim_at):
		lock_ready=false
		return
	var at:Vector2=g.cam.unproject_position(aim_at)
	at=at.clamp(Vector2(46.,109.),r-Vector2(46.,123.))
	if not lock_ready or anchor_side!=idx:
		anchor_side=idx
		lock_ready=true
		show_target=clock
	soft=at
	var hold:=clock-show_target
	var flip:=_ease(hold,.184)
	var opacity:=.94 if t>.01 or phases==1 else .63
	var hue:=CYAN
	if phases==1:hue=CHARGE
	elif g.block_cd>0. or returned<.275:hue=WHITE
	elif dual or t>.826:hue=HOT
	elif t>.08:hue=CHARGE
	var a:=opacity*clampf(flip,.0,1.)
	if dual and g.tempest.nav.size()>1:
		for wing in g.tempest.nav:
			if g.cam.is_position_behind(wing.global_position):continue
			var pt:Vector2=g.cam.unproject_position(wing.global_position)
			_lock(pt,hue,t,a,flip,true)
	else:_lock(soft,hue,t,a,flip,false)

func _lock(p:Vector2,col:Color,t:float,a:float,f:float,paired:bool):
	var radius:=(40.-17.*t+24.*(1.-f))*(.845 if paired else 1.)
	var yaw:=.48*(1.-f)
	# Collapsing aperture signals timing without reference to a caption.
	for i in 2:
		var h:=PI*i+yaw
		_arc(p,radius,h-.604,1.209,col,1.71,a,true)
		_arc(p,radius+5.,h-.185,.37,WHITE,1.13,a*.896,true)
		if t>.0:_arc(p,radius-4.,h-1.315,2.63*t,col,2.61,a,true)
		_tick(p,radius-1.,radius+10.,h,INK,3.1,a)
		_tick(p,radius-1.,radius+10.,h,WHITE,1.13,a)
		var aim:=p+Vector2.from_angle(h)*radius
		_lume(aim,43.,22.,col,.64*a)
		var k:=h+PI*.5
		var offset:=Vector2.from_angle(k)*(radius*.756)
		var dir:=Vector2.from_angle(k)
		var perp:=Vector2.from_angle(h)
		var path:=PackedVector2Array([p+offset+dir*3.46-perp*4.6,p+offset,p+offset+dir*3.46+perp*4.6])
		ink.draw_polyline(path,Color(INK,.73*a),3.28,true)
		ink.draw_polyline(path,Color(col,a),1.79,true)
	if t>.74:
		_lume(p,93.,21.,col,.29*a)
		if not paired:
			for j in [-1,1]:
				var shot:=p+Vector2(j*(radius+25.),0.)
				_hair(shot,shot+Vector2(j*(1.-t)*108.,0.),col,1.37,a)
func _flash(g,r:Vector2):
	if returned>.58 or g.phase==0:return
	var u:=clampf(returned/.462,.0,1.)
	var bloom:=1.-smoothstep(.0,.326,returned)
	var sign:=1. if strike.x<r.x*.68 else -1.
	var pop:=_ease(returned,.134,.012)
	var dir:=Vector2(sign,.0)
	var centre:=strike+Vector2.UP*10.
	var radius:=47.+106.*pow(u,.74)
	var spin:=.32*u
	var fade:=1.-smoothstep(.235,.583,returned)
	if motion:
		for i in 2:
			var a:=PI*i+spin
			_arc(centre,radius,a-1.1,1.37*(1.-u),CYAN,1.31+1.7*bloom,fade)
			_arc(centre,radius+5.,a-.8,.86*(1.-u),WHITE,1.83,bloom)
			_pulse(centre+Vector2.from_angle(a-1.1)*radius,bloom*27.,CYAN,bloom)
		_lume(centre,412.+69.*u,13.,CYAN,bloom*.81)
	# Never cover the successful contact. Show the true perfect-return total.
	var at:=centre+Vector2(sign*(108.+30.*pop),-35.-32.*u*float(motion))
	at=at.clamp(Vector2(88.,131.),r-Vector2(100.,156.))
	var stretch:=_kick(returned,.93)*maxf(.02,pop)
	_lume(at,131.,62.,TEAL,fade*.69)
	var signed_label:String=g.host.line("6.return_chain")
	var number:="%02d"%maxi(count,g.combo_count)
	var flare:=fade*(.58+.42*bloom)
	var roll:=1.-u
	_lume(at,159.,107.,INK,fade*.84)
	# A fracture in the sight advances with each clean return.
	var stamp:=clampi(g.combo_count,1,6)
	for j in stamp:
		var top:=at+Vector2(-13.+j*7.,-27.)
		_line(top+Vector2(-3.,6.),top,CYAN,3.,fade*clampf(pop,0.,1.))
	for i in [-1.,1.]:
		var arc_start:=(.0 if i>0. else PI)+roll*.73
		_arc(at,39.+9.*roll,arc_start-.46,.92*maxf(.0,pop),CYAN,2.,flare,true)
		_arc(at,44.+11.*roll,arc_start-.37,.46*maxf(.0,pop),WHITE,1.,flare*.64)
	if motion and bloom>.05:_text(numeric,number,at+Vector2(9.*sign*bloom,3.),45,TEAL,stretch,.48*bloom,0)
	_text(numeric,number,at,44,CYAN.lerp(WHITE,bloom),stretch,fade,3)
	var foot:=at+Vector2(0,24.)
	if signed_label!="":_text(desc,signed_label,foot+Vector2.DOWN*7.,14,WHITE,Vector2.ONE,fade)
	else:_line(foot-dir*27.,foot+dir*27.*minf(1.,pop),CYAN,1.7,fade*.87)
	if motion:_pulse(foot+dir*(u*92.-43.),31.,CYAN,fade)
func _key(g,token:String,at:Vector2,alpha:float)->float:
	var key:=token.strip_edges()
	var is_mouse:bool=key==g.key("lens")
	var font:Font=latin if key.is_valid_ascii_identifier() else g.font
	var span:=maxf(37.,font.get_string_size(key,HORIZONTAL_ALIGNMENT_LEFT,-1,19).x+19.)
	var pressed:bool=(key==g.key("lens") and g.block_cd>0. or key==g.key("sprint") and g.dash_t>0.)
	var hue:=CYAN if is_mouse else WHITE
	var centre:=at+Vector2(span*.5,0.)
	var local:=Vector2(0.,2. if pressed else 0.)
	var cap:=StyleBoxFlat.new()
	cap.bg_color=Color(CYAN if pressed else hue,alpha*.96)
	cap.set_corner_radius_all(5)
	cap.shadow_size=3
	cap.shadow_offset=Vector2(0.,2.2)
	cap.shadow_color=Color(INK,alpha*.89)
	if pressed:_lume(centre,span*2.8,77.,CYAN,alpha)
	ink.draw_style_box(cap,Rect2(at+local-Vector2(0,16.),Vector2(span,32.)))
	_line(at+local+Vector2(4.,13.),at+local+Vector2(span-4.,13.),TEAL,1.21,alpha*.84)
	_text(font,key,centre+local-Vector2(0.,.76),19,INK,Vector2.ONE,alpha,0)
	return span
func _hint(g,r:Vector2):
	if g.readout.is_empty() or g.hint_fade<=.012:return
	if hint_amount<=.003:return
	var a:=clampf(g.hint_fade,.0,1.)*hint_amount
	var flow:=_ease(text_t,.189)
	var at:=Vector2(53.-13.*(1.-flow),r.y-64.+(1.-hint_amount)*6.)
	var rows:=PackedStringArray()
	for part in g.readout.split("   ",false):
		if not part.strip_edges().is_empty():rows.append(part.strip_edges())
	if g.section==3 and g.phase==0 and rows.size()>2 and rows[-1].replace("◇","").replace("◆","").is_empty():rows.remove_at(rows.size()-1)
	var width:=desc.get_string_size(g.readout,HORIZONTAL_ALIGNMENT_LEFT,-1,20).x
	var edge:=.547*r.x
	var size:=clampi(roundi(20.*edge/maxf(width,1.)),16,21)
	var w:=minf(width,edge)+45.
	if controls_guide.central:at=Vector2((r.x-w)*.5,r.y*.771)
	_smoke(at+Vector2(w*.39,0.),w*1.93+87.,122.,.991*a)
	var x:=0.
	for j in rows.size():
		var part:=rows[j]
		var on:=clampf(_ease(text_t,.135,j*.025),0.,1.)
		var p:=at+Vector2(x,(1.-on)*6.)
		if part in [g.key("action"),g.key("lens"),g.key("sprint"),g.key("alt_action"),g.key("extra"),g.key("jump")]:
			x+=_key(g,part,p,on*a)+10.
		else:
			var span:=desc.get_string_size(part,HORIZONTAL_ALIGNMENT_LEFT,-1,size).x
			_text(desc,part,p+Vector2(span*.5,0.),size,WHITE,Vector2.ONE,a*on,3)
			x+=span+26.
	if motion and text_t<.316:
		var scan:=at+Vector2((x-23.)*smoothstep(.0,.31,text_t),15.)
		_pulse(scan,16.,CYAN,a*(1.-smoothstep(.216,.314,text_t)))

func compass(g,r:Vector2):
	# A small amber pennant follows the player in double jumps and dashes.
	# Its two points light independently with the two air actions.
	if g.grounded or not g.nyamu.visible or not g.held_board or g.spun>0. or g.wings.lift_move>0. or g.lost_time>0.:return
	if g.cam.is_position_behind(g.pos):return
	var pt:Vector2=g.cam.unproject_position(g.pos+Vector3.UP*2.06)
	if pt.y<86. or pt.y>r.y-68.:return
	var c:Control=g.banner
	var enabled:bool=g.wings.has(1) and (g.wings.step_jump if g.wings.inside else g.extra_jump)
	var tint:=CHARGE if enabled else CYAN
	var points:=PackedVector2Array([pt-Vector2(10.,4.),pt+Vector2(0.,1.),pt+Vector2(10.,-4.)])
	c.draw_polyline(points,Color(INK,.94),6.4,true)
	c.draw_polyline(points,Color(tint,.97),3.1,true)
	if enabled:_pulse(pt-Vector2(0.,7.),9.,CHARGE)
func deck(g,r:Vector2):
	if g.section==1 and not g.held_board:return
	var marks:=0
	var total:=0
	var active:=CYAN
	if g.section==1:
		compass(g,r)
		total=6
		marks=g.seam
		if g.wings.inside:
			total=2
			marks=int(g.wings.has(1))+int(g.wings.has(2))
			active=CHARGE
	elif g.section==2:
		if g.promenade.active:
			total=3
			marks=int(g.promenade.s>=g.promenade.L)+int(g.promenade.s>=g.promenade.T)+int(g.promenade.released)
		elif g.eclipse.active:
			total=5
			marks=g.eclipse.stage+1
		elif g.active_pad==g.FLY_DECK:
			total=7
			marks=g.fly_ring
			active=CHARGE
		elif g.on_lenses:
			total=6
			marks=int(g.links[0]+g.links[1])
			active=CHARGE
		elif g.summit:return
		else:
			total=9
			marks=maxi(0,g.active_pad)
	if total<=0:return
	var p:=r-Vector2(104.,91.)
	var n:=float(maxi(1,total))
	var v:=clampf(_ease(opened,.185,.047),0.,1.)
	_smoke(p,244.,211.,.792)
	for i in total:
		var a:=(float(i)*4.23)/n+2.781
		_arc(p,42.,a,4.23/n-.075,active if i<marks else MIST,3.9,v if i<marks else v*.51,true)
		if i==marks:_pulse(p+Vector2.from_angle(a)*42.,14.,WHITE,v)
	_text(numeric,str(marks),p-Vector2(7.,4.),36,WHITE,Vector2.ONE,v)
	_text(latin,"/"+str(total),p+Vector2(17,4),16,MIST,Vector2.ONE,v)
	var base:=p+Vector2(-20.,37.)
	if g.section==1 and (g.wings.has(1) or g.wings.has(2)):
		var panel_x:=p.x-146.
		var row_y:=p.y-12.
		if g.wings.has(1):
			var j_ready:bool=g.wings.step_jump if g.wings.inside else g.extra_jump
			_smoke(Vector2(panel_x,row_y),148.,30.,.72*v)
			_text(desc,"二段跳",Vector2(panel_x-28.,row_y),14,WHITE if j_ready else MIST,Vector2.ONE,v)
			for j in 2:
				var cx:=panel_x+16.+22.*j
				var col:Color=CYAN if (j==0 and (g.grounded or j_ready)) or (j==1 and j_ready) else MIST.darkened(.55)
				_hair(Vector2(cx-6.,row_y+4.),Vector2(cx,row_y-5.),col,2.6,v)
				_hair(Vector2(cx,row_y-5.),Vector2(cx+6.,row_y+4.),col,2.6,v)
			if j_ready:_lume(Vector2(panel_x+38.,row_y),26.,16.,CYAN,.45*v)
			row_y+=30.
		if g.wings.has(2):
			var d1:bool=g.wings.step_dash if g.wings.inside else g.step_dash
			var d2:bool=g.wings.spare_dash if g.wings.inside else g.second_dash
			_smoke(Vector2(panel_x,row_y),148.,30.,.72*v)
			_text(desc,"二段冲",Vector2(panel_x-28.,row_y),14,WHITE if (d1 or d2) else MIST,Vector2.ONE,v)
			for j in 2:
				var cx:=panel_x+16.+22.*j
				var on:bool=d1 if j==0 else d2
				var col:Color=(CHARGE if j==0 else Color("ff85ab")) if on else MIST.darkened(.55)
				_hair(Vector2(cx-5.,row_y-5.),Vector2(cx+4.,row_y),col,2.6,v)
				_hair(Vector2(cx-5.,row_y+5.),Vector2(cx+4.,row_y),col,2.6,v)
				if on:_lume(Vector2(cx,row_y),20.,14.,col,.4*v)
	if g.section==2 and g.on_lenses:
		for j in 2:
			for k in 3:
				var d:=base+Vector2(-6.+30.*j+8.*k,0.)
				_hair(d,d+Vector2(5.46,0.),Color(g.LIGHTS[j]) if g.links[j]>k else MIST,3.,v)

# A contact flare and a scoped, open-sided progress cue. These live on the
# instrument plane rather than in a post effect over text or portraits.
func _scope(g,r:Vector2):
	if g.section!=3:return
	var bar:=maxf(.0,.5*(r.y-r.x/2.39))*smoothstep(.021,.613,opened)
	if bar>0.:
		ink.draw_rect(Rect2(0.,0.,r.x,bar),Color("02040b"))
		ink.draw_rect(Rect2(0.,r.y-bar,r.x,bar),Color("02040b"))
	var light=g.ions
	if not light.active or not light.bright or light.decay<=.0 or g.cam.is_position_behind(light.focus):return
	var hit:Vector2=g.cam.unproject_position(light.focus)
	var u:float=1.-light.decay/light.duration
	var show:float=(1.-smoothstep(.32,.835,u))*(.73 if motion else .36)
	if g.clash_live:show*=.46+.412*g.clash.recoil()+.153*sin(clock*7.9)
	if show<.01:return
	var w:=r.x*(.69+.16*sin(PI*u))
	_lume(hit,w,19.,Color("248eff"),show*.681)
	_lume(hit,w*1.29,3.9,Color("84ddff"),show*.82)
	_lume(hit,w*.457,1.8,WHITE,show)
	_lume(hit,73.,68.,Color("cafbff"),show*.472)

func _clash(g,r:Vector2):
	var c=g.clash
	var a:=smoothstep(.0,.094,c.age)*(1.-smoothstep(.116,.356,c.exit_age))
	var beat:float=c.recoil() if motion else .0
	var remaining:=1.-clampf(c.age/c.SPAN,.0,1.)
	var p:=Vector2(r.x*.5,r.y*.752-4.*beat)
	var hue:=CYAN if c.won or remaining>.26 else HOT
	var n:int=c.cost
	_smoke(p,441.,136.,a*.924)
	var rad:=41.+2.9*beat
	_arc(p,rad,PI*.63,PI*1.74,TEAL,2.5,a*.727,true)
	_arc(p,rad,PI*.63,PI*1.74*remaining,hue,2.6,a,true)
	var head:=p+Vector2.from_angle(PI*.63+PI*1.74*remaining)*rad
	_pulse(head,10.,hue,a)
	for k in n:
		var theta:=PI*.69+k*PI*1.62/n
		var fired:bool=k<c.taps
		_arc(p,rad+6.,theta,PI*1.62/n-.047,hue if fired else MIST,4.7,a*(1. if fired else .282),true)
	var input_left:String=g.key("action")
	var input_right:String=g.key("jump")
	var w:=maxf(37.,g.font.get_string_size(input_left,HORIZONTAL_ALIGNMENT_LEFT,-1,19).x+19.)
	_key(g,input_left,p-Vector2(w+64.,.0),a)
	_key(g,input_right,p+Vector2(64.,.0),a)
	_text(numeric,str(c.taps),p+Vector2(-10.,-2.),34,hue,Vector2(1.+.11*beat,1.+.27*beat),a,4)
	_text(latin,"/"+str(n),p+Vector2(13.,4.),18,WHITE,Vector2.ONE,a,2)
	_text(desc,BOOK.text("key.6.counter"),p+Vector2.DOWN*51.,16,WHITE,Vector2.ONE,a,4)
	for side in [-1.,1.]:
		var origin:=p+Vector2(side*55.,.0)
		_hair(origin,origin+Vector2(side*6.,-6.),hue,1.5,a)
		_hair(origin,origin+Vector2(side*6.,6.),hue,1.5,a)
	if c.won:
		var f:=smoothstep(.0,.271,c.exit_age)
		_arc(p,55.+94.*f,.0,TAU,WHITE,2.441,(1.-f)*a)
		_lume(p,591.,51.,CYAN,a*(1.-f))

func draw(g,r:Vector2):
	if g.section==1 and g.wings.inside and Input.is_physical_key_pressed(KEY_M):
		g.wings.draw()
		return
	_age(g)
	_scope(g,r)
	if g.section==3 and g.clash_live:
		_clash(g,r)
		return
	_hint(g,r)
	if g.section==3:
		_reactor(g,r)
		_hull(g,r)
		_target(g,r)
		_flash(g,r)
	elif g.section<3:deck(g,r)
	if not g.hud_note.is_empty():_text(desc,g.hud_note,Vector2(r.x*.5,105. if g.section==3 else 58.),20,WHITE)
