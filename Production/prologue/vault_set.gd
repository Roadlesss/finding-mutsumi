extends "res://prologue/atelier.gd"

const COAT=preload("res://prologue/lido/finish.gd")
const BRASS="metal/d29350"
const BRONZE="metal/764331"
const INK="metal/264255"
const VELVET="velvet/631e2d"
const IVY="oak/2a5365"
const GILT="oak/d69b68"
const BIRCH="oak/efce99"
const OCHRE="oak/ab643e"
const LAND:=2.89
const FOOT:=Vector3(-2.417,0.,-2.824)
const CHUTE:=Vector3(0.,0.,-4.60)
const MOON:=Vector3(-.973,2.819,-20.438)
const SPARK:=Vector3(1.192,4.188,-20.447)
var lot
var chamber:Node3D
var scenery:Node3D
var stars:Node3D
var lamps:Array[Light3D]=[]
var daylight:Node3D
var rim:StandardMaterial3D
var rig:Node3D
var dropcloth:MeshInstance3D

func _build():
	scenery=group(chamber,Vector3.ZERO,"FlyTower")
	_structure()
	_gallery()
	_shores()
	_forest()
	_cove()
	_halo()
	batch(scenery)

func _slab(p:Vector3,size:Vector3,kind:int,tint:String,solid:=false):
	var piece=box(scenery,p,size,"343d43",solid)
	piece.material_override=COAT.coat(kind,Color(tint))

func _structure():
	# A common sill with the original hall, then three full storeys over
	# a recessed equipment floor. No hidden floor spans the gulf.
	_slab(Vector3(0,-.127,-4.203),Vector3(11.59,.254,8.406),0,"d8c0a4",true)
	_slab(Vector3(0,-7.134,-18.682),Vector3(18.712,.358,24.416),0,"ceb096",true)
	_slab(Vector3(0,1.451,-30.533),Vector3(18.74,17.44,.314),1,"677487")
	_slab(Vector3(0,6.216,-.189),Vector3(11.59,7.51,.191),1,"45526d",true)
	for side in [-1.,1.]:
		_slab(Vector3(side*3.335,1.226,-.189),Vector3(4.884,2.452,.191),1,"636871",true)
		_slab(Vector3(side*5.777,4.353,-4.176),Vector3(.226,11.608,8.436),1,"536279",true)
		_slab(Vector3(side*7.478,1.487,-8.194),Vector3(3.422,17.36,.26),1,"627a8a")
		_slab(Vector3(side*9.261,1.487,-19.287),Vector3(.298,17.36,22.698),1,"4e6079")
		for i in 6:
			var z:float=-9.063-4.085*i
			box(scenery,Vector3(side*8.772,1.382,z),Vector3(.249,16.927,.218),INK)
			for y in [-4.111,-.367,4.064,8.615]:
				box(scenery,Vector3(side*8.769,y,z),Vector3(.388,.273,.4),BRONZE)
				if i<5:
					beam(scenery,Vector3(side*8.82,y,z),Vector3(side*8.82,y-3.747,z-4.085),.065,INK)
			if i<5:continue
			for y in [4.064,-.367,-4.111]:
				box(scenery,Vector3(side*8.016,y,-19.242),Vector3(2.179,.274,21.247),IVY)
				box(scenery,Vector3(side*6.916,y,-19.242),Vector3(.103,.163,21.246),GILT)
				_guard(Vector3(side*6.967,y+.116,-29.653),Vector3(side*6.967,y+.116,-8.782))
		# Open stage edge alongside the moving light truck.
		_guard(Vector3(side*5.52,.0,-8.271),Vector3(side*1.754,.0,-8.271),true)
		for i in 2:
			var chest=lot._set_piece(scenery,"Transit",Vector3(side*4.732,.0,-2.277-3.427*i),side*(1.241-.435*i))
			wall(chest,Vector3(0,.441,0),Vector3(1.4,.89,1.164))
			pool(chest,Vector3(.0,.008,0.),Vector2(1.04,.977))
		light(scenery,Vector3(side*4.466,1.944,-2.689),"ffa65c",1.721,5.337)
	_guard(Vector3(-1.754,.0,-8.271),Vector3(1.754,.0,-8.271),true)
	for i in 13:
		var x:float=-5.548+.925*i
		box(scenery,Vector3(x,-2.931,-8.306),Vector3(.162,6.,.237),INK)
	box(scenery,Vector3(.0,-.241,-8.497),Vector3(11.583,.264,.138),BRASS)
	for z in [-1.088,-6.134,-11.179,-16.224,-21.269,-26.314]:
		var half:float=5.57 if z> -8.1 else 9.198
		for y in [8.864,9.698]:
			box(scenery,Vector3(.0,y,z),Vector3(half*2.,.137,.166),INK)
		for j in 18:
			beam(scenery,Vector3(half*(j/9.-1.),8.9 if j%2 else 9.694,z),Vector3(half*((j+1)/9.-1.),9.694 if j%2 else 8.9,z),.041,BRONZE)
	_slab(Vector3(.0,10.156,-15.255),Vector3(18.75,.293,30.60),1,"23334c")
	# Broad pitched skylights: frames and bus bars cast real silhouettes.
	for i in 7:
		var z:float=-3.226-3.97*i
		var x:=2.886 if i<3 else -2.37
		box(scenery,Vector3(x,9.975,z),Vector3(4.164,.074,3.734),"7fc4ff",false,1.923)
		for j in 6:
			box(scenery,Vector3(x-2.068+j*.827,9.868,z),Vector3(.077,.199,3.774),INK)
		for j in 3:
			box(scenery,Vector3(x,9.861,z-1.78+1.78*j),Vector3(4.231,.121,.074),INK)

func _guard(a:Vector3,b:Vector3,solid:=false):
	var turns:=(b-a).normalized()
	var n:=maxi(1,ceili(a.distance_to(b)/1.263))
	if solid:
		var size:Vector3=(b-a).abs()+Vector3(.075,2.373,.075)
		wall(scenery,(a+b)*.5+Vector3.UP*1.176,size)
	for i in n+1:
		var p:Vector3=a.lerp(b,i/float(n))
		rod(scenery,p+Vector3.UP*.491,.027,.982,INK)
		rod(scenery,p+Vector3.UP*.063,.061,.126,BRASS)
		ball(scenery,p+Vector3.UP*.982,Vector3.ONE*.044,BRASS)
	for y in [.228,.569,.982]:
		beam(scenery,a+Vector3.UP*y,b+Vector3.UP*y,.029 if y>.931 else .011,BRASS if y>.931 else INK)
	if solid:
		var toe:=bezel(scenery,(a+b)*.5+Vector3.UP*.04,Vector3(a.distance_to(b)+.089,.08,.061),.02,BRONZE)
		toe.rotation.y=atan2(-turns.z,turns.x)

func _gallery():
	var rise:=CHUTE+Vector3.UP*LAND
	var base:=FOOT
	var incline:=atan2(LAND,4.6)
	var normal:=Vector3.UP.rotated(Vector3.RIGHT,incline)
	var ramp:=wall(scenery,base+rise*.5-normal*.08,Vector3(1.816,.16,rise.length()))
	ramp.rotation.x=incline
	lot._set_piece(scenery,"Bandstand",base)
	for side in [-1.,1.]:
		var fence:=wall(scenery,base+rise*.5+Vector3(side*.834,1.214,.0),Vector3(.111,3.224,rise.length()+.03))
		fence.rotation.x=incline
	# The first landing is wide enough to pass the raised light and reach
	# the staggered, much narrower catwalk. Both paths share stairs.
	box(scenery,Vector3(-1.367,LAND-.128,-8.424),Vector3(3.952,.256,2.),"oak/945b3b",true)
	box(scenery,Vector3(-.234,LAND-.111,-11.862),Vector3(1.686,.222,4.876),"oak/945b3b",true)
	for x in [-1.032,.564]:
		box(scenery,Vector3(x,LAND-.176,-11.863),Vector3(.126,.312,4.879),INK)
		_guard(Vector3(x,LAND,-9.443),Vector3(x,LAND,-14.262),true)
		for z in [-9.553,-13.665]:
			beam(scenery,Vector3(x,LAND-.163,z),Vector3(x,10.047,z),.021,BRONZE)
			rod(scenery,Vector3(x,LAND+1.289,z),.049,.291,BRASS)
	for z in [-8.523,-10.692,-12.86,-14.145]:
		box(scenery,Vector3(-.233,LAND-.218,z),Vector3(1.851,.127,.212),BRONZE)
	_guard(Vector3(-3.292,LAND,-7.446),Vector3(-3.292,LAND,-9.403),true)
	_guard(Vector3(-3.292,LAND,-9.403),Vector3(-1.032,LAND,-9.403),true)
	_guard(Vector3(-1.568,LAND,-7.446),Vector3(.566,LAND,-7.446),true)
	_guard(Vector3(.566,LAND,-7.446),Vector3(.566,LAND,-9.403),true)
	_guard(Vector3(-1.033,LAND,-14.264),Vector3(.567,LAND,-14.264),true)
	for i in 30:
		var z:float=-9.48-.16*i
		box(scenery,Vector3(-.234,LAND+.012,z),Vector3(1.484,.021,.154),"oak/b06f49" if i%4 else "oak/885033")
	for x in [-1.016,.548]:
		for j in 4:
			var z:float=-9.724-j*1.39
			box(scenery,Vector3(x,LAND+.076,z),Vector3(.053,.028,.355),"ffbc75",false,1.714)
	# The landing and tracks have separate overhead supports.
	for x in [-3.265,.529]:
		beam(scenery,Vector3(x,LAND-.166,-7.655),Vector3(x,10.047,-7.655),.028,BRONZE)
	for z in [-.775,-5.712]:
		box(scenery,Vector3(.0,4.806,z),Vector3(10.911,.087,.169),INK)
		for x in [1.474,-2.397]:
			beam(scenery,Vector3(x,4.876,z),Vector3(x,10.047,z),.022,BRONZE)
			rod(scenery,Vector3(x,4.61,z),.267,.325,INK,.0,.518)
			rod(scenery,Vector3(x,4.446,z),.241,.033,"ffd39b",1.868)
			light(scenery,Vector3(x,4.324,z),"ffbe76",1.619,4.42)

func _stitch(st:SurfaceTool,a:Vector3,b:Vector3,c:Vector3,d:Vector3):
	for v in [a,b,c,c,d,a]:
		st.set_uv(Vector2(v.x+v.z*.372,v.y+v.z*.213)*.34)
		st.add_vertex(v)

func _mould(p:Node3D,r:float,y:float,z:float,width:float,thick:float,shade:String,lo:=.0,hi:=PI):
	var id:="jamb"+str(Vector3(r,width,thick))+str(Vector2(lo,hi))
	if not meshes.has(id):
		var st:=SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var bevel:=minf(.028,minf(width,thick)*.232)
		var section:=[Vector2(r+width-bevel,thick),Vector2(r+bevel,thick),Vector2(r,thick-bevel),Vector2(r,bevel),Vector2(r+bevel,0),Vector2(r+width-bevel,0),Vector2(r+width,bevel),Vector2(r+width,thick-bevel)]
		var steps:=maxi(2,ceili((hi-lo)*18.))
		for i in steps:
			var a:=Vector3.RIGHT.rotated(Vector3.BACK,lerpf(lo,hi,i/float(steps)))
			var b:=Vector3.RIGHT.rotated(Vector3.BACK,lerpf(lo,hi,(i+1)/float(steps)))
			for j in section.size():
				var p0:Vector2=section[j]
				var p1:Vector2=section[(j+1)%section.size()]
				_stitch(st,a*p0.x+Vector3.BACK*p0.y,a*p1.x+Vector3.BACK*p1.y,b*p1.x+Vector3.BACK*p1.y,b*p0.x+Vector3.BACK*p0.y)
		st.generate_normals()
		meshes[id]=st.commit()
	mesh(p,meshes[id],Vector3(0,y,z),shade)

func _arch(at:Vector3,yaw:float,r:float,fall:float,wood:String,broken:=false):
	var frame:=group(scenery,at)
	frame.rotation.y=yaw
	var last:float=2.424 if broken else PI
	_mould(frame,r,fall,-.286,.499,.55,wood,.0,last)
	_mould(frame,r-.032,fall,.142,.096,.22,BIRCH,.0,last)
	_mould(frame,r+.421,fall,.142,.119,.214,BRASS,.0,last)
	_mould(frame,r+.109,fall,.219,.078,.118,GILT,.0,last)
	_mould(frame,r+.325,fall,.219,.068,.091,BRONZE,.0,last)
	for j in 17:
		var a:=PI*(j+.5)/17.
		if a>last:break
		var boss:=Vector3.RIGHT.rotated(Vector3.BACK,a)*(r+.259)+Vector3(.0,fall,.34)
		var tile:=bezel(frame,boss,Vector3(.146,.121,.084),.027,BRASS)
		tile.rotation.z=a+.785
		if j==8:tile.scale=Vector3(2.846,2.891,1.544)
	for sign0 in [-1.,1.]:
		var center:=group(frame,Vector3(sign0*(r+.238),.0,.0))
		var h:float=fall*.618 if broken and sign0<0 else fall
		bezel(center,Vector3(.0,h*.5,.0),Vector3(.508,h,.568),.042,wood)
		for i in 3:
			rod(center,Vector3(-.152+.152*i,h*.5,.233),.071,h,BIRCH)
			rod(center,Vector3(-.148+.152*i,h-.136,.233),.085,.116,BRASS)
		for row in [[.125,.246,.921],[.297,.127,.812],[.422,.079,.721],[h-.169,.206,.723],[h-.067,.051,.823],[h+.01,.127,.895]]:
			bezel(center,Vector3(.0,row[0],.0),Vector3(row[2],row[1],row[2]*.905),.016,BRASS if row[1]<.117 else GILT)
		# A salvaged arch rests on triangular timber braces behind its columns.
		box(center,Vector3(.0,.109,-.821),Vector3(.224,.215,2.033),OCHRE)
		beam(center,Vector3(.0,.194,-1.633),Vector3(.0,h*.856,-.292),.083,BRONZE)

func _shores():
	# Separated facades at three distinct depths. Warm aged fluting in front
	# of the distant moonlit frame, with its fly cables and exposed braces.
	_arch(Vector3(-3.515,-2.615,-23.326),.116,2.531,5.183,IVY)
	_arch(Vector3(3.955,-6.896,-25.176),-.187,2.37,6.024,OCHRE)
	_arch(Vector3(-.316,-6.913,-28.163),.031,4.314,10.368,IVY)
	_arch(Vector3(-4.584,-6.913,-17.644),.514,1.848,5.984,IVY,true)
	_arch(Vector3(3.588,-6.909,-14.488),-.38,2.045,4.474,OCHRE)
	box(scenery,Vector3(-3.714,-2.771,-24.047),Vector3(7.066,.333,3.26),IVY)
	for j in 29:
		box(scenery,Vector3(-7.13+j*.244,-2.594,-24.047),Vector3(.238,.033,3.219),OCHRE if j%4 else GILT)
	_guard(Vector3(-6.999,-2.572,-22.513),Vector3(-.404,-2.572,-22.513))
	beam(scenery,Vector3(-7.125,-2.719,-22.423),Vector3(-.323,-2.719,-22.423),.061,BRASS)
	for x in [-5.436,-1.811]:
		box(scenery,Vector3(x,-4.734,-23.441),Vector3(.108,5.884,.106),BRONZE).rotation.z=.778 if x< -4. else -.778
	for x in [-6.444,-.623]:
		rod(scenery,Vector3(x,-4.881,-23.422),.181,4.351,INK)
	for x in [-4.976,5.274]:
		for j in 2:
			lot._set_piece(scenery,"Drape",Vector3(x,3.916-5.576*j,-27.985),-.063 if x>0 else .066)
	for j in 9:
		var x:float=-6.868+1.676*j
		lot._set_piece(scenery,"Transit",Vector3(x,-6.945,-19.992+1.203*sin(j*1.493)),j*.8)
		if j%2:
			lot._set_piece(scenery,"Marconi",Vector3(x,-6.944,-22.893),.412-.137*j)
	for side in [-1.,1.]:
		for j in 3:
			var y:float=-3.979+4.087*j
			for k in 3:
				var z:float=-10.546-6.95*k
				lot._set_piece(scenery,"Transit" if (j+k)%2 else "Marconi",Vector3(side*7.955,y,z),-side*(1.446-.122*j-.219*k))
				var holder:=Vector3(side*7.391,y+1.611,z-.993)
				beam(scenery,holder+Vector3.UP*(5.886 if j==2 else 2.347),holder,.012,INK)
				rod(scenery,holder,.282,.258,BRONZE,0.,.389)
				ball(scenery,holder+Vector3.DOWN*.131,Vector3(.127,.186,.127),"ffc47a",2.149)
				if j==1:light(scenery,holder+Vector3(.0,-.326,.0),"ffa550",2.973,5.199)
	for x in [-5.841,-1.311,3.281,6.519]:
		var y:float=.591 if x<.0 else -3.366
		var z:float=-21.739 if x<.0 else -23.262
		light(scenery,Vector3(x,y,z),"ffc176",4.791,6.189)

func _forest():
	var post:=Vector3(4.787,-6.947,-18.89)
	rod(scenery,post+Vector3.UP*5.946,.212,11.892,INK)
	for j in 7:
		rod(scenery,post+Vector3.UP*(.19+j*1.892),.27,.124,BRASS)
	# The prop spiral is cut cleanly above the landing rather than turning
	# through an unrelated balcony. Each tread overlaps the one below.
	var last:=Vector3.ZERO
	for i in 53:
		var a:float=-.828+i*.206
		var y:float=.196+i*.211
		var direction:=Vector3.RIGHT.rotated(Vector3.UP,a)
		var spoke:=post+Vector3.UP*y
		var step:=bezel(scenery,spoke+direction*1.047,Vector3(1.865,.118,.412),.036,OCHRE if i%3 else GILT)
		step.rotation.y=a
		var rib:=box(scenery,spoke+direction*1.916,Vector3(.119,.14,.429),BRASS)
		rib.rotation.y=a
		var tip:=spoke+direction*1.916
		rod(scenery,tip+Vector3.UP*.453,.023,.918,INK)
		rod(scenery,tip+Vector3.UP*.145,.037,.192,BRASS)
		if i>0:
			beam(scenery,last+Vector3.UP*.923,tip+Vector3.UP*.923,.049,BRASS)
			beam(scenery,last+Vector3.UP*.451,tip+Vector3.UP*.451,.022,INK)
		last=tip
		if i%9==0:
			ball(scenery,tip+Vector3.UP*.923,Vector3.ONE*.085,"ffce92",2.017)
	beam(scenery,last+Vector3.UP*.923,last+Vector3.UP*5.864,.014,BRONZE)
	light(scenery,post+Vector3(-.711,9.491,2.291),"f7b16a",2.563,5.36)
	light(scenery,post+Vector3(-1.2,5.432,2.311),"f7b16a",3.831,6.17)

const BEAM=preload("res://prologue/lido/celestial.gdshader")

func _shine(n:Node3D,p:Vector3,target:Vector3,col:String,strength:float,angle:float)->SpotLight3D:
	var lamp:=SpotLight3D.new()
	n.add_child(lamp)
	lamp.position=p
	lamp.light_color=Color(col)
	lamp.light_energy=strength
	lamp.spot_range=p.distance_to(target)+4.2
	lamp.spot_angle=angle
	lamp.spot_angle_attenuation=.89
	lamp.light_size=.198
	lamp.light_cull_mask=(1<<19)-1
	lamp.look_at(n.to_global(target),Vector3.UP)
	return lamp

func _haze(d:Vector3,span:Vector3,count:int,scale_dust:float):
	var grit:=GPUParticles3D.new()
	rig.add_child(grit)
	grit.name="SilverDust"
	grit.position=d
	grit.amount=count
	grit.lifetime=8.24
	grit.preprocess=1.19
	grit.speed_scale=.62
	grit.visibility_aabb=AABB(-span-Vector3.ONE*2.1,span*2.+Vector3.ONE*4.2)
	var motion:=ParticleProcessMaterial.new()
	motion.emission_shape=ParticleProcessMaterial.EMISSION_SHAPE_BOX
	motion.emission_box_extents=span
	motion.gravity=Vector3(.0,-.027,.0)
	motion.direction=Vector3(.59,.091,.114)
	motion.spread=146.83
	motion.initial_velocity_min=.027
	motion.initial_velocity_max=.267
	motion.scale_min=.253
	motion.scale_max=1.628
	motion.turbulence_enabled=true
	motion.turbulence_noise_scale=2.831
	motion.turbulence_influence_min=.136
	motion.turbulence_influence_max=.346
	var grad:=Gradient.new()
	grad.offsets=PackedFloat32Array([.0,.219,.686,1.])
	grad.colors=PackedColorArray([Color("9dbbd000"),Color("d9ecffba"),Color("ffc678bd"),Color("efb16800")])
	var ramp:=GradientTexture1D.new()
	ramp.gradient=grad
	motion.color_ramp=ramp
	grit.process_material=motion
	var mote:=QuadMesh.new()
	mote.size=Vector2.ONE*scale_dust
	var mat:=ShaderMaterial.new()
	mat.shader=BEAM
	mat.set_shader_parameter("mote",true)
	mat.set_shader_parameter("power",2.389)
	mat.set_shader_parameter("tint",Color("fff8ef"))
	mote.material=mat
	grit.draw_pass_1=mote
	grit.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func _cove():
	rig=group(chamber,Vector3.ZERO,"BlueHour")
	var rows:=[
		[Vector3(3.111,8.807,-14.619),Vector3(-4.088,-3.927,-16.23)],
		[Vector3(-2.29,8.807,-20.913),Vector3(1.925,-3.431,-23.767)],
		[Vector3(-2.587,8.807,-25.328),Vector3(-6.274,-2.264,-25.793)],
		[Vector3(2.59,8.807,-5.991),Vector3(-1.619,.0,-1.743)]]
	for row in rows:
		var from:Vector3=row[0]
		var to:Vector3=row[1]
		lamps.append(_shine(rig,from,to,"88c8ff",10.573,19.1))
		var sheaf:=panel(rig,(from+to)*.5,Vector2(7.941,from.distance_to(to)),BEAM,{"power":.247,"tint":Color("65bdff")})
		sheaf.basis=Basis(Quaternion(Vector3.UP,to.direction_to(from)))
	light(rig,Vector3(-2.74,5.73,-21.362),"84c0ff",5.641,7.667)
	light(rig,Vector3(.164,6.277,-10.651),"9ecffe",2.831,7.381)
	light(rig,Vector3(-3.374,-1.11,-16.149),"63baff",2.72,5.624)
	light(rig,Vector3(1.626,-4.917,-17.234),"ff9f48",4.822,5.87)
	light(rig,Vector3(.297,4.917,-28.612),"76afff",5.411,7.547)
	_haze(Vector3(-.331,3.668,-16.23),Vector3(6.531,4.67,5.937),1001,.035)
	_haze(Vector3(-.214,2.324,-5.01),Vector3(4.659,2.581,4.233),347,.026)

func _star(at:Vector3,r:float,turn:float,parent:Node3D,fill:String)->Node3D:
	var n:=group(parent,at)
	n.rotation.z=turn
	var st:=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 10:
		var a:=Vector3.UP.rotated(Vector3.BACK,i*TAU/10.)*(1. if i%2==0 else .439)
		var b:=Vector3.UP.rotated(Vector3.BACK,(i+1)*TAU/10.)*(.439 if i%2==0 else 1.)
		for p in [Vector3(.0,.0,.341),b,a,Vector3(.0,.0,-.321),a,b]:
			st.set_uv(Vector2(p.x,p.y))
			st.add_vertex(p)
	st.generate_normals()
	var plate:=mesh(n,st.commit(),Vector3.ZERO,fill,.313,.366,.37)
	plate.scale=Vector3.ONE*r
	beam(parent,at+Vector3.UP*r*.393,Vector3(at.x,10.047,at.z),.009,BRONZE)
	return n

func _halo():
	var hanger:=group(chamber,Vector3.ZERO,"LunarWinch")
	stars=group(hanger,Vector3.ZERO,"CueStars")
	var crescent:=group(hanger,MOON,"Crescent")
	crescent.rotation.z=-.38
	var st:=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var last_a:=Vector3.ZERO
	var last_b:=Vector3.ZERO
	var radius:=1.872
	var thickness:=Vector3(0.,0.,.126)
	var cap:=.923
	for i in 73:
		var t:=i/72.
		var theta:=lerpf(cap,TAU-cap,t)
		var a:=Vector3.RIGHT.rotated(Vector3.BACK,theta)*radius
		var b:=Vector3(cos(cap)-.848*sin(PI*t),sin(cap)*cos(PI*t),.0)*radius
		if i:
			_stitch(st,last_a+thickness,last_b+thickness,b+thickness,a+thickness)
			_stitch(st,last_a-thickness,a-thickness,b-thickness,last_b-thickness)
			_stitch(st,last_a-thickness,last_a+thickness,a+thickness,a-thickness)
			_stitch(st,last_b-thickness,b-thickness,b+thickness,last_b+thickness)
			beam(crescent,last_a+thickness,a+thickness,.029,BRASS)
			beam(crescent,last_b+thickness,b+thickness,.022,BRASS)
		if i%3==1:
			var bulb:=ball(crescent,a.lerp(b,.179)+thickness*1.096,Vector3.ONE*.067,"ffc774",.857)
			if not rim:rim=bulb.material_override.duplicate()
			bulb.material_override=rim
		if i in [8,34]:
			var top:Vector3=MOON+a.rotated(Vector3.BACK,-.38)
			beam(scenery,top,Vector3(top.x,10.047,top.z),.011,BRONZE)
		last_a=a
		last_b=b
	st.generate_normals()
	var signboard:=mesh(crescent,st.commit(),Vector3.ZERO,"f6ad5b",.411,.662,.445)
	signboard.material_override.cull_mode=BaseMaterial3D.CULL_DISABLED
	var one:=_star(SPARK,.783,.205,hanger,"ffdf9b")
	for i in 5:
		var bulb:=ball(one,Vector3.UP.rotated(Vector3.BACK,i*TAU/5.)*.538+Vector3.BACK*.098,Vector3.ONE*.051,"fffacc",1.345)
		bulb.material_override=rim
	for j in 17:
		var at:=Vector3(-6.23+.768*j,cos(j*1.6)*2.571+2.127,-25.074+2.757*sin(1.981*j))
		if at.x> -2.894 and at.x<1.791:at.y+=3.669
		_star(at,.183+.234*(.5+.5*cos(j*7.77)),.767*j,stars,"ffe8a8" if j%2 else "f29255")
	daylight=group(hanger,Vector3.ZERO,"GrandArc")
	light(daylight,MOON+Vector3(1.079,.04,.81),"ffd687",3.276,7.118)
	light(daylight,SPARK+Vector3(.41,.439,.28),"ffab55",1.31,4.33)
	_haze(MOON,Vector3(3.187,2.687,1.249),375,.049)
	batch(crescent)
