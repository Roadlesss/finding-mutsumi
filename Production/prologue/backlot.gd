extends "res://prologue/studio_walk.gd"
const HAND=preload("res://prologue/holding.gd")
const CRT=Vector3(.0,1.39,-18.65)
const WARM="ffb674"
const CYAN="69ddfa"
var q
var portrait_job
var vault
var pulling:=false
var screen:MeshInstance3D
var cast_light:OmniLight3D
var other:Node3D
var tap:Node3D
var trolley:Node3D
var pencil:Node3D
var lift:Node3D
var latch:Node3D
var rollers:=[]
var wigs:=[]
var through:=0.
var wait:=0.
var noise:=1.
var gap:=0.
var fear:=0.
var t:=0.
var fog:=-8.
var standing_on_pedal:=false
var drop:=-1.
var tapped:=false
var thrown:=-1.
var camera_from:=Transform3D.IDENTITY
var monitor_film:=false
var monitor_cut:=false
var entered_angle:=54.
var mixed:=false
var grip:=Vector3.ZERO
var once:=false
var saw:=false
var fluid:=[]

var tail:Node3D
var carriage_stop:StaticBody3D
var outward:=true
var swung:=[]
var meet_time:=-1.
var observed:=.0
var knocking:=-1.
var stance=preload("res://prologue/booth_stance.gd").new()
var reply_pause:=.0
const KNOCKS:=[.164,.401,.623,.901,1.173]
const PANE_HITS:=["booth_panic","booth_knock","booth_glass","booth_panic","booth_knock"]
var pane_contact:=-1
var door_hit:Node3D

func begin(port):
	q=port
	g=q.g
	await _build_walk()
	const Silver=preload("res://set/lighting.gd")
	Silver.zone(walk,Vector3(0.,2.87,-11.6),Vector3(11.8,6.,11.7),true,.746,Vector3(-.5,-.49,.13))
	Silver.zone(walk,Vector3(0.,2.74,-21.57),Vector3(12.,6.4,11.),true,.83,Vector3(.38,-1.02,1.39))
	anon.set_meta("planted_reaction",true)
	if anon.sk:stance.prepare(anon.sk)
	anon.portrait_pose=_window_pose
	anon.set_meta("spent",true)
	g.hot(anon,Vector3(0,1.29,.096),.491,_meet,2.67)
	door_hit=group(walk,Vector3(4.589,LANDING+1.079,FRONT_GLASS+.118),"Latch")
	g.hot(door_hit,Vector3.ZERO,.28,_rattle,1.862)
	g.hot(cue_desk,Vector3(-.361,.925,.162),.443,_try_lights,2.21)
	await preload("res://set/reel_stock.gd").next_frame(85.0/100.)
	_carriage()
	_mist()
	await preload("res://set/reel_stock.gd").next_frame(89.0/100.)
	_television()
	portrait_job=preload("res://prologue/anon_take.gd").new()
	walk.add_child(portrait_job)
	portrait_job.install(self)
	vault=preload("res://prologue/memory_vault.gd").new()
	walk.add_child(vault)
	vault.fit(self)

func _try_lights():
	if show_time>=0. or not portrait_job or not portrait_job.lights():return
	show_time=0.
	q.talent.use("Cue",grips[1].global_position,.69)
	anon.play("nod",.857,g.cam.global_position)
	_slap()
	optical.confetti(g.cam.unproject_position(grips[1].global_position))

func _window_pose(who):
	if portrait_job and portrait_job.stumble>=0.:
		portrait_job.gasp(who)
		stance.tumble(who,LANDING,FRONT_GLASS)
		return
	stance.fit(who,LANDING)
	if portrait_job and portrait_job.pose(who):return
	if hand_at_glass<=0.:return
	var weight:float=hand_at_glass
	# Keep contact through the first displayed frame, even at 20 fps.
	if pane_contact>=0 and knocking>=0.:
		var after:float=knocking-KNOCKS[pane_contact]
		weight=lerpf(1.,weight,smoothstep(.051,.113,after))
	who.gesture(".R","wave_cheer",weight)
	var sk:Skeleton3D=who.sk
	var sid:int=who.ids.Spine
	var spine:=sk.get_bone_global_pose(sid)
	var rest:Transform3D=sk.global_transform*spine
	var root0:Vector3=rest.origin
	var shoulder:Vector3=sk.to_global(sk.get_bone_global_pose(who.ids["Arm.R"]).origin)
	# Lean from the spine. Neither the feet nor the arm lengths need to move.
	var span:=shoulder-root0
	var reach:=Vector3(-.132,.046,.398)
	# First slap flattens the fingertips from the relaxed pose. Measure
	# wrist depth from the inner surface of the 101 mm booth glazing.
	var depth:float=FRONT_GLASS-.11032-.00163*(1.-smoothstep(.144,.25,knocking))
	var radius:=maxf(.01,Vector2(span.y,span.z).length())
	var ratio:=clampf(asin(clampf((depth-reach.z-root0.z)/radius,-.993,.993))-atan2(span.z,span.y),-.21,.364)
	var bend:=Basis(Vector3.RIGHT,ratio*smoothstep(.02,.72,weight))
	spine.basis=sk.global_basis.inverse()*bend*rest.basis
	sk.set_bone_global_pose(sid,spine)
	var moved:Vector3=sk.to_global(sk.get_bone_global_pose(who.ids["Arm.R"]).origin)
	var wrist:=moved+reach
	HAND.reach(who,"R",wrist,Vector3(-.731,-1.,-.36),weight)
	_open_palm(who,Vector3(.014,.974,.13),Vector3(.976,0.,-.061),weight)

func _open_palm(who,direction:Vector3,thumb:Vector3,weight:float):
	var rig:Skeleton3D=who.sk
	var idx:int=who.ids["Hand.R"]
	var pose:=rig.get_bone_global_pose(idx)
	var y:=Vector3(-.449,-.867,.198).normalized()
	var z:=Vector3.BACK.slide(y).normalized()
	var before:=Basis(y.cross(z),y,z)
	y=direction.normalized()
	z=thumb.slide(y).normalized()
	var desired:=Basis(y.cross(z),y,z)*before.inverse()
	pose.basis=pose.basis.orthonormalized().slerp((rig.global_basis.inverse()*desired).orthonormalized(),weight)
	rig.set_bone_global_pose(idx,pose)

func _meet():
	if not portrait_job or not portrait_job.active():return
	if meet_time<0. and not q.actual.has("anon_cold_joke"):_joke()
	elif meet_time<0.:portrait_job.speak()

func _joke():
	if meet_time>=0. or q.actual.has("anon_cold_joke") or portrait_job.step!=portrait_job.PASS:return
	if not q.voice("anon_cold_joke"):return
	meet_time=.0
	anon.set_meta("spent",true)
	anon.play("talk",2.173,g.cam.global_position)

func _rattle():
	if glass_timer>=0.:return
	glass_timer=0.
	q.talent.use("Latch",door_hit.global_position,.71)
	anon.play("worried",1.362,g.cam.global_position)

func _booth(dt):
	var to:Vector3=g.cam.global_position-anon.global_position
	anon.gaze=g.cam.global_position
	var near:bool=to.length()<3.76 and g.player.position.y>2.63
	var desired:=clampf(atan2(to.x,to.z),-.92,.97) if near else -.58
	var falling:bool=portrait_job.stumble>=.0
	if falling:
		var bend:=smoothstep(.0,.398,portrait_job.stumble)*(1.-smoothstep(1.38,1.83,portrait_job.stumble))
		desired=lerp_angle(desired,-1.375,bend)
	anon.rotation.y=lerp_angle(anon.rotation.y,desired,1.-exp(-dt*(21. if falling else 4.65)))
	if glass_timer>=0.:
		glass_timer+=dt
		var k:=smoothstep(.186,.361,glass_timer)*(1.-smoothstep(.566,.765,glass_timer))
		cab_door.rotation.y=.024*k*(1.+sin(glass_timer*54.))
		if glass_timer>.327 and glass_timer-dt<=.327:
			g.sounds.point(cab_door,"lock",-12.,.93)
		if glass_timer>.78:glass_timer=-1.
	# A contact drives both the palm and its single, non-looped window strike.
	anon.set_meta("spent",portrait_job.step!=portrait_job.PASS or meet_time>=.0 or not portrait_job.active())
	if knocking>=0.:
		knocking+=dt
		var slap:=.0
		for i in KNOCKS.size():
			var hit:float=KNOCKS[i]
			if knocking>=hit and knocking-dt<hit and i>pane_contact:
				pane_contact=i
				if portrait_job.step==portrait_job.PASS and meet_time<.0:
					g.sounds.point(anon,PANE_HITS[i],-7.4 if i!=2 else -10.,1.,18.)
			slap=maxf(slap,1.-smoothstep(.011,.116,absf(knocking-hit)))
		hand_at_glass=(.72+.28*slap)*smoothstep(.0,.133,knocking)
		if knocking>1.19:
			hand_at_glass*=1.-smoothstep(1.19,1.53,knocking)
			if knocking>1.53:knocking=-1.
	var attending:=near or (to.length()<9.5 and glance(anon.global_position+Vector3.UP*1.265,.962,9.5))
	if attending and not q.reciting("anon_booth_call") and portrait_job.step==portrait_job.PASS:
		observed+=dt
		if observed>.45:_joke()
	if meet_time>=0.:
		meet_time+=dt
		if not q.reciting("anon_cold_joke") and not q.actual.has("anon_cold_joke_reply"):
			reply_pause+=dt
			if reply_pause>=2.:
				q.voice("anon_cold_joke_reply")
				anon.play("worried",1.672,g.cam.global_position)
		if q.actual.has("anon_cold_joke_reply") and not q.reciting("anon_cold_joke_reply") and not q.actual.has("anon_cold_joke_pout"):
			q.voice("anon_cold_joke_pout")
			anon.play("shock",.896,g.cam.global_position)
		if q.actual.has("anon_cold_joke_pout") and not q.reciting("anon_cold_joke_pout"):
			meet_time=-1.
			if near:portrait_job.speak()
	_lights(dt)

func _carriage():
	trolley=group(walk,Vector3(-2.616,0,-8.242),"Dolly")
	trolley.rotation.y=_dolly_yaw(.0)
	_set_piece(trolley,"Dolly")
	carriage_stop=wall(trolley,Vector3(0,.532,.0),Vector3(1.504,1.012,.641))
	for i in 4:
		var x:=.603 if i%2 else -.603
		var z:=.306 if i<2 else -.306
		rollers.append(_set_piece(trolley,"Wheel"+str(i),Vector3(x,.077,z)))
		pool(trolley,Vector3(x,.008,z),Vector2(.113,.087),.68)
	pool(trolley,Vector3(0,.005,0),Vector2(1.143,.673),.831)
	var pod=_set_piece(trolley,"Porpoise",Vector3(0,.752,0))
	tail=_set_piece(pod,"Flukes",Vector3(-.614,-.076,0))
	g.hot(trolley,Vector3(0,.802,.0),.646,roll_cart,3.11)
	for i in 4:
		var base:=group(walk,Vector3(.853+i*.588,.0,-9.233+.052*cos(i*4.57)),"Form"+str(i))
		_set_piece(base,"Mount")
		pool(base,Vector3(0,.005,0),Vector2(.323,.276),.69)
		wall(base,Vector3(0,.538,0),Vector3(.238,1.076,.227))
		var wig=_set_piece(base,"Wig_"+["anon","sakiko","soyo","nyamu"][i],Vector3(0,1.24,0),-.22-.126*i)
		wigs.append(wig)
		swung.append(-1.)

func _dolly_yaw(k:float)->float:
	# The sculpted nose is local +X and wheel axles are local Z.
	return atan2(.594*PI*cos(k*PI)+.283,4.795)

func roll_cart():
	if thrown>=0.:return
	thrown=0.
	g.flag("dolly")
	carriage_stop.collision_layer=0
	q.talent.use("Dolly",trolley.to_global(Vector3(-.38,.848,.173)),.635)
	g.sounds.point(trolley,"roll",-8.,.94)

func _coast(dt):
	if thrown<0.:
		if not carriage_stop.collision_layer and g.player.global_position.distance_to(trolley.global_position)>1.223:
			carriage_stop.collision_layer=1
		return
	thrown+=dt
	var f:=smoothstep(.221,1.982,thrown)
	var from:=trolley.position
	var k:=f if outward else 1.-f
	trolley.position=Vector3(-2.616+4.795*k,0.,-8.242-.594*sin(k*PI)-.283*k)
	var turn:=_dolly_yaw(k)-trolley.rotation.y
	trolley.rotation.y+=turn
	var run:float=from.distance_to(trolley.position)*(1. if outward else -1.)
	tail.rotation.z=.45*sin(thrown*17.)*sin(f*PI)
	for wheel in rollers:wheel.rotation.z-=(run+turn*wheel.position.z)/.077
	if outward:
		for i in wigs.size():
			var head:MeshInstance3D=wigs[i]
			if swung[i]<0.:
				if trolley.position.x+.757<head.get_parent().position.x:continue
				swung[i]=.0
				if not actual_wig:
					actual_wig=true
					g.sfx("wigs")
					if not g.cam.is_position_behind(head.global_position):optical.confetti(g.cam.unproject_position(head.global_position))
					q.voice("dolphin_cart_hair",2.1)
			swung[i]+=dt
			var sec:float=minf(1.12,swung[i])
			var spin:=smoothstep(.0,1.077,sec)
			head.rotation=Vector3(-1.264*spin,(-.22-.126*i)+spin*(1.732+.387*i),spin*(.414+1.441*i))
			var bounds:AABB=Transform3D(head.basis,Vector3.ZERO)*head.get_aabb()
			var height:float=-bounds.position.y+.009
			var flight:=1.24+3.427*sec-5.832*sec*sec
			var bounce:=.116*maxf(0.,sin((sec-.812)*13.641))*(1.-smoothstep(.814,1.08,sec))
			head.position=Vector3(.165*spin,maxf(height+bounce,flight),(-.713-.253*sin(2.138*i))*spin)
			if sec>=1.11 and not head.has_meta("landed"):
				head.set_meta("landed",true)
				pool(walk,Vector3(head.global_position.x,.007,head.global_position.z),Vector2(.331,.279),.674)
	if thrown>3.02:
		thrown=-1.
		outward=not outward
func _mist():
	var plant=group(walk,Vector3(-2.713,.011,-13.875),"Fogger")
	_set_piece(plant,"FogPlant")
	wall(plant,Vector3(0,.384,0),Vector3(1.061,.783,.722))
	pool(plant,Vector3(0,.004,.066),Vector2(.841,.64))
	var prior:=Vector3(.471,.104,.328)
	for i in 18:
		var k:=i/17.
		var p:=Vector3(.471+1.211*k,.023+.081*exp(-6.1*k),.328+.411*k+.143*sin(PI*k*3.))
		if i:beam(plant,prior,p,.019,BLACK)
		prior=p
	tap=group(walk,Vector3(-1.02,.01,-13.236),"Footswitch")
	_set_piece(tap,"Pedal")
	latch=_set_piece(tap,"Tread",Vector3(0,.136,0))
	latch.rotation.x=.126
	var sticker:String=preload("res://wording.gd").text("1.pedal_mark")
	if not sticker.is_empty():_tag(latch,sticker,Vector3(0,.062,0),.127,Color("38172b")).rotation.x=-PI*.5
	g.hot(tap,Vector3.UP*.098,.391,flood,2.4)
	light(walk,Vector3(-1.12,1.31,-13.40),"ff854f",1.4,2.9)
	for j in 32:
		var n=panel(plant,Vector3(.5,.38,0),Vector2(2.37,1.35),preload("res://prologue/cloud.gdshader"),{"seed":.811*j})
		n.hide()
		fluid.append(n)
func flood():
	if fog>0.:return
	fog=4.16
	g.flag("pedal")
	q.voice("dry_ice_pedal",2.7)
	g.sounds.point(tap,"hiss",-7.7,.87)
	g.kick=.58

# Frame the broadcast as a medium close-up. Only the glass aperture
# crops the virtual room; the cabinet has no artificial waist-height floor.
const PICTURE_FOOT:=-1.166
func _television():
	var cart=group(walk,CRT,"Monitor")
	_set_piece(cart,"CabinetTV")
	wall(cart,Vector3(0,-.34,-.117),Vector3(1.94,2.21,1.121))
	other=body(cart,"mutsumi",Vector3(.036,PICTURE_FOOT,.007),.04)
	other.set_gel(Color("d6f7ff"),.628,.037)
	other.hide()
	for mat in other.rigs:
		mat.set_shader_parameter("crt_aperture",Vector4(CRT.x,CRT.y,CRT.z+.375,1.))
		mat.next_pass=null
	for side in [-1.,1.]:
		light(cart,Vector3(.32*side,.171,-.834),"ff9142",.6,.74)
	other.portrait_pose=_reach
	screen=panel(cart,Vector3(0,0,.375),Vector2(1.385,.992),preload("res://prologue/glass.gdshader"))
	cast_light=light(cart,Vector3(0,.18,.84),CYAN,1.65,6.4,true)
	var lead_prev:=Vector3(.08,.018,-7.4)
	for j in range(1,19):
		var u:=float(j)/18.
		var lead_pt:=Vector3(.08*cos(u*PI*2.2),.018,lerpf(-7.4,-17.85,u))
		beam(walk,lead_prev,lead_pt,.017,"6be8ff",.78)
		lead_prev=lead_pt
	tap.set_meta("dry","pedal")
	pencil=group(cart,Vector3(-.183,-.457,.452),"FallingPencil")
	rod(pencil,Vector3.ZERO,.009,.201,"f7b641").rotation.z=PI*.5
	rod(pencil,Vector3(.101,0,0),.009,.027,"ddaa85",.0,0.).rotation.z=-PI*.5
	rod(pencil,Vector3(-.109,0,0),.009,.026,"ee5073").rotation.z=PI*.5
	lift=group(cart,Vector3(-.156,-.096,.482),"Palm")
	lift.set_meta("spent",true)
	g.hot(lift,Vector3.ZERO,.355,pull,2.88)
	_slate(cart,Vector3(-.369,.592,.234),.131,.951)
	foundry.rental(cart,"vintage_video_camera",Vector3(.37,.611,.105),-.47,2.1)
	pool(cart,Vector3(.0,-1.377,.027),Vector2(1.384,.774))

func _reach(who):
	if not is_instance_valid(lift):return
	var at=lift.global_position
	# Lean through the phosphor, then return with both hands still coupled.
	other.position.z=.008+.168*through+.057*smoothstep(.573,.808,gap)-.088*smoothstep(.893,1.12,gap)
	other.position.y=PICTURE_FOOT-.071*through*(1.-smoothstep(1.658,2.17,fear))
	who.joint("Chest",Vector3(.076,.181,-.038)*through)
	who.joint("Head",Vector3(-.041,-.155,.029)*through)
	who.joint("Clavicle.R",Vector3(.052,.127,-.038)*through)
	HAND.reach(who,"R",at,Vector3(-.81,-.62,.18),through)
	var seize:=smoothstep(1.667,2.376,fear)
	# Mutsumi offers her wrist, not an imaginary ball. Keep her four
	# fingertips open past the outer edge of Nyamu's closing hand.
	who.gesture(".R","flat_support",through)
	_open_palm(who,Vector3(-.061,-.922,.433).lerp(Vector3(-.719,.127,.679),seize),Vector3(-.086,.925,.275),through)
	var rig:Skeleton3D=who.sk
	var wrist:=rig.to_global(rig.get_bone_global_pose(who.ids["Hand.R"]).origin)
	var elbow:=rig.to_global(rig.get_bone_global_pose(who.ids["Forearm.R"]).origin)
	# Local Y runs from the wrist towards her elbow. The four fingers curl
	# behind the sleeve while the thumb closes on the opposite side.
	var axis:Vector3=wrist.direction_to(elbow)
	var down:=Vector3(.189,-.932,.13).slide(axis).normalized()
	grip=wrist+.009*axis
	if pulling:
		q.talent.grip_pose=Transform3D(Basis(down,axis,down.cross(axis))*Basis(Vector3.UP,-.172)*1.064,grip)
		q.talent.aim=grip

func grabbable():
	return drop>=.839 and not pulling and glance(lift.global_position,.910,2.96)

func pull():
	if not grabbable():
		if g.player.position.z< -15.3 and drop<0.:wait=maxf(1.08,wait)
		return
	pulling=true
	lift.set_meta("spent",true)
	optical.vignette()
	g.lens=false
	g.player.velocity=Vector3.ZERO
	camera_from=g.cam.global_transform
	entered_angle=g.cam.fov
	q.talent.use("wrist",grip,4.)
	q.talent.want=false
	if g.host:g.host.cancel_voice("monitor_nyamu_hand")
	q.voice("monitor_nyamu_grab",1.63)

func fall(dt):
	gap+=dt
	optical.turn(gap)
	if gap>=.57 and gap-dt<.57:_slap()
	q.talent.aim=grip
	var l=smoothstep(.0,.61,gap)
	var dest=grip+Vector3(.172,.147,.429)
	var still:bool=g.controls.prefs.reduced
	var jerk:=smoothstep(.75,1.116,gap)
	var sweep:=pow(jerk,2.2)
	var reach:=.0 if still else .054*sin(gap*9.)
	g.cam.global_position=camera_from.origin.lerp(dest,l)+Vector3(.0,reach,.15*smoothstep(.58,.87,gap)-sweep*.536)
	g.cam.look_at((grip+Vector3(.019,.048*l,.0)).lerp(CRT,sweep*.69),Vector3.UP)
	g.cam.rotation.z=.0 if still else .78*sweep
	g.cam.fov=54. if still else lerpf(lerpf(entered_angle,43.,l),94.,sweep)
	if gap>.75 and not once:
		once=true
		g.sfx("clapper")
		optical.confetti(g.cam.unproject_position(grip),true)
		other.play("worried",.57,g.cam.global_position)
	if gap>.94:g.flash=clampf((gap-.94)*4.9,0.,1.58)
	if gap>.77 and not monitor_cut:
		monitor_cut=true
		if g.host and g.host.has_method("insert_film"):
			monitor_film=g.host.insert_film("A1-02",_reel_end)
	if gap>1.21 and not monitor_film:_out_of_glass()

func _reel_end():
	if not monitor_film or not is_inside_tree() or q.sea:return
	monitor_film=false
	g.flash=.926
	_out_of_glass()

func _out_of_glass():
	if q.sea:return
	g.cam.position=Vector3.UP*1.61
	g.cam.rotation=Vector3.ZERO
	g.cam.fov=54.
	g.kick=.8
	optical.queue_free()
	q.launch()
	if q.sea:q.sea.arrive_from_screen()

func retry():
	gap=0.
	monitor_cut=false
	monitor_film=false
	pulling=false
	g.cam.position=Vector3.UP*1.61

func tick(dt):
	t+=dt
	var p:Vector3=g.player.position
	_coast(dt)
	if vault:vault.advance(dt,p)
	if p.z>=-6.21:
		if mixed:
			q.harbor.key_light.light_energy=2.02
			g.env.ambient_light_energy=.6
			g.env.ambient_light_color=Color("a1c6ec")
		return
	q.harbor.key_light.light_energy=2.02*(1.-smoothstep(5.985,7.84,-p.z))
	var d=smoothstep(5.781,9.405,-p.z)
	g.env.ambient_light_energy=lerpf(.536,.092,d)
	g.env.ambient_light_color=Color("9ebae8").lerp(Color("7899dc"),d)
	g.env.tonemap_exposure=lerpf(1.31,.967,d)
	if not mixed:
		mixed=true
		g.sounds.bed("projector",-33.)
		if portrait_job.step==portrait_job.PASS:
			q.voice("anon_booth_call",2.94)
	if pane_contact<0 and knocking<.0 and portrait_job.step==portrait_job.PASS and meet_time<.0 and (glance(anon.global_position+Vector3.UP*1.28,.67,10.5) or p.z< -9.4):
		anon.play("wave",1.83,g.cam.global_position)
		knocking=.0
	_booth(dt)
	if portrait_job:portrait_job.tick(dt)
	var over:=absf(p.x-tap.position.x)<.397 and absf(p.z-tap.position.z)<.374 and p.y<.284
	if over and not standing_on_pedal and fog<-.17:flood()
	standing_on_pedal=over
	fog-=dt
	if fog>0:
		latch.rotation.x=-.046
		for j in fluid.size():
			var n=fluid[j]
			var f:float=clampf((4.16-fog)-j*.084,0.,1.4)
			n.visible=f>0. and f<1.398
			var front:=1.-exp(-3.62*f)
			var arc:=sin(clampf(1.916*f,0.,PI))
			var floor_mist:=j%3==0
			var rise:=.186*f if floor_mist else 1.041*arc+.281*f
			n.position=Vector3(.521+(1.742+.684*cos(j*2.11))*front,.278+.145*sin(j*134.16+3.71*f)+rise,.212+(-.737+sin(j*17.63)*.851)*front-.651*f)
			n.scale=Vector3(1.522 if floor_mist else 1.191,.644 if floor_mist else 1.163,.95)*(.006+sin(2.241*f))
	else:
		latch.rotation.x=.13
		if fog>=-dt:
			for vapour in fluid:vapour.hide()
	if p.z> -6.4 or p.y>2.39:return
	other.show()
	var near:float=1.-smoothstep(1.41,10.8,p.distance_to(CRT-Vector3.UP*.85))
	noise=lerpf(noise,clampf(1.-near*2.64,.0036,.68),1.-exp(-dt*8))
	screen.material_override.set_shader_parameter("snow",noise)
	cast_light.light_energy=.92+.18*sin(t*3.2)+noise*.229*sin(t*39.)
	other.gaze=g.cam.global_position
	if near>.526 and glance(CRT,.765,4.47):
		wait+=dt
		if wait>.12 and not saw:
			saw=true
			if g.host and g.host.has_method("prepare_film"):g.host.prepare_film("A1-02")
			q.voice("monitor_mutsumi_call",1.88)
			q.voice("monitor_nyamu_reply")
			other.play("worried",3.,g.cam.global_position)
	if saw:
		# Do not run the hand gag before both characters have spoken.
		# The inertial response only starts as the second line resolves.
		var talking:bool=q.reciting("monitor_mutsumi_call") or q.reciting("monitor_nyamu_reply")
		if talking:fear=minf(.46,fear+dt)
		else:fear+=dt
		through=smoothstep(.61,1.562,fear)
		var present:=smoothstep(1.662,2.378,fear)
		lift.position=Vector3(-.218,-.348+.337*present,.241+through*(.151+.229*present))
		lift.position.z+=.063*smoothstep(.597,.821,gap)-.114*smoothstep(.907,1.13,gap)
		screen.material_override.set_shader_parameter("finger",Vector2(.341,.844-.349*present))
		screen.material_override.set_shader_parameter("seam",through)
		if fear>1.451 and drop<0:
			drop=0.
			q.voice("monitor_nyamu_hand")
			g.sounds.silence(.8)
			g.sounds.bed("projector",-86.)
			g.flag("pencil")
		if drop>=0.:
			drop+=dt
			if drop>=.296 and not tapped:
				tapped=true
				g.sounds.play_cue("pencil",-.05,1.,true)
			pencil.position=Vector3(-.17-.25*minf(1.,drop),-.462-minf(.915,10.44*drop*drop)+(.036*absf(sin((drop-.296)*16.7))*clampf(2.-drop*3.,0.,1.) if drop>.296 else 0.),.465+.33*minf(drop*3.33,1.))
			pencil.rotation.y=minf(.774,drop*2.)
			pencil.rotation.z=sin(minf(PI,drop*10.617))*.48
	lift.set_meta("spent",not grabbable())
var actual_wig:=false
func draw(_canvas,_mid,_dim,_clock):
	return portrait_job and portrait_job.show_print(_canvas,_dim)



func anon_objective()->String:
	if vault:
		var side:String=vault.goal()
		if side!="":return side
	return portrait_job.goal() if portrait_job else ""

func anon_prompt()->String:
	if vault:
		var side:String=vault.prompt()
		if side!="":return side
	return portrait_job.prompt() if portrait_job else ""
