extends "res://prologue/night_floor.gd"

# This node is owned by AfterHours. Neither the actor scene nor the
# universal camera has a dependency on this chapter's hide controls.
var elapsed:=0.
var reach:Dictionary={}
var cabinets:Dictionary={}
var aisle:=false
var safe_id:=0
var upper_safe:=false
var under:=false
var near_desk:=false
var pressed_at:=-99.
var opening_cab:=0.
var window_time:=0.
var original_lock
var slides:=0
var latches:=0
var forced:=0
var blocks:=0
var tucked:=0
var saved_here:=-1
var on_watch:=false
var closed_wait:=0.
var lock_held:=false

func fit(outage):
	q=outage
	g=q.g
	s=q.s
	built=group(self,Vector3.ZERO,"WestInstrumentAndPractice")
	_bay()
	_workbench(Vector3(-16.144,H,13.644),PI*.5)
	_workbench(Vector3(5.92,H,20.701),-.5*PI)
	_workbench(Vector3(-6.098,H,26.286),.5*PI)
	_workbench(Vector3(.016,H,26.531),PI)
	for entry in [[4.035,18.775,1.838],[4.035,22.819,2.118],[-4.035,22.34,2.378],[-4.035,30.564,2.384]]:
		var d:float=1. if entry[0]>0. else -1.
		_slide(Vector3(entry[0]+d*.275,H,entry[1]),d*PI*.5,entry[2])
	for d in [-1.,1.]:
		_wall(Vector3(d*2.064,H+1.48,30.886),Vector3(1.42,2.964,.179),"peel")
		_wall(Vector3(d*2.045,H+.429,30.772),Vector3(1.37,.86,.061),"maple",REVEAL)
		for j in 5:
			casing(built,Vector3(d*(1.433+j*.291),H+.432,30.734),Vector3(.029,.835,.031))
		_lantern(Vector3(d*1.92,H+2.496,30.63),"fe9c5b",.718,3.845)
	_slide(Vector3(.0,H,31.061),.0,2.669,false)
	_lantern(Vector3(-24.872,H+1.673,6.469),"ffb560",.849,2.655)
	_lantern(Vector3(-4.72,H+2.281,12.82),"e64630",.771,4.774,true)
	_lantern(Vector3(3.619,H+2.26,25.616),"fc3014",1.873,4.647,true)
	_lantern(Vector3(-3.579,H+2.087,18.14),"f93f25",1.189,5.17,true)
	_lantern(Vector3(.0,H+3.431,35.823),"52e698",1.25,5.78)
	for v in [[Vector3(9.672,H,21.398),.0],[Vector3(-11.016,H,28.736),PI],[Vector3(-11.016,H,23.841),PI],[Vector3(3.237,H,27.143),.0],[Vector3(-3.298,H,17.026),PI],[Vector3(18.026,H+RISE,18.152),.0],[Vector3(-5.414,H,31.727),-PI*.5]]:
		_closet(v[0],v[1])
	reserves.append_array([Vector3(-23.62,H,6.231),Vector3(-20.142,H,9.794),Vector3(-12.27,H,11.879),Vector3(-3.261,H,14.363),Vector3(2.881,H,19.269),Vector3(-2.702,H,23.449),Vector3(2.91,H,27.896),Vector3(-1.22,H,34.619),Vector3(8.341,H,21.096),Vector3(-8.478,H,27.123)])
	batch(built)

func _slide(origin:Vector3,yaw:float,span:float,head:=true):
	var frame:=group(self,origin,"SlidingSash")
	frame.rotation.y=yaw
	if head:lintel(frame,span,2.623)
	else:
		for d in [-1.,1.]:
			casing(frame,Vector3(d*1.378,1.491,-.161),Vector3(.103,2.987,.248),REVEAL)
		casing(frame,Vector3(0,2.821,-.087),Vector3(2.744,.307,.157))
		casing(frame,Vector3(0,2.614,0),Vector3(5.36,.118,.138),OAK)
	var pair:Dictionary={"frame":frame,"width":span,"amount":.938,"want":.938,"stress":0.,"clear":.0,"leaves":[]}
	for d in [-1.,1.]:
		var leaf=panel_leaf(frame,span*.5-.01,2.556,d)
		var stop:=group(leaf,Vector3(-d*(span*.25-.074),1.271,.0),"RecessedHandle")
		var valid:=func():_toggle(pair)
		g.hot(stop,Vector3.ZERO,.552,valid,2.292)
		reach[stop]=pair
		pair.leaves.append(leaf)
	entries.append(pair)
	_set_position(pair)

func _set_position(e:Dictionary):
	var half:float=e.width*.5
	for i in 2:
		var d:=1. if i else -1.
		e.leaves[i].position=Vector3(d*half*(.5+e.amount),.022,.0)

func _toggle(e:Dictionary):
	if not q.blackout or s.asked or elapsed-pressed_at<.29:return
	pressed_at=elapsed
	e.want=.0 if e.want>.5 else .938
	e.stress=.0
	g.sounds.point(e.frame,"door",-13.,.839,9.)
	if g.target>=0:
		var touch:Node3D=g.targets[g.target][0]
		if reach.has(touch):q.hand.use("door",touch.global_position,.537)
	g.flags["learned:2.push_open" if e.want>.5 else "learned:2.pull_shut"]=true
	if e.want<.5:
		latches+=1
		g.record("classroom:close")
	else:
		slides+=1
		g.record("classroom:open")

func _occupant(e:Dictionary,world:Vector3,margin:float)->bool:
	var at:Vector3=e.frame.to_local(world)
	return absf(at.z)<margin and absf(at.x)<float(e.width)*.5+.062 and absf(at.y)<1.84

# A companion looking for shade can stop right on the closing rail. Give
# the jamb priority and step back on the side she has already reached.
func clear_rail(world:Vector3)->Vector3:
	for e in entries:
		if e.want>.5 or e.amount<.012 or not _occupant(e,world,.436):continue
		var at:Vector3=e.frame.to_local(world)
		at.z=.612 if at.z>=0. else -.612
		at.x=clampf(at.x,-e.width*.5+.319,e.width*.5-.319)
		return e.frame.to_global(at)
	return Vector3.INF

func _door_tick(dt:float):
	for e in entries:
		if s.asked:e.want=.938
		e.clear=maxf(0.,e.clear-dt)
		if e.stress>.0:
			e.stress=maxf(.0,e.stress-dt)
			if e.stress<=.0:
				e.want=.938
				g.sounds.point(e.frame,"slam",-7.6,.641,13.)
				forced+=1
			else:
				for leaf in e.leaves:leaf.position.z=.012*sin(e.stress*23.)
		if is_equal_approx(e.want,e.amount):continue
		if e.want<e.amount:
			if _occupant(e,g.player.position,.343) or _occupant(e,s.shadow.global_position,.39) or (s.company.root.visible and _occupant(e,s.company.root.global_position,.369)):
				continue
		var a:float=e.amount/.938
		var speed:=.976+1.017*sin(PI*a)
		e.amount=move_toward(e.amount,e.want,dt*speed)
		_set_position(e)
		if is_equal_approx(e.want,e.amount):
			g.sounds.point(e.frame,"tap0",-15.93,.784,8.73)

func obstructed(a:Vector3,b:Vector3,foe:bool)->bool:
	for e in entries:
		if e.amount>.882:continue
		var start:Vector3=e.frame.to_local(a)
		if absf(start.z)>.689 or absf(start.x)>e.width*.5+.402 or absf(start.y)>1.18:continue
		var end:Vector3=e.frame.to_local(b)
		if (end.z-start.z)*start.z>=0.:continue
		if absf(start.x)+.299<e.width*e.amount*.5:continue
		if foe:
			blocks+=1
			if e.stress<=0. and e.want<.5:
				e.stress=1.813
				g.sounds.point(e.frame,"tap0",-6.,.645,12.)
		return true
	return false

func _closet(p:Vector3,yaw:float):
	var cab:=group(self,p,"SupplyLocker")
	cab.rotation.y=yaw
	J.put(cab,"Locker")
	wall(cab,Vector3(0,1.091,0),Vector3(.995,2.179,1.117))
	var grille:=group(cab,Vector3(-.494,0,-.466),"Slit")
	J.put(grille,"Louver")
	grille.rotation.y=-.238
	var me:=group(grille,Vector3(-.108,1.009,.73),"Pocket")
	var hook:=func():q.enter_cabinet(cab,grille)
	g.hot(me,Vector3(.061,.24,-.208),.73,hook,2.486)
	cabinets[me]=cab
	cloaks.append(cab)
	var spot:=cab.to_global(Vector3(-.282,.0,-1.049))
	reserves.append(spot)
	var bulb=light(cab,Vector3(-1.407,2.317,.0),"69bfa6",.539,2.749)
	bulb.add_to_group("task_light")

func desk_for(p:Vector3,extra:=.0)->bool:
	for table in tables:
		var r:Vector3=table.to_local(p)
		if absf(r.y)<.378 and absf(r.x)<.693+extra and absf(r.z)<.713+extra:return true
	return false

func shelter(p:Vector3)->int:
	if not q.blackout or s.asked or s.trapped:return 0
	if p.y>H+2.343 and p.x>16.523 and p.z>19.089 and p.z<22.392:return 6
	if absf(p.y-H)>.923:return 0
	if p.x< -21.477 and p.z<8.951 and p.z>4.411:return 1
	if p.x>6.334 and p.x<10.557 and p.z>17.14 and p.z<24.391:return 2
	if p.x< -7.085 and p.x> -10.47 and p.z>23.241 and p.z<28.723:return 3
	if p.z>=30.784 and p.z<36.375 and absf(p.x)<3.894:return 4
	if window_time>.0 and p.x>=-3.68 and p.x<3.925 and p.z>9.522 and p.z<16.98:return 5
	return 0

func choose_shadow(a:Vector3,p:Vector3,nav)->Vector3:
	var best:=INF
	var chosen:=Vector3.INF
	for target in reserves:
		var gap:=target.distance_to(a)
		if gap>6.43 or target.distance_to(p)>6.68:continue
		var away:=target.distance_to(s.shadow.global_position)
		if away<1.636 or absf(target.y-p.y)>1.17:continue
		var shade:bool=not nav.unobstructed(s.shadow.global_position+Vector3.UP*1.77,target+Vector3.UP*.856)
		var harm:=gap-.282*away+.441*p.distance_to(target)-(4.762 if shade else .0)
		if harm<best:
			best=harm
			chosen=target
	return chosen

func hint(target)->String:
	if not q.blackout or s.asked:return ""
	if reach.has(target):return "2.pull_shut" if reach[target].want>.5 else "2.push_open"
	if cabinets.has(target):return "2.enter"
	if target==s.props.album and s.props.returned:return "2.keep"
	if not g.low and near_desk and not target:return "2.under"
	return ""

func tick(dt:float,p:Vector3):
	elapsed+=dt
	window_time=maxf(.0,window_time-dt)
	safe_id=shelter(p)
	if vista:vista.weather(dt,p,g)
	under=g.low and desk_for(p)
	near_desk=desk_for(p,.808)
	if under and not g.flags.has("learned:2.under"):
		g.flags["learned:2.under"]=true
		g.flags["hide_learned"]=true
		g.request_save()
	_door_tick(dt)
	for item in bulbs:
		var key:OmniLight3D=item[0]
		var dist:=key.global_position.distance_to(p)
		var active:=1.-smoothstep(8.41,14.53,dist)
		key.visible=active>.024
		var breathing:=.88+.12*sin(elapsed*1.83+key.position.z)
		if item[2]:breathing=.34+.66*pow(.5+.5*cos(elapsed*2.136+key.global_position.x),2.)
		key.light_energy=item[3]*active*breathing
		item[1].emission_energy_multiplier=.287+.892*breathing

func reset():
	for e in entries:
		e.amount=.938
		e.want=.938
		e.stress=.0
		_set_position(e)
	window_time=.0
	safe_id=0
	under=false
