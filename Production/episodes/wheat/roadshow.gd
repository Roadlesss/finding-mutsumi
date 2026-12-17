extends RefCounted

# Every transformation has a physical pivot. Cues use distance to start and
# elapsed time to finish, so slowing down for a portrait cannot strand anyone.
const Pose=preload("pose.gd")
const IDS=["anon","taki","umiri","soyo","raana","tomori","uika","sakiko"]
const AT=[7.,38.,88.,118.,161.,190.,232.,278.]
const SIDE=[-1.65,1.47,-2.08,-1.59,-1.89,1.78,1.71,-1.78]
const YAW=[.66,2.761,.932,.72,.583,-.628,-.43,.871]
const INK="243648"
const SUN="f7cd76"
const IVORY="fff0ca"
var spoken:={}
var times:={}
var sections:={}
var players:={}
var start:={}
var clock:=.0
var latitude:=.0
var open:=.0
var swing:=.0
var angle:=.0
var strike:=.0
var reached:=.0
var curtain:Array=[]
var hinges:Array=[]
var counter:Node3D
var footbridge:Node3D
var hawser:Node3D
var arc:Node3D
var head:Node3D
var handle:Node3D
var halo:Node3D
var card:Node3D
var strum:Node3D
var handlamp:Node3D
var circuit:Node3D
var flares:Array=[]
var glints:Array=[]
var gear:Node3D
var running:=false
var hooks:={}
var traces:Array=[]
var pending:=[]

func mount(g):
	var saved=g.mem.get("relay",[])
	if saved is Array:
		for id in IDS:
			if saved.has(id):spoken[id]=true
	for i in IDS.size():
		var id:String=IDS[i]
		var at:=Vector3(SIDE[i],.0,-AT[i])
		start[id]=at
		var player:Node3D=g.actor(g.road,"raana_bay" if id=="raana" else id,at,YAW[i])
		player.name="Relay_"+id
		players[id]=player
		g.players[id]=player
		var pieces:Node3D=g.group(g.road,Vector3(.0,.0,-AT[i]))
		pieces.name="World_"+id
		sections[id]=pieces
		times[id]=-1.
		if "portrait_pose" in player:
			player.portrait_pose=func(a):_pose(a,id)
			hooks[id]=player.portrait_pose
		match id:
			"anon":_lamp(g,pieces)
			"taki":_cloth(g,pieces)
			"umiri":_planks(g,pieces)
			"soyo":_doors(g,pieces)
			"raana":_music_box(g,pieces)
			"tomori":_film(g,pieces)
			"uika":_moon(g,pieces)
			"sakiko":_switch(g,pieces)
	var parked:Node3D=g.group(g.road,Vector3(-5.02,0.,-259.22))
	parked.rotation.y=1.539
	parked.scale=Vector3.ONE*.773
	g.coast.place(parked,"Courier")
	for s in [-1.,1.]:
		for j in [-1.,1.]:g.coast.place(parked,"Wheel",Vector3(j*1.335,.393,s*.947))
		g.coast.place(parked,"RearLight",Vector3(-2.121,.731,.719*s))
	g.soft(parked,Vector3.UP*.014,Vector2(5.2,2.52))

func release():
	for id in hooks:
		var person:Node3D=players[id]
		if is_instance_valid(person) and person.portrait_pose==hooks[id]:person.portrait_pose=Callable()
	hooks.clear()
	players.clear()
	sections.clear()
	pending.clear()

func _lamp(g,p:Node3D):
	handlamp=g.group(p)
	g.filament(handlamp,Vector3(.0,-.076,.0),Vector3(.0,.19,.0),.016,INK)
	g.coast.place(handlamp,"sea/Fresnel",Vector3(.0,.225,.0),.0,Vector3.ONE*.329)
	g.lamp(handlamp,Vector3(.0,.223,.173),"fff5da",2.842,.87)
	g.soft(p,Vector3(-4.4,.021,-2.16),Vector2(2.68,1.5))
	g._cart(p,Vector3(-4.4,.0,-2.16))
	for j in 3:g.coast.place(p,"Hay",Vector3(4.167+.522*j,.022,2.58+j*.869),1.25*j,Vector3.ONE*1.527)

func _cloth(g,p:Node3D):
	# Full road-spanning dark backstage studio flats so Taki kicking open the curtain genuinely tears open the studio set!
	g.coast.place(p,"Aperture",Vector3(.0,0.,-.483),0.,Vector3(1.189,.832,1.21))
	g.filament(p,Vector3(-7.6,3.524,-.49),Vector3(7.6,3.524,-.49),.052,SUN)
	for sign0 in [-1.,1.]:
		curtain.append(g.coast.place(p,"Veil",Vector3(sign0*1.136,.078,-.483),0.,Vector3(.58,.985,.699)))
		# Studio backdrop flats & steel truss wings spanning across both sides of the road
		g.b(p,Vector3(sign0*4.85,1.88,-.52),Vector3(5.35,3.76,.22),"1c2230")
		g.b(p,Vector3(sign0*4.85,3.62,-.42),Vector3(5.45,.18,.34),INK)
		g.truss(p,Vector3(sign0*2.42,.0,-.50),Vector3(sign0*2.42,3.82,-.50),.24,INK)
		g.truss(p,Vector3(sign0*7.35,.0,-.50),Vector3(sign0*7.35,3.82,-.50),.24,INK)
		for i in 3:g.coast.place(p,"Broom",Vector3((3.086+i*.351)*sign0,-.049,-.566-.21*i),i,Vector3.ONE*(1.846+i*.163))
	# Warm sunrise spill flooding through the backstage opening
	traces.append(g.lamp(p,Vector3(.0,2.55,-1.65),"ffdc9c",11.5,1.85))

func _planks(g,p:Node3D):
	footbridge=g.group(p,Vector3(.0,.049,-4.563))
	for i in 6:
		g.coast.place(footbridge,"Strand",Vector3(.0,.0,.399+.801*i),0.,Vector3(.994,.472,.973))
	for side in [-1.,1.]:
		g.filament(footbridge,Vector3(side*1.956,.036,.013),Vector3(side*1.956,.036,4.808),.042,SUN)
		for j in 3:
			g.coast.place(p,"Rail",Vector3(side*2.332,.0,.32-j*1.819),PI*.5)
	# The loop falls over the iron eye. The rope joins the wrist and the
	# near corner of the turning footboard throughout the haul.
	arc=g.group(footbridge,Vector3(-1.863,.098,4.697))
	g.ring(arc,Vector3.ZERO,.117,.017,INK,.12).rotation.x=PI*.5
	hawser=g.filament(p,Vector3.DOWN*.5,Vector3.UP*.5,.015,IVORY)
	counter=g.group(p,Vector3(-2.21,1.167,.366))
	g.ring(counter,Vector3.ZERO,.099,.012,SUN,.152).rotation.x=PI*.5

func _doors(g,p:Node3D):
	# Full road-spanning Soundstage Exit Wall so Soyo pushing open the double doors breaks OUT of the fake studio into the sunrise!
	g.coast.place(p,"Aperture",Vector3(0.,0.,-.331),0.,Vector3(1.111,.736,1.084))
	# Overhead studio lintel beam & warm golden EXIT light strip spanning the full stage wall
	g.b(p,Vector3(.0,3.84,-.36),Vector3(16.2,.68,.42),"1d2534")
	g.b(p,Vector3(.0,3.44,-.14),Vector3(4.36,.16,.08),SUN,1.35)
	for s in [-1.,1.]:
		# Left & right full-height studio soundstage wall wings + structural vertical trusses
		g.b(p,Vector3(s*5.15,1.86,-.36),Vector3(5.95,3.72,.32),"212938")
		g.b(p,Vector3(s*5.15,.22,-.18),Vector3(5.95,.42,.12),INK)
		g.truss(p,Vector3(s*2.32,.0,-.36),Vector3(s*2.32,4.15,-.36),.26,INK)
		g.truss(p,Vector3(s*7.95,.0,-.36),Vector3(s*7.95,4.15,-.36),.26,INK)
		var pivot:Node3D=g.group(p,Vector3(s*2.126,.0,-.331))
		hinges.append(pivot)
		g.coast.place(pivot,"Louvre",Vector3(-s*1.062,.0,.0),.0,Vector3.ONE)
		for y in [.432,2.642]:g.drum(p,Vector3(s*2.126,y,-.331),.066,.247,SUN,.09,1.,24)
		for j in 2:g.coast.place(p,"train/Luggage",Vector3((3.101+.239*j)*s,.253+.522*j,-.71),-.431*s,Vector3.ONE*1.329)
	# Warm sunrise flood just beyond the studio exit doors
	g.lamp(p,Vector3(.0,2.35,-1.85),"ffe2a8",14.0,2.6)

func _music_box(g,p:Node3D):
	# Both soles are on the flagstones beside the chair. This performer
	# remains in the same clothes and with the same face at the breakwater.
	g.coast.place(p,"garden/Chair",Vector3(-3.06,.0,-.444),.855,Vector3.ONE*1.223)
	var box:Node3D=g.group(p,Vector3(4.371,.0,-.903))
	box.scale=Vector3.ONE*7.64
	box.rotation.y=-.476
	g.coast.place(box,"tune/Coffer")
	g.coast.place(box,"tune/Lid",Vector3(.0,.221,-.144)).rotation.x=-.472
	gear=g.coast.place(box,"tune/Barrel",Vector3(.0,.257,.0))
	g.coast.place(box,"tune/Gear",Vector3(.247,.205,.0),PI*.5)
	strum=g.group(p)
	var real_gtr:Node3D=preload("res://set/reel_stock.gd").model("res://episodes/gala/palace/Aureole.case")
	if real_gtr:
		var shell:=StandardMaterial3D.new()
		shell.albedo_color=Color("c87a36")
		shell.metallic=.18
		shell.roughness=.24
		var gold:=StandardMaterial3D.new()
		gold.albedo_color=Color("e8c474")
		gold.metallic=.72
		gold.roughness=.26
		for part in real_gtr.find_children("*","MeshInstance3D",true,false):
			for si in part.mesh.get_surface_count():
				var sm=part.mesh.surface_get_material(si)
				if sm is StandardMaterial3D:
					part.set_surface_override_material(si,gold if sm.metallic>.25 else shell)
		real_gtr.rotation=Vector3(0.,0.,-PI*.5)
		real_gtr.position=Vector3(.16,-.02,.03)
		real_gtr.scale=Vector3.ONE*.94
		strum.add_child(real_gtr)
	else:
		g.b(strum,Vector3(.351,.0,.045),Vector3(.547,.062,.013),"392e31")
	for j in range(22):
		var z:=.714-j*1.372
		var x:=1.214*sin(j*.643)
		var gleam:Node3D=g.group(p,Vector3(x,.022,z))
		for s in [-1.,1.]:
			g.oval(gleam,Vector3(1.314*s,.0,.0),Vector3(.056,.009,.483),IVORY,1.694)
			g.oval(gleam,Vector3(1.622*s,.013,-.239),Vector3(.046,.023,.059),SUN,1.926)
		glints.append(gleam)

func _film(g,p:Node3D):
	card=g.group(p)
	g.b(card,Vector3.ZERO,Vector3(.198,.133,.006),"542c2b")
	g.b(card,Vector3(.0,.0,.001),Vector3(.178,.102,.006),"fca953",.421)
	g.coast.place(card,"Lens",Vector3(.0,-.079,.004),.0,Vector3.ONE*.046)
	for j in 10:
		for s in [-1.,1.]:
			g.b(card,Vector3(.0181*(j-4.5),s*.058,.001),Vector3(.008,.007,.007),IVORY,.725)
	g.coast.place(p,"print/Spool",Vector3(3.35,.416,-.388),.0,Vector3.ONE*5.8)
	# Twin studio projection light towers framing the road (no third freestanding portal doorframe!)
	halo=g.group(p,Vector3(.0,.038,-4.659))
	for s in [-1.,1.]:
		g.truss(halo,Vector3(s*3.65,.0,.0),Vector3(s*3.65,4.18,.0),.24,INK)
		g.lamp(halo,Vector3(s*3.45,3.72,.35),"ffdc96",10.5,1.9)
	g.filament(halo,Vector3(-3.65,4.05,.0),Vector3(3.65,4.05,.0),.036,SUN)
	for j in 9:
		var point:=Vector3((j-4)*.78,3.98+.26*cos((j-4)*.586),.112)
		flares.append(g.oval(halo,point,Vector3.ONE*.078,SUN,2.65))

func _moon(g,p:Node3D):
	var foot:=Vector3(6.114,.0,-6.398)
	g.truss(p,foot,foot+Vector3.UP*6.7,.702,INK)
	head=g.group(p,foot+Vector3.UP*6.278)
	head.rotation=Vector3(.297,-.729,.0)
	g.coast.place(head,"sea/Fresnel",Vector3.ZERO,.0,Vector3.ONE*6.154)
	g.lamp(head,Vector3(.0,.0,3.1),"e4efff",21.4,6.42)
	for j in 4:
		var post:=Vector3(4.64,0.,-12.83-6.87*j)
		g.coast.place(p,"PublicLight",post,PI)
		traces.append(g.lamp(p,post+Vector3(-.97,3.893,.0),"ffe3bd",8.633,1.48))

func _switch(g,p:Node3D):
	circuit=g.group(p,Vector3(-1.394,.0,.211))
	circuit.rotation.y=.648
	g.drum(circuit,Vector3(0,.064,0),.245,.124,INK,.078,1.,36)
	g.drum(circuit,Vector3(.0,.468,.0),.076,.912,INK,.0,1.,24)
	g.b(circuit,Vector3(.0,.98,.0),Vector3(.391,.588,.172),INK)
	for i in 4:
		g.drum(circuit,Vector3(.119*(1.-2.*(i%2)),.792+.409*(i/2),.095),.049,.052,SUN,.08,1.,24).rotation.x=PI*.5
	handle=g.group(circuit,Vector3(.0,.983,.107))
	for s in [-1.,1.]:
		g.filament(handle,Vector3(s*.116,.0,.0),Vector3(s*.116,.0,.293),.016,SUN,.119)
	g.filament(handle,Vector3(-.153,.0,.293),Vector3(.153,.0,.293),.027,"af4336",.072)
	for i in 3:
		var foot:=Vector3(-5.6,0.,-8.34*i)
		g.coast.place(p,"PublicLight",foot,.0)
		traces.append(g.lamp(p,foot+Vector3(.93,3.921,.0),"ffe6aa",8.66,2.174))

func _pose(a,id:String):
	if not is_instance_valid(a) or not a.joints:return
	var t:float=times[id]
	var w:=smoothstep(.0,.37,t)
	match id:
		"anon":
			var at:=handlamp.to_global(Vector3(.0,-.025,.0))
			Pose.grip(a,-1.,at,a.global_basis*Vector3(.68,-.42,.72),1.,a.global_basis*Vector3.RIGHT)
			a.gesture(".R","grip_bar",.92)
			if not running:
				Pose.arm(a,true,Vector3(.44,-.81,.21),Vector3(.61,.2,.89),w)
				a.gesture(".L","wave_cheer",w)
		"taki":
			# The heel reaches the hem before the two draw cords run.
			var wind:=smoothstep(.0,.304,t)*(1.-smoothstep(.309,.434,t))
			Pose.aim(a,"Thigh.R","Shin.R",Vector3(-.191,-.567,.79),strike)
			Pose.aim(a,"Shin.R","Foot.R",Vector3(-.181,-.42,.869),strike)
			Pose.aim(a,"Thigh.R","Shin.R",Vector3(-.191,-1.,-.26),wind)
			Pose.aim(a,"Shin.R","Foot.R",Vector3(-.111,-.779,-.817),wind)
			a.joint("Spine",Vector3(-.117,.16,.087)*strike)
			Pose.arm(a,true,Vector3(.771,-.34,.32),Vector3(.46,-.526,.496),strike)
		"umiri":
			var at:=counter.global_position
			Pose.grip(a,1.,at,a.global_basis*Vector3(-.53,-.749,.42),1.)
			a.gesture(".L","grip_bar",.91)
			Pose.dip(a,w*(1.-smoothstep(.55,1.34,t)),.078)
			a.joint("Spine",Vector3(.117,-.142,.043)*w*(1.-angle))
		"soyo":
			# Lean out to offer the right hand. The other follows the
			# near edge of the actual leaf as it turns around its jamb.
			var near_leaf:Vector3=hinges[0].to_global(Vector3(.67,1.217,.206))
			Pose.grip(a,1.,near_leaf,a.global_basis*Vector3(.64,.88,.31),w*(1.-smoothstep(.64,1.23,t)))
			a.gesture(".L","hold_prop",w*(1.-smoothstep(.76,1.1,t)))
			var grasp:float=smoothstep(.47,1.174,t)*(1.-smoothstep(3.42,5.72,t))
			Pose.arm(a,false,Vector3(-.244,-.38,.987),Vector3(.213,.25,1.17),grasp)
			a.gesture(".R","clasp_shy",grasp*.41)
			a.joint("Spine",Vector3(.104,.234,.04)*grasp)
		"raana":
			var pluck:=sin(maxf(0.,t-.475)*15.3)*smoothstep(.431,.69,t)*(1.-smoothstep(3.4,4.109,t))
			Pose.grip(a,1.,strum.to_global(Vector3(.357,-.021,.015)),strum.global_basis*Vector3(-.071,.96,.357),1.)
			Pose.grip(a,-1.,strum.to_global(Vector3(-.082,.067+.046*pluck,.114)),strum.global_basis*Vector3(.71,-.68,-.238),1.,strum.global_basis*Vector3.FORWARD,strum.to_global(Vector3(-.341,.219,.129)))
			a.gesture(".L","fret",.874)
			a.gesture(".R","strum",.75)
			a.joint("Head",Vector3(-.131,.141,-.102+.029*pluck))
		"tomori":
			for sign0 in [-1.,1.]:
				var at:Vector3=card.to_global(Vector3(.121*sign0,-.048,.016))
				Pose.grip(a,sign0,at,a.global_basis*Vector3(-.58*sign0,.78,.32),1.)
				a.gesture(".L" if sign0>0. else ".R","hold_prop",.823)
			a.joint("Head",Vector3(-.078,.04,.0)*w)
		"uika":
			var breath:float=w*(1.-smoothstep(4.2,6.46,t))
			Pose.arm(a,false,Vector3(-.674,-.33,.471),Vector3(-.471,.162,.795),breath)
			Pose.arm(a,true,Vector3(.341,-.847,.221),Vector3(-.61,.917,.012),breath)
			a.gesture(".L","clasp_shy",.654*breath)
			a.gesture(".R","wave_cheer",breath)
			a.joint("Head",Vector3(-.11,.136,-.046)*breath)
		"sakiko":
			Pose.grip(a,1.,handle.to_global(Vector3(.076,.0,.293)),handle.global_basis*Vector3(-.732,-.642,.17),1.)
			a.gesture(".L","grip_bar",.941)
			a.joint("Spine",Vector3(.086,-.17,.058)*w)

func _glue(n:Node3D,person:Node3D,at:Vector3,spin:=Vector3.ZERO):
	n.global_transform=person.global_transform*Transform3D(Basis.from_euler(spin),at)

func _tick_prop(g,id:String,t:float,dist:float,travel:bool):
	var a:Node3D=players[id]
	match id:
		"anon":
			var jog:=clampf(1.-smoothstep(5.,19.,dist),.0,1.)
			var alongside:=clampf(4.6-dist,.0,12.)
			var speed:float=g.pace if alongside>.0 and alongside<12. else .0
			a.position=start[id]+Vector3(-.531*smoothstep(9.,12.,alongside),.0,-alongside)
			var active:=speed>.18
			if active!=running:
				running=active
				g.motion(a,"jog" if active else "idle",61.,g.nyamu.global_position+Vector3.UP)
			if "velocity" in a:a.velocity=minf(speed,3.114)
			a.rotation.y=lerpf(.66,PI-.138,smoothstep(2.34,6.42,alongside))+.17*jog
			_glue(handlamp,a,Vector3(-.342,1.062+.048*sin(clock*(9.1 if running else 2.1)),.247),Vector3(-.051,-.577,.08))
		"taki":
			strike=smoothstep(.27,.463,t)*(1.-smoothstep(.519,.877,t))
			open=smoothstep(.413,1.147,t)
			a.rotation.y=lerpf(2.761,-.637,smoothstep(.957,1.664,t))
			for i in 2:
				var panel:Node3D=curtain[i]
				var side:float=1. if i else -1.
				panel.scale.x=lerpf(.58,.094,open)
				panel.position.x=side*(2.284-1.971*panel.scale.x)
				panel.rotation.z=.046*sin(maxf(.0,t-.421)*12.34)*side*strike
		"umiri":
			angle=smoothstep(.21,1.093,t)
			footbridge.rotation.x=-.415*(1.-angle)
			var whip:=smoothstep(.0,.322,t)
			_glue(counter,a,Vector3(.266,1.183+.195*(1.-angle),.319-.145*angle))
			var from:=counter.global_position
			var point:=arc.global_position
			var target:=from.lerp(point,whip)+Vector3.UP*.526*sin(whip*PI)
			hawser.visible=whip>.03
			hawser.global_position=(from+target)*.5
			hawser.scale.y=maxf(.002,from.distance_to(target))
			if whip>.03:hawser.quaternion=Quaternion(Vector3.UP,from.direction_to(target))
		"soyo":
			swing=smoothstep(.161,1.239,t)
			for i in 2:hinges[i].rotation.y=(1.-i*2.)*1.574*swing
			a.rotation.y=lerpf(2.356,.754,smoothstep(.55,1.294,t))
			a.position.x=-1.59+.212*smoothstep(.55,1.049,t)*(1.-smoothstep(1.351,2.29,t))
		"raana":
			_glue(strum,a,Vector3(-.124,.958+.009*sin(2.38*clock),.203),Vector3(-.093,.121,.276))
			gear.rotation.x=clock*1.042
			for j in glints.size():
				var shine:Node3D=glints[j]
				var lit:=smoothstep(.0,.49,t-.025*j)
				shine.visible=lit>.001
				shine.scale=Vector3.ONE*maxf(.01,lit*(1.+.057*sin(j*.856-clock*2.54)))
			if travel and t>=.697 and not g.oncees.has("reply_guitar"):
				g.oncees["reply_guitar"]=true
				if g.host.foley:g.host.foley.point(a,"reply_guitar",-7.5,1.,23.,true)
		"tomori":
			var lift:=smoothstep(.0,1.13,t)*(1.-smoothstep(4.,6.,t))
			_glue(card,a,Vector3(-.153*lift,1.037+.471*lift,.317),Vector3(-.547+.394*lift,-.281*lift,-.078-.181*lift))
			for j in flares.size():flares[j].visible=t>.443+.068*j
		"uika":
			head.rotation.y=-.736+.274*sin(clock*.53)
			head.rotation.x=.319+.159*sin(clock*.45)
		"sakiko":
			reached=smoothstep(.192,.941,t)
			handle.rotation.x=lerpf(-.775,.974,reached)
			for i in traces.size():
				var k:float=traces[i].get_meta("nominal",traces[i].light_energy)
				traces[i].set_meta("nominal",k)
				traces[i].light_energy=k*(1.-smoothstep(.39,.93,t-float(i)*.061))

func _greet(g,id:String):
	if spoken.has(id) or pending.has(id):return
	pending.append(id)
	var a:Node3D=players[id]
	var kind:={"uika":"smile","anon":"laugh","taki":"push","umiri":"nod","soyo":"smile","raana":"focus","sakiko":"nod","tomori":"smile"}
	g.motion(a,kind[id],2.241,g.nyamu.global_position+Vector3.UP*1.278)

func advance(g,dt:float,restore:bool):
	clock+=dt
	latitude=g.run_d
	for i in IDS.size():
		var id:String=IDS[i]
		var dist:float=AT[i]-latitude
		var t:float=times[id]
		if restore and dist< -4.:
			t=18.
			spoken[id]=true
			if latitude>AT[4]+3.:g.oncees["reply_guitar"]=true
		if not restore and t<.0 and dist<12.7:
			t=.0
			_greet(g,id)
		if t>=.0:t+=dt
		times[id]=t
		var a:Node3D=players[id]
		if restore and hooks.has(id) and not a.portrait_pose.is_valid():a.portrait_pose=hooks[id]
		var in_view:=dist<38. and dist>(-19.6 if id=="anon" else -7.4)
		a.visible=in_view
		var visible:=dist<67. and dist>(-40. if id in ["uika","raana"] else -12.)
		sections[id].visible=visible
		if visible or restore:_tick_prop(g,id,t,dist,not restore)
	if not pending.is_empty():
		var id:String=pending.front()
		if g.host.voice("8.relay."+id,2.636):
			spoken[id]=true
			pending.pop_front()

func framed(d:float)->Vector2:
	var look:=Vector2.ZERO
	for i in AT.size():
		var ahead:float=AT[i]-d
		var w:=smoothstep(-1.,4.1,ahead)*(1.-smoothstep(7.69,16.,ahead))
		look.x-=w*SIDE[i]*.069
		look.y+=w*(.563 if i in [1,3,6,7] else .127)
	return look

func floor_y(d:float)->float:
	return .103*smoothstep(87.36,88.27,d)*(1.-smoothstep(92.451,93.333,d))

func sweep(_g,_previous:Vector2,next:Vector2)->Vector2:
	# Distance-based funnels are paired with props, never with timing. The
	# optional ski and pier landings are real extensions beyond the verges.
	var d:=next.y
	var span:=3.138
	for station in [61.6,137.74]:
		span+=2.709*(1.-smoothstep(3.215,9.131,absf(station-d)))
	for i in IDS.size():
		var anchor:float=AT[i]
		var gap:float=absf(d-anchor)
		if i==0:gap=absf(d-clampf(d,anchor,anchor+12.))
		var narrow:float=[.686,.591,1.084,.557,.788,.723,.833,.502][i]
		span=lerpf(narrow,span,smoothstep(2.726,10.871,gap))
		if i==2 and d<anchor+5.571 and d>=anchor:span=minf(span,1.077)
	next.x=clampf(next.x,-span,span)
	return next
