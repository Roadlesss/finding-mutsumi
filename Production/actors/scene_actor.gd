extends Node3D
# +Z is the actor's front. Channels are independent per instance, including when sharing mesh resources.
const INK=preload("res://actors/ink.gdshader")
const HEIGHT={"nyamu":1.64,"mutsumi":1.53,"plush":.2,"umiri":1.58,"taki":1.56,"soyo":1.62,"uika":1.60,"sakiko":1.55,"anon":1.60,"tomori":1.55,"raana":1.50,"raana_bay":1.50}
const IRIS={"anon":"766c86","sakiko":"ad722a","tomori":"97433e","taki":"774d90","umiri":"228a99","soyo":"5f837b","uika":"7064b3"}
# Centreline heights measured on the supplied cast meshes in bind space.
const LIPS={
	"nyamu":Vector3(1.4167,1.449,.0146),"mutsumi":Vector3(1.3128,1.3449,.0112),
	"soyo":Vector3(1.3954,1.429,.0135),"raana_bay":Vector3(1.2925,1.3211,.0099),
	"anon":Vector3(1.3774,1.4107,.0135),"uika":Vector3(1.3844,1.4057,.0116),
	"taki":Vector3(1.3361,1.3597,.0118),"tomori":Vector3(1.3391,1.3662,.0117),
	"umiri":Vector3(1.3634,1.3947,.0126),"sakiko":Vector3(1.3322,1.3622,.0125)
}
# Representative underside and shade sampled from each actor's original face UVs.
const SWATCH={
	"nyamu":[Color("fff3e9"),Color("fff3e9")],
	"mutsumi":[Color("fff3e9"),Color("fff3e9")],
	"anon":[Color("fff1e6"),Color("fff1e6")],
	"taki":[Color("fff1e9"),Color("ffe3d6")],
	"tomori":[Color("f9e9e4"),Color("f1dfd8")],
	"soyo":[Color("fff1e6"),Color("fff1e6")],
	"umiri":[Color("fff3e9"),Color("fff3e9")],
	"sakiko":[Color("fff1e6"),Color("fff1e6")],
	"uika":[Color("ffebe4"),Color("f7d7ce")],
	"raana_bay":[Color("fff3ef"),Color("f4ebe1")]
}
var features:ShaderMaterial
var curve:=0.
var speaking:=0.
const Player=preload("res://actors/motion.gd")
const LOOP=["walk","run","jog","formal","sneak","kneel","crouch","sit","talk","idle","guard","push","phone","dance","fold","carry","sit_talk","rail","slide","jump","drive"]
const DIRECT=["leap","land","use","reach","hit","roll","dash","climb","throw","stagger","rise","dodge","swing","block","nod","deny","recover","landing"]
var sk:Skeleton3D
var ids:={}
var hands:={}
var footwork
var motions
func gesture(side:String,kind:String,weight:=1.):
	if motions:motions.articulation.request(side,kind,weight)
var velocity:=0.
var focus:=Vector2.ZERO
var posture:=""
# Reuse fitted clips. The game's damage "hit" recoils backwards and the
# legacy "nod" reaches out with a prop, neither suits a passing shutter.
const STILL_POSE:={"taki":"phone","sakiko":"fold","mutsumi":"idle",
	"raana_bay":"rest_day","umiri":"formal","nyamu":"rest_day","tomori":"talk"}
var shutter_look:=Vector3.INF
var portrait_pose:=Callable()
var rigs:=[]
var complexion:Array[ShaderMaterial]=[]
var head_local:=Vector3.ZERO
var talk_amount:=0.
var _read_level:=-1.
var _read_beat:=0.
var _converse:=false
var _intention:=""
var _pulse:=.0
var _accent_wait:=.0
var _focus_to:=Vector3.INF
var _in_line:=false
var _let_go:=.0

func phrasing(intention:String,listener:Vector3):
	_intention=intention
	_focus_to=listener
	_pulse=.0
	_accent_wait=.0
	_in_line=false

func _brow(kind:String)->float:
	if _read_level<0.:return 0.
	var lift:=_read_level*.37+_read_beat*.24+_pulse*.48
	match _intention:
		"panic","urgent":return (.26+.58*lift) if kind=="困る" else .0
		"tsun","sharp","combat":return (.17+.57*lift) if kind=="真面目" else (.28*lift if kind=="怒り" else .0)
		"bright","tease","warm","gentle":return (.32+.55*lift) if kind=="にこり" else .0
		"soft":return (.064+.21*lift) if kind=="困る" else .0
		"calm","action":return .26*lift if kind=="真面目" else .0
	return .0

func _hands_free()->bool:
	return not holding and not portrait_pose.is_valid() and not is_instance_valid(wearer) and not footwork and posture.is_empty() and velocity<.08 and not get_meta("custom_fingers",false)

func can_pose_for_photo()->bool:
	return mode=="idle" and _hands_free() and _read_level<.0 and talk_amount<=.0

func _release_shutter():
	if shutter_look==Vector3.INF:return
	# The next activity may have set posture without calling play(). Do not
	# clear that posture or carry the previous reaction into its first frame.
	shutter_look=Vector3.INF
	mode="idle"
	life=.0
	since=.0

const PHONES=preload("res://actors/vowels.gd")
var _vocal:=PackedFloat32Array()
var _solo:=PackedFloat32Array()
var _has_o:=false
var _has_i:=false

func sing_vowels(frame:PackedFloat32Array):
	_solo=frame

func read_vowels(frame:PackedFloat32Array):
	_vocal=frame

func _mouth_frame()->PackedFloat32Array:
	return _vocal if not _vocal.is_empty() else _solo

func line_reading(amplitude:float,beat:float,accent:bool,quiet:bool):
	_read_level=clampf(amplitude,.0,.82)
	# Leave all contact choreography and posed group shots under the actor's
	# own controller. An idle speaker can use the authored speaking clip.
	_converse=not quiet and _hands_free()
	_read_beat=beat if _converse else .0
	if not quiet and not _in_line and amplitude>.28 and _accent_wait<=.0:
		_pulse=1.
		_accent_wait=.69 if _intention in ["bright","panic","sharp"] else 1.12
	_in_line=amplitude>(.093 if _in_line else .28)
	if accent and blink>.47 and _converse:blink=minf(blink,.16+.12*absf(sin(clock)))

func clear_speech():
	if not _vocal.is_empty():
		_let_go=.24
		talk_amount=.0
	_vocal=PackedFloat32Array()
	phrasing("",Vector3.INF)
	_release_shutter()
	_read_level=-1.
	_read_beat=.0
	_converse=false

var wearer:Node3D
var reach_for:=Vector3.INF
var settle_time:=0.
var last_ground:=true
var relative_lean:=0.
func mirror_action(what:String,destination:Vector3):
	if not is_instance_valid(wearer):return
	var clip:String="reach" if what in ["Snapcap","Rouge","CallBoard"] else "use"
	settle_time=.907
	reach_for=destination
	play(clip,settle_time,destination)
func follow_wearer(dt:float):
	if not is_instance_valid(wearer) or not wearer.is_physics_processing():return
	var body:CharacterBody3D=wearer.player
	var v:Vector3=body.velocity
	velocity=Vector2(v.x,v.z).length()
	var local_v:Vector3=body.global_basis.inverse()*v
	var rushing:bool=velocity>6.0
	var yaw_offset:=atan2(local_v.x,maxf(1.7,absf(local_v.z)))*.28
	relative_lean=lerpf(relative_lean,-yaw_offset,1.-exp(-dt*10.))
	rotation.y=relative_lean
	if settle_time>0.:
		settle_time-=dt
		gaze=reach_for
		return
	if last_ground==false and body.is_on_floor() and wearer.kick>.06:play("land",.36)
	last_ground=body.is_on_floor()
	if wearer.sliding>0.:posture="slide"
	elif not last_ground:posture="jump"
	elif wearer.low:posture="sneak" if velocity>.1 else "crouch"
	else:posture="run" if rushing else ("jog" if velocity>3.4 else ("walk" if velocity>.16 else ""))
	var d=wearer.cam.global_position-wearer.cam.global_basis.z*3.
	gaze=d
	if wearer.target>=0 and wearer.target<wearer.targets.size():
		var hot=wearer.targets[wearer.target]
		if is_instance_valid(hot[0]):gaze=hot[0].to_global(hot[1])

var role:=""
var figure:Node3D
var anim:AnimationPlayer
var joints:Skeleton3D
var shapes:=[]
var mode:="idle"
var life:=0.
var clock:=0.
var since:=0.
var blink:=1.7
var gaze:=Vector3.INF
var holding:=false
var follow_cam:Camera3D
var gel:=Color.WHITE
var fill:=1.
var wind:=.1
var start:=Vector3.ZERO
var tag:=""
var basis_y:=1.

func prepare(id:String,o:Node3D):
	role=id
	add_to_group(&"dialogue_cast")
	clock=float(absi(role.hash())%1201)*.0104
	blink=1.04+fmod(clock,.99)*2.36
	name="Stage_"+role
	figure=o
	add_child(o)
	var players=o.find_children("*","AnimationPlayer",true,false)
	if not players.is_empty():anim=players[0]
	var sks=o.find_children("*","Skeleton3D",true,false)
	if not sks.is_empty():joints=sks[0]
	sk=joints
	if sk and sk.find_bone("Pelvis")>=0:
		motions=Player.new()
		var bank:="mutsumi" if role in ["mutsumi","sakiko","tomori","soyo","uika"] else "nyamu"
		motions.setup(joints,bank,float(HEIGHT.get(role,1.6)))
		for i in sk.get_bone_count():ids[sk.get_bone_name(i)]=i
	for m in o.find_children("*","MeshInstance3D",true,false):
		m.extra_cull_margin=.35
		m.gi_mode=GeometryInstance3D.GI_MODE_DYNAMIC
		for i in m.get_blend_shape_count():
			var key:=String(m.mesh.get_blend_shape_name(i)).strip_edges()
			_has_o=_has_o or PHONES.KEYS.get(key,-1)==4
			_has_i=_has_i or PHONES.KEYS.get(key,-1)==1
			shapes.append([m,i,key])
		for i in m.mesh.get_surface_count():
			var mat=m.mesh.surface_get_material(i)
			if mat is StandardMaterial3D and motions:
				_paint(m,i,mat)
			elif mat is StandardMaterial3D:
				mat.cull_mode=BaseMaterial3D.CULL_DISABLED
				mat.roughness=.84
				mat.specular_mode=BaseMaterial3D.SPECULAR_DISABLED
				mat.diffuse_mode=BaseMaterial3D.DIFFUSE_TOON
				mat.texture_filter=BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
				if mat.albedo_texture:
					mat.emission_enabled=true
					mat.emission_texture=mat.albedo_texture
					mat.emission_energy_multiplier=.23
	if sk and ids.has("Head"):
		var h:=float(HEIGHT.get(role,1.60))
		var rest:=sk.get_bone_global_rest(ids.Head)
		head_local=rest.affine_inverse()*Vector3(0,h-.135,-.016)
	if anim and anim.has_animation("idle"):anim.get_animation("idle").loop_mode=Animation.LOOP_LINEAR
	start=figure.position
	basis_y=figure.scale.y
	play("idle",.5)
func layers(mask:int):
	for v in find_children("*","VisualInstance3D",true,false):v.layers=mask
func set_gel(tint:Color,energy:float,ripple:=.1):
	gel=tint
	fill=energy
	wind=ripple
	for m in rigs:
		m.set_shader_parameter("gel",gel)
		m.set_shader_parameter("energy",fill)
func replace_part(mood:String):
	posture=mood
func joint(key:String,delta:Vector3):
	if key in ids:
		var joint_id:int=ids[key]
		var base:Quaternion=sk.get_bone_pose_rotation(joint_id)
		sk.set_bone_pose_rotation(joint_id,(base*Quaternion.from_euler(delta)).normalized())
func rest_joint(key:String,delta:Vector3):
	if key in ids:sk.set_bone_pose_rotation(ids[key],Quaternion.from_euler(delta))
func socket(key:String)->Node3D:
	if key in hands:return hands[key]
	if not sk or not ids.has(key):return self
	var hook:=BoneAttachment3D.new()
	hook.name=key.replace(".","_")+"_hook"
	sk.add_child(hook)
	hook.bone_name=key
	hands[key]=hook
	return hook
func speak(seconds:float):
	talk_amount=maxf(talk_amount,seconds)

func play(mood:String,sec:=1.8,to:=Vector3.INF):

	shutter_look=Vector3.INF
	if mood!=mode or life<=0.:since=0.
	if mood=="idle":posture=""
	mode=mood
	life=sec

	if to!=Vector3.INF:gaze=to
	if not anim:return
	var key=mood if anim.has_animation(mood) else ("reach" if mood in ["wave","chin","reach","grab","use","pull","throw"] else "idle")

	if anim.has_animation(key) and anim.current_animation!=key:anim.play(key,.134)
func _process(dt:float):
	if wearer:follow_wearer(dt)
	if shutter_look!=Vector3.INF and not _hands_free():_release_shutter()
	clock+=dt
	_pulse=maxf(.0,_pulse-dt*2.61)
	_accent_wait=maxf(.0,_accent_wait-dt)
	_let_go=maxf(.0,_let_go-dt)
	talk_amount=maxf(0.,talk_amount-dt)
	since+=dt
	life-=dt
	if life<=0. and mode!="idle":play("idle",0.)
	blink-=dt
	if blink<-.19:blink=2.35+1.2*sin(clock*.621)
	var closed:=1.-smoothstep(.012,.088,absf(blink+.085))
	var voice:=maxf(0.,sin(since*13.4)*.29+sin(since*22.)*.18+.24) if mode=="talk" or talk_amount>0. else 0.
	if _read_level>=0.:voice=_read_level
	elif _let_go>.0:voice=.0
	var frame:=_mouth_frame()
	if frame.size()==5:voice=frame[0]+frame[1]*.32+frame[2]*.55+frame[3]*.59+frame[4]*.88
	var grin:=mode in ["laugh","relief"]
	if grin or mode=="wink":closed=0.
	for s in shapes:
		var v:=0.
		if not frame.is_empty():
			var lip:=PHONES.drive(s[2],frame,_has_o,_has_i)
			if lip>=.0:
				# The analyser has already smoothed the envelope; a second
				# expression lerp would lag consonants by several frames.
				s[0].set_blend_shape_value(s[1],lip)
				continue
		match s[2]:
			"seated_drape":
				var down:=role=="tomori" and posture=="crouch"
				var prev:float=s[0].get_blend_shape_value(s[1])
				var goal:=1.0 if down else 0.0
				s[0].set_blend_shape_value(s[1],move_toward(prev,goal,dt*7.4))
				continue
			"まばたき","blink","eye_blink","Blink":v=closed
			"笑い","blink_smile","eye_blink_smile":v=1. if grin else 0.
			"src_eye_left":v=clampf(focus.x*.53,0.,.42)*(1.-closed) if not grin and mode!="wink" else 0.
			"src_eye_right":v=clampf(-focus.x*.53,0.,.42)*(1.-closed) if not grin and mode!="wink" else 0.
			"src_eye_up":v=clampf(focus.y*.55,0.,.32)*(1.-closed) if not grin and mode!="wink" else 0.
			"src_eye_down":v=clampf(-focus.y*.55,0.,.32)*(1.-closed) if not grin and mode!="wink" else 0.
			"src_mouth_e","src_mouth_e_small_open":v=voice*.346*maxf(0.,sin(since*9.)) if mode!="shock" else 0.
			"src_mouth_sad":v=.54 if mode in ["worried","fear"] else 0.
			"Wink":v=1. if mode=="wink" else 0.
			"ワ":v=.93 if mode=="laugh" else .53 if mode in ["wink","wave"] else .28 if mode=="relief" else 0.
			"あ","mouth_a","JawOpen":v=.48 if mode=="shock" else voice
			"怒り","eyebrow_angry":v=.72 if mode=="angry" or (role=="taki" and shutter_look!=Vector3.INF) else 0.
			"困る","eyebrow_sad":v=.85 if mode in ["worried","fear"] else 0.
			"にこり","Smile":v=.85 if mode in ["smile","wave","wink"] else 0.
			"う","mouth_o":v=.41 if mode in ["surprise","shock"] else 0.
			"真面目","eyebrow_serious":v=.55 if mode in ["focus","guard"] else 0.
			_:continue
		if _read_level>=0. and s[2] in ["困る","真面目","怒り","にこり"]:v=maxf(v,_brow(s[2]))
		if not frame.is_empty() and s[2] in ["ワ","src_mouth_sad","にこり","Smile"]:v*=.25
		var old:float=s[0].get_blend_shape_value(s[1])
		s[0].set_blend_shape_value(s[1],lerpf(old,v,1.-exp(-dt*(49. if "blink" in s[2] or s[2]=="まばたき" else 14.))))
	if motions:
		_drive(dt)
		if portrait_pose.is_valid():portrait_pose.call(self)
		motions.finish(self,mode,dt)
		if not complexion.is_empty() and ids.has("Head"):
			var face:=sk.global_transform*sk.get_bone_global_pose(ids.Head)*head_local
			for skin in complexion:skin.set_shader_parameter("head_center",face)
			if features:
				var to_bind:Transform3D=sk.get_bone_global_rest(ids.Head)*(sk.global_transform*sk.get_bone_global_pose(ids.Head)).affine_inverse()
				var expression:float=.54 if role in ["nyamu","anon","soyo","uika"] else -.13
				if mode in ["smile","wink","laugh","grin","wave","relief"]:expression=1.28
				if mode in ["shock","angry","fear","worried","guard","focus"]:expression=-.62
				curve=lerpf(curve,expression,1.-exp(-dt*13.))
				speaking=lerpf(speaking,maxf(.52 if _read_level<0. and mode in ["shock","laugh","wink"] else 0.,voice),1.-exp(-dt*14.))
				features.set_shader_parameter("bind_head",to_bind)
				features.set_shader_parameter("acting",Vector2(curve,speaking))
		return
	var run:=mode in ["run","jog","sprint","walk"]
	var pulse:=sin(clock*13.)
	var effort:=smoothstep(0.,.16,since)*smoothstep(0.,.25,life)
	figure.position.y=start.y+(.042*absf(pulse) if run else sin(clock*2.05)*(.0017 if role=="plush" else .003))
	var bow:=0.

	if mode in ["nod","relief"]:bow=sin(minf(1.,since/.58)*PI)*.117
	if role=="plush":
		if mode in ["reach","wave","chin"]:bow=.18*effort
		figure.rotation.z=lerpf(figure.rotation.z,sin(clock*(12. if run else 2.77))*(.132 if run or mode=="wave" else .023),dt*10.)
	figure.rotation.x=lerpf(figure.rotation.x,bow+(.116 if run else 0.),minf(1.,dt*11.))

func _drive(dt:float):
	var action:String={"dodge":"roll","grab":"reach","wave":"reach","pull":"use","chin":"use","sprint":"run","shock":"stagger"}.get(mode,mode)
	# A startle behind a desk keeps both feet on the floor. The full
	# combat stagger drops the pelvis by almost half a metre.
	if mode=="shock" and get_meta("planted_reaction",false):action="deny"
	if action=="idle" or not motions.tracks.has(action):
		action=posture if posture!="idle" and motions.tracks.has(posture) else ("run" if velocity>3.15 else ("walk" if velocity>.2 else "idle"))
	var pose:=action
	if _converse and pose=="idle" and motions.tracks.has("talk"):pose="talk"
	var target:=gaze
	if _converse and _hands_free() and target==Vector3.INF and _focus_to!=Vector3.INF:
		var cue:=to_local(_focus_to)
		if cue.z>.15 and cue.length()<5.2:target=_focus_to
	var leaning:=.0
	if shutter_look!=Vector3.INF:
		pose=STILL_POSE.get(role,pose)
		target=shutter_look
		var weight:=smoothstep(.0,.24,since)*smoothstep(.0,.23,life)
		if role=="mutsumi":leaning=.159*weight
		if role=="taki":
			gesture(".R","wave_cheer",weight)
			leaning=-.096*weight
		if role=="raana_bay":target=gaze
	var age:=since
	var duration:=maxf(.01,life+age)
	var desired:=Vector2(.094*sin(clock*1.4)+.13*sin(clock*.65),.049*cos(2.4*clock))
	if target!=Vector3.INF:
		var local:=to_local(target)-Vector3.UP*float(HEIGHT.get(role,1.60))*.89
		desired.x=clampf(atan2(local.x,maxf(.001,local.z)),-1.,1.)
		desired.y=clampf(atan2(local.y,maxf(.001,Vector2(local.x,local.z).length())),-.69,.6)
	if _converse and _hands_free() and _intention!="":
		# A brief glance away between phrases; never move a planted hand or torso.
		var beat:=sin(_pulse*PI)
		desired.y+=beat*(-.106 if _intention in ["soft","gentle","tsun"] else .041)
		desired.x+=beat*(.063 if role in ["anon","nyamu","sakiko"] else -.032)
	focus=focus.lerp(desired,1.-exp(-dt*6.9))
	var t:=age
	if pose in LOOP:t=clock
	elif motions.tracks.has(pose):t=age/maxf(.05,duration)*float(motions.tracks[pose][1])
	if footwork:t=footwork.clock(self,pose,t,dt)
	motions.apply(pose,t,dt,pose in LOOP, .084 if pose in ['hit','dash','roll','leap','land','block','swing'] else .19,not portrait_pose.is_valid())
	if footwork:footwork.fit(self,dt)
	var life:float=1. if pose in ["talk","idle","fold","sit","sit_talk","rail","crouch"] else .28
	var head_q=Vector3(-focus.y*.66,focus.x*.57,.031*sin(clock*1.99))*life
	if pose in ["idle","talk","fold","phone","guard","sit","sit_talk","kneel","formal"]:
		var pitch:float=joints.get_bone_global_pose(ids.Head).basis.get_euler().x
		head_q.x-=clampf(pitch-.029,-.14,.30)*.78
	if _read_beat>0. and pose in ["talk","idle"] and not portrait_pose.is_valid():
		head_q.x+=.051*sin(PI*_read_beat)
		head_q.z+=.019*sin(TAU*_read_beat)
	if _converse and _hands_free() and pose in ["talk","idle"]:
		var wave:=sin(_pulse*TAU)*sin(_pulse*PI)
		head_q.x+=wave*(.032 if _intention in ["sharp","urgent","panic"] else .016)
		head_q.z+=sin(PI*_pulse)*(.029 if _intention in ["warm","bright","tease"] else -.012)
		var breath:=sin(2.15*clock+.17*sin(clock))*.005
		if ids.has("Spine2"):joint("Spine2",Vector3(breath,.0,.0))
	head_q.z+=leaning
	joint("Head",head_q)
	joint("Neck",head_q*.22)
	var fatigue:float=(sin(clock*4.7)*.18+.32) if pose in ["run","jog","walk","roll","leap"] else wind
	var follow:float=sin(clock*2.21)*.031+sin(clock*1.23)*.021
	rest_joint("RearHair",Vector3(-fatigue*.22+.023*cos(clock*2.93),-focus.x*.18,follow))
	for d in [-1.,1.]:
		var side:=".L" if d>0. else ".R"
		rest_joint("SideLock"+side,Vector3(-fatigue*.14+.031*cos(clock*3.06),-focus.x*.12,d*.019+follow*.65))
		rest_joint("Tail"+side,Vector3(-fatigue*.21+.03*sin(clock*1.89),-focus.x*.28,d*.032+follow))

	preload("res://actors/wardrobe/drape.gd").fit(sk,pose,smoothstep(0.,motions.delay,motions.delay-motions.fade) if motions.delay>0. else 1.)

func _paint(o:MeshInstance3D,i:int,mat:StandardMaterial3D):

	var key:=String(mat.resource_name).get_slice("_",0)
	var shade=ShaderMaterial.new()
	shade.shader=preload("res://actors/couture.gdshader")
	shade.set_shader_parameter("base",mat.albedo_color)
	if mat.albedo_texture:shade.set_shader_parameter("tex",mat.albedo_texture)
	var region:=0
	if key in ["Face","Lip"]:region=1
	elif key=="Sclera":region=5
	elif key=="Iris":region=6
	elif key=="Glint":region=7
	elif key=="Hair":region=2
	elif key=="Skin":region=3
	elif key=="GFace":region=8
	elif key=="GHair":region=9
	elif key=="GTrim":region=10

	elif key=="Hardware":region=4
	shade.set_shader_parameter("part",region)
	shade.set_shader_parameter("textile",2 if key in ["Shoe","Leather"] else 3 if key in ["Knit","Sock"] else 1 if key=="Detail" else 0)
	if region in [3,8,9]:complexion.append(shade)
	if region in [3,8] and SWATCH.has(role):
		shade.set_shader_parameter("jaw_base",SWATCH[role][0])
		shade.set_shader_parameter("jaw_shade",SWATCH[role][1])
	if region==8 and role in LIPS and not mat.resource_name.to_lower().contains("eye"):
		features=shade
		shade.set_shader_parameter("mouth",LIPS[role])

	shade.set_shader_parameter("has_color",(o.mesh.surface_get_format(i)&Mesh.ARRAY_FORMAT_COLOR)!=0)
	shade.set_shader_parameter("tint",role=="mutsumi")
	if region==2 and role=="raana_bay":shade.set_shader_parameter("platinum",true)
	if region==6 and role=="raana_bay":shade.set_shader_parameter("eye_dye", Color("6884ae") if "Blue" in mat.resource_name else Color("bd9632"))

	if region==6 and role in IRIS:shade.set_shader_parameter("eye_dye",Color(IRIS[role]))
	if region in [0,4] and (o.mesh.surface_get_format(i)&Mesh.ARRAY_FORMAT_TEX_UV)!=0:
		var tailored=preload("res://actors/bolts.gd").dress(shade,mat.resource_name,role)
		if not tailored and region==0:preload("res://set/surface.gd").fabric(shade,key)
	if region in [2,4] and (region==4 or role=="mutsumi"):
		var outline=ShaderMaterial.new()
		outline.shader=INK

		outline.set_shader_parameter("stroke",.0006 if region in [2,3] else .00034 if "_Loom_" in mat.resource_name else .00083)
		outline.set_shader_parameter("ink",Color("965758") if region==3 else Color("554363") if region==2 and role=="nyamu" else Color("5b7668") if region==2 else Color("382d40"))
		shade.next_pass=outline
	o.set_surface_override_material(i,shade)

	rigs.append(shade)
