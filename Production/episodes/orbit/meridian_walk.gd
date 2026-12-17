extends RefCounted

# Arc length is the collision coordinate, not an animation clock. The two
# quarter circles use the same frame as 场景制作/云端歌剧棚/circumference.py.
const STOCK=preload("res://set/reel_stock.gd")
const FLEET=preload("fleet.gd")
const INLAY=preload("waylight.gdshader")
const F:=8.8
const R:=4.8
const L:=F+R*PI*.5
const C:=L+9.4
const T:=C+R*PI*.5
const END:=T+F
const X:=-2.62
const Z:=28.
const H:=19.
const GATE:=END-3.51
const BERTH:=Vector3(X+1.53,H,Z)
const DOCK:=Vector3(0.,12.,3.48)
const BAYS:=[Vector2(5.42,6.96),Vector2(19.73,21.61)]
const FINISH:={
	"blued":["hull","405876"],"brass":["gilded","ba8046"],"burnish":["brushed","596780"],
	"silver":["brushed","d0e2ed"],"gold":["gilded","ffd283"],"carrier":["deck","8596ae"],
	"combat":["deck","4d6385"],"pitch":["hull","1c2439"],"cast":["hull","324059"]
}

var shell:Node3D
var clasp:Node3D
var catch_light:OmniLight3D
var spool:Node3D
var track:ShaderMaterial
var cab:Node3D
var active:=false
var running:=false
var released:=false
var told:=false
var pin:=1.5
var s:=1.5
var speed:=0.
var rise:=0.
var lift:=0.
var grace:=0.
var fall:=0.
var look:=0.
var yaw:=-PI*.5
var facing:=1.
var glint:=0.
var stroke:=0.
var ride:=-1.
var arm:=0.
var joining:=0.
var old_scale:=Vector3.ONE

static func curve(t:float)->Vector3:
	if t<F:return Vector3(X-t,0.,0.)
	if t<L:
		var q:=(t-F)/R
		return Vector3(X-F-R*sin(q),R*(1.-cos(q)),q)
	if t<C:return Vector3(X-F-R,R+t-L,PI*.5)
	if t<T:
		var q:=(t-C)/R+PI*.5
		return Vector3(X-F-R*sin(q),H-R*(1.+cos(q)),q)
	return Vector3(X-F+t-T,H,PI)

static func frame(t:float)->Transform3D:
	var pt:=curve(t)
	return Transform3D(Basis(Vector3.BACK,-pt.z),Vector3(pt.x,pt.y,Z))

func build(g):
	shell=g.group(g.night_set)
	var rim:=STOCK.model("res://episodes/orbit/promenade.cast")
	shell.add_child(rim)
	track=ShaderMaterial.new()
	track.shader=INLAY
	for part:MeshInstance3D in rim.find_children("*","MeshInstance3D",true,false):
		var id:=part.name.get_slice("__",1)
		if id=="starfilm":
			part.material_override=track
			part.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		elif FINISH.has(id):
			var coat:Array=FINISH[id]
			part.material_override=FLEET.metal(coat[0],coat[1],true)
	# Reels hung *behind* the tread stay clear of the runner and the camera.
	for t in [F+.95,L-.97,C+.95,T-.97]:
		var hub:Node3D=g.group(shell)
		hub.transform=frame(t)
		FLEET.make(hub,"LensFrame",Vector3(0.,.05,-1.52),Vector3.ONE*.898,2)
		FLEET.make(hub,"Beacon",Vector3(0.,.05,-1.38),Vector3.ONE*.32,0)
		g.lamp(hub,Vector3(0,1.31,-.84),"91ceff" if t<L else "fa995d",4.61,1.5)
	var latch:Node3D=g.group(shell)
	latch.transform=frame(GATE)
	FLEET.make(latch,"Console",Vector3(.0,0,-.88),Vector3.ONE*.89,3)
	clasp=g.group(latch)
	g.filament(clasp,Vector3(.0,.091,.61),Vector3(.0,1.026,-.69),.032,"ff6048",2.1)
	FLEET.make(clasp,"Lock",Vector3(.0,.625,.0),Vector3.ONE*.29,1)
	spool=FLEET.make(latch,"LensFrame",Vector3(.0,.954,-.95),Vector3.ONE*.435,3)
	catch_light=g.lamp(latch,Vector3(0,1.09,.52),"ff6744",3.81,1.53)
	cab=g.group(shell,BERTH)
	FLEET.make(cab,"ElevatorCar",Vector3(0.,-.009,0.),Vector3.ONE,0)
	cab.rotation.z=-PI
	g.lamp(cab,Vector3(.0,1.61,-.71),"85dfff",3.81,1.53)
	old_scale=g.nyamu.scale
	var saved=g.mem.get("walk16",{})
	var resume:bool=saved is Dictionary and not saved.is_empty()
	if resume:
		pin=clampf(float(saved.get("pin",1.5)),.0,END)
		if _gap(pin):pin=1.5
		released=bool(saved.get("open",false))
		told=bool(saved.get("told",false))
		if not released:pin=minf(pin,GATE-1.23)
	_set_latch()
	# Old sky, planet, flydeck and summit snapshots retain their original spawn.
	if g.summit or g.eclipse.active or g.on_lenses or g.fly_retry or g.remember_pad>=0:return
	if resume or not g.mem.has("pad"):
		enter(g,false)

func _set_latch():
	clasp.visible=not released
	catch_light.light_color=Color("7afcd6" if released else "ff6744")
	track.set_shader_parameter("latch",float(released))

func save(data:Dictionary):
	if active:data["walk16"]={"pin":pin,"told":told,"open":released}

func _gap(where:float)->bool:
	for bay in BAYS:
		if bay.x<where and where<bay.y:return true
	return false

func enter(g,from_floor:bool):
	active=true
	for panel in g.outer_walls:panel.hide()
	g.plate.show()
	g.stop_dance()
	g.action_cd=.0
	g.jump_hold=.0
	g.lock=.0
	g.grounded=true
	g.active_pad=0
	g.air=.0
	g.stride_v=Vector3.ZERO
	g.grace_air=.0
	ride=-1.
	arm=.0
	fall=.0
	grace=.124
	s=-.32 if from_floor else pin
	speed=2.05 if from_floor else .0
	lift=.0
	rise=.0
	stroke=.0
	facing=1.
	yaw=-PI*.5
	look=curve(s).z
	glint=.0
	joining=1. if from_floor else .0
	_show(g,.0,not from_floor)
	g.act("idle",.12,true)

func enlist(g)->bool:
	if active or g.summit or g.active_pad!=0 or not g.grounded or g.eclipse.active:return false
	if absf(g.pos.z-Z)>.722 or g.pos.x>X+.34 or g.stride_v.x>-.5:return false
	enter(g,true)
	g._record_sky()
	return true

func goal(g)->String:
	var cue:="6.floor_goal" if s<F else ("6.wall_goal" if s<C else "6.ceiling_goal")
	g.BOOK.ready()
	return cue if g.BOOK._bank.has(cue) else "6.flight"

func press(g,e:InputEvent):
	if ride>=.0 or fall>.0:return
	if e.is_action_pressed("retry"):
		enter(g,false)
	elif e.is_action_pressed("jump"):
		g.jump_hold=.176
	elif e.is_action_pressed("action"):
		if g.action_cd<=.0:_cut(g)
		elif g.action_cd<.158:g.buffered_cut=.17
	elif e.is_action_pressed("extra") and g.grounded and released and s>END-.83:
		ride=.0
		arm=minf(END+1.48,s)
		speed=.0
		g.stride_v=Vector3.ZERO
		g.plate.hide()
		g.sfx("chime")

func _cut(g):
	g.buffered_cut=.0
	g.jump_hold=.0
	var i:int=g.flourish%3+1 if g.flourish_t>.0 else 1
	g.play_step(i,[.335,.365,.573][i-1])
	stroke=g.flourish_contact

func _lock(g,dt:float):
	if g.buffered_cut>.0:
		g.buffered_cut-=dt
		if g.action_cd<=.0:_cut(g)
	if stroke<=.0:return
	stroke-=dt
	if stroke>.0 or released or not g.grounded or GATE-s>1.64 or facing<.0:return
	released=true
	_set_latch()
	g.ring_contact(false)
	g.spark(frame(GATE)*Vector3(0.,.65,0.),"ffbe64",22,1.19)
	g.burst(frame(GATE)*Vector3(0.,.65,0.),g.MINT,1.32)
	g.tower_freeze=.041
	pin=GATE-.94
	g._record_sky()

func _show(g,dt:float,snap:=false):
	var shoe:=frame(s)
	var ratio:=1.-exp(-dt*9.9)
	look=curve(s).z if snap else lerpf(look,curve(s).z,ratio)
	var up:=Vector3(sin(look),cos(look),0.)
	var gaze:=Vector3(-cos(look),sin(look),0.)
	glint=lerpf(glint,facing,1.-exp(-dt*4.1))
	track.set_shader_parameter("clock",g.clock)
	track.set_shader_parameter("travelled",s)
	g.pos=shoe.origin+shoe.basis.y*lift
	g.nyamu.position=g.pos
	g.nyamu.basis=(shoe.basis*Basis(Vector3.UP,yaw)).scaled_local(old_scale)
	g.floor_mark.transform=shoe
	g.floor_mark.visible=not _gap(s) and lift<1.41 and lift>=.0
	# Locomotion speed is in the arc's tangent frame even on a vertical wall.
	g.stride_v=Vector3(-speed,0.,.0)
	g.air=rise
	var at:=shoe.origin+up*(1.247+clampf(lift*.36,-.61,1.))+gaze*glint*1.28
	var eye:=at+Vector3.BACK*7.57+up*1.197
	joining=maxf(.0,joining-dt*2.44)
	if joining>.0:
		eye=g.cam.position.lerp(eye,1.-exp(-dt*11.3))
	g.cam.position=eye
	g.cam.look_at(at,up)
	g.cam.fov=58.

func _legacy(g):
	active=false
	g.floor_mark.basis=Basis.IDENTITY
	g.nyamu.basis=Basis(Vector3.UP,PI*.5).scaled_local(old_scale)
	g.pos=Vector3(X-s,.012,Z)
	g.nyamu.position=g.pos
	g.active_pad=0
	g.stride_v=Vector3.RIGHT*maxf(1.,-speed)
	g.last_pin=0
	g.grounded=true
	g.air=.0
	g.plate.show()
	g._record_sky()

func advance(g,dt:float):
	if ride>=.0:
		_ride(g,dt)
		return
	if fall>.0:
		fall-=dt
		lift-=dt*2.94
		_show(g,dt)
		if fall<=.0:enter(g,false)
		return
	_lock(g,dt)
	spool.rotate_z(dt*(1.7 if released else .38))
	# Screen left remains forward as the camera rolls. W is also accepted for
	# players coming straight ahead from the tower's exit.
	var axis:=Input.get_vector("left","right","forward","back")
	var drive:float=-axis.x if absf(axis.x)>.008 else -axis.y
	if absf(drive)>.04 and g.action_cd<=.0:facing=signf(drive)
	yaw=rotate_toward(yaw,-PI*.5*facing,dt*15.9)
	var pace:=6.69 if Input.is_action_pressed("sprint") else 5.38
	speed=move_toward(speed,drive*pace,dt*(36. if g.grounded else 19.6))
	grace=.127 if g.grounded else maxf(.0,grace-dt)
	if g.jump_hold>.0 and grace>.0 and stroke<=.0:
		g.jump_hold=.0
		grace=.0
		rise=7.57
		g.grounded=false
		g.act("jump",.793,true)
		g.motion(g.plush,"grab",.75)
		g.sfx("dash")
	# Keep a fall below the lip inside the open bay. Running onto the next
	# tread below the surface cannot resurrect the character through the floor.
	var target:=s+dt*speed
	if lift<-.14 and _gap(s) and not _gap(target):
		speed=.0
		target=s
	s=clampf(target,-1.41,END+.74 if released else GATE-.43)
	if absf(s-target)>.0001:speed=.0
	var falling:=rise<=.0
	rise-=dt*19.4
	lift+=dt*rise
	if not _gap(s) and lift<=.0 and lift>-.18 and falling:
		if not g.grounded and rise< -2.84:
			g.sfx("chime")
			g.burst(frame(s)*Vector3(.0,.065,.0),g.MINT,.65)
			if g.action_cd<=.0:g.act("land",.108,true)
		lift=.0
		rise=.0
		g.grounded=true
		if s<-.94:
			_legacy(g)
			return
		for mark in [7.74,17.33,22.52,34.47]:
			if s>=mark and pin<mark:
				pin=mark
				g._record_sky()
	else:
		g.grounded=false
		if lift< -2.36:
			fall=.286
			g.sfx("paper")
			g.motion(g.plush,"shock",.49)
	if s>F+2.6 and not told:
		told=true
		if not g.eclipse.spoken:g.host.voice("6.orbit")
		g.eclipse.spoken=true
	if not released and s>GATE-3.17:
		g.hud_line=g.key("action")+"   "+g.BOOK.text("6.cable")
	elif released and s>END-1.78:
		g.hud_line=g.key("extra")+"   "+g.BOOK.text("key.6.shuttle")
	elif s<.996 and g.BOOK._bank.has("key.6.fly_side"):
		g.hud_line=g.key("right")+"   "+g.BOOK.text("key.6.fly_side")
	else:
		for edge in BAYS:
			var until:float=edge.x-s if facing>.0 else s-edge.y
			if until>-.219 and until<3.58 and g.grounded:
				g.hud_line=g.key("jump")+"   "+g.BOOK.text("key.6.dodge")
	_show(g,dt)

func _ride(g,dt:float):
	ride+=dt
	var roll:=PI+PI*smoothstep(.95,3.66,ride)
	var board:=smoothstep(.0,.573,ride)
	var travel:=smoothstep(.63,4.975,ride)
	var step_off:=smoothstep(5.0,5.69,ride)
	var deck:=BERTH.lerp(DOCK,travel)
	# Fly over the planet route. Half a turn clears the starting gantry
	# before the vehicle descends to the front edge of the summit.
	deck.y+=sin(travel*PI)*3.44
	deck.x+=sin(travel*PI)*3.57
	cab.transform=Transform3D(Basis(Vector3.BACK,-roll),deck)
	var at:=frame(arm).origin.lerp(deck,board).lerp(Vector3(0.,12.,1.41),step_off)
	var offset:Vector3=g.pos
	g.pos=at
	g.stride_v=Vector3(offset.distance_to(at)/dt if ride<.6 or ride>=5. else .0,0,0)
	g.nyamu.position=at
	yaw=rotate_toward(yaw,-PI,dt*3.4)
	g.nyamu.basis=(cab.basis*Basis(Vector3.UP,yaw)).scaled_local(old_scale)
	g.floor_mark.transform=Transform3D(cab.basis,at)
	var up:=cab.basis.y
	var show_bridge:=smoothstep(3.31,5.58,ride)
	var focus:=at+up*1.247-cab.basis.x*glint*(1.-smoothstep(.0,.82,ride))*1.28
	var eye:=focus+Vector3.BACK*7.57+up*1.197
	g.cam.position=eye.lerp(at+Vector3(0.,3.94,5.51),show_bridge)
	g.cam.look_at(focus.lerp(at+Vector3(0.,1.29,-1.91),show_bridge),up)
	g.cam.fov=58.+3.5*show_bridge
	if step_off<1.:return
	active=false
	g.nyamu.basis=Basis(Vector3.UP,PI).scaled_local(old_scale)
	g.floor_mark.basis=Basis.IDENTITY
	g.active_pad=9
	g.last_pin=9
	g.summit=true
	g.plate.hide()
	g.stride_v=Vector3.ZERO
	g.grounded=true
	g.air=.0
	g.host.mark("ACH_EXPLORE_05")
	g.motion(g.plush,"relief",2.18)
	g._record_sky()
