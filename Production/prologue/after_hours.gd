extends "res://prologue/atelier.gd"
const Exposure=preload("res://set/lighting.gd")
const Campus=preload("res://prologue/campus/pigment.gd")
# One breaker, three changes in behaviour. Once down it never warms up on a retry.
const DESK=Vector3(-2.57,1.8,15.)
const HEIGHT=1.80
var s
var vigil
var tape=preload("res://prologue/rewind_track.gd").new()
var duck_cut=preload("res://prologue/duck_cut.gd").new()
var bookmark=preload("res://prologue/school_bookmark.gd").new()
var court
var hand
var wicket
var field
var blackout:=false
var dimmed:=false
var elapsed:=0.
var since:=-1.
var night
var ghost
var visor
var step_ghost:=0.
var stride_prev:=.0
var ahead:=.0
var old:Vector3
var direction:=Vector3.BACK
var coast:=0.
var running:=0.
var pause_time:=.0
var witnessed:=false
var noticed:=false
var onward:=false
var lights:=[]
var emissive:={}
var lamps:=[]
var floors:=[]
var actors:=[]
var beamlight:SpotLight3D
var fringe:SpotLight3D
var mobile_light
var panel_tint
var wandering
var pale
var sound_at
var focus_point:=Vector3.ZERO
var echo_list:=[]
var taps:=0
var tapped:=-1.
var chirp:=0.
var room_sound:=false
var shock:=0.
var running_score:=false
var wait_music:=.0
var tracker:=0.
var heart_length:=.9
var heart_deadline:=.0
var heart_zero:=.0
var dropout:=.0
var stored_chase:=0
var awoke:=false
var cold_wall
var wax
var old_fov:=72.
var under:=false
var fold_cool:=0.
var day_spot:OmniLight3D
var gate_phase:=0.
var first_stop:=false
var second_stop:=false
var date=0.
var last_weather:=-1.
var timer:=0.
var roll:=0.
var roll_timer:=0.
func begin(game):
	g=game
	s=g.school
	g.cam.far=193.
	g.cam.cull_mask&=~(1<<17)
	court=preload("res://prologue/academy.gd").new()
	add_child(court)
	await preload("res://set/reel_stock.gd").next_frame(74.0/100.)
	await court.setup(g)
	await preload("res://set/reel_stock.gd").next_frame(79.0/100.)
	var grove=group(court,Vector3.ZERO,"Atrium")
	for p in [Vector3(-27.53,1.797,14.509),Vector3(-34.804,1.803,9.74),Vector3(-20.331,1.79,23.061),Vector3(-32.51,1.787,26.81),Vector3(-21.057,1.791,1.897)]:
		court.slopes.bloom(group(grove,p),1.116 if p.z<16. else 1.276)
		var stem=group(s,p)
		wall(stem,Vector3(.0,.773,.0),Vector3(.4,1.537,.436))
	batch(grove)
	night=group(self,Vector3.ZERO,"AfterHours")
	night.hide()
	await preload("res://set/reel_stock.gd").next_frame(81.0/100.)
	_night_set()
	_flashlight()
	day_spot=light(self,Vector3(-1.6,5.,12.93),"ffe1aa",1.64,9.4)
	cold_wall=group(night,Vector3(0,HEIGHT,9.415))
	for j in 15:
		var b=box(cold_wall,Vector3(0,j*.326+.154,0),Vector3(8.,.321,.085),"263f47")
		b.material_override=Campus.varnish("ruin")
		b.rotation.x=-.11
	box(cold_wall,Vector3(0,.29,-.047),Vector3(7.98,.159,.113),"774444")
	wall(cold_wall,Vector3(0,2.27,0),Vector3(8.,4.66,.12))
	g.active(cold_wall,false)
	await preload("res://set/reel_stock.gd").next_frame(84.0/100.)
	_wet()
	await preload("res://set/reel_stock.gd").next_frame(86.0/100.)
	wardrobe()
	intro.fit(self)
	vigil=preload("res://prologue/night_school.gd").new()
	night.add_child(vigil)
	vigil.fit(self)
	g.active(vigil,false)
	await preload("res://set/reel_stock.gd").next_frame(88.0/100.)
	_day()
	Exposure.zone(court,Vector3(-23.1,4.81,14.72),Vector3(35.4,9.7,36.),false,.48,Vector3(-1.49,-.87,-.74))
	Exposure.zone(court,Vector3(.0,3.83,14.96),Vector3(8.14,4.57,11.84),true,.651,Vector3(.21,-.282,-1.114))
	Exposure.zone(court,Vector3(.0,3.914,28.4),Vector3(8.14,4.714,15.34),true,.57,Vector3(.37,-.198,.773))
func _day():
	g.env.set_meta("blackout",false)
	day_spot.shadow_enabled=true
	day_spot.shadow_bias=.031
	day_spot.shadow_normal_bias=.451
	day_spot.shadow_opacity=.673
	day_spot.light_size=.17
	day_spot.distance_fade_enabled=true
	day_spot.distance_fade_begin=18.
	day_spot.distance_fade_shadow=12.
	day_spot.distance_fade_length=6.
	s.sun.light_angular_distance=.572
	s.sun.shadow_normal_bias=.627
	g.env.tonemap_exposure=1.221
	g.env.ambient_light_color=Color("94c7ff")
	g.env.ambient_light_energy=.73
	g.env.background_color=Color("b6e8fb")
	g.env.glow_intensity=.39
	g.env.glow_hdr_threshold=1.354
	g.env.fog_enabled=true
	g.env.ssao_enabled=true
	g.env.ssao_detail=1.476
	g.env.ssao_intensity=2.072
	g.env.ssao_radius=.57
	g.env.ssao_light_affect=.422
	g.env.volumetric_fog_enabled=g.controls.prefs.quality>0
	g.env.volumetric_fog_density=.0016
	g.env.volumetric_fog_albedo=Color("ffd7df")
	g.env.volumetric_fog_ambient_inject=.134
	g.env.volumetric_fog_length=38.
	g.env.volumetric_fog_anisotropy=.373
	g.env.fog_light_color=Color("b9deef")
	g.env.fog_light_energy=.876
	g.env.fog_density=.0023
	g.env.fog_aerial_perspective=.1
func _flashlight():
	for i in 2:
		var cone:=SpotLight3D.new()
		g.cam.add_child(cone)
		cone.spot_angle=18.37 if i==0 else 44.08
		cone.spot_range=14.3 if i==0 else 8.1
		cone.spot_angle_attenuation=2.35 if i==0 else 1.72
		cone.spot_attenuation=1.37 if i==0 else .94
		cone.light_color=Color("cfeae7" if i==0 else "a7c7cf")
		cone.shadow_enabled=i==0
		cone.shadow_normal_bias=1.43
		cone.shadow_bias=.024
		cone.light_energy=.0
		cone.light_cull_mask=1 if i==0 else (1|(1<<11))
		cone.visible=false
		cone.position=Vector3(.083,-.06,-.186)
		cone.rotation=Vector3(.026,.041,0.)
		if not i:beamlight=cone
		else:fringe=cone
	hand=preload("res://prologue/holding.gd").new()
	add_child(hand)
	hand.begin(g)
	hand.disable_feed()
	# Strip the ordinary phone glyph. This display samples the current
	# opaque pass without rendering another camera or a recursive feed.
	hand.glass.get_child(-1).hide()
	panel_tint=ShaderMaterial.new()
	panel_tint.shader=preload("res://prologue/campus/low_light.gdshader")
	hand.slate.material_override=panel_tint
	hand.subject.set_gel(Color("5d9bb5"),.066)
	hand.hands.hide()
	hand.hands.process_mode=Node.PROCESS_MODE_DISABLED
	motes=GPUParticles3D.new()
	g.cam.add_child(motes)
	motes.name="ChalkInTheAir"
	motes.position=Vector3(.231,-.143,-2.599)
	motes.amount=251
	motes.lifetime=2.364
	motes.preprocess=.21
	motes.local_coords=false
	motes.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	motes.visibility_aabb=AABB(Vector3(-5.09,-4.,-8.),Vector3(10.18,8.,13.))
	motes.emitting=false
	motes.visible=false
	var wind=ParticleProcessMaterial.new()
	wind.emission_shape=ParticleProcessMaterial.EMISSION_SHAPE_BOX
	wind.emission_box_extents=Vector3(1.63,1.104,2.01)
	wind.gravity=Vector3(-.032,-.041,.033)
	wind.direction=Vector3(.051,-.127,.124)
	wind.spread=168.
	wind.scale_min=.392
	wind.scale_max=1.167
	wind.initial_velocity_min=.019
	wind.initial_velocity_max=.122
	motes.process_material=wind
	var flake=QuadMesh.new()
	flake.size=Vector2(.0048,.0048)
	var fluence=StandardMaterial3D.new()
	fluence.albedo_color=Color(.762,.973,.944,.387)
	fluence.roughness=1.
	fluence.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	fluence.billboard_mode=BaseMaterial3D.BILLBOARD_ENABLED
	fluence.cull_mode=BaseMaterial3D.CULL_DISABLED
	flake.material=fluence
	motes.draw_pass_1=flake

var motes:GPUParticles3D
func _night_set():
	# The windows face left when advancing in +Z. A second bay behind them
	# duplicates the opposing jambs and receives the actor's delayed pose.
	var out=group(night)
	for k in 5:
		luminaire(11.48+4.86*k,(-1. if k%2 else 1.)*.53)
	for x in [-1.,1.]:
		for h in [3.78,3.96,4.09]:
			beam(out,Vector3(x*3.46,HEIGHT+h,9.5),Vector3(x*3.46,HEIGHT+h,36.102),.031,"355050")
		for j in 9:
			var z=10.29+j*2.764
			beam(out,Vector3(x*3.46,HEIGHT+3.74,z),Vector3(x*3.46,HEIGHT+4.79,z),.017,"382c35")
			box(out,Vector3(x*3.46,HEIGHT+3.704,z),Vector3(.168,.048,.116),"475359")
	# Opaque end-stop behind gauze. Parallax comes from the duplicate aisle, not a screen copy.
	for side in [-1.,1.]:
		for j in 5:
			var z=11.41+4.83*j
			if side<0 and (j<1 or j==4):continue
			if (side<0. and j>=2) or (side>0. and j in [1,2,3]):continue
			var pane=panel(out,Vector3(side*3.969,HEIGHT+2.411,z),Vector2(4.804,2.7),preload("res://prologue/diopter.gdshader"),{"tilt":side})
			pane.rotation.y=-side*PI*.5
			pane.transparency=.0
			for off in [-2.28,-.972,.973]:
				box(out,Vector3(side*3.886,HEIGHT+2.394,z+off),Vector3(.062,2.84,.044),"4a6669")
			box(out,Vector3(side*3.757,HEIGHT+1.176,z),Vector3(.08,.041,4.82),"8a715a")
	box(out,Vector3(8.,HEIGHT-.124,12.557),Vector3(8.11,.24,7.83),"142e38")
	box(out,Vector3(8.,HEIGHT+4.28,12.557),Vector3(8.11,.18,7.83),"1c4842")
	for i in 2:
		var z=9.32+i*2.82
		box(out,Vector3(10.82,HEIGHT+1.54,z),Vector3(.078,3.081,.237),"5a7a80")
		box(out,Vector3(10.91,HEIGHT+2.31,z+1.226),Vector3(.08,1.79,2.21),"294a57",false,.072)
		for j in 4:
			box(out,Vector3(10.82,HEIGHT+2.21,z+j*.494+.43),Vector3(.06,2.31,.043),"101e2c")
		for j in 4:
			box(out,Vector3(10.81,HEIGHT+1.71+j*.36,z+1.156),Vector3(.047,.03,2.395),"315560")
		if i%2==0:
			box(out,Vector3(7.88,HEIGHT+4.086,z),Vector3(2.206,.041,.053),"bbfff9",false,.239)
			beam(out,Vector3(8.,HEIGHT+4.,z),Vector3(8.,HEIGHT+3.02,z-.51),.027,"2e4449")
	ghost=body(night,"nyamu",Vector3(7.72,HEIGHT,12.),.0)
	glass_scale=ghost.scale
	ghost.set_gel(Color("63a8af"),.123)
	ghost.hide()
	
	# A matching pair of wooden desks. Half a beat after touching one, the other moves.
	wax=group(night,Vector3(2.382,HEIGHT,15.492),"EmptyDesk")
	s._furniture(wax,Vector3.ZERO,true)
	sound_at=group(wax,Vector3(0,.86,.0),"Resonance")
	g.hot(sound_at,Vector3.ZERO,.429,_tap,2.8)
	beam(out,Vector3(2.535,HEIGHT+.95,15.265),Vector3(2.36,HEIGHT+.907,15.628),.016,"efa15d")
	wandering=group(night,Vector3(-2.44,HEIGHT+1.39,14.57))
	g.hot(wandering,Vector3(-.313,-.25,-.013),.205,_tap,2.67)
	pale=box(wax,Vector3(-.206,.936,-.155),Vector3(.214,.024,.293),"d3d5b7")
	pale.rotation.y=.17
	for i in 5:box(pale,Vector3(-.041,.012,-.082+i*.036),Vector3(.105,.002,.005),"596365")
	light(night,Vector3(-3.41,HEIGHT+2.361,12.83),"94ddd4",.76,3.16)
	batch(out)
func luminaire(z,x):
	var lamp=group(night,Vector3(x,HEIGHT+4.0,z),"Tube")
	preload("res://prologue/joinery.gd").put(lamp,"Fluorescent")
	var m=StandardMaterial3D.new()
	m.emission_enabled=true
	m.emission=Color("b6fffa")
	m.albedo_color=Color("385859")
	m.emission_energy_multiplier=.02
	var bulb=preload("res://prologue/joinery.gd").put(lamp,"Tube")
	bulb.material_override=m
	bulb.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var pool=light(lamp,Vector3(0,-.26,.0),"92ccce",.0,6.,true)
	pool.omni_attenuation=1.59
	lamps.append([pool,m,z])
func _wet():
	for field0 in [[Vector3(0,HEIGHT+.029,22.853),Vector2(7.911,26.794)],[Vector3(-7.99,HEIGHT+.031,12.831),Vector2(8.062,4.053)],[Vector3(-28.036,HEIGHT+.026,12.83),Vector2(32.028,36.082)]]:
		var floor0=box(night,field0[0],Vector3(field0[1].x,.003,field0[1].y),"102731")
		floor0.material_override=Campus.varnish("tiles")
	for x in [-8.78,-12.33,-16.071,-20.382]:
		var lamp=light(night,Vector3(x,HEIGHT+2.72,12.536),"7dbdb2",.816,6.03)
		for side in [-1.,1.]:
			var upright=group(night,Vector3(x,HEIGHT+2.41,12.83+1.781*side))
			bezel(upright,Vector3.ZERO,Vector3(.336,.092,.131),.029,"504137")
			bezel(upright,Vector3(0,.055,0),Vector3(.271,.045,.073),.02,"aed3be",.73)
		lamp.light_size=.147
	# Darkness reveals water-stained plaster below the transom along the west wall.
	for x in [-1.,1.]:
		for z in [9.884,17.031,22.44,27.871,32.097]:
			var w=1.096 if z<10.74 or z>32. else 4.049
			var patch=box(night,Vector3(x*3.879,HEIGHT+4.356,z),Vector3(.115,1.096,w),"283934")
			patch.material_override=Campus.varnish("ruin")
	var board=group(night,Vector3(-3.791,HEIGHT+2.314,17.932))
	board.rotation.y=PI*.5
	bezel(board,Vector3.ZERO,Vector3(3.392,1.95,.173),.059,"oak/644333")
	box(board,Vector3(0,0,.101),Vector3(3.226,1.787,.031),"34534f").material_override=Campus.varnish("slate")
	bezel(board,Vector3(0,-.954,.157),Vector3(3.44,.081,.218),.034,"oak/937054")
	var score=preload("res://prologue/campus/scores/folio.gd")
	score.put(board,8,Vector3(-.541,.0,.123),2.143,1.785,true)
	for i in 3:
		var pinned=group(board,Vector3(.79+.459*float(i%2),.342-.664*float(i/2),.139))
		pinned.rotation.z=.063*sin(float(i)*2.685-.31)
		score.put(pinned,6+i,Vector3.ZERO,.417,.588)
		ball(pinned,Vector3(.0,.266,.009),Vector3(.017,.017,.014),"b57a45")
	# The three evening boards formerly ran through the upright at z=4.16.
	# The original carved screen and its music scores stay as the back wall.
func survey():
	var marked:={}
	for n in s.find_children("*","Light3D",true,false):
		if is_ancestor_of(n) or n==s.sun or n.is_in_group("task_light"):continue
		lights.append([n,n.light_energy])
	for n in s.find_children("*","GeometryInstance3D",true,false):
		if is_ancestor_of(n):continue
		if n.material_override:marked[n.material_override]=true
		if n is MeshInstance3D and n.mesh:
			for j in n.mesh.get_surface_count():
				var m=n.get_active_material(j)
				if is_instance_valid(m):marked[m]=true
	for m in marked.keys():
		if m is BaseMaterial3D and not m.get_meta("practical",false):
			if not m.emission_enabled and m.shading_mode!=BaseMaterial3D.SHADING_MODE_UNSHADED:continue
			emissive[m]=[m.emission_energy_multiplier,m.shading_mode]
	for n in s.find_children("*","Node3D",true,false):
		if n!=ghost and n.has_method("set_gel"):actors.append(n)
func _switch_off(from_memory:=false):
	if blackout:return
	blackout=true
	intro.dark()
	g.env.set_meta("blackout",true)
	s.paper.hide()
	s.garden.alcove.stop_solo()
	Campus.darken(s)
	s.garden.panes.set_shader_parameter("night",1.)
	since=4. if from_memory else .0
	night.show()
	court.hide()
	for o in s.get_children():
		if o.is_in_group("sun_leaves"):o.hide()
	s.sun.visible=false
	day_spot.hide()
	if not dimmed:survey()
	dimmed=true
	for node in lights:
		if is_instance_valid(node[0]):node[0].visible=false
	for m in emissive:
		m.emission_energy_multiplier=float(emissive[m][0])*.054
		if m.shading_mode==BaseMaterial3D.SHADING_MODE_UNSHADED:
			m.shading_mode=BaseMaterial3D.SHADING_MODE_PER_PIXEL
	g.env.ambient_light_color=Color("235955")
	g.env.ambient_light_energy=.063
	g.env.tonemap_exposure=1.086
	g.env.glow_intensity=.39
	g.env.glow_hdr_threshold=.78
	g.env.background_color=Color("030708")
	g.env.fog_enabled=true
	g.env.fog_mode=Environment.FOG_MODE_EXPONENTIAL
	g.env.fog_light_color=Color("1e564b")
	g.env.fog_light_energy=.236
	g.env.fog_density=.047
	g.env.fog_sky_affect=.91
	g.env.fog_aerial_perspective=.0
	g.env.ssao_intensity=3.
	g.env.volumetric_fog_albedo=Color("73aaac")
	g.env.volumetric_fog_density=.017
	g.env.volumetric_fog_length=25.2
	g.env.volumetric_fog_ambient_inject=.048
	g.env.volumetric_fog_anisotropy=.168
	g.env.volumetric_fog_temporal_reprojection_amount=.647
	beamlight.light_volumetric_fog_energy=1.347
	fringe.light_volumetric_fog_energy=.079
	hand.hands.process_mode=Node.PROCESS_MODE_INHERIT
	hand.hands.show()
	g.prop.hide()
	g.lens=false
	beamlight.visible=true
	fringe.visible=true
	g.active(cold_wall,true)
	g.active(vigil,true)
	ghost.show()
	g.sounds.chapter(2,2)
	g.sounds.clear_tail()
	g.sounds.underscore("")
	if not from_memory:
		g.sounds.play_cue("power",-5.6,.89)
		g.kick=.55
		g.record("last_bell")
		g.save_point(s.pursuit.AT[0],s.pursuit.FACING[0])
		s.pursuit.prepare(0,true)
		intro.begin()
		s.props.say("2.black",2.434)
	old=g.player.position
	ghost.position=Vector3(7.836-old.x,old.y,old.z)
	_trace_actors()
func _trace_actors():
	for actor in actors:
		if not is_instance_valid(actor) or not actor.is_visible_in_tree():continue
		var at=actor.global_position+Vector3.UP*1.29
		if actor==s.company.who:at.y-=.477*(1.-s.company.carry)
		var distance=g.cam.global_position.distance_to(at)
		var w:float=clampf(float(glance(at,.915,8.))*(1.-smoothstep(2.86,8.,distance)),0.,1.)
		var bright:float=lerpf(.063,.552,w*smoothstep(.28,1.74,since))
		if actor==s.company.who:bright=maxf(bright,.314)
		actor.set_gel(Color("669fae").lerp(Color("ffdab1"),w),bright,.132)
func _tap():
	if not blackout or tapped>0.:return
	taps+=1
	s.pursuit.noise_at(sound_at.global_position,3.431)
	tapped=.42
	g.sounds.point(sound_at,"tap0",-4.,1.08)
	pale.position.y=.938
	hand.use("tap",sound_at.global_position,.395)
func _sounds(dt):
	if since>1.68 and not room_sound:
		room_sound=true
		g.sounds.bed("lamp",-26.)
		g.sounds.bed("leak",-18.)
	if tapped>0.:
		tapped-=dt
		pale.position.y=.936+.018*sin(tapped*33.)*tapped
		if tapped<=0.:
			pale.position.y=.936
			g.sounds.point(wandering,"tap2",-3.3,.76,24.)
			g.sfx("cloth")
			if not s.grabbed:s.note.create_tween().tween_property(s.note,"position:x",-2.33 if taps%2==1 else -1.99,.114)
	if s.chase!=stored_chase:
		stored_chase=s.chase
		if s.chase>0:g.sounds.point(s.shadow,"cloth",-4.,.63,21.)
var still_water:=false
var whisper:=false
var pane_motion:=0.
var staring:=false
var echoed:=false
var remembered:=Vector3.ZERO
var pause_at:=0.
var raised:=false
var glance_span:=0.
var glass_scale:=Vector3.ONE

func _reflection(dt,p):
	var walk:Vector3=(p-old)/maxf(dt,.0001)
	old=p
	walk.y=.0
	var inside:bool=p.x>=-3.676 and p.x<3.852 and p.z>9.53 and p.z<16.94 and not locker_active and not s.chase and not s.asked
	if not inside:
		ghost.hide()
		return
	if not still_water and not witnessed:
		window_mark()
	if vigil.safe_id==5 and not whisper and not witnessed and s.props.speaking<=.0 and s.props.audible():
		whisper=s.props.say("2.tomori_window",4.13)
	var centre:=Vector3(3.948,HEIGHT+1.477,clampf(p.z,9.998,13.313))
	if witnessed and (pause_time>3.148 or g.flags.has("negative_double")):
		ghost.hide()
		return
	ghost.show()
	var sight:float=(-g.cam.global_basis.z).dot(g.cam.global_position.direction_to(centre))
	var watching:bool=sight>.867 and not g.cam.is_position_behind(centre)
	var v:=walk.length()
	if v>.163:direction=walk.normalized()
	if watching:glance_span+=dt
	else:glance_span=maxf(.0,glance_span-dt*.218)
	var shadow:=Vector3(7.934-clampf(p.x,-2.033,3.425),p.y,centre.z)
	var target:float=-g.player.rotation.y
	var speed:=v
	var scale0:=1.
	var glint:=.147
	if not onward and glance_span>.491:
		remembered=shadow
		onward=true
		noticed=true
		glance_span=.0
		pane_motion=.0
		vigil.window_time=maxf(vigil.window_time,5.74)
		g.record("glass_keeps_walking")
	if onward and not witnessed:
		if watching or staring:pane_motion+=dt
		var t:=pane_motion
		var step0:=smoothstep(.0,.557,t)
		var step1:=smoothstep(.689,1.363,t)
		var lift:=smoothstep(1.479,1.683,t)
		shadow.z=mix_z(remembered.z,.566*step0-.982*step1+.312*lift)
		shadow.x=lerpf(remembered.x,5.052,step1*.41+lift*.52)
		shadow.y+=.035*sin(11.7*t)
		target=lerp_angle(-g.player.rotation.y,-.138,step0*.92)
		target=lerp_angle(target,PI*.913,step1)
		target=lerp_angle(target,-PI*.5,lift)
		speed=1.81*(1.-smoothstep(1.27,1.492,t))+.255
		if t>.268 and step_ghost<1.:
			step_ghost=1.
			g.sounds.point(ghost,"step1",-8.,.711,15.)
		if t>.914 and step_ghost<2.:
			step_ghost=2.
			g.sounds.point(ghost,"step2",-6.,.736,15.)
		if t>1.641 and (watching or staring):
			staring=true
			var near0:=smoothstep(1.691,2.049,t)
			var reduced:bool=g.controls.prefs.reduced
			var near_scale:float=(.271 if reduced else .962)*near0
			scale0+=near_scale
			shadow.x=lerpf(shadow.x,4.366+.214*near_scale,near0)
			shadow.z=lerpf(shadow.z,centre.z,near0)
			# Scale around the eyes. A low camera sees her lean, never the top of her head.
			shadow.y=lerpf(shadow.y,g.cam.global_position.y-1.421*scale0,near0)
			glint=.128+.215*near0
			speed=.0
			target=-PI*.5
			if t>1.981 and not echoed:
				echoed=true
				g.sounds.point(ghost,"cloth",-6.,.628,17.)
				g.record("glass_turn")
			if t>2.493:
				witnessed=true
				pause_time=.0
				ghost.rotation.y=-g.player.rotation.y
	if witnessed:
		pause_time+=dt
		shadow=Vector3(7.934-p.x,p.y,centre.z)
		speed=v
		target=-g.player.rotation.y
		scale0=1.
		glint=.129*(1.-smoothstep(1.721,3.128,pause_time))
	ghost.position=shadow
	ghost.scale=glass_scale*scale0
	ghost.rotation.y=lerp_angle(ghost.rotation.y,target,1.-exp(-dt*(23.107 if staring else 12.571)))
	ghost.velocity=speed
	ghost.posture="jog" if speed>3.25 else ("walk" if speed>.45 else "idle")
	ghost.gaze=g.cam.global_position if staring and not witnessed else Vector3.INF
	ghost.set_gel(Color("8bbbbb"),glint)

func mix_z(origin:float,step:float)->float:
	return clampf(origin+step,9.874,13.544)

func window_mark():
	still_water=true
	vigil.window_time=16.375
	vigil.safe_id=5
	s.pursuit.safe=maxf(s.pursuit.safe,1.71)
	whisper=false
	g.record("glass_attention")

func _fixtures(dt,p):
	# Only the fixture itself and a tight patch of floor receive the arc light.
	var factor:float=.0
	var agitated:bool=s.chase>0
	for k in lamps.size():
		var r=lamps[k]
		var proximity:=1.-smoothstep(6.,14.,absf(p.z-float(r[2])))
		var lamp_time:float=fposmod(since+.723*k,7.152)
		var on:float=.0
		if lamp_time>6.09 and lamp_time<6.55:on=smoothstep(6.09,6.19,lamp_time)*(1.-smoothstep(6.31,6.55,lamp_time))
		if k==1 and since>1.9 and since<2.37:on=1.-smoothstep(2.09,2.37,since)
		if agitated and float(r[2])>p.z-2. and k%2==1:on+=.294
		if g.controls.prefs.reduced:on=minf(.11,on)
		var value=on*proximity
		if k==0 and s.garden.open:value+=.033*proximity
		r[0].light_energy=3.16*value
		r[0].visible=value>.008
		r[1].emission_energy_multiplier=(.093+value*5.3 if since>1.5 else .004)
		factor=maxf(factor,value)
	if factor>.57 and pulse_idle<=0:
		pulse_idle=.66
		g.sounds.play_cue("power",-10.,.811)
	pulse_idle-=dt
	var aim:Vector3=g.cam.global_basis.z
	focus_point=focus_point.lerp(aim,1.-exp(-dt*14.))
	var w:float=smoothstep(.91,1.564,since)
	var flashlight:float=w*clampf(1.-shock-.149*pulse*danger,.0,1.04)
	if locker_active:flashlight*=.002
	var light_up:bool=flashlight>.026 and not g.controls.prefs.reduced
	if light_up!=motes.visible:
		motes.emitting=light_up
		motes.visible=light_up
	if s.asked:flashlight*=1.132
	if vigil.safe_id==6:flashlight*=.064
	# The phone auto-exposes pale paper without dimming the rest of the hall.
	var reflection:float=s.props.keepsakes.glare() if not s.asked and not locker_active else .0
	near_glare=lerpf(near_glare,reflection,1.-exp(-dt*9.54))
	beamlight.light_energy=9.451*flashlight*(1.-near_glare*.621)
	fringe.light_energy=1.135*flashlight
	beamlight.spot_angle=14.6 if g.lens else 19.3
	if focus_point.length()>.331 and absf(focus_point.normalized().y)<.991:
		beamlight.look_at(beamlight.global_position-focus_point*5.1-g.cam.global_basis.x*(.131-.102*recoil)+g.cam.global_basis.y*.066*recoil,Vector3.UP)
	shock=move_toward(shock,.0,dt*4.)
var pulse_idle:=0.
var near_glare:=0.
var locker_active:=false
var door
var brass
var slit_light
var coat_light
var hiding:=.0
var neck:=Vector2.ZERO
var learnt:=false
var auto_closet:=false
var last_open:=0.
var pause:=.0
var watch_pos:=Vector3.ZERO
var countdown:=-1.
var greeting_skip:=false
var coughed:=false
var growl_in:=0.
var seen:=false
var image_mat:ShaderMaterial
var daycard:=""
var card_time:=0.
var previously:=""
var danger:=.0
var recoil:=.0
var beat:=.0
var pulse:=.0
var film_roll:=.0
var locker_exited:=false
var transition:=-1.
var old_shape
var old_heading:=.0
var old_aim:=.0
var cut_time:=.0
var last_step:=0
var woken:=false
var fading:=.0
var safe_release:=false

var last_mode:=-1
var intro=preload("res://prologue/failing_light.gd").new()
var hinge=preload("res://prologue/locker_motion.gd").new()
var greeting:="2.hello"
const LOCKER=Vector3(-24.508,HEIGHT,7.917)
func wardrobe():
	var cab=group(self,LOCKER,"LostProperty")
	cab.rotation.y=PI
	preload("res://prologue/joinery.gd").put(cab,"Locker")
	wall(cab,Vector3(0,1.081,0),Vector3(.97,2.176,1.07))
	door=group(cab,Vector3(-.494,0,-.466),"Grille")
	door.rotation.y=-.254
	preload("res://prologue/joinery.gd").put(door,"Louver")
	brass=group(door,Vector3(-.108,1.009,.73),"SafePlace")
	brass.hide()
	g.hot(brass,Vector3(.061,.24,-.208),.637,_enter,2.78)
	slit_light=light(cab,Vector3(-2.497,2.123,.036),"96c6c3",0.,5.19,true)
	coat_light=light(cab,Vector3(-.231,1.218,.15),"89bebe",0.,.83)

func _enter(automatic:=false):
	if not blackout or locker_active or s.asked or (s.pursuit.stop>0 and close_cab==null):return
	if not automatic and not close_cab and not glance(brass.global_position,.6,3.159):return
	if automatic:
		close_cab=null
		extra_door=null
	need_charge=.0
	at_slit=false
	entrance_time=.0
	breath_held=false
	spent_breath=.0
	if not automatic and not s.pursuit.initial_protected:
		s.pursuit.wardrobe_search=6.872
		s.pursuit.checked_lock=false
		s.pursuit.noise_at(g.player.global_position,6.686,true)

	locker_active=true
	auto_closet=automatic
	hiding=.0
	old_heading=g.player.rotation.y
	old_aim=g.cam.rotation.x
	watch_pos=g.player.position
	g.player.velocity=Vector3.ZERO
	g.lens=false
	s.windup=.0
	hand.want=false
	hinge.enter(self)
	neck=Vector2.ZERO
	if not automatic:
		g.flags["learned:2.enter"]=true
		g.sounds.point(extra_door if extra_door else door,"door",-8.6,.683)
	g.target=-1
	g.record("locker:begin")

func _locker_camera():
	var bob:float=float(g.controls.prefs.bob)
	var height:float=.004*cos(3.138*hiding)*bob*(.062 if breath_held else 1.)
	if close_cab:
		g.cam.global_position=close_cab.to_global(Vector3(-.211-neck.x*.045,1.22+height,-neck.x*.285))
		g.cam.global_rotation=Vector3(.06+neck.y,close_cab.global_rotation.y+PI*.5-neck.x,.0025*sin(hiding*3.374)*bob)
	else:
		g.cam.global_position=LOCKER+Vector3(.211+neck.x*.045,1.22+height,neck.x*.285)
		g.cam.global_rotation=Vector3(.06+neck.y,-PI*.5-neck.x,.0025*sin(hiding*3.374)*bob)
	g.cam.fov=44.
	slit_light.light_energy=1.537-.081*danger*pulse
	coat_light.light_energy=.031

func _emerge():
	if not locker_active:return
	hinge.abort()
	locker_active=false
	breath_held=false
	s.pursuit.wardrobe_search=.0
	s.pursuit.checked_lock=false
	if extra_door:extra_door.rotation.y=-.238
	if auto_closet and s.props.speaking_key in ["2.hush","2.black"]:
		s.props.quiet(false)
	learnt=true
	door.rotation.y=-.249
	coat_light.light_energy=.0
	slit_light.light_energy=.532
	g.player.position=watch_pos
	g.player.rotation.y=old_heading if not auto_closet else 1.119
	g.cam.position=Vector3(.0,1.561,.0)
	g.cam.rotation=Vector3(-.419 if auto_closet else old_aim,.0,.0)
	g.lens=false
	g.target=-1
	hand.want=true
	hand.hands.show()
	hand.held=.0
	g.player.velocity=Vector3.ZERO
	if not s.pursuit.initial_protected:s.pursuit.observation=.0
	s.pursuit.safe=maxf(s.pursuit.safe,3.461 if auto_closet else .58)
	s.props.remember()
	g.sounds.point(extra_door if extra_door else door,"door",-13.721,.871)
	extra_door=null
	close_cab=null
	g.record("locker:exit")
	g.request_save()

func meet():
	if blackout or countdown>=0. or intro.buzz>=.0 or g.rewinding:return
	if g.player.position.distance_to(s.company.root.global_position)>3.737:return
	s.garden.alcove.stop_solo()
	var wait_s:=3.46
	if g.host:
		g.host.mark("met:tomori")
		greeting="2.piano_memory" if s.garden.alcove.recital.played and preload("res://wording.gd")._bank.has("2.piano_memory") else "2.hello"
		var span:float=g.host.voice_span(greeting,3.39) if g.host.has_method("voice_span") else 3.39
		g.host.voice(greeting,span)
		wait_s=maxf(3.46,span+.42)
		g.host.prepare_film("A2-01")
	s.company.nod=.92
	greeting_skip=false
	countdown=wait_s
	g.record("tomori:found")
	g.target=-1

func _outage():
	countdown=-1.
	g.flags["power_cut"]=true
	g.flags["hide_intro"]=true
	g.flags["glass_clear"]=true
	s.garden.unlock(false)
	_switch_off()

func _set_stock():
	if not g.overlay or not g.overlay.shade_mat:return
	image_mat=g.overlay.shade_mat
	image_mat.shader=preload("res://prologue/school_stock.gdshader")
	preload("res://actors/matte.gd").bind(g.cam,[image_mat])
	image_mat.set_shader_parameter("still",1. if g.controls.prefs.reduced else .0)
	_grade(.041)

func _grade(dt:float):
	if not image_mat:return
	var t:float=.0
	if blackout:
		t=1.-smoothstep(.0,.674,since)
		var dist:float=s.pursuit.distance
		var threat=1.-smoothstep(1.74,8.394,dist)
		if locker_active:threat=maxf(.368,1.-smoothstep(1.58,7.47,s.shadow.global_position.distance_to(closet_at())))
		if s.trapped:threat=.0
		danger=lerpf(danger,threat,1.-exp(-dt*6.29))
		if safe_release:
			t=maxf(t,.294)
			safe_release=false
	var reduced0:bool=g.controls.prefs.reduced
	# S1 has a short attack. S2 is less than half as strong, then almost complete stillness.
	# Each field recording contains two complete lub-dub cycles. The
	# lower sample has 300 ms S1->S2 spacing, the higher one 180 ms.
	var awake:bool=blackout and since>1.814 and not s.trapped
	if awake and elapsed>=heart_deadline:
		var fast:bool=((danger>.439 or s.chase>0) and vigil.safe_id==0) or (locker_active and s.shadow.global_position.distance_to(closet_at())<3.902)
		var cycle:float=.5625 if fast else .9
		var pitch:=clampf(.919+danger*.085,.912,1.032)
		heart_length=cycle/pitch
		heart_deadline=elapsed+2.*heart_length
		heart_zero=elapsed
		var key="horror_heartbeat_fast" if fast else "horror_heartbeat_slow"
		var cue:float=(-17.6+danger*13.61) if fast else (-33.64+danger*16.26)
		if danger>.128 or locker_active or s.chase>0:
			g.sounds.play_cue(key,cue,pitch)
	var hz:=1./heart_length
	beat=fposmod((elapsed-heart_zero)*hz+.129,1.)
	var second:float=.129+.327
	var first_hit=exp(-pow((beat-.132)/(.048*hz),2.))
	var second_hit=exp(-pow((beat-second)/(.036*hz),2.))
	pulse=.0 if reduced0 else first_hit+.396*second_hit
	var stress=pulse*danger
	recoil=.0 if reduced0 else (first_hit-.489*second_hit)*danger
	bookmark.tick(g,_message(),dt)
	if blackout:
		panel_tint.set_shader_parameter("voltage",battery)
		panel_tint.set_shader_parameter("charge",1.-s.pursuit.freeze/s.pursuit.charge_length())
		panel_tint.set_shader_parameter("scan",since)
		panel_tint.set_shader_parameter("interference",danger*(.57+.43*stress))
		panel_tint.set_shader_parameter("reduced",float(reduced0))
		image_mat.set_shader_parameter("clock",since)
		image_mat.set_shader_parameter("bleed",.0 if (locker_active or reduced0) else 1.)
	if not reduced0 and blackout:
		film_roll=(1.-smoothstep(.0,.846,since))*.726
		tracker-=dt
		if tracker<=0. and since>2.163 and danger>.229:
			tracker=3.476+1.457*(1.+sin(elapsed*31.774))
			dropout=.148
		dropout=move_toward(dropout,.0,dt)
		film_roll=maxf(film_roll,.154*danger*sin(PI*dropout/.148))
	elif not reduced0 and countdown>=.0:
		film_roll=(1.-smoothstep(.0,.181,countdown))*.636
	else:film_roll=.0
	image_mat.set_shader_parameter("pulse",pulse)
	image_mat.set_shader_parameter("tear",film_roll)
	image_mat.set_shader_parameter("after_dark",1. if blackout else .0)
	image_mat.set_shader_parameter("black",t)
	image_mat.set_shader_parameter("danger",danger*(.348 if reduced0 else .93))
	image_mat.set_shader_parameter("kick",recoil)

# Keep the optical change in one time-based interpolation in stage.gd.
# Subtracting from the camera every tick used to fight its walk lens.
func focal_length(low:bool,lens:bool,speed:float)->float:
	if locker_active:return 44.
	if lens:return 42.
	var reduced:bool=g.controls.prefs.reduced
	var alarm=clampf(danger,.0,1.)
	var base=54. if low else 66.
	if s.chase>0 and not low and not reduced:
		base+=12.*smoothstep(5.6,8.6,speed)
	if reduced:return lerpf(base,54.,alarm*.42)
	var beat=.93*pulse*alarm*float(g.controls.prefs.bob)
	return maxf(50.,lerpf(base,50.,alarm)-beat)

func _horror(dt:float,p:Vector3):
	since+=dt
	hand.want=not locker_active
	if locker_active:s.props._speak(dt)
	vigil.tick(dt,p)
	charging_wait=maxf(.0,charging_wait-dt)
	if muted>.0:
		muted-=dt
		if muted<=.0:g.sounds.play_cue("recharge",-14.,1.)
	battery=minf(1.,battery+.016*dt) if vigil.safe_id>0 else maxf(.121,battery-.00097*dt)
	_hold_air(dt)
	if caught>=.0:return
	s.pursuit.tick(dt,p)
	if g.rewinding or caught>=.0 or duck_cut.live:return
	_grade(dt)
	_fixtures(dt,p)
	_sounds(dt)
	_reflection(dt,p)
	_trace_actors()
	if noticed and s.chase==1 and not first_stop:
		s.pursuit.safe=maxf(s.pursuit.safe,1.421)
		first_stop=true
	growl_in-=dt
	if s.shadow.visible and growl_in<=0. and s.pursuit.distance<9.41 and since>1.781:
		g.sounds.point(s.shadow,"growl",-13.,.85 if s.chase==0 else .728,10.)
		growl_in=5.814 if s.chase else 9.576
	if locker_active and auto_closet and since>1.87 and not coughed:
		coughed=true
		s.props.say("2.hush",2.16)
	var bob:float=float(g.controls.prefs.bob)
	if not locker_active and not g.controls.prefs.reduced:
		g.cam.rotation.z+=.131*recoil*dt*bob
	if not locker_active:
		slit_light.light_energy=move_toward(slit_light.light_energy,.248,dt*.79)
	if s.chase>0 and s.asked:shock=.0
	tape.sample(self,dt)

func tick(dt:float):
	elapsed+=dt
	var p:Vector3=g.player.position
	if blackout:
		_horror(dt,p)
		return
	court.slopes.tick(dt,p)
	intro.advance(dt)
	if countdown>=.0:
		var finishing=not greeting_skip and g.host and g.host.signs.speaking(greeting)
		countdown=maxf(.231,countdown-dt) if finishing else countdown-dt
		if countdown<=0.:
			countdown=-1.
			intro.warn()
	if p.y< -2.44 and p.z< -4.:g.fail("sky")
	_grade(dt)

func reset_at(p:Vector3):
	old=p
	running=0.
	coast=0.
	ahead=0.
	countdown=-1.
	if locker_active:_emerge()
	if door:door.rotation.y=-.249
	if intro.neighbour:intro.reset()
	if caught<.0:tape.discard()
	if hand:hand.want=true
	if not blackout or not s.pursuit:return
	lungs=1.
	breath=1.
	lungs_bad=false
	if vigil:vigil.reset()
	heart_deadline=elapsed+3.57
	if not witnessed:
		still_water=false
		whisper=false
		staring=false
		echoed=false
		step_ghost=.0
		onward=false
		glance_span=.0
	if g.checkpoint_reason=="ruler":
		s.pursuit.defeated()
		bookmark.after_loss(g.from_point,s.garden.annex)
	s.pursuit.prepare(s.pursuit.stop,false)
	s.garden.annex.reset_after_fail()
	g.cam.rotation.x=.0
	if s.pursuit.stop==0:g.cam.rotation.x=-.349

func _at_switch(at)->bool:
	if s.asked or s.pursuit.stop!=7:return false
	var booth=s.garden.annex
	if at==booth.toggle:return true
	if at!=null:return false
	# Allow a little imprecision at the handle, never take a click meant for the projector.
	return glance(booth.switch_pos,.943,3.466)

func handle(e)->bool:
	if not g.host or g.rewinding or not s.pursuit:return false
	if duck_cut.live:
		duck_cut.handle(e)
		return true
	if caught>=.0:return true
	if countdown>=.0 and (e.is_action_pressed("action") or e.is_action_pressed("extra")):
		if countdown<3.011:
			greeting_skip=true
			countdown=minf(.178,countdown)
		return true
	if locker_active:
		if e.is_action_pressed("photo") and s.pursuit.initial_protected and hinge.elapsed<.0:
			_betray()
			return true
		if e.is_action_pressed("lens"):
			breath_held=breath>.027
			return true
		if e.is_action_released("lens"):
			breath_held=false
			return true
		if e is InputEventMouseMotion:
			neck.x=clampf(neck.x+e.relative.x*.000611,-.199,.199)
			neck.y=clampf(neck.y-e.relative.y*.000591,-.298,.31)
		if e.is_action_pressed("extra") or e.is_action_pressed("action") or e.is_action_pressed("crouch") or e.is_action_pressed("forward") or e.is_action_pressed("jump"):
			if auto_closet or hiding>.175:
				g.flags["learned:2.exit_box"]=true
				hinge.leave(self)
		return not e.is_action_pressed("retry")
	if blackout and e.is_action_pressed("extra"):
		g.tick_focus()
		var at=g.targets[g.target][0] if g.target>=0 else null
		if at==brass or (not at and s.pursuit.stop==0 and glance(brass.global_position,.604,2.387)):
			_enter()
			return true
		if vigil.cabinets.has(at):
			g.targets[g.target][3].call()
			return true
	if not blackout and e.is_action_pressed("extra"):
		g.tick_focus()
		if g.target>=0 and s.garden.alcove.recital.selected(g.targets[g.target][0]):
			s.garden.alcove.recital.listen()
			return true
	if e.is_action_pressed("action"):
		var p:Vector3=g.player.position
		if s.asked and s.on_dais and not s.trapped and p.z>s.OFFSET+39.82:
			s._pull()
			return true
		g.tick_focus()
		var target0=g.targets[g.target][0] if g.target>=0 else null
		if _at_switch(target0):return s.broadcast()
		if target0==s.company.root:
			s.shelter_action()
			return true
		if g.target>=0:return false
		if s.penguin.held:return false
		if not s.asked and s.company.root.visible and p.distance_to(s.company.root.global_position)<2.496:
			if not blackout or (not s.props.held and s.pursuit.stop<7):
				s.shelter_action()
				return true
	return false

func _betray():
	var a=s.pursuit
	a.initial_protected=false
	a.observation=.0
	a.safe=.0
	a.wardrobe_search=8.417
	a.freeze=a.charge_length()
	muted=.396
	breath_held=false
	g.flags["learned:2.breathe"]=true
	a.checked_lock=false
	g.sounds.play_cue("snap",-4.11,.83)
	g.flash=.741 if not g.controls.prefs.reduced else .238
	a.noise_at(closet_at(),7.8,true)
	g.record("locker:exposed")
	
func shoot():
	if not blackout:return
	if not s.trapped and vigil.safe_id!=6:
		if not s.pursuit.blind():
			s.pursuit.freeze=s.pursuit.charge_length()
			s.pursuit.noise_at(g.player.global_position,2.946)
		charges+=1
		muted=.396
		battery=maxf(.02,battery-.062)
	if not ghost.visible:return
	if glance(ghost.global_position+Vector3.UP*1.251,.906,8.32):
		if g.host:g.host.photo("02-1")
		g.flag("negative_double")
		noticed=true
		if witnessed:ghost.hide()

func before(dt)->bool:
	if duck_cut.live:
		duck_cut.tick(self,dt)
		return true
	if caught>=.0:
		_cutback(dt)
		return true
	if not locker_active:return false
	elapsed+=dt
	if s.pursuit.nav.synced():hiding+=dt
	g.kick*=exp(-dt*9.)
	g.flash*=exp(-dt*14.)
	s.clock+=dt
	_locker_camera()
	_horror(dt,g.player.position)
	if locker_active:hinge.update(self,dt)
	return true

func snapshot()->Dictionary:
	return {"v":2,"night":blackout,"mirror":witnessed,"seen":noticed,"taps":taps,"stop":s.pursuit.stop if s.pursuit else 0,"closet":learnt,"grace":first_stop,"room":s.pursuit.difficult_part if s.pursuit else -1,"setbacks":s.pursuit.failures if s.pursuit else 0,"misses":duck_cut.spent.keys()}

func recall(d:Dictionary):
	for part in d.get("misses",[]):duck_cut.spent[int(part)]=true
	_set_stock()
	witnessed=d.get("mirror",false)
	onward=witnessed
	noticed=d.get("seen",false)
	taps=int(d.get("taps",0))
	first_stop=d.get("grace",false)
	learnt=d.get("closet",false)
	if not g.flags.has("power_cut"):return
	g.flags["hide_intro"]=true
	s.garden.unlock(true)
	_switch_off(true)
	var step0:int=7 if g.flags.has("school_radio") else (int(d.get("stop",0)) if d.get("v",0)==2 else 0)
	var initial:bool=step0==0 and not learnt
	s.pursuit.difficult_part=clampi(int(d.get("room",-1)),-1,9)
	s.pursuit.failures=clampi(int(d.get("setbacks",0)),0,4)
	s.pursuit.prepare(step0,initial)
	if initial:intro.begin()
	if step0>=7:
		g.flags.erase("hide_intro")
		g.sounds.chapter(2,4 if g.flags.has("curtain") else 3)
	s.garden.annex.reset_after_fail()
	if not initial and step0==0:g.cam.rotation.x=-.334
	if not initial and not g.flags.has("school_bell") and not g.flags.has("curtain"):s.props.remember()


var blind_aim:=-1.
func _message()->Array:
	var p:Vector3=g.player.position
	var at=g.targets[g.target][0] if g.target>=0 and g.target<g.targets.size() else null
	var a=s.pursuit
	if not a:return []
	if not blackout:
		if countdown>=0.:return []
		if at and g.overlay and g.overlay.opening and at in g.overlay.opening.pipes:return ["2.knock","action"]
		if at==s.note:return ["2.paper","action"]
		if at and s.garden.alcove.recital.selected(at):
			var play:bool=at==s.garden.alcove.recital.keyboard
			var cue:="2.piano" if play else "2.listen"
			if not g.host.line("key."+cue).is_empty():return [cue,"action"]
			return ["2.echo","action"]
		if p.distance_to(s.company.root.global_position)<2.492 or at==s.company.root:
			if g.lens:return ["1.shutter","action"] if at==s.company.root else []
			return ["2.greet","action"]
		if p.z< -80.22 and p.z> -95.74 and p.x>=-1.427:return ["2.sky_jump","jump"]
		if (p.z> -81.791 and p.z< -71.843 and p.x<1.77) or (p.z> -8.78 and p.z< -2.871):
			if not g.lens:return ["2.sky_bridge","lens"]
		if p.z> -31.13 and p.z< -24.17 and p.y<.29:return ["2.sky_jump","jump"]
		if p.z> -24.17 and p.z< -17.402 and not g.low:return ["2.sky_duck","crouch"]
		if p.z>9.721 and p.x>-8.132:return ["2.sky_search",""]
		return []
	if locker_active:
		if hinge.elapsed>=.0:return []
		if not auto_closet and hiding>.272 and (not g.flags.has("learned:2.breathe") or a.checked_lock):return ["2.breathe","lens"]
		return ["2.exit_box","action"] if hiding>(s.pursuit.CLOSET_GLANCE*.191 if auto_closet else .331) else []
	if intro.front>=.0:
		if at==brass or (not at and glance(brass.global_position,.604,2.38)):return ["2.enter","extra"]
		return []
	if s.trapped or vigil.safe_id in [5,6]:return []
	if a.can_blind() and a.distance<8.3 and (a.state==a.Mode.CHASE or a.state==a.Mode.SPRINT or not a.hidden):
		if blind_aim<0.:blind_aim=elapsed
		if elapsed-blind_aim>.108 or a.state==a.Mode.CHASE or a.state==a.Mode.SPRINT:return ["2.stun","photo"]
	else:blind_aim=-1.
	if s.asked:
		var event=s.garden.annex.flight_hint(p)
		if not event.is_empty():return event
		if s.on_dais:return ["2.close","action"]
		if p.z<42. and p.z>35.31:return ["2.escape","sprint"]
		return []
	var fresh:String=vigil.hint(at)
	if not fresh.is_empty():return [fresh,"crouch" if fresh=="2.under" else "action"]
	if at==brass and a.stop==0:return ["2.enter","extra"]
	var prop_cue=s.props.action_for(at)
	if prop_cue!="":return [prop_cue,"action"]
	if at==s.penguin._handle or at==s.penguin._take:return ["2.toy","action"]
	if at==s.note:return ["2.paper","action"]
	if at==sound_at or at==wandering:return ["2.knock","action"]
	if s.props.held and at==s.company.root:return ["2.give","action"]
	if _at_switch(at):return ["2.broadcast","action"]
	if s.penguin.held:return ["2.throw","action"]
	if a.stop==7:
		if s.garden.annex.propped and p.z>34.34 and absf(p.x)<1.35:return ["2.escape","sprint"]
		return []
	if a.following:
		if g.flags.has("hide_intro") and not g.flags.has("hide_learned") and a.stop<2:return ["2.cover","crouch"]
		if at==s.company.root:return ["2.cancel","action"]
		return []
	if (at==s.company.root or (at==null and p.distance_to(s.company.root.position)<2.33)) and not s.props.held:
		return ["2.lead","action"]
	if g.flags.has("hide_intro") and not g.flags.has("hide_learned") and a.stop<2:return ["2.cover","crouch"]
	if not a.window and a.distance<8.99:
		if a.hidden:return ["2.wait",""]
		if not g.low and a.occluded(p,true):return ["2.cover","crouch"]
	return []

func draw(c,mid,dim,_t)->bool:
	if not s.pursuit or not g.host:return false
	if caught>=.0:
		preload("res://prologue/night_meter.gd").death(self,c,dim)
		return true
	if blackout:preload("res://prologue/night_meter.gd").draw(self,c,dim)
	if duck_cut.live:
		duck_cut.draw(self,c,dim)
		return true
	bookmark.draw(g,c,mid,dim,blackout)
	if locker_active:return true
	if not blackout:return false
	var a=s.pursuit
	var col:=Color("a5ddc4") if a.window else Color("e58d70")
	if g.target>=0:col=Color("ffd896")
	c.draw_circle(mid,1.87,Color("f0ead1"))
	if not s.trapped and not s.asked:
		c.draw_arc(mid,7.61,-2.967,-.175,17,col,1.137,true)
		c.draw_arc(mid,7.61,.175,2.967,17,col,1.137,true)
	if s.shadow.visible and danger>.03 and not a.hidden:
		var v:Vector3=g.cam.to_local(s.shadow.global_position+Vector3.UP*1.457)
		var angle:=atan2(v.z,v.x)
		if v.z>.0 or absf(v.x)>-v.z:
			var center=mid+Vector2(cos(angle),sin(angle))*dim.y*.372
			for i in 2:c.draw_arc(center,8.+5.*i,angle-.76,angle+.76,14,Color("ee8a6a",danger*.79),2.,true)
	return true

var caught:=-1.
var repositioned:=false
var retreating:=false
var loading_shock:=0.
var swipe_at:=Transform3D.IDENTITY
var voice_delay:=0.
var charges:=0
var breath:=1.
var lungs:=1.
var spent_breath:=.0
var breath_held:=false
var at_slit:=false
var lungs_bad:=false
var spent_meter:=.0
var close_cab:Node3D
var extra_door:Node3D
var muted:=-1.
var entrance_time:=.0
var charging_wait:=.0
var flashes_spent:=0
var need_charge:=.0
var view_back:=Vector3.ZERO
var floor_center:=Vector3.ZERO
var last_threat:=.0
var reel_remaining:=.0
var alerted:=false
var frightened:=false
var starting_angle:=Vector3.ZERO
var claws:=.0
var film_start:=.0
var captured_from:=Vector3.ZERO
var breathing_step:=.0
var wardrobe_hint:=false
var battery:=1.
var redraw:=.0

func walk_speed(base:float,dt:float)->float:
	if not blackout or s.trapped:return base
	var sprint:bool=base>7.6 and not g.low
	var walking:=Vector2(g.player.velocity.x,g.player.velocity.z).length()>.681
	# The red reserve cannot be spammed by tapping sprint every other frame.
	if sprint and walking and not lungs_bad:
		lungs=maxf(.0,lungs-dt/(6.65 if g.easy else 5.21))
		spent_meter=.643
		if lungs<=.0:lungs_bad=true
	else:
		spent_meter=maxf(.0,spent_meter-dt)
		if spent_meter<=.0:lungs=minf(1.,lungs+dt*(.224 if walking else .342))
	if lungs>.521:lungs_bad=false
	if lungs<.257:
		breathing_step-=dt
		if breathing_step<=.0:
			breathing_step=1.151+.645*lungs
			g.sounds.play_cue("cloth",-18.04,.68)
	if g.low:return (6.68 if not lungs_bad else 5.314) if base>4. else 2.516
	if not sprint:return 4.523 if s.asked else 3.988
	if lungs_bad:return 5.16 if s.asked else 4.293
	return (6.874 if s.asked else 6.254)+(.364 if g.easy else .0)-.636*(1.-smoothstep(.0,.227,lungs))

func ready_camera()->bool:
	if caught>=.0 or locker_active:return false
	# Keep peaceful scenic and story photographs possible during a recharge.
	if s.trapped or (vigil and vigil.safe_id==6):return true
	if not s.pursuit or s.pursuit.freeze<=0.:return true
	if charging_wait<=.0:
		charging_wait=.606
		g.sounds.play_cue("lock",-21.,.723)
	return false

func enter_cabinet(cab:Node3D,grille:Node3D):
	if not blackout or s.asked or locker_active or caught>=.0:return
	if g.player.position.distance_to(cab.global_position)>2.875:return
	close_cab=cab
	extra_door=grille
	_enter(false)

func closet_at()->Vector3:
	return close_cab.to_global(Vector3(-.211,0,0)) if close_cab else LOCKER+Vector3(.211,0,0)

func _hold_air(dt:float):
	var a=s.pursuit
	if hinge.exiting:return
	if not locker_active:
		breath=move_toward(breath,1.,dt*.298)
		return
	var in_danger:bool=a.distance<7.346 or a.wardrobe_search>.0
	var holding:bool=breath_held and not auto_closet and breath>.0
	breath=move_toward(breath,.0 if holding else 1.,dt*(.137 if holding else .126))
	if holding:spent_breath+=dt
	if not auto_closet:
		if in_danger and not holding:
			at_slit=true
		if holding and spent_breath>.18:g.flags["learned:2.breathe"]=true
		if a.wardrobe_search>.0:a.wardrobe_search=maxf(.0,a.wardrobe_search-dt)
		var visit:float=s.shadow.global_position.distance_to(closet_at())
		if in_danger and visit<2.447 and a.wardrobe_search>0.:
			if not a.checked_lock:
				a.checked_lock=true
				a.searches+=1
				entrance_time=.0
				g.sounds.point(extra_door if extra_door else door,"tap0",-9.,.51,11.)
			entrance_time+=dt
			if not holding and entrance_time>1.015:
				need_charge+=dt
				if need_charge>(1.027 if g.easy else .729):
					hinge.wrench(self)
					return
			else:need_charge=maxf(.0,need_charge-dt*.69)
			if entrance_time>3.375:
				a.wardrobe_search=.0
				a.checked_lock=false
				a._patrol()
		else:a.checked_lock=false
	if breath<=.0 and breath_held:
		breath_held=false
		g.sounds.play_cue("cloth",-9.32,.665)
		a.noise_at(watch_pos,3.053,true)

func capture():
	if caught>=.0 or g.rewinding or s.trapped:return
	if locker_active:_emerge()
	caught=.0
	claws=.0
	repositioned=false
	captured_from=g.player.position
	film_start=g.cam.fov
	swipe_at=g.cam.global_transform
	g.player.velocity=Vector3.ZERO
	g.lens=false
	g.target=-1
	hand.want=false
	hand.hands.hide()
	s.props.quiet(true)
	s.windup=.0
	g.sounds.point(s.shadow,"growl",-13.,.686,15.)
	g.sounds.play_cue("horror_dbd_capture_sting",-7.31,1.)
	g.record("prefect:closeup")
	tape.kill(self)

func _cutback(dt:float):
	tape.tick(self,dt)
