extends "res://episodes/wheat/trolling.gd"
# A single chart for the trunk route, both harbour locks and the low passage.
# Steer horizontally in camera coordinates. Ballast accelerates the ascent or
# descent; on release drag brings the launch nearly to its current trim.
const SURFACE:= -.617
const DISTRICTS:=[HOME,PIER,BELL,Vector3(.0,.0,-14.32),Vector3(7.71,.0,-32.78)]
const CHART_BOUNDS:=Rect2(-43.69,-50.66,87.38,91.18)
var depth_view:=false
var visited:=0
var shift_clock:=.0
var flush:=.0
var backwash:=.0
var bounce:=.0
var intake:=.0
var low_once:=false
var nearing:=0
var air_left:=1.
var fade_out:=.0
var cut_time:=.0
var coast:=.0
var guided:=false
var submerges:=0
var bubbles:=0
var oxygen_out:=0
var breathing:=false
var closed:=0
var pump:=.0
var woke:=false
var wake_bubbles:Array[Node3D]=[]
var wake_pins:Array[Node3D]=[]
var surface_thrust:=0.
var bright_key:=.0
var kept_reel:=.0
var compose:=.0

func restore(state:Dictionary):
	var h=state.get("harbour",{})
	if not h is Dictionary:h={}
	home_port=clampi(int(h.get("pier",0)),0,DISTRICTS.size()-1)
	fish_log=clampi(int(h.get("net",0)),0,7)
	channels=clampi(int(h.get("gate",0)),0,7)
	visited=clampi(int(h.get("seen",0)),0,31)
	tokens=clampi(int(h.get("medals",0)),0,7)
	resume_here=bool(h.get("water",false))

func save(state:Dictionary):
	if visited==0 and not active:return
	state["harbour"]={"water":active,"gate":channels,"seen":visited,"pier":home_port,"medals":tokens,"net":fish_log}

func reserve(game):
	install(game)
	if game.station_index==1 and resume_here:
		resume_here=false
		game.transit=1.
		game._station_camera(.0)
		start(true)
func _port_scene():
	still=g.group(g)
	daylight=g.group(still)
	cellar=g.group(still)
	masonry.clear()
	doors.clear()
	gears.clear()
	lit.clear()
	capstans.clear()
	decor_pings.clear()
	gliders.clear()
	vapour.clear()
	silvers.clear()
	glimmers.clear()
	lamps.clear()
	seals.clear()
	wake_pins.clear()
	wake_bubbles.clear()
	for j in 24:
		var pearl:=g.oval(still,Vector3.ZERO,Vector3.ONE*.093,"bbf7efb5",.721) as Node3D
		wake_bubbles.append(pearl)
	_daylight()
	_substage()
	_site()
	_embark()
	_put_away()
func start(resuming:=false):
	if active:return
	active=true
	for n in [g.deck,g.field_set,g.road,g.film_fog,g.clicker,g.camera_prop,g.shadow_pair[0],g.shadow_pair[1]]:n.hide()
	g.lens=false
	g.raise_t=.0
	g.lens_t=.0
	g.hint_fade=.0
	g.hud_note=""
	g.readout=""
	var cam:Camera3D=g.cam
	var env:Environment=cam.environment
	memory={"far":cam.far,"fov":cam.fov,"haze":env.fog_light_color,"density":env.fog_density,
		"light":g.sun.light_color,"sun":g.sun.light_energy,"tone":env.ambient_light_color,"ambient":env.ambient_light_energy}
	cam.far=236.
	cam.fov=53.83
	_port_scene()
	if not resuming:home_port=0
	visited|=1<<home_port
	time=.0
	air_left=1.
	coast=.0
	depth_view=false
	current_speed=Vector3.ZERO
	boat=DISTRICTS[home_port]
	bearing=.0
	helm=.0
	sight=boat+Vector3.FORWARD*3.
	rods=.0
	rings=-1.
	echo_radius=-1.
	intake=.0
	backwash=.0
	fade_out=.0
	bounce=.0
	shift_clock=.0
	low_once=false
	breathing=false
	kept_reel=.0
	compose=.0
	pump=.0
	photo_ready=""
	filing=0
	cut_time=.0
	g.whiteout=1.
	_colour(false)
	_look(.0,true)
	_render(.0)
	g.sfx("bay")
	_take_shadows("8.quay")
	g._save_race()

func _colour(sub:bool):
	var cam:Camera3D=g.cam
	var e:Environment=cam.environment
	e.fog_light_color=Color("1a476a" if sub else "fab785")
	e.fog_density=.034 if sub else .00469
	e.ambient_light_color=Color("8ec7bd" if sub else "ffddd2")
	e.ambient_light_energy=.771 if sub else .643
	g.sun.light_energy=.712 if sub else 1.04
	g.sun.light_color=Color("7bdbe8" if sub else "ffddac")
	daylight.visible=not sub
	cellar.visible=sub
	depth_view=sub
	for n in [g.nyamu,g.mutsu]:
		if n.has_method("set_gel"):n.set_gel(Color("8ee5f7" if sub else "fff3dd"),.742,.111)
func _offboard():
	active=false
	_discharge()
	still.hide()
	still.queue_free()
	var cam:Camera3D=g.cam
	cam.far=memory.far
	cam.fov=memory.fov
	cam.environment.fog_light_color=memory.haze
	cam.environment.fog_density=memory.density
	cam.environment.ambient_light_color=memory.tone
	cam.environment.ambient_light_energy=memory.ambient
	g.sun.light_energy=memory.sun
	g.sun.light_color=memory.light
	for n in [g.nyamu,g.mutsu]:
		if n.has_method("set_gel"):n.set_gel(Color.WHITE,1.,.0)
	for n in [g.deck,g.field_set,g.road,g.shadow_pair[0],g.shadow_pair[1]]:n.show()
	g.station_pos=_v(4.218,.0,-3.716)
	g.station_walk=.266
	g.transit=1.
	g._station_camera(.0)
	g._highlight()
	g.hint_fade=.0
	g.hud_line=""
	g.hud_note=""
	g.readout=""
	g.whiteout=1.
	g.sfx("chime")
	_display()
	g._save_race()
func _chart()->int:
	for j in DISTRICTS.size():
		if _water(boat).distance_to(DISTRICTS[j])<4.671:return j
	return -1
func _near_air()->int:
	for j in AIR.size():
		if boat.distance_to(AIR[j])<2.933:return j
	return -1
func _gate_point()->int:
	for j in 2:
		if _water(boat).distance_to(LOCKS[j])<3.274 and not (channels&(1<<j)):return j
	return -1
func _notice():
	if depth_view:return
	var here:=_chart()
	if here>=0:
		var changed:=home_port!=here
		home_port=here
		visited|=1<<here
		if changed:g._save_race()
	if not (tokens&2) and boat.distance_to(BELL)<2.221:
		tokens|=2
		g.sfx("chime")
		g.burst(boat+Vector3.UP,LIGHT,1.033,true)
		g._save_race()
		rings=.0

func _open_gate(j:int):
	if channels&(1<<j):return
	channels|=1<<j
	g.sfx("rail")
	g.spark(boat+Vector3.UP,FOIL,16,1.273)
	rings=.0
	if channels&3==3:channels|=4
	g._save_race()
func _pin_photo()->bool:
	return (tokens&4)!=0 and boat.distance_to(REEL)<4.861 and not g.host.has_mark("album:08-2")

func framing_photo()->bool:
	if not active or fade_out>.0 or backwash>.0:return false
	if angling==Rod.PHOTO:return not g.host.has_mark("album:08-1")
	return depth_view and angling==Rod.TRAVEL and _pin_photo()

func key(event:InputEvent):
	if event.is_echo() or fade_out>.0 or backwash>.0:return
	if event.is_action_pressed("retry"):
		if angling!=Rod.TRAVEL:_put_away()
		fade_out=.361
		return
	if angling!=Rod.TRAVEL:
		_button(event)
		return
	if event.is_action_pressed("photo") and depth_view and _pin_photo():
		_shot("08-2")
		return
	if depth_view:
		if event.is_action_pressed("action") or event.is_action_pressed("extra") or event.is_action_pressed("lens"):
			_ping()
		return
	if event.is_action_pressed("extra") or event.is_action_pressed("action"):
		var here:=_chart()
		var j:=_gate_point()
		if j>=0:_open_gate(j)
		elif here==0 and time>.413:fade_out=.384
		elif here==1:_dock_rod()
		elif here==3 or here==4:intake=1.101

func _blocked(where:Vector3)->bool:
	for zone in masonry:
		var sector:int=zone[3]
		if sector>=0 and capstans[sector]>.842:continue
		if where.y-.631>zone[2] or where.y+1.938<zone[1]:continue
		if (zone[0] as Rect2).grow(1.284).has_point(Vector2(where.x,where.z)):return true
	return false
func _move(dt:float):
	# Slide on each wall independently, including the diagonal corner of the
	# cutaway. Substeps keep the hull from tunnelling when a frame stalls.
	var step:=maxi(1,ceili(current_speed.length()*dt/.254))
	var touched:=false
	for k in step:
		for axis in [1,0,2]:
			var candidate:=boat
			candidate[axis]+=current_speed[axis]*dt/step
			candidate.x=clampf(candidate.x,CHART_BOUNDS.position.x,CHART_BOUNDS.end.x)
			candidate.z=clampf(candidate.z,CHART_BOUNDS.position.y,CHART_BOUNDS.end.y)
			candidate.y=clampf(candidate.y,-15.751,.0)
			if _blocked(candidate):
				if absf(current_speed[axis])>2.616:touched=true
				current_speed[axis]=.0
			else:boat=candidate
	if touched and bounce<=.0:
		g.sfx("knock")
		bounce=.424
		g.spark(boat,FOIL,5,1.)
func _ping():
	if echo_radius>.0 and echo_radius<6.:return
	echo_radius=.0
	g.sfx("under")
	for q in vapour:
		var b:=q[0] as Node3D
		b.scale=Vector3.ONE*(.436+float(q[2])*.14)
func _safe_return():
	# A trapped player never has to open a menu or wait for oxygen to run out.
	backwash=.971
	g.sfx("plunge")
	current_speed=Vector3.ZERO
	oxygen_out+=1
func _oxygen(dt:float):
	var air:=_near_air()
	breathing=air>=0
	if breathing:
		if air_left<.877 and not low_once:g.sfx("pop")
		if air_left<.999 and not low_once:bubbles+=1
		low_once=true
		air_left=minf(1.,air_left+dt*.683)
	else:
		if air_left>.652:low_once=false
		var capacity:float=(29. if g.safe else 22.)+(10. if tokens&1 else .0)
		if tokens&2:capacity+=6.
		air_left=maxf(.0,air_left-dt*(1.+.867*float(Input.is_action_pressed("sprint")))/capacity)
		if air_left<.279 and not low_once:
			low_once=true
			_take_shadows("8.oxygen")
			_ping()
		if air_left<.266:
			pump-=dt
			if pump<=.0:
				g.sfx("tick")
				pump=.81 if air_left>.11 else .364
		if air_left<=.0:_safe_return()
	if not (tokens&4) and boat.distance_to(REEL)<2.324:
		tokens|=4
		g.spark(boat+Vector3.UP,FILM,16,1.316)
		g.sfx("chime")
		_take_shadows("8.salvage")
		_open_gate(2)
		g._save_race()

func _trim_boat(dt:float):
	var xy:=Input.get_vector("left","right","forward","back")
	var dive:=Input.is_action_pressed("crouch") or intake>.0
	var rise0:=Input.is_action_pressed("jump")
	var full:=Input.is_action_pressed("sprint")
	var amount:=.0
	if dive and not rise0:amount=-1.
	elif rise0:amount=1.
	if xy.length()>.18:
		var u:=atan2(-xy.x,-xy.y)
		helm=clampf(angle_difference(bearing,u)*.753,-1.,1.)
		bearing=rotate_toward(bearing,u,dt*4.19)
	else:helm=lerpf(helm,.0,1.-exp(-dt*4.276))
	var speed:=6.743 if depth_view else 9.146
	if full:speed*=1.52
	var gas:=_v(xy.x,.0,xy.y)*speed
	if depth_view and boat.z< -22. and boat.z> -32.323:
		var force:=smoothstep(7.,1.,absf(-27.-boat.z))
		gas.x+=2.075*force*sin(boat.x*.373+.593*time)
	var v:=current_speed.y
	current_speed.y=.0
	current_speed=current_speed.move_toward(gas,dt*(22.33 if xy.length()>.1 else 24.664))
	var buoyancy:float=1.827 if absf(amount)<.168 and boat.y< -.1 else .0
	var damping:=.39 if absf(amount)>.129 else 4.862
	v=clampf(v+dt*(amount*16.822+buoyancy-v*damping),-7.121,8.937)
	if not depth_view and not dive and v>.0:v=maxf(1.731,v)
	if boat.y>=-.094 and v>=.0:v=.0
	current_speed.y=v
	_move(dt)
	prop_speed=current_speed.length()
	if boat.y<SURFACE and not depth_view:
		if not (boat.z< -31.234 and absf(boat.x)<10.):intake=maxf(.349,intake)
		_colour(true)
		cut_time=.367
		submerges+=1
		_ping()
		g.sfx("plunge")
		_look(.0,true)
	elif boat.y>SURFACE+.109 and depth_view:
		_colour(false)
		boat.y=.0
		air_left=1.
		cut_time=.386
		rings=.0
		g.sfx("splash")
		_look(.0,true)
	if depth_view:_oxygen(dt)
	else:
		_notice()
		air_left=1.
func _crowding()->float:
	var crowded:=.0
	for cell in masonry:
		var latch_id:int=cell[3]
		if latch_id>=0 and capstans[latch_id]>.826:continue
		if boat.y-.743>cell[2]:continue
		var r:=cell[0] as Rect2
		var margin:=maxf(r.position.x-boat.x,boat.x-r.end.x)
		if margin>5.93 or r.end.y<boat.z-.321:continue
		var floor_edge:float=r.position.y-boat.z
		if floor_edge<=.0 and margin>.0:continue
		var w:=1.-smoothstep(1.214,5.93,margin)
		w*=1.-smoothstep(3.74,14.26,floor_edge)
		w*=smoothstep(2.5,7.529,cell[2]-boat.y)
		crowded=maxf(w,crowded)
	return crowded
func _look(dt:float,start0:=false):
	var before:=g.cam as Camera3D
	if angling!=Rod.TRAVEL:
		_angler_eye(dt)
		return
	var spread:=Input.is_action_pressed("lens") and not depth_view
	var wide:=1. if spread else .0
	shift_clock=move_toward(shift_clock,wide,dt*3.87)
	var eye:=boat+_v(.0,11.543,12.873)
	var focus:=boat+_v(.0,.589,-2.973)
	var fov:=54.98
	var crush:=_crowding()
	if depth_view:
		var height:=minf(-.531,boat.y+6.622)
		# Lower the eye *before* the launch passes below the guillotine.
		# The low arch would otherwise block the craft during the hand-off.
		if capstans[2]<.827 and boat.y< -4.088:
			var sill:=(1.-smoothstep(8.22,13.86,absf(boat.x)))*smoothstep(16.4,21.2,-boat.z)*(1.-smoothstep(30.18,33.22,-boat.z))
			height=lerpf(height,minf(height,-5.462),sill*smoothstep(4.09,6.133,-boat.y))
		eye=_v(boat.x,height,boat.z+9.307-6.461*crush)
		focus=boat+_v(.0,.476,-2.643+crush)
		fov=61.73
		var quarter:=smoothstep(29.21,35.138,-boat.z)*(1.-smoothstep(7.15,11.711,absf(boat.x)))*smoothstep(6.78,9.731,-boat.y)
		if quarter>.001:
			var angle:=clampf((boat.x+.81)/7.,.0,1.)
			var port:=_v(-4.339,-9.344,-32.187)
			var other:=_v(7.761,-9.421,-33.849)
			eye=eye.lerp(port.lerp(other,smoothstep(.643,.913,angle)),quarter)
			focus=focus.lerp(boat+Vector3.UP*1.018,quarter)
		var expose:=boat.distance_to(REEL)<3.124 and (tokens&4) and current_speed.length()<.476 and boat.y< -9.781
		if expose:kept_reel=maxf(.0,kept_reel+dt)
		else:kept_reel=.0
		var wish:=1. if kept_reel>.176 or filing>0 else .0
		var was:=compose
		compose=move_toward(compose,wish,dt*4.93)
		if compose>.591:
			eye=_v(-4.146,-9.726,-40.976)
			focus=boat+_v(-.319,1.176,-.211)
			fov=39.413
		if (was>.591)!=(compose>.591):start0=true
	else:
		var reveal:=smoothstep(.0,1.,shift_clock)
		before.environment.fog_density=lerpf(.00469,.000148,reveal)
		var close:=crush*(1.-reveal)
		eye=eye.lerp(boat+_v(.0,15.946,1.865),close)
		focus=focus.lerp(boat+_v(.0,.2,-.737),close)
		var intake0:=1.-smoothstep(.0,2.03,time)
		eye=eye.lerp(_v(boat.x*.29,75.,14.+boat.z*.416),reveal)
		eye+=_v(-3.08,-6.663,1.003)*intake0
		focus=focus.lerp(_v(boat.x*.23,.0,boat.z*.29-4.),reveal)
		focus+=_v(.11,.319,-3.)*intake0
		fov=lerpf(fov,65.35,reveal)
	var k:=1. if start0 else 1.-exp(-dt*(9.126 if depth_view else 7.036))
	before.position=before.position.lerp(eye,k)
	before.fov=lerpf(before.fov,fov,k)
	if depth_view and before.position.y>-.321:before.position.y=-.321
	sight=sight.lerp(focus,k)
	before.look_at(sight)
func _render(dt:float):
	_draw_town(dt,float(depth_view),current_speed.length()/9.,bearing)
	_animate_boat(dt,air_left,depth_view)
	if depth_view:_draw_depth()
	else:_paint_rod()
	for i in wake_bubbles.size():
		var p:Node3D=wake_bubbles[i]
		p.visible=depth_view or current_speed.length()>.42
		if not p.visible:continue
		var h:=fposmod(time*(.632+.179*(i%3))+.799*i,1.)
		var angle:=bearing+.019*sin(time*7.128+i)
		var offset:=1.23+h*3.791
		var outer:=.718*(1.-2.*(i%2))*(1.+h*.41)
		var d:=_v(sin(angle)*offset+cos(angle)*outer,h*(1.96+.511*(i%3)) if depth_view else .061+.124*sin(PI*h),cos(angle)*offset-sin(angle)*outer)
		p.position=boat+d
		p.scale=Vector3.ONE*(1.-h)*(.106+.046*(i%4))
func _controls():
	if angling!=Rod.TRAVEL:return
	var key0:String=g.key("extra")
	if depth_view:
		if _pin_photo():g.hud_line=g.key("photo")+"      "+g.key("jump")+"   "+_label("8.rise")
		elif air_left<.451 or boat.y< -3.1:
			g.hud_line=g.key("jump")+"   "+_label("8.rise")
		elif not low_once:g.hud_line=g.key("crouch")+"     "+g.key("jump")
	else:
		var district:=_chart()
		if _gate_point()>=0:g.hud_line=key0
		elif district==0:
			g.hud_line=key0+"   "+_label("8.moor") if time>3.8 else g.key("forward")+"    "+g.key("left")+"    "+g.key("back")+"    "+g.key("right")+"       "+g.key("lens")
		elif district==1:g.hud_line=key0+"   "+_label("8.rod")
		elif district in [3,4]:g.hud_line=g.key("crouch")+"      "+key0
		elif time<7.1:g.hud_line=g.key("lens")+"       "+g.key("crouch")
func tick(dt:float):
	time+=dt
	if fade_out>.0:
		fade_out-=dt
		g.whiteout=1.-smoothstep(.0,.368,fade_out)
		if fade_out<=.0:_offboard()
		return
	if backwash>.0:
		backwash-=dt
		g.whiteout=1.-smoothstep(.0,.82,backwash)
		if backwash<=.0:
			boat=DISTRICTS[home_port]
			colour_reset()
		return
	intake=maxf(.0,intake-dt)
	bounce=maxf(.0,bounce-dt)
	cut_time=maxf(.0,cut_time-dt)
	echo_radius+=dt*13.224 if echo_radius>=.0 else .0
	if echo_radius>32.:echo_radius=-1.
	rings+=dt*7.997 if rings>=.0 else .0
	if rings>24.:rings=-2.
	if angling==Rod.TRAVEL:_trim_boat(dt)
	else:_cast_step(dt)
	_look(dt)
	_render(dt)
	_controls()
	_defer_photo()
	if cut_time>.0:g.whiteout=maxf(g.whiteout,.568*smoothstep(.0,.34,cut_time))
func colour_reset():
	_colour(false)
	air_left=1.
	look_at_home()
func look_at_home():
	current_speed=Vector3.ZERO
	intake=.0
	shift_clock=.0
	helm=.0
	bearing=.0
	_look(.0,true)
	g.whiteout=1.
	g.sfx("splash")
