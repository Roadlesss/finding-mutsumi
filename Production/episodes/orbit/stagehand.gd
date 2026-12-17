extends "res://episodes/orbit/night.gd"

const RING_R:=10.61
const BOX_AT:=Vector3(4.02,.746,2.17)
const SNAG_AT:=Vector3(8.303,0.,.369)
const START_RIG:=Vector3(0.,0.,-2.23)
const PLATFORM:=Vector3(-1.59,5.917,-6.3)
var arena:Node3D
var tempest=preload("tempest.gd").new()
var rig:Node3D
var spine:Node3D


var poles:Array=[]
var pylon_glints:Array[MeshInstance3D]=[]
var stage_roof:Node3D
var crown_line:Node3D
var upper:Node3D
var upper_bar:Node3D
var lit_hook:Node3D
var hook:Node3D
var crate:Node3D
var uika:Node3D
var sakiko:Node3D
var sheet:Node3D
var clip:Node3D
var floor_halo:Node3D
var optics=preload("optics.gd").new()
var blade_shot:Node3D
var cord:Node3D
var hotspot:Node3D
var gallow:Node3D
var wire_box:Node3D
var brake:Node3D

var deck_lamps:Array[OmniLight3D]=[]
var wingside=preload("outriders.gd").new()
var furnaces=preload("furnace.gd").new()
var dockyard=preload("starport.gd").new()
var breach=preload("breach.gd").new()
var davit:Node3D
var bogie:Node3D
var latch_rail:Node3D
var cable_release:=0.
const STATION:=Vector3(-5.71,5.917,-6.3)
const LIFTED:=Vector3(-1.59,10.289,-6.3)
var lift_cables:Array[Node3D]=[]
var charge_light:OmniLight3D
var reflection:Node3D
var bridge_grid:Node3D

func _puppet():
	rig=group(arena,START_RIG)
	floor_halo=group(rig)
	soft(floor_halo,V(-1.344,.044,-1.721),Vector2(6.99,5.461))
	tempest.mount(self)
	breach.mount(self)

func _stage():
	FLEET.dockyard()
	bridge_grid=group(arena)
	FLEET.make(bridge_grid,"Slipway")
	FLEET.make(bridge_grid,"YardWing")
	FLEET.make(bridge_grid,"YardWing",Vector3.ZERO,V(-1.,1.,1.))
	var plates:=[[],[],[],[],[]]
	var guards:=[]
	for j in range(-6,6):
		var z:=(j+.5)*4.95
		for i in range(-4,4):
			var x:=(i+.5)*2.667
			var variant:=0 if absf(x)<2.668 else (1 if absf(x)>8. else 2)
			if absf(x)>8. and (i+j)%3==0:variant=4
			if j==-1 and i>=2:variant=3
			plates[variant].append(Transform3D(Basis(Vector3.UP,PI if x<0 else 0.),V(x,0.,z)))
		for s in [-1.,1.]:
			if j in [0,1] or (s<0. and j==-2) or (s>0. and j==-1):continue
			guards.append(Transform3D(Basis(Vector3.UP,PI if s<0. else 0.),V(11.192*s,0.,z)))
	for i in 5:FLEET.linked(bridge_grid,["Keel","Motorway","Channel","Sole","Manifold"][i],plates[i])
	FLEET.linked(bridge_grid,"CrashRail",guards)
	wingside.mount(self)
	for i in 6:
		var a:=TAU*(i+.5)/6.
		var pt:=V(sin(a)*9.68,0,cos(a)*9.68)
		var cradle:=FLEET.make(bridge_grid,"Anchor",pt)
		cradle.rotation.y=a
		poles.append(cradle)
		var glint:=FLEET.make(cradle,"LockFace",Vector3.UP*1.067)
		pylon_glints.append(glint.get_child(0))
		glint.get_child(0).hide()
	stage_roof=group(arena)
	preload("res://set/lighting.gd").zone(bridge_grid,V(0,2.252,0),V(24.,7.51,26.183),false,.52,V(.32,-.6,3.99))
	dockyard.prepare(self)

func _winches():
	bogie.position.x=upper.position.x-PLATFORM.x
	latch_rail.position.y=-cable_release*1.186
	for k in lift_cables.size():
		var rope:=lift_cables[k]
		if not davit.is_visible_in_tree() or not upper_bar.is_visible_in_tree():
			rope.hide()
			continue
		var x:=1.296 if k>1 else -1.296
		var z:=.742 if k%2 else -.751
		var pickup:=latch_rail.to_global(V(x,.441,z))
		var ceiling:=bogie.to_global(V(x,-.377,z))
		pickup=pickup.lerp(ceiling-Vector3.UP*.077,cable_release)
		rope.global_position=(pickup+ceiling)*.5
		rope.quaternion=Quaternion(Vector3.UP,pickup.direction_to(ceiling))
		rope.scale.y=pickup.distance_to(ceiling)
		rope.show()

func _stage_right():
	upper=group(arena,STATION)
	upper_bar=FLEET.make(upper,"ElevatorCar")
	latch_rail=FLEET.make(upper,"LiftGuard")
	davit=FLEET.make(arena,"CraneArc",V(PLATFORM.x,13.419,PLATFORM.z))
	bogie=FLEET.make(davit,"RollingStock")
	for k in 4:
		var cable:=filament(arena,Vector3.ZERO,Vector3.UP,.024,STEEL) as MeshInstance3D
		cable.material_override=FLEET.metal("brushed","b1c3cd")
		lift_cables.append(cable)
	_winches()
	sakiko=actor(upper,"sakiko",V(.46,0,-.01),-.92)
	motion(sakiko,"reach",12.,upper.global_position+V(-.36,1.246,-.65))
	sheet=FLEET.make(sakiko,"Carry",V(.291,.787,.186))
	sheet.rotation.z=.19
	gallow=FLEET.make(arena,"BoardingDeck",V(8.44,3.,-2.271))
	FLEET.make(gallow,"BoardingLadder")

	brake=FLEET.make(gallow,"Tractor",V(.068,1.124,.457),Vector3.ONE*.418,2)
	FLEET.make(brake,"Beacon",Vector3.ZERO,Vector3.ONE*.427,2)
	crown_line=group(arena)
	filament(crown_line,V(8.53,4.19,-1.89),STATION+V(1.296,.468,.742),.012,GLOW,.754)
	wire_box=group(arena)
	filament(wire_box,V(8.53,4.19,-1.89),SNAG_AT+Vector3.UP*.812,.039,HOT,2.216)
	uika=actor(gallow,"uika",V(-.341,0,-.012),1.088)
	motion(uika,"push",16.,brake.global_position)
	clip=FLEET.make(uika,"Beacon",V(-.083,1.296,.171),Vector3.ONE*.092,0)
	hook=FLEET.make(arena,"Magnet",SNAG_AT)
	lit_hook=FLEET.make(hook,"Beacon",V(.014,.629,.076),Vector3.ONE*.446,2)
	crate=group(arena,BOX_AT-Vector3.UP*.375)
	FLEET.make(crate,"Recharger",V(0,.375,0))

	charge_light=lamp(crate,Vector3.UP*1.01,"27d6ff",2.41,1.347)

func _arsenal():
	blade_shot=FLEET.make(arena,"Particle",Vector3.ZERO,Vector3.ONE*1.36)
	reflection=FLEET.make(arena,"Edge",Vector3.ZERO,V(1.961,.906,1.81))
	hotspot=group(arena)
	optics.install(self)

	cord=group(arena)
	filament(cord,Vector3.ZERO,Vector3.RIGHT*11.,.094,HOT,3.486)
	for i in 2:
		var y:=.106*(i*2-1)
		filament(cord,V(0,y,0),V(11.,y,0),.013,GLOW,1.743)
	for n in [blade_shot,reflection,hotspot,cord]:n.hide()
func _twilight(v:float):
	sun.light_energy=lerpf(.823,.296,v)
	for n in deck_lamps:n.light_energy=lerpf(1.58,.341,v)
func _mist(dt:float,strong:bool):
	if section==3:
		dockyard.step(self,dt,strong)
		breach.step(self)
		furnaces.tick(self,dt)
		optics.step(self)

	if section==3:
		for set_piece in [upper,gallow]:
			var camera_gap:=cam.position.distance_to(set_piece.global_position)
			var view:Vector3=Geometry3D.get_closest_point_to_segment(set_piece.global_position,cam.position,pos+Vector3.UP*.94)
			var silhouette:=Geometry3D.get_closest_point_to_segment(set_piece.global_position,cam.position,rig.position+Vector3.UP*1.83)
			var size:=3.24 if set_piece==upper else 2.36
			set_piece.visible=hook.visible or (camera_gap>3.93 and view.distance_to(set_piece.global_position)>size and silhouette.distance_to(set_piece.global_position)>size)
	for p in poles:
		var a:Vector3=cam.position
		var b1:Vector3=pos+Vector3.UP
		var nearpt:=Geometry3D.get_closest_point_to_segment(p.global_position,a,b1)
		p.visible=(Vector2(p.position.x-a.x,p.position.z-a.z).length()>2.52 or nearpt.distance_to(b1)<.55) and (Vector2(nearpt.x-p.position.x,nearpt.z-p.position.z).length()>1.58 or nearpt.distance_to(b1)<.32) and not (p.position.z>6. and p.position.distance_to(cam.position)<6.86)
	davit.visible=upper.visible
	_winches()

func _paint_arena():
	arena=group(root)
	cam.projection=Camera3D.PROJECTION_PERSPECTIVE
	cam.fov=57.
	cam.far=1380.
	midnight(5)
	sun.light_color=Color("daeaff")
	sun.light_energy=.823
	sun.rotation=V(-.61,-.57,-.11)
	cam.environment.fog_density=.00086
	_stage()
	_stage_right()
	_arsenal()
	_puppet()
	deck_lamps.append(lamp(arena,V(-4.82,5.559,1.52),"73cfff",13.,1.51))
	deck_lamps.append(lamp(arena,V(4.822,5.138,-5.142),"ff581f",12.34,2.31))
	deck_lamps.append(lamp(arena,V(7.23,4.02,5.377),"ff7d3a",9.,1.67))
	for edge in deck_lamps:edge.light_specular=.357
	charge_light.light_specular=.098
	sun.light_specular=.257
	furnaces.prepare(self)


