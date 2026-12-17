extends RefCounted
# A sewn toy may lean over a player's hand only if the chapter explicitly
# offers it. Each arm is a two-link chain ending at a padded mitten.
const SCALE:=.398
const TOP:=Vector3(.0,.056,.052)
const SIDES:=["_L","_R"]
var a
var gear
var eye:Camera3D
var source:Transform3D
var clock:=.0
var away:=.0
var strength:=.0
var t:=.0
var recorded:=false
var role:="plush"
var contact:=Vector2.INF
var lift:Node3D
var held:=false
var standalone:=false
var saved_gaze:=Vector3.INF

func start(person,cam:Camera3D,holder):
	a=person
	gear=holder
	eye=cam
	standalone=false
	held=false
	t=.0
	away=.0
	strength=.0
	saved_gaze=a.gaze
	source=a.global_transform
	a.play("grab",99.,cam.global_position)
	lift=gear.get_node_or_null("PocketPalm")
	if not is_instance_valid(lift):
		lift=Node3D.new()
		lift.name="PocketPalm"
		gear.add_child(lift)
		lift.top_level=true
		var hand=preload("res://actors/hands.gd").install(lift,"support")
		if hand:
			hand.layers=gear.PHONE_LAYER
			hand.set_blend_shape_value(0,.716)
	lift.show()

func start_free(person,cam:Camera3D):
	a=person
	gear=null
	eye=cam
	standalone=true
	held=false
	t=.0
	away=.0
	strength=.0
	saved_gaze=a.gaze
	a.gaze=cam.global_position
	a.play("wave",99.,cam.global_position)

func tick(dt:float,face:bool)->bool:
	if not is_instance_valid(a) or not a.is_visible_in_tree() or not is_instance_valid(eye):return false
	t+=dt
	if not face:away+=dt
	else:away=.0
	if standalone:
		if away>.36:return false
		var k0:=smoothstep(.04,.36,t)*(1.-smoothstep(.0,.34,away))
		strength=k0
		a.gaze=eye.global_position
		if a.mode in ["idle","wave","nod","relief","smile","focus","chin","watch","dance","sway","clap"]:
			if a.mode!="wave" or a.life<1.5:a.play("wave",99.,eye.global_position)
		if a.joints!=null:
			a._turn("Head",.05+.07*sin(t*2.5),-.11*sin(t*1.8),.14*k0+.06*sin(t*2.3),k0*.52)
			a._turn("Cotton",.08*k0,.0,.04*sin(t*2.0)*k0,k0*.42)
		return true
	if away>.428:return false
	if a.life<1.5:a.life=2.5
	var k:=smoothstep(.056,.647,t)*(1.-smoothstep(.008,.413,away))
	strength=k
	var carry:=smoothstep(.0,.341,t)*(1.-smoothstep(.23,.42,away))
	var middle:=Vector3(.006,-.117+.012*sin(t*3.65),-.355)
	var pivot:=eye.global_transform*Transform3D(Basis.IDENTITY*SCALE,middle*SCALE)
	var body:=source.interpolate_with(pivot,k)
	# Transform interpolation is in metre space. The short arch lifts the
	# toy clear of the table before bringing it to the height of the lens.
	body.origin+=eye.global_basis.y*.091*sin(PI*k)
	a.global_transform=body
	a.gaze=eye.global_position
	var up:=body.basis.get_scale().x
	var origin:Vector3=body*Vector3(.0,.0,.028)-eye.global_basis.y*(1.-carry)*.27
	lift.global_transform=Transform3D(eye.global_basis.scaled(Vector3(-up,up,up)),origin)
	if k<.083:return true
	var phone:Node3D=gear.phone
	var roll:=Basis(Vector3.RIGHT,-.253)
	var centre:=TOP-roll*Vector3(.0,.083,.0)
	var handset:=pivot*Transform3D(roll,centre)
	var ease:=smoothstep(.083,.622,k)
	handset.origin-=eye.global_basis.y*(1.-ease)*.086
	phone.global_transform=handset
	eye.cull_mask|=gear.PHONE_LAYER
	eye.set_meta("cotton_frame",true)
	held=true
	var rig:Skeleton3D=a.joints
	var reach:=smoothstep(.403,.941,k)
	var blink:=sin(PI*smoothstep(.66,.99,t))
	a._turn("Head",.067+.162*blink,-.097*sin(2.98*t),.096*sin(3.45*t),reach)
	for side in SIDES:
		a._turn("Leg"+side,.726,.0,.0,reach)
		a._turn("Shoe"+side,.3,.0,.0,reach)
		var d:=1. if side=="_L" else -1.
		# The actual top edge of the handset is the sole contact reference.
		var goal:=handset*Vector3(d*.030,.093,-.002)
		contact[0 if d>0. else 1]=_grip(rig,side,d,goal,reach)
	return true

func _grip(rig:Skeleton3D,side:String,d:float,target:Vector3,w:float)->float:
	var u:=rig.find_bone("Sleeve"+side)
	var f:=rig.find_bone("Cuff"+side)
	var h:=rig.find_bone("Mitten"+side)
	if u<0 or f<0 or h<0:return INF
	var start0:=rig.get_bone_global_pose(u)
	var a0:=start0.origin
	var first:=rig.get_bone_rest(f).origin
	var pad:=Vector3(.0067*d,-.006,.001)
	var second:=rig.get_bone_rest(h).origin+pad
	var dir:=a0.direction_to(rig.to_local(target))
	var span:=clampf(a0.distance_to(rig.to_local(target)),.008,first.length()+second.length()-.00017)
	var along:=(span*span+first.length_squared()-second.length_squared())/(2.*span)
	var sideward:=Vector3(d,.13,-.168).slide(dir).normalized()
	var elbow:=dir*along+sideward*sqrt(maxf(.0,first.length_squared()-along*along))
	var upper:=Basis(Quaternion(first.normalized(),elbow.normalized()))
	var lower:=Basis(Quaternion(second.normalized(),(dir*span-elbow).normalized()))
	var parent:=rig.get_bone_global_pose(rig.get_bone_parent(u)).basis
	var q:Quaternion=(parent.inverse()*upper).orthonormalized().get_rotation_quaternion()
	a._rotate("Sleeve"+side,q,w)
	a._rotate("Cuff"+side,(upper.inverse()*lower).get_rotation_quaternion(),w)
	a._rotate("Mitten"+side,Quaternion.IDENTITY,w)
	return target.distance_to(rig.to_global(rig.get_bone_global_pose(h)*pad))/maxf(.01,rig.global_basis.get_scale().x)

func close():
	if standalone:
		if is_instance_valid(a):
			a.gaze=saved_gaze
			if a.mode=="wave":a.play("idle",.65)
		standalone=false
		return
	if is_instance_valid(lift):lift.hide()
	if is_instance_valid(eye) and held:
		eye.remove_meta("cotton_frame")
		if gear!=null and is_instance_valid(gear.g) and gear.g.lens:eye.cull_mask&=~gear.PHONE_LAYER
	if is_instance_valid(a):
		a.global_transform=source
		a.gaze=saved_gaze
		a.play("idle",.85)
