extends CompositorEffect
## In the opaque pass the actor materials stamp value 7 into the stencil plane.
## The screen shader receives MSAA-resolved coverage, never a bounding ellipse.
## The R8 image stays on the device, with no second view of the world.
const VS="""#version 450
void main() {
    vec2 uv = vec2((gl_VertexIndex << 1) & 2, gl_VertexIndex & 2);
    gl_Position = vec4(uv*2.-1.,0.,1.);
}"""
const FS="""#version 450
layout(location=0) out float coverage;
void main() {coverage=1.;}
"""
var mask:Texture2DRD
var device:RenderingDevice
var program:=RID()
var pipeline:=RID()
var attachment:=RID()
var target:=RID()
var fbo:=RID()
var depth:=RID()
var valid:=false
var _bad:=false
var retired:Array[RID]=[]
var clients:Array
static func bind(cam:Camera3D,materials:Array):
	if not is_instance_valid(cam) or RenderingServer.get_rendering_device()==null:return
	var pass0=cam.get_meta("world_cast_matte",null) if cam.has_meta("world_cast_matte") else null
	if pass0==null:
		pass0=new()
		var stack:=cam.compositor
		if not stack:stack=Compositor.new()
		stack.compositor_effects=stack.compositor_effects+[pass0]
		cam.compositor=stack
		cam.set_meta("world_cast_matte",pass0)
	for m in materials:
		if m is ShaderMaterial and not m in pass0.clients:
			pass0.clients.append(m)
			if pass0.mask.texture_rd_rid.is_valid():m.set_shader_parameter("cast_matte",pass0.mask)
	return pass0

func _init():
	mask=Texture2DRD.new()
	effect_callback_type=CompositorEffect.EFFECT_CALLBACK_TYPE_POST_OPAQUE
	device=RenderingServer.get_rendering_device()

func _unload():
	if not device:return
	if fbo.is_valid() and device.framebuffer_is_valid(fbo):device.free_rid(fbo)
	if pipeline.is_valid():device.free_rid(pipeline)
	if attachment.is_valid() and target!=attachment:device.free_rid(attachment)
	if target.is_valid():retired.append(target)
	fbo=RID()
	pipeline=RID()
	target=RID()
	attachment=RID()
	depth=RID()
	valid=false

func _notification(code):
	if code==NOTIFICATION_PREDELETE and device:
		if fbo.is_valid() and device.framebuffer_is_valid(fbo):device.free_rid(fbo)
		if pipeline.is_valid() and device.render_pipeline_is_valid(pipeline):device.free_rid(pipeline)
		if attachment.is_valid() and target!=attachment:device.free_rid(attachment)
		if program.is_valid():device.free_rid(program)
		var queue=retired.duplicate()
		if target.is_valid():queue.append(target)
		if mask:mask.texture_rd_rid=RID()
		var rd=device
		RenderingServer.call_on_render_thread(func():
			for h in queue:
				if rd.texture_is_valid(h):rd.free_rid(h)
		)

func _publish(handle:RID):
	if not device.texture_is_valid(handle) or target!=handle:return
	mask.texture_rd_rid=handle
	if not retired.is_empty():
		var garbage=retired.duplicate()
		retired.clear()
		var rd=device
		RenderingServer.call_on_render_thread(func():
			for h in garbage:
				if rd.texture_is_valid(h):rd.free_rid(h)
		)
	for m in clients:
		if is_instance_valid(m):m.set_shader_parameter("cast_matte",mask)

func _configure(z:RID):
	_unload()
	depth=z
	if not program.is_valid():
		var src:=RDShaderSource.new()
		src.source_vertex=VS
		src.source_fragment=FS
		var code:=device.shader_compile_spirv_from_source(src)
		program=device.shader_create_from_spirv(code)
		if not program.is_valid():return
	var df:=device.texture_get_format(z)
	var single:=RenderingDevice.TEXTURE_SAMPLES_1
	var fmt:=RDTextureFormat.new()
	fmt.width=df.width
	fmt.height=df.height
	fmt.format=RenderingDevice.DATA_FORMAT_R8_UNORM
	fmt.usage_bits=RenderingDevice.TEXTURE_USAGE_COLOR_ATTACHMENT_BIT|RenderingDevice.TEXTURE_USAGE_CAN_COPY_TO_BIT|RenderingDevice.TEXTURE_USAGE_SAMPLING_BIT
	target=device.texture_create(fmt,RDTextureView.new())
	attachment=target
	if df.samples!=single:
		fmt.samples=df.samples
		fmt.usage_bits=RenderingDevice.TEXTURE_USAGE_COLOR_ATTACHMENT_BIT|RenderingDevice.TEXTURE_USAGE_CAN_COPY_FROM_BIT
		attachment=device.texture_create(fmt,RDTextureView.new())
	var samples:=RDPipelineMultisampleState.new()
	samples.sample_count=df.samples
	fbo=device.framebuffer_create([attachment,depth])
	if not fbo.is_valid():return
	var blend:=RDPipelineColorBlendState.new()
	blend.attachments=[RDPipelineColorBlendStateAttachment.new()]
	var mark:=RDPipelineDepthStencilState.new()
	mark.enable_stencil=true
	mark.front_op_compare=RenderingDevice.COMPARE_OP_EQUAL
	mark.front_op_reference=7
	mark.front_op_compare_mask=255
	mark.front_op_write_mask=0
	mark.back_op_compare=RenderingDevice.COMPARE_OP_EQUAL
	mark.back_op_reference=7
	mark.back_op_compare_mask=255
	mark.back_op_write_mask=0
	var raster:=RDPipelineRasterizationState.new()
	raster.cull_mode=RenderingDevice.POLYGON_CULL_DISABLED
	pipeline=device.render_pipeline_create(program,device.framebuffer_get_format(fbo),RenderingDevice.INVALID_ID,RenderingDevice.RENDER_PRIMITIVE_TRIANGLES,raster,samples,mark,blend)
	valid=pipeline.is_valid()
	if valid:_publish.call_deferred(target)

func _render_callback(kind,data):
	if kind!=effect_callback_type or _bad or not device:return
	var scene:=data.get_render_scene_buffers() as RenderSceneBuffersRD
	if not scene:return
	var z:=scene.get_depth_layer(0,scene.get_texture_samples()!=RenderingDevice.TEXTURE_SAMPLES_1)
	if not z.is_valid():return
	if z!=depth or not valid:
		_configure(z)
		if not valid:
			_bad=true
			push_warning("Actor matte attachment unavailable")
			return
	var draw:=device.draw_list_begin(fbo,RenderingDevice.DRAW_CLEAR_COLOR_0,PackedColorArray([Color.BLACK]))
	device.draw_list_bind_render_pipeline(draw,pipeline)
	device.draw_list_draw(draw,false,1,3)
	device.draw_list_end()
	if target!=attachment:device.texture_resolve_multisample(attachment,target)
