extends Camera3D
# The second lens is attached to the front glass of the reflected handset.
# The player's primary camera keeps its own heading, projection and cull mask.
const ARC=preload("res://prologue/reach_arc.gd")
const Shutter=preload("res://actors/shutter.gd")
var gear
var g
var live:=false
var swivel:=Vector2.ZERO
var age:=.0
var capture_flash:=.0

func attach(holder):
	gear=holder
	g=gear.g
	name="FrontLens"
	top_level=true
	near=.034
	far=g.cam.far
	cull_mask=(g.cam.cull_mask|gear.MIRROR)&~gear.PHONE_LAYER&~2
	fov=66.
	set_meta("selfie_lens",true)
	process_priority=27
	holder.add_child(self)
	set_process(false)

func available()->bool:
	if not g.host or not g.lens or g.ended or g.rewinding or g.painting>=0 or g.paused:return false
	if g.host.changing or g.host.cinema.active or not g.host.captured:return false
	if not gear.want or gear.dark or not gear.hands.is_visible_in_tree() or not gear.gesture.is_empty():return false
	if g.port.sea or g.port.busy() or g.port.alley.grabbable():return false
	return true

func handle(e:InputEvent)->bool:
	if not live:
		if not e.is_action_pressed("alt_action") or not available():return false
		g.tick_focus()
		if g.target>=0 or g.board>=0:return false
		if not lift():return false
		return true
	if not available():
		close()
		return false
	if e.is_action_pressed("alt_action") or e.is_action_pressed("pause"):
		close()
		return true
	if e.is_action_pressed("lens") or e.is_action_pressed("retry"):
		close()
		return false
	if e.is_action_pressed("action") or e.is_action_pressed("photo"):
		if Shutter.take(g.host):
			gear.touch()
			g.flash=.88
			capture_flash=1.
			g.sfx("snap")
		return true
	if e is InputEventMouseMotion:
		var turn:Vector2=e.relative*float(g.controls.prefs.speed)*.000883
		swivel.x=clampf(swivel.x+turn.x,-.392,.392)
		swivel.y=clampf(swivel.y-turn.y,-.224,.224)
		return true
	return false

func lift()->bool:
	if not available() or not gear.subject or not gear.subject.sk:return false
	var lens:Vector3=gear.mirror_phone.to_global(Vector3(-.0044,.066,.008))
	var eye:Vector3=g.cam.global_position
	var cast:=PhysicsRayQueryParameters3D.create(eye,lens,1,[g.player.get_rid()])
	if not g.get_world_3d().direct_space_state.intersect_ray(cast).is_empty():return false
	swivel=Vector2.ZERO
	age=.0
	gear.company.reset()
	live=true
	_tick()
	make_current()
	set_process(true)
	g.sfx("focus")
	gear.subject.play("wink",99.)
	return true

func close(quiet:=false):
	if not live:return
	live=false
	set_process(false)
	if is_instance_valid(g.cam) and is_inside_tree() and current:
		g.cam.make_current()
		if not quiet:g.sfx("unfocus")
	if gear.subject and gear.subject.mode=="wink":gear.subject.play("idle",.22)

func _exit_tree():
	if live:close(true)

func _process(dt:float):
	if not live:return
	if not available() or not current:
		close(true)
		return
	age+=dt
	capture_flash=move_toward(capture_flash,.0,dt*5.011)
	_tick()

func _tick():
	var actor=gear.subject
	var face:Vector3=actor.sk.global_transform*actor.sk.get_bone_global_pose(actor.ids.Head)*actor.head_local
	var c:Basis=g.player.global_basis
	var mount:Vector3=gear.mirror_phone.to_global(Vector3(-.0044,.066,.009))
	var centre:=face+c*Vector3(-.034,-.043,.0)
	var forward:=centre-mount
	if forward.length()<.15:return
	var aim:=Basis.looking_at(forward.normalized(),Vector3.UP)
	aim=aim*Basis.from_euler(Vector3(swivel.y,swivel.x,.02*sin(gear.grain*1.673)))
	global_transform=Transform3D(aim,mount)
	fov=66.+clampf((.412-forward.length())*78.,.0,13.)

func perform(actor):
	var w:=smoothstep(.0,.36,age)
	if w<=.001:return
	actor.joint("Head",Vector3(-.089,.117,.102)*w)
	if gear.exposure>.01 or not actor.motions.articulation.frame.has(".L"):return
	var face:Vector3=actor.sk.global_transform*actor.sk.get_bone_global_pose(actor.ids.Head)*actor.head_local
	var body:Basis=actor.global_basis.orthonormalized()
	var target:=face+body*Vector3(.187,-.103+.014*sin(age*3.0),.069)
	var x:Vector3=body*Vector3(.348,.931,.102).normalized()
	var z:=(-target.direction_to(global_position)).slide(x).normalized()
	var palm:Basis=Basis(x,z.cross(x),z)*actor.motions.articulation.frame[".L"].transposed()
	var prior:Array[Quaternion]=[]
	var chain:Array=[actor.ids["Arm.L"],actor.ids["Forearm.L"],actor.ids["Hand.L"]]
	for id in chain:prior.append(actor.sk.get_bone_pose_rotation(id))
	ARC.solve(actor,".L",target,palm,body*Vector3(.422,-1.,-.141),.008)
	for i in chain.size():
		var q:Quaternion=actor.sk.get_bone_pose_rotation(chain[i])
		actor.sk.set_bone_pose_rotation(chain[i],prior[i].slerp(q,w).normalized())
	actor.gesture(".L","peace",w)
