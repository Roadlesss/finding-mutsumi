extends Node3D

var host
var controls
var recalling:=false
var entry_chapter:=1
var staging_save:=false
var cam: Camera3D
var player: CharacterBody3D
var capsule: CapsuleShape3D
var actor_shape: CollisionShape3D
var env: Environment
var room: Node3D
var shed: Node3D
var gap: Node3D
var school
var port
var school_lights
var drawer
var sounds
var overlay
var journal
var prop
var low := false
var lens := false
var easy := false
var rewinding := false
var paused := false
var ended := false
var automated := false
var sim_axis:=Vector2.ZERO
var sim_run:=false
var sim_duck:=false
var chapter := 1
var flags := {}
var drawn := {}
var marks := []
var targets := []
var mats := {}
var checkpoint := Vector3(-2,0.04,1.53)
var facing := 0.0
var target := -1
var board := -1
var painting := -1
var chalk_distance := 0.0
var last_point := Vector2.ZERO
var points := []
var started := 0
var speed := 0.0
var sliding := 0.0
var sprint_grace := 0.0
var coyote := 0.0
var buffer := 0.0
var duck_buffer := 0.0
var rising_from_crouch:=false
var stride := 0.0
var flash := 0.0
var kick := 0.0
var sway := 0.0
var step := 0.0
var roll := 0.0
var stats := []
var photos := {}
var freeze := 0.0
var from_point := Vector3()
var checkpoint_reason := ""
var turnover := false
var ghost_strokes:Array[Node3D]=[]
var photo_pending:=false
var safe_height:=CapsuleShape3D.new()
var dress_gate:Node3D
var last_tick := 0

func mat(code:String, glow:=0.0)->StandardMaterial3D:
	var k := code + "/" + str(glow)
	if mats.has(k): return mats[k]
	var m:=StandardMaterial3D.new()
	m.albedo_color=Color.from_string(code,Color.WHITE)
	m.roughness=.83
	if glow>0:
		m.emission_enabled=true
		m.emission=m.albedo_color
		m.emission_energy_multiplier=glow
	mats[k]=m
	return m

# Practical lamps keep their mutable StandardMaterial. Architectural trim and
# stamped fittings share the same surface on moving and instanced pieces.
func trim_stock(code:String,glow:=0.,rough:=.71)->Material:
	if chapter in [1,2] and glow<=0. and code.length()==6:
		return preload("res://prologue/millwork.gd").ink(chapter,code,rough)
	return mat(code,glow)

func box(parent:Node3D,pos:Vector3,size:Vector3,code:String,solid:=false,glow:=0.0)->MeshInstance3D:
	var n:=MeshInstance3D.new()
	var mesh:=BoxMesh.new()
	mesh.size=size.abs()
	n.mesh=mesh
	n.material_override=trim_stock(code,glow)
	parent.add_child(n)
	n.position=pos
	if solid:
		var b:=StaticBody3D.new()
		n.add_child(b)
		var c:=CollisionShape3D.new()
		var shape:=BoxShape3D.new()
		shape.size=size.abs()
		c.shape=shape
		b.add_child(c)
	return n

func active(root:Node3D,on:bool):
	root.visible=on
	if root is CollisionShape3D:root.set_deferred("disabled",not on)
	for c in root.find_children("*","CollisionShape3D",true,false):
		c.set_deferred("disabled",not on)

func hot(node:Node3D,pos:Vector3,radius:float,fn:Callable,reach:=2.8):
	targets.append([node,pos,radius,fn,reach])

func flag(k:String):
	if flags.has(k):return
	flags[k]=true
	if host:
		if not recalling:
			host.mark(k)
			request_save()
	else:journal.stamp(k)
	record(k)
	if k=="camera":
		prop.visible=true
		sfx("pickup")
		kick=.35
	if chapter==1 and port:port.notify(k)

func sfx(key:String):
	if host:host.sfx(key)
	elif sounds:sounds.play_cue(key)

func record(k:String):
	var t:=Time.get_ticks_msec()-started
	var ev={"t":t,"event":k,"x":snappedf(player.position.x,.01),"z":snappedf(player.position.z,.01),"easy":easy}
	stats.append(ev)
	if automated or host: return
	var file=FileAccess.open("user://session_"+str(last_tick)+".jsonl",FileAccess.READ_WRITE)
	if not file: file=FileAccess.open("user://session_"+str(last_tick)+".jsonl",FileAccess.WRITE)
	if file:
		file.seek_end()
		file.store_line(JSON.stringify(ev))
		file.close()

func save_point(pos:Vector3,yaw:float):
	checkpoint=pos
	facing=yaw
	record("checkpoint")
	request_save()

func fail(why:String="fall"):
	if rewinding or ended: return
	rewinding=true
	freeze=1.0
	from_point=player.position
	checkpoint_reason=why
	if why=="trough":
		checkpoint=Vector3(0,.06,-23.06)
		facing=0.0
	sfx("fail")
	cancel_paint()
	record("retry:"+why)

func restore():
	player.position=checkpoint
	low=false
	rising_from_crouch=false
	duck_buffer=0
	cam.position.y=1.61
	player.rotation.y=facing
	cam.rotation=Vector3(-.09,0,0)
	player.velocity=Vector3.ZERO
	coyote=0.0
	buffer=0.0
	sliding=0.0
	sprint_grace=0.0
	if chapter==2:school.reset_after_fail()
	elif port:port.retry()
	kick=.22
	rewinding=false

func complete():
	if ended:return
	ended=true
	record("complete")
	sfx("success")
	if host:
		flag("ACH_MAIN_02")
		host.advance()
		return
	set_pause(true)

func set_pause(on:bool):
	if host:
		host.set_paused(on)
		return
	if on==paused:return
	if on:cancel_paint()
	if not ended:record("pause" if on else "resume")
	paused=on
	get_tree().paused=on
	overlay.set_menu(on)
	if not automated:Input.mouse_mode=Input.MOUSE_MODE_VISIBLE if on else Input.MOUSE_MODE_CAPTURED

func play_again():
	get_tree().paused=false
	get_tree().reload_current_scene()

var staged:=false
func _ready():
	if not staged:assemble()

func assemble():
	automated="--probe" in OS.get_cmdline_user_args() and ResourceLoader.exists("res://probe.gd")
	if not host and DisplayServer.get_name()!="headless":
		var w:=get_window()
		if automated and "--perf" in OS.get_cmdline_user_args():
			w.size=Vector2i(1920,1080)
		elif not automated and w.mode==Window.MODE_WINDOWED:
			var usable:=DisplayServer.screen_get_usable_rect(w.current_screen)
			var span:=minf(1600,minf(usable.size.x-48,(usable.size.y-84)*16.0/9.0))
			w.size=Vector2i(int(span/16)*16,int(span/16)*9)

			w.position=usable.position+(usable.size-w.size)/2
	if host:
		journal=host.journal
		easy=host.assist()
		controls=host.controls
	else:
		journal=load("res://journal.gd").new()
		journal.setup(automated)
		controls=load("res://controls.gd").new()
		controls.setup(false)
	last_tick=int(Time.get_unix_time_from_system()*1000)
	started=Time.get_ticks_msec()
	env=Environment.new()
	env.background_mode=Environment.BG_COLOR
	env.background_color=Color("92c7e7")
	env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color=Color("c6defd")
	env.ambient_light_energy=.53
	env.tonemap_mode=Environment.TONE_MAPPER_AGX
	env.tonemap_exposure=1.1
	env.ssao_enabled=true
	env.ssao_radius=.94
	env.ssao_intensity=1.84
	env.ssao_detail=.86
	env.glow_enabled=true
	env.glow_intensity=.38
	env.glow_bloom=.0
	env.glow_hdr_threshold=1.45
	var world_env:=WorldEnvironment.new()
	world_env.environment=env
	add_child(world_env)
	safe_height.height=1.79
	safe_height.radius=.285
	player=CharacterBody3D.new()
	player.floor_snap_length=.35
	player.floor_max_angle=deg_to_rad(49)
	player.floor_constant_speed=true
	player.safe_margin=.003
	add_child(player)
	capsule=CapsuleShape3D.new()
	capsule.radius=.285
	capsule.height=1.79
	actor_shape=CollisionShape3D.new()
	actor_shape.shape=capsule
	player.add_child(actor_shape)
	actor_shape.position.y=.895
	player.position=checkpoint
	cam=Camera3D.new()
	player.add_child(cam)
	cam.near=.038
	cam.far=145
	cam.position.y=1.61
	cam.rotation.x=-.215
	cam.fov=54. if entry_chapter==1 else 58.
	cam.current=true
	if host:sounds=host.foley
	else:
		sounds=load("res://audio.gd").new()
		add_child(sounds)
		sounds.setup(self)
	await preload("res://set/reel_stock.gd").next_frame(4.0/100.)
	room=Node3D.new()
	add_child(room)
	chapter=entry_chapter
	if chapter==1:
		drawer=preload("res://dressing.gd").new()
		room.add_child(drawer)
		await drawer.setup(self)
		port=preload("res://prologue/quay.gd").new()
		add_child(port)
	else:await _build_school()

	await preload("res://set/reel_stock.gd").next_frame(36.0/100.)
	prop=preload("res://camera_prop.gd").new()
	cam.add_child(prop)
	prop.setup(self)
	var hands=preload("res://actors/hands.gd").new()
	prop.body.add_child(hands)
	await preload("res://set/reel_stock.gd").next_frame(39.0/100.)
	hands.setup(prop)
	prop.visible=false
	await preload("res://set/reel_stock.gd").next_frame(42.0/100.)
	overlay=preload("res://view.gd").new()
	add_child(overlay)
	overlay.setup(self)
	if chapter==1:await port.begin(self)
	else:prop.show()
	await preload("res://set/reel_stock.gd").next_frame(96.0/100.)
	if host:
		host.capture(true)
		recall(host.resume_state())
	elif not automated:Input.mouse_mode=Input.MOUSE_MODE_CAPTURED
	record("begin")
	if automated:
		var test=load("res://probe.gd").new()
		add_child(test)
		test.begin.call_deferred(self)

func _build_school():
	school=load("res://school.gd").new()
	add_child(school)
	await school.setup(self)
	await preload("res://set/reel_stock.gd").next_frame(72.0/100.)
	school_lights=load("res://prologue/after_hours.gd").new()
	school.add_child(school_lights)
	await school_lights.begin(self)
	checkpoint=Vector3(0,.06,-35.50)
	facing=PI
	if prop:prop.show()

func _notification(what):
	if not host and what==NOTIFICATION_APPLICATION_FOCUS_OUT and not automated and is_node_ready() and not paused and not ended:
		set_pause(true)

func toggle_lens():
	if rewinding:return
	if chapter==1 and port and port.try_lens():return
	if not flags.has("camera"):return
	cancel_paint()
	lens=not lens
	kick=.36
	sfx("focus" if lens else "unfocus")
	record("lens+" if lens else "lens-")
	if chapter==1:port.lens_changed()

func _input(event):
	if paused or rewinding or ended or get_tree().paused:return
	if automated and event.device!=-42:return
	if chapter==1 and port and port.handle(event):return
	if chapter==1 and port and is_instance_valid(port.talent) and port.talent.inner.handle(event):return
	if lens and event.is_action_pressed("action") and has_meta("viewfinder"):
		tick_focus()
		var point=targets[target][0] if target>=0 and target<targets.size() else null
		if board<0 and get_meta("viewfinder").can_take(point):
			release_shutter()
			return
	if chapter==2 and school_lights and school_lights.handle(event):return
	if event is InputEventMouseMotion:
		var sens:=.00196 if not lens else .00146
		if painting!=-1:sens=.00235
		sens*=float(controls.prefs.speed)
		player.rotation.y-=event.relative.x*sens
		cam.rotation.x=clampf(cam.rotation.x-event.relative.y*sens,-1.46,1.42)
		sway=clampf(sway+event.relative.x*.00013,-.04,.04)
		if painting!=-1:paint()
	if event.is_action_pressed("lens"):toggle_lens()
	if event.is_action_pressed("action"):interact(true)
	elif event.is_action_pressed("photo"):release_shutter()
	if event.is_action_released("action"):finish_paint()
	if event.is_action_pressed("jump"):buffer=.155
	if event.is_action_pressed("crouch"):duck_buffer=.17
	if event.is_action_pressed("retry"):fail("manual")
	if event.is_action_pressed("extra"):
		if chapter==2 and school.garden.entering and school.garden.extra(school.garden.to_local(player.position)):return
		if overlay.opening.radio():return
	if not host:
		if event.is_action_pressed("objective") and overlay.guidance:overlay.guidance.toggle()
		if event is InputEventKey and event.pressed and not event.echo and event.physical_keycode==KEY_F11:
			var win:=get_window()
			win.mode=Window.MODE_WINDOWED if win.mode==Window.MODE_FULLSCREEN else Window.MODE_FULLSCREEN

# Free clicks, raised-lens clicks and the rebound camera key share one gate.
# A story photograph consumes its own release and may change the album serial.
func release_shutter():
	if painting!=-1 or paused or rewinding or ended:return
	if host and (host.changing or not host.captured or host.developing or host.cinema.active):return
	if chapter==1 and port:
		if port.busy() or (port.sea and not port.sea.cam_owned):return
		if not port.sea and not port.talent.want:return
		if not port.sea and port.in_frame():
			photo()
			return
	if chapter==2 and (not flags.has("camera") or (school_lights and (school_lights.locker_active or school_lights.countdown>=.0))):return
	if chapter==2 and school_lights and school_lights.blackout and not school_lights.ready_camera():return
	var roll:int=journal._album.serial
	photo()
	if host:
		if journal._album.serial==roll:host.free_photo()
		elif chapter==1 and port and (port.sea or not port.sakiko_framed()):host.photo_saved()

func photo():
	if painting!=-1:return
	if chapter==1:
		port.shoot()
		return
	kick=.55
	flash=1.
	sfx("snap")
	if school_lights:school_lights.shoot()

func tick_focus():
	target=-1
	board=-1
	var best:=1e6
	var origin:=cam.global_position
	var dir:Vector3=-cam.global_basis.z
	for j in targets.size():
		var a:Array=targets[j]
		if not is_instance_valid(a[0]) or not a[0].is_visible_in_tree() or a[0].get_meta("spent",false):continue
		var dif:Vector3=(a[5].call(origin,dir) if a.size()>5 else a[0].to_global(a[1]))-origin
		var dist:=dif.length()
		if dist>a[4] or dif.dot(dir)<0:continue
		var offset:float=dir.cross(dif).length()/(float(a[2])+.033*dist)
		var rank:=offset+dist*.065
		if offset<=1 and rank<best:
			var q:=PhysicsRayQueryParameters3D.create(origin,origin+dif,1,[player.get_rid()])
			var hit:=get_world_3d().direct_space_state.intersect_ray(q)
			if hit and hit.position.distance_to(origin+dif)>float(a[2])+.25 and not a[0].is_ancestor_of(hit.collider):continue
			best=rank
			target=j
	for j in marks.size():
		var n=marks[j]
		if not is_instance_valid(n.node) or not n.node.is_visible_in_tree():continue
		var uv=chalk_uv(j)
		if uv!=null and absf(uv.x)<.63 and absf(uv.y)<.65:
			board=j
			break

func interact(allow_shutter:=false):
	tick_focus()
	if chapter==1 and port and port.interact():return
	if board>=0 and flags.has("camera"):
		var a=marks[board]
		if drawn.has(a.key) or lens:
			overlay.opening.chalk_help(board)
			return
		painting=board
		a.node.begin()
		chalk_distance=a.node.fraction()
		sfx("chalk")
		paint()
	elif target>=0 and targets[target][3].is_valid():
		var call_action:Callable=targets[target][3]
		# Chapter 1 already paired the on-screen and reflected hand in port.interact().
		call_action.call()
	elif chapter==2 and school.penguin.toss():return
	elif allow_shutter and target<0 and board<0:release_shutter()

func chalk_target(node:Node3D,center:Vector3,normal:Vector3,width:float,height:float,key:String,gradient:bool):
	var axis:=Vector3.UP.cross(normal).normalized()
	if axis.is_zero_approx():axis=Vector3.RIGHT
	var skin=load("res://prologue/trace.gd").new()
	node.add_child(skin)
	skin.position=center+normal*.014
	skin.basis=Basis(axis,normal.cross(axis),normal).orthonormalized()
	skin.setup(self,key,Vector2(width,height),gradient)
	marks.append({"node":skin,"w":width,"h":height,"key":key,"gradient":gradient})

func chalk_uv(j:int):
	var a=marks[j]
	var n:Node3D=a.node
	var o:=n.to_local(cam.global_position)
	var ray:=n.global_basis.inverse()*(-cam.global_basis.z)
	if ray.z>-.04 or o.z<.01:return null
	var t:float=-o.z/ray.z
	if t<0.0 or t>(5.8 if easy else 4.85):return null
	var v:=o+ray*t
	return Vector2(v.x/a.w,v.y/a.h)

func paint():
	if painting<0:return
	var a=marks[painting]
	var uv=chalk_uv(painting)
	if uv==null or absf(uv.x)>.72 or absf(uv.y)>.71:
		a.node.begin()
		return
	if a.node.ink(uv):
		drawn[a.key]=true
		a.node.refresh()
		flag("chalk:"+a.key)
		sfx("success")
		if chapter==1:port.lens_changed()
		overlay.opening.chalk_help(painting)
		cancel_paint()
	else:
		chalk_distance=a.node.fraction()

func finish_paint():
	if painting<0:return
	paint()
	if painting>=0:
		overlay.opening.chalk_help(painting)
		cancel_paint()

func cancel_paint():
	if chapter==1 and port and port.sea and port.sea.brush:port.cancel()
	if painting>=0:marks[painting].node.begin()
	painting=-1
	points.clear()

func _physics_process(dt):
	if paused or ended:return
	if host:easy=host.assist()
	if rewinding:
		freeze-=dt
		if freeze<=.5 and not turnover:
			turnover=true
			restore()
			rewinding=true
		if freeze<=0:
			rewinding=false
			turnover=false
		return
	if chapter==1 and port and port.before(dt):return
	if chapter==2 and school_lights and school_lights.before(dt):return
	var was_grounded:=player.is_on_floor()
	var axis:=Input.get_vector("left","right","forward","back")
	if automated:axis=sim_axis
	var desired:=player.basis*Vector3(axis.x,0,axis.y)
	var vel:=player.velocity
	var ground_speed:=Vector2(vel.x,vel.z).length()
	var sprinting:bool=sim_run if automated else Input.is_action_pressed("sprint")
	var walk_cap:float=5.4*(port.pace() if chapter==1 and port else 1.0)
	if chapter==2 and school_lights and school_lights.blackout and not school.trapped:
		walk_cap=4.523 if school.asked else 3.988
	if sprinting and was_grounded and not low and ground_speed>walk_cap*1.04:
		sprint_grace=.14
	else:
		sprint_grace=maxf(.0,sprint_grace-dt)
	var crouch:=sim_duck if automated else Input.is_action_pressed("crouch")
	if duck_buffer>0 and was_grounded and not low and sprint_grace>.0 and ground_speed>walk_cap*.85:
		sliding=.56
		duck_buffer=0
		sprint_grace=.0
		sfx("paper")
	duck_buffer-=dt
	sliding=maxf(sliding-dt,0.0)
	# Test standing clearance before resolving the buffered jump. An open
	# ceiling permits a crouch or slide to launch in this same physics tick.
	var launch:bool=buffer>.0 and (was_grounded or coyote>dt)
	if was_grounded or not crouch:rising_from_crouch=false
	var want_low:bool=(crouch or sliding>0) and not launch and not rising_from_crouch
	if low and not want_low:
		var head_check:=PhysicsShapeQueryParameters3D.new()
		head_check.exclude=[player.get_rid()]
		head_check.shape=safe_height
		head_check.transform=Transform3D(Basis.IDENTITY,player.position+Vector3.UP*.901)
		want_low=not get_world_3d().direct_space_state.intersect_shape(head_check,1).is_empty()
	low=want_low
	capsule.height=.96 if low else 1.79
	actor_shape.position.y=capsule.height*.5
	if was_grounded:coyote=.135

	else:coyote-=dt
	if launch and not low:
		rising_from_crouch=crouch
		sliding=.0
		duck_buffer=.0
		sprint_grace=.0
		vel.y=8.3
		coyote=0
		buffer=0
		sfx("drop")
	elif not was_grounded:vel.y-=23.0*dt
	buffer=maxf(.0,buffer-dt)
	speed=8.6 if (sim_run if automated else Input.is_action_pressed("sprint")) else 5.4
	if low:speed=8.7 if sliding>0 else 3.1
	if painting!=-1:speed=1.8
	if chapter==1:speed*=port.pace()
	elif chapter==2 and school_lights and school_lights.blackout:speed=school_lights.walk_speed(speed,dt)

	var steering:=44.0 if was_grounded else 18.5

	var adjusted:=Vector2(vel.x,vel.z).move_toward(Vector2(desired.x,desired.z)*speed,steering*dt)
	vel.x=adjusted.x;vel.z=adjusted.y
	if chapter==1:vel=port.modify(vel,dt)
	if was_grounded and vel.y<=.025 and not low:
		_step_over(Vector3(vel.x,0.,vel.z)*dt)
	player.velocity=vel
	player.move_and_slide()
	if not was_grounded and player.is_on_floor() and vel.y< -3:
		kick=minf(-vel.y*.042,.6)
		sfx("drop")
	if player.is_on_floor() and ground_speed>.6:
		stride+=ground_speed*dt*1.95
		step+=ground_speed*dt
		if step>2.02 and sliding<=0:
			step=0
			sfx("step")
	var eye_height:float=.81 if low else ((1.356 if port.shooting and lens else 1.44) if chapter==1 and port.act==1 else 1.61)
	var target_fov:float=40. if lens else 54.
	var night:bool=chapter==2 and school_lights.blackout
	if chapter==2:
		target_fov=44. if lens else 58.
		if night:
			eye_height=.66 if low else 1.48
			target_fov=school_lights.focal_length(low,lens,ground_speed)
	cam.position.y=lerpf(cam.position.y,eye_height+(sin(stride)*.019-kick*.062)*float(controls.prefs.bob),1.0-exp(-dt*19))
	cam.fov=lerpf(cam.fov,target_fov,1.-exp(-dt*(10. if night else 13.)))
	cam.rotation.z=lerpf(cam.rotation.z,(-axis.x*.013-sway)*float(controls.prefs.bob),1-exp(-dt*10))
	sway*=exp(-dt*9)
	kick*=exp(-dt*9)
	flash*=exp(-dt*14)
	tick_focus()
	if chapter==1:port.tick(dt)
	else:
		school.tick(dt)
		school_lights.tick(dt)
	if player.position.y< -5 and chapter==2:fail("void")

# Roll over a low threshold without teleporting through a rail, a sloped
# landing or a low ceiling. Test the whole capsule on all three legs.
func _step_over(planar:Vector3):
	if planar.length_squared()<.000001:return
	var start:=player.global_transform
	var wall:=KinematicCollision3D.new()
	if not player.test_move(start,planar,wall,.002):return
	if wall.get_normal().y>.66:return
	var up:=Vector3.UP*.234
	if player.test_move(start,up,null,.002):return
	var top:=start.translated(up)
	if player.test_move(top,planar,null,.002):return
	var ground:=KinematicCollision3D.new()
	if not player.test_move(top.translated(planar),-up-Vector3.UP*.014,ground,.002):return
	if ground.get_normal().y<.72:return
	var rise:=up.y+ground.get_travel().y
	if rise<.012 or rise>.232:return
	player.global_position.y+=rise+.002
	cam.position.y-=rise

func changeover():
	if chapter!=1:return
	if host:
		host.advance()
		return
	chapter=2
	lens=false
	active(room,false)
	active(port,false)
	port.set_process(false)
	_build_school()
	overlay.opening.school_begin()
	_recall_school({})

func defer_awards()->bool:
	return (port and chapter==1 and port.busy()) or (chapter==2 and school and school.chase>0)

func prompt_label(k:String)->String:
	return controls.label(k)
func request_save():
	if recalling or not host or staging_save or ended:return
	staging_save=true
	store_stage.call_deferred()
func store_stage():
	staging_save=false
	if not is_inside_tree() or not host or recalling or ended:return
	if chapter==1:
		host.checkpoint(port.section(),port.snapshot())
		return
	var part:=4 if flags.has("curtain") else (3 if school.checkpoint>=4 else (2 if school_lights.blackout else 1))
	host.checkpoint(part,{"flags":flags.duplicate(),"drawn":drawn.duplicate(),"x":checkpoint.x,"y":checkpoint.y,"z":checkpoint.z,"yaw":facing,"school":true,"garden":school.garden.save(),"school_cp":school.checkpoint,"dark":school_lights.snapshot()})

func recall(mem:Dictionary):
	recalling=true
	flags=mem.get("flags",{}).duplicate()
	drawn=mem.get("drawn",{}).duplicate()
	if chapter==1:
		port.recall(mem)
	else:_recall_school(mem)
	recalling=false

func _recall_school(mem:Dictionary):
	for key in ["camera","chapter01"]:flags[key]=true
	checkpoint=Vector3(mem.get("x",0.),mem.get("y",.08),mem.get("z",-35.50))
	facing=float(mem.get("yaw",PI))
	overlay.opening.restore(mem)
	school_lights.recall(mem.get("dark",{}))
	flash=.55

func cast_cue(key:String,anchor:Node3D):
	if host:host.cue(key,anchor,self)
