extends Node3D
const COPYBOOK=preload("res://wording.gd")
# +Z is the actor's front. Channels are independent per instance, including when sharing mesh resources.
const BRUSH=preload("res://actors/paper.gdshader")
const INK=preload("res://actors/ink.gdshader")
const HEIGHT={"nyamu":1.64,"mutsumi":1.53,"plush":.2,"umiri":1.58,"taki":1.56,"soyo":1.62,"uika":1.60,"sakiko":1.55,"anon":1.60,"tomori":1.55,"raana":1.50}
const Player=preload("res://actors/motion.gd")
const LOOP=["walk","run","jog","formal","sneak","kneel","crouch","sit","talk","idle","guard","push","phone","dance","fold","carry","sit_talk","rail","slide","jump","drive"]
const DIRECT=["leap","land","use","reach","hit","roll","dash","climb","throw","stagger","rise","dodge","swing","block","nod","deny","recover","landing"]
const MOODS={"shock":{"Wide":.88,"BrowUp":.93,"Round":.72,"JawOpen":.42},"focus":{"Frown":.66,"Pout":.41,"BrowKnit":.78},"relief":{"Soft":.72,"BrowWorry":.49,"Smile":.34},"smile":{"Joy":.81,"Smile":.95,"BrowUp":.48,"JawOpen":.19},"talk":{"BrowUp":.3},"crouch":{"Soft":.28},"nod":{"Soft":.42,"Smile":.28},"wave":{"BrowUp":.71,"Smile":.8},"hit":{"Blink":.93,"Pout":.66,"BrowKnit":.84,"JawOpen":.21},"worried":{"BrowWorry":.96,"Pout":.68,"Soft":.2},"wink":{"Blink.L":1.,"BrowUp.R":.63,"Smile":1.,"Spread":.53},"angry":{"Frown":.8,"BrowKnit":1.,"Pout":.66,"JawOpen":.16}}
var motions
func gesture(side:String,kind:String,weight:=1.):
	if motions:motions.articulation.request(side,kind,weight)
var role:=""
var sk:Skeleton3D
var face:MeshInstance3D
var paint:ShaderMaterial
var voice_frame:Dictionary={}
var gaze_phase:=0.
var figure:Node3D
var names:Dictionary={}
var ids:Dictionary={}
var original:Dictionary={}
var mats:Array[ShaderMaterial]=[]
var clock:=0.
var expression:="idle"
var duration:=0.
var age:=0.
var target:=Vector3.INF
var rng:=RandomNumberGenerator.new()
var blink_in:=2.
var blinking:=-1.
var held:=false
var pose_weight:=0.
var focus:=Vector2.ZERO
var talk_amount:=0.
var leg_phase:=0.
var velocity:=0.
var posture:=""
var cast_id:=""
var mimic:Node3D
var sway:=0.
var hands:Dictionary={}
var follow_cam:Camera3D
var gel:=Color.WHITE
var fill:=1.
var wind:=.1

func load_glb(key:String,path:String):
	var gd:=GLTFDocument.new()
	var state:=GLTFState.new()
	var result=gd.append_from_file(path,state) if path.ends_with(".glb") else gd.append_from_buffer(FileAccess.get_file_as_bytes(path),"",state)
	if result!=OK:push_error(COPYBOOK.text("ud1a5270792")+key);return false
	var actor=gd.generate_scene(state)
	if not is_instance_valid(actor):return false
	prepare(key,actor)
	return true
func prepare(key:String,model:Node3D):
	role=key
	add_to_group(&"dialogue_cast")
	name="Cast_"+role
	figure=model
	add_child(figure)
	rng.seed=hash(key)+357
	blink_in=rng.randf_range(.48,2.63)
	clock=rng.randf_range(0.,6.)
	var skeletons=figure.find_children("*","Skeleton3D",true,false)
	if not skeletons.is_empty():
		sk=skeletons[0]
		motions=Player.new()
		motions.setup(sk,'mutsumi' if key in ['tomori','mutsumi','raana','soyo'] else 'nyamu',float(HEIGHT.get(key,1.60)))
		for i in sk.get_bone_count():
			var bone=sk.get_bone_name(i)
			ids[bone]=i
			original[bone]=sk.get_bone_rest(i)
	for mesh in figure.find_children("*","MeshInstance3D",true,false):
		mesh.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mesh.extra_cull_margin=.45
		if mesh.get_blend_shape_count()>0:
			face=mesh
			for i in face.get_blend_shape_count():
				var tag:=String(face.mesh.get_blend_shape_name(i)).strip_edges()
				names[tag]=i
				_has_o=_has_o or LIPS.KEYS.get(tag,-1)==4
				_has_i=_has_i or LIPS.KEYS.get(tag,-1)==1
		for i in mesh.mesh.get_surface_count():
			var old=mesh.mesh.surface_get_material(i)
			if not old is StandardMaterial3D:continue
			var id=String(old.resource_name).get_slice("_",1)
			var kind={"Wardrobe":0,"Face":5,"Complexion":6,"Coiffure":1,"Silk":2,"Overline":2,"Line":3,"Eye":3,"Lip":3,"Skin":4,"Trim":4}.get(id,0 if old.albedo_texture else 4)
			var mat=ShaderMaterial.new()
			mat.shader=BRUSH
			if id=="Face":paint=mat
			mat.set_shader_parameter("violet",key=="nyamu")
			mat.set_shader_parameter("region",kind)
			if old.albedo_texture:mat.set_shader_parameter("cotton",old.albedo_texture)
			mat.set_shader_parameter("gel",gel)
			mat.set_shader_parameter("stage_fill",fill)
			if id in ["Coiffure","Wardrobe","Skin","Silk","Trim"]:
				var stroke:=ShaderMaterial.new()
				stroke.shader=INK
				var colour:Color=Color("784556")
				match id:
					"Coiffure":colour=Color("584566") if key=="nyamu" else Color("697870")
					"Silk","Skin","Face","Complexion":colour=Color("996767")
					"Trim":colour=Color("9c6567")
					"Wardrobe":colour=Color("55404b")
				stroke.set_shader_parameter("ink",colour)
				stroke.set_shader_parameter("stroke",.000355 if id in ["Silk","Face","Complexion"] else .00041 if id=="Trim" else .00062)
				mat.next_pass=stroke
			mesh.set_surface_override_material(i,mat)
			mats.append(mat)
func set_gel(tint:Color,energy:float,ripple:=.1):
	gel=tint
	fill=energy
	wind=ripple
	for m in mats:
		m.set_shader_parameter("gel",tint)
		m.set_shader_parameter("stage_fill",energy)
func layers(mask:int):
	for mesh in find_children("*","VisualInstance3D",true,false):mesh.layers=mask


func play(mood:String,seconds:float=2.4,look:Vector3=Vector3.INF):
	if mood=="idle" and posture!="":posture=""
	if mood==expression and mood in LOOP and age<duration:
		duration=maxf(duration,age+seconds)
	else:
		expression=mood
		duration=maxf(.1,seconds)
		age=0.
	if look!=Vector3.INF:target=look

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
const LIPS=preload("res://actors/vowels.gd")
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

var _read_level:=-1.

func line_reading(amplitude:float,_beat:float,_accent:bool,_quiet:bool):
	_read_level=amplitude

func clear_speech():
	_vocal=PackedFloat32Array()
	_read_level=-1.

func speak(seconds:float):
	talk_amount=maxf(talk_amount,seconds)
func ink_pose(a:Dictionary):
	if not paint:return
	var close:=float(a.get("Blink",0.))
	var raise:=float(a.get("BrowUp",0.))
	paint.set_shader_parameter("lashes",Vector4(a.get("Blink.L",close),a.get("Blink.R",close),a.get("Soft",0.),a.get("Joy",0.)))
	paint.set_shader_parameter("lids",Vector4(a.get("Wide",0.),a.get("Frown",0.),a.get("LookRight",0.)-a.get("LookLeft",0.),a.get("LookUp",0.)-a.get("LookDown",0.)))
	paint.set_shader_parameter("eyebrows",Vector4(a.get("BrowUp.L",raise),a.get("BrowUp.R",raise),a.get("BrowWorry",0.),a.get("BrowKnit",0.)))
	paint.set_shader_parameter("speech",Vector4(a.get("JawOpen",0.),a.get("Smile",0.),a.get("Pout",0.),a.get("Round",0.)))
	paint.set_shader_parameter("nuance",Vector3(a.get("Spread",0.),a.get("Blush",0.),1.))
const PAINT_KEYS=["Blink.L","Blink.R","Soft","Joy","Wide","Frown","LookLeft","LookRight","LookUp","LookDown","JawOpen","Round","Spread","Smile","Pout","BrowUp.L","BrowUp.R","BrowWorry","BrowKnit","Blush"]
func _weights(dt:float,look:Vector2):
	if not face and not paint:return
	blink_in-=dt
	if blink_in<=0.:
		blinking=0.
		blink_in=rng.randf_range(2.26,5.2)
	if blinking>=0.:blinking+=dt
	var blink:=smoothstep(0.,.062,blinking)*(1.-smoothstep(.086,.185,blinking))
	if blinking>.195:blinking=-1.
	var vowels:=maxf(0.,sin(clock*17.+.88*sin(clock*7.))+.19)
	var talking:=clampf(talk_amount*7.,0.,1.)
	if expression=="talk" and age<duration:talking=maxf(talking,clampf((duration-age)*7.,0.,1.))
	var volume:=minf(.79,.034+vowels*.46+.14*sin(clock*28.)+.065*cos(clock*37.))
	var a:Dictionary=MOODS.get(expression,{})
	var effort:=smoothstep(0.,.13,age)*(1.-smoothstep(maxf(.06,duration-.27),duration,age))
	var breath:=.038*(sin(clock*2.1)+1.)
	if role=="mutsumi":breath*=.52
	var frame:=_mouth_frame()
	var channels:Array=PAINT_KEYS if paint else names.keys()
	for k in channels:
		var base:=String(k).get_slice(".",0)
		var goal:=float(a.get(k,a.get(base,0.)))*effort
		match base:
			"Blink":goal=maxf(blink,goal*(1.-blink))
			"Joy","Soft","Wide","Frown":
				if base=="Soft":goal+=breath*(1.-effort)
				goal*=1.-maxf(blink,1. if (expression=="wink" and k.ends_with(".L") and effort>.4) else 0.)
			"LookLeft":goal=maxf(-look.x,0.)
			"LookRight":goal=maxf(look.x,0.)
			"LookUp":goal=maxf(look.y,0.)
			"LookDown":goal=maxf(-look.y,0.)
			"JawOpen":goal=maxf(goal,volume*talking)
			"Round":goal=maxf(goal,(.5+.47*sin(clock*11.))*talking*(.78 if volume>.14 else .02))
			"Spread":goal=maxf(goal,(.5-.47*sin(clock*11.))*talking*.54)
			"Smile":
				if role=="nyamu":goal+=.0
			"BrowUp":
				if k.ends_with(".L"):goal+=breath*(1.-effort)
		if not frame.is_empty():
			var lip:=LIPS.drive(base,frame,not paint and _has_o,not paint and _has_i)
			if lip>=.0:goal=lip
			elif base in ["ワ","Pout","Smile","にこり"]:goal*=.25
		elif _read_level>=.0 and base in ["JawOpen","あ","mouth_a"]:goal=_read_level
		if paint:voice_frame[k]=clampf(goal,0.,1.)
		elif face:face.set_blend_shape_value(names[k],clampf(goal,0.,1.))
	if paint:ink_pose(voice_frame)
func _process(dt:float):
	if not visible or is_queued_for_deletion():return
	clock+=dt
	age+=dt
	talk_amount=maxf(talk_amount-dt,0.)
	var action:=expression if age<duration else ""
	var pose:="" if posture=="idle" else posture
	if action in LOOP or action in DIRECT:pose=action
	if pose=="":pose="run" if velocity>3.15 else ("walk" if velocity>.2 else "idle")
	if pose=="dodge":pose="roll"
	if not sk:
		if figure and role=="plush":
			figure.rotation.z=sin(clock*2.5)*.027+sin(minf(1.,age/maxf(.1,duration))*PI)*.134
			figure.rotation.x=sin(clock*3.4)*.018
		return
	var desired:=Vector2(.094*sin(clock*1.4)+.13*sin(clock*.65),.049*cos(2.4*clock))
	if target!=Vector3.INF:
		var local:=to_local(target)-Vector3.UP*float(HEIGHT.get(role,1.60))*.89
		desired.x=clampf(atan2(local.x,maxf(.001,local.z)),-1.,1.)
		desired.y=clampf(atan2(local.y,maxf(.001,Vector2(local.x,local.z).length())),-.69,.6)
	var eye:=desired*1.2-focus*.46
	focus=focus.lerp(desired,1.-exp(-dt*6.9))
	var t:=age
	if pose in LOOP:t=clock
	elif motions.tracks.has(pose):t=age/maxf(.05,duration)*float(motions.tracks[pose][1])
	motions.apply(pose,t,dt,pose in LOOP, .084 if pose in ['hit','dash','roll','leap','land','block','swing'] else .19)
	var life:float=1. if pose in ["talk","idle","fold","sit","sit_talk","rail","crouch"] else .28
	var head_q=Vector3(-focus.y*.66,focus.x*.57,.031*sin(clock*1.99))*life
	joint("Head",head_q)
	joint("Neck",head_q*.22)
	var fatigue:float=(sin(clock*4.7)*.18+.32) if pose in ["run","jog","walk","roll","leap"] else wind
	var follow:float=sin(clock*2.21)*.031+sin(clock*1.23)*.021
	rest_joint("RearHair",Vector3(-fatigue*.22+.023*cos(clock*2.93),-focus.x*.18,follow))
	for d in [-1.,1.]:
		var side:=".L" if d>0. else ".R"
		rest_joint("SideLock"+side,Vector3(-fatigue*.14+.031*cos(clock*3.06),-focus.x*.12,d*.019+follow*.65))
		rest_joint("Tail"+side,Vector3(-fatigue*.21+.03*sin(clock*1.89),-focus.x*.28,d*.032+follow))
	motions.finish(self,action,dt)
	_weights(dt,eye.clamp(Vector2(-1.,-1.),Vector2.ONE))
