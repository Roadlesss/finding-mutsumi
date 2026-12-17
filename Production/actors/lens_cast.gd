extends RefCounted
# Aim drives expression before the shutter. Restrict the offer to the single
# nearest face inside the working frame. Chapter performances own their rigs.
const Acting=preload("res://actors/lens_pose.gd")
const Cotton=preload("res://actors/lens_doll.gd")
const R=preload("res://set/review.gd")
var gear
var pose
var seen:={}
var scan_time:=.0
var first:=true

func attach(holding):
	gear=holding

func toy_active()->bool:
	return pose is Cotton and pose.held

func _finish():
	if pose:
		pose.close()
		if R.enabled():R.mark("lens.finish",pose.role)
		pose=null

func reset():
	_finish()
	seen.clear()
	scan_time=.0
	first=true

func _face(actor)->Vector3:
	return actor.global_position+actor.global_basis*Vector3(0,.156,.018) if actor.role=="plush" else Acting.center(actor)

func _choose(cam:Camera3D):
	var g=gear.g
	var host=g.host
	var offers:Array=g.get_tree().get_nodes_in_group(&"dialogue_cast")
	var toy:WeakRef=host.actors.active.get("plush")
	if toy and is_instance_valid(toy.get_ref()):offers.append(toy.get_ref())
	var best=null
	var cost:=INF
	var size:=cam.get_viewport().get_visible_rect().size
	for a in offers:
		if not is_instance_valid(a) or a==gear.subject or a.is_queued_for_deletion() or not a.is_visible_in_tree() or not g.is_ancestor_of(a):continue
		if seen.has(a.get_instance_id()):continue
		var doll:bool=a.role=="plush"
		if doll:
			if not a.get_meta("lens_carry",false) or not a.joints or a.mode!="idle":continue
		elif a.role not in Acting.BEATS or not a.sk or not a.ids.has("Head") or not a.can_pose_for_photo():continue
		var face:=_face(a)
		if not cam.is_position_in_frustum(face):continue
		var d:=cam.global_position.distance_to(face)
		if d<.24 or d>(1.45 if doll else 4.87):continue
		if not doll and a.global_basis.z.dot(face.direction_to(cam.global_position))<.17:continue
		var pixel:=cam.unproject_position(face)
		var uv:=pixel/size
		if not Rect2(.247,.118,.506,.694).has_point(uv):continue
		var score:=uv.distance_to(Vector2(.50,.445))+d*.056
		if score>=cost:continue
		if not host.candids._rendered(a,cam.cull_mask) or not host.candids._clear_ray(cam,a,face,pixel):continue
		cost=score
		best=a
	return best

func tick(dt:float,armed:bool):
	if not armed:
		if first and pose==null:return
		seen.clear()
		first=true
		scan_time=.0
	else:first=false
	var cam:Camera3D=gear.g.cam
	if pose!=null:
		var watching:=armed and is_instance_valid(pose.a)
		if watching and not pose is Cotton:
			var face:=_face(pose.a)
			watching=not cam.is_position_behind(face) and Rect2(.047,.005,.906,.99).has_point(cam.unproject_position(face)/cam.get_viewport().get_visible_rect().size)
		if not pose.tick(dt,watching):
			_finish()
		elif pose.strength>.92 and not pose.recorded:
			pose.recorded=true
			if R.enabled():R.mark("lens.apex",[pose.role,pose.t])
	if pose!=null or not armed:return
	scan_time-=dt
	if scan_time>.0:return
	scan_time=.069
	var actor=_choose(cam)
	if not actor:return
	seen[actor.get_instance_id()]=true
	if actor.role=="plush":
		pose=Cotton.new()
		pose.start(actor,cam,gear)
	else:
		pose=Acting.new()
		pose.start(actor,cam)
	if R.enabled():R.mark("lens.begin",pose.role)
