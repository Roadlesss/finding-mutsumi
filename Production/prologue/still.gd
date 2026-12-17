extends Node
## The hidden instant photograph is a single in-engine exposure. The 3D insert
## and its actor are freed as soon as the print develops.
var emulsion:ImageTexture
var rendering:=false
func _block(parent:Node3D,at:Vector3,size:Vector3,color:String,e:=0.)->MeshInstance3D:
	var box:=BoxMesh.new()
	box.size=size
	var n:=MeshInstance3D.new()
	var m:=StandardMaterial3D.new()
	m.albedo_color=Color(color)
	if e>0.:
		m.emission_enabled=true
		m.emission=Color(color)
		m.emission_energy_multiplier=e
	n.mesh=box
	n.material_override=m
	parent.add_child(n)
	n.position=at
	return n
func _between(n:Node3D,a:Vector3,b:Vector3,r:float,color:String,e:=0.):
	var m:=_block(n,a.lerp(b,.5),Vector3(r,r,a.distance_to(b)),color,e)
	m.look_at(n.to_global(b),Vector3.RIGHT if absf(a.direction_to(b).y)>.97 else Vector3.UP)
	return m
func expose(target:MeshInstance3D,host:Node):
	if rendering or not host or not host.has_method("actor"):return
	rendering=true
	var girl:Node3D=host.actor("mutsumi")
	if not is_instance_valid(girl):return
	if girl is Marker3D:
		girl.queue_free()
		return
	var v:=SubViewport.new()
	v.size=Vector2i(640,600)
	v.own_world_3d=true
	v.render_target_update_mode=SubViewport.UPDATE_DISABLED
	v.msaa_3d=Viewport.MSAA_4X
	add_child(v)
	var view:=Camera3D.new()
	v.add_child(view)
	view.current=true
	view.position=Vector3(.272,1.296,1.242)
	view.look_at(Vector3(-.085,1.159,.071))
	view.rotation.z=-.041
	view.fov=41.3
	var scene:=Node3D.new()
	v.add_child(scene)
	var e:=Environment.new()
	view.environment=e
	e.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color=Color("b5d1f9")
	e.ambient_light_energy=.638
	e.tonemap_mode=Environment.TONE_MAPPER_ACES
	e.tonemap_exposure=.889
	var light:=DirectionalLight3D.new()
	v.add_child(light)
	light.rotation=Vector3(-.32,-.469,.03)
	light.light_energy=.588
	light.light_color=Color("ffddba")
	v.add_child(girl)
	girl.rotation.y=-.313
	var wall:=-.355
	_block(scene,Vector3(wall-.062,1.22,.317),Vector3(.122,3.388,1.898),"1d4c50")
	_block(scene,Vector3(0,1.23,-.913),Vector3(4.,5.091,.446),"15527e")
	for j in 8:
		_block(scene,Vector3(-.295+.31*j,1.104,-.614),Vector3(.045,2.4,.049),"316785")
		_block(scene,Vector3(-.334+.31*j,1.649,-.609),Vector3(.127,1.101,.049),"ffdea3",.861)
	for j in 2:
		_block(scene,Vector3(wall+.022,1.297,-.238+j*.797),Vector3(.082,1.619,.036),"987450")
		_block(scene,Vector3(wall+.044,.769+j*.741,.159),Vector3(.055,.037,.816),"cf9c71")
		for k in 2:
			var corner:=Vector3(wall+.056,.823+j*.636,-.153+k*.623)
			_block(scene,corner,Vector3(.008,.036,.074),"ffc04c",.766).rotation.x=.336
	var chalk:=Vector3(wall+.069,1.086,.278)
	host.perform(girl,"reach",1.885,chalk)
	var hand:=girl
	if girl.has_method("socket"):hand=girl.socket("Hand.L")
	await get_tree().create_timer(.881,false).timeout
	if not is_inside_tree() or not is_instance_valid(target):return
	if hand!=girl:
		var point:=hand.global_position+Vector3(-.067,.036,.03)
		chalk.y=clampf(point.y,.882,1.257)
		chalk.z=clampf(point.z,.117,.375)
		_between(scene,point,chalk,.023,"fffdeb",.728)
	for i in 5:
		var from:=chalk+Vector3(0,.041*i,-.038*i)
		var to:=from+Vector3(0,0,-.038)
		_between(scene,from,to,.012,"fffded",.853)
		_between(scene,to,to+Vector3(0,.041,0),.013,"fffded",.874)
	v.render_target_update_mode=SubViewport.UPDATE_ONCE
	await RenderingServer.frame_post_draw
	if not is_inside_tree() or not is_instance_valid(target):return
	var image:=v.get_texture().get_image()
	if image and not image.is_empty():
		image.generate_mipmaps()
		emulsion=ImageTexture.create_from_image(image)
		var finish:=StandardMaterial3D.new()
		finish.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
		finish.albedo_texture=emulsion
		finish.albedo_color=Color(.787,.776,.73)
		finish.texture_filter=BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
		target.material_override=finish
		target.show()
	v.queue_free()
