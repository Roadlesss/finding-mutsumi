extends Node3D
# Optional portrait on the sound booth landing. The plate is a real copy
# of the player's composition. A dropped script is still recoverable.
const Grip=preload("res://prologue/holding.gd")
const CameraProp=preload("res://camera_prop.gd")
const Paper=preload("res://prologue/take_page.gdshader")
const Y:=2.89
const TRACK:=Vector3(2.742,Y+1.067,-11.103)
const STOP:=1.124
const KEY:="anon_memento"
const PROGRESS:="anon_take"
const ANON_R:=Basis(Vector3(.450566218,.888624237,-.085656577),Vector3(-.042579411,-.074447811,-.996315471),Vector3(-.891727019,.452553300,.004293428))
enum {PASS, LIGHT, PUSH, POSE, PAGES, DONE}
var scene
var port
var g
var step:=PASS
var slide:Node3D
var wheel:Node3D
var camera_node:Node3D
var head:Node3D
var clamp_light:OmniLight3D
var spot:SpotLight3D
var lamp_glass:StandardMaterial3D
var tally:StandardMaterial3D
var shaft:MeshInstance3D
const KEY_POWER:=4.85
const FADE_IN:=.204
var board:OmniLight3D
var page_hot:Node3D
var propeller:Node3D
var leaves:Array[Node3D]=[]
var rolled:Node3D
var held:Node3D
var script_copy:SubViewport
var gloss:Array[ShaderMaterial]=[]
var runner:=.0
var shove:=.0
var aimed:=.0
var intensity:=.0
var elapsed:=.0
var air:=.0
var reach:=-1.
var loading:=false
var texture:Texture2D
var saved_sheet:Transform3D
var paper_floor:=false
var hand_call:=.0
var chosen:=false
var rail_targets:Array[int]=[]
var urge:=.0
var lap:=-1
var track_focus:=.0
var portrait:Node3D
var gel_stamp:=-1.

func install(studio):
	scene=studio
	port=studio.q
	g=port.g
	_rig()
	_wind()
	_script()
	g.hot(head,Vector3(.018,-.082,.046),.394,_push,2.76)
	# A single slider sits on twin rails. Aim anywhere from the near grip to
	# the far clamp without activating the finished console behind it.
	for slot in 5:
		rail_targets.append(g.targets.size())
		g.hot(head,Vector3(.0,-.184,-.012-STOP*slot/4.),.282,_push,2.85)
	page_hot=scene.group(rolled,Vector3.ZERO,"Catch")
	g.hot(page_hot,Vector3.ZERO,.274,_rescue,2.74)
	restore()

func _advance(next:int):
	step=next
	scene.anon.set_meta("spent",next!=PASS)
	elapsed=.0
	g.flags[PROGRESS]=next
	g.request_save()

func restore():
	if not g.host:return
	step=clampi(int(g.flags.get(PROGRESS,0)),PASS,DONE)
	var got:bool=g.host.has_mark(KEY)
	# Album and checkpoints are committed separately. In an earlier save
	# or a fresh run, recover the existing plate, leaving the loose script on the landing.
	if g.host.has_mark("album:"+KEY):texture=g.journal.album_texture(KEY)
	if texture:step=DONE if got else PAGES
	elif step>=PAGES:step=POSE
	if step>=POSE:runner=STOP
	if step>=PUSH:
		intensity=1.
		scene.cue_desk.set_meta("spent",true)
		scene.show_time=.81
		scene._lights(.0)
	if step==PAGES:
		air=5.6
		paper_floor=true
	if step==DONE:_pin()
	_update_cart(.0)
	_papers(.0)

var keepsake:=-1.
var slow_time:=.0
var page_speed:=1.
var fan_clock:=.0

func _offer():
	if not active() or not step in [LIGHT,PUSH]:return
	var want_desk:=step==LIGHT
	var key:="1.near_mixer" if want_desk else "1.near_slider"
	if port.actual.has(key):return
	var p:Vector3=scene.grips[1].global_position if want_desk else slide.global_position+Vector3.UP*.105
	var d:Vector3=p-g.cam.global_position
	if d.length()>2.78 or d.dot(-g.cam.global_basis.z)<.57*d.length():return
	if scene.meet_time>=.0 or port.reciting("1.anon_quest") or port.reciting("1.anon_step2"):return
	port.voice(key)

func _breeze(dt:float):
	# Local time applies to the loose sheets and fan only, never input,
	# locomotion, narration or the camera. About 1.5 s at the near pass.
	var fall:bool=(step==PAGES or loading) and not paper_floor and reach<.0
	var intensity_at_lens:=.0
	if fall:
		intensity_at_lens=smoothstep(1.16,1.34,air)*(1.-smoothstep(1.94,2.10,air))
	page_speed=1.-.525*intensity_at_lens
	if page_speed<.999:slow_time+=dt
	fan_clock+=dt*page_speed
	if step==PAGES or loading:
		var was:=air
		air+=dt*page_speed
		if was<.137 and air>=.137:port.voice("1.anon_wind")

func show_print(c:Control,dim:Vector2)->bool:
	if keepsake<.0 or not texture or scene.pulling or port.midway.active or port.sea:return false
	var face:Font=g.host.menu.letter
	var small:bool=g.controls.prefs.reduced
	var k:=smoothstep(.0,.22,keepsake)*(1.-smoothstep(4.77,5.23,keepsake))
	if k<.001:return false
	var u:=minf(dim.x/1540.,dim.y/880.)
	var w:=546.*u
	var h:=w/texture.get_size().aspect()
	var frame:=Rect2(-w*.5,-h*.5,w,h)
	var outer:=frame.grow_individual(13.*u,13.*u,13.*u,57.*u)
	var at:=Vector2(dim.x*.5,dim.y*.418)
	if not small:at+=Vector2(56.,78.)*(1.-k)*u
	var scale0:=1. if small else .91+.09*k+.038*sin(PI*clampf((keepsake-.107)/.398,.0,1.))
	c.draw_set_transform(at,0. if small else -.036+.102*(1.-k),Vector2.ONE*scale0)
	for i in range(5,0,-1):
		c.draw_rect(outer.grow(i*2.07*u),Color(.072,.036,.044,.099*k))
	c.draw_rect(outer,Color(.999,.969,.883,k))
	c.draw_texture_rect(texture,frame,false,Color(1.,1.,1.,k))
	c.draw_rect(frame,Color(.26,.115,.114,.4*k),false,1.24*u)
	var title:String=g.host.line("1.anon_photo_saved")
	var px:=maxi(14,roundi(19.5*u))
	while px>12 and face.get_string_size(title,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x>w-4.:px-=1
	c.draw_string(face,Vector2(-w*.5,h*.5+29.*u+(face.get_ascent(px)-face.get_descent(px))*.5),title,HORIZONTAL_ALIGNMENT_CENTER,w,px,Color(.202,.10,.114,k))
	c.draw_set_transform(Vector2.ZERO)
	return true

func _rig():
	# A short, desk-mounted studio slider above the console. Clamps leave
	# the landing clear. The stage-floor dolly still has its original route.
	board=scene.light(self,Vector3.ZERO,"ff9673",.0,.445)
	var feet=scene.group(self,TRACK,"SlideRails")
	for z in [.108,-STOP-.108]:
		var bracket:=Vector3(-.136,-.073,z)
		scene.bezel(feet,bracket,Vector3(.481,.037,.068),.012,"metal/39445b")
		# Each socket wraps the studio desk rim at x=2.57.
		scene.bezel(feet,Vector3(-.196,-.176,z),Vector3(.071,.177,.068),.008,"metal/39445b")
		scene.bezel(feet,Vector3(-.242,-.252,z),Vector3(.142,.021,.073),.007,"metal/39445b")
		scene.rod(feet,Vector3(-.279,-.214,z),.014,.129,"metal/c39555")
		scene.rod(feet,Vector3(-.279,-.276,z),.026,.013,"hide/a94c3e")
		scene.rod(feet,Vector3(-.195,-.052,z),.017,.012,"metal/f0ce86")
		for x in [-.069,.069]:
			scene.rod(feet,Vector3(x,-.033,z),.014,.071,"metal/8a7751")
			scene.rod(feet,Vector3(x,.021,z),.019,.013,"metal/f3ce84")
	for x in [-.069,.069]:
		scene.beam(feet,Vector3(x,0.,.119),Vector3(x,0.,-STOP-.119),.011,"metal/aac4d3")
	for i in 18:
		var z:float=-float(i)*STOP/17.
		scene.beam(feet,Vector3(.063,.01,z),Vector3(.075,.01,z),.00137,"metal/f4ce97")
	slide=scene.group(self,TRACK,"StudioSlider")
	scene.bezel(slide,Vector3(.0,.028,.0),Vector3(.184,.036,.143),.015,"metal/28354c")
	for side in [-1.,1.]:
		var x:=.069*float(side)
		for z in [-.052,.052]:
			var roll=scene.rod(slide,Vector3(x,.018,z),.019,.033,"metal/c0925e")
			roll.rotation.x=PI*.5
		scene.beam(slide,Vector3(x,.033,.037),Vector3(x,.109,.132),.009,"metal/b4996b")
	scene.beam(slide,Vector3(-.085,.112,.134),Vector3(.085,.112,.134),.014,"hide/b04748")
	for i in [-1.,1.]:
		var cap=scene.rod(slide,Vector3(.081*i,.112,.134),.017,.021,"metal/f1c487")
		cap.rotation.z=PI*.5
	wheel=scene.rod(slide,Vector3(.0,.063,-.012),.052,.037,"metal/393f50")
	camera_node=CameraProp.new()
	slide.add_child(camera_node)
	camera_node.setup_static()
	camera_node.scale=Vector3.ONE*1.336
	camera_node.position=Vector3(.0,.085,-.021)
	head=scene.group(slide,Vector3(.0,.192,.015),"Ready")
	scene.rod(head,Vector3.ZERO,.017,.007,"metal/c58c60")
	scene.ball(head,Vector3(.0,.006,.0),Vector3(.011,.008,.011),"db8955",.0)
	clamp_light=scene.light(head,Vector3(.0,.039,.012),"ffac69",.23,.52)
	spot=SpotLight3D.new()
	scene.walk.add_child(spot)
	spot.name="MagazineKey"
	spot.position=Vector3(4.514,Y+2.271,-13.942)
	spot.look_at(scene.anon.global_position+Vector3(.0,1.145,.0),Vector3.UP)
	spot.spot_angle=37.
	spot.spot_range=3.52
	spot.spot_attenuation=1.68
	spot.spot_angle_attenuation=.755
	spot.light_size=.202
	spot.light_energy=.0
	spot.light_volumetric_fog_energy=.264
	spot.light_color=Color("ffead0")
	scene.rod(scene.walk,Vector3(spot.position.x,5.459,spot.position.z),.086,.024,"metal/564842")
	scene.beam(scene.walk,Vector3(spot.position.x,5.447,spot.position.z),spot.position,.016,"metal/9c7554")
	for i in 4:
		var shell=scene.rod(spot,Vector3(.0,.0,-.022*i),.083+.011*i,.027,"metal/363542")
		shell.rotation.x=PI*.5
	var fresnel=scene.rod(spot,Vector3(.0,.0,-.086),.104,.008,"ffddac",.53)
	fresnel.rotation.x=PI*.5
	fresnel.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	lamp_glass=fresnel.material_override.duplicate()
	fresnel.material_override=lamp_glass
	# No global fog/exposure shift. The shaft stays inside this room.
	var cone:=CylinderMesh.new()
	cone.top_radius=.084
	cone.bottom_radius=.714
	cone.cap_bottom=false
	cone.cap_top=false
	cone.height=1.916
	cone.radial_segments=48
	shaft=MeshInstance3D.new()
	shaft.name="FresnelDust"
	shaft.mesh=cone
	shaft.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	shaft.material_override=ShaderMaterial.new()
	shaft.material_override.shader=preload("res://prologue/fresnel_dust.gdshader")
	spot.add_child(shaft)
	shaft.rotation.x=PI*.5
	shaft.position.z=-.091-cone.height*.5
	for slide_knob in scene.grips:
		var at:=Vector3(.0,.015,.0)
		var bb:AABB=slide_knob.get_aabb()
		at=bb.get_center()
		at.y=bb.end.y+.0006
		var bead=scene.rod(slide_knob,at,.008,.0018,"ffd38e",.01)
		bead.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if not tally:tally=bead.material_override.duplicate()
		bead.material_override=tally

func _wind():
	# The suspension is vertical in world space. Pitch the motor only about
	# the two trunnions. The canopy, yoke and threaded stem never pitch.
	var hanger=scene.group(self,Vector3(4.155,Y+1.821,-13.328),"WindHanger")
	var soffit:float=5.72-hanger.position.y
	hanger.rotation.y=-.852
	scene.rod(hanger,Vector3.UP*(soffit-.012),.098,.024,"metal/353c42")
	scene.rod(hanger,Vector3.UP*(soffit-.038),.059,.028,"metal/ab8958",.0,1.3)
	for j in 4:
		var p:=Vector3(.079*cos(j*PI*.5),soffit-.029,.079*sin(j*PI*.5))
		scene.rod(hanger,p,.007,.01,"metal/b79a6d")
	scene.beam(hanger,Vector3.UP*.298,Vector3.UP*(soffit-.052),.018,"metal/8e7865")
	scene.rod(hanger,Vector3.UP*.309,.041,.061,"metal/a38959")
	scene.beam(hanger,Vector3(-.247,.283,.0),Vector3(.247,.283,.0),.014,"metal/5b5651")
	for side:float in [-1.,1.]:
		var bolt:=Vector3(.247*side,.0,.0)
		scene.beam(hanger,bolt,bolt+Vector3.UP*.283,.014,"metal/5b5651")
		scene.beam(hanger,bolt*.876,bolt*1.059,.022,"metal/b39467")
	var fan=scene.group(hanger,Vector3.ZERO,"Wind")
	fan.rotation.x=.314
	for side:float in [-1.,1.]:
		scene.beam(fan,Vector3(.222*side,.0,.0),Vector3(.222*side,.0,.05),.016,"metal/8e745b")
		scene.beam(fan,Vector3(.181*side,.0,.05),Vector3(.02*side,.0,-.078),.006,"metal/544e47")
	var body=scene.rod(fan,Vector3(.0,.0,-.055),.063,.103,"metal/254053")
	body.rotation.x=PI*.5
	for i in 5:
		var rim=scene.ring(fan,Vector3(.0,.0,.05),.054+i*.042,.0028,"metal/bbae98")
		rim.rotation.x=PI*.5
	for i in 15:
		var t=TAU*float(i)/15.
		scene.beam(fan,Vector3(0.,.0,.05),Vector3(cos(t),sin(t),.0)*.222+Vector3.BACK*.05,.002,"metal/917f62")
	propeller=scene.group(fan,Vector3.ZERO)
	for i in 5:
		var vane=scene.group(propeller)
		vane.rotation.z=TAU*float(i)/5.
		var leaf=scene.ball(vane,Vector3(.124,.0,.0),Vector3(.087,.059,.009),"metal/426377")
		leaf.rotation.x=.34
		leaf.rotation.z=.25
	scene.ball(fan,Vector3(0.,0.,.044),Vector3(.047,.047,.021),"metal/d1a475")

func _draft():
	script_copy=SubViewport.new()
	script_copy.size=Vector2i(1608,704)
	script_copy.disable_3d=true
	script_copy.render_target_update_mode=SubViewport.UPDATE_ONCE
	add_child(script_copy)
	var base=ColorRect.new()
	base.size=script_copy.size
	base.color=Color.WHITE
	script_copy.add_child(base)
	for column in 3:
		var x:=column*536
		for j in 5:
			var rule:=ColorRect.new()
			rule.color=Color("a37463" if j==0 or j==4 else "d9c3ae")
			rule.position=Vector2(x+40,49+150*j)
			rule.size=Vector2(456,4 if j==0 else 2)
			base.add_child(rule)
		for i in 4:
			var part:=(i+column)%4+1
			var number:=Label.new()
			base.add_child(number)
			number.position=Vector2(x+42,68+i*150)
			number.add_theme_font_size_override("font_size",18)
			number.add_theme_color_override("font_color",Color("9f533d"))
			number.text="%02d     /     %02d"%[column+1,part]
			var row:=Label.new()
			base.add_child(row)
			row.position=Vector2(x+40,105+i*150)
			row.size=Vector2(456,85)
			row.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
			if g.host:
				row.add_theme_font_override("font",g.host.menu.letter)
				row.text=g.host.line("1.script_"+str(part))
			row.add_theme_color_override("font_color",Color("382b38"))
			row.add_theme_font_size_override("font_size",34)

func _script():
	_draft()
	var fibre=preload("res://set/reel_stock.gd").texture("res://episodes/gala/palace/Paper002_tone.jpg")
	held=scene.group(self,Vector3.ZERO,"Stack")
	for i in 3:
		var page=scene.group(self,Vector3.ZERO,"Leaf"+str(i))
		var flat=QuadMesh.new()
		flat.size=Vector2(.224,.302)
		flat.subdivide_width=18
		flat.subdivide_depth=12
		var sheet=MeshInstance3D.new()
		page.add_child(sheet)
		sheet.mesh=flat
		var satin=ShaderMaterial.new()
		satin.shader=Paper
		if fibre:satin.set_shader_parameter("fibre",fibre)
		satin.set_shader_parameter("copy",script_copy.get_texture())
		satin.set_shader_parameter("column",float(i))
		satin.set_shader_parameter("cover",1. if i==0 else .73)
		sheet.material_override=satin
		leaves.append(page)
		gloss.append(satin)
	rolled=leaves.front()
	scene.bezel(rolled,Vector3(.066,.133,.012),Vector3(.083,.033,.014),.007,"hide/b53152")
	for x in [.043,.083]:
		scene.beam(rolled,Vector3(x,.123,.021),Vector3(x,.151,.015),.0022,"metal/d9ad6d")
	scene.pool(held,Vector3.ZERO,Vector2(.133,.144),.379)


func active()->bool:
	if not is_instance_valid(port) or port.sea or port.act!=2 or scene.pulling:return false
	if port.midway.active or not g.host:return false
	var at:Vector3=g.player.position
	return at.y>Y-.202 and at.x>1.65 and at.x<5.88 and at.z< -10.12 and at.z> -13.824

func speak()->bool:
	if not active() or step!=PASS:return false
	_advance(LIGHT)
	g.flags["anon_met"]=true
	port.voice("1.anon_quest",6.08)
	scene.anon.play("talk",2.29,g.cam.global_position)
	scene.meet_time=-1.
	hand_call=2.03
	return true

func lights()->bool:
	if not active():return false
	if step==PASS:speak()
	if step!=LIGHT:return false
	_advance(PUSH)
	scene.cue_desk.set_meta("spent",true)
	port.voice("1.anon_step2",4.23)
	g.sounds.point(scene.cue_desk,"lock",-6.4,1.015)
	_expose(.0)
	scene.anon.play("relief",1.13,g.cam.global_position)
	urge=1.49
	return true

func _push():
	if not active() or step!=PUSH or shove>.55:return
	shove=.938
	urge=.0
	port.talent.use("Dolly",slide.to_global(Vector3(.043,.114,.133)),.647)
	g.sounds.point(slide,"roll",-12.,1.264)
	chosen=true

func _ready_eyes()->Vector3:
	return scene.anon.global_position+Vector3(.0,1.391,.036)

func framed()->bool:
	if not active() or step!=POSE or loading:return false
	var eyes=_ready_eyes()
	if g.cam.is_position_behind(eyes):return false
	var origin:Vector3=g.cam.global_position
	var sill:=Plane(Vector3.BACK,-13.695)
	var clear=sill.intersects_segment(origin,eyes)
	if clear==null or clear.x<1.991 or clear.x>4.273:return false
	var uv=g.cam.unproject_position(eyes)/g.get_viewport().get_visible_rect().size
	var distance=g.cam.global_position.distance_to(eyes)
	return distance>=.73 and distance<3.84 and absf(uv.x-.5)<.264 and uv.y>.121 and uv.y<.694

func prompt()->String:
	if not active() or step==PASS or step==DONE:return ""
	if step==POSE and framed() and not loading:return "key.1.shutter|photo"
	if step==PAGES and _near_page():return "key.1.script|action"
	if g.target<0:return ""
	var node=g.targets[g.target][0]
	if step==LIGHT and node==scene.cue_desk:return "key.1.mixer|action"
	if step==PUSH and node==head:return "key.1.dolly|action"
	return ""

func goal()->String:
	if not active():return ""
	match step:
		LIGHT:return "1.pose_light"
		PUSH,POSE:return "1.pose_dolly"
		PAGES:return "1.pose_script"
	return ""

func take_key(event:InputEvent)->bool:
	if not active():return false
	if event.is_action_pressed("action") and step==PAGES and _near_page():
		_rescue()
		return true
	if event.is_action_pressed("photo") or (g.lens and event.is_action_pressed("action")):
		if loading:return true
		if framed():
			# Preserve an early press through the short settling movement.
			if aimed<.956:
				urge=.684
			else:_print()
			return true
	return false

# The operator trips the fan with the camera carriage. The shutter delay
# belongs to the carriage, not the input, and is measured against her clip.
var stumble:=-1.
const SIDE_DROP:=1.63
# A reflex to the blower. During the first flail she pulls her chin up
# toward the camera. Release the gaze before rolling onto the deck.
func gasp(who):
	var weight:=smoothstep(.076,.222,stumble)*(1.-smoothstep(.284,.52,stumble))
	if weight<.001:return
	var rig:Skeleton3D=who.sk
	var id:int=who.ids.Head
	var local:=rig.get_bone_global_pose(id)
	var front:Vector3=(local.basis*rig.get_bone_global_rest(id).basis.inverse()).z.normalized()
	var look:Vector3=local.origin.direction_to(rig.to_local(camera_node.global_position))
	var turn:=Quaternion(front,look)
	var amount:=minf(1.,.917/maxf(.001,turn.get_angle()))*weight
	for bone in ["Neck","Head"]:
		var idx:int=who.ids[bone]
		var joint:=rig.get_bone_global_pose(idx)
		var bend:=Quaternion.IDENTITY.slerp(turn,amount*(.326 if bone=="Neck" else .674))
		joint.basis=Basis(bend)*joint.basis
		rig.set_bone_global_pose(idx,joint)

func _gust():
	loading=true
	aimed=.0
	urge=.0
	stumble=.0
	port.talent.touch()
	air=.0
	reach=-1.
	paper_floor=false
	hand_call=.0
	scene.anon.set_meta("planted_reaction",false)
	scene.anon.play("shock",SIDE_DROP,g.cam.global_position)
	g.sounds.point(propeller,"wind",-14.,1.112)

func _print():
	if loading or not framed() or not g.host:return
	if DisplayServer.get_name()=="headless":return
	_gust()
	var take=SubViewport.new()
	take.size=Vector2i(1920,1080)
	take.world_3d=g.get_world_3d()
	take.msaa_3d=g.get_viewport().msaa_3d
	take.render_target_update_mode=SubViewport.UPDATE_DISABLED
	add_child(take)
	var eye=Camera3D.new()
	take.add_child(eye)
	eye.near=g.cam.near
	eye.far=g.cam.far
	eye.keep_aspect=g.cam.keep_aspect
	eye.global_transform=g.cam.global_transform
	eye.cull_mask=1
	eye.current=true
	var offset:float=clampf((_ready_eyes()-g.cam.global_position).dot(g.cam.global_basis.x),-.16,.16)
	var tree=get_tree()
	# Expose on the first few frames of the windmill, while the face is
	# still in the glass aperture. Read the live rig rather than a pin-up.
	while stumble>=.0 and stumble<.239:
		await tree.physics_frame
		if not is_instance_valid(take) or not is_inside_tree():return
	var actor=scene.anon
	var eyes:Vector3=actor.sk.to_global(actor.sk.get_bone_global_pose(actor.ids.Head).origin)+Vector3.UP*.036
	eye.global_position=camera_node.global_position-Vector3.BACK*.152
	eye.fov=rad_to_deg(2.*atan2(.323,maxf(1.,eye.global_position.distance_to(eyes))))
	eye.look_at(eyes-eye.global_basis.x*offset*.38+Vector3.UP*.054,Vector3.UP)
	g.flash=.921
	g.kick=.49
	g.sfx("snap")
	take.render_target_update_mode=SubViewport.UPDATE_ONCE
	await RenderingServer.frame_post_draw
	if not is_instance_valid(take) or not is_inside_tree():return
	var plate:Image=take.get_texture().get_image()
	take.queue_free()
	loading=false
	if not plate or plate.is_empty() or not g.host.album_obj(KEY,plate):
		g.sounds.point(slide,"lock",-8.,.73)
		air=.0
		return
	texture=ImageTexture.create_from_image(plate)
	g.sounds.point(slide,"paper",-10.,1.17)
	_advance(PAGES)

func _near_page()->bool:
	if step!=PAGES or reach>=.0 or air<.376:return false
	var at=rolled.global_position
	var dist=g.cam.global_position.distance_to(at)
	if dist>3.12:return false
	var direction=g.cam.global_position.direction_to(at)
	return direction.dot(-g.cam.global_basis.z)>(.853 if paper_floor else .674) or dist<.664

func _rescue():
	if not active() or not _near_page():return
	reach=.0
	saved_sheet=rolled.global_transform
	port.talent.use("Cue",rolled.global_position,.645)
	g.sounds.point(rolled,"paper",-6.,1.011)
	if texture:
		g.host.mark(KEY)
		if g.host.has_mark(KEY):
			_advance(DONE)
			page_speed=1.
			keepsake=.0
			_pin()
			port.voice("1.anon_thanks",5.42)
			scene.anon.play("wink",2.25,g.cam.global_position)
			hand_call=2.27
			return
	reach=-1.

func _pin():
	if portrait or not texture:return
	var mount=g.drawer.mirror
	if not is_instance_valid(mount):return
	portrait=scene.group(mount,Vector3(.993,-.432,.012),"ContactPrint")
	portrait.rotation.z=-.108
	var card=scene.bezel(portrait,Vector3.ZERO,Vector3(.372,.238,.003),.009,"fff6dc")
	var quad=QuadMesh.new()
	quad.size=Vector2(.352,.198)
	var print_node=MeshInstance3D.new()
	portrait.add_child(print_node)
	print_node.mesh=quad
	print_node.position=Vector3(.0,.009,.0024)
	var emulsion=StandardMaterial3D.new()
	emulsion.albedo_texture=texture
	emulsion.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	emulsion.texture_filter=BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	print_node.material_override=emulsion
	var tape=scene.bezel(portrait,Vector3(-.094,.114,.004),Vector3(.103,.033,.002),.003,"dc8d73")
	tape.rotation.z=.138
	for part in [card,print_node,tape]:
		part.layers=mount.layers
		part.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func _papers(dt:float):
	var moving=step==PAGES or loading
	page_hot.visible=moving and air>.376
	_breeze(dt)
	var above:=Vector3(3.777,Y+.598,-13.421)
	var landed:=Vector3(3.561,Y+.021,-12.432)
	if moving and not paper_floor and air>=4.158:
		paper_floor=true
		g.sounds.point(rolled,"paper",-10.,.972)
	if reach>=.0:
		reach+=dt
		if reach>.64:reach=-1.
	for i in leaves.size():
		var leaf=leaves[i]
		leaf.visible=(step!=DONE or reach>=.0)
		if not leaf.visible:continue
		var wave=clampf((air-.142*i)/4.12,.0,1.) if moving else .0
		var drift=smoothstep(.0,1.,wave)
		var gust=sin(wave*PI)
		var lap0=wave*TAU
		var b=above+Vector3(-.278,1.376,.259)
		var c=Vector3(2.416,Y+2.195,-11.61)
		var end=landed+Vector3(.171*i,-.002*i,.146*i)
		var pos=above.bezier_interpolate(b,c,end,drift)
		pos+=Vector3(sin(1.34*lap0+i*.451)*.379,cos(2.08*lap0+i)*.197,sin(lap0+i)*.132)*gust
		pos.y=maxf(pos.y,Y+.022)
		leaf.position=pos+Vector3(.0,-.002*i,.0)
		leaf.rotation=Vector3(-PI*.5+.072*i*(1.-drift)+gust*(1.26+.526*sin(lap0*2.41)),.06-.17*i+.286*drift,.23*i+gust*.364*cos(1.461*lap0))
		if reach>=.0:
			var target=g.cam.global_transform*Transform3D(Basis.from_euler(Vector3(-.389,.092,-.084)),Vector3(.118,-.334,-.369))
			leaf.global_transform=saved_sheet.interpolate_with(target,smoothstep(.0,.516,reach))
			leaf.position.y-=.002*i+.347*smoothstep(.393,.643,reach)
		gloss[i].set_shader_parameter("lift",gust)
		gloss[i].set_shader_parameter("swing",fan_clock*7.306+i)
	held.visible=moving and paper_floor
	held.position=Vector3(landed.x,Y+.007,landed.z)
	if not moving and step!=DONE:
		# The clip belongs on the ledge, not above the open landing.
		for i in leaves.size():
			leaves[i].position=Vector3(3.782,Y+.571-.003*i,-13.561+.004*i)
			leaves[i].rotation.x=-PI*.5

func _update_cart(dt:float):
	if chosen and not active():
		shove=.0
		chosen=false
	if step==PUSH and chosen and active():
		var pressure=Input.is_action_pressed("action") and g.cam.global_position.distance_to(slide.global_position)<2.01
		shove=move_toward(shove,1.15 if pressure else .0,dt*(1.653 if pressure else 1.362))
		if shove<=0.:chosen=false
		runner=minf(STOP,runner+dt*shove)
		if runner>=STOP:
			chosen=false
			_advance(POSE)
			shove=.0
			urge=.0
			camera_node.rotation.x=.0
			g.sounds.point(slide,"lock",-8.,1.04)
			scene.anon.play("smile",1.37,g.cam.global_position)
	slide.position=TRACK+Vector3.FORWARD*runner
	head.visible=step==PUSH
	for j in rail_targets.size():
		g.targets[rail_targets[j]][1].z=runner-.012-STOP*j/4.
	wheel.rotation.y=runner*13.489
	camera_node.look_at(_ready_eyes(),Vector3.UP)
	clamp_light.light_energy=.0
	_expose(dt)
	board.hide()

func _expose(dt:float):
	var live:=step>=PUSH
	intensity=move_toward(intensity,1. if live else .0,dt/FADE_IN)
	var key:=smoothstep(.0,.81,intensity)
	if gel_stamp==intensity and shaft.visible==live:return
	gel_stamp=intensity
	var fill:=smoothstep(.12,1.,intensity)
	tally.albedo_color=Color("ffd097") if live else Color("483e44")
	tally.emission_energy_multiplier=3.4 if live else .0
	lamp_glass.albedo_color=Color("364453").lerp(Color("ffefd5"),key)
	lamp_glass.emission_energy_multiplier=4.4*key
	spot.light_energy=KEY_POWER*key
	shaft.visible=live
	shaft.material_override.set_shader_parameter("open_gate",key)
	scene.booth_diffuser.albedo_color=Color("44516c").lerp(Color("ffe6bf"),fill)
	scene.booth_diffuser.emission_energy_multiplier=1.28*fill
	scene.booth_practical.light_color=Color("688bb5").lerp(Color("ffbf89"),fill)
	scene.booth_practical.light_energy=lerpf(.226,1.331,fill)
	scene.booth_lamp.light_energy=lerpf(.059,1.162,fill)
	scene.booth_lamp.light_color=Color("90c5ff").lerp(Color("fff1e7"),fill)
	scene.anon.set_gel(Color("88b5f1").lerp(Color("ffede3"),key),lerpf(.106,.552,key))

func _peace(who,weight:float):
	who.gesture(".R","peace",weight)
	var point=who.to_global(Vector3(-.171,1.331,.245))
	Grip.reach(who,"R",point,who.global_basis*Vector3(-.527,-.93,.08),weight)
	var skeleton:Skeleton3D=who.sk
	var index:int=who.ids["Hand.R"]
	var pose=skeleton.get_bone_global_pose(index)
	var ray=Vector3(.009,.995,.11).normalized()
	var back=-Vector3.BACK.slide(ray).normalized()
	var shape=Basis(-ray,back.cross(-ray).normalized(),back)
	var direction=(skeleton.global_basis.inverse()*who.global_basis*shape*ANON_R.transposed()).orthonormalized()
	pose.basis=pose.basis.orthonormalized().slerp(direction,weight)
	skeleton.set_bone_global_pose(index,pose)

func pose(who)->bool:
	if not who.sk:return false
	if stumble>=0.:return true
	if aimed>.001:
		who.joint("Head",Vector3(.043,.019,-.148)*aimed)
		who.joint("Chest",Vector3(.018,-.033,.056)*aimed)
		_peace(who,aimed)
		return true
	if hand_call>.0:
		var lift=clampf(minf(hand_call,2.03-hand_call)*4.,.0,1.)
		who.gesture(".R","wave_cheer",lift)
		Grip.reach(who,"R",who.to_global(Vector3(-.19+.038*sin(elapsed*8.4),1.296,.233)),Vector3(-.7,-1.,.0),lift)
		return true
	return false

func tick(dt:float):
	elapsed+=dt
	if keepsake>=.0:
		keepsake+=dt
		if keepsake>5.23:keepsake=-1.
	if not g.host or not is_instance_valid(scene.anon):return
	if step==PASS and active() and g.player.position.z< -11.996 and absf(g.player.position.x-3.571)<1.09 and scene.meet_time<0. and port.actual.has("anon_cold_joke_pout"):speak()
	if step==DONE and not portrait and texture:_pin()
	hand_call=maxf(.0,hand_call-dt)
	if stumble>=.0:
		stumble+=dt
		if stumble>SIDE_DROP+.22:
			stumble=-1.
			scene.anon.set_meta("planted_reaction",true)
	if active() and step==POSE and not loading and stumble<.0:
		aimed=move_toward(aimed,1.,dt*3.15)
		var beat=int(elapsed/2.437)
		if beat!=lap and aimed>.72:
			lap=beat
			scene.anon.play("wink",1.172,g.cam.global_position)
			g.sounds.point(slide,"lock",-23.,1.34)
		if urge>.0:
			urge=maxf(.0,urge-dt)
			if aimed>.95 and framed():
				urge=.0
				_print()
	else:
		aimed=move_toward(aimed,.0,dt*3.542)
	_offer()
	_update_cart(dt)
	_papers(dt)
	# No steering or scripted head turn. The zoom follows a voluntary
	# slider push and unwinds if the player turns toward the exit.
	var follow:=.0
	var c:Camera3D=g.cam
	if active() and step in [PUSH,POSE] and not g.low and not g.lens:
		var aim:=c.global_position.direction_to(_ready_eyes()).dot(-c.global_basis.z)
		follow=smoothstep(.763,.949,aim)*smoothstep(.0,STOP,runner)
	track_focus=lerpf(track_focus,follow,1.-exp(-dt*7.26))
	if not g.controls.prefs.reduced and not scene.pulling:
		if not g.lens and track_focus>.002:
			port.opt_lens=16.*track_focus
			c.fov-=port.opt_lens
		if step==PAGES and air>0. and air<.168:
			port.opt_roll=-.05*sin(PI*air/.168)
			c.rotation.z+=port.opt_roll
	propeller.rotation.z+=dt*page_speed*(1.52+25.92*clampf(1.-absf(air-1.91)*.455,.0,1.) if step==PAGES or loading else .242)

