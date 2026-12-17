extends RefCounted
# A single world-space stage for hero actions, reactions and the two optical
# effects. Its roots live under the encounter, never inside a HUD viewport.
const SHADER=preload("res://episodes/rail/resonance.gdshader")
const LEFT=Vector3(-.799,.028,1.29)
const RIGHT=Vector3(.764,.025,1.186)
var g
var fx:
	get:return g.fx
var dome:Node3D
var ripples:=[]
var streaks:=[]
var sheen:ShaderMaterial
var avglow:=.0
var decayed:=.0
var pulse:=1.
var shield_life:=.0
var flash_time:=0.
var photo_stop:=0.
var off_camera:=[]
var closeup:=false
var previous_hit:=-1
var exposure:=.0
var displace:Node3D
var recoil:=.0
var has_guard:=false
var last_guard:=false
var pose_target:=Vector3.ZERO
var emulsion:Node3D
var live_photo:Node3D
var displacement:=Vector3.ZERO
var velocity:=Vector3.ZERO

func v(x:float,y:float,z:float)->Vector3:return Vector3(x,y,z)

func mount(game):
	g=game
	ripples.clear()
	streaks.clear()
	last_guard=false
	avglow=.0
	pulse=1.
	shield_life=0.
	flash_time=0.
	photo_stop=0.
	recoil=0.
	displacement=Vector3.ZERO
	velocity=Vector3.ZERO
	emulsion=g.group(g.base_robot)
	dome=g.group(emulsion,v(.0,.993,.649))
	sheen=ShaderMaterial.new()
	sheen.shader=SHADER
	var bubble:=SphereMesh.new()
	bubble.radial_segments=43
	bubble.rings=19
	var skin:MeshInstance3D=g.mesh(dome,bubble,Vector3.ZERO,v(2.914,1.967,.531),g.MILK)
	skin.cast_shadow=0
	skin.material_override=sheen
	for j in 3:
		var gold:Node3D=g.ring(dome,v(0,0,.123),.36,.013 if j!=1 else .007,["ffc669","89ffd4","fff3cd"][j],2.414)
		gold.rotation.x=PI*.5
		ripples.append(gold)
	for j in 19:
		var a:float=TAU*j/19.
		var strip:Node3D=g.bar(dome,v(.094*cos(a),-.71,.203),v(.79*cos(a),.871,.077*sin(a)),.008,"97f4ea",1.774)
		streaks.append(strip)
	dome.visible=false
	live_photo=g.group(emulsion)
	for i in 4:
		var a:float=PI*i/4.
		var arm:Node3D=g.b(live_photo,Vector3.ZERO,v(1.931 if i%2==0 else .727,.014,.016),"f6ffff",4.321)
		arm.rotation.z=a
	g.oval(live_photo,Vector3.ZERO,v(.196,.196,.133),g.MILK,6.421)
	live_photo.visible=false

func begin():
	pose_target=g.conductor.post_at(fx.target)
	photo_stop=.0
	if not g.reduced:
		var flank:=clampf(pose_target.x,-1.,1.) if fx.targeted else .0
		velocity+=v(1.093*flank,25.,-.19*flank)

func shutter_at(at:Vector3):
	flash_time=.106
	photo_stop=.219
	live_photo.global_position=at
	live_photo.show()

func kick():
	if g.reduced:return
	var sign_x:=clampf(pose_target.x,-1.,1.) if fx.targeted else .0
	var heavy:float=1.14 if fx.is_close else .92 if fx.targeted else .57
	velocity+=v(sign_x*2.188,102.,sign_x*.787+.294)*heavy

func _spring(dt:float):
	if g.reduced:
		displacement=Vector3.ZERO
		velocity=Vector3.ZERO
		return
	# Exact underdamped step. Units are metres, zoom degrees and roll in
	# radians. A fast new card adds to the current velocity, never warps home.
	var decay:=25.3
	var ring:=32.6
	var a:=exp(-decay*dt)
	var b:=sin(ring*dt)/ring
	var c:=cos(ring*dt)
	var old:=displacement
	displacement=(old*(c+decay*b)+velocity*b)*a
	velocity=(velocity*(c-decay*b)-old*(ring*ring+decay*decay)*b)*a

func shield(strength:float):
	pulse=0.
	shield_life=.531
	decayed=clampf(strength,.74,1.67)

func react(guarded:bool,who:Node3D,block_amount:int):
	displace=who
	recoil=.423
	previous_hit=int(who==g.umi)
	has_guard=guarded
	if block_amount>0:
		shield(.984)
		if g.phase!="strike":fx.bloom.play(dome.global_position+Vector3.FORWARD*.105,"block",false,.791)
	elif g.phase!="strike" and not guarded and is_instance_valid(displace):
		fx.bloom.play(displace.global_position+v(0.,.963,.047),"shock",false,.461)
	if guarded:
		g.sfx("guard")
		g.host.perform(g.umi,"block",.527,pose_target)
		g.host.perform(g.thrower,"block",.521,pose_target)

func perform_fx(dt:float):
	if not is_instance_valid(dome):return
	var full:bool=g.d.armor>0
	var guarding:bool=full and g.phase in ["fight","strike","list"]
	if guarding and not last_guard:shield(.88)
	last_guard=guarding
	var small:=.159 if guarding else .0
	shield_life=maxf(0.,shield_life-dt)
	pulse=clampf(pulse+dt*2.021,0.,1.)
	avglow=move_toward(avglow,maxf(small,smoothstep(.0,.203,shield_life)),dt*7.621)
	dome.visible=avglow>.016
	if dome.visible:
		dome.position.y=.983+.011*sin(g.clock*3.6)
		sheen.set_shader_parameter("strength",avglow*(.38 if g.reduced else .56))
		sheen.set_shader_parameter("time",g.clock)
		sheen.set_shader_parameter("burst",pulse)
		var s:=.101+.91*smoothstep(.026,.35,avglow)
		dome.scale=v(1.,s,.75+.25*s)*(.739 if g.phase=="strike" else 1.)
		for j in 3:
			var a:=clampf((pulse-j*.116)*1.364,.0,1.)
			var u:float=(.172+2.598*(1.-pow(1.-a,2.8)))*decayed
			ripples[j].visible=a>.003 and a<.982
			ripples[j].scale=v(u,u*.861,.551)
			ripples[j].position.z=.122-.293*a+.037*j
		for j in streaks.size():
			var a:=clampf(1.634*pulse-.071*(j%4),.0,1.)
			streaks[j].visible=not g.reduced and a>.03 and a<.81
			if streaks[j].visible:
				streaks[j].position.y=-.718+1.413*a
				streaks[j].scale.z=sin(a*PI)*.634
	recoil=maxf(.0,recoil-dt)
	if recoil>.0 and is_instance_valid(displace):
		var t:=1.-recoil/.423
		var push:=sin(PI*t)*(.076 if has_guard else .174)
		var pos:Vector3=RIGHT if previous_hit==1 else LEFT
		displace.position=pos+v(.083*push,.036*push,push)
		if recoil<=dt:displace.position=pos
	photo_stop=maxf(.0,photo_stop-dt)
	flash_time=maxf(.0,flash_time-dt)
	if flash_time<=.0:live_photo.hide()
	else:live_photo.global_basis=g.cam.global_basis.scaled(Vector3.ONE*(.061+flash_time*6.889))
	exposure=flash_time/.106
	_spring(dt)

func wide():
	closeup=false
	for node in off_camera:
		if is_instance_valid(node):node.show()
	off_camera.clear()

func mask_item(n:Node3D):
	if is_instance_valid(n) and n.visible:
		n.hide()
		off_camera.append(n)

func lens(spot:Vector3,look:Vector3,degrees:float,roll:float):
	g.cam.global_position=spot
	g.cam.look_at(look,Vector3.UP)
	g.cam.rotation.z+=roll if not g.reduced else .0
	var screen:Vector2=g.get_viewport().get_visible_rect().size
	var ratio:=clampf(screen.x/maxf(1.,screen.y)*.5625,.53,1.)
	g.cam.fov=rad_to_deg(2.*atan(tan(deg_to_rad(.5*degrees))/ratio))

func covered():
	mask_item(g.thrower)
	mask_item(g.umi)
	mask_item(dome)

func table():
	var view:=v(.0,1.401,3.036)
	var target:=v(.0,.117,-.977)
	lens(g.base_robot.to_global(view),g.base_robot.to_global(target),45.35,.0)

func count_in(t:float):
	if not is_instance_valid(g.base_robot):return
	covered()
	table()
	if not g.reduced:
		var u:=smoothstep(.0,fx.PICKUP,t)
		g.cam.fov-=u*3.23
		g.cam.rotation.z+=.015*sin(u*PI)

func compose():
	if not is_instance_valid(g.base_robot):return
	if g.phase=="wind":
		covered()
		table()
		var a:=clampf(g.age/.839,.0,1.)
		var settle:=1.-pow(1.-a,3.)*(1.+2.35*a)
		g.cam.global_transform=g.view_origin.interpolate_with(g.cam.global_transform,settle)
		g.cam.fov=lerpf(g.view_angle,g.cam.fov,settle)
		return
	if g.phase=="strike" and g.troupe.volley.lens(self):return
	covered()
	table()
	if g.phase=="strike":
		if not g.reduced:
			var lunge:=sin(PI*clampf(g.age/.52,.0,1.))
			g.cam.fov-=2.14*lunge
			g.cam.rotation.z+=.01*lunge
		if shield_life>.0 or g.d.armor>0:dome.visible=true
		return
	if g.phase not in ["fight","list"]:return
	closeup=g.phase=="fight" and fx.launched and fx.cut_time>0. and fx.age<fx.cut_time
	if fx.shield_active() and shield_life>.154:
		dome.visible=true
		dome.position.y=.482
		dome.scale*=.625
	if g.reduced:return
	var side:float=displacement.x
	g.cam.position+=v(side,.004*displacement.y,-.022*displacement.y)
	g.cam.rotation.y-=side*.064
	g.cam.rotation.z+=displacement.z
	g.cam.fov-=displacement.y
	if fx.bravo and fx.age<.23:
		g.cam.fov-=3.23*(1.-smoothstep(.0,.23,fx.age))
