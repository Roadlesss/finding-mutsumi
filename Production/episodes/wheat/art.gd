extends "res://episodes/wheat/grain.gd"

const STEP:=4.56
const LANE_SHADES=["7cf6af","ffdc77","72e4ff"]
const ROSE="f5687a"
const SEAFOAM="2ca889"
const HONEY="eebc67"
const TINT="fff0ba"
const CHINA="bbe3dc"
const WINE="772344"
var mutsu:Node3D
var road:Node3D
var start_set:Node3D
var pool:Array[Node3D]=[]
var planks:Array=[]
var wings:Array=[]
var gardens:Array=[]
var age:=0.
var run_d:=0.
var whiteout:=0.
var stumble_count:=0
var film_fog:Node3D
var visible_tile:=-999
var shadow_pair:Array=[]
var track_flash:Node3D
var field_set:Node3D
var voyage=preload("passage.gd").new()
var wind=preload("drizzle.gd").new()
var winch:Node3D
var trim:Array=[]
var mist_png:Texture2D

func note(k:String,s:String,line:String,duration:=2.):
	if oncees.has(k):return
	oncees[k]=true
	host.say(s,line,duration)

func _prop(n:Node3D,id:String,where:Vector3,height:float,turn:float)->Node3D:
	if id=="lighthouse":return coast.beacon(n,where,turn,height/19.185).get_parent()
	var derived:="Yacht" if id=="sailboat" else "school/BellTower"
	return coast.place(n,derived,where,turn,Vector3.ONE*(height/(6.722 if id=="sailboat" else 39.55)))

func _mark_lens(n:Node3D):
	var k:=group(n)
	var factory=preload("res://camera_prop.gd").new()
	var model=factory._model()
	factory.free()
	if model:
		k.add_child(model)
		model.rotation.y=PI
		model.scale=Vector3.ONE*.00248
		model.position=V(-.007,.002,0.)
		return k
	return k

func _cart(n:Node3D,at:Vector3)->Node3D:
	var cart:=group(n,at)
	var heavy:=coast.place(cart,"sea/Dolly",Vector3.ZERO,PI*.5,Vector3.ONE*1.811)
	for s in [-1.,1.]:
		for d in [-1.,1.]:
			coast.place(heavy,"sea/Wheel0",V(.571*s,.091,.341*d))
		coast.place(cart,"train/Luggage",V(.0,.93,.56*s),.026*s,Vector3.ONE*1.336)
	coast.place(cart,"Broom",V(0.,1.019,.121),.61,Vector3.ONE*2.19)
	return cart
func _small_board(n:Node3D,at:Vector3)->Node3D:
	var k:=group(n,at)
	var m:=coast.place(k,"sea/Slate",V(.0,-.181,.0),0.,Vector3.ONE*1.278)
	return coast.place(m,"sea/Snap",V(-.196,.319,0))
func _tile(k:int):
	var segment:=group(road)
	pool.append(segment)
	var block:=[]
	for j in 9:
		var p:=V((j/3-1.)*STEP,.0,-4.+4.*(j%3))
		var part:Node3D=coast.place(segment,"Road"+str((k+2*j+j/3)%3),p,PI*float((j*7+k)%2))
		block.append(part)
	planks.append(block)
	var shelf:=[]
	for s in [-1.,1.]:
		var base:=group(segment)
		coast.grow(base,s,false)
		shelf.append(base)
	wings.append(shelf)
	if k<4:
		var border:=[]
		for s in [-1.,1.]:
			var fringe:=group(road)
			coast.grow(fringe,s,true)
			border.append(fringe)
		gardens.append(border)
func _roll_set():
	road=group(root)
	field_set=group(root)
	film_fog=group(root)
	track_flash=group(root)
	wind.install(self)
	for i in 10:_tile(i)
	voyage.layout(self)
	preload("res://set/lighting.gd").zone(field_set,V(.0,2.46,-8.17),V(46.,17.,77.),false,.63,V(1.71,.41,-1.76))
	shadow_pair=[]
	for i in 2:
		var mark:=group(self)
		soft(mark,V(0,.026,0),Vector2(.861,.651))
		shadow_pair.append(mark)
	track_flash.hide()

