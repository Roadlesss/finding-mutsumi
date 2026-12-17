extends Node3D

# A real depth-tested card, 20 cm tall. The casting doll remains in the
# lighting pass only. The two rows of the inverse projection let the final
# print reserve every stitch without redrawing it over a real occluder.
const STAMP:=preload("minstrel.gdshader")
var seam=preload("embroider.gd").new()
var actor
var game
var eye:Camera3D
var card:MeshInstance3D
var shade:ShaderMaterial
var prepared:=false
var print0:Texture2D
var pulse:=.0
var octant:=-1

func setup(scene,hero:Node3D):
	actor=hero
	game=scene
	eye=scene.cam
	scene.page.add_child(self)
	process_priority=61
	var plane:=QuadMesh.new()
	plane.size=Vector2(.1832,.229)
	card=MeshInstance3D.new()
	card.mesh=plane
	card.visible=false
	card.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	shade=ShaderMaterial.new()
	shade.shader=STAMP
	card.material_override=shade
	add_child(card)
	game.page.set_meta("portrait",self)
	_prepare()
	_process(.0)

func _prepare():
	if prepared:return
	var shapes=actor.find_children("*","GeometryInstance3D",true,false)
	for shape in shapes:shape.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
	prepared=not shapes.is_empty()

func _bearing()->int:
	# A viewer circling the piano sees the same eight angles as a doll
	# turning on the spot. Ignore pitch, including a jump or a banked boat.
	var nose:Vector3=actor.global_basis.z
	var lens:Vector3=eye.global_position-actor.global_position
	var a:=Vector2(nose.z,nose.x)
	var b:=Vector2(lens.z,lens.x)
	if minf(a.length_squared(),b.length_squared())<.000001:return maxi(0,octant)
	var angle:=b.angle_to(a)
	# Two degrees of hysteresis prevent two portraits flickering back and
	# forth when the boat is rocking close to a 22.5-degree boundary.
	if octant>=0 and absf(angle_difference(octant*PI*.25,angle))<deg_to_rad(24.5):
		return octant
	return posmod(roundi(angle*4./PI),8)

func _pose()->Texture2D:
	var mode:String=actor.mode if "mode" in actor else "idle"
	var t:=pulse
	var emote:="soft"
	var walk:=0
	var up:=0
	var dx:=0
	octant=_bearing()
	if mode in ["run","walk","sprint","jog"]:walk=1+int(t*9.8)%2
	if mode=="wave":
		up=1+int(t*8.)%3
		if fposmod(t,1.73)>1.326:emote="happy"
	if mode=="talk" and int(t*9.)%2:emote="talk"
	if mode in ["reach","clap","catch"]:
		up=2
		emote="happy" if mode=="clap" else "soft"
	if game.section>=3:
		if game.page.height>.43:emote="gasp"
		if game.page.capsize>=.0:emote="blink"
		if game.page.runout>.0:emote="happy";up=2
	if fposmod(t+1.387,4.163)<.105:emote="blink"
	return seam.stamp(emote,walk,up,dx,octant)


func reserve(material:ShaderMaterial):
	if not material:return
	if RenderingServer.get_rendering_device()!=null:return
	material.set_shader_parameter("stitched",card.visible)
	if not card.visible:return
	var size:=eye.get_viewport().get_visible_rect().size
	var half:Vector2=card.mesh.size*.5
	var tl=eye.unproject_position(card.to_global(Vector3(-half.x,half.y,.0)))/size
	var x=eye.unproject_position(card.to_global(Vector3(half.x,half.y,.0)))/size-tl
	var y=eye.unproject_position(card.to_global(Vector3(-half.x,-half.y,.0)))/size-tl
	var transform:=Transform2D(x,y,tl)
	var rev:=transform.affine_inverse()
	material.set_shader_parameter("stitch_u",Vector3(rev.x.x,rev.y.x,rev.origin.x))
	material.set_shader_parameter("stitch_v",Vector3(rev.x.y,rev.y.y,rev.origin.y))
	material.set_shader_parameter("cloth",print0)

func _process(dt:float):
	if not is_instance_valid(actor) or not is_instance_valid(eye):return
	if not prepared:_prepare()
	pulse+=dt
	var printed:=_pose()
	if printed!=print0:
		print0=printed
		shade.set_shader_parameter("silk",print0)
	var origin=actor.global_position
	var h:=.098
	var lift:=.0017*sin(pulse*2.832)
	var tip:=.023*sin(pulse*2.453)
	if game.section>=3:
		h=.107
		tip-=game.page.roll*.377+game.page.drift*.047
		if game.page.capsize>=.0:tip+=actor.get_parent().rotation.z
	if game.section==2:tip+=actor.rotation.z
	if game.section==1 and game.page.stage==game.page.CARRY:lift*=.52
	var axis:=eye.global_basis.orthonormalized()*Basis(Vector3.BACK,tip)
	if game.section==2:
		# The piano already moves the plush origin over a ballistic arc.
		# Apply the landing compression around the seat, to the whole toy.
		axis.x*=actor.scale.x
		axis.y*=actor.scale.y
	var center:Vector3=origin+axis.y*(h+lift)+eye.global_basis.z*.009
	card.visible=actor.is_visible_in_tree() and not eye.is_position_behind(center)
	card.global_transform=Transform3D(axis,center)
	reserve(game.grain)
