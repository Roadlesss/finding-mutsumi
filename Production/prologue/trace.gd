extends Node3D
## Ink is measured on each stencil in its local tangent plane. Filled cells
## survive lifting the mouse. Doubling back over a filled line adds no ink.
const N:=36
var game
var key:String
var span:Vector2
var knots:=PackedVector2Array()
var filled:=PackedByteArray()
const DRAWING=preload("res://prologue/drafting.gdshader")
const PATH:="res://set/drafting.case"
static var template:PackedScene
var board:ShaderMaterial
var chalk:Node3D
var lens:Node3D
var coverage:=PackedFloat32Array()
var focus:=.0
var settling:=.0
var bright:=.0
var previous:=Vector2.INF
var done:=false
var near_track:=false
var count:=0
var duration:=0.
var next_sound:=5

func point(v:Vector2,depth:=.012)->Vector3:
	return Vector3(v.x*span.x,v.y*span.y,depth)


func _brass():
	if not template:
		var m:=preload("res://set/reel_stock.gd").model(PATH)
		if not m:return
		template=PackedScene.new()
		template.pack(m)
		m.free()
	var set_piece:=template.instantiate()
	add_child(set_piece)
	var frame:Node3D=set_piece.get_node("Art_Frame")
	frame.scale=Vector3(span.x/1700.,span.y/1060.,.001)
	chalk=set_piece.get_node("Art_Chalk")
	lens=set_piece.get_node("Art_Finder")
	lens.position=point(Vector2(.368,.336) if key=="bridge" else Vector2(-.372 if key=="stairs" else .372,-.28),.023)
	lens.scale=Vector3.ONE*.00146
	_rest()

func _rest():
	if not chalk:return
	chalk.scale=Vector3.ONE*.00144
	chalk.rotation=Vector3(-1.26,-.61,0.)
	chalk.position=point(knots[0],.026)

func setup(g,k:String,extent:Vector2,gradient:bool):
	game=g
	key=k
	span=extent
	filled.resize(N)
	coverage.resize(N)
	for i in N+1:
		var t:=float(i)/N
		var ordinate:=.16*sin(t*PI)-.095
		if gradient:ordinate=.58*(t-.5)
		var uv:=Vector2((t-.5)*(-.85 if key=="stairs" else .85),ordinate)
		knots.append(uv)
	_brass()
	var surface:=MeshInstance3D.new()
	var slate:=QuadMesh.new()
	slate.size=span
	surface.position.z=.0115
	surface.mesh=slate
	surface.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	board=ShaderMaterial.new()
	board.shader=DRAWING
	board.set_shader_parameter("direction",-1. if key=="stairs" else 1.)
	board.set_shader_parameter("rise",gradient)
	board.set_shader_parameter("coverage",coverage)
	surface.material_override=board
	add_child(surface)
	refresh()

func refresh():
	if done or not game.drawn.has(key):return
	done=true
	count=N
	coverage.fill(1.)
	board.set_shader_parameter("coverage",coverage)
	board.set_shader_parameter("writing",false)
	if chalk:chalk.hide()

func begin():
	previous=Vector2.INF
	near_track=false

func fraction()->float:
	return float(count)/N

func ink(uv:Vector2)->bool:
	if done:return true
	# Filter the first couple of screen pixels of breathing, lens kick and
	# camera settle. Tiny mouse deltas accumulate until the stroke moves.
	if previous.is_finite() and absf(previous.x-uv.x)<.0055:
		if absf(previous.y-uv.y)>.015:previous=uv
		return false
	var p:=previous
	previous=uv
	var radius:=.134 if game.easy else .088
	# A single click or stationary cursor never draws a stroke.
	near_track=false
	for k in N:
		if (knots[k]+knots[k+1]).distance_to(uv*2.)<radius*2.:
			near_track=true
			break
	if not p.is_finite():return false
	for i in N:
		if filled[i]:continue
		var v:=knots[i].lerp(knots[i+1],.5)
		var closest:=Geometry2D.get_closest_point_to_segment(v,p,uv)
		if closest.distance_to(v)>radius:continue
		# Tighter tolerance along the tangent prevents a perpendicular scribble counting as a swipe.
		if absf((closest-v).dot(knots[i].direction_to(knots[i+1])))>.026:continue
		filled[i]=1
		count+=1
		coverage[i]=1.
	board.set_shader_parameter("coverage",coverage)
	if count>=next_sound:
		next_sound=count+7
		game.sfx("chalk")
	return count>=(24 if game.easy else 29)


func animate(dt:float,painting:bool):
	refresh()
	duration+=dt
	if game.cam.global_position.distance_squared_to(global_position)>121.:return
	if not is_visible_in_tree():return
	var active:bool=game.board>=0 and game.marks[game.board].node==self
	focus=lerpf(focus,1. if active else 0.,1.-exp(-dt*13.))
	board.set_shader_parameter("reach",focus)
	board.set_shader_parameter("writing",painting)
	if done:
		settling=move_toward(settling,1.,dt*3.4)
		board.set_shader_parameter("finish",settling)
		if lens:
			var beat:=.5+.5*sin(duration*5.8) if not game.lens else .0
			lens.scale=Vector3.ONE*(.00134+.00047*beat)
			lens.position.z=.023+.036*beat
		return
	var first:=0
	while first<N-1 and filled[first]:first+=1
	var t:=smoothstep(.035,.9,fmod(duration*.59,1.))
	if count>0:t=float(first)/N+.027*sin(duration*6.)
	if chalk:
		var follow:=painting and previous.is_finite()
		bright=lerpf(bright,1. if follow else 0.,1.-exp(-dt*23.))
		var where:=knots[first]
		if follow:where=previous.clamp(Vector2(-.482,-.485),Vector2(.482,.485))
		board.set_shader_parameter("tip",where)
		chalk.position=point(where,.026)
		var twist:=.068*sin(duration*5.)
		chalk.rotation=Vector3(-1.27,-.84+.21*twist,0.).lerp(Vector3(.81+twist,.87+.03*twist,.04),bright)
		chalk.position.y+=.012*twist
	board.set_shader_parameter("cursor",t)
