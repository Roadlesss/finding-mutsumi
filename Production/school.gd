extends Node3D
const Campus=preload("res://prologue/campus/pigment.gd")
# The hall and its practical effects share one coordinate frame. Forward is +Z.

const WHITE := "fffae9"
const INK := "123442"
const IVY := "17776e"
const AQUA := "66eacb"
const GOLD := "ffbd4f"
const RED := "a92040"
const HOT := "ff5347"
const H := 1.8
const OFFSET := 65.5
# Keep the swept hat, outstretched sleeves and ruler behind the weighted hem.
const HEM_Z := 39.628
const STOP_Z := OFFSET + HEM_Z - 1.272
var game
var company
var pursuit
var sun:DirectionalLight3D
var rng := RandomNumberGenerator.new()
var batches := {}
var leaves := SurfaceTool.new()
var clock := 0.0
var checkpoint := 0
var paper: Node3D
var bar: Node3D
var desk: Node3D
var rail: Node3D
var steps: Node3D
var stand: Node3D
var shadow: Node3D
var warning: OmniLight3D
var plaster: Array[Node3D] = []
var hammer_cycle := -1
var dust_time := 0.0
var curtain: Node3D
var flywheel: Node3D
var clapper: Node3D
var horn: Node3D
var cord: Node3D
var aperture: Node3D
var note: Node3D
var exit_wings: Array[Node3D] = []
var speakers: Array[Node3D] = []
var rail_open := false
var ladder_open := false
var first_trigger := -1.0
var table_trigger := -1.0
var pressure := 0.0
var chase := 0
var grabbed := false
var on_dais := false
var rope_time := 0.0
var impact_delay:=.0
var impact_seen:=false
var trapped := false
var finished := false
var paper_hit := false
var passage
var props
var penguin
var silhouette
var attentive:=false
var turned:=false
var target_angle:=0.0

var sliding := false

var last_chord := -1
var asked:=false
var windup:=0.
var missed:=0.
var strike:=0.
var stumble:=0.
var bracing
var bruised:=false
var timer:=0.
var stunned:=0.
var shift_dir:=-1.
var grace:=0.
var warning_light:OmniLight3D
var sweep:Node3D
var dust_ring:Node3D
var prey:Node3D
var novel
var garden
var held_gate:=false
var last_sheet:=false
var fallen:=0.
var photo_plate:Node3D
var indicators:Array[Node3D]=[]
var next_paper:=0.
var next_desk:=0.
var desk_phase:=.0
var last_velocity:=Vector3.ZERO


func _g(n:Node, p:Vector3)->Node3D:
	var o := Node3D.new()
	n.add_child(o)
	o.position=p
	return o

func _b(n:Node3D, p:Vector3, size:Vector3, color:String, solid:=false, glow:=0.0)->MeshInstance3D:
	return game.box(n,p,size,color,solid,glow)

# Batch stationary trim separately from the moving obstacles.
func _trim(p:Vector3, size:Vector3, tint:String, rot:=Vector3.ZERO, glow:=0.0)->void:
	var key := tint+"@"+str(glow)
	if not batches.has(key):
		var brush:Material=game.trim_stock(tint,glow,.65)
		batches[key]=[brush,[]]
	batches[key][1].append(Transform3D(Basis.from_euler(rot)*Basis.from_scale(size),p))

func _bake()->void:
	for entry in batches.values():
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = BoxMesh.new()
		mm.instance_count=entry[1].size()
		for i in mm.instance_count:
			mm.set_instance_transform(i,entry[1][i])
		var node:=MultiMeshInstance3D.new()
		node.multimesh=mm
		node.material_override=entry[0]
		node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(node)
	batches.clear()
	var surface := MeshInstance3D.new()
	surface.mesh=leaves.commit()
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo=true
	m.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	m.cull_mode=BaseMaterial3D.CULL_DISABLED
	surface.material_override=m
	surface.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(surface)

func _vine(x:float, y:float, z:float, count:int)->void:
	for i in count:
		var sign_x:=signf(x)
		var side:=1.0 if i%2==0 else -1.0
		var a:=Vector3(x-sign_x*.08, y-float(i)*.18,z+sin(float(i)*.34)*.16)
		var w:=rng.randf_range(.14,.34)
		var b:=Vector3(0,-.82*w,w*side)
		var c:=Vector3(-sign_x*.12,w*.6,w*.52*side)
		var core:=a+b*.51
		var tint:=Color(["#0a564e","#167866","#64a959","#b7d55e","#6bc793"][rng.randi_range(0,4)]).srgb_to_linear()
		var edges:=[a,a+b*.29+c,a+b*.61+c*1.16,a+b*1.09,a+b*1.46,a+b*.86-c*.73,a+b*.28-c*.85]
		for j in edges.size():
			leaves.set_color(tint if j<4 else tint*.68)
			for v in [core,edges[j],edges[(j+1)%edges.size()]]:
				leaves.add_vertex(v)
		_trim(a+Vector3(0,-.09,0),Vector3(.025,.22,.027),"356840",Vector3(-.29*cos(float(i)*.34),0,0))

func _lamp(p:Vector3, tint:String, reach:float, power:float)->OmniLight3D:
	var l:=OmniLight3D.new()
	l.light_color=Color(tint)
	l.omni_range=reach
	l.light_energy=power
	l.position=p
	add_child(l)
	return l

func _arrow(n:Node3D,p:Vector3,up:bool,tint:String)->void:
	for j in [-1,1]:
		var arm:=_b(n,p+Vector3(.21*j,0,0),Vector3(.51,.07,.044),tint,false,.75)
		arm.rotation.z = -.55*j if up else .55*j

func _room(z0:float,z1:float,height:float)->void:
	var center:=(z0+z1)*.5
	var length:=z1-z0
	_b(self,Vector3(0,height-.19,center),Vector3(8,.38,length),"ddd8bd",true).material_override=Campus.varnish("terrazzo")
	for side in [-1,1]:
		var x:float=side*4.05
		var cut:bool=side<0 and height>0.
		var intervals:Array=[[z0,10.82],[14.85,21.112],[23.568,29.334],[31.793,33.38],[35.36,z1]] if cut else [[z0,17.851],[19.699,21.719],[23.919,z1]]
		_b(self,Vector3(x,height+4.92,center),Vector3(.28,2.24,length),INK,true).material_override=Campus.varnish("wall")
		for interval in intervals:
			var start:float=interval[0]
			var depth:float=interval[1]-start
			var mid:=start+depth*.5
			var reveal:=.012 if height>.0 else 0.
			_b(self,Vector3(x,height+.56,mid),Vector3(.28,1.12,depth-reveal),"367f77",true).material_override=Campus.varnish("maple","437365")
			var tiles:=ceili(depth/1.12)
			# Stagger the four end planes. The lower rail overlaps the
			# plaster vertically, so trimming only the panel middles
			# still leaves a 25 mm coplanar stripe at each opening.
			var step0:float=(depth-reveal-.018)/tiles
			for k in tiles:
				var oak=Joinery.put(self,"Panelling",Vector3(side*3.882,height,start+reveal*.5+.009+step0*(k+.5)),-side*PI*.5)
				oak.scale=Vector3(step0,1.18,1.)
			var pane:=_b(self,Vector3(x,height+2.465,mid),Vector3(.22,2.74,depth-reveal-.009),WHITE,true)
			pane.visible=(absf(mid-26.451)<1. or absf(mid-20.709)<.64)
			pane.material_override=Campus.varnish("peel" if (cut and mid>19.) or (not cut and mid>17.) else "wall")
			_trim(Vector3(side*3.84,height+1.12,mid),Vector3(.36,.09,depth-reveal+.009),WHITE)
			var wall_x:=11.197 if cut else 12.74
			if mid>16.69:continue
			_trim(Vector3(side*wall_x,height+2.3,mid),Vector3(.09,3,depth),"10242c")
			_trim(Vector3(side*(wall_x-.07),height+1.56,mid),Vector3(.04,1.02,depth),"163440")
		_trim(Vector3(side*3.62,height+.008,center),Vector3(.18,.01,length),IVY)
		_trim(Vector3(side*3.38,height+.011,center),Vector3(.035,.01,length),IVY)
		_trim(Vector3(side*3.75,height+4.58,center),Vector3(.18,.28,length),GOLD)
		# Leave a recessed window bay to see through to the small chime balcony.
		var spacing:=length/ceilf(length/2.5)
		for i in ceili(length/2.5):
			var z:=z0+(i+.5)*spacing
			if cut and ((z>=10.47 and z<=15.21) or (z>=32.95 and z<=35.7) or (z>20.82 and z<23.88) or (z>29.1 and z<32.03)):continue
			if not cut and z>=17.68 and z<=24.:continue
			var post:=i%2==0
			_b(self,Vector3(side*3.93,height+2.55,z),Vector3(.22 if post else .12,5.1,.19 if post else .1),WHITE,false).material_override=Campus.varnish("wall")
			if not cut or z>16.267:_trim(Vector3(side*3.9,height+3.22,z),Vector3(.1,.09,spacing),WHITE)
			_trim(Vector3(side*3.78,height+2.46,z),Vector3(.13,1.18,.26),IVY)
			_trim(Vector3(side*3.78,height+2.84,z),Vector3(.21,.26,.28),GOLD)
			if post:
				_trim(Vector3(side*3.74,height+2.1,z),Vector3(.23,4.18,.22),INK)
				if side==1:
					_b(self,Vector3(0,height+4.7,z),Vector3(7.74,.34,.26),IVY)
					_trim(Vector3(0,height+4.45,z),Vector3(3.72,.06,.12),WHITE,Vector3.ZERO,1.25)
				if side>0 or z<35.92 or z>38.24:
					_vine(side*3.6,height+4.47,z+.13,rng.randi_range(6,15))
					_vine(side*3.56,height+4.47,z-.22,rng.randi_range(4,10))
			elif side==1:
				_lamp(Vector3(2.89,height+3.24,z),"c0f6ff",6.0,.8)
				_trim(Vector3(-.83,height+.012,z),Vector3(5,.009,.68),"fff4d6",Vector3(0,.39,0),.25)
	_b(self,Vector3(0,height+5.32,center),Vector3(8.6,.16,length),"ecd6b4",true).material_override=Campus.varnish("wall")
	_trim(Vector3(0,height+5.12,center),Vector3(3.3,.14,length),"8bbeb1")
	for i in floori(length/3.0):
		for j in [-1,1]:
			_trim(Vector3(1.35*j,height+.021,z0+i*3.0+.9),Vector3(.065,.012,1.45),WHITE,Vector3.ZERO,.4)

const Joinery=preload("res://prologue/joinery.gd")
func _furniture(parent:Node3D,p:Vector3,solid:=false)->Node3D:
	var f:=_g(parent,p)
	Joinery.put(f,"Desk")
	if solid:Joinery.solid(f,Vector3(0,.76,0),Vector3(1.32,.12,.69))
	return f

func _runway()->void:
	# The gallery remains open in both directions. Only hazards ahead move.
	paper=_g(self,Vector3(0,.04,-24.4))
	for j in [-2.41,0.,2.41]:
		var leaf:=preload("res://prologue/workshop.gd").take("Folio")
		paper.add_child(leaf)
		# +Z is the run direction. The stamped face is exposed by the rising pivot.
		leaf.basis=Basis(-Vector3.RIGHT,Vector3.BACK,Vector3.UP)*Basis.from_scale(Vector3.ONE*.001)
		leaf.position.x=j
	_trim(Vector3(0,.016,-24.64),Vector3(7.88,.018,.15),RED)
	for j in [-1,1]:
		_trim(Vector3(3.2*j,.018,-25.25),Vector3(.5,.01,1.42),RED)
	# A row of folding desks lifts to leave a low slot at floor level.
	bar=_g(self,Vector3(0,1.24,-17.5))
	_b(bar,Vector3(0,1.44,0),Vector3(7.8,2.88,.24),"19444b",true)
	_b(bar,Vector3(0,.05,-.12),Vector3(7.84,.16,.28),RED)
	_b(bar,Vector3(0,.008,-.28),Vector3(7.8,.05,.03),HOT,false,1.22)
	for j in [-2.62,-1.31,0,1.31,2.62]:
		var f:=_furniture(bar,Vector3(j,1.73,-.18))
		f.rotation.x=-1.35
	for j in [-1,1]:
		_trim(Vector3(j*3.62,.51,-17.5),Vector3(.09,1.02,.36),GOLD)
	_trim(Vector3(0,.018,-17.5),Vector3(5,.025,.45),WHITE,Vector3.ZERO,.56)
	desk=_g(self,Vector3(0,.72,-10.8))
	_trim(Vector3(0,.037,-24.51),Vector3(7.8,.034,.066),HOT,Vector3.ZERO,1.)
	var seat:=_furniture(desk,Vector3(0,-.42,0))
	_b(seat,Vector3(0,.86,0),Vector3(1.38,.09,.72),RED)
	_b(seat,Vector3(0,.06,0),Vector3(1.38,.09,.68),HOT,false,.28)
	_roll_desk(.0)
	_trim(Vector3(0,.022,-10.8),Vector3(7.62,.012,1.38),"d06551")
	for j in [-1,1]:
		_trim(Vector3(0,.029,-10.8+.71*j),Vector3(7.7,.016,.06),RED)
	_trim(Vector3(0,.02,-3.09),Vector3(7.85,.024,.13),WHITE,Vector3.ZERO,.9)


func _viaduct()->void:
	var easel:=preload("res://prologue/campus/chalk_bridge.gd").new()
	add_child(easel)
	easel.mount(self)
	for j in [-1,1]:
		_trim(Vector3(.62+j*.91,.036,-4.38),Vector3(.081,.025,2.69),GOLD,Vector3.ZERO,.34)
		_trim(Vector3(.62+j*.91,H+.036,10.11),Vector3(.081,.025,2.14),GOLD,Vector3.ZERO,.34)
		_trim(Vector3(4.25*j,-1.28,3),Vector3(.16,3.1,12),INK)
	for j in 5:
		_trim(Vector3(.62,.024,-3.4-.56*j),Vector3(.47,.014,.11),GOLD,Vector3.ZERO,.42)
	var angle:=-atan2(H,12.0)
	var length:=sqrt(H*H+144)
	rail=_g(self,Vector3(.62,H*.5,3.0))
	rail.rotation.x=angle
	_b(rail,Vector3(0,-.08,0),Vector3(2.06,.18,length+.15),"115654",true)
	for side in [-1,1]:
		_b(rail,Vector3(side*.97,.014,0),Vector3(.104,.022,length),GOLD,false,1.1)
		_b(rail,Vector3(side*.68,.015,0),Vector3(.022,.018,length),WHITE,false,.75)
	for i in 18:
		_b(rail,Vector3(0,.014,i*.66-5.68),Vector3(.48,.014,.105),WHITE,false,.75)
	_b(rail,Vector3(0,-.21,0),Vector3(.34,.21,length),INK)
	# Pale atrium and staggered school floors form a deep gap.
	_trim(Vector3(0,-11,2),Vector3(42,.8,34),"bee2da",Vector3.ZERO,.28)
	for side in [-1,1]:
		for k in 5:
			var xx:float=side*(9.4+.7*k)+(0. if side>0 else -39.)
			var yy:float=k*3.25-7
			_trim(Vector3(xx,yy,3),Vector3(4,.46,25),WHITE)
			_trim(Vector3(xx,yy-.3,3),Vector3(4,.19,25),IVY)
			_trim(Vector3(xx+.52*side,yy+1.4,3),Vector3(.35,2.85,25),"4e9d9d")
			for j in 8:
				_trim(Vector3(xx+.19*side,yy+1.4,j*2.48-5),Vector3(.38,2.82,.34),WHITE)
			if k>0:
				_vine(xx-side*2,yy+1,2.4+k*1.3,rng.randi_range(8,15))
		_trim(Vector3(side*5.23,-.61,8.56),Vector3(1.19,14,1.07),IVY)
		_trim(Vector3(side*5.23,-.61,-2.78),Vector3(1.19,14,1.07),IVY)
	_trim(Vector3(0,H-4.47,9.66),Vector3(9,8.6,1.32),IVY)
	_trim(Vector3(0,H-.41,8.92),Vector3(8,.48,.22),WHITE,Vector3.ZERO,.39)
	_lamp(Vector3(0,4.6,3),"d2fff6",10,3.2)

func _gate()->void:
	_room(9,36.27,H)
	# Bent desks leave a staggered channel. Guide stripes are entirely in-world.
	for i in [0,1,2]:
		var side:=1.0 if i%2==0 else -1.0
		var z:float=20.0+i*4.3
		var block:=_g(self,Vector3((2.5 if i==1 else 1.95)*side,H,z))
		_b(block,Vector3(0,.69,0),Vector3(3. if i==1 else 4.04,1.38,.63),IVY,true).material_override=Campus.varnish("maple","48766d")
		_b(block,Vector3(0,1.397,0),Vector3(3.02 if i==1 else 4.06,.064,.68),GOLD).material_override=Campus.varnish("maple","ac7e56")
		_b(block,Vector3(0,.96,-.34),Vector3(2.88 if i==1 else 3.92,.07,.03),WHITE,false,.32)
		for j in (2 if i==1 else 3):
			var dd:=_furniture(block,Vector3((-.66 if i==1 else -1.32)+j*1.32,1.43,0))
			dd.rotation.y=float(j-1)*.18
		_trim(Vector3(-1.96*side,H+.025,z),Vector3(3,.018,.095),WHITE,Vector3.ZERO,.53)
	var lectern:=_furniture(self,Vector3(-2.57,H+.539,15))
	lectern.scale.x=1.431
	Joinery.solid(self,Vector3(-2.57,H+.253,15),Vector3(1.87,.516,.811))
	_b(self,Vector3(-2.57,H+.256,15),Vector3(1.886,.53,.826),"oak/745236").material_override=Campus.varnish("maple","665039")
	Joinery.solid(self,Vector3(-2.57,H+.942,15),Vector3(1.883,.843,.683))
	note=_g(self,Vector3(-2.2,H+1.393,14.75))
	for side0 in [-1.,1.]:
		var page=preload("res://prologue/campus/scores/folio.gd").put(note,6 if side0<0 else 7,Vector3(.129*side0,.009,.0),.26,.367)
		page.rotation.x=-PI*.5
	game.hot(note,Vector3.ZERO,.48,_take_note,3.15)
	for i in 2:
		var speaker:=_g(self,Vector3((1 if i else -1)*2.68,H+3.75,30.3))
		speakers.append(speaker)
		_b(speaker,Vector3.ZERO,Vector3(.9,.82,.83),INK)
		for j in 6:
			_b(speaker,Vector3(0,.27-.109*j,-.47),Vector3(.76,.043,.1),GOLD)
	shadow=_g(self,Vector3(0,H,16))
	warning=_lamp(Vector3.ZERO,"ff5629",9.3,0.0)
	warning.visible=false
	for i in 22:
		var chip:=_b(self,Vector3.ZERO,Vector3(.045,.025,rng.randf_range(.04,.15)),WHITE,false,.38)
		chip.visible=false
		plaster.append(chip)
	silhouette=load("res://shadow.gd").new()
	shadow.add_child(silhouette)
	silhouette.build(game)
	shadow.visible=false

func _take_note()->void:
	if grabbed: return
	grabbed=true
	game.sfx("paper")
	note.visible=false
	game.flag("storyboard")
	novel.read_note()

func _stage()->void:
	var landing=_g(self,Vector3(0,0,OFFSET))
	# Lectern platform. A continuous collision plane under the brass nosings.
	stand=_g(landing,Vector3(0,H,39.85))
	_b(stand,Vector3(0,.99,2.237),Vector3(7.91,1.98,4.474),"275c5b",true)
	_b(stand,Vector3(0,1.967,2.24),Vector3(7.92,.039,4.48),"dcaf76").material_override=Campus.varnish("strips")
	_b(stand,Vector3(0,.99,-.07),Vector3(6.5,1.91,.127),"11554d")
	_b(stand,Vector3(0,2,-.15),Vector3(7.75,.053,.14),WHITE,false,.44)
	for side in [-1,1]:
		_b(stand,Vector3(side*3.34,.99,-.09),Vector3(.09,1.91,.17),GOLD)
		_b(stand,Vector3(side*2.55,1.1,-.18),Vector3(.42,.66,.03),"e5daaf").rotation.z=.19*side
	var top:=H+1.99
	var run:=4.89
	var slope:=-atan2(2.0,run)
	steps=_g(landing,Vector3(0,H,39.85-run))
	var ramp:=_g(steps,Vector3(0,.99,run*.5))
	ramp.rotation.x=slope
	var length:=sqrt(4+run*run)
	_b(ramp,Vector3(0,-.09,0),Vector3(3.26,.18,length+.156),"c68850",true)
	for j in 11:
		_b(ramp,Vector3(0,.014,-2.391+j*.478),Vector3(3.24,.029,.32),"eccf94")
		_b(ramp,Vector3(0,.025,-2.527+j*.478),Vector3(3.24,.024,.052),WHITE,false,.68)
	for side in [-1,1]:
		_b(ramp,Vector3(1.625*side,.025,0),Vector3(.07,.065,length),GOLD,false,.74)
	# Return the stage side screens to the corridor wall, at full height.
	for d in [-1.,1.]:
		var board0:=_b(landing,Vector3(2.923*d,H+1.983,39.827),Vector3(2.585,3.986,.132),"2e3538",true)
		board0.material_override=Campus.varnish("maple","614539")
		var wall0:=_b(landing,Vector3(3.875*d,H+3.35,41.991),Vector3(.148,3.64,4.43),"2e3538",true)
		wall0.material_override=Campus.varnish("peel")
	_trim(Vector3(0,H+.03,OFFSET+34.81),Vector3(2.66,.016,.127),GOLD,Vector3.ZERO,.35)
	for j in [-1,1]:
		_trim(Vector3(j*1.67,H+.03,OFFSET+37.35),Vector3(.05,.021,3.6),GOLD)
	# Brass release and the counterweight rope are distinct physical elements.
	aperture=_g(landing,Vector3(0,top,43.32))
	for side in [-1,1]:
		_b(aperture,Vector3(2.66*side,1.46,0),Vector3(2.45,3.1,.47),INK,true)
		_b(aperture,Vector3(1.42*side,1.46,-.24),Vector3(.14,3.08,.25),WHITE,false,.41)
	_b(aperture,Vector3(0,3,0),Vector3(3.04,.19,.6),GOLD)
	for j in [-1,1]:
		var wing:=_g(aperture,Vector3(j*1.43,0,0))
		_b(wing,Vector3(-j*.72,1.46,0),Vector3(1.44,2.97,.17),"3d685e",true).material_override=Campus.varnish("maple","345853")
		_b(wing,Vector3(-j*.72,1.44,-.095),Vector3(1.38,1.64,.05),"285658")
		_b(wing,Vector3(-j*1.36,1.5,-.15),Vector3(.063,2.88,.044),WHITE,false,.57)
		exit_wings.append(wing)
	clapper=_g(aperture,Vector3(0,.71,-.19))
	_b(clapper,Vector3.ZERO,Vector3(.97,.14,.22),GOLD,false,.78)
	_b(clapper,Vector3(0,.21,-.13),Vector3(.15,.39,.15),INK)
	cord=_g(aperture,Vector3(.86,1.39,-1.05))
	Joinery.put(cord,"Loop",Vector3.ZERO,.0,"res://prologue/campus/Wish.case")
	game.hot(cord,Vector3.ZERO,.66,_pull,3.25)
	_lamp(Vector3(0,top+1.7,OFFSET+41.65),"ffd17e",3.3,2.13)
	# The fall has pleats and a weighted hem so the silhouette is legible in motion.
	curtain=_g(landing,Vector3(0,top+3.1,HEM_Z))
	Joinery.put(curtain,"Curtain",Vector3.ZERO,.0,"res://prologue/campus/Wish.case")
	flywheel=_g(landing,Vector3(-2.2,H+3.27,39.1))
	for i in 5:
		var pivot:=_g(flywheel,Vector3.ZERO)
		pivot.rotation.z=i*TAU/5.0
		_b(pivot,Vector3(0,.38,0),Vector3(.14,.63,.035),"e4e5bd").rotation.z=.24
	_b(flywheel,Vector3.ZERO,Vector3(.22,.22,.11),GOLD)
	horn=_g(landing,Vector3(2.18,H+3.2,39.13))
	_b(horn,Vector3.ZERO,Vector3(.76,.7,.71),INK)
	for i in 4:
		_b(horn,Vector3(0,.19-i*.126,-.385),Vector3(.58,.043,.08),GOLD)



func setup(g)->void:
	game=g
	rng.seed=240208
	leaves.begin(Mesh.PRIMITIVE_TRIANGLES)
	_runway()
	_viaduct()
	await preload("res://set/reel_stock.gd").next_frame(11.0/100.)
	_gate()
	_stage()
	_sunlight()
	await preload("res://set/reel_stock.gd").next_frame(17.0/100.)
	_bake()
	var ivy=load("res://ivy.gd").new()
	add_child(ivy)
	ivy.add_to_group("sun_leaves")
	ivy.setup()
	_cut_ivy(ivy)
	await preload("res://set/reel_stock.gd").next_frame(23.0/100.)
	garden=load("res://prologue/greenhouse.gd").new()
	add_child(garden)
	await garden.setup(self)
	await preload("res://set/reel_stock.gd").next_frame(33.0/100.)
	passage=load("res://passage.gd").new()
	add_child(passage)
	passage.position.z=OFFSET
	passage.setup(g)
	await preload("res://set/reel_stock.gd").next_frame(43.0/100.)
	props=load("res://classroom.gd").new()
	add_child(props)
	props.setup(g)
	await preload("res://set/reel_stock.gd").next_frame(54.0/100.)
	penguin=load("res://penguin.gd").new()
	add_child(penguin)
	penguin.setup(g)
	await preload("res://set/reel_stock.gd").next_frame(61.0/100.)
	novel=load("res://prologue/corridor.gd").new()
	add_child(novel)
	await preload("res://set/reel_stock.gd").next_frame(63.0/100.)
	novel.setup(self)
	bracing=preload("res://prologue/breakfall.gd").new()
	add_child(bracing)
	bracing.bind(game,self)
	game.active(rail,false)

func attach_actor(anchor:Node3D):
	company=preload("res://prologue/ivy_company.gd").new()
	add_child(company)
	company.mount(self,anchor)
	pursuit=preload("res://prologue/last_round.gd").new()
	add_child(pursuit)
	pursuit.bind(self,game.school_lights)

func shelter_action():
	if not game.school_lights.blackout:
		game.school_lights.meet()
	elif props.held:props.give_to(company.root)
	elif pursuit:pursuit.lead()

func teach_cue()->String:
	if not pursuit or not game.school_lights or game.rewinding or finished:return ""
	return game.school_lights.bookmark.lesson

func focus_world()->Vector3:
	# Only the real action target can own a dot. The viewfinder ranks by cone,
	# range and cover first; repeat the sightline on the current camera frame.
	if not pursuit or not game.school_lights or game.school_lights.locker_active or finished:return Vector3.INF
	if game.rewinding or game.lens or game.target<0 or game.target>=game.targets.size():return Vector3.INF
	var t:Array=game.targets[game.target]
	var ob=t[0]
	if not is_instance_valid(ob) or not t[3].is_valid() or not ob.is_visible_in_tree() or ob.get_meta("spent",false):return Vector3.INF
	if ob==company.root:return Vector3.INF
	if ob==cord and (not on_dais or trapped):return Vector3.INF
	if ob==garden.annex.toggle and (asked or pursuit.stop!=7):return Vector3.INF
	if ob==game.school_lights.brass and (not game.school_lights.blackout or asked or pursuit.stop>0):return Vector3.INF
	if ob==props.pickup or ob==props.keepsakes.first or ob==props.keepsakes.lyric:
		if not game.school_lights.blackout or props.action_for(ob).is_empty():return Vector3.INF
	if ob==note and grabbed:return Vector3.INF
	var spot:Vector3=t[5].call(game.cam.global_position,-game.cam.global_basis.z) if t.size()>5 else ob.to_global(t[1])
	if ob==penguin._handle:spot=ob.to_global(Vector3(0.,0.,.101))
	var eye:Vector3=game.cam.global_position
	var offset:Vector3=spot-eye
	if offset.length()>minf(3.32,t[4]) or offset.dot(-game.cam.global_basis.z)<=0.:return Vector3.INF
	var q:=PhysicsRayQueryParameters3D.create(eye,spot,1,[game.player.get_rid()])
	var block:=get_world_3d().direct_space_state.intersect_ray(q)
	if not block.is_empty() and block.position.distance_to(spot)>.131 and not ob.is_ancestor_of(block.collider):return Vector3.INF
	return spot

func _cut_ivy(ivy:Node3D):
	# The older ivy batch spans the entire window wall. Clear only the new doorway.
	for n in ivy.get_children():
		if not (n is MeshInstance3D) or not n.mesh:continue
		var data:Array=n.mesh.surface_get_arrays(0)
		var points:PackedVector3Array=data[Mesh.ARRAY_VERTEX]
		var indices:=PackedInt32Array()
		for i in range(0,points.size(),3):
			var p:=points[i]
			if p.x< -3.9 and p.y>H-.9 and 10.83<p.z and p.z<14.82:continue
			indices.append(i);indices.append(i+1);indices.append(i+2)
		if indices.size()==points.size():continue
		data[Mesh.ARRAY_INDEX]=indices
		var fresh:=ArrayMesh.new()
		fresh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,data)
		n.mesh=fresh

func reset_after_fail()->void:
	passage.reset()
	penguin.reset_after_fail()
	props.reset_entry()
	attentive=false
	windup=0.
	asked=false
	timer=0.
	missed=0.
	stunned=0.
	stumble=0.
	bruised=false
	next_paper=0.
	next_desk=0.
	grace=0.
	strike=0.
	novel.reset()
	shadow.rotation.y=0
	first_trigger=-1.0
	table_trigger=-1.0
	pressure=0.0
	chase=0
	rope_time=0.0
	last_chord=-1
	shadow.visible=false
	warning.visible=false
	dust_time=0.0
	for chip in plaster:chip.visible=false
	for sp in speakers:sp.scale=Vector3.ONE
	horn.scale=Vector3.ONE
	on_dais=false
	impact_seen=false
	impact_delay=.0
	sliding=false
	trapped=false
	clapper.visible=true
	curtain.position.y=H+5.09
	cord.position.y=1.39
	for wing in exit_wings:
		wing.rotation.y=0.0
	if game.school_lights and not game.recalling:game.school_lights.reset_at(game.player.position)

func _save(idx:int,at:Vector3)->void:
	if checkpoint>=idx:return
	checkpoint=idx
	game.save_point(at,PI)

var prepared_drop:=false
var filmed_drop:=false

func _drop_join():
	# The live curtain remains playable when the optional shot is absent.
	if not filmed_drop:return
	open_route()
	curtain.position.y=H+1.999
	game.record("escape:curtain")

func _pull()->void:
	if not on_dais or trapped or game.rewinding:return
	if game.host:game.host.signs.end_aside("2.chase_sprint_")
	trapped=true
	chase=0
	rope_time=0.0
	impact_delay=maxf(.0,(STOP_Z-shadow.position.z)/12.68-.148)
	impact_seen=false
	game.sfx("rope")
	game.flag("curtain")
	game.save_point(Vector3(0,3.84,OFFSET+41.57),PI)
	pursuit.moving_lamp.hide()
	warning.hide()
	if game.host:filmed_drop=game.host.insert_film("A2-02",_drop_join)

func open_route():
	trapped=true
	chase=0
	on_dais=true
	impact_delay=.0
	impact_seen=true
	rope_time=6.4
	clapper.hide()
	shadow.hide()
	passage.burst=true
	passage.tick(rope_time-2.46)
	for wing in exit_wings:wing.rotation.y=signf(wing.position.x)*1.58

func _roll_desk(delta:float)->void:
	# The clock keeps turning across both ends of the gallery, including
	# a glance back from the bridge. Collisions remain local to the runner.
	desk_phase=fposmod(desk_phase+delta*(1.1 if game.easy else 1.58),TAU)
	var x:=2.417*sin(desk_phase)
	var angle:=-x/.69
	var sideways:=absf(sin(angle))
	var vertical:=cos(angle)
	# Project the two crimson bumpers and the recessed cork feet onto the
	# track. A desk balanced on a corner must rise above its flat height.
	var rim:=.69*sideways+maxf(.405*vertical,-.485*vertical)
	var feet:=.561*sideways+.419*vertical
	desk.position=Vector3(x,.028+maxf(rim,feet),-10.8)
	desk.rotation.z=angle

func _run_hall(p:Vector3,delta:float)->void:
	if p.z>(-31.25 if game.easy else -30.5) and first_trigger<0:
		first_trigger=0.0
		if p.z< -23.6:game.sfx("paper")
	if first_trigger>=0:first_trigger+=delta
	var curl:=.64 if game.easy else .36
	var open:=smoothstep(.0,curl,first_trigger)
	var strike_time:=smoothstep(curl,curl+.143,first_trigger)
	if p.z> -23.36:next_paper=0.
	next_paper=maxf(0.,next_paper-delta)
	next_desk=maxf(0.,next_desk-delta)
	var folded:=smoothstep(.01,.29,next_paper)
	paper.rotation.x=(-.16-.034*sin(clock*6.)-.286*open-.658*strike_time)*(1.-folded)
	if p.z> -24.49 and p.z< -23.63 and p.y<(.51 if game.easy else .73) and next_paper<=0. and first_trigger>curl:
		paper_hit=true
		game.flag("paper_contact")
		# First contact crushes the paper instead of cutting to a retry.
		next_paper=1.53
		game.player.velocity.z*=.22
		game.player.velocity.y=maxf(1.98,game.player.velocity.y)
		game.overlay.opening.impact(preload("res://wording.gd").text("d276821747981"),"paper")
	if p.z> -22.8 and table_trigger<0:
		table_trigger=0
		if p.z< -18:game.sfx("snap")
	if table_trigger>=0:table_trigger+=delta
	bar.position.y=1.89-.66*smoothstep(0,.38,table_trigger)+.024*sin(clock*3)
	if p.z> -18.02 and p.z< -17.45 and not game.low and not bruised:
		bruised=true
		game.overlay.opening.impact(preload("res://wording.gd").text("d43848783abc1"))
	if p.z> -16.6:_save(1,Vector3(0,.065,-15.45))
	if absf(p.z+10.8)<.51 and absf(p.x-desk.position.x)<(.69 if game.easy else .89) and p.y<1.03 and next_desk<=0.:
		next_desk=1.6
		game.player.velocity.x=7. if p.x>desk.position.x else -7.
		game.player.velocity.z*=.51
		game.overlay.opening.impact(preload("res://wording.gd").text("d422543892bfa"),"desk")
	if p.z> -8.6:_save(2,Vector3(.62,.056,-8.1))

func _run_rail(p:Vector3,delta:float)->void:
	if p.z< -4.12 or p.z>9.42:
		sliding=false
		return
	if p.z> -3. and p.z<8.99 and p.y< -1.45:
		game.fail("rail")
		return
	if not game.lens:
		sliding=false
		return
	if not sliding and game.player.velocity.z>0.2 and absf(p.x-.62)<(3.18 if game.easy else 2.47) and p.z< -2.3 and p.y>=-.13:
		sliding=true
		game.sfx("rail")
	if sliding:
		var actor:CharacterBody3D=game.player
		actor.position.x=move_toward(actor.position.x,.62,delta*12.5)
		actor.velocity.x=0.0
		actor.velocity.z=10.8
		if p.z>9.23:
			sliding=false
			game.sfx("drop")

func broadcast()->bool:
	if game.rewinding or trapped or asked or not pursuit or pursuit.stop!=7:return false
	if game.cam.global_position.distance_to(garden.annex.switch_pos)>3.496:return false
	garden.annex.release_bell()
	return true

func is_dazed()->bool:
	return stunned>0.

func _run_stage(p:Vector3,delta:float):
	var at:=p.z-OFFSET
	if not trapped and not prepared_drop and at>21. and game.host:
		prepared_drop=true
		game.host.prepare_film("A2-02")
	flywheel.rotation.z+=delta*(9.78 if asked else 1.67)
	if not on_dais and at>39.92 and p.y>H+1.84:
		on_dais=true
		clapper.hide()
		rope_time=.0
		game.sfx("snap")
	if on_dais and not trapped:
		rope_time+=delta
		if at<38.1:on_dais=false
	if trapped:
		rope_time+=delta
		cord.position.y=1.39-.62*smoothstep(0,.23,rope_time)
		var falling:=maxf(.0,rope_time-impact_delay)
		var drop:=smoothstep(.0,.446,falling)
		curtain.position.y=H+5.09-3.091*drop
		if shadow.visible:
			var recoil:=smoothstep(.142,.427,falling)
			shadow.position.z=move_toward(shadow.position.z,STOP_Z-.628*recoil,delta*12.68)
			shadow.position.x=move_toward(shadow.position.x,.044,delta*4.8)
			shadow.position.y=H+1.98*clampf((shadow.position.z-100.46)/4.89,.0,1.)
			shadow.scale.y=1.
			silhouette.pose(clock,falling>.169)
			if falling>.229 and not impact_seen:
				impact_seen=true
				game.kick=.646
				game.sfx("boom")
				game.record("escape:curtain")
			if falling>.461:shadow.hide()
		var split_t:=maxf(0.,falling-.213)
		for wing in exit_wings:wing.rotation.y=signf(wing.position.x)*1.58*smoothstep(.39,1.07,split_t)
		passage.tick(split_t)
		if at>44.34 and p.y<H+.854:game.fail("void")
		if at>46.39 and p.y>=H+1.86 and passage.open and not finished and game.player.is_on_floor():
			finished=true
			game.flag("ACH_MAIN_02")
			game.complete()

func tick(delta:float)->void:
	if finished or game.rewinding:return
	clock+=delta
	var p:Vector3=game.player.position
	if not game.school_lights.blackout:_roll_desk(delta)
	if company and not game.school_lights.blackout:company.tick(delta,false,.0,.0)
	if garden.tick(delta,p):return
	props.tick(delta)
	penguin.tick(delta)
	novel.tick(delta,p)
	if rail_open!=game.lens:
		rail_open=game.lens
		game.active(rail,rail_open)
	if not grabbed:note.rotation.z=.093*sin(clock*3.)
	if not game.school_lights.blackout:
		if p.z< -3.0 and p.z> -36.4:_run_hall(p,delta)
		if p.z<9.8:_run_rail(p,delta)
		elif checkpoint<3 and p.y>H-.11:
			_save(3,Vector3(.62,H+.055,11.53))
			game.flag("rail_landed")
			if not paper_hit:game.flag("ACH_SKILL_02")
	else:
		garden.annex.tick(delta,p)
		if asked or trapped:_run_stage(p,delta)

func _sunlight()->void:
	sun=DirectionalLight3D.new()
	sun.rotation=Vector3(-.796,.964,0)
	sun.light_color=Color("fff0d3")
	sun.light_energy=2.27
	sun.shadow_enabled=true
	sun.directional_shadow_max_distance=39
	sun.shadow_opacity=.84
	add_child(sun)
	# Offset piles of old books on the window ledges, well clear of the running lane.
	for z in [-28.2,-19.5,-5.2,16.2,23.6,32.4,35.2]:
		var side:=1.0 if z>0 else -1.0
		var y:=H if z>0 else 0.0
		_trim(Vector3(3.62*side,y+1.115,z),Vector3(.55,.095,1.56),WHITE)
		for j in 5:
			var yaw:=rng.randf_range(-.37,.37)
			var p:=Vector3(3.56*side,y+1.2+j*.082,z)
			_trim(p,Vector3(.36,.08,.56),[IVY,RED,INK,GOLD,IVY][j],Vector3(0,yaw,0))
			_trim(p+Vector3(-.012*side,0,0),Vector3(.36,.053,.54),WHITE,Vector3(0,yaw,0))
	for side in [-1,1]:
		for i in 2:
			if side<0 or i==0:continue
			var f:=_furniture(self,Vector3(3.1*side,H,33.25+i*1.9),true)
			f.rotation.y=side*(.4 if i==0 else -.35)
		_vine(3.54*side,H+4.77,OFFSET+39.25,13)
		_vine(2.3*side,H+4.81,OFFSET+43.07,7)
