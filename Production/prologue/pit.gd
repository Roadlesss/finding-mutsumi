extends Node3D
## The cable trench goes down six metres. Cables snake below the marked
## deck lips, leaving a full silhouette of negative space between the boards.
var g
var b
var spark:Array[Node3D]=[]
var arc_lamp:OmniLight3D
var alarm:Array[Node3D]=[]
var clock:=0.
var bridge:Node3D
var steps:Node3D
var picket:Array[Node3D]=[]
var last_pulse:=-1
var travelling:=0.
var striking:=0.
var active:=false
var planking:Node3D
var flare:Array[Node3D]=[]
var rig:Array[Node3D]=[]
var high:=false
const PROP=preload("res://prologue/workshop.gd")
var danger:MeshInstance3D
var charge:ShaderMaterial
var live_glass:ShaderMaterial
var drafts:={}
var slates:={}
var rise_flare:Array[Node3D]=[]
var ascending:=.0

func group(parent:Node3D,at:Vector3)->Node3D:
	var n:=Node3D.new()
	parent.add_child(n)
	n.position=at
	return n

func box(parent:Node3D,p:Vector3,w:Vector3,c:String,e:=0.):
	return g.box(parent,p,w,c,false,e)

func segment(n:Node3D,a:Vector3,p:Vector3,r:float,c:String,e:=0.)->MeshInstance3D:
	var wire:=CylinderMesh.new()
	wire.top_radius=r
	wire.bottom_radius=r
	wire.height=a.distance_to(p)+r*.39
	wire.radial_segments=7
	wire.rings=0
	var line:=MeshInstance3D.new()
	n.add_child(line)
	line.mesh=wire
	line.material_override=g.trim_stock(c,e)
	line.position=(p+a)*.5
	line.quaternion=Quaternion(Vector3.UP,a.direction_to(p))
	return line

func _below():
	for side in [-1.,1.]:
		box(self,Vector3(4.02*side,-2.24,-27),Vector3(.31,6.97,2.1),"0d182c")
		var z:float=-27+side
		for j in 5:
			var y:float=-.78-j*1.08
			box(self,Vector3(0,y,z-.077*side),Vector3(8.,.132,.113),"0a192f")
			for h in [-1.,1.]:
				box(self,Vector3(h*2.41,y-.19,z-.107*side),Vector3(.73,.073,.09),"eb4338",.95)
			for i in 8:
				box(self,Vector3(-3.5+i,y-.49,z-.131*side),Vector3(.045,1.3,.059),"3e3447").rotation.z=.69 if i%2==0 else -.69
		for n in 27:
			var x:float=-3.83+n*.293
			box(self,Vector3(x,-.25,z-.032*side),Vector3(.148,.36,.066),"ea6d29" if n%2==0 else "100c24",.21).rotation.z=.37
			if absf(x)>1.01:
				box(self,Vector3(x,.026,z+.145*side),Vector3(.117,.017,.183),"260f20",.1).rotation.y=.53
	for i in 6:
		var previous:=Vector3(-4.,-.34-i*.31,-27.42+i*.131)
		for j in range(1,11):
			var f:=float(j)/10.
			var p:=Vector3(-4.+8.*f,-.41-i*.31-sin(f*PI)*(1.41+.27*cos(i)),-27.42+i*.131+.09*sin(i*3+f*4.1))
			segment(self,previous,p,.069,["070d22","4e2643","11253c","e94e46"][i%4],.16 if i==3 else .0)
			previous=p
	for j in 4:
		var arc:=group(self,Vector3.ZERO)
		spark.append(arc)
		var prev:=Vector3.ZERO
		for k in range(1,7):
			var next:=Vector3(.087*k,.151*sin(j+2.3*k)+k*.069,-.057*k)
			segment(arc,prev,next,.017,"76cbff",3.76)
			prev=next
		arc.hide()
	arc_lamp=b.lamp(self,Vector3(.38,-.91,-27),"428fff",3.16,1.5)
	b.lamp(self,Vector3(-.41,-2.79,-27),"d73539",5.,1.18)

func _breakers():
	# At eye level the high catwalk hides part of the drop. Two terminals
	# throw an arc across the missing deck and go cold on actual deployment.
	for side in [-1.,1.]:
		var anchor:=group(self,Vector3(1.3*side,.007,-25.59))
		var casting:=PROP.take("Capstan")
		anchor.add_child(casting)
		var lamp:=PROP.take("Blink")
		anchor.add_child(lamp)
		if not live_glass:live_glass=lamp.mesh.surface_get_material(0).duplicate()
		lamp.set_surface_override_material(0,live_glass)
		for i in 4:
			var at:=Vector3(1.3*side,-.98-i*.98,-27.93)
			box(self,at,Vector3(.17,.59,.08),"ae362f",.76)
			box(self,at+Vector3(0.,.07,.054),Vector3(.063,.14,.025),"fba350",.9)
		var prev:=Vector3(1.3*side,.091,-25.748)
		for h in [Vector3(1.36*side,.091,-26.098),Vector3(1.45*side,-.42,-26.15),Vector3(1.76*side,-1.74,-26.59),Vector3(2.62*side,-2.17,-26.88)]:
			segment(self,prev,h,.069,"241e35")
			prev=h
	danger=MeshInstance3D.new()
	var plane:=QuadMesh.new()
	plane.size=Vector2(2.3,.916)
	danger.mesh=plane
	danger.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	danger.position=Vector3(0,.818,-25.59)
	charge=ShaderMaterial.new()
	charge.shader=preload("res://prologue/fuse.gdshader")
	danger.material_override=charge
	add_child(danger)

func _warnings():
	_breakers()
	for signum in [-1.,1.]:
		for z in [-26.03,-27.97]:
			for x in [1.35,3.66]:
				var n:=group(self,Vector3(x*signum,-.07,z))
				var bulb=box(n,Vector3.ZERO,Vector3(.357,.095,.092),"ff4433",2.25)
				alarm.append(bulb)
		for x in [1.66,2.94]:
			if signum>0. and x>2.:continue
			var rail:=group(self,Vector3(x*signum,0,-25.67))
			for offset in [-.35,.35]:
				box(rail,Vector3(offset,.312,0),Vector3(.059,.62,.054),"302434")
			box(rail,Vector3(0,.49,0),Vector3(1.13,.22,.043),"271828")
			for j in 4:box(rail,Vector3(-.4+.27*j,.491,.027),Vector3(.139,.206,.013),"efa632",.28).rotation.z=-.44
	# Broken wire signs on the overhead truss. Each bolt has its own silhouette.
	for x in [-2.8,-.49,1.51]:
		var art:=group(self,Vector3(x,2.17,-25.777))
		box(art,Vector3.ZERO,Vector3(.425,.418,.026),"261628")
		for k in 2:
			box(art,Vector3(-.034+.075*k,.072-.148*k,.022),Vector3(.058,.209,.021),"ffbf41",1.2).rotation.z=-.41
		box(art,Vector3(0,0,.021),Vector3(.167,.051,.021),"ffbf41",1.2)
	for k in 2:
		var side:float=1. if k else -1.
		var unit:=group(self,Vector3(3.58*side,4.33,-31.79))
		rig.append(unit)
		var head:=segment(unit,Vector3.ZERO,Vector3(0,0,.76),.28,"202336")
		segment(unit,Vector3(0,0,.746),Vector3(0,0,.801),.241,"c7fff0",1.57)
		box(unit,Vector3(0,.26,.93),Vector3(.54,.042,.29),"312331")
		for i in [-1.,1.]:
			box(unit,Vector3(i*.254,0,.907),Vector3(.035,.545,.28),"151d32").rotation.y=.28*i
		segment(self,Vector3(3.58*side,4.43,-31.75),Vector3(3.58*side,6.65,-31.75),.044,"393441")

func _projections():
	bridge=group(self,Vector3.ZERO)
	steps=group(self,Vector3.ZERO)
	planking=group(self,Vector3.ZERO)
	# Ghost geometry lacks a deck and collision. The brass edge lamps only
	# go cyan as real planks appear under the camera.
	for key in ["bridge","stairs"]:
		var rise:bool=key=="stairs"
		drafts[key]=[]
		for i in (12 if rise else 10):
			var anchor:=Vector3(2.83,.11+i*.17,-22.785-.29*i) if rise else Vector3(0,.038,-26.1-i*.2)
			var row:=group(steps if rise else bridge,anchor)
			drafts[key].append(row)
			for side in [-1.,1.]:
				var x:float=(.863 if rise else .938)*side
				box(row,Vector3(x,0,0),Vector3(.041,.021,.202 if rise else .136),"80ffe4",.93)
				box(row,Vector3(x-.113*side,0,.016),Vector3(.222,.015,.023),"2adbce",.71)
				if rise:box(row,Vector3(x,-.09,.14),Vector3(.027,.165,.024),"94fbff",.81)
			if rise:
				var light:=group(planking,anchor)
				box(light,Vector3.ZERO,Vector3(1.77,.02,.144),"fff4be",1.04)
				rise_flare.append(light)
				light.hide()
	for i in 10:
		var n:=group(planking,Vector3(0,-.386,-26.1-i*.2))
		box(n,Vector3.ZERO,Vector3(1.9,.031,.167),"fff8c9",1.22)
		flare.append(n)
		n.hide()
	bridge.hide()
	steps.hide()

func setup(owner_bridge):
	b=owner_bridge
	g=b.game
	_below()
	_warnings()
	_projections()

func _develop(dt:float,key:String,frame:Node3D,solid:bool):
	if not slates.has(key):
		for entry in g.marks:
			if entry.key==key:slates[key]=entry.node
	if not slates.has(key):return
	var path=slates[key]
	frame.visible=not solid and (path.done or path.count>0)
	if not frame.visible:return
	var parts:Array=drafts[key]
	for i in parts.size():
		var link:Node3D=parts[i]
		var a:=int(floor(float(i)*path.N/parts.size()))
		var z:=int(floor(float(i+1)*path.N/parts.size()))
		var lit:bool=path.done
		for j in range(a,z):
			if path.filled[j]:lit=true
		if not lit:
			link.hide()
			continue
		if not link.visible:link.scale.x=.15
		link.show()
		link.scale.x=lerpf(link.scale.x,1.,1.-exp(-dt*27.))
		link.scale.y=1.+.55*sin(clock*5.4-.47*i)
	
func tick(dt:float,p:Vector3):
	clock+=dt
	danger.visible=not b.low_on
	charge.set_shader_parameter("time",clock)
	live_glass.set_shader_parameter("dazed",1. if b.low_on else 0.)
	live_glass.set_shader_parameter("light",.14+.17*sin(clock*6.1))
	var pulse:=int(clock*1.53)
	if pulse!=last_pulse:
		last_pulse=pulse
		if not b.low_on and p.z> -26. and p.z< -23.24 and pulse%4==0:g.sfx("arc")
	for i in spark.size():
		var arc:=spark[i]
		arc.position=Vector3(-.28+2.66*sin(pulse*4.86),-.98-.19*cos(pulse*5.67),-26.61)
		arc.visible=fmod(clock*1.53,1.)<.22 and int(clock*19.)%4==i
	arc_lamp.position=spark[0].position
	arc_lamp.light_energy=.48+4.1*exp(-fmod(clock*1.53,1.)*14.)
	for i in alarm.size():alarm[i].visible=sin(clock*5.+i*PI*.5)>.13
	for i in rig.size():
		rig[i].rotation.y=(1.-2*i)*(.37+.096*sin(clock*1.3))
		rig[i].rotation.x=.48+.039*sin(clock+i)
	_develop(dt,"bridge",bridge,b.low_on)
	_develop(dt,"stairs",steps,b.high_on)
	if b.high_on!=high:
		high=b.high_on
		ascending=0.
	ascending+=dt
	for i in rise_flare.size():
		var a:=clampf((ascending-i*.031)/.19,0.,1.)
		var n:=rise_flare[i]
		n.visible=high and a>0. and a<1.
		n.position.y=.119+i*.17+.093*sin(a*PI)
		n.scale.x=.23+.77*a
	if b.low_on!=active:
		active=b.low_on
		travelling=0.
	travelling+=dt
	for i in flare.size():
		var a:=clampf((travelling-i*.031)/.19,0.,1.)
		var n:=flare[i]
		n.visible=active and a>0. and a<1.
		n.position.y=.029+.114*sin(a*PI)
		n.scale.x=.24+.78*a

