extends RefCounted
const FLEET=preload("res://episodes/orbit/fleet.gd")
const MOUTH:=Vector3(0.,.619,1.752)
const ROOT:=Vector3(0.,.621,.871)
var hardware:Node3D
var berth:Node3D
var flag:Node3D
var doors:Array[Node3D]=[]
var entrance:OmniLight3D
var original:Transform3D
var transfer:=.0
var traverse:=.0
var engines:Array[Node3D]=[]
var nav:Array[MeshInstance3D]=[]
var wings:Array[Node3D]=[]
var shutters:Array[Node3D]=[]
var beacon:Array[MeshInstance3D]=[]
var gauge:Array[MeshInstance3D]=[]
var reactor:Node3D
var observer:Node3D
var emitter:Node3D
var relay:Node3D
var withdraw:=.0
var status:=0
var aim:=0.
var arc:=0.
var thrust:=0.
var aperture:=0.
var broadside:=.183
var flare:Array[float]=[0.,0.]
var glares:Array[OmniLight3D]=[]
var furnace:OmniLight3D
var crown:OmniLight3D
var extinct:=false
var strike:MeshInstance3D
var trace:ShaderMaterial
var reflection_side:=-1

func point()->Vector3:
	return berth.to_global(MOUTH)

func mount(g):
	hardware=g.group(g.rig,Vector3.UP*1.453)
	g.spine=hardware
	berth=g.group(hardware)
	berth.rotation.y=broadside
	berth.position=ROOT-berth.basis*MOUTH
	FLEET.make(berth,"Bastion")
	# One rigid kilometre-long silhouette. The forward gate remains independent
	# from the close-range encounter and the later chase.
	flag=g.group(g.arena,Vector3(-10.64,4.51,-55.08))
	flag.rotation=Vector3(.042,-.714,-.126)
	flag.scale=Vector3(1.374,1.132,1.292)
	original=flag.transform
	FLEET.make(flag,"Meridian")
	FLEET.make(flag,"Dreadnought")
	for leaf in ["GateL","GateR"]:doors.append(FLEET.make(flag,leaf))
	entrance=g.lamp(flag,Vector3(-1.67,1.37,14.72),"ff7432",22.381,4.735)
	entrance.light_specular=.788
	observer=g.group(berth,Vector3(0.,1.55,-.874))
	reactor=FLEET.make(berth,"Reactor")
	furnace=g.lamp(berth,Vector3(0,.448,2.293),"ff4d11",4.29,2.349)
	crown=g.lamp(berth,Vector3(1.348,3.24,-1.137),"85d3ff",8.63,2.478)
	furnace.light_specular=.792
	furnace.light_volumetric_fog_energy=2.619
	crown.light_specular=.311
	for j in 7:
		var i:=j-3
		var origin:=Vector3(i*1.651,1.132-absi(i)*.096,-12.099+absi(i)*.211-(1.24 if j%2 else .883))
		var jet:=FLEET.make(flag,"Ion",origin*8.64)
		for unit in jet.get_children():
			var exhaust:=ShaderMaterial.new()
			exhaust.shader=preload("res://episodes/orbit/plume.gdshader")
			var size:float=unit.mesh.get_aabb().size.x
			exhaust.set_shader_parameter("layer",clampf((1.-size)*1.82,0.,1.))
			unit.material_override=exhaust
		engines.append(jet)
	for j in 2:
		var side:=j*2.-1.
		shutters.append(FLEET.make(berth,["ShutterL","ShutterR"][j]))
		var wing:=FLEET.make(hardware,"Lance",Vector3(3.28*side,1.076,-1.347),Vector3.ONE*.84)
		wings.append(wing)
		var core:=FLEET.make(wing,"Luminous",Vector3(0,.124,1.286),Vector3(1.499,.418,.489))
		nav.append(core.get_child(0))


		var flare_light:OmniLight3D=g.lamp(wing,Vector3(0,.076,1.542),g.HOT,2.647,.451)
		glares.append(flare_light)
		for k in 5:
			var h:=FLEET.make(berth,"Strip",Vector3(side*(.134+k*.141),1.203,1.962-k*.119))
			h.rotation.y=side*.786
			beacon.append(h.get_child(0))
		for k in 3:
			var h:=FLEET.make(shutters[j],"Strip",Vector3(side*.24,.139+.36*k,1.938),Vector3(1.376,.932,.761))
			gauge.append(h.get_child(0))
	relay=FLEET.make(g.rig,"Broadcast",Vector3(0,1.071,0),Vector3.ONE*1.31)
	relay.hide()
	emitter=FLEET.make(g.rig,"Tractor",Vector3(0,.368,.691))
	emitter.hide()
	strike=MeshInstance3D.new()
	strike.mesh=QuadMesh.new()
	(strike.mesh as QuadMesh).size=Vector2.ONE
	trace=ShaderMaterial.new()
	trace.shader=preload("res://episodes/orbit/redline.gdshader")
	strike.material_override=trace
	strike.cast_shadow=0
	g.arena.add_child(strike)
	strike.hide()

func contact(g,end:Vector3,t:float):
	if not is_instance_valid(strike):return
	if t>=.962 or extinct or reflection_side<0:
		strike.hide()
		return
	strike.show()
	var origin:=nav[reflection_side].global_position
	var d:=origin.direction_to(end)
	var axis:Vector3=g.cam.global_basis.z.cross(d).normalized()
	if axis.length_squared()<.53:axis=Vector3.UP
	var pose:=Basis(d*origin.distance_to(end),axis*.533,d.cross(axis))
	strike.global_transform=Transform3D(pose,(origin+end)*.5)
	trace.set_shader_parameter("elapsed",t)

func rest():
	extinct=true
	strike.hide()
	for n in engines:n.hide()
	for lamp in glares+[crown,furnace]:lamp.light_energy=0.
	emitter.hide()
	relay.hide()
	for n in wings:
		n.position=Vector3(2.89*signf(n.position.x),.72,-4.431)
		n.rotation.z=-.249*signf(n.position.x)
	for m in hardware.find_children("*","MeshInstance3D",true,false):
		if m.material_override is StandardMaterial3D and m.material_override.emission_enabled:
			var dark=m.material_override.duplicate()
			dark.emission_enabled=false
			dark.albedo_color=Color("2c354f")
			m.material_override=dark

func _animation(g,dt:float):
	status=g.phase
	var flying:bool=g.action_name=="advance"
	var active:bool=g.action_name in ["rush","rush_live"]
	var sweep:bool=g.action_name in ["coil_arm","coil","constellation"]
	var spike:bool=g.action_name in ["hammer","smash","sweep"]
	var overheat:bool=g.action_name in ["finish","down","reel"]
	var rise:float=clampf(g.attack_age/maxf(g.attack_limit,.001),0.,1.)
	var burst:bool=g.action_name in ["flick","arc","slam","smash"]
	aim=move_toward(aim,1. if active else 0.,dt*6.23)
	arc=move_toward(arc,1. if sweep else 0.,dt*8.34)
	thrust=move_toward(thrust,1. if flying or g.rig.position.y>1.42 else .0,dt*2.49)
	var closing:float=1.-smoothstep(2.43,6.841,g._gap())
	var yaw:=.154-.113*closing+.085*cos(g.clock*.671)-.044*aim+.09*thrust
	if overheat:yaw=.131
	if g.action_name=="constellation":yaw=.246
	broadside=lerpf(broadside,yaw,1.-exp(-dt*3.74))
	berth.rotation.y=broadside
	berth.position=ROOT-berth.basis*MOUTH
	# A relay stays over the emitter while the boarding gate moves away from
	# the overhead flight path. Keep the entire playable disc visible.
	withdraw=move_toward(withdraw,1. if g.action_name=="constellation" else 0.,dt*(.881 if g.action_name=="constellation" else .965))
	var out:=smoothstep(0.,1.,withdraw)
	if out>0.:
		var route:Vector3=-g.orbit_dir*21.624+Vector3.UP*2.64
		berth.position+=hardware.global_basis.inverse()*route*out
	relay.visible=out>.014
	relay.position.y=1.273+.139*sin(g.clock*1.44)
	relay.rotation.y=g.clock*1.548
	relay.scale=Vector3.ONE*maxf(.01,smoothstep(.047,.47,out)*1.182)
	var open:=1. if overheat else (.813 if flying else (.597 if burst or sweep else .044))
	if g.action_name=="constellation":open=.351
	aperture=move_toward(aperture,open,dt*(3.981 if overheat else 1.941))
	# The flagship sweeps past the exposed port side during the opening
	# interception, then banks into the flight lane beyond the dry dock.
	var veer:bool=(g.phase==0 and g.action_name in ["snag","handoff"]) or (g.phase==1 and g.action_name!="advance" and g.wounds<17. and g.circuit<3)
	var pylon:float=1.673 if veer else .0
	var need:=clampf((pylon-transfer)*2.11,-.284,.486)
	traverse=move_toward(traverse,need,dt*.818)
	transfer+=dt*traverse
	var offset:=Vector3(sin(g.clock*.094)*1.714,.581*cos(g.clock*.16),sin(g.clock*.12)*1.477)
	flag.position=(original.origin+offset).rotated(Vector3.UP,transfer)
	flag.basis=original.basis.rotated(Vector3.UP,transfer+sin(g.clock*.111)*.024)

	entrance.light_energy=(3.06+aperture*9.283)*(1.+.123*cos(g.clock*31.))
	furnace.light_energy=(.358+aperture*6.672)*(1.+.067*sin(g.clock*39.81))
	for j in 2:
		var side:=j*2.-1.
		var exposed:=smoothstep(.012,1.,aperture)
		doors[j].position=Vector3(7.831*side,-.423,-2.718)*exposed
		shutters[j].position=Vector3(side*.841*exposed,-.181*exposed,-.451*exposed)
		shutters[j].rotation.z=-side*.137*exposed
	for j in engines.size():
		var unit:=engines[j]
		var pulse:=.473+.169*aim+.584*thrust+.067*sin(g.clock*27.+j)
		unit.scale=Vector3(.914,.914,maxf(.197,pulse))*8.64
	emitter.visible=arc>.012 and withdraw<.217
	emitter.rotation.y=g.cord.rotation.y if g.cord.visible else g.clock*2.684
	for j in 2:
		var side:=j*2.-1.
		var firing:bool=spike and (j==g.arm_side or g.action_name=="smash")
		var wing:=wings[j]
		var lift:float=sin(g.clock*1.879+j*PI*.227)*.199
		flare[j]=move_toward(flare[j],1. if firing else 0.,dt*(9.5 if firing else 1.8))
		var cock:=smoothstep(.04,.55,rise)*flare[j]
		var dive:=smoothstep(.64,.985,rise)*flare[j]
		var anchor:=berth.to_global(Vector3(2.613*side,.885,-1.161))
		var location:=hardware.to_local(anchor)
		var factor:float=clampf(.526+flare[j]*.479+arc*.316+closing*.169-aim*.508+thrust*.229,0.,1.)
		var deployed:=Vector3(side*(3.833+.774*arc+.201*thrust+.42*cock-.95*dive),1.278+lift-.961*arc+1.65*cock-2.15*dive,-.842-.55*cock+1.45*dive)
		if overheat:deployed.y=.67
		var focus:Vector3=location.lerp(deployed,factor*(1.-out))
		var blend:=1.-exp(-dt*11.214)
		wing.position=wing.position.lerp(focus,blend)
		var angular:=Vector3(.106-.38*cock+.78*dive,broadside*(1.-factor)-side*(.19+.297*flare[j]),side*(.132-.443*flare[j]-.376*arc))
		var orientation:=Basis.from_euler(angular)
		if firing and g.hotspot.visible:
			var dir:=wing.global_position.direction_to(g.hotspot.global_position)
			if absf(dir.y)<.961:
				var local:Basis=hardware.global_basis.inverse()*Basis.looking_at(dir,Vector3.UP,true)
				orientation=orientation.slerp(local,.28+.72*dive)
		wing.quaternion=wing.quaternion.slerp(orientation.get_rotation_quaternion(),blend)
		var peak_flash:float=smoothstep(.60,.86,rise)
		nav[j].material_override=g.mat(g.MILK if peak_flash>.55 else g.HOT,3.8 if peak_flash>.55 else 2.6) if firing else g.mat(g.GLOW,.763)
		glares[j].light_energy=(4.8+5.2*peak_flash)*smoothstep(.04,.85,rise) if firing else .071


func set_cues(g,dt:float):
	if extinct:return
	_animation(g,dt)
	var disabled:bool=g.action_name=="down"
	var tint=g.AZURE if g.phase<=1 else (g.SAND if g.phase==2 else g.HOT)
	if disabled:tint=g.MILK
	for j in beacon.size():beacon[j].material_override=g.mat(tint,1.73) if j<ceili((100.-g.wounds)*.1) else g.mat(g.VOID)
	for j in gauge.size():gauge[j].material_override=g.mat(g.MILK,1.93) if disabled or j<roundi(g.poise*.06) else g.mat(g.TEAL,.25)

