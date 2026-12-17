extends RefCounted

# Ten suspension wires, ten contact sheets per wire. The water samples
# these same negatives and spacings along the player's reflected gaze.
const Plate=preload("argent/plates.gd")
const Stock=preload("argent/saint_elmo.gdshader")
const WIDTH:=1.055
const PITCH:=1.208
const HEIGHT:=.673
const START:=-39.418
const Z_STEP:=1.251
var mount:Node3D
var sheet:ShaderMaterial
var bath:ShaderMaterial
var gobo:Array=[]

func _height(row:int,x:float)->float:
	return 3.876+.317*sin(float(row)*1.77+.41)+.031*x*x

func _add_strip(batch:SurfaceTool,left:Vector3,right:Vector3,f:Vector3):
	for pt in [left,right,right+f,left,right+f,left+f]:batch.add_vertex(pt)

func _clip(batch:SurfaceTool,p:Vector3):
	_add_strip(batch,p+Vector3(-.019,.054,.018),p+Vector3(.019,.054,.018),Vector3(.0,-.151,.018))
	_add_strip(batch,p+Vector3(-.019,.054,-.019),p+Vector3(.019,.054,-.019),Vector3(.0,-.151,-.016))
	_add_strip(batch,p+Vector3(-.019,.054,.018),p+Vector3(.019,.054,.018),Vector3(.0,.0,-.037))

func _page(batch:SurfaceTool,row:int,slot:int,z:float):
	var x:float=(slot-4.5)*PITCH
	for i in 6:
		for j in 4:
			for corner in [Vector2.ZERO,Vector2.RIGHT,Vector2.ONE,Vector2.ZERO,Vector2.ONE,Vector2.DOWN]:
				var uv:Vector2=(Vector2(i,j)+corner)/Vector2(6.,4.)
				var at:float=x+(uv.x-.5)*WIDTH
				batch.set_uv(uv)
				batch.set_uv2(Vector2(row,slot))
				batch.add_vertex(Vector3(at,_height(row,at)-uv.y*HEIGHT,z))

func _bundle(batch:SurfaceTool,m:Material):
	var item:=MeshInstance3D.new()
	mount.add_child(item)
	item.mesh=batch.commit()
	item.material_override=m
	item.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	item.gi_mode=GeometryInstance3D.GI_MODE_DISABLED

func _emulsion(tex:Texture2DArray,liquid:bool)->ShaderMaterial:
	var m:=ShaderMaterial.new()
	m.shader=Stock
	m.set_shader_parameter("develop",tex)
	m.set_shader_parameter("wet",liquid)
	m.set_shader_parameter("spec",Vector4(WIDTH,HEIGHT,PITCH,Z_STEP))
	m.set_shader_parameter("first",START)
	return m

func _lamp(g,side:float,row:int):
	var coord:=Vector3(side*5.998,4.179,START-row*Z_STEP-.438)
	var socket:=Node3D.new()
	mount.add_child(socket)
	socket.position=coord
	var hood=Plate.metal(socket,"Cage",Vector3(.0,.149,.0))
	hood.scale=Vector3.ONE*.768
	var cord=g.drum(socket,Vector3(.0,2.076,.0),.012,4.156,"362530")
	cord.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var pool=g._pool(socket,Vector3(.0,-.33,.0),"ff2e19",5.147,4.33,false)
	pool.light_specular=.71
	var filter=Plate.beam(socket,Vector3(-side*1.65,-2.137,.0),4.92,.046,1.113,"ff3217",.14)
	filter.rotation.z=-side*.726
	gobo.append([pool,filter.material_override])

func install(g):
	mount=Node3D.new()
	g.root.add_child(mount)
	var pages:Array[Image]=[]
	for i in 10:
		var tex=Plate.archive(i)
		if not tex:return
		var page:Image=tex.get_image()
		if page==null or page.is_empty():return
		if page.is_compressed():page.decompress()
		page.convert(Image.FORMAT_RGB8)
		page.resize(448,252,Image.INTERPOLATE_BILINEAR)
		page.generate_mipmaps()
		pages.append(page)
	var reel:=Texture2DArray.new()
	if reel.create_from_images(pages)!=OK:return
	sheet=_emulsion(reel,false)
	bath=_emulsion(reel,true)
	var wire:=SurfaceTool.new()
	var clip:=SurfaceTool.new()
	var photos:=SurfaceTool.new()
	for batch in [wire,clip,photos]:batch.begin(Mesh.PRIMITIVE_TRIANGLES)
	for row in 10:
		var z:=START-row*Z_STEP
		for k in 50:
			var x1:=-7.435+float(k)*.2974
			var x2:=x1+.2974
			var p1:=Vector3(x1,_height(row,x1),z)
			var p2:=Vector3(x2,_height(row,x2),z)
			_add_strip(wire,p1,p2,Vector3(.0,.022,.0))
			_add_strip(wire,p1,p2,Vector3(.0,.0,.023))
		for slot in 10:
			_page(photos,row,slot,z)
			for signum in [-1.,1.]:
				var x:float=(slot-4.5)*PITCH+signum*.331
				_clip(clip,Vector3(x,_height(row,x),z))
	for c in [wire,clip]:
		var frame:=StandardMaterial3D.new()
		frame.cull_mode=BaseMaterial3D.CULL_DISABLED
		frame.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
		frame.albedo_color=Color("a79488") if c==clip else Color("573237")
		_bundle(c,frame)
	_bundle(photos,sheet)
	for i in 4:_lamp(g,-1. if i%2==0 else 1.,(i*3+1)%10)
	var wet:=MeshInstance3D.new()
	var plane:=PlaneMesh.new()
	plane.size=Vector2(12.97,15.483)
	mount.add_child(wet)
	wet.position=Vector3(.0,.0093,-43.932)
	wet.mesh=plane
	wet.material_override=bath
	wet.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func tick(at:Vector3,clock:float):
	if not bath:return
	mount.visible=absf(at.z+43.932)<28.
	if not mount.visible:return
	bath.set_shader_parameter("time",clock)
	sheet.set_shader_parameter("time",clock)
	for i in gobo.size():
		var wind:=sin(clock*1.071+float(i)*2.531)
		gobo[i][0].light_energy=4.33+.218*wind
		gobo[i][1].set_shader_parameter("strength",.152+.014*wind)

