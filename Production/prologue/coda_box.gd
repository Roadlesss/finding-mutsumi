extends RefCounted

# Borrow the touring cabinet and case only. There is one live performer on
# the gantry, and the chapter collectible in other worlds remains untouched.
const TOUR=preload("res://actors/raana.gd")
const SIZE:=.866
const DECK:=-.016
const BPM:=182.
const CASE_TOP:=.4825
var cabinet:Node3D
var meter:Node3D
var lamp:ShaderMaterial
var performer:Node3D
var current:Node
var elapsed:=0.
var beat:=-1
var pulse:=0.
var replying:=false

func build(artist:Node3D,perch:Node3D,kit):
	performer=artist
	var tour=TOUR.new()
	cabinet=tour._amplifier()
	tour.free()
	if not cabinet:return
	perch.add_child(cabinet)
	cabinet.name="GantryCoda"
	cabinet.position=Vector3(.154,DECK-.001*SIZE,1.111)
	cabinet.rotation.y=-1.181
	meter=cabinet.find_child("Needle*",true,false)
	for piece:MeshInstance3D in cabinet.find_children("*","MeshInstance3D",true,false):
		piece.scale=Vector3.ONE*SIZE*.001
		if piece.name=="Chest":piece.position=Vector3.ZERO
		elif piece==meter:piece.position=Vector3(-.073,CASE_TOP+.35,-.16163)*SIZE
		else:piece.position=Vector3.UP*CASE_TOP*SIZE
		if piece.name=="Glow":
			lamp=piece.mesh.surface_get_material(0).duplicate()
			piece.set_surface_override_material(0,lamp)
	kit.wall(cabinet,Vector3(0.,.442,-.009)*SIZE,Vector3(.641,.875,.35)*SIZE)

func ready()->bool:
	return replying or not is_instance_valid(current)

func answer():
	# A live player's first note can interrupt the demonstration immediately.
	replying=true
	pulse=1.

func tick(dt:float,sounds):
	var player=sounds.guitar if sounds and "guitar" in sounds else null
	if not is_instance_valid(player) or player.get_parent()!=performer:player=null
	if player!=current:
		current=player
		beat=-1
		elapsed=.0
	pulse=maxf(.0,pulse-dt*3.36)
	if is_instance_valid(current) and current.playing and not current.stream_paused:
		elapsed=sounds.guitar_age
		var mark:=floori(elapsed*BPM/60.)
		if beat!=mark:
			beat=mark
			pulse=1.
	if meter:meter.rotation.z=lerpf(meter.rotation.z,.42-pulse*.87,1.-exp(-dt*15.))
	if lamp:lamp.set_shader_parameter("pulse",pulse)

func phrases(who):
	if pulse<=.0:return
	var kick:=pulse*(.68 if replying else 1.)
	who.joint("Head",Vector3(.050*kick,.018*sin(beat*.92)*kick,.027*cos(beat*1.72)*kick))
	who.joint("Chest",Vector3(.012*kick,.0,-.014*cos(beat*.61)*kick))

