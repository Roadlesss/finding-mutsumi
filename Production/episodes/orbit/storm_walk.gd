extends RefCounted
# An ordinary input driver shared by the journal and isolated combat tests.
# It reads the action tells, moves with InputMap and never writes actor state.
var game
var taps:={}
var acts:={}
var visited:=[]
var last:=""
var trace:=false
var direction:=Vector2.ZERO
var elapsed:=0.
var most:=0
var dodges:=0
var grazes:=0
var successes:=0
var stuns:=0
var reached:=0
var coast:=false
var repeats:=0
var seen_hp:=0
var slow_dodge:=false
var prior_pole:=-1
var sky_hits:=0
var sky_chances:=0
var physical:=false
func _init(stage,debug:=false):
	game=stage
	trace=debug
func _key(command:String,down:bool):
	var list=InputMap.action_get_events(command)
	if list.is_empty():return
	var keyevent:InputEvent=list[0].duplicate()
	keyevent.pressed=down
	if keyevent is InputEventKey and keyevent.keycode==0:keyevent.keycode=keyevent.physical_keycode
	Input.parse_input_event(keyevent)
	Input.flush_buffered_events()
func press(command:String):
	taps[command]=taps.get(command,0)+1
	if physical:
		_key(command,true)
		_key(command,false)
	else:
		var e:=InputEventAction.new()
		e.action=command
		e.pressed=true
		game._unhandled_input(e)
		e.pressed=false
		game._unhandled_input(e)
func release():
	for movement in ["left","right","forward","back","crouch","extra"]:
		if physical:
			if Input.is_action_pressed(movement):_key(movement,false)
		else:Input.action_release(movement)
func walk(target:Vector3,compensate:=.064):
	var axis:Vector3=target-game.pos-game.stride_v*compensate
	axis.y=0.
	var back:Vector3=Vector3.BACK if game.phase==0 or game.section==4 else game.orbit_dir
	var right:=Vector3.UP.cross(back)
	direction=Vector2(axis.dot(right),axis.dot(back))
func move():
	if coast:
		if physical:_key("crouch",true)
		else:Input.action_press("crouch")
	if absf(direction.x)>.069:
		var x:="right" if direction.x>0. else "left"
		if physical:_key(x,true)
		else:Input.action_press(x,minf(1.,absf(direction.x)*3.461))
	if absf(direction.y)>.069:
		var z:="back" if direction.y>0. else "forward"
		if physical:_key(z,true)
		else:Input.action_press(z,minf(1.,absf(direction.y)*3.461))
func _aim_pillar():
	if game.charge_pole>=0:return
	var best:=INF
	var dst:=game.pos as Vector3
	for p in game.poles:
		var d:Vector3=p.position-game.rig.position
		var span:=d.length()
		if span<2.22:continue
		var v:Vector3=game.rig.position+d.normalized()*clampf(game._gap(),2.05,minf(5.,span-1.4))
		var cost:=v.distance_to(game.pos)+(1.1 if span>9. else 0.)
		if cost<best:
			best=cost
			dst=v
	walk(dst)
func _press_close(kind:String):
	if game.action_cd>.078 or game.queued_t>.0 or game.dash_t>.0:return
	if kind=="heavy" and game.reserve>.232:press("alt_action")
	elif game.reserve>.136:press("action")
func _bench():
	if game.action_name=="handoff":return
	if game.action_name=="snag":
		if game.pos.distance_to(game.SNAG_AT)>1.61:walk(game.SNAG_AT)
		elif game.action_cd<=0.:press("action")
		return
	walk(game.BOX_AT)
	if game.grounded and game.deck_height<.5 and game.pos.distance_to(game.BOX_AT)<3.62:press("jump")
func _round():
	var id:String=game.action_name
	var range0:float=game._gap()
	var nearest:Vector3=game.rig.position+game._toward(game.rig.position,game.pos)*1.88
	if game.phase==0:_bench()
	if id=="bolt" and not game.deflected and game.block_cd<=0. and game.parry_cd<=0.:
		var v:Vector3=game.blade_shot.position-game.pos-Vector3.UP*.983
		if v.length()<1.856:press("lens")
	if game.phase==0:return
	if id=="down":
		if range0>2.26:walk(nearest)
		if range0<3.11:
			if game.desperation:
				if game.grounded:press("jump")
				elif game.pos.y>.516:_press_close("light")
			else:
				press("extra")
				stuns+=1
		return
	if id=="rush":
		if game.duration>(.83 if game.safe else .63):_aim_pillar()
		elif game.duration<=.117 and game.roll_cd<=0.:
			press("sprint")
			dodges+=1
		prior_pole=game.charge_pole
		return
	if id=="advance":
		var p=game.pursuit
		if not p.entering or game.duration<p.LANDING or game.attack_age<p.APPROACH:return
		var remain:Vector2=p.target-p.offset-p.velocity*.091
		if p.age<p.pace*.429:
			direction=Vector2(remain.x,-remain.y)
		if p.age>p.pace*.694 and not p.ready and game.parry_cd<=0.:
			press("lens")
		return
	if id in ["rush_live","finish","handoff"]:return
	if id=="constellation":
		var field=game.nebula
		reached=maxi(reached,field.darts.size())
		successes=maxi(successes,field.countered)
		grazes=maxi(grazes,field.grazed)
		if game.attack_age<1.356 and range0<6.66:
			direction=Vector2.DOWN
			return
		coast=true
		var spot:=Vector2(game.pos.x,game.pos.z)
		for shot in field.darts:
			if shot.returned:continue
			var edge:float=spot.distance_to(shot.centre)
			if edge<.976 and game.block_cd<=0. and game.parry_cd<=.01 and game.invul<=.12:
				if slow_dodge:
					if (spot-shot.centre).dot(shot.velocity)>0.:
						direction=Vector2.LEFT
						coast=false
					if edge<.437 and game.roll_cd<=0.:press("sprint")
				else:press("lens")
				break
		return
	if id in ["hammer","sweep"]:
		if game.duration<.131 and game.duration>.019 and game.block_cd<=0. and game.parry_cd<=0.:press("lens")
		if range0>2.55:walk(nearest)
		return
	if id=="smash":
		if game.duration<=.124 and game.roll_cd<=0.:
			press("sprint")
			dodges+=1
		return
	if id=="reel":
		if range0>2.14:walk(nearest)
		if range0<3.68 and game.duration>.294 and not game.desperation:_press_close("heavy")
		return
	if id=="coil":
		if game.attack_age>.113 and game.attack_age<.28 and game.grounded:press("jump")
		return
	if id=="slam":
		if game.duration<=.203 and game.grounded:press("jump")
		return
	if id=="quake":
		if range0>3.73:walk(game.rig.position)
		return
	if id=="close":
		if game.phase==3 and (game.desperation or game.count_in%2==1):_aim_pillar()
		elif range0>2.69:walk(nearest)
func turn(delta:float):
	release()
	direction=Vector2.ZERO
	coast=false
	elapsed+=delta
	if game.section==3:
		sky_hits=game.pursuit.hits
		sky_chances=game.pursuit.times
		var current:="%d/%s"%[game.phase,game.action_name]
		if last!=current:
			acts[current]=acts.get(current,0)+1
			if game.phase not in visited:visited.append(game.phase)
			if trace:print("%.1f "%elapsed,current," ",game.pos.snapped(Vector3.ONE*.1)," HP=",game.hp," damage=","%d"%game.wounds," precision=",game.perfects," aligned=",prior_pole)
			last=current
		if game.hp<seen_hp and game.hp<=0.:repeats+=1
		seen_hp=game.hp
		most=maxi(most,game.perfects)
		if game.hit_pause<=0. and game.reset_t<=0.:_round()
	elif game.section==4:
		if 4 not in visited:visited.append(4)
		if game.epilogue==1:walk(game.MARK_S)
		elif game.epilogue==3:
			walk(game.DOOR_AT)
			if game.pos.distance_to(game.DOOR_AT)<1.93:press("extra")
	move()
func step(delta:float):
	turn(delta)
	game._physics_process(delta)
func report():
	print("RINGS %.1fs "%elapsed,visited," motion=",taps," max_chain=",most," executions=",stuns," returns=",successes," grazes=",grazes," peak=",reached," defeats=",repeats," sky=",sky_hits,"/",sky_chances)
