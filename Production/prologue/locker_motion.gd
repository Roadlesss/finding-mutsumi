extends RefCounted
# A screen-space jump would put the camera through a closed door. Both
# directions now pass the same point in front of the threshold, with the
# leaf clear of that point before the eye crosses it.
var elapsed:=-1.
var exiting:=false
var torn:=false
var pending:=false
var start:=Transform3D()
var fov:=55.
var angular:=-.24
var leaf:Node3D
var cab:Node3D
var outside:=Transform3D()
var reach:=Vector3.ZERO
var clang:=false

func enter(q):
	torn=false
	elapsed=.0
	exiting=false
	pending=false
	clang=false
	leaf=q.extra_door if q.extra_door else q.door
	cab=leaf.get_parent()
	start=q.g.cam.global_transform
	fov=q.g.cam.fov
	angular=leaf.rotation.y
	reach=leaf.to_global(Vector3(-.026,1.191,.729))
	outside=Transform3D(cab.global_basis*Basis(Vector3.UP,-PI*.5),cab.to_global(Vector3(-1.441,1.364,.10)))
	q.hand.hands.show()
	q.hand.use("door",reach,.458)

func leave(q):
	if exiting:return
	if elapsed>=.0:
		pending=true
		return
	exiting=true
	elapsed=.0
	clang=false
	q.breath_held=false
	q.hand.hands.show()
	q.hand.use("door",leaf.to_global(Vector3(.016,1.239,.741)),.471)
	q.g.sounds.point(leaf,"door",-12.58,.83,8.2)

func wrench(q):
	if torn:return
	torn=true
	q.g.sounds.point(leaf,"slam",-6.,.624,10.)
	leave(q)

func abort():
	torn=false
	elapsed=-1.
	pending=false
	exiting=false
	if is_instance_valid(leaf):leaf.rotation.y=angular

func update(q,dt:float):
	if elapsed<.0:return
	var cam:Camera3D=q.g.cam
	elapsed+=dt
	var duration:=1.138 if not exiting else (.429 if torn else .918)
	var t:=clampf(elapsed/duration,.0,1.)
	var motion:=1.-t if exiting else t
	var opened:=smoothstep(.014,.321,motion)*(1.-smoothstep(.701,.99,motion))
	var rest:=lerpf(angular,-.021,smoothstep(.469,.566,motion))
	leaf.rotation.y=lerpf(rest,-1.462,opened)
	q.hand.aim=leaf.to_global(Vector3(.0,1.18,.737))
	# Keep the first-person hand on the latch while it is on this side.
	if t>.359:q.hand.hands.hide()
	var target:=cam.global_transform
	var path:=start.interpolate_with(outside,smoothstep(.01,.382,motion))
	var head:=outside.origin.lerp(target.origin,smoothstep(.378,.714,motion))
	var turn:=smoothstep(.449,.903,motion)
	var blend:=outside.interpolate_with(target,turn)
	if motion>.38:
		path=blend
		path.origin=head
	cam.global_transform=path
	cam.fov=lerpf(fov,44.,smoothstep(.42,.988,motion))
	if not clang and t>.941:
		clang=true
		q.g.sounds.point(leaf,"tap0",-14.,.742,7.)
	if t<1.:return
	elapsed=-1.
	if exiting:
		exiting=false
		var forced:=torn
		q._emerge()
		if forced:
			q.s.pursuit.safe=.0
			q.s.pursuit.noise_at(q.watch_pos,2.633,true)
			if q.s.shadow.global_position.distance_to(q.watch_pos)<2.681 and not q.duck_cut.begin(q):q.capture()
	else:
		q.g.record("locker:sealed")
		q.g.flags["hide_learned"]=true
		if pending:
			pending=false
			leave(q)
