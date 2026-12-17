extends RefCounted
# Reversible short-lived props. A shared clock runs forward during play
# and backward for one reprise. Stamps are never advanced by wall time.
const Deck=preload("res://episodes/gala/loge.gd")
const Frost=preload("res://episodes/gala/pour.gdshader")
var hall
var g
var time:=0.
var tint_cache:={}
var events:=[]
var haze:=[]
var glints:=[]
var metal:ArrayMesh
var flake:ArrayMesh
var corona:ArrayMesh
var bursts:=[]

# Every splinter cluster shares one mesh. Its local time is reversible
# like the glass and the character ensemble, including a missed cue.
func _star()->ArrayMesh:
	var t:=SurfaceTool.new()
	t.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 17:
		var turn:=float(i)*2.39996
		var reach:=.47+.536*(.5+.5*cos(i*1.79))
		for q in [Vector2(0,0),Vector2(-1,.31),Vector2(0,1),Vector2(0,0),Vector2(0,1),Vector2(1,.31)]:
			t.set_uv(q)
			t.set_uv2(Vector2(fposmod(i*.4327,1.),fposmod(i*.8341,1.)))
			t.add_vertex(Vector3(cos(turn),sin(turn),reach))
	return t.commit()

func flourish(where:Vector3):
	var ink:=ShaderMaterial.new()
	ink.shader=preload("res://episodes/gala/foil.gdshader")
	ink.set_shader_parameter("strength",.32 if g.host.controls.prefs.reduced else .947)
	var fan=_add(hall.shards,corona,ink)
	fan.custom_aabb=AABB(Vector3(-1.3,-1.6,-1.2),Vector3(2.6,3.2,2.4))
	fan.position=where
	fan.global_basis=g.cam.global_basis*Basis(Vector3.BACK,3.017*time)
	bursts.append([fan,time,ink])

func _facet(leaf:bool)->ArrayMesh:
	var t=SurfaceTool.new()
	t.begin(Mesh.PRIMITIVE_TRIANGLES)
	var a=Vector3(-.28,-.39,.11)
	var b=Vector3(.49,-.25,-.18)
	var c=Vector3(.089,.54,.06)
	if leaf:
		var peak=Vector3(.07,-.1,-.28)
		for p in [a,b,c,peak,b,a,peak,c,b,peak,a,c]:
			t.add_vertex(p)
	else:
		# Small eight-sided flecks of stamped brass.
		for i in 8:
			var m=Vector3(.231,-.53,0).rotated(Vector3.UP,TAU*i/8.)
			var n=m.rotated(Vector3.UP,PI*.25)
			for p in [m,n,m+Vector3.UP,n,n+Vector3.UP,m+Vector3.UP,Vector3(0,.47,0),m+Vector3.UP,n+Vector3.UP]:
				t.add_vertex(p)
	t.generate_normals()
	return t.commit()

func mount(game):
	g=game
	hall=game.loge
	metal=_facet(false)
	flake=_facet(true)
	corona=_star()

func palette(camera:Camera3D)->Node3D:
	var swatch=g.group(camera,Vector3(0,0,-1.))
	swatch.scale=Vector3.ONE*.056
	var tint=Color(1.51,.915,.296)
	_add(swatch,metal,_finish(tint,false))
	_add(swatch,flake,_finish(tint))
	var streak_sample=streak(swatch,.004,Color(2.4,1.68,.61,.49))
	streak_sample.show()
	var gold=ShaderMaterial.new()
	gold.shader=preload("res://episodes/gala/foil.gdshader")
	gold.set_shader_parameter("age",.043)
	_add(swatch,corona,gold)
	var glass=ShaderMaterial.new()
	glass.shader=Frost
	_add(swatch,QuadMesh.new(),glass)
	for name in ["Smoking","Visage","Porter","Watchlight"]:
		var detail=hall.piece(swatch,name)
		detail.layers=1<<17
		detail.gi_mode=GeometryInstance3D.GI_MODE_DISABLED
	return swatch

func reset():
	for row in bursts:row[0].queue_free()
	bursts.clear()
	for item in events:item[0].queue_free()
	for item in haze:item[0].queue_free()
	for item in glints:item[0].queue_free()
	events.clear()
	haze.clear()
	glints.clear()
	time=.0

func _finish(c:Color,lit:=true)->Material:
	var k=str(c)+str(lit)
	if not tint_cache.has(k):
		var m=StandardMaterial3D.new()
		m.albedo_color=c
		m.cull_mode=BaseMaterial3D.CULL_DISABLED
		if c.a<1.:
			m.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
			m.blend_mode=BaseMaterial3D.BLEND_MODE_ADD
		if lit:
			m.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
		else:
			m.roughness=.193
			m.metallic=.822
			m.emission_enabled=true
			m.emission=c
			m.emission_energy_multiplier=.357
		tint_cache[k]=m
	return tint_cache[k]

func _add(root:Node3D,mesh:Mesh,paint:Material)->MeshInstance3D:
	var m=MeshInstance3D.new()
	root.add_child(m)
	m.mesh=mesh
	m.gi_mode=GeometryInstance3D.GI_MODE_DISABLED
	m.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	m.material_override=paint
	return m

func streak(parent:Node3D,rad:float,c:Color)->MeshInstance3D:
	var geo:=CylinderMesh.new()
	geo.top_radius=rad
	geo.bottom_radius=rad*.87
	geo.radial_segments=5
	geo.rings=0
	geo.height=1.
	var m=_add(parent,geo,_finish(c))
	m.hide()
	return m

func trace(n:Node3D,begin:Vector3,end:Vector3):
	var axis=end-begin
	if axis.length_squared()<.0001:n.hide();return
	n.show()
	var rot=Basis(Quaternion(Vector3.UP,axis.normalized())).scaled_local(Vector3(1.,axis.length(),1.))
	n.transform=Transform3D(rot,(begin+end)*.5)

func flare(start:Vector3,end:Vector3,our:bool):
	var tint0=Color(2.4,1.68,.61,.49) if our else Color(2.4,.25,.054,.61)
	if not our:
		# The impact is drawn by the HUD. Stop the luminous mesh before it
		# fills the near plane or clips through the camera while dodging.
		end=end.move_toward(start,minf(2.04,.33*start.distance_to(end)))
	var n=streak(hall.shards,.004 if our else .006,tint0)
	glints.append([n,time,start,end])
	trace(n,start,end)

func shards(where:Vector3,style:String,count:int):
	var speck=style=="spark"
	var warm=style in ["brass","spark"]
	var holder=g.group(hall.shards,where)
	var bits:=[]
	for i in count:
		var casing=style=="brass"
		var coat=Color(1.51,.915,.296) if warm else (Color(1.69,1.351,.81) if i%3==0 else Color(.621,.826,.957))
		var n=_add(holder,metal if casing else flake,_finish(coat,speck))
		var t=randf_range(.021,.072) if not casing else .010
		if style=="glass" and i%4==0:t*=1.84
		var direction=Vector3(randf_range(-1.,1.),randf_range(.29,.891),randf_range(-1.,1.)).normalized()
		n.scale=Vector3(.008,.165,.007) if speck else Vector3.ONE*t
		var speed=direction*randf_range(1.15,5.5)
		if casing:speed=g.cam.global_basis*Vector3(1.39,.943,.313)
		bits.append([n,speed,randf_range(-18.,21.),n.scale])
	events.append([holder,time,bits,.5 if speck else 1.83,maxf(0.,where.y)-.035])
	if not speck and not warm:
		mist(where,2.93 if style=="glass" else 3.74,style=="glass")

func mist(where:Vector3,radius:float,warm:bool):
	var pool=g.group(hall.shards,where)
	var a:=QuadMesh.new()
	a.size=Vector2.ONE
	var bills:=[]
	for j in 5:
		var m=ShaderMaterial.new()
		m.shader=Frost
		m.set_shader_parameter("seed0",float(j)*.182+where.x)
		m.set_shader_parameter("cloud",Color("cdb99c") if warm else Color("8da0b2"))
		var s=_add(pool,a,m)
		bills.append(s)
	haze.append([pool,time,radius,bills,.0])
	g._lamp(pool,Vector3.UP*.31,"ffdaa6" if warm else "aaccff",2.881,2.75)

func clouded(a:Vector3,b:Vector3)->bool:
	for row in haze:
		if row[4]<.39:continue
		var p:Vector3=row[0].position+Vector3.UP*.614
		var at=Geometry3D.get_closest_point_to_segment(p,a,b)
		if at.distance_to(p)<row[2]*.724*row[4]:return true
	return false

func settle(t:float):
	time=t
	for i in range(bursts.size()-1,-1,-1):
		var row=bursts[i]
		var age:float=time-row[1]
		if age>2.81:
			row[0].queue_free()
			bursts.remove_at(i)
			continue
		row[0].visible=age>=.0 and age<.249
		if row[0].visible:row[2].set_shader_parameter("age",age)
	for i in range(glints.size()-1,-1,-1):
		var row=glints[i]
		var age=time-row[1]
		if age>2.78:
			row[0].queue_free()
			glints.remove_at(i)
			continue
		row[0].visible=age>=0. and age<=.071
		if row[0].visible:trace(row[0],row[2].lerp(row[3],minf(.952,age*13.)),row[3])
	for i in range(haze.size()-1,-1,-1):
		var row=haze[i]
		var age=time-row[1]
		if age>6.731:
			row[0].queue_free()
			haze.remove_at(i)
			continue
		row[0].visible=age>.0 and age<4.
		row[4]=smoothstep(.0,.34,age)*(1.-smoothstep(1.741,3.92,age))
		if not row[0].visible:continue
		var swell=row[2]*(.017+1.43*smoothstep(-.04,1.43,age))
		for j in row[3].size():
			var n=row[3][j]
			n.position=Vector3(sin(j*2.751)*swell*.29,(.382+.166*j)*age*.67,cos(j*2.751)*swell*.347)
			n.scale=Vector3.ONE*swell
			n.material_override.set_shader_parameter("tick",age)
			n.material_override.set_shader_parameter("veil",row[4])
	for i in range(events.size()-1,-1,-1):
		var row=events[i]
		var age=time-row[1]
		if age>row[3]+2.715:
			row[0].queue_free()
			events.remove_at(i)
			continue
		row[0].visible=age>=.0 and age<row[3]
		if not row[0].visible:continue
		var k=1.-smoothstep(row[3]*.52,row[3],age)
		for piece in row[2]:
			var part=piece[0]
			var speed:Vector3=piece[1]
			var y0=float(row[4])
			var stamp=(speed.y+sqrt(maxf(.0,speed.y*speed.y+19.62*y0)))/9.81
			var p:Vector3=speed*age-Vector3.UP*(4.905*age*age)
			if age>stamp:
				var phase=age-stamp
				p=speed*(stamp+.14*phase)
				p.y=maxf(-y0,-y0+phase*(9.81*stamp-speed.y)*.316-4.905*phase*phase)
			part.position=p
			part.rotation=Vector3(.51,1.,.72)*piece[2]*minf(age,stamp+.271)
			part.scale=piece[3]*maxf(.001,k)
