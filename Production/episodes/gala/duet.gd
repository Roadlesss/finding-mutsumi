extends RefCounted

# The two sleeve meshes and 35 joints are the original performing
# costume. Wrist and Unfold were timed together in the Blender duet.
const CUES:AnimationLibrary=preload("res://episodes/gala/cadenza.tres")
const Spring=preload("res://episodes/gala/spring_damper.gd")
var lens=Spring.new(6.85,.571)
var muscle=Spring.new(5.74,.486)
var skin:MeshInstance3D
var cuff:MeshInstance3D
var bones:Skeleton3D
var rest:Transform3D
var left:=-1
var curl:=-1
var spread:=-1
var hand:=Transform3D.IDENTITY
var fingers:=Vector2.ZERO
var rise:Animation
var turn:Animation
var chord:Animation
var pulse:=32.
var hold:=.0
var last_response:=-1
var arrival:=-1
var serial:=0

func bind(node:MeshInstance3D):
	skin=node
	bones=node.get_parent() as Skeleton3D
	cuff=bones.get_parent().find_child("CuffTie",true,false) as MeshInstance3D
	curl=node.find_blend_shape_by_name("Click")
	spread=node.find_blend_shape_by_name("Unfold")
	for j in bones.get_bone_count():
		var p=bones.get_bone_parent(j)
		if p>=0 and bones.get_bone_parent(p)<0 and String(bones.get_bone_name(j)).ends_with("L"):
			left=j
			break
	if left<0 or cuff==null or spread<0 or curl<0:
		push_error("Nocturne duet requires the matched opera costume")
		return
	rest=bones.get_bone_rest(left)
	rise=CUES.get_animation(&"overture")
	turn=CUES.get_animation(&"curtain")
	chord=CUES.get_animation(&"accent")
	reset()

func reset():
	lens.stop()
	muscle.stop()
	pulse=32.
	hold=.0
	serial=0
	arrival=-1
	last_response=-1
	set_hand(Transform3D.IDENTITY,Vector2.ZERO)

func accent(struck:bool):
	arrival=Engine.get_physics_frames()
	serial+=1
	var side:=1. if serial%2==1 else -1.
	lens.push(Vector3(1.77,.106*side,-.211*side))
	muscle.push(Vector3(4.97,.47*side,-1.061*side))
	pulse=.0
	# A short hold only on the actor's animation. Input, music and the
	# world keep their original clocks throughout the accent.
	hold=.034 if struck else .0

func set_hand(value:Transform3D,flex:Vector2):
	if left<0 or not cuff:return
	hand=value
	fingers=flex
	skin.set_blend_shape_value(curl,flex.x)
	skin.set_blend_shape_value(spread,flex.y)
	var sleeve:=value
	sleeve.origin*=1000.
	cuff.transform=sleeve
	bones.set_bone_pose_position(left,sleeve*rest.origin)
	bones.set_bone_pose_rotation(left,(sleeve.basis*rest.basis).get_rotation_quaternion())

func sample(clip:Animation,track:int,t:float)->Transform3D:
	return Transform3D(Basis(clip.rotation_track_interpolate(track+1,t)),clip.position_track_interpolate(track,t))

func pose(cam:Camera3D,dt:float,elapsed:float,part:float,quiet:bool)->Transform3D:
	var delta:=Transform3D.IDENTITY
	if elapsed<rise.length:delta=sample(rise,0,elapsed)
	var stretch:=Transform3D.IDENTITY
	var flex:=Vector2.ZERO
	if part>.0:
		var t:=part*turn.length
		delta*=sample(turn,0,t)
		stretch=sample(turn,2,t)
		flex.y=clampf(turn.blend_shape_track_interpolate(4,t),.0,1.)
	elif pulse<chord.length:
		var elapsed0=dt*.57 if pulse>.052 and hold>.0 else dt
		if pulse>.052:hold=maxf(.0,hold-dt)
		pulse=minf(chord.length,pulse+elapsed0)
		delta*=sample(chord,0,pulse)
		flex.x=clampf(chord.blend_shape_track_interpolate(5,pulse),.0,1.)
		if last_response<arrival:last_response=Engine.get_physics_frames()
	set_hand(stretch,flex)
	var body:Vector3=muscle.advance(dt)
	var eye:Vector3=lens.advance(dt)
	if quiet:
		delta.origin*=.76 if elapsed>rise.length else 1.
		delta.basis=Basis(Quaternion.IDENTITY.slerp(delta.basis.get_rotation_quaternion(),.744))
		body*=.246
	else:
		cam.rotation+=eye
	delta.origin+=Vector3(body.y*.073,body.x*.088,body.x*.281)
	delta.basis=Basis.from_euler(body)*delta.basis
	return delta
