extends "res://prologue/atelier.gd"
# All measurements refer to clear openings. A separate track runs along
# the room side so neither pull nor glass vanishes into the wall pocket.
const C=preload("res://prologue/campus/pigment.gd")
const OAK="846044"
const REVEAL="4f382c"
const BRONZE="metal/a88152"
const GLASS=preload("res://prologue/campus/wire_reeds.gdshader")
var wired:Dictionary={}

func casing(n:Node3D,p:Vector3,size:Vector3,color:=OAK,r:=.009)->MeshInstance3D:
	var piece=bezel(n,p,size,r,BRONZE)
	piece.material_override=C.varnish("maple",color)
	return piece

func glass(n:Node3D,p:Vector3,span:Vector2,open:=false):
	var k:=Vector3(span.x,span.y,1. if open else .0)
	if not wired.has(k):
		var mat:=ShaderMaterial.new()
		mat.shader=GLASS
		mat.set_shader_parameter("span",span)
		mat.set_shader_parameter("clear",k.z)
		mat.set_shader_parameter("scratches",C._surface_map("damaged_plaster","rough"))
		mat.set_shader_parameter("bump",C._surface_map("worn_plaster_wall","normal"))
		wired[k]=mat
	var pane:=QuadMesh.new()
	pane.size=span
	var part=mesh(n,pane,p,BRONZE)
	part.material_override=wired[k]
	part.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return part

func lintel(frame:Node3D,w:float,height:float):
	var span:=w*.5
	for sign0 in [-1.,1.]:
		casing(frame,Vector3(sign0*(span+.058),height*.5,0),Vector3(.116,height,.188),REVEAL,.012)
		casing(frame,Vector3(sign0*(span+.061),height*.5,.102),Vector3(.163,height,.033))
		casing(frame,Vector3(0.,height-.033,sign0*.101),Vector3(w+.366,.166,.061),OAK,.014)
		bezel(frame,Vector3(0,.009,.069*sign0),Vector3(w+.31,.016,.019),.004,BRONZE)
		beam(frame,Vector3(-span-.114,height-.11,sign0*.117),Vector3(span+.114,height-.11,sign0*.117),.009,BRONZE)
	casing(frame,Vector3(0,height-.042,0),Vector3(w,.128,.211),REVEAL)
	var v:float=(3.55-height)*.5
	if v>.146:
		glass(frame,Vector3(0,height+v,0),Vector2(w,v*2.),true)
		for k in 5:
			casing(frame,Vector3((k-2)*w*.25,height+v,0),Vector3(.047,v*2.,.074),REVEAL)
		casing(frame,Vector3(0,3.514,0),Vector3(w+.216,.089,.121))

func panel_leaf(frame:Node3D,w:float,h:float,side:float,collide:=true)->Node3D:
	var leaf=group(frame,Vector3.ZERO,"CedarSash")
	var joints=group(leaf)
	var span:=w*.5
	var lintel_y:=h-.09
	var rail_y:=1.092
	for sign0 in [-1.,1.]:
		casing(joints,Vector3(sign0*(span-.057),h*.5,0),Vector3(.114,h,.071),OAK,.008)
		casing(joints,Vector3(sign0*(span-.111),h*.5,.0),Vector3(.032,h-.132,.079),REVEAL,.006)
	casing(joints,Vector3(0,.086,0),Vector3(w-.208,.168,.069),REVEAL)
	casing(joints,Vector3(0,rail_y,0),Vector3(w-.208,.161,.069))
	casing(joints,Vector3(0,lintel_y,0),Vector3(w-.208,.18,.071))
	casing(joints,Vector3(0,.595,0),Vector3(w-.197,.891,.047),"74503b")
	var upper:float=lintel_y-rail_y-.16
	var width:=w-.218
	var center:=Vector3(0,rail_y+.08+upper*.5,.0)
	glass(joints,center,Vector2(width,upper))
	casing(joints,center,Vector3(.034,upper,.047),REVEAL,.004)
	casing(joints,center+Vector3.UP*(upper*.183),Vector3(width,.049,.047),REVEAL,.004)
	for sign0 in [-1.,1.]:
		for y in [.18,.99,rail_y+.089,lintel_y-.097]:
			casing(joints,Vector3(0,y,.026*sign0),Vector3(width,.039,.023),"906749",.006)
		for k in 4:
			casing(joints,Vector3((k-1.5)*width*.235,.589,.024*sign0),Vector3(.015,.799,.012),REVEAL,.002)
		var pull=Vector3(-side*(span-.061),1.073,sign0*.041)
		bezel(joints,pull,Vector3(.079,.314,.023),.023,BRONZE)
		bezel(joints,pull+Vector3.BACK*sign0*.013,Vector3(.049,.238,.008),.017,"metal/382a20")
		for dy in [-.132,.132]:
			var pin=rod(joints,pull+Vector3(0,dy,sign0*.017),.006,.008,"metal/c79b6d")
			pin.rotation.x=PI*.5
		bezel(joints,Vector3(.0,.051,sign0*.037),Vector3(w-.046,.066,.013),.009,BRONZE)
	if collide:
		var obstacle=wall(leaf,Vector3(0,h*.5,.0),Vector3(w,h,.079))
		obstacle.add_to_group("escort_dynamic")
	batch(joints)
	return leaf
