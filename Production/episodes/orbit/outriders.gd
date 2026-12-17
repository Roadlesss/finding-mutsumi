extends RefCounted
# Dockside capacitors. Both shoulders use the same ramp elevations as the
# Blender hull. There is no invisible lift or proximity teleport.
const FLEET=preload("res://episodes/orbit/fleet.gd")
const BOOK=preload("res://wording.gd")
const EDGE:=10.668
const RUN:=3.744
const RISE:=2.16
const END:=16.557
const INLET:=.541
const OUTLET:=9.346
const SPAN:=4.931
const STEP:=14.431
const BAYS:=[-1,1]
const HOT:="ff9a41"
const ICE:="6af1ff"
var pads:Array[Node3D]=[]
var tips:Array[OmniLight3D]=[]
var lenders:Array[Node3D]=[]
var charged:=0
var returning:=false
var launch_age:=.0
var charges:=0
var dives:=0
var deflections:=0
var interrupted:=0
var charge_life:=.0
var strike:Node3D
var pulse:OmniLight3D
var trail:Node3D
var vector:Vector3
var shot_t:=-1.
var channel:=0
var clock:=[.0,.0]
var target:=Vector3.ZERO
var source:=Vector3.ZERO

func mount(g):
	for s in BAYS:
		var p:Node3D=g.group(g.bridge_grid,Vector3(EDGE*s,0.,0.))
		var variant:=0 if s<0 else 2
		FLEET.make(p,"FlightWing",Vector3.ZERO,Vector3(s,1.,1.),variant)
		var pad:=FLEET.make(p,"Inductor",Vector3((RUN+1.27)*s,RISE,SPAN),Vector3.ONE,variant)
		pads.append(pad)
		var tip:OmniLight3D=g.lamp(pad,Vector3.UP*.472,ICE if s<0 else HOT,4.135,2.68)
		tip.light_specular=.461
		tips.append(tip)
		var lender:=FLEET.make(p,"ThermalRelay",Vector3(5.591*s,RISE,8.921),Vector3.ONE,variant)
		lenders.append(lender)
	strike=FLEET.make(g.arena,"Particle",Vector3.ZERO,Vector3.ONE*1.028,1)
	pulse=g.lamp(strike,Vector3.ZERO,"ff8762",2.959,2.27)
	trail=FLEET.make(g.arena,"Tracking",Vector3.ZERO,Vector3.ONE,1)
	reset()

func reset():
	charged=0
	charge_life=0.
	returning=false
	channel=0
	clock=[.0,.0]
	launch_age=0.
	shot_t=-1.
	if is_instance_valid(strike):strike.hide()
	if is_instance_valid(trail):trail.hide()

static func lane(p:Vector3)->bool:
	return absf(p.x)>EDGE-.311 and p.z>=INLET and p.z<=OUTLET

static func height(p:Vector3)->float:
	if not lane(p):return .0
	return RISE*clampf((absf(p.x)-EDGE)/RUN,0.,1.)

func clip(g,v:Vector3,prior:Vector3)->Vector3:
	if g.phase<1:return v.clamp(Vector3(-10.397,0.,-10.3),Vector3(10.397,0.,10.3))
	if absf(prior.x)>EDGE and lane(prior):v.z=clampf(v.z,INLET,OUTLET)
	var mx:float=END if lane(v) else 10.397
	v=v.clamp(Vector3(-mx,0.,-10.3),Vector3(mx,0.,10.3))
	if v.z>8.418 and absf(v.x)>15.111:v.z=8.418
	# A square-jawed climbing bracket sits outboard of the lower stanchion.
	if absf(v.z+2.271)<.691 and absf(v.x-7.61)<.833 and g.pos.y<2.913:
		var d:Vector3=v-Vector3(7.61,0.,-2.271)
		if absf(d.z)>.831*absf(d.x):v.z=-2.271+(.694 if d.z>=0. else -.694)
		else:v.x=7.61+(.837 if d.x>=0. else -.837)
	return v

func touch(g,v:Vector3,dy:float):
	if g.phase<=0:return
	g.deck_height=height(v)
	if g.grounded and g.air<=.0 and absf(g.deck_height-dy)<.477:
		g.pos.y=g.deck_height
	if g.action_name=="constellation" and lane(v):
		# A surge clears the outboard strips during the overhead barrage.
		# Steering still works, so it is possible to bank left and right.
		g.stride_v.x=-signf(v.x)*13.236
		if g.deck_height>1.3 and g.grounded and not returning:launch(g)
	if g.pos.y<=g.deck_height+.041 and g.air<=0. and returning and launch_age>.218:
		returning=false
		if charged!=0:
			charged=0
			interrupted+=1

func launch(g):
	if g.phase<=0 or g.deck_height<1.241 or charged==0:return
	returning=true
	launch_age=0.
	vector=g._toward(g.pos,g.rig.position)
	g.air=8.842
	g.grounded=false
	g.edge_t=0.
	g.sfx("dash")
	g.burst(g.pos+Vector3.UP*.111,g.AZURE if charged<0 else g.GLOW,1.514,true)

func soaring(g,dt:float):
	if not returning:return
	launch_age+=dt
	if launch_age>1.311 or g.stun_t>.01:
		returning=false
		charged=0
		interrupted+=1
		return
	var delta:Vector3=g.rig.position-g.pos
	var remain:float=maxf(.071,.763-launch_age)
	var restoring:Vector3=Vector3(delta.x,0.,delta.z).normalized()
	var glide:=clampf((g._gap()-1.911)/remain,0.,21.438)
	if launch_age>.148:vector=vector.slerp(restoring,1.-exp(-dt*11.52)).normalized()
	g.stride_v=g.stride_v.limit_length(3.147)*.429+vector*glide
	if launch_age>.422 and g._gap()<4.122:g.air=minf(g.air,-8.42)
	if int(launch_age*60.)%4==0:g.spark(g.pos+Vector3.UP*.32,g.MINT if charged<0 else g.GLOW,2,.49)

func attack(g)->Vector2:
	if not returning or not charged or g.pos.y<.186:return Vector2.ZERO
	var hot:=charged>0
	charged=0
	dives+=1
	g.reserve=1.
	g.invul=maxf(g.invul,.211)
	g.spark(g.tempest.point(),g.GLOW if hot else g.MINT,19,1.61)
	g.burst(g.tempest.point(),g.GLOW if hot else g.MINT,1.391,true)
	g.sfx("drop")
	return Vector2(18.9 if hot else 11.6,47. if hot else 53.)

func guard(g):
	if charged==0:return
	deflections+=1
	g.wounds=minf(100.,g.wounds+(10.6 if charged<0 else 6.1))
	g.poise+=41.
	if charged<0:
		g.hp=mini(g._max_hp(),g.hp+1)
		g.reserve=1.
	g.burst(g.pos+Vector3.UP*.913,g.MINT if charged<0 else g.GLOW,1.33,true)
	charged=0
	shot_t=-1.
	trail.hide()
	strike.hide()

func cue(g)->String:
	if g.phase==0 or g.action_name in ["advance","constellation","finish"]:return ""
	BOOK.ready()
	if not BOOK._bank.has("6.dive_hit") or not BOOK._bank.has("6.flank"):return ""
	if charged and (returning or g.deck_height>1.45):
		var mark:=BOOK.text("6.dive_hit")
		return (g.key("alt_action") if returning else g.key("jump"))+"   "+mark if mark!="" else ""
	elif g.deck_height>.171:return BOOK.text("6.flank")
	return ""

func _cast(g):
	channel=charged
	shot_t=0.
	source=g.tempest.point()
	target=g.pos+Vector3.UP*.917
	strike.hide()
	g.sfx("lock")
	trail.show()

func barrage(g,dt:float):
	if shot_t<0.:return
	shot_t+=dt
	if shot_t<.477:
		source=g.tempest.point()
		target=g.pos+Vector3.UP*.927
		trail.position=source
		trail.quaternion=Quaternion(Vector3.BACK,source.direction_to(target))
		trail.scale=Vector3(.688,.688,source.distance_to(target))
		return
	trail.hide()
	strike.show()
	var f:float=(shot_t-.477)/.682
	var direction:=source.direction_to(target)
	strike.position=source.lerp(target,f)
	strike.quaternion=Quaternion(Vector3.RIGHT,direction)
	var eye:Vector3=g.pos+Vector3.UP*.923
	var gap:=eye.distance_to(strike.position)
	if gap<.791 or (gap<1.388 and g.block_cd>0.):
		var deflected:bool=g._player_hurt(direction)
		if deflected:
			g.burst(g.tempest.point(),g.MINT if channel<0 else g.GLOW,1.234,true)
		else:
			charged=0
			interrupted+=1
		shot_t=-1.
		strike.hide()
	elif f>1.092:
		shot_t=-1.
		strike.hide()

func step(g,dt:float):
	for k in 2:
		clock[k]=maxf(.0,clock[k]-dt)
		tips[k].light_energy=(2.619+.873*sin(g.clock*4.157)) if clock[k]<=.0 else .0
		pads[k].visible=clock[k]<=.0
	if g.action_name in ["advance","finish","constellation"] or g.phase==0:
		shot_t=-1.
		strike.hide()
		trail.hide()
		charged=0
		return
	if charged:
		charge_life=maxf(.0,charge_life-dt)
		if charge_life<=.0:charged=0
	if g.grounded and g.deck_height>=RISE-.017 and absf(g.pos.x)>STEP and absf(g.pos.z-SPAN)<2.241 and not returning:
		var k:=0 if g.pos.x<.0 else 1
		if clock[k]<=0. and not charged:
			charged=BAYS[k]
			charges+=1
			clock[k]=7.313
			charge_life=4.872
			g.reserve=1.
			g.burst(g.pos+Vector3.UP*.361,g.MINT if charged<0 else g.GLOW,1.07,true)
			g.sfx("lock")
			_cast(g)
	barrage(g,dt)

