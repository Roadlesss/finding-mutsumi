extends Node3D

# One rangefinder for the title, set dressing and the player's hands. The Blender
# file uses millimetres. Only the hand-held copy is compressed inside the capsule.
const SCALE:=.000446
const LAYER:=1 << 19
const CASE:="res://set/finder.case"
const SURFACE:=preload("res://set/finder.gdshader")
const TREATMENT:={
	"Silver":1,"Platinum":1,"Nickel":1,"Brass":1,
	"Vulcanite":2,"Lacquer":2,"Shagreen":3,"Coating":4,
	"Sapphire":5,"Ocular":5,"Enamel":6,"Scarlet":6,
	"Type":7,"Mark":7,"Tape":7
}
static var _models:={}
const TABLE:="res://set/riva.case"

var game
var body:Node3D
var shutter:Node3D
var wind:Node3D
var focus:Node3D
var up:=0.
var stow:=0.
var time:=0.
var winding:=0.
var _last_kick:=0.

func tabletop()->Node3D:
	return _model(TABLE)

func _model(path:String=CASE)->Node3D:
	if _models.has(path):return _models[path].instantiate()
	var model:=preload("res://set/reel_stock.gd").model(path)
	if not model:return null
	if not model:return null
	var finishes:={}
	for part in model.find_children("*","MeshInstance3D",true,false):
		for i in part.mesh.get_surface_count():
			var m:=part.mesh.surface_get_material(i) as StandardMaterial3D
			if not m:continue
			var key:=m.resource_name
			if not finishes.has(key):
				var material:=ShaderMaterial.new()
				material.shader=SURFACE
				material.set_shader_parameter("pigment",m.albedo_color)
				material.set_shader_parameter("finish",TREATMENT.get(key,0))
				finishes[key]=material
			part.mesh.surface_set_material(i,finishes[key])
	var cache:=PackedScene.new()
	if cache.pack(model)==OK:_models[path]=cache
	return model

func _mount(in_hand:bool):
	body=_model()
	if not body:
		body=Node3D.new()
		add_child(body)
		set_process(false)
		return
	add_child(body)
	for part in body.find_children("*","MeshInstance3D",true,false):
		if in_hand:
			part.layers=LAYER
			part.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			part.gi_mode=GeometryInstance3D.GI_MODE_DISABLED
		match part.name:
			"Release":shutter=part
			"Wind":wind=part
			"Focus":focus=part
	if wind:wind.rotation.y=.44

func setup_static():
	_mount(false)
	set_process(false)
	body.scale=Vector3.ONE*.001
	body.position=Vector3.UP*.0375

func setup(g):
	game=g
	_mount(true)
	body.scale=Vector3.ONE*SCALE
	_process(0.)

func _process(dt:float)->void:
	if not game or not shutter or not wind or not focus:return
	if not is_visible_in_tree() and dt>0.:return
	time+=dt
	up=move_toward(up,1. if game.lens else 0.,dt*5.5)
	stow=lerpf(stow,1. if game.painting>=0 else 0.,1.-exp(-dt*14.))
	var a:=smoothstep(0.,1.,up)
	var kick:float=game.kick
	var sway:float=game.sway
	var gait:float=game.stride
	var breathe:=sin(time*1.75)*1.6
	# Rest the whole finder about three centimetres farther down the optical
	# axis. Both hands, buttons and shutter stay at the same physical scale.
	var hold:=Vector3(178+sin(gait*.5)*4.4-93*sway,-115+breathe+cos(gait)*2.1-5*kick-196*stow,-455+kick*7)
	if game.low:hold.y-=3.
	# The pickup itself demonstrates the first half of the lift.
	var reveal:=smoothstep(.0,.31,time)
	hold.y+=14.*exp(-pow((time-.33)*6.,2.))-(1.-reveal)*211.
	hold.x+=(1.-reveal)*34.
	body.visible=up<.81
	body.position=hold.lerp(Vector3(7,-52,-72),a)*SCALE
	body.rotation=Vector3(-.074-.041*kick+.021*sin(time*1.31),-.217+.024*cos(gait*.5),.094+sway*.63-.023*sin(gait*.5))*(1.-a)
	if kick>_last_kick+.32:winding=1.
	_last_kick=kick
	winding=maxf(0.,winding-dt*2.61)
	shutter.position.y=40.-clampf(kick*2.7,0.,1.95)
	wind.rotation.y=.44+.55*sin(PI*winding)
	focus.rotation.z=lerpf(focus.rotation.z,.47*a-.09*kick,minf(dt*18.,1.))

