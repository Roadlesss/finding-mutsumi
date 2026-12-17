extends "res://episodes/wheat/skipper.gd"
# An elastic line joins a yielding bamboo tip and a live float. The catch,
# slack, current and reel are resolved in metres; neither cast nor bite is a
# button roll. Each of the three shoals reacts differently to the same input.
enum Rod { TRAVEL, AIM, WINDUP, CAST, WAIT, STRIKE, HAUL, PHOTO, LOST }
const KNOTS:=[Vector2(.0,8.67),Vector2(-.396,13.72),Vector2(.343,16.341)]
const HUES:=["ed9840","63dbde","f65f82"]
var angling:=Rod.TRAVEL
var fishing_timer:=.0
var wound:=.0
var float_end:=Vector3.ZERO
var splash_start:=Vector3.ZERO
var lure:=Vector3.ZERO
var lever_tip:=Vector3.ZERO
var fly_range:=8.67
var lure_angle:=.0
var selected:=-1
var fishing_set:Node3D
var floats:Node3D
var marks0:Node3D
var rod_pieces:Array[Node3D]=[]
var thread:Array[Node3D]=[]
var tip_foam:Array[Node3D]=[]
var float_dots:Array[Node3D]=[]
var tugs:Array[Node3D]=[]
var surfacing:Array[Node3D]=[]
var gauge:Node3D
var sweep:Node3D
var notch:Node3D
var shoal_area:Node3D
var music_rod:Node3D
var next_spray:=.0
var bank_left:=.0
var lock_wait:=1.441
var runout:=.0
var give:=.0
var strain:=.0
var reeling:=false
var tip_colour:=.0
var struggle:=.0
var free_t:=.0
var break_t:=.0
var pulled:=.0
var landed:=0
var last_yank:=.0
var draw_from:=Vector3.ZERO
var rise:=.0
var lure_goal:=Vector3.ZERO
var last_cast:=.0
var fish_index:=-1
var key_release:=false
var photo_ok:=false
var photo_ready:=""
var filing:=0
var filaments:Array[Node3D]=[]
var shriek:=.0
var mark_chance:=.0
var tide_puff:=.0
var fight_level:=.0
func _shot(k:String):
	if not g.host.has_method("photo") or g.host.has_mark("album:"+k):return
	photo_ready=k
	filing=2
	g.hint_fade=.0
	g.readout=""
	g.hud_line=""
func _publish(tag:String):
	if not g.host.has_method("photo"):return
	var captions:Control=g.host.signs if "signs" in g.host else null
	var hud:CanvasLayer=g.hud
	var old_signs:=is_instance_valid(captions) and captions.visible
	var old_hud:=is_instance_valid(hud) and hud.visible
	if DisplayServer.get_name()!="headless":
		if old_signs:captions.hide()
		if old_hud:hud.hide()
		await RenderingServer.frame_post_draw
		if old_signs and is_instance_valid(captions):captions.show()
		if old_hud and is_instance_valid(hud):hud.show()
	if not active or not is_instance_valid(g) or not g.is_inside_tree():return
	if g.host.photo(tag):
		g.sfx("snap")
		g.glow_pulse=.641
func _defer_photo():
	if filing<=0:return
	filing-=1
	g.hint_fade=.0
	g.readout=""
	g.hud_line=""
	if filing==0:
		_publish(photo_ready)
		photo_ready=""
func _span(n:Node3D,a:Vector3,b:Vector3,d:float):
	var dir:=a.direction_to(b)
	n.position=(a+b)*.5
	if dir.length_squared()<.0001:
		n.hide()
		return
	n.show()
	var basis:=Basis.looking_at(-dir,Vector3.RIGHT if absf(dir.y)>.986 else Vector3.UP)
	n.basis=basis.scaled_local(_v(d,d,a.distance_to(b)+.005))
func _water(p:Vector3)->Vector3:return _v(p.x,.0,p.z)
func _water_spot(i:int)->Vector3:
	var theta:float=KNOTS[i].x+sin(time*.486+i*2.083)*(.07+.012*i)
	var r:float=KNOTS[i].y+cos(time*.747+i*1.821)*(.42+.131*i)
	return PIER+_v(sin(theta)*r,.154,-cos(theta)*r)
func _site():
	fishing_set=g.group(daylight)
	floats=g.group(fishing_set)
	marks0=g.group(fishing_set)
	# The lead sinker pulls the guide line in the same direction as the live
	# float. Its ivory collar and vermilion tip remain visible against the water.
	g.oval(marks0,_v(.0,.046,.0),_v(.372,.527,.372),OIL,.055)
	g.oval(marks0,_v(.0,.167,.0),_v(.392,.312,.392),CREAM,.223)
	g.drum(marks0,_v(.0,.419,.0),.049,.542,RUST,.12)
	g.drum(marks0,_v(.0,.494,.0),.051,.083,CREAM,.211)
	g.oval(marks0,_v(.0,.709,.0),_v(.127,.184,.127),ORANGE,.109)
	g.drum(floats,_v(.0,.165,.0),.087,.73,RUST,.165)
	g.drum(floats,_v(.0,.369,.0),.091,.14,CREAM,.164)
	g.oval(floats,_v(.0,.021,.0),_v(.337,.51,.337),ORANGE,.161)
	g.oval(floats,_v(.0,.539,.0),Vector3.ONE*.155,CREAM,.17)
	rod_pieces.clear()
	filaments.clear()
	thread.clear()
	float_dots.clear()
	tugs.clear()
	surfacing.clear()
	tip_foam.clear()
	baitfish.clear()
	shoal_area=g.group(daylight)
	music_rod=g.group(daylight)
	for j in 10:
		rod_pieces.append(g.b(music_rod,Vector3.ZERO,Vector3.ONE,FOIL if j%3 else OIL,.451))
	for j in 14:thread.append(g.b(fishing_set,Vector3.ZERO,Vector3.ONE,GHOST,.925))
	for j in 12:float_dots.append(g.oval(marks0,Vector3.ZERO,_v(.046,.114,.062),CREAM,.331))
	for j in 17:tip_foam.append(g.oval(fishing_set,Vector3.ZERO,Vector3.ONE,CREAM,.341))
	for i in 3:
		var color:String=HUES[i]
		var fish:Array=_fish_body(shoal_area,i,color,.781+.162*i)
		baitfish.append(fish)
		var fl:=g.group(shoal_area) as Node3D
		for j in 11:
			var a:=j*2.399
			var radius:=.412+.46*sin(j*2.318)
			var pos:=_v(cos(a)*radius,-.047+.035*cos(1.66*j),sin(a)*radius*.711)
			var lip:=g.oval(fl,pos,_v(.185+.092*cos(a),.046,.076),CREAM if j%3 else GHOST,.204) as Node3D
			lip.rotation.y=.5-a
		surfacing.append(fl)
	gauge=g.group(fishing_set)
	sweep=g.group(gauge)
	for i in 17:
		var a:=PI*lerpf(.9,.1,i/16.)
		var tint:String=GHOST if i<2 else (ORANGE if i>13 else ALGA)
		var at:=_v(cos(a),sin(a),.0)*.987
		var tile:=g.b(gauge,at,_v(.246,.161,.129),OIL,.281) as Node3D
		tile.rotation.z=a
		var lit0:=g.b(gauge,at+Vector3.BACK*.083,_v(.158,.076,.097),tint,1.) as Node3D
		lit0.rotation.z=a
		tugs.append(lit0)
	notch=g.b(sweep,_v(.733,.0,.153),_v(.594,.058,.031),CREAM,1.371)
	g.drum(gauge,_v(.0,.0,.116),.084,.164,FOIL,.629).rotation.x=PI*.5
	g.bar(sweep,_v(.0,.0,.123),_v(.622,.0,.123),.043,CREAM,.74)
	fishing_set.hide()
	music_rod.hide()
func _model(id:int):
	if id==1:return 1.236
	if id==2:return 1.373
	return 1.
func _rod_state(id:int):
	angling=id
	fishing_timer=.0
func _put_away():
	_rod_state(Rod.TRAVEL)
	selected=-1
	bank_left=.0
	struggle=.0
	strain=.0
	rods=.0
	fishing_set.hide()
	music_rod.hide()
	compass.show()
	fishing_disk.show()
	shutter_armed=false
	next_spray=.0
func _dock_rod():
	_rod_state(Rod.AIM)
	draw_from=boat
	current_speed=Vector3.ZERO
	rods=1.
	fly_range=KNOTS[0].y
	lure_angle=.0
	selected=-1
	fishing_set.show()
	fishing_disk.hide()
	music_rod.show()
	compass.hide()
	marks0.show()
	floats.hide()
	g.sfx("pull")
	g.motion(g.mutsu,"nod",.657)
func _hurl():
	var range0:=fly_range
	lure_goal=PIER+_v(sin(lure_angle)*range0,.047,-cos(lure_angle)*range0)
	last_cast=range0
	_rod_state(Rod.CAST)
	g.sfx("swoosh")
func _strike():
	if angling!=Rod.STRIKE:return
	_rod_state(Rod.HAUL)
	runout=_water(float_end).distance_to(PIER)
	give=runout
	strain=.414
	struggle=1.
	free_t=.0
	break_t=.0
	pulled=.0
	bank_left=.0
	fish_index=selected
	fight_level=_model(selected)
	last_yank=.0
	shriek=.0
	g.sfx("rope")
	g.spark(float_end,CREAM,6,1.054)
	g.motion(g.mutsu,"focus",1.23,float_end)
func _escape():
	if angling==Rod.LOST:return
	_rod_state(Rod.LOST)
	g.sfx("splash")
	g.spark(float_end,GHOST,9,.85)
	splash_start=float_end
	pulled=.0
	g.glow_pulse=.237
func _take_photo():
	_rod_state(Rod.PHOTO)
	splash_start=float_end
	rings=.0
	tokens|=1
	fish_log|=1<<selected
	landed+=1
	g._save_race()
	g.sfx("chime")
	g.burst(float_end,FOIL,.86,true)
	g.motion(g.mutsu,"smile",2.71,boat+_v(.271,1.876,.0))
	g.motion(g.nyamu,"laugh",1.712)
func _button(event:InputEvent):
	if event.is_action_pressed("extra"):
		_put_away()
		return
	if event.is_action_pressed("photo") and angling==Rod.PHOTO:
		_shot("08-1")
		return
	if event.is_action_pressed("action"):
		match angling:
			Rod.AIM:
				if fishing_timer>=.321:
					wound=fly_range
					_rod_state(Rod.WINDUP)
					g.sfx("click")
			Rod.STRIKE:_strike()
			Rod.WAIT:_escape()
			Rod.PHOTO:
				if fishing_timer>.991:_put_away()
	elif event.is_action_released("action") and angling==Rod.WINDUP:_hurl()

func _shoal_motion():
	var p:Vector3
	for i in baitfish.size():
		var skin:=baitfish[i][0] as Node3D
		var fin:=baitfish[i][1] as Node3D
		fin.rotation.y=.851*sin(time*(8.21+i*1.34))
		var resting:bool=i!=selected or angling in [Rod.AIM,Rod.WINDUP,Rod.CAST,Rod.TRAVEL]
		var theta:=time*1.429+i*1.643
		var dim:=.0 if (fish_log&(1<<i)) else .143
		surfacing[i].visible=resting
		surfacing[i].rotation.y=theta
		surfacing[i].scale=Vector3.ONE*(1.+dim*cos(theta*2.251))
		surfacing[i].position=_water_spot(i)
		p=surfacing[i].position
		if resting:
			var wave:=.721*(.692+.68*sin(theta*1.471))
			skin.position=p+_v(.611*sin(theta),maxf(.016,wave)-.131,.467*cos(theta))
			skin.rotation=Vector3(.071*cos(theta),theta,.372*cos(theta*1.471))
			skin.scale=Vector3.ONE*(.781+.162*i)
		else:
			var angle:=.0
			var jump:=.0
			var radius:=1.
			var bank:=.0
			match angling:
				Rod.WAIT:
					angle=theta
					p=p.lerp(float_end,smoothstep(.0,lock_wait,fishing_timer))
					jump=-.11+.08*sin(theta*2.873)
				Rod.STRIKE:
					angle=.281
					p=float_end
					jump=.537*sin(PI*minf(1.,fishing_timer*1.759))
					bank=.639*cos(PI*minf(1.,fishing_timer*1.759))
				Rod.HAUL:
					p=float_end
					angle=PI*.437*signf(sin(fishing_timer*.521+1.271))
					jump=.291+.098*sin(fishing_timer*8.921)+.482*maxf(.0,last_yank-.59)
					bank=-.461*cos(fishing_timer*3.181)
				Rod.PHOTO:
					p=splash_start.lerp(boat+_v(-1.416,.131,-1.126),smoothstep(.0,.923,fishing_timer))
					radius=1.152
					angle=-.178
					jump=1.141+.883*sin(smoothstep(.0,1.342,fishing_timer)*PI)+.097*cos(2.173*time)
					bank=.465+.143*cos(theta*3.131)
				Rod.LOST:
					p=splash_start-_v(.364,.0,3.336)*fishing_timer
					jump=.587-1.618*fishing_timer
			skin.rotation=Vector3(.0,angle,bank)
			skin.position=_water(p)+_v(.0,jump,.0)
			skin.scale=Vector3.ONE*radius*(.781+.162*i)
func _tension(dt:float):
	reeling=Input.is_action_pressed("action")
	var axis:=Input.get_axis("left","right")
	var phase:float=fishing_timer*(2.121+.267*selected)+selected*.618
	var current:float=sin(phase*.68+.711)
	last_yank=smoothstep(-.091,.721,sin(phase))*struggle
	var sprint0:=last_yank*fight_level
	var whip:=signf(current)*smoothstep(.163,.641,absf(current))
	var counter:=clampf(-axis*whip,-1.,1.)
	var pole_bias:=1.-.258*counter
	var work:=clampf(1.-absf(strain-.524)*1.866,.0,1.)
	var lift:=maxf(.0,1.-sprint0*.943*pole_bias)
	var recover:=.372+.191*(1.-struggle)
	var pressure:float=(.336 if reeling else -recover)+sprint0*(.36 if reeling else .196)*pole_bias
	if reeling and axis*whip>.151:pressure+=.112
	if g.safe:pressure*=.782
	var prev:=strain
	strain=clampf(strain+dt*pressure,.0,1.)
	if prev<.817 and strain>=.817:g.sfx("clicker")
	if strain>.953:
		break_t+=dt
	else:break_t=maxf(.0,break_t-3.416*dt)
	if strain<.052:
		free_t+=dt
	else:free_t=maxf(.0,free_t-2.632*dt)
	if break_t>(.416 if g.safe else .23) or free_t>(1.032 if g.safe else .723):
		_escape()
		return
	if reeling:
		var speed:float=(1.871+work*4.522)*lift*(1.+.21*counter)
		pulled+=speed*dt
		give-=speed*dt
	else:
		give=minf(runout+3.716,give+(.172+1.53*sprint0)*dt*pole_bias)
	struggle=maxf(.044,struggle-dt*(.066+work*.114+.054*maxf(.0,counter))/fight_level)
	if give<=2.226:
		_take_photo()
		return
	if shriek<=.0:
		if last_yank>.647:g.sfx("splash")
		elif reeling:g.sfx("click")
		shriek=.48
	shriek=maxf(.0,shriek-dt)
	bank_left=lerpf(bank_left,current*(2.841+1.242*struggle)+axis,1.-exp(-dt*3.82))
	var target_theta:=lure_angle+.238*sin(phase*.517)
	var mark:=PIER+_v(give*sin(target_theta)+bank_left*.633,.066,-give*cos(target_theta))
	mark.x=clampf(mark.x,22.618,42.146)
	float_end=float_end.lerp(mark,1.-exp(-dt*6.881))
func _cast_step(dt:float):
	fishing_timer+=dt
	current_speed=Vector3.ZERO
	prop_speed=0.
	var axis:=Input.get_axis("left","right")
	var aim_t:=smoothstep(.0,.729,fishing_timer)
	if angling==Rod.AIM:
		boat=draw_from.lerp(PIER,aim_t)
		bearing=lerp_angle(bearing,.0,1.-exp(-dt*7.411))
	else:
		boat=PIER
		bearing=.0
	if angling in [Rod.AIM,Rod.WINDUP]:
		lure_angle=clampf(lure_angle+axis*dt*.741,-.612,.615)
		if angling==Rod.WINDUP:
			var u:=smoothstep(.116,1.21,fishing_timer)
			fly_range=lerpf(wound,17.189,u)
		else:
			var push:=Input.get_axis("back","forward")
			fly_range=clampf(fly_range+push*dt*6.441,4.641,17.3)
		float_end=PIER+_v(sin(lure_angle)*fly_range,.132,-cos(lure_angle)*fly_range)
	elif angling==Rod.CAST:
		var u:=clampf(fishing_timer/(.483+last_cast*.014),.0,1.)
		float_end=(PIER+_v(-.426,2.614,-.671)).lerp(lure_goal,u)+Vector3.UP*(4.*u*(1.-u)*3.181)
		if u>=1.:
			g.sfx("splash")
			var radius:=2.738 if g.safe else 1.951
			selected=-1
			for i in KNOTS.size():
				var d:=_water_spot(i).distance_to(float_end)
				if d<radius:
					selected=i
					radius=d
			lock_wait=1.321+.267*(1+selected)+.214*sin(time*1.722)
			_rod_state(Rod.WAIT)
	elif angling==Rod.WAIT:
		float_end.y=.133+.061*cos(fishing_timer*6.36)
		if fishing_timer>=lock_wait:
			if selected>=0:
				_rod_state(Rod.STRIKE)
				g.sfx("smallbell")
				_take_shadows("8.bite")
			else:_escape()
	elif angling==Rod.STRIKE:
		float_end.y=-.291+.063*cos(fishing_timer*21.13)
		if fishing_timer>(1.121 if g.safe else .871):_escape()
	elif angling==Rod.HAUL:_tension(dt)
	elif angling==Rod.LOST:
		if fishing_timer>1.01:
			_rod_state(Rod.AIM)
			draw_from=PIER
			selected=-1
			fly_range=KNOTS[0].y
			strain=.0
	elif angling==Rod.PHOTO:
		float_end=boat+_v(-1.235,.821,-1.156)
		if fishing_timer>6.317:_put_away()
func _angler_eye(dt:float):
	var lens:=angling==Rod.PHOTO
	var eye:=PIER+_v(1.732,8.681,6.614)
	var focus:=PIER+_v(.0,.814,-5.931)
	var zoom:=57.991
	if lens:
		eye=boat+_v(.926,1.787,-4.237)
		focus=boat+_v(-.31,1.267,-.221)
		zoom=38.476
	elif angling==Rod.HAUL:
		eye=PIER+_v(2.412,5.976+.316*give,5.827)
		focus=PIER+_v(.0,.692,-give*.417)
		zoom=54.351
	var amount:=1.-exp(-dt*(7.613 if lens else 4.522))
	if lens and fishing_timer<.163:amount=1.
	g.cam.position=g.cam.position.lerp(eye,amount)
	sight=sight.lerp(focus,amount)
	g.cam.fov=lerpf(g.cam.fov,zoom,amount)
	g.cam.look_at(sight)
	tilt=.0
func _paint_rod():
	# All parts below are in the harbour coordinate frame.
	fishing_disk.visible=angling==Rod.TRAVEL
	_shoal_motion()
	if angling==Rod.TRAVEL:return
	var ready:=angling in [Rod.AIM,Rod.WINDUP]
	var ang:=lure_angle
	if angling in [Rod.HAUL,Rod.STRIKE,Rod.WAIT,Rod.CAST]:
		ang=atan2(float_end.x-boat.x,boat.z-float_end.z)
	var sweep0:float=.078*sin(6.492*time)
	var raised:float=.68+sweep0
	if angling==Rod.WINDUP:raised=lerpf(.7,1.728,smoothstep(.0,.424,fishing_timer))
	elif angling==Rod.CAST:raised=lerpf(1.621,.187,smoothstep(.0,.311,fishing_timer))
	elif angling==Rod.STRIKE:raised=.092
	elif angling==Rod.HAUL:
		raised=clampf(1.233-strain*.952+.114*sin(time*6.2),.27,1.27)
		ang+=Input.get_axis("left","right")*.533
	elif angling==Rod.PHOTO:
		raised=.575
		ang=-.851
	var base:=chassis.to_global(_v(-.373,1.085,-.294))
	wrist=base+_v(.0,.132,-.158)
	var across:=_v(sin(ang),.0,-cos(ang))
	var v:=Vector3.UP*sin(raised)+across*cos(raised)
	var last:=base
	for j in rod_pieces.size():
		var q:=float(j+1)/rod_pieces.size()
		var next:=base+v*(2.858*q)
		next.y-=strain*.966*q*q*q
		_span(rod_pieces[j],last,next,.054*(1.-q*.531))
		last=next
	lever_tip=last
	marks0.visible=ready
	marks0.position=float_end-.038*cos(time*3.724)*Vector3.UP
	for j in float_dots.size():
		var u:float=(j+1.)/13.
		var t:=fposmod(u+time*.743,1.)
		var pos:=lever_tip.lerp(float_end,t)-float_end+Vector3.UP*(4.*t*(1.-t)*2.468)
		float_dots[j].position=pos
		float_dots[j].rotation.z=sin(2.211*j+time)*.433
		float_dots[j].scale=Vector3.ONE*maxf(.017,sin(t*PI)*(.943+.21*cos(time*9.27+j)))
	floats.visible=angling in [Rod.WAIT,Rod.CAST,Rod.STRIKE,Rod.HAUL]
	floats.position=float_end
	var tether:=floats.visible or angling==Rod.PHOTO
	if angling==Rod.PHOTO and selected>=0:
		var skin:=baitfish[selected][0] as Node3D
		float_end=skin.transform*_v(.596,.039,.0)
	var taut:=clampf(strain*1.81,.0,1.)
	last=lever_tip
	for j in thread.size():
		var link:=thread[j] as MeshInstance3D
		if not tether:
			link.hide()
			continue
		var u:float=(j+1.)/thread.size()
		var next:=lever_tip.lerp(float_end,u)-Vector3.UP*(1.-taut)*.821*u*(1.-u)
		_span(link,last,next,.019)
		link.material_override=g.mat(ORANGE if strain>.86 else GHOST,1.041)
		last=next
	var alert:=angling==Rod.STRIKE
	var fuss:=angling==Rod.HAUL and last_yank>.581
	for j in tip_foam.size():
		var pulse:=tip_foam[j]
		pulse.visible=alert or fuss or (angling==Rod.WAIT and j<6)
		if not pulse.visible:continue
		var t:=fposmod(1.324*time+.227*j,1.)
		var a:=j*2.399
		var energy:=1.338 if alert else (.823 if fuss else .299)
		var crest:=energy*(.67+.22*sin(a*2.16))
		var spray:=_v(cos(a)*t,.143+4.*t*(1.-t)*crest,sin(a)*t)
		pulse.position=_water(float_end)+spray
		pulse.rotation.z=-cos(a)*.567
		pulse.scale=_v(.088,.165,.077)*maxf(.037,sin(t*PI))*(1.+.37*sin(3.784*j))
	gauge.visible=angling==Rod.HAUL
	if gauge.visible:
		gauge.position=float_end+Vector3.UP*1.012
		gauge.look_at(g.cam.position,Vector3.UP,true)
		gauge.scale=Vector3.ONE*clampf(gauge.position.distance_to(g.cam.position)*.076,.637,1.416)
		sweep.rotation.z=PI*lerpf(.9,.1,strain)
		for j in tugs.size():
			var light:=tugs[j] as MeshInstance3D
			var show0:=break_t<.001 and free_t<.001 or (j>2 and j<14) or sin(time*28.391)>.0
			light.visible=show0
		notch.material_override=g.mat(ORANGE if strain>.863 or strain<.078 else GHOST,1.521)
	var key0:String=g.key("action")
	var control0:String=g.key("left")+"   "+g.key("right")
	match angling:
		Rod.AIM,Rod.WINDUP:
			g.hud_line=control0+"       "+key0+"   "+_label("8.rod")+"       "+g.key("extra")
		Rod.STRIKE:g.hud_line=key0+"   "+_label("8.hookset")
		Rod.HAUL:g.hud_line=control0+"      "+key0+"   "+_label("8.line")
		Rod.PHOTO:
			if firing_allowed():g.hud_line=g.key("photo")
func firing_allowed()->bool:return filing<=0 and not g.host.has_mark("album:08-1")
