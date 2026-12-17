extends RefCounted
# Optical track only. Gameplay, collision tests and target directions still
# use the walker's original transform. A fresh look input cancels the reveal.
var entry_left:=.0
var revealed:=0
var view_left:=.0
var view_film:=false
var sway:=.0
var climb:=.0

func enter(g,at_threshold:bool,roof:bool):
	entry_left=.0
	view_left=.0
	view_film=false
	if roof:return
	var code:int=1<<g.ambient_car
	if g.ambient_car==0 and not g.reveal_seen and g.host.has_method("prepare_film"):
		g.host.prepare_film("A3-01")
	if revealed&code:return
	revealed|=code
	if not at_threshold and not g.fresh:return
	g.sfx("paper")
	# Only stage the establishing pan when the player actually materialises
	# in the car. Walking through an open door already supplies the dolly.
	if not at_threshold:entry_left=.75

func cancel():
	if view_left>0.:
		view_left=0.
		view_film=false
	entry_left=0.

func pane(g,first:bool):
	entry_left=.0
	view_left=1.4
	view_film=first and g.ambient_car==0 and g.host.has_method("insert_film")

func _join(g):
	if is_instance_valid(g):g.wait_cam=.0

func promenade(g,dt:float):
	if g.gone or g.hearing.active or g.roofs or g.lens or g.phase not in ["walk","intro"]:
		cancel()
		return
	var camera:Camera3D=g.cam
	var ease:=.30 if g.reduced else 1.
	if g.host.get("signs") and g.host.signs.get("gal") and g.host.signs.gal.active:entry_left=.0
	if entry_left>0.:
		entry_left=maxf(.0,entry_left-dt)
		var t:=smoothstep(.0,.75,.75-entry_left)
		var off:=minf(.517,maxf(.0,camera.position.x+(.497 if camera.position.z>4.94 else .836)))
		camera.position.x-=ease*off*(1.-t)
		camera.position.z-=ease*sin(PI*t)*.102
		camera.position.y-=ease*.178*(1.-smoothstep(.48,.75,.75-entry_left))
		camera.rotation.y-=ease*.173*(1.-t)
		camera.rotation.x+=ease*.043*(1.-t)
		camera.fov=lerpf(64.,60.+4.*t,ease)
	elif view_left>0.:
		view_left=maxf(.0,view_left-dt)
		if Input.get_vector("left","right","forward","back").length()>.12 or g.hop>.08:
			cancel()
			return
		if view_left<.76 and view_film:
			view_film=false
			g.sfx("chime")
			g.host.insert_film("A3-01",_join.bind(g))

func roof(g,dt:float):
	var camera:Camera3D=g.cam
	var easy:float=.26 if g.reduced else 1.
	var cables:=smoothstep(10.72,14.,g.rx)*(1.-smoothstep(27.,33.,g.rx))
	var boost:float=maxf(clampf(g.velx/8.16,0.,1.)*.49,1. if g.hook else cables*.44)
	sway=lerpf(sway,boost,1.-exp(-dt*7.5))
	climb=lerpf(climb,float(g.hook),1.-exp(-dt*8.4))
	# Match the player and the closest pursuer even on a narrow viewport.
	# The eye is always outside the occupied thickness of the coaches.
	var aspect:float=camera.get_viewport().get_visible_rect().size.aspect()
	var lead:float=lerpf(1.732,1.046,smoothstep(1.412,5.433,g.rx))-.417*smoothstep(32.,37.,g.rx)
	var height:float=1.95+g.ry*.721+cables*.65
	var center:=Vector3(g.rx+lead,g.ry*.724+1.484+cables*.49,.0)
	var jolt:float=.0 if g.reduced else g.shake*.28*sin(g.clock*132)
	var clearance:=maxf(.0,6.141/maxf(.612,aspect)-3.89)
	camera.position=g.chase.to_global(Vector3(center.x,height,6.92+jolt+clearance))
	camera.look_at(g.chase.to_global(center))
	camera.rotate_object_local(Vector3.BACK,-.034*climb*easy)
	camera.fov=56.+easy*10.4*sway
