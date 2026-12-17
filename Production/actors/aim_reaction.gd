extends Control
# The live lens owns a single opt-in portrait plus the universal front selfie
# toggle across all eight chapters. Authored scenes keep their callbacks; free
# performers use full-body poses and hold them while watched.
const Pose=preload("res://actors/lens_pose.gd")
const Cotton=preload("res://actors/lens_doll.gd")
const Review=preload("res://set/review.gd")
const Shutter=preload("res://actors/shutter.gd")
const ARC=preload("res://prologue/reach_arc.gd")
const CHARS={"raana_bay":"raana","raana":"raana","tomori":"tomori","sakiko":"sakiko","anon":"anon","uika":"uika","umiri":"umiri","soyo":"soyo","taki":"taki","mutsumi":"mutsumi_real","plush":"mutsumi_doll"}
var h
var g
var stage:int
var eye:Camera3D
var role:=""
var actor
var pose
var over:=Callable()
var shot_tag:=""
var phrase:=""
var elapsed:=.0
var span:=.0
var fade:=.0
var search:=.0
var seen:={}
var swaps:={}
var ink:=Color("fdf5dc")
var ornament:=Color("e7b972")
var rest_pose:=Transform3D()
var dotted:=false
var overlay:=false
var active:=false
var aim_point:=Vector3.ZERO
var idle_for:=.0
var ray_clear:=true
var equipment
var keep_look:=Vector3.INF
var touched:=false
var flip_alpha:=.0
var flip_time:=.0
var flipped:=false
var flip_text:=""

# Universal all-chapter front selfie mode (Ch1 sea & Ch2-Ch8; Ch1 dressing room uses FrontLens).
var selfie_live:=false
var selfie_cam:Camera3D
var selfie_prev_cam:Camera3D
var selfie_actor:Node3D
var selfie_owned:=false
var selfie_mini:=false
var selfie_rel_vis:=false
var selfie_saved_pose:=Callable()
var selfie_saved_mode:=""
var selfie_saved_gaze:=Vector3.INF
var selfie_prev_active_nyamu:WeakRef
var selfie_had_active_nyamu:=false
var selfie_swivel:=Vector2.ZERO
var selfie_age:=.0
var selfie_flash:=.0
var selfie_base_dir:=Vector3.FORWARD

static func install(host,scene):
	var sheet:=CanvasLayer.new()
	sheet.name="LensReply"
	sheet.layer=4
	scene.add_child(sheet)
	# Avoid a cyclic preload of the campaign.
	var live=load("res://actors/aim_reaction.gd").new()
	live.h=host
	live.g=scene
	live.stage=host.chapter
	live.mouse_filter=Control.MOUSE_FILTER_IGNORE
	live.process_mode=Node.PROCESS_MODE_PAUSABLE
	sheet.add_child(live)
	live.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	scene.set_meta("viewfinder",live)

func _exit_tree():
	_exit_selfie(true)
	_close()

func _uses_front_lens()->bool:
	return stage==1 and is_instance_valid(g) and g.get("port")!=null and not g.port.sea

func _world_ready()->bool:
	if not is_instance_valid(h) or not is_instance_valid(g) or h.live!=g or h.ended or h.changing or h.cinema.active:return false
	if h.menu.visible or not h.captured or (g.has_method("in_panel") and g.in_panel()) or (g.has_method("in_cg") and g.in_cg()):return false
	if g.get("rewinding")==true or g.get("paused")==true:return false
	if stage<=2:
		if int(g.get("painting"))>=0:return false
		if stage==1:
			if not g.port or g.port.busy():return false
			if g.port.sea:return g.port.sea.cam_owned and not g.port.sea.brush and g.port.sea.skim<.0
			if not g.port.talent or not g.port.talent.want:return false
			return g.port.talent.gesture.is_empty()
		var q=g.school_lights
		if not q or not g.school or not g.school.company:return false
		return q.caught<.0 and not q.locker_active and not q.duck_cut.live and q.countdown<.0 and q.intro.front<.0 and q.intro.buzz<.0 and not g.school.asked and (not q.blackout or (g.school.chase==0 and q.danger<.349))
	if stage==3:
		return str(g.get("phase")) in ["intro","walk","safe","roof"] and float(g.get("grab_age"))<.0 and not (g.loggia and g.loggia.occupied) and not (g.hearing and g.hearing.active)
	if stage==4:
		if g.get("finished")==true or int(g.get("change"))>0 or g.get("unlit")==true or g.get("dancing")==true:return false
		var sec4:int=int(g.get("section"))
		if sec4 not in [1,2,3,4] or not is_instance_valid(g.get("page")):return false
		if sec4==1:return int(g.page.get("stage")) in [0,2]
		if sec4==2:return not g.page.dell.live and float(g.page.get("depart"))<.0 and float(g.page.get("fall"))<=.0
		return float(g.page.get("capsize"))<.0 and float(g.page.get("runout"))<.0
	if stage==5:
		if g.get("loaded")!=true or g.get("gone")==true or g.get("hidden")==true:return false
		if int(g.get("section")) not in [1,2,3,4]:return false
		if str(g.get("phase")) not in ["foyer","ballroom","stage"]:return false
		if g.get("sudden")!=null and g.sudden.active:return false
		if g.get("breakout")!=null and g.breakout.active and not g.breakout.finale:return false
		return true
	if stage==6:
		if g.get("gone")==true or int(g.get("go_to"))!=0 or g.get("jamming")==true or not str(g.get("awaiting")).is_empty() or g.get("clash_live")==true:return false
		if g.has_method("_can_frame") and g._can_frame():return true
		return int(g.get("section"))==4 and int(g.get("epilogue"))==3
	if stage==7:
		return g.get("ready_for_input")==true and g.get("gone")!=true and str(g.get("phase"))=="walk" and g.get("phantom")!=true and g.get("under_cover")!=true
	if stage==8:
		if g.get("gone")==true or g.get("contact_pad")==true or g.get("engaged")==true or g.get("driving")==true:return false
		if g.get("assembled")==true:
			var step8:int=int(g.get("scene_step"))
			if step8==3:return g.visiting.visit<0 and not g.visiting.returning
			if step8==9:return g.echoes.station<0
			return false
		return g.has_method("_walk_in") and g._walk_in()
	return false

func _lens_up()->bool:
	if stage<=3:return g.get("lens")==true
	if stage==8 and g.get("assembled")!=true:
		return (g.get("lens")==true or Input.is_action_pressed("lens")) and float(g.get("raise_t"))>.35
	return g.get("lens")==true or Input.is_action_pressed("lens")

func _free_play()->bool:
	if selfie_live:return _world_ready()
	return _world_ready() and _lens_up()

func _player_floor_y(eye_pos:Vector3)->float:
	var y:float=eye_pos.y-1.50
	if stage<=2 and is_instance_valid(g.get("player")):
		y=g.player.global_position.y
	elif stage==4 and int(g.get("section"))==1 and is_instance_valid(g.get("page")):
		var f=g.page.get("feet")
		if f is Vector3:y=f.y
	elif stage==5 and is_instance_valid(g.get("body")):
		y=g.body.global_position.y
	elif stage in [3,7]:
		var p=g.get("pos")
		if p is Vector3:y=p.y
	return minf(y,eye_pos.y-1.36)

func _ray_exclude()->Array[RID]:
	var ex:Array[RID]=[]
	if stage<=2 and is_instance_valid(g.get("player")) and g.player is CollisionObject3D:
		ex.append(g.player.get_rid())
	elif stage in [5,7] and is_instance_valid(g.get("body")) and g.body is CollisionObject3D:
		ex.append(g.body.get_rid())
	return ex

func _clear_selfie_dir(origin:Vector3,preferred:Vector3,want_dist:float)->Vector3:
	var space:PhysicsDirectSpaceState3D=g.get_world_3d().direct_space_state
	var ex:Array[RID]=_ray_exclude()
	var best_dir:=preferred
	var best_d:=-1.
	for deg in [0.,35.,-35.,85.,-85.,145.,-145.,180.]:
		var dir:Vector3=preferred.rotated(Vector3.UP,deg_to_rad(deg)).normalized()
		var q:=PhysicsRayQueryParameters3D.create(origin,origin+dir*(want_dist+.10),1,ex)
		var hit:Dictionary=space.intersect_ray(q)
		var clearance:float=want_dist+.10 if hit.is_empty() else origin.distance_to(hit.position)
		if clearance>=want_dist+.02:return dir
		if clearance>best_d:
			best_d=clearance
			best_dir=dir
	return best_dir

func _enter_selfie()->bool:
	if selfie_live or _uses_front_lens() or not _free_play():return false
	var base_cam:=get_viewport().get_camera_3d()
	if not is_instance_valid(base_cam):return false
	selfie_prev_cam=base_cam
	selfie_actor=null
	selfie_owned=false
	selfie_mini=false
	selfie_rel_vis=false
	selfie_saved_pose=Callable()
	selfie_saved_mode=""
	selfie_saved_gaze=Vector3.INF
	selfie_had_active_nyamu=false
	selfie_prev_active_nyamu=null

	if stage==4 and int(g.get("section")) in [2,3,4] and is_instance_valid(g.get("page")):
		var p4=g.page
		if int(g.get("section"))==2 and p4.get("large")==true and is_instance_valid(p4.get("giant")) and p4.giant.is_visible_in_tree():
			selfie_actor=p4.giant
		elif is_instance_valid(p4.get("little")) and p4.little.is_visible_in_tree():
			selfie_actor=p4.little
			selfie_mini=true
	if not is_instance_valid(selfie_actor):
		var existing=g.get("nyamu")
		if is_instance_valid(existing) and existing is Node3D and existing.is_inside_tree():
			if stage==8 and g.get("assembled")!=true:
				selfie_rel_vis=true
				existing.visible=true
				if is_instance_valid(g.get("mutsu")):g.mutsu.visible=true
				selfie_actor=existing
			elif existing.is_visible_in_tree():
				selfie_actor=existing
	if not is_instance_valid(selfie_actor):
		selfie_had_active_nyamu=h.actors.active.has("nyamu")
		if selfie_had_active_nyamu:selfie_prev_active_nyamu=h.actors.active.get("nyamu")
		var spawned:Node3D=h.actor("nyamu")
		if not is_instance_valid(spawned) or not ("sk" in spawned) or spawned.sk==null:
			if is_instance_valid(spawned):spawned.queue_free()
			_restore_active_nyamu()
			return false
		var eye_pos:Vector3=base_cam.global_position
		var flat:Vector3=-base_cam.global_basis.z
		flat.y=.0
		if flat.length_squared()<.0001:flat=Vector3.FORWARD
		else:flat=flat.normalized()
		var floor_y:float=_player_floor_y(eye_pos)
		var head_probe:=Vector3(eye_pos.x,floor_y+1.48,eye_pos.z)
		flat=_clear_selfie_dir(head_probe,flat,.62)
		g.add_child(spawned)
		spawned.global_position=Vector3(eye_pos.x,floor_y,eye_pos.z)
		spawned.rotation=Vector3(.0,atan2(flat.x,flat.z),.0)
		if spawned.has_method("set_gel"):spawned.set_gel(Color("fff3f5"),.88 if stage==7 else .96,.20)
		if spawned.has_method("layers"):spawned.layers(1)
		selfie_actor=spawned
		selfie_owned=true

	var fwd:Vector3=selfie_actor.global_basis.z
	fwd.y=.0
	if fwd.length_squared()<.0001:fwd=Vector3.BACK
	else:fwd=fwd.normalized()
	selfie_base_dir=fwd

	if selfie_mini:
		selfie_saved_gaze=selfie_actor.gaze
		selfie_saved_mode=selfie_actor.mode
		selfie_actor.play("wave",99.)
	else:
		selfie_saved_pose=selfie_actor.portrait_pose
		selfie_saved_mode=selfie_actor.mode
		selfie_saved_gaze=selfie_actor.gaze
		selfie_actor.portrait_pose=_selfie_pose
		if selfie_owned or selfie_actor.mode in ["idle","walk","jog","rest_day","relief","smile","focus"]:
			selfie_actor.play("wink",99.)

	selfie_cam=Camera3D.new()
	selfie_cam.name="UniversalSelfieLens"
	selfie_cam.top_level=true
	selfie_cam.projection=Camera3D.PROJECTION_PERSPECTIVE
	selfie_cam.near=.02 if selfie_mini else .034
	selfie_cam.far=maxf(base_cam.far,140.)
	selfie_cam.fov=56. if selfie_mini else 64.
	var mask:int=base_cam.cull_mask & ~(1<<19)
	if stage==1:mask&=~2
	selfie_cam.cull_mask=mask
	selfie_cam.environment=base_cam.environment
	selfie_cam.attributes=base_cam.attributes
	if base_cam.compositor!=null:selfie_cam.compositor=base_cam.compositor
	selfie_cam.set_meta("selfie_lens",true)
	g.add_child(selfie_cam)

	selfie_swivel=Vector2.ZERO
	selfie_age=.0
	selfie_flash=.0
	selfie_live=true
	flipped=true
	_close()
	seen.clear()
	_tick_selfie(.0)
	selfie_cam.make_current()
	eye=selfie_cam
	h.sfx("focus")
	queue_redraw()
	return true

func _restore_active_nyamu():
	if not is_instance_valid(h):return
	if selfie_had_active_nyamu and selfie_prev_active_nyamu!=null:
		h.actors.active["nyamu"]=selfie_prev_active_nyamu
	else:
		h.actors.active.erase("nyamu")
	selfie_had_active_nyamu=false
	selfie_prev_active_nyamu=null

func _exit_selfie(quiet:=false):
	if not selfie_live:return
	selfie_live=false
	selfie_flash=.0
	_close()
	seen.clear()
	if is_instance_valid(selfie_cam):
		var was_current:bool=selfie_cam.is_inside_tree() and selfie_cam.current
		selfie_cam.compositor=null
		if was_current and is_instance_valid(selfie_prev_cam) and selfie_prev_cam.is_inside_tree():
			selfie_prev_cam.make_current()
		selfie_cam.queue_free()
	elif is_instance_valid(selfie_prev_cam) and selfie_prev_cam.is_inside_tree():
		selfie_prev_cam.make_current()
	selfie_cam=null
	if is_instance_valid(selfie_actor):
		if selfie_owned:
			selfie_actor.queue_free()
			_restore_active_nyamu()
		elif selfie_mini:
			selfie_actor.gaze=selfie_saved_gaze
			if selfie_actor.mode=="wave":
				selfie_actor.play(selfie_saved_mode if not selfie_saved_mode.is_empty() else "idle",.5)
		else:
			if selfie_actor.portrait_pose==_selfie_pose:
				selfie_actor.portrait_pose=selfie_saved_pose
			selfie_actor.gaze=selfie_saved_gaze
			if selfie_actor.mode=="wink":
				selfie_actor.play(selfie_saved_mode if not selfie_saved_mode.is_empty() else "idle",.25)
	elif selfie_owned:
		_restore_active_nyamu()
	selfie_actor=null
	selfie_owned=false
	selfie_mini=false
	selfie_rel_vis=false
	selfie_saved_pose=Callable()
	selfie_saved_mode=""
	selfie_saved_gaze=Vector3.INF
	eye=selfie_prev_cam if is_instance_valid(selfie_prev_cam) else null
	selfie_prev_cam=null
	if not quiet and is_instance_valid(h):h.sfx("unfocus")
	queue_redraw()

func _selfie_pose(who):
	if selfie_saved_pose.is_valid():selfie_saved_pose.call(who)
	if not selfie_live or who!=selfie_actor:return
	var w:=smoothstep(.0,.36,selfie_age)
	if w<=.001:return
	who.joint("Head",Vector3(-.089,.117,.102)*w)
	for blend in who.shapes:
		if blend[2]=="Wink":blend[0].set_blend_shape_value(blend[1],w)
		elif blend[2] in ["にこり","Smile"]:blend[0].set_blend_shape_value(blend[1],w*.92)
		elif blend[2]=="ワ":blend[0].set_blend_shape_value(blend[1],w*.48)
	if who.motions!=null and who.motions.articulation.frame.has(".L") and who.ids.has("Arm.L") and who.ids.has("Forearm.L") and who.ids.has("Hand.L") and is_instance_valid(selfie_cam):
		var face:=Pose.center(who)
		var body_b:Basis=who.global_basis.orthonormalized()
		var target:=face+body_b*Vector3(.187,-.103+.014*sin(selfie_age*3.0),.085)
		var x:Vector3=(body_b*Vector3(.348,.931,.102)).normalized()
		var z:Vector3=(-target.direction_to(selfie_cam.global_position)).slide(x).normalized()
		if z.length_squared()>.001:
			var palm:Basis=Basis(x,z.cross(x),z)*who.motions.articulation.frame[".L"].transposed()
			var prior:Array[Quaternion]=[]
			var chain:Array[int]=[who.ids["Arm.L"],who.ids["Forearm.L"],who.ids["Hand.L"]]
			for id in chain:prior.append(who.sk.get_bone_pose_rotation(id))
			ARC.solve(who,".L",target,palm,body_b*Vector3(.422,-1.,-.141),.008)
			for i in chain.size():
				var q:Quaternion=who.sk.get_bone_pose_rotation(chain[i])
				who.sk.set_bone_pose_rotation(chain[i],prior[i].slerp(q,w).normalized())
			who.gesture(".L","peace",w)

func _tick_selfie(dt:float):
	if not selfie_live:return
	if not _world_ready() or not is_instance_valid(selfie_cam) or not is_instance_valid(selfie_actor):
		_exit_selfie(true)
		return
	if dt>.0 and not selfie_cam.current:
		_exit_selfie(true)
		return
	selfie_age+=dt
	if selfie_flash>.0:
		selfie_flash=move_toward(selfie_flash,.0,dt*4.2)
		queue_redraw()
	if selfie_rel_vis and stage==8 and g.get("assembled")!=true:
		if is_instance_valid(g.get("nyamu")):g.nyamu.visible=true
		if is_instance_valid(g.get("mutsu")):g.mutsu.visible=true
	if selfie_owned and is_instance_valid(selfie_prev_cam):
		var live_eye:Vector3=selfie_prev_cam.global_position
		var floor_y:float=_player_floor_y(live_eye)
		var target_pos:=Vector3(live_eye.x,floor_y,live_eye.z)
		if dt>.0:
			var step_d:float=Vector2(target_pos.x-selfie_actor.global_position.x,target_pos.z-selfie_actor.global_position.z).length()
			if "velocity" in selfie_actor:selfie_actor.velocity=clampf(step_d/maxf(dt,.001),.0,4.5)
		selfie_actor.global_position=target_pos
	if selfie_owned and selfie_actor.life<2.:selfie_actor.life=99.
	if selfie_mini and selfie_actor.mode=="wave" and selfie_actor.life<2.:selfie_actor.life=99.
	var face:Vector3
	if selfie_mini:face=selfie_actor.to_global(Vector3(.0,.155,.02))
	elif "sk" in selfie_actor and is_instance_valid(selfie_actor.sk) and selfie_actor.ids.has("Head"):
		face=Pose.center(selfie_actor)
	else:
		face=selfie_actor.global_position+Vector3.UP*1.48
	var base_fwd:Vector3=selfie_base_dir
	if not selfie_owned:
		var live_f:Vector3=selfie_actor.global_basis.z
		live_f.y=.0
		if live_f.length_squared()>.001:base_fwd=live_f.normalized()
	var right_ax:=Vector3.UP.cross(base_fwd)
	if right_ax.length_squared()<.001:right_ax=Vector3.RIGHT
	else:right_ax=right_ax.normalized()
	var cam_dir:Vector3=(Basis(Vector3.UP,selfie_swivel.x*.68)*Basis(right_ax,-selfie_swivel.y*.48)*base_fwd).normalized()
	var target_dist:float=.38 if selfie_mini else .62
	var safe_dist:float=target_dist
	var hit:Dictionary=g.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(face,face+cam_dir*(target_dist+.10),1,_ray_exclude()))
	if not hit.is_empty():
		safe_dist=clampf(face.distance_to(hit.position)-.07,.22 if selfie_mini else .34,target_dist)
	var side_vec:=Vector3.UP.cross(cam_dir)
	if side_vec.length_squared()<.001:side_vec=Vector3.RIGHT
	else:side_vec=side_vec.normalized()
	var mount:=face+cam_dir*safe_dist+Vector3.UP*(.02 if selfie_mini else .035)+side_vec*(.022 if selfie_mini else .052)
	var centre:=face+Vector3.UP*(-.025 if selfie_mini else -.055)
	var look_v:=centre-mount
	if look_v.length()>.08:
		var aim:=Basis.looking_at(look_v.normalized(),Vector3.UP)
		aim=aim*Basis.from_euler(Vector3(selfie_swivel.y*.28,selfie_swivel.x*.26,.016*sin(selfie_age*1.67)))
		selfie_cam.global_transform=Transform3D(aim,mount)
		selfie_cam.fov=(56. if selfie_mini else 64.)+clampf((target_dist-safe_dist)*26.,.0,12.)
	selfie_actor.gaze=selfie_cam.global_position

func _input(e:InputEvent):
	if not is_instance_valid(h) or not is_instance_valid(g) or _uses_front_lens():return
	if e.is_echo():return
	if not selfie_live:
		if e.is_action_pressed("alt_action") and _free_play():
			if _enter_selfie():get_viewport().set_input_as_handled()
		return
	if not _world_ready():
		_exit_selfie(true)
		return
	if e is InputEventMouseMotion:
		var speed_pref:float=float(h.controls.prefs.speed) if h.get("controls")!=null else 1.0
		var turn:Vector2=e.relative*speed_pref*.00095
		selfie_swivel.x=clampf(selfie_swivel.x-turn.x,-.42,.42)
		selfie_swivel.y=clampf(selfie_swivel.y-turn.y,-.22,.22)
		get_viewport().set_input_as_handled()
		return
	if e.is_action_pressed("alt_action") or e.is_action_pressed("lens") or e.is_action_pressed("pause") or e.is_action_pressed("retry"):
		_exit_selfie(false)
		get_viewport().set_input_as_handled()
		return
	if e.is_action_pressed("photo") or e.is_action_pressed("action"):
		if role=="" and is_instance_valid(eye):
			var sub=_locate()
			if sub!=null:
				idle_for=.0
				_open(sub)
		if Shutter.take(h):
			selfie_flash=.88
			if stage not in [4,6,8]:h.sfx("snap")
			queue_redraw()
		get_viewport().set_input_as_handled()

func _seat(a)->bool:
	return a.has_method("in_shot")

func _face(a)->Vector3:
	if _seat(a):return a.face.global_position
	if a.role=="plush":return a.to_global(Vector3(.0,.16,.02))
	if h.candids._paper(h,a):return a.global_position+Vector3.UP*1.43
	return Pose.center(a)

func _eligible(a)->bool:
	if _seat(a):return a.mood in ["sit","idle","nod"]
	if a.role=="plush":
		return a.joints!=null and (a==actor or a.mode in ["idle","wave","nod","relief","smile","focus","chin","watch","dance","sway","clap"])
	if not is_instance_valid(a.sk) or not a.ids.has("Head"):return false
	if stage==8:
		if a==g.nyamu:return false
		if a==g.mutsu:return a.velocity<2.4
		var key:String="raana" if a.role=="raana_bay" else a.role
		var roles:Dictionary=g.friends if g.assembled else g.players
		if not roles.has(key) or roles[key]!=a:return false
		if not g.assembled and a.velocity>3.4:return false
		return a.talk_amount<2.8
	if a.role=="tomori" and stage==2:return a==g.school.company.who and g.school.company.walk<.65
	if a.role=="anon" and stage==1:
		var room=g.port.alley
		if not is_instance_valid(room) or room.anon!=a:return false
		var job=room.portrait_job
		return room.knocking<.0 and room.meet_time<.0 and (not job or (job.stumble<.0 and not job.loading))
	if a.role=="sakiko" and stage==1:return a==g.port.sakiko and not g.port.left
	if a.role=="mutsumi" and stage==1:return a==g.port.mutsumi and g.port.frame_time<.0 and g.port.parting<.0
	if a.role=="raana_bay" and stage==1:return g.port!=null and g.port.sea!=null
	if a.role=="umiri" and h.candids._paper(h,a):return true
	if a==actor and (pose!=null or overlay):return true
	if a.can_pose_for_photo():return true
	return a.velocity<.45 and a.mode not in ["run","jog","sprint","leap","land","roll","dash","stagger","hit","fall","climb","drive"]

func _locate():
	var offers:=get_tree().get_nodes_in_group(&"dialogue_cast")
	for id in ["raana","plush"]:
		var ref:WeakRef=h.actors.active.get(id)
		if ref and is_instance_valid(ref.get_ref()) and ref.get_ref() not in offers:offers.append(ref.get_ref())
	var best=null
	var cost:=INF
	var extent:=eye.get_viewport().get_visible_rect().size
	var max_dist:float=7.0 if selfie_live else 6.4
	for person in offers:
		if not is_instance_valid(person) or person.is_queued_for_deletion() or not person.is_visible_in_tree() or not g.is_ancestor_of(person):continue
		if not CHARS.has(person.role) or seen.has(person.get_instance_id()) or not _eligible(person):continue
		var face:=_face(person)
		var d:=eye.global_position.distance_to(face)
		var min_d:float=.09 if person.role=="plush" else .223
		if d<min_d or d>max_dist or not eye.is_position_in_frustum(face):continue
		if not _seat(person) and person.role!="plush" and not h.candids._paper(h,person) and not h.candids._rendered(person,eye.cull_mask):continue
		var px:=eye.unproject_position(face)
		var uv:=px/extent
		var box:Rect2=Rect2(.06,.04,.88,.88) if selfie_live else Rect2(.15,.05,.70,.82)
		if not box.has_point(uv):continue
		var score:=uv.distance_to(Vector2(.5,.432))+d*.022
		if score>=cost:continue
		if not h.candids._clear_ray(eye,person,face,px):continue
		best=person
		cost=score
	return best

func _open(person):
	seen[person.get_instance_id()]=true
	actor=person
	role=actor.role
	shot_tag=CHARS[role]
	elapsed=.0
	touched=false
	overlay=false
	dotted=false
	ray_clear=true
	span=1.89
	var which:=1+int(swaps.get(shot_tag,0))%2
	swaps[shot_tag]=which
	var word:="selfie."+shot_tag+"."+str(which)
	if stage==2 and role=="tomori" and which==1:
		word="selfie.tomori.seated" if not h.line("selfie.tomori.seated").is_empty() else "selfie.tomori.2"
	phrase=h.line(word)
	eye.set_meta("portrait_subject",shot_tag)
	if role=="tomori" and stage==2:
		g.school.company.nod=1.
	elif _seat(actor):
		h.perform(actor,"nod",.491,eye.global_position)
	elif h.candids._paper(h,actor):
		g.folio.leaf()
	elif role=="plush":
		pose=Cotton.new()
		if equipment!=null and actor.get_meta("lens_carry",false):
			pose.start(actor,eye,equipment)
		else:
			pose.start_free(actor,eye)
	elif stage!=8 and actor.can_pose_for_photo():
		pose=Pose.new()
		pose.start(actor,eye)
		span=pose.dur
	else:
		# Layer over an existing stationary actor. Preserve every keyframe,
		# wrist constraint and held object when control returns to its script.
		pose=Pose.new()
		pose.a=actor
		pose.eye=eye
		pose.role=role
		pose.dur=Pose.BEATS[role][3]
		span=pose.dur
		overlay=true
		over=actor.portrait_pose
		rest_pose=actor.global_transform
		keep_look=actor.gaze
		actor.portrait_pose=_decorate
	Review.mark("lens.begin",[stage,role,word,eye.global_position.distance_to(_face(person))])

func _decorate(who):
	if over.is_valid():over.call(who)
	if not overlay or not pose or actor!=who:return
	var keep_hands:bool=who.holding or who.get_meta("custom_fingers",false) or who.get_meta("contact_wrists",false)
	if stage==8:
		keep_hands=(not g.assembled and role in ["anon","umiri","sakiko","tomori","raana_bay"]) or (g.assembled and role=="raana_bay")
	elif over.is_valid():
		keep_hands=true
	if keep_hands:
		who.joint("Head",Vector3(.059,.068,-.106)*pose.strength)
	else:pose.dress(who)
	for blend in who.shapes:
		if blend[2] in ["にこり","Smile"]:
			blend[0].set_blend_shape_value(blend[1],pose.strength*(.45 if role=="mutsumi" else .816))
		if role=="anon" and blend[2]=="Wink":blend[0].set_blend_shape_value(blend[1],pose.strength*.936)
		if role in ["taki","sakiko"] and blend[2]=="eyebrow_angry":blend[0].set_blend_shape_value(blend[1],pose.strength*.689*(1.-smoothstep(1.12,1.49,elapsed) if role=="sakiko" else 1.))

func _close():
	if is_instance_valid(actor):
		if role!="raana_bay":seen.erase(actor.get_instance_id())
		if overlay:
			if actor.portrait_pose==_decorate:
				actor.portrait_pose=over
				if actor.gaze.is_finite():actor.gaze=keep_look
		elif pose:pose.close()
		if stage==2 and role=="tomori" and is_instance_valid(g) and is_instance_valid(g.school) and is_instance_valid(g.school.company):
			g.school.company.photo_look=.0
	if is_instance_valid(eye) and not shot_tag.is_empty() and eye.get_meta("portrait_subject","")==shot_tag:eye.remove_meta("portrait_subject")
	if role!="":Review.mark("lens.finish",[stage,role,elapsed])
	role=""
	shot_tag=""
	phrase=""
	actor=null
	pose=null
	overlay=false
	over=Callable()
	fade=.0
	ray_clear=true
	queue_redraw()

func can_take(at)->bool:
	if not _free_play():return false
	if stage==2:
		# While explicitly framed, a shutter must not skip the warning and
		# start the blackout, even between lens-up and the first pose frame.
		if g.school_lights.blackout:return false
		if at==g.school.company.root:return true
		return not at and active and role=="tomori" and is_instance_valid(actor)
	if not active or not is_instance_valid(actor):return false
	if stage!=1 or g.port.sea:return false
	return role=="anon" and (not at or at==actor) and actor==g.port.alley.anon and g.port.alley.portrait_job.step==g.port.alley.portrait_job.DONE

func _flip_cue(dt:float):
	var show_key:=false
	if _uses_front_lens():
		if not equipment or not equipment.inner:return
		if equipment.inner.live:flipped=true
		show_key=g.target<0 and g.board<0 and equipment.inner.available() and h.signs.can_answer_shutter()
		if show_key:
			flip_time+=dt
			var cue_label:String=h.line("key.1.flip_cam")
			if cue_label.is_empty():cue_label="切换前置自拍"
			flip_text=h.prompt_label("alt_action")+"   "+cue_label
	else:
		show_key=active and h.signs.can_answer_shutter()
		if show_key:
			flip_time+=dt
			if selfie_live:
				flip_text=h.prompt_label("alt_action")+" 退出自拍   ·   "+h.prompt_label("photo")+" 拍照"
			else:
				flip_text=h.prompt_label("alt_action")+" 切换前置自拍"
	var target_a:float=(.92 if not flipped or selfie_live else .72) if show_key else .0
	var prev:=flip_alpha
	flip_alpha=move_toward(flip_alpha,target_a,dt*4.7)
	if flip_alpha!=prev:queue_redraw()

func _process(dt:float):
	if selfie_live:_tick_selfie(dt)
	if not _free_play():
		if selfie_live:_exit_selfie(true)
		if active or role!="" or flip_alpha>.001:
			flip_alpha=.0
			_close()
			active=false
			search=.0
			seen.clear()
			queue_redraw()
		return
	var current:=get_viewport().get_camera_3d()
	if not current:return
	if current!=eye:
		_close()
		seen.clear()
		eye=current
	active=true
	equipment=g.port.talent if _uses_front_lens() else null
	_flip_cue(dt)
	if role!="":
		elapsed+=dt
		if not is_instance_valid(actor) or not actor.is_visible_in_tree() or actor.is_queued_for_deletion() or not _eligible(actor):
			_close()
			return
		var focus:=_face(actor)
		var hold_dist:float=7.8 if selfie_live else 7.2
		var in_view:=eye.is_position_in_frustum(focus) and eye.global_position.distance_to(focus)<hold_dist
		var watching:=in_view
		if watching:
			var fuv:=eye.unproject_position(focus)/eye.get_viewport().get_visible_rect().size
			var watch_box:Rect2=Rect2(.03,.03,.94,.92) if selfie_live else Rect2(.06,.04,.88,.90)
			watching=watch_box.has_point(fuv)
			if watching:
				search-=dt
				if search<=.0:
					search=.18
					ray_clear=h.candids._clear_ray(eye,actor,focus,eye.unproject_position(focus))
				watching=ray_clear
		if not watching:idle_for+=dt
		else:idle_for=.0
		var hold_pose:bool=watching and role!="raana_bay"
		fade=smoothstep(.011,.23,elapsed)*(1. if hold_pose else (1.-smoothstep(span-.326,span,elapsed)))*(1.-smoothstep(.0,.35,idle_for))
		aim_point=focus
		if overlay:
			if actor.portrait_pose!=_decorate:_close();return
			actor.gaze=eye.global_position
			pose.t=elapsed
			pose.strength=fade
		elif pose:
			if not pose.tick(dt,watching):
				_close()
				return
		elif stage==2 and role=="tomori":
			g.school.company.photo_look=fade
		elif _seat(actor) and elapsed>.51 and not touched:
			touched=true
			var turn:Vector3=actor.global_position+actor.global_basis.x*1.68+Vector3.UP*.86
			h.perform(actor,"sit",1.27,turn)
		if not dotted and fade>.91:
			dotted=true
			Review.mark("lens.apex",[stage,role,elapsed])
		var finished_beat:bool=(role=="raana_bay" and elapsed>=span)
		if finished_beat or idle_for>.35:
			_close()
			return
		if watching or idle_for>.0:queue_redraw()
		return
	search-=dt
	if search>.0:return
	search=.083
	var subject=_locate()
	if not subject:return
	idle_for=.0
	_open(subject)

func _draw():
	if selfie_flash>.005:
		draw_rect(Rect2(Vector2.ZERO,size),Color(1.,.97,.91,selfie_flash*.68))
	if selfie_live and active:
		var m_x:float=size.x*.048
		var m_y:float=size.y*.062
		var arm_len:float=34.*size.y/1080.
		var rim:=Color(ornament,.56)
		var stroke_w:float=maxf(2.,2.6*size.y/1080.)
		for ix in 2:
			for iy in 2:
				var cx:float=m_x if ix==0 else size.x-m_x
				var cy:float=m_y if iy==0 else size.y-m_y
				var dx:float=arm_len if ix==0 else -arm_len
				var dy:float=arm_len if iy==0 else -arm_len
				draw_line(Vector2(cx,cy),Vector2(cx+dx,cy),rim,stroke_w)
				draw_line(Vector2(cx,cy),Vector2(cx,cy+dy),rim,stroke_w)
	if active and flip_alpha>.001 and not flip_text.is_empty():
		var mark:Vector2=size*Vector2(.06,.865)
		var scale_key:=maxi(15,roundi(22.*size.y/1080.))
		draw_string_outline(h.signs.font,mark,flip_text,HORIZONTAL_ALIGNMENT_LEFT,-1,scale_key,5,Color("2c211e",.788*flip_alpha))
		draw_string(h.signs.font,mark,flip_text,HORIZONTAL_ALIGNMENT_LEFT,-1,scale_key,Color(ink,flip_alpha))
	if not active or phrase.is_empty() or fade<.03 or not is_instance_valid(eye) or not is_instance_valid(actor):return
	if eye.is_position_behind(aim_point) or not h.signs.can_answer_shutter():return
	if not eye.is_position_in_frustum(aim_point):return
	var font:Font=h.signs.font
	var scale0:=size.y/1080.
	var fontsize:=maxi(15,roundi(23.*scale0))
	var where:=eye.unproject_position(aim_point)
	var extent:=font.get_string_size(phrase,HORIZONTAL_ALIGNMENT_LEFT,-1,fontsize)
	var w:=extent.x+57.*scale0
	var side:=1. if where.x<size.x*.54 else -1.
	var x:=clampf(where.x+side*(148.*scale0+w*.5),51.*scale0+w*.5,size.x-51.*scale0-w*.5)
	var y:=clampf(where.y-36.*scale0+21.*scale0*(1.-fade),.182*size.y,.713*size.y)
	var card:=Rect2(Vector2(x-w*.5,y-26.*scale0),Vector2(w,52.*scale0))
	var tone:=Color("281d2c",.871*fade)
	var stroke:=Color(ornament,.842*fade)
	var shape:=StyleBoxFlat.new()
	shape.bg_color=tone
	shape.border_color=stroke
	shape.set_border_width_all(maxi(1,roundi(scale0)))
	shape.set_corner_radius_all(maxi(6,roundi(22.*scale0)))
	shape.shadow_color=Color(.04,.012,.02,.254*fade)
	shape.shadow_size=5
	shape.shadow_offset=Vector2(.0,2.*scale0)
	draw_style_box(shape,card)
	var end:=Vector2(x-(w*.5-22.*scale0)*side,y+26.*scale0)
	draw_colored_polygon(PackedVector2Array([end+Vector2(16.*side,-.6)*scale0,end+Vector2(-6.*side,11.)*scale0,end+Vector2(.0,-.5)*scale0]),stroke)
	draw_string(font,Vector2(x-extent.x*.5,y+font.get_ascent(fontsize)-extent.y*.5),phrase,HORIZONTAL_ALIGNMENT_LEFT,-1,fontsize,Color(ink,fade))
