extends RefCounted
# Seen first through the vestibule, then on the train itself. These are the
# same ushers as the first compartment. Their heads and ticket punches sit on
# their own articulated carrier. No battle data is created for the chase.
const T=preload("tickets.gd")
const Cast=preload("ci_troupe.gd")
const R=preload("res://set/review.gd")
const UP:=Vector3.UP
const START:=Vector3(.64,1.34,.0)
const HAND:=Vector3(2.16,4.014,-.33)
const END:=3.22
const BRASS:="d39451"
const BLUE:="1c3544"
const TRIM:="ffdb9e"
var clockwork:=Cast.new()
var posse:=[]
var carriage:Node3D
var foil:Node3D
var fair:Node3D
var cable:MeshInstance3D
var sock:Node3D
var grip:Node3D
var parting:Node3D
var rays:=[]
var weather:Node3D
var time:=.0
var window_time:=.0
var ready:=false
var hook_sound:=false
var counter:=0
var state:=-1
var last_floor:=0
var review_count:=0

func cylinder(g,p:Node3D,from:Vector3,to:Vector3,r:float,shade:String,lum:=.0)->MeshInstance3D:
	var n:MeshInstance3D=g.drum(p,(from+to)*.5,r,maxf(.005,from.distance_to(to)),shade,lum,1.,20)
	n.basis=Basis(Quaternion(UP,from.direction_to(to)))
	return n

func rigging(g):
	# Each hanger has a side post on a solid carriage, a heel brace, and
	# load-bearing return braces. There is no geometry on the camera side.
	var p:Node3D=g.group(g.chase)
	var tracks:=[Vector3(16.287,0.,-1.211),Vector3(26.72,2.26,-1.211)]
	for q in tracks:
		var top:=Vector3(q.x,8.231,q.z)
		for x in [-.232,.232]:
			var foot:Vector3=q+Vector3.RIGHT*x
			cylinder(g,p,foot,top,.078,BLUE)
			g.drum(p,foot+UP*.084,.149,.182,BRASS)
		for k in 4:
			var base:Vector3=q.lerp(top,.25*k)
			cylinder(g,p,base+Vector3.LEFT*.19,base.lerp(top,.23)+Vector3.RIGHT*.19,.038,BRASS)
		g.oval(p,top,Vector3(.169,.19,.169),BRASS)
	for dy in [.0,-.354]:
		cylinder(g,p,Vector3(16.287,8.231+dy,-1.211),Vector3(26.72,8.231+dy,-1.211),.054,BLUE)
	for j in 17:
		var pos:=Vector3(16.287+j*.614,8.231,-1.211)
		cylinder(g,p,pos+UP*(-.354 if j%2 else .0),pos+Vector3(.614,.0 if j%2 else -.354,.0),.032,BRASS)
	for i in g.cable_nodes.size():
		var pivot:Vector3=g.cable_nodes[i].position
		var beam:=Vector3(pivot.x,8.231,-1.211)
		var pulley:=Vector3(pivot.x,8.231,pivot.z)
		cylinder(g,p,beam,pulley,.056,BLUE)
		cylinder(g,p,beam-UP*.34,pulley,.035,BRASS)
		cylinder(g,p,pivot+UP*.387,pulley,.026,BLUE)
		for q in [pulley,pivot+UP*.418]:g.oval(p,q,Vector3(.102,.126,.103),BRASS)
		g.drum(p,pivot+UP*.361,.1,.113,TRIM,.341,.713,28)
	# Enamel frame of the low sign, bolted to the back of the train.
	for side in [-1.,1.]:
		var heel:=Vector3(10.24+side*1.369,.005,-1.125)
		cylinder(g,p,heel,heel+UP*2.,.066,BLUE)
		cylinder(g,p,heel+UP*1.37,heel+UP*1.37+Vector3.BACK*.96,.051,BRASS)
		g.drum(p,heel+UP*.073,.119,.155,BRASS)
	# Reflective nosings mark the gap, the low bulkhead and the hurdle.
	for tread in [[2.172,1.34],[4.193,.0],[8.813,.0],[11.812,.0],[16.925,.0],[26.027,2.26],[31.798,2.26],[32.424,2.26]]:
		var end:=Vector3(tread[0],tread[1]+.028,.0)
		for z in [-.843,.843]:
			g.panel(p,end+Vector3.BACK*z,Vector3(.115,.038,.47),.013,"ebd8ad",.359)
		g.bar(p,end+Vector3.FORWARD*.612,end+Vector3.BACK*.612,.027,"ffeed7",.57)
	var bottom:=Vector3(25.973,1.131,-.0)
	for z in [-1.,1.]:
		var edge:Vector3=bottom+Vector3.BACK*z*1.26
		cylinder(g,p,edge-UP*1.246,edge+UP*1.147,.057,BRASS)
		for j in 4:g.drum(p,edge+UP*(1.079-j*.124),.067,.049,TRIM,.46)
	for j in 6:
		var foot:=bottom+Vector3(-.177,-.739+.314*j,.0)
		cylinder(g,p,foot+Vector3.FORWARD*.26,foot+Vector3.BACK*.26,.031,BRASS)
		for s in [-1.,1.]:g.bar(p,foot+Vector3.BACK*.26*s,foot+Vector3(.188,.0,.26*s),.048,BLUE)
	g.batch(p)

func cabin(g):
	carriage=g.group(g.chase)
	var stoop:Node3D=carriage
	var bottom:=Vector3(-2.51,1.34,.0)
	# The dark recess is open downstage. Sliding the partition exposes the
	# same two articulated pursuers that will follow the running camera.
	var bulk:=Basis(UP,PI*.5).scaled(Vector3(.881,.827,.647))
	g.EXPRESS.dress(g,stoop,"Bulkhead",[Transform3D(bulk,bottom)],3)
	parting=g.group(stoop,bottom+Vector3.RIGHT*.083)
	g.EXPRESS.dress(g,parting,"Door",[Transform3D(bulk,Vector3.ZERO)],3)
	for z in [-1.304,1.304]:
		g.panel(stoop,Vector3(-4.491,2.61,z),Vector3(3.987,2.558,.073),.062,BLUE)
		for j in 4:
			g.panel(stoop,Vector3(-5.922+j*.997,2.683,z+.069),Vector3(.814,1.182,.073),.12,BRASS)
			g.panel(stoop,Vector3(-5.922+j*.997,2.683,z+.109),Vector3(.722,1.117,.073),.105,"732f35",.154)
	g.panel(stoop,Vector3(-4.509,3.919,.0),Vector3(4.106,.198,2.681),.067,"462329")
	# Inspection rail anchored to both sides of the lowered window.
	for x in [-2.34,2.129]:
		var foot:=Vector3(x,1.337,-1.171)
		cylinder(g,stoop,foot,foot+UP*2.673,.062,BLUE)
		for j in 2:g.drum(stoop,foot+UP*(.114+j*2.462),.094,.217,BRASS)
		cylinder(g,stoop,foot+UP*2.382,foot+Vector3(.428*(-1 if x>0 else 1),2.664,.0),.042,BRASS)
	cylinder(g,stoop,Vector3(-2.412,4.013,-1.17),Vector3(2.131,4.013,-1.17),.069,BLUE)
	cylinder(g,stoop,Vector3(2.131,4.013,-1.17),HAND,.058,BRASS)
	cylinder(g,stoop,Vector3(2.129,3.581,-1.17),HAND,.031,BLUE)
	for x in [-1.996,-1.092,-.188,.716,1.62]:
		var pt:=Vector3(x,1.407,-1.17)
		g.bar(stoop,pt,pt+UP*.852,.047,BRASS)
	g.bar(stoop,Vector3(-2.401,2.236,-1.17),Vector3(2.104,2.236,-1.17),.064,BRASS)
	g.bar(stoop,Vector3(-2.368,2.181,-1.17),Vector3(2.105,2.181,-1.17),.029,TRIM,.523)
	sock=g.group(stoop,HAND)
	g.ring(sock,Vector3(.0,-.081,.0),.124,.024,"fff4ce",.544).rotation.x=PI*.5
	g.oval(sock,Vector3.ZERO,Vector3(.101,.101,.101),BRASS)
	grip=g.group(stoop)
	g.ring(grip,Vector3.ZERO,.057,.013,BRASS).rotation.x=PI*.5
	g.drum(grip,Vector3(.0,-.068,.0),.031,.071,TRIM,.385)
	cable=g.drum(stoop,Vector3.ZERO,.012,1.,TRIM,.26,1.,16)
	cable.hide()
	grip.hide()
	var paper:Node3D=g.group(stoop,Vector3(.879,1.361,-.579))
	foil=paper
	var quad:=QuadMesh.new()
	var tall:=1.655*2184./1965.
	quad.size=Vector2(tall*2./3.,tall)
	var art=preload("foils.gd").ink("gal/umiri_balcony")
	for edge in [1,0]:
		var m:ShaderMaterial=ShaderMaterial.new()
		m.shader=preload("standee.gdshader")
		m.set_shader_parameter("print_image",art)
		m.set_shader_parameter("depth",float(edge))
		m.set_shader_parameter("outline",Vector2(.00375,.0025))
		var leaf:MeshInstance3D=g.mesh(foil,quad,Vector3(.0,tall*(2074./2184.-.5)+.003,-.005*edge),Vector3.ONE,"ffffff")
		leaf.material_override=m
	g.oval(foil,Vector3(.0,.001,.012),Vector3(.225,.004,.111),"25111983")
	g.lamp(stoop,Vector3(.882,3.47,1.01),"ffc784",3.085,.728)
	g.batch(stoop)

func deploy(g):
	if not posse.is_empty():return
	clockwork.g=g
	clockwork.prepare()
	for i in 2:
		var rig:Node3D=g.group(g.chase)
		var cab:Node3D=g.group(rig,Vector3(.0,.783,.0))
		var role:={"rig":rig,"body":cab,"arms":[],"hands":[],"role":"usher"}
		clockwork.puppet(role,Cast.DRESS.usher)
		clockwork.put(cab,"Cog",Vector3(-.202,-.153,.196),.272)
		var lamp:SpotLight3D=SpotLight3D.new()
		role.head.add_child(lamp)
		lamp.position=Vector3(.0,.051,.224)
		lamp.light_color=Color("ff2933")
		lamp.spot_range=4.91
		lamp.spot_angle=22.14
		lamp.light_energy=5.846
		lamp.rotation=Vector3(-.493,PI,.0)
		var ray:MeshInstance3D=g.drum(lamp,Vector3(0.,.0,-1.166),.519,2.322,"fc3131",.33,.018,36)
		ray.rotation.x=PI*.5
		var haze:=StandardMaterial3D.new()
		haze.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
		haze.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
		haze.cull_mode=BaseMaterial3D.CULL_DISABLED
		haze.albedo_color=Color(1.,.066,.032,.049)
		ray.material_override=haze
		ray.cast_shadow=0
		rays.append(lamp)
		# A wheeled runner keeps the feet planted during acceleration.
		var base:Node3D=g.group(rig)
		g.panel(base,Vector3(.0,.029,.014),Vector3(.62,.083,.529),.038,BLUE)
		role.roll=[]
		for x in [-.234,.234]:
			for z in [-.161,.171]:
				var wheel:=clockwork.put(base,"Cog",Vector3(x,.051,z),.449)
				wheel.rotation.y=PI*.5
				role.roll.append(wheel)
		g._contact(rig,Vector3(.0,-.037,.02),Vector2(.96,.866))
		# A steel return line engages the moving trolley above the gap.
		role.bridle=g.drum(g.chase,Vector3.ZERO,.017,1.,"945330",.07,1.,16)
		role.bridle.hide()
		role.pulley=clockwork.put(g.chase,"Cog",Vector3.ZERO,.715)
		role.pulley.hide()
		posse.append(role)
	if g.get("wheels")!=null and not g.wheels.is_empty():
		fair=g.wheels[0].get_parent().duplicate()
		g.chase.add_child(fair)
		fair.transform=Transform3D(Basis.IDENTITY.scaled(Vector3.ONE*1.302),Vector3(6.613,.419,-10.64))
		fair.show()

func _usher(_g,i:int,spot:Vector3,roll:float,step:float,turn:=1.238):
	var r:Dictionary=posse[i]
	r.rig.position=spot
	r.rig.rotation=Vector3(.038,-.204*i+turn,roll)
	r.body.position.y=.783+.031*absf(sin(step))
	r.body.rotation.x=.104+.077*sin(step)
	r.head.rotation.y=.273*sin(step*.42+i)
	r.key.rotation.z=step*1.38
	for j in 2:
		r.arms[j].rotation.x=sin(step+j*PI)*.467
		r.hands[j].rotation.z=cos(step*2.+j)*.233
	for clip in r.beaks:clip[0].rotation.z=clip[1]*(.201+.189*sin(step*2.4))
	for wheel in r.roll:wheel.rotate_object_local(Vector3.BACK,-.318)
	rays[i].rotation.y=PI+.263*sin(step*.443+i)

func begin(g,replay:bool):
	deploy(g)
	release_wind()
	for doll in posse:
		doll.bridle.hide()
		doll.pulley.hide()
	counter=5 if replay else 0
	hook_sound=false
	ready=false
	time=END-.294 if replay else .0
	state=3 if replay else -1
	review_count=0
	set_wheel(true)
	g.pass_city(.0,.65,1.34)
	g.thrower.position=START
	g.umi.position=Vector3(1.097,1.347,-.481)
	g.host.perform(g.umi,"idle",6.)
	g.host.perform(g.thrower,"idle",6.)
	window_time=.0
	if not replay and not g.host.journal.heard("3.loop_reveal"):
		var duration:=_caption(g,"3.loop_reveal",9.18)
		# Complete the explanation as the clasp seats. A retry skips this dolly.
		window_time=maxf(.0,duration-2.102)

	step(g,.0)

func _caption(g,id:String,cps:float)->float:
	# Keep the whole approved sentence; give this scene's unvoiced clauses
	# their own reading times instead of cutting them at the hatch.
	var line:=String(g.host.line(id))
	if line.is_empty():return .0
	var duration:=line.length()/cps
	var file:="res://voice/"+id+".ogg"
	if FileAccess.file_exists(file):
		if g.host.aside(id,duration):return g.host.voice_span(id,duration)
		return .0
	g.host.voice(id,duration,[{"text":line,"start":.0,"end":duration}],true)
	return duration

func set_wheel(value:bool):
	if is_instance_valid(fair):fair.visible=value

func _cord(_g,from:Vector3,to:Vector3):
	grip.position=to
	cable.position=(from+to)*.5
	cable.basis=Basis(Quaternion(UP,from.direction_to(to))).scaled_local(Vector3(1.,maxf(.001,from.distance_to(to)),1.))
	cable.show()
	grip.show()

func step(g,dt:float):
	if time<.923 and window_time>.0:
		var advance:=dt*.923/(.923+window_time)
		time=minf(.923,time+advance)
		if time>=.923:window_time=.0
	else:time=minf(END,time+dt)
	var look:=smoothstep(.011,1.061,time)
	var open:=smoothstep(.945,1.522,time)
	var snap:=smoothstep(1.805,2.379,time)
	var action:=smoothstep(2.007,2.289,time)
	var pull:=smoothstep(2.397,END,time)
	var stage:=0 if time<.943 else 1 if time<1.873 else 2 if time<2.398 else 3
	if stage!=state:
		state=stage
		R.mark("rail.roof.cause",[stage,time])
		match state:
			1:g.fx.sample("door_heavy",-7.45,.934,"brass-vestibule")
			2:
				g.host.perform(g.umi,"throw",.724,HAND+g.chase.global_position)
				g.fx.sample("rope",-3.3,1.137,"cable")
			3:
				g.fx.sample("lock",-.5,1.064,"brass-catch")
				if not g.host.journal.heard("3.climb_call"):_caption(g,"3.climb_call",8.641)
	parting.position.z=-open*.913
	for i in 2:
		var lead:=smoothstep(1.048+.203*i,2.268+.284*i,time)
		var phase:float=6.*time+PI*i
		var z:=lerpf(.0,(-.372 if i==0 else .421),lead)
		_usher(g,i,Vector3(lerpf(-3.241-.931*i,-.964-.947*i,lead),1.388,z),.063*sin(phase),phase)
		rays[i].light_energy=lerpf(1.44,5.611,lead)
	if time<END and time>1.282 and time>=1.282+counter*.407:
		counter+=1
		g.fx.sample("ch5_metal_chain_shell",-10.7,.918,"clockwork")
	foil.visible=time<1.96
	foil.rotation.y=-.071+.409*snap
	foil.scale.x=maxf(.026,1.-smoothstep(1.823,1.969,time))
	g.umi.visible=time>=1.95
	g.umi.rotation.y=lerpf(.967,1.571,pull)
	g.umi.position=Vector3(1.097+.277*pull,1.347,-.481)
	g.thrower.position=Vector3(lerpf(-.134,.65,snap),1.34,.021)
	g.thrower.rotation.y=lerpf(1.118,PI*.5,snap)
	if time>=2.004:
		var o:=Vector3(1.331,2.447,-.269)
		var sk:Skeleton3D=g.umi.get("sk")
		if sk and sk.find_bone("Hand.R")>=0:o=g.chase.to_local(sk.to_global(sk.get_bone_global_pose(sk.find_bone("Hand.R")).origin))
		_cord(g,o,o.lerp(HAND,clampf(action+.003,.003,1.))+UP*.217*sin(PI*action))
	else:
		cable.hide()
		grip.hide()
	var pan:=smoothstep(.754,1.617,time)
	var rush:=smoothstep(1.667,2.376,time)
	var eye:=Vector3(.844,2.507,2.313).lerp(Vector3(.446,2.31,4.45),pan).lerp(Vector3(1.148,2.91,4.226),rush)
	var aim:=Vector3(1.142,2.34,-.563).lerp(Vector3(-.881,2.182,-.051),pan).lerp(Vector3(1.488,2.807,-.173),rush)
	# The immobile Ferris wheel is a clue, not wallpaper. On longer takes
	# push into the window before pulling back to the two moving pursuers.
	var detail:=smoothstep(.024,.339,time)*(1.-smoothstep(.538,.913,time))
	if not g.reduced and detail>.0 and is_instance_valid(fair):
		eye=eye.lerp(Vector3(.864,2.471,1.342),detail)
		aim=aim.lerp(eye.lerp(fair.position+Vector3.UP*2.02,.33),detail)
	var height:=1.95+1.34*.721
	eye=eye.lerp(Vector3(2.382,height,6.92),pull)
	aim=aim.lerp(Vector3(2.382,1.34*.724+1.484,0.),pull)
	g.cam.global_position=g.chase.to_global(eye)
	g.cam.look_at(g.chase.to_global(aim))
	g.cam.fov=lerpf(46.6,56.,pan)-detail*(2.1 if g.reduced else 8.6)
	if time>=END:
		ready=true
		if not hook_sound:
			hook_sound=true
			R.mark("rail.roof.ready",[g.rx,g.ry,g.cam.fov])
			sweep(g)

func sweep(g):
	if not is_instance_valid(weather):weather=g.group(g.chase)
	weather.position=Vector3(g.rx+1.163,g.ry+1.687,2.753)
	var score=g.host.get("foley")
	if weather.get_child_count()==0 and is_instance_valid(score):score.point(weather,"wind",-14.116,1.,16.,false,"roof-wind")

func release_wind():
	if is_instance_valid(weather):weather.queue_free()
	weather=null

func launch(g):
	if not ready:return
	cable.hide()
	grip.hide()
	g.host.perform(g.umi,"leap",.727)
	g.umi.replace_part("run")
	state=4
	R.mark("rail.roof.launch",[g.rx,g.ry])

func chase(g):
	sweep(g)
	if g.rx>11.438:set_wheel(false)
	for i in 2:
		var trail:=2.982+i*1.15
		var follow:float=g.rx-trail+.255*sin(g.clock*2.26+i)
		var x:=lerpf(-.964-.947*i,follow,smoothstep(.0,.65,g.age))
		var crest:=smoothstep(2.,4.25,x)
		var bridge:=smoothstep(16.973,26.01,x)
		var height:=1.34*(1.-crest)+.54*sin(PI*crest)+2.26*bridge+1.882*sin(PI*bridge)
		height+=.867*sin(PI*smoothstep(30.819,33.16,x))
		var phase:float=g.clock*9.181+PI*i
		var pos:=Vector3(x,height+.049,(-.364 if i==0 else .417))
		_usher(g,i,pos,.062*sin(phase),phase,1.281)
		var rider:Dictionary=posse[i]
		var weight:=smoothstep(16.264,16.937,x)*(1.-smoothstep(26.,26.669,x))
		rider.bridle.visible=weight>.01
		rider.pulley.visible=weight>.01
		if weight>.01:
			var a:=pos+Vector3(-.329,.983,-.171)
			var b:=Vector3(x,8.218,-1.211)
			rider.pulley.position=b
			rider.pulley.rotation.z=-x*2.
			rider.bridle.position=(a+b)*.5
			rider.bridle.basis=Basis(Quaternion(UP,a.direction_to(b))).scaled_local(Vector3(weight,a.distance_to(b),weight))
		if i==0 and review_count<3 and x>=float(review_count)*12.:
			R.mark("rail.roof.watch",[review_count,g.rx,pos,g.cam.is_position_in_frustum(g.chase.to_global(pos+UP))])
			review_count+=1

