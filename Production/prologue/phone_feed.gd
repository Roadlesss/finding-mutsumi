extends RefCounted

# The little physical LCD shares geometry and light with the player's view,
# never the full-size render passes. Only this camera gets a private environment.
const CORNERS:=[Vector3(-.0375,-.063,0.),Vector3(.0375,-.063,0.),Vector3(-.0375,.063,0.),Vector3(.0375,.063,0.)]
var source:Environment
var preview:Environment
var showing:=false
var skipped:=false
var last:=Transform3D.IDENTITY

func attach(view:SubViewport,cam:Camera3D):
	view.render_target_update_mode=SubViewport.UPDATE_DISABLED
	view.positional_shadow_atlas_size=0
	# Exclude depth of field and motion-dependent frame history. The main
	# camera and the world environment stay unchanged, including the sky.
	cam.attributes=CameraAttributesPractical.new()

func _light(cam:Camera3D,world:Environment):
	if not preview or world!=source:
		source=world
		preview=world.duplicate(false) if world else Environment.new()
		preview.sdfgi_enabled=false
		preview.ssao_enabled=false
		preview.ssil_enabled=false
		preview.ssr_enabled=false
		preview.volumetric_fog_enabled=false
		preview.fog_enabled=false
		preview.glow_enabled=false
		cam.environment=preview
	elif world:
		# The monitor sequence dims the stage without changing environment.
		if preview.tonemap_exposure!=world.tonemap_exposure:preview.tonemap_exposure=world.tonemap_exposure
		if preview.ambient_light_color!=world.ambient_light_color:preview.ambient_light_color=world.ambient_light_color
		if preview.ambient_light_energy!=world.ambient_light_energy:preview.ambient_light_energy=world.ambient_light_energy
		if preview.background_color!=world.background_color:preview.background_color=world.background_color

func _visible(eye:Camera3D,screen:MeshInstance3D)->bool:
	if not screen.is_visible_in_tree() or not eye.current or not (screen.layers&eye.cull_mask):return false
	var plane:=screen.global_transform
	if plane.basis.z.dot(eye.global_position-plane.origin)<=0.:return false
	if eye.is_position_in_frustum(plane.origin):return true
	for corner:Vector3 in CORNERS:
		if eye.is_position_in_frustum(plane*corner):return true
	return false

func off(view:SubViewport):
	showing=false
	skipped=false
	if view.render_target_update_mode!=SubViewport.UPDATE_DISABLED:
		view.render_target_update_mode=SubViewport.UPDATE_DISABLED

func tick(dt:float,frame:int,view:SubViewport,cam:Camera3D,eye:Camera3D,screen:MeshInstance3D,enabled:bool,moving:bool):
	# Aiming samples the current pose even between LCD draws. When raised,
	# the full-resolution player camera itself is the through-lens view.
	var pose:=eye.global_transform
	cam.global_transform=pose
	if not enabled or not _visible(eye,screen):
		off(view)
		return
	var steady:=showing and not moving and dt>0. and dt<=1./60.+.00001
	# At high / steady frame rates this view and the dressing mirror can
	# alternate, with immediate redraw on a turn, step, press or reveal.
	if steady and not skipped and (frame&1)!=0 and pose.origin.distance_squared_to(last.origin)<.003*.003 and pose.basis.z.dot(last.basis.z)>.99999 and pose.basis.x.dot(last.basis.x)>.99998:
		skipped=true
		view.render_target_update_mode=SubViewport.UPDATE_DISABLED
		return
	showing=true
	skipped=false
	last=pose
	_light(cam,eye.environment if eye.environment else eye.get_world_3d().environment)
	view.render_target_update_mode=SubViewport.UPDATE_ONCE

