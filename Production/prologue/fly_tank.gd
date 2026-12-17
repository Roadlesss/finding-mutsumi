extends "res://prologue/boatyard.gd"
# The stock prologue brush provides the same pointer, charcoal nib, tap/tap
# and drag controls on all three boards. Only the mapping and forces change.
enum {CLOSED,ROLL,REBOUND,CROSS,VAULT,HOME}
var step:=0
var fly:=.0
var touched:=false
var age:=.0
var moving:=-1.
var hoisting:=-1.
var pan_home:=-1.
var soar:=-1.
var rung:=0
var drawing:=-1
var path:=RUN.new()
var preview_path:=RUN.new()
var preview_caught:=false
var vault_ok:=false
var vault_lift:=.0
var vault_rebound:=.0
var hoop_cleared:=[false,false]
var stage_time:=.0
var taste:=0
var mark:=Vector3.ZERO
var wind:=Vector3.ZERO
var leave := Vector3.ZERO
var target:=Vector3.ZERO
var flare:=.0
var rebound:=.0
var lift:=.0
var from_eye:=Transform3D.IDENTITY
var face:=.0
var g
var leave_fov:=.0
var heat:=.0
var last_tone:=-1.
var q_voice:=false
const GATE:=Vector3(3.53,5.36,-22.926)
const SPOTS:=[Vector3(3.53,5.415,-16.442),Vector3(3.53,5.413,-25.114),Vector3(10.499,5.409,-25.516),Vector3(12.547,5.415,-26.382),Vector3(16.368,5.415,-40.118),Vector3(16.366,9.368,-71.068)]
const LENS_HEIGHT:=2.073

func setup(owner):
	g=owner.g
	make(owner)
	settle(CLOSED)
func sight()->Vector3:
	if step not in [ROLL,REBOUND,VAULT]:return Vector3.INF
	var pivot:Vector3=ROWS[mini(2,step-1)]
	return pivot+Vector3(-2.788,1.052,.417 if step!=VAULT else .067)
func _near()->bool:
	if step not in [ROLL,REBOUND,VAULT]:return false
	var p:Vector3=g.player.position
	var rel:Vector3=p-ROWS[mini(step-1,2)]
	if absf(rel.x)>3.72 or rel.z<.817 or rel.z>7.27 or rel.y<-.06 or rel.y>1.32:return false
	return q.glance(sight(),.854,9.115) or q.glance(ROWS[mini(step-1,2)]+U*1.816,.593,8.252)
func exit_available()->bool:
	if step!=HOME or g.rewinding or busy() or not g.player.is_on_floor():return false
	var rel:Vector3=g.player.position-far_gate.global_position
	return absf(rel.x)<2.219 and absf(rel.y+2.368)<.159 and rel.z>=.0 and rel.z<2.554 and g.cam.global_basis.z.z>.19 and g.buffer<=.0 and not Input.is_action_pressed("jump")
func focus()->Vector3:
	if step==HOME and exit_available():return far_gate.global_position-1.06*U
	if _near():return sight()
	return Vector3.INF
func objective()->String:
	if not step or g.player.position.z> -17.32 or step==HOME:return ""
	var text:String=["","1.dock_goal","1.dock_rise","1.dock_final","1.dock_final"][step]
	if soar>=.0:text="1.dock_land"
	return text
func busy()->bool:
	return drawing>=0 or moving>=0. or hoisting>=0. or soar>=.0 or pan_home>=.0
func _set_boards():
	var lowered:=step>=CROSS
	g.active(bridge,true)
	g.active(bridge_stop,not lowered)
	for node in bridge.find_children("*","CollisionShape3D",true,false):node.set_deferred("disabled",not lowered)
	for i in 2:
		turn(i,1. if step>i+1 else .0)
		entries[i].position.y=DY+RUN.PAD_Y[i]
		carriers[i].rotation.y=.0
	handles[1].visible=step<REBOUND
	duck.visible=step in [ROLL,REBOUND]
	if duck.visible:_rack(step-1)
	valance.visible=step<HOME
	valance.rotation.x=.0
	valance.position=ROWS[2]+U*2.021
	for pad in aerial:pad.position.y=.0

func _rack(board:int):
	duck.position=ROWS[board]+Vector3(-2.786,1.018,.412)
	duck.rotation=V3
	pilot.light_energy=1.278
func settle(progress:int):
	step=clampi(progress,CLOSED,HOME)
	rung=0
	drawing=-1
	moving=-1.
	hoisting=-1.
	pan_home=-1.
	soar=-1.
	hoop_cleared=[false,false]
	fly=1. if step>0 else .0
	kit.visible=step!=0
	screen.position.y=2.14+fly*7.181
	q.hatch.visible=fly<.999
	g.active(screen,step==0)
	_set_boards()
func retry():
	if not g:return
	q.fingers.hide()
	if drawing>=.0 or pan_home>=.0 or soar>=.0:
		g.cam.global_transform=from_eye
		g.cam.fov=leave_fov
		g.cam.rotation.z=.0
		g.prop.visible=q.cam_owned
	settle(step)
func save()->int:return step
func recall(snapshot:Dictionary):
	settle(int(snapshot.get("loft",0)))
func valid(p:Vector3)->bool:
	if step==CLOSED:return false
	# Reject a mismatched or untrusted checkpoint instead of restoring over water.
	return p.distance_to(SPOTS[step])<.308 or (p.z>-22.601 and p.y>=5.3 and p.y<=9.571 and absf(p.x)<7.1)
func _mark(next:int):
	step=next
	g.record("loft:"+str(next))
	g.save_point(SPOTS[step],-.664 if next==CROSS else .0)
func _show(_t:float):
	screen.position.y=2.14+smoothstep(.0,.998,fly)*7.181
	q.hatch.visible=fly<.998
func world(dt:float)->bool:
	var p:Vector3=g.player.position
	if not step:
		if fly==.0 and (not q.ducks_done or q.part<4 or p.z> -17.137 or p.y<4.97 or p.y>6.731 or not g.player.is_on_floor()):return false
		kit.show()
		if fly==.0:
			g.sfx("flap")
			g.record("upstage")
		fly=minf(1.,fly+dt*.668)
		_show(fly)
		if fly>=1.:
			g.active(screen,false)
			step=ROLL
			_set_boards()
	if step==0:return false
	if p.z< -24.2 and step==ROLL and g.checkpoint.z> -22. and p.y>=5.23 and p.y<5.65 and absf(p.x-ROWS[0].x)<3.61 and g.player.is_on_floor():
		_mark(ROLL)
	if p.z< -39.121 and step==CROSS and p.y>5.23 and p.y<5.94 and g.player.is_on_floor() and absf(p.x-BRIDGE)<3.191:_mark(VAULT)
	var warm:=smoothstep(16.9,41.86,-p.z)
	if absf(heat-warm)>.0001:
		heat=warm
		g.env.fog_light_color=Color("216791").lerp(Color("ac5956"),warm)
		g.env.fog_density=lerpf(.016,.00679,warm)
		q.shade_sun.light_color=Color("ffe1ba").lerp(Color("ffb264"),warm)
		q.shade_sun.light_energy=lerpf(2.64,1.716,warm)
		g.env.glow_intensity=lerpf(.176,.369,warm)
		g.env.ambient_light_color=Color("87a7dc").lerp(Color("997a9d"),warm)
	if p.z> -14.31:return false
	age+=dt
	for i in 2:
		var power:=.037+1.122*float(i+1==step)+.267*float(i+1<step)
		carriers[i].rotation.y+=dt*19.92*power
		shutters[i].material_override.set_shader_parameter("burn",power*(.348+.136*sin(age*7.31)))
		var lit:bool=i+1==step
		tags[i].set_shader_parameter("burn",(.969+.32*cos(age*3.863)) if lit else .086)
		if hoisting<.0:holds[i].light_energy=1.931+.214*cos(age*4.741) if lit else .64
		windmills[i].rotation.y+=dt*6.312
		if i<wind_bars.size():
			var wb:Array=wind_bars[i]
			var bars:Array=wb[0]
			var fdir:float=wb[1]
			for bj in bars.size():
				var cyc:=fposmod(age*1.15+float(bj)*.25,1.)
				var bx:=fdir*(.36*cyc)
				var by:=.18+cyc*1.95
				bars[bj].position=Vector3(bx,by,0.)
				bars[bj].rotation.z=-fdir*.26
				bars[bj].scale=Vector3.ONE*(.75+.35*sin(cyc*PI))
	for hi in hoops.size():
		hoops[hi].rotation.z=age*(.32 if hi==0 else -.26)
		if hi<hoop_lights.size():
			var base_e:=4.8 if hoop_cleared[hi] else (2.4+.65*sin(age*3.5+hi*1.5))
			hoop_lights[hi].light_energy=move_toward(hoop_lights[hi].light_energy,base_e,dt*8.5)
	if p.y<-.64 and p.z< -23.342 and not g.rewinding:
		q._splash(1,p)
		g.fail("water")
		return true
	return p.z< -21.777

func interact()->bool:
	if not step or busy() or not _near() or g.lens:return false
	var i:=mini(step-1,2)
	q._start_brush(false,true)
	if not q.brush:return false
	drawing=i
	preview_caught=false
	vault_ok=false
	preview_path.points.clear()
	preview_path.caught=false
	preview_path.blocked=false
	preview_path.contact=-1.
	from_eye=q.old_eye
	leave_fov=q.old_fov
	age=.0
	q.strokes.span=3.433 if i<2 else 4.915
	q.strokes.low.x=-3.294
	q.strokes.high=Vector2(3.284,3.956)
	q.ink.material_override=q.finish("ffd296",1.251) if i<2 else q.finish("14314a",.157)
	q.ink.material_override.cull_mode=BaseMaterial3D.CULL_DISABLED
	g.record("loft_draw:"+str(i))
	return true
func surface(p:Vector2)->Vector3:
	var i:=clampi(drawing,0,2)
	return ROWS[i]+Vector3(p.x,p.y,.416 if i!=2 else .119)
func cam_position(aspect:float)->Vector3:
	var zoom:=maxf(.0,1.741/aspect-1.)
	return ROWS[mini(drawing,2)]+Vector3(0.,LENS_HEIGHT,5.287+zoom*4.689)
func eval_vault(strokes)->void:
	if strokes.travel<.26 or strokes.points.size()<2:
		vault_ok=false
		vault_lift=.0
		vault_rebound=.0
		return
	var tip:Vector2=strokes.tangent()
	var reach:float=strokes.points[-1].x-strokes.start.x
	var upward:float=strokes.max_y-strokes.start.y
	vault_ok=strokes.travel>=1.45 and reach>=1.55 and tip.x>=.10 and upward>=.42
	vault_lift=clampf(.524*upward+.817*tip.y,.35,1.526)
	vault_rebound=clampf((reach-2.65)*.55+.25*tip.y,-1.05,1.25)

func preview(strokes)->void:
	if drawing<0:return
	if drawing==2:
		var was_ok:=vault_ok
		eval_vault(strokes)
		if vault_ok and not was_ok:
			g.sounds.play_cue("click",-8.,1.48)
		return
	var was_caught:=preview_caught
	preview_path.build(strokes,drawing,bool(g.easy))
	preview_caught=preview_path.caught
	if preview_caught and not was_caught:
		g.sounds.play_cue("click",-8.,1.56)

func release():
	if q.strokes.travel<.26:
		q.point_mode=true
		g.record("loft_anchor")
		return
	q.released_at=q.brush_clock
	q.chalk_known=true
	q.brush=false
	taste=drawing
	drawing=-1
	q.fingers.hide()
	q.return_time=-1.
	age=.0
	if taste==2:
		eval_vault(q.strokes)
		pan_home=.0
		if not vault_ok:
			taste=-3
			g.sfx("flap")
			g.record("vault:stall")
			return
		lift=vault_lift
		rebound=vault_rebound
		hoop_cleared=[false,false]
		g.record("vault:prepare")
		g.sfx("flap")
	else:
		path.build(q.strokes,taste,bool(g.easy))
		moving=.0
		q.g.sounds.play_cue("roll",-4.,1.097)
		g.record("relay:toss:"+str(taste))
func cancel_stroke():
	q.fingers.hide()
	q.released_at=q.brush_clock
	q.brush=false
	taste=-1
	drawing=-1
	q.return_time=-1.
	q.ink.hide()
	age=.0
	pan_home=.0
func _back(u:float):
	g.cam.global_transform=g.cam.global_transform.interpolate_with(from_eye,smoothstep(.0,1.,u))
	g.cam.fov=lerpf(g.cam.fov,leave_fov,smoothstep(.0,1.,u))
func _settle_eye():
	g.cam.global_transform=from_eye
	g.cam.fov=leave_fov
	g.prop.visible=q.cam_owned
	q.ink.hide()
	pan_home=-1.
	moving=-1.
	hoisting=-1.
func consume(e:InputEvent)->bool:
	if not busy() or drawing>=0:return false
	return true

func take(dt:float)->bool:
	if not busy() or drawing>=0:return false
	if moving>=.0:
		var prev:=moving
		moving+=dt
		var p:=path.where(moving)
		duck.position=ROWS[taste]+Vector3(p.x,p.y,.412)
		duck.rotation.z=path.slope(moving)*.881
		var hit:=path.contact
		if hit>=.0:
			if prev<hit and moving>=hit:
				g.sounds.point(duck,"duck",-2.94,1.06+taste*.138)
				g.kick=.173
				g.record("spring:"+str(taste))
			var v:=clampf((moving-hit)*4.813,.0,1.)
			entries[taste].position.y=DY+RUN.PAD_Y[taste]-.137*sin(v*PI)
		if path.blocked and prev<path.block_time and moving>=path.block_time:
			g.sounds.point(duck,"knock",-1.5,.92)
			g.sounds.point(duck,"duck",-3.5,.78)
			g.kick=.25
			g.record("relay:baffle")
		if moving>=path.end:
			if path.caught:
				g.sounds.point(discs[taste],"bell",-.9,1.137+.129*taste)
				g.sfx("flap")
				hoisting=.0
				moving=-1.
				mark=duck.position
				g.record("relay:hit:"+str(taste))
			else:
				taste=-2
				moving=-1.
				pan_home=.0
				g.sfx("paper")
				g.record("relay:miss")
		return true
	if hoisting>=.0:
		hoisting+=dt
		var weight:=smoothstep(.043,1.806 if taste else 1.196,hoisting)
		turn(taste,weight)
		var u:=smoothstep(.033,1.22,hoisting)
		var pos:Vector3=ROWS[1]+Vector3(-2.786,1.018,.412) if taste==0 else mark-U*4.116
		duck.position=mark.lerp(pos,u)+U*(.898 if taste==0 else .414)*sin(u*PI)+Z*.448*sin(u*PI)
		duck.rotation.z=lerpf(duck.rotation.z,-.41 if u<.64 else .0,minf(1.,dt*9.41))
		if taste==1 and u>.74:duck.visible=false
		if u>.21:
			var eye_cam:Transform3D=from_eye
			eye_cam.origin=ROWS[taste]+Vector3(2.077,2.3,5.32)
			var look:Vector3=ROWS[1]+U*1.546 if taste==0 else YOKE+Vector3(.0,2.114,-3.48)
			eye_cam=eye_cam.looking_at(look,U)
			g.cam.global_transform=g.cam.global_transform.interpolate_with(eye_cam,1.-exp(-dt*6.71))
		if hoisting>1.916:
			turn(taste,1.)
			_mark(REBOUND if taste==0 else CROSS)
			_set_boards()
			g.sfx("knock")
			taste=-1
			hoisting=-1.
			pan_home=.0
		return true
	if pan_home>=.0:
		pan_home+=dt
		if taste==-2 and pan_home<.342:return true
		_back((pan_home-(.342 if taste==-2 else .0))/.479)
		if taste==-3:
			q.ink.hide()
			valance.rotation.x=sin(clampf(pan_home/.38,.0,1.)*PI)*.14
		elif taste==2:
			q.ink.hide()
			valance.rotation.x=smoothstep(.0,.486,pan_home)*PI*.489
			valance.position.y=DY+2.021-smoothstep(.0,.478,pan_home)*2.006
		if pan_home>.494+(.342 if taste==-2 else .0):
			if taste==2:
				_liftoff()
			else:
				if taste==-3:valance.rotation.x=.0
				if taste==-2:_rack(step-1)
				_settle_eye()
		return true
	if soar>=0.:return _air(dt)
	return false

func _liftoff():
	pan_home=-1.
	soar=.0
	rung=0
	leave=g.player.position
	target=LAND-Z*rebound
	wind=V3
	face=1.414+lift*.319
	flare=clampf(leave.x-BRIDGE,-2.621,2.621)
	g.sounds.play_cue("swoop",.84,.84)
	g.sounds.bed("wind",-10.)
	g.kick=.41
	g.record("vault:up")

func _air(dt:float)->bool:
	var duration:=face
	soar=minf(duration,soar+dt)
	var u:=soar/duration
	var lateral:float=Input.get_axis("left","right") if not g.automated else g.sim_axis.x
	wind.x=move_toward(wind.x,lateral*4.781,dt*12.37)
	flare=clampf(flare+wind.x*dt,-5.049,5.049)
	var progress:=u*u*(3.-2.*u)
	var point:=leave.lerp(target,u)
	var boost:float=(3.176+lift*.866) if rung==0 else 6.591+lift*.412
	point.y+=4.*u*(1.-u)*boost
	point.x=BRIDGE+flare
	g.player.position=point
	g.player.velocity=V3
	for hi in hoops.size():
		if not hoop_cleared[hi] and point.distance_to(hoops[hi].position)<3.65:
			hoop_cleared[hi]=true
			if hi<hoop_lights.size():hoop_lights[hi].light_energy=12.5
			g.sounds.play_cue("bell",-2.5,1.18 if hi==0 else 1.44)
			g.kick=.32
			g.record("vault:hoop:"+str(hi))
	g.player.rotation.y=lerp_angle(g.player.rotation.y,-wind.x*.021,1.-exp(-dt*8.1))
	var tilt:=.141-.521*progress
	if rung==0:
		tilt-=.291*sin(PI*smoothstep(.39,1.,u))
	else:
		tilt=-.394+.464*smoothstep(.0,.289,u)-.37*sin(PI*smoothstep(.118,.957,u))-.128*smoothstep(.661,1.,u)
		if not g.controls.prefs.reduced:
			g.player.rotation.y+=.0118*sin(PI*smoothstep(.0,.932,u))*clampf(dt*60.,.0,3.)
	g.cam.rotation.x=lerp_angle(g.cam.rotation.x,tilt,1.-exp(-8.42*dt))
	g.cam.rotation.z=.0 if g.controls.prefs.reduced else -.015*wind.x+.024*sin(PI*u)
	g.cam.fov=72.+13.*sin(PI*u)
	if rung==1:
		for piece in aerial:piece.position.y=-sin(PI*clampf(soar/.306,.0,1.))*.279
	if u<1.:return true
	if rung==0:
		# Distinct pads share the canvas saddle in their centre. Check the
		# actual ellipse, including a shallow-footprint landing at its rim.
		var bed:=Vector2((absf(flare)-1.68)/1.721,(point.z-LAND.z)/2.415)
		var saddle:=absf(flare)<=.512 and absf(rebound)<1.45
		if not saddle and bed.length_squared()>1.05:
			g.record("vault:edge")
			soar=-1.
			valance.rotation.x=.0
			valance.position=ROWS[2]+U*2.021
			g.prop.show()
			g.cam.rotation.z=.0
			g.sounds.bed("wind",-40.)
			g.player.velocity=Vector3(wind.x,-3.736,-3.693)
			return true
		rung=1
		leave=point
		target=END+V3+Z*.657
		face=1.992+lift*.093
		soar=.0
		g.sounds.play_cue("swoop",2.1,1.219)
		g.kick=.63
		g.record("vault:bounce")
		return true
	step=HOME
	soar=-1.
	g.player.velocity=Vector3(0,-.348,-.772)
	g.sounds.bed("wind",-36.)
	g.cam.rotation=Vector3(-.059,.0,.0)
	g.player.rotation=V3
	g.cam.fov=leave_fov
	g.kick=.451
	g.sfx("drop")
	g.prop.show()
	g.record("vault:home")
	g.save_point(SPOTS[HOME],.0)
	return true
