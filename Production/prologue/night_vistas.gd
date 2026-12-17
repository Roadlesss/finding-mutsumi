extends "res://prologue/night_joinery.gd"

# The observer stands on the upper landing. The concert room is across
# the open air on a separate, slightly lower sill, never a picture card.
const Keys=preload("res://prologue/joinery.gd")
const RAIN=preload("res://prologue/campus/sheet_rain.gdshader")
var baffles:Array=[]
var lamps:Array=[]
var thunder:Node3D
var eye:Node3D
var notes:Node3D
var storm_delay:=-1.
var audio_ok:=false
var reaches:=0
var wet:ShaderMaterial
var ebonite:ShaderMaterial
var inlay:ShaderMaterial

func _finish(stock:String,tone:String,roughness:float)->ShaderMaterial:
	var m=C.varnish(stock,tone).duplicate()
	m.set_shader_parameter("roughness",roughness)
	return m

func _floor(n:Node3D,p:Vector3,dim:Vector3,coat):
	var o=box(n,p,dim,"253834",false)
	o.material_override=coat
	return o

func _leg(n:Node3D,xx:float,zz:float):
	var at=Vector3(xx,.0,zz)
	var ankle=group(n,at)
	var taper:=rod(ankle,Vector3.UP*.382,.059,.537,"metal/110e15",.0001,1.322)
	taper.material_override=ebonite
	bezel(ankle,Vector3.UP*.649,Vector3(.171,.137,.162),.023,"metal/312b27")
	for h in [.081,.174,.541,.604]:
		var r=.071 if h<.5 else .086
		rod(ankle,Vector3.UP*h,r,.026,"metal/b18a5d")
		rod(ankle,Vector3.UP*(h-.023),r*.91,.023,"metal/352821")
	var wheel=rod(ankle,Vector3.UP*.036,.038,.032,"metal/c6ae81")
	wheel.rotation.x=PI*.5

func _profile()->PackedVector2Array:
	# The long straight bass rim meets two cubic bends and the tail.
	var plan:=PackedVector2Array([Vector2(-.927,.018),Vector2(-.927,-2.116)])
	var curves=[
		[Vector2(-.921,-2.403),Vector2(-.738,-2.566),Vector2(-.437,-2.566)],
		[Vector2(.23,-2.566),Vector2(.275,-2.155),Vector2(.346,-1.569)],
		[Vector2(.421,-.917),Vector2(.927,-1.137),Vector2(.927,-.43)]]
	for row in curves:
		var last=plan[-1]
		for k in 28:
			plan.append(last.bezier_interpolate(row[0],row[1],row[2],(k+1.)/28.))
	plan.append(Vector2(.927,.018))
	return plan

func _slice(ints:SurfaceTool,v:Vector3):
	ints.set_uv(Vector2(v.x,v.y+v.z)*.72)
	ints.add_vertex(v)

func _blank(n:Node3D,outline:PackedVector2Array,y:float,size0:float,m:Material):
	var st=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var idx=Geometry2D.triangulate_polygon(outline)
	for k in idx.size()/3:
		for offset in [0,1,2]:
			var xy=outline[idx[k*3+offset]]
			_slice(st,Vector3(xy.x,y+size0,xy.y))
		for offset in [2,1,0]:
			var xy=outline[idx[k*3+offset]]
			_slice(st,Vector3(xy.x,y,xy.y))
	for i in outline.size():
		var a=outline[i]
		var b=outline[(i+1)%outline.size()]
		var l0=Vector3(a.x,y,a.y)
		var r0=Vector3(b.x,y,b.y)
		var up=Vector3.UP*size0
		for pt in [r0,l0,l0+up,r0,l0+up,r0+up]:_slice(st,pt)
	st.generate_normals()
	st.index()
	var wood:=mesh(n,st.commit(),Vector3.ZERO,"241d17")
	wood.material_override=m

func _grand(stage:Node3D):
	var piano:=group(stage,Vector3(9.673,.0,-.359),"ConcertGrand")
	piano.rotation.y=-2.356
	piano.scale=Vector3.ONE*1.205
	pool(piano,Vector3(.118,.008,-.358),Vector2(1.097,1.223),.718)
	var cut=_profile()
	_blank(piano,cut,.698,.217,ebonite)
	_blank(piano,cut,.916,.014,inlay)
	_blank(piano,cut,.931,.029,ebonite)
	_blank(piano,cut,.961,.036,inlay)
	# Raised lid and prop, both hinged along the straight bass side.
	var hinge=group(piano,Vector3(-.926,1.,0))
	hinge.rotation.z=.587
	var lid=group(hinge,Vector3(.926,0,0))
	_blank(lid,cut,.001,.042,ebonite)
	_blank(lid,cut,.044,.008,inlay)
	_blank(lid,cut,.053,.026,ebonite)
	var brace=lid.to_global(Vector3(.704,0,-.464))
	beam(piano,Vector3(.819,.973,-.607),piano.to_local(brace),.019,"metal/9f8764")
	for i in 53:
		var width:float=i/52.
		var x:=lerpf(-.797,.808,width)
		var back:=lerpf(-2.364,-.666,smoothstep(.221,.983,width))
		beam(piano,Vector3(x,1.009,-.016),Vector3(x*.81-.059,1.009,back),.0034,"metal/d7b966")
	var bed:=bezel(piano,Vector3(0,.755,.174),Vector3(1.861,.119,.452),.023,"metal/211918")
	bed.material_override=ebonite
	for sign0 in [-1.,1.]:
		var cheek=bezel(piano,Vector3(sign0*.872,.859,.168),Vector3(.121,.147,.427),.023,"metal/211918")
		cheek.material_override=ebonite
		_leg(piano,sign0*.805,.137)
	_leg(piano,-.36,-2.302)
	for j in 52:
		var x=.031*(j-25.5)
		Keys.put(piano,"Ivory",Vector3(x,.813,.188))
		if j<51 and j%7 not in [1,4]:
			Keys.put(piano,"Ebony",Vector3(x+.0155,.848,.196))
	for x in [-.151,.151]:
		beam(piano,Vector3(x,.153,.089),Vector3(x,.713,-.072),.026,"metal/544034")
	bezel(piano,Vector3(0,.179,.089),Vector3(.37,.104,.117),.024,"metal/b98246")
	for i in 3:
		var pedal=bezel(piano,Vector3((i-1)*.075,.127,.179),Vector3(.041,.034,.197),.015,"metal/f5d896")
		pedal.rotation.x=.244
	Keys.put(piano,"Bench",Vector3(-.078,.0,.944),-.079)
	var rest:=group(piano,Vector3(.0,1.013,.042))
	rest.rotation.x=-.238
	for d in [-1.,1.]:
		bezel(rest,Vector3(.316*d,.183,0),Vector3(.057,.381,.038),.016,"metal/31211a")
		bezel(rest,Vector3(.0,.185+d*.168,.0),Vector3(.663,.046,.039),.014,"metal/4c3728")
	for j in 13:
		bezel(rest,Vector3((j-6)*.047,.177,.0),Vector3(.016,.324,.022),.007,"metal/201810")
	notes=piano
	batch(piano)
func make_window(at:Vector3):
	position=at
	eye=group(self,Vector3.ZERO,"Jalousie")
	wet=_finish("strips","9cb0c1",.358)
	ebonite=_finish("maple","151922",.164)
	inlay=_finish("maple","b7954d",.297)
	wall(eye,Vector3(.011,1.874,.0),Vector3(.189,3.662,4.002))
	var half:=2.004
	for d in [-1.,1.]:
		casing(eye,Vector3(-.047,1.964,d*half),Vector3(.267,2.378,.111),REVEAL)
		casing(eye,Vector3(-.066,2.015,d*1.646),Vector3(.175,2.235,.086),OAK)
		casing(eye,Vector3(-.181,1.937,d*1.844),Vector3(.102,2.358,.067),REVEAL)
		for j in 21:
			var slat=casing(eye,Vector3(-.171,.938+j*.105,d*1.831),Vector3(.134,.022,.298),OAK,.004)
			slat.rotation.z=-.62
		var clapper:=Vector3(-.243,2.984,d*1.567)
		beam(eye,clapper,clapper+Vector3.DOWN*1.694,.004,"linen/cfb087")
		rod(eye,clapper+Vector3.DOWN*1.716,.015,.094,BRONZE,.0,.417)
	# The upper slats are raised out of the sightline. Keep this bay
	# physically closed with a glass surface and an uninterrupted sill.
	var pane=panel(eye,Vector3(.051,1.983,.0),Vector2(4.,2.188),preload("res://prologue/diopter.gdshader"),{"tilt":-.793})
	pane.rotation.y=-PI*.5
	pane.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for j in 5:
		var wing=casing(eye,Vector3(-.166,3.069-j*.072,0),Vector3(.123,.021,3.247),OAK,.004)
		wing.rotation.z=-.431
	for y in [.891,3.104]:
		casing(eye,Vector3(.0,y,.0),Vector3(.237,.081,4.048),REVEAL)
	casing(eye,Vector3(-.113,.832,.0),Vector3(.421,.087,4.077),OAK,.014)
	for d in [-1.,1.]:
		bezel(eye,Vector3(-.127+.063*d,.876,.0),Vector3(.018,.009,4.001),.003,BRONZE)
	var stage=group(self,Vector3(-2.046,-.37,.0),"RainAtrium")
	var chalkwall=C.varnish("ruin","405264")
	var stone=C.varnish("tiles","273143")
	var north=C.varnish("peel","354261")
	for sx in [-1.,1.]:
		_floor(stage,Vector3(7.38,4.044,6.174*sx),Vector3(14.,19.,.177),chalkwall)
		for x in 11:
			var col=group(stage,Vector3(1.47+x,0,6.047*sx))
			col.rotation.y=PI if sx>0 else .0
			for ledge in [-4.,.0,4.,8.]:
				Keys.put(col,"Panelling",Vector3.UP*ledge)
				Keys.put(col,"Fanlight",Vector3.UP*(ledge+2.071))
				bezel(col,Vector3(.0,ledge-.137,.047),Vector3(1.,.254,.196),.018,"metal/414753")
			batch(col)
	_floor(stage,Vector3(10.324,-.162,0),Vector3(6.191,.324,12.38),wet)
	_floor(stage,Vector3(13.33,2.661,0),Vector3(.197,5.322,12.13),chalkwall)
	_floor(stage,Vector3(7.429,-2.402,0),Vector3(.329,4.89,12.41),north)
	_floor(stage,Vector3(7.429,5.874,0),Vector3(.329,4.15,12.41),north)
	_floor(stage,Vector3(7.429,8.774,0),Vector3(.574,.308,12.41),stone)
	_floor(stage,Vector3(10.425,5.661,0),Vector3(6.437,.237,12.411),north)
	_floor(stage,Vector3(3.514,-4.039,0),Vector3(7.487,.271,12.411),stone)
	for j in 13:
		var arch=group(stage,Vector3(13.209,.0,-6.+j))
		arch.rotation.y=-PI*.5
		Keys.put(arch,"Panelling")
		Keys.put(arch,"Fanlight",Vector3(0,2.162,0))
		_floor(arch,Vector3(.0,1.124,.18),Vector3(1.,.109,.239),stone)
		for d in [-1.,1.]:
			var wing=group(stage,Vector3(7.261,.0,(-6.+j)))
			wing.rotation.y=-PI*.5
			var level:=2. if d>0 else -2.12
			if d>0 and absf(j-6)<3:continue
			Keys.put(wing,"Panelling",Vector3.UP*(level-2.))
			Keys.put(wing,"Fanlight",Vector3.UP*(level+.111))
			_floor(wing,Vector3(.0,level-1.097,.017),Vector3(1.,.132,.263),stone)
			if j%4==0:
				_floor(wing,Vector3(.0,level,.0),Vector3(.214,4.,.221),north)
	# A cut through the truss on the far roof admits the single moonbeam.
	for side in [-1.,1.]:
		_floor(stage,Vector3(7.427,1.932,side*4.238),Vector3(.163,3.864,3.497),north)
		casing(stage,Vector3(7.375,1.926,side*2.551),Vector3(.277,3.854,.219),REVEAL)
		for h in [.126,.309,3.631,3.931]:
			casing(stage,Vector3(7.359,h,side*2.556),Vector3(.433,.112,.369),OAK)
	casing(stage,Vector3(7.358,.027,0),Vector3(.411,.088,5.249),OAK)
	casing(stage,Vector3(7.358,3.681,0),Vector3(.334,.262,5.259),REVEAL)
	_grand(stage)
	var room=SpotLight3D.new()
	stage.add_child(room)
	room.name="BrokenSky"
	room.position=Vector3(8.177,5.272,-2.241)
	room.look_at(stage.to_global(Vector3(10.295,.423,.277)),Vector3.UP)
	room.spot_range=8.981
	room.spot_angle=20.19
	room.spot_attenuation=.784
	room.spot_angle_attenuation=.827
	room.shadow_enabled=true
	room.light_color=Color("bddaff")
	room.light_energy=1.0
	room.light_volumetric_fog_energy=3.139
	room.light_cull_mask=1
	room.shadow_bias=.031
	room.light_size=.091
	room.add_to_group("task_light")
	lamps.append([room,28.761])
	var beam0=panel(stage,Vector3(8.926,2.408,.0),Vector2(6.485,5.037),preload("res://prologue/campus/shaft.gdshader"),{"dust":C._surface_map("damaged_plaster","rough")})
	beam0.rotation.y=-PI*.5
	for d in [-1.,1.]:
		var light0=light(stage,Vector3(7.812,2.982,d*2.411),"6b9fc9",.89,3.153)
		light0.light_volumetric_fog_energy=.164
		light0.add_to_group("task_light")
		lamps.append([light0,.871])
	for job in [[Vector3(11.979,1.424,.377),"a8c7ff",1.33,4.337],[Vector3(8.671,2.44,2.148),"94bcff",1.07,4.812],[Vector3(3.381,1.377,-.819),"a5d6ff",.314,3.937],[Vector3(4.344,-2.587,2.118),"46658e",1.47,7.351]]:
		var rear=light(stage,job[0],job[1],job[2],job[3])
		rear.light_volumetric_fog_energy=.295
		rear.add_to_group("task_light")
		lamps.append([rear,job[2]])
	for k in 4:
		var layer=panel(stage,Vector3(3.314+1.216*k,1.12,0),Vector2(13.557,10.24),RAIN,{"depth_offset":7.851*k,"width":.988-.123*k,"sheet":.356+.122*k})
		layer.rotation.y=-PI*.5
		layer.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		baffles.append(layer.material_override)
	thunder=group(stage,Vector3(7.69,2.71,1.203),"DistantThunder")
	batch(eye)
	batch(stage)
	# Collision belongs only to the local room. The remote set is visible
	# while climbing, not through the ordinary classroom's front wall.
	notes.set_meta("near_window",true)

func weather(dt:float,p:Vector3,game):
	var local:=to_local(p)
	var proximity:=1.-smoothstep(7.866,13.51,local.length())
	var visible0:=proximity>.02 and local.y> -3.203
	if visible!=visible0:visible=visible0
	if not visible:return
	var sight:bool=local.x> -2.189 and local.x<.114 and absf(local.z)<1.631 and absf(local.y)<.604
	if sight and not audio_ok:
		audio_ok=true
		storm_delay=.713
		reaches+=1
		game.record("window:piano")
	for item in lamps:
		item[0].visible=true
		item[0].light_energy=proximity*item[1]
	if storm_delay>.0:
		storm_delay-=dt
		if storm_delay<=.0:
			game.sounds.point(thunder,"thunder",-4.7,1.,23.)
			storm_delay=32.16 if sight else -.1
	if not sight and storm_delay<.0 and local.length()>5.826:audio_ok=false
