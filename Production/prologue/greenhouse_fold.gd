extends "res://prologue/greenhouse_set.gd"

var hurdles
var propped:=false
var rung:=false
var armed:=false
var midpoint:=false
var train:=false
var passed:=false
var seconds:=0.
var bell_time:=0.
var departing:=false
var exit_id:=0
var sprint_start:=Vector3(.526,H+.061,37.138)
var midpoint_start:=Vector3(-.766,H+.061,68.78)
const EGRESS:=[Vector3(-2.75,H,34.389),Vector3(-5.388,H,34.393),Vector3(-6.466,H,34.394),Vector3(-10.812,H-2.769,34.394)]

func setup(s):
	school=s
	g=s.game
	await build_set()
	hurdles=preload("res://prologue/broken_gallery.gd").new()
	runner.add_child(hurdles)
	await preload("res://set/reel_stock.gd").next_frame(32.0/100.)
	hurdles.build(s)

func flight_hint(p:Vector3)->Array:
	return hurdles.cue(p)

func excluded(c)->bool:
	if door_leaf.is_ancestor_of(c):return true
	for obj in shutters:
		if obj.is_ancestor_of(c):return true
	return false

func ready_for_bell(voice:=false):
	armed=true
	if voice and g.host and school.props.missing()!=2:school.props.say("2.charge",3.39)
	if voice:g.sounds.chapter(2,3)
	arc.light_energy=2.194
	halo.light_energy=1.17
	head.light_energy=.746

func release_bell():
	if rung or not armed:return
	# Let a player who spots an unreturned item after opening the shutters
	# walk back. The chase only starts on crossing the real threshold.
	if not propped and not school.props.returned:
		propped=true
		runner.show()
		g.sounds.point(lever,"door",-8.,.86,11.)
		seconds=.0
		g.record("radio:open")
		g.request_save()
		return
	begin_chase()

func begin_chase():
	if rung:return
	rung=true
	seconds=.0
	_start(false)
	g.sounds.chapter(2,3)
	g.sounds.silence(1.35,"bell")
	g.kick=.623
	g.flag("school_bell")
	g.record("chase2")
	g.save_point(sprint_start,PI)

func _start(restoring:bool):
	school.props.quiet()
	school.asked=true
	hurdles._reset(midpoint)
	school.chase=2
	school.checkpoint=5 if midpoint else 4
	school.stunned=.798 if restoring else (2.967 if g.easy else 2.489)
	school.attentive=false
	school.grace=0.
	school.novel.begin(2)
	train=false
	runner.show()
	departing=not restoring
	exit_id=0
	seconds=6. if restoring else .0
	var cp=midpoint_start if midpoint else sprint_start
	school.pursuit.sprint(cp,restoring)
	if restoring:
		door_leaf.rotation.y=.0
		_open(1.)
		school.company.root.hide()
	if school.company.support:school.company.support.get_child(0).set_deferred("disabled",true)

func _open(t:float):
	for i in 2:
		shutters[i].position.x=(i*2.-1.)*(.489+t*.992)
		# Sliding panels stow behind the jamb and the bell cabinet.
		shutters[i].position.z=36.217+smoothstep(.0,.24,t)*.193
	lever.rotation.x= -2.18*t
	beacon.visible=t<.97

func _departure(dt:float):
	if not departing:return
	var actor=school.company
	var root:Node3D=actor.root
	if exit_id>=EGRESS.size():
		root.hide()
		departing=false
		return
	var loc:Vector3=root.global_position
	var dest:Vector3=EGRESS[exit_id]
	var turn:float=atan2(dest.x-loc.x,dest.z-loc.z)
	root.rotation.y=lerp_angle(root.rotation.y,turn,1.-exp(-dt*12.2))
	var diff:=absf(angle_difference(root.rotation.y,turn))
	var speed:float=(1.-smoothstep(.471,1.545,diff))*3.76
	if seconds<.262:speed=0.
	root.global_position=loc.move_toward(dest,dt*speed)
	actor.tick(dt,true,.548,speed)
	if root.global_position.distance_to(dest)<.013:exit_id+=1

func _escape_tick(dt:float,p:Vector3):
	if departed_contact():hurdles.tick(dt,p)
	if departed_contact() and not midpoint and p.z>68.52:
		midpoint=true
		school.checkpoint=5
		g.save_point(midpoint_start,PI)
		g.flags["school_half"]=true
		g.record("school:bridge")
	if seconds<5.49:
		_open(1. if propped else smoothstep(.0,.84,seconds))
		spring.rotation.z=sin(seconds*39.7)*.441*(1.-smoothstep(2.764,3.254,seconds))
		whistle.rotation.z=sin(seconds*28.111)*.143*(1.-smoothstep(2.13,3.34,seconds))
		var t=smoothstep(.029,.41,seconds)*(1.-smoothstep(1.417,2.071,seconds))
		door_leaf.rotation.y=-t*1.488
		if seconds>1.391 and seconds-dt<=1.391:g.sounds.point(whistle,"bell",-2.1,.798,25.)
		if seconds>2.14 and seconds-dt<=2.14:g.sounds.point(door_leaf,"door",-6.,.918,14.)
		arc.light_energy=1.615+1.213*t
		head.light_energy=1.21+t
		halo.light_energy=.743+.413*t
		if seconds>4.11:
			arc.light_energy=.4
			halo.light_energy=.2
			head.light_energy=.2
	_departure(dt)
	var start:float=p.z-.84
	for i in letters.size():
		var letter=letters[i]
		var t=fposmod(i*.288+seconds,5.98)
		var z:float=39.817+fposmod(i*8.79+t*5.887,64.)
		letter.visible=z>start and z<start+15. and t>.186 and t<5.687
		if letter.visible:
			letter.position=Vector3(2.817*sin(i*1.421+t*1.236),.307+1.052*(1.+cos(t*2.04+i*3.2)),z)
			letter.rotation=Vector3(.66*t+i,t*1.892,i+t*1.13)
	for i in bulbs.size():
		var bulb=bulbs[i]
		var z:float=bulb[2]
		var v:=1.-smoothstep(5.3,12.16,absf(z-p.z))
		bulb[0].visible=v>.001
		bulb[0].light_energy=v*(1.729+.109*sin(seconds*1.13+float(i)))
		bulb[1].emission_energy_multiplier=.247+v*.883
	for row in rails:
		var e:float=1.-smoothstep(3.15,10.,absf(row[1]-p.z-2.846))
		row[0].visible=e>.001
		row[0].light_energy=1.046*e
	if school.trapped and not train:
		train=true
		g.sounds.chapter(2,4)
		if not g.recalling:
			g.sounds.point(school.aperture,"railway",-7.,1.,19.)

func departed_contact()->bool:return rung and school.asked and not school.trapped

func tick(dt:float,p:Vector3):
	seconds+=dt
	if rung:_escape_tick(dt,p)
	elif propped:
		_open(smoothstep(.0,.638,seconds))
		if p.z>35.994 and absf(p.x)<1.146 and school.company.root.global_position.z>30.17:begin_chase()
	elif armed:
		arc.light_energy=1.818+.184*sin(seconds*2.037)
		head.light_energy=1.41+.053*sin(seconds*1.774)
		halo.light_energy=.297
	elif p.z>27.:
		arc.light_energy=.413
		head.light_energy=.249
		halo.light_energy=.146

func save()->Dictionary:
	return {"bell":rung,"half":midpoint,"ajar":propped}

func recall(mem:Dictionary):
	rung=mem.get("bell",false) or g.flags.has("school_bell") or g.flags.has("curtain")
	propped=mem.get("ajar",false)
	midpoint=mem.get("half",false) or g.flags.has("school_half")

func reset_after_fail():
	if school.pursuit.stop==7:ready_for_bell()
	if not rung:
		if propped:
			runner.show()
			_open(1.)
		return
	_start(true)
	if g.flags.has("curtain"):
		school.open_route()
		school.pursuit.moving_lamp.hide()
		school.warning.hide()
		train=true
