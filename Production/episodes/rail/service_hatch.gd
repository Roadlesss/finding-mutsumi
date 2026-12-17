extends RefCounted
# Open ceiling bay. In the chase it is at the far end of the same roof.
# On touchdown the room and the eye rebase together, with no change to
# their relative transforms. The hatch stays shut on restored checkpoints.
const R=preload("res://set/review.gd")
const TRIM:="e8ad62"
const LIT:="ffd28c"
const BLUE:="19444a"
const UP:=Vector3.UP
const X:=39.57
const H:=3.799
const Z:=2.095
const RECOVER:=Vector3(.308,1.55,2.67)
const LAND:=Vector3(-1.122,.037,-.607)
const WATCH:=Vector3(.117,.037,-1.179)
const TABLE:=Vector3(1.302,.0,-.831)
const LOCKED:=Vector3(.0,.0,50.)
const STAND:=2.57
var hinge:Node3D
var latch:Node3D
var lantern:OmniLight3D
var well:Node3D
var ladder:Node3D
var bell:Node3D
var line:MeshInstance3D
var placed:=false
var called:=false
var sealing:=false
var landed:=false
var first:=Transform3D.IDENTITY
var last:=Transform3D.IDENTITY
var position:=Vector3.ZERO
var fov:=56.
var closed:=false
var touch:=false

func build(g):
	well=g.group(g.landing)
	for s in [-1.,1.]:
		# The central 2.1 m opening exactly replaces one arched roof panel.
		var x:float=s*2.721
		g.panel(well,Vector3(x,H-.108,Z),Vector3(3.284,.198,2.095),.042,"542419")
		g.panel(well,Vector3(x,H-.216,Z),Vector3(3.218,.054,2.087),.016,BLUE)
		g.panel(well,Vector3(s*1.093,H+.014,Z),Vector3(.128,.144,2.223),.047,TRIM)
		g.panel(well,Vector3(.0,H+.015,Z+s*1.042),Vector3(2.128,.144,.109),.033,TRIM)
		g.panel(well,Vector3(s*1.091,H-.143,Z),Vector3(.106,.119,2.088),.027,LIT,1.14)
		for j in 8:
			g.oval(well,Vector3(s*1.094,H+.091,Z-.948+.279*j),Vector3(.022,.014,.022),LIT)
		for j in [1.393,1.827,2.932,3.357]:
			g.bar(well,Vector3(s*j,H-.245,Z-1.024),Vector3(s*j,H-.245,Z+1.024),.044,TRIM)
	# Far-side hinge swings away from the incoming camera.
	hinge=g.group(well,Vector3(-1.013,H+.136,Z))
	g.EXPRESS.dress(g,hinge,"Hatch",[Transform3D(Basis.IDENTITY.scaled(Vector3(1.704,.885,1.202)),Vector3(1.034,.0,.0))],2)
	# The ordinary saloon lid uses illuminated opal. Here the open side is
	# behind Taki's head. Enamel keeps the silhouette clear of the lamp.
	for piece in hinge.get_children():
		if piece is MeshInstance3D and piece.cast_shadow==GeometryInstance3D.SHADOW_CASTING_SETTING_OFF:
			piece.material_override=g.EXPRESS.enamel(g,"enamel","28585c",.0)
			piece.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	for x in [.132,1.957]:
		g.bar(hinge,Vector3(x,-.074,-.998),Vector3(x,-.074,.998),.034,TRIM)
	for z in [-.748,.748]:
		g.bar(hinge,Vector3(.011,-.086,z),Vector3(2.012,-.086,z),.049,TRIM)
		g.drum(well,hinge.position+Vector3.BACK*z,.085,.384,TRIM,.0,1.,36).rotation.x=PI*.5
	for i in 2:
		g.bar(hinge,Vector3(.149,-.099,-.739 if i==0 else .739),Vector3(1.952,-.099,.739 if i==0 else -.739),.033,BLUE)
	latch=g.group(hinge,Vector3(1.879,-.116,.0))
	g.drum(latch,Vector3.ZERO,.11,.06,TRIM,.0,.821,36)
	g.drum(latch,Vector3(.0,-.047,.0),.236,.048,TRIM,.0,1.,36).rotation.z=PI*.5
	g.oval(latch,Vector3(.195,-.046,.0),Vector3(.054,.053,.052),BLUE)
	lantern=g.lamp(well,Vector3(.173,H-.587,Z+.682),"ffc367",3.266,.612)
	lantern.light_size=.323
	ladder=g.group(well,Vector3(-.976,.0,Z))
	for i in 9:
		var p:=Vector3(.007,.146+i*.387,.0)
		g.drum(ladder,p,.023,.583,TRIM,.0,1.,24).rotation.x=PI*.5
	for s in [-1.,1.]:g.drum(ladder,Vector3(.0,1.877,s*.267),.027,3.716,BLUE,.0,1.,24)
	line=g.drum(well,Vector3.ZERO,.011,1.,TRIM,.21,1.,16)
	var seat:=Transform3D(Basis(UP,PI),Vector3(-2.129,.0,-.797))
	g.EXPRESS.dress(g,well,"Berth",[seat],2)
	g.EXPRESS.dress(g,well,"Bistro",[Transform3D(Basis.IDENTITY,TABLE)],2)
	var fill:OmniLight3D=g.lamp(well,Vector3(-.844,1.927,.888),"ffe5c2",3.365,1.049)
	fill.light_size=.37
	fill.light_specular=.164
	_souvenir(g)
	g.batch(well)

func _souvenir(g):
	var kit:Node3D=g.group(well,TABLE+UP*.878)
	kit.rotation.y=-.58
	# The actual chapter-four cross stitch supplies both the doll and the
	# printed insert. No placeholder quotation or fabricated promotion.
	var picture:=preload("res://episodes/moss/embroider.gd").new().stamp("soft",0,0,0,0)
	bell=g.group(kit,Vector3(-.128,.0,.008))
	for i in 3:
		g.drum(bell,UP*(.016+.022*i),.196-.011*i,.028,[TRIM,"51291c",BLUE][i],.0,.994,56)
	var sheet:=StandardMaterial3D.new()
	sheet.albedo_texture=picture
	sheet.texture_filter=BaseMaterial3D.TEXTURE_FILTER_NEAREST
	sheet.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	sheet.cull_mode=BaseMaterial3D.CULL_DISABLED
	sheet.alpha_scissor_threshold=.48
	var quad:=QuadMesh.new()
	quad.size=Vector2(.216,.27)
	var doll:MeshInstance3D=g.mesh(bell,quad,UP*.196,Vector3.ONE,"ffffff")
	doll.material_override=sheet
	doll.cast_shadow=0
	var mat:=StandardMaterial3D.new()
	mat.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_color=Color(.75,.92,1.,.144)
	mat.roughness=.085
	mat.metallic=.233
	mat.rim_enabled=true
	mat.rim=.334
	mat.rim_tint=.142
	var glass:MeshInstance3D=g.oval(bell,UP*.213,Vector3(.177,.239,.177),"fffbe7")
	glass.material_override=mat
	glass.cast_shadow=0
	g.drum(bell,UP*.452,.046,.013,TRIM,.0,.717,32)
	g.oval(bell,UP*.479,Vector3(.035,.031,.035),LIT,.66)
	var card:Node3D=g.group(kit,Vector3(.171,.132,.131))
	card.rotation=Vector3(-.367,-.144,.028)
	for j in 3:
		var v:=Vector3(.215-j*.016,.273-j*.016,.006)
		g.panel(card,Vector3(.0,.0,.006*j),v,.014,[BLUE,TRIM,"f1d696"][j])
	var leaf:MeshInstance3D=g.mesh(card,quad,Vector3(.0,.0,.017),Vector3.ONE*.776,"ffffff")
	leaf.material_override=sheet
	leaf.cast_shadow=0
	for s in [-1.,1.]:g.bar(kit,Vector3(.171+.062*s,.0,.016),Vector3(.171+.062*s,.109,.122),.013,TRIM)
	g.lamp(kit,Vector3(.173,.473,.332),"ffd088",.968,.39)

func assemble(g):
	placed=true
	called=false
	sealing=false
	landed=false
	closed=false
	touch=false
	g.landing.global_transform=g.chase.global_transform*Transform3D(Basis(UP,-PI*.5),Vector3(X+Z,2.26-H,.0))
	hinge.rotation.z=1.447
	latch.rotation.y=PI*.5
	ladder.show()
	line.show()
	lantern.light_energy=.618
	if g.pilot.get_parent()!=g.landing:g.pilot.reparent(g.landing,false)
	g.pilot.position=Vector3(-.658,2.908,Z-.184)
	g.pilot.rotation=Vector3(.0,1.189,.0)
	g.pilot.visible=true
	if g.pilot.has_method("set_gel"):g.pilot.set_gel(Color("ffd4b8"),1.028,.114)
	g.host.perform(g.pilot,"reach",80.,g.chase.to_global(Vector3(X-2.72,3.163,.0)))

func distance_to_edge(g)->float:
	return X-g.rx

func within(g)->bool:
	var dx:=distance_to_edge(g)
	return dx<= (2.34 if g.host.assist() else 1.673) and dx>=-.607

func approach(g):
	if g.rx>22.374:g.landing.show()
	# The call carries across the open hatch. Don't cut the last words
	# of the preceding line on the faster upper route.
	if g.rx>=26.73 and not called:
		called=true
		g.route._caption(g,"3.chase_exit",7.85)
		g.fx.sample("smallbell",-3.1,.961,"inspection-bell")
		R.mark("rail.hatch.beckon",[g.rx,g.pilot.global_position])
	if g.rx>23.:
		g.pilot.rotation.y=lerpf(.847,1.356,smoothstep(32.212,38.776,g.rx))
		g.pilot.position.y=2.938+.033*sin(g.clock*4.23)
		_tether(g)

func _tether(g):
	var point:=Vector3(-.319,4.162,Z+.226)
	var sk:Skeleton3D=g.pilot.get("sk")
	if sk and sk.find_bone("Hand.L")>=0:point=g.landing.to_local(sk.to_global(sk.get_bone_global_pose(sk.find_bone("Hand.L")).origin))
	var end:=Vector3(-1.021,3.873,Z+.791)
	if point.distance_squared_to(end)<.000001:return
	line.position=(point+end)*.5
	line.basis=Basis(Quaternion(UP,point.direction_to(end))).scaled_local(Vector3(1.,point.distance_to(end),1.))

func enter(g):
	first=g.landing.global_transform.affine_inverse()*g.cam.global_transform
	last=first
	position=g.landing.to_local(g.thrower.global_position)
	fov=g.cam.fov
	g.mode("crash")
	g.host.perform(g.thrower,"jump",.462)
	g.host.perform(g.pilot,"pull",.874,g.thrower.global_position+UP*1.298)
	g.fx.sample("rope",-3.,1.147,"hatch-lanyard")
	g.umi.reparent(g.landing,false)
	g.umi.velocity=.0
	g.thrower.velocity=.0
	g.umi.position=WATCH
	g.umi.rotation=Vector3(.0,.287,.0)
	g.umi.visible=true
	g.host.perform(g.umi,"guard",1.12,g.landing.to_global(UP*3.617+Vector3.BACK*Z))
	R.mark("rail.hatch.grab",[g.rx,position,first.origin])

func _look(a:Vector3,b:Vector3)->Transform3D:
	return Transform3D(Basis.looking_at(b-a,UP),a)

func descend(g):
	var t:float=g.age
	var retrieve:=smoothstep(.029,1.166,t)
	g.pilot.position=Vector3(-.658,2.932,Z-.184).lerp(LAND,retrieve)
	g.pilot.rotation=Vector3(.0,lerpf(1.181,.479,retrieve),.0)
	if t<.433:_tether(g)
	else:line.hide()
	if t>.618 and not touch:
		touch=true
		g.host.perform(g.pilot,"reach",.944,g.landing.to_global(Vector3(-.055,1.241,1.256)))
	var lip:=Vector3(.083,H+.102,Z+.163)
	var dest:=Vector3(.056,.022,1.463)
	var vault:=smoothstep(.0,.468,t)
	var place:=position.lerp(lip,vault)+UP*.426*sin(PI*vault)
	var under:=smoothstep(.392,1.432,t)
	place=place.lerp(dest,under)
	g.thrower.global_position=g.landing.to_global(place)
	g.thrower.rotation.x=-.599*sin(PI*under)
	g.thrower.visible=t<.693
	# Fold the camera along the long axis of the opening. Keep its near
	# plane above the lintel until the eye is over the centre of the hole.
	var arc:=_look(Vector3(.36,6.289,Z+.344),Vector3(-.171,3.064,Z-.469))
	var down:=_look(Vector3(.106,2.232,Z+.376),Vector3(-.691,1.317,.011))
	var meet:=_look(Vector3(-.016,1.298,1.646),Vector3(-.646,1.309,-.712))
	var still:=Transform3D(Basis.from_euler(Vector3(-.192,.247,.0)),RECOVER)
	var eye:=first.interpolate_with(arc,smoothstep(.0,.655,t))
	eye=eye.interpolate_with(down,smoothstep(.623,1.262,t))
	eye=eye.interpolate_with(meet,smoothstep(1.219,1.581,t))
	eye=eye.interpolate_with(still,smoothstep(1.533,STAND,t))
	if not g.reduced:eye.origin.y-=.092*sin(PI*smoothstep(1.351,1.647,t))
	g.cam.global_transform=g.landing.global_transform*eye
	g.cam.fov=lerpf(lerpf(fov,69.,smoothstep(.0,.71,t)),64.,smoothstep(.97,1.842,t))
	last=eye
	if t>1.227 and not sealing:
		sealing=true
		g.host.perform(g.umi,"pull",.77,g.landing.to_global(Vector3(.381,3.613,Z)))
		g.fx.sample("rope",-1.,.838,"velvet-pull")
	if t>1.41 and not landed:
		landed=true
		g.fx.sample("drop",-1.7,.948,"wool-carpet")
		g.host.perform(g.pilot,"idle",4.,g.cam.global_position)
		R.mark("rail.hatch.landed",[g.rx,eye.origin])
	# The lever reaches a mechanical stop before the bolted cover settles.
	g.umi.rotation.y=lerpf(.287,.102,smoothstep(1.536,2.212,t))
	hinge.rotation.z=1.447*(1.-smoothstep(1.324,1.811,t))
	latch.rotation.y=PI*.5*(1.-smoothstep(1.759,1.98,t))
	lantern.light_energy=lerpf(.618,.334,smoothstep(1.336,1.834,t))
	if t>1.964 and not closed:
		closed=true
		g.route.release_wind()
		g.fx.sample("lock",1.41,.812,"brass-hatch")
		g.host.perform(g.umi,"idle",5.,g.cam.global_position)
		R.mark("rail.hatch.sealed",[hinge.rotation.z,latch.rotation.y])
	if t>=STAND:g.safe()

func settle(g):
	g.landing.transform=Transform3D(Basis.IDENTITY,LOCKED)
	g.landing.show()
	g.chase.hide()
	hinge.rotation.z=.0
	latch.rotation.y=.0
	lantern.light_energy=.334
	line.hide()
	ladder.hide()
	closed=true
	for who in [g.pilot,g.umi]:
		if who.get_parent()!=g.landing:who.reparent(g.landing,false)
		who.visible=true
		who.velocity=.0
		who.position=LAND if who==g.pilot else WATCH
		who.rotation=Vector3(.0,.479 if who==g.pilot else .102,.0)
		who.replace_part("idle")
		if who.has_method("set_gel"):who.set_gel(Color("ffdbb3"),.915,.084)
		g.host.perform(who,"idle",5.,LOCKED+RECOVER)
	g.pos=LOCKED+RECOVER-UP*1.53
	g.yaw=.247
	g.pitch=-.192
	g.cam.transform=Transform3D(Basis.from_euler(Vector3(g.pitch,g.yaw,.0)),g.pos+UP*1.53)
	g.cam.fov=64.
	R.mark("rail.hatch.rebase",[last.origin,g.landing.to_local(g.cam.global_position),placed])

func avoid(pos:Vector3)->Vector3:
	var away:=Vector2(pos.x-TABLE.x,pos.z-(LOCKED.z+TABLE.z))
	if away.length_squared()<.637*.637:
		var at:=away.normalized()*.637
		pos.x=clampf(TABLE.x+at.x,-1.886,1.886)
		pos.z=TABLE.z+LOCKED.z+at.y
	if pos.x< -1.349 and absf(pos.z-(LOCKED.z-.797))<1.042:pos.x=-1.349
	return pos

