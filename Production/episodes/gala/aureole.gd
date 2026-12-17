extends RefCounted
# Two visible parts in one arrangement. Imprisoned.stage is derived from
# the original guitar and vocal; the second musician has no duplicate stem.
const Stock=preload("res://set/reel_stock.gd")
const Conduct=preload("res://episodes/gala/conduct.gd")
const ANCHOR:=Vector3(-1.482,1.31465,-142.176)
const HUNG:=Transform3D(Basis(Vector3.UP,PI)*Basis(Vector3.BACK,.788),Vector3(-.059,.986,-.224))
var lady
var instrument:Node3D
var plectrum:MeshInstance3D
var strings:Array[MeshInstance3D]=[]
var sling:MeshInstance3D
var band:=ImmediateMesh.new()
var leather:StandardMaterial3D
var body:MeshInstance3D
var frets:Array
var cord:Array
var prior:=-2.
var departing:=false
var armature:=.0
var last_stroke:=.0
var pluck:=.0

func mount(person):
	lady=person
	instrument=Stock.model("res://episodes/gala/palace/Aureole.case")
	person.add_child(instrument)
	instrument.name="Aureole"
	instrument.hide()
	for part in instrument.find_children("*","MeshInstance3D",true,false):
		if part.name.begins_with("Plectrum"):plectrum=part
		if part.name.begins_with("Etoile"):
			strings.append(part)
		if part.name.begins_with("Tortue"):
			var shell:=ShaderMaterial.new()
			shell.shader=preload("res://episodes/gala/palace/tortoise.gdshader")
			part.material_override=shell
			continue
		for j in part.mesh.get_surface_count():
			var mat=part.mesh.surface_get_material(j)
			if not mat is StandardMaterial3D:continue
			var coat:=mat.duplicate() as StandardMaterial3D
			part.set_surface_override_material(j,coat)
			if mat.albedo_color.r>.74 and mat.metallic<.3:
				coat.clearcoat_enabled=true
				coat.clearcoat=.67
				coat.clearcoat_roughness=.194
	sling=MeshInstance3D.new()
	sling.name="Sling"
	sling.mesh=band
	leather=StandardMaterial3D.new()
	leather.albedo_color=Color("59322a")
	leather.roughness=.57
	leather.cull_mode=BaseMaterial3D.CULL_DISABLED
	person.add_child(sling)
	sling.hide()
	# Retain the approved rope contact mesh, and the same actor's articulated
	# hands for the six strings. No second skeleton, no transfer of joint weights.
	body=person.figure.find_child("Body",true,false)
	var base:=[body.mesh,body.skin]
	var fingers=person.motions.articulation
	if not fingers.assigned:fingers._init_pose(person)
	frets=[body.mesh,body.skin]
	var finish=body.get_active_material(0)
	body.skin=base[1]
	body.mesh=base[0]
	body.set_surface_override_material(0,finish)
	Conduct.dress(person,"Rope")
	cord=[body.mesh,body.skin]
	_hands(false)

func _hands(playing:bool):
	lady.set_meta("custom_fingers",not playing)
	var kit:=frets if playing else cord
	if body.mesh!=kit[0]:
		var material=body.get_active_material(0)
		body.skin=kit[1]
		body.mesh=kit[0]
		body.set_surface_override_material(0,material)
		if material is ShaderMaterial:material.set_shader_parameter("fitted_palm",true)
	if not playing:Conduct.fingers(lady,0.)

func stage(show:bool,covered:=false):
	departing=covered
	_hands(show and not covered)
	instrument.visible=show
	plectrum.visible=not covered
	sling.visible=show
	if not show:return
	if not covered:
		lady.global_position=ANCHOR
		lady.rotation.y=.212
		lady.posture="rest_day"
		instrument.transform=Transform3D(Basis(Vector3.BACK,.364),Vector3(.049,1.045,.17))
	else:
		lady.posture=""
		instrument.transform=HUNG
	prior=-2.
	_belt(1. if covered else .0)

func _belt(t:float):
	if absf(t-prior)<.012 and not (t==1. and prior<1.):return
	prior=t
	var edge:=instrument.transform*Vector3(.119,.095,-.0045)
	var tail:=instrument.transform*Vector3(-.293,.004,-.007)
	var lead:=Vector3(.102,1.25,.119)
	var shoulder:=Vector3(.097,1.312,.022)
	var rear:=Vector3(.116,1.284,-.089)
	var spine:=Vector3(-.132,1.102,-.143)
	var waist:=Vector3(-.202,.987,-.022)
	var path:=Curve3D.new()
	var pts:Array
	if t<=.47:
		pts=[edge,lead.lerp(Vector3(.218,1.226,.007),t*1.95),shoulder,rear,spine,waist,tail]
	else:
		pts=[edge,rear,shoulder,lead,Vector3(-.077,1.134,.137),Vector3(-.177,1.056,.055),tail]
	for k in pts.size():
		var d:Vector3=(pts[mini(pts.size()-1,k+1)]-pts[maxi(0,k-1)])*.182
		path.add_point(pts[k],-d,d)
	path.bake_interval=.017
	var outline:=path.get_baked_points()
	var across:=Vector3.RIGHT
	band.clear_surfaces()
	band.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP,leather)
	for k in outline.size():
		var d:Vector3=outline[maxi(0,k-1)].direction_to(outline[mini(k+1,outline.size()-1)])
		across=across.slide(d).normalized()
		band.surface_set_normal(d.cross(across))
		band.surface_add_vertex(outline[k]+.017*across)
		band.surface_set_normal(d.cross(across))
		band.surface_add_vertex(outline[k]-.017*across)
	band.surface_end()

func put_away(clock:float):
	if departing:return
	plectrum.hide()
	armature=smoothstep(.0,.711,clock)
	var t:=armature
	var swing:=sin(t*PI)
	instrument.transform=Transform3D(Basis(Vector3.UP,PI*t)*Basis(Vector3.BACK,.36+.428*t),Vector3(.049-.108*t+.401*swing,1.046-.06*t-.142*swing,.174-.398*t))
	_belt(t)
	if t>=1.:
		_hands(false)
		departing=true

func pulse(song,dt:float):
	var t:float=song.pose_time
	var ease:=.4 if song.quiet else 1.
	var sway:=sin(1.691*t-.26)
	var lift:float=.006*sway+.004*song.strong
	var ring:float=.012*sin(1.314*t)+.014*song.accent
	instrument.transform=Transform3D(Basis(Vector3.UP,-.033*ease*sway)*Basis(Vector3.BACK,.364+ease*ring)*Basis(Vector3.RIGHT,-.052),Vector3(.049+ease*.003*sway,1.045+ease*lift,.17+ease*lift*.2))
	var release:float=absf(last_stroke-song.stroke)
	pluck=clampf(lerpf(pluck,.0,1.-exp(-dt*15.))+release*.65,.0,1.)
	last_stroke=song.stroke
	for j in strings.size():
		strings[j].position.y=.00043*sin(t*float(120+j*39))*pluck
	# A held note and the answering glance use the same timeline when resuming.
	var fingerboard:=instrument.to_global(Vector3(.192,.018,.035))
	var center:Vector3=song.g.uika.global_position+Vector3.UP*1.407
	var audience:=ANCHOR+Vector3(.812,1.475,4.13)
	var glance:=clampf(maxf(.0,sin(.612*t+.072))*.68,.0,.68)
	lady.gaze=audience.lerp(center,glance).lerp(fingerboard,.83*smoothstep(.38,.98,sin(t*.878+2.1)))
	lady.rotation.y=lerp_angle(lady.rotation.y,.197+.096*glance+ease*.036*sway,1.-exp(-dt*4.29))

func perform(song):
	if departing:return
	var t:float=song.pose_time
	var sway:=sin(t*1.652)
	var ease:=.34 if song.quiet else 1.
	lady.joint("Chest",Vector3(.041+.015*song.strong,.032*sin(t*1.19),-.021*sway)*ease)
	lady.joint("Head",Vector3(.023+.022*song.strong,.023*sway,.022*sin(t*2.32))*ease)
	lady.gesture(".L","chord",.981+.019*song.strong)
	lady.gesture(".R","pick",.99+.01*song.accent)
	var neck:=instrument.global_basis.orthonormalized()
	var grip:=instrument.to_global(Vector3(.14+.127*song.finger,.004*(roundf(2.*song.accent)-1.),.0366))
	var course:=Vector3(-.127+.004*sway,.031*song.stroke+.0024*sway,.0368+.001*pluck)
	var sweep:=instrument.to_global(course)
	plectrum.basis=Basis(Vector3.UP,1.506)*Basis(Vector3.BACK,.142*song.stroke)*Basis(Vector3.RIGHT,.952)
	plectrum.position=course+Vector3(-.001,.003,.0136)
	var a:Basis=song._basis(Vector3(.5015,.5733,.6479),Vector3(-.8206,.0778,.5662))
	var b:Basis=song._basis(Vector3(-.4281,.8365,-.3419),Vector3(-.9037,-.3938,.1679))
	song._reach(lady,".L",grip,neck*a,Vector3(.0661,-.01525,-.03523))
	song._reach(lady,".R",sweep,neck*b,Vector3(-.06395,-.02661,-.05266))
