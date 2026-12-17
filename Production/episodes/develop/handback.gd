extends RefCounted
# Riva 40. The mounting lugs are part of the Blender model. A continuous
# flat leather strap uncoils during the return and rides the neck joint.
const Palms=preload("res://episodes/develop/argent/measure.gd")
const RANGEFINDER=preload("res://camera_prop.gd")
const CLASSIC="522638"
const EDGE="d88963"
var rig:Node3D
var ribbon=ImmediateMesh.new()
var leather=StandardMaterial3D.new()
var stitched=StandardMaterial3D.new()
var hooks:=[]
var neck:Node3D
var wrist:Node3D

func build(g)->Node3D:
	rig=g.group(g.root)
	var unit:=RANGEFINDER.new()
	rig.add_child(unit)
	unit.setup_static()
	unit.body.position=Vector3.ZERO
	unit.rotation.y=PI
	unit.scale=Vector3.ONE*1.09
	for s in [-1.,1.]:
		var p:=Vector3(.086*s,.015,.0)
		hooks.append(g._metal(rig,"Tag",p))
	var belt=MeshInstance3D.new()
	belt.mesh=ribbon
	rig.add_child(belt)
	leather.albedo_color=Color(CLASSIC)
	leather.roughness=.534
	leather.cull_mode=BaseMaterial3D.CULL_DISABLED
	stitched.albedo_color=Color(EDGE)
	stitched.roughness=.348
	stitched.cull_mode=BaseMaterial3D.CULL_DISABLED
	rig.visible=false
	return rig

func bind(n:Node3D):
	Palms.dress(n,"Camera")
	n.set_meta("contact_wrists",true)
	if n.has_method("socket"):
		neck=n.socket("Neck")
		wrist=n.socket("Hand.L")
func _bone(anchor:Node3D)->Vector3:
	if anchor is BoneAttachment3D and anchor.get_parent() is Skeleton3D and anchor.bone_idx>=0:
		var sk:=anchor.get_parent() as Skeleton3D
		return sk.global_transform*sk.get_bone_global_pose(anchor.bone_idx).origin
	return anchor.global_position
func _neck(n:Node3D)->Vector3:
	var q:=Vector3(.0,1.221,-.012)
	if is_instance_valid(neck) and neck!=n:
		var o:=n.to_local(_bone(neck))
		if o.y>1.02 and o.y<1.473:q=o
	return q

func _sew(points:Array,edges:Array):
	ribbon.clear_surfaces()
	var cross_sections:=[]
	for i in points.size():
		var a:Vector3=points[maxi(0,i-1)]
		var b:Vector3=points[mini(points.size()-1,i+1)]
		var d=a.direction_to(b)
		if d.length_squared()<.39:d=Vector3.UP
		var x:Vector3=edges[i].slide(d)
		if x.length_squared()<=.00001:x=Vector3.FORWARD.slide(d)
		x=x.normalized()
		var z=x.cross(d).normalized()
		cross_sections.append(Basis(x,d,z))
		if i==0 or i==points.size()-1:
			var s=int(i!=0)
			var fix=d if i==0 else -d
			hooks[s].transform=Transform3D(Basis(x,fix,x.cross(fix)),points[i]+fix*.012)
	for j in 4:
		ribbon.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP,leather if j<2 else stitched)
		for i in points.size():
			var m:Basis=cross_sections[i]
			for sign_x in [-1.,1.]:
				var side=1. if j%2==0 else -1.
				var w=sign_x*.0069 if j<2 else .00487+sign_x*.00038
				var u=side*(.00126 if j<2 else .00142)
				var pt:Vector3=points[i]+m.x*w+m.z*u
				ribbon.surface_set_normal(m.z*side)
				ribbon.surface_add_vertex(pt)
		ribbon.surface_end()

func _ribbon(n:Node3D,target:Vector3,f:float):
	var points:=[]
	var edges:=[]
	for s in [-1.,1.]:
		var lug:=Vector3(.086*s,.017,.0)
		var down:=lug+Vector3(.006*s,-.131,.061)
		var cheek:=rig.to_local(n.to_global(target+Vector3(.064*s,.018,.033)))
		var a:=lug+Vector3(-.007*s,.074,.019)
		var b:=cheek+Vector3(-.006*s,-.034,.111)
		var p:=rig.to_local(n.to_global(target+Vector3(.068*s,.019,-.033)))
		for i in 16:
			var t:=float(i)/15.
			var folded:=lug.bezier_interpolate(down+Vector3(.058*s,.0,.0),down+Vector3(.0,-.128,.0),Vector3(.0,-.215,.043),t)
			var drape:=lug.bezier_interpolate(a,b,cheek,clampf(t*1.25,.0,1.))
			if i>12:
				var back:=rig.to_local(n.to_global(target+Vector3(.0,.004,-.058)))
				drape=cheek.bezier_interpolate(p,back+Vector3(.039*s,.021,.0),back,(t-.8)*5.)
			var q:=folded.lerp(drape,f)
			var edge:=Vector3.RIGHT.lerp(Vector3.BACK*s,smoothstep(.702,.959,t)*f).normalized()
			if s<0.:
				points.append(q)
				edges.append(edge)
			elif i<15:
				points.insert(16,q)
				edges.insert(16,edge)
	_sew(points,edges)

func update(g,handoff:=false):
	var n:Node3D=g.mutsumi
	var anchor:=_neck(n)
	var sway:=sin(g.clock*2.116)*.012
	var target:=n.global_transform*Transform3D(Basis.from_euler(Vector3(.089,-.03,sway)),anchor+Vector3(.003+sway,-.167,.147))
	var ease:=1.
	if handoff:
		var giver:Transform3D=g.cam.global_transform*Transform3D(Basis.from_euler(Vector3(-.149,.193,-.047)),Vector3(.037,-.167,-.327))
		var start=giver.origin
		var receive=n.to_global(Vector3(.0,1.091,.346))
		var toward=smoothstep(.019,.743,g.timer)
		var goal=start.bezier_interpolate(start+g.cam.global_basis*Vector3(.012,.043,-.06),receive+Vector3.UP*.014,receive,toward)
		var slide=smoothstep(.849,1.342,g.timer)
		target=Transform3D(giver.basis.slerp(target.basis,toward),goal.lerp(target.origin,slide))
		target.origin.y+=sin(slide*PI)*.031
		ease=smoothstep(.239,.774,g.timer)
	rig.global_transform=target
	_ribbon(n,anchor,ease)


# The fitted actor has one Hand bone per side. The axes are fitted from the
# weighted vertices, with the thumb pointing along the wide edge of the palm.
# Match the side plate first, then solve elbow, shoulder and wrist in that order.
func _receive(n,sign_x:float,weight:float,grasp:=Transform3D.IDENTITY,sharing:=false):
	var side=".L" if sign_x>0. else ".R"
	var sk:Skeleton3D=n.sk
	if not sk:return
	var shoulder:int=n.ids["Arm"+side]
	var elbow:int=n.ids["Forearm"+side]
	var hand:int=n.ids["Hand"+side]
	var a=sk.get_bone_global_pose(shoulder)
	var b=sk.get_bone_global_pose(elbow)
	var c=sk.get_bone_global_pose(hand)
	var source=Palms.rest(sign_x)
	var fingers=Vector3(-.061,.018*sign_x,sign_x).normalized()
	var down=Vector3.DOWN.slide(fingers).normalized()
	var orient=Basis(fingers,down,fingers.cross(down))
	var align=(sk.global_basis.inverse()*rig.global_basis*orient*source.transposed()).orthonormalized()
	var clearance=.0 if sharing else .036*clampf((1.-weight)/.041,.0,1.)
	var contact=rig.to_global(Vector3((.09482+clearance)*sign_x,-.021,-.059))
	if sharing:
		orient=Basis(Vector3.FORWARD,Vector3.LEFT,Vector3.UP)
		align=(sk.global_basis.inverse()*grasp.basis*orient*source.transposed()).orthonormalized()
		contact=grasp*Vector3(.001,.01948,-.0522)
	var wrist_point=sk.to_local(contact)
	var seat=Vector3.ZERO
	var axis=a.origin.direction_to(wrist_point)
	var u=a.origin.distance_to(b.origin)
	var v=b.origin.distance_to(c.origin)
	var reach=clampf(a.origin.distance_to(wrist_point),absf(u-v)+.002,u+v-.002)
	var x=(reach*reach+u*u-v*v)/(2.*reach)
	var fold=Vector3(.647*sign_x,-.961,-.174)
	var pole=-(align*source.x*sign_x).normalized()+fold*.41
	var mid=axis*x+pole.slide(axis).normalized()*sqrt(maxf(.0,u*u-x*x))
	var ra=Basis(Quaternion(a.origin.direction_to(b.origin),mid.normalized()))*a.basis
	var rb=Basis(Quaternion(b.origin.direction_to(c.origin),(axis*reach-mid).normalized()))*b.basis
	a.basis=a.basis.slerp(ra,weight)
	sk.set_bone_global_pose(shoulder,a)
	b=sk.get_bone_global_pose(elbow)
	b.basis=b.basis.slerp(rb,weight)
	sk.set_bone_global_pose(elbow,b)
	c=sk.get_bone_global_pose(hand)
	c.basis=c.basis.slerp(align,weight)
	sk.set_bone_global_pose(hand,c)
	n.set_meta("receive_left" if sign_x>0. else "receive_right",sk.to_global(c*seat).distance_to(contact))
	n.set_meta("angle_left" if sign_x>0. else "angle_right",rad_to_deg(b.origin.direction_to(c.origin).angle_to(c.basis*source.x*sign_x)))
	n.set_meta("elbow_left" if sign_x>0. else "elbow_right",rad_to_deg(a.origin.direction_to(b.origin).angle_to(b.origin.direction_to(c.origin))))

func accept(g):
	if g.phase!="return" or not is_instance_valid(g.mutsumi):return
	var f=smoothstep(.143,.681,g.timer)*(1.-smoothstep(1.109,1.527,g.timer))
	Palms.fingers(g.mutsumi,smoothstep(.423,.691,g.timer)*(1.-smoothstep(1.11,1.442,g.timer)))
	if f>.001:
		for s in [-1.,1.]:_receive(g.mutsumi,s,f)
	var withdraw=smoothstep(.763,1.121,g.timer)
	g.gesture.visible=withdraw<.986
	if g.gesture.visible:
		var at=rig.to_global(Vector3(.002,-.054,.024))
		var end=g.cam.to_global(Vector3(.14,-.337,-.194))
		var where=at.lerp(end,withdraw)
		var grip=g.cam.global_basis*Basis.from_euler(Vector3(.31,-.103,-.091))
		g.gesture.global_transform=Transform3D(grip.scaled(Vector3.ONE*.967),where)
		if g.palm and g.palm.get_blend_shape_count()>0:g.palm.set_blend_shape_value(0,.713-.562*withdraw)

func together(g):
	if g.phase!="leave":return
	var t=g.timer
	var offer=smoothstep(.214,.786,t)
	var take=smoothstep(.157,.672,t)
	var move=smoothstep(1.215,2.085,t)
	var base=Vector3(.043,1.111,-90.558)+Vector3(-.021,.063,-.331)*move
	var frame=Transform3D(Basis.from_euler(Vector3(.086,-.158,-.044)),base)
	var first=g.cam.global_transform*Transform3D(Basis.from_euler(Vector3(.126,-.398,.019)),Vector3(.201,-.301,-.253))
	g.gesture.visible=t>.199
	g.gesture.global_transform=first.interpolate_with(frame,offer)
	if g.palm and g.palm.get_blend_shape_count()>0:g.palm.set_blend_shape_value(0,.19+.23*offer)
	Palms.fingers(g.mutsumi,.5*take)
	if take>.0001:
		var above=frame.translated_local(Vector3.UP*(.063*(1.-smoothstep(.663,.849,t))))
		_receive(g.mutsumi,-1.,take,above,true)
