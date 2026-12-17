extends RefCounted
# The antenna tips and bearings live on the same moving body. Two beams
# run from the actual probes to the next crossbar; these are not markers.
const MODEL="res://episodes/orbit/pilotlight.cast"
var swivel:Node3D
var gyro:Node3D
var optic:Node3D
var body:Node3D
var fixture:Node3D
var rods:=[]
var inlays:=[]
var guide:OmniLight3D
var illuminated:=-1
func attach(g):
	if DisplayServer.get_name()=="headless":return
	body=preload("res://set/reel_stock.gd").model(MODEL)
	if not body:return
	fixture=g.group(g.night_set)
	fixture.add_child(body)
	swivel=g.group(body)
	gyro=g.group(body,Vector3(0.,-.018,-.084))
	optic=g.group(body,Vector3(.0,.0,.26))
	for m in body.find_children("*","MeshInstance3D",true,false):
		var id:=str(m.name).get_slice("__",0)
		m.owner=null
		m.reparent(gyro if id=="Gyro" else optic if id=="Optic" else swivel,false)
		if m.name.ends_with("__opal") or m.name.ends_with("__amber"):
			var mat:StandardMaterial3D=m.mesh.surface_get_material(0).duplicate()
			m.material_override=mat
			mat.emission_enabled=true
			mat.emission=mat.albedo_color
			inlays.append(mat)
	for s in [-1.,1.]:
		var source:=Vector3(.109*s,-.297,.129)
		var shell:Node3D=g.filament(fixture,Vector3.ZERO,Vector3.UP,.0077,"74e7ff",2.618)
		var focus:Node3D=g.filament(fixture,Vector3.ZERO,Vector3.UP,.0037,"ffefaf",4.43)
		rods.append([shell,focus,s,source])
	guide=g.lamp(fixture,Vector3.ZERO,"62e8ff",.0,1.787)
	fixture.hide()
func show(on:bool):
	if fixture:fixture.visible=on
func tick(g,a:Vector3,b:Vector3,t:float,clock:float,open:bool,pending:bool):
	if not fixture:return
	fixture.visible=g.summit and not g.jamming and not g.broadside.active
	if not fixture.visible:return
	var here:=Vector3(7.1,13.65,-1.15)
	if open:
		var orbit_a:=clock*.65
		here=Vector3(5.6+cos(orbit_a)*2.4,14.15+sin(orbit_a*1.7)*.28,-1.55+sin(orbit_a)*.65)
	var v:=.18+.09*sin(clock*2.941)
	body.position=here+Vector3.UP*v
	body.rotation=Vector3(.16+.08*sin(clock*2.1),-.42+.24*cos(clock*1.3),-.06+.04*sin(clock*2.5))
	gyro.rotation=Vector3(.12*sin(clock*1.8),.0,.083*sin(clock*4.17))
	gyro.position.y=-.018+.04*sin(clock*5.)
	optic.position.x=.015*sin(clock*3.127)
	optic.position.y=.008*cos(clock*4.)
	for mat in inlays:mat.emission_energy_multiplier=(1.25 if open else .55)+.18*sin(clock*6.5)
	for part in rods:
		part[0].visible=false
		part[1].visible=false
	guide.position=body.position+Vector3.DOWN*.18
	guide.light_energy=1.35+.35*cos(clock*4.2) if open else .35

