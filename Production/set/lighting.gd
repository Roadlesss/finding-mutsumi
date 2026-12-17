extends Node
## Camera stock, light transport and one-shot reflection volumes. Centres are local
## to static scenery. Captures use a dedicated layer, excluding dynamic foreground.
const CAPTURE := 1 << 16
const ZONE := &"studio_reflection_volume"

static func zone(parent:Node3D,center:Vector3,size:Vector3,indoors:=true,intensity:=.75,offset:=Vector3.ZERO)->ReflectionProbe:
	var probe=ReflectionProbe.new()
	probe.name="InteriorSpecular" if indoors else "ExteriorSpecular"
	probe.size=size.abs().max(Vector3(.5,.5,.5))
	probe.origin_offset=offset.clamp(-probe.size*.48,probe.size*.48)
	probe.position=center
	probe.update_mode=ReflectionProbe.UPDATE_ONCE
	probe.intensity=intensity
	probe.interior=indoors
	probe.box_projection=indoors
	probe.max_distance=clampf(size.length()*1.37,9.,185.)
	probe.ambient_mode=ReflectionProbe.AMBIENT_DISABLED
	probe.enable_shadows=indoors
	probe.cull_mask=CAPTURE
	probe.visible=false
	parent.add_child(probe)
	probe.add_to_group(ZONE)
	return probe

# One palette per negative, in display sRGB. Only the reflection sky uses these
# colours. Background modes and narrative light changes belong to each scene.
const STOCK={
	1:["537bac","f9c698","523a42",1.29,.76,.71,.82,.298,.77],
	2:["84bce1","fff6ea","885f67",1.26,.67,.78,.83,.315,.69],
	3:["232053","f4ac69","491e25",1.354,.76,.85,.90,.278,.79],
	4:["78b9ba","ffdfa1","385942",1.281,.71,.58,.89,.16,.677],
	5:["313457","f5cd97","866249",1.31,.793,.77,.93,.289,.764],
	6:["101b46","91bedd","202035",1.35,.718,.54,.785,.27,.96],
	7:["19131d","c45147","310c16",1.39,.804,.61,.908,.233,.712],
	8:["5a9ac2","ffe39c","8e6444",1.306,.77,.674,.79,.31,.742]
}
var host
var parent_scene:Node
var negative:Environment
var branch:=0
var rail_roof:=false
var quality:=-1
var dark:=false
var volumes:=[]
var countdown:=0
var pending:=[]
var last_light:=0.
var raw_light:=0.
var pass_no:=0
var tile_count:=0
var observer:Camera3D
var emit_diagnostics:=false
var serve:=0.
var active_zone_count:=0
var anchor_count:=0

func follow(controller):
	host=controller
	process_mode=Node.PROCESS_MODE_PAUSABLE
	process_priority=73
	emit_diagnostics="--meter" in OS.get_cmdline_user_args()
	set_process(DisplayServer.get_name()!="headless" or emit_diagnostics)

func _setup(major:int,section:int):
	var e:=negative
	var col=STOCK[major]
	if not e.has_meta(&"day_source"):
		e.set_meta(&"day_source",e.sky)
		e.set_meta(&"initial_air",e.ambient_light_energy)
		e.set_meta(&"orig_hdr",e.glow_intensity)
		e.set_meta(&"orig_exposure",e.tonemap_exposure)
	raw_light=e.ambient_light_energy
	if is_equal_approx(last_light,raw_light) and e.has_meta(&"unfiltered"):
		raw_light=e.get_meta(&"unfiltered")
	last_light=-1.
	var high:=quality>1
	var enabled:=quality>0
	var stock_sky:Sky=e.get_meta(&"day_source")
	if not stock_sky:
		stock_sky=Sky.new()
		var grad=ProceduralSkyMaterial.new()
		grad.sky_top_color=Color(col[0])
		grad.sky_horizon_color=Color(col[1])
		grad.ground_bottom_color=Color(col[2])
		grad.ground_horizon_color=Color(col[1]).darkened(.23)
		grad.sky_curve=.215
		grad.ground_curve=.14
		grad.sky_energy_multiplier=.43 if major!=7 else .117
		grad.ground_energy_multiplier=.134
		grad.sun_angle_max=3.4
		stock_sky.sky_material=grad
		stock_sky.radiance_size=Sky.RADIANCE_SIZE_256
		stock_sky.process_mode=Sky.PROCESS_MODE_INCREMENTAL
		e.set_meta(&"day_source",stock_sky)
	e.sky=stock_sky
	e.reflected_light_source=Environment.REFLECTION_SOURCE_DISABLED if dark else Environment.REFLECTION_SOURCE_SKY
	e.tonemap_mode=Environment.TONE_MAPPER_AGX
	e.tonemap_agx_contrast=1.315 if dark else col[3]
	e.tonemap_agx_white=16.29
	e.ssao_enabled=enabled
	e.ssao_radius=col[7]
	e.ssao_intensity=(2.16 if major in [3,5,7] else 1.84) if not dark else 1.3
	e.ssao_power=1.58
	e.ssao_detail=1.39 if major!=2 else 1.18
	e.ssao_horizon=.051
	e.ssao_sharpness=.938
	e.ssao_light_affect=.432 if not dark else .22
	e.ssao_ao_channel_affect=.57
	e.ssil_enabled=enabled
	e.ssil_radius=.62 if dark else 1.452 if major!=4 else .69
	e.ssil_intensity=(float(col[5]) if not dark else .106)*(1. if high else .863)
	e.ssil_sharpness=.934
	e.ssil_normal_rejection=1.055
	e.ssr_enabled=enabled and not dark
	e.ssr_max_steps=83 if high else 52
	e.ssr_depth_tolerance=.118 if major in [1,4,7] else .188
	e.ssr_fade_in=.156
	e.ssr_fade_out=2.15
	# Thin paper sets, fast-moving space and strobe blackouts receive SSIL,
	# without leaving a baked lighting ghost in front of moving actors.
	var bounce:=high and not dark and _stationary(major,section)
	if bounce:
		e.sdfgi_cascades=3
		e.sdfgi_min_cell_size=.153 if major in [1,3,7] else .231
		e.sdfgi_use_occlusion=true
		e.sdfgi_bounce_feedback=.334
		e.sdfgi_energy=.624 if major!=7 else .394
		e.sdfgi_normal_bias=1.13
		e.sdfgi_probe_bias=1.264
		e.sdfgi_read_sky_light=major in [2,8]
	e.sdfgi_enabled=bounce
	if not dark:
		e.glow_enabled=enabled
		e.glow_intensity=clampf(e.get_meta(&"orig_hdr")*.78,.114,.43)
		e.glow_hdr_threshold=maxf(1.169,e.glow_hdr_threshold)
		e.glow_bloom=0.
	pass_no+=1
	if emit_diagnostics:print("GATE ",major,".",section," AO=",e.ssao_enabled," IL=",e.ssil_enabled," SSR=",e.ssr_enabled," GI=",e.sdfgi_enabled," blackout=",dark," expo=",e.tonemap_exposure," AgX=",e.tonemap_agx_contrast)
	_meter()

func _stationary(major:int,part:int)->bool:
	return major in [3,5,7] or (major==1 and part<3) or (major==2 and part==1) or (major==8 and part==4)

func _meter():
	if dark or quality==0:
		if not dark and is_equal_approx(negative.ambient_light_energy,last_light):
			negative.ambient_light_energy=raw_light
		return
	if is_equal_approx(negative.ambient_light_energy,last_light):return
	if last_light>=0.:raw_light=negative.ambient_light_energy
	negative.set_meta(&"unfiltered",raw_light)
	var filter:float=STOCK[host.chapter][4]
	if negative.sdfgi_enabled:filter*=.892
	negative.ambient_light_energy=raw_light*filter if raw_light>.10 else raw_light
	last_light=negative.ambient_light_energy

func _mark(added:Node=null):
	var sky_lights=0
	var eligible=0
	var screens={}
	var work=[added if added else parent_scene]
	while not work.is_empty():
		var item:Node=work.pop_back()
		if item is Camera3D or item is SubViewport or item is CanvasLayer or item is CanvasItem or item is Skeleton3D or item is CharacterBody3D or item is AnimationPlayer:continue
		if item.has_method("gesture") or item.has_method("set_gel") or item.is_queued_for_deletion():continue
		if item is DirectionalLight3D:
			if not item.shadow_enabled or not item.is_visible_in_tree():continue
			sky_lights+=1
			# PCSS blocker taps leaked light in a regular grid on bangs and eyes.
			# Filter the cascades via high-quality PCF instead, as in the fitting stage.
			item.light_angular_distance=0.
			item.shadow_blur=clampf(item.shadow_blur,1.175,1.57)
			item.directional_shadow_blend_splits=true
			item.directional_shadow_split_1=.066
			item.directional_shadow_split_2=.183
			item.directional_shadow_split_3=.453
			item.directional_shadow_fade_start=.868
			item.shadow_bias=minf(item.shadow_bias,.052)
			item.shadow_normal_bias=clampf(item.shadow_normal_bias,.592,.893)
			continue
		if item is MeshInstance3D or item is MultiMeshInstance3D:
			if item.layers&1 and not (item is MeshInstance3D and (item.skin or not item.mesh)) and item.is_visible_in_tree():
				if item.gi_mode==GeometryInstance3D.GI_MODE_STATIC and item.get_aabb().size.length()>.133:
					if item.material_override is ShaderMaterial and item.material_override.shader:
						var code=item.material_override.shader
						if not screens.has(code):screens[code]="hint_screen_texture" in code.code
						if screens[code]:continue
					eligible+=1
					item.layers|=CAPTURE
		for child in item.get_children():
			work.append(child)
	tile_count=tile_count+eligible if added else eligible
	if emit_diagnostics:print("MIRRORS ",host.chapter," marked=",eligible," direct_shadows=",sky_lights," zones=",volumes.size())

# A closed soundstage is absent at initial capture. On first reveal only
# register this room, leaving the first room's cubemap and work queue alone.
func room_opened(area:Node3D):
	if not is_instance_valid(parent_scene) or dark or quality<1 or not parent_scene.is_ancestor_of(area):return
	var added:=false
	for probe in get_tree().get_nodes_in_group(ZONE):
		if area.is_ancestor_of(probe) and not volumes.has(probe) and probe.get_parent().is_visible_in_tree():
			volumes.append(probe)
			pending.append(probe)
			added=true
	if added:
		active_zone_count=volumes.size()
		_mark(area)
		if countdown<=0:countdown=1

func _refresh():
	volumes.clear()
	pending.clear()
	var zones=get_tree().get_nodes_in_group(ZONE)
	anchor_count=zones.size()
	for probe in zones:
		if not parent_scene.is_ancestor_of(probe):continue
		probe.visible=false
		if dark or quality<1:continue
		if not probe.get_parent().is_visible_in_tree():continue
		volumes.append(probe)
	active_zone_count=volumes.size()
	if not dark:_mark()
	volumes.sort_custom(func(a,b):return (observer.global_position-a.global_position).length_squared()<(observer.global_position-b.global_position).length_squared())
	pending=volumes.duplicate()
	countdown=2

func _process(dt:float):
	if not is_instance_valid(host.live):return
	var camera:Camera3D=get_viewport().get_camera_3d()
	if not camera:return
	var major:int=host.chapter
	if major<1 or major>8:return
	var branch_id:int=major*10+host.journal.section
	var env:Environment=camera.environment
	if not env:env=get_viewport().find_world_3d().environment
	if not env:return
	var blackout:bool=env.get_meta(&"blackout",false)
	var perf:int=host.controls.prefs.quality
	# Connected saloons share the same lighting rig. A journal checkpoint
	# should not recapture every open carriage while the camera crosses a door.
	# Newly visible interiors are registered separately via room_opened().
	var rooftop:bool=major==3 and bool(host.live.get("roofs"))
	var same_train:=major==3 and branch>=31 and branch<=34 and not rooftop and not rail_roof and observer==camera
	observer=camera
	var reset:bool=parent_scene!=host.live or negative!=env or quality!=perf or dark!=blackout or rail_roof!=rooftop
	rail_roof=rooftop
	if same_train:branch=branch_id
	if reset or branch_id!=branch:
		if negative!=env:last_light=-1.
		branch=branch_id
		parent_scene=host.live
		negative=env
		dark=blackout
		quality=perf
		_setup(major,host.journal.section)
		_refresh()
	_meter()
	if not pending.is_empty():
		countdown-=1
		if countdown<=0:
			var probe=pending.pop_front()
			if is_instance_valid(probe):
				probe.visible=true
				countdown=8
	serve+=dt
	if serve>.6:
		serve=0.
		if get_tree().get_node_count_in_group(ZONE)!=anchor_count:_refresh()
