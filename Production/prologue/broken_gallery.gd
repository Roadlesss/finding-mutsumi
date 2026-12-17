extends "res://prologue/atelier.gd"
# The first desk row tips, the cabinet above the second lane falls to
# crouching height. A second stair allows the player to avoid the next turn.
const J=preload("res://prologue/joinery.gd")
const W="res://prologue/campus/Wish.case"
const JUMP:=45.068
const DUCK:=64.226
var school
var desks:Node3D
var gate:Node3D
var hinges:=[]
var hint:=[]
var events:=[-.1,-.1]
var vault:=false
var slide:=false
var gallery:=false
var rope:=false
var under:=false
var lit:=[]
var attic
var stand
var cleared:=false

func build(s):
	school=s
	g=school.game
	desks=group(self,Vector3(-2.097,.0,JUMP))
	gate=group(self,Vector3(-2.132,3.335,DUCK))
	for i in 3:
		var row=group(desks,Vector3((i-1)*1.286,0,.0))
		J.put(row,"Desk")
		var seat=J.put(row,"Chair",Vector3(.0,.0,.32),.271)
		seat.rotation.x=-1.33
		seat.position.y=.159
		hinges.append(row)
		var top=J.put(gate,"Locker",Vector3((i-1)*1.198,.0,.0),PI)
		top.scale=Vector3(1.236,.89,1.203)
		for side in [-.46,.46]:
			bezel(gate,Vector3((i-1)*1.196+side,.929,-.391),Vector3(.031,1.76,.052),.011,"metal/c99666")
	var slab=wall(desks,Vector3(.0,.405,.0),Vector3(3.851,.81,.692))
	slab.add_to_group("escort_dynamic")
	var hit=wall(gate,Vector3(.0,.943,.0),Vector3(3.85,1.886,.854))
	hit.add_to_group("escort_dynamic")
	bezel(gate,Vector3(0,.073,-.421),Vector3(3.722,.121,.079),.021,"metal/b99268")
	for x in [-3.834,-.429]:
		for z in [DUCK-.249,DUCK+.249]:
			beam(self,Vector3(x,3.367,z),Vector3(x,5.083,z),.017,"metal/886f5b")
	for z in [JUMP,DUCK]:
		var light0=light(self,Vector3(-2.093,1.137,z-1.039),"ffb96a",2.42,5.781)
		light0.add_to_group("task_light")
		lit.append(light0)
		for x in [-3.301,-2.112,-.868]:
			var tick=group(self,Vector3(x,.012,z-2.47))
			for sign0 in [-1.,1.]:
				var lip=bezel(tick,Vector3(.102*sign0,0,0),Vector3(.264,.017,.078),.007,"e0bb7f",.62)
				lip.rotation.y=.643*sign0 if z==JUMP else -.643*sign0
				lip.material_override.set_meta("practical",true)
	attic=group(self,Vector3(2.698,.0,0))
	_upper()
	_reset(false)

func _upper():
	# 16 risers per flight. Collision is a continuous ramp with exact landings
	# so the shared movement controller needn't step a capsule 32 times.
	var run=4.736
	var rise=2.656
	var z0=76.288
	var z1=81.024
	var z2=91.088
	var z3=95.824
	for j in range(16):
		var t=Vector3(.0,(j+1)*.166,z0+(j+.5)*.296)
		J.put(attic,"Tread",t,.0,W)
		J.put(attic,"Tread",Vector3(.0,t.y,z3-(j+.5)*.296),PI,W)
	for j in range(34):J.put(attic,"Rail",Vector3(.0,rise,z1+(j+.5)*.296),.0,W)
	var pitch=atan2(rise,run)
	for dir in [-1.,1.]:
		var start=z0 if dir<0. else z3
		var slope=wall(attic,Vector3(.0,rise*.5-.089,start-dir*run*.5),Vector3(1.836,.156,Vector2(run,rise).length()))
		slope.rotation.x=dir*pitch
		slope.add_to_group("escort_dynamic")
		for x in [-.921,.921]:
			beam(attic,Vector3(x,1.016,start),Vector3(x,rise+.991,start-dir*run),.043,"oak/673a32")
			var fence=wall(attic,Vector3(x,rise*.5+.532,start-dir*run*.5),Vector3(.118,1.048,Vector2(run,rise).length()))
			fence.rotation.x=dir*pitch
			fence.add_to_group("escort_dynamic")
	for x in [-.921,.921]:
		beam(attic,Vector3(x,rise+.99,z1),Vector3(x,rise+.99,z2),.043,"oak/673a32")
		wall(attic,Vector3(x,rise+.491,(z1+z2)*.5),Vector3(.108,.988,z2-z1)).add_to_group("escort_dynamic")
	var slab=wall(attic,Vector3(.0,rise-.084,(z1+z2)*.5),Vector3(1.826,.168,z2-z1))
	slab.add_to_group("escort_dynamic")
	bezel(attic,Vector3(.0,rise-.096,(z1+z2)*.5),Vector3(1.928,.158,z2-z1),.021,"oak/675047")
	for z in [z1+.377,z1+3.445,z2-.524]:
		for x in [-.848,.848]:
			beam(attic,Vector3(x,.0,z),Vector3(x,rise,z),.092,"metal/345751")
			wall(attic,Vector3(x,rise*.5,z),Vector3(.173,rise,.173)).add_to_group("escort_dynamic")
	# The glass follows the rake and closes the two lateral jump holes.
	var screen=preload("res://prologue/night_joinery.gd").new()
	attic.add_child(screen)
	screen.g=g
	for side in [-1.,1.]:
		var x:float=side*.921
		var stop=wall(attic,Vector3(x,2.71,(z0+z3)*.5),Vector3(.098,5.46,z3-z0))
		stop.add_to_group("escort_dynamic")
		for j in 33:
			var at:float=z0+.296+j*.592
			var ground:float=rise*clampf(minf(at-z0,z3-at)/run,.0,1.)
			var post=group(screen,Vector3(x,ground,at))
			post.rotation.y=PI*.5
			screen.glass(post,Vector3(0,1.771,0),Vector2(.594,1.96),true)
			beam(post,Vector3(-.294,.626,0),Vector3(-.294,2.786,0),.016,"metal/4f6967")
			if j>=8 and j<=24:
				var plank=bezel(post,Vector3(0,-ground*.5,0),Vector3(.593,ground+.034,.067),.016,"oak/554a3c")
				plank.material_override=preload("res://prologue/campus/pigment.gd").varnish("peel")
		for j in 16:
			for dir in [-1.,1.]:
				var at:float=(z0 if dir>0 else z3)+dir*(j+.5)*.296
				var ht:float=.166*(j+1)
				var plinth=bezel(attic,Vector3(x,ht*.5-.088,at),Vector3(.069,ht,.296),.009,"oak/503934")
				plinth.material_override=preload("res://prologue/campus/pigment.gd").varnish("maple","624c40")
	for z in [z0,z1,z2,z3]:
		var h=.933 if z in [z0,z3] else rise+.933
		var bulb=light(attic,Vector3(.0,h,z),"ffdc93",1.122,3.862)
		bulb.add_to_group("task_light")
		for x in [-.921,.921]:
			ball(attic,Vector3(x,h+.093,z),Vector3.ONE*.068,"ffd598",1.22)

func _reset(past:bool):
	events=[2.,2.] if past else [-.1,-.1]
	vault=past
	slide=past
	gallery=false
	rope=false
	cleared=false
	_pose()

func _pose():
	for j in hinges.size():
		var t=smoothstep(.013+j*.038,.49+j*.038,maxf(.0,events[0]))
		hinges[j].rotation.x=1.203*(1.-t)
		hinges[j].position.y=.487*(1.-t)
	var phase=clampf(events[1]/.574,.0,1.)
	gate.position.y=3.335-2.23*phase*phase
	gate.rotation.z=.057*(1.-phase)
	if phase>=1.:gate.position.y+=.13*absf(sin(19.*(events[1]-.574)))*exp(-8.*(events[1]-.574))

func tick(dt:float,p:Vector3):
	for id in 2:
		var z=JUMP if id==0 else DUCK
		var delta=z-p.z
		lit[id].visible=delta<12.4 and delta>-2.991
		if delta<10.72 and events[id]<.0:
			events[id]=.0
			g.sounds.point(desks if id==0 else gate,"cloth",-3.,.709,13.)
			if id==1:school.props.say("2.chase_sprint_1",2.644)
		if events[id]>=.0 and events[id]<1.79:
			events[id]+=dt
			if events[id]>=.574 and events[id]-dt<.574:
				g.sounds.point(desks if id==0 else gate,"boom",-7.,.793,16.)
				g.kick=maxf(.233,g.kick)
	_pose()
	if not vault and absf(p.z-JUMP)<.612 and p.y>2.504:
		vault=true
		g.record("escape:vault")
	if not slide and absf(p.z-DUCK)<.58 and g.low:
		slide=true
		g.record("escape:slide")
	if not gallery and p.y>4.04 and p.z>80.17 and p.z<94.59:
		gallery=true
		g.record("escape:upper")
	if p.z>97.81 and not rope:
		rope=true
		school.props.say("2.chase_sprint_2",2.663)

func cue(p:Vector3)->Array:
	var early=2.447*(1. if g.easy else school.pursuit.recovery())
	if not vault and p.z>JUMP-8.13-early and p.z<JUMP+.29:return ["2.vault","jump"]
	if not slide and p.z>DUCK-8.73-early and p.z<DUCK+.289:return ["2.slide","crouch"]
	return []

