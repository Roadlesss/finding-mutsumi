extends RefCounted
# The little offset-waist electric rests on the lap, anchored to the
# collectible's existing left and right sockets. Never changes the actor.
const ASSET="res://episodes/orbit/selene.cast"
var body:Node3D
var light:StandardMaterial3D
var strings:Node3D
var player:Node3D
var resonating:=.0
var age:=.0
var first:Node3D
var second:Node3D
var bar:=-1
func fit(g,who):
	if not who.has_method("socket") or not who.get("figure"):return
	player=who
	first=who.socket("Hand.R")
	second=who.socket("Hand.L")
	if not is_instance_valid(first) or not is_instance_valid(second):return
	body=preload("res://set/reel_stock.gd").model(ASSET)
	if not body:return
	if not body:return
	g.night_set.add_child(body)
	for n in body.find_children("*","MeshInstance3D",true,false):
		if n.name.begins_with("Pickups"):
			light=n.mesh.surface_get_material(0).duplicate()
			n.material_override=light
			light.emission_enabled=true
			light.emission=Color("63e6b7")
		if n.name.begins_with("Wires"):strings=n
	update(.0)
func strike(power:=1.):
	resonating=maxf(power,resonating)
func update(dt:float):
	if not is_instance_valid(body):return
	age+=dt
	resonating=maxf(.0,resonating-dt*2.93)
	var a:=first.global_position
	var b:=second.global_position
	var basis:=first.global_basis.orthonormalized()
	var mid:Vector3=(a+b)*.5+basis*Vector3(-.009,.039,.049)
	body.global_transform=Transform3D(basis*Basis.from_euler(Vector3(.17,.337,.072+.026*resonating)).scaled(Vector3.ONE*.797),mid)
	if light:light.emission_energy_multiplier=.51+1.946*resonating
	if is_instance_valid(strings):strings.position.y=sin(age*202.73)*resonating*.00148

