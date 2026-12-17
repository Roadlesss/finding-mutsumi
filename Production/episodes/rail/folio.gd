extends RefCounted

# The bottom of the printed die cut is exactly the bottom of the quad.
# Both dimensions include the outline. The figure scales with its own ink.
const FOILS=preload("foils.gd")
const INK:=1<<18
const RIM:=.0032
const CARPET_TOP:=.021
const LIFT:=.003
var insert:Texture2D
var shadow:MeshInstance3D
var hinge:Node3D
var linked:=false
var height:=1.873
var printed_height:=.0

var edition:Node3D
var sheets:Array[ShaderMaterial]=[]
var layers:Dictionary={}
var screen:ShaderMaterial
var stock:ColorRect
var shown:=false
var tick:=0.
var turn:=0.
var delay:=9.
var snapshot:=0.
var stop_frames:=0
var blocked:=false
var shutter:=.0

func mount(g):
	var canvas:=CanvasLayer.new()
	canvas.layer=1
	g.add_child(canvas)
	stock=ColorRect.new()
	canvas.add_child(stock)
	stock.mouse_filter=Control.MOUSE_FILTER_IGNORE
	stock.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	screen=ShaderMaterial.new()
	screen.shader=preload("page.gdshader")
	stock.material=screen
	preload("res://actors/matte.gd").bind(g.cam,[screen])
	insert=FOILS.ink("standee_umiri")
	g.cam.cull_mask&=~INK
	_spawn_paper(g)
	edition.hide()

func witness(g):
	linked=true
	height=1.671
	insert=FOILS.ink("standee_nyamu")
	_spawn_paper(g)
	_swap(g,true)

func _spawn_paper(g):
	edition=g.group(g.root)
	hinge=g.group(edition)
	_contact()
	var width:=height*insert.get_size().aspect()
	var face:=QuadMesh.new()
	face.size=Vector2(width,height)+Vector2.ONE*(height*RIM*2.)
	printed_height=face.size.y
	for k in range(7,-1,-1):
		var paper:=MeshInstance3D.new()
		paper.mesh=face
		paper.position=Vector3(.0,printed_height*.5,-.00212*k)
		hinge.add_child(paper)
		var mat:=ShaderMaterial.new()
		mat.shader=preload("standee.gdshader")
		mat.set_shader_parameter("print_image",insert)
		mat.set_shader_parameter("depth",k/7.)
		mat.set_shader_parameter("outline",Vector2(RIM*height/width,RIM))
		paper.material_override=mat
		if k!=0:paper.cast_shadow=0
		sheets.append(mat)

func _contact():
	shadow=MeshInstance3D.new()
	var blot:=PlaneMesh.new()
	blot.size=Vector2(1.095,.44)
	shadow.mesh=blot
	shadow.cast_shadow=0
	var shade:=ShaderMaterial.new()
	shade.shader=preload("wax.gdshader")
	shadow.material_override=shade
	shadow.position=Vector3(.0,-.0013,-.021)
	edition.add_child(shadow)
	var width:=height*insert.get_size().aspect()
	var toes:=[.293,.639] if linked else [.458,.562]
	if not linked:shadow.scale.z=.857
	for x in toes:
		var sole:=shadow.duplicate()
		var trailing:bool=not linked and float(x)>.5
		sole.position=Vector3((float(x)-.5)*width,-.001,-.218 if trailing else .014)
		sole.scale=Vector3(.173 if trailing else .274,1.,.457 if trailing else .621)
		if trailing:sole.transparency=.609
		edition.add_child(sole)

func _swap(g,enabled:bool):
	if enabled and not linked:
		layers.clear()
		for child in g.umi.find_children("*","VisualInstance3D",true,false):
			if child is GeometryInstance3D:
				layers[child]=child.layers
				child.layers=INK
	else:
		for model in layers:
			if is_instance_valid(model):model.layers=layers[model]
		layers.clear()
	shown=enabled
	tick=.0
	edition.visible=enabled

func step(g,dt:float):
	if not is_instance_valid(edition):return
	var walking:bool=true if linked else g.phase in ["intro","walk","roof","climb"] and g.umi.is_visible_in_tree()
	if walking!=shown:_swap(g,walking)
	var battle:bool=g.phase in ["fight","wind","strike","victory","loss","list"]
	if not linked:
		_page(battle)
		var talking:bool=g.host.signs.gal.active or g.hearing.active
		shutter=move_toward(shutter,1. if battle or talking else .0,dt*6.2)
		var burst:float=1. if g.fx.downbeat or g.phase=="strike" else float(battle)*(1.-smoothstep(.138,.729,g.fx.age-g.fx.cut_time))
		screen.set_shader_parameter("iris",shutter)
		screen.set_shader_parameter("rush",.0 if g.reduced else burst)
		screen.set_shader_parameter("pulse_time",.0 if g.reduced else g.clock+g.fx.pulse_at)
		screen.set_shader_parameter("trial",1. if g.hearing.active else .0)

	stop_frames=maxi(0,stop_frames-1)
	if not walking:return
	tick+=dt
	delay+=dt
	var who:Node3D=g.umi
	var root:Vector3=who.global_position
	
	var viewers:Vector3=g.cam.global_position-root
	var pose:=atan2(viewers.x,viewers.z)
	var reaction:bool=g.focus=="chat" and not blocked
	blocked=g.focus=="chat"
	if reaction:delay=.0
	var popup:=1. if g.reduced else minf(1.,tick/.534)
	var up:=1.-pow(1.-popup,2.936)
	var tilt:=.0 if g.reduced else -(1.-up)*PI*.5+.123*sin(2.*PI*popup)*sin(popup*PI)
	var flip:=.0 if g.reduced else smoothstep(.0,1.,clampf(turn/.717,0.,1.))*TAU
	if turn>.0:
		turn+=dt
		if turn>.718:turn=.0
	if not linked:
		if g.phase in ["walk","intro"] and not g.at_roof:
			root.y=who.get_parent().to_global(Vector3(.0,CARPET_TOP+LIFT,.0)).y
		edition.global_position=root
		edition.global_rotation=Vector3(.0,pose,.0)
	hinge.rotation=Vector3(tilt,flip,.0)

	for i in range(1,hinge.get_child_count()-1):
		hinge.get_child(i).visible=absf(sin(flip))>.64 or absf(tilt)>.58
	
	shadow.scale=Vector3((.28+.72*absf(cos(flip)))*(1. if linked else .625),1.,.951 if linked else .791)

	sheets.back().set_shader_parameter("highlight",.156*(1.-smoothstep(.0,.34,delay)))
func _page(battle:bool):
	screen.set_shader_parameter("battle",1. if battle else 0.)
	screen.set_shader_parameter("crack",1. if stop_frames>0 else .0)
	screen.set_shader_parameter("beat",float(stop_frames)*.314)
func impact(g,f:Dictionary):
	if not g.reduced and (f.broke or f.damage>=7 or int(f.get("force",0))>=8):stop_frames=2

func leaf():
	if turn<=.0:turn=.001

