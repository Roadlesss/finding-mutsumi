extends RefCounted
const PRINT=preload("engraving.gd")
static var atlas:Array[ImageTexture]=[]
var frame_layer:MeshInstance3D
var pen:ShaderMaterial
var plane:MeshInstance3D
var sky:ShaderMaterial
var span:=10.7
func mount(g):
	if DisplayServer.get_name()!="headless":
		if atlas.is_empty():
			for sheet in PRINT.ETCHINGS+[preload("border.gd").VEIL]:
				var image:=Image.new()
				var result:=image.load_svg_from_string(sheet)
				if result!=OK:
					push_error("Orbital paper "+str(result))
					return
				image.generate_mipmaps()
				atlas.append(ImageTexture.create_from_image(image))
		plane=MeshInstance3D.new()
		var quad:=QuadMesh.new()
		quad.size=Vector2(36.,18.)
		plane.mesh=quad
		plane.cast_shadow=0
		sky=ShaderMaterial.new()
		sky.shader=preload("vestry.gdshader")
		sky.set_shader_parameter("arches",atlas[0])
		sky.set_shader_parameter("towers",atlas[1])
		plane.material_override=sky
		g.root.add_child(plane)
		frame_layer=MeshInstance3D.new()
		var rim:=QuadMesh.new()
		rim.size=Vector2.ONE
		frame_layer.mesh=rim
		frame_layer.cast_shadow=0
		frame_layer.layers=1
		pen=ShaderMaterial.new()
		pen.shader=preload("border.gdshader")
		pen.set_shader_parameter("veil",atlas[2])
		pen.render_priority=32
		frame_layer.material_override=pen
		g.root.add_child(frame_layer)
	tick(g,.0)
func depart(g):
	if is_instance_valid(plane):
		frame_layer.hide()
		frame_layer.queue_free()
		plane.hide()
		plane.queue_free()
	g.cam.projection=Camera3D.PROJECTION_PERSPECTIVE
func tick(g,dt:float):
	var aim:=11.514 if g.wings.inside else 9.186
	if g.pull_time>.0:aim=10.143
	span=lerpf(span,aim,1.-exp(-dt*3.671)) if dt>.0 else aim
	g.cam.projection=Camera3D.PROJECTION_ORTHOGONAL
	g.cam.size=span
	if is_instance_valid(plane):
		var aspect:float=g.cam.get_viewport().get_visible_rect().size.aspect()
		frame_layer.global_transform=g.cam.global_transform.translated_local(Vector3(0,0,-2.63))
		frame_layer.scale=Vector3(aspect*span,span,1.)
		pen.set_shader_parameter("drift",g.clock)
		pen.set_shader_parameter("follow",Vector2(g.cam.position.x,g.cam.position.y))
		plane.global_transform=g.cam.global_transform.translated_local(Vector3(0,0,-20.488))
		sky.set_shader_parameter("drift",g.clock)
		sky.set_shader_parameter("follow",Vector2(g.cam.position.x,g.cam.position.y))


# Keep the cutout's front plane clear on a one-way ascent. World contacts
# always use the carriage root, including the lift's lateral velocity.
func foreground(g):
	if not g.wings.inside:return
	for d in g.wings.floor_data:
		if not is_instance_valid(d.node):continue
		var at:Vector3=d.node.position
		var cross:bool=at.y>g.pos.y+.016 and at.y<g.pos.y+3.106 and absf(at.x-g.pos.x)<d.w+1.028
		var face:Node3D=d.print
		face.position.z=-1.987 if cross else .0

var turn_age:=.0
var anchor:=Vector3.ZERO
var origin:=Vector3.ZERO
var iris:Node3D
var beats:=[]
var frame:Node3D
var offset:float
const OPENING:=1.482
func unfold(g,dt:float)->bool:
	var lens:Camera3D=g.cam
	var gate:Node3D=g.hatch
	if turn_age==.0:
		anchor=Vector3(lens.position.x,lens.position.y,.0)
		origin=g.pos
		offset=maxf(21.87,origin.x+1.743)
		frame=gate.get_child(2)
		iris=g.group(g.cloth,Vector3(offset,.0,.0))
		for j in 10:
			var ring:Node3D=g.FLEET.make(iris,"LensFrame",Vector3(1.073+j*1.157,1.634,0.),Vector3.ONE*(2.866+j*.151),2 if j%3==0 else 0)
			ring.rotation.y=-PI*.5
			beats.append(ring)
		var walk:=[]
		for j in 12:walk.append(Transform3D(Basis.IDENTITY,Vector3(.5+j,0.,0.)))
		g.FLEET.linked(iris,"Coupler",walk,0)
		g.lamp(iris,Vector3(-.94,2.06,.62),"56beff",1.63,4.167)
		g.lamp(iris,Vector3(2.04,1.77,-.68),"ffb85e",2.638,4.621)
	turn_age+=dt
	var t:=clampf(turn_age/OPENING,.0,1.)
	var pan:=smoothstep(.009,.876,t)
	var yaw:=pan*PI*.5
	var tear:=smoothstep(.021,.351,t)
	var jump:=smoothstep(.701,1.,t)
	g.fade=smoothstep(.969,1.,t)*.58
	var pulse:=1.-smoothstep(.02,.28,t)
	if turn_age-dt<.559 and turn_age>=.559:
		g.sfx("electric")
		g.burst(Vector3(offset,1.53,0.),g.GLOW,1.86,true)
	if turn_age-dt<.987 and turn_age>=.987:
		g.sfx("dash")
		g.act("dash",.573,true)
	for j in 2:
		var blade:Node3D=gate.get_child(j)
		var side:=j*2.-1.
		blade.position.x=side*(.555+tear*1.351+jump*2.33)
		blade.rotation.z=-side*(.214*tear+.54*jump)
		blade.position.z=-.36*tear
	gate.rotation.y=-yaw
	gate.position=Vector3(19.86,.0,-.547).lerp(Vector3(offset,.0,.0),smoothstep(.047,.543,t))
	frame.rotation.z=.783+turn_age*2.487
	for j in beats.size():
		var ring:Node3D=beats[j]
		ring.rotation.z=.47*turn_age*(1. if j%2 else -1.)+j*.18
		var emerge:=smoothstep(.341+j*.032,.762+j*.017,pan)
		ring.visible=emerge>.019
		ring.position.x=(1.073+j*1.157)*emerge
		ring.scale=Vector3.ONE*(2.497+emerge*(.369+j*.151))
	iris.visible=pan>.341
	iris.scale.x=maxf(.001,smoothstep(.341,.826,pan))
	g.nyamu.rotation.y=lerp_angle(g.nyamu.rotation.y,PI*.5,minf(1.,dt*14.3))
	g.nyamu.position=origin.lerp(Vector3(offset+2.753,.0,.0),jump)
	var focus:Vector3=anchor.lerp(origin+Vector3(.52,1.026,0.),smoothstep(.0,.624,t))
	focus.x+=jump*.864
	var height:=lerpf(span,4.131,smoothstep(.021,.861,t))
	var rise:=smoothstep(.032,.8,t)
	var arc:=atan((height*.5)/lerpf(49.,4.47,rise))
	var length:=height*.5/tan(arc)
	lens.projection=Camera3D.PROJECTION_PERSPECTIVE
	lens.fov=rad_to_deg(arc*2.)+pulse*.074
	lens.position=focus+Vector3(-sin(yaw)*length,rise*(.72+1.6*jump),cos(yaw)*length)
	lens.look_at(focus,Vector3.UP)
	if is_instance_valid(plane):
		frame_layer.hide()
		plane.global_transform=lens.global_transform.translated_local(Vector3(0,0,-length-16.))
		var breadth:=2.*tan(deg_to_rad(lens.fov*.5))*(length+16.)
		plane.scale=Vector3.ONE*maxf(.723,breadth/11.)
		sky.set_shader_parameter("drift",g.clock)
		sky.set_shader_parameter("follow",Vector2(anchor.x+pan*49.,anchor.y))
	return t>=1.

