extends RefCounted
# Called once per deliberate shutter. Only the subject in the viewfinder
# can answer. A second shutter still prints while the cast is talking.
const MOODS := {"nyamu":"wink","anon":"wink","taki":"hit","umiri":"focus",
	"tomori":"worried","raana":"nod","soyo":"smile","mutsumi":"nod",
	"sakiko":"angry","uika":"smile"}
const DISTANCE := 6.
var next_response:=-1

func _clear(game)->bool:
	if game.changing or game.ended or game.menu.visible or game.get_tree().paused or not is_instance_valid(game.live):return false
	if game.chapter==7 and str(game.live.get("phase")) in ["frame","listen","offer","return","through","redevelop"]:return false
	return game.signs.can_answer_shutter()

func _paper(game,who)->bool:
	return game.chapter==3 and game.live.get("umi")==who and game.live.folio.shown and is_instance_valid(game.live.folio.edition) and game.live.folio.edition.is_visible_in_tree()

func _rendered(who,mask:int)->bool:
	for part in who.figure.find_children("*","MeshInstance3D",true,false):
		if part.layers&mask and part.is_visible_in_tree() and part.cast_shadow!=GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY and part.transparency<.97:
			return true
	return false

func _clear_ray(cam:Camera3D,person:Node3D,focus:Vector3,pixel:Vector2)->bool:
	# Orthographic cameras shoot parallel rays. Ignore the subject's own
	# collider, but never see through scenery or a closed classroom door.
	var origin:=cam.project_ray_origin(pixel)
	var ray:=PhysicsRayQueryParameters3D.create(origin,focus,1)
	ray.hit_from_inside=true
	var world:=cam.get_world_3d().direct_space_state
	var ignored:Array[RID]=[]
	for i in 4:
		var hit:=world.intersect_ray(ray)
		if hit.is_empty():return true
		var obstacle:Node=hit.collider
		if obstacle==person or person.is_ancestor_of(obstacle):return true
		if not (obstacle is CharacterBody3D):return false
		ignored.append(hit.rid)
		ray.exclude=ignored
	return false

func frame(game,cam:Camera3D,mask:int)->Dictionary:
	if Time.get_ticks_msec()<next_response or not _clear(game):return {}
	var people:Array=game.get_tree().get_nodes_in_group(&"dialogue_cast")
	for id in ["raana","plush"]:
		var ref:WeakRef=game.actors.active.get(id)
		if ref and is_instance_valid(ref.get_ref()) and ref.get_ref() not in people:people.append(ref.get_ref())
	var vf_actor=null
	if game.live.has_meta("viewfinder"):
		var vf=game.live.get_meta("viewfinder")
		if is_instance_valid(vf) and is_instance_valid(vf.actor):
			vf_actor=vf.actor
			if vf_actor not in people:people.append(vf_actor)
	var is_selfie:bool=cam.has_meta("selfie_lens")
	var best:={}
	var rank:=INF
	var size:=cam.get_viewport().get_visible_rect().size
	for who in people:
		if not is_instance_valid(who) or not who.is_visible_in_tree() or not game.live.is_ancestor_of(who) or who.is_queued_for_deletion():continue
		var seated:bool=who.has_method("in_shot")
		var is_plush:bool=who.role=="plush"
		var role:String="raana" if seated or who.role=="raana_bay" else ("mutsumi" if is_plush else who.role)
		var credit_role:String="raana" if seated or who.role=="raana_bay" else ("mutsumi_doll" if is_plush else ("mutsumi_real" if who.role=="mutsumi" else who.role))
		if role not in MOODS:continue
		var paper:=_paper(game,who)
		var focus:Vector3
		if seated:focus=who.face.global_position
		elif is_plush:focus=who.to_global(Vector3(.0,.16,.02))
		elif paper:focus=who.global_position+Vector3.UP*1.43
		elif is_instance_valid(who.sk) and who.ids.has("Head"):
			focus=who.sk.global_transform*who.sk.get_bone_global_pose(who.ids.Head)*who.head_local
		else:continue
		if not cam.is_position_in_frustum(focus):continue
		var distance:=cam.global_position.distance_to(focus)
		var min_d:float=.09 if is_plush else .21
		var max_d:float=7.2 if is_selfie else DISTANCE
		if distance>max_d or distance<min_d:continue
		var pixel:=cam.unproject_position(focus)
		var uv:=pixel/size
		if not Rect2(.02,.025,.96,.95).has_point(uv):continue
		var score:=uv.distance_to(Vector2(.5,.43))+distance*.025
		if is_selfie and role=="nyamu":score+=1.5
		if vf_actor!=null and who==vf_actor:score-=.35
		if score>=rank:continue
		if not seated and not is_plush and not paper and not _rendered(who,mask):continue
		if not _clear_ray(cam,who,focus,pixel):continue
		best={"who":weakref(who),"role":role,"credit":credit_role,"still":paper,"cat":seated,"plush":is_plush,"eye":cam.global_position}
		rank=score
	return best

func respond(game,frame_info:Dictionary):
	if frame_info.is_empty() or not _clear(game):return
	var actor=frame_info.who.get_ref()
	if not is_instance_valid(actor) or not actor.is_visible_in_tree() or actor.is_queued_for_deletion() or not game.live.is_ancestor_of(actor):return
	var role:String=frame_info.role
	var id:="snap.react."+role
	var line:String=game.line(id)
	if line.is_empty():return
	next_response=Time.get_ticks_msec()+900
	# The printed exposure is already in the album. Never change an authored
	# grip, dance, portrait, run or held prop to get a different pose.
	if frame_info.still:
		game.live.folio.leaf()
	elif frame_info.cat:
		if actor.mood=="sit":game.perform(actor,"nod",.63)
	elif frame_info.get("plush",false):
		if actor.mode in ["idle","wave","nod","relief","smile","focus","chin","watch"]:
			game.perform(actor,"clap",1.05,frame_info.eye)
	elif actor.can_pose_for_photo():
		game.perform(actor,MOODS[role],.97 if role!="taki" else .81)
		actor.shutter_look=frame_info.eye
	game.voice(id,clampf(line.length()*.115+.44,1.75,3.65))
