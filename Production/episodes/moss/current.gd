extends "res://episodes/moss/forest.gd"

# Distances are measured along -Z, lateral coordinates along the local bend.
const VORTEX:=preload("res://episodes/moss/whirl.gdshader")
const WIDTH:=1.557
const LIMIT:=1.257
const NUM_BUOYS:=5
const BUOY_DISTANCE:=24.
const END:=NUM_BUOYS*BUOY_DISTANCE
const LEAP:=3.26
const WEIGHT:=7.14
const WHIRL:=0
const BERRY:=1
const SWEET:=2
const ARM:=3
const RAMP:=4
const PALE:=Color("c6f9e9")
var glide:=false
var soft:=false
var assist:=false
var player:Node3D
var pennant:MeshInstance3D
var little
var shadow_pad:MeshInstance3D
var tilt:=.0
var roll:=.0
var yaw:=.0
var pitch:=.0
var lean:=.0
var look_up:=.0
var look_side:=.0
var look_timer:=.0
var jump_buffer:=.0
var lift:=.0
var height:=.0
var side:=.0
var drift:=.0
var speed:=.0
var boost:=.0
var buoy:=0
var capsize:=-1.
var splash_count:=0
var since:=.0
var runout:=-1.
var sailing:=false
var curtain_cut:=false
var wake:CPUParticles3D
var motes:=0
var chain:=0
var hazards:=[]
var sparks:=[]
var dancers:=[]
var waters:=[]
var parting:=false
var alt:=false
var orchard
var veering:=false
var eye:Vector3
var target:Vector3

# Build the *real next room* while the player is still exploring or
# dancing. No second viewport, camera, or gameplay actors on standby.
var prepared_steps:=0
var prepared:=false
var _skin:Material
var _lip:Material
var _edge:Material
var threshold_lights:=[]
var disco_called:=false
var door_panels:=[]

func prepare_slice(is_glide:bool):
	if prepared:return
	glide=is_glide
	assist=host.host.assist()
	if prepared_steps==0:
		_skin=dyes["tuft_moss"] if glide else stream()
		_lip=dyes["willow"] if glide else dyes["tuft_thyme"]
		_edge=dyes["gilded"] if glide else dyes["stem"]
	var strips:=5 if glide else 3
	var j:=prepared_steps-13*strips
	if j<0:
		var layer:=prepared_steps%strips
		var metre:=(floorf(float(prepared_steps)/float(strips))-1.)*12.
		if layer==0:_contour(metre,_skin,0,.0)
		else:
			_contour(metre,_edge if layer>2 else _lip,2 if layer>2 else 1,-1. if layer%2==1 else 1.)
	elif j<60:
		if j==0:preload("res://set/review.gd").mark("river.route")
		_build_plants(j-3)
	elif j==60:
		preload("res://set/review.gd").mark("river.plants")
		_build_obstacles()
	elif j==61:
		preload("res://set/review.gd").mark("river.obstacles")
		_party()
	elif j==62 and glide:
		if orchard==null:
			orchard=preload("harvest.gd").new()
			orchard.build(self)
		orchard.prepare_slice(self)
		if not orchard.done:return
	else:
		season(21.)
		prepared=true
		preload("res://set/review.gd").mark("river.prepared",glide)
	prepared_steps+=1

func enter(_owner,data:Dictionary):
	glide=host.section==4
	soft=host.controls.prefs.reduced
	assist=host.host.assist()
	weather(true,glide)
	var air:=sky.environment
	air.fog_light_color=Color("ffbb94") if glide else Color("fffada")
	air.fog_density=.0126 if glide else .0103
	air.background_mode=Environment.BG_SKY
	var sky_mat:=ProceduralSkyMaterial.new()
	sky_mat.sky_top_color=Color("824882") if glide else Color("319eca")
	sky_mat.sky_horizon_color=Color("ffcb92") if glide else Color("fff5da")
	sky_mat.ground_horizon_color=sky_mat.sky_horizon_color
	sky_mat.ground_bottom_color=Color("9d585a") if glide else Color("609880")
	sky_mat.sky_curve=.22
	air.sky=Sky.new()
	air.sky.sky_material=sky_mat
	air.ambient_light_energy=.384
	air.volumetric_fog_density=.0035
	while not prepared:prepare_slice(glide)
	if glide and orchard:orchard.light(self)
	preload("res://set/review.gd").mark("river.party")
	player=branch()
	var ride:=make("Float" if glide else "Paper",Vector3.ZERO,.0,1.,player)
	if not glide:ride.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if not glide:pennant=make("Pennant",Vector3(.0,.384,-.172),.0,1.,player)
	little=host.host.actor("plush")
	player.add_child(little)
	little.position=Vector3(.0,.018 if glide else .082,.037 if glide else .084)
	if little.has_method("set_gel"):little.set_gel(Color("fff6d8"),1.12,.61)
	shadow(player,Vector3(.0,.011 if glide else .081,.054),Vector2(.314,.252),.932)
	shadow_pad=shadow(self,Vector3.ZERO,Vector2(.621,.887),.89)
	if not glide:_wake()
	buoy=clampi(int(data.get("buoy",0)),0,NUM_BUOYS-1)
	_spawn()
	if not glide and buoy==0:host.speak("4.current",3.54)

func _center(s:float)->Vector3:
	if glide:
		var mag:=1.354+.847*smoothstep(7.,43.,s)
		return Vector3(mag*sin(.293*s-.42)+.573*sin(.612*s+.78),-s*.148+.223*sin(s*.396+.21)+.071*sin(s*.936),-s)
	return Vector3(1.141*sin(.317*s+.51)+.341*sin(.712*s),-s*.043+.057*sin(s*.443),-s)

func _slope(s:float)->float:return (_center(s+.016).y-_center(s-.016).y)/.032
func _curve(s:float)->float:return (_center(s+.016).x-_center(s-.016).x)/.032
func _bend(s:float)->float:
	if glide:return -(1.354+.847*smoothstep(7.,43.,s))*.085849*sin(.293*s-.42)-.214615*sin(.612*s+.78)
	return -.11466*sin(.317*s+.51)-.17287*sin(.712*s)

func _at(s:float,x:=.0,h:=.0)->Vector3:
	var high:=x*x*.178+x*x*x*x*.035-x*clampf(_bend(s)*.731,-.293,.293) if glide else x*x*.009
	return _center(s)+Vector3(x,h+high,.0)

func _pose(s:float,x:float)->Basis:
	var right:=(_at(s,x+.04)-_at(s,x-.04)).normalized()
	var forward:=(_at(s+.042,x)-_at(s-.042,x)).normalized()
	var up:=right.cross(forward).normalized()
	return Basis(right,up,right.cross(up)).orthonormalized()


func _row(s:float,u:float,kind:int,sign_x:float)->Vector3:
	if kind==0:return _at(s,lerpf(-WIDTH,WIDTH,u))
	if not glide:
		# The water enters under an overhanging, scalloped moss bank. Its
		# crest and the grass roots below are evaluated on this same surface.
		var bend:=s*1.041+sign_x
		var wiggle:=.034*cos(7.12*s+sign_x)+.017*sin(16.2*s)+.009*cos(28.5*s+sign_x)
		var cove:=.083*(1.19+cos(3.82*s+sign_x))+.035*sin(5.61*s)+wiggle
		var d:=u*1.24-.128+cove*(1.-smoothstep(.25,.81,u))
		var rise:=.117+cos(bend*2.)*.046+wiggle
		var h:=-.192+.372*smoothstep(.0,.186,u)+rise*sin(PI*minf(u*1.6,1.))
		h+=.026*cos(9.21*s+u*25.+sign_x)+.013*sin(14.32*s+u*32.122)
		h-=.119*smoothstep(.52,.97,u)
		return _at(s,sign_x*(WIDTH+d),h)
	var high:=.12
	var radius:=.192
	var p:=_at(s,sign_x*WIDTH,-.041)
	if kind==2:
		var t:=u*TAU
		return p+Vector3(sign_x*(.062+.046*cos(t)),high+radius*.88+.047*sin(t),.0)
	var a:=u*TAU
	var detail:=.021*cos(s*7.61)+.019*cos(s*13.48+sign_x)
	return p+Vector3(sign_x*(radius-.048+radius*cos(a)),high-.082+(radius+detail)*sin(a),.0)

func _contour(start:float,dye:Material,kind:int,sign_x:float):
	var mesh:=ArrayMesh.new()
	var points:=PackedVector3Array()
	var normals:=PackedVector3Array()
	var uvs:=PackedVector2Array()
	var faces:=PackedInt32Array()
	var cols:int=[23,26,12][kind]
	var rows:=92 if kind==0 else 166
	for j in rows:
		var s:=start+12.*float(j)/float(rows-1)
		for k in cols:
			var u:=float(k)/float(cols-1)
			points.append(_row(s,u,kind,sign_x))
			uvs.append(Vector2(u,s))
			if j+1==rows or k+1==cols:continue
			var i:=j*cols+k
			if sign_x>=.0:faces.append_array([i,i+cols,i+1,i+1,i+cols,i+cols+1])
			else:faces.append_array([i,i+1,i+cols,i+1,i+cols+1,i+cols])
	for j in rows:
		for k in cols:
			var i:=j*cols+k
			var t:=points[i+1 if k+1<cols else i]-points[i-1 if k>0 else i]
			var v:=points[i+cols if j+1<rows else i]-points[i-cols if j>0 else i]
			var n:=t.cross(v).normalized()
			normals.append(-n if sign_x<.0 else n)
	var arrays:=[]
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX]=points
	arrays[Mesh.ARRAY_NORMAL]=normals
	arrays[Mesh.ARRAY_TEX_UV]=uvs
	arrays[Mesh.ARRAY_INDEX]=faces
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	mesh.surface_set_material(0,dye)
	var node:=MeshInstance3D.new()
	node.mesh=mesh
	node.visibility_range_end=30.
	node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)


func _build_plants(index:int):
	# The ride leaves the giant's conservatory and comes out above the canopy.
	# A real orchard, terraces, teapots and parapets pass the eye in parallax.
	for i in range(index,index+1):
		var s:=float(i)*2.29
		var center:=_center(s)
		var head:=-atan(_curve(s))
		for j in 2:
			var d:=1. if j==1 else -1.
			var shore:=_at(s,d*WIDTH,.0)
			# Near the lens, blades break the silhouette. Beyond the close
			# patches the continuous surveyed moss texture remains visible.
			for v in 10:
				var station:=s+(float(v)-4.5)*.229
				var phase:=station*4.53+d
				var row:=.16+.067*(1.+sin(phase))
				var rim:=_row(station,row,1,d)
				var plinth:=_row(station+.045,.33+.09*cos(phase),1,d)
				instance("Sprig",rim-Vector3.UP*.019,.761+.44*absf(sin(phase)),phase,-.193,d*.328)
				instance("Cushion",plinth-Vector3.UP*.011,.831+.284*sin(phase),phase)
				if v%2==0:instance("Frond",rim-Vector3.UP*.014,1.13+.38*sin(phase),phase,.0,d*.248)
				if v%3==1:instance("Sprig",plinth-Vector3.UP*.016,1.44+.524*cos(phase),phase+.11)
				if not glide and v%3==2:
					var foot:=_row(station,.124,1,d)
					instance("Clover",foot-Vector3.UP*.026,.81+.201*cos(phase),phase,.488,d*.416)
			var sig:=i+j*4
			var offset:=.42*sin(s*.478+d)
			if i%3==0:
				var span:float=rng.randf_range(1.31,1.97)
				var far:=center+Vector3(d*(9.6+offset),-3.13,2.4*d)
				if not glide or i<0 or i>=12:
					instance("Banks",far,2.23 if not glide else 1.46,d*1.47)
					instance("PeachTree",far+Vector3(.0,1.17,.0),span+1.01,d*1.41)
					instance("WhiteCloud",far+Vector3(d*2.86,6.38+2.07*cos(i*.6),3.4),1.78)
					if sig%4<2:
						instance("Tower",far+Vector3(.0,.463,1.712),.94+span*.471,d*1.73)
			var flower_key:String=FLOWERS[posmod(sig,4)]
			if not glide:
				instance("Banks",shore+Vector3(d*4.292,-1.269,.0),.983,d*PI*.5)
				instance("Fleece",shore+Vector3(d*1.283,-.327,.0),2.819)
				for k in 3:
					var ta:=s+(k-1)*.806
					var at:=_at(ta,d*2.312,.191)
					flora(at+Vector3(.0,-.083,.0),1.41+.21*offset)
					if k==0 and posmod(i,8)!=2:instance("Toadstool",at+Vector3(-d*.12,.027,.0),1.47+.59*offset,d+s*.751,.11*cos(s),d*.183)
				match posmod(sig,8):
					0:
						_waterfall(2.061 if absf(s)<.37 else s,d)
					1,2:
						instance("PeachTree",center+Vector3(d*(3.98+offset),-.371,.0),1.39+offset,d)
						instance("Acorn",shore+Vector3(d*.921,.041,.0),3.976,d)
					3:
						instance("Saucer",center+Vector3(d*3.431,.0,.0),5.513,.0)
						instance("Cup",center+Vector3(d*3.431,.01,.0),5.53,d)
					4,5:
						instance("Lantern",shore+Vector3(.0,2.017+offset,.21),1.66)
						instance("Tower",center+Vector3(d*5.919,-.271,.0),1.14+offset,d)
					6:
						instance("Harp",shore+Vector3(d*1.354,.0,.0),2.968,-d*1.064)
					7:
						instance("Fern",shore+Vector3(d*.75,.0,.0),6.743,d)
						bloom(flower_key,shore+Vector3(d*.54,.689,.0),3.071,d,.88,.517)
			else:
				var table:=center+Vector3(d*(3.879+offset),-2.061,.0)
				if i<0 or i>=11:
					match posmod(sig,7):
						0:
							instance("Crown",table,4.593,d)
							instance("Confection",table+Vector3(d*1.797,-.3,-1.783),2.59,d)
						1,5:
							instance("Confection",table,2.392+offset,d)
							instance("Berry",shore+Vector3(d*.73,-.335,.0),4.31,d)
						2:
							for k in 4:instance(CAKES[(k+j)%3],table+Vector3(.0,k*.745,.0),3.768,d)
						3,4:
							instance("WhiteCloud",table,1.5+.81*offset,head)
							instance("Tower",table+Vector3(d,.0,.0),.77,d*1.84)
						6:
							instance("Croissant",table+Vector3(.0,1.897,.0),4.089,d*.98)
				for k in 4:
					var t:=s+(k-1.5)*.566
					var pt:=_at(t,d*1.574,.151)
					var a:=.47*sin(t*1.38)
					instance("Sprig",pt,rng.randf_range(.76,1.58),d*2.)
					if k==1:instance("Clover",pt,.97+a,d*.54)
					if k==2:instance("Fern",pt,1.245+a,d)
				if sig%2==0:
					bloom(flower_key,shore+Vector3(d*.083,.375,.0),1.51,d,.784,.323)
					instance("Berry",shore+Vector3(d*.123,.219,.31),1.649,d)
			if i%6==1:wing(shore+Vector3(-d*.493,1.374,.0),1.47)
		if i%4==0 and s>1. and s<END-5.:
			var beam:=Vector3(-.26,head,.899*signf(cos(s*.281)))
			shaft(center+Vector3(.14,1.06,.411),1.13,9.32,beam,.112)
			shaft(center+Vector3(.64,1.25,-.17),.53,8.91,beam,.147)
		if i%8==2 and s<END-7.:
			if glide:
				if i>=10:instance("Gateau",center-Vector3.UP*.11,1.38)
			else:
				arch(center+Vector3(.0,-.29,.0),.0,3.238)
				for h in [-1.,1.]:instance("Lantern",center+Vector3(h*.932,1.713,.0),.97)
		if not glide and i%8==6:
			for k in 3:
				var p:=_center(s-.775*k)
				var bird:=make("Swan",p,PI,1.+k*.161)
				bird.visibility_range_end=15.
				dancers.append([bird,s-.775*k,float(k)])

func _waterfall(s:float,d:float):
	var river:=_center(s)
	var body:=branch(river+Vector3(d*3.573,1.024,.0),PI if d>0 else .0)
	var pot:=make("Pot",Vector3.ZERO,.0,5.309,body)
	pot.rotation.z=-.524
	pot.visibility_range_end=19.
	var start:=pot.to_global(Vector3(.314,.282,.0))
	var end:=river+Vector3(d*1.009,.007,-.276)
	var strip:=SurfaceTool.new()
	strip.begin(Mesh.PRIMITIVE_TRIANGLES)
	strip.set_material(stream(true))
	var cols:=38
	var rows:=63
	for row in rows:
		var t:=float(row)/(rows-1.)
		var pt:=start.lerp(end,t)
		pt.y=lerpf(start.y,end.y,t*t)
		pt.x-=d*.129*sin(t*PI)
		var tangent:=Vector3(end.x-start.x-d*.129*PI*cos(t*PI),2.*t*(end.y-start.y),end.z-start.z).normalized()
		var u_axis:=tangent.cross(Vector3.BACK).normalized()
		var v_axis:=tangent.cross(u_axis).normalized()
		for col in cols:
			var u:=float(col)/(cols-1.)
			var a:=u*TAU
			var radius:=.171-.052*sin(t*2.9)+.094*smoothstep(.834,1.,t)
			radius*=1.+.079*sin(5.*a+2.81*t)+.046*cos(9.*a-.94*t)
			var radial:=u_axis*cos(a)+v_axis*sin(a)
			strip.set_uv(Vector2(u,t))
			strip.set_normal(radial)
			strip.add_vertex(pt+radial*radius)
	for row in rows-1:
		for col in cols-1:
			var i:=row*cols+col
			for k in [i,i+1,i+cols,i+1,i+cols+1,i+cols]:strip.add_index(k)
	var water:=MeshInstance3D.new()
	water.mesh=strip.commit()
	water.visibility_range_end=19.
	water.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(water)
	waters.append([end,.0])

func _party():
	var p:=_center(END)
	for i in 3:
		var at:=_center(END+float(i)*2.33)
		var span:=.978+i*.245
		instance("Gateau",at,span)
		for edge:float in [-1.,1.]:
			pillar(at+Vector3.RIGHT*(1.46*span*edge),.148*span,1.71*span)
		for d in [-1.,1.]:
			instance("Confection",at+Vector3(d*(1.842+.328*i),-.627,.0),1.69+i*.331,d*.47)
			instance("Candle",at+Vector3(d*1.393,.537,.0),1.146,d)
			instance("Lantern",at+Vector3(d*.912,1.921,.08),.92)
			instance("Crown",at+Vector3(d*(3.819+.45*i),-1.031,.0),4.87,d)
		if i==1:
			lamp(at+Vector3.UP*1.47,2.1,5.413,"ffc170")
	var dest:=_center(END+5.)
	if not glide:
		_dance_doors()
	if glide:
		make("Table",dest-Vector3.UP*2.349,.0,2.614).visibility_range_end=24.
		make("Crown",dest+Vector3(.0,-.091,-1.658),.781,4.37).visibility_range_end=24.
		for j in 19:
			var angle:=TAU*float(j)/19.
			var pt:=dest+Vector3(cos(angle)*2.418,.09,sin(angle)*1.021-1.773)
			instance(CAKES[j%3],pt,1.193,angle)
			instance("Berry",pt+Vector3.UP*.133,1.374,angle)
	else:
		for i in 6:
			var pt:=_center(END+3.+.736*i)
			make("RaftLeaf",pt+Vector3(.0,.01,.0),.0,2.37).visibility_range_end=15.
	for i in 21:
		var a:=float(i)*TAU/21.
		instance("WhiteCloud",p+Vector3(cos(a)*6.24,1.2+3.37*sin(a),-8.31-.84*sin(a*.6)),1.178,a)



# The lanterns are visible through a seam in the curtains before the
# passenger can see the dance floor. The same music feeds both spaces.
func _dance_doors():
	var at:=_center(END+2.71)
	for sign_x:float in [-1.,1.]:
		var curtain:=make("Curtain",at+Vector3(.0,-.45,.0),.0,.992)
		curtain.scale.x*=sign_x
		curtain.visibility_range_end=17.
		door_panels.append([curtain,sign_x,at.x])
		var spill:=lamp(at+Vector3(.51*sign_x,1.09,.69),.0,4.65,"ff489d" if sign_x<0. else "64ecff")
		spill.shadow_enabled=false
		spill.distance_fade_enabled=true
		spill.distance_fade_begin=15.
		threshold_lights.append(spill)

func _threshold():
	if glide or since<END-15.:return
	if not disco_called:
		disco_called=true
		host.speak("4.disco_entry_nyamu",4.61)
		preload("res://set/review.gd").mark("river.heard",since)
	var near:=smoothstep(END-15.,END,since)
	var gap:=smoothstep(END-1.5,END+2.2,since)
	var clock:=time
	var desk=host.host.get("foley")
	if is_instance_valid(desk) and desk.has_method("room_track"):
		var feed:AudioStreamPlayer=desk.room_track("ch4_friends_wine_dj_drop",true,false,.0)
		if is_instance_valid(feed):clock=feed.get_playback_position()
		desk.room_mix(-28.+12.*near+6.*gap,250.+370.*near+14300.*gap,1.-.92*near)
	var pulse:=1.-smoothstep(.0,.42,fposmod(preload("spool/phrase.gd").beat(clock+31.7),1.))
	if soft:pulse=.24
	for n in threshold_lights:
		n.light_energy=(.33+1.21*near+.74*gap)*(.77+.47*pulse)
	for item in door_panels:
		item[0].position.x=item[2]+item[1]*(.063+.118*near+2.583*gap)

func _build_obstacles():
	# Every gold trail rewards a particular line but the opposite bank or a
	# timely leap always remains open. Some flowers lift the rider much higher.
	for j in NUM_BUOYS:
		var at:=float(j)*BUOY_DISTANCE
		for d in [-1.,1.]:
			var flag:=make("Buoy",_at(at,d*1.331),.0,1.11)
			flag.basis=_pose(at,d*1.331)
			flag.visibility_range_end=19.
			if not glide:bobbing.append([flag,flag.position.y,d*.541])
		var k:=1. if j%2==0 else -1.
		_hazard(at+5.61,-k*.114,SWEET if glide else WHIRL,.576)
		_star_line(at+5.61,k*.81,.19)
		if j==0 or j==3:
			_hazard(at+11.93,k*.64,BERRY if glide else WHIRL,.647)
			_star_line(at+11.93,-k*.625,.18)
		else:
			for d in [-1.,1.]:_hazard(at+11.93,d*.957,SWEET if glide else WHIRL,.556)
			_star_line(at+11.93,.0,.17)
		if j==1 or j==4:
			for d in [-1.,1.]:_hazard(at+18.79,d*.37,ARM if glide else WHIRL,.513)
			_star_line(at+18.79,.0,.746,true)
		else:
			_hazard(at+17.037,-k*.61,RAMP,.461)
			_hazard(at+18.79,-k*.525,BERRY if glide else WHIRL,.661)
			_spring_line(at+17.037,-k*.61)
			_star_line(at+18.79,k*.816,.173)
		if j==2 or j==3:
			_hazard(at+21.962,k*.621,SWEET if glide else WHIRL,.527)
			_star_line(at+21.962,-k*.653,.194)

func _cruise(s:float)->float:
	var flow:=(2.868 if glide else 2.474)+minf(.61,s*.0064)
	if assist:flow*=.799
	if glide:flow+=clampf(-_slope(s)*.79,.0,.214)
	return flow

# Forecast the same semi-implicit jump that _drive integrates, starting
# on the leading edge of the leaf. The W line survives downhill speed
# changes and includes the takeoff boost, not three equally spaced dots.
func _spring_line(start:float,lane:float):
	var dt:=1./float(Engine.physics_ticks_per_second)
	var s:=start-.224
	var v:=_cruise(s)*1.19
	var y:=.011
	var vy:=LEAP*1.28
	var t:=.0
	for at:float in [.258,.556,.858]:
		while t<at:
			t+=dt
			v=move_toward(v,_cruise(s)*1.19+maxf(.0,1.13-t)*.747,dt*4.19)
			s+=dt*v
			vy-=WEIGHT*dt
			y+=dt*vy
		_place_star(s,lane,y+.178,true,true)

func _place_star(s:float,x:float,h:float,high:bool,on_arc:=false):
	var p:=_at(s,x,h)
	var n:=make("Twinkle",p,.0,.994 if high else .671)
	n.visibility_range_end=15.
	n.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	sparks.append({"s":s,"x":x,"h":h,"start":p,"obj":n,"taken":false,"phase":s*3.176,"arc":on_arc})

func _star_line(s:float,x:float,h:float,high:=false):
	for i in [-1.,.0,1.]:
		var t:float=s+i*(.844 if high else .691)
		var px:float=x*(1.-absf(i)*.087)
		var y:float=h*(1.-(.36 if high else .024)*absf(i))
		_place_star(t,px,y,high)

func _hazard(s:float,x:float,kind:int,r:float):
	var obstacle:=branch(_at(s,x,.0))
	obstacle.basis=_pose(s,x)
	var vertical:=.0
	var root:MeshInstance3D
	match kind:
		WHIRL:
			var circle:=PlaneMesh.new()
			circle.size=Vector2.ONE*r*2.32
			circle.subdivide_width=43
			circle.subdivide_depth=43
			var material:=ShaderMaterial.new()
			material.shader=VORTEX
			circle.material=material
			root=MeshInstance3D.new()
			root.mesh=circle
			obstacle.add_child(root)
			root.position.y=.043
			root.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			vertical=.164
		BERRY:
			root=make("Berry",Vector3.ZERO,PI*.31,r*6.1,obstacle)
			vertical=r*.832
		SWEET:
			root=make(CAKES[rng.randi()%3],Vector3.UP*r*.38,.0,r*2.47,obstacle)
			root.rotation.x=.227
			root.rotation.z=.143
			vertical=r*.697
		ARM:
			root=make("Croissant",Vector3.UP*.011,.0,1.22,obstacle)
			vertical=.281
		RAMP:
			root=make("RaftLeaf",Vector3.UP*.054,.0,1.,obstacle)
			root.rotation.x=.22
			for i in 9:
				var d:float=(i-4)*.054
				make("Twinkle",Vector3(d,.155-.35*absf(d),absf(d)-.025),.0,.214,obstacle)
	root.visibility_range_end=17.
	if glide and kind!=RAMP:shadow(obstacle,Vector3.UP*.016,Vector2.ONE*r*1.84,.941)
	hazards.append({"s":s,"x":x,"y":vertical,"kind":kind,"radius":r,"root":root,"used":false})

func _wake():
	wake=CPUParticles3D.new()
	add_child(wake)
	var paper:=QuadMesh.new()
	paper.size=Vector2.ONE*.053
	paper.material=glaze(Color(.921,1.128,1.146,.487))
	wake.mesh=paper
	wake.amount=109
	wake.lifetime=.286
	wake.local_coords=false
	wake.direction=Vector3(.0,1.,.6)
	wake.spread=61.
	wake.gravity=Vector3(.0,-3.87,.0)
	wake.initial_velocity_min=.64
	wake.initial_velocity_max=1.174
	wake.angle_max=TAU
	wake.angular_velocity_max=1.72
	wake.emission_shape=CPUParticles3D.EMISSION_SHAPE_BOX
	wake.emission_box_extents=Vector3(.186,.009,.102)
	wake.scale_amount_min=.39
	wake.scale_amount_max=1.19
	wake.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	wake.emitting=false

func _spawn():
	if disco_called and not glide:
		var desk=host.host.get("foley")
		if is_instance_valid(desk) and desk.has_method("close_room"):desk.close_room()
		for lantern in threshold_lights:lantern.light_energy=0.
		for item in door_panels:item[0].position.x=item[2]
		disco_called=false
	parting=false
	since=buoy*BUOY_DISTANCE
	capsize=-1.
	runout=-1.
	side=.0
	drift=.0
	lift=.0
	height=.0
	lean=.0
	tilt=.0
	roll=.0
	pitch=.0
	boost=.0
	jump_buffer=.0
	speed=.0
	look_timer=.0
	look_side=.0
	look_up=.0
	chain=0
	sailing=false
	yaw=-atan(_curve(since))
	for o in hazards:
		if o.s>since:o.used=false
	for star in sparks:
		if star.s>since:
			star.taken=false
			star.obj.visible=true
	host.book.vanishing=false
	host.book.callout("4.glide" if glide else "4.boat",["left","right","jump"],8 if glide else 7)
	host.book.pop()
	host.book.burst(host.book.size*.52,26,true)
	_draw_ride(.0,true)
	_follow(.0,true)
	host.host.perform(little,"wave",1.41,host.cam.position)

func look(delta:Vector2):
	look_side=clampf(look_side+delta.x,-.87,.87)
	look_up=clampf(look_up-delta.y,-.32,.46)
	look_timer=.52

func _spring(auto:=false):
	if not auto:host.book.used()
	jump_buffer=.0
	lift=LEAP*(1.28 if auto else 1.)
	height=.011
	host.host.perform(little,"wave" if auto else "reach",.761,player.position+Vector3.UP*1.26)
	host.host.sfx("dash")
	if auto:
		host.book.pop()
		boost=1.13
	puff(player.position,34,1.53,false,Color("ffe083") if glide else PALE)

func _fall():
	if capsize>=.0 or runout>=.0:return
	capsize=.0
	host.book.failed=true
	splash_count+=1
	host.fallen=true
	host.save({"buoy":buoy})
	host.book.vanishing=true
	host.host.sfx("timpani" if glide else "drop")
	host.host.perform(little,"shock",.65)
	host.book.burst(host.cam.unproject_position(player.position),41)
	puff(player.position,89,2.681,true,Color("ffd5b6") if glide else PALE)

func _obstacles():
	for item in hazards:
		var distance:float=item.s-since
		if absf(distance)>2.33 or item.used:continue
		var lateral:float=absf(side-item.x)
		var radius:float=item.radius
		if item.kind==RAMP:
			if absf(distance)<.224 and lateral<radius and height<.173:
				item.used=true
				_spring(true)
			continue
		var clearance:float=item.y
		var rad:=radius*(.713 if assist else .885)
		var risk:=Vector2(lateral,distance*.92).length()
		if distance>.0 and distance<.865 and item.kind==WHIRL and lateral<radius*1.1 and height<.129:
			drift+=clampf(item.x-side,-.35,.35)*.024
		if risk<=rad:
			if height<clearance:
				_fall()
				return
			if absf(distance)<.11 and height>=clearance:
				item.used=true
				puff(player.position,11,.72)
	for star in sparks:
		if star.taken or absf(since-star.s)>.289:continue
		var radius_x:=.523 if star.arc else .377
		var radius_y:=.437 if star.arc else .363
		if absf(side-star.x)>radius_x or absf(height+.178-star.h)>radius_y:continue
		star.taken=true
		star.obj.visible=false
		motes+=1
		chain+=1
		if chain%3==0:
			var desk=host.host.get("foley")
			if is_instance_valid(desk):desk.play_cue("page0" if glide else "drop",-9.,.91,false,"leaf" if glide else "water")
			boost=maxf(boost,.866)
			host.book.burst(host.cam.unproject_position(star.start),13,true)
			host.host.perform(little,"clap",.36)
		puff(star.start,13,.873)


func _drive(dt:float,axis:Vector2):
	if host.press("alt_action"):
		alt=not alt
		host.host.sfx("paper")
	if host.press("jump"):jump_buffer=.164
	if not sailing and (axis.length_squared()>.013 or jump_buffer>.0 or host.press("action")):
		sailing=true
		puff(player.position,24,1.34,false,PALE)
	if not sailing:return
	boost=maxf(.0,boost-dt)
	var flow:=_cruise(since)
	var brake:=1.-axis.y*.19
	speed=move_toward(speed,flow*brake+boost*.747,dt*4.19)
	var bias:=clampf(-_bend(since)*speed*speed*.731,-2.181,2.181)
	if not veering and absf(axis.x)>.245 and speed>.36:host.book.used()
	veering=absf(axis.x)>.245 and speed>.36
	var steer:=axis.x*(2.496 if glide else 2.26)
	drift=move_toward(drift,steer,dt*(7.68 if height<.021 else 4.345))
	drift+=bias*dt
	side+=drift*dt
	if absf(side)>LIMIT:
		side=clampf(side,-LIMIT,LIMIT)
		if absf(drift)>1.063:
			puff(player.position,12,.681,false,Color("effa8d") if glide else PALE)
			host.host.sfx("paper" if glide else "drop")
			speed*=.773
		drift=clampf(drift,-.36,.36)*-.33
	var was:=_at(since,side,height)
	since+=speed*dt
	if since>END-.5:
		var boat:=_at(since,side,height)
		var clear:=stop_at_posts(boat,was,.152,.319)
		if clear!=boat:
			side=clampf(clear.x-_center(since).x,-LIMIT,LIMIT)
			drift=move_toward(drift,.0,dt*11.)
	if jump_buffer>.0 and height<=.001:_spring()
	jump_buffer=maxf(.0,jump_buffer-dt)
	if height>.0:
		lift-=WEIGHT*dt
		height+=lift*dt
		if height<=.0:
			lift=.0
			height=.0
			host.host.sfx("paper" if glide else "drop")
			puff(player.position,26,1.137,false,Color("effa8d") if glide else PALE)
			host.host.perform(little,"tuck",.312)
	_obstacles()
	if capsize>=.0:return
	var current:=mini(NUM_BUOYS-1,floori(since/BUOY_DISTANCE))
	if current>buoy:
		buoy=current
		host.save({"buoy":buoy})
		host.book.pop()
		puff(player.position,36,1.461)
	if since>=END-7.3 and not parting:
		parting=true
		if glide and host.host.has_method("prepare_film"):host.host.prepare_film("A4-02")
		host.host.perform(little,"wave",2.67,host.cam.position)
		if glide:host.speak("4.gala",3.54)
	if since>=END:
		runout=.0
		host.book.vanishing=true
		host.book.burst(host.book.size*.5,69,true)
		host.host.sfx("dash")
		puff(player.position,61,2.74)

func _draw_ride(dt:float,snap:=false):
	var wet:=not glide
	var curve:=-atan(_curve(since))
	var spring:=1. if snap else 1.-exp(-dt*7.41)
	yaw=lerp_angle(yaw,curve-drift*.117,spring)
	var wave:=.011*sin(time*6.9+since*4.971) if wet else .002*sin(time*21.)
	var water:=-.029 if wet else .014
	var at:=_at(since,side,water+wave)
	var floor_pitch:=atan(_slope(since))
	var angle:=atan((_at(since,side+.05).y-_at(since,side-.05).y)*10.)
	var flow:=clampf(speed/2.091,.0,1.)
	shadow_pad.position=at+Vector3.UP*(.066 if wet else .014)
	shadow_pad.basis=_pose(since,side)
	shadow_pad.mesh.material.set_shader_parameter("weight",clampf(.853-height*.57,.13,.853))
	var hand:=.055*sin(time*5.68) if wet else .029*sin(since*3.912)
	var turn:=atan(_bend(since)*flow)
	pitch=lerpf(pitch,floor_pitch+clampf(lift*.116,-.325,.33)+wave*.75,spring)
	roll=lerpf(roll,angle+turn*.274-drift*.057+hand,spring)
	player.position=at+Vector3.UP*height
	player.rotation=Vector3(pitch,yaw,roll)
	if capsize>=.0:
		var strength:=smoothstep(.0,.68,capsize)
		player.position.y+=sin(strength*PI)*.421-strength*.349
		player.rotation.z+=(1. if side>=.0 else -1.)*strength*2.806
		player.rotation.y+=strength*1.64
	elif runout>=.0:
		player.rotation.x+=.088+.16*cos(runout*PI*.78)
		player.rotation.y+=.557*runout
		player.rotation.z+=sin(runout*PI*2.)*.243
	lean=lerpf(lean,clampf(-drift*.217-.351*turn,-.48,.48),spring)
	little.rotation=Vector3(-.109-.045*flow+.032*sin(time*4.),-.296*drift+.216*sin(time*2.),lean-roll*.41)
	little.position.x=lean*.099
	if "gaze" in little:little.gaze=host.cam.global_position
	if pennant:
		pennant.rotation.y=sin(time*8.4)*.351+.23*drift
		pennant.rotation.z=.034*sin(time*12.49)
	if is_instance_valid(wake):
		wake.emitting=speed>.431 and height<.061 and capsize<.0
		wake.position=player.to_global(Vector3(.0,.066,.261))
	host.book.now=clampf(since/END,.0,1.)

func _follow(dt:float,snap:=false):
	var cam:Camera3D=host.cam
	var c:=_center(since)
	var angle:=-atan((_center(since+1.31).x-_center(since-.46).x)/1.77)
	var arm:=(1.097 if sailing else 1.481) if not alt else 2.241
	var crest:=(1.-smoothstep(.0,2.5,since)) if glide and not alt else .0
	arm+=crest*.61
	if Input.is_action_pressed("lens"):arm*=.721
	var elevation:=.263 if not alt else 1.627
	if glide and not alt:elevation=.551
	if not sailing and not alt:elevation=.602
	elevation+=.182*crest
	if soft:elevation+=.095
	var down:=Vector3(sin(angle+look_side),.0,cos(angle+look_side))
	var offset:=Vector3(side*.39,elevation+look_up+height*.48,.0)
	var wanted:=c+offset+down*arm
	var near:=_center(since+(.746 if sailing else .243))
	near.x+=side*.61
	near.y+=.137+crest*.327+height*.57+maxf(.0,_at(since,side).y-c.y)*.436
	if capsize>=.0:
		wanted.y+=.296*capsize
		near=player.position.lerp(near,.34)
	if runout>=.0:
		var power:=smoothstep(.0,1.414,runout)
		wanted+=Vector3(power*.686,.614*power,.73*power)
		near=player.position+Vector3.UP*.173
	# At a launch the bow rises above the seated doll's chin. Ride the
	# leap vertically in her local space; keep normal lag on the bends.
	var climb:=smoothstep(.004,.291,height)
	var top:=player.position.y+.418+climb*.337+maxf(.0,pitch)*.89
	if not alt and sailing:
		wanted.y=maxf(wanted.y,top)
		near.y=lerpf(near.y,player.position.y+.233,climb)
	var weight:=1. if snap else 1.-exp(-dt*(9.26 if not soft else 7.74))
	eye=eye.lerp(wanted,weight)
	target=target.lerp(near,weight)
	if not alt and sailing:
		eye.y=maxf(top-.032,eye.y)
		target.y=maxf(target.y,player.position.y+.129)
		if glide:eye.y=maxf(eye.y,player.position.y+.616)
	cam.position=eye
	cam.look_at(target,Vector3.UP)
	if not soft:cam.rotation.z=clampf(roll*.214,-.14,.14)
	var lens_angle:=68. if sailing else 43.41+crest*3.74
	if not soft and sailing:lens_angle+=minf(8.,speed*1.172+boost*3.744)-4.*smoothstep(.0,.28,height)
	if Input.is_action_pressed("lens"):lens_angle-=6.
	cam.fov=lerpf(cam.fov,lens_angle,weight)

func _scenery(dt:float):
	for o in hazards:
		if absf(since-o.s)>9.61:continue
		if o.kind==WHIRL:
			o.root.rotation.y=-time*1.43
		if o.kind==RAMP:o.root.rotation.x=.241+.071*sin(time*2.17)
	for star in sparks:
		if not star.taken and absf(since-star.s)<14.91:
			var t:float=time*3.87+star.phase
			star.obj.position=star.start+Vector3.UP*.046*cos(t)
			star.obj.rotation=Vector3(.075*cos(t),time*1.913+star.phase*.051,.13*sin(t))
	for visitor in dancers:
		var s:float=visitor[1]
		if absf(since-s)>16.:continue
		var near:=smoothstep(.0,4.21,clampf(s-since,.0,4.21))
		var d:=1. if int(visitor[2])%2==0 else -1.
		var t:float=time*2.08+visitor[2]
		var offset:float=d*(.28+(1.-near)*1.05+.073*sin(t))
		var bird:MeshInstance3D=visitor[0]
		bird.position=_at(s,offset,.02*cos(t))
		bird.rotation=Vector3(.03*sin(t),PI*.91+d*(1.-near)*1.331,.055*cos(t*2.))
	for water in waters:
		if absf(water[0].z+since)>9.21:continue
		water[1]-=dt
		if water[1]<.0:
			puff(water[0],21,1.04,true,PALE)
			water[1]=.192

func tick(dt:float,axis:Vector2):
	assist=host.host.assist()
	soft=host.controls.prefs.reduced
	look_timer-=dt
	if look_timer<=.0:
		look_side=move_toward(look_side,.0,1.411*dt)
		look_up=move_toward(look_up,.0,1.227*dt)
	if host.press("retry") and runout<.0:
		_spawn()
		return
	if capsize>=.0:
		capsize+=dt
		if capsize>.72:
			_spawn()
			return
	elif runout>=.0:
		runout+=dt
		since+=dt*3.17
		height=sin(clampf(runout/1.771,.0,1.)*PI)*1.137
		side=move_toward(side,.0,dt*1.91)
		if runout>=1.577:
			if glide and host.host.has_method("insert_film"):
				if curtain_cut:return
				curtain_cut=true
				host.host.insert_film("A4-02",Callable(host,"next"))
			else:host.next()
	else:_drive(dt,axis)
	_draw_ride(dt)
	_follow(dt)
	_threshold()
	_scenery(dt)
	if orchard:orchard.tick(self)

