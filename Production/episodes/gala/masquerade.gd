extends "res://episodes/gala/drive.gd"

var nearby:=[]
var fabric:=[]
var hide_kind:=""
var lift_from:=Vector3.ZERO
var out_facing:=.0
var out_pitch:=.0
var slit:=.0
var tuck_origin:=Vector3.ZERO
var inside:=Vector3.ZERO
var pocket:Node3D
var lift_timer:=.0
var conceal:=.0
var safe_contact:=false
var spent_light:=.0
var hold_face:=.0
var lock_direction:=.0
var cloth_sign:=.0
var patrol_time:=.0
var bustle_time:=.0
var nearest:=Vector3.ZERO
var eye_glare:=.0
var beam_follow:=Vector3.ZERO
var golden:=.0
var covered_secs:=.0
var stage_elapsed:=.0
var clear_elapsed:=.0
var alarm_limit:=.0
var servo_phase:=.0
var hidden_count:=0
var passes:=0
var cautious:=false
var hidden_flags:={}
var stars:=[]
var mark_once:=false
var aisle_ready:=false
var flash_ok:=false
var needle:=.0
var shuttle:=.0
var skin_time:=.0
var late_turn:=false
var swing:=.0
var cart_angle:=.0
var look_timer:=.0
var portrait_goal:=false
var level_began:=.0
var spotlight_on:=false

func _nearby():
	nearby=[]
	fabric=[]
	var best=2.524
	for row in tables:
		var table:Node3D=row[0]
		var dist=table.position.distance_to(pos)
		if dist<best:
			best=dist
			nearby=row
	var d=1.623
	for screen:Node3D in curtains:
		var p=screen.to_local(pos)
		var x=maxf(0.,absf(p.x)-.905)
		var gap=sqrt(x*x+p.z*p.z+p.y*p.y)
		if gap<d and absf(p.x)<1.501:
			d=gap
			fabric=[screen,p]
	if best<1.884:fabric=[]
	elif d<1.197:nearby=[]

func _enter_hide():
	if phase!="ballroom" or (nearby.is_empty() and fabric.is_empty()):return
	var forward=Vector3.BACK
	tuck_origin=pos
	lift_from=cam.global_position
	hidden=true
	alert=minf(.284,alert)
	lens=false
	sink=.0
	grace=maxf(1.37,grace)
	out_facing=yaw
	out_pitch=pitch
	hidden_count+=1
	cover_t=.0
	if not nearby.is_empty():
		hide_kind="table"
		pocket=nearby[0]
		forward=V(pos.x-pocket.position.x,.0,pos.z-pocket.position.z).normalized()
		var face=atan2(forward.x,forward.z)
		for half in nearby[1]:half.rotation.y=face-pocket.rotation.y
		nearby[2]=face-pocket.rotation.y
		inside=pocket.position+forward*.836+Y()*.54
		articulate(.0)
	else:
		hide_kind="drape"
		pocket=fabric[0]
		var p:Vector3=fabric[1]
		# Stay on the same side, so the curtain never teleports the player through a wall.
		forward=pocket.basis.z*signf(p.z)
		if forward.length()<.3:forward=pocket.basis.z
		cloth_sign=1. if p.z>=.0 else -1.
		inside=pocket.to_global(V(.0,.953,cloth_sign*.212))
	lock_direction=atan2(-forward.x,-forward.z)
	_view(inside,inside+forward*4.+Y()*.36)
	host.foley.point(pocket,"cloth",-5.94,.847,4.)
	_enter("concealed")

func articulate(open:float):
	if hide_kind=="drape" and pocket and hems.has(pocket):
		for row in hems[pocket]:
			if row[2]==cloth_sign:
				var panel:Node3D=row[0]
				panel.position.x=row[1]*open*.687
				panel.scale.x=row[1]*(1.-open*.649)
				panel.rotation.y=-row[2]*row[1]*open*.193
		return
	if hide_kind!="table" or nearby.is_empty():return
	for j in 2:
		var half:Node3D=nearby[1][j]
		half.rotation.y=nearby[2]+(-1. if j==0 else 1.)*open

func _stand_up():
	if phase!="concealed" or age<.454:return
	_enter("emerge")
	grace=.971
	yaw=out_facing
	pitch=out_pitch
	host.foley.point(pocket,"cloth",-7.621,1.148,4.)

func _hide_step(dt):
	var entering=phase=="concealed"
	var approach=smoothstep(.0,.454,age)
	conceal=approach if entering else 1.-approach
	slit=.107*conceal+.462*sin(PI*conceal)
	articulate(slit)
	var shoulder=lift_from.lerp(inside,conceal)
	var bias=Vector3.UP*((.437 if hide_kind=="table" else .287)*sin(PI*conceal))
	cam.position=shoulder-bias
	cam.rotation.x=lerpf(out_pitch,.10 if hide_kind=="table" else .064,conceal)
	cam.rotation.y=lerp_angle(out_facing,lock_direction if not entering else yaw,conceal)
	cam.rotation.z=.019*sin(PI*conceal)
	cam.fov=lerpf(cam.fov,lerpf(68.,46.,conceal),1.-exp(-dt*16.84))
	if entering:
		alert=move_toward(alert,.0,dt*.637)
		if age>.84 and hide_kind=="table":_voice("5.whisper",doll,2.72)
	else:
		if age>=.456:
			hidden=false
			_enter("ballroom")
			grace=1.236
			_locate(tuck_origin,out_facing,out_pitch)
			nearby=[]
			fabric=[]

# Society boots pivot at the hip. Ground the heel or the toe according
# to the sign of the swing, including the slight roll of a walking guest.
func _steps(person:Node3D,angle:float,lift:float,floor_y:=.0):
	var axes=person.global_basis
	var ground=(floor_y-person.global_position.y+.0011)/axes.y.y
	for side:float in [-1.,1.]:
		var foot:Node3D=person.get_node("BootL" if side<0. else "BootR")
		foot.rotation.x=-side*angle
		var z=foot.global_basis.z.y
		var heel=.833*foot.global_basis.y.y-minf(-.061*z,.147*z)
		var rocking=axes.x.y*foot.position.x
		foot.position.y=ground+(heel-rocking+maxf(.0,lift*side))/axes.y.y

func _guests(dt:float):
	bustle_time+=dt
	covered=false
	var run=36.314
	var radius=.654
	var bend=PI*radius
	var leg=run+bend
	for k in guests.size():
		var n:Node3D=guests[k]
		var lead=2.*leg*floori(k/2.)/5.+2.389*(k%2)
		var loop=fposmod(bustle_time*2.047+lead,leg*2.)
		var t=fposmod(loop,leg)
		var toward=loop<leg
		var flip=1. if toward else -1.
		var a=clampf((t-run)/radius,.0,PI)
		var stride0=(bustle_time*7.407+k*1.471)
		var spin=sin(stride0)
		var z=-90.167-minf(t,run)-radius*sin(a)
		if not toward:z=-180.334-run-z
		var x=flip*(radius*cos(a)+.035*spin)
		var avoid=Vector2(x-pos.x,z-pos.z)
		sudden.approach(n,k,avoid)
		if avoid.length_squared()<.852 and pos.y<1.68:
			var side=signf(avoid.x) if absf(avoid.x)>.111 else flip
			x+=side*maxf(.0,.576-absf(avoid.x))*(1.-smoothstep(.0,.764,absf(avoid.y)))
		n.position=V(x,.006+.011*absf(spin),z)
		n.rotation.y=lerp_angle(n.rotation.y,(PI if toward else .0)+a+.027*spin,1.-exp(-dt*12.5))
		n.rotation.z=.016*spin
		var neck:Node3D=n.get_node("Visage")
		var aim0=sin(bustle_time*.911+1.306*k)*.337
		if pos.distance_to(n.position)<2.583:
			var delta=n.to_local(pos)
			aim0=clampf(atan2(delta.x,delta.z),-.807,.807)
		neck.rotation.y=lerp_angle(neck.rotation.y,aim0,1.-exp(-dt*5.78))
		neck.rotation.x=.041*sin(stride0)+.013
		n.get_node("Gown").rotation.y=.076*sin(stride0)
		_steps(n,.288*spin,.034*cos(stride0))
		if pos.distance_to(n.position)<1.881 and not Input.is_action_pressed("sprint") and standing:
			covered=true
			passes+=1
	for k in watch.size():
		var guest:Node3D=watch[k]
		var curiosity=1.-smoothstep(2.7,6.3,guest.global_position.distance_to(pos))
		Hotel.page(guest,1.379+(.262+.136*curiosity)*sin(clock*2.043+k*.818))
		if curiosity>.0 and costume=="fur":
			var face=guest.get_node("Mask")
			var d=guest.to_local(pos)
			face.rotation.y=lerp_angle(face.rotation.y,clampf(atan2(d.x,d.z),-.912,.912),curiosity)
	_dance()
	safe_contact=covered or grace>.0 or hidden or pos.y>1.351

func _seen(origin:Vector3,target:Vector3)->bool:
	if (target-origin).length_squared()<.0004:return true
	var query=PhysicsRayQueryParameters3D.create(origin,target,1,[body.get_rid()])
	query.collide_with_areas=false
	return body.get_world_3d().direct_space_state.intersect_ray(query).is_empty()

func _dance():
	for table in seated:
		var seed=table[3]
		var conversation=bustle_time*(1.593+.094*cos(seed))+seed
		var tilt=pow(maxf(.0,cos(conversation*.512)),4.)
		var aside=sin(conversation*.664)
		table[1].rotation=V(.057*sin(conversation*2.)+.118*tilt,lerpf(aside*.652,-.614,tilt),.068*aside)
		table[2].rotation=V(lerpf(.143+.135*sin(conversation),-.286,tilt),.157*aside,-.091-.091*tilt)
	for i in dancers.size():
		var ensemble=dancers[i]
		var n:Node3D=ensemble[0]
		var spin=bustle_time*(.724+.102*(i%3))+i*1.724
		var pulse=sin(bustle_time*4.8+i*.67)
		n.position=ensemble[1]+V(.32*sin(spin),.004+.007*absf(pulse),.532*cos(spin*.91))
		n.rotation.y=spin+.119*sin(spin*1.847)
		for child in n.get_children():
			if not child.has_node("Gown"):continue
			var side=signf(child.position.x)
			child.get_node("Gown").rotation.y=.0
			child.get_node("Visage").rotation.y=side*.169+sin(spin*1.313)*.219
			child.get_node("Visage").rotation.x=side*.052*pulse
			_steps(child,side*.137*pulse,side*.023*cos(bustle_time*4.8+i*.67))
			if child.global_position.distance_to(pos)<1.36 and standing and not Input.is_action_pressed("sprint"):
				covered=true
				passes+=1

func _patrol(dt:float):
	patrol_time+=dt*(.784 if assist else 1.)
	_guests(dt)
	near_lamp=42.
	flash_ok=false
	var bright=false
	for row in guards:
		var g0:Node3D=row[0]
		var observer:Node3D=g0.get_node("Hotel")
		var seed:Vector3=row[1]
		var tier:bool=g0.get_meta("tier",false)
		if tier:
			g0.visible=carillon.begun and not carillon.repaired
			if not g0.visible:continue
		var k:int=row[2]
		var side=signf(seed.x)
		var angle=(patrol_time-float(g0.get_meta("paused_for",.0)))*(.61+.032*k)+row[3]
		var at=seed
		var flank=absf(seed.x)>7.
		var pinned=(photo_timer>.0 or (phase=="stage" and curtain_open and pull_elapsed<3.)) and g0.get_meta("blind",false)
		var stare=clampf(float(g0.get_meta("track",.0))-.01,.0,1.)
		if not flank:
			# Walk between the couples' orbits. The lantern swings clear
			# of their raised forearms even on the turn back.
			at.x=side*(2.71+.776*cos(angle))
			at.z=[-90.751,-96.163,-105.945,-110.836,-120.618,-126.49][k]+.224*sin(angle*1.369)
		elif not tier:
			at.z+=sin(angle*.76)*4.04
			at.x=side*(7.872+.009*sin(angle*1.231)+.122*smoothstep(-96.7,-94.,at.z))
			for panel in curtains:
				if panel.position.x*side<=.0:continue
				var passing=1.-smoothstep(.791,2.036,absf(at.z-panel.position.z))
				var lane=7.556 if absf(panel.position.x)>8. else 8.093
				at.x=lerpf(at.x,side*lane,passing)
		# Anticipate the return turn. A lantern carrier never teleports to
		# the location of a found guest, and cannot look through furniture.
		var bearing=atan2(-side*(.887+.113*sin(angle)),.667*sin(angle)) if not flank else (PI*.5+side*.5*PI*cos(angle*.76))
		if tier:
			at.z=seed.z+sin(angle*.781)*3.648
			at.x=seed.x+side*(.154+.073*sin(angle*.671))
			bearing=atan2(sin(angle*.781)*.325,cos(angle*.781))
		var sheltered=hidden or grace>0. or pos.y<4.4 if tier else safe_contact
		var hunting=phase=="ballroom" and g0.global_position.distance_to(pos)<3.312 and not sheltered and not pinned
		if not tier and not pinned and clock<sudden.stir and at.distance_to(sudden.interest)<7.63 and _seen(at+Y()*1.553,sudden.interest+Y()*1.2):
			bearing=atan2(sudden.interest.x-at.x,sudden.interest.z-at.z)
			stare=maxf(stare,.72)
		if hunting and _seen(g0.global_position+Y()*1.553,pos+Y()*1.063):
			var delta=pos-at
			bearing=lerp_angle(bearing,atan2(delta.x,delta.z),.352+stare*.648)
			if not flank:at.x-=side*stare*.118
		if pinned:
			g0.set_meta("paused_for",float(g0.get_meta("paused_for",.0))+dt*(.784 if assist else 1.))
			at=g0.get_meta("held")
			bearing=observer.rotation.y
		g0.position=at
		observer.rotation.y=lerp_angle(observer.rotation.y,bearing,1.-exp(-dt*4.661))
		g0.get_meta("skates").pose(dt,angle,pinned)
		observer.get_node("Visage").rotation=V(-.436 if pinned else .079*stare,.279*sin(angle*1.46),-.04*stare)
		var outfit:Node3D=observer.get_node("Gown")
		var light0:OmniLight3D=g0.get_node("Follow")
		var from=outfit.to_global(GLOW_AT)
		light0.global_position=from
		var delta:Vector3=from-cam.global_position
		var distance=from.distance_to(pos+Y()*.93)
		var clear=distance<6.4 and _seen(from,pos+Y()*(.732 if duck>.56 else 1.164))
		var in_view=costume=="fur" and not flash_ok and delta.length()<9.714 and delta.normalized().dot(-cam.global_basis.z)>.21
		if in_view and not pinned and cooldown<.018 and _seen(cam.global_position,from):flash_ok=true
		if distance<near_lamp and clear and not pinned:
			near_lamp=distance
			nearest=from
		var radius=(2.026+.086*minf(4.,k))*(.923 if assist else 1.)
		if tier:
			radius=1.831 if not assist else 1.616
			var go=pos-g0.global_position
			var forward=Vector3(sin(observer.rotation.y),.0,cos(observer.rotation.y))
			clear=clear and (forward.dot(go.normalized())>.49 or distance<.849)
		var spotted=distance<radius and clear and not sheltered and not pinned
		if spotted:bright=true
		g0.set_meta("track",move_toward(stare,1. if spotted else .0,dt*(3.741 if spotted else 1.813)))
		light0.light_color=Color("ffbf63").lerp(Color("ff742d"),stare)
		light0.light_energy=lerpf(light0.light_energy,.226 if pinned else (1.913+.061*sin(angle*9.872)+stare*.973),1.-exp(-dt*9.36))

	if hidden or phase!="ballroom":return
	if pos.z< -126.91 and absf(pos.x)<8.289:bright=false
	if bright:
		var pace0=1.982 if Input.is_action_pressed("sprint") else 1.081
		if cautious:pace0*=.342
		elif duck>.688:pace0*=.723
		var factor=.628 if assist else 1.-.298*lantern_help()
		alert+=dt*pace0*factor*minf(1.247,.816+.116*actor_mark)
		# Keep one soft real brass-bell cue between calls as nearby lanterns trade places.
		if buzz<=.0:
			buzz=.76
			host.foley.play_cue("smallbell",-12.5+4.5*alert,.94+.14*alert,false,"metal")
		if alert>1.:_retry("caught")
	else:
		alert=move_toward(alert,.0,dt*(.774 if covered else .371)*(1.+.443*lantern_help()))

func _flash():
	if phase!="ballroom" or costume!="fur" or cooldown>.0:return
	var count=0
	for row in guards:
		var n:Node3D=row[0]
		if not n.is_visible_in_tree():continue
		var d=n.get_node("Follow").global_position-cam.global_position
		var caught=d.length()<10.961 and d.normalized().dot(-cam.global_basis.z)>.116 and _seen(cam.global_position,cam.global_position+d)
		n.set_meta("blind",caught)
		if caught:
			n.set_meta("held",n.position)
			count+=1
	stuns+=count
	flare=.382
	photo_timer=2.574 if not assist else 3.12
	cooldown=5.17-.798*lantern_help() if not assist else 4.12
	host.sfx("camera")
	if count>0:
		alert*=.384
		grace=maxf(grace,.641)

func _crossing(x:float,z:float)->Vector3:
	# A load on an upper landing stays on that gallery. Lower service
	# aisles have their own clear, walkable points between both settings.
	var side=signf(x)
	if absf(x)>11.74:
		var rise=4.86*minf(1.,(z+126.5)/8.64)
		return V(12.96*side,rise+.111,z)
	if absf(x)>4.163:return V(7.962*side,.036,z)
	return V(.0,.036,z)

func _aisle(dt:float):
	if phase=="ballroom":
		_nearby()
		cautious=costume=="vest" and Input.is_action_pressed("lens") and not Input.is_action_pressed("sprint") and standing
		lens=costume=="fur" and Input.is_action_pressed("lens")
		_stride(dt)
		recital.gallery(dt)
		_nearby()
		choose_spot(carillon.valid())
		if focus=="":
			if not nearby.is_empty():focus="table"
			elif not fabric.is_empty():focus="drape"
		if Input.is_action_just_pressed("crouch") and age>.341 and focus in ["table","drape"]:_enter_hide()
		if pos.z< -106.381 and actor_mark<1:
			actor_mark=1
			_checkpoint(NIGHTFALL,"gallery",_crossing(pos.x,-106.417))
		if pos.z< -119.839 and actor_mark<2:
			actor_mark=2
			_checkpoint(NIGHTFALL,"stalls",_crossing(pos.x,-119.898))
		if pos.z< -128.721 and absf(pos.x)<8.43:
			_enter("stage")
			_checkpoint(APPLAUSE,"landing",V(.0,.026,-129.217))
			stage_elapsed=.0
			prism_cue.reset()
			alert=.0
			beam_follow=uika.position
			recital.rewind()
			return
		if not host.has_mark("raana:05"):
			var target:Vector3=cat.face.global_position if cat.has_meta("tour_collectible") else cat.global_position+Y()*.819
			var d=target-cam.position
			if d.length()<3.467 and d.normalized().dot(-cam.global_basis.z)>.798 and pos.x>12.351:
				look_timer+=dt
				if look_timer>.34:
					host.mark("raana:05")
					host.perform(cat,"nod",1.481,cam.position)
			else:look_timer=.0
	else:_hide_step(dt)
	_patrol(dt)

func _transfer():
	if has_cover or phase!="stage":return
	has_cover=true
	host.perform(soyo,"idle",.78,uika.global_position+Y()*1.2)
	soyo.posture="rest_day"
	cloche.hide()
	held.show()
	plate.hide()
	trophy=.0
	covered_secs=.0
	beam_follow=uika.position
	host.perform(uika,"surprise",1.051,cam.position)
	host.foley.point(bronze,"tray_plate_2",-8.36,.975,5.446,false,"silver")
	_checkpoint(APPLAUSE,"apron",V(.0,FLOOR+.038,-134.573))

func _disco():
	if colour:return
	colour=true
	_voice("5.anon",anon,3.264)
	musical_time=.0
	musical_step=0
	host.perform(anon,"idle",.933,lever.to_global(V(.0,-.047,.193)))
	host.foley.play_cue("lock",-4.,1.06)
	host.mark("ACH_EXPLORE_03")
	_checkpoint(APPLAUSE,save_id,save_place)

func _release():
	if curtain_open:return
	curtain_open=true
	servo_phase=.0
	pull_elapsed=.0
	prism_cue.burst()
	host.perform(soyo,"reach",.961,cord.to_global(V(.0,1.301,.0)))
	host.perform(uika,"relief",3.86,cam.position)
	_voice("5.cue",soyo,3.27)
	host.foley.point(servo,"cloth",-2.93,.681,12.)
	_checkpoint(APPLAUSE,"curtain",V(.0,FLOOR+.028,-145.861))

func _assign_actions():
	Conduct.dress(anon,"Lever")
	recital.mount(self)
	soyo.portrait_pose=_rope_touch
	anon.portrait_pose=_pull_switch
	uika.portrait_pose=_minstrel

const Conduct=preload("res://episodes/gala/conduct.gd")

func _pull_switch(person):
	if phase!="stage":return
	var t=musical_time
	var weight=smoothstep(.008,.200,t)*(1.-smoothstep(.916,1.138,t))
	var squeeze=.5*(smoothstep(.106,.225,t)*(1.-smoothstep(.824,.927,t))+smoothstep(.307,.376,t)*(1.-smoothstep(.675,.733,t)))
	Conduct.fingers(person,squeeze)
	if weight<=.0:return
	var spring=sin(clampf(t/.99,.0,1.)*PI)
	person.joint("Chest",V(.203*spring,.046,-.027*spring))
	var grip=keys.global_basis*Basis(Vector3.RIGHT,-.108-.378*lever.rotation.x)*Basis(Vector3.BACK,Vector3.RIGHT,Vector3.UP)
	var seat=lever.to_global(V(.0,-.047,.191))
	var near=1.-smoothstep(.242,.307,t)+smoothstep(.733,.810,t)
	var bypass=1.-smoothstep(.183,.241,t)+smoothstep(.811,.913,t)
	Conduct.hold(person,"R",seat+grip*V(.114*bypass,.0,.055*near),grip,weight)

func _rope_touch(person):
	if phase!="stage" and not recital.preview:return
	if not has_cover:
		recital.partner.perform(recital)
		return
	if not soyo_arrived:
		if not recital.partner.departing:
			return
		Conduct.fingers(person,.0)
		return
	if loge.handoff.started:
		Conduct.fingers(person,.0)
		return
	var t=pull_elapsed
	var weight=smoothstep(.0,.142,t)*(1.-smoothstep(.811,.997,t))
	var squeeze=.5*(smoothstep(.027,.154,t)*(1.-smoothstep(.778,.906,t))+smoothstep(.235,.293,t)*(1.-smoothstep(.634,.695,t)))
	Conduct.fingers(person,squeeze)
	person.joint("Chest",V(.125*weight,.032,.058*weight))
	var grip=Basis(Vector3.UP,-.909)*Basis(Vector3.FORWARD,Vector3.DOWN,Vector3.LEFT)
	var center=cord.to_global(V(-.047,1.498,.0))
	var near=1.-smoothstep(.154,.235,t)+smoothstep(.696,.778,t)
	var bypass=smoothstep(.779,.831,t)
	Conduct.hold(person,"L",center+grip*V(.092*bypass,.0,.044*near+.036*bypass),grip,weight)

func _minstrel(person):
	if phase=="stage" or recital.preview:recital.play(person)

func _lighting_gesture(dt:float):
	ecliptic.rotation.z=clock*.152
	if not colour:
		lever.rotation.x=-.676
		# Keep the west-aisle partner working even before her optional cue.
		var glance=.5+.5*sin(1.014*stage_elapsed)
		var target=cam.position.lerp(lever.global_position,.76*glance)
		anon.gaze=target
		anon.rotation.y=lerp_angle(anon.rotation.y,lerpf(-.604,-1.801,glance),1.-exp(-dt*2.71))
		return
	musical_time+=dt
	var snap0=smoothstep(.38,.594,musical_time)
	var jiggle=sin((musical_time-.593)*24.)*.091*(1.-smoothstep(.595,.823,musical_time)) if musical_time>.594 else .0
	lever.rotation.x=lerpf(-.676,.693,snap0)+jiggle
	var aim_switch=1.-smoothstep(.774,1.357,musical_time)
	anon.rotation.y=lerp_angle(anon.rotation.y,lerp_angle(-.653,-1.916,aim_switch),1.-exp(-dt*11.36))
	if musical_step==0 and musical_time>=.571:
		musical_step=1
		disco_burst=1.
		flare=maxf(flare,.24 if host.controls.prefs.reduced else .88)
		shiver=maxf(shiver,.0 if host.controls.prefs.reduced else .48)
		host.perform(anon,"surprise",.92,disco.position)
		host.foley.point(keys,"ch5_metal_chain_shell",-8.,1.058,12.,false,"metal")
		host.foley.play_cue("electric",-4.2,1.06)
		host.foley.point(disco,"ch5_chandelier_shards",-5.5,1.08,28.)
		host.foley.point(disco,"chime",-5.2,1.12,24.)
		for row in guards:
			var servant:Node3D=row[0]
			if servant.visible:
				servant.set_meta("held",servant.position)
				servant.set_meta("blind",true)
		if has_cover and not curtain_open:
			prism_cue.caught=true
			if soyo_arrived:_release()
	elif musical_step==1 and musical_time>=1.425:
		musical_step=2
		host.perform(anon,"dance",2.847,cam.position)
	elif musical_step==2 and musical_time>=4.211:
		musical_step=3
		host.perform(anon,"wink",1.33,cam.position)

func _fly_rail(dt:float):
	if not has_cover:return
	if not soyo_arrived:
		recital.partner.put_away(trophy)
		if trophy<.728:return
		var goal:Vector3=turn_marks[watch_turn]
		var speed=lerpf(1.2,3.378,smoothstep(.37,1.08,trophy))
		if not staged or not escort_started:
			staged=true
			soyo.posture=""
			escort_started=true
			host.perform(soyo,"walk",1.03,goal)
		soyo.gaze=goal+Y()*1.271
		var heading=atan2(goal.x-soyo.position.x,goal.z-soyo.position.z)
		soyo.rotation.y=lerp_angle(soyo.rotation.y,heading,1.-exp(-dt*7.626))
		soyo.position=soyo.position.move_toward(goal,dt*speed)
		if soyo.position.distance_to(goal)<.046:
			if watch_turn<2:
				watch_turn+=1
				host.perform(soyo,"run",9.237,turn_marks[watch_turn])
			else:
				soyo_arrived=true
				host.perform(soyo,"focus",162.,cam.position)
		return
	if curtain_open:
		pull_elapsed+=dt
		var drawing=smoothstep(.301,.563,pull_elapsed)*(1.-smoothstep(.703,1.168,pull_elapsed))
		cord.position.y=-.237*drawing
		if loge.handoff.started:return
		var by_switch=atan2(cord.global_position.x-soyo.position.x,cord.global_position.z-soyo.position.z)
		var greeting=atan2(cam.position.x-soyo.position.x,cam.position.z-soyo.position.z)
		var released=smoothstep(.691,1.313,pull_elapsed)
		soyo.rotation.y=lerp_angle(soyo.rotation.y,lerp_angle(by_switch,greeting,released),1.-exp(-dt*11.281))
		if pull_elapsed>1.017 and not gesture_faded:
			gesture_faded=true
			host.perform(soyo,"relief",2.617,cam.position)
	else:
		soyo.gaze=cam.position
		soyo.rotation.y=lerp_angle(soyo.rotation.y,1.617,1.-exp(-dt*4.227))

func _ballet(dt:float):
	stage_elapsed+=dt
	prism_cue.guide(dt)
	_lighting_gesture(dt)
	recital.tick(dt)
	_fly_rail(dt)
	for k in duets.size():
		var pair:Node3D=duets[k]
		var swing0=clock*2.44+1.447*k
		pair.rotation.y=(.652+.028*k)*clock+sin(swing0)*.107+float(k)
		for j in 2:
			var dancer=pair.get_child(j)
			dancer.get_node("Visage").rotation.z=.081*cos(swing0)
			dancer.rotation.z=.0
			dancer.position.y=.017*absf(sin(swing0))
			_steps(dancer,.086*sin(swing0),.022*cos(swing0),FLOOR)
	if not has_cover:
		beam_follow=uika.position
	else:
		trophy+=dt
		var desired=V(pos.x,FLOOR+.034,pos.z)
		var delay=5.972 if assist else 4.484
		var delta=desired-beam_follow
		beam_follow+=delta.limit_length(dt*delay)
		spotlight_on=beam_follow.distance_to(desired)<1.947
		prism_cue.charge(dt)
		if curtain_open:
			if pull_elapsed>.32:servo_phase=minf(1.,servo_phase+dt*.739)
			for i in 2:
				var drape:Node3D=curtains_hi[i]
				var s=1. if i==1 else -1.
				var t=smoothstep(.0,1.,servo_phase)
				drape.position.x=s*(1.789+2.157*t)
				drape.scale.x=1.-t*.36
			if save_id not in ["terrazza","curtain_call"]:loge.handoff.escort(dt)
			if loge.handoff.handed and pos.z< -151.748 and save_id not in ["terrazza","curtain_call"]:
				host.sfx("whoosh")
				if clean:host.mark("ACH_EXPLORE_04")
				breakout.enter()
				return
	_beam_to(warm_cone,V(.0,FLOOR+6.566,-145.145),beam_follow)
	golden=move_toward(golden,1. if spotlight_on else .0,dt*1.785)
	var lit=colour and musical_time>=.459
	disco_burst=maxf(.0,disco_burst-dt*.34)
	disco.rotation.y+=dt*((1.85+disco_burst*9.5) if lit else .326)
	for i in stage_beams.size():
		var n=stage_beams[i]
		if not lit and i>1:n.hide();continue
		n.show()
		var direction=1. if i%2 else -1.
		var speed_mul:=(1.9+disco_burst*3.4) if lit else 1.
		var radian=clock*(.684*speed_mul+.026*i)+float(i)*TAU/6.
		var radius=4.686+1.65*cos(clock*(1.45 if lit else .743)+i)
		var p=disco.position+V(cos(radian)*radius,-5.101,sin(radian)*radius)
		var tint:String=["#fe548b","#ffe055","#68a8ff","#2effcf","#d178ff","#ff7a45"][i] if lit else "#e5a15e"
		_beam_to(n,disco.position+V(direction*.587,.0,.0),p,false,tint)
		var pulse_strobe:=(.72+.28*sin(clock*14.5+float(i)*1.3)) if (lit and not host.controls.prefs.reduced) else 1.
		n.get_node("Follow").light_energy=((11.5+disco_burst*18.5)*pulse_strobe if lit else 3.13)+recital.accent*.45
	prism_cue.light(dt)

func _promenade(dt:float):
	_stride(dt)
	if phase=="stage":
		if pos.z> -131.345 and absf(pos.x)>8.263:
			pos.x=clampf(pos.x,-8.261,8.261)
			body.position=pos
		var available=["disco"] if not colour else []
		if not has_cover:available.append("cover")
		if curtain_open:available.append("exit")
		choose_spot(available)
		if focus=="" and not has_cover and pos.distance_to(bronze.position)<2.517:focus="cover"
		_ballet(dt)

