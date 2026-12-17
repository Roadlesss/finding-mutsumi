extends "res://episodes/develop/baths.gd"
# A saved print carries the actual photograph and the geometry visible when it was taken.
const TRACE_SHEET=preload("res://episodes/develop/argent/trace.gdshader")
var last_frame:={}
var potential:={}
var exposures:={}
var activated=preload("res://episodes/develop/argent/drop.gd").new()
var images:={}
var paths:={}
var incarnating:=[]
var pending:={}
var preview
var outline
var guide_material
var held_photo:Texture2D
var dark_pulse:=.0
var marking:=.0
var exposure_t:=9.
var border_t:=.0
var previous_snap:=-1
var frozen:=.0
var cast:int=0
var verified_saved:=false
var first_print:=false
var camera_shot_count:=0
var arm_turn:=.0
var frame_count:=0
var shot_shift:=.0
var danger:=.0
var hunter
var slit
var reach:=0.
var phantom:=false
var chase_started:=false
var afterimage:=.0
var rescued:=false
var checked:=false
var paper_seen:=false
func _negative_mount():
	activated.mount(self)
	preview=group(root)
	outline=_metal(preview,"Walk")
	guide_material=ShaderMaterial.new()
	guide_material.shader=TRACE_SHEET
	guide_material.set_shader_parameter("slide",Plate.archive(9))
	outline.material_override=guide_material
	outline.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	preview.visible=false

func _subject()->Dictionary:
	return optics.subject()

func _sighted()->bool:
	if not phantom or not is_instance_valid(hunter) or not hunter.visible:return false
	var target=hunter.global_position
	var v=target-cam.global_position
	var d=v.length()
	if d>20. or d<.064 or v.normalized().dot(-cam.global_basis.z)<.72:return false
	if not cam.is_position_in_frustum(target):return false
	var ray=PhysicsRayQueryParameters3D.create(cam.global_position,target,1)
	var hit=cam.get_world_3d().direct_space_state.intersect_ray(ray)
	return hit.is_empty() or hit.position.distance_to(target)<.36

func _exposing():
	if phase!="walk" or not host.developing or previous_snap==host.last_take:return
	previous_snap=host.last_take
	pending=_subject()
	pending["stage"]=stage
	cast+=1
	exposure_t=.0
	dark_pulse=.781
	host.foley.play_cue("snap",-1.6,1.,false,"rangefinder")

func expose_image(still:Image,key_id:String):
	if gone or not still or still.is_empty():return
	if not exchange.waiting.is_empty():
		exchange.expose(still,key_id)
		return
	if phase!="walk" or pending.is_empty():return
	var record:=pending.duplicate()
	pending={}
	# An unrelated snapshot is still a real album image. It cannot erase the
	# correctly exposed subject in the player's other hand.
	if int(record.get("stage",0))!=stage:return
	if still.has_mipmaps():still.clear_mipmaps()
	still.generate_mipmaps(false)
	var actual:=ImageTexture.create_from_image(still)
	camera_shot_count+=1
	if not plates_on_wire.is_empty():
		var item=plates_on_wire[(camera_shot_count-1)%plates_on_wire.size()]
		item.get_child(1).material_override.set_shader_parameter("frame",actual)
	if stage>=4 or not record.has("kind"):return
	record["image"]=key_id
	if not key_id.is_empty():images[key_id]=actual
	optics.carry(record,actual)

func _safe_impression(data:Dictionary)->Dictionary:
	return {"style":clampi(int(data.get("style",0)),0,2),"breadth":clampf(float(data.get("breadth",1.)),.752,1.285),"gear":clampi(int(data.get("gear",0)),0,2),"bias":clampf(float(data.get("bias",.0)),-.256,.256),"image":str(data.get("image",""))}

func _pin_photos():
	# The album holds the durable copy. Retain just the installed prints and the sheet in hand.
	var keys=[]
	if last_frame.has("image"):keys.append(last_frame.image)
	for ix in paths:keys.append(paths[ix].image)
	for k in images.keys():
		if k not in keys:images.erase(k)

func _picture(key_id:String)->Texture2D:
	if images.has(key_id):return images[key_id]
	if key_id.begins_with("snap-07-"):
		var from_book=host.journal.album_texture(key_id)
		if from_book:
			images[key_id]=from_book
			return from_book
	return null

func _aiming()->Dictionary:
	if stage!=1 or paths.has("0") or last_frame.get("kind","")!="table" or held_photo==null:return {}
	var ledge:float=INLETS[0]
	var front=pos.z-ledge
	if front<.189 or front>9.47 or pos.y>1.731:return {}
	var dir=-cam.global_basis.z
	if dir.z>-.326 or dir.y>.724:return {}
	var aim_x=dir.x/maxf(-dir.z,.127)
	var turn=clampf(-atan(aim_x)*.72+arm_turn,-.358,.358)
	var offset=clampf(pos.x+aim_x*(front+2.194)+shot_shift,-5.013,5.013)
	var length=clampf(1.012/cos(turn),1.,1.158)
	var width=float(last_frame.breadth)
	var a=offset+sin(turn)*3.
	if absf(a)>5.373:turn*=.363
	return {"x":offset,"angle":turn,"length":length,"index":stage-1,"start":ledge,"width":width}

func _frame_transform(d:Dictionary)->Transform3D:
	return Transform3D(Basis(Vector3.UP,d.angle),V(d.x,.028,d.start-3.))

func _impression_tick(dt:float):
	if activated.visible:
		if phase=="walk":activated.update_sheet(self,dt)
		else:activated.hide()
	dark_pulse=move_toward(dark_pulse,.0,dt*4.728)
	marking=move_toward(marking,.0,dt*3.97)
	exposure_t+=dt
	potential=_aiming() if phase=="walk" and not lens else {}
	preview.visible=not potential.is_empty()
	if preview.visible:
		preview.transform=_frame_transform(potential)
		outline.position.y=.06+.019*sin(clock*4.136)
		outline.scale=V(potential.width,1.,potential.length)
		guide_material.set_shader_parameter("alpha",.539+.151*sin(clock*3.22))
	for b in incarnating.duplicate():
		b[0]+=dt
		var f=smoothstep(.258,.869,b[0])
		b[1].position.y=lerpf(-3.019,.0,f)
		b[1].visible=b[0]>.26
		b[3].visible=b[0]<.634
		for collision in b[4]:collision.disabled=b[0]<.528
		for i in b[2].size():b[2][i].set_shader_parameter("develop",clampf(f*2.1-float(i)*.196,.0,1.))
		if b[0]>.876:
			b[3].queue_free()
			incarnating.erase(b)
	_border_feedback(dt)

func _border_feedback(dt:float):
	var desired=1. if preview.visible else .0
	border_t=lerpf(border_t,desired,1.-exp(-dt*8.638))

func _print_path(record:Dictionary,recover:=false):
	var d=record.duplicate()
	var idx=str(d.index)
	if exposures.has(idx):
		var prev:Node3D=exposures[idx]
		for born in incarnating.duplicate():
			if prev.is_ancestor_of(born[1]):incarnating.erase(born)
		for shape in prev.find_children("*","CollisionShape3D",true,false):shape.disabled=true
		prev.queue_free()
	var place=group(root)
	place.name="SilverPath"+idx
	place.transform=_frame_transform(d)
	var lane=group(place)
	var deck=_lane(lane,d.style,d.width,d.length)
	# Collision is real from the first footfall. Only its visible emulsion rises.
	var craft=lane.get_child(0)
	var image=_picture(d.image) if recover else held_photo
	var emulsion=[]
	if image:
		var strake=Plate.photo(craft,V(.0,.026,1.528),image,Vector2(1.984,1.147),1.)
		strake.rotation.x=-PI*.5
		strake.material_override.set_shader_parameter("glow",.771)
		emulsion.append(strake.material_override)
	# The full-size table in the image comes down onto its four real
	# legs. The hidden steel bearer takes the load while it develops.
	var long_table=_metal(craft,"Bench",V(.0,-.854,.0),PI*.5)
	long_table.scale=V(3.058,1.,2.47)
	for side in [-1.,1.]:
		panel(craft,V(side*1.071,-.012,.0),V(.042,.057,7.432),.013,"ffc57b",1.211)
	if not recover:
		activated.load_sheet(self,place,image,d.width)
		craft.position.y=-3.019
		craft.hide()
		var sole=_metal(lane,"Walk",V(.0,.006,.0))
		sole.scale=craft.scale
		var footprint=guide_material.duplicate()
		footprint.set_shader_parameter("slide",image)
		footprint.set_shader_parameter("alpha",.823)
		sole.material_override=footprint
		var waiting=[]
		for collision in lane.find_children("*","CollisionShape3D",true,false):
			if collision.get_parent().position.y>.0:
				collision.disabled=true
				waiting.append(collision)
		for em in emulsion:em.set_shader_parameter("develop",.0)
		incarnating.append([.0,craft,emulsion,sole,waiting])
	exposures[idx]=place
	paths[idx]=d
	_pin_photos()

func _press_sheet()->bool:
	if phase!="walk" or lens:return false
	if optics.paste():return true
	if stage==2 and last_frame.get("kind","")=="support":
		var gate:int=contact.approach()
		if gate>=0 and gate==contact.origin:
			contact.fix(gate,held_photo)
			paths[str(3+gate)]={"image":last_frame.image}
			host.foley.point(contact.clips[gate],"motor",-13.,.866,12.,false,"drying-roller")
			optics._release()
			return true
	var frame=_aiming()
	if frame.is_empty():return false
	var d=last_frame.duplicate()
	d.merge(frame,true)
	_print_path(d)
	first_print=true
	frame_count+=1
	preview.visible=false
	marking=.829
	sfx("paper")
	host.foley.point(exposures[str(frame.index)],"motor",-17.8,.785,11.)
	last_frame={}
	pending={}
	held_photo=null
	potential={}
	if host.automated:print("IMPRINT ",JSON.stringify(d))
	return true
func _restore_prints(data):
	if not data is Dictionary:return
	for i in [0,3,4]:
		var key_id:=str(i)
		if not data.get(key_id) is Dictionary:continue
		var source:Dictionary=data[key_id]
		var d:=_safe_impression(source)
		if i>0:
			if i==4 and not paths.has("3"):continue
			paths[key_id]={"image":d.image}
			contact.fix(i-3,_picture(d.image))
			continue
		d.merge({"index":i,"angle":clampf(float(source.get("angle",0.)),-.358,.358),"x":clampf(float(source.get("x",0.)),-5.02,5.02),"start":INLETS[0],"length":clampf(float(source.get("length",1.012)),1.,1.163),"width":d.breadth})
		_print_path(d,true)
