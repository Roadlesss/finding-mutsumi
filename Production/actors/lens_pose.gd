extends RefCounted
# One volunteer at a time. Authored gestures, locomotion, a seated performance
# and hand props retain ownership of their rigs. All distances are in metres.
const Elbows=preload("res://prologue/reach_arc.gd")
const BEATS={
	"anon":["wink",.104,.514,1.486],"taki":["angry",.114,.445,1.251],
	"soyo":["smile",.061,.24,1.716],"raana_bay":["walk",.464,.742,1.973],
	"nyamu":["wink",.114,.415,1.36],"mutsumi":["idle",.181,.599,1.829],
	"tomori":["worried",.196,.627,1.588],"umiri":["focus",.092,.304,1.39],
	"sakiko":["angry",.092,.336,1.988],"uika":["smile",.126,.585,1.53]}
var a
var role:String
var eye:Camera3D
var t:=.0
var strength:=.0
var off:=0.
var fired:=false
var watching:=true
var recorded:=false
var saved_look:=Vector3.INF
var home:Transform3D
var spot:=Vector3.ZERO
var dur:=.0
var mood:=""
var stride:=.0
var changed:=false

static func center(person)->Vector3:
	var k:Skeleton3D=person.sk
	return k.global_transform*k.get_bone_global_pose(person.ids.Head)*person.head_local

# Reserve a short stride only if the foot finishes on the same walkable deck
# and there is clearance at both knee and shoulder height. Never pass a solid.
static func step_end(person:Node3D,offset:Vector3,cam:Camera3D)->Vector3:
	var from:=person.global_position
	var end:=from+offset
	var viewer:=Vector2(cam.global_position.x,cam.global_position.z)
	if viewer.distance_to(Vector2(end.x,end.z))<.485:return from
	var space:=person.get_world_3d().direct_space_state
	var ray:=PhysicsRayQueryParameters3D.create(from+Vector3.UP*.14,end+Vector3.UP*.14,1)
	for d in [0.,.5,1.]:
		var trial:=from.lerp(end,d)
		ray.from=trial+Vector3.UP*.21
		ray.to=trial-Vector3.UP*.28
		var ground:=space.intersect_ray(ray)
		if not ground or absf(ground.position.y-from.y)>.102:return from
	for y in [.44,1.21]:
		ray.from=from+Vector3.UP*y
		ray.to=end+Vector3.UP*y+offset.normalized()*.202
		if not space.intersect_ray(ray).is_empty():return from
	return end

func start(person,cam:Camera3D):
	a=person
	eye=cam
	role=a.role
	home=a.global_transform
	saved_look=a.gaze
	spot=home.origin
	dur=BEATS[role][3]
	if role in ["anon","taki","raana_bay"]:
		var to_eye:Vector3=eye.global_position-spot
		to_eye.y=.0
		var forward:=to_eye.normalized()
		var lateral:=eye.global_basis.x
		lateral.y=.0
		lateral=lateral.normalized()
		var travel:=Vector3.ZERO
		if role=="anon":
			travel=forward*clampf(to_eye.length()-.727,.0,.182)+lateral*clampf(-eye.to_local(spot).x*.69,-.191,.191)
		elif role=="taki":travel=forward*clampf(to_eye.length()-.615,.0,.145)
		else:
			travel=person.get_meta("lens_exit",lateral*1.062-forward*.465)
			travel.y=.0
		if travel.length()>.043:spot=step_end(a,travel,eye)
		stride=spot.distance_to(home.origin)
	a.gaze=eye.global_position
	a.posture="rest_day"
	a.portrait_pose=dress
	apply_mood("walk" if stride>.065 and role!="raana_bay" else "idle",.61)

func apply_mood(state:String,span:float):
	mood=state
	if mood=="idle":
		a.mode="idle"
		a.since=.0
		a.life=span
	else:a.play(state,span)
	a.posture="rest_day"

func valid()->bool:
	return is_instance_valid(a) and a.is_inside_tree() and not a.is_queued_for_deletion() and a.portrait_pose==dress and a.posture=="rest_day" and not a.holding and a.velocity<.16

func close():
	if not is_instance_valid(a) or a.portrait_pose!=dress:return
	a.portrait_pose=Callable()
	if a.posture!="rest_day":return
	a.posture=""
	if a.mode==mood:a.play("idle",1.)
	a.gaze=saved_look
	if role!="raana_bay" and stride>.02:a.global_position=home.origin

func tick(dt:float,face:bool)->bool:
	if not valid() or not is_instance_valid(eye) or not a.is_visible_in_tree():return false
	t+=dt
	if not face:watching=false
	else:
		watching=true
		off=.0
	if not watching:off+=dt
	var keys:Array=BEATS[role]
	var age:=t
	if not fired and age>=float(keys[1]):
		fired=true
		apply_mood(keys[0],maxf(dur+.41,12.))
	if fired and watching and role!="raana_bay":
		a.life=maxf(a.life,2.4)
	if role=="raana_bay":
		# First look into the glass. A half-beat later, she loses interest.
		var drift:=smoothstep(.486,.859,age)
		if age>.482:a.gaze=home.origin+(spot-home.origin).normalized()*2.1+Vector3.UP*1.36
		var dest:=spot-home.origin
		if dest.length_squared()<.01:dest=home.basis*Vector3(.94,.0,-.31)
		a.rotation.y=lerp_angle(home.basis.get_euler().y,atan2(dest.x,dest.z),drift)
		var k:=smoothstep(.696,dur-.053,t)
		a.global_position=home.origin.lerp(spot,k)
		strength=smoothstep(.0,.34,t)*(1.-smoothstep(dur-.25,dur,t))
		return t<dur
	var up:=smoothstep(float(keys[1]),float(keys[2]),age)
	var down:float=1.-smoothstep(.0,.36,off)
	strength=up*down
	if stride>.02:
		var ahead:=smoothstep(.0,float(keys[2])*.94,t)*down
		a.global_position=home.origin.lerp(spot,ahead)
	a.gaze=eye.global_position
	return off<.36

func _hand(side:String,at:Vector3,along:Vector3,palm:Vector3,gesture:String,amount:float):
	if amount<.002:return
	var rig:Skeleton3D=a.sk
	var axes:Dictionary=a.motions.articulation.frame
	if not axes.has(side):return
	var d:=1. if side==".L" else -1.
	var x:=along.normalized()*d
	var z:Vector3=-palm.slide(x).normalized()
	var y:=z.cross(x).normalized()
	var hand:Basis=Basis(x,y,z)*axes[side].transposed()
	var upper:int=a.ids["Arm"+side]
	var lower:int=a.ids["Forearm"+side]
	var wrist:int=a.ids["Hand"+side]
	var initial:Array[Quaternion]=[]
	for index in [upper,lower,wrist]:initial.append(rig.get_bone_pose_rotation(index))
	Elbows.solve(a,side,at,hand,a.global_basis*Vector3(d*.537,-1.,-.245),.006)
	var k:=0
	for index in [upper,lower,wrist]:
		var q:=rig.get_bone_pose_rotation(index)
		rig.set_bone_pose_rotation(index,initial[k].slerp(q,amount).normalized())
		k+=1
	a.gesture(side,gesture,minf(1.,amount*1.41))

func _face_hand(face:Vector3,delta:Vector3,side:String,sign_word:String,amt:float):
	var b:Basis=a.global_basis.orthonormalized()
	var pt:=face+b*delta
	var f:=pt.direction_to(eye.global_position)
	_hand(side,pt,b*Vector3(.274 if side==".L" else -.274,1.,.219),f,sign_word,amt)

func _joint(key:String,v:Vector3):
	a.joint(key,v*strength)

func dress(person):
	if person!=a or strength<=.0 or not is_instance_valid(eye):return
	var f:=strength
	var bob:=sin(PI*smoothstep(.04,.657,t))+.08*sin(maxf(.0,t-.657)*2.35)
	var b:Basis=a.global_basis.orthonormalized()
	var face:=center(a)
	match role:
		"anon":
			_joint("Spine",Vector3(.126+.057*bob,-.114,-.077))
			_joint("Chest",Vector3(.081,-.055,-.057))
			_joint("Head",Vector3(-.144,.119,-.151-.051*bob))
			_face_hand(center(a),Vector3(.157,-.073+.022*bob,.114),".L","peace",f)
			_face_hand(center(a),Vector3(-.158,-.093+.031*bob,.128),".R","peace",f)
			_joint("Foot.R",Vector3(-.24,.0,.027))
		"taki":
			_joint("Chest",Vector3(.077,-.19,.014))
			_joint("Head",Vector3(.057,.191,.079))
			var c:=eye.global_basis
			var toward:=eye.global_position-face
			var reach_d:=minf(.38,maxf(.12,toward.length()-.16))
			var block:=face+toward.normalized()*reach_d-c.y*.05+c.x*.02
			_hand(".R",block,c.y+c.x*.151-c.z*.171,c.z,"wave_cheer",f)
		"soyo":
			_joint("Spine",Vector3(-.042,.123,.046))
			_joint("Chest",Vector3(.037,.103,.068))
			_joint("Head",Vector3(.073,-.12,-.193))
			var knot:=face+b*Vector3(-.042,-.266,.128)
			_hand(".R",knot,b*Vector3(.771,.661,.236),-b.z,"clasp_shy",f)
			_hand(".L",knot+b*Vector3(.127,.047,.037),b*Vector3(-.953,.138,.198),-b.z,"clasp_shy",f)
			for blend in a.shapes:
				if blend[2] in ["笑い","blink_smile","eye_blink_smile"]:
					blend[0].set_blend_shape_value(blend[1],f*.814)
		"raana_bay":
			_joint("Head",Vector3(.026,-.17,.03))
		"nyamu":
			_joint("Head",Vector3(.014,-.083,.118))
			_face_hand(face,Vector3(-.168,-.064,.131),".R","peace",f)
		"uika":
			_joint("Head",Vector3(.031,.08,.12))
			for side in [".R",".L"]:
				var sign0:=1. if side==".L" else -1.
				var cup:=face+b*Vector3(sign0*.054,-.258,.164-sign0*.017)
				_hand(side,cup,b*Vector3(-sign0*.488,.82,.156),-b.z,"clasp_shy",f)
		"tomori":
			_joint("Chest",Vector3(.065,.202,.128))
			_joint("Head",Vector3(.137,-.087,-.059))
			_hand(".L",face+b*Vector3(.071,-.208,.121),b*Vector3(-.304,.817,.128),-b.z,"clasp_shy",f)
		"sakiko":
			var facing:=smoothstep(1.17,1.52,t)
			_joint("Chest",Vector3(-.037+.074*sin(PI*facing),.223*(1.-facing),-.013))
			_joint("Head",Vector3(-.051+.156*sin(PI*facing),.366*(1.-facing),.091*(1.-facing)))
			if fired and not changed and t>1.223:
				changed=true
				if a.mode==mood:a.play("relief",.774)
		"umiri":
			_joint("Head",Vector3(.098*bob,.0,.047))
			_hand(".R",face+b*Vector3(-.221,.014,.113),b*Vector3(.866,.424,.111),b.z,"peace",f)
		"mutsumi":
			_joint("Head",Vector3(.042,-.055,.234))
			_joint("Chest",Vector3(.071,.016,.072))
			for blend in a.shapes:
				if blend[2] in ["にこり","Smile"]:blend[0].set_blend_shape_value(blend[1],f*.324)
