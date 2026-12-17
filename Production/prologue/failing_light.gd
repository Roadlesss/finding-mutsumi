extends RefCounted

# Three practical tubes and two adjacent lockers stay in world space on both
# sides of the blackout. The inspector approaches on the ordinary nav mesh.
const Art=preload("res://prologue/joinery.gd")
const WORD=preload("res://wording.gd")
const TUBES=[Vector3(-10.26,5.694,12.64),Vector3(-16.59,5.694,9.86),Vector3(-22.77,5.694,7.52)]
const NEIGHBOUR=Vector3(-24.563,1.80,6.695)
const OUTSIDE=Vector3(-23.538,1.82,6.54)
const INSIDE=Vector3(-24.632,1.907,6.688)
var q
var g
var s
var buzz:=-1.
var front:=-1.
var returning:=-1.
var count:=0
var hiding:=false
var neighbour:Node3D
var hatch:Node3D
var stripe:OmniLight3D
var ember:StandardMaterial3D
var sparks:Array=[]
var door_angle:=-.262
var daylight:=1.
var alarm_start:=Vector3.ZERO
var red:Node3D
var hint_done:=false

func fit(scene):
	q=scene
	g=q.g
	s=q.s
	neighbour=q.group(q,NEIGHBOUR,"MusicCoats")
	neighbour.rotation.y=PI
	Art.put(neighbour,"Locker")
	q.wall(neighbour,Vector3(.0,1.083,.0),Vector3(.971,2.185,1.069))
	hatch=q.group(neighbour,Vector3(-.494,.0,-.466),"TomoriGrille")
	Art.put(hatch,"Louver")
	hatch.rotation.y=-1.374
	for i in TUBES.size():
		var lamp:Node3D=q.group(q,TUBES[i],"Pendant"+str(i))
		lamp.rotation.y=(.5 if i==2 else .0)*PI
		Art.put(lamp,"Fluorescent")
		var tube:MeshInstance3D=Art.put(lamp,"Tube")
		var m:=StandardMaterial3D.new()
		m.emission_enabled=true
		m.emission=Color("c7f6ff")
		m.emission_energy_multiplier=1.6
		m.albedo_color=Color("ccddde")
		tube.material_override=m
		tube.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		for z in [-.424,.424]:
			q.beam(lamp,Vector3(.0,.036,z),Vector3(.0,3.312,z),.008,"metal/4a4d4c")
		var pool:OmniLight3D=q.light(lamp,Vector3(.0,-.19,.0),"c4edfa",.529,5.98)
		pool.light_cull_mask&=~(1<<11)
		sparks.append([lamp,m,pool])
	red=q.group(q,Vector3(-24.139,4.078,7.919),"BatteryLamp")
	q.bezel(red,Vector3.ZERO,Vector3(.134,.079,.542),.018,"metal/34322d")
	var lens:MeshInstance3D=q.bezel(red,Vector3(.068,.0,.0),Vector3(.052,.052,.473),.018,"78271e")
	ember=StandardMaterial3D.new()
	ember.albedo_color=Color("823019")
	ember.emission_enabled=true
	ember.emission=Color("ff3d21")
	ember.emission_energy_multiplier=.0
	lens.material_override=ember
	stripe=q.light(red,Vector3(.286,-.133,.0),"fa4728",.0,3.536)
	stripe.light_cull_mask&=~(1<<11)

func warn():
	if buzz>=.0:return
	buzz=.0
	daylight=s.sun.light_energy
	g.record("school:phase-loss")

func advance(dt:float):
	if buzz<.0:return
	buzz+=dt
	if count<3 and buzz>.437*count:
		var kit:Array=sparks[count]
		kit[1].emission_energy_multiplier=.0
		kit[1].albedo_color=Color("3a4246")
		kit[2].light_energy=.0
		g.sounds.point(kit[0],"electric",-5.3,.91+.066*count,27.)
		g.record("tube:out:"+str(count))
		s.company.turn_to_sound(kit[0].global_position,true)
		if count==1:g.sounds.point(sparks[0][0],"door_creak_horror",-4.3,.88,32.)
		if count==2:
			ember.emission_energy_multiplier=2.76
			stripe.light_energy=1.083
			g.sounds.point(sparks[0][0],"step3",-2.,.58,29.)
		count+=1
	# Darken once, in response to the successive breakers; no strobe.
	var loss:=smoothstep(.07,1.312,buzz)
	s.sun.light_energy=daylight*(1.-.981*loss)
	g.env.ambient_light_energy=lerpf(.73,.086,loss)
	g.env.tonemap_exposure=lerpf(1.221,.809,loss)
	g.env.fog_light_energy=lerpf(.876,.041,loss)
	if buzz<1.318:return
	buzz=-1.
	if g.host:g.host.insert_film("A2-01",q._outage)
	else:q._outage()

func dark():
	q.brass.show()
	count=3
	for kit in sparks:
		kit[1].emission_energy_multiplier=.0
		kit[1].albedo_color=Color("3a4246")
		kit[2].hide()
	ember.emission_energy_multiplier=2.76
	stripe.light_energy=.653
	reset()

func reset():
	front=-1.
	returning=-1.
	hiding=false
	buzz=-1.
	hint_done=false
	hatch.rotation.y=-1.367
	if q.blackout:hatch.rotation.y=-.102

func begin():
	front=.0
	alarm_start=s.company.root.global_position
	hatch.rotation.y=-1.414
	s.company.support.get_child(0).set_deferred("disabled",true)
	s.company.turn_to_sound(sparks[0][0].global_position,true)
	g.sounds.point(sparks[0][0],"door_heavy",-2.3,.827,29.)
	g.record("tomori:hide-start")

func _hinge(from:float,to:float,t:float):
	hatch.rotation.y=lerpf(from,to,t)

func accompany(dt:float)->bool:
	if front<.0:return false
	var a=s.pursuit
	var girl=s.company
	var old:Vector3=girl.root.global_position
	front+=dt
	# The first step clears the jamb. Back in along the middle of the opening
	# with the music tin held against the chest, then pull the grille shut.
	var lean:=smoothstep(.11,.527,front)
	var step:=smoothstep(.486,1.095,front)
	girl.root.global_position=alarm_start.lerp(OUTSIDE,lean).lerp(INSIDE,step)
	_hinge(-1.414,-.126,smoothstep(1.153,1.743,front))
	if front>=1.053 and front-dt<1.053:
		girl.nod=1.
		girl.turn_to_sound(g.cam.global_position)
		g.sounds.point(hatch,"door",-12.6,.911,7.7)
	if front>=1.69 and not hiding:
		hiding=true
		g.record("tomori:inside")
	if front>1.274 and not hint_done and not (g.host and g.host.signs.speaking("2.black")):
		hint_done=true
		q.coughed=true
		if not q.locker_active:s.props.say("2.locker_hush" if WORD._bank.has("2.locker_hush") else "2.hush",2.53)
	var leave:bool=not a.initial_protected and s.shadow.global_position.distance_to(NEIGHBOUR)>4.959
	if returning<.0 and (leave or a.state==a.Mode.CHASE or a.state==a.Mode.STUN) and front>1.94 and (not q.locker_active or q.hinge.exiting):
		returning=.0
		g.sounds.point(hatch,"door",-16.,.796,8.)
	if returning>=.0:
		returning+=dt
		_hinge(-.126,-1.422,smoothstep(.0,.392,returning))
		girl.root.global_position=INSIDE.lerp(OUTSIDE,smoothstep(.404,1.131,returning))
		if returning>=1.134:
			hiding=false
			front=-1.
			a.engaged=true
			a.following=true
			a.lead_count+=1
			a.dash_path.clear()
			a.move_after=.0
			girl.nod=.872
			g.record("tomori:rejoin")
	girl.root.rotation.y=lerp_angle(girl.root.rotation.y,PI*.5-.068,1.-exp(-dt*8.1))
	var velocity:=old.distance_to(girl.root.global_position)/maxf(.00001,dt)
	girl.tick(dt,true,.857 if returning<.0 else .323,velocity)
	return true
