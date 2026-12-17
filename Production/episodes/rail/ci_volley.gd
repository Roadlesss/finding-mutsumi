extends RefCounted
# Read the already ordered combat reel. It alone spends a turn, deals damage
# and stops when a reflected card removes one of the scheduled performers.
var g
var now:={}
var prior:={}
var chamber:Node3D
var props:={}
var light:OmniLight3D
var ribbon:ImmediateMesh
var stream:MeshInstance3D
var waves:=[]
var beads:=[]
var flecks:=[]
var started:=false
var count:=0
var lit:=-1
var first:=.0
var contact:=.0
var charge:=.0
var take:=.0
var blows:=0
var fired:=0
var passed:=false
var projected:=Vector3.ZERO
var shoulder:=Vector3.ZERO
var impact:=Vector3.ZERO
var aim_at:=Vector3.ZERO
var elapsed:=.0
var beacons:={}
var plume=preload("ci_flourish.gd").new()

func v(a:float,b:float,c:float)->Vector3:return Vector3(a,b,c)

func mount(game,scene:int):
	g=game
	now.clear()
	prior.clear()
	standing_down()
	props.clear()
	waves.clear()
	beads.clear()
	flecks.clear()
	fired=0
	blows=0
	chamber=g.group(g.base_robot)
	chamber.hide()
	light=g.lamp(chamber,v(.0,1.,.0),"ffc449",1.31,.0)
	light.light_specular=.19
	plume.mount(chamber)
	beacons={}
	if scene==3:
		beacons=g.troupe.lights.fixture(Vector3.ZERO,.624,.0,Color("ffd461"))
		beacons.mount.reparent(chamber,false)
		beacons.gel.set_shader_parameter("envelope",.631)
		beacons.key.spot_angle=17.6
		beacons.mount.hide()
	var families:=[
		["Ticket"],
		["Ticket","Bell"],
		["Ace","Bottle"],
		["Ticket","Stamp","Ace"],
		["Ticket","Ace"]]
	for id in families[scene]:
		var flights:=[]
		for j in (5 if id=="Ace" or id=="Ticket" else 1):
			var prop:Node3D=g.troupe.put(chamber,id)
			prop.hide()
			flights.append(prop)
		props[id]=flights
	for j in 4:
		var ring:Node3D=g.ring(chamber,Vector3.ZERO,.43,.006 if j%2 else .011,"fff1b198" if j%2 else "ff922b92",1.819)
		ring.visible=false
		waves.append(ring)
	for j in 22:
		var bubble:MeshInstance3D=g.oval(chamber,Vector3.ZERO,Vector3.ONE,"fff3b4" if j%3==0 else "f69d3a",1.771)
		bubble.hide()
		beads.append(bubble)
		var confetti:MeshInstance3D=g.oval(chamber,Vector3.ZERO,Vector3.ONE,"ff3331" if j%2 else "ffd577",2.482)
		confetti.hide()
		flecks.append(confetti)
	ribbon=ImmediateMesh.new()
	stream=MeshInstance3D.new()
	stream.mesh=ribbon
	stream.cast_shadow=0
	stream.gi_mode=0
	chamber.add_child(stream)
	stream.material_override=g.mat("ffd36e",1.192)
	chamber.visible=false

func standing_down():
	started=false
	lit=-1
	count=0
	now={}
	prior={}
	charge=.0
	take=.0
	contact=.0
	if is_instance_valid(chamber):chamber.hide()

func _first()->int:
	for i in g.d.enemies.size():
		var e:Dictionary=g.d.enemies[i]
		if e.hp>0 and not e.stopped:return i
	return -1

func _prime(i:int,due:float,fast:bool):
	if i<0 or i>=g.robots.size():return
	var d=g.d
	var role:String=g.robots[i].role
	var move:String=d.enemies[i].intent[0]
	var offense:bool=d.incoming(i)>0
	var queued:bool=g.attacking and not d.reel.is_empty() and not d.reel[0][2]
	if not g.attacking:queued=d.enemies[i].intent[2]>1
	elif not d.reel.is_empty():offense=d.reel[0][1]>0
	var actor:Node3D=g.thrower if d.turn%2 else g.umi
	var priority:=.213 if fast else .404
	now={"id":i,"role":role,"move":move,"due":due,"span":priority,"fast":fast,"next":queued,
		"cast":actor,"violent":offense,"shell":d.armor>0 and offense,"seed":fired,"sounded":false}
	if queued:now["shell"]=d.armor>0
	fired+=1
	lit=i
	impact=actor.global_position+v(.0,.963,-.183)
	if now.shell:impact=g.fx.act.dome.global_position-v(.0,.078,.112)
	if not offense:
		match move:
			"boost","repair":impact=g.robots[0].optics.global_position
			"glare","seal","shield":impact=g.base_robot.to_global(v(1.128,.191,1.024))
			_:impact=g.robots[i].optics.global_position
	chamber.show()

func begin_frame():
	if g.phase!="strike":
		if started:standing_down()
		return
	if not started:
		standing_down()
		started=true
		_prime(_first(),g.hit_at,false)
	_clear_fx()
	if g.attacking and g.d.moves.size()>count:
		count=g.d.moves.size()
		var result:Dictionary=g.d.moves[-1]
		if not now.is_empty() and now.id==result.idx:
			prior=now
			prior["got"]=result
			prior["strike"]=g.age
			_resolve(result)
		now={}
		lit=-1
	if now.is_empty() and g.attacking and g.d.result==0 and not g.d.reel.is_empty():
		var next:int=g.d.reel[0][0]
		var repeat:bool=not prior.is_empty() and prior.id==next
		if g.hit_at-g.age<=.4041 and g.d.enemies[next].hp>0 and not g.d.enemies[next].stopped:
			_prime(next,g.hit_at,repeat)
	if not prior.is_empty():
		elapsed=g.age-prior.strike
		contact=1.-smoothstep(.0,.157,elapsed)
		if elapsed>.211:
			prior={}
			contact=.0
	if now.is_empty():
		charge=.0
		take=.0
		return
	first=clampf(1.-(now.due-g.age)/now.span,.0,1.)
	charge=smoothstep(.0,.451,first)*(1.-smoothstep(.412,.771,first))
	take=smoothstep(.36,.871,first)
	if first>.42 and not now.sounded:
		now.sounded=true
		match now.role:
			"clapper":g.sfx("snap")
			"cardsharp","jester","diva":g.sfx("paper")
			"chime","sommelier":g.sfx("chime")
			"whistle":g.sfx("rail")
			"seal":g.sfx("lock")

func _clear_fx():
	ribbon.clear_surfaces()
	plume.clear()
	if not beacons.is_empty():beacons.mount.hide()
	light.light_energy=.0
	for k in props:
		for m in props[k]:m.hide()
	for j in waves:j.hide()
	for j in beads:j.hide()
	for j in flecks:j.hide()

func _resolve(result:Dictionary):
	blows+=1
	prior["at"]=impact
	prior["amplitude"]=.91 if result.damage>0 else .67
	if prior.next:
		if is_instance_valid(g.fx.bloom.organ):g.fx.bloom.organ.hide()
		return
	var special:bool=prior.move in ["shield","glare","seal"]
	if result.damage>0 or result.blocked>0:
		var choice:="block" if result.damage==0 else "burst" if prior.move in ["final","heavy","burst"] else "reel"
		g.fx.bloom.play(impact,choice,false,.493 if result.damage>0 else .426)
		g.conductor.tilt=(.027 if g.d.turn%2 else -.028) if not g.reduced else 0.
	elif special:
		g.fx.bloom.play(impact,"reel",false,.294)
		g.sfx("lock")
	else:
		g.fx.bloom.play(impact,"charge",false,.289)
		g.sfx("chime")

func body(r:Dictionary,i:int):
	# Costume pieces with independent hinges return to their rest transforms
	# even when the next entry belongs to a different figure.
	if r.role=="cardsharp":
		r.hat.position=v(.0,.154,.0)
		r.hat.rotation=v(.0,.0,.139)
	elif r.role=="sommelier" and r.has("bottle"):
		r.ice.rotation.x=.0
		r.bottle.position=v(0,.095,.037)
		r.bottle.rotation=v(.0,.0,-.343)
	elif r.role=="maestro":
		r.seal.rotation.x=.0
	if not started:return
	if not prior.is_empty() and prior.id==i and (now.is_empty() or now.id!=i):
		var rebound:=1.-smoothstep(.0,.163,elapsed)
		r.body.position.z+=.17*rebound
		r.body.rotation.x+=.134*rebound
	if now.is_empty() or now.id!=i:return
	var role:String=r.role
	var a:=charge
	var b:=take
	var lift:=sin(PI*first)
	var weight:=.39 if g.reduced else 1.
	var offset:float=(-.128*a+.231*b)*weight
	var cab:Node3D=r.body
	cab.position.z+=offset*(.5 if role in ["seal","whistle","chime"] else 1.)
	cab.rotation.x+=(-.109*a+.218*b)*weight
	r.eye.light_energy+=.119*a+.143*b
	var amber:Color=Color("ff4221") if now.violent else Color("ffc642")
	if now.move in ["echo","repair","boost","countdown"]:amber=Color("ffeda7")
	r.eye.light_color=amber
	var cue:Dictionary=g.troupe.lights.racks[i]
	cue.cue=maxf(cue.cue,.57*a+.377*b)
	cue.shade=cue.shade.lerp(amber,.56)
	var arm_l:Node3D=r.arms[0]
	var arm_r:Node3D=r.arms[1]
	if r.has("head"):r.head.rotation.z+=.156*a-.195*b
	match role:
		"usher":
			if now.move=="prepare":
				r.key.rotation.y+=TAU*first
				arm_l.rotation.z-=.89*a
				arm_r.rotation.z+=.89*a
				r.wrist[0].rotation.z-=first*TAU
			else:
				for j in 2:
					r.arms[j].rotation.x-=.414*a-.421*b
					r.arms[j].rotation.y+=(1.-2.*j)*(-.657*a+1.132*b)
					r.arms[j].rotation.z+=(1.-2.*j)*(-.327*a+.915*b)
				cab.position.z+=.129*b
				for pair in r.beaks:pair[0].rotation.z=pair[1]*(-.67+.755*smoothstep(.548,.847,first))
		"porter":
			cab.position.y+=.131*a-.103*b
			cab.position.z+=.246*b
			cab.rotation.z-=.119*a-.182*b
			for j in r.luggage.size():
				var item:Node3D=r.luggage[j][0]
				item.position.y+=.081*a-.082*b
				item.rotation.x+=.277*a-.236*b
			arm_l.rotation.x-=.659*a
			arm_r.rotation.x-=.569*a
		"clapper":
			r.snap.rotation.z=.027+.778*smoothstep(.0,.354,first)*(1.-smoothstep(.388,.478,first))
			r.bell.rotation.z=sin(first*11.32)*.933
			arm_l.rotation.x-=.914*lift
			arm_r.rotation.y+=.771*a-1.269*b
			arm_r.rotation.x-=.526*a
		"cardsharp":
			var flip:float=smoothstep(.0,.362,first) if not now.fast else 1.
			r.hat.position+=v(-.421,.167,.023)*flip
			r.hat.rotation=v(-.261,.146,.217+.746*flip)
			arm_l.rotation.z-=1.419*flip
			arm_l.rotation.x-=.876*flip
			arm_r.rotation.y+=.476*a-1.081*b
			arm_r.rotation.x-=.633*a-.464*b
			cab.rotation.y+=.597*a+.19*b
		"sommelier":
			if now.move=="repair":
				var pour:=smoothstep(.077,.513,first)
				arm_r.rotation=v(-1.331*pour,-.706*pour,.138*lift)
				r.ice.rotation.x=1.213*pour
				cab.rotation.y-=.162*lift
				var holder:Node3D=r.hands[1]
				# The neck tips into open space above the silver bucket. Align
				# it after the shoulder turn instead of turning it twice.
				r.bottle.global_position=holder.global_position+v(-.071,.209,.251)*float(r.factor)*pour
				r.bottle.global_basis=Basis.from_euler(v(.0,.545*pour,-.343+2.175*pour)).scaled(Vector3.ONE*float(r.factor))
			else:
				arm_l.rotation.x+=.517*a-.221*b
				arm_l.rotation.y+=.46*b
				r.cover.rotation.z+=.886*lift
				r.cover.rotation.x-=.229*a
		"chime":
			cab.position.z-=.1*offset
			r.pendulum.rotation.z+=.561*sin(first*9.16)
			var clang:bool=now.move=="burst"
			for j in 2:
				r.arms[j].rotation.z=(1.-2.*j)*(-.663*a+1.176*b)
				if clang:r.wrist[j].rotation.z=lerp_angle(r.wrist[j].rotation.z,.0,take)
			for h in r.haze:h.visible=clang or take>.417
		"jester","diva":
			r.yoke.rotation.z+=.346*a-.343*b
			r.yoke.rotation.y+=.471*lift
			r.arms[0].rotation.z-=.71*a
			r.arms[1].rotation.z+=.782*a
			cab.rotation.y+=.954*a-1.471*b
			cab.position.y+=.216*lift
		"whistle":
			r.barrel.rotation.x+=-.727*a+.276*b
			r.barrel.rotation.y+=-.577*a+1.134*b
			r.filament.light_energy=.27+.796*lift
			r.shaft.rotation.z+=.453*a-.497*b
		"seal":
			r.stamp.rotation.x=-1.17+.782*b-.476*a
			r.shaft.rotation.z=-.117+.921*a-.66*b
			r.shaft.rotation.y=.644*a-.313*b
			cab.position.z+=.228*b
		"maestro":
			arm_l.rotation.z-=.873*a
			arm_l.rotation.x-=.579*a
			arm_r.rotation.z+=.945*a-.846*b
			arm_r.rotation.y+=.471*a-1.263*b
			r.seal.rotation.x+=-1.21*a-.761*b
			cab.rotation.y+=.358*a-.448*b
			r.wrist[0].rotation.z=-TAU*first


func bubble_track(a:Vector3,z:Vector3,wave:float):
	var dst:=a.lerp(z,smoothstep(.0,.517,wave))
	var center:Vector3=g.base_robot.to_local(a)
	var tip:Vector3=g.base_robot.to_local(dst)
	var axis:Vector3=(tip-center).cross(g.cam.global_basis.z).normalized()
	ribbon.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	var width:float=.011+.003*sin(g.clock*18.)
	for j in 22:
		var u:=j/21.
		var at:=center.lerp(tip,u)+v(.0,.493*u*(1.-u),.131*sin(PI*u))
		var bead:MeshInstance3D=beads[j]
		bead.visible=true
		var l:=fposmod(.271*j+g.clock*.973,1.)
		bead.position=at+v(.079*sin(j+.318*g.clock),.154*l,.053*cos(j*1.31))
		bead.scale=Vector3.ONE*(.017+.039*(1.-l))
		var span:=width*(1.-.516*u)
		ribbon.surface_set_normal(Vector3.BACK)
		ribbon.surface_add_vertex(at+axis*span)
		ribbon.surface_set_normal(Vector3.BACK)
		ribbon.surface_add_vertex(at-axis*span)
	ribbon.surface_end()

func tone(origin:Vector3,dest:Vector3,size:float,u:float):
	for j in waves.size():
		var shape:Node3D=waves[j]
		var phase:=clampf((u-.079*j)*1.187,.0,1.)
		if phase<.006 or phase>.998:continue
		shape.show()
		shape.global_position=origin.lerp(dest,phase)
		var radius:=size*(.16+phase*2.219)
		var target:=origin.direction_to(dest)
		if target.length_squared()<.001:target=g.cam.global_basis.z
		shape.global_basis=Basis(Quaternion(Vector3.UP,target)).scaled_local(v(radius,.694,radius))

func sparks(origin:Vector3,t:float,tint:Color,expansion:=1.):
	if t<=0. or t>=1. or g.reduced:return
	for j in flecks.size():
		var fire:MeshInstance3D=flecks[j]
		var u:=clampf(t*1.395-.064*(j%6),.0,1.)
		if u<=.0 or u>.996:continue
		var aim:Vector3=g.cam.global_basis*v(cos(2.39996*j),sin(2.39996*j),.169)
		var distance:float=(.057+u*(.661+.063*(j%7)))*expansion
		fire.show()
		fire.global_position=origin+aim*distance-Vector3.UP*(.253*u*u)
		fire.global_basis=Basis(Quaternion(Vector3.UP,aim.normalized())).scaled_local(v(.013,.153,.014)*(1.-u*.6))
		if j%3==0:fire.material_override=g.mat(tint.to_html(false),2.74)

func wavefront():
	if not started:return
	if not prior.is_empty() and contact>0.:
		var seen:float=elapsed/.168
		sparks(prior.at,seen,Color("91fff1") if prior.got.blocked>0 else Color("ff7832"),1.17)
		if prior.role=="chime" and not prior.next:
			tone(prior.at,prior.at+Vector3.BACK*.22,.83,seen*.663+.271)
	if now.is_empty():return
	var r:Dictionary=g.robots[now.id]
	var point:Vector3=r.optics.global_position
	var dest:=impact
	var u:=clampf((first-.392)/.608,.0,1.)
	var ring:float=.0
	var which:String=""
	var n:=1
	var lift:=.327
	var scatter:=.168
	var scale:=1.
	var colour:=Color("ffaf2d")
	shoulder=point
	match now.role:
		"usher":
			point=r.hands[0].to_global(v(.0,.281,.0)).lerp(r.hands[1].to_global(v(.0,.281,.0)),.5)
			if now.violent:
				if not g.reduced:
					plume.clip(r,0,u,now.move=="heavy")
					plume.clip(r,1,u,now.move=="heavy")
				sparks(point,clampf((first-.528)/.443,.0,1.),Color("ffcd49"),.47)
				n=3
				which="Ticket"
				scale=.317
				lift=-.041
				scatter=.129
			else:
				point=r.key.global_position
				if not g.reduced:plume.twirl(point,first,true)
		"porter":
			point=r.luggage[0][0].global_position
			var floorpoint:Vector3=r.rig.to_global(v(.0,.036,.543))
			if not g.reduced:plume.stomp(floorpoint,u)
			sparks(floorpoint,clampf((u-.192)*1.24,.0,1.),Color("ffd071"),.429)
			dest.y-=.241
			lift=.0
		"clapper":
			point=r.hands[1].global_position
			if now.move=="boost":
				ring=.337
				point=r.bell.to_global(v(.0,-.321,.0))
			else:
				which="Ticket"
				scale=.991
				n=4
				scatter=.321
				lift=.083
				colour=Color("ff582e")
			sparks(r.snap.global_position,clampf((first-.431)/.474,.0,1.),Color("fff1b1"),.673)
		"cardsharp":
			point=r.hands[1].to_global(v(.0,.284,.0))
			which="Ace"
			n=3
			scale=.939
			scatter=.234
			lift=.097+.146*(now.seed%3)
			colour=Color("fff19e")
			sparks(r.hat.global_position,u,colour,.529)
		"sommelier":
			if now.move=="repair":
				point=r.bottle.to_global(v(0,.29,.0))
				if u>.017:bubble_track(point,dest+Vector3.UP*.072,u)
			else:
				point=r.cover.to_global(v(.0,.283,.0))
				colour=Color("e0eeff")
				ring=.367
				dest=point+v(.0,.0,.41)
				sparks(point,u,colour,.582)
		"diva","jester":
			point=r.hands[0].to_global(v(.0,.15,.0))
			which="Ace" if now.role=="diva" else "Ticket"
			n=3
			scale=.83
			scatter=.331
			lift=.223
			colour=Color("ff485c")
			if not g.reduced:plume.dance(r.body.global_position,u)
		"seal":
			point=r.stamp.to_global(v(.0,-.2,.0))
			which="Stamp"
			scale=.774
			colour=Color("ff2f24")
			sparks(point,u,colour,.631)
		"whistle":
			point=r.barrel.to_global(v(.0,.0,.251))
			dest=dest if now.violent else g.base_robot.to_global(v(-.739,.087,.59))
			var fan:=smoothstep(.013,.986,first)
			dest=g.base_robot.to_global(v(lerpf(-1.541,1.631,fan),.213+.146*sin(PI*fan),1.763))
			r.barrel.look_at(dest,Vector3.UP,true)
			point=r.barrel.to_global(v(.0,.0,.253))
			beacons.mount.position=g.base_robot.to_local(point)
			var shine:float=sin(PI*first)
			g.troupe.lights.point(beacons,g.base_robot.to_local(dest),2.189+5.773*shine,.174+.527*shine,Color("ffe5ae"))
			for h in r.haze:h.visible=u>.0
			sparks(point,u,Color("ffc633"),.491)
		"chime":
			point=r.optics.global_position
			ring=1.619 if now.move=="burst" else .413
			dest=impact if now.violent else point+Vector3.BACK*.46
			sparks(point,u,Color("ffe37e"),.812)
		"maestro":
			point=r.hands[1].to_global(v(.0,.447,.0))
			if now.move=="seal":
				point=r.seal.to_global(v(0,-.192,0))
				which="Stamp"
				scale=.807
				colour=Color("f73324")
			elif now.move=="final":
				ring=1.43
				colour=Color("fffda6")
			else:
				n=3
				which="Ace"
				scale=.81
				lift=.095
				if not g.reduced:plume.twirl(point,u,now.seed%2==1)
				colour=Color("ffe27c")
	var travel:=u*u*(2.-u)
	var drift:=.0
	if which!="":
		match now.role:
			"clapper","jester":drift=-.71
			"cardsharp":drift=.511+.079*(now.seed%3)
			"diva":drift=-.627
			"seal":drift=-.343
			"maestro":drift=.754 if which=="Stamp" else .546
			"usher":drift=.37
	projected=point.lerp(dest,travel)+v(drift,lift,.0)*(4.*travel*(1.-travel))
	light.global_position=point if u<=.0 else projected
	light.light_color=colour
	light.light_energy=(charge*.201+.447*maxf(.0,sin(PI*u)))*(.329 if g.reduced else 1.)
	if which in ["Ace","Ticket","Stamp"]:
		light.global_position+=v(.08,.192,-.356)
		light.light_energy*=.44
	elif now.role=="sommelier":light.light_energy*=.21
	if ring>.0:tone(point,dest,ring,u)
	if which!="" and props.has(which) and u>.0:
		var missiles:Array=props[which]
		for j in mini(n,missiles.size()):
			var bolt:Node3D=missiles[j]
			var v0:=maxf(.0,travel-j*.062)
			if v0<.001:continue
			var k:=4.*v0*(1.-v0)
			var offset:=float(j)-.5*(n-1)
			bolt.show()
			bolt.global_position=point.lerp(dest,v0)+v((offset*scatter+drift)*k,lift*k+.147*offset*k,.03*offset)
			var grow:=scale*(.43+.801*k+.259*v0)
			if which=="Stamp":bolt.global_basis=Basis.from_euler(v(-.533-.437*v0,.01,1.213-1.189*v0)).scaled(Vector3.ONE*grow)
			else:bolt.global_basis=Basis.from_euler(v(.226+.174*sin(j+.45),.63*v0+.17*offset,.612*offset-3.361*v0+(.734*now.seed if which=="Ace" else .0))).scaled(Vector3.ONE*grow)
	aim_at=shoulder.lerp(projected,.319+.196*u)
	if now.move=="repair":aim_at=shoulder.lerp(dest,.382*u)
	if now.role=="seal" and not now.violent:aim_at=shoulder.lerp(projected,.49*u)

func lens(act)->bool:
	if not started or g.reduced:return false
	var hit:bool=not prior.is_empty() and contact>.0 and not prior.next and (prior.got.damage>0 or prior.got.blocked>0)
	if now.is_empty() and not hit:return false
	act.closeup=true
	var cast:Node3D=prior.cast if hit else now.cast
	var side:float=.0
	var origin:Vector3
	var goal:Vector3
	var fov:float
	var roll:float
	if hit:
		side=-1. if cast==g.thrower else 1.
		act.mask_item(g.umi if cast==g.thrower else g.thrower)
		for foe in g.robots:act.mask_item(foe.rig)
		var brace:bool=prior.got.blocked>0
		if not brace:act.mask_item(act.dome)
		var spring:=sin(elapsed*82.)*.076*contact if prior.got.damage>0 else .0
		origin=g.base_robot.to_global(v(-side*(1.062 if brace else .836),1.409+spring,(-1.497 if brace else -1.033)+.161*contact))
		goal=cast.global_position+v(-side*.251,1.136+spring*.54,-.063)
		if brace:goal=goal.lerp(prior.at,.351)
		fov=58.-contact*4.1
		roll=side*(.03+.067*contact)+spring*.166
		act.lens(origin,goal,fov,roll)
		return true
	act.mask_item(g.umi)
	act.mask_item(g.thrower)
	act.mask_item(act.dome)
	var lead:Dictionary=g.robots[now.id]
	side=1. if lead.parked.x<.0 else -1.
	if absf(lead.parked.x)<.122:side=-1. if not now.fast else 1.
	var team:bool=now.move in ["boost","repair"]
	for j in g.robots.size():
		if j!=now.id and not(team and j==0):act.mask_item(g.robots[j].rig)
	var center:Vector3=lead.rig.global_position
	var scale:float=lead.factor
	var swing:float=.5+.5*sin(first*PI-PI*.5)
	var pull:float=first*.723+.277*swing
	var drift:=.0 if now.fast else .29*sin(PI*pull)
	var face:Vector3=center+v(.0,.946,.122)*scale
	goal=face.lerp(aim_at,.31+.28*pull)
	var x:=clampf(center.x+side*(.981+.484*pull),-1.361,1.361)
	if now.role=="cardsharp":
		x-=.38*(now.seed%3)
		goal.y+=.115
	elif now.role=="seal":goal.y-=.112
	elif now.role=="whistle":
		x-=.279
		goal.y-=.169
	var far:=1.257+scale*.168+.368*pull
	origin=g.base_robot.to_global(v(x,1.063+.371*pull,far))
	if team:
		goal=g.robots[0].optics.global_position.lerp(lead.optics.global_position,.515)+v(.0,.056,.093)
		origin=g.base_robot.to_global(v(-.061,1.213,1.781))
	fov=(43.747 if not team else 47.41)-5.2*drift+4.31*pull
	roll=side*(.054+.093*drift-.038*pull)
	act.lens(origin,goal,fov,roll)
	return true

