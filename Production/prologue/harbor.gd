extends "res://prologue/atelier.gd"

const SKY=preload("res://prologue/estuary.gdshader")
const SUN=Vector3(-17.51,12.15,96.)
var harbor:Node3D
var ferry:Node3D
var gulls:=[]
var boats:=[]
var bulbs:=[]
var tow:Node3D
var sash:Node3D
var elapsed:=0.
var key_light:DirectionalLight3D
var curtains:=[]
var shuttered:=false
var tint:=Color("ffb475")

func begin(stage):
	g=stage
	g.env.background_color=Color("fab28d")
	g.env.ambient_light_color=Color("a1c6ec")
	g.env.ambient_light_energy=.60
	g.env.tonemap_exposure=1.31
	g.env.glow_intensity=.33
	g.env.glow_hdr_threshold=1.52
	g.cam.far=188.
	key_light=DirectionalLight3D.new()
	add_child(key_light)
	key_light.rotation=Vector3(-.314,-.44,0.)
	key_light.light_energy=2.02
	key_light.light_color=Color("ffbd86")
	key_light.shadow_enabled=true
	key_light.directional_shadow_max_distance=38.
	key_light.shadow_opacity=.78
	key_light.light_angular_distance=1.67
	harbor=group(self,Vector3(0,-1.,7.8),"BayAtSix")
	harbor.rotation.y=PI
	var dome:=SphereMesh.new()
	dome.radius=162.
	dome.height=324.
	dome.radial_segments=80
	dome.rings=44
	var sky=mesh(harbor,dome,Vector3.ZERO,IVORY)
	sky.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var m=ShaderMaterial.new()
	m.shader=SKY
	m.set_shader_parameter("sun",SUN)
	sky.material_override=m
	var w=panel(harbor,Vector3(0,-1.682,-60.),Vector2(246,131),SKY,{"water":true,"sun":SUN})
	w.rotation.x=-PI*.5
	# The same quay, boats and lighthouse coordinates as the final group photograph.
	# Extend the stonework and the illuminated coping by one full mooring
	# span. Keep the left abutment and the camera-facing edge fixed.
	# The rotated keeper's cottage and shrubs reach x -5.131, z -23.853.
	const PITCH:=1.58
	const LEFT:=-30.5
	const RIGHT:=-5.50+PITCH
	const MIDDLE:=(LEFT+RIGHT)*.5
	const FRONT:=-19.9405
	const BACK:=-24.6395
	box(harbor,Vector3(MIDDLE,-1.413,(FRONT+BACK)*.5),Vector3(RIGHT-LEFT,.88,FRONT-BACK),"68586a")
	box(harbor,Vector3(MIDDLE,-.928,-20.),Vector3(RIGHT-LEFT,.116,.091),"ffce95",false,.41)
	for i in range(-1,15):
		var x:=-6.27-i*PITCH
		box(harbor,Vector3(x,-1.48,-19.94),Vector3(.22,1.18,.25),"302945")
		ring(harbor,Vector3(x,-1.38,-19.74),.207,.07,"2b3247").rotation.x=PI*.5
		rod(harbor,Vector3(x,-.86,-20.),.109,.205,GOLD)
		if i%4==1:
			rod(harbor,Vector3(x,-.05,-20.),.035,2.18,BLUE)
			ball(harbor,Vector3(x,1.043,-20.),Vector3.ONE*.128,"ffd99a",2.)
	prop(harbor,"lighthouse",Vector3(-7.07,-.992,-21.83),5.516,-.68)
	for a in [[7.654,-14.70,3.561,-.824],[13.81,-17.812,2.826,1.124],[4.3,-29.1,2.45,-.4]]:
		boats.append(prop(harbor,"sailboat",Vector3(a[0],-1.94,a[1]),a[2],a[3]))
	prop(harbor,"clock-tower",Vector3(23.751,-1.511,-35.73),9.31,-.635)
	for i in range(3):
		var path:=PackedVector2Array([Vector2(-113.,-6.),Vector2(113.,-6.)])
		for j in range(168,-1,-1):
			var x:=-113.+226.*j/168.
			var h=pow(maxf(0.,.52+.29*sin(.12*x+.7*i)+.21*sin(.217*x+.57*i)+.092*cos(x*.78)),1.46)
			path.append(Vector2(x,-.81+h*(10.3-i*2.72)))
		var shape:=SurfaceTool.new()
		shape.begin(Mesh.PRIMITIVE_TRIANGLES)
		for a in Geometry2D.triangulate_polygon(path):shape.add_vertex(Vector3(path[a].x,path[a].y,-102.+i*16.))
		shape.generate_normals()
		var ridge=mesh(harbor,shape.commit(),Vector3.ZERO,["e6a19d","ba92a6","716c90"][i],.52)
		ridge.material_override.cull_mode=BaseMaterial3D.CULL_DISABLED
		ridge.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var rng=RandomNumberGenerator.new()
	rng.seed=826
	box(harbor,Vector3(0,-1.697,-49.77),Vector3(146.,.69,8.3),"545570")
	for i in 43:
		var x:=-65.+i*3.0
		var h:=rng.randf_range(.653,2.41)
		var z:=rng.randf_range(-51.15,-47.47)
		box(harbor,Vector3(x,h*.5-1.21,z),Vector3(2.87,h,2.03),["645374","886377","766784"][i%3],false,.24)
		box(harbor,Vector3(x,h-1.21,z),Vector3(3.,.11,2.24),"da8273",false,.36)
		for j in 4:
			box(harbor,Vector3(x-.94+j*.65,-1.2+.63*h,z+1.034),Vector3(.38,h*.26,.03),"ffd8a3" if rng.randf()>.43 else "4a435d",false,1.12 if j%2 else .55)
	_ferry()
	_bank(harbor,true)
	_bank(ferry,false)
	for deck in ferry.get_children():
		if deck is Node3D and deck.get_child_count()>0:_bank(deck,false)
	for i in 9:
		var gull=group(harbor,Vector3(i*1.3-15,3.+sin(i*2.4),-35.+sin(i*1.78)*12.))
		for a in [-1.,1.]:
			var wing=group(gull)
			ball(wing,Vector3(a*.114,.02,0),Vector3(.144,.021,.045),"544661")
			ball(wing,Vector3(a*.303,-.015,0),Vector3(.142,.016,.039),"544661").rotation.z=-.29*a
		gulls.append(gull)

# Batch only geometry attached directly to a non-deforming frame. Boats,
# gull wings and moving parent frames keep their own animation transforms.
# Divide the skyline into three culling cells. In each one the lit windows,
# dark panes, roofs and walls retain their exact original materials.
func _bank(parent:Node3D,shore:bool)->void:
	var rows:={}
	var unit:=BoxMesh.new()
	unit.size=Vector3.ONE
	for leaf in parent.get_children():
		if not leaf is MeshInstance3D or leaf.get_child_count() or not leaf.visible:continue
		var source:=leaf as MeshInstance3D
		var glow:=source.material_override
		var geometry:=source.mesh
		var local:=source.transform
		var cell:=-1
		if shore and local.origin.z< -45.:
			# The far silhouettes are untextured, self-lit boxes. Scaling
			# the prototype preserves face normals and the full pane UVs.
			if not (geometry is BoxMesh and glow is StandardMaterial3D and glow.emission_enabled and not glow.albedo_texture):continue
			cell=floori((local.origin.x+66.)/45.)
			local.basis=local.basis.scaled_local(geometry.size)
			geometry=unit
		if not (geometry is BoxMesh or geometry is TorusMesh or geometry is CylinderMesh or geometry is SphereMesh):continue
		var key:=[geometry,glow,cell,source.layers,source.cast_shadow,source.gi_mode]
		if not rows.has(key):rows[key]=[]
		rows[key].append([source,local])
	for key in rows:
		var row:Array=rows[key]
		if row.size()<2:continue
		var stream:=MultiMesh.new()
		stream.transform_format=MultiMesh.TRANSFORM_3D
		stream.mesh=key[0]
		stream.instance_count=row.size()
		var extent:=AABB()
		for i in row.size():
			var matrix:Transform3D=row[i][1]
			stream.set_instance_transform(i,matrix)
			var world:AABB=matrix*stream.mesh.get_aabb()
			extent=world if i==0 else extent.merge(world)
		stream.custom_aabb=extent
		var bank:=MultiMeshInstance3D.new()
		bank.multimesh=stream
		bank.material_override=key[1]
		bank.layers=key[3]
		bank.cast_shadow=key[4]
		bank.gi_mode=key[5]
		parent.add_child(bank)
		for pair in row:pair[0].free()

func _ferry():
	ferry=group(harbor,Vector3(0,-1.764,-33.))
	var hull=bezel(ferry,Vector3(0,.313,0),Vector3(9.5,.88,2.67),.42,"244163")
	box(ferry,Vector3(0,.42,0),Vector3(9.48,.123,2.68),"d5543c")
	bezel(ferry,Vector3(0,.82,0),Vector3(8.9,.28,2.69),.112,"ffdec1")
	for i in 2:
		var b=group(ferry,Vector3(-i*.66,1.31+i*.83,0))
		box(b,Vector3.ZERO,Vector3(7.68-i*2.22,.83,2.48),IVORY)
		for j in range(12-i*4):
			box(b,Vector3(-3.36+.608*j+i*1.12,.091,1.249),Vector3(.435,.33,.038),"3c4960")
		box(b,Vector3(0,.462,0),Vector3(8.04-i*2.2,.112,2.65),"c96b58")
	rod(ferry,Vector3(-1.35,2.817,0),.425,1.194,"dd5641")
	rod(ferry,Vector3(-1.35,3.265,0),.448,.329,BLACK)
	for i in 2:
		rod(ferry,Vector3(2.15,2.723,0),.036,2.343,BLUE)
		beam(ferry,Vector3(1.657,3.646,0),Vector3(2.716,3.646,0),.041,BLUE)
	for i in 6:
		ring(ferry,Vector3(i*1.414-3.56,1.04,1.339),.135,.04,"da542b").rotation.x=PI*.5

func _process(dt):
	elapsed+=dt
	for i in boats.size():
		boats[i].rotation.z=cos(elapsed*1.08+i)*.027
		boats[i].position.y=-1.94+.039*sin(elapsed*.873+i)
	ferry.position.x=2.36+sin((elapsed-10.)*.034)*13.
	ferry.position.y=-1.746+sin(elapsed*1.33)*.036
	for i in gulls.size():
		var bird=gulls[i]
		bird.position.x=fmod(elapsed*1.248+i*1.3,51.)-22.
		bird.rotation.y=sin(elapsed*.322)*.971
		bird.get_child(0).rotation.z=.15+sin(elapsed*4.67+i)*.331
		bird.get_child(1).rotation.z=-bird.get_child(0).rotation.z
