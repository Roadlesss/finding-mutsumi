extends Node3D

# A fall stays in the actual hall. The player body and the chase do not
# drift while the camera and both hands take the weight. Death and
# rewind keep their own camera, scripts, audio and timing.
const FIT=preload("res://actors/hands.gd")
const LIFT:=0.030000
const ORIGIN:=Vector3(0.0985199295,-0.0890682898,0.1371354084)
const HAND_AXES:=Basis(Vector3(-.380496,.313170,-.870142),Vector3(-.884897,.150057,.440954),Vector3(.268664,.937767,.220027))
const FRONT:=22.00*PI/180.
const DOWN:=.452
const LOAD:=.565
const PUSH:=.764
const UP:=1.872
var g
var s
var palms:Array[Node3D]=[]
var skin:Array[MeshInstance3D]=[]
var leaves:Array[MeshInstance3D]=[]
var ground:Array[Vector3]=[]
var pose:=""
var age:=.0
var hide_prop:=false
var hide_phone:=false
var visible_input:=true
var had_physics:=true
var reduced:=false
var fold_from:=.0
var book_thickness:=1.
const PRESS_RATIO:=.082
const EMBOSS:=.08012
var rest:=Transform3D.IDENTITY
var lens:=58.
var bearing:=Basis.IDENTITY
var base:=Vector3.ZERO
var lean:=1.
var height:=.0
var stride:=1.
var observed:=.0
var events:={}

func bind(game,school):
	g=game
	s=school
	process_physics_priority=g.process_physics_priority+1
	for i in 2:
		var mount:=Node3D.new()
		add_child(mount)
		var hand:=FIT.install(mount,"reach",.001,1.)
		if not hand or hand.find_blend_shape_by_name("Brace")<0:
			push_error("Missing school fall pose")
			set_physics_process(false)
			return
		palms.append(mount)
		skin.append(hand)
	# Reuse the curved two-sided petals from the neighbouring greenhouse.
	for j in 9:
		var petal:MeshInstance3D=s.garden.petal(self,Vector3.ZERO,.029+.007*sin(j*2.21),.020+.004*cos(j*2.21),"f6b6c6" if j%3 else "ffdbdc",Vector3.ZERO)
		petal.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		leaves.append(petal)
	hide()

func _floor(at:Vector3)->float:
	var origin:=Vector3(at.x,height+.223,at.z)
	var ray:=PhysicsRayQueryParameters3D.create(origin,origin-Vector3.UP*.491)
	ray.exclude=[g.player.get_rid()]
	var hit:=get_world_3d().direct_space_state.intersect_ray(ray)
	if not hit.is_empty() and hit.normal.y>.88:return hit.position.y
	return height

func _near_wall()->float:
	var room:=1.
	for side in [-.194,.0,.194]:
		var origin:=base+bearing*Vector3(side,.197,.0)
		var ray:=PhysicsRayQueryParameters3D.create(origin,origin-bearing.z*.764)
		ray.exclude=[g.player.get_rid()]
		var hit:=get_world_3d().direct_space_state.intersect_ray(ray)
		if hit.is_empty():continue
		room=minf(room,clampf((origin.distance_to(hit.position)-.173)/.571,.45,1.))
	return room

func _place():
	rest=g.cam.transform
	lens=g.cam.fov
	bearing=g.player.global_basis.orthonormalized()
	base=g.player.global_position
	height=s.H if base.z>9. else .0
	height=_floor(base)
	base.y=height
	stride=_near_wall()
	ground.clear()
	for i in 2:
		var side:=1. if i==1 else -1.
		var point:=base+bearing*Vector3(side*.171+lean*.035,.0,-(.423+.010*lean*side)*stride)
		point.y=_floor(point)
		# The moving folio is a graphic over the solid walkway.
		if pose=="paper" and point.z>=-24.55 and point.z<=-23.35:
			# When pressed the foil, raised letters and spine are still
			# 6.57 mm above the hinge. Keep all fingertips above that face.
			point.y=maxf(point.y,s.paper.global_position.y+PRESS_RATIO*EMBOSS)
		ground.append(point)
		palms[i].visible=true
	show()

func start(hazard:String,side:=1.)->bool:
	if not pose.is_empty() or palms.size()!=2 or g.ended or g.rewinding:return false
	if is_instance_valid(g.school_lights) and g.school_lights.locker_active:return false
	pose=hazard
	age=.0
	lean=signf(side) if absf(side)>.01 else 1.
	reduced=g.controls.prefs.reduced or float(g.controls.prefs.bob)<.05
	events.clear()
	hide_prop=g.prop.visible
	hide_phone=g.school_lights.hand.hands.visible
	visible_input=g.is_processing_input()
	had_physics=g.is_physics_processing()
	if pose=="paper":
		fold_from=s.paper.rotation.x
		book_thickness=s.paper.scale.y
	g.set_process_input(false)
	g.set_physics_process(false)
	g.prop.hide()
	g.school_lights.hand.hands.hide()
	g.buffer=.0
	g.duck_buffer=.0
	_place()
	_perform(.0)
	return true

func _once(tag:String,t:float)->bool:
	if age<t or events.has(tag):return false
	events[tag]=age
	return true

func _sound(key:String,level:float,tune:float):
	if g.sounds:g.sounds.play_cue(key,level,tune)

func _arm(i:int,t:float):
	var side:=1. if i==1 else -1.
	var first:=side==lean
	var contact:=DOWN+(.0 if first else .056)
	var thrust:=smoothstep(.092,contact,t)
	var rise:=smoothstep(.848 if first else .957,1.302 if first else 1.397,t)
	var press:=smoothstep(.237,contact,t)*(1.-rise)
	var angle:=side*(.254-.241*(1.-press))+.047*lean
	var forward:Vector3=-bearing.z.rotated(Vector3.UP,angle)
	var left:Vector3=Vector3.UP.cross(forward)
	var flat:=Basis(forward,left*side,Vector3.UP)
	# The shoulder follows the camera, but the pads and heels stay
	# fixed in world space as the elbows absorb and return the weight.
	var anchor:=ground[i]+Vector3.UP*(LIFT+.0007)
	var pull:=smoothstep(1.344,1.726,t)
	var swipe:=sin(PI*smoothstep(1.141,1.544,t))
	var toe:=Vector3(side*(.236-.159*swipe),-.226+.077*swipe-.334*pull,-.372-.076*swipe)
	var catch:Vector3=g.cam.to_global(Vector3(side*.258,-.521,-.283))
	var wrist:Vector3=catch.lerp(anchor,thrust)
	wrist=wrist.lerp(g.cam.to_global(toe),rise)
	wrist.y+=.126*sin(PI*thrust)+.088*sin(PI*rise)
	wrist.y=maxf(wrist.y,anchor.y+.094*(1.-press))
	var tilt:=FRONT-.275*(1.-press)-.311*swipe
	var mat:=flat*Basis(Vector3.UP,tilt)*Basis(Vector3.RIGHT,side*(.38*(1.-press)-.762*swipe))*HAND_AXES.transposed()
	palms[i].global_transform=Transform3D(mat,wrist-mat*ORIGIN)
	palms[i].visible=t>.10 and t<1.713
	var hand:=skin[i]
	hand.set_blend_shape_value(1,1.-press)
	hand.set_blend_shape_value(3,press)

func _gust(t:float):
	for j in leaves.size():
		var node:=leaves[j]
		var progress:=smoothstep(.426+.019*(j%3),.994+.083*(j%4),t)
		var lift:=sin(PI*progress)
		var drift:=.109*progress
		var pos:=base+bearing*Vector3(.068*sin(3.457*j)+.248*cos(1.247*j)+drift*lean,.0,-(.447+.061*j+drift)*stride)
		var y:=lerpf(ground[0].y,ground[1].y,.5)
		pos.y=y+.004+(1. if not reduced else .31)*lift*(.049+.027*cos(3.64*j))
		node.global_position=pos
		node.rotation=Vector3(.427*lift,3.61*j+progress*(1.6+.847*cos(j)),lift*2.83)
		node.visible=t<1.401

func _flatten(t:float):
	# During the fall, the normal corridor tick is suspended. Drive the
	# nine hinges from the same angle as the leaf so none stands upright
	# after the student's weight has pressed the concertina into the floor.
	var folded:=smoothstep(.0,.302,t)
	var pressure:=smoothstep(.096,.363,t)*(1.-smoothstep(1.12,1.74,t))
	s.paper.rotation.x=lerpf(fold_from,.0,folded)
	s.paper.scale.y=book_thickness*lerpf(1.,PRESS_RATIO,pressure)
	if s.novel:
		for pivot in s.novel.crease:
			pivot.scale.y=maxf(.02,-sin(s.paper.rotation.x)*1.47)
			pivot.scale.z=maxf(.02,cos(s.paper.rotation.x)*1.45)

func _perform(t:float):
	var plunge:=clampf((t-.074)/(.506-.074),.0,1.)
	# Acceleration until first contact, compression, a small rebound,
	# then a second push as the trailing foot comes underneath.
	var descent:=plunge*plunge
	var compress:=smoothstep(.472,LOAD,t)
	var rebound:=smoothstep(LOAD,.723,t)
	var getup:=smoothstep(PUSH,1.662,t)
	var unweight:=smoothstep(1.417,UP,t)
	var effort:=sin(PI*smoothstep(1.283,1.568,t))
	var take:float=descent*(1.-getup)
	var rest_y:float=g.player.global_position.y+rest.origin.y
	var floor_y:=maxf(height,(ground[0].y+ground[1].y)*.5)
	var low:=floor_y+(.311 if reduced else .296)-.073*compress+.046*rebound
	var eye:Vector3=g.player.to_global(rest.origin)
	eye.y=lerpf(rest_y,low,take)-(.028 if reduced else .081)*effort
	var move:=smoothstep(.0,LOAD,t)*(1.-smoothstep(PUSH,1.527,t))
	eye+=bearing*Vector3(lean*(.064*move-.025*effort),.0,-.124*stride*move)
	g.cam.global_position=eye
	var tilt:=smoothstep(.032,.486,t)*(1.-smoothstep(.88,1.475,t))
	var balance:=smoothstep(.01,.472,t)*(1.-smoothstep(.602,1.306,t))
	var roll:=lean*(.307*balance-.082*effort+.037*sin(PI*unweight))
	var aim:=-.625+.059*rebound-.069*sin(PI*compress)
	var pitch:=lerpf(rest.basis.get_euler().x,aim,tilt)
	if not reduced:pitch-=.047*effort
	g.cam.rotation=Vector3(pitch,lean*.014*balance,lerpf(rest.basis.get_euler().z,roll*(.075 if reduced else 1.),smoothstep(.0,.163,t)*(1.-unweight)))
	g.cam.fov=lerpf(lens,61. if reduced else 65.,smoothstep(.093,.467,t)*(1.-smoothstep(.871,1.503,t)))
	if pose=="paper":_flatten(t)
	for j in 2:_arm(j,t)
	_gust(t)
	if _once("sleeve",.102):_sound("cloth",1.,.893)
	if _once("lead",DOWN):_sound("drop",6.,.726)
	if _once("catch",DOWN+.056):_sound("knock",-4.,.681)
	if _once("weight",LOAD):_sound("cloth",.0,.677)
	if _once("scrape",.919):_sound("rub",-6.,1.18)
	if _once("knee",1.184):_sound("step",2.,.784)
	if _once("brush",1.352):_sound("cloth",2.,1.156)
	if _once("shoe",1.544):_sound("step",3.,.913)

func _finish():
	if pose=="paper":_flatten(UP)
	hide()
	g.cam.transform=rest
	g.cam.fov=lens
	g.prop.visible=hide_prop
	g.school_lights.hand.hands.visible=hide_phone
	g.set_process_input(visible_input)
	g.set_physics_process(had_physics)
	observed=s.strike
	pose=""

func _physics_process(dt:float):
	if not is_instance_valid(g) or g.paused or g.ended or g.recalling or not is_instance_valid(g.school_lights):return
	if pose.is_empty():
		# Only a narrow escape can trigger a sidestep. A hidden player
		# and a clean escape keep control of the camera throughout.
		if s.strike>.96 and observed<.96 and _near_miss():
			var sway:float=g.player.to_local(s.shadow.global_position).x
			start("dodge",-sway)
		observed=s.strike
		return
	if g.rewinding:
		_finish()
		return
	age+=dt*(1.207 if reduced else 1.)
	_perform(age)
	if age>=UP:_finish()

func _near_miss()->bool:
	if g.rewinding or s.trapped or s.on_dais or not g.school_lights.blackout:return false
	if not s.pursuit or not s.pursuit.visible_target or not g.player.is_on_floor():return false
	# A ruler passing a stationary locker, or clearing the player by a full
	# stride, must not take their view away during a stealth section.
	return s.pursuit.distance<2.51 and s.pursuit.distance>=1.71

