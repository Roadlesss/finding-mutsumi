extends RefCounted
# The case is part of the same set the player can walk around. Its contents
# leave once, with Soyo, and the oak sliders seal the opening behind them.
const Art=preload("res://prologue/joinery.gd")
const Z:=-.628
const PATH:=[Vector3(-1.08,1.314,-149.027),Vector3(-.906,1.293,-151.63),Vector3(-1.272,1.293,-152.372)]
const WING:=Vector3(-1.906,1.293,-154.86)
var g
var hall:Node3D
var leaves:Array[Node3D]=[]
var case_top:Node3D
var token:Node3D
var case_light:OmniLight3D
var seal:=.0
var time:=.0
var route:=0
var started:=false
var reached:=false
var offered:=false
var handed:=false
var departing:=false
var spoken:=false
var origin:=Transform3D.IDENTITY
var destination:=Transform3D.IDENTITY
var closed:=false
var shutter_clock:=.0

func mount(deck):
	g=deck.g
	hall=deck.hall
	# The raised loggia has a much higher vault than the musicians' hall.
	# Draw both backs, including the space above the visible proscenium.
	g._wall(hall,Vector3(.0,9.836,Z+.156),Vector3(29.57,9.632,.267),2,true)
	for d in [-1.,1.]:
		g._wall(hall,Vector3(d*9.057,2.569,Z+.155),Vector3(11.112,5.138,.268),2,true)
		var door:Node3D=g.group(hall,Vector3(d*5.30,.0,Z))
		door.name="RoseDoorWest" if d<0. else "RoseDoorEast"
		leaves.append(door)
		g._wood(door,Vector3(.0,2.536,.0),Vector3(3.545,5.156,.172),"321320")
		Art.solid(door,Vector3(.0,2.536,.0),Vector3(3.545,5.156,.172))
		for span in [[1.34,1.192],[3.65,.997]]:
			var y:float=span[0]
			var half:float=span[1]
			g._wood(door,Vector3(.0,y,-.091),Vector3(3.106,half*1.952,.052),"5d2426")
			for side in [-1.,1.]:
				g._wood(door,Vector3(1.549*side,y,-.13),Vector3(.042,half*2.,.038),"b68343","metal")
				g._wood(door,Vector3(.0,y+side*half,-.13),Vector3(3.112,.042,.038),"b68343","metal")
		for side in [-1.,1.]:
			g._wood(door,Vector3(side*1.701,2.531,-.109),Vector3(.084,5.118,.064),"a8783e","metal")
		var ring:Node3D=g.ring(door,Vector3(-d*1.174,1.34,-.202),.126,.026,"efbc61",.0)
		ring.rotation.x=PI*.5
		g.oval(door,Vector3(-d*1.174,1.483,-.171),Vector3(.187,.192,.173),"c38743",.14)
		var frame:Node3D=g._art(hall,"Column",Vector3(d*3.972,.0,Z-.311),PI,.0)
		frame.scale.y=.82
		g._lamp(hall,Vector3(d*3.143,2.617,Z-1.141),"ffbc80",4.324,1.16)
	var table:Node3D=g.group(hall,Vector3(.986,.0,-1.721))
	table.name="SoyoVelvetCase"
	var stand:Node3D=g._art(table,"Stand",Vector3.ZERO,.0,.0)
	stand.scale=Vector3(.739,.923,.739)
	Art.solid(table,Vector3(0,.491,.0),Vector3(.708,.982,.708))
	var box:Node3D=g.group(table,Vector3(.0,.982,.0))
	box.rotation.y=-.473
	box.scale=Vector3.ONE*1.113
	g.carillon.cut(box,"Coffer")
	case_top=g.carillon.cut(box,"Lid",Vector3(.0,.127,-.159))
	case_top.rotation.x=1.46
	g._wood(box,Vector3(.0,.132,.0),Vector3(.467,.045,.28),"7d1327","velvet")
	case_light=g._lamp(table,Vector3(-.156,1.563,.221),"fff1bf",1.88,1.293)
	token=g.group(box)
	token.name="Gift"
	var display:Node3D=deck.prop.instantiate()
	token.add_child(display)
	display.scale*=.774
	token.rotation=Vector3(.0,-PI*.5,PI*.5)
	var bound:=AABB()
	var first:=true
	for m:MeshInstance3D in token.find_children("*","MeshInstance3D",true,false):
		var local:Transform3D=box.global_transform.affine_inverse()*m.global_transform
		var span:AABB=local*m.get_aabb()
		bound=span if first else bound.merge(span)
		first=false
	token.position=Vector3(-bound.get_center().x,.1545-bound.position.y,-bound.get_center().z)
	origin=token.global_transform

func _leaves(fraction:float):
	seal=clampf(fraction,.0,1.)
	for j in leaves.size():
		var d:float=2.*j-1.
		leaves[j].position.x=d*lerpf(5.301,1.7725,seal)

func reset(resume:bool):
	time=.0
	route=0
	started=resume
	reached=resume
	offered=resume
	handed=resume
	spoken=resume
	closed=resume
	shutter_clock=.0
	departing=resume
	token.global_transform=origin
	token.visible=not resume
	case_light.light_energy=.177 if resume else 1.293
	case_top.rotation.x=-.219 if resume else 1.46
	_leaves(1. if resume else .0)
	if resume:
		g.soyo.position=WING
		g.soyo.rotation.y=.889
		g.host.perform(g.soyo,"idle",60.,g.cam.global_position)
		g.soyo.posture="rest_day"

func escort(dt:float):
	if not g.curtain_open or g.breakout.active:return
	var age:float=g.pull_elapsed
	if age<.942:return
	var player:Vector3=g.cam.global_position
	var soyo:Node3D=g.soyo
	if not started:
		started=true
		g.soyo.posture=""
		g.host.perform(g.soyo,"run",1.791,PATH[0])
	if not reached:
		var goal:Vector3=PATH[route]
		var heading:=atan2(goal.x-soyo.position.x,goal.z-soyo.position.z)
		soyo.rotation.y=lerp_angle(soyo.rotation.y,heading,1.-exp(-dt*12.))
		soyo.position=soyo.position.move_toward(goal,dt*4.017)
		g.soyo.gaze=goal+Vector3.UP*1.172
		if soyo.position.distance_squared_to(goal)<.0029:
			route+=1
			if route>=PATH.size():
				reached=true
				g.host.perform(g.soyo,"focus",6.4,player)
	else:
		g.soyo.gaze=player
		var face:=atan2(player.x-soyo.position.x,player.z-soyo.position.z)
		soyo.rotation.y=lerp_angle(soyo.rotation.y,face,1.-exp(-dt*7.2))
	var opening:=smoothstep(1.11,2.241,age)
	case_top.rotation.x=lerpf(1.46,-.219,opening)-.061*sin(PI*opening)
	if age>1.923 and not spoken and g.pos.z< -146.881:
		spoken=true
		g._voice("5.soyo_handoff_gun",g.soyo,5.783)
	if not offered and reached and g.pos.z< -149.098 and (absf(g.pos.x)<3.74 or g.pos.z< -150.741):
		offered=true
		g.host.perform(g.soyo,"reach",.712,origin.origin)
		g.host.foley.point(token,"cloth",-7.3,1.16,7.)
	if not offered:return
	time+=dt
	# A player may wait on the threshold. Keep the same authored hands
	# in view, even if the crossing takes several more seconds.
	if handed:
		g.breakout.view.play(g,dt,.0,.0,.0)
		return
	case_light.light_energy=lerpf(1.716,.224,smoothstep(.128,.77,time))
	var flight:=smoothstep(.201,.809,time)
	# A single prop arcs from the physical cushion into the near frame,
	# then passes below the sightline before the first-person pose comes up.
	var receive:Transform3D=g.cam.global_transform*Transform3D(Basis.from_euler(Vector3(.1,-.538,.38)),Vector3(.112,-.483,-.416))
	var pose:=origin.interpolate_with(receive,flight)
	pose.origin.y+=sin(PI*flight)*.29
	token.global_transform=pose
	if time>=.809:
		handed=true
		token.hide()
		g.breakout.view.play(g,dt,.0,.0,.0)
		g.host.foley.play_cue("ch5_pistol_cock",-3.1,1.)
		if g.host.automated:print("SOYO GIFT one ",g.soyo.position," to ",g.pos)
	if handed and not departing:
		departing=true
		g.host.perform(g.soyo,"focus",.54,player)

func close(dt:float):
	if closed:return
	shutter_clock+=dt
	_leaves(smoothstep(.0,.237,shutter_clock))
	if seal>=.999:
		_leaves(1.)
		closed=true
		g.host.foley.point(leaves[0],"door_heavy",-6.3,.78,11.)
		if g.host.automated:print("OAK LATCH ",leaves[0].position," ",leaves[1].position)
