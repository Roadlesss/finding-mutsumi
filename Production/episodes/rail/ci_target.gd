extends RefCounted
# A colour-key pass shares the exact articulated metal meshes, including the
# spaces between the spokes. Only the selected silhouettes are sampled by the HUD.
const EDGE=preload("ci_lock.gdshader")
const DIAL=preload("ci_sigils.gdshader")
var game
var area:SubViewport
var eye:Camera3D
var deck:CanvasLayer
var screen:ColorRect
var light:ShaderMaterial
var samples:=[]
var feet:=[]
var targets:=[]
var picked:=-1
var last:=-1
var clock:=.0
var charge:=.0
var blink:=.0
var struck:=-1
var power:=.0
var radius:=Vector2.ZERO

func mount(g):
	game=g
	clear()
	if DisplayServer.get_name()!="headless":
		area=SubViewport.new()
		area.transparent_bg=true
		area.own_world_3d=true
		area.render_target_update_mode=SubViewport.UPDATE_DISABLED
		area.positional_shadow_atlas_size=0
		area.msaa_3d=Viewport.MSAA_2X
		g.base_robot.add_child(area)
		eye=Camera3D.new()
		area.add_child(eye)
		eye.current=true
		var env:=Environment.new()
		env.background_mode=Environment.BG_COLOR
		env.background_color=Color.BLACK
		env.ambient_light_source=Environment.AMBIENT_SOURCE_DISABLED
		eye.environment=env
		deck=CanvasLayer.new()
		deck.layer=6
		g.base_robot.add_child(deck)
		screen=ColorRect.new()
		screen.mouse_filter=Control.MOUSE_FILTER_IGNORE
		deck.add_child(screen)
		screen.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		light=ShaderMaterial.new()
		light.shader=EDGE
		light.set_shader_parameter("key_pass",area.get_texture())
		screen.material=light
		screen.hide()
	for n in g.robots.size():
		var r:Dictionary=g.robots[n]
		var mat:=StandardMaterial3D.new()
		mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.albedo_color=[Color.RED,Color.GREEN,Color.BLUE][n]
		mat.cull_mode=BaseMaterial3D.CULL_DISABLED
		for part in r.rig.find_children("*","MeshInstance3D",true,false):
			if part.material_override==g.contact_paint or part.has_meta("without_ink"):continue
			if not part.mesh:continue
			var ink:MeshInstance3D
			if is_instance_valid(area):
				ink=MeshInstance3D.new()
				ink.mesh=part.mesh
				ink.material_override=mat
				ink.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				ink.gi_mode=0
				area.add_child(ink)
			samples.append([part,ink,n])
		var wheel:=MeshInstance3D.new()
		var quad:=PlaneMesh.new()
		var scale:float=r.factor
		quad.size=Vector2(1.911,1.714)*scale
		wheel.mesh=quad
		wheel.cast_shadow=0
		wheel.gi_mode=0
		var dial:=ShaderMaterial.new()
		dial.shader=DIAL
		wheel.material_override=dial
		g.base_robot.add_child(wheel)
		wheel.position=Vector3(r.parked.x,.041 if g.d.bot!=3 else -.001,r.parked.z+.03)
		wheel.hide()
		feet.append(wheel)
		targets.append(Rect2())

func clear():
	if is_instance_valid(deck):deck.queue_free()
	if is_instance_valid(area):area.queue_free()
	for foot in feet:
		if is_instance_valid(foot):foot.queue_free()
	feet.clear()
	targets.clear()
	samples.clear()
	area=null
	eye=null
	deck=null
	screen=null
	light=null
	picked=-1
	last=-1
	charge=.0
	clock=.0
	blink=.0
	power=.0
	radius=Vector2.ZERO

func retire():
	if is_instance_valid(screen):
		screen.hide()
		area.render_target_update_mode=SubViewport.UPDATE_DISABLED
	for foot in feet:
		if is_instance_valid(foot):foot.hide()

func box(i:int)->Rect2:
	return targets[i] if i>=0 and i<targets.size() else Rect2()

func locate(cam:Camera3D):
	for i in mini(targets.size(),game.robots.size()):
		var bot:Dictionary=game.robots[i]
		var rig:Node3D=bot.rig
		if not rig.is_visible_in_tree() or cam.is_position_behind(rig.global_position):
			targets[i]=Rect2()
			continue
		var top:Vector3=bot.pin.global_position
		var bottom:Vector3=rig.to_global(Vector3(.0,.006,.347))
		var middle:Vector3=rig.to_global(Vector3(.0,.817,.0))
		var center:Vector2=game.hud.local_pt(cam.unproject_position(middle))
		var cap:Vector2=game.hud.local_pt(cam.unproject_position(top))
		var toe:Vector2=game.hud.local_pt(cam.unproject_position(bottom))
		var wide:Vector2=game.hud.local_pt(cam.unproject_position(middle+cam.global_basis.x*float(bot.slim)*float(bot.factor)))
		var w:=clampf(absf(wide.x-center.x),45.,851.)
		cap.y-=28. if bot.role=="maestro" else 10.
		targets[i]=Rect2(center.x-w*.5,cap.y,w,maxf(21.,toe.y-cap.y))


func aim(i:int):
	picked=i if i>=0 and i<targets.size() else -1

func contact(i:int,accent:bool):
	struck=i
	blink=.196
	power=.91 if accent else .83

func update(dt:float):
	var g=game
	if not is_instance_valid(g.base_robot):return
	locate(g.cam)
	clock+=dt if not g.reduced else .0
	var focus:int=picked
	if not (g.phase=="fight" and g.d.result==0 and not g.fx.act.closeup and not g.fx.downbeat):focus=-1
	if focus>=0 and (focus>=g.d.enemies.size() or g.d.enemies[focus].hp<=0):focus=-1
	if focus!=last:
		charge=.0
		last=focus
	charge=move_toward(charge,1. if focus>=0 else .0,dt*11.)
	for i in feet.size():
		var pad:MeshInstance3D=feet[i]
		pad.visible=focus==i
		if not pad.visible:continue
		pad.material_override.set_shader_parameter("phase",clock)
		pad.material_override.set_shader_parameter("strength",minf(1.,charge+.66))
		pad.scale=Vector3.ONE*(1.+.117*(1.-charge))
	var hit:=clampf(blink/.196,.0,1.)*power
	if g.reduced:hit*=.281
	blink=maxf(.0,blink-dt)
	if not is_instance_valid(area):return
	var which:=struck if hit>.001 else focus
	if which<0 or which>=g.robots.size() or not g.robots[which].rig.is_visible_in_tree():
		if screen.visible:retire()
		return
	var dims:=Vector2(g.get_viewport().get_visible_rect().size)
	if dims!=radius:
		radius=dims
		area.size=Vector2i((dims*minf(1.,1260./maxf(1.,dims.y))).round())
		light.set_shader_parameter("texel",Vector2.ONE/dims*maxf(.753,dims.y/952.))
	# A single mask request is enough even when several fixed physics steps
	# happen during one render. Inactive cameras never render a spare pass.
	area.render_target_update_mode=SubViewport.UPDATE_ONCE
	eye.global_transform=g.cam.global_transform
	eye.near=g.cam.near
	eye.far=g.cam.far
	eye.fov=g.cam.fov
	eye.keep_aspect=g.cam.keep_aspect
	for pair in samples:
		var piece:MeshInstance3D=pair[0]
		var ink:MeshInstance3D=pair[1]
		ink.visible=piece.is_visible_in_tree() and (hit<=.001 or which==pair[2])
		if ink.visible:ink.transform=piece.global_transform
	var side:Vector3=[Vector3.RIGHT,Vector3.UP,Vector3.BACK][which]
	var foot:Node3D=feet[which]
	var a:Vector2=g.cam.unproject_position(foot.global_position)/dims
	var u:Vector2=g.cam.unproject_position(foot.to_global(Vector3(.9555,.0,.0)*g.robots[which].factor))/dims-a
	var v:Vector2=g.cam.unproject_position(foot.to_global(Vector3(.0,.0,.825)*g.robots[which].factor))/dims-a
	var floor_map:=Transform2D(u,v,a)
	if absf(floor_map.determinant())>.000001:
		floor_map=floor_map.affine_inverse()
		light.set_shader_parameter("foot_x",Vector3(floor_map.x.x,floor_map.y.x,floor_map.origin.x))
		light.set_shader_parameter("foot_y",Vector3(floor_map.x.y,floor_map.y.y,floor_map.origin.y))
	var halo:Rect2=box(which).grow(154.)
	var lo:Vector2=(g.hud.origin+halo.position*g.hud.unit)/dims
	var hi:Vector2=(g.hud.origin+halo.end*g.hud.unit)/dims
	light.set_shader_parameter("region",Vector4(lo.x,lo.y,hi.x,hi.y))
	light.set_shader_parameter("selected",side)
	light.set_shader_parameter("enemy",Vector3.ONE-side)
	light.set_shader_parameter("phase",clock)
	light.set_shader_parameter("weight",minf(1.,.74+charge))
	light.set_shader_parameter("hit",hit)
	screen.show()
