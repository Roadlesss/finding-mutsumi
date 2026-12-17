extends "res://episodes/wheat/splices.gd"
# The transfer happens on an old production buggy, moving +X. Its axles pivot
# separately from the body so that roll, brake dive and the occupants agree.
const SCARLET:="b03846"
const ENAMEL:="f0b858"
const JET:="1d2342"
const FOIL:="9bced0"
const SPRAY:="fbefcd"
const SKY_RIBBON:="74c5cb"
var drift=preload("drift.gd").new()
var runway:Node3D
var buggy:Node3D
var frame:Node3D
var wheels:Array[Node3D]=[]
var lamps:Array[Node3D]=[]
var ribbons:Array[Node3D]=[]
var steer:Node3D
var flywheel:Node3D
var safety:Node3D
var haul:Node3D
var pendulum:Node3D
var slope:Node3D
var catches:Array[Node3D]=[]
var line_marks:Array[Node3D]=[]
var landing_lights:Array=[]
var choke:Array[Node3D]=[]
var current_cone:Node3D
var underbody:Node3D
var sun_track:Node3D
var city_panels:Node3D
var stage_cranes:Node3D
var west_set:Node3D
var horizon:Node3D
var hand_board:Node3D
var spoke:Node3D
var caudal:Node3D
var sailcloth:Node3D
var stitching=preload("fittings.gd").new()
var catch_mark:Node3D


func _coach():
	buggy=group(runway)
	frame=group(buggy)
	underbody=group(runway)
	soft(underbody,Vector3.ZERO,Vector2(4.71,2.31))
	coast.place(frame,"Courier")
	wheels.clear()
	lamps.clear()
	ribbons.clear()
	for q in [-1.,1.]:
		for f in [-1.,1.]:
			var axle:=group(buggy,V(f*1.335,.393,q*.947))
			wheels.append(coast.place(axle,"Wheel"))
		lamps.append(coast.place(frame,"RearLight",V(-2.121,.731,.719*q)))
		for j in 3:
			ribbons.append(coast.place(frame,["Tailbarley","Tailscarf","Tailbottle"][j],V(-1.939,.908+.061*j,.904*q)))
	steer=coast.place(frame,"Steering",V(.641,1.233,.419))
	steer.rotation.z=1.04
	spoke=coast.place(frame,"sea/Porpoise",V(-1.752,1.773,-.041),1.348)
	caudal=coast.place(spoke,"sea/Flukes",V(-.618,-.083,0.))
	sailcloth=group(frame,V(-1.798,1.139,.0))
	stitching.sail(sailcloth)
	for q in [-1.,1.]:
		filament(sailcloth,V(-.215,.0,.849*q),V(-.276,1.758,1.114*q),.019,GLOW,.561)
	sailcloth.hide()
	hand_board=group(frame,V(-.372,1.303,.421))
	flywheel=_small_board(hand_board,Vector3.ZERO)
	hand_board.scale=Vector3.ONE*.574
	hand_board.rotation=Vector3(.034,1.386,.044)

func _barricade(x:float,slot:int,walls:Array):
	var gate:=group(runway,V(x,0,0))
	choke.append(gate)
	for wall in walls:
		var len0:float=wall.y-wall.x
		var z:float=(wall.x+wall.y)*.5
		coast.place(gate,"Barricade",V(.134,.0,z),-PI*.5,V(len0/4.216,1.,1.))
	for q in [-1.,1.]:
		if (slot==0 and q<0.) or (slot==1 and q>0.):continue
		coast.place(gate,"Aperture",V(0,0,3.206*q),-PI*.5,V(.972,1.173,1.))
		for i in 5:
			coast.place(gate,"Hop",V(-2.177-2.355*i,.0,3.206*q),-PI*.5,Vector3.ONE*.829)

func _road_deck():
	choke.clear()
	var path:=group(runway)
	for seg in 18:
		var x:=-110.+seg*6.
		coast.place(path,"Guard",V(x,0.,0.))
		if seg%3==1:coast.place(path,"Beam",V(x,0.,0.))
		for s in [-1.,1.]:
			if s<0. and (seg in [3,4,5] or seg>=12):continue
			for j in 3:coast.place(path,"Rail",V(x-2.+2.*j,0.,s*5.796),.0,V(1.1,1.,1.))
			if seg%3==0 and seg<15:
				coast.place(path,"PublicLight",V(x,0.,s*5.811),PI*.5*s,Vector3.ONE*1.306)
				coast.place(path,"Pennant",V(x,4.42,s*5.447),PI*.5*s,Vector3.ONE*2.116)
	_barricade(-80.,0,[Vector2(-5.7,.819)])
	_barricade(-52.,1,[Vector2(-.819,5.7)])
	_barricade(-27.,2,[Vector2(-1.18,1.18)])

func _rotary_set(i:int,y:float):
	var m:=group(runway,V(11.,y,0))
	catches.append(m)
	match i:
		0:
			for j in 2:
				for k in 2:
					coast.place(m,"school/Desk",V((j-.5)*4.297,-3.131,(k-.5)*3.077),PI*.5,V(2.343,3.806,6.128))
		1:coast.place(m,"Feast")
		2:coast.place(m,"Sleeper")
	landing_lights.append(coast.place(m,"Ribbon"))

func _painter():
	# A single rotating tilt board. Its tip and the dots use the same
	# trajectory calculation as the suspension under gravity.
	line_marks.clear()
	slope=group(runway,V(-5.,0.,0.))
	coast.place(slope,"Livery",V(.5,.0,.0),.0,V(.467,1.,1.))
	for j in 22:line_marks.append(coast.place(runway,"Flake"))
	haul=group(runway)
	coast.place(haul,"Cableway",V(.0,-.5,.0),.0,V(.219,1.012,.219))
	haul.hide()
	pendulum=coast.place(runway,"Sheave")
	safety=group(runway)
	catch_mark=group(safety)
	for s in [-1.,1.]:
		coast.place(catch_mark,"SignalFlag",V(0,.013,s*2.341),.0 if s>0. else PI,Vector3.ONE*.92)
	for j in 5:
		coast.place(safety,"Guard",V((j-2.)*5.8,0.,0.),.0,V(.964,1.,.499))
		if j%2==0:coast.place(safety,"Beam",V((j-2.)*5.8,0.,0.),.0,V(1.,1.,.499))
		coast.place(safety,"Hop",V((j-2.)*5.8,.012,0.),-PI*.5)
	safety.position=V(33.,-3.617,.0)
	catch_mark.position.x=-12.916
	safety.hide()
	current_cone=group(runway)
	for s in [-1.,1.]:
		coast.place(current_cone,"SignalFlag",V(0,.0,s*2.381),.0 if s>0. else PI,Vector3.ONE*1.42)

func _harbour_road():
	var island:=group(runway)
	horizon=group(runway)
	var mat0:=_sunrise(horizon)
	var mat1:=_channel(island,V(-21.,-14.59,0.))
	for m in [mat0,mat1]:m.set_shader_parameter("sun",V(.091,.084,-1.))
	mat1.set_shader_parameter("surf",-1232.)
	city_panels=group(island)
	stage_cranes=group(island)
	west_set=group(island)
	var site:=V(-46.572,-7.318,-42.644)
	sun_track=coast.beacon(island,site,.527)
	for j in 6:
		coast.place(island,"Walk",site+V(.0,-j*1.516,0.),0,V(1.842+.043*j,2.42,2.144+.051*j))
	for i in 45:
		var a:=TAU*i/45.
		var sz:=rng.randf_range(8.413,18.831)
		var pt:=site+V(cos(a)*(6.27+4.27*sin(a*3.)),-5.22,sin(a)*7.671)
		coast.place(island,"Boulder"+str(i%5),pt,a,V(sz,sz*.998,sz))
	for j in 29:
		var p:=V(-138.+9.462*j,-17.862,-113.189+21.66*cos(2.488*j))
		var sz:=rng.randf_range(19.412,53.91)
		coast.place(city_panels,"Boulder"+str(j%5),p,.743*j,V(sz,sz*.739,sz))
	for j in 18:
		var p:=V(96.36+17.413*cos(2.261*j),-21.62,-113.81+11.77*j)
		var sz:=rng.randf_range(18.7,52.245)
		coast.place(island,"Boulder"+str(j%5),p,.883*j,V(sz,sz*.894,sz))
	for j in [0,1,4]:
		var pt:=V(-98.+j*29.71,-15.461,-28.24-2.331*j)
		var fleet:Node3D=west_set if j<2 else stage_cranes if j<3 else island
		coast.place(fleet,"Yacht",pt,-.71+j*.31,Vector3.ONE*(1.237+.148*j))
	for j in 13:_gull(island,V(-92.+j*10.77,5.72+3.24*cos(1.957*j),-16.8),.691+.236*sin(j*2.61))

func _rigging(y0:Array):
	runway=group(self)
	catches.clear()
	landing_lights.clear()
	_coach()
	_road_deck()
	_harbour_road()
	_painter()
	drift.mount(self)
	for j in 3:_rotary_set(j,y0[j])
	preload("res://set/lighting.gd").zone(runway,V(-35.63,3.61,-.619),V(154.,37.,55.),false,.726,V(20.72,.743,-1.219))
