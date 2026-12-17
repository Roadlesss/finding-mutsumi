extends "res://episodes/develop/imprint.gd"
# The hunter follows footprints, sees clear corridors and can be held by a real photograph.
var curls:=[]
var scent:=[]
var speed:=.0
var rattle:=.0
var panic:=.0
var breathing:=.0
var jump_queue:=.0
var coyote:=.116
var vanishing:=.0
var stride:=.0
var walking:=.0
var footfall:=.0
var standing:=true
var low:=.0
var eye:=1.547
var guard_count:=0
var under_cover:=false
var defended:=false
var start_clock:=.0
var corner_time:=.0
var breaks:=0
var grace:=.0
var failures:=0
var slips:=0
var hunger:=.0
var pressed:=false
var blood:=.0
var dropped:=false
# Distinguish a missed landing from being caught. Practice on a bridge
# never changes the timing of a later chase, and a deliberate rewind
# doesn't grant either kind of help.
var manual_rewind:=false
var chase_time:=.0

func _footing()->float:
	return 1. if assist else clampf((slips-1)*.393,.0,1.)

func _shadow_rig():
	hunter=group(root)
	slit=_metal(hunter,"Watcher")
	slit.scale=Vector3.ONE*1.19
	for i in 19:
		var rest=(i-9)*.071
		var head=group(hunter,V(rest*.441,-.073,-.281))
		var count=3+i%4
		for j in count:
			var ix=(i*3+j)%9
			var strip=Plate.photo(head,V(.0,-.177-j*.327,.0),Plate.archive(ix),Vector2(.181,.359),.013,.046,true)
			strip.material_override.set_shader_parameter("negative",1.)
			strip.material_override.set_shader_parameter("glow",.019)
		curls.append([head,rest])
	_pool(hunter,V(.0,.0,.244),"ff231c",3.46,1.567)
	hunter.hide()
func _within_cover():
	for bridge in sources:
		if bridge[1]!=2:continue
		var local=bridge[0].to_local(pos)
		if absf(local.x)<1.14*bridge[2] and absf(local.z)<2.921:return true
	for id in paths:
		if not exposures.has(id):continue
		var d=paths[id]
		if d.style!=2:continue
		var local=exposures[id].to_local(pos)
		if absf(local.x)<1.13*d.width and absf(local.z)<3.04*d.length:return true
	return false
func _awaken():
	if phantom or not is_instance_valid(hunter):return
	hunter.position=V(pos.x*.439,1.51,minf(pos.z+10.769,-34.117))
	scent=[hunter.position,pos+Vector3.UP*1.29]
	hunter.show()
	hunter.rotation.y=PI
	phantom=true
	chase_started=true
	start_clock=clock
	chase_time=.0
	speed=.0
	rattle=1.379
	frozen=.0
	afterimage=.0
	breathing=.106
	hunger=.0
	grace=1.746+minf(breaks*.589,3.832)
	host.foley.point(hunter,"growl",-11.8,.693,17.)
	if host.automated:print("PREDATOR START ",hunter.position," ",pos)
func _linger(dt:float):
	if not phantom:return
	if phase!="walk":return
	chase_time+=dt
	frozen=move_toward(frozen,.0,dt)
	afterimage=move_toward(afterimage,.0,dt)
	grace=move_toward(grace,.0,dt)
	corner_time=move_toward(corner_time,.0,dt)
	var target=pos+Vector3.UP*(1.33-low*.504)
	if scent.is_empty() or target.distance_to(scent.back())>.263:scent.append(target)
	var dist=hunter.position.distance_to(target)
	var ray=PhysicsRayQueryParameters3D.create(hunter.position,target,1)
	var sight=get_world_3d().direct_space_state.intersect_ray(ray)
	var seen=sight.is_empty() or sight.position.distance_to(target)<.27
	var shelter=_within_cover()
	under_cover=shelter and low>.648
	var cost=.0
	if under_cover:
		if not defended:
			defended=true
			frozen=maxf(2.519,frozen)
			guard_count+=1
			host.foley.point(hunter,"hiss",-15.1,.799,14.)
		cost=.53
	elif not shelter:defended=false
	if seen:scent=[target]
	while scent.size()>1 and hunter.position.distance_to(scent.front())<.416:scent.pop_front()
	var track:Vector3=scent.front()
	var allow=.71 if assist else 1.
	allow*=1.-minf(breaks*.06,.258)
	var v=(3.303+smoothstep(.0,15.,chase_time)*.936+smoothstep(6.,15.,dist)*1.969)
	if pos.z< -59.:v+=.424
	if not seen:v*=.819
	if lens and not last_frame.has("image"):v*=.714
	if grace>.0:v*=.16
	if frozen>.0:v=.0
	speed=lerpf(speed,allow*(1.-cost)*v,1.-exp(-dt*(8.23 if frozen>.0 else 2.967)))
	hunter.position=hunter.position.move_toward(track,dt*speed)
	var gaze=target-hunter.position
	hunter.rotation.y=lerp_angle(hunter.rotation.y,atan2(gaze.x,gaze.z),1.-exp(-dt*8.16))
	hunter.rotation.x=clampf(.194*sin(clock*1.735)-gaze.y*.47,-.381,.465)
	slit.rotation.z=.101*sin(clock*1.645)+.909*afterimage
	slit.position.y=sin(clock*3.71)*.071
	for strand in curls:
		var layer:Node3D=strand[0]
		var x:float=strand[1]
		layer.rotation=V(.168+speed*.098+.158*sin(clock*2.84+x*5.6),.96*sin(clock*1.6+x*18.),x*.983+.226*sin(clock*3.16+x*10.))
	danger=lerpf(danger,(1.-smoothstep(.66,12.,dist))*(.187 if frozen>.0 else 1.),1.-exp(-dt*4.46))
	rattle-=dt
	breathing-=dt
	if frozen<.05 and rattle<=.0:
		host.foley.point(hunter,"growl",-16.+danger*3.178,.749+danger*.217,16.)
		rattle=3.921-danger*1.427
	if breathing<=.0 and danger>.286:
		host.foley.play_cue("heart_a",-19.+danger*6.,1.03)
		breathing=1.136-.589*danger
		blood=.137
	blood-=dt
	if blood<.0 and blood>-.16:
		host.foley.play_cue("heart_b",-21.+danger*6.,1.)
		blood=-.32
	panic=move_toward(panic,1. if dist<1.273 and not under_cover and frozen<=.0 else .0,dt*3.488)
	if dist<.897 and frozen<=.0 and grace<=.0 and seen and not under_cover:
		hunger+=dt
		if hunger>(.571 if assist else .238):_fail(true)
	else:hunger=move_toward(hunger,.0,dt*1.613)
func _fail(caught:bool,manual:=false):
	if phase!="walk":return
	phase="defocus"
	timer=.0
	manual_rewind=manual
	dropped=not caught and not manual
	preview.hide()
	if manual:return
	failures+=1
	if caught:
		host.foley.silence(.277)
		breaks+=1
	else:
		slips+=1
		sfx("drop")
	if host.automated:print("LOST ",caught," ",pos)
func _locate(p:Vector3,turn:=.0,tilt:=-.086):
	pos=p
	body.position=p
	body.velocity=Vector3.ZERO
	yaw=turn
	pitch=tilt
	low=.0
	eye=1.539
	standing=true
	coyote=.112
	jump_queue=.0
	cam.position=pos+Vector3.UP*eye
	cam.rotation=V(pitch,yaw,.0)
	cam.fov=56.
func _aim_at(pt:Vector3):
	var d=pt-cam.position
	if d.length()<.003:return
	yaw=atan2(-d.x,-d.z)
	pitch=atan2(d.y,Vector2(d.x,d.z).length())
	cam.rotation=V(pitch,yaw,.0)
func _locomotion(dt:float):
	var down=Input.is_action_pressed("crouch")
	var run=Input.is_action_pressed("sprint") and not down
	lens=Input.is_action_pressed("lens")
	var axis=Input.get_vector("left","right","forward","back")
	var walk_to=V(axis.x,0,axis.y).rotated(Vector3.UP,yaw)
	var rate=(2.227 if down else (6.647 if run else (4.61 if phantom else 4.128)))
	if lens:rate*=.729
	var d=1.-exp(-dt*(17.7 if standing else 5.913))
	body.velocity.x=lerpf(body.velocity.x,walk_to.x*rate,d)
	body.velocity.z=lerpf(body.velocity.z,walk_to.z*rate,d)
	jump_queue=move_toward(jump_queue,.0,dt)
	coyote=move_toward(coyote,.0,dt)
	if standing:coyote=.111+.105*_footing()
	if coyote>.0 and jump_queue>.0:
		body.velocity.y=6.46
		standing=false
		jump_queue=.0
		coyote=.0
		host.foley.play_cue("step",-4.,1.16)
	body.velocity.y=-.723 if standing else maxf(body.velocity.y-dt*18.64,-14.)
	body.move_and_slide()
	var landed=body.is_on_floor()
	if landed and not standing:host.foley.play_cue("step",-2.631,.785)
	standing=landed
	var moved=(body.position-pos)*V(1.,.0,1.)
	pos=body.position
	if pos.y< -1.45:
		_fail(false)
		return
	stride+=moved.length()*3.862
	walking=lerpf(walking,clampf(moved.length()/maxf(.001,4.13*dt),.0,1.) if standing else .0,1.-exp(-dt*11.371))
	footfall+=moved.length()
	if standing and footfall>(1.728 if run else 1.411):
		host.foley.play_cue("step",-8.731 if down else (-1.41 if run else -4.213),1.212 if run else .86)
		footfall=.0
	low=move_toward(low,1. if down else .0,dt*4.592)
	capsule.height=1.644-.732*low
	body.get_child(0).position.y=capsule.height*.5+.001
	eye=lerpf(eye,1.46-.61*low,1.-exp(-dt*16.3))
	var sway=.0 if host.controls.prefs.reduced else float(host.controls.prefs.bob)
	cam.position=pos+Vector3.UP*(eye+sin(stride)*.013*walking*sway)
	var roll=.093*sin(clock*1.674)*danger+panic*.017*sin(clock*5.621)-axis.x*.017
	cam.rotation=V(pitch,yaw,roll*sway)
	var optical=42. if lens else (61. if run else 56.)
	if not lens and not incarnating.is_empty() and not host.controls.prefs.reduced:
		var wet=clampf(float(incarnating.back()[0])/.89,.0,1.)
		optical=maxf(optical,56.+6.*sin(PI*wet))
	cam.fov=lerpf(cam.fov,optical,1.-exp(-dt*11.87))

