extends "res://prologue/tank.gd"
const HAND=preload("res://prologue/holding.gd")
const PATH=preload("res://prologue/quill.gd")
const RAIL=Vector3(0,1.661,1.901)
const DECK=Vector3(3.555,1.646,-3.247)
const SKY_ENTRY=Vector3(3.502,5.443,-16.47)
const VIOLET="9c7abc"
var q
var flywheel=preload("res://prologue/fly_tank.gd").new()
var t:=.0
var wake:=.0
var landed:=false
var cam_owned:=false
var lift:=.0
var lift_start:Transform3D
var film:=false
var hand_ink
var hand_nib
var ink
var echo
var shadow_track
var hand_hit:=Vector3.ZERO
var demo:=-1.
var ducks_done:=false
var bell_hit:=false
var racked:=.0
var last_wheel:=-1.
var ringing:=.0
var trial:=-1.
var reverse:=-1.
var rebuff:=Vector3.ZERO
var wet:=[]
var outcome:=""
var history=[]
var pitch_step:=.0
var strokes=PATH.new()
var brush:=false
var pan:=.0
var tracer:=Vector3.ZERO
var brush_clock:=.0
var grab_lens:=false
var return_time:=-1.
var old_eye:Transform3D
var old_bearing:Vector3
var old_fov:=73.
var point_mode:=false
var point_end:=Vector2.ZERO
var easing_out:=false
var released_at:=0.
var chalk_known:=false
var preview_hit:=""
var sail_seen:=false
var skim:=-1.
var skim_pose:Transform3D
var skim_fov:=54.
var skim_hold:=0.
var aiming_sail:=false
var noted:={}
var next_aside:=0.
var sail_draw:=false
var distance_sound:=.0
var dock_timer:=-1.
var sailed:=false
var lofted:=false
var upper:=false
var on_perch:=false
var secret_seen:=false
var hinge:=-1.
var flight_t:=-1.
var vertical_speed:=.0
var direction:=Vector3.ZERO
var arc_start:Vector3
var arc_end:Vector3
var air_time:=.0
var air_drift:=.0
const TAKEOFF:=Vector3(3.56,.025,-3.833)
const FLIGHT_GRAVITY:=10.81
var next_call:=-1.
const CHIMES=preload("res://prologue/water_keys.gd")
const CALL:=[0,2,4,6,5,3,1,0]
const ANSWER:=[6,4,5,3,2,1,0]
var duet=preload("res://prologue/bowl_pose.gd").new()
var show_phrase:=false
var kat
var cadence:=[]
var next_hit:=-1.
var sounding:=-1
var impact_at:=-1.
var talk_after:=-1.
var echo_start:=PackedFloat64Array()
var resound:=[]
var last_key:=-1
var practice:=[]
var step_bowl:=0
var last_tap:=0.
var pending:=false
var part:=3
var turn_from:=Vector3.ZERO
var caster
var at_camera:=false
func begin(port):
	q=port
	g=q.g
	g.player.position=START
	g.player.velocity=Vector3.ZERO
	g.player.rotation=Vector3.ZERO
	g.cam.position=Vector3(0,1.61,0)
	g.cam.rotation=Vector3(.863,.0,-.042)
	g.cam.fov=73.
	g.sway=.0
	g.low=false
	g.lens=false
	g.kick=.241
	g.flash=.162
	g.target=-1
	g.board=-1
	g.painting=-1
	g.points.clear()
	setup_pool()
	_update_tow_rope()
	_tools()
	_figures()
	flywheel.setup(self)
	g.sounds.clear_tail()
	g.sounds.bed("wash",-23.)
	g.sounds.bed("hall",-37.)
	g.sounds.bed("motor",-38.)
	g.sfx("cloth")
	g.hot(reel,Vector3(0,.094,0),.349,_pick,2.464)
	g.hot(chalk_tray,Vector3.ZERO,.371,read_ink,3.634)
	g.hot(halo,Vector3.ZERO,.466,read_ink,8.731)
	g.hot(patch,Vector3.ZERO,1.59,_trace_sail,4.63)
	g.hot(kat,Vector3.UP*1.1,.68,_meet,3.822)
	for j in CHIMES.NOTES:g.hot(pegs[j+1],Vector3.UP*.057,.087,_bowl.bind(j),2.9)
func _tools():
	for i in 2:
		var line=MeshInstance3D.new()
		line.mesh=ImmediateMesh.new()
		line.material_override=finish("fff9cf" if i==0 else "9efff1",1.011 if i==0 else .844)
		line.material_override.cull_mode=BaseMaterial3D.CULL_DISABLED
		line.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(line)
		if i==0:ink=line
		else:echo=line
	shadow_track=PATH.new()
	shadow_track.start_at(false)
	for i in 5:
		var splash=group(self,Vector3.ZERO,"Splash")
		for j in range(12):
			var ray=ball(splash,Vector3.ZERO,Vector3(1.,1.9,1.),"e1ffed" if j%3 else "8df2ff",.377)
			ray.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		splash.hide()
		wet.append([splash,-1.])
func _figures():
	caster=body(self,"mutsumi",Vector3(WALK_FROM,WALK_Y,WALK_Z),0.)
	caster.set_gel(Color("82dcff"),.762,.28)
	caster.portrait_pose=_cast
	pool(caster,Vector3.UP*.004,Vector2(.263,.202),.42)
	caster.hide()
	hand_ink=group(self)
	hand_nib=rod(hand_ink,Vector3.ZERO,.013,.153,"e4fff4",1.164)
	hand_ink.hide()
	hand_hit=CHALK
	kat=body(perch,"raana_bay",Vector3(.304,0,0),PI*.5)
	kat.set_gel(Color("fff2d4"),.828)
	duet.bind(kat,perch,pegs.slice(1,CHIMES.NOTES+1))
	if g.host:g.host.cat_song(1,kat)
	echo_start.resize(CHIMES.NOTES)
	echo_start.fill(-12.)
	for j in CHIMES.NOTES:
		var bowl:Node3D=pegs[j+1]
		var radius:float=CHIMES.radius(j)
		var ringlet=panel(bowl,Vector3.UP*(float(CHIMES.FILL[j])+.0011),Vector2.ONE*radius*2.,preload("res://prologue/water_tone.gdshader"))
		ringlet.rotation.x=-PI*.5
		ringlet.hide()
		resound.append(ringlet)
	pool(perch,Vector3(.27,.013,.0),Vector2(.34,.21))
var demo_shade:=.0
var demo_meshes:Array[GeometryInstance3D]=[]
var writing:=.0
var assent:=.0
const TAKE_END:=9.672

func _cast(who):
	if not who.visible:return
	# Keep the chalk in the palm after lifting it off the glass. A nod is
	# confined to the neck so that both feet and the writing grip stay put.
	var tucked:Vector3=who.global_basis*Vector3(-.03,-.066,-.048)
	var grip:Vector3=hand_hit+tucked.lerp(Vector3(-.033,.059,-.043),writing)
	HAND.reach(who,"R",grip,who.global_basis*Vector3(-.356,-1.,.08))
	q.talent.clasp(who,"R",.736)
	if assent>.0:
		who.joint("Head",Vector3(.156*assent,0.,.023*assent))
		who.joint("Neck",Vector3(.049*assent,0.,0.))
	var anchor=arm_end(who,"R")
	var reach=hand_hit-anchor
	hand_ink.global_position=anchor+reach*.39
	if reach.length()>.002:
		hand_ink.quaternion=Quaternion(Vector3.UP,reach.normalized())
		hand_nib.scale.y=clampf(reach.length()*1.29/.153,.413,1.762)
func _strike(j:int,partner:bool):
	duet.solo.answer()
	echo_start[j]=t
	step_bowl=j
	g.sounds.point(pegs[j+1],"bowl"+str(j),-10.7 if partner else -8.,1.,12.)
	if partner:g.record("duet:"+str(j))

func _bowl(j:int):
	if g.player.position.y<8. or j<0 or j>=CHIMES.NOTES or not upper:return
	if not _close_to_keys():return
	_meet()
	if last_key==j and t-last_tap<.054:return
	last_key=j
	last_tap=t
	_strike(j,false)
	g.record("bowl:"+str(j))
	if practice.size()>=16:practice.pop_front()
	practice.append(j)
	if practice.slice(-CALL.size())==CALL or practice.slice(-7)==[0,1,2,3,4,5,6] or practice.slice(-6)==[0,2,1,3,2,0]:
		if duet.solo.ready():kat.play("nod",.865,g.cam.global_position)
		g.flag("water_chime")
		cadence=ANSWER.duplicate()
		next_hit=t+.337
		g.record("bowl:answer")

func _play_along():
	for j in CHIMES.NOTES:
		var ringlet=resound[j]
		var passed:float=t-echo_start[j]
		if passed>.713:
			if ringlet.visible:ringlet.hide()
			continue
		ringlet.show()
		ringlet.material_override.set_shader_parameter("elapsed",passed)
	if not upper or g.player.position.distance_to(perch.global_position)>5.36:
		sounding=-1
		cadence.clear()
		return
	if not duet.solo.ready():return
	if show_phrase:
		show_phrase=false
		q.voice("chapter1_raana_found",1.544)
		kat.play("nod",1.79,g.cam.global_position)
		if kat.has_method("speak"):kat.speak(.854)
		next_call=2.374
		if cadence.is_empty() and practice.is_empty():cadence=CALL.duplicate()
		next_hit=t+.377
	if sounding>=0 and t>=impact_at:
		_strike(sounding,true)
		sounding=-1
	if not cadence.is_empty() and t>=next_hit and sounding<0:
		sounding=cadence.pop_front()
		duet.hit(sounding)
		impact_at=t+.2
		next_hit=t+(.517 if cadence.size()==2 else .363)

func _meet():
	if g.player.position.y<8. or not upper:return
	if secret_seen:return
	secret_seen=true
	if is_instance_valid(kat):kat.set_meta("spent",true)
	g.flag("raana:01")
	show_phrase=true

func _hidden(dt):
	duet.solo.tick(dt,g.sounds)
	_play_along()
	if next_call>=.0:
		next_call-=dt
		if next_call<0.:q.voice("chapter1_raana_nyamu",2.56)
	var pos:Vector3=g.player.position
	var d=pos.distance_to(perch.global_position)
	if d<3.91 and pos.y>8.1 and glance(kat.global_position+Vector3.UP*1.197,.741,4.128):_meet()
	if d>6. or not ducks_done:return
	if not duet.solo.ready():return
	var listen:=sounding>=0 or t-last_tap<.684
	kat.gaze=pegs[(sounding if sounding>=0 else step_bowl)+1].global_position if listen or not secret_seen or d>=4.4 else g.cam.global_position
var pickup_angle:=Vector2.ZERO
var pickup_cancelled:=false
func _finder_near()->bool:
	var p:Vector3=g.player.position
	var delta=Vector2(p.x-FINDER.x,p.z-FINDER.z)
	return wake>=1.373 and not cam_owned and lift<=.0 and p.y>-.22 and p.y<1.17 and delta.length()<=1.75 and (delta.length()<.61 or glance(FINDER+Vector3.UP*.11,.706,2.52))
func _pick():
	if not _finder_near():return
	finder_pool.hide()
	finder_light.hide()
	lift=.001
	pickup_angle=Vector2(g.player.rotation.y,g.cam.rotation.x)
	pickup_cancelled=false
	lift_start=reel.global_transform
	g.sfx("pickup")
	g.player.velocity=Vector3.ZERO
	g.record("finder:caught")
func _catch_lens(dt):
	if lift<=0 or cam_owned:return
	lift+=dt
	var w=smoothstep(.0,.446,lift)
	# Follow the strap from the landing pad into the eyepiece. Turning the
	# mouse always takes control back, including while the strap is rising.
	if not pickup_cancelled and not g.controls.prefs.reduced and pickup_angle.y<-.09:
		var track:Vector3=CHALK+Vector3(2.51,.16,0.)-g.cam.global_position
		var angle:=atan2(-track.x,-track.z)
		var rise:=smoothstep(.062,.442,lift)
		g.cam.rotation.x=lerpf(pickup_angle.y,atan2(track.y,Vector2(track.x,track.z).length()),rise)
		g.player.rotation.y=lerp_angle(pickup_angle.x,angle,rise)
	var pose:Transform3D=g.cam.global_transform*Transform3D(Basis.from_euler(Vector3(.111,-.2,.02)),Vector3(.076,-.081,-.43))
	reel.global_transform=lift_start.interpolate_with(pose,w)
	reel.scale=Vector3.ONE*lerpf(1.,.646,w)
	if w>=.996:
		cam_owned=true
		reel.hide()
		g.prop.show()
		g.prop.time=0.
		g.kick=.309
		g.flag("tidal_finder")
		g.sfx("cap")
		# The upward end of the pickup crosses the player's eye. Stay there until they lower it.
		g.lens=true
		lens_changed()
func try_lens()->bool:
	if busy() and not brush:return true
	if not cam_owned:return true
	return false
func lens_changed():
	if g.lens and cam_owned:
		if not film:
			film=true
			g.sounds.chapter_gate=true
			g.sounds.underscore("voyage",-17.)
			g.sounds.bed("wash",-16.)
			g.sounds.bed("motor",-24.5)
			g.flag("tidal_loop")
			g.record("set_running")
		if demo<0. and not ducks_done:
			demo=0.
func shoot():
	if not cam_owned or busy():return
	g.sfx("snap")
	g.flash=.89
	g.kick=.57
	if (upper or (caster.visible and glance(caster.global_position+Vector3.UP*1.26,.9,13.))) and g.host and DisplayServer.get_name()!="headless" and not g.host.has_mark("album:08:old:cucumber"):
		g.host.album_obj("08:old:cucumber",get_viewport().get_texture().get_image())
func _demo_exposure(dt:float,showing:bool):
	var next:=move_toward(demo_shade,1. if showing else .0,dt*5.2)
	if next==demo_shade:return
	if demo_meshes.is_empty():
		for piece in caster.find_children("*","GeometryInstance3D",true,false):
			demo_meshes.append(piece)
		demo_meshes.append(hand_nib)
	demo_shade=next
	var veil:=1.-smoothstep(.0,1.,next)
	for piece in demo_meshes:piece.transparency=veil
	caster.visible=next>.0
	hand_ink.visible=caster.visible

func _demo(dt:float):
	if demo<0. or ducks_done or not g.lens or brush:
		if echo.visible and not ducks_done and not brush:_reset_ducks()
		echo.hide()
		_demo_exposure(dt,false)
		return
	if demo<.531 and not glance(CHALK+Vector3(.921,.095,0),.708,13.331):return
	_demo_exposure(dt,true)
	demo=fposmod(demo+dt,TAKE_END)
	echo.visible=demo<6.38
	var fraction=clampf((demo-.917)/2.73,0.,1.)
	var d=Vector2(-2.786+4.436*fraction,1.018+.194*sin(PI*fraction)-.049*fraction)
	if demo<.94:
		shadow_track.start_at(false)
		echo.mesh.clear_surfaces()
	elif demo<3.677:
		shadow_track.add(d-shadow_track.points[-1])
		_ribbon(echo,shadow_track,false)
	# The presenter has a dry, finite walk behind the chart. Watch the
	# catch, acknowledge the player, turn and retrace it without a cut.
	var back:=clampf((demo-6.237)/2.795,.0,1.)
	var lane:=clampf(fraction-back,.0,1.)
	caster.position=Vector3(lerpf(WALK_FROM,WALK_TO,lane),WALK_Y,WALK_Z)
	var turn_in:=smoothstep(.381,.917,demo)-smoothstep(3.448,4.731,demo)
	var turn_back:=smoothstep(5.716,6.237,demo)-smoothstep(9.032,9.591,demo)
	caster.rotation.y=.928*turn_in-1.571*turn_back
	var walking:=fraction>.0 and fraction<1. or back>.0 and back<1.
	caster.velocity=1.464 if walking else .0
	caster.posture="walk" if walking else "idle"
	writing=smoothstep(.264,.917,demo)-smoothstep(3.648,4.133,demo)
	var rest:Vector3=caster.to_global(Vector3(-.189,1.05,.257))
	hand_hit=rest.lerp(_map(d,false),writing)
	assent=smoothstep(5.0,5.233,demo)-smoothstep(5.24,5.578,demo)
	var look:Vector3=g.cam.global_position.lerp(hand_hit,writing)
	look=look.lerp(bucket.global_position,smoothstep(3.667,4.209,demo)-smoothstep(4.648,4.999,demo))
	caster.gaze=look.lerp(caster.to_global(Vector3(.0,1.38,2.)),turn_back)
	if demo>=1. and demo-dt<1.:g.sounds.point(caster,"chalk",-5.)
	if demo<3.694 and demo>.985 and fposmod(demo,.465)<dt:g.sounds.point(caster,"chalk",-8.,.915)
	# One of the key-wound toys follows the unfinished trace, returns with the rewinding frame.
	var lead=springs[0]
	if demo<.9:
		lead[0].position=CHALK+Vector3.LEFT*.317
	elif demo<4.:
		var at=shadow_track.sample(maxf(-.317,shadow_track.travel-.427))
		lead[0].position=Vector3(at.x,at.y,-3.152)
	elif demo<4.924:
		var w=smoothstep(4.,4.92,demo)
		lead[0].position=Vector3(1.233+w*1.309,1.02-.78*w*w,-3.153)
		if w>.98 and w<1. and demo-dt<4.864:g.sounds.point(bucket,"duck",-8.)
	elif demo<5.348:lead[0].position=Vector3(2.542,.24,-3.153)
	else:
		lead[0].position=Vector3(2.542,.24,-3.153).lerp(CHALK+Vector3.LEFT*.317,smoothstep(5.335,6.494,demo))
func _aside(id:String):
	if not g.host or noted.has(id) or t<next_aside:return
	next_aside=t+.21
	if g.host.voice(id):
		noted[id]=true
		g.record("noticed:"+id)

func _prompts(dt):
	if pending or g.rewinding or wake<1.373:return
	if not cam_owned:
		if lift<=.0 and glance(FINDER+Vector3.UP*.117,.86,4.26):_aside("1.near_camera")
		return
	if _on_boat() and flight_t<0. and hinge<0.:
		_aside("1.near_sail")
		if not busy() and not sail_seen and not upper and g.player.is_on_floor() and g.player.velocity.length()<.83 and glance(patch.global_position,.558,4.72):
			skim_hold+=dt
			if skim_hold>.183:_preview(false)
		else:skim_hold=0.
	elif upper and g.player.position.y>8. and g.player.position.distance_to(perch.global_position)<3.98:
		if secret_seen and duet.solo.ready() and next_call<0. and _bowl_at()!=-1:_aside("1.near_bowls")
	elif not busy() and _at_board() and (glance(chalk_tray.global_position,.771,3.74) or glance(halo.global_position,.82,8.4)):
		_aside("1.near_chalk")

func teach_cue()->String:
	if pending or wake<1.373 or g.rewinding or lift>0. and not cam_owned:return ""
	if not cam_owned:return "1.teach_pickup_cam"
	if brush and not chalk_known:return "1.teach_chalk"
	return ""

func objective_cue()->String:
	if flywheel.step and g.player.position.z< -17.32:return flywheel.objective()
	if not cam_owned or pending or flight_t>=.0:return ""
	if upper or g.player.position.y>4.:return "1.upper_bowls"
	return "1.sail" if ducks_done else "1.tide"

func first_cue()->String:
	if brush:return "#3" if chalk_known else ""
	if busy() or not cam_owned:return ""
	if _at_exit():return "key.1.enter_next|extra"
	if flywheel._near():return "1.chalk|action"
	if _bowl_at()>=0:return "key.1.bowl|action"
	if _on_boat() and glance(patch.global_position,.53,4.68):return "1.chalk|action"
	if _at_board() and not ducks_done and (glance(chalk_tray.global_position,.824,3.64) or glance(CHALK+Vector3.RIGHT*2.64,.851,8.39)):return "1.chalk|action"
	return ""

func _close_to_keys()->bool:
	if not upper or not is_instance_valid(perch) or g.player.position.y<8.1:return false
	var target:Vector3=perch.to_global(Vector3(.79,.8,0.))
	return g.cam.global_position.distance_to(target)<3.21

func _bowl_at()->int:
	if not upper or g.player.position.y<8.1 or not is_instance_valid(perch):return -1
	var eye:Vector3=g.cam.global_position
	var axis:Vector3=-g.cam.global_basis.z
	var best:float=.108
	var choice:=-1
	for j in CHIMES.NOTES:
		var d:Vector3=pegs[j+1].global_position+Vector3.UP*.064-eye
		if axis.dot(d)<=0. or d.length()>2.89:continue
		var dist:float=axis.cross(d).length()
		if dist<best:
			best=dist
			choice=j
	return choice

func focus_world()->Vector3:
	if busy() or g.rewinding or not is_instance_valid(reel):return Vector3.INF
	if not cam_owned:
		if _finder_near():return FINDER+Vector3.UP*.178
		return Vector3.INF
	if flywheel.step and not g.lens and flywheel.focus()!=Vector3.INF:return flywheel.focus()
	var hit=_bowl_at()
	if hit>=0:return pegs[hit+1].global_position+Vector3.UP*.112
	if _on_boat() and glance(patch.global_position,.53,4.68):return sheet.to_global(Vector3(-1.178,-.592,.069))
	if _at_board() and not ducks_done and glance(chalk_tray.global_position,.714,3.64):return loose.global_position+Vector3.UP*.027
	return Vector3.INF

func nearby()->bool:
	if busy():return false
	if not cam_owned:return _finder_near()
	if _at_exit() or flywheel._near():return true
	if _bowl_at()>=0:return true
	if _on_boat():return glance(patch.global_position,.67,4.6)
	return _at_board() and glance(CHALK+Vector3.RIGHT*2.64,.83,9.712)
func _at_board()->bool:
	var p=g.player.position
	return cam_owned and not ducks_done and film and p.z>.311 and p.z<5.813 and absf(p.x)<3.39 and p.y<1.
func _on_boat()->bool:
	var p=g.player.position
	return cam_owned and racked>.997 and p.z< -2.62 and p.z> -6.623 and p.x>1.743 and p.x<5.314 and p.y<1.
func _at_exit()->bool:
	return part==4 and ducks_done and not busy() and flywheel.exit_available()

func _enter_school():
	pending=true
	g.player.velocity=Vector3.ZERO
	g.sfx("flutter")
	g.record("curtain:02")
	g.flag("ACH_MAIN_01")
	g.changeover()

func interact()->bool:
	if not cam_owned:
		_pick()
		return true
	if busy():return true
	if g.lens:
		if g.target>=0 and g.targets[g.target][0]==kat and not secret_seen:_meet()
		g.release_shutter()
		return true
	if flywheel.interact():return true
	var bowl=_bowl_at()
	if bowl>=0:
		_bowl(bowl)
		return true
	if _on_boat() and glance(patch.global_position,.466,4.561):
		_trace_sail()
		return true
	if _at_board() and (glance(Vector3(0,1.05,-3.25),.455,9.29) or glance(chalk_tray.global_position,.746,3.64) or glance(halo.global_position,.741,8.46)):
		read_ink()
		return true
	return false
func read_ink():
	if not cam_owned or not film:return
	if _at_board():_start_brush(false)
func _trace_sail():
	if not _on_boat():return
	if not sail_seen and not upper:
		_preview(true)
		return
	_start_brush(true)

func _preview(enter:bool):
	if skim>=0.:return
	sail_seen=true
	aiming_sail=enter
	skim=0.
	skim_hold=0.
	skim_pose=g.cam.global_transform
	skim_fov=g.cam.fov
	g.player.velocity=Vector3.ZERO
	g.prop.hide()
	g.record("sail:look")
	_aside("1.near_sail")

func _stop_preview():
	# Close the crane shot at the same speed even when the player skips it.
	if skim<.554:skim=1.948-skim
	elif skim<1.394:skim=1.394

func _vista(dt):
	skim+=dt
	var w=smoothstep(.0,.554,skim)*(1.-smoothstep(1.394,1.948,skim))
	var head=Vector3(2.713,5.69,-3.178)
	var crane=Transform3D(Basis.looking_at(head.direction_to(Vector3(.391,8.083,-14.621)),Vector3.UP),head)
	g.cam.global_transform=skim_pose.interpolate_with(crane,w)
	g.cam.fov=lerpf(skim_fov,52.,w)
	g.player.velocity=Vector3.ZERO
	if skim<1.948:return
	skim=-1.
	g.cam.global_transform=skim_pose
	g.cam.fov=skim_fov
	g.prop.visible=cam_owned
	g.record("sail:return")
	if aiming_sail and _on_boat():
		_start_brush(true)
		point_mode=not Input.is_action_pressed("action")
	aiming_sail=false
func _start_brush(on_sail:bool,relay:=false):
	if brush or trial>=.0 or hinge>=.0 or flight_t>=0. or reverse>=0.:return
	if return_time>=0.:return
	brush=true
	preview_hit=""
	sail_draw=on_sail
	pan=0.
	brush_clock=0.
	pitch_step=.0
	point_mode=false
	easing_out=false
	strokes.start_at(on_sail)
	point_end=strokes.start
	if on_sail:
		patch.material_override.set_shader_parameter("course",-1.)
		patch.material_override.set_shader_parameter("ready",1.)
	g.lens=false
	demo=-1.
	echo.hide()
	if not relay:_reset_ducks()
	grab_lens=false
	g.prop.hide()
	loose.hide()
	old_eye=g.cam.global_transform
	old_bearing=g.cam.rotation
	old_fov=g.cam.fov
	g.player.velocity=Vector3.ZERO
	g.sfx("pencil")
	ink.position=Vector3.ZERO
	ink.mesh.clear_surfaces()
	ink.material_override=finish("0d495c",.254) if on_sail else finish("fff9cf",1.011)
	ink.material_override.cull_mode=BaseMaterial3D.CULL_DISABLED
	ink.show()
	distance_sound=.0
	g.record("sail:chalk" if on_sail else "wave:chalk")
func _map(uv:Vector2,cloth:bool)->Vector3:
	if flywheel.drawing>=0:return flywheel.surface(uv)
	return sheet.to_global(Vector3(uv.x,uv.y,.032)) if cloth else Vector3(uv.x,uv.y,GLASS_Z+.009)
func _ribbon(node,track,cloth):
	var geo:ImmediateMesh=node.mesh
	geo.clear_surfaces()
	if track.points.size()<2:return
	var width=.027 if not cloth else .023
	var normal=sheet.global_basis.z.normalized() if cloth else Vector3.BACK
	for j in 3:
		var r=[width,width*.092,width*.137][j]
		var dz=[.0,.033,-.034][j]
		geo.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
		var side=Vector3.UP
		for i in track.points.size():
			var pt:Vector3=_map(track.points[i],cloth)
			var v=_map(track.points[mini(i+1,track.points.size()-1)],cloth)-_map(track.points[maxi(i-1,0)],cloth)
			if v.length()>.0001:side=normal.cross(v.normalized())
			var u=track.dist[i]
			var noise=cos(66.3*u+1.44*j)+.4*sin(92.*u)
			var gap=dz+(.0026+.00041*j)*noise
			for v1 in [pt+side*(gap+r),pt+side*(gap-r)]:
				geo.surface_set_normal(normal)
				geo.surface_add_vertex(v1)
		geo.surface_end()
	# The end of a compressed chalk always leaves the foot of the nib.
	geo.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in [0,track.points.size()-1]:
		var p=_map(track.points[i],cloth)
		for k in 18:
			var a=k*TAU/18.
			var b=a+TAU/18.
			var h=(p-_map(track.points[i]+Vector2(1.,0.),cloth)).normalized()
			var y=h.cross(normal)
			for v in [p,p+(h*cos(a)+y*sin(a))*width,p+(h*cos(b)+y*sin(b))*width]:
				geo.surface_set_normal(normal)
				geo.surface_add_vertex(v)
	geo.surface_end()
func paint(delta:Vector2):
	if not brush:return
	var height:float=g.cam.get_viewport().get_visible_rect().size.y
	var gain:float=float(g.controls.prefs.speed)*(4.37 if sail_draw else 7.461)/maxf(height,134.)
	var uv=Vector2(delta.x,-delta.y)*gain
	point_end=(point_end+uv).clamp(strokes.low,strokes.high)
	if strokes.link(point_end) if point_mode else strokes.add(uv):
		pitch_step=minf(1.,pitch_step+uv.length()*1.24)
		_ribbon(ink,strokes,sail_draw)
		if flywheel.drawing>=0:
			flywheel.preview(strokes)
		else:
			var prev_r:=preview_hit
			var cur_r:String=strokes.compute()
			preview_hit=cur_r
			if sail_draw:
				patch.material_override.set_shader_parameter("course",1. if cur_r=="gantry" else (.0 if cur_r=="sky" else -1.))
				if cur_r in ["gantry","sky"] and prev_r!=cur_r:
					g.sounds.play_cue("click",-8.,1.52 if cur_r=="gantry" else 1.32)
			elif cur_r in ["bell","catch"] and prev_r!=cur_r:
				g.sounds.play_cue("click",-8.,1.62 if cur_r=="bell" else 1.36)
		if brush_clock>=distance_sound:
			distance_sound=brush_clock+.169
			g.sounds.play_cue("chalk",-1.,.864+pitch_step*.282)
func _release():
	if not brush:return
	if flywheel.drawing>=0:
		flywheel.release()
		return
	var res=strokes.compute()
	if res=="":
		point_mode=true
		g.record("chalk:anchor")
		return
	if point_mode:g.record("chalk:link")
	else:g.record("chalk:drag")
	outcome=res
	history.append(res)
	chalk_known=true
	released_at=brush_clock
	g.record("stroke:"+outcome)
	brush=false
	preview_hit=""
	return_time=.0
	if sail_draw:
		if res=="stall":
			easing_out=true
			ink.hide()
			g.sfx("flap")
			patch.material_override.set_shader_parameter("wind",.52)
			g.record("sail:stall")
			return
		# Set both feet on the springboard while the chalk close-up still
		# owns the camera. Return to this mark before the rotating sail lifts.
		var prior:Transform3D=g.cam.global_transform
		old_eye.origin+=TAKEOFF-g.player.position
		g.player.position=TAKEOFF
		g.cam.global_transform=prior
		g.sfx("flap")
		hinge=0.
		lofted=res=="gantry"
		q.voice("sail_launch_high",2.641)
		return
	trial=.0
	last_wheel=-1.
	g.sounds.play_cue("roll",-4.,1.09)
func _put_away():
	if not brush:return
	if flywheel.drawing>=0:
		flywheel.cancel_stroke()
		return
	brush=false
	easing_out=true
	released_at=brush_clock
	return_time=0.
	ink.hide()
	g.sfx("pencil")
	g.record("chalk:put_away")

func handle(e)->bool:
	if flywheel.consume(e):return true
	# The only entry is a new press of the rebindable E control. Walking,
	# jumping, holding it on approach or firing the shutter never commits.
	if e.is_action_pressed("extra") and _at_exit():
		_enter_school()
		return true
	if skim>=.0:
		if e.is_action_pressed("action") or e.is_action_pressed("extra"):
			aiming_sail=true
		if e.is_action_pressed("lens") or e.is_action_pressed("retry"):
			aiming_sail=false
			_stop_preview()
		return true
	if lift>0. and not cam_owned and e is InputEventMouseMotion and e.relative.length()>2.:
		pickup_cancelled=true
	if not brush:
		if e is InputEventKey and not busy() and _close_to_keys():
			var note:=CHIMES.note(e,g.controls.keys)
			if note>=0:
				_bowl(note)
				return true
		if e.is_action_pressed("retry") and not pending:
			cancel()
			return false
		if e.is_action_pressed("extra") and not busy():
			g.interact()
			return true
		if wake<1.373 or pending or flight_t>=.0 or hinge>=.0 or reverse>=.0:return true
		if return_time>=.0:return true
		return false
	if e is InputEventMouseMotion:paint(e.relative)
	elif e.is_action_pressed("lens") or e.is_action_pressed("retry") or e.is_action_pressed("extra"):
		_put_away()
	elif e.is_action_released("action"):_release()
	elif e.is_action_pressed("action") and point_mode:
		if strokes.travel>=(.41 if sail_draw else .26):_release()
		else:
			# Re-grabbing near the origin changes a tap into a held stroke.
			point_mode=false
			strokes.start_at(sail_draw)
			if flywheel.drawing>=0:strokes.span=3.433 if flywheel.drawing!=2 else 4.915
			point_end=strokes.start
			ink.mesh.clear_surfaces()
	return true
func _frame_draw(dt):
	brush_clock+=dt
	if brush:pan=minf(1.,pan+dt*2.864)
	var w=smoothstep(0.,1.,pan)
	var f=g.cam.get_viewport().get_visible_rect().size
	var aspect:float=f.x/maxf(f.y,1.)
	var target=DECK+Vector3(0,.428,.576) if sail_draw else RAIL
	target.z+=maxf(.0,(1.624/aspect-1.)*(2.55 if sail_draw else 4.92))
	if flywheel.drawing>=0:target=flywheel.cam_position(aspect)
	var at=Transform3D(Basis.IDENTITY,target)
	var widen=59.2 if not sail_draw else 63.9
	if flywheel.drawing>=0:widen=52.61
	var k=smoothstep(.023,.418,brush_clock if brush else released_at)
	if not brush:
		return_time+=dt
		var end=smoothstep(.0,.351,return_time) if easing_out or sail_draw or outcome=="reverse" else smoothstep(.857,1.412,return_time)
		w*=1.-end
		k*=1.-smoothstep(0.,.19,return_time)
		if end>=.99998:
			_finish_pan()
			return
	g.cam.fov=lerpf(old_fov,widen,w)
	g.cam.global_transform=old_eye.interpolate_with(at,w)
	pitch_step=move_toward(pitch_step,.0,dt*3.12)
	tracer=_map(strokes.points[-1],sail_draw)
	line_grip(tracer,k,pitch_step)
	if ink.visible and (sail_draw or stroke_dirty):_ribbon(ink,strokes,sail_draw)
	stroke_dirty=false
func _finish_pan():
	fingers.hide()
	g.cam.global_transform=old_eye
	g.cam.fov=old_fov
	g.prop.visible=cam_owned and hinge<0 and flight_t<0 and reverse<0
	return_time=-1.
	easing_out=false
	patch.material_override.set_shader_parameter("course",-1.)
	patch.material_override.set_shader_parameter("ready",.0)
	if not brush and trial<0.:ink.hide()
	loose.visible=not brush and not ducks_done
var stroke_dirty:=false
func _reset_ducks():
	for i in springs.size():
		var o=springs[i][0]
		o.position=CHALK-Vector3.RIGHT*(.317+i*.507)
		o.rotation=Vector3.ZERO
		o.show()
func _go_ducks(dt):
	for i in springs.size():
		var wh=springs[i][1]
		if wh:wh.rotation.y-=dt*(18. if trial>=0. else 2.65+.13*i)
		if trial<0. and not brush and demo<0. and not ducks_done:
			var t0=maxf(.0,sin(t*3.9-.64*i))
			springs[i][2].rotation.z=.049*t0
	for w in wet:
		if w[1]<0.:continue
		w[1]+=dt
		var u=w[1]
		for j in w[0].get_child_count():
			var drop=w[0].get_child(j)
			var angle=j*2.399
			drop.position=Vector3(cos(angle)*u*(1.51+.07*j),.04+u*(3.189+.218*j)-8.946*u*u,sin(angle)*u*1.63)
			drop.scale=Vector3(.048,.093,.045)*clampf(1.-u*1.79,.02,1.)
		if u>.576:
			w[0].hide()
			w[1]=-1.
	if trial<.0:return
	trial+=dt
	var late=strokes.arrive(4)
	for i in springs.size():
		var m=springs[i][0]
		var moment=strokes.arrive(i)
		var at=strokes.pose(trial,i)
		var right=cos(at.z)>=.0
		var back=trial-moment
		var origin=Vector3(at.x,at.y,-3.25)
		m.position=origin
		m.rotation=Vector3(0,.0 if right else PI,clampf(asin(clampf(sin(at.z),-1.,1.)),-1.14,1.14))
		if trial>=.317/5.92+i*.507/5.92 and last_wheel<i:
			last_wheel=i
			g.sounds.point(m,"tap"+str(i%3),-10.,.86+i*.088)
		if back<.0:continue
		if back<dt+.0002:
			if i==0:_result(outcome)
			if outcome=="splash":_splash(i,m.position)
			if outcome=="catch":g.sounds.point(bucket,"tap"+str((i+1)%3),-5.41,.75+.11*i)
			if outcome=="bell":g.sounds.point(amber,"smallbell",-6.-1.78*i,.786+i*.101)
		if outcome=="reverse":
			if i==0 and reverse<0:reverse=.0
			var v=smoothstep(.0,.692,back)
			m.position=origin.lerp(rebuff+Vector3((i-2.)*.18,.84,.414-.093*i),v)+Vector3.UP*sin(v*PI)*.47
			m.rotation.y=lerp_angle(PI,.0,v)
			m.rotation.z=sin(back*17.+1.44*i)*.294
			if back>.713:m.hide()
		elif outcome=="catch":
			var end=bucket.position+Vector3((2-i)*.181,.097,-.143 if i%2 else .112)
			m.position=origin.lerp(end,smoothstep(0.,.213,back))+Vector3.UP*(.2*absf(sin(back*18.))*exp(-back*5.))
			m.rotation.y=.21*i
			m.rotation.z=.108*sin(18.*back)
		elif outcome=="bell":
			var a=minf(back,.777)
			m.position=origin+Vector3(.67*a,.668*a-5.54*a*a,.83*a)
			m.rotation.z=6.*a
			if back>.746:
				m.position=bucket.global_position+Vector3(.156*i-.34,.116,.131*(i%2))
				m.rotation.z=.0
		else:m.hide()
	if trial>late+(1.66 if outcome=="bell" else 1.15) and outcome!="reverse":
		trial=-1.
		ink.hide()
		if ducks_done:
			for i in springs.size():springs[i][0].visible=false
		else:
			_reset_ducks()
			g.sfx("clicker")
func _splash(i,p):
	var sp=wet[i][0]
	sp.position=Vector3(p.x,WATERLINE,p.z)
	wet[i][1]=.0
	sp.show()
	g.sounds.point(sp,"splash",-6.6,.79+.093*i)
func _result(kind):
	if kind=="reverse":
		rebuff=g.player.position
		q.voice("ducks_reverse_knock",2.46)
		g.sounds.point(springs[0][0],"duck",-1.,.794)
		return
	if kind=="bell":
		ringing=1.98
		bell_hit=true
		q.voice("ducks_bell_hit",2.63)
		g.sounds.point(amber,"bell",-2.,.917)
		g.flag("bell_duck")
	if kind=="bell" or kind=="catch":
		g.kick=.33
		if not ducks_done:
			ducks_done=true
			dock_timer=.0
			g.flag("duck_towed")
			g.sounds.point(boat,"pull",-5.12,.864)
			g.sounds.play_cue("duck",-3.,1.16)
func _dock(dt):
	if ringing>0.:
		ringing=move_toward(ringing,.0,dt)
		amber.rotation.z=.52*sin((1.98-ringing)*9.2)*ringing/1.98
		if clapper:clapper.rotation.z=.806*sin((1.98-ringing)*14.5)*ringing/1.98
		pegs[0].light_energy=2.341+ringing*1.57
	if dock_timer<0.:
		boat.position.y=.018+.071*sin(t*1.738)
		_update_tow_rope()
		return
	loose.hide()
	dock_timer+=dt
	var w=smoothstep(.366,2.146,dock_timer)
	var dip=smoothstep(.04,.819,dock_timer)
	chart.position.y=1.625-4.842*smoothstep(.373,1.341,dock_timer)
	chart.visible=chart.position.y> -2.732
	if not sail_draw and ink.visible:
		ink.position.y=chart.position.y-1.625
		if not chart.visible:ink.hide()
	var height=8.031*smoothstep(.339,2.12,dock_timer)
	bell_carrier.position.y=3.138+height
	pegs[0].position.y=2.746+height
	for line in bell_lines:
		line.scale.y=(10.934-height)/10.934
		line.position.y=5.564-height*.5
	var sway=absf(sin(dock_timer*13.86))*exp(-dock_timer*1.89)
	bucket.position.y=lerpf(.186,-1.343,dip)-.163*sway
	bucket.rotation.z=-.18*sway
	if dip>.997:bucket.hide()
	boat.position.z=lerpf(-8.946,-4.631,w)
	boat.position.y=.124*sin(t*2.657)*(1.-w)
	_update_tow_rope()
	var stretch=smoothstep(1.761,2.49,dock_timer)
	sheet.scale.y=maxf(.034,stretch)
	patch.material_override.set_shader_parameter("wind",.0 if (brush or return_time>=0.) and sail_draw else (.349 if hinge>=0. else .119+.054*sin(t*1.742)))
	if stretch>.016 and not gangway.visible:
		gangway.show()
		g.sounds.point(gangway,"rail",-6.,.81,21.)
	if stretch>.02 and racked<.997:gangway.rotation.x=-(1.-stretch)*1.421
	if stretch>=.997 and racked<.997:
		gangway.rotation.x=.0
		g.active(gangway,true)
		mat_ready()
	racked=stretch
	if ducks_done and t>2. and _on_boat() and not sailed:
		sailed=true
		part=4
		g.sfx("drop")
		g.save_point(Vector3(3.355,.073,-3.834),.0)
	if dock_timer>4.46:dock_timer=4.48
func mat_ready():
	if g.recalling:return
	g.sounds.point(gangway,"knock",-2.,.73)
	g.save_point(Vector3(.565,.067,1.914),-.255)
func _recoil(dt):
	var last=reverse
	reverse+=dt
	if reverse>.38 and last<=.38:
		g.sounds.play_cue("duck",2.,1.243)
	if reverse>=.635:
		if return_time>=0.:_finish_pan()
		var v=smoothstep(.635,1.328,reverse)
		g.cam.rotation.z=.316*sin(PI*v)
		g.cam.rotation.x=lerpf(.124,-.843,v)
		g.player.position=rebuff+Vector3(-.934*v,1.236*sin(PI*v)-1.388*v*v,-3.9*v)
		g.player.velocity=Vector3.ZERO
		g.prop.hide()
	if reverse>1.319:
		g.sfx("plunge")
		reverse=-1.
		g.fail("backwash")
func flight_position(at:float,drift:float)->Vector3:
	var u:=clampf(at/air_time,0.,1.)
	# The ascending launch happens behind the spar. Wind begins pushing the
	# player forward only as the feet clear the top line at +4.145 m.
	var along:=.057*u+.943*smoothstep(.193 if lofted else .292,1.,u)
	var route:=arc_start.lerp(arc_end,along)
	route.y=arc_start.y+at*(vertical_speed-.5*FLIGHT_GRAVITY*at)
	var shoulder:=smoothstep(.226,.489,u)
	var free_x:=route.x+drift*shoulder
	if lofted:
		# Slings hang at x=-.32,2.03 on z=-11.27. Pass through the real gap,
		# then hand back the full lateral control before touching down.
		var lane:=smoothstep(-9.52,-10.81,route.z)*(1.-smoothstep(-11.84,-12.98,route.z))
		var beyond:=smoothstep(-11.84,-12.98,route.z)
		free_x=lerpf(free_x,clampf(free_x,-1.595,.559),beyond)
		route.x=lerpf(free_x,.841+.424*drift,lane)
	else:
		route.x=clampf(free_x,2.423,4.863)
	return route

func _launch(dt):
	if hinge>=.0:
		hinge+=dt
		var w=smoothstep(.192,.781,hinge)
		cradle.rotation.x=PI*w
		patch.material_override.set_shader_parameter("wind",.962)
		g.kick=.34*w
		if hinge<.633:return
		hinge=-1.
		cradle.rotation.x=PI
		if return_time>=0.:_finish_pan()
		g.prop.hide()
		arc_start=g.player.position
		arc_end=Vector3(-.961,9.213,-13.053) if lofted else SKY_ENTRY
		var tip1:Vector2=strokes.tangent()
		var extra=clampf((strokes.max_y-strokes.start.y)*.71+.27*tip1.y,.0,1.57)
		arc_end.z-=maxf(.0,extra-.83)*.48
		arc_end.x+=minf(strokes.travel-1.91,1.)*.218
		if lofted:arc_end.x+=.27*tip1.x
		# Bound the *feet* apex, not the duration. Both the capsule and
		# camera pass over the mast. A low stroke then sails under the truss,
		# while a high stroke clears the deck between the two cable drops.
		var peak:float=(10.28 if lofted else 5.929)+extra*(.21 if lofted else .066)
		vertical_speed=sqrt(2.*FLIGHT_GRAVITY*(peak-arc_start.y))
		air_time=(vertical_speed+sqrt(2.*FLIGHT_GRAVITY*(peak-arc_end.y)))/FLIGHT_GRAVITY
		air_drift=.0
		direction=(arc_end-arc_start)/air_time
		direction.y=0.
		flight_t=0.
		turn_from=g.cam.rotation
		loose.hide()
		g.player.velocity=Vector3.ZERO
		g.lens=false
		g.sounds.play_cue("swoop",2.,.731)
		g.sounds.bed("wind",-12.1)
		return
	if flight_t<0.:return
	flight_t=minf(air_time,flight_t+dt)
	var axis:float=Input.get_axis("left","right") if not g.automated else g.sim_axis.x
	var k=smoothstep(.0,.52,flight_t)
	air_drift=clampf(air_drift+axis*dt*1.526,-1.241,1.241)
	g.player.position=flight_position(flight_t,air_drift)
	var yspeed=vertical_speed-FLIGHT_GRAVITY*flight_t
	var want=atan2(-direction.x,-direction.z)
	g.player.rotation.y=lerp_angle(g.player.rotation.y,want,1.-exp(-4.833*dt))
	g.cam.rotation.x=lerpf(turn_from.x,clampf(yspeed*.066,-.396,.529),k)
	if not g.controls.prefs.reduced:g.cam.rotation.z=.033*sin(flight_t*4.372)-.031*axis
	g.cam.fov=72.+11.62*sin(smoothstep(.0,air_time,flight_t)*PI)
	if flight_t>=air_time:
		g.player.position.y=arc_end.y
		g.prop.show()
		g.player.velocity=direction*.137
		g.player.velocity.y=-.62
		g.kick=.584
		g.sounds.bed("wind",-32.)
		g.sfx("drop")
		g.cam.fov=72.
		g.cam.rotation.z=.0
		g.cam.rotation.x=-.113
		flight_t=-1.
		if lofted:
			upper=true
			on_perch=true
			g.flag("ACH_SKILL_01")
			g.record("land:balcony")
			g.save_point(Vector3(-.731,9.194,-13.011),PI*.484)
		else:
			g.player.rotation.y=.0
			g.record("land:opening")
			g.save_point(SKY_ENTRY,.0)
		lofted=false
var flight_in:=-1.
const FALL_VOICE:="monitor_fall_scream"

# Only a physical transition through the monitor plays the descent.
# Section reloads and a checkpoint retry start on the cushion.
func arrive_from_screen():
	if g.recalling or not g.host or not g.host.signs:return
	flight_in=.0
	if not g.host.signs.exclamation(FALL_VOICE):flight_in=1.8
	_fall_to_raft(.0)

func _fall_to_raft(dt:float):
	var signs=g.host.signs
	var v:float=flight_in+dt
	# The speaking clock includes any prior line and the short audio ramp.
	# Wait for the decoder while crossing the upper set, never after landing.
	if signs.speaking(FALL_VOICE):
		if not signs.current.is_empty() and signs.current[4]==FALL_VOICE:
			v=maxf(flight_in,float(signs.current[2])-signs.remaining)
		elif flight_in<.45:
			v=minf(.44,v)
	flight_in=v
	var reduced:bool=g.controls.prefs.reduced
	var plunge:=clampf((v-1.06)/2.73,0.,1.)
	var f:=smoothstep(.08,2.71,v)
	var finish:=smoothstep(3.28,3.85,v)
	var roll:=.0 if reduced else 1.
	var height:=lerpf(8.81,8.22,f)-7.759*plunge*plunge
	g.cam.position=Vector3((1.-plunge)*(.344+.122*cos(v*1.706)),height,(1.-plunge)*.417)
	g.cam.rotation=Vector3(lerpf(lerpf(-.461,-1.412,f),.976,finish),.082*roll*(1.-plunge),roll*(.307-.55*f+.243*finish))
	g.cam.fov=73.+roll*12.*sin(PI*plunge)
	if v>=3.85:
		flight_in=-1.
		g.cam.position=Vector3.UP*.461
		g.cam.rotation=Vector3(.976,0.,-.213*roll)
		g.cam.fov=73.
		if not reduced:g.kick=.353

func _hold_scene(dt):
	if wake>=1.373:return
	wake+=dt
	var d=wake
	var f=smoothstep(.0,1.263,d)
	var lean=.0 if g.controls.prefs.reduced else .213
	g.cam.position.y=lerpf(.461,1.614,f)+lean*sin(d*13.)*(1.-f)
	g.cam.rotation=Vector3(lerpf(.976,-.374,f),0.,-lean*(1.-f))
	raft.scale.y=1.-sin(d*13.7)*.39*(1.-f)
	if d>=.203 and not landed:
		landed=true
		g.sounds.play_cue("drop",4.,.538)
		g.sounds.play_cue("puff",1.88,.573)
	if d>=1.373:
		g.cam.position.y=1.61
		g.cam.rotation.z=.0
		g.cam.rotation.x=-.386
		q.voice("airbag_wake",2.667)
func _base(dt):
	t+=dt
	var p:Vector3=g.player.position
	pulse(dt,t,film)
	if flywheel.world(dt):return
	if chart.visible:writing_surface.material_override.set_shader_parameter("open",pan if brush else .0)
	if not cam_owned:
		_catch_lens(dt)
		if t>4.61 and lift<=0 and not at_camera:
			at_camera=true
			g.sounds.point(reel,"focus",-5.83)
		if not cam_owned:_pickup_glint()
	if t>4.2 and t<38.0 and glance(old_glass.global_position,.832,16.):q.voice("airbag_call_out",2.283)
	if cam_owned and (demo>=0. or demo_shade>.0):_demo(dt)
	_go_ducks(dt)
	_dock(dt)
	_hidden(dt)
	_prompts(dt)
	if p.y< -1.34 and reverse<0. and not g.rewinding:
		_splash(1,p)
		g.fail("water")
	# The lower landing can reach the musician by walking back up the
	# plank. The sail-launch achievement still requires a high flight.
	if not upper and part==4 and ducks_done and not busy() and g.player.is_on_floor() and p.y>9. and p.x< -2.117 and p.z< -14.32:
		upper=true
		on_perch=true
		g.record("walk:balcony")
	if p.y<7.8 and upper and on_perch and p.z<-15.4:
		on_perch=false
	if cam_owned and not g.lens and not brush and not busy() and not ducks_done and t>6.33 and fposmod(t,5.637)<dt:
		g.sounds.point(halo,"duck",-14.,1.03,13.)
func _pickup_glint():
	if lift>.0:return
	finder_light.light_energy=1.19+.39*cos(4.661*t)
	gleam.position.x=.061*sin(5.434*t)
func before(dt)->bool:
	if pending:return true
	if flywheel.take(dt):
		_base(dt)
		return true
	if flight_in>=.0:
		_fall_to_raft(dt)
		return true
	if wake<1.373:
		_hold_scene(dt)
		_base(dt)
		return true
	if skim>=.0:
		_vista(dt)
		_base(dt)
		return true
	if brush or return_time>=0 or hinge>=0. or flight_t>=0. or reverse>=0.:
		if brush or return_time>=0.:_frame_draw(dt)
		if reverse>=0.:_recoil(dt)
		if hinge>=0. or flight_t>=0.:_launch(dt)
		if not g.rewinding:_base(dt)
		return true
	return false
func tick(dt):
	_base(dt)
func pace()->float:
	if not cam_owned:return .572
	return .887 if upper else .755
func modify(vel:Vector3,_dt:float)->Vector3:
	if lift>0. and not cam_owned:return Vector3.ZERO
	return vel
func busy()->bool:
	return flywheel.busy() or skim>=.0 or brush or return_time>=0. or hinge>=0. or flight_t>=0. or reverse>=0. or trial>=0. or wake<1.373 or pending
func section()->int:return part
func snapshot()->Dictionary:
	var pos=[g.checkpoint.x,g.checkpoint.y,g.checkpoint.z]
	return {"sea":true,"loft":flywheel.save(),"boat":ducks_done,"bell":bell_hit,"owned":cam_owned,"film":film,"upper":upper,"found":secret_seen,"part":part,"chalk":chalk_known,"sail_seen":sail_seen,"point":pos,"bearing":g.facing}
func recall(which:int,data:Dictionary):
	part=which
	if which==3 and not data.has("sea"):return
	# The stored view is absolute. End any preview before moving the body.
	if busy():cancel()
	g.cam.position=Vector3(0,1.61,0)
	flight_in=-1.
	wake=3.
	t=5.1
	landed=true
	cam_owned=data.get("owned",which>=4)
	film=data.get("film",cam_owned)
	ducks_done=data.get("boat",which>=4)
	bell_hit=data.get("bell",false)
	secret_seen=data.get("found",false)
	upper=data.get("upper",false)
	chalk_known=data.get("chalk",ducks_done)
	sail_seen=data.get("sail_seen",upper)
	g.cam.rotation=Vector3(-.16,0.,.0)
	if cam_owned:
		finder_pool.hide()
		finder_light.hide()
		reel.hide()
		g.prop.show()
	if film:
		g.sounds.chapter_gate=true
		g.sounds.underscore("voyage",-17.)
		g.sounds.bed("wash",-16.)
		g.sounds.bed("motor",-24.5)
	if ducks_done:
		dock_timer=3.614
		_dock(.016)
		for row in springs:row[0].hide()
		sailed=part>=4
	var guard=Vector3(3.341,.085,-3.731) if which==4 else START
	flywheel.recall(data)
	if flywheel.step:guard=flywheel.SPOTS[flywheel.step]
	var cp=data.get("point",[])
	if cp is Array and cp.size()==3:
		var p=Vector3(cp[0],cp[1],cp[2])
		if flywheel.valid(p) or (absf(p.x)<13.17 and p.y>=.0 and p.y<10. and p.z<8. and p.z> -21.546 and not flywheel.step):guard=p
	g.checkpoint=guard
	g.facing=float(data.get("bearing",.0))
	g.player.position=guard
	g.player.rotation=Vector3(0,g.facing,0)
	g.player.velocity=Vector3.ZERO
	if film and not ducks_done:
		g.lens=true
		demo=.0
func retry():
	cancel()
	g.cam.position=Vector3(0,1.61,0)
	g.prop.visible=cam_owned
	g.player.rotation=Vector3(0,g.facing,0)
	g.cam.rotation=Vector3(-.157,0,0)
	if g.player.position.y<1.31:
		cradle.rotation.x=0.
		if not cam_owned:
			lift=0.
			reel.position=FINDER
			reel.rotation=Vector3(0,PI-.366,0)
			finder_pool.show()
			finder_light.show()
			reel.scale=Vector3.ONE
func cancel():
	flywheel.retry()
	if skim>=0.:
		skim=-1.
		aiming_sail=false
		g.cam.global_transform=skim_pose
		g.cam.fov=skim_fov
	if brush or return_time>=.0:_finish_pan()
	brush=false
	hinge=-1.
	flight_t=-1.
	trial=-1.
	reverse=-1.
	old_eye=Transform3D.IDENTITY
	ink.hide()
	fingers.hide()
	g.prop.visible=cam_owned
	g.lens=false
	loose.visible=not ducks_done
	if not ducks_done:_reset_ducks()
	else:
		for row in springs:row[0].hide()
	g.sounds.bed("wind",-45.)
func _update_tow_rope():
	if not is_instance_valid(tow_rope) or not is_instance_valid(boat) or not is_instance_valid(bucket):return
	var a:Vector3=Vector3(2.61,maxf(-.42,bucket.position.y-.14),-3.25)
	var b:Vector3=boat.position+Vector3(.0,.36,1.98)
	var d:=b-a
	var ln:=d.length()
	if ln<.05:
		tow_rope.hide()
		return
	tow_rope.show()
	tow_rope.position=(a+b)*.5
	tow_rope.scale.y=ln
	tow_rope.quaternion=Quaternion(Vector3.UP,d/ln)

func draw(_canvas,mid,dim,_clock:float)->bool:
	if brush:
		_draw_preview(_canvas,_clock)
		if not g.cam.is_position_behind(tracer):
			var uv=g.cam.unproject_position(tracer)
			var k=clampf(strokes.travel/strokes.span,.0,1.)
			_canvas.draw_arc(uv,8.,-.5*PI,1.5*PI-TAU*k,28,Color("fae9a6c9"),1.88,true)
		return true
	if busy() or game_suppressed():return true
	return false

func _dot3(_canvas,wpos:Vector3,r:float,col:Color):
	if g.cam.is_position_behind(wpos):return
	var p:Vector2=g.cam.unproject_position(wpos)
	_canvas.draw_circle(p,r+1.6,Color(.04,.05,.09,col.a*.55),true,-1.,true)
	_canvas.draw_circle(p,r,col,true,-1.,true)

func _ring3(_canvas,wpos:Vector3,r:float,col:Color,w:=2.4):
	if g.cam.is_position_behind(wpos):return
	var p:Vector2=g.cam.unproject_position(wpos)
	_canvas.draw_arc(p,r,0.,TAU,32,Color(.04,.05,.09,col.a*.5),w+2.,true)
	_canvas.draw_arc(p,r,0.,TAU,32,col,w,true)

func _draw_preview(_canvas,clock_s:float):
	if strokes.travel<.22 or strokes.points.size()<2:return
	var pulse:=.82+.18*sin(clock_s*7.5)
	if flywheel.drawing>=0:
		var idx:int=flywheel.drawing
		var orig:Vector3=flywheel.ROWS[idx]
		if idx==2:
			var col:=Color("ffdc7a",.92) if flywheel.vault_ok else Color("ff6b57",.82)
			var end2:Vector2=strokes.points[-1]
			var tip2:Vector2=strokes.tangent()
			var sp:=4.2 if flywheel.vault_ok else 2.2
			var vx:=maxf(.5,tip2.x)*sp
			var vy:=clampf(tip2.y,-.4,1.25)*sp+(1.6 if flywheel.vault_ok else .3)
			for j in range(1,15):
				var dt_p:=float(j)*.075+fposmod(clock_s*.42,.075)
				var px:=end2.x+vx*dt_p
				var py:=end2.y+vy*dt_p-4.6*dt_p*dt_p
				if px>3.4 or py<-.15:break
				var a:=clampf(1.-float(j)/16.,.2,1.)
				_dot3(_canvas,orig+Vector3(px,py,.24),3.6 if flywheel.vault_ok else 3.0,Color(col,a))
			if flywheel.vault_ok:
				_ring3(_canvas,orig+Vector3(2.45,2.55,.24),18.*pulse,Color("ffdf82",.88),2.6)
			return
		var pp=flywheel.preview_path
		if pp.points.size()<4:return
		var step_i:=maxi(2,int(pp.points.size()/28))
		var launch_i:=mini(pp.points.size()-1,int(pp.launch/flywheel.RUN.H))
		var contact_i:=-1 if pp.contact<0. else int(pp.contact/flywheel.RUN.H)
		var off:=int(fposmod(clock_s*24.,float(step_i)))
		for k in range(launch_i+off,pp.points.size(),step_i):
			var pt:Vector2=pp.points[k]
			var after_pad:bool=contact_i>=0 and k>=contact_i
			var c:Color=Color("ff5e4d",.88) if pp.blocked else (Color("7effd8",.94) if pp.caught and after_pad else (Color("ffd675",.92) if after_pad else Color("fff4cf",.82)))
			var fade_k:=clampf(1.-float(k-launch_i)/maxf(1.,float(pp.points.size()-launch_i))*.42,.38,1.)
			_dot3(_canvas,orig+Vector3(pt.x,pt.y,.46),3.6 if after_pad else 3.1,Color(c,fade_k))
		if pp.contact>=0.:
			_ring3(_canvas,orig+Vector3(pp.contact_pos.x,pp.contact_pos.y,.48),15.*pulse,Color("ffbe4a",.94),2.6)
		if pp.blocked:
			var bp:Vector3=orig+Vector3(pp.block_pos.x,pp.block_pos.y,.50)
			if not g.cam.is_position_behind(bp):
				var uv:Vector2=g.cam.unproject_position(bp)
				for sg in [-1.,1.]:
					_canvas.draw_line(uv+Vector2(-9.,-9.*sg),uv+Vector2(9.,9.*sg),Color("ff4f42",.95),3.2,true)
		if pp.caught:
			var tgt:Vector2=flywheel.RUN.CATCH[idx]
			_ring3(_canvas,orig+Vector3(tgt.x,tgt.y,.30),28.*pulse,Color("ffe37a",.96),3.2)
			_ring3(_canvas,orig+Vector3(tgt.x,tgt.y,.30),36.*pulse,Color("9efce6",.72),1.8)
		return
	if sail_draw:
		var r_s:String=strokes.result
		var col_s:=Color("7bf5ff",.94) if r_s=="gantry" else (Color("ffe078",.94) if r_s=="sky" else Color("ff6552",.82))
		var dest_uv:Vector2=Vector2(.831,1.049) if r_s=="gantry" else (Vector2(1.033,-.446) if r_s=="sky" else Vector2(strokes.points[-1].x+.22,strokes.points[-1].y-.55))
		var p0:Vector2=strokes.points[-1]
		for j in range(1,11):
			var u:=float(j)/11.+fposmod(clock_s*.55,1./11.)
			if u>1.:continue
			var arc_y:=(.38 if r_s=="gantry" else (.14 if r_s=="sky" else -.22))*sin(u*PI)
			var q2:Vector2=p0.lerp(dest_uv,u)+Vector2(0.,arc_y)
			_dot3(_canvas,sheet.to_global(Vector3(q2.x,q2.y,.06)),3.5,Color(col_s,1.-u*.38))
		if r_s in ["gantry","sky"]:
			_ring3(_canvas,sheet.to_global(Vector3(dest_uv.x,dest_uv.y,.06)),24.*pulse,col_s,3.0)
		return
	# Board 1 (Main Pool Duck Slate): live ballistic arc from chalk tip
	var r1:String=strokes.result
	var dur:float=strokes.duration
	if dur<=.03:return
	var col1:=Color("ffe56e",.96) if r1=="bell" else (Color("ffd082",.92) if r1=="catch" else (Color("ff634f",.88) if r1=="reverse" else Color("a8e4ff",.72)))
	var n_dots:=18
	for j in range(1,n_dots+1):
		var u:=clampf((float(j)-.5+fposmod(clock_s*2.2,1.))/float(n_dots),0.,1.)
		var pt2:Vector2=strokes.curve(u*dur)
		_dot3(_canvas,Vector3(pt2.x,pt2.y,-3.22),3.7 if r1 in ["bell","catch"] else 3.0,Color(col1,1.-u*.32))
	if r1=="bell":
		_ring3(_canvas,Vector3(2.746,2.62,-3.22),28.*pulse,Color("ffea75",.96),3.2)
		_ring3(_canvas,Vector3(2.746,2.62,-3.22),37.*pulse,Color("fff8c4",.72),1.8)
	elif r1=="catch":
		_ring3(_canvas,Vector3(2.61,.32,-3.22),26.*pulse,Color("ffd87a",.92),2.8)
	elif r1=="splash":
		_ring3(_canvas,Vector3(strokes.stop.x,WATERLINE+.05,-3.22),14.,Color("9adfff",.62),2.0)
func game_suppressed()->bool:
	return pending or skim>=.0 or lift>.0 and not cam_owned
