extends "res://prologue/wing.gd"
## Brass, oiled wood and frosted lenses shared by the greenhouse's practical props.
## Never mark the stage's shared base material as emissive in the darkroom.
const COPPER:="bd754e"
const OAK:="774437"
const CORK:="d5a579"
const GILT:="e7b868"
const ENAMEL:="193c42"
const VELLUM:="fff2c5"
var lenses:={}
var polygons:={}

func line_or_blank(id:String)->String:
	if g.host and g.host.has_method("line"):return g.host.line(id)
	return ""

func pigment(c:String,power:=.0,gloss:=false,double_sided:=false)->Material:
	if power<=0. and not double_sided:
		return g.trim_stock(c,power,.34 if gloss else .76)
	var k:=[c,power,gloss,double_sided]
	if not lenses.has(k):
		var m:StandardMaterial3D=g.mat(c,power).duplicate()
		m.set_meta("practical",true)
		m.metallic=.21 if gloss else .0
		m.roughness=.34 if gloss else .76
		if double_sided:m.cull_mode=BaseMaterial3D.CULL_DISABLED
		lenses[k]=m
	return lenses[k]

func glass(n:MeshInstance3D,c:String,power:=.24,gloss:=false)->MeshInstance3D:
	n.material_override=pigment(c,power,gloss)
	return n

func task_glow(p:Vector3,c:String,power:float,reach:float)->OmniLight3D:
	var l:=lit(p,c,power,reach)
	l.add_to_group("task_light")
	return l

func bulb(n:Node3D,p:Vector3,radii:Vector3,c:String,e:=.0)->MeshInstance3D:
	if not polygons.has("bulb"):
		var m:=SphereMesh.new()
		m.radius=1.
		m.height=2.
		m.radial_segments=16
		m.rings=8
		polygons["bulb"]=m
	var a:=MeshInstance3D.new()
	a.mesh=polygons["bulb"]
	n.add_child(a)
	a.position=p
	a.scale=radii
	return glass(a,c,e,true)

func frustum(n:Node3D,p:Vector3,top:float,bottom:float,h:float,c:String)->MeshInstance3D:
	var a:=post(n,p,bottom,h,c,.0,24)
	a.mesh.top_radius=top
	return a

func coin(n:Node3D,p:Vector3,r:float,d:float,c:String,e:=.0)->MeshInstance3D:
	var m:=post(n,p,r,d,c,e,32)
	m.rotation.x=PI*.5
	return glass(m,c,e,true)

func bezel(n:Node3D,p:Vector3,r:float,stroke:float,c:String,e:=.0)->MeshInstance3D:
	var m:=ring(n,p,r,stroke,c,e)
	m.rotation.x=PI*.5
	return glass(m,c,e,true)

func task_lamp(p:Vector3,size:float,c:String,power:float,reach:float)->Node3D:
	var a:=joint(self,p)
	preload("res://prologue/joinery.gd").put(a,"DropLamp")
	a.scale=Vector3.ONE*size
	task_glow(p+Vector3.DOWN*.17*size,c,power,reach)
	return a

# Curved botanical surface with a raised central midrib and turned-up tip.
# One shared mesh for all foliage. The two halves have different normals.
func petal(n:Node3D,p:Vector3,length:float,width:float,c:String,angles:Vector3,e:=.025)->MeshInstance3D:
	if not polygons.has("leaf"):
		var st:=SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for i in 9:
			var s:=i/8.
			var w:=pow(sin(s*PI)*.995+.002,.71)*.52
			var y:=sin(s*PI)*.111+s*s*.131
			st.add_vertex(Vector3(s,y-w*.17,-w))
			st.add_vertex(Vector3(s,y+.023,0))
			st.add_vertex(Vector3(s,y-w*.21,w))
			if i==8:break
			for j in 2:
				var k:=3*i+j
				for idx in [k,k+1,k+3,k+3,k+1,k+4]:st.add_index(idx)
		st.generate_normals()
		polygons["leaf"]=st.commit()
	var a:=MeshInstance3D.new()
	a.mesh=polygons["leaf"]
	a.material_override=pigment(c,e,false,true)
	n.add_child(a)
	a.position=p
	a.scale=Vector3(length,length,width)
	a.rotation=angles
	return a

func viewfinder(n:Node3D,p:Vector3,yaw:float,r:float)->Node3D:
	# Same cream enamel, dark lens and brass button as the player's camera.
	var a:=joint(n,p)
	a.rotation.y=yaw
	a.scale=Vector3.ONE*r
	box(a,Vector3.ZERO,Vector3(.92,.51,.101),VELLUM)
	for side in [-1.,1.]:
		box(a,Vector3(.235*side,0,.062),Vector3(.43,.306,.034),ENAMEL)
		glass(box(a,Vector3(.446*side,.0,.072),Vector3(.025,.438,.029),GILT),GILT,.19)
	box(a,Vector3(0,.282,0),Vector3(.305,.113,.102),VELLUM)
	post(a,Vector3(-.319,.289,.0),.067,.091,COPPER)
	coin(a,Vector3(.0,0,.119),.202,.103,INK,.02)
	bezel(a,Vector3(.0,0,.176),.182,.029,GILT,.336)
	bezel(a,Vector3(.0,0,.186),.109,.011,LAMP,.931)
	bulb(a,Vector3(-.022,.051,.194),Vector3(.041,.029,.021),BONE,1.12)
	return a
