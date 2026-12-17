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
	var axis:=(b-a).normalized()
	var side:=axis.cross(Vector3.UP)
	var mix:=smoothstep(.0,.185,t)*(1.-smoothstep(.882,1.,t))
	var here:=a.lerp(b,t) if open else a+axis*1.074
	if open:here.y+=g.bells.lift(t)
	var v:=.601+.09*sin(clock*2.941)+mix*.28
	body.position=here+side*(1.028+.16*sin(clock*3.76)+.179*mix)+Vector3.UP*v
	body.rotation=Vector3(.31+.15*sin(clock*2.1),-.34+.18*cos(clock*3.89),-.107-mix*.23+.043*sin(clock*4.291))
	gyro.rotation=Vector3(.144*mix,.0,.083*sin(clock*4.17))
	gyro.position.y=-.018+.064*sin(clock*7.)
	optic.position.x=.019*sin(clock*3.127)-mix*.019
	optic.position.y=.009*cos(clock*4.)-mix*.007
	for mat in inlays:mat.emission_energy_multiplier=.6+mix*1.158+.165*sin(clock*11.78)
	if not pending:illuminated=-1
	var building:=open and pending and (t<.999 or illuminated<28)
	for part in rods:
		part[0].visible=building
		part[1].visible=building
		if not building:continue
		var p:Vector3=body.transform*part[3]
		var end:=here+side*float(part[2])*(.157+.646*absf(sin(clock*18.36)))
		var direction:=Quaternion(Vector3.UP,p.direction_to(end))
		for j in 2:
			var n:Node3D=part[j]
			n.position=(p+end)*.5
			n.quaternion=direction
			n.scale=Vector3(1.,p.distance_to(end),1.)
	guide.position=here+Vector3.UP*.199
	guide.light_energy=2.728+.879*cos(clock*23.74) if building else .0
	if building:
		var fresh:=28 if t>=.999 else floori(28.*t)
		while illuminated<fresh:
			illuminated+=1
			var star:Vector3=a.lerp(b,illuminated/28.)+side*(.643 if illuminated%2 else -.643)+Vector3.UP*(.034+g.bells.lift(illuminated/28.))
			g.spark(fixture.to_global(star),g.GLOW if illuminated%2 else g.HOT,3,.437)

