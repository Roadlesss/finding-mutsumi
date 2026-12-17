extends RefCounted
# A projecting D-shaped observation terrace on the club car. Distances are
# shared by the rail, deck, swept path test and companion's stopping mark.
const C:=Vector3(-3.57,0,0)
const R:=1.525
const LIP:=-2.184
const JOIN:=1.386
const TOTAL:=JOIN*2.+PI*R
const BALL:="d39254"
const U:=Vector3.UP
const CYL=preload("loggia.gdshader")
var panels:=[]
var open:=.0
var occupied:=false
var resting:=false
var path:=0
var leave:=false
var note:Node3D
var guest_light:OmniLight3D
var fair:Node3D
var viaduct:Node3D
var sparks:Node3D
var engravings:={}
var table:Node3D

class Wires:
	var pts:=PackedVector3Array()
	var nr:=PackedVector3Array()
	var uv:=PackedVector2Array()
	var cells:=PackedInt32Array()

	func braid(line:PackedVector3Array,radius:float,guide:Vector3,n:int,flute:bool):
		var start:=pts.size()
		var length:=0.
		for i in line.size():
			if i:length+=line[i].distance_to(line[i-1])
			var axis:=line[maxi(0,i-1)].direction_to(line[mini(i+1,line.size()-1)])
			var a:=axis.cross(guide).normalized()
			var b:=axis.cross(a)
			for j in n+1:
				var t:=float(j)/n
				var normal:=a*cos(t*TAU)+b*sin(t*TAU)
				var r:=radius*(1.+.136*sin(t*TAU*5.) if flute else 1.)
				pts.append(line[i]+normal*r)
				nr.append(normal)
				uv.append(Vector2(t*radius*TAU,length)*2.)
				if i>0 and j<n:
					var at:=start+i*(n+1)+j
					cells.append_array(PackedInt32Array([at-n-1,at,at+1,at-n-1,at+1,at-n]))
	func finish(g,stage:Node3D,colour:String,power:=0.):
		var data:=[]
		data.resize(Mesh.ARRAY_MAX)
		data[Mesh.ARRAY_VERTEX]=pts
		data[Mesh.ARRAY_NORMAL]=nr
		data[Mesh.ARRAY_TEX_UV]=uv
		data[Mesh.ARRAY_INDEX]=cells
		var model:=ArrayMesh.new()
		model.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,data)
		return g.mesh(stage,model,Vector3.ZERO,Vector3.ONE,colour,power)

func inlay(colour:String,pts:PackedVector3Array,r:float,norm:=U,count:=10,twist:=false):
	if not engravings.has(colour):engravings[colour]=Wires.new()
	engravings[colour].braid(pts,r,norm,count,twist)

static func rim(at:float,extra:=.0)->Vector3:
	if at<JOIN:return Vector3(LIP-at,.0,R+extra)
	if at>TOTAL-JOIN:return Vector3(LIP-(TOTAL-at),.0,-R-extra)
	var angle:=(at-JOIN)/R
	return C+Vector3(-sin(angle),0,cos(angle))*(R+extra)

func _floor(g,deck:Node3D):
	# Boards run continuously on the metal subframe, with two inlaid contours.
	var shape:=PackedVector3Array()
	var mesh:=SurfaceTool.new()
	mesh.begin(Mesh.PRIMITIVE_TRIANGLES)
	for k in 121:shape.append(rim(k*TOTAL/120.,.067))
	for i in shape.size():
		var a:=shape[i]
		var b:=shape[(i+1)%shape.size()]
		for p in [a,b,C]:
			mesh.set_normal(U)
			mesh.set_uv(Vector2(p.z,p.x)*1.45)
			mesh.add_vertex(p+U*.022)
		var face:=U.cross(b-a).normalized()
		for p in [a-U*.16,b,b-U*.16,a-U*.16,a,b]:
			mesh.set_normal(face)
			mesh.set_uv(Vector2((p-C).length(),p.y))
			mesh.add_vertex(p+U*.022)
	mesh.generate_tangents()
	g.mesh(deck,mesh.commit(),Vector3.ZERO,Vector3.ONE,"452420")
	for j in 19:
		var z:=(j-9.)*.155
		var stop:=C.x-sqrt(R*R-z*z)
		inlay("28121c",PackedVector3Array([Vector3(LIP,.021,z),Vector3(stop,.021,z)]),.0029,U,6)
	for ring in [[.873,.044,.0,"b57648"],[.814,.012,.0,BALL],[.112,.019,.0,"b57648"],[.033,.0045,-.138,BALL],[.026,.004,-.192,"a57846"],[-.012,.011,.063,BALL]]:
		var line:=PackedVector3Array()
		for k in 133:line.append(rim(k*TOTAL/132.,ring[2])+U*ring[0])
		inlay(ring[3],line,ring[1],U,16)
	for j in 19:
		var d:=j*TOTAL/18.
		var p:=rim(d)
		var normal:=(rim(d,.1)-p).normalized()
		inlay("b57648",PackedVector3Array([p+U*.057,p+U*.857]),.026,normal,18,true)
		for h in [.129,.794]:
			g.oval(deck,p+U*h,Vector3(.047,.067,.047),BALL)
		if j==18:break
		var span:=TOTAL/18.
		for side in [-1.,1.]:
			var vine:=PackedVector3Array()
			for k in 31:
				var u:=float(k)/30.
				var a:=u*1.7*TAU
				var w:=.116*pow(1.-u,1.28)
				var x:float=.5*span+side*(.083+w*cos(a))
				vine.append(rim(d+x)+U*(.588+.115*sin(a)*(1.-u)+.157*(1.-u)))
			inlay(BALL,vine,.009,normal,8)
		var eye:=PackedVector3Array()
		for k in 41:
			var u:=k*TAU/40.
			eye.append(rim(d+span*.5+.112*sin(u)*(.82+.18*cos(u)))+U*(.451-.282*cos(u)))
		inlay("a57846",eye,.014,normal,10)
		var crown:=rim(d+span*.5)+U*.456
		g.oval(deck,crown,Vector3(.021,.086,.021),BALL)
		g.oval(deck,crown,Vector3(.023,.026,.023),"ffb661",1.761)
	for s in [-1.,1.]:
		var p:=Vector3(-2.314,0,.967*s)
		inlay(BALL,PackedVector3Array([p,p+U*2.52]),.052,Vector3.RIGHT,24,true)
		g.oval(deck,p+U*2.506,Vector3(.089,.081,.089),BALL)
		var top:=Vector3(-3.456,.0,s*R)
		inlay("b57648",PackedVector3Array([top+U*.85,top+U*1.216]),.042,Vector3.RIGHT,20,true)
		g.oval(deck,top+U*1.208,Vector3(.114,.075,.114),BALL)
		g.oval(deck,top+U*1.36,Vector3(.085,.165,.085),"ffbf77",3.48)
		g.oval(deck,top+U*1.526,Vector3(.097,.052,.097),BALL)
		g.oval(deck,top+U*1.595,Vector3(.023,.065,.023),BALL)
		for n in 4:
			var arm:=top+.082*Vector3(cos(n*PI*.5),0,sin(n*PI*.5))
			inlay("a57846",PackedVector3Array([arm+U*1.226,arm+U*1.506]),.008,Vector3.FORWARD,7)
		g.lamp(deck,top+U*1.364,"ffb060",2.477,1.68)
	for h in [2.474,2.565]:
		inlay(BALL,PackedVector3Array([Vector3(-2.326,h,-1.048),Vector3(-2.326,h,1.048)]),.022,U,12)
	for colour in engravings:engravings[colour].finish(g,deck,colour)
	engravings.clear()
	g.batch(deck)

func _drapes(g,p:Node3D):
	var shape:=SurfaceTool.new()
	shape.begin(Mesh.PRIMITIVE_TRIANGLES)
	for j in 39:
		for k in 81:
			for d in [Vector2.ZERO,Vector2.RIGHT,Vector2.ONE,Vector2.ZERO,Vector2.ONE,Vector2.DOWN]:
				var uv:Vector2=(Vector2(k,j)+d)/Vector2(81,39)
				shape.set_normal(Vector3.RIGHT)
				shape.set_uv(uv)
				shape.add_vertex(Vector3(-2.3,2.644-2.603*uv.y,uv.x-.5))
	shape.index()
	var mesh:=shape.commit()
	for side in [-1.,1.]:
		var drape:MeshInstance3D=g.mesh(p,mesh,Vector3.ZERO,Vector3.ONE,"65162b")
		drape.extra_cull_margin=1.5
		var mat=ShaderMaterial.new()
		mat.shader=CYL
		mat.set_shader_parameter("side",side)
		drape.material_override=mat
		panels.append(mat)

func build(g,p:Node3D):
	table=g.group(p)
	table.name="GrandLoggia"
	_floor(g,table)
	_drapes(g,table)
	_profile(g,table)
	guest_light=g.lamp(table,Vector3(-4.079,1.35,-1.19),"ffb274",2.88,.648)
	guest_light.light_specular=1.5

func test(p:Vector3)->bool:
	if p.x> -2.052:return false
	if open<.8:return true
	if p.x> -2.721:return absf(p.z)>.621
	var d:=Vector2(maxf(.0,C.x-p.x),p.z)
	if resting or (occupied and not leave and path>=MARKS.size()-1):
		var delta:=Vector2(p.x-ANCHOR.x,p.z-ANCHOR.z)
		var span:=Vector2(.72,-.694)
		var a:=delta-span*clampf(delta.dot(span),-.497,.233)
		if a.length()<.32:return true
	return d.length()>R-.223

func _veil(g,goal:float,dt:float):
	var prev:=open
	open=move_toward(open,goal,dt*1.04)
	if prev==open:return
	var t:=smoothstep(.0,1.,open)
	for cloth in panels:
		cloth.set_shader_parameter("parted",t)
		cloth.set_shader_parameter("quiet",1. if g.reduced else .0)

const ANCHOR:=Vector3(-4.733,.024,-.658)
const MARKS:=[Vector3(-.499,.024,-.362),Vector3(-1.63,.024,-.341),Vector3(-2.804,.024,-.337),Vector3(-3.732,.024,-.643),ANCHOR]
var shore:ShaderMaterial
var still:Node3D
var turn:=.0
var lane:=0.
var visited:=false

func _profile(g,p:Node3D):
	# The full-length print retains the transparent margins of the signed
	# 1456 × 2184 original. Its visible silhouette spans rows 109–2073.
	still=g.group(p,ANCHOR)
	still.name="NightService"
	still.rotation.y=.767
	var paper:=QuadMesh.new()
	var height:=1.595*2184./1965.
	var ankle:=height*(2074./2184.-.5)+.003
	paper.size=Vector2(height*2./3.,height)
	var stock=preload("foils.gd").ink("gal/umiri_balcony")
	for k in [1,0]:
		var card:MeshInstance3D=g.mesh(still,paper,Vector3(0,ankle,-.005*k),Vector3.ONE,"ffffff")
		var m:=ShaderMaterial.new()
		m.shader=preload("standee.gdshader")
		m.set_shader_parameter("print_image",stock)
		m.set_shader_parameter("outline",Vector2(.00375,.0025))
		m.set_shader_parameter("depth",float(k))
		card.material_override=m
	still.hide()
	note=g.group(still,Vector3(.0,-.002,.0))
	g.oval(note,Vector3(0.,.003,0.),Vector3(.165,.003,.147),"251119a0")

func connect_set(g,rides:Node3D):
	fair=rides
	# A separate lower run of arches passes under the viewing deck.
	viaduct=g.group(g.city)
	viaduct.name="Viaduct"
	var road:=Wires.new()
	var trim:=Wires.new()
	var limb:=Wires.new()
	for n in range(-7,8):
		var z:=n*4.8
		var arch:=PackedVector3Array()
		for j in 33:
			var a:=PI*j/32.
			arch.append(Vector3(-7.716,-3.073+2.4*sin(a),z+2.4*cos(a)))
		road.braid(arch,.145,Vector3.RIGHT,12,false)
		var rib:=arch.duplicate()
		for j in rib.size():rib[j]+=Vector3(.15,.0,.0)
		trim.braid(rib,.016,Vector3.RIGHT,8,false)
		var post:=Vector3(-7.716,-2.52,z+2.4)
		road.braid(PackedVector3Array([post-6.*U,post+2.1*U]),.211,Vector3.RIGHT,10,true)
		var lamp:=post+2.198*U
		for j in 3:g.oval(viaduct,lamp+Vector3(.027,.064*j,0),Vector3(.057,.035,.055),"ffcf7b",2.5)
		limb.braid(PackedVector3Array([lamp+Vector3(0,.76,0),lamp]),.025,Vector3.FORWARD,8,false)
		g.oval(viaduct,lamp+U*.793,Vector3(.072,.133,.072),"ffde9c",2.6)
	for y in [-.616,-.444]:
		road.braid(PackedVector3Array([Vector3(-7.716,y,-35.),Vector3(-7.716,y,35.)]),.081,U,12,false)
		trim.braid(PackedVector3Array([Vector3(-7.62,y,-35.),Vector3(-7.62,y,35.)]),.018,U,6,false)
	road.finish(g,viaduct,"332234")
	limb.finish(g,viaduct,"774d3f")
	trim.finish(g,viaduct,"f59a6d",.332)
	g.batch(viaduct)
	# Tiny warm practical lights and their cables just ahead of the stars.
	sparks=g.group(g.city)
	var bank:=QuadMesh.new()
	bank.size=Vector2(96.,34.)
	shore=ShaderMaterial.new()
	shore.shader=preload("quayside.gdshader")
	var shore_view:MeshInstance3D=g.mesh(sparks,bank,Vector3(-16.484,-13.,0.),Vector3.ONE,"472c4f")
	shore_view.rotation.y=PI*.5
	shore_view.material_override=shore
	shore_view.cast_shadow=0
	for j in 4:
		var pt:=Vector3(-22.451,7.53+sin(j*4.2)*1.463,-12.34+j*9.774)
		g.bar(sparks,pt,pt+U*12.,.009,"32192c")
		g.drum(sparks,pt,.121,.162,"453753",.0,1.43)
		g.oval(sparks,pt-U*.147,Vector3(.121,.168,.121),"ffd486",3.45)
	g.batch(sparks)

func enter(g,i:int,roof:bool):
	visited=i==2 and not roof
	if is_instance_valid(viaduct):
		viaduct.visible=visited
		sparks.visible=visited
	if visited:
		fair.visible=true
		for bay in g.skyline:
			if bay[0].position.x<0:bay[0].visible=bay[1]<3.
		g.film_sky[0].set_shader_parameter("scene",1)
	if is_instance_valid(still):
		still.visible=false
		resting=false
		turn=0.
	if visited and not g.cleared_here():_veil(g,0.,2.)
	if i!=2 and not occupied:path=0
	if not visited and occupied:leave=true

func motion(g,dt:float):
	if not visited:return
	shore.set_shader_parameter("clock",g.clock)
	lane=fposmod(lane+dt*4.986,4.8)
	viaduct.position.z=lane
	if g.phase=="walk" and g.cleared_here() and (g.pos.z<3.6 or open>.0):
		if open==.0:g.sfx("paper")
		_veil(g,1.,dt)
	if g.phase not in ["intro","walk"]:
		resting=false
		still.hide()

func guide(g,dt:float)->bool:
	if not is_instance_valid(table):return false
	var who:Node3D=g.umi
	if not occupied:
		if not visited or g.phase!="walk" or g.crossing or open<.74:return false
		if g.pos.x>-.744 or absf(g.pos.z)>1.718:return false
		occupied=true
		leave=false
		path=0
		g.person_walk=false
		g.host.perform(who,"walk",7.,Vector3(-1.2,1.482,.0))
	if not leave and (not visited or g.pos.x>.53 or (g.pos.x>-.51 and absf(g.pos.z)>1.735)):
		leave=true
		path=clampi(path-1,0,MARKS.size()-1)
		if not resting:g.host.perform(who,"walk",7.,Vector3(0,1.482,.0))
	if resting:
		still.scale.x=.046+.954*sin(1.571*smoothstep(.0,.958,turn))
	if turn>.0 and leave:
		turn=maxf(.0,turn-dt*4.23)
		if turn<=.0:
			resting=false
			still.hide()
			g.host.perform(who,"walk",7.,Vector3(0,1.432,0))
		return true
	if resting:
		turn=minf(1.,turn+dt*4.23)
		who.gaze=Vector3(-14.,2.738,1.5)
		return true
	if path<0:
		occupied=false
		g.person_walk=true
		g.companion_target=Vector3(-.486,.024,-3.27) if visited else Vector3(-.38,.024,-2.62 if who.position.z<0. else 2.19)
		return false
	var target:Vector3=table.to_global(MARKS[path])
	var delta:Vector3=target-who.global_position
	if delta.length()<.042:
		path+=-1 if leave else 1
		if path>=MARKS.size():
			resting=true
			still.scale.x=.046
			still.show()
			who.global_position=target
			g.host.perform(who,"idle",9.,Vector3(-14.,2.738,1.5))
		return true
	who.rotation.y=rotate_toward(who.rotation.y,atan2(delta.x,delta.z),dt*6.17)
	who.gaze=target+U*1.487
	who.global_position=who.global_position.move_toward(target,dt*(2.86 if leave else 1.988))
	return true
