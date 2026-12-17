extends RefCounted
# Stage-specific body skins retain the original joint table. The three
# positions are formed on the supplied fifteen-joint fingers per hand in
# Blender. The sleeves and the face remain attached to the live performer.
static var _cut={}
const ANON_R=Basis(Vector3(.450566218,.888624237,-.085656577),Vector3(-.042579411,-.074447811,-.996315471),Vector3(-.891727019,.452553300,.004293428))
const SOYO_L=Basis(Vector3(.426964172,-.900386047,.083705213),Vector3(.035864935,-.075632461,-.996490561),Vector3(.903557028,.428467849,.0))

static func dress(person,id:String):
	if not person or not person.sk:return
	var body=person.figure.find_child("Body",true,false) as MeshInstance3D
	if not body:return
	if not _cut.has(id):
		var path="res://episodes/gala/palace/"+id+"Gestures.case"
		var suit:=preload("res://set/reel_stock.gd").model(path)
		if not suit:return
		var match_body=suit.find_child("Body",true,false) as MeshInstance3D
		if match_body and body.skin and match_body.skin and body.skin.get_bind_count()==match_body.skin.get_bind_count():
			_cut[id]=match_body.mesh
		suit.free()
	if not _cut.has(id):return
	person.set_meta("custom_fingers",true)
	person.set_meta("contact_wrists",true)
	var material=body.get_active_material(0)
	body.mesh=_cut[id]
	body.set_surface_override_material(0,material)
	if material is ShaderMaterial:material.set_shader_parameter("fitted_palm",true)
	person.set_meta("stage_hands",body)

static func fingers(person,shape:float):
	if not person.has_meta("stage_hands"):return
	var body=person.get_meta("stage_hands")
	var t=clampf(shape,.0,1.)*2.
	body.set_blend_shape_value(0,1.-absf(t-1.))
	body.set_blend_shape_value(1,maxf(.0,t-1.))

static func hold(person,tag:String,center:Vector3,grip:Basis,t:float):
	if t<.0001:return
	var sk:Skeleton3D=person.sk
	var rope=tag=="L"
	var sign0=1. if rope else -1.
	var arm:int=person.ids["Arm."+tag]
	var forearm:int=person.ids["Forearm."+tag]
	var hand:int=person.ids["Hand."+tag]
	var a=sk.get_bone_global_pose(arm)
	var b=sk.get_bone_global_pose(forearm)
	var c=sk.get_bone_global_pose(hand)
	var rest=SOYO_L if rope else ANON_R
	var seat=rest*(Vector3(0.053177259,.0,-0.011880000) if rope else Vector3(-0.057050616,.0,-0.015840000))
	var alignment=(sk.global_basis.inverse()*grip*rest.transposed()).orthonormalized()
	var wrist=c.origin.lerp(sk.to_local(center)-alignment*seat,t)
	var aim=c.basis.orthonormalized().slerp(alignment,t)
	var u=a.origin.distance_to(b.origin)
	var v=b.origin.distance_to(c.origin)
	var reach=clampf(a.origin.distance_to(wrist),absf(u-v)+.001,u+v-.002)
	var axis=a.origin.direction_to(wrist)
	var x=(reach*reach+u*u-v*v)/(2.*reach)
	var motion=(sk.global_basis.inverse()*grip.x*sign0).normalized()
	var natural=Vector3(.525*sign0,-.82,-.18)
	var pole=-motion+natural*(.163 if rope else .319)
	var start=(b.origin-a.origin).slide(axis)
	var approach=pole.slide(axis).normalized()
	if start.length_squared()>.000001:approach=start.normalized().slerp(approach,t).normalized()
	var middle=x*axis+approach*sqrt(maxf(.0,u*u-x*x))
	var ra=Basis(Quaternion(a.origin.direction_to(b.origin),middle.normalized()))*a.basis
	var rb=Basis(Quaternion(b.origin.direction_to(c.origin),(axis*reach-middle).normalized()))*b.basis
	a.basis=ra.orthonormalized()
	sk.set_bone_global_pose(arm,a)
	b=sk.get_bone_global_pose(forearm)
	b.basis=rb.orthonormalized()
	sk.set_bone_global_pose(forearm,b)
	c=sk.get_bone_global_pose(hand)
	c.basis=aim
	sk.set_bone_global_pose(hand,c)
	person.set_meta("contact_error",sk.to_global(c*seat).distance_to(center))
	var dirs=(c.basis*rest.x*sign0).normalized()
	person.set_meta("wrist_bend",rad_to_deg(b.origin.direction_to(c.origin).angle_to(dirs)))
	person.set_meta("elbow_bend",rad_to_deg(a.origin.direction_to(b.origin).angle_to(b.origin.direction_to(c.origin))))
	person.set_meta("contact_arm",sk.to_global(a.origin))
	person.set_meta("contact_mid",sk.to_global(b.origin))
	person.set_meta("contact_wrist",sk.to_global(c.origin))

static func flourish(person,elapsed:float,pose:float):
	var arm=sin(1.94*elapsed)*.38
	var attitude=sin(3.21*elapsed+.374)
	person.joint("Chest",Vector3(-.073,.197*arm,.042*attitude)*pose)
	person.joint("Head",Vector3(-.043,.097*arm,-.091*attitude)*pose)
	person.joint("Arm.L",Vector3(.0,.13,-.257+.096*arm)*pose)
	person.joint("Arm.R",Vector3(.0,-.103,.191+.103*arm)*pose)
	person.joint("Hand.L",Vector3(-.032,.146+.097*arm,-.132-.096*arm)*pose)
	person.joint("Hand.R",Vector3(-.092,-.122-.084*attitude,.202+.053*attitude)*pose)
	fingers(person,.704+.273*attitude)

