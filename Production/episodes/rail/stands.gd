extends RefCounted
# A single witness faces the player. Nyamu is only seen in objection cuts.
const SOURCE="res://episodes/rail/verdict.cast"
var panel:Node3D
var machine:Node3D
var dial:Node3D
var head:Node3D
var throat:Node3D
var bulbs:=[]
var twin:=[]
var original:=Transform3D.IDENTITY
var lens:=64.
var last_cmd:=-1
var age:=.0
var g
var owner_ref:WeakRef
# Along a single line of action the defence reads screen left and the two
# horns read screen right. The third stop gives a head-on view of Umiri.
const CAM_DEFENSE:=0
const CAM_MACHINE:=1
const CAM_DUO_WIDE:=2
const BLOCKING:=[
	[Vector3(-.319,1.12,-4.324),Vector3(1.208,1.37,.264)],
	[Vector3(.369,1.12,-4.324),Vector3(-1.292,1.391,.264)],
	[Vector3(.0,1.12,-4.439),Vector3(.0,1.379,.309)]
]
const PAN_TIME:=.22
const CRASH_TIME:=.18
var mark:=CAM_DUO_WIDE
var pan:=PAN_TIME
var from_cam:=Transform3D.IDENTITY
var rest_cam:=Transform3D.IDENTITY
var layout:=Vector3(.0,.0,1.)
var from_layout:=Vector3(.0,.0,1.)
var focus:=.0
var crash:=.0

func _at(slot:int,clock:float)->Transform3D:
	var eye:Vector3=BLOCKING[slot][0]
	var target:Vector3=BLOCKING[slot][1]
	if not g.reduced:
		var arc:=.04*sin(.543*clock)
		eye=target+(eye-target).rotated(Vector3.UP,arc)
	return Transform3D(Basis.looking_at(target-eye,Vector3.UP),eye)

func _ease_out_expo(t:float)->float:
	if t>=1.:return 1.
	return 1.-pow(2.,-9.*t)

func _stage_camera(r,dt:float,bearing:float,wobble:float,t:float):
	var talking:=CAM_DUO_WIDE
	var hit:=float(r.shot) if r.success else -1.
	if not r.exhausted:
		if hit>=1.729 or r.wrong>0. or (r.claims[0]>=0 and r.asked<0):
			talking=CAM_MACHINE
		elif hit>=.0 or r.asked>=0:
			talking=CAM_DEFENSE
		elif bearing-r.entry_time>1.476:
			talking=CAM_MACHINE
	if talking!=mark:
		from_cam=rest_cam
		from_layout=layout
		pan=.0
		mark=talking
	pan=minf(PAN_TIME,pan+dt)
	var progress:=1. if g.reduced else _ease_out_expo(pan/PAN_TIME)
	var stop:=Vector3.ZERO
	stop[mark]=1.
	layout=from_layout.lerp(stop,progress)
	rest_cam=from_cam.interpolate_with(_at(mark,bearing),progress)
	focus=smoothstep(1.712,1.943,hit) if not g.reduced else float(hit>1.863)
	crash=smoothstep(.0,CRASH_TIME,hit) if not g.reduced else .0
	var c:=rest_cam
	if not g.reduced:
		var roll:=-.14*crash+.023*(layout.x-layout.y)*sin(PI*pan/PAN_TIME)
		c.origin-=c.basis.z*(crash*.461+focus*.197)
		c.basis=c.basis*Basis(Vector3.BACK,roll)
	g.cam.global_transform=original.interpolate_with(c,t)
	g.cam.fov=lerpf(lens,52.-22.*crash+sin(bearing*78.)*wobble*(1.-crash)*1.27,t)
func _parse(parent:Node3D):
	var parts:=preload("res://set/reel_stock.gd").model(SOURCE)
	if not parts:return
	var cradle:Node3D=g.group(parent)
	var bell:Node3D=g.group(parent)
	head=g.group(parent,Vector3(.0,1.107,0.))
	dial=g.group(parent,Vector3(.0,.444,.252))
	for m in parts.find_children("*","MeshInstance3D",true,false):
		var id:=str(m.name).get_slice("__",0)
		var root:Node3D=cradle if id=="Carillon" else dial if id=="Needle" else head if id=="Central" else bell
		m.owner=null
		m.reparent(root,false)
		if id in ["Needle","Central","Bell"] and m.name.ends_with("__amber"):
			var mat:StandardMaterial3D=m.mesh.surface_get_material(0).duplicate()
			m.material_override=mat
			mat.emission_enabled=true
			mat.emission=Color("ff6038")
			bulbs.append(mat)
		else:
			var stock:String=m.name.get_slice("__",1)
			var color:String=m.mesh.surface_get_material(0).albedo_color.to_html(false)
			if stock in ["bronze","gold","edge","ink","claret"]:
				m.material_override=g.Fabric.dye("brass",color)
			elif stock in ["lacquer","walnut"]:
				m.material_override=g.Fabric.dye("wall",color)
			elif stock=="opal":
				m.material_override=preload("express.gd").enamel(g,"porcelain",color,.0)
	parts.free()
	var echo:Node3D=bell.duplicate()
	parent.add_child(echo)
	for n in [bell,echo]:
		var s:float=-1. if n==bell else 1.
		n.position=Vector3(.406*s,1.267,.187)
		twin.append(n)
	throat=g.lamp(head,Vector3(0,.013,.387),"ff6243",1.,.583)
	var key:OmniLight3D=g.lamp(parent,Vector3(-.571,1.464,.867),"ffe2b1",1.991,.539)
	key.light_specular=.761

func start(h):
	owner_ref=weakref(h)
	g=h.g
	original=g.cam.global_transform
	lens=g.cam.fov
	age=.0
	mark=CAM_DUO_WIDE
	pan=PAN_TIME
	from_cam=_at(mark,.0)
	rest_cam=from_cam
	layout=Vector3(.0,.0,1.)
	from_layout=layout
	focus=.0
	crash=.0
	if DisplayServer.get_name()=="headless":return
	if not is_instance_valid(panel):
		panel=g.group(g.root)
		machine=g.group(panel)
		_parse(machine)
	else:
		panel.show()

	last_cmd=-1
func end():
	g.cam.global_transform=original
	g.cam.fov=lens
	if not is_instance_valid(panel):return
	panel.hide()
	g.folio.edition.scale=Vector3.ONE
	g.folio.edition.global_position=g.umi.global_position
func _project(x:float,y:float,z:float)->Vector3:
	return g.cam.project_position(g.hud.origin+Vector2(x,y)*g.hud.unit,z)
func _frame(node:Node3D,x:float,y:float,z:float,height:float,s:float,local:=1.):
	var at:=_project(x,y,z)
	var up:=_project(x,y-height,z)
	var basis:Basis=g.cam.global_basis*Basis(Vector3.UP,s)
	node.global_transform=Transform3D(basis.scaled(Vector3.ONE*at.distance_to(up)/local),at)
func update(dt:float):
	if not is_instance_valid(panel):return
	age+=dt
	var r=owner_ref.get_ref()
	if not r:return
	var collision:=float(r.shot)
	var bearing:=float(r.trial_time)
	var peak:=float(r.focus_t)
	var blast:=float(r.flash)
	var wobble:=float(r.tremor) if not g.reduced else .0
	var frozen:=bool(r.exhausted)
	var t:=smoothstep(.0,.419,age) if not g.reduced else 1.
	_stage_camera(r,dt,bearing,wobble,t)
	var j:=wobble*7.*sin(bearing*127.)
	var rise:float=sin(PI*t)
	var a:=layout.x
	var b:=layout.y
	var between:=layout.z
	var pulse:=sin(PI*pan/PAN_TIME)*.042 if not g.reduced else .0
	var shake:=sin(147.*bearing)*(1. if not g.reduced else .0)*focus
	var left:=204.+44.*a+b*8.+j-79.*rise-560.*focus
	var right:=1362.+616.*between
	# A readable 3/4 stance beside the testimony, gliding into the central
	# opening shot before the first charge. No player double in the room.
	var entrance:float=r.intro_ratio()
	var body_x:float=lerpf(left,800.,entrance)
	_frame(g.folio.edition,body_x,lerpf(745.,940.,entrance)-rise*31.,1.197,lerpf(587.+24.*blast,820.,entrance)*(1.+pulse),-.092*(1.-entrance),g.folio.printed_height)
	_frame(machine,lerpf(right,800.,focus)+j*1.17+shake*11.,lerpf(646.,824.,focus)+rise*101.,1.43,228.+9.*peak+6.*b+focus*194.+.9*shake,.0)
	machine.rotate_object_local(Vector3.UP,-.217+.174*focus)
	machine.rotate_object_local(Vector3.RIGHT,.084+.017*shake)
	machine.rotate_object_local(Vector3.BACK,wobble*.098*cos(age*87.)+.052-.146*focus+.021*shake)

	var broke:bool=collision>1.031 and r.success
	head.rotation=Vector3(.051*sin(bearing*6.)+(.303 if broke else .0),-.123+.247*sin(bearing*1.981),wobble*.204)
	dial.rotation.z=sin(bearing*14.57)*(.311+peak*.744)+(.93 if broke else .0)
	var beat:=.49+.514*sin(bearing*22.413)
	for i in twin.size():
		var horn:Node3D=twin[i]
		var v:=1. if i==1 else -1.
		horn.rotation=Vector3(-.086+.063*sin(age*13.)+(.549 if broke else .0),v*.237+peak*.031,wobble*.151)
		horn.scale=Vector3.ONE*(1.+beat*peak*.147)
	for mat in bulbs:
		mat.emission_energy_multiplier=.041 if broke else 1.39+beat*(.91+peak*2.33)
	throat.light_energy=.153+focus*(.229+.176*shake) if broke else .276+beat*(.312+peak*.523)
	if last_cmd!=r.turns:
		last_cmd=r.turns
		g.folio.delay=.0
		if r.shot>=.0 and r.success:
			g.folio.leaf()
		elif frozen:g.folio.leaf()
