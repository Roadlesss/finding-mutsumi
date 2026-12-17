extends RefCounted
# The player looks into the cabinet's own curved screen. The board never
# switches to a duplicate playfield when the camera pushes up to the glass.
const BOOK=preload("res://wording.gd")
const FRONT=Vector3(.0,1.26,.247)
const BIND=preload("res://prologue/midway/midway.gd")
var g
var cabinet:Node3D
var board
var active:=false
var saved_pose:=Transform3D.IDENTITY
var saved_view:=60.
var was_prop:=false
var handheld:Node3D
var raised:=false
var entering:=.0
var opening:=false
var delay:=.0
var returning:=false
var ease:=.0
var ambient:=.0
var last:=.0
var save_at:=.0

func mount(owner,parent:Node3D,location:Vector3,angle:float):
	g=owner
	cabinet=Node3D.new()
	cabinet.name="Arcade"
	parent.add_child(cabinet)
	cabinet.position=location
	cabinet.rotation.y=angle
	board=BIND.new()
	board.setup(g,cabinet)
	var collision:=StaticBody3D.new()
	var solid:=CollisionShape3D.new()
	var dims:=BoxShape3D.new()
	dims.size=Vector3(.789,1.861,.798)
	solid.shape=dims
	solid.position=Vector3(0.,.931,0.)
	cabinet.add_child(collision)
	collision.add_child(solid)
	g.hot(cabinet,FRONT,.551,_use,2.493)
func in_reach()->bool:
	if active or delay>.0 or not is_instance_valid(cabinet) or not cabinet.is_visible_in_tree():return false
	if g.chapter!=1 or g.lens or not g.port or g.port.sea or g.port.busy():return false
	var offset:Vector3=cabinet.to_local(g.cam.global_position)
	if offset.z<.429 or absf(offset.x)>1.722:return false
	var d:Vector3=cabinet.to_global(FRONT)-g.cam.global_position
	if d.length()>2.47 or d.dot(-g.cam.global_basis.z)<0.:return false
	return d.cross(-g.cam.global_basis.z).length()<.551+.033*d.length()
func prompt()->String:
	return g.prompt_label("extra")+" "+BOOK.text("key.1.coin")+"    "+g.prompt_label("left")+"/"+g.prompt_label("right")+" "+BOOK.text("key.1.mode")
func _use(browse:=false):
	if not in_reach():return
	active=true
	returning=false
	opening=true
	entering=.0
	ease=.0
	saved_pose=g.cam.global_transform
	saved_view=g.cam.fov
	g.player.velocity=Vector3.ZERO
	g.buffer=.0
	g.duck_buffer=.0
	was_prop=is_instance_valid(g.prop) and g.prop.visible
	if was_prop:g.prop.hide()
	handheld=g.port.talent.hands if g.port.talent else null
	raised=is_instance_valid(handheld) and handheld.visible
	if raised:handheld.hide()
	if g.host:g.host.capture(false)
	board.credit()
	board.selecting=browse
	if browse:board.choose()
	else:g.sfx("cab_coin")

func _save_result():
	var old:=int(g.flags.get("midway_best",0))
	board.best=maxi(board.best,board.points)
	if board.points>old:
		g.flags["midway_best"]=board.points
		g.request_save()
func _leave():
	if returning:return
	returning=true
	opening=false
	if board.mode>0:_save_result()
	board._music()
	board.selecting=false
	board.show_demo()
	g.sfx("cab_leave")
func _restore():
	if not active:return
	g.cam.global_transform=saved_pose
	g.cam.fov=saved_view
	if is_instance_valid(g.prop):g.prop.visible=was_prop
	if is_instance_valid(handheld):handheld.visible=raised
	g.player.velocity=Vector3.ZERO
	if g.host:g.host.capture(true)
	active=false
	returning=false
	delay=.393
func _begin_round():
	if board.mode==2:_save_result()
	board.selecting=false
	board.credit()
	g.sfx("cab_coin")
	# A quick confirm during the dolly is accepted once. The countdown and
	# music wait until we actually reach the screen.
	if not opening:
		board.start()
		save_at=3.

func input(e:InputEvent)->bool:
	var mouse:=e is InputEventMouseButton
	var wheel:bool=mouse and e.pressed and e.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]
	var browse:bool=wheel or e.is_action_pressed("left") or e.is_action_pressed("right")
	var confirm:bool=e.is_action_pressed("extra") or (mouse and e.is_action_pressed("action"))
	if not active:
		if not (browse or confirm) or not in_reach():return false
		# Preserve strafing past the machine. A deliberate press while looking
		# at the glass from a standstill opens the selector without a credit.
		if browse and not wheel and g.player.velocity.length_squared()>.09:return false
		_use(browse)
		return active
	if returning:return true
	if e.is_action_pressed("alt_action") or (mouse and e.is_action_pressed("lens")):
		_leave()
		return true
	if board.selecting or board.mode==2:
		if browse:
			board.choose()
			return true
		# Suppress the last shot carrying over into a restart, but never drop
		# an explicit confirmation or retry immediately after the score lands.
		var safe_to_fire:bool=board.selecting or board.outcome_age>.382
		if e.is_action_pressed("retry") or e.is_action_pressed("extra") or (safe_to_fire and (confirm or e.is_action_pressed("jump"))):
			_begin_round()
	elif not opening:
		board.handle(e)
	return true
func _notice_cabinet():
	if g.flags.get("midway_seen",false) or not g.host or g.lens or g.port.busy():return
	var delta:Vector3=cabinet.to_global(FRONT)-g.cam.global_position
	if delta.length_squared()>3.2*3.2 or cabinet.to_local(g.cam.global_position).z<.28:return
	if delta.dot(-g.cam.global_basis.z)<.28*delta.length():return
	# A higher-priority call may own the speaking channel. Only consume the
	# one-time cue once it has actually been accepted, while still in view.
	if not g.port.voice("1.cabinet_near",3.56):return
	g.flags["midway_seen"]=true
	g.request_save()

func tick(dt:float)->bool:
	if not is_instance_valid(cabinet):return false
	delay=maxf(.0,delay-dt)
	if not cabinet.is_visible_in_tree():
		if active:
			_leave()
			_restore()
		return false
	ambient+=dt
	if not active:
		if g.cam.global_position.distance_squared_to(cabinet.global_position)<126. and ambient-last>.038:
			_notice_cabinet()
			board.best=board.personal()
			board.attract(minf(.095,ambient-last))
			last=ambient
		return false
	entering=move_toward(entering,.0 if returning else 1.,dt*(2.786 if returning else 1.824))
	var desired:=cabinet.global_transform*Transform3D(Basis.from_euler(Vector3(-.096,0.,0.)),FRONT+Vector3(.0,.086,.896))
	ease=smoothstep(.0,1.,entering)
	g.cam.global_transform=saved_pose.interpolate_with(desired,ease)
	var ar:float=g.cam.get_viewport().get_visible_rect().size.aspect()
	var framing:=rad_to_deg(2.*atan(tan(deg_to_rad(17.2))*maxf(1.,1.296/maxf(.12,ar))))
	g.cam.fov=lerpf(saved_view,framing,ease)
	if entering>=1. and opening:
		opening=false
		if not board.selecting:
			board.start()
			save_at=3.
	if returning:
		if entering<=.0:_restore()
		return true
	if board.selecting:
		board.attract(dt)
		return true
	if opening:return true
	var before:int=board.mode
	var sky:int=board.wave
	var place:int=board.standing()
	var prior_points:int=board.points
	board.step(dt)
	# Only the current credit qualifies. A stored high score can already
	# lead the display, and tying the top house score does not win.
	if before==1 and prior_points<=board.MARKS[0] and board.points>board.MARKS[0]:
		if g.host:g.host.mark("arcade_crown")
	# Immediately flush a promotion, settlement, capped score or wave. Throttle
	# the remainder to avoid a disk write per collectible. Leaving always saves.
	if before==1 and (board.mode==2 or board.wave!=sky or board.standing()<place or board.total_time>=save_at or (board.points==board.CAP and board.best<board.CAP)):
		save_at=board.total_time+3.
		_save_result()
	return true
