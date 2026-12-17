extends "res://prologue/atelier.gd"
# A mechanical wave tank. +Y up, the balcony is in -Z. A moving sea hides a dry pit.
const WATERLINE=-1.105
const TEAK="oak/bb7951"
const TEAL="09617e"
const SALT="fff0c5"
const ROYAL="13365b"
const DARK="09233a"
const CARNIVAL="ed5933"
const FOAM="bdeaff"
const MAIZE="ffb824"
const BRONZE="metal/e9ae51"
const START=Vector3(0,.079,5.411)
const GLASS_Z=-3.592
const FINDER=Vector3(.265,0.,1.777)
const CHALK=Vector3(-2.786,1.018,-3.25)
const AIM=Vector3(3.53,5.421,-16.442)
const EXIT_ORIGIN=Vector3(AIM.x,5.361,-17.24)
const EXIT_FLOOR=Vector3(0,-.214,-1.615)
const EXIT_SIZE=Vector3(6.131,.426,8.17)
const WAVE_TRAVEL=Vector3(.53,.417,0.)
var dry
var loft
var first_door:Node3D
var hatch
var writing_surface
var chart
var bell_carrier
var bell_lines:=[]
var amber:Node3D
var clapper:Node3D
var springs:=[]
var shoal:=[]
var sheet
var gangway
var boat
var tow_rope:MeshInstance3D
var bucket
var raft
var cradle
var screw
var perch
var seagulls:=[]
var pegs:=[]
var reel
var patch
var chalk_tray
var fingers
var mouth
var tip
var halo
var light_power:=1.
var shade_sun:DirectionalLight3D
var gleam
var finder_pool
var finder_light
var loose
var web=RandomNumberGenerator.new()
var parts={}
var old_glass
var kites=[]
var cat_ledge
func setup_pool():
	web.seed=1948
	var raw:=preload("res://set/reel_stock.gd").model("res://set/tidal.case")
	if not raw:return
	for item in raw.find_children("*","MeshInstance3D",true,false):
		for i in item.mesh.get_surface_count():
			var dye=item.mesh.surface_get_material(i)
			if dye is StandardMaterial3D:item.mesh.surface_set_material(i,TRIM.prop(dye,true))
	for c in raw.get_children():
		var snap=PackedScene.new()
		for child in c.find_children("*","",true,false):child.owner=c
		c.owner=null
		snap.pack(c)
		parts[str(c.name)]=snap
	raw.free()
	dry=group(self,Vector3.ZERO,"DryFootage")
	loft=group(self,Vector3.ZERO,"Rig")
	_lighting()
	preload("res://set/lighting.gd").zone(dry,Vector3(0.,4.8,-5.),Vector3(60.,22.,67.),false,.71)
	_grids()
	_dropcloth()
	_low_waves()
	_landing()
	_crank()
	_boarding()
	_rafters()
	_ceiling()
	_rubber()
	batch(dry)
	batch(loft)
func model(id:String,n,p:=Vector3.ZERO):
	if not parts.has(id):push_error("Tidal source no "+id+" in "+str(parts.keys()));return group(n,p)
	var o=parts[id].instantiate()
	n.add_child(o)
	o.position=p
	return o
func _lighting():
	var e=g.env
	e.background_mode=Environment.BG_COLOR
	e.background_color=Color("2a6686")
	e.ambient_light_color=Color("87a7dc")
	e.ambient_light_energy=.518
	e.tonemap_exposure=1.28
	e.glow_intensity=.176
	e.glow_hdr_threshold=1.641
	e.ssao_intensity=2.1
	e.fog_enabled=true
	e.fog_density=.016
	e.fog_light_color=Color("216791")
	e.fog_light_energy=.652
	e.fog_aerial_perspective=.0
	e.fog_sky_affect=0.
	shade_sun=DirectionalLight3D.new()
	add_child(shade_sun)
	shade_sun.light_color=Color("ffe1ba")
	shade_sun.rotation=Vector3(-.891,-.577,.0)
	shade_sun.light_energy=2.64
	shade_sun.shadow_enabled=true
	shade_sun.shadow_opacity=.83
	shade_sun.directional_shadow_max_distance=41.
	light(self,Vector3(0,3.81,4.1),"ffd7ad",4.31,8.)
	light(self,Vector3(-2.69,2.279,-1.91),"ffe793",.726,4.)
	light(self,Vector3(4.21,3.74,-4.44),"ffb56b",1.64,8.)
	light(self,Vector3(-.9,4.44,-8.58),"1194fe",3.81,13.)
	light(self,Vector3(2.74,-.09,-12.25),"18deff",8.,12.)
	light(self,Vector3(3.61,9.54,-16.44),"a5f1ff",6.,9.)
	light(self,Vector3(-4.83,-.29,-2.74),"73c8f9",1.18,3.91)
	light(self,Vector3(.224,.467,-.947),"5fd9ec",.981,3.723)
func _bauble(n,p:Vector3,r:float,ink:=SALT):
	var b=ball(n,p,Vector3.ONE*r,ink,3.16)
	return b
func line_between(n,a,b,segments,dip,r,tint,lit:=false):
	var last:Vector3=a
	for j in range(1,segments+1):
		var u=float(j)/segments
		var next=a.lerp(b,u)-Vector3.UP*(4.*dip*u*(1.-u))
		beam(n,last,next,r,tint)
		if lit and j%2:
			beam(n,next,next-Vector3.UP*.136,.025,ROYAL)
			_bauble(n,next-Vector3.UP*.19,.066,MAIZE)
		last=next
func truss(n,a:Vector3,b:Vector3,up:Vector3,x:float,count:int):
	var across=a.direction_to(b).cross(up)
	for j in [-1.,1.]:
		beam(n,a+across*x*j*.667,b+across*x*j*.667,x*.132,DARK)
	beam(n,a+up*x,b+up*x,x*.131,TEAL)
	for k in count:
		var m=a.lerp(b,float(k)/count)
		var u=a.lerp(b,(k+.5)/count)+up*x
		var d=a.lerp(b,(k+1.)/count)
		for j in [-1.,1.]:
			beam(n,m+across*x*j*.667,u,x*.074,BLUE)
			beam(n,u,d+across*x*j*.667,x*.074,BLUE)
const GRID_CHORD:=.83*.667
const VERTICAL_CHORD:=.692*.667
func _grids():
	for side in [-1.,1.]:
		for k in 6:
			var z=10.21-k*6.56
			truss(loft,Vector3(side*14.523,-1.65,z),Vector3(side*14.523,14.211,z),Vector3.RIGHT*-side,.692,10)
			if side>0:
				truss(loft,Vector3(-14.327,14.2,z),Vector3(14.327,14.2,z),Vector3.UP,.83,17)
			for j in 3:
				var x=side*(5.02+j*3.142)+sin(j*.432)
				beam(loft,Vector3(x,14.2,z-GRID_CHORD),Vector3(x,14.2,z+GRID_CHORD),.039,DARK)
				beam(loft,Vector3(x,14.2,z),Vector3(x,13.247,z),.04,DARK)
				var lamp=group(loft,Vector3(x,13.3,z))
				lamp.rotation.z=side*(-.56+.248*j)
				rod(lamp,Vector3.ZERO,.311,.655,DARK,0.,.781)
				rod(lamp,Vector3.DOWN*.333,.302,.028,"fadde2",3.185)
				rod(lamp,Vector3.DOWN*.19,.324,.073,TEAL)
		for i in 3:
			var z:=10.21-i*13.12
			line_between(loft,Vector3(side*14.523,12.983,z+VERTICAL_CHORD),Vector3(side*1.43,14.2,z-6.56+GRID_CHORD),19,3.97,.032,ROYAL,true)
		truss(loft,Vector3(12.783*side,7.66,10.5),Vector3(12.783*side,7.66,-21.3),Vector3.DOWN,.45,18)
		for h in [1.21,2.61,9.89]:
			beam(loft,Vector3(14.61*side,h,-23.4),Vector3(14.61*side,h,11.9),.091,TEAL)
	for k in 10:
		line_between(loft,Vector3((k-5)*2.6,14.2,10.21-GRID_CHORD),Vector3((k-4)*2.4,14.2,-22.59+GRID_CHORD),16,web.randf_range(.41,1.99),.026,DARK)
	old_glass=group(self,Vector3(0,10.31,5.045))
	old_glass.rotation=Vector3(-1.36,.12,.011)
	bezel(old_glass,Vector3.ZERO,Vector3(5.38,3.61,.152),.23,ROYAL)
	bezel(old_glass,Vector3(0,0,.072),Vector3(5.09,3.28,.083),.181,"aacacc",.427)
	for j in [-1.,1.]:
		beam(loft,Vector3(3.3*j,14.2,3.65-GRID_CHORD),Vector3(3.3*j,14.2,10.21-GRID_CHORD),.063,TEAL)
		for k in [-1.,1.]:
			beam(loft,old_glass.to_global(Vector3(j*2.56,1.76*k,0)),Vector3(3.3*j,14.2,5.05-1.876*k),.033,"7e867b")
	beam(old_glass,Vector3(-1.85,.51,.131),Vector3(1.616,-.974,.131),.031,"b6eeee",.7)
	beam(old_glass,Vector3(.479,-.514,.131),Vector3(.938,-1.64,.131),.023,"b6eeee",.7)
	for k in range(7):
		var pos=Vector3(3.35*cos(k*5.13),8.86+sin(.229*k),4.91+2.92*sin(5.14*k))
		var glass=bezel(self,pos,Vector3(.53,.66,.019),.047,"95dde9bc",.317)
		glass.rotation=Vector3(.97*k,1.45*k,.373*k)
		kites.append(glass)
func _dropcloth():
	# The cloth has its own horizon. The separate articulated clouds sit in front of it.
	for i in 4:
		var wrap=group(dry,Vector3(0,0,-5.31))
		wrap.rotation.y=i*PI*.5
		var back=panel(wrap,Vector3(0,7.01,-18.52),Vector2(37.14,20.08),preload("res://prologue/cobalt.gdshader"),{"panel_index":float(i)})
	for i in 11:
		var side=1. if i%2 else -1.
		var pos=Vector3(web.randf_range(-10.,10.),web.randf_range(4.335,11.54),-16.95) if i<6 else Vector3(side*12.64,web.randf_range(6.01,11.32),web.randf_range(-16.,5.))
		if absf(pos.x-3.46)<4.7 and pos.z< -11.:pos.x-=6.
		var puff=group(self,pos,"Cirrus")
		if i>=6:puff.rotation.y=-side*1.569
		for j in range(5):
			var x=(j-2.)*.532
			var r=.611+.2*cos(x*3.+i*.53)
			ball(puff,Vector3(x,r-.324,0),Vector3(.81,r,.107),"b3e1ed",.6)
		bezel(puff,Vector3(0,-.13,.021),Vector3(3.934,.481,.242),.231,"c4ecf1",.55)
		for j in [-1.,1.]:
			var w=puff.to_global(Vector3(j*.686,.45,0))
			beam(loft,w,Vector3(w.x,14.21,w.z),.01,TEAL)
		kites.append(puff)
	var gull_src:=preload("res://set/reel_stock.gd").model("res://episodes/wheat/headland.cast")
	var gull_body:Mesh=null
	var gull_wing:Mesh=null
	if gull_src:
		for m in gull_src.find_children("*","MeshInstance3D",true,false):
			var nm:=String(m.name).trim_prefix("Art_").trim_suffix("_surface").get_slice("__",0)
			if nm=="Gull":gull_body=m.mesh
			elif nm=="Wing":gull_wing=m.mesh
		gull_src.free()
	var flock_specs:=[
		[Vector3(-8.8,8.6,-13.4), .98, -.42, .08],
		[Vector3(-5.9,9.5,-14.8), .86, -.28, -.06],
		[Vector3(-2.6,8.1,-12.6), 1.06, -.52, .11],
		[Vector3( 1.2,9.8,-14.2), .90, -.18, -.09],
		[Vector3( 4.6,8.4,-11.9), 1.02, -.64, .07],
		[Vector3( 7.4,9.2,-13.6), .82, -.35, -.05],
		[Vector3(-4.1,7.5, -8.8), .78, -.48, .09],
	]
	for k in flock_specs.size():
		var sp:Array=flock_specs[k]
		var b=group(self,sp[0])
		b.scale=Vector3.ONE*float(sp[1])
		b.rotation=Vector3(.05*sin(float(k)*1.3),float(sp[2]),float(sp[3]))
		if gull_body and gull_wing:
			var bm:=MeshInstance3D.new()
			bm.mesh=gull_body
			bm.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			b.add_child(bm)
			for side in [-1.,1.]:
				var wing=group(b,Vector3.ZERO)
				var wm:=MeshInstance3D.new()
				wm.mesh=gull_wing
				wm.scale=Vector3(side,1.,1.)
				wm.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				wing.add_child(wm)
				seagulls.append([wing,k,side])
		else:
			ball(b,Vector3.ZERO,Vector3(.32,.075,.07),SALT,.34)
		beam(loft,b.position+Vector3.UP*.06,Vector3(b.position.x,14.21,b.position.z),.0026,"b8d7e8")
func wave_band(origin,front,high,amplitude,phase,period,move):
	var n=group(self,origin)
	var st:=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var prev:Vector3
	var before:Vector3
	var sp:=SurfaceTool.new()
	sp.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in range(121):
		var x=-12.+i*.2
		var f=x*TAU/period+phase
		var t=sin(f)+.209*sin(2.*f+.31)
		var now=Vector3(x+.31*t,high+amplitude*(t+.15*cos(f*2.+1.7)),0)
		var under=Vector3(x,-3.,0)
		var trim=Vector3(0,-.095-.021*sin(f*4.),.022)
		if i>0:
			for v in [prev,now,under,prev,under,before]:
				st.set_uv(Vector2(v.x*.181,v.y*.184))
				st.add_vertex(v)
			var ts=Vector3(0,.0,.026)
			for v in [prev+ts,now+ts,now+trim,prev+ts,now+trim,prev+trim]:
				sp.add_vertex(v)
		prev=now
		before=under
	for s1 in [st,sp]:
		s1.generate_normals()
		var wood=mesh(n,s1.commit(),Vector3.ZERO,front if s1==st else FOAM,.18 if s1==st else .68)
		wood.material_override.cull_mode=BaseMaterial3D.CULL_DISABLED
	for j in range(7):
		var x=j*period+period*(.241-phase/TAU)-12.-fposmod(-12.,period)
		if x< -11.42 or x>11.67:continue
		var p=Vector3(x+.29,high+amplitude*.915,.012)
		var r=.384*amplitude+.19
		# The extended landing covers two crests. Test the entire ornament
		# through its full stroke, including the four bubbles and their radii.
		# The lower painted wave and trim continue unbroken beneath the pier.
		var swing:=WAVE_TRAVEL*absf(move)
		var low:=Vector3(-r-.07,-.08,-.08)-swing
		var high_tip:=Vector3(maxf(r+.07,.85),maxf(2.*r+.07,1.44*r+.2),.08)+swing
		var surface:=AABB(EXIT_ORIGIN+EXIT_FLOOR-EXIT_SIZE*.5,EXIT_SIZE)
		if surface.intersects(AABB(origin+p+low,high_tip-low)):continue
		var tip1=p
		for k in range(12):
			var q=1.-float(k+1)/12.
			var next=p+Vector3(r*sin((1.-q)*4.94)*q,r*(1.-cos((1.-q)*4.94)*q),.0)
			beam(n,tip1,next,.034+.03*q,FOAM,.37)
			tip1=next
		for k in range(4):
			ball(n,p+Vector3(.34+.142*k,r*1.44+sin(k*1.1)*.119,.0),Vector3.ONE*(.036+.014*k),IVORY,.31)
	batch(n)
	shoal.append([n,origin,move,phase])
func _low_waves():
	var film=panel(self,Vector3(0,WATERLINE,-5.34),Vector2(36.2,36.7),preload("res://prologue/basin.gdshader"))
	film.rotation.x=-PI/2
	wave_band(Vector3(.0,0,-20.1),"1c578f",3.326,1.25,.32,7.5,.554)
	wave_band(Vector3(.0,0,-17.8),"1699aa",2.41,1.21,3.7,5.8,.861)
	wave_band(Vector3(.0,0,-15.27),"1d6897",1.78,.854,-.71,4.413,.72)
	wave_band(Vector3(.0,0,-11.64),"068eb5",.056,.647,1.71,6.1,.724)
	for d in [1,-1]:
		for j in 3:
			var pos=Vector3((10.51-1.31*j)*d,0,-2.18)
			wave_band(pos,["307bc0","266493","009ea9"][j],1.37-.674*j,.72-j*.073,j*3.41,4.7+1.21*j,.616)
			shoal[-1][0].rotation.y=-d*PI*.5
const PIER_NEAR:=3.1
const PIER_FAR:=6.86
const PIER_Z:=[1.05,3.213]

func _hawser(a:Vector3,b:Vector3,sag:float)->ArrayMesh:
	# A single swept, three-lay rope has no cut cylinders between bends.
	# Both end sections are buried on the axes of their respective piles.
	var delta:=b-a
	var side:=Vector3.UP.cross(delta).normalized()
	var spans:=ceili(delta.length()/.025)
	const RADIAL:=12
	var points:=PackedVector3Array()
	var normals:=PackedVector3Array()
	var faces:=PackedInt32Array()
	for j in spans+1:
		var u:=float(j)/spans
		var path:=a.lerp(b,u)-Vector3.UP*(4.*sag*u*(1.-u))
		var tangent:=(delta-Vector3.UP*(4.*sag*(1.-2.*u))).normalized()
		var across:=tangent.cross(side)
		for k in RADIAL:
			var phi:=TAU*k/RADIAL
			var face:=side*cos(phi)+across*sin(phi)
			var ridge:=phi*3.-u*delta.length()*TAU/.124
			points.append(path+face*(.0234+.0013*cos(ridge)))
			normals.append((face+(-side*sin(phi)+across*cos(phi))*.162*sin(ridge)).normalized())
			if j==spans:continue
			var first:=j*RADIAL+k
			var after:=j*RADIAL+(k+1)%RADIAL
			faces.append_array(PackedInt32Array([first,first+RADIAL,after,after,first+RADIAL,after+RADIAL]))
	var arrays:=[]
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX]=points
	arrays[Mesh.ARRAY_NORMAL]=normals
	arrays[Mesh.ARRAY_INDEX]=faces
	var braided:=ArrayMesh.new()
	braided.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	return braided

func _pier_cord()->ArrayMesh:
	# Assemble all six spans into one static surface, using the same centres
	# as the oak piles. Normals and vertices travel together into pier space.
	var start:=Vector3.ZERO
	var short_lead:=_hawser(start,Vector3(0.,.0,PIER_Z[1]-PIER_Z[0]),.164)
	var long_lead:=_hawser(start,Vector3(PIER_FAR-PIER_NEAR,.48,0.),.32)
	var strand:=SurfaceTool.new()
	strand.begin(Mesh.PRIMITIVE_TRIANGLES)
	for side in [-1.,1.]:
		var x0:float=side*PIER_NEAR
		var along:=Basis(Vector3.UP,PI if side<0. else .0)
		strand.append_from(short_lead,0,Transform3D(Basis.IDENTITY,Vector3(x0,.460,PIER_Z[0])))
		for z in PIER_Z:
			strand.append_from(long_lead,0,Transform3D(along,Vector3(x0,.494,z)))
	var assembly:=strand.commit()
	assembly.resource_name="PierCord"
	return assembly

func _landing():
	raft=model("Landing",self,Vector3(0,-.021,5.623))
	wall(self,Vector3(0,-.36,5.678),Vector3(5.431,.74,4.447))
	# The stunt bag compresses independently. Keep its sewn handles, not
	# mooring tails: there is no fixed bollard alongside it in this tank.
	# The area underfoot, no collision on prop detail.
	for i in 24:
		var x=(i-11.5)*.263
		box(dry,Vector3(x,-.113,2.126),Vector3(.259,.22,2.87),TEAK if i%3 else "oak/9e5932")
		for j in [-1.,1.]:
			rod(dry,Vector3(x,-.005,2.117+j*1.2),.018,.008,BRONZE)
	wall(self,Vector3(0,-.17,2.028),Vector3(6.256,.34,2.814))
	box(dry,Vector3(0,-.289,.764),Vector3(6.296,.385,.165),TEAL)
	box(dry,Vector3(0,-.055,.724),Vector3(6.268,.127,.194),"e3a459")
	mesh(dry,_pier_cord(),Vector3.ZERO,"linen/f5dcaa").name="PierHawsers"
	for side in [-1.,1.]:
		for k in range(22):
			var x=side*(3.36+k*.417)
			box(dry,Vector3(x,-.138,2.117),Vector3(.409,.263,2.21),"oak/ac6654")
		# Build the complete rail in one coordinate system. Neither the
		# compressed landing pad nor the overhead rig carries these tethers.
		var x0:float=side*PIER_NEAR
		var x1:float=side*PIER_FAR
		box(dry,Vector3(x0,.01,2.092),Vector3(.153,.12,2.96),"oak/b98455")
		for z in PIER_Z:
			rod(dry,Vector3(x0,-.408,z),.103,2.016,"oak/8b5033")
			rod(dry,Vector3(x0,.624,z),.128,.145,SALT)
			rod(dry,Vector3(x1,.027,z),.17,2.42,"oak/9f5c35")
			rod(dry,Vector3(x1,1.23,z),.18,.29,SALT)
			_bauble(dry,Vector3(x1,1.453,z),.13)
			for k in 4:
				ring(dry,Vector3(x0,.382+.042*k,z),.117,.0215,"linen/ca8e55")
				ring(dry,Vector3(x1,.827+.042*k,z),.184,.0215,"linen/ca8e55")
		wall(self,Vector3(side*7.78,-.199,2.117),Vector3(9.36,.38,2.21))
	# Spring clamp. The white chalk and foam fragments match the one in the other take.
	# Both side rails and the felt floor bear directly on the planks (-3 mm).
	chalk_tray=group(self,Vector3(-1.307,-.0075,1.139))
	for j in [-1.,1.]:
		bezel(chalk_tray,Vector3(0,.05,j*.143),Vector3(.71,.091,.041),.011,TEAL)
		bezel(chalk_tray,Vector3(j*.33,.056,0),Vector3(.056,.103,.245),.012,TEAL)
		beam(chalk_tray,Vector3(-.337,.091,j*.143),Vector3(.337,.091,j*.143),.005,BRONZE)
		for side in [-1.,1.]:rod(chalk_tray,Vector3(side*.325,.1085,j*.08),.009,.002,BRONZE)
	box(chalk_tray,Vector3(0,.025,0),Vector3(.604,.041,.245),DARK)
	# The chalk rests on the felt, 27 mm below the stroke's centre.
	loose=group(chalk_tray,Vector3(.022,.0725,0))
	beam(loose,Vector3(.151,0.,.077),Vector3(-.134,0.,-.077),.027,"fff9eb",.473)
	for k in 21:
		var r=web.randf_range(.002,.006)
		var pos=Vector3(web.randf_range(-.241,.242),r-.027,web.randf_range(-.103,.104))
		if absf(pos.z-pos.x*.54)<.048:pos.z=.095 if pos.z<0. else -.095
		ball(loose,pos,Vector3.ONE*r,IVORY,.117)
	var chalk_dust=group(dry)
	for k in 15:
		var p=Vector3(-1.42-.074*k,.012,.72+.004*k)
		box(chalk_dust,p,Vector3(.089,.006,.034),SALT,false,.717)
	reel=group(self,FINDER,"DroppedFinder")
	var old=g.prop._model()
	reel.add_child(old)
	old.scale=Vector3.ONE*.00229
	reel.rotation.y=PI-.366
	# Match the actual imported feet to the deck. A rocking case swings the
	# strap through the boards. Let the glints move across a stationary body.
	var bottom:=INF
	for piece in old.find_children("*","MeshInstance3D",true,false):
		var bounds:AABB=(reel.global_transform.affine_inverse()*piece.global_transform)*piece.get_aabb()
		bottom=minf(bottom,bounds.position.y)
	old.position.y=-bottom-.002 if is_finite(bottom) else .098
	finder_pool=pool(self,FINDER+Vector3.DOWN*.001,Vector2(.276,.165),.69)
	finder_pool.rotation.y=reel.rotation.y
	strap()
	gleam=_bauble(reel,Vector3(-.034,old.position.y+.111,-.041),.012,"fff4bd")
	finder_light=light(reel,Vector3(-.03,.285,-.125),"ffe0a6",1.26,1.127)
func strap():
	var from=Vector3(-.179,.112,.008)
	for i in range(1,57):
		var f=float(i)/56.
		var a=PI*f
		var h=pow(absf(cos(a)),23.)
		var to=Vector3(-(.179+.061*sin(a))*cos(a),.007+.105*h,.008+.257*sin(a))
		beam(reel,from,to,.0086,"aa4b32" if i not in [6,7,50,51] else BRONZE)
		from=to

func _ceiling():
	# Same envelope as the physical backdrop. The tallest authored launch
	# crests below the roof. Prevent free jumps above the rafters or back wall.
	wall(self,Vector3(0,15.628,-5.34),Vector3(37.1,.359,37.1))
	for side in [-1.,1.]:
		wall(self,Vector3(side*18.31,7.,-5.34),Vector3(.316,17.63,36.95))
		if side>0.:
			wall(self,Vector3(0,7.,-5.34+side*18.31),Vector3(36.95,17.63,.316))
		else:
			wall(self,Vector3(-8.08,7.,-23.65),Vector3(20.42,17.63,.316))
			wall(self,Vector3(11.585,7.,-23.65),Vector3(13.31,17.63,.316))
			wall(self,Vector3(3.53,2.039,-23.65),Vector3(2.84,6.543,.316))
			wall(self,Vector3(3.53,12.575,-23.65),Vector3(2.84,6.816,.316))

const WALK_Y:=.069
const WALK_Z:=GLASS_Z-.494
const WALK_FROM:=-2.487
const WALK_TO:=1.504

func _slate():
	# The toy rolls just in front of its perspex drawing sheet. The sheet
	# descends into the pit as the empty cradle gives way to the launch.
	chart=group(self,Vector3(-1.17,1.625,GLASS_Z),"TideChart")
	writing_surface=panel(chart,Vector3.ZERO,Vector2(6.3,3.19),preload("res://prologue/wave_glass.gdshader"))
	for s in [-1.,1.]:
		var y=s*1.61
		bezel(chart,Vector3(0.,y,-.017),Vector3(6.37,.089,.082),.033,"oak/c68757")
		beam(chart,Vector3(-3.177,y,.029),Vector3(3.177,y,.029),.011,BRONZE)
		var x=s*3.163
		bezel(chart,Vector3(x,0,-.016),Vector3(.092,3.194,.077),.031,TEAL)
		beam(chart,Vector3(x,-3.667,-.12),Vector3(x,1.585,-.12),.067,TEAL)
		for t0 in [-1.,1.]:
			bezel(chart,Vector3(x,t0*1.60,.031),Vector3(.152,.161,.037),.037,BRONZE)
			rod(chart,Vector3(x,t0*1.60,.064),.024,.029,"metal/a16336").rotation.x=PI*.5
	for j in 29:
		var width=.078 if j%5==0 else .031
		box(chart,Vector3(-3.103+width*.5,-1.417+.10*j,.003),Vector3(width,.009,.003),SALT,false,.141)
	for j in 61:
		var h=.072 if not j%5 else .032
		box(chart,Vector3((j-30)*.1,-1.55+h*.5,.003),Vector3(.007,h,.004),SALT,false,.192)
	bezel(chart,Vector3(-1.986,-.607,.005),Vector3(.749,.053,.005),.024,"fff4c8",.731)
	# Narrow service deck on the back of the moving slate. The glass guards
	# its front, with a low cable and turned posts along the seaward edge.
	# The whole assembly retracts only once the player has caught the toy.
	var gallery:=group(chart,Vector3(0.,WALK_Y-1.625,-.706),"PresenterWalk")
	for j in 6:
		bezel(gallery,Vector3(0.,-.054,-.465+j*.186),Vector3(6.421,.108,.185),.013,TEAK)
	wall(gallery,Vector3(0.,-.054,0.),Vector3(6.421,.108,1.116))
	wall(chart,Vector3(0.,0.,-.016),Vector3(6.363,3.203,.068))
	for side in [-1.,1.]:
		bezel(gallery,Vector3(0.,-.088,side*.547),Vector3(6.426,.139,.052),.018,TEAL)
		beam(gallery,Vector3(-3.211,-.028,side*.575),Vector3(3.211,-.028,side*.575),.011,BRONZE)
		beam(gallery,Vector3(side*3.163,-.758,.586),Vector3(side*3.163,-.102,-.534),.046,TEAL)
		beam(gallery,Vector3(side*3.163,.592,-.504),Vector3(side*3.163,.592,.586),.021,BRONZE)
	for i in 5:
		var foot:=Vector3((i-2)*1.5815,.242,-.504)
		rod(gallery,foot,.034,.766,TEAL)
		rod(gallery,foot+Vector3.UP*.382,.041,.068,BRONZE)
		rod(gallery,foot-Vector3.UP*.218,.062,.054,BRONZE)
	beam(gallery,Vector3(-3.163,.592,-.504),Vector3(3.163,.592,-.504),.021,BRONZE)
	batch(chart)

func _crank():
	_slate()
	# Rail, rocker axle, launch wheels, spring and brass receiving pan.
	box(dry,CHALK+Vector3(-1.79,-.107,0),Vector3(3.597,.198,.52),"oak/c7874f")
	for side in [-1.,1.]:
		box(dry,CHALK+Vector3(-1.796,-.124,.248*side),Vector3(3.622,.063,.054),BRONZE)
	for j in 6:
		var x=CHALK.x-3.3+j*.596
		rod(dry,Vector3(x,-.266,-3.262),.069,2.23,TEAL)
		ball(dry,Vector3(x,.891,-3.002),Vector3(.031,.031,.014),SALT,.316)
	ghost_chalk(dry,CHALK-Vector3.RIGHT*3.543,CHALK)
	screw=group(self,CHALK+Vector3(-.34,-.246,0))
	for j in [-1.,1.]:
		rod(screw,Vector3(0,0,.307*j),.247,.087,TEAL).rotation.x=PI*.5
		for k in range(6):
			var rad=k*PI/3.
			ball(screw,Vector3(.158*cos(rad),.158*sin(rad),j*.356),Vector3(.036,.036,.019),GOLD,.318)
		ring(screw,Vector3(0,0,.354*j),.221,.021,MAIZE).rotation.x=PI*.5
		rod(screw,Vector3(0,0,.365*j),.069,.038,BRONZE).rotation.x=PI*.5
	for i in 5:
		var wrap=group(self,CHALK+Vector3.LEFT*(.317+i*.507))
		var tin=model("Canary",wrap)
		tin.scale=Vector3.ONE*(1.128 if i==0 else .94)
		springs.append([wrap,tin.find_child("Clockwork",true,false),tin])
	var pin=CHALK+Vector3(-.076,-.124,.279)
	rod(dry,pin,.044,.009,BRONZE).rotation.x=PI*.5
	halo=ring(self,pin+Vector3.BACK*.006,.032,.006,"metal/e2b879")
	halo.rotation.x=PI*.5
	bell_carrier=group(self,Vector3(2.746,3.138,-3.26),"HaulBell")
	amber=model("Sunbell",bell_carrier)
	clapper=amber.find_child("BellSeed",true,false)
	for side in [-1.,1.]:
		var x=.211*side
		var cord=beam(bell_carrier,Vector3(x,.097,0.),Vector3(x,11.031,0.),.024,"metal/edb864")
		bell_lines.append(cord)
		for j in 3:
			rod(bell_carrier,Vector3(x,.081+j*.043,0),.044,.037,BRONZE)
		var tie=Vector3(2.746+x,14.183,-3.26)
		beam(loft,tie,Vector3(tie.x,14.183,-2.91),.048,DARK)
	var lamp=light(self,Vector3(2.244,2.746,-2.337),"ffc95f",2.7,3.72)
	pegs.append(lamp)
	# Hollow capture cradle. Its ratchet hauls the boat to the jetty.
	bucket=group(self,Vector3(2.61,.181,-3.25))
	for j in range(9):
		var u=(j-4)*.14
		box(bucket,Vector3(u,u*u*.26,.0),Vector3(.143,.107,.919),"oak/c98c4d").rotation.z=u*.562
	for z in [-.42,.42]:
		box(bucket,Vector3(.0,.008,z),Vector3(1.283,.157,.069),CARNIVAL)
		box(bucket,Vector3(.0,.089,z),Vector3(1.294,.02,.069),SALT)
		beam(bucket,Vector3(-.612,.013,z),Vector3(-.12,-.441,z),.031,BRONZE)
		beam(bucket,Vector3(.625,.013,z),Vector3(.12,-.441,z),.031,BRONZE)
		rod(bucket,Vector3(0,-.46,z),.135,.127,DARK).rotation.x=PI*.5
		rod(bucket,Vector3(0,-.46,z+.069),.067,.036,MAIZE,.414).rotation.x=PI*.5
	for i in [-1.,1.]:
		box(bucket,Vector3(.596,.24,i*.322),Vector3(.082,.496,.063),DARK)
	box(bucket,Vector3(.598,.444,.0),Vector3(.068,.213,.826),CARNIVAL)
	box(bucket,Vector3(.558,.427,0),Vector3(.019,.049,.85),SALT)
	rod(bucket,Vector3(0,-1.014,0),.144,1.14,TEAL)
	for side in [-1,1]:
		beam(dry,Vector3(2.61,-.565,-3.25),Vector3(3.445,-.203,-8.1),.024,"bc8a4c")
	tow_rope=rod(self,Vector3(3.08,.05,-6.0),.026,1.,"f2c56b",.45)
func ghost_chalk(n,a,b):
	beam(n,a,b,.032,"f3eee4",.732)
	beam(n,a+Vector3(.01,.031,.028),b+Vector3(0,.032,.028),.009,"fffff9",1.317)
func _boarding():
	boat=group(self,Vector3(3.56,0,-8.946),"Whaleboat")
	var hull=model("Tug",boat)
	wall(hull,Vector3(0,-.241,0),Vector3(3.28,.48,3.46))
	wall(hull,Vector3(0,-.235,0),Vector3(2.17,.466,4.27))
	for i in [-1.,1.]:
		for z in [-1.399,.86]:
			rod(hull,Vector3(i*1.318,.306,z),.043,.697,"b97931")
			ball(hull,Vector3(i*1.318,.657,z),Vector3.ONE*.069,SALT,.313)
		line_between(hull,Vector3(i*1.318,.629,.86),Vector3(i*1.318,.63,-1.399),11,.322,.024,"d9965d")
		var x=1.801*i
		# Fold the stays outboard and behind the canvas. The brass spindle
		# spans the side frame and mast only. There is no centre cross-rod.
		beam(hull,Vector3(1.302*i,-.054,-1.509),Vector3(x,-.054,-1.624),.067,TEAL)
		beam(hull,Vector3(1.225*i,-.437,-1.565),Vector3(x,-.056,-1.624),.055,BRONZE)
		rod(hull,Vector3(x,1.94,-1.624),.063,3.971,TEAL)
		for h in [.048,.32,2.18,3.858]:
			rod(hull,Vector3(x,h,-1.624),.084,.123,BRONZE)
		var shoulder=Vector3(x,3.969,-1.624)
		var cleat=Vector3(i*1.663,.043,-.472)
		beam(hull,Vector3(i*1.32,-.136,-.472),cleat,.052,TEAL)
		ring(hull,cleat,.037,.009,BRONZE).rotation.z=PI*.5
		beam(hull,shoulder,cleat+Vector3.UP*.037,.014,"d09b61")
		beam(hull,shoulder,Vector3(0,4.145,-1.624),.015,"d09b61")
		_bauble(hull,shoulder,.084)
		var axis=Vector3(0,2.18,-1.624)
		beam(hull,axis+Vector3(i*1.574,0,0),axis+Vector3(i*1.897,0,0),.043,"metal/c79a5b")
		for edge in [1.618,1.724,1.892]:
			beam(hull,axis+Vector3(i*(edge-.018),0,0),axis+Vector3(i*(edge+.018),0,0),.075,BRONZE)
		rod(hull,Vector3(x,.016,-1.624),.107,.037,"metal/9c552e")
	cakewalk()
	cradle=group(boat,Vector3(0,2.18,-1.624))
	# Canvas rolls around a single axle and drops in the wind. A free stroke provides the camber.
	sheet=group(cradle,Vector3.ZERO)
	var canvas=PlaneMesh.new()
	canvas.orientation=PlaneMesh.FACE_Z
	canvas.size=Vector2(3.07,3.246)
	canvas.subdivide_width=32
	canvas.subdivide_depth=28
	patch=mesh(sheet,canvas,Vector3(0,0,.023),IVORY)
	var m:=ShaderMaterial.new()
	m.shader=preload("res://prologue/camber.gdshader")
	patch.material_override=m
	patch.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for i in [-1.,1.]:
		beam(sheet,Vector3(-1.566,i*1.667,.023),Vector3(1.566,i*1.667,.023),.041,BRONZE)
		for j in 7:
			var x=-1.369+.456*j
			ring(sheet,Vector3(x,i*1.623,.023),.053,.009,GOLD).rotation.y=PI*.5
		beam(sheet,Vector3(i*1.566,-1.659,.023),Vector3(i*1.566,1.659,.023),.029,"metal/cf8752")
		for h in [-1.,1.]:
			ball(sheet,Vector3(i*1.567,h*1.666,.023),Vector3.ONE*.047,BRONZE)
		var socket=bezel(sheet,Vector3(i*1.577,0,.019),Vector3(.073,.167,.123),.026,"metal/80522b")
		rod(socket,Vector3(0,0,.067),.019,.011,BRONZE).rotation.x=PI*.5
	sheet.scale.y=.041
func _shoe(parent:Node3D,end:float):
	# Tapered brass boarding lip, bearing on its own foot (top 111 mm high).
	var st:=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var p=PackedVector3Array()
	for x in [-.589,.589]:
		for yz in [Vector2(.012,0.),Vector2(.11,0.),Vector2(.023,.187),Vector2(.012,.187)]:
			p.append(Vector3(x,yz.x,yz.y))
	for side in [[0,1,2,3],[4,7,6,5],[1,5,6,2],[0,3,7,4],[0,4,5,1],[2,6,7,3]]:
		for j in [0,1,2,0,2,3]:
			var u=p[side[j]]
			st.set_uv(Vector2(u.x*2.,(u.z+u.y)*2.))
			st.add_vertex(u)
	st.generate_normals()
	var sole=mesh(parent,st.commit(),Vector3(0,0,end),BRONZE)
	if end<1.:sole.rotation.y=PI
	for x in [-.557,.557]:
		rod(sole,Vector3(x,.086,.06),.022,.008,"metal/705438").rotation.x=.434
func cakewalk():
	# In local +Z from the bow down to the jetty. At the upper end the old
	# rail landed inside the tug's port capstan. The new hinge clears its foot.
	gangway=group(self,Vector3(3.004,0,-2.969),"Brow")
	gangway.rotation.y=-.371
	var length=4.396
	var pitch=(length-.391)/16.
	for j in 16:
		var pos=Vector3(0,0,.1955+(j+.5)*pitch)
		box(gangway,pos+Vector3.UP*.071,Vector3(1.09,.078,pitch-.006),TEAK if j%3 else "oak/b77442")
		for side in [-1.,1.]:
			rod(gangway,pos+Vector3(.467*side,.112,0),.019,.005,BRONZE)
	for side in [-1.,1.]:
		var x=side*.57
		box(gangway,Vector3(x,.064,length*.5),Vector3(.048,.102,length-.391),TEAL)
		box(gangway,Vector3(x,.129,length*.5),Vector3(.052,.028,length-.391),"oak/daac6c")
		box(gangway,Vector3(side*.445,.021,length*.5),Vector3(.174,.021,length-.391),"oak/773e20")
		for j in range(5):
			var z=.236+j*(length-.472)*.25
			bezel(gangway,Vector3(x,.147,z),Vector3(.054,.009,.082),.004,BRONZE)
			rod(gangway,Vector3(x,.153,z),.011,.004,"metal/805135")
	_shoe(gangway,.1955)
	_shoe(gangway,length-.1955)
	# One convex collision hull follows both brass shoes. A square collision
	# end the height of the decking catches a walking capsule at shallow angles.
	var hull=StaticBody3D.new()
	var collision=CollisionShape3D.new()
	var ramp=ConvexPolygonShape3D.new()
	var vertices=PackedVector3Array()
	for x in [-.59,.59]:
		for v in [Vector2(-.017,.0),Vector2(.015,.0),Vector2(.11,.203),Vector2(.11,length-.203),Vector2(.015,length),Vector2(-.017,length)]:
			vertices.append(Vector3(x,v.x,v.y))
	ramp.points=vertices
	ramp.margin=.0015
	collision.shape=ramp
	hull.add_child(collision)
	gangway.add_child(hull)
	batch(gangway)
	g.active(gangway,false)
func _rafters():
	var goal=group(self,EXIT_ORIGIN)
	# Carry the walk all the way up to the painted opening, with room to
	# turn back. The sky flat itself is solid even during a running jump.
	box(goal,EXIT_FLOOR,EXIT_SIZE,TEAK,true)
	first_door=group(goal,Vector3(0.,2.14,-5.788),"SkyHoist")
	wall(first_door,Vector3.ZERO,Vector3(6.244,4.52,.201))
	for i in [-1.,1.]:
		box(goal,Vector3(3.289*i,1.977,-.047),Vector3(.544,4.413,.614),TEAL,true)
		box(goal,Vector3(3.011*i,1.93,-.026),Vector3(.055,4.33,.729),SALT,false,.347)
		box(goal,Vector3(i*3.002,.591,-3.104),Vector3(.31,2.51,5.741),ROYAL,true)
		box(goal,Vector3(i*2.991,1.848,-3.104),Vector3(.33,.108,5.72),SALT)
		for j in 5:
			var pt=Vector3(3.239*i,.421+j*.744,.281)
			ball(goal,pt,Vector3.ONE*.124,GOLD)
			_bauble(goal,pt+Vector3.BACK*.097,.081)
	# A physical lip that catches the airborne player and points to the next school.
	for j in 2:
		var radius=3.306-.267*j
		for i in range(32):
			var a=PI*i/32.
			var b=a+PI/32.
			var start=Vector3(radius*cos(a),3.874+radius*sin(a),0)
			var end=Vector3(radius*cos(b),3.874+radius*sin(b),0)
			beam(goal,start,end,.157-.081*j,TEAL if j==0 else IVORY,.31)
			if i%2==0 and j==0:_bauble(goal,start+Vector3.BACK*.135,.079)
	for k in 8:
		var v=Vector3(0,-.132,-5.12+.661*k)
		box(goal,v,Vector3(5.851,.31,.629),"c5d8d9")
		box(goal,v+Vector3(0,.174,.213),Vector3(5.771,.032,.096),GOLD)
	hatch=panel(first_door,Vector3(0,.621,.102),Vector2(11.95,10.66),preload("res://prologue/open_sky.gdshader"))
	for i in [-1.,1.]:
		for j in 8:
			box(goal,Vector3(i*2.788,-.052,-.881-j*.654),Vector3(.094,2.31,.057),IVORY)
		beam(goal,Vector3(i*2.788,1.046,-5.459),Vector3(i*2.788,1.046,-.47),.073,BRONZE)
		bezel(goal,Vector3(i*2.698,1.824,-5.539),Vector3(.171,3.742,.182),.04,TEAL)
		beam(goal,Vector3(i*2.623,0.,-5.478),Vector3(i*2.623,3.611,-5.478),.026,BRONZE)
		for j in 6:_bauble(goal,Vector3(i*2.7,.331+j*.585,-5.426),.057)
	bezel(goal,Vector3(.0,3.686,-5.539),Vector3(5.57,.185,.182),.039,TEAL)
	beam(goal,Vector3(-2.623,3.611,-5.478),Vector3(2.623,3.611,-5.478),.026,BRONZE)
	# The curved top chord seats inside the *underside* of the 250 mm
	# gantry deck. Leave 194 mm of wood above the crown between the racks.
	truss(loft,Vector3(-12.69,8.492,-12.953),Vector3(12.69,8.492,-12.953),Vector3.UP,.375,21)
	cat_ledge=group(self,Vector3(0,9.113,-13.04),"Gantry")
	# Filter frames, rope stops, floor planks and wire walkway.
	box(cat_ledge,Vector3(.124,-.127,.127),Vector3(11.331,.25,3.55),TEAK,true)
	for j in 22:
		for z in [-1.441,1.601]:
			var x=j*.496-5.13
			rod(cat_ledge,Vector3(x,.013,z),.044,.027,BRONZE)
	box(cat_ledge,Vector3(.216,-.094,1.858),Vector3(11.419,.215,.155),TEAL)
	# Pad eyes are carried by two full cross members, not by free ends.
	for x in [-5.38,5.588]:
		beam(loft,Vector3(x,14.2,-9.47-GRID_CHORD),Vector3(x,14.2,-16.03+GRID_CHORD),.079,TEAL)
	for z in [-1.46,1.77]:
		beam(loft,Vector3(-5.38,14.2,z-13.04),Vector3(5.588,14.2,z-13.04),.078,TEAL)
	for x in [-5.38,-2.71,-.32,2.03,5.588]:
		for z in [-1.46,1.77]:
			beam(loft,Vector3(x,14.2,z-13.04),Vector3(x,8.943,z-13.04),.03,"9a713b")
	for side in [-1.,1.]:
		var o=group(cat_ledge,Vector3(-4.365,.023,side*.996))
		for j in 4:
			var paneling=group(o,Vector3(.185*j,.417,0))
			paneling.rotation=Vector3(.13,-.23,.226*j)
			bezel(paneling,Vector3.ZERO,Vector3(.072,1.15,1.343),.026,DARK)
			box(paneling,Vector3(.046,0,0),Vector3(.021,1.033,1.272),["db4e49","ad6555","3469cb","fbb343"][j],false,.26)
	perch=group(cat_ledge,Vector3(-3.253,.014,-.325))
	light(perch,Vector3(1.463,2.692,.22),"ffdb9a",4.621,5.73)
	light(perch,Vector3(-1.05,1.832,.414),"a6cdff",1.961,4.03)
	var slab=box(perch,Vector3(.768,.669,0),Vector3(.711,.117,1.406),TEAK,true)
	for z in [-.53,.53]:
		for x in [.51,1.01]:beam(perch,Vector3(x,.021,z),Vector3(x,.699,z),.041,TEAL)
	preload("res://prologue/water_keys.gd").build(self,perch,pegs)
	# Bidirectional gangway. The upper landing stops at the *surface* of
	# the ramp rather than projecting a metre over the climb as a shelf.
	box(cat_ledge,Vector3(-2.99,-.115,-2.986),Vector3(1.586,.208,3.18),TEAK,true)
	var top:=Vector3(-2.197,9.102,-16.099)
	var toe:=Vector3(1.79,5.36,-16.099)
	var pitch:=atan2(toe.y-top.y,toe.x-top.x)
	var normal:=Vector3(-sin(pitch),cos(pitch),.0)
	var run:=top.distance_to(toe)
	var p:=box(self,top.lerp(toe,.5)-normal*.138,Vector3(run+.042,.276,1.582),TEAK,true)
	p.rotation.z=pitch
	for z in [-.756,.756]:box(p,Vector3(0,.125,z),Vector3(run,.042,.067),SALT)
	line_between(loft,Vector3(2.03,8.943,-11.27),Vector3(5.588,8.943,-11.27),14,.345,.02,IVORY,true)
func _rubber():
	preload("res://prologue/chalk_pose.gd").bind(self)

func line_grip(world:Vector3,w:float,flex:float):
	preload("res://prologue/chalk_pose.gd").write(self,world,w,flex)

func pulse(dt,t,active):
	var power=1. if active else .13
	light_power=lerpf(light_power,power,1.-exp(-dt*2.81))
	g.env.tonemap_exposure=1.061+.1*light_power
	if shade_sun:shade_sun.light_energy=1.474+light_power*.512
	for j in shoal:
		var move:Vector3=j[0].basis.x
		j[0].position=j[1]+move*(WAVE_TRAVEL.x*sin(t*1.672+j[3])*j[2]*light_power)+Vector3.UP*light_power*j[2]*sin(t*2.135+j[3])*WAVE_TRAVEL.y
	for k in seagulls:
		var flap=k[0]
		var side:float=float(k[2])
		flap.rotation.z=side*(.06+.22*sin(t*2.15+.85*float(k[1])))*light_power
	for i in kites.size():
		var u=kites[i]
		u.rotation.z=.047*cos(t*.77+.62*i)
	gleam.scale=Vector3.ONE*(.013+.009*cos(4.661*t))
	screw.rotation.z=-.387*t
