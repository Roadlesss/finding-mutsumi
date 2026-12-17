extends "res://episodes/wheat/downsea.gd"
const Posture=preload("pose.gd")
var active:=false
var resume_here:=false
var home_port:=0
var memory:={}
var previous:=[]
var bells:Array=[]
var screws:Array[Node3D]=[]
var vanes:Array[Node3D]=[]
var helix:Array[Node3D]=[]
var portholes:Array[Node3D]=[]
var beacon:Node3D
var compass:Node3D
var chassis:Node3D
var glass:Node3D
var seats:Node3D
var drive_t:=.0
var shutter_armed:=false
var selfie_flash:=.0
var story_paused:=.0
var light_dye:=.0
var helm:=.0
var bearing:=.0
var rods:=.0
var wrist:=Vector3.ZERO
var tilt:=.0
var dome:=.0
var prop_speed:=.0
var helm_t:=.0
var yaw_ang:=.0
var sight:=Vector3.ZERO
var area_t:=.0
var current_speed:=Vector3.ZERO
var cabin_roll:=.0
const BRASS:="db8950"
const ORANGE:="ec7246"
const GUNWALE:="235270"
const OCEAN:="477786"
const IVORY:="f4dc9f"
func _build_hull(parent:Node3D,preview:=false)->Node3D:
	var shell:=g.group(parent) as Node3D
	g.oval(shell,_v(.0,.121,.0),_v(2.798,1.31,3.638),GUNWALE,.22)
	g.oval(shell,_v(.0,.343,-.024),_v(2.806,1.092,3.651),FOIL,.226)
	g.oval(shell,_v(.0,.376,-.036),_v(2.763,1.07,3.678),ORANGE,.338)
	var trim:=g.ring(shell,_v(.0,.87,-.114),1.166,.19,IVORY,.201) as Node3D
	trim.scale.z=1.197
	var lip:=g.drum(shell,_v(.0,.883,-.104),1.058,.123,GUNWALE,.413) as Node3D
	lip.scale.z=1.17
	for s in [-1.,1.]:
		var pontoons:=g.group(shell,_v(1.218*s,-.06,.171)) as Node3D
		g.oval(pontoons,Vector3.ZERO,_v(.724,.721,3.092),BRASS,.164)
		var prop:=g.group(pontoons,_v(.0,.0,1.467)) as Node3D
		g.ring(prop,Vector3.ZERO,.393,.099,OIL).rotation.x=PI*.5
		for j in 3:
			var theta:=TAU*j/3.
			var blade:=g.oval(prop,_v(cos(theta),sin(theta),.0)*.129,_v(.324,.152,.051),FOIL,.47) as Node3D
			blade.rotation.z=theta+.51
		g.drum(prop,Vector3.ZERO,.077,.099,WOOD).rotation.x=PI*.5
		if not preview:screws.append(prop)
		for x in [-.807,.617]:
			g.ring(pontoons,_v(.0,.0,x),.357,.062,CREAM,.321).rotation.x=PI*.5
		var plate:=g.group(shell,_v(s*1.371,.149,.182)) as Node3D
		g.oval(plate,_v(.43*s,.0,.0),_v(1.213,.073,.749),RUST,.272)
		g.oval(plate,_v(.767*s,.021,.0),_v(.149,.061,.618),CREAM,.454)
		if not preview:vanes.append(plate)
		g.b(shell,_v(.674*s,.097,-.51),_v(.096,.094,2.827),OIL)
		g.oval(shell,_v(.686*s,.431,-1.416),_v(.522,.461,.476),OIL)
		g.oval(shell,_v(.686*s,.452,-1.619),_v(.399,.341,.184),CREAM,1.192)
		g.bar(shell,_v(.871*s,.427,.759),_v(.734*s,1.187,1.166),.087,BRASS)
		g.b(shell,_v(.38*s,1.084,.326),_v(.564,.482,.182),TEAL,.231)
		for j in 3:
			var knob:=g.oval(shell,_v(s*(.066+.13*j),.814,1.016),_v(.091,.096,.129),IVORY,.486) as Node3D
			knob.rotation.x=-.587
		g.batch(pontoons)
	g.ring(shell,_v(.0,.497,1.552),.339,.081,OIL).rotation.x=PI*.5
	g.drum(shell,_v(.0,.488,1.595),.282,.079,EDGE,.51).rotation.x=PI*.5
	g.star(shell,_v(.0,.498,1.652),.224,CREAM,.771,.04,4)
	g.bar(shell,_v(.827,.587,.758),_v(.827,2.145,.758),.114,FOIL,.229)
	g.drum(shell,_v(.827,2.071,.758),.201,.373,RUST,.171,.871)
	g.oval(shell,_v(.827,2.239,.758),_v(.266,.21,.266),FILM,1.)
	# The forward coaming encloses the foot wells and dash, even when
	# the lens is swung round in front to take a catch portrait.
	for j in 19:
		var theta:float=(j-9.)*.131
		var center:=_v(.945*sin(theta),1.011,-.151-.996*cos(theta))
		var extent:=.13+.071*cos(theta)
		for row in [-1,0,1]:
			var pos:=center+_v(.0,.5*extent*row,.0)
			var span:=_v(.137,extent if not row else .029,.061 if not row else .083)
			var tint0:=OIL if not row else (BRASS if row>0 else IVORY)
			g.b(shell,pos,span,tint0,.301).rotation.y=-theta
		if not (j%3):
			g.oval(shell,center+_v(.043*sin(theta),.0,-.044*cos(theta)),Vector3.ONE*.048,IVORY,.441)
	var cab:=g.oval(shell,_v(.0,.892,-.104),_v(2.33,2.674,2.739),"a1ece624",.271) as Node3D
	if preview:
		cab.material_override=g.mat(TEAL,.372)
		g.ring(shell,_v(.0,2.012,-.103),.644,.122,FOIL,.482)
		g.ring(shell,_v(.0,2.07,-.103),.488,.086,FILM,.624)
		g.batch(shell)
		return shell
	glass=cab
	seats=g.group(shell,_v(.0,-.017,-.191))
	for k in 7:
		var a:float=(k-3.)*.229
		var pos:=_v(1.171*sin(a),1.031,1.261*cos(a)-.016)
		var gauge:=g.group(shell,pos) as Node3D
		gauge.rotation.y=a
		gauge.rotation.x=-.431
		g.b(gauge,Vector3.ZERO,_v(.227,.192,.139),OIL)
		var light:=g.b(gauge,_v(.0,.0,.077),_v(.183,.133,.054),SONIC,1.321) as Node3D
		portholes.append(light)
	var ornament:=g.group(shell,_v(.0,.816,-.146)) as Node3D
	for i in range(3):
		var arc:=g.ring(ornament,_v(.0,.013,.0),1.201,.042,FOIL,.397) as Node3D
		arc.scale.z=1.119
		arc.rotation.x=(i-1.)*PI*.316
	helix.append(ornament)
	compass=g.group(seats,_v(-.417,1.163,-.428))
	g.ring(compass,Vector3.ZERO,.201,.046,OIL,.251).rotation.x=PI*.5
	for j in 3:
		var ang:=TAU*j/3.
		g.bar(compass,Vector3.ZERO,_v(.178*cos(ang),.178*sin(ang),.0),.032,BRASS,.371)
	compass.rotation.x=-.461
	g.batch(shell)
	return shell

func install(game):
	if game.station_index!=1:return
	g=game
	desk=g.group(g.deck,STEPS)
	targets.clear()
	g.drum(desk,_v(.0,.083,.0),.926,.212,OIL,.24,1.,24)
	g.ring(desk,_v(.0,.166,.0),.901,.158,LIGHT,.842)
	g.ring(desk,_v(.0,.201,.0),.769,.09,IVORY,.411)
	miniature=_build_hull(desk,true)
	miniature.scale=Vector3.ONE*.416
	miniature.position.y=.48
	miniature.rotation.y=PI*.237
	for j in 3:
		var pos:=_v(-.4+.4*j,.242,.787-.073*absf(j-1.))
		g.drum(desk,pos,.131,.197,TEAL)
		var led:=g.star(desk,pos+Vector3.UP*.092,.162,FOIL,1.027,.053,5) as Node3D
		led.rotation.x=PI*.5
		targets.append(led)
	_display()
func _display():
	if not is_instance_valid(desk):return
	miniature.position.y=.572+.082*sin(g.age*2.873)
	miniature.rotation.y=PI*.317+.183*cos(g.age*2.148)
	for j in 3:targets[j].visible=(tokens&(1<<j))!=0
func near(game)->bool:
	return game.station_index==1 and game.departure<0 and game.transit>=.96 and game.station_pos.distance_to(STEPS)<1.468
func queue_up():
	_display()
	if near(g):
		g.hud_line=g.key("extra")+"   "+_label("8.board")
		g.hud_note=""

func _seat(a):
	if not active:return
	var sk:Skeleton3D=a.joints
	var hip:=sk.get_bone_global_pose(a.ids.Pelvis).origin
	var t:=sk.to_local(a.to_global(_v(.0,1.147,.027)))
	sk.set_bone_pose_position(a.ids.Pelvis,sk.get_bone_pose_position(a.ids.Pelvis)+t-hip)
	var crab:=.187*sin(time*2.717)
	a.joint("Spine",_v(.124-.087*rods,.036,-.14*cabin_roll))
	a.joint("Neck",_v(-.083+.18*rods,crab*.19,.124*cabin_roll))
	if a.role=="nyamu":
		var palm:=chassis.global_basis*Vector3.FORWARD
		for s in [-1.,1.]:
			var handle:=compass.to_global(_v(-.168*s,.037,.0))
			var q:Vector3=handle.lerp(wrist+chassis.global_basis*_v(-.063*s,.043*s,.043),rods)
			Posture.grip(a,s,q,palm,.991)
		a.joint("Head",_v(-.139*rods,helm*.159,.067*crab))
	else:
		a.joint("Head",_v(-.077*rods+.044,-.264*rods+.188*helm,.041*sin(time*2.337)))
		for s in [-1.,1.]:
			var p:Vector3=a.to_global(_v(.157*s,1.081,.344))
			Posture.grip(a,s,p,chassis.global_basis*Vector3.DOWN,.929)
func _embark():
	screws.clear()
	helix.clear()
	vanes.clear()
	portholes.clear()
	previous.clear()
	chassis=_build_hull(still)
	for j in 2:
		var a:Node3D=[g.nyamu,g.mutsu][j]
		previous.append([a,a.get_parent(),a.transform])
		a.reparent(seats,false)
		a.transform=Transform3D(Basis(Vector3.UP,PI),_v(-.354+.719*j,.0,.0))
		a.show()
		if "velocity" in a:a.velocity=.0
		if "portrait_pose" in a:a.portrait_pose=_seat
		var style:="drive" if j==0 else "sit"
		g.motion(a,style,3600.)
		if a.has_method("replace_part"):a.replace_part(style)
func _discharge():
	for pair in previous:
		var n:Node3D=pair[0]
		n.reparent(pair[1],false)
		n.transform=pair[2]
		n.rotation=Vector3(.0,PI,.0)
		if "portrait_pose" in n:n.portrait_pose=Callable()
		if n.has_method("replace_part"):n.replace_part("")
		g.motion(n,"idle",.542)
	previous.clear()
func _animate_boat(dt:float,air:float,deep:bool):
	var roll0:=.019*sin(time*2.31)
	var bob:=.066*sin(time*2.807)
	var lean:=helm*(.083 if g.steady else .157)
	var facing:=bearing
	var pressure:=smoothstep(.0,2.6,-boat.y)
	cabin_roll=lerpf(cabin_roll,lean+roll0,1.-exp(-dt*4.621))
	var trim:=clampf(.041*current_speed.y,-.341,.341)
	chassis.position=boat+Vector3.UP*bob
	chassis.rotation=Vector3(trim+.013*sin(time*2.341),facing,cabin_roll)
	drive_t+=dt*(1.63+prop_speed*2.021)
	compass.rotation.z=helm*.882
	glass.visible=deep or boat.y< -.212
	helix[0].visible=deep
	for j in 2:
		screws[j].rotation.z=drive_t*(1.-2.*j)
		vanes[j].rotation.x=trim
		vanes[j].rotation.z=(1.-2.*j)*(.67+.192*sin(time*1.173))*(1.-pressure)
	for j in portholes.size():
		var led:=portholes[j] as MeshInstance3D
		led.visible=deep and air*portholes.size()>j
		led.material_override=g.mat(SONIC if air>.288 else ORANGE,1.32)
