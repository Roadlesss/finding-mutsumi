extends "res://prologue/atelier.gd"
# The only Tomori in the school. The tin stays in her arms during every transition.
var school
var root:Node3D
var who
var tin:Node3D
var rest:=Vector3(-23.728,1.82,6.463)
var time:=0.
var danger:=0.
var alarm:=0.
var making_room:=0.
var emotion:="worried"
var carry:=0.
var walk:=0.
var handed:=0.
var relief:=0.
var back:Node3D
var finger:=0.
var nod:=0.
var shoulder:=0.
var distance:=0.
var gaze:Vector3
var last_pos:=Vector3.INF
var left:=false
var last_stride:=0.
var twitch:=0.
var book_cover
var contact:=Vector3.ZERO
var support:StaticBody3D
var glow:OmniLight3D
var listening_at:=Vector3.INF
var listen_for:=.0
var listen_age:=2.
var startled:=.0
var listening:=.0
var pinch:=.0
var side:=.0
var wary:=false
var thanks:=.0
var attention:=Vector2.ZERO
var travelling:=.0
var stopped:=.0
var last_bearing:=Vector3.ZERO
const Hand=preload("res://prologue/campus/measure.gd")
const GOLD_TIN="metal/cd9a60"
const SPRUCE="metal/24556a"
const BINDING="9f4058"

const Enamel=preload("res://prologue/campus/pigment.gd")
func _press(at:Vector3,d:Vector3,r:float,col:String):
	var part=bezel(tin,at,d,r,col)
	var kind=1 if col==GOLD_TIN else (4 if col==BINDING else (0 if col==SPRUCE else 3))
	part.material_override=Enamel.pressed(part.mesh,kind,Color(col.get_file()))
func mount(level,n:Node3D):
	school=level
	g=level.game
	root=n
	root.global_position=rest
	root.rotation.y=1.414
	who=root.get_node_or_null("Player_tomori")
	if not who:
		who=body(root,"tomori",Vector3.ZERO)
		who.name="Player_tomori"
	who.position.y=.016
	who.set_gel(Color("d8e2fa"),.224)
	# The broad bounce wraps the skin. Exclude only the narrow overdriven
	# spot, which is reserved for damp masonry at stalking distances.
	if who.has_method("layers"):who.layers(1<<11)
	Hand.dress(who,"Tin")
	_cuff_bind()
	Hand.fingers(who,1.)
	who.set_meta("custom_fingers",true)
	who.set_meta("contact_wrists",true)
	who.portrait_pose=perform
	who.play("worried",9999.)
	who.posture="crouch"
	gaze=g.cam.global_position
	who.gaze=gaze
	# The pressed lid, exposed music and mended corner are legible in close-up.
	tin=group(root,Vector3(0,.645,.275),"SongTin")
	_press(Vector3.ZERO,Vector3(.269,.219,.085),.022,SPRUCE)
	for side in [-1.,1.]:
		_press(Vector3(0,0,side*.041),Vector3(.274,.222,.013),.023,GOLD_TIN)
	_press(Vector3(0,0,.047),Vector3(.264,.212,.012),.018,SPRUCE)
	_press(Vector3(0,.003,.055),Vector3(.226,.163,.004),.016,"e4cfac")
	# The cover holds a cut-down stave from the same print as the open piano.
	var leaf=preload("res://prologue/campus/scores/folio.gd").put(tin,6,Vector3(.0,.005,.0574),.213,.151)
	leaf.material_override=leaf.material_override.duplicate()
	leaf.material_override.set_shader_parameter("curl",.0011)
	leaf.material_override.set_shader_parameter("excerpt",true)
	for i in 3:
		_press(Vector3(.0,.102+i*.008,.012-i*.014),Vector3(.206,.067,.003),.006,IVORY)
	_press(Vector3(-.113,.06,.062),Vector3(.026,.079,.005),.007,BINDING)
	for j in [-1.,1.]:_press(Vector3(.065*j,-.113,0),Vector3(.041,.014,.054),.005,GOLD_TIN)
	# Preserve a 30 cm stand-off from the wardrobe and the player's near clip.
	support=wall(root,Vector3(0,.391,.09),Vector3(.373,.744,.384))
	support.add_to_group("escort_dynamic")
	glow=light(root,Vector3(-.19,1.27,.472),"efd6bf",.0,1.29)
	glow.add_to_group("task_light")
	for part in tin.find_children("*","GeometryInstance3D",true,false):part.layers=1<<11
	last_pos=root.global_position

func _orient(person,part:String,euler:Vector3,amount:=1.):
	var id=person.ids[part]
	var sk:Skeleton3D=person.sk
	var pose=sk.get_bone_global_pose(id)
	pose.basis=pose.basis.slerp(Basis.from_euler(euler),clampf(amount,.0,1.))
	sk.set_bone_global_pose(id,pose)

const Embrace=preload("res://prologue/campus/embrace.gd")

# Cues never touch her wrists, digit keys or the chest-relative tin.
# Hold on the actual source of a noise, then check back with the player.
func quiet():
	listening_at=Vector3.INF
	listen_for=.0
	listen_age=2.
	startled=.0
	listening=.0
	pinch=.0
	side=.0
	wary=false
	thanks=.0
	handed=.0
	travelling=.0
	stopped=.0
	last_bearing=Vector3.ZERO
	gaze=g.cam.global_position
	who.gaze=gaze
	attention=who.focus

func turn_to_sound(at:Vector3,strong:=false):
	if not root.visible or handed>.05 or root.global_position.distance_squared_to(at)>14.*14.:return
	# A single footfall can be registered more than once during a turn.
	if listen_age<(.23 if strong else .87):return
	listening_at=at
	listen_for=1.37 if strong else .97
	listen_age=.0
	startled=1. if strong else .28
	side=clampf(root.to_local(at).x*1.46,-1.,1.)
	if strong and who.blink>.11:who.blink=.024

func _take_cover(dt:float,night:bool,threat:float,speed:float):
	if not night:return
	listen_age+=dt
	var guard:bool=school.shadow.visible and threat>.08
	if not wary and threat>.415:
		wary=true
		if guard:turn_to_sound(school.shadow.global_position+Vector3.UP*1.54,true)
	elif threat<.248:wary=false
	# A direction change during walking is not a stop. Wait for her weight
	# to settle, then look along the last stretch of corridor she crossed.
	if speed>.48:
		travelling+=dt
		stopped=.0
		var movement:=root.global_position-last_pos
		if movement.length_squared()>.00001:last_bearing=movement.normalized()
	else:
		stopped+=dt
		if stopped>.113:
			if travelling>.236 and listen_age>=.87:
				var glance:=root.global_position+Vector3.UP*1.03-last_bearing*1.38
				if guard:glance=school.shadow.global_position+Vector3.UP*1.54
				else:glance+=root.global_basis.x*(.75 if last_bearing.x<.0 else -.75)
				turn_to_sound(glance)
			travelling=.0
	var hear:=smoothstep(.03,.198,listen_age)*(1.-smoothstep(listen_for-.32,listen_for,listen_age))
	listening=hear if handed<.05 else .0
	pinch=startled*smoothstep(.0,.058,listen_age)*(1.-smoothstep(.085,.36,listen_age))

func _follow(target:Vector3,dt:float):
	# The shared aim driver subtracts standing eye height. Account for the
	# crouch here, in actor space. Ease the angles rather than lerping a
	# point through her head when the source passes behind her.
	var height:float=who.HEIGHT.get("tomori",1.55)*.89
	var local:Vector3=who.to_local(target)-Vector3.UP*(height-.327*(1.-carry))
	var range0:=maxf(.17,Vector2(local.x,local.z).length())
	var yaw:=clampf(atan2(local.x,maxf(.17,local.z)),-.971,.971)
	var pitch:=clampf(atan2(local.y,range0),-.647,.594)
	var wish:=attention.lerp(Vector2(yaw,pitch),1.-exp(-dt*(7.4+6.3*listening)))
	attention=attention.move_toward(wish,dt*(3.77+2.61*listening))
	var axis:=Vector3(sin(attention.x),tan(attention.y),cos(attention.x))
	gaze=who.to_global(Vector3.UP*height+axis*range0)
	who.gaze=gaze

const Fold=preload("res://prologue/reach_arc.gd")
var after_dark:=false
# The shins of this Costume skin drive only the four sock pieces. Give
# the ribbed cuffs room at both ankles while the old seated shoe morph
# is active. The performer's original skin and skeleton remain shared.
var socks:MeshInstance3D
var seated_id:=-1
var cuffs:Array=[]
var drape:Array=[]
var last_seated:=-1.
var photo_look:=.0
var cuff_pose:=-1.
func _cuff_bind():
	socks=who.figure.find_child("Costume",true,false) as MeshInstance3D
	if not socks or not socks.skin:return
	seated_id=socks.find_blend_shape_by_name("seated_drape")
	if seated_id<0:return
	socks.skin=socks.skin.duplicate()
	var sk:Skeleton3D=who.sk
	for i in socks.skin.get_bind_count():
		var id:=socks.skin.get_bind_bone(i)
		if id<0:id=sk.find_bone(socks.skin.get_bind_name(i))
		if id<0:continue
		var label:=String(sk.get_bone_name(id))
		if label.begins_with("Gore") or label.begins_with("Sweep"):
			drape.append([i,id,socks.skin.get_bind_pose(i)])
		if label not in ["Shin.L","Shin.R"]:continue
		var pivot:=sk.get_bone_rest(sk.find_bone("Foot"+label.right(2))).origin
		var stretch:=Basis.from_scale(Vector3(1.153,1.,1.204 if label=="Shin.L" else 1.245))
		var tuck:=Vector3(0.,0.,-.0055 if label=="Shin.L" else .0059)
		var free:=socks.skin.get_bind_pose(i)
		var tucked:=Transform3D(stretch,pivot-stretch*pivot+tuck)*free
		cuffs.append([i,free,tucked])

func _settle(person,w:float):
	if seated_id>=0:
		var blend:=socks.get_blend_shape_value(seated_id)
		if not is_equal_approx(blend,cuff_pose):
			for fit in cuffs:socks.skin.set_bind_pose(fit[0],fit[1].interpolate_with(fit[2],blend))
			cuff_pose=blend
	if w<=.0003:
		if last_seated>.0:
			for piece in drape:socks.skin.set_bind_pose(piece[0],piece[2])
			last_seated=.0
		return
	var sk:Skeleton3D=person.sk
	# Keep the torso, sleeve and both tin contacts in their authored local frame.
	# Place the hips above the folded heels. Solve the two thighs first, then
	# run the shins backwards along the actual rug rather than straight down.
	var cloth:Array[Transform3D]=[]
	for part in drape:cloth.append(sk.get_bone_global_pose(part[1]))
	var base:int=person.ids.Pelvis
	var seat:=sk.get_bone_global_pose(base)
	seat.origin=seat.origin.lerp(Vector3(.003,.218,-.042),w)
	seat.basis=seat.basis.orthonormalized().slerp(Basis.IDENTITY,w)
	sk.set_bone_global_pose(base,seat)
	for i in 2:
		var side_name:=".L" if i==0 else ".R"
		var side_x:=1. if i==0 else -1.
		var thigh:int=person.ids["Thigh"+side_name]
		var shin:int=person.ids["Shin"+side_name]
		var foot:int=person.ids["Foot"+side_name]
		var toe:int=person.ids["Toe"+side_name]
		var hip:=sk.get_bone_global_pose(thigh).origin
		var b:=sk.get_bone_rest(shin).origin
		var c:=sk.get_bone_rest(foot).origin
		var floor_offset:=.014 if after_dark else .0
		var knee:=Vector3(side_x*.055,.041+floor_offset,hip.z)
		knee.z+=sqrt(maxf(.0001,b.length_squared()-hip.distance_squared_to(knee)))
		var ankle:=Vector3(side_x*.067,.069+floor_offset,knee.z)
		ankle.z-=sqrt(maxf(.0001,c.length_squared()-knee.distance_squared_to(ankle)))
		var upper:=Basis(Quaternion(b.normalized(),hip.direction_to(knee)))
		var lower:=Basis(Quaternion(c.normalized(),knee.direction_to(ankle)))
		var shoe:=Basis(Vector3.UP,-side_x*.113)*Basis(Vector3.RIGHT,2.34)
		var turns:=[seat.basis.transposed()*upper,upper.transposed()*lower,lower.transposed()*shoe,Basis.IDENTITY]
		var chain:=[thigh,shin,foot,toe]
		for j in 4:
			var prev:=sk.get_bone_pose_rotation(chain[j])
			sk.set_bone_pose_rotation(chain[j],prev.slerp(turns[j].get_rotation_quaternion(),w))
	# Project the sitting pleats down around the tucked knees. The private
	# Costume skin alone receives this transform; no scale enters the rig.
	for i in drape.size():
		var part:Array=drape[i]
		var now:=sk.get_bone_global_pose(part[1])
		var fold:=Transform3D(Basis.from_scale(Vector3(1.037,.504,1.)),Vector3(.0,-.011,.0))
		var seat_space:=now.interpolate_with(cloth[i],w)
		var adjusted:=Transform3D.IDENTITY.interpolate_with(fold,w)*seat_space
		socks.skin.set_bind_pose(part[0],now.affine_inverse()*adjusted*part[2])
	last_seated=w

func perform(person):
	if not is_instance_valid(root) or not root.is_visible_in_tree() or not is_instance_valid(tin):return
	var t=time
	var shiver=(.008*sin(t*37.86)+.013*sin(t*28.66)+.006*cos(t*45.))*alarm
	var gulp:float=smoothstep(.42,.99,sin(t*2.06))*danger
	var breath=sin(t*(3.36+alarm))*.026+shiver
	# The library crouch is a crawl. Lift the chest while preserving planted heels and knees.
	var bend=.283+danger*.41+shiver+.114*gulp+breath
	var sway=sin(t*1.995)*.044+shiver
	var take=1.-carry
	_settle(person,take)
	_orient(person,"Chest",Vector3(bend,.11*sin(t*2.01)+shiver,-.052+sway),take)
	_orient(person,"Neck",Vector3(.085+danger*.286+.053*pinch,.32*person.focus.x+shiver,.02+.038*side*listening),take)
	var look0=clampf(person.focus.x*.682,-.661,.661)
	var flinch=danger*.303+.185*gulp
	var nodding=nod*sin((1.-nod)*PI)
	_orient(person,"Head",Vector3(-.124-person.focus.y*.31+flinch+.201*nodding+shiver+.091*pinch-.048*listening,look0+shiver,-.081+sway+.091*side*listening),take)
	var posture=clampf(take*(.3333+.606*danger+.061*gulp+.246*photo_look),.0,1.)
	Embrace.play(person,tin,posture,minf(1.,handed*1.18))
	contact=tin.to_global(Vector3(.046,-.04,.086))

func tick(dt:float,night:bool,threat:float,velocity:float):
	if not is_instance_valid(who) or not root.visible:return
	time+=dt
	if after_dark!=night:
		after_dark=night
		if night:who.set_gel(Color.WHITE,1.)
		else:who.set_gel(Color("d8e2fa"),.224)
	_take_cover(dt,night,threat,velocity)
	last_pos=root.global_position
	nod=maxf(0.,nod-dt*1.31)
	if handed>0.:handed=maxf(0.,handed-dt*1.17)
	thanks=maxf(.0,thanks-dt)
	var f=1.-exp(-dt*9.)
	danger=lerpf(danger,threat,f)
	alarm=lerpf(alarm,1. if night else 0.,f)
	walk=lerpf(walk,velocity,f)
	carry=lerpf(carry,1. if walk>.5 else .0,1.-exp(-dt*10.))
	who.velocity=walk
	# Her expression follows the memory. Entering the broadcast room alone does not resolve it.
	var kept=school.props and school.props.returned
	var exposed=school.props and school.props.held
	relief=move_toward(relief,1. if kept else (.47 if exposed else .0),dt*1.38)
	glow.light_color=Color("efd6bf").lerp(Color("ffc584"),relief)
	glow.light_energy=(.164+.333*relief) if night else .0
	var mood="fear" if night and wary else ("idle" if kept or school.asked else "worried")
	# The closed-eye smile belongs to the moment the reel lands in the
	# tin. Reopen her eyes for the rest of the line and future patrols.
	if thanks>0. and handed<.36:mood="relief" if thanks>2.58 else "smile"
	if photo_look>.287 and threat<.38:mood="smile"
	if pinch>.56 and handed<.05:mood="surprise"
	if who.mode!=mood:who.play(mood,9999.)
	who.posture="run" if walk>2.36 else ("jog" if walk>.54 else "crouch")
	var target:Vector3=g.cam.global_position
	if kept and handed>.225:target=tin.global_position
	elif not kept and exposed and school.props.keepsakes.projection:target=school.props.keepsakes.screen.global_position
	elif photo_look>.01:target=g.cam.global_position
	elif night and listen_age<listen_for-.13:target=listening_at
	elif night and wary and school.shadow.visible and threat>.61:target=school.shadow.global_position+Vector3.UP*1.69
	_follow(target,dt)
	if walk>.24:
		last_stride+=walk*dt
		if last_stride>.997:
			last_stride=0.
			g.sounds.point(root,"step"+str(int(time*2.05)%4),-15.,1.19,9.7)

