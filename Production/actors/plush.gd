extends Node3D
## A seated, 20 cm sewn companion. All motion is inside the actor. Stage scripts
## own the attachment point on the player's shoulder, trolley, tray or table.
var role:=""
var perched:=false
var cling:=0.
var figure:Node3D
var joints:Skeleton3D
var mode:="idle"
var life:=0.
var since:=0.
var clock:=0.
var gaze:=Vector3.INF
var gel:=Color.WHITE
var wind:=.1
var fill:=1.
# Albedo is already painted on the original cloth; additional real-time specular
# on the embroidered face washes out the thread and pupils under hard spotlights.
static var _fabric:Shader
var _materials:Array[ShaderMaterial]=[]
const WEAVE:="""
shader_type spatial;
render_mode unshaded, cull_disabled;
uniform sampler2D embroidery : source_color, filter_linear_mipmap_anisotropic;
uniform vec3 gel : source_color = vec3(1.0);
uniform float exposure=1.0;
varying vec3 doll_space;
void vertex(){ doll_space=VERTEX; }
void fragment(){
	vec3 yarn=texture(embroidery,UV).rgb;
	vec3 n=normalize(NORMAL);
	float card=dot(n,normalize(vec3(-.45,.64,.71)));
	float wrap=.58+.18*smoothstep(-.6,.17,card)+.23*smoothstep(-.12,.71,card);
	float fibre=pow(1.-abs(dot(n,VIEW)),3.7);
	vec3 dyed=yarn*vec3(.975,.98,1.02)*wrap*mix(vec3(1.),gel,.23);
	dyed+=fibre*vec3(.105,.122,.104)*(.6+.4*max(card,0.));
	dyed*=.83+.17*smoothstep(.004,.044,doll_space.y);
	ALBEDO=dyed*clamp(.77+.23*exposure,.8,1.16);
}
"""
var _links:={}
var _prior:=Vector3.INF
var _previous_v:=Vector3.ZERO
var _bounce:=Vector3.ZERO
var _stride:=0.
var _speed:=0.
var _pitch:=0.
var _yaw:=0.

func prepare(id:String,o:Node3D):
	role=id
	name="Stage_"+role
	figure=o
	add_child(o)
	var sks:=o.find_children("*","Skeleton3D",true,false)
	if sks.size():
		joints=sks[0]
		for i in joints.get_bone_count():_links[String(joints.get_bone_name(i))]=i
	for m in o.find_children("*","MeshInstance3D",true,false):
		m.extra_cull_margin=.12
		for i in m.mesh.get_surface_count():
			var source=m.mesh.surface_get_material(i)
			if source is StandardMaterial3D:
				if not _fabric:
					_fabric=Shader.new()
					_fabric.code=WEAVE
				var mat:=ShaderMaterial.new()
				mat.shader=_fabric
				mat.set_shader_parameter("embroidery",source.albedo_texture)
				_materials.append(mat)
				m.set_surface_override_material(i,mat)
	set_gel(gel,fill,wind)
	play("idle",.5)

func layers(mask:int):
	for v in find_children("*","VisualInstance3D",true,false):v.layers=mask

func set_gel(tint:Color,energy:float,ripple:=.1):
	gel=tint
	fill=energy
	wind=ripple
	for mat in _materials:
		mat.set_shader_parameter("gel",gel)
		mat.set_shader_parameter("exposure",fill)

func play(mood:String,sec:=1.8,to:=Vector3.INF):
	if mood!=mode or life<.09:since=0.
	mode=mood
	life=sec
	gaze=to

func _rotate(key:String,q:Quaternion,weight:float):
	if not _links.has(key):return
	var i:int=_links[key]
	joints.set_bone_pose_rotation(i,joints.get_bone_pose_rotation(i).slerp(q,weight).normalized())

func _translate(key:String,offset:Vector3,weight:float):
	if not _links.has(key):return
	var i:int=_links[key]
	var dest:=joints.get_bone_rest(i).origin+offset
	joints.set_bone_pose_position(i,joints.get_bone_pose_position(i).lerp(dest,weight))

func _turn(key:String,pitch:float,yaw:float,roll:float,weight:float):
	_rotate(key,Quaternion.from_euler(Vector3(pitch,yaw,roll)),weight)

func _swing(sign_x:float,lift:float,arc:float)->Quaternion:
	return Quaternion(Vector3.UP,-sign_x*arc)*Quaternion(Vector3.BACK,sign_x*lift)

# Derive forearm orientation in parent space. The cuff flexes around its seam,
# so the mittens meet in front of the neckerchief without cutting into the head.
func _arm(s:float,a:Vector4,curl:float,k:float):
	var side:="_L" if s>0. else "_R"
	var q:=_swing(s,a.x,a.y)
	var end:=_swing(s,a.z,a.w)
	var press:=smoothstep(.96,1.96,a.y)
	_translate("Sleeve"+side,Vector3(-.003*s,.0014,.009)*press,k)
	_rotate("Sleeve"+side,q,k)
	_rotate("Cuff"+side,q.inverse()*end,k)
	_turn("Mitten"+side,-.14*curl,-s*.19*curl,s*.09*curl,k)

func _step(s:float,kick:float,twist:float,k:float):
	var side:="_L" if s>0. else "_R"
	_turn("Leg"+side,-kick,s*twist,.03*s*sin(_stride)*_speed,k)
	_turn("Shoe"+side,.42*kick,-s*twist*.4,-s*kick*.44,k)

# Follow real stage movement in addition to named acting cues. Ignore warps
# during chapter changes, attach/detach and restoring a checkpoint.
func _carrier(dt:float):
	var v:=Vector3.ZERO
	if _prior.is_finite() and _prior.distance_to(global_position)<minf(.35,dt*2.6):
		v=global_basis.orthonormalized().inverse()*((global_position-_prior)/dt)
	_prior=global_position
	_bounce=_bounce*exp(-dt*10.)+(v-_previous_v).limit_length(.8)*.16
	_previous_v=v
	var running:=mode in ["run","jog","walk","sprint","climb","crawl"]
	var pace:=1. if running else .85*smoothstep(.045,.58,absf(v.z))
	if mode not in ["idle","walk","run","jog","sprint","crawl","climb"]:pace*=.08
	_speed=lerpf(_speed,pace,1.-exp(-dt*13.))
	_stride+=dt*lerpf(7.8,14.4,_speed)
	var pitch:=0.
	var yaw:=0.
	if gaze.is_finite():
		var d:=to_local(gaze)-Vector3.UP*.118
		yaw=clampf(atan2(d.x,d.z),-.59,.59)
		pitch=clampf(-atan2(d.y,Vector2(d.x,d.z).length()),-.28,.24)
	_pitch=lerpf(_pitch,pitch,1.-exp(-dt*8.))
	_yaw=lerpf(_yaw,yaw,1.-exp(-dt*8.))

func _process(dt:float):
	if not figure or not joints:return
	if not is_visible_in_tree():
		_prior=Vector3.INF
		return
	dt=minf(dt,.06)
	clock+=dt
	since+=dt
	life-=dt
	if life<=0. and mode!="idle":play("idle",0.)
	_carrier(dt)
	var k:=1.-exp(-dt*22.)
	var t:=since
	var floaty:=sin(clock*2.36)
	var hop:=maxf(0.,sin(_stride*2.-.74))*_speed
	var stride:=sin(_stride)
	var pulse:=sin(_stride-.64)
	var lean:=.027*floaty+.078*_speed-_bounce.z
	var tilt:=.023*sin(clock*1.79)-pulse*.088*_speed+_bounce.x
	var pitch:=_pitch+.014*sin(clock*2.36-.39)
	var yaw:=_yaw+.048*sin(clock*1.09)
	var roll:=-.4*tilt+.012*sin(clock*1.52)
	var shift:=Vector3(.002*stride*_speed,.004*hop,0.)
	var speed:=_speed
	var f:=smoothstep(.02,.23,t)*smoothstep(-.015,.17,life)
	var gather:=0.
	var wave:=sin(t*13.7)
	var nod:=sin(PI*clampf((t-.03)/.59,0.,1.))
	var startle:=smoothstep(.0,.083,t)*(1.-smoothstep(.12,.48,t))
	match mode:
		"nod","yes":
			pitch+=.33*nod-.06*f*sin((t-.52)*9.5)*smoothstep(.52,.67,t)
			lean+=.09*nod
		"relief","smile":
			pitch+=.13*nod-.075*f
			roll+=f*.089
			lean-=f*.058
		"deny","no":
			yaw+=sin(t*14.)*.38*f
			roll+=wave*.064*f
		"focus","chin","watch":
			lean+=.081*f
			roll+=.113*f
		"wave":
			roll-=.163*f
			tilt+=.068*f
			pitch+=.097*nod
		"reach","grab","use","pull","throw","hold":
			lean+=.13*f
			pitch-=.067*f
			tilt-=.081*yaw*f
			if mode in ["grab","hold","pull"]:gather=smoothstep(.19,.53,t)*f
			if mode=="pull":
				lean-=.27*gather
				shift.z-=.006*gather
		"clap":
			gather=smoothstep(.04,.83,-cos((t-.03)*12.9))*f
			lean+=.056*gather
			pitch+=.08*gather
		"climb","crawl":
			lean+=.17*f
			pitch-=.28*f
			shift.y+=.006*hop
		"shock","surprise","fear","struggle":
			pitch-=.145*startle
			lean-=.19*startle
			yaw+=f*wave*.13
			shift.y+=.008*startle
			if mode=="struggle":tilt+=wave*.112*f
		"tuck","worried","guard":
			pitch+=.18*f
			lean+=.084*f
			roll-=.082*f
		"sway","dance","talk":
			tilt+=.148*sin(t*5.11)*f
			roll+=.083*sin(t*5.11-.65)*f
			pitch+=.062*sin(t*11.)*f
	var weight:=1.-exp(-dt*15.)
	if perched:
		shift=Vector3.ZERO
		tilt+=.043*cling
		pitch+=.067*cling
	_translate("Seat",shift,weight)
	_turn("Cotton",lean,.29*yaw,tilt,weight)
	_turn("Head",pitch,.71*yaw,roll,1.-exp(-dt*12.))
	_turn("Fringe",-.56*(pitch+lean)+.018*floaty,-.69*yaw,-.47*tilt+wind*.063*sin(clock*3.),1.-exp(-dt*7.5))
	for s in [1.,-1.]:
		var a:=Vector4(.025,.03,.037,.05)*floaty
		var kick:float=.35*maxf(0.,s*stride)*speed
		var turn:float=.03*speed
		var curl:=.0
		var arm:float=maxf(0.,-s*pulse)
		a+=Vector4(.27,.91,.38,1.12)*arm*speed
		match mode:
			"wave":
				if s<0.:
					a=Vector4(.89+.11*wave,.69,1.46+.31*wave,.11+.19*wave)*f
					curl=f*wave
				else:a+=Vector4(.09,.54,.18,.89)*f
				kick+=maxf(0.,s*wave)*.124*f
			"reach","throw","use","grab","hold","pull":
				var high:=clampf(-_pitch*1.2,-.056,.28)
				a=Vector4(.78+high,1.36,.72+high,1.9)*f
				if mode in ["reach","use","throw"] and s*_yaw<-.14:a*=.37
				a=a.lerp(Vector4(.58,1.73,.89,2.38),gather)
				curl=gather
			"clap":
				a=Vector4(.72,1.07,.82,1.44)*f+Vector4(.043,.72,-.06,1.04)*gather
				curl=.7*gather
			"climb","crawl":
				a=Vector4(.64+.53*arm,1.27,.71+.62*arm,1.63)*f
				kick+=.13*f
				turn=.095*f
			"fear","shock","surprise","struggle":
				var throw_up:=f*.64+startle*.48
				if mode=="struggle":
					throw_up+=s*.28*wave*f
					kick+=maxf(0.,s*wave)*.42*f
				a=Vector4(.81,.36,1.09,.67)*throw_up
			"focus","chin":a=Vector4(.49,1.21,.91,2.3)*f if s<0. else a
			"tuck","worried","guard":a=Vector4(.44,1.41,1.03,2.17)*f
			"dance","sway":
				a=Vector4(.56,.28,.72,.38)*(.66+.48*sin(t*5.11)*s)*f
				kick+=maxf(0.,sin(t*5.11)*s)*.28*f
			"relief","smile":a=Vector4(.192,.77,.34,1.35)*f
		if perched:
			# Her inside mitten holds the collar. The free arm can still wave.
			if s>0. and mode in ["idle","wave","guard","run","walk","grab","shock"]:
				a=Vector4(.088,.23,.26,.26).lerp(Vector4(.37,.49,.69,.87),cling)
				curl=cling
			kick*=.58
		_arm(s,a,curl,k)
		_step(s,kick,turn,k)
