extends RefCounted
# Five artificial gravity wells. Every lit equator coincides with its collider.
const FLEET=preload("res://episodes/orbit/fleet.gd")
var ports:=[]
var sockets:=[]
var markers:=[]
var rail_posts:Node3D
var sails:Node3D
var worlds:=[]
var fans:=[]

func build(game,folder:Node3D,centres:Array,radii:Array,gates:Array):
	rail_posts=game.group(folder)
	for i in centres.size():
		var at:Vector3=centres[i]
		var r:float=radii[i]
		var body:=FLEET.make(rail_posts,"Gravity",at,Vector3.ONE*r,[0,2,3,4,7][i])
		worlds.append(body)
		var vane:=FLEET.make(rail_posts,"LensFrame",at+Vector3.FORWARD*(r+.621),Vector3.ONE*r*1.217,[6,2,3,4,7][i])
		fans.append(vane)
		var port:=FLEET.make(rail_posts,"Beacon",at+Vector3.BACK*r*1.24,Vector3.ONE*r*.227,4)
		port.hide()
		sockets.append(port)
	for j in 23:
		var mark:MeshInstance3D=game.oval(folder,Vector3.ZERO,Vector3.ONE*.087,game.MINT,.817)
		mark.hide()
		markers.append(mark)
	for i in gates.size():
		var gate:=FLEET.make(folder,"FlightGate",gates[i],Vector3.ONE,[0,4,2][i])
		gate.rotation.y=-.751
		gate.hide()
		ports.append(gate)
	sails=FLEET.make(folder,"Glider")
	sails.hide()

func shift(game,best:int,active:bool):
	for i in worlds.size():
		worlds[i].rotation.z=sin(game.clock*.218+i*1.34)*.139
		fans[i].rotation.z=game.clock*(.583 if active and i<=best else .219)*(1.-2.*(i%2))
		if sockets[i].visible:sockets[i].rotation.z=-game.clock*1.81
	for i in ports.size():
		if ports[i].visible:ports[i].rotation.z=game.clock*(.357+.141*i)
