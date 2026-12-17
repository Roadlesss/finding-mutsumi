extends "res://episodes/rail/motors.gd"
# The only passage to the next carriage is the physical door. Optional
# goods are inspected only when selected and never block that door.
var jump_queue:=0.
var hop_speed:=0.
var hop:=0.
var gait:=0.
var lower:=0.
var elapsed_walk:=0.
var crane:Node3D
var crane_claw:Node3D
var crane_line:Node3D
var crane_arms:=[]
var crane_lip:Node3D
var chute_light:OmniLight3D
var prizes:=[]
var prize_at:=[]
var prize_names:=["spring","shuttle","rivet"]
var grab_age:=-1.
var grab_x:=0.
var grab_idx:=-1
var cleared:=0
var received:=0
var won:=""
var crane_used:=false
var film_tick:=0.
var panorama_seen:=0
var meet_seen:=false
var paid_out:=false
var rail_lights:=[]
var lamp_slot:=0
var last_rail:=-1
var rail_anim:=0.
var reduced:=false
var guide:Node3D
var passenger:Node3D
var roofs:=false
var person_walk:=false
var companion_target:=Vector3.INF
var companion_wait:=0.
var walk_start:Vector3
var rail_pulse:=0.

func air_step(dt:float):
	if jump_queue>0. and hop<=.0001 and hop_speed<=.0:
		# Take-off owns the standing capsule this physics step, even if the
		# player keeps the crouch button down until landing.
		lower=0.
		hop_speed=5.11
		jump_queue=0.
		sfx("dash")
	jump_queue=maxf(0.,jump_queue-dt)
	hop_speed-=dt*20.1
	hop=maxf(0.,hop+hop_speed*dt)
	if hop==0.:
		if hop_speed< -3.4:sfx("drop")
		hop_speed=0.

func _blocked(p:Vector3)->bool:
	# Only the footprint of each furnishing, with a small capsule allowance.
	# In particular the handrail recess is accessible from both directions.
	var a:=absf(p.x)
	var z:=p.z
	if z< -4.94 or z>4.96:return a>.504
	if ambient_car==2 and p.x< -2.052:return loggia.test(p)
	if ambient_car!=2 and absf(z)<.69 and p.x< -1.773:return true
	if (cleared&(1<<ambient_car)) and not (received&(1<<ambient_car)):
		if p.x> .86 and z> -4.053 and z< -2.689:return true
	if ambient_car==0:
		if p.x>1.078 and absf(z-.036)<.786:return true
		if a>1.011 and (z< -3.44 and p.x<0. or z>3.39):return true
		for side in [-1.,1.]:
			if Vector2(p.x-1.737*side,z+1.937).length_squared()<.7921:return true
		if Vector2(p.x-1.737,z-1.937).length_squared()<.7921:return true
	elif ambient_car==1:
		if p.x>1.078 and (absf(z)<.678 or absf(z+1.969)<.819 or absf(z-2.227)<.819 or absf(z-4.098)<.822):return true
		if p.x< -1.023 and (absf(z-2.255)<.874 or absf(z-4.098)<.835 or absf(z+2.017)<.942 or z< -3.54):return true
	elif ambient_car==2:
		if a>1.082 and absf(absf(z)-3.127)<.757:return true
		if Vector2(a-1.693,absf(z)-1.639).length_squared()<.7569:return true
		if p.x>1.139 and absf(z-.693)<.639:return true
	else:
		if a>1.018 and absf(z-2.975)<.776:return true
		if absf(z+4.867)<.42 and a<.54:return true
	return false

func _slide(p:Vector3,q:Vector3)->Vector3:
	var stepped:=p
	var diff:=q-p
	var count:=maxi(1,ceili(diff.length()/.124))
	for k in count:
		var nx:=stepped+Vector3.RIGHT*diff.x/count
		if not _blocked(nx):stepped=nx
		var nz:=stepped+Vector3.BACK*diff.z/count
		if not _blocked(nz):stepped=nz
	return stepped

func promenading(dt:float,lo:float,hi:float,width:float):
	air_step(dt)
	var low:=Input.is_action_pressed("crouch") and hop<=.0001 and hop_speed<=.0
	lower=move_toward(lower,1. if low else 0.,dt*6.4)
	var delta:=walk(dt,1.63 if low else 3.13)
	var next:=pos+delta
	var bound:=width
	if hi>10.:bound=1.886
	var left_bound:float=-5.12 if not roofs and hi<10. and ambient_car==2 else -bound
	next.x=clampf(next.x,left_bound,bound)
	next.z=clampf(next.z,lo,hi)
	var actors:=[umi]
	if hi>10.:actors.append(pilot)
	if roofs:actors.append(cat)
	for person in actors:
		if not person.is_visible_in_tree():continue
		var p:Vector3=person.global_position
		var diff:=Vector2(next.x-p.x,next.z-p.z)
		if diff.length()<.504:
			var shun:=diff.normalized()*.504
			next.x=clampf(p.x+shun.x,left_bound,bound)
			next.z=clampf(p.z+shun.y,lo,hi)
	if roofs and hi<10.:
		var block:=Rect2(-2.243,2.986,2.144,1.065)
		if block.has_point(Vector2(next.x,pos.z)):next.x=pos.x
		if block.has_point(Vector2(next.x,next.z)):next.z=pos.z
		if next.z>4.036 and next.x< -1.055:next.x=-1.055
	elif hi<10.:next=_slide(pos,next)
	else:next=hatch.avoid(next)
	var displacement:=pos.distance_to(next)
	if hop<.009 and displacement>.0001:
		gait+=displacement*5.04
		elapsed_walk+=displacement
		if elapsed_walk>.887:
			elapsed_walk=0.
			sfx("drop")
	pos=next
	var bob:=0. if reduced else minf(displacement*43.,1.)*.0225*sin(gait)
	var rise:=.0 if reduced else .007*sin(clock*3.4)
	cam.position=pos+V(0,1.53-.591*lower+hop+bob+rise,0)
	cam.rotation=V(pitch,yaw,0. if reduced else .007*sin(clock*2.871)+bob*.17)
	cam.fov=lerpf(cam.fov,43. if lens else (70. if Input.is_action_pressed("sprint") else 64.),1.-exp(-dt*10.3))

func build_crane():
	crane=group(cabins[1][0],V(-1.785,.012,-2.017))
	crane.rotation.y=PI*.5
	EXPRESS.dress(self,crane,"Locker",[Transform3D.IDENTITY],0)
	for side in [-1.,1.]:
		var sidepane:=QuadMesh.new()
		sidepane.size=Vector2(.689,1.037)
		var sidewall:=mesh(crane,sidepane,V(.58*side,1.279,0),Vector3.ONE,"f1d8c319")
		sidewall.rotation.y=side*PI*.5
	var pane:=QuadMesh.new()
	pane.size=Vector2(1.157,1.036)
	var coat:=ShaderMaterial.new()
	coat.shader=GALLERY.PANE
	var glass:=mesh(crane,pane,V(0,1.279,.362),Vector3.ONE,"b6eee81a")
	glass.material_override=coat
	glass.cast_shadow=0
	for j in 3:
		var x:float=(j-1)*.357
		var anchor:=V(x,.879,.157)
		prize_at.append(anchor)
		var prize:=group(crane,anchor)
		prizes.append(prize)
		EXPRESS.dress(self,prize,"Parcel",[Transform3D.IDENTITY],j)
	crane_line=group(crane,V(0,1.68,.167))
	EXPRESS.dress(self,crane_line,"Cable",[Transform3D.IDENTITY],0)
	crane_claw=group(crane,V(0,1.515,.167))
	EXPRESS.dress(self,crane_claw,"Servo",[Transform3D.IDENTITY],0)
	for k in [-1.,1.]:
		var pivot:=group(crane_claw,V(.043*k,-.037,0))
		crane_arms.append(pivot)
		EXPRESS.dress(self,pivot,"Finger",[Transform3D(Basis.IDENTITY.scaled(V(k,1,1)),Vector3.ZERO)],0)
	# Rear drop at x=.365, z=-.168. A gold-rimmed tray projects through
	# the front apron below the glass. The gift remains visible at rest.
	var chute:=group(crane)
	for side in [-1.,1.]:
		var x:float=.364+.169*side
		bar(chute,V(x,.982,-.305),V(x,.982,-.085),.014,"eab878",.44)
		bar(chute,V(x,.949,-.11),V(x,.791,-.02),.012,"b57a38")
		bar(chute,V(x,.594,.455),V(x,.543,.715),.02,"cda057",.35)
		bar(chute,V(x,.488,.735),V(x,.542,.708),.018,"ce9965")
	for z in [-.308,-.085]:bar(chute,V(.198,.984,z),V(.531,.984,z),.017,"ffca77",.665)
	panel(chute,V(.364,.591,.425),V(.402,.266,.035),.064,"cd9a57")
	panel(chute,V(.364,.591,.445),V(.385,.239,.024),.041,"120f1c")
	panel(chute,V(.364,.473,.595),V(.398,.052,.255),.021,"a4774f")
	panel(chute,V(.364,.498,.592),V(.386,.024,.265),.014,"551432")
	crane_lip=group(crane,V(.364,.711,.465))
	panel(crane_lip,V(.0,-.094,.0),V(.355,.19,.022),.016,"774735")
	for n in 3:bar(crane_lip,V(-.132,-.053-n*.031,.014),V(.132,-.053-n*.031,.014),.008,"efbd6f",.4)
	chute_light=lamp(crane,V(.364,.716,.62),"ffe185",.71,.0)
	batch(chute)
	spot("crane",group(crane,V(0,1.246,.374)),.777,3.37,T.t("key.3.crane"))
	lamp(crane,V(0,1.679,.262),"ffab72",1.234,1.054)

func drop_claw():
	if ambient_car!=1 or roofs or not bool(cleared&2):return
	if grab_age>=0. or crane_used:return
	grab_age=0.
	grab_x=crane_claw.position.x
	grab_idx=-1
	for j in 3:
		if absf(grab_x-prize_at[j].x)<(.148 if host.assist() else .118):
			grab_idx=j
	sfx("motor")

func crane_tick(dt:float):
	if not crane.is_visible_in_tree():return
	if crane_used:
		crane_lip.rotation.x=move_toward(crane_lip.rotation.x,.0,dt*3.38)
		chute_light.light_energy=move_toward(chute_light.light_energy,.0,dt*1.17)
		return
	var x:=.443*sin(clock*1.84)
	var y:=1.573
	var z:=.167
	var closed:=0.
	if grab_age>=0.:
		var prior:=grab_age
		grab_age+=dt
		var t:=grab_age
		var drop:=smoothstep(0.,.375,t)-smoothstep(.57,1.081,t)
		x=grab_x
		y-=.402*drop
		if grab_idx>=0:
			closed=smoothstep(.343,.522,t)-smoothstep(1.715,1.853,t)
			x=lerpf(grab_x,.364,smoothstep(1.094,1.662,t))
			z=lerpf(.167,-.168,smoothstep(.988,1.442,t))
			var q:Node3D=prizes[grab_idx]
			var start:Vector3=prize_at[grab_idx]
			var hanging:=V(x,y-.288,z-.01)
			if t<1.74:
				q.position=start.lerp(hanging,smoothstep(.379,.604,t))
				q.rotation.z=sin(smoothstep(.984,1.663,t)*TAU)*.126
			else:
				# Gravity carries the parcel from open fingers to the rear
				# chute. It rolls out of the front slot, then clears the lip.
				var t1:=clampf((t-1.74)/.303,.0,1.)
				var t2:=smoothstep(1.979,2.373,t)
				var t3:=smoothstep(2.286,2.697,t)
				q.position=V(.364,1.285-.461*t1*t1-.201*t2+.038*sin(PI*t3),lerpf(-.178,.357,t2)+.235*t3)
				q.rotation.x=-.522*sin(PI*t2)+.273*sin(PI*t3)
				q.scale=Vector3.ONE*(1.-.303*t2)
				crane_lip.rotation.x=-1.64*smoothstep(2.151,2.343,t)
				chute_light.light_energy=.698*smoothstep(1.878,2.488,t)
			if prior<.512 and t>=.512:sfx("lock")
			if prior<1.76 and t>=1.76:sfx("click")
			if prior<2.29 and t>=2.29:sfx("drop")
			if t>=2.768:
				crane_used=true
				won=prize_names[grab_idx]
				grab_age=-1.
				sfx("pickup")
		else:
			closed=smoothstep(.343,.522,t)-smoothstep(.778,1.032,t)
			if t>=1.117:
				sfx("lock")
				grab_age=-1.
	crane_claw.position=V(x,y,z)
	crane_line.position=V(x,(y+1.838)*.5,z)
	crane_line.scale.y=1.838-y
	for j in 2:crane_arms[j].rotation.z=(2*j-1)*(.21-.576*closed)

func film_motion(dt:float):
	film_tick+=dt
	loggia.motion(self,dt)
	# The overhanging wheel turns even while time is paused for a film reveal.
	for j in wheels.size():
		var wheel:Node3D=wheels[j]
		var t:=film_tick*(.187 if j==0 else -.159)
		wheel.rotation.z=t
		for k in fair_lamps[j].size():
			var sparkle:=1.+.46*sin(film_tick*4.4+k*.823)
			fair_lamps[j][k].scale=Vector3.ONE*(1. if reduced else sparkle)
	for gondola in platforms:gondola.rotation.z=-gondola.get_parent().rotation.z
	for q in hot_air:
		q[0].position=q[1]+V(1.862*sin(clock*.282+q[2]),.545*sin(clock*.605+q[2]),0.)
		q[0].rotation.z=.073*sin(clock*.657+q[2])
	for j in film_reels.size():
		if is_instance_valid(film_reels[j]):film_reels[j].rotation.z=clock*(1.614 if j%2 else -1.316)
	for p in glints:
		p[0].position=V(p[2],p[3],fposmod(p[1]*3.17+clock*14.,13.)-7.8)
		p[0].visible=not reduced
	for j in cakes.size():
		var cake:Node3D=cakes[j]
		cake.position.y=.957+(.041 if j==2 else .014)*maxf(0.,sin(PI*rail_pulse-.37*j)) if rail_pulse>0 else .957
		cake.rotation.z=.026*sin(clock*2.18+j*.14)*rail_pulse
	rail_pulse=maxf(0.,rail_pulse-dt*1.58)
	if is_instance_valid(guide):guide.rotation.y=sin(clock*2.413)*.213
	crane_tick(dt)

