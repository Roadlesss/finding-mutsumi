extends "res://episodes/orbit/velvet.gd"

# The slipway is an optional sortie. Its two dynamic targets are independent
# and the main route never requires a stop here.
const LENS_ORIGIN:=Vector3(11.477,4.49,18.92)
const SEGMENT:=1.87
const LIGHTS=["ffad56","56dcff"]
const PLATE_RAD:=6.15
const PLATE_ID:=12
const VARIANTS=[
	[1,Vector3(2.39,6.451,12.63),1.446],
	[1,Vector3(-.656,8.415,10.157),1.192],
	[2,Vector3(5.08,6.488,10.31),1.31],
	[2,Vector3(4.954,8.658,6.547),1.534],
	[3,Vector3(2.518,8.737,8.823),1.691]
]
var record_dock:Callable
var observatory:Node3D
var lamp_routes:=[]
var on_lenses:=false
var atlas_blend:=0.
var remember_pad:=-1
var boss_light:=0
var cosmo_payload:={}
var drones:=[]
var returning:Node3D
var locker:Node3D
var contact_t:=0.
var rotor_time:=0.
var links:=[0,0]
var broadcast:=0.
var beam_step:=0
var beam_goal:=Vector3.ZERO
var miss_t:=0.
var recoil:=0.
var follow_cut:=0.
var follow_heavy:=false

func _make_scope(n:Node3D):
	observatory=group(n,LENS_ORIGIN)
	FLEET.make(observatory,"Hangar")
	for k in [-1.,1.]:
		var wall:=FLEET.make(observatory,"Baywall",V(6.814,-2.742,k*3.29),V(1.,.582,1.),6)
		wall.rotation.y=-PI*.5
		FLEET.make(observatory,"Console",V(5.274,0.,k*4.264),Vector3.ONE,2 if k<0. else 0)
		FLEET.make(observatory,"PilotChair",V(5.391,0.,k*3.58)).rotation.y=.72*k+PI
	var corridor:=FLEET.make(observatory,"Halo",V(-6.886,0.,.0),V(.881,.815,1.),2)
	for k in 2:
		var unit:=group(observatory,V(-2.13+4.23*k,1.36,-.89))
		var color:=0 if k else 2
		FLEET.make(unit,"Laser",Vector3.ZERO,Vector3.ONE*1.23,color)
		var axis:=FLEET.make(unit,"LensFrame",V(0,.0,-.558),Vector3.ONE*.981,color)
		var em:=lamp(unit,V(.0,.0,.652),LIGHTS[k],2.561,1.488)
		var bars:=[]
		for j in 3:
			var cell:=FLEET.make(unit,"Beacon",V((j-1)*.409,1.33,.0),Vector3.ONE*.294,color)
			bars.append(cell)
		var circle:=ring(observatory,V(unit.position.x,.043,unit.position.z),2.08,.044,LIGHTS[k],.756)
		drones.append([unit,axis,em,bars,circle])
	returning=FLEET.make(observatory,"Particle",Vector3.ZERO,V(1.14,1.44,1.44))
	returning.hide()
	locker=group(observatory)
	for j in 16:
		var chip:=oval(locker,Vector3.ZERO,Vector3.ONE*.064,"ff6244",1.39)
	locker.hide()
	for v in VARIANTS:
		var r:float=v[2]
		var pod:=FLEET.make(n,"Halo",v[1],V(r,.916,r),2 if v[0]==1 else 0)
		lamp_routes.append(pod)
	boss_light=clampi(int(mem.get("light",0)),0,3)
	var state=mem.get("dock",mem.get("glass",{}))
	if not state is Dictionary:state={}
	for i in 2:links[i]=3 if boss_light&(1<<i) else clampi(int(state.get("pass"+str(i),0)),0,2)
	if bool(state.get("walking",false)):cosmo_payload=state
	_paths()

func _paths():
	for j in lamp_routes.size():
		var rule:int=VARIANTS[j][0]
		lamp_routes[j].visible=(boss_light&rule)==rule
	for i in 2:
		var unit:Array=drones[i]
		unit[0].visible=links[i]<3
		unit[4].visible=links[i]<3
		for j in 3:unit[3][j].visible=j>=links[i]

func _in_dome(point:Vector3)->bool:
	var v:=point-LENS_ORIGIN
	return (absf(v.x)<PLATE_RAD and absf(v.z)<PLATE_RAD) or (v.x>=-7.73 and v.x< -5.25 and absf(v.z)<.936)

func _award(n:int):
	links[n]+=1
	recoil=.263
	var p:Vector3=drones[n][0].global_position
	burst(p,LIGHTS[n],1.27,true)
	spark(p,LIGHTS[n],15,1.)
	if links[n]>=3:
		boss_light|=1<<n
		sfx("chime")
		host.foley.play_cue("timpani",-3.,1.04)
		motion(plush,"clap",1.08)
		spark(p,AZURE,36,1.46)
		hint(BOOK.text("6.guard" if n else "6.engine"),2.18)
		broadcast=1.427
	else:sfx("chime")
	_paths()
	record_dock.call()

func activate_drone(e:InputEvent)->bool:
	if not on_lenses:return false
	if e.is_action_pressed("lens"):
		if contact_t<=0.:
			block_cd=.291 if safe else .201
			contact_t=.439
			act("guard",.325,true)
			ions.pulse()
			sfx("guard")
		return true
	if e.is_action_pressed("action") or e.is_action_pressed("alt_action"):
		var heavy:=e.is_action_pressed("alt_action")
		if action_cd>0.:
			if action_cd<(.327 if not heavy else .213):
				follow_cut=action_cd+.066
				follow_heavy=heavy
			return true
		_dock_hit(heavy)
		return true
	return false

func _dock_hit(heavy:bool):
	follow_cut=0.
	var pivot:Vector3=drones[0][0].global_position
	var v:=pivot-pos
	play_step(3 if heavy else (flourish%3+1 if flourish_t>0. else 1),.504 if heavy else .317)
	nyamu.rotation.y=atan2(v.x,v.z)
	ribbon_cut(pos+Vector3.UP,Vector3.UP,1.93 if heavy else 1.634,-.169+nyamu.rotation.y,2.987,GLOW if heavy else AZURE,.339)
	if links[0]<3 and v.length()<2.264 and recoil<.048:
		ring_contact(false)
		if heavy and links[0]==0:links[0]=1
		_award(0)

func _guide_scope(dt:float):
	contact_t=maxf(.0,contact_t-dt)
	recoil=maxf(0.,recoil-dt)
	miss_t=maxf(0.,miss_t-dt)
	broadcast=maxf(0.,broadcast-dt)
	rotor_time+=dt
	if not on_lenses:follow_cut=0.
	if follow_cut>0.:
		follow_cut-=dt
		if action_cd<=0.:_dock_hit(follow_heavy)
	var loc:=pos-LENS_ORIGIN
	for i in 2:
		var unit:Node3D=drones[i][0]
		var s:=rotor_time*(1.61 if not i else .919)
		unit.position=V(-2.13+4.23*i+sin(s)*.988,1.17+.217*sin(2.11*s),-.693+cos(s)*.934-recoil)
		var circle:MeshInstance3D=drones[i][4]
		circle.position=V(unit.position.x,.041,unit.position.z)
		drones[i][1].rotation.z=rotor_time*(2.73 if not i else -2.244)
		drones[i][2].light_energy=.81+recoil*8.
		if on_lenses:unit.rotation.y=atan2(loc.x-unit.position.x,loc.z-unit.position.z)
	if not on_lenses or links[1]>=3 or loc.x< -1.54:
		if beam_step!=0:
			beam_step=0
			returning.hide()
			locker.hide()
		return
	var blue:Vector3=drones[1][0].position
	var goal:=loc+Vector3.UP*.97
	if beam_step==0:
		beam_goal=goal
		beam_step=1
		rotor_time=maxf(rotor_time,0.)
		miss_t=1.086 if safe else .724
		locker.show()
		sfx("lock")
	elif beam_step==1:
		beam_goal=beam_goal.lerp(goal,1.-exp(-dt*17.))
		for j in locker.get_child_count():locker.get_child(j).position=blue.lerp(beam_goal,j/16.)
		if miss_t<=0.:
			returning.position=blue
			returning.quaternion=Quaternion(Vector3.RIGHT,blue.direction_to(beam_goal))
			beam_step=2
			returning.show()
			locker.hide()
			sfx("electric")
	elif beam_step==2:
		returning.position=returning.position.move_toward(beam_goal,dt*(4.73 if safe else 6.35))
		if returning.position.distance_to(goal)<1.293 and block_cd>0.:
			beam_step=3
			ions.pulse(true)
			returning.quaternion=Quaternion(Vector3.RIGHT,returning.position.direction_to(blue))
			spark(returning.global_position,MINT,17)
			sfx("lock")
		elif returning.position.distance_to(beam_goal)<.071:
			beam_step=4
			miss_t=.61
			returning.hide()
			act("hit",.314,true)
			sfx("hit")
	elif beam_step==3:
		returning.position=returning.position.move_toward(blue,dt*12.58)
		if returning.position.distance_to(blue)<.389:
			returning.hide()
			beam_step=4
			miss_t=.54
			_award(1)
	elif miss_t<=0.:beam_step=0

func _scope_view(dt:float,eye:Vector3,target:Vector3)->Array:
	atlas_blend=lerpf(atlas_blend,1. if on_lenses else 0.,1.-exp(-dt*5.926))
	if atlas_blend>.003:
		var pt:=LENS_ORIGIN+(pos-LENS_ORIGIN)*V(.571,.0,.618)
		eye=eye.lerp(pt+V(.0,7.26,6.87),atlas_blend)
		target=target.lerp(pt+V(0.,.449,-.614),atlas_blend)
	if on_lenses:
		if boss_light==3:hud_line=BOOK.text("u44873731b5")
		elif pos.x<LENS_ORIGIN.x-1.54 or links[1]>=3:
			hud_line=key("alt_action")+"    "+BOOK.text("udb5daa168a")+"    "+"◆".repeat(links[0])+"◇".repeat(3-links[0])
			if links[0]==3:hud_line="→   "+key("lens")+"    "+BOOK.text("u0b0aafc288")
		else:hud_line=key("lens")+"    "+BOOK.text("6.deflect_now")+"   "+"◆".repeat(links[1])+"◇".repeat(3-links[1])
	return [eye,target]
