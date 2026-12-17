extends RefCounted
# The tip in the board's sightline is the same point as the chalk contact
# in the sculpt. The wrist, knit sleeve and chalk turn about that point.
const TIP:=Vector3(-.087,-.005,-.047)
const TAIL:=Vector3(.016,.016,.010)
const FIT=preload("res://actors/hands.gd")
const FINGERS:=1<<19
const SEA:="1e776e"

static func bind(board):
	var grip:Node3D=board.group(board.g.cam,Vector3(0,0,-.21),"ChalkGrip")
	board.fingers=grip
	board.tip=FIT.install(grip,"chalk")
	board.mouth=TIP
	board.beam(grip,TIP,TAIL,.0056,"fff6db",.131)
	board.beam(grip,TIP.lerp(TAIL,.64),TAIL,.00612,SEA,.076)
	board.beam(grip,TIP.lerp(TAIL,.637),TIP.lerp(TAIL,.689),.0063,"fff0c5",.16)
	board.ball(grip,TIP,Vector3(.0046,.0051,.004),"fffdf6",.54)
	board.beam(grip,TIP.lerp(TAIL,.956),TIP.lerp(TAIL,.97),.00626,"cbb279",.071)
	board.ball(grip,TAIL,Vector3.ONE*.00608,"2c8176",.096)
	if board.tip:
		for i in board.tip.mesh.get_surface_count():
			var mat=board.tip.get_surface_override_material(i)
			if mat is ShaderMaterial:mat.set_shader_parameter("portrait",true)
	for n in grip.find_children("*","MeshInstance3D",true,false):
		n.layers=FINGERS
		n.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	grip.hide()

static func write(board,world:Vector3,w:float,flex:float):
	var grip:Node3D=board.fingers
	grip.visible=w>.015
	if not grip.visible:return
	var at:Vector3=board.g.cam.to_local(world)
	var local_tip:=at*(-.458/minf(-.178,at.z))
	var roll:=clampf(local_tip.x*.54,-.17,.17)
	grip.rotation=Vector3(-.112+.07*flex,.454,-.157+.063*sin(flex)+roll)
	grip.position=local_tip-grip.basis*TIP+Vector3(.112,-.442,.035)*(1.-w)
	if board.tip:board.tip.set_blend_shape_value(0,clampf(flex,.0,1.))

