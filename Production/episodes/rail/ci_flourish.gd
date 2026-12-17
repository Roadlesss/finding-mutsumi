extends RefCounted
# Curves in the actual stage, attached to each joint, and depth-tested
# against the costumes. Thin brass edges with a red translucent afterimage.
var paint:StandardMaterial3D
var pen:MeshInstance3D
var page:ImmediateMesh

func mount(parent:Node3D):
	pen=MeshInstance3D.new()
	pen.name="Calligraphy"
	page=ImmediateMesh.new()
	pen.mesh=page
	pen.cast_shadow=0
	pen.gi_mode=0
	parent.add_child(pen)
	pen.top_level=true
	pen.global_transform=Transform3D.IDENTITY
	paint=StandardMaterial3D.new()
	paint.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	paint.cull_mode=BaseMaterial3D.CULL_DISABLED
	paint.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	paint.blend_mode=BaseMaterial3D.BLEND_MODE_ADD
	paint.vertex_color_use_as_albedo=true

func clear():
	page.clear_surfaces()

func arc(point:Vector3,x:Vector3,y:Vector3,start:float,stop:float,radius:float,width:float,amount:float,ink:Color):
	if amount<.015:return
	var n:=36
	for layer in 3:
		var edge:float=radius+width*[.37,.41,.73][layer]
		var breadth:float=width*[1.,.17,.044][layer]
		var tip:=start+(stop-start)*(1.-layer*.079)
		var tail:=start+(stop-start)*layer*.132
		var colour:Color=[ink,Color("fff2bd"),Color("ffeeb6")][layer]
		var a:float=amount*[.57,.91,.85][layer]
		page.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP,paint)
		for j in n+1:
			var p:=float(j)/n
			var theta:=lerpf(tail,tip,p)
			var bulge:=maxf(.0,sin(p*PI))
			var broad:=breadth*pow(bulge,.537)*(.38+.62*p)
			var axis:Vector3=x*cos(theta)+y*sin(theta)
			var shine:=a*smoothstep(.0,.413,p)*smoothstep(.0,.026,1.-p)
			page.surface_set_color(Color(colour,shine))
			page.surface_add_vertex(point+axis*edge)
			page.surface_set_color(Color(colour,shine*(.04 if layer==0 else 1.)))
			page.surface_add_vertex(point+axis*(edge-broad))
		page.surface_end()

func clip(r:Dictionary,which:int,t:float,heavy:bool):
	var jaw:Node3D=r.hands[which]
	var side:float=which*2.-1.
	var amount:=sin(PI*t)
	var anchor:=jaw.to_global(Vector3(.0,.233,.0))
	var x:Vector3=r.rig.global_basis.x.normalized()*side
	var y:=Vector3(.0,.841,.523)
	var begin:=.521+.477*t
	var finish:=1.259+1.668*t
	var size:=.589 if heavy else .442
	arc(anchor-x*.165-Vector3.UP*.171,x,y,begin,finish,size,.117,amount,Color("ff6434"))

func stomp(point:Vector3,t:float):
	var u:=smoothstep(.133,1.,t)
	if u<.002:return
	for j in 2:
		var axis:=Vector3.RIGHT if j==0 else Vector3.LEFT
		var center:=point+Vector3.UP*.067+Vector3.BACK*.041
		arc(center,axis,Vector3(.0,.086,.982),-.543,1.533,.268+u*.735,.096,sin(PI*u),Color("ff9636"))
		arc(center,axis,Vector3(.0,.271,.894),.167,1.19,.189+u*.889,.034,sin(PI*u),Color("ffd389"))

func twirl(point:Vector3,t:float,reverse:=false):
	var alpha:=sin(t*PI)
	var x:=Vector3.LEFT if reverse else Vector3.RIGHT
	arc(point,x,Vector3(.0,.627,.773),-1.191+t*1.888,.216+t*2.731,.657,.127,alpha,Color("ffc72d"))

func dance(point:Vector3,t:float):
	var end:float=lerpf(-.269,3.741,smoothstep(.0,.91,t))
	var shine:=sin(t*PI)
	arc(point,Vector3.RIGHT,Vector3(.0,.404,.893),end-3.4,end,.82,.096,shine,Color("db0d43"))
	arc(point,Vector3.LEFT,Vector3(.0,-.304,.964),end-2.6,end-.364,.768,.072,shine,Color("ff5724"))

