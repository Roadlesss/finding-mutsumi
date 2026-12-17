extends Control
# Four beats in a bar, eight grid positions. Every entry names the hand,
# the value of the player action is looked up at render/press time.
const BOOK=preload("res://wording.gd")
const MOTES=preload("res://vfx/motes.gd")
const DRUM_POSE=preload("res://episodes/wheat/pose.gd")
const PULSE:=60./112.
const LENGTH:=56.*PULSE
const OFFSET:=2.76
const CHART:=[
	"........",
	"L...R...",
	"L.R.L.R.",
	"R...R.L.",
	"L.R...R.",
	"L..RL.R.",
	"R.L.RL..",
	"L.R...B.",
	"R.R.L.L.",
	"LR..R.L.",
	"L.RL..R.",
	"R.L.R.LR",
	"B..RL.R.",
	"L.R.L.B."]
const ACTIONS:=["left","right"]
const COOL=Color("65e6ff")
const WARM=Color("ffc67a")
const FOAM=Color("f0fbff")
const DEEP=Color("051227")
const RUBY=Color("ed6595")
const PINK=Color("ff80c3")
const SIDES:=[-1.,1.]
var host
var scene
var solo:Node3D
var audio:AudioStreamPlayer
var sheet:Array=[]
var judgement:=.0
var age:=.0
var elapsed:=.0
var held:=[.0,.0]
var sparks:=[]
var words:=[]
var echoes:=[]
var combo:=0
var peak:=0
var misses:=0
var early:=0
var perfect:=0
var good:=0
var completed:=-1
var cleared:=false
var repeat_delay:=.0
var go:=false
var shimmer_texture:Texture2D
var pin_texture:Texture2D
var soft_texture:Texture2D
var italic:Font
var point_light:OmniLight3D
var back_light:OmniLight3D
var lanterns:Node3D
var sticks:Array[Node3D]=[]
var drum_kit:Node3D
var pad_rings:Array[Node3D]=[]
var cymbal_node:Node3D
var prev_pose_cb:Callable
var aims:=[]
var tone:=[.0,.0]
var count_in:=-1
var score_now:=0.
var billboard:=.0
var last_sound:=.0
var prev_camera:=Transform3D.IDENTITY
var prev_fov:=.0
var from_body:=Transform3D.IDENTITY
var from_cat:=Transform3D.IDENTITY
var face_target:=Vector3.ZERO
var from_position:=Vector3.ZERO
var frame_start:=.0
var last_attempt:=[-1.,-1.]
var settled:=false
var release:=[true,true]
var cadence:=0
var rating:=0.
var total:=0.
var frozen:=false

func enter(h,live,cat):
	host=h
	scene=live
	solo=cat
	prev_camera=scene.cam.global_transform
	prev_fov=scene.cam.fov
	from_body=scene.nyamu.global_transform
	from_cat=cat.global_transform
	from_position=scene.pos
	lanterns=scene.group(scene.night_set)
	point_light=scene.lamp(lanterns,Vector3(6.141,13.251,1.723),"76a4ff",1.824,3.231)
	back_light=scene.lamp(lanterns,Vector3(7.987,13.642,.723),"ffbf89",1.426,2.731)
	point_light.light_specular=.14
	back_light.light_specular=.161
	if DisplayServer.get_name()!="headless":
		shimmer_texture=MOTES.stamp("light_01")
		pin_texture=MOTES.stamp("spark_03")
		soft_texture=MOTES.stamp("star_04")
	var f:=SystemFont.new()
	f.font_names=PackedStringArray(["Microsoft YaHei UI","Microsoft YaHei","SimHei"])
	f.font_weight=800
	italic=f
	for j in 14:
		var x:float=float(j)/13.-.5
		var tip:=Vector3(7.101+x*4.18,14.038-.286*pow(absf(x)*2.,1.64)+.062*cos(j*1.781),-1.147)
		aims.append(tip)
	sticks.clear()
	pad_rings.clear()
	if is_instance_valid(scene.plate):scene.plate.hide()
	# Build a crisp Starlight Twin-Snare & Cymbal Drum Kit right in front of drummer Nyamu!
	drum_kit=scene.group(lanterns,Vector3(6.62,12.0,0.13))
	drum_kit.rotation.y=0.67
	# Chrome tripod stand & main central mast
	scene.filament(drum_kit,Vector3(0.,0.,0.),Vector3(0.,.84,0.),.018,scene.STEEL,.15)
	for leg_i in 3:
		var ang:=float(leg_i)*TAU/3.+.4
		scene.filament(drum_kit,Vector3(0.,.28,0.),Vector3(cos(ang)*.24,0.,sin(ang)*.24),.012,scene.STEEL,.1)
	# Twin glowing starlight electronic snare/tom pads (left cyan = A, right warm amber = D)
	for side_i in 2:
		var sx:float=-.19 if side_i==0 else .19
		var pad_col:String=scene.AZURE if side_i==0 else scene.GLOW
		var arm_p:=Vector3(sx,.84,.02)
		scene.filament(drum_kit,Vector3(0.,.74,0.),arm_p,.011,scene.STEEL,.15)
		var pad:Node3D=scene.group(drum_kit,arm_p)
		pad.rotation=Vector3(-.22,0.,-sx*.45)
		scene.drum(pad,Vector3(0.,-.04,0.),.155,.085,"1a233d",.12,1.,28)
		scene.drum(pad,Vector3(0.,.005,0.),.148,.014,"eef8ff",.38,1.,28)
		var rim_n:Node3D=scene.ring(pad,Vector3(0.,.012,0.),.154,.013,pad_col,1.85)
		pad_rings.append(rim_n)
	# Sleek brass crash cymbal on Nyamu's right-front side
	scene.filament(drum_kit,Vector3(.34,0.,-.14),Vector3(.34,1.18,-.14),.012,scene.STEEL,.15)
	for leg_j in 3:
		var cang:=float(leg_j)*TAU/3.
		scene.filament(drum_kit,Vector3(.34,.22,-.14),Vector3(.34+cos(cang)*.16,0.,-.14+sin(cang)*.16),.009,scene.STEEL,.1)
	cymbal_node=scene.group(drum_kit,Vector3(.34,1.18,-.14))
	cymbal_node.rotation=Vector3(-.26,0.,.18)
	scene.drum(cymbal_node,Vector3.ZERO,.24,.009,"f2c76b",.42,1.,32)
	scene.oval(cymbal_node,Vector3(0.,.014,0.),Vector3(.055,.022,.055),"ffe6a8",.85)
	# Clean drumsticks placed cleanly in world-tracked hands (aligned forward toward pads via _drum_pose)
	for side_i in 2:
		var st:Node3D=scene.group(lanterns)
		var col:String=scene.AZURE if side_i==0 else scene.GLOW
		scene.filament(st,Vector3(0.,0.,-.05),Vector3(0.,0.,.28),.0075,"fff2d6",.45)
		scene.oval(st,Vector3(0.,0.,.29),Vector3(.012,.012,.018),col,2.1)
		sticks.append(st)
	if "portrait_pose" in scene.nyamu:
		prev_pose_cb=scene.nyamu.portrait_pose
		scene.nyamu.portrait_pose=_drum_pose
	_restart()

func _drum_pose(a):
	if not go or settled or not is_instance_valid(a) or not a.joints:return
	var beat_l:float=clampf(held[0]/.187,0.,1.)
	var beat_r:float=clampf(held[1]/.187,0.,1.)
	var sway:=sin(age/PULSE*PI)*.045
	# Left arm (A beat -> left cyan pad), Right arm (D beat -> right amber pad)
	DRUM_POSE.arm(a,true,Vector3(.26,-.64,.52),Vector3(-.18,-.22-.34*beat_l+sway,.84),.92)
	DRUM_POSE.arm(a,false,Vector3(-.26,-.64,.52),Vector3(.18,-.22-.34*beat_r-sway,.84),.92)
	if a.has_method("gesture"):
		a.gesture(".L","grip_bar",.88)
		a.gesture(".R","grip_bar",.88)
	if a.has_method("socket"):
		for idx in 2:
			if idx>=sticks.size() or not is_instance_valid(sticks[idx]):continue
			var hname:String="Hand.L" if idx==0 else "Hand.R"
			var hnode:Node3D=a.socket(hname)
			if is_instance_valid(hnode) and is_instance_valid(drum_kit):
				var hand_p:Vector3=hnode.global_position
				var pad_local:=Vector3(-.18 if idx==0 else .18,.86,.02)
				var pad_world:Vector3=drum_kit.to_global(pad_local)
				var lift:float=(1.-(beat_l if idx==0 else beat_r))*.14
				var aim_pt:=pad_world+Vector3.UP*lift
				sticks[idx].global_position=hand_p
				if hand_p.distance_squared_to(aim_pt)>.0004:
					sticks[idx].look_at(aim_pt,Vector3.UP,true)

func _restart():
	if audio:host.foley.end_concert()
	sheet.clear()
	words.clear()
	echoes.clear()
	sparks.clear()
	age=.0
	elapsed=.0
	judgement=.0
	held=[.0,.0]
	release=[true,true]
	tone=[.0,.0]
	last_attempt=[-1.,-1.]
	combo=0
	peak=0
	misses=0
	early=0
	perfect=0
	good=0
	score_now=.0
	billboard=.0
	last_sound=.0
	completed=-1
	count_in=-1
	cadence=0
	repeat_delay=.0
	for bar in CHART.size():
		for i in 8:
			var code:String=CHART[bar][i]
			if code==".":continue
			var when:float=(bar*4.+.5*i)*PULSE
			if code in ["L","B"]:sheet.append([when,0,0])
			if code in ["R","B"]:sheet.append([when,1,0])
	total=sheet.size()
	audio=host.foley.begin_concert()
	go=true
	scene.motion(scene.plush,"wave",1.713)
	scene.motion(scene.nyamu,"nod",2.089,solo.face.global_position)
	scene.motion(solo,"reach",.96,scene.nyamu.global_position+Vector3.UP*1.45)
	queue_redraw()

func _leave(won:bool):
	if settled:return
	settled=true
	go=false
	host.foley.end_concert()
	scene.cam.global_transform=prev_camera
	scene.cam.fov=prev_fov
	scene.nyamu.global_transform=from_body
	solo.global_transform=from_cat
	scene.pos=from_position
	if "portrait_pose" in scene.nyamu and scene.nyamu.portrait_pose==_drum_pose:
		scene.nyamu.portrait_pose=prev_pose_cb
	if is_instance_valid(lanterns):lanterns.queue_free()
	sticks.clear()
	pad_rings.clear()
	scene.finish_jam(won)
	get_parent().queue_free()
func time_stamp()->float:
	if is_instance_valid(audio) and audio.playing:
		var phase:=audio.get_playback_position()+minf(.064,AudioServer.get_time_since_last_mix())-AudioServer.get_output_latency()
		return clampf(phase,elapsed,LENGTH)
	return elapsed

func wide()->float:
	return .191 if scene.safe else .142
func tight()->float:
	return .094 if scene.safe else .066

func _input(e:InputEvent):
	if settled or not go or get_tree().paused:return
	if e is InputEventKey and e.echo:return
	if e.is_action_pressed("alt_action") or e.is_action_pressed("lens"):
		get_viewport().set_input_as_handled()
		_leave(completed==1)
		return
	if completed>=0:
		if repeat_delay<.291:return
		if e.is_action_pressed("retry") or e.is_action_pressed("jump"):
			get_viewport().set_input_as_handled()
			_restart()
		elif e.is_action_pressed("extra") or e.is_action_pressed("action"):
			get_viewport().set_input_as_handled()
			_leave(completed==1)
		return
	if e.is_action_pressed("retry"):
		get_viewport().set_input_as_handled()
		_restart()
		return
	for i in 2:
		if e.is_action_released(ACTIONS[i]):
			release[i]=true
			get_viewport().set_input_as_handled()
			return
		if e.is_action_pressed(ACTIONS[i]):
			get_viewport().set_input_as_handled()
			if release[i]:
				release[i]=false
				play(i,time_stamp())
			return

func play(side:int,moment:float):
	if moment-last_attempt[side]<.074:return
	last_attempt[side]=moment
	held[side]=.187
	var nearest:=INF
	var which:=-1
	for j in sheet.size():
		var n:Array=sheet[j]
		if n[0]>moment+wide():break
		if n[1]!=side or n[2]!=0:continue
		var d:=absf(moment-float(n[0]))
		if d<nearest:
			nearest=d
			which=j
	if which<0 or nearest>wide():
		if moment<3.24*PULSE:return
		combo=0
		early+=1
		_grade(side,-1)
		return
	var good_beat:=nearest<=tight()
	sheet[which][2]=2 if good_beat else 1
	combo+=1
	peak=maxi(combo,peak)
	if good_beat:perfect+=1
	else:good+=1
	_grade(side,2 if good_beat else 1)
func _hit() -> Vector2:
	return Vector2(minf(size.x*.5/maxf(.1,scale_factor())-108.,561.),239.)
func _spot(side:int)->Vector2:
	return _hit()*Vector2(SIDES[side],1.)
func _grade(side:int,rank:int):
	cadence+=1
	var color:=COOL if side==0 else WARM
	var p:=_spot(side)
	if rank<0:color=RUBY
	words.append([side,rank,.593,combo])
	echoes.append([p,color,.443 if rank>0 else .271])
	tone[side]=1. if rank>0 else .194
	if rank>0:
		billboard=.381
		last_sound=elapsed
	var count:=24 if rank==2 else 16 if rank==1 else 5
	for j in count:
		var d:=Vector2.from_angle(2.399963*j+.37*cadence)
		var v:=d*(73.+fposmod(.617*j+cadence*.718,1.)*348.)-Vector2(0.,143.)
		var c:=FOAM if j%4==0 else color
		sparks.append([p+8.*d,v,c,.31+.19*sin(1.661*j)+.098])
	if rank>=1 and combo%4==0:scene.motion(scene.plush,"wave",.65)
	if rank>=1:
		scene.instrument.strike(1. if rank==2 else .691)
		scene.motion(scene.nyamu,"reach" if side==1 else "wave",.32,solo.face.global_position)
func _complete():
	rating=clampf((perfect+.692*good-.43*early)/total,.0,1.)
	completed=1 if rating>=(.453 if scene.safe else .621) else 0
	repeat_delay=.0
	host.foley.end_concert()
	audio=null
	if completed==1:
		scene.motion(solo,"wave",2.17)
		scene.motion(scene.nyamu,"relief",2.13,solo.face.global_position)
		scene.sfx("chime")
	else:
		scene.motion(solo,"nod",1.431)
		scene.sfx("paper")
func _process(dt:float):
	if not go or settled:return
	age+=dt
	if completed<0:
		var live:=is_instance_valid(audio) and audio.playing
		elapsed=time_stamp() if live else minf(LENGTH,elapsed+dt)
		for n in sheet:
			if n[0]+wide()>elapsed:break
			if n[2]!=0:continue
			combo=0
			misses+=1
			n[2]=-1
			_grade(n[1],-1)
		var beat:=floori(elapsed/PULSE)
		if beat!=count_in:
			count_in=beat
			scene.motion(solo,"nod" if beat%2 else "reach",PULSE*.84)
			scene.instrument.strike(.514)
			if beat%4==0:scene.motion(scene.nyamu,"nod",PULSE*2.83,solo.face.global_position)
		if elapsed>=LENGTH-.0001:_complete()
	else:
		repeat_delay+=dt
		if completed==1 and repeat_delay>=2.914:
			_leave(true)
			return
	_stage(dt)
	_particles(dt)
	queue_redraw()

func _stage(dt:float):
	var enter:=smoothstep(.0,.937,age)
	var u:=age/PULSE
	var throb:=pow(maxf(0.,cos(TAU*u)),4.)
	var swing:=.0 if scene.steady else 1.
	var t:=Vector3(6.918+.029*sin(.51*age),13.153,-.063)
	var eye:=Vector3(6.832+sin(.313*age)*.191*swing,13.228+.051*cos(.485*age)*swing,2.686-.034*swing*throb)
	var body:=Transform3D(Basis.from_euler(Vector3(0,.67+.07*sin(u*.729),0)),Vector3(6.366,12.0,-.197))
	var second:=Transform3D(Basis.from_euler(Vector3(0,-1.47,0)),Vector3(7.411,12.,-.145))
	solo.global_transform=from_cat.interpolate_with(second,enter)
	scene.instrument.update(dt)
	scene.nyamu.global_transform=from_body.interpolate_with(body,enter)
	scene.floor_mark.position=scene.nyamu.position
	if scene.nyamu.has_method("replace_part"):scene.nyamu.velocity=.0
	var cam:=Transform3D(Basis.looking_at(t-eye,Vector3.UP),eye)
	scene.cam.global_transform=prev_camera.interpolate_with(cam,enter)
	scene.cam.fov=lerpf(prev_fov,40.983,enter)
	point_light.light_energy=1.216+tone[0]*1.541+throb*.259
	back_light.light_energy=1.123+tone[1]*1.429+throb*.211
	for pi in pad_rings.size():
		if is_instance_valid(pad_rings[pi]):
			var sc:float=1.+.16*float(tone[pi])
			pad_rings[pi].scale=Vector3(sc,sc,sc)
	if is_instance_valid(cymbal_node):
		cymbal_node.rotation.x=-.26+.12*sin(age*18.)*maxf(float(tone[0]),float(tone[1]))
	var bells=scene.bells
	var n:=maxi(0,mini(13,floori(elapsed/(PULSE*4.))))
	for k in bells.ornaments.size():
		var o:Node3D=bells.ornaments[k]
		var w:=u+float(k)*.195
		var bright:bool=k<n or (k==n and (combo>0 or perfect>0 or k==0))
		var local:=.3+throb*.24 if k==n else .0
		var dest:Vector3=aims[k]+Vector3.UP*(.036*sin(w*2.01)+.084*local)
		o.position=bells.chords[k].lerp(dest,enter)
		o.rotation.z=sin(w*PI)*(.084+local*.146)
		o.scale=Vector3.ONE*lerpf(.42,.371+(.194 if bright else .0)+local,enter)
		if k%4==1:
			var lamp:OmniLight3D=bells.lamps[k>>2]
			lamp.light_energy=.616+throb*.656 if bright else .06
		if k<scene.bell_strings.size():scene.bell_strings[k].rotation.z=.077*sin(w*PI)
func _particles(dt:float):
	billboard=maxf(.0,billboard-dt)
	for j in 2:
		held[j]=maxf(.0,held[j]-dt)
		tone[j]=maxf(.0,tone[j]-dt*3.261)
	for i in range(sparks.size()-1,-1,-1):
		var sp:Array=sparks[i]
		sp[0]+=sp[1]*dt
		sp[1]*=exp(-2.73*dt)
		sp[1].y+=dt*451.29
		sp[3]-=dt
		if sp[3]<=0.:sparks.remove_at(i)
	for i in range(words.size()-1,-1,-1):
		words[i][2]-=dt
		if words[i][2]<=.0:words.remove_at(i)
	for i in range(echoes.size()-1,-1,-1):
		echoes[i][2]-=dt
		if echoes[i][2]<=.0:echoes.remove_at(i)
func scale_factor()->float:
	return maxf(.01,minf(size.x/1461.,size.y/900.))
func _span(p:Vector2,q:Vector2,c:Color,w:float):
	draw_line(p,q,c,w,true)
func _arc(at:Vector2,r:float,start:float,stop:float,c:Color,width:float):
	draw_arc(at,r,start,stop,59,c,width,true)
func _label(text:String,where:Vector2,px:int,c:Color,outline:=4):
	if text.is_empty():return
	var span:Vector2=italic.get_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,-1,px)
	var at:=where+Vector2(-span.x*.5,px*.353)
	draw_string_outline(italic,at,text,HORIZONTAL_ALIGNMENT_LEFT,-1,px,outline,Color(DEEP,c.a*.941))
	draw_string(italic,at,text,HORIZONTAL_ALIGNMENT_LEFT,-1,px,c)
func _logo(pos:Vector2,r:float,c:Color):
	var a:=Vector2(r,0.)
	var b:=Vector2(0.,r*1.36)
	draw_colored_polygon([pos-b,pos+a*.187-b*.187,pos+a,pos+a*.18+b*.18,pos+b,pos-a*.18+b*.18,pos-a,pos-a*.19-b*.17],c)
func _blaze(pos:Vector2,r:float,c:Color):
	if shimmer_texture:draw_texture_rect(shimmer_texture,Rect2(pos-Vector2.ONE*r,Vector2.ONE*r*2.),false,c)
func _trail(side:int,q:float)->Vector2:
	var s:float=SIDES[side]
	var target:=_spot(side)
	var origin:=Vector2(s*249.,-369.)
	var ctrl:=Vector2(s*743.,-312.)
	var t:=clampf(q,.0,1.)
	var curve:=origin.lerp(ctrl,t).lerp(ctrl.lerp(target,t),t)
	return curve+Vector2(.0,maxf(.0,q-1.)*941.)
func _guide(side:int,accent:Color):
	var p:=_spot(side)
	var pulse:=float(tone[side])
	var q:=float(held[side])/.187
	var r:=47.-q*7.
	var track:=PackedVector2Array()
	for j in 67:track.append(_trail(side,float(j)/66.))
	draw_polyline(track,Color(DEEP,.137),19.,true)
	draw_polyline(track,Color(accent,.246),2.66,true)
	for j in 17:
		var t:=fposmod(.047*age+j/17.,1.)
		draw_circle(_trail(side,t),1.843,Color(accent,.684))
	_blaze(p,138.+pulse*53.,Color(accent,.361+.379*pulse))
	draw_circle(p,r,Color(DEEP,.727))
	_arc(p,r+9.,.0,TAU,Color(DEEP,.513),5.19)
	_arc(p,r+9.,.0,TAU,accent,2.44)
	_arc(p,r-3.,.0,TAU,FOAM,1.573)
	for k in 4:
		var a:=1.468*age+TAU*.25*k
		_arc(p,r+18.,a,a+1.241,Color(accent,.961),3.927)
		_logo(p+Vector2.from_angle(a)*(r+18.),6.,FOAM)
	_label(scene.key(ACTIONS[side]),p,35 if scene.key(ACTIONS[side]).length()<3 else 23,FOAM)
func _note(n:Array,side:int,c:Color):
	var t:=1.+(elapsed-float(n[0]))/(OFFSET*PULSE)
	if t<.0:return
	var p:=_trail(side,t)
	var q:=smoothstep(.0,.19,t)
	var a:=Color(c,q)
	for j in 13:
		var h:=1.-float(j)/13.
		var u:=t-.009*j
		_span(_trail(side,u),_trail(side,u-.011),Color(a,.74*h*h*q),1.+29.*h)
		_span(_trail(side,u),_trail(side,u-.011),Color(FOAM,.667*h*h*q),1.+9.*h)
	_blaze(p,89.,Color(c,q*.687))
	draw_circle(p,25.*q,Color(DEEP,q*.857))
	_arc(p,22.,.0,TAU,Color(FOAM,q),3.1)
	_arc(p,27.,.0,TAU,a,2.481)
	_logo(p,17.,a)
	_logo(p,9.,Color(FOAM,q))
func _feedback():
	for e in echoes:
		var a:float=clampf(e[2]/.443,.0,1.)
		_arc(e[0],52.+(1.-a)*104.,.0,TAU,Color(e[1],a*.641),2.517+5.44*a)
		_blaze(e[0],136.,Color(e[1],a*.421))
	for s in sparks:
		var a:float=smoothstep(.0,.22,s[3])
		var q:Vector2=s[0]
		_span(q,q-s[1]*.044,Color(s[2],a),2.998*a+.1)
		if s[3]>.197 and pin_texture:draw_texture_rect(pin_texture,Rect2(q-Vector2.ONE*15.,Vector2.ONE*30.),false,Color(s[2],a))
	for e in words:
		var i:int=e[0]
		var rank:int=e[1]
		var age0:float=.593-e[2]
		var lift:=smoothstep(0.,.19,age0)
		var a:=1.-smoothstep(.245,.518,age0)
		var key:String="6.jam_perfect" if rank==2 else "6.jam_good" if rank==1 else "6.jam_miss"
		var p:=_spot(i)+Vector2(-float(SIDES[i])*(121.+lift*13.),-21.-64.*lift)
		var c:=COOL if i==0 else WARM
		if rank<0:c=RUBY
		_label(BOOK.text(key),p,48+int(16.*sin(lift*PI)),Color(c,a),7)
	var power:=sin(PI*clampf(billboard/.381,.0,1.))
	if combo>=2:
		_label(str(combo),Vector2(0.,195.),74+int(power*13.),FOAM,8)
		_label(BOOK.text("6.jam_combo"),Vector2(0.,255.),25,COOL if combo%2==0 else WARM)
func _progress():
	var pos:=Vector2(.0,-371.)
	var bar:=elapsed/LENGTH
	for j in 14:
		var p:=pos+Vector2((j-6.5)*37.,0.)
		var done:=j<=floori(bar*14.)
		var tint:=COOL.lerp(WARM,float(j)/13.)
		if j<13:_span(p,p+Vector2(37.,0),Color(tint,.784 if done else .289),1.237)
		_logo(p,7.91 if done else 4.536,FOAM if done else tint)
		if done:_blaze(p,23.,Color(tint,.584))
	if elapsed<3.36*PULSE:
		var q:=fposmod(elapsed/PULSE,1.)
		_label(str(4-floori(elapsed/PULSE)),Vector2(.0,150.),94-int(q*19.),Color(FOAM,1.-smoothstep(.66,1.,q)),8)
		_label(scene.key("left")+"      "+BOOK.text("key.6.beat")+"      "+scene.key("right"),Vector2(0.,234.),26,FOAM)
	if elapsed<4.6 or completed>=0:
		var bottom:=Vector2(0.,374.)
		_label(scene.key("retry")+"  "+BOOK.text("key.6.retry")+"         "+scene.key("alt_action")+"  "+BOOK.text("key.6.exit"),bottom,21,Color(FOAM,.91))
func _draw():
	if not go or settled or DisplayServer.get_name()=="headless":return
	var u:=scale_factor()
	draw_set_transform(size*.5,0.,Vector2.ONE*u)
	if completed<0:
		for i in 2:_guide(i,COOL if i==0 else WARM)
		for e in sheet:
			if e[0]>elapsed+OFFSET*PULSE:break
			if e[2]!=0:continue
			_note(e,e[1],COOL if e[1]==0 else WARM)
		_feedback()
	else:
		var c:=WARM if completed==1 else RUBY
		_blaze(Vector2(0.,211.),291.,Color(DEEP,.91))
		_label(BOOK.text("6.jam_complete" if completed==1 else "6.jam_retry"),Vector2(0.,146.),46,FOAM,8)
		_label(BOOK.text("6.jam_perfect")+"  "+str(perfect)+"     "+BOOK.text("6.jam_combo")+"  "+str(peak),Vector2(0.,218.),28,c,6)
		_label("%d%%"%roundi(100.*rating),Vector2(0.,287.),47,FOAM,6)
	_progress()

