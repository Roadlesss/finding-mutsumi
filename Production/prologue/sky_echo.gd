extends RefCounted

# The demonstration uses the player's takeoff speed, gravity and both real
# riser heights. No collision body, dialogue role or photo response is added.
const EDGE=preload("res://prologue/sky_memory.gdshader")
const STEPS:=[-88.,-80.]
const HEIGHTS:=[.0,.73,1.44]
const ANKLE:=.008
const GRAVITY:=23.
const TAKEOFF:=8.3
const APPEAR:=Vector3(.56,ANKLE,-96.15)
const GIRL:="2.mutsumi_echo"
const ROAD:="2.lens_road"

var figure
var surfaces:Array[GeometryInstance3D]=[]
var glint:ShaderMaterial
var sight:=.0
var reveal:=.0
var elapsed:=.0
var turn:=.0
var speed:=.0
var flight:=-1.
var landing:=.0
var step:=0
var visible_road:=.0
var checked:=false
var departing:=false
var cast_done:=false

func prepare(g):
	if checked or not g.host:return
	checked=true
	if g.flags.get(GIRL,false) or g.checkpoint.z> -90. or not g.school_lights or g.school_lights.blackout:return
	var parent=g.school_lights.court.slopes
	# A second call while restoring the same checkpoint must not duplicate her.
	if parent.has_node("SkyMemory"):return
	var person=g.host.actor("mutsumi")
	if not is_instance_valid(person) or not person.has_method("set_gel"):
		if is_instance_valid(person):person.free()
		return
	figure=person
	figure.name="SkyMemory"
	figure.hide()
	parent.add_child(figure)
	if figure.is_in_group(&"dialogue_cast"):figure.remove_from_group(&"dialogue_cast")
	figure.position=APPEAR
	figure.rotation.y=PI-.12
	figure.set_gel(Color("98eddf"),.79,.24)
	figure.set_process(false)
	glint=ShaderMaterial.new()
	glint.shader=EDGE
	for shell in figure.find_children("*","MeshInstance3D",true,false):
		shell.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		shell.gi_mode=GeometryInstance3D.GI_MODE_DISABLED
		shell.material_overlay=glint
		shell.transparency=1.
		surfaces.append(shell)

func _retire():
	if is_instance_valid(figure):
		figure.hide()
		figure.queue_free()
	figure=null
	surfaces.clear()
	glint=null
	cast_done=true

# Aim and cover both matter. A key press by itself or an occluded bridge
# never consumes a reaction. Test the actual deck, never the outline bands.
func _seen(g,at:Vector3,max_distance:float,subject:Node3D)->bool:
	var cam:Camera3D=g.cam
	var eye:Vector3=cam.global_position
	if eye.distance_squared_to(at)>max_distance*max_distance:return false
	if not cam.is_position_in_frustum(at):return false
	var uv:=cam.unproject_position(at)/cam.get_viewport().get_visible_rect().size
	if not Rect2(.045,.046,.91,.898).has_point(uv):return false
	var ray:=PhysicsRayQueryParameters3D.create(eye,at,1,[g.player.get_rid()])
	var hit:=cam.get_world_3d().direct_space_state.intersect_ray(ray)
	return hit.is_empty() or hit.collider==subject or subject.is_ancestor_of(hit.collider)

func _say(g,id:String)->bool:
	if g.flags.get(id,false):return true
	if g.host.line(id).is_empty() or not g.host.voice(id):return false
	g.flags[id]=true
	g.request_save()
	return true

func _deck_seen(g,p:Vector3)->bool:
	var bridge:Node3D
	var points:PackedVector3Array
	if p.z>= -86. and p.z<= -48.:
		var court=g.school_lights.court.slopes
		if not court.lens_on:return false
		bridge=court.trellis
		points=PackedVector3Array([Vector3(-.68,.035,-5.),Vector3(-.68,.035,-1.),Vector3(-.68,.035,3.),Vector3(-.68,.035,6.8)])
	elif p.z>= -14. and p.z<=12.:
		if not g.school.rail_open:return false
		bridge=g.school.rail
		points=PackedVector3Array([Vector3(0,.042,-4.6),Vector3(0,.042,.0),Vector3(0,.042,4.6)])
	else:return false
	if not is_instance_valid(bridge) or not bridge.is_visible_in_tree():return false
	for pt in points:
		var to:=bridge.to_global(pt)
		if g.cam.global_position.y>to.y+.08 and _seen(g,to,17.8,bridge):return true
	return false

func _locomotion(dt:float,p:Vector3):
	var pos:Vector3=figure.position
	var gap:=pos.z-p.z
	# A runner already covers 7.4 m in the standing introduction. Shorten
	# the turn progressively while they approach, never wind it backwards.
	if turn<1.:
		turn=maxf(turn,maxf(smoothstep(.26,.86,elapsed),1.-smoothstep(4.97,8.17,gap)))
	if turn<1.:
		figure.rotation.y=(PI-.12)*(1.-turn)
		figure.gaze=figure.to_global(Vector3(0.,1.32,4.)) if turn>.25 else p+Vector3.UP*1.46
		figure.posture="idle"
		figure.velocity=.0
		return
	var cruise:=4.48+4.21*(1.-smoothstep(3.14,7.1,gap))
	speed=move_toward(speed,cruise,dt*28.)
	var delta_z:=speed*dt
	if departing:delta_z*=lerpf(.47,1.,reveal)
	if landing>.0:
		delta_z*=lerpf(1.,.39,smoothstep(.0,.136,landing))
		landing=maxf(.0,landing-dt)
	if step<2 and flight<.0 and pos.z+delta_z>=float(STEPS[step])-1.71:
		var rise:float=HEIGHTS[step+1]-HEIGHTS[step]
		var duration:=(TAKEOFF+sqrt(TAKEOFF*TAKEOFF-2.*GRAVITY*rise))/GRAVITY
		flight=.0
		figure.play("leap",duration)
	pos.z+=delta_z
	var lane:=.56-.76*smoothstep(-96.15,-89.3,pos.z)+.43*smoothstep(-86.,-81.32,pos.z)
	figure.rotation.y=lerp_angle(figure.rotation.y,atan2(lane-pos.x,maxf(.01,delta_z)),clampf(11.*dt,.0,1.))
	pos.x=lane
	pos.y=HEIGHTS[step]+ANKLE
	if flight>=.0:
		flight+=dt
		var elevation:=TAKEOFF*flight-GRAVITY*.5*flight*flight
		pos.y+=elevation
		if flight>TAKEOFF/GRAVITY and pos.y<=float(HEIGHTS[step+1])+ANKLE:
			step+=1
			pos.y=HEIGHTS[step]+ANKLE
			landing=.173
			figure.play("land",landing)
			flight=-1.
	figure.position=pos
	figure.velocity=speed
	figure.posture="run" if speed>3.7 else "jog"
	figure.gaze=pos+Vector3(.031,1.26,4.2)
	if (step==2 and pos.z> -77.9) or gap<.6:departing=true

func _guide(g,dt:float,p:Vector3):
	if not is_instance_valid(figure):return
	if p.z> -76. or p.y< -1.:
		_retire()
		return
	var waiting:=elapsed<=.0
	if waiting and not _seen(g,figure.global_position+Vector3.UP*1.125,16.,figure):
		sight=.0
		return
	if waiting:
		sight+=dt
		if sight<.095:return
		figure.show()
		figure.set_process(true)
	elapsed+=dt
	_locomotion(dt,p)
	reveal=move_toward(reveal,.0 if departing else 1.,dt*(2.22 if departing else 3.65))
	var gain:=smoothstep(.0,1.,reveal)
	var dim:=1.-.706*gain
	for surface in surfaces:surface.transparency=dim
	glint.set_shader_parameter("age",elapsed)
	glint.set_shader_parameter("exposure",gain)
	if not g.flags.get(GIRL,false) and reveal>.77 and not departing:
		if _seen(g,figure.global_position+Vector3.UP*1.125,17.8,figure):_say(g,GIRL)
	if departing and reveal<=.0:_retire()

func tick(g,dt:float,p:Vector3):
	if not g.host or g.host.changing or g.rewinding or g.ended:return
	if g.school_lights.blackout:
		if not cast_done:_retire()
		return
	if not checked:prepare(g)
	if not cast_done:_guide(g,dt,p)
	if g.flags.get(ROAD,false):return
	if not g.lens or not _deck_seen(g,p):
		visible_road=.0
		return
	visible_road+=dt
	if visible_road>=.082:_say(g,ROAD)
