extends RefCounted
# The curved proscenium actually opens. All five hanging sets are taken
# from the corresponding levels. No movie texture and no duplicate stage.
const STOCK = preload("res://set/reel_stock.gd")
const FLEET = preload("res://episodes/orbit/fleet.gd")
const WALK = preload("res://episodes/orbit/gangway.gd")
const REVIEW = preload("res://set/review.gd")
const ARCHIVE = "res://episodes/orbit/backcloth.cast"
const MOON = Vector3(-1.22,8.93,-13.77)
const AXLE = Vector3(WALK.HEAD,WALK.LEVEL,WALK.MID)
const CUES = ["6.moon_reveal_saki","6.moon_reveal_nyamu","6.moon_reveal_mutsumi"]
const READING = [12.27,15.94,6.12]
var parts:={}
var textile:=ShaderMaterial.new()
var vanes:Array[Node3D]=[]
var leaves:Array[Node3D]=[]
var floods:Array[SpotLight3D]=[]
var museum:Node3D
var lamps:Node3D
var lever:Node3D
var hinge:Node3D
var rim:OmniLight3D
var curtain:Node3D
var hot:StandardMaterial3D
var time:=-1.
var started:=false
var locked:=false
var line:=-1
var line_time:=.0
var span:=.0
var silence:=.0
var take_ok:=false

func _read():
	var lib:=STOCK.model(ARCHIVE)
	for src:MeshInstance3D in lib.find_children("*","MeshInstance3D",true,false):
		parts[str(src.name)]=src.mesh
	lib.free()

func _cast(to:Node3D,key:String,offset:=Vector3.ZERO,yaw:=.0,s:=1.)->MeshInstance3D:
	var m:=MeshInstance3D.new()
	m.mesh=parts[key]
	m.name=key
	to.add_child(m)
	m.transform=Transform3D(Basis(Vector3.UP,yaw).scaled(Vector3.ONE*s),offset)
	for i in m.mesh.get_surface_count():
		var source:=m.mesh.surface_get_material(i) as StandardMaterial3D
		if not source:continue
		var dye:=source.resource_name.get_slice("__",0)
		var tint:=source.albedo_color.to_html(false)
		if key in ["Landing","Foldout"]:
			if FLEET.palette.has(dye):m.set_surface_override_material(i,FLEET.finish(dye,-1))
			else:m.set_surface_override_material(i,FLEET.metal("brushed",tint,true))
		elif dye in ["glass","signal","Flame","amber","Crystal"] and key in ["Crystal","Fresnel"]:
			m.set_surface_override_material(i,hot)
		elif dye.begins_with("metal_") or dye in ["gold","gilded","brass","bronze","gilt","steel","nickel","navy"]:
			m.set_surface_override_material(i,FLEET.metal("brushed" if dye in ["steel","nickel","navy","metal_Indigo"] else "gilded",tint))
	return m

func _flats(g,parent:Node3D):
	textile.shader=preload("lunar_drop.gdshader")
	textile.set_shader_parameter("frost",FLEET.scan("hull","tone"))
	# Leaves pivot on opposite lift towers. Their spines and diagonal
	# braces give away the scale trick as the lit cloth rotates out.
	for sign0 in [-1.,1.]:
		var panel:Node3D=g.group(parent,MOON+Vector3.RIGHT*sign0*8.7)
		leaves.append(panel)
		var fan:=SurfaceTool.new()
		fan.begin(Mesh.PRIMITIVE_TRIANGLES)
		var prev:=Vector3.ZERO
		for j in 97:
			var a:=PI*(j/96.-.5)
			var p:=Vector3(cos(a)*sign0,sin(a),0.)
			if j>0:
				for q:Vector3 in [Vector3.ZERO,prev,p]:
					fan.set_uv(Vector2(.5+.5*q.x,.5-.5*q.y))
					fan.add_vertex((q-Vector3.RIGHT*sign0)*8.7)
			prev=p
		var cloth:=MeshInstance3D.new()
		cloth.mesh=fan.commit()
		cloth.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		cloth.material_override=textile
		panel.add_child(cloth)
		for j in 7:
			var x:=j/7.
			var y:=sqrt(1.-x*x)*8.7
			var at:=Vector3((x-1.)*sign0*8.7,0,-.076)
			g.filament(panel,at+Vector3.DOWN*y,at+Vector3.UP*y,.065,"513621")
			if j%2==1:
				for pole in [-1.,1.]:
					g.filament(panel,Vector3(0,0,-.144),at+Vector3.UP*(y*pole),.044,"845635")
		g.truss(museum,Vector3(sign0*8.7,-8.74,-.2),Vector3(sign0*8.7,9.97,-.2),.26)

func _spot(g,from:Vector3,target:Vector3,hue:String,cone:float,reach:float)->SpotLight3D:
	var n:=SpotLight3D.new()
	lamps.add_child(n)
	n.position=from
	n.look_at(target)
	n.light_color=Color(hue)
	n.spot_angle=cone
	n.spot_range=reach
	n.spot_angle_attenuation=.64
	n.spot_attenuation=.61
	n.light_specular=.21
	n.light_energy=.0
	floods.append(n)
	return n

func _canvas(g,n:Node3D):
	# The half-painted sail keeps its uneven belly and brass edge. Its
	# oblique shadow continues across the first bay of the sound stage.
	var face:=SurfaceTool.new()
	face.begin(Mesh.PRIMITIVE_TRIANGLES)
	for y in 12:
		for x in 8:
			for pt in [Vector2.ZERO,Vector2.RIGHT,Vector2.ONE,Vector2.ZERO,Vector2.ONE,Vector2.DOWN]:
				var u:float=(x+pt.x)/8.
				var v:float=(y+pt.y)/12.
				face.set_uv(Vector2(u,v))
				face.add_vertex(Vector3((u-.5)*(2.23-.62*v),.39+v*2.28+.089*cos(u*TAU),.247*sin(v*PI)*sin(u*PI)))
	face.generate_normals()
	var m:=MeshInstance3D.new()
	m.mesh=face.commit()
	var duck:=StandardMaterial3D.new()
	duck.cull_mode=BaseMaterial3D.CULL_DISABLED
	duck.albedo_color=Color("fff0c6")
	duck.roughness=.91
	m.material_override=duck
	n.add_child(m)
	g.filament(n,Vector3(0,.0,-.15),Vector3(0,2.89,-.15),.038,"9e633a")
	for j in 2:
		var w:=1.18-.286*j
		g.filament(n,Vector3(-w,.472+2.28*j,-.03),Vector3(w,.472+2.28*j,-.03),.029,"956336")
		for side in [-1.,1.]:
			g.filament(n,Vector3(1.146*side,.48,-.06),Vector3(.867*side,2.736,-.06),.015,"97622d")

func _rack(g):
	var backline:Node3D=g.group(curtain)
	var scrim:=PlaneMesh.new()
	scrim.size=Vector2(84,51)
	scrim.orientation=PlaneMesh.FACE_Z
	g.mesh(backline,scrim,Vector3(0,14,-32.),Vector3.ONE,"0c1118")
	for z in [-30.,-24.,-18.]:
		g.truss(backline,Vector3(-23.,18.6,z),Vector3(23.,18.6,z),.56)
		for x in [-21.,-15.,-8.6,1.1,8.6,15.,21.]:
			if z== -30. or absf(x)>20.:
				g.truss(backline,Vector3(x,-1.,z),Vector3(x,24.,z),.87)
			if z== -24.:g.truss(backline,Vector3(x,18.6,-30.),Vector3(x,18.6,MOON.z),.28)
	for k in 3:
		var h:=1.62+7.35*k
		g.truss(backline,Vector3(-22.,h,-29.),Vector3(22.,h,-29.),.58)
		for n in 5:
			var x:=-21.+8.4*n
			g.filament(backline,Vector3(x,h,-29.),Vector3(x+8.4,h+7.35,-29.),.098,"192130")
			g.filament(backline,Vector3(x+8.4,h,-29.),Vector3(x,h+7.35,-29.),.098,"192130")
	for i in 5:
		var x:=-1.22+6.06*(i-2)
		var point:=Vector3(x,[7.83,6.12,7.2,6.43,8.02][i],-20.-1.6*(i%2))
		var n:Node3D=g.group(backline,point)
		n.rotation=Vector3(.015,.09*(2-i),float([-.055,.034,-.019,-.072,.032][i]))
		var width:=float([2.14,1.91,2.076,1.95,1.868][i])
		g.truss(n,Vector3(-width,.0,0),Vector3(width,.0,0),.195)
		for s in [-1.,1.]:
			var tip:=n.to_global(Vector3(s*width*.954,.0,.0))
			var end:=Vector3(tip.x,18.6,-18.)
			g.filament(backline,tip,end,.025,"573f32")
			g.filament(backline,tip,end+Vector3(0,0,-6),.017,"483532")
		match i:
			0:
				var mast:Node3D=g.group(n,Vector3(0,.669,0))
				_cast(mast,"Cargo",Vector3(0,.0,.0),-PI*.5,.819)
				_canvas(g,mast)
			1:
				_cast(n,"Desk",Vector3(-.56,.139,.0),.46,1.63)
				_cast(n,"Chair",Vector3(1.16,.139,-.049),-.68,1.62)
			2:
				_cast(n,"Pullman",Vector3(-.834,.09,2.35),PI*.5,1.131)
				_cast(n,"Carriage",Vector3(1.15,.09,.047),0,1.278)
			3:
				var cradle:Node3D=g.group(n,Vector3.UP*.14)
				cradle.scale=Vector3.ONE*3.57
				_cast(cradle,"Jewel")
				_cast(cradle,"Pillow",Vector3(0,.367,0))
				for s in [-1.,1.]:
					_cast(cradle,"Reed",Vector3(s*.331,.319,0))
					_cast(cradle,"Winder",Vector3(s*.331,.319,.19))
			4:
				_cast(n,"Crystal",Vector3(0,1.474,.0),-.132,1.309)
				g.filament(n,Vector3(0,3.22,0),Vector3(0,18.66-point.y,0),.039,"a8793f")
		var unit:Vector3=Vector3(x,15.3,-17.922)
		var aim:=point+Vector3.UP*1.4
		var body:=_cast(lamps,"Fresnel",unit,.0,1.152)
		body.look_at(aim,Vector3.UP,true)
		g.filament(backline,unit,unit+Vector3.UP*3.3,.063,"24232d")
		_spot(g,unit+unit.direction_to(aim)*.82,aim,"ffcc83" if i%2==0 else "ffebcf",28.,14.)
	for i in [-1,1]:
		var rig:Node3D=g.group(backline,Vector3(i*7.4,3.04,-16.52))
		rig.rotation=Vector3(.5*PI,-.19*i,0)
		rig.scale=Vector3.ONE*3.48
		_cast(rig,"Cage")
		vanes.append(_cast(rig,"Vaned"))
		g.truss(backline,Vector3(i*7.4,.0,-16.52),Vector3(i*7.4,6.12,-16.52),.204)

func install(g):
	_read()
	hot=StandardMaterial3D.new()
	hot.albedo_color=Color("ffefd6")
	hot.emission_enabled=true
	hot.emission=Color("ffbd71")
	hot.emission_energy_multiplier=.04
	hot.roughness=.22
	curtain=g.group(g.arena)
	lamps=g.group(curtain)
	museum=g.group(curtain,MOON)
	_flats(g,curtain)
	_rack(g)
	# Reuse the host's talkback from the studio and a real dress-rehearsal lever.
	var console:Node3D=g.group(g.upper,Vector3(-.047,.0,.236))
	_cast(console,"Switchboard",Vector3.ZERO,-.23,1.22)
	lever=g.group(console,Vector3(.131,.878,.036))
	_cast(lever,"Shunt",Vector3.ZERO,-.16,1.04)
	lever.rotation.x=-1.24
	_cast(g.walkway,"Landing")
	hinge=g.group(g.walkway,AXLE)
	_cast(hinge,"Foldout",-AXLE)
	hinge.rotation.z=1.39
	rim=g.lamp(g.upper,Vector3(.15,1.93,-.82),"ffcd92",3.127,.31)
	rim.light_specular=.085
	_spot(g,Vector3(.68,5.14,-4.381),g.MARK_S+Vector3.UP*.925,"ffe1b7",20.,8.9)
	_spot(g,Vector3(-4.9,3.36,-2.2),g.MARK_N+Vector3.UP*1.257,"ccdcff",17.,7.38)
	for u in g.dockyard.passes+g.dockyard.blasts:u.hide()
	g.stage_roof.hide()
	# Fade only through the rotating Moon. Nothing should shine across
	# the giant lunar face until the switch has physically been thrown.
	lamps.hide()
	REVIEW.mark("orbit.flies.ready",[parts.keys(),leaves.size(),floods.size()])

func begin(g):
	time=.0
	g.host.foley.cut_score("beyond_terminator")
	g.host.foley.play_cue("clicker",-3.)
	g.host.foley.room_track("ch6_studio_fan",false,true)
	g.host.foley.room_mix(-8.4,18720.,.0)
	g.motion(g.sakiko,"reach",1.81,lever.global_position)
	g.motion(g.nyamu,"look",3.29,MOON)
	g.nyamu.rotation.y=PI
	g.glow_pulse=.25
	started=true
	REVIEW.mark("orbit.terminator",[g.pos,g.cam.position])

func step(g,dt:float):
	if not started:return
	time+=dt
	var f:=smoothstep(.143,2.872,time)
	textile.set_shader_parameter("lamps",1.-smoothstep(.0,.138,time))
	for i in leaves.size():
		var side:float=-1. if i==0 else 1.
		# The rear bracing swings toward the lens and rolls sideways out of frame.
		leaves[i].rotation.y=side*f*1.882
		leaves[i].position.x=MOON.x+side*(8.70+smoothstep(.65,3.32,time)*6.66)
	for i in vanes.size():
		vanes[i].rotation.y=wrapf(vanes[i].rotation.y+dt*(8.73+.937*i),-PI,PI)
	lamps.visible=time>.317
	var rise:=smoothstep(.369,1.473,time)
	for i in floods.size():
		var delay:=.193*absf(i-2) if i<5 else .37
		var power:float=6.4 if i<5 else (2.13 if i==5 else 1.94)
		var contact:=smoothstep(.319+delay,.539+delay,time)
		floods[i].light_energy=power*contact*(1.-.32*exp(-5.4*absf(time-delay-.59)))
	hot.emission_energy_multiplier=rise*2.9
	g.sun.light_energy=lerpf(.79,.317,smoothstep(.0,.227,time))
	for edge:OmniLight3D in g.deck_lamps:edge.light_energy=lerpf(.49,.258,rise)
	rim.light_energy=.42+rise*.58
	if time<1.2:
		g.host.foley.room_mix(-8.4,18720.,.0)
	else:
		g.host.foley.room_mix(lerpf(-8.4,-17.4,smoothstep(1.2,3.45,time)),17370.,.0)

func line_ready(g,id:String)->bool:
	return is_instance_valid(g.host.signs) and g.host.signs.speaking(id)

func _play(g,index:int):
	line=index
	line_time=.0
	var id:String=CUES[index]
	span=g.host.voice_span(id,READING[index])
	take_ok=g.host.voice(id,READING[index])
	var actor:Node3D=[g.sakiko,g.nyamu,g.plush][index]
	var target:Node3D=g.nyamu if index==0 else g.sakiko
	var gaze:=target.global_position+Vector3.UP*1.387
	g.motion(actor,"talk",span,gaze)
	if actor.has_method("speak"):actor.speak(span)
	if index==0:g.motion(g.nyamu,"listen",span,g.sakiko.global_position+Vector3.UP*1.383)
	if index==1:g.motion(g.sakiko,"listen",span,g.nyamu.global_position+Vector3.UP*1.43)
	if index==2:g.motion(g.nyamu,"listen",span,g.doll.global_position)
	REVIEW.mark("orbit.dressing_room",[id,take_ok,time])

func _dialogue_camera(g,dt:float):
	# Keep the axis between the two actors. Opposite ends of the close-up
	# remain on their own side of the screen, even on a narrow viewport.
	var t:=clampf(line_time/maxf(span,.1),.0,1.)
	var speaker:Vector3=g.MARK_S+Vector3.UP*1.383
	var lead:Vector3=g.MARK_N+Vector3.UP*1.43
	# Cross the *framing*, never the axis. Open the reverse at the moment
	# the accusation turns into a promise. The doll stays between the two faces.
	if not g.steady and line==1 and .303<t and t<.682:
		var shoulder:Vector3=g.doll.global_position+Vector3.UP*.115
		var inset:=smoothstep(.303,.416,t)*(1.-smoothstep(.56,.682,t))
		var reaction:Vector3=speaker.lerp(shoulder,.56)
		var eye:Vector3=speaker+Vector3(.577,.09-.13*t,-.526+.669*t)
		eye=eye.lerp(speaker+Vector3(2.183,.14,.221),inset)
		g._room_view(eye,(lead+Vector3(.095,-.05,.0)).lerp(reaction,inset),lerpf(39.-7.*t,47.,inset),dt,7.62)
		return
	if line==0:
		var travel:=smoothstep(.0,.91,t)
		g._room_view(lead+Vector3(.623,.038,.37-.394*travel),speaker+Vector3(.054,-.047,.0),lerpf(40.,32.,travel),dt,6.86)
	elif line==1:
		var travel:=smoothstep(.04,.87,t)
		g._room_view(speaker+Vector3(.577,.09-.13*travel,-.526+.669*travel),lead+Vector3(.095,-.05,.0),lerpf(39.,32.,travel),dt,7.62)
	else:
		var look:Vector3=g.doll.global_position+Vector3.UP*.108
		g._room_view(look+Vector3(.44,.097,-.607+.11*t),look,29.,dt,6.594)

func exchange(g,dt:float)->bool:
	if line<0:
		var pull:=smoothstep(.0,1.69,time)
		var drop:=smoothstep(2.08,3.931,time)
		var eye:=Vector3(1.553,1.372,2.13).lerp(Vector3(2.44,3.556,9.59),pull)
		eye=eye.lerp(Vector3(1.531,1.847,-4.76),drop)
		var mark:=MOON.lerp(Vector3(-.71,1.415,-5.618),drop)
		g._room_view(eye,mark,lerpf(59.,46.,drop),dt,6.)
		if time>=3.94:_play(g,0)
		return false
	if line<3:
		line_time+=dt
		_dialogue_camera(g,dt)
		if line==1 and g._beat("sleeve",.0):
			g.motion(g.plush,"nod",1.41,g.sakiko.global_position)
		if line_time>=.317 and not line_ready(g,CUES[line]) and (take_ok or line_time>=READING[line]):
			if line<2:_play(g,line+1)
			else:
				line=3
				g.motion(g.sakiko,"listen",2.07,g.doll.global_position)
		return false
	silence+=dt
	var lower:=smoothstep(2.117,3.381,silence)
	var ease:=smoothstep(1.525,2.452,silence)
	var eye:=Vector3(-.59,1.544,-4.572).lerp(Vector3(-.422,2.434,-1.721),ease)
	g._room_view(eye,Vector3(-1.121,1.399,-6.27).lerp(AXLE+Vector3(.611,-.441,.0),ease),31.+ease*20.,dt,6.7)
	if silence>=1.986 and g._beat("unlock",.0):
		g.motion(g.sakiko,"reach",.63,lever.global_position)
		g.host.foley.play_cue("lock",-6.)
	if silence>=2.23 and g._beat("lower",.0):
		g.host.foley.play_cue("rail",-7.)
	lever.rotation.x=lerpf(-1.24,.257,smoothstep(2.,2.48,silence))
	hinge.rotation.z=1.39*(1.-lower)
	if lower==1. and not locked:
		locked=true
		g.host.foley.play_cue("drop",-4.)
		g.spark(AXLE+Vector3(1.768,-1.397,.0),"ffbd7f",9,.33)
		REVIEW.mark("orbit.gangway.locked",[time,hinge.rotation.z])
	return silence>3.985
