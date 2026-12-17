extends "res://prologue/atelier.gd"
const PHONE_LAYER:=1<<19
const MIRROR:=1<<17
var subject:Node3D
var glass:Node3D
var phone:Node3D
var mobile:Node3D
var orbit:Node3D
var slate:MeshInstance3D
var retake:Node3D
var clap:Node3D
var hands:Node3D
var held:=1.
var exposure:=0.
var depth:=-1.
var gesture:=""
var aim:=Vector3.ZERO
var prop_t:=0.
var prop_sec:=1.
var effect:Node3D
var want:=true
var blink:=0.
var grain:=0.
var monitor:SubViewport
var face:Camera3D
var feed=preload("res://prologue/phone_feed.gd").new()
var inner=preload("res://actors/front_lens.gd").new()
var company=preload("res://actors/lens_cast.gd").new()
const FIT=preload("res://actors/hands.gd")
const MOBILE_WRIST:=Vector3(.057,-.062,.040)
const MOBILE_BIND:=Basis(Vector3(-.80265,-.24481,.54390),Vector3(.59542,-.38268,.70643),Vector3(.03520,.89086,.45292))
const ARC=preload("res://prologue/reach_arc.gd")
const GRASP_BIND:=Basis(Vector3(-.68274,-.41232,.60320),Vector3(.73066,-.38708,.56242),Vector3(.00159,.82472,.56554))
var poser:Callable
var press:=0.
var raised:=0.
var index:MeshInstance3D
var mirror_phone:Node3D
var finger:MeshInstance3D
var palm:MeshInstance3D
var point:Node3D
var pull_chain:Node3D
const CHAIN_KNOB:=Vector3(.104,-.201,-.006)
# Index pad on two states of the same continuous skin. The neighbouring
# middle pad travels parallel, then the ring and little fingers follow.
const PAD_CARRY:=Vector3(0.0079040251,-0.0604670814,-0.0023366308)
const PAD_SETTLE:=Vector3(0.0100434201,-0.0460373329,-0.0028366673)
var loose_key:=-1
var settle_key:=-1
var grasp:Node3D
var grip_pose:=Transform3D.IDENTITY
var contact:=0.
var touch_key:=""
var dark:=false
var shutter:Node3D
var fingertip_shade:ShaderMaterial

# The mirror sees the full actor. The eye sees a separate, sealed knitted
# sleeve / forearm in camera space. Only animation parameters are shared.
func begin(game):
	g=game
	hands=group(g.player,Vector3.ZERO,"mirror")
	hands.rotation.y=PI
	subject=body(hands,"nyamu",Vector3.ZERO)
	subject.name="Player_nyamu"
	subject.wearer=g
	subject.layers(MIRROR)
	subject.set_gel(Color("fff3f7"),.86,.28)
	subject.portrait_pose=wear
	# Keep the current dressed skin and its articulated fingers. The old
	# fitted full-body expression predates the new wrist and collar topology.
	phone=group(hands,Vector3.ZERO,"Phone")
	phone.top_level=true
	bezel(phone,Vector3.ZERO,Vector3(.084,.166,.011),.014,"452343")
	bezel(phone,Vector3(0,0,-.0068),Vector3(.081,.162,.0035),.013,"a870a9")
	bezel(phone,Vector3(-.018,.058,-.011),Vector3(.038,.037,.005),.009,"642d58")
	for x in [-.027,-.010]:
		rod(phone,Vector3(x,.061,-.015),.0065,.003,"171b33").rotation.x=PI*.5
		rod(phone,Vector3(x,.061,-.017),.0038,.001,"325069").rotation.x=PI*.5
	for j in [-1.,1.]:
		box(phone,Vector3(j*.042,.024,.001),Vector3(.002,.021,.004),"f6bd9c")
	bezel(phone,Vector3(0,.002,.006),Vector3(.079,.159,.002),.011,BLACK)
	glass=group(phone,Vector3(0,0,.0072))
	slate=bezel(glass,Vector3(0.,.008,.0003),Vector3(.075,.126,.0003),.004,"755582")
	var release=group(glass,Vector3(0,-.065,.001))
	ring(release,Vector3.ZERO,.0105,.0012,"fffaf2",.97).rotation.x=PI*.5
	rod(release,Vector3.ZERO,.0086,.00068,"f48b81",.66).rotation.x=PI*.5
	bezel(glass,Vector3(.0,-.076,.00071),Vector3(.021,.0012,.0007),.0004,"ebdfff",.71)
	bezel(glass,Vector3(-.024,-.065,.00071),Vector3(.011,.013,.0007),.002,"a07771",.46)
	bezel(glass,Vector3(-.024,-.0643,.00111),Vector3(.009,.0098,.0006),.001,"c5e4e8",.6)
	ring(glass,Vector3(.024,-.065,.00093),.0051,.00084,"ffeeed",.7).rotation.x=PI*.5
	bezel(glass,Vector3(0,.066,.0016),Vector3(.017,.0043,.0006),.0019,"14233a")
	rod(glass,Vector3(-.0044,.066,.0019),.00121,.0005,"46789d",.44).rotation.x=PI*.5
	fingertip_shade=ShaderMaterial.new()
	fingertip_shade.shader=preload("res://prologue/thumb_shadow.gdshader")
	var patch:=QuadMesh.new()
	patch.size=Vector2(.076,.126)
	patch.material=fingertip_shade
	var shade:=MeshInstance3D.new()
	shade.mesh=patch
	glass.add_child(shade)
	shade.position=Vector3(.0,.008,.00081)
	retake=group(glass,Vector3(-.025,.063,.0015))
	ball(retake,Vector3.ZERO,Vector3.ONE*.003,"ff5547",2.2)
	for j in 4:
		box(glass,Vector3(.016+j*.0038,.063,.001),Vector3(.0022,.002+j*.001,.0008),IVORY,false,.58)
	mirror_phone=phone.duplicate()
	hands.add_child(mirror_phone)
	mirror_phone.name="ReflectedMobile"
	for m in mirror_phone.find_children("*","MeshInstance3D",true,false):
		m.layers=MIRROR
		m.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for m in phone.find_children("*","MeshInstance3D",true,false):
		m.layers=PHONE_LAYER
		m.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# The glass camera can see the dressing mirror. Its reflected handset was
	# duplicated before assigning the live screen, avoiding texture feedback.
	if DisplayServer.get_name()!="headless":
		monitor=SubViewport.new()
		monitor.size=Vector2i(288,484)
		monitor.world_3d=get_viewport().world_3d
		monitor.render_target_update_mode=SubViewport.UPDATE_DISABLED
		add_child(monitor)
		face=Camera3D.new()
		monitor.add_child(face)
		face.cull_mask=1|(1<<18)
		face.fov=73
		face.far=190.
		face.current=true
		feed.attach(monitor,face)
		var m:=StandardMaterial3D.new()
		m.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
		m.albedo_texture=monitor.get_texture()
		m.albedo_color=Color(1.38,1.38,1.38)
		slate.material_override=m
	index=FIT.install(phone,"mobile")
	if index:
		for i in index.mesh.get_surface_count():
			var coat=index.get_surface_override_material(i)
			if coat is ShaderMaterial:coat.set_shader_parameter("portrait",true)
	point=group(hands,Vector3.ZERO,"Index")
	point.top_level=true
	finger=FIT.install(point,"reach")
	if finger:
		loose_key=finger.find_blend_shape_by_name("Gentle")
		settle_key=finger.find_blend_shape_by_name("Settle")
		if loose_key>=0:finger.set_blend_shape_value(loose_key,1.)
		for i in finger.mesh.get_surface_count():
			var mat=finger.get_surface_override_material(i)
			if mat is ShaderMaterial:mat.set_shader_parameter("portrait",true)
	point.hide()
	grasp=group(hands,Vector3.ZERO,"Hold")
	grasp.top_level=true
	palm=FIT.install(grasp,"grasp")
	# Same cuff, UVs and nail materials as the fitted grasp. This carved
	# profile follows the silhouette of the narrow wrist and ribbed sleeve.
	if palm:
		var document:=GLTFDocument.new()
		var state:=GLTFState.new()
		var pattern:=FileAccess.get_file_as_bytes("res://prologue/monitor_glove.cast")
		if document.append_from_buffer(pattern,"",state)==OK:
			var shape:=document.generate_scene(state)
			var fitting:=shape.find_child("Wrist",true,false) as MeshInstance3D
			if fitting and fitting.mesh and fitting.mesh.get_surface_count()==palm.mesh.get_surface_count():
				palm.mesh=fitting.mesh
			shape.free()
	grasp.hide()
	company.attach(self)
	inner.attach(self)
	set_process_priority(2)
	_process(0.)

func touch():
	press=1.
static func upturn(who,side):
	var sk:Skeleton3D=who.sk
	var joint:int=who.ids["Hand."+side]
	var pose:=sk.get_bone_global_pose(joint)
	# Rest pose fingertips point down, slightly toward the front. Supinate into the sun.
	var aim:=Vector3(.91,.12,.4).normalized()
	var src:=Vector3(.32,-.87,.38).normalized()
	pose.basis=Basis(Quaternion(src,aim))*Basis(src,1.69)
	sk.set_bone_global_pose(joint,pose)


# Solve the elbow in a local plane, clamping the reach to the actual length of each arm.
static func reach(who,side:String,target:Vector3,fold:Vector3,weight:=1.):
	if not who.sk or weight<=0.:return
	var sk:Skeleton3D=who.sk
	var shoulder:int=who.ids["Arm."+side]
	var elbow:int=who.ids["Forearm."+side]
	var wrist:int=who.ids["Hand."+side]
	var a:=sk.get_bone_global_pose(shoulder)
	var b:=sk.get_bone_global_pose(elbow)
	var c:=sk.get_bone_global_pose(wrist)
	var u:=a.origin.distance_to(b.origin)
	var v:=b.origin.distance_to(c.origin)
	var p:=c.origin.lerp(sk.to_local(target),clampf(weight,0.,1.))-a.origin
	var d:=clampf(p.length(),absf(u-v)+.001,u+v-.0003)
	var axis:=p.normalized()
	var pole:=sk.global_basis.inverse()*fold
	var y:=(pole-axis*pole.dot(axis)).normalized()
	var x:=(u*u-v*v+d*d)/(2.*d)
	var mid:=axis*x+y*sqrt(maxf(.0,u*u-x*x))
	a.basis=Basis(Quaternion((b.origin-a.origin).normalized(),mid.normalized()))*a.basis
	var origin=b.origin
	b.basis=Basis(Quaternion((c.origin-origin).normalized(),(axis*d-mid).normalized()))*b.basis
	b.origin=a.origin+mid
	sk.set_bone_global_pose(shoulder,a)
	sk.set_bone_global_pose(elbow,b)

func clasp(who,side:String,amount:float):
	who.gesture(side,"grip_bar",amount)

func wear(who):
	if not is_instance_valid(g) or not is_instance_valid(g.cam) or not is_instance_valid(mirror_phone):return
	var c:Camera3D=g.cam
	var sk:Skeleton3D=who.sk
	var m:=smoothstep(0.,1.,raised)
	var seize:=touch_key=="wrist"
	var lift:=contact
	var phase:=clampf(prop_t/prop_sec,.0,1.)
	var item:=not gesture.is_empty() and not seize
	# Lower the phone on a short arc. Do not damp the arm to idle between
	# putting it away and reaching for a prop, even on slow frames.
	var stow:=smoothstep(.01,.29,phase)*(1.-smoothstep(.693,.984,phase)) if item else 0.
	var head:Vector3=sk.to_global(sk.get_bone_global_pose(who.ids.Head).origin)
	var pace:float=sin(g.stride)*minf(.009,g.player.velocity.length()*.002)
	var pose:=Vector3(.196,-.121+pace,-.316).lerp(Vector3(.109,.057,-.332),m)
	if inner.live:pose=pose.lerp(Vector3(.112,.061,-.503),smoothstep(.0,.29,inner.age))
	var look:Basis=g.player.global_basis*Basis(Vector3.RIGHT,clampf(c.rotation.x,-.69,.52)*.63)
	var prop_basis:=look*Basis.from_euler(Vector3(-.047,-.245+.162*m,-.117+.079*m+sway()))
	var wrist:=head+look*pose+prop_basis*MOBILE_WRIST
	var palm_basis:=prop_basis*MOBILE_BIND
	var flex:=smoothstep(.04,.92,lift)
	var pole:=Vector3(-.587,-1.,-.106)
	var drop:=maxf(stow if not seize else .0,1.-held if not want and not seize else .0)*(1.-flex)
	if drop>0.:
		wrist+=sk.global_basis*Vector3(-.019,-.109,-.013)*drop
	if lift>0.:
		# Reach from the same shoulder as the active hand. A prop farther
		# than arm's length still receives a relaxed, open palm.
		who.joint("Spine",Vector3(.072,.034,-.012)*flex)
		who.joint("Chest",Vector3(.103,.097,-.02)*flex)
		who.joint("Clavicle.R",Vector3(.009,.058,-.012)*flex)
		who.joint("Neck",Vector3(-.09,-.074,.018)*flex)
		var a:=sk.get_bone_global_pose(who.ids["Arm.R"]).origin
		var local_aim:=sk.to_local(aim)
		var to:=local_aim-a
		var dest:=local_aim-to.normalized()*.116+Vector3(-.016,.026,.0)
		dest.x=clampf(dest.x,-.417,-.068)
		dest.z=maxf(dest.z,.177)
		dest.y=clampf(dest.y,a.y-.369,a.y+.202)
		var rail:=(dest-a).limit_length(.419)
		var reach_to:=a+rail
		var arc:=ARC.elbow(a,reach_to,pole,sk.get_bone_rest(who.ids["Forearm.R"]).origin.length(),sk.get_bone_rest(who.ids["Hand.R"]).origin.length())
		var direct:=arc.direction_to(reach_to).lerp(reach_to.direction_to(local_aim),.44).normalized()
		var x:=-direct
		var z:=Vector3(-.389,.893,.127).slide(x).normalized()
		var base:Basis=who.motions.articulation.frame.get(".R",Basis.IDENTITY)
		var digit:=sk.global_basis*Basis(x,z.cross(x),z)*base.transposed()
		if seize:digit=c.global_basis*GRASP_BIND
		wrist=wrist.lerp(sk.to_global(reach_to),lift)+sk.global_basis*Vector3(-.047,.022,.0)*sin(PI*lift)
		palm_basis=palm_basis.orthonormalized().slerp(digit.orthonormalized(),lift)
	ARC.solve(who,".R",wrist,palm_basis,sk.global_basis*pole,.009)
	if seize and lift>.06:who.gesture(".R","grip_bar",.879*smoothstep(.57,1.,lift))
	elif lift>.548:who.gesture(".R","flat_support",.83*smoothstep(.548,1.,lift))
	else:who.gesture(".R","hold_prop",(.793+.081*sin(press*PI))*(1.-smoothstep(.06,.548,lift)))
	var joint:=sk.get_bone_global_pose(who.ids["Hand.R"])
	var ctr:=sk.to_global(joint.origin)-prop_basis*MOBILE_WRIST
	mirror_phone.global_transform=Transform3D(prop_basis,ctr)
	mirror_phone.visible=held>.10 and contact<.36 and not inner.live
	if inner.live:inner.perform(who)
	var f:=smoothstep(.21,.76,exposure)
	if f>.01:reach(who,"L",c.to_global(Vector3(-.185,-.22,-.331)),-c.global_basis.y-c.global_basis.x*.24,f)
	if poser.is_valid():poser.call(who)

func sway()->float:return sin(grain*1.65)*.011+g.sway

func use(key:String,where:Vector3,seconds:=.83):
	if gesture=="wrist" or (gesture==key and prop_t<prop_sec*.75):return
	gesture=key
	touch_key=key
	aim=where
	prop_sec=maxf(.18,seconds)
	prop_t=0.
	pull_chain=null
	if key=="Lamp" and g.target>=0 and g.target<g.targets.size():
		var lamp:Node3D=g.targets[g.target][0]
		if is_instance_valid(lamp) and lamp.name=="Lamp":pull_chain=lamp

func _perform_view(_dt:float):
	var c:Camera3D=g.cam
	var up:=smoothstep(.0,1.,raised)
	var grip:=smoothstep(0.,1.,held)
	var stride:float=minf(1.,g.player.velocity.length()*.23)
	var bob:=Vector3(.005*sin(g.stride*.5),.004*cos(g.stride),.002*sin(g.stride*.8))*stride
	var home:=Vector3(.216,-.103,-.443)+bob
	home.x*=clampf(c.get_viewport().get_visible_rect().size.aspect()*.618,.53,1.12)
	home.y+=.0021*sin(grain*1.54)
	home.y-=.011*g.kick+.315*(1.-grip)
	home.x+=.092*(1.-grip)
	var shift:=home.lerp(Vector3(.048,-.063,-.201),up)
	var angle:=Vector3(-.038-.018*g.kick,-.372,-.125+sway()-.128*(1.-grip))*(1.-up)
	var eye:=c.global_transform
	var reach_scale:=.398
	phone.global_transform=eye*Transform3D(Basis.from_euler(angle)*reach_scale,shift*reach_scale)
	phone.visible=held>.04
	# The body and its prop have no VIEW bit. The dressing mirror always
	# includes MIRROR. Clearing VIEW here only affects the player's lens.
	c.cull_mask=(c.cull_mask&~PHONE_LAYER) if g.lens and not dark else (c.cull_mask|PHONE_LAYER)
	var push:=sin(PI*press)
	if index:index.set_blend_shape_value(0,push)
	fingertip_shade.set_shader_parameter("pressure",push)
	var seize:=touch_key=="wrist"
	point.visible=not seize and contact>.012
	grasp.visible=seize and contact>.012
	if contact<=.012:return
	if seize:
		_receive(c)
		return
	var direction:=c.to_local(aim)
	if direction.z>=-.015:
		point.hide()
		return
	# A longer apparent reach keeps the whole hand and cuff in shot. The
	# player can lean over any tabletop without the arm crossing the glass.
	# Carry the pad on the true screen ray, independent of the camera FOV.
	var optical:=tan(deg_to_rad(27.))/tan(deg_to_rad(c.fov*.5))
	var distance:=clampf(.616-.037*direction.z,.628,.682)*optical
	var target:=direction*(distance/-direction.z)
	var settle:=smoothstep(.53,.994,contact)
	var patch:=Vector3(.187,-.49,-.492*optical).lerp(target,contact)
	var arch:=sin(PI*contact)
	patch+=Vector3(.034,.035,-.026)*arch
	var high:=smoothstep(.105,.295,target.y)
	var rot:=Basis.from_euler(Vector3(.80-.093*high-.196*(1.-contact),-.37-.086*arch,-.164-.079*high-.132*(1.-contact)))
	# Turn the relaxed palm into the page, leading with the index pad.
	rot=rot*Basis(Vector3(-.373,.307,-.853).normalized(),.284-.075*settle)
	var offset:=PAD_CARRY.lerp(PAD_SETTLE,settle)
	var prop_scale:=.386
	point.global_transform=eye*Transform3D(rot*prop_scale,(patch-rot*offset)*prop_scale)
	if finger and loose_key>=0 and settle_key>=0:
		finger.set_blend_shape_value(loose_key,1.-settle)
		finger.set_blend_shape_value(settle_key,settle)

func _receive(c:Camera3D):
	# Lead with an open hand out of the lower right of the frame, rolling
	# palm-up while the thumb and the four fingers still clear the cuff.
	# Converge to Mutsumi's live forearm frame before entering the opening.
	var lift:=smoothstep(.054,.368,prop_t)
	var roll:=1.-smoothstep(.102,.354,prop_t)
	var close:=smoothstep(.371,.58,prop_t)
	var frame:=grip_pose.basis.orthonormalized()
	var seating:=.115*(1.-smoothstep(.218,.489,prop_t))
	# Leave a small arc for the knuckles as they clear the white ribbing.
	seating+=.012*close*(1.-close)
	# A player can call from across the aisle. Keep the rising arm below
	# the frame until the camera has travelled to within real reach.
	var centre:=grip_pose.origin+frame.x*seating
	var from_eye:=c.to_local(centre)
	var scale:=tan(deg_to_rad(c.fov*.5))
	var start:=Vector3(.347*scale,-.679*scale,-.508)
	var stage:=from_eye
	stage.z+=maxf(.0,-stage.z-.689)*(1.-smoothstep(.18,.356,prop_t))
	var here:=start.lerp(stage,lift)
	here+=Vector3(.063,-.019,.022)*sin(PI*lift)
	var begin:=Basis(Vector3.UP,-.579*roll)*Basis(Vector3.RIGHT,.24*roll)
	# The shoulder loop on the tailored sleeve fits this enclosing sphere.
	# Move along the same wrist-normal, never sideways across her fingers.
	var facing:=grip_pose.basis*begin
	if prop_t<.555:
		var local:=c.global_basis.transposed()
		var shoulder:=here+local*facing*Vector3(.334426,-.429992,.243803)
		var edge:=Vector3(0.,1.,-scale).normalized()
		var offset:=local*frame.x
		var excess:=edge.dot(shoulder)+.061
		var lower:=maxf(0.,excess)/maxf(.51,-edge.dot(offset))
		# Ease up from below in screen space, even for a distant interaction
		# where perspective would otherwise make the hand dip twice.
		var rise:=1.269*(1.-smoothstep(.102,.47,prop_t))
		var floor_line:=Vector3(.0,1.,-scale*rise)
		var lead:=maxf(.0,floor_line.dot(here))/maxf(.51,-floor_line.dot(offset))
		lower=maxf(lower,lead)
		here+=offset*lower
		close=minf(close,1.-smoothstep(.0,.06,lower))
	grasp.global_transform=Transform3D(facing,c.to_global(here))
	if palm:palm.set_blend_shape_value(0,close)

func _process(dt):
	if not is_instance_valid(g) or not is_instance_valid(hands) or not hands.is_visible_in_tree():
		if inner.live:inner.close(true)
		company.reset()
		if is_instance_valid(monitor) and feed:feed.off(monitor)
		return
	grain+=dt
	prop_t+=dt
	press=maxf(.0,press-dt*4.5)
	var phase:=clampf(prop_t/prop_sec,0.,1.)
	if gesture=="wrist":
		contact=smoothstep(.055,.585,prop_t)
	elif gesture!="":
		contact=smoothstep(.073,.505,phase)*(1.-smoothstep(.604,.957,phase))
		if is_instance_valid(pull_chain):aim=pull_chain.to_global(CHAIN_KNOB)
	else:contact=0.
	if prop_t>prop_sec:gesture=""
	var ready:bool=want and (gesture=="" or (gesture!="wrist" and phase>.754))
	held=move_toward(held,1. if ready else 0.,dt*7.4)
	raised=move_toward(raised,1. if g.lens and not dark else 0.,dt*5.2)
	_perform_view(dt)
	if not g.has_meta("viewfinder"):company.tick(dt,g.lens and want and not dark and not inner.live and gesture.is_empty() and g.host and g.port and not g.port.busy() and not g.port.sea and not g.host.changing and not g.host.cinema.active and not g.rewinding)
	retake.visible=sin(grain*4.)>-.63
	# The viewfinder is a live optical feed. Track the final camera pose every
	# visible frame. The phone is culled in lens view and during item use.
	if is_instance_valid(face) and is_instance_valid(monitor):
		var moving:=held<.999 or raised>.001 or press>0.
		feed.tick(dt,Engine.get_process_frames(),monitor,face,g.cam,slate,not dark and (not g.lens or company.toy_active()),moving)

func disable_feed():
	inner.close(true)
	company.reset()
	dark=true
	FIT.dim(hands,.16)
	face=null
	feed=null
	if monitor:
		monitor.render_target_update_mode=SubViewport.UPDATE_DISABLED
		monitor.queue_free()
		monitor=null
	var dim:=StandardMaterial3D.new()
	dim.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	dim.albedo_color=Color("0b2730")
	slate.material_override=dim
	for n in phone.find_children("*","MeshInstance3D",true,false):
		var m=n.material_override
		if m is StandardMaterial3D and m.emission_enabled:
			var mo=m.duplicate()
			mo.emission_energy_multiplier*=.085
			n.material_override=mo
	var glyph=group(glass,Vector3(0,.01,.0011))
	box(glyph,Vector3(0,-.006,0),Vector3(.006,.016,.0007),"719498",false,.165)
	bezel(glyph,Vector3(0,.004,0),Vector3(.012,.005,.0006),.001,"629696",.214)
	for i in [-1.,0.,1.]:
		var ray=box(glyph,Vector3(.005*i,.012,0),Vector3(.001,.006,.0006),"acd5c7",false,.148)
		ray.rotation.z=-.43*i
	for n in glyph.find_children("*","MeshInstance3D",true,false):
		n.layers=PHONE_LAYER
		n.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

