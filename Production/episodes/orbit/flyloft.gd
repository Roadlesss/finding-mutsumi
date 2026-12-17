extends "res://episodes/orbit/observatory.gd"
# The back-of-house spot-check. The ordinary ascent stays open.
# Local coordinates point towards the player. The reflectors stand at negative Z.
const FLY_STAGE:=Vector3(-10.31,8.59,9.888)
const FLY_HALF:=Vector2(3.255,2.42)
const FLY_DECK:=18
const FLY_CAR:=19
const FLY_END:=Vector3(-3.935,12.06,1.25)
const FLY_LANES:=[1.957,0.,-1.957]
const FLY_SCORE:=[1,2,-1,0,1,-1,2]
const FLY_SOURCES:=-4.389
const FLY_RADIUS:=1.35
var fly_gallery:Node3D
var fly_hangers:Array[Node3D]=[]
var fly_sockets:=[]
var fly_lanes:=[]
var fly_chimes:=[]
var fly_rings:=[]
var fly_ball:Node3D
var fly_wire:Node3D
var fly_danger:Node3D
var fly_car:Node3D
var fly_wheels:=[]
var fly_saving:Callable
var fly_retry:=false
var fly_ring:=0
var fly_age:=0.
var fly_cue:="idle"
var fly_speed:=0.
var fly_move:=-1.
var arrival_x:=0.
var fly_guard:=0.
var fly_rest:=0.
var fly_resets:=0
var fly_hold:=0.
var fly_progress:=0.
var fly_view:=0.
var fly_step:=0

func _fly_scene(n:Node3D,on_saved:Callable):
	fly_saving=on_saved
	var p:=group(n,FLY_STAGE)
	FLEET.make(p,"Hangar",Vector3.ZERO,V(FLY_HALF.x/6.15,.545,FLY_HALF.y/6.15),0)
	fly_gallery=group(p)
	for j in 3:
		var x:float=FLY_LANES[j]
		var port:=FLEET.make(fly_gallery,"Laser",V(x,1.024,FLY_SOURCES),Vector3.ONE*1.165)
		var wheel:=FLEET.make(port,"LensFrame",V(0,0,-.56),Vector3.ONE*.812,1)
		fly_sockets.append([port,wheel])
		var axis:=group(p,V(x,.022,0.))
		for k in [-1.,1.]:filament(axis,V(k*.708,0,-2.244),V(k*.708,0,2.187),.029,AZURE,1.97)
		fly_lanes.append(axis)
		var halo:=ring(port,V(0,0,.611),.731,.041,GLOW,1.624)
		halo.rotation.x=PI*.5
		fly_rings.append(halo)
	for i in FLY_SCORE.size():
		var mark:=group(p,V((i-3)*.582,.046,2.192))
		oval(mark,Vector3.ZERO,V(.285,.089,.283),STEEL,.27)
		fly_chimes.append(mark)
	fly_ball=FLEET.make(p,"Particle",Vector3.ZERO,V(1.384,1.71,1.71))
	fly_ball.rotation.y=-PI*.5
	fly_wire=group(p)
	for j in [-1.,1.]:
		FLEET.make(fly_wire,"Charge",V(3.07*j,.218,0),Vector3.ONE*.427)
	filament(fly_wire,V(-3.061,.257,0),V(3.061,.257,0),.099,HOT,2.21)
	filament(fly_wire,V(-3.061,.257,.063),V(3.061,.257,.063),.046,MILK,2.46)
	fly_danger=group(p)
	for j in 7:
		var z:=j*.667-2.117
		filament(fly_danger,V(-3.13,.046,z),V(3.13,.046,z),.034,"ff614a8a",.706)
	for j in [fly_ball,fly_wire,fly_danger]:j.hide()
	fly_car=FLEET.make(n,"Halo",Vector3.ZERO,V(1.35,1.,1.35),4)
	FLEET.make(fly_car,"Cradle",Vector3.ZERO,Vector3.ONE,4)
	for s in [-1.,1.]:
		var wheel:=FLEET.make(fly_car,"LensFrame",V(1.103*s,-.361,0),Vector3.ONE*.392,2)
		wheel.rotation.y=PI*.5
		fly_wheels.append(wheel)

	var saved=mem.get("fly",{})
	if not saved is Dictionary:saved={}
	fly_ring=clampi(int(saved.get("score",0)),0,FLY_SCORE.size())
	fly_retry=bool(saved.get("here",false))
	_fly_restart()
	_fly_cues(.76)

func _fly_restart():
	fly_cue="idle"
	fly_step=0
	fly_age=0.
	fly_move=-1.
	fly_progress=0.
	fly_hold=0.
	fly_guard=0.
	fly_rest=0.
	arrival_x=0.
	fly_car.position=FLY_STAGE+V(arrival_x,.04,-3.389)
	fly_car.visible=fly_ring==FLY_SCORE.size()
	fly_gallery.position.y=-3.954 if fly_car.visible else .0
	for j in [fly_ball,fly_wire,fly_danger]:j.hide()

func _fly_location()->Dictionary:
	return {"score":fly_ring,"here":fly_retry}
func _fly_land(pad:int):
	if pad!=FLY_DECK and pad!=FLY_CAR:
		if fly_retry:
			fly_retry=false
			_fly_restart()
			fly_saving.call()
		return
	if pad==FLY_DECK and not fly_retry:
		fly_retry=true
		fly_saving.call()
	if pad==FLY_CAR and fly_move<0.:
		fly_move=0.
		sfx("rail")

func _fly_press(e:InputEvent)->bool:
	if active_pad!=FLY_DECK or fly_ring>=FLY_SCORE.size():return false
	if not e.is_action_pressed("lens"):return false
	if fly_rest<=0.:
		fly_guard=(.322 if safe else .18)+(.105 if boss_light&2 else 0.)
		block_cd=fly_guard
		fly_rest=.446
		act("guard",.341,true)
		ions.pulse()
		sfx("snap")
	return true

func _fly_pass():
	fly_ring+=1
	fly_resets=0
	fly_hold=0.
	fly_guard=0.
	fly_cue="pause"
	fly_age=0.
	fly_wire.hide()
	fly_ball.hide()
	fly_danger.hide()
	sfx("chime")
	burst(fly_chimes[fly_ring-1].global_position,MINT,1.164,true)
	if fly_ring==FLY_SCORE.size():
		arrival_x=clampf(pos.x-FLY_STAGE.x,-1.957,1.957)
		fly_car.position.x=FLY_STAGE.x+arrival_x
		fly_car.show()
		motion(plush,"clap",1.346)
		burst(fly_car.global_position,MINT,1.36)
	fly_saving.call()

func _fly_miss():
	fly_cue="miss"
	fly_age=0.
	fly_resets+=1
	fly_guard=0.
	sfx("paper")
	motion(plush,"shock",.545)
	fly_wire.hide()
	fly_ball.hide()
	fly_danger.hide()

func _fly_ride(dt:float):
	if not fly_car.visible or fly_move<0.:return
	var here:=fly_car.position
	var riding:=active_pad==FLY_CAR and grounded
	if fly_move<.465 and not riding:
		fly_move=-1.
		return
	fly_move+=dt
	# A late exit is fine. If the passenger steps off early the car comes back.
	if riding:fly_hold=0.
	else:fly_hold+=dt
	if fly_hold>1.692 and not riding:
		fly_move=maxf(.0,fly_move-dt*2.457)
		if fly_move<.463:
			fly_move=-1.
			fly_hold=0.
	elif fly_move>4.126:fly_move=4.126
	fly_progress=smoothstep(.465,4.049,fly_move)
	fly_car.position=(FLY_STAGE+V(arrival_x,.04,-3.389)).lerp(FLY_END,fly_progress)
	for w in fly_wheels:w.rotation.x=-27.611*fly_progress
	if riding:pos+=fly_car.position-here

func _fly_cues(dt:float):
	if fly_car.visible and fly_move<0.:
		fly_gallery.position.y=move_toward(fly_gallery.position.y,-3.954,dt*9.785)
		fly_car.position.y=FLY_STAGE.y+.04-1.553*(1.-smoothstep(2.694,3.953,-fly_gallery.position.y))
	var active:=fly_cue in ["tell","incoming","back"]
	for j in 3:
		var lit:bool=active and fly_step==j
		var welcome:bool=active_pad==6 and not fly_car.visible and j==1
		var station:Array=fly_sockets[j]
		station[1].rotation.z=clock*(4.24 if lit else .592)
		fly_rings[j].visible=lit or welcome
		fly_rings[j].scale=Vector3.ONE*(.859+.117*sin(clock*9.81))
		fly_lanes[j].visible=lit
	for i in fly_chimes.size():
		var colour:=MINT if i<fly_ring else (GLOW if i==fly_ring else STEEL)
		fly_chimes[i].get_child(0).material_override=mat(colour,1.32 if i<=fly_ring else .123)
	fly_wire.visible=active and fly_step<0
	fly_danger.visible=fly_cue=="tell" and fly_step<0
	fly_ball.visible=active and fly_step>=0
	fly_ball.rotation.x=clock*7.944

func _fly_run(dt:float):
	fly_guard=maxf(0.,fly_guard-dt)
	fly_rest=maxf(0.,fly_rest-dt)
	if active_pad!=FLY_DECK or fly_ring==FLY_SCORE.size():
		_fly_cues(dt)
		return
	fly_age+=dt
	if fly_cue=="idle" or (fly_cue=="pause" and fly_age>.281) or (fly_cue=="miss" and fly_age>.792):
		fly_step=FLY_SCORE[fly_ring]
		fly_cue="tell"
		fly_age=0.
		if fly_step<0:
			fly_wire.position.z=-2.87
			sfx("ch5_metal_chain_shell")
		else:
			var lane:float=FLY_LANES[fly_step]
			fly_ball.position=V(lane,1.024,FLY_SOURCES+.141)
			motion(plush,"reach",.821,fly_ball.global_position)
			sfx("smallbell")
	if fly_cue=="tell":
		var duration:float=[1.347,.863,.961,.767,.641,.749,.534][fly_ring]
		if fly_age>duration+(.439 if safe else .0)+minf(.76,fly_resets*.193):
			fly_age=0.
			fly_speed=(4.15 if safe else 5.684)+fly_ring*.427
			fly_cue="incoming"
			sfx("rail" if fly_step<0 else "electric")
	elif fly_cue=="incoming":
		if fly_step<0:
			var old:=fly_wire.global_position.z
			fly_wire.position.z+=dt*(4.016 if safe else 5.79)
			var near:=fly_wire.global_position.z
			if old<=pos.z+.163 and near>=pos.z-.163 and pos.y<FLY_STAGE.y+.443:
				_fly_miss()
			elif fly_wire.position.z>2.827:
				if _over_fly(pos):_fly_pass()
				else:_fly_miss()
		else:
			fly_ball.position.z+=dt*fly_speed
			var gap:=pos-fly_ball.global_position
			var aligned:=absf(gap.x)<(.995 if safe else .856) and _over_fly(pos) and gap.y< -.206
			if aligned and fly_guard>0. and gap.z<1.429 and gap.z>-.315:
				fly_cue="back"
				ions.pulse(true)
				ribbon_cut(pos+Vector3.UP,Vector3.UP,1.51,.061,3.18,AZURE)
				fly_age=0.
				fly_guard=0.
				block_cd=maxf(block_cd,.093)
				nyamu.rotation.y=PI
				burst(fly_ball.global_position,MINT,1.427,true)
				spark(fly_ball.global_position,GLOW,13)
				act("guard",.281,true)
				sfx("lock")
			elif gap.z<-.316 or fly_ball.position.z>2.791:_fly_miss()
	elif fly_cue=="back":
		fly_ball.position.z-=dt*13.937
		if fly_ball.position.z<=FLY_SOURCES+.12:
			spark(fly_ball.global_position,MINT,14)
			_fly_pass()
	_fly_cues(dt)

func _over_fly(pt:Vector3)->bool:
	var local:=pt-FLY_STAGE
	return absf(local.x)<=FLY_HALF.x+.083 and absf(local.z)<=FLY_HALF.y+.064
func _over_tram(pt:Vector3)->bool:
	var local:=pt-fly_car.position
	return fly_car.visible and fly_gallery.position.y< -3.944 and Vector2(local.x,local.z).length()<=FLY_RADIUS
func _fly_view(dt:float,eye:Vector3,target:Vector3)->Array:
	if active_pad==6 and grounded:
		hud_line=BOOK.text("key.6.shuttle") if fly_ring==FLY_SCORE.size() else BOOK.text("6.hangar")
	if active_pad==FLY_DECK:
		if fly_ring==FLY_SCORE.size():
			var gap:=fly_car.position.x-pos.x
			hud_line=key(("left" if gap<0. else "right") if absf(gap)>.933 else "forward")+"   "+BOOK.text("key.6.shuttle")
		elif fly_cue=="miss":
			hud_line=BOOK.text("key.6.dodge") if fly_step<0 else BOOK.text("6.deflect_now")
		elif fly_step<0:hud_line=key("jump")+"   "+BOOK.text("key.6.dodge")
		elif fly_cue in ["tell","incoming"]:hud_line=key("lens")+"   "+BOOK.text("6.deflect_now")
	elif active_pad==FLY_CAR and fly_progress>.93:hud_line=BOOK.text("key.6.turret")
	var blending:=1.-smoothstep(3.508,6.83,absf(pos.x-FLY_STAGE.x))
	if pos.z>13.147 or pos.z<5.574:blending=0.
	if active_pad==FLY_CAR:blending=1.-smoothstep(.07,.87,fly_progress)
	fly_view=lerpf(fly_view,blending,1.-exp(-dt*5.09))
	if fly_view>.003:
		var center:=FLY_STAGE+Vector3.RIGHT*clampf((pos.x-FLY_STAGE.x)*.448,-1.36,2.08)
		eye=eye.lerp(center+V(0,6.66,5.601),fly_view)
		target=target.lerp(center+V(0,.26,-1.042),fly_view)
	return [eye,target]
