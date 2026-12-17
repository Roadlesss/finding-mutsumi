extends "res://prologue/vault_set.gd"

const BOOK=preload("res://wording.gd")
const OPEN="vault_leaf"
const RAIL="vault_spot"
const LAMP="vault_cue"
const PRINT="vault_picture"
const START:=Vector3(1.696,0.,-2.043)
const REST:=Vector3(1.696,0.,-6.451)
var door:Node3D
var backing:Node3D
var iron:Array[Node3D]=[]
var moving:Node3D
var console:Node3D
var latch:Node3D
var truck:Node3D
var cradle:Node3D
var pan:Node3D
var beam_lamp:SpotLight3D
var carrier:Node3D
var gel:StandardMaterial3D
var cone:ShaderMaterial
var wheels:Array[Node3D]=[]
var controls:Array[Node3D]=[]
var old_serial:=-1
var shuttle:=-.1
var position_on_track:=.0
var power:=.0
var warm:=.0
var clock:=.0
var aimed:=.0
var concert:=.0
var loaded:=false
var forward:=true
var streak:ShaderMaterial
var work_spots:Array=[]
var high:=false

func fit(hall):
	lot=hall
	g=hall.g
	name="PropWarehouse"
	position=Vector3(-6.,0.,lot.VAULT_Z)
	rotation.y=PI*.5
	BOOK.ready()
	door=group(self,Vector3.ZERO,"CorrugatedSteel")
	_threshold()
	chamber=group(self,Vector3.ZERO,"ThreeStoreys")
	_build()
	_wagon()
	_mixer()
	# Same instrument head geometry for the associated console test on
	# the original set. Keep the original console logic and actor hand.
	for unit in lot.cue_gels:
		work_spots.append(_lens(unit[1],unit[2].light_color,3.54,.17))
	chamber.hide()

func _threshold():
	# The sill and reveal remain in the hall's render group even when the
	# warehouse has been culled behind the closed steel gate.
	backing=box(door,Vector3(0.,1.197,-.788),Vector3(2.419,2.754,.043),INK)
	box(door,Vector3(0.,-.049,-.284),Vector3(1.865,.114,.682),INK)
	for i in 5:
		bezel(door,Vector3(0.,.013,-.108-.063*i),Vector3(1.77,.016,.028),.006,BRASS if i==4 else BRONZE)
	for side in [-1.,1.]:
		box(door,Vector3(side*.994,1.269,-.043),Vector3(.219,2.537,.316),INK)
		bezel(door,Vector3(side*1.727,1.219,-.694),Vector3(1.701,2.443,.072),.029,IVY)
		for x in [1.168,1.667,2.203]:
			bezel(door,Vector3(side*x,1.231,-.738),Vector3(.079,2.409,.062),.019,INK)
	for side in [-1.,1.]:
		# There is a real 369 mm pocket behind the front frame. Leaves
		# stop with the handles in the clear on both sides of the opening.
		bezel(door,Vector3(side*.911,1.231,.003),Vector3(.117,2.461,.356),.021,INK)
		bezel(door,Vector3(side*.911,1.231,-.709),Vector3(.117,2.461,.112),.021,INK)
		bezel(door,Vector3(side*.926,1.23,.203),Vector3(.053,2.461,.032),.007,BRASS)
		bezel(door,Vector3(side*.923,.211,.213),Vector3(.237,.422,.029),.023,BRONZE)
		for z in [-.574 if side<0 else .13]:
			bezel(door,Vector3(0.,2.466,z),Vector3(2.079,.167,.112),.037,BRASS)
		var half:=group(door,Vector3(side*.438,0.,-.417),"Gate")
		iron.append(half)
		bezel(half,Vector3(.0,1.219,.0),Vector3(.871,2.428,.096),.029,INK)
		wall(half,Vector3(.0,1.224,.0),Vector3(.868,2.438,.121))
		for face in [-1.,1.]:
			for y in [.697,1.757]:
				bezel(half,Vector3(.0,y,.061*face),Vector3(.687,.866,.046),.053,BRONZE)
				bezel(half,Vector3(.0,y,.086*face),Vector3(.642,.825,.03),.038,IVY)
				for i in 5:
					var rib:=bezel(half,Vector3(-.248+.124*i,y,.109*face),Vector3(.04,.73,.022),.015,INK)
					rib.rotation.z=side*.014
			for x in [-.375,.375]:
				bezel(half,Vector3(x,1.216,.093*face),Vector3(.022,2.259,.025),.008,BRASS)
				for j in 8:
					ball(half,Vector3(x,.171+j*.293,.113*face),Vector3(.014,.014,.008),BRASS)
			bezel(half,Vector3(.0,.117,.076*face),Vector3(.713,.163,.029),.022,BRONZE)
			for k in 4:
				var rib:=bezel(half,Vector3(-.269+.179*k,.118,.102*face),Vector3(.072,.138,.016),.009,GILT)
				rib.rotation.z=-.537
			# Handle and standoffs move with each door, outside its jamb.
			for y in [1.014,1.414]:
				beam(half,Vector3(-side*.272,y,.081*face),Vector3(-side*.272,y,.219*face),.027,BRASS)
			beam(half,Vector3(-side*.272,1.012,.215*face),Vector3(-side*.272,1.416,.215*face),.024,BRASS)
		if side>0.:
			latch=group(half,Vector3(-.272,1.199,.21),"SteelPull")
			g.hot(latch,Vector3.ZERO,.712,_open,2.924)
	bezel(door,Vector3(0.,2.45,-.191),Vector3(1.821,.107,.826),.012,INK)
	for x in [-.718,-.478,-.239,.0,.239,.478,.718]:
		ball(door,Vector3(x,2.471,.231),Vector3.ONE*.036,"ffcb82",1.346)
	# Downward task light, locked to the real entrance.
	light(door,Vector3(-.167,2.342,.647),"ffbd6e",1.291,2.54)

func _lens(head:Node3D,tint:Color,distance:float,width:float)->Array:
	var lamp:=rod(head,Vector3(.0,.0,.419),width,.012,"ffe4ac",.42)
	lamp.rotation.x=PI*.5
	var mat:StandardMaterial3D=lamp.material_override.duplicate()
	lamp.material_override=mat
	mat.albedo_color=Color("273644")
	mat.emission=tint
	var frustum:=CylinderMesh.new()
	frustum.top_radius=width+.297*distance
	frustum.bottom_radius=width*.914
	frustum.height=distance
	frustum.cap_top=false
	frustum.cap_bottom=false
	frustum.radial_segments=40
	var fog:=mesh(head,frustum,Vector3(.0,.0,.48+distance*.5),IVORY)
	fog.rotation.x=PI*.5
	var m:=ShaderMaterial.new()
	m.shader=preload("res://prologue/arc_lamp.gdshader")
	m.set_shader_parameter("tint",tint)
	m.set_shader_parameter("strength",.0)
	fog.material_override=m
	fog.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	fog.hide()
	return [mat,m,fog]

func _wagon():
	var track:=group(chamber)
	for off in [-.306,.306]:
		var x:float=START.x+off
		for v in [[.0,.062,.028],[.019,.03,.031]]:
			bezel(track,Vector3(x,v[0],-4.256),Vector3(v[1],v[2],6.646),.005,BRASS)
		for i in 17:
			bezel(track,Vector3(x,.017,-1.116-.394*i),Vector3(.141,.016,.076),.006,INK)
		for z in [-.997,-7.439]:
			bezel(track,Vector3(x,.081,z),Vector3(.119,.16,.172),.023,BRONZE)
	batch(track)
	truck=group(chamber,START,"LampTruck")
	truck.rotation.y=PI*.5
	carrier=group(truck,Vector3.UP*.032,"DollyFrame")
	lot._set_piece(carrier,"Dolly")
	wall(carrier,Vector3(.0,.601,.0),Vector3(1.542,1.198,.788))
	for i in 4:
		var x:=.603 if i%2 else -.603
		var z:=.306 if i<2 else -.306
		wheels.append(lot._set_piece(carrier,"Wheel"+str(i),Vector3(x,.077,z)))
		rod(carrier,Vector3(x,.196,z),.024,.168,BRONZE)
	pool(truck,Vector3(.0,.007,.0),Vector2(1.026,.469),.816)
	for v in [[.41,.337,.081],[.643,.103,.486],[.936,.087,.422],[1.213,.065,.46],[1.495,.087,.149]]:
		rod(carrier,Vector3(.081,v[0],0.),v[1],v[2],BRASS if v[1]<.088 else INK)
	# The original trolley carries its own grip. Point to its crossbar.
	for d in [-1.,1.]:
		beam(carrier,Vector3(.311,.345,d*.15),Vector3(.081,.707,d*.081),.017,BRASS)
	for h in [.506,.822,1.099,1.383]:
		rod(carrier,Vector3(.081,h,.0),.108,.035,BRASS)
	light(truck,Vector3(.284,1.285,-.558),"f3bd85",.647,2.039)
	cradle=group(truck,Vector3(.081,1.953,.0),"Yoke")
	lot._set_piece(cradle,"Fork")
	pan=lot._set_piece(cradle,"KeyLight")
	beam_lamp=SpotLight3D.new()
	pan.add_child(beam_lamp)
	beam_lamp.position.z=.533
	beam_lamp.rotation.y=PI
	beam_lamp.light_color=Color("ffcd7e")
	beam_lamp.spot_angle=14.126
	beam_lamp.spot_angle_attenuation=.896
	beam_lamp.spot_range=21.134
	beam_lamp.light_cull_mask=(1<<19)-1
	beam_lamp.light_size=.157
	var optics:=_lens(pan,Color("ffcd77"),13.194,.167)
	gel=optics[0]
	cone=optics[1]
	moving=optics[2]
	g.hot(truck,Vector3(-.612,.993,.0),.748,_roll,2.631)

func _mixer():
	console=lot._set_piece(chamber,"Console",Vector3(.0,.009,-7.761))
	wall(console,Vector3(.0,.471,.0),Vector3(1.486,.954,.736))
	for j in 4:
		var control:Node3D=lot._set_piece(console,"CueFader",Vector3(-.448+j*.064,.926,.177))
		controls.append(control)
	pool(console,Vector3(.0,.001,.0),Vector2(1.167,.762))
	for side in [-1.,1.]:
		beam(console,Vector3(side*.539,.91,-.196),Vector3(side*.539,1.279,-.196),.026,INK)
		beam(console,Vector3(side*.539,1.279,-.196),Vector3(side*.539,1.315,-.049),.021,BRASS)
		rod(console,Vector3(side*.539,1.292,-.049),.075,.073,BRONZE,.0,.672)
		rod(console,Vector3(side*.539,1.252,-.049),.061,.012,"ffb652",1.569)
	light(console,Vector3(.032,1.218,-.057),"ffbe81",.379,1.03)
	g.hot(console,Vector3(-.344,.949,.133),.647,_test_lights,2.558)

func _mark(k:String,active:=true):
	if active:g.flags[k]=true
	else:g.flags.erase(k)
	g.record(k)
	g.request_save()

func _open():
	if g.flags.has(OPEN):return
	_mark(OPEN)
	lot.q.talent.use("Latch",latch.global_position,.694)
	g.sounds.point(latch,"door",-12.8,.764,9.3)

func _roll():
	if absf(shuttle-float(g.flags.has(RAIL)))>.003:return
	forward=not g.flags.has(RAIL)
	_mark(RAIL,forward)
	lot.q.talent.use("Dolly",truck.to_global(Vector3(-.844,1.115,.0)),.637)
	g.sounds.point(truck,"roll",-8.7,.874,11.43)

func _test_lights():
	if absf(power-float(g.flags.has(LAMP)))>.008:return
	_mark(LAMP,not g.flags.has(LAMP))
	lot.q.talent.use("Cue",controls[1].global_position,.608)
	g.sounds.point(console,"lock",-9.9,.897,7.5)

func _restore():
	loaded=true
	position_on_track=float(g.flags.has(OPEN))
	shuttle=float(g.flags.has(RAIL))
	power=float(g.flags.has(LAMP))
	warm=shuttle*power
	concert=float(g.flags.has(PRINT))
	old_serial=g.journal._album.serial

func _drive(dt:float,at:Vector3):
	var to_value:=float(g.flags.has(RAIL))
	var next:=move_toward(shuttle,to_value,dt*.481)
	var new_pos:=START.lerp(REST,smoothstep(.0,1.,next))
	var on_track:=absf(at.x-START.x)<.724 and at.y<1.271 and absf(at.z-new_pos.z)<1.133
	if on_track and absf(at.z-new_pos.z)<absf(at.z-truck.position.z):
		next=shuttle
		new_pos=truck.position
	shuttle=next
	truck.position=new_pos
	for w in wheels:w.rotation.z=(new_pos.z-START.z)/.077
	# The shaft tilts as a follower on the rail reaches the recessed stop.
	var target:=Vector3(4.81,-2.383,-19.766).lerp(MOON,smoothstep(.0,1.,shuttle))
	var d:Vector3=target-truck.position
	cradle.rotation.y=atan2(d.x,d.z)-truck.rotation.y
	pan.rotation.x=-atan2(d.y-cradle.position.y,Vector2(d.x,d.z).length())
	power=move_toward(power,float(g.flags.has(LAMP)),dt*2.72)
	var on:=smoothstep(.394,.729,power)
	beam_lamp.light_energy=on*9.74
	gel.emission_energy_multiplier=.065+on*3.149
	moving.visible=on>.01
	cone.set_shader_parameter("strength",on*.177)
	warm=move_toward(warm,shuttle*on,dt*1.467)
	for i in controls.size():
		controls[i].position.z=.211-.126*power*(.77+.229*sin(i*1.467))
		controls[i].position.y=.926+(.211-controls[i].position.z)*.041
	var alive:bool=warm>.927 or g.flags.has(PRINT)
	daylight.visible=alive
	rim.emission_energy_multiplier=.414+warm*2.353+concert*.636
	stars.visible=concert>.0
	stars.position.y=lerpf(3.94,.0,smoothstep(.0,1.,concert))
	stars.rotation.y=.017*sin(clock*.413)+.154*(1.-concert)

func _observe(dt:float,at:Vector3):
	high=at.y>2.73 and at.z< -9.344 and absf(at.x+.234)<.924
	var exposed:bool=high and warm>.92 and not g.flags.has(PRINT) and glance(to_global(MOON),.817,14.178)
	aimed=.189 if exposed else maxf(.0,aimed-dt)
	var serial:int=g.journal._album.serial
	# Free shots (F) and viewfinder releases both commit through this roll.
	if serial>old_serial and aimed>.0 and high and not g.flags.has(PRINT):
		_mark(PRINT)
		aimed=.0
		g.sounds.point(stars,"chime",-9.,1.083,26.397)
		concert=.002
	old_serial=serial
	if g.flags.has(PRINT):concert=move_toward(concert,1.,dt*.576)

func advance(dt:float,p:Vector3):
	clock+=dt
	var x:=smoothstep(.033,.121,lot.show_time)
	for system in work_spots:
		system[0].emission_energy_multiplier=.258+x*2.916
		system[2].visible=x>.001
		if x>.001:system[1].set_shader_parameter("strength",x*.108)
	if not loaded:_restore()
	var active:bool=g.flags.has(OPEN)
	latch.set_meta("spent",active)
	backing.visible=not active
	if not active:return
	position_on_track=move_toward(position_on_track,1.,dt*1.013)
	for i in 2:iron[i].position.x=(-1. if i==0 else 1.)*(.438+.649*smoothstep(.141,1.,position_on_track))
	var at:=to_local(p)
	var seen:=at.z<2.636
	if not seen and at.z<12.798:
		for side in [-.996,.0,.996]:
			for top in [.041,1.203,2.477]:
				if g.cam.is_position_in_frustum(to_global(Vector3(side,top,-.116))):
					seen=true
					break
			if seen:break
	if chamber.visible!=seen:
		chamber.visible=seen
		if seen:
			# The studio sets the pass count and room fog after construction.
			# Restore the narrow shaft scattering only on this wing.
			beam_lamp.light_volumetric_fog_energy=1.27
			for k in lamps:k.light_volumetric_fog_energy=.781
	if seen or absf(shuttle-float(g.flags.has(RAIL)))>.001:
		_drive(dt,at)
		_observe(dt,at)
	else:
		high=false
		aimed=.0
		old_serial=g.journal._album.serial

func _has(id:String)->bool:
	return BOOK._bank.has(id) or BOOK._body.has(id)

func prompt()->String:
	if g.target>=0 and g.target<g.targets.size():
		var item:Node3D=g.targets[g.target][0]
		if item==latch:return "key.1.prop_door|action" if _has("key.1.prop_door") else "u54cba1ab8b|action"
		if item==truck:return "key.1.dolly|action"
		if item==console:return "key.1.mixer|action"
	if aimed>.0:return "key.1.shutter|photo"
	return ""

func goal()->String:
	if high and warm>.92 and not g.flags.has(PRINT) and _has("1.depth_stage"):return "1.depth_stage"
	return ""
