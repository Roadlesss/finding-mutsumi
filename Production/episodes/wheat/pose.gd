extends RefCounted

# Directions in the performer's standing frame. Solve after the original clip so
# shoulder height and breathing still come from the sampled performance.
static func aim(a,bone:String,child:String,axis:Vector3,amount:float):
	if not a.ids.has(bone) or not a.ids.has(child):return
	var sk:Skeleton3D=a.joints
	var b:int=a.ids[bone]
	var p:=sk.get_bone_global_pose(b)
	var x:=sk.get_bone_global_pose(a.ids[child]).origin-p.origin
	if x.length_squared()<.0001:return
	var parent:=sk.get_bone_global_pose(sk.get_bone_parent(b)).basis.get_rotation_quaternion()
	var rot:=Quaternion(x.normalized(),axis.normalized())
	var base:=sk.get_bone_pose_rotation(b)
	var wanted:=parent.inverse()*rot*parent*base
	sk.set_bone_pose_rotation(b,base.slerp(wanted,amount).normalized())
static func arm(a,left:bool,upper:Vector3,low:Vector3,w:float):
	var suffix:=".L" if left else ".R"
	aim(a,"Arm"+suffix,"Forearm"+suffix,upper,w)
	aim(a,"Forearm"+suffix,"Hand"+suffix,low,w)

# Plant both shoes before bending the knees. Work in the skeleton's coordinates.
static func dip(a,w:float,d:float):
	var sk:Skeleton3D=a.joints
	var pelvis:int=a.ids.Pelvis
	var old=[]
	for suffix in [".R",".L"]:old.append(sk.get_bone_global_pose(a.ids["Foot"+suffix]))
	sk.set_bone_pose_position(pelvis,sk.get_bone_pose_position(pelvis)+Vector3(.0,-d,-d*.43)*w)
	for i in 2:
		var side:=1. if i else -1.
		var suffix:=".L" if i else ".R"
		var sh:int=a.ids["Thigh"+suffix]
		var k:int=a.ids["Shin"+suffix]
		var end:int=a.ids["Foot"+suffix]
		var v:Vector3=old[i].origin-sk.get_bone_global_pose(sh).origin
		var l1:=sk.get_bone_rest(k).origin.length()
		var l2:=sk.get_bone_rest(end).origin.length()
		var dist:=clampf(v.length(),.061,l1+l2-.001)
		var axis:=v.normalized()
		var h:float=(l1*l1-l2*l2+dist*dist)/(2.*dist)
		var pole:=Vector3(side*.22,0,1.).slide(axis).normalized()
		var bend:=axis*h+pole*sqrt(maxf(.0,l1*l1-h*h))
		aim(a,"Thigh"+suffix,"Shin"+suffix,bend,smoothstep(0.,.18,w))
		aim(a,"Shin"+suffix,"Foot"+suffix,v-bend,smoothstep(0.,.18,w))
		var rot:Quaternion=sk.get_bone_global_pose(k).basis.get_rotation_quaternion().inverse()*old[i].basis.get_rotation_quaternion()
		sk.set_bone_pose_rotation(end,rot.normalized())

static func wave(a,sgn:float,w:float):
	# Knuckle movement is layered separately on the same body in fan.gd.
	var end:=".L" if sgn>0. else ".R"
	a.joint("Hand"+end,Vector3(-.05,-.518*sgn,sgn*(-.071+.132*sin(a.clock*5.1)))*w)

static func frame(a,w:float,company:Dictionary={}):
	if w<.001:return
	var tilt:Vector3
	var head:=Vector3.ZERO
	match a.role:
		"nyamu":
			dip(a,w,.055)
			tilt=Vector3(.351,.064,-.172)
			head=Vector3(-.236,-.112,-.052)
		"mutsumi":
			dip(a,w,.012)
			tilt=Vector3(.256,-.04,.151)
			head=Vector3(-.192,.13,.04)
		"anon":
			tilt=Vector3(.107,.19,-.246)
			head=Vector3(-.085,-.117,.061)
		"taki":
			tilt=Vector3(.092,.192,.138)
			head=Vector3(-.076,-.122,-.189)
		"tomori":
			dip(a,w,.033)
			tilt=Vector3(.317,.026,.039)
			head=Vector3(-.23,.019,.08)
		"soyo":
			tilt=Vector3(.208,-.097,.113)
			head=Vector3(-.141,-.007,-.039)
		"raana_bay":
			dip(a,w,.063)
			tilt=Vector3(.223,.03,-.162)
			head=Vector3(-.186,-.144,-.038)
		"uika":
			tilt=Vector3(.148,-.105,.22)
			head=Vector3(-.139,.021,.091)
		"sakiko":
			tilt=Vector3(.031,.042,-.076)
			head=Vector3(.018,.184,-.068)
		"umiri":
			tilt=Vector3(.137,.024,-.038)
			head=Vector3(-.043,-.03,.042)
	a.joint("Spine",tilt*w)
	a.joint("Neck",head*.48*w)
	a.joint("Head",head*.52*w)
	match a.role:
		"nyamu":
			arm(a,false,Vector3(-.77,-.55,.47),Vector3(.19,.97,.26),w)
			wave(a,-1.,w)
			drape(a,1.,w,company,"mutsumi",".L",Vector3(.06222,-.11285,-.04891),Vector3(.351,1.027,1.494),Vector3(.434,-.351,.83),Vector3(.891,.3,-.339))
		"mutsumi":
			if "nyamu" in company and company.nyamu.global_position.distance_to(a.global_position)<.597:
				drape(a,-1.,w,company,"nyamu","Pelvis",Vector3(.0656,.0542,.14504),Vector3(.269,.979,1.662),Vector3(-.867,-.488,.018),Vector3(-.032,.057,.995))
			else:
				release(a)
				arm(a,false,Vector3(-.21,-.91,.27),Vector3(.519,-.557,.673),w)
			arm(a,true,Vector3(.16,-.98,.27),Vector3(-.19,-.91,.45),w)
		"anon":
			arm(a,false,Vector3(-.811,.246,.312),Vector3(.174,.85,.433),w)
			wave(a,-1.,w)
			drape(a,1.,w,company,"taki",".R",Vector3(-.08646,.04171,-.02280),Vector3(-1.1218,1.3852,.5886),Vector3(.651,.400,.645),Vector3(-.584,.807,.089))
		"taki":
			drape(a,1.,w,company,"umiri",".R",Vector3(-.08835,.04098,-.00674),Vector3(-.5772,1.5414,.4841),Vector3(.448,-.057,.892),Vector3(-.254,.949,.188))
			grip(a,-1.,Vector3(-.987,1.192,.647),Vector3(-.66,-.51,.67),w,Vector3.FORWARD)
		"tomori":
			arm(a,false,Vector3(-.28,-.826,.352),Vector3(.515,.738,.635),w)
			arm(a,true,Vector3(.31,-.826,.348),Vector3(-.511,.699,.613),w)
		"soyo":
			arm(a,false,Vector3(-.188,-.948,.318),Vector3(.372,.539,.691),w)
			grip(a,1.,Vector3(.542,1.498,.857),Vector3(.203,.947,.084),w,Vector3.BACK)
		"raana_bay":
			for s in [-1.,1.]:
				var aim0:Vector3=a.to_global(Vector3(.064*s,.991-.012*s,.227))
				var toward:Vector3=a.global_basis*Vector3(.193*s,.257,.964)
				grip(a,s,aim0,toward,w,a.global_basis*Vector3(-s,.0,.0))
		"uika":
			arm(a,true,Vector3(.533,-.512,.28),Vector3(.094,.863,.316),w)
			drape(a,-1.,w,company,"sakiko",".L",Vector3(.10603,-.00017,-.01945),Vector3(.9881,1.4166,.6313),Vector3(-.15,.01,.989),Vector3(.831,.544,.12))
		"sakiko":
			arm(a,false,Vector3(-.274,-.923,.251),Vector3(.157,-.821,.233),w)
			arm(a,true,Vector3(.404,-.911,.211),Vector3(-.11,-.794,.27),w)
		"umiri":
			grip(a,-1.,Vector3(-.520,1.403,.937),Vector3(-.023,.99,.07),w,Vector3.BACK)
			drape(a,1.,w,company,"soyo",".R",Vector3(-.10395,-.03012,-.01199),Vector3(-.1611,1.4439,.4402),Vector3(.416,-.021,.909),Vector3(-.749,.56,.355))

# The contact patch moves with the other actor's sleeve. Independent
# elbow planes keep hair outside the fingers and wrists within the joint cone.
static func drape(a,side:float,w:float,company:Dictionary,key:String,sleeve:String,offset:Vector3,elbow:Vector3,along:Vector3,back:Vector3):
	if not key in company:return
	var other=company[key]
	# A hand against a waistband must follow the hip. The shoulder rocks
	# by several millimetres independently of the skirt during a breath.
	var anchor:="Arm"+sleeve if sleeve.begins_with(".") else sleeve
	if not ("sk" in other and other.sk and other.ids.has(anchor)):return
	var target:Vector3=other.sk.to_global(other.sk.get_bone_global_pose(other.ids[anchor]).origin)+offset
	grip(a,side,target,along,w,-back,elbow)
	if not other.get("figure"):return
	if not a.has_meta("contact_cloth"):
		var cloth:=[]
		var suit:=other.figure.find_child("Costume",true,false) as MeshInstance3D
		if suit and suit.mesh:
			for i in suit.mesh.get_surface_count():
				var fabric:=suit.get_active_material(i) as ShaderMaterial
				if fabric and fabric.get_shader_parameter("part")==0:cloth.append(fabric)
		a.set_meta("contact_cloth",cloth)
	var weight:=smoothstep(.856,.999,w)
	var hand:=target+along*.059-back*.014
	var fingertips:=target+along*(.117 if a.role in ["umiri","taki"] else .098)-back*(.032 if a.role in ["umiri","taki"] else .046)
	for fabric in a.get_meta("contact_cloth"):
		fabric.set_shader_parameter("hand_contact",Vector4(hand.x,hand.y,hand.z,.059*weight))
		fabric.set_shader_parameter("finger_contact",Vector4(fingertips.x,fingertips.y,fingertips.z,.042*weight))
	a.set_meta("pressing_sleeve",true)

static func release(a):
	if not a.get_meta("pressing_sleeve",false):return
	for fabric in a.get_meta("contact_cloth",[]):
		fabric.set_shader_parameter("hand_contact",Vector4.ZERO)
		fabric.set_shader_parameter("finger_contact",Vector4.ZERO)
	a.set_meta("pressing_sleeve",false)

# Wrist targets are in world space. Solve the elbow with a side/down pole, then
# rotate the palm about the wrist. Every pose starts from this frame's clip.
static func grip(a,side:float,where:Vector3,forward:Vector3,w:float,palm:=Vector3.ZERO,elbow:=Vector3.INF):
	if w<.001:return
	var suffix:=".L" if side>0. else ".R"
	var sk:Skeleton3D=a.joints
	var i:int=a.ids["Arm"+suffix]
	var j:int=a.ids["Forearm"+suffix]

	var k:int=a.ids["Hand"+suffix]
	var shoulder:=sk.get_bone_global_pose(i).origin
	var l1:=sk.get_bone_rest(j).origin.length()
	var l2:=sk.get_bone_rest(k).origin.length()
	var v:=sk.to_local(where)-shoulder
	var d:=clampf(v.length(),absf(l1-l2)+.003,l1+l2-.003)
	var axis:=v.normalized()
	var h:=(l1*l1-l2*l2+d*d)/(2.*d)
	var pole:=Vector3(side*.59,-1.,-.36).slide(axis).normalized()
	if elbow.is_finite():pole=(sk.to_local(elbow)-shoulder).slide(axis).normalized()
	var e:=axis*h+pole*sqrt(maxf(0.,l1*l1-h*h))
	aim(a,"Arm"+suffix,"Forearm"+suffix,e,w)
	aim(a,"Forearm"+suffix,"Hand"+suffix,axis*d-e,w)
	var base:=sk.get_bone_global_pose(k).basis
	if elbow.is_finite() and a.motions:
		var bones=a.motions.articulation
		if bones and bones.frame.has(suffix):
			var rest:Basis=bones.frame[suffix]
			var x:=forward.normalized()*side
			var z:=(-palm).slide(x).normalized()
			var axes:=Basis(x,z.cross(x).normalized(),z)
			var target:Basis=sk.global_basis.orthonormalized().transposed()*axes*rest.transposed()
			# Share pronation with the forearm. Rotating only the hand by
			# 150 degrees collapses the wrist where both skin weights meet.
			var lower:=sk.get_bone_global_pose(j)
			var rest0:=lower.basis.orthonormalized()*sk.get_bone_rest(k).basis.orthonormalized()
			var swing:Quaternion=(target*rest0.transposed()).orthonormalized().get_rotation_quaternion()
			var ray:=lower.origin.direction_to(sk.get_bone_global_pose(k).origin)
			var value:=Vector3(swing.x,swing.y,swing.z).dot(ray)
			var roll0:=wrapf(2.*atan2(value,swing.w),-PI,PI)
			lower.basis=Basis(ray,roll0*.757*w)*lower.basis
			sk.set_bone_global_pose(j,lower)
			var local:Basis=lower.basis.orthonormalized().transposed()*target
			sk.set_bone_pose_rotation(k,sk.get_bone_pose_rotation(k).slerp(local.orthonormalized().get_rotation_quaternion(),w).normalized())
			return
	var v0:=(base*Vector3(.49*side,-1.,.306)).normalized()
	var tip:=(sk.global_basis.inverse()*forward).normalized()
	var q:=Quaternion(v0,tip)
	if palm.length_squared()>.0001:
		# Rotate the flat of the palm by twisting about the fingers instead
		# of driving fingers through the camera's front panel.
		var up0:=(q*(base*Vector3(-.85*side,-.519,-.117))).slide(tip).normalized()
		var up1:=(sk.global_basis.inverse()*palm).slide(tip).normalized()
		q=Quaternion(tip,up0.signed_angle_to(up1,tip))*q
	var parent:=sk.get_bone_global_pose(j).basis.get_rotation_quaternion()
	var roll:=sk.get_bone_pose_rotation(k)
	sk.set_bone_pose_rotation(k,roll.slerp(parent.inverse()*q*parent*roll,w).normalized())

# A glance passes from one pair to the next. Feet stay on their steps and the
# shoulders follow the gaze with a delay. These poses fade into the shutter
# movement, so the twins of an action are always blended in one skeleton.
static func visiting(a,w:float):
	if w<.0001:return
	var t:float=a.clock
	var turn:=.0
	var nod:=.0
	var tilt:=.0
	var bob:=sin(2.73*t+a.get_index()*.723)
	var beat:=sin(1.216*t+a.get_index()*.37)
	var look:=smoothstep(-.63,.18,beat)
	var l:=Vector3(.218,-.981,.117)
	var r:=Vector3(-.213,-.959,.169)
	var l2:=Vector3(-.127,-.919,.359)
	var r2:=Vector3(.077,-.943,.286)
	match a.role:
		"anon":
			turn=.56+.191*look
			tilt=-.118+.055*bob
			nod=-.063+.107*bob
			r=Vector3(-.513,-.635,.265)
			r2=Vector3(.11+.254*sin(t*5.73),.953,.36)
			l=Vector3(.114,-.873,.261)
			l2=Vector3(-.251,.238+.121*bob,.851)
			wave(a,-1.,w)
		"taki":
			turn=-.51-.226*look
			nod=.173+.052*bob
			tilt=.082
			# Crossed forearms, upper one further from the rib cage.
			r=Vector3(-.145,-.882,.551)
			r2=Vector3(.926,.347,.136)
			l=Vector3(.148,-.94,.392)
			l2=Vector3(-.934,.239,.136)
		"umiri":
			turn=.14+.253*beat
			tilt=.093*bob
			nod=.094+.098*look
			l=Vector3(.598,-.793,.015)
			l2=Vector3(-.707,-.31,.481)
			r=Vector3(-.21,-.857,.401)
			r2=Vector3(.357,.744,.438)
		"soyo":
			turn=-.642-.235*look
			tilt=-.067+.041*bob
			nod=.249+.097*beat
			r=Vector3(-.181,-.837,.381)
			r2=Vector3(.73,-.322,.622)
			l=Vector3(.147,-.871,.372)
			l2=Vector3(-.614,-.317,.666)
		"sakiko":
			turn=.478+.236*look
			tilt=-.079
			nod=-.039+.084*bob
			r=Vector3(-.131,-.831,.476)
			r2=Vector3(.441,.761,.375)
			l=Vector3(.222,-.918,.161)
			l2=Vector3(-.468,-.638,.613)
		"uika":
			turn=-.513-.227*look
			tilt=.156-.097*look
			nod=-.079+.093*bob
			r=Vector3(-.131,-.897,.341)
			r2=Vector3(.476,.331+.172*beat,.758)
			l=Vector3(.384,-.846,.419)
			l2=Vector3(-.394,.588,.632)
		"tomori":
			turn=.27+.381*look
			nod=-.237+.053*bob
			tilt=.067*beat
			r=Vector3(-.274,-.849,.364)
			r2=Vector3(.645,.653,.361)
			l=Vector3(.239,-.826,.399)
			l2=Vector3(-.635,.625,.339)
		"raana_bay":
			turn=.093+.197*look
			nod=.187-.147*look
			tilt=-.121+.081*beat
			r=Vector3(-.368,-.812,.392)
			r2=Vector3(.617,.493+.181*bob,.48)
			l=Vector3(.313,-.839,.382)
			l2=Vector3(-.61,.353+.147*bob,.578)
	var torso:=Vector3(.046+.027*bob,.276*turn,.39*tilt)
	a.joint("Spine",torso*w)
	a.joint("Neck",Vector3(nod*.42,turn*.43,tilt*.32)*w)
	a.joint("Head",Vector3(nod*.58,turn*.47,tilt*.29)*w)
	var body:=Basis(Vector3.UP,.242*turn)
	arm(a,false,body*r,body*(r2+Vector3.UP*.017*beat),w)
	arm(a,true,body*l,body*(l2+Vector3.UP*.018*beat),w)
