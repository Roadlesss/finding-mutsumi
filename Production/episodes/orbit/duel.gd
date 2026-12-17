extends "res://episodes/orbit/stagehand.gd"

# Timings are in game time. Contact is resolved once on the first frame
# crossing each marker, even when the camera is still catching up.
var clash:=preload("res://episodes/orbit/crosscut.gd").new()
var clash_live:=false
var phase:=0
var progress:=0
var count_in:=0
var reserve:=1.
var poise:=0.
var wounds:=0.
var action_name:=""
var attack_age:=0.
var duration:=0.
var attack_limit:=0.
var circuit:=0
var reflected:=0
var perfects:=0
var reset_t:=0.
var start_over:=false
var hit_pause:=0.
const CUT_IN:=.05
const RELEASE:=.24
const PARRY_HOLD:=.068
var parry_punch:=0.
var pulse_grade:=0
var pulse_side:=1.
var lens_original:=Transform3D.IDENTITY
var lens_fov:=62.
var lens_applied:=false
var last_deflect:=-9.
var roll_cd:=0.
var parry_cd:=0.
var queued:=""
var queued_t:=0.
var combo:=0
var combo_age:=0.
var axe_time:=0.
var axe_power:=false
var stun_t:=0.
var knock:=Vector3.ZERO
var dodge_dir:=Vector3.RIGHT
var mark_point:=Vector3.ZERO
var target_from:=Vector3.ZERO
var barrel_ray:=Vector3.ZERO
var deflected:=false
var touched:=false
var orbit_dir:=Vector3.BACK
var cam_locked:=true
var free_yaw:=0.
var free_pitch:=-.22
var deck_height:=0.
var charge_available:=false
var counter_hits:=0
var desperation:=false
var camera_focus:=Vector3.ZERO
var warm_t:=0.
var first_swing:=true
var arm_side:=0
var parry_glinted:=false
var nebula=preload("constellation.gd").new()
var barrage_done:=false
var barrage_returns:=0
var charge_pole:=-1
var high_view:=0.
var boarding_bonus:=0.
var pursuit=preload("res://episodes/orbit/pursuit.gd").new()

func planar(v:Vector3)->Vector3:return V(v.x,0,v.z)
func _toward(a:Vector3,z:Vector3)->Vector3:
	var d:=planar(z-a)
	return d.normalized() if d.length_squared()>.001 else Vector3.FORWARD
func _gap()->float:return planar(pos-rig.position).length()
func _max_hp()->int:return (6 if safe else 4)+(1 if host and host.has_mark("raana:jam") else 0)

func enter_duel():
	section=3
	boss_light=clampi(int(mem.get("light",boss_light)),0,3)
	_paint_arena()
	nebula.rig(self)
	phase=clampi(int(mem.get("boss",0)),0,3)
	_setup_duel(true)
func _setup_duel(first:=false):
	clash.reset(self)
	wingside.reset()
	pursuit.clear(self)
	reflection.hide()
	nebula.clear()
	barrage_done=false
	barrage_returns=0
	charge_pole=-1
	high_view=0.
	_twilight(0.)
	queued_t=0.
	heal_delay=0.
	invul=0.
	hit_pause=0.
	parry_punch=0.
	pulse_grade=0
	last_deflect=-9.
	lens_applied=false
	cam.fov=62.
	poise=0.
	if phase==0 and first:stamina_wait=0.
	hp=_max_hp()
	hp_trail=hp
	hull_trail=100.
	upper.position=STATION if phase==0 else LIFTED
	upper.show()
	gallow.show()
	reserve=1.
	wounds=0.
	poise=0.
	count_in=0
	circuit=0
	reflected=0
	counter_hits=0
	perfects=0
	desperation=false
	charge_available=false
	plate.show()
	floor_mark.show()
	grounded=true
	invul=1.31
	combo_age=0.
	jump_hold=0.
	stride_v=Vector3.ZERO
	knock=Vector3.ZERO
	arm_side=0
	air=0.
	axe_time=0.
	parry_cd=0.
	roll_cd=0.
	dash_t=0.
	stun_t=0.
	reset_t=0.
	warm_t=0.
	action_cd=0.
	block_cd=0.
	blade_shot.hide()
	hotspot.hide()
	cord.hide()
	rig.position=START_RIG
	rig.rotation=Vector3.ZERO
	pos=V(2.39,0,5.6) if phase==0 else V(.26,0,5.638)
	nyamu.position=pos
	nyamu.rotation.y=PI
	orbit_dir=Vector3.BACK
	crate.position.y=BOX_AT.y-.375
	sheet.visible=sakiko.get_child_count()>1
	clip.visible=uika.get_child_count()>1
	if phase==0:
		hook.show()
		crate.show()
		wire_box.show()
		cam.position=V(3.57,1.52,10.05)
		camera_focus=V(2.81,2.85,-1.02)
		_windup("listen",1.96)
		if first:
			speak("help",BOOK.text("u7edd915fdb"),"若麦！小祥就在上面的悬空控制台里撑着整座星海舞台——快站上木箱右键弹反炮火，再斩断红缆索帮我松开制动！",4.8)
			motion(uika,"push",7.,brake.global_position)
			hint("目标：小祥在上方悬空控制台！先站上木箱弹反×2再斩断红缆索！",4.6)
	else:
		hook.hide()
		crate.hide()
		wire_box.hide()
		cam.position=V(1.44,1.52,10.088)
		camera_focus=V(.714,2.85,.4)
		_windup("close",1.57)
	# Store earned flight damage separately from the current encounter.
	# Reloading keeps the cost of missed shots. Retrying repairs the pilot.
	if first:
		boarding_bonus=clampf(float(mem.get("strike",0.)),0.,31.) if phase>1 else 0.
		perfects=clampi(int(mem.get("returns",0)),0,999)
		hp-=clampi(int(mem.get("lost",0)),0,1 if safe else 2)
		hp_trail=hp
	if phase<2:boarding_bonus=18. if phase==1 and mem.get("port_side",false) else .0
	wounds=boarding_bonus
	hull_now=100.-wounds
	hull_trail=hull_now
	cam.look_at(camera_focus)
	_checkpoint_duel()
func _checkpoint_duel():
	var data:={"boss":phase,"light":boss_light}
	if mem.get("port_side",false):data["port_side"]=true
	if mem.has("port_high"):data["port_high"]=mem.port_high
	if phase>1 and boarding_bonus>0.:data["strike"]=boarding_bonus
	if phase>1 and hp<_max_hp():data["lost"]=_max_hp()-hp
	if perfects>0:data["returns"]=perfects
	if mem.get("tailwind",false):data["tailwind"]=true
	host.checkpoint(3,data)
func _windup(id:String,seconds:float):
	reflection.hide()
	if action_name=="constellation" and id!="constellation":
		nebula.clear()
	if id!="rush_live":charge_pole=-1
	action_name=id
	attack_age=0.
	duration=seconds
	attack_limit=seconds
	touched=false
	deflected=false
	parry_glinted=false
	first_swing=true
	hotspot.hide()
	cord.hide()
	blade_shot.hide()
	if id=="reel" or id=="down":duration+=.82 if safe else 0.
	if id in ["hammer","rush","coil","uppercut","coil_arm","slam","blade","arc","shove","smash","sweep","flick"]:
		duration*=1.149 if safe else 1.
		sfx("ch5_metal_chain_shell" if id in ["rush","slam","coil_arm"] else "lock")
		if id in ["hammer","sweep","smash"] and tempest and tempest.nav.size()>arm_side:
			burst(tempest.nav[arm_side].global_position,HOT,1.35,true)
			if id=="smash" and tempest.nav.size()>1:
				burst(tempest.nav[1-arm_side].global_position,HOT,1.35,true)
		mark_point=planar(pos)
		target_from=rig.position
		barrel_ray=_toward(target_from,mark_point)
		if id=="arc":
			mark_point=BOX_AT+V(0,1.07,0)
		elif id=="flick":mark_point=pos+Vector3.UP*.933
	if id=="down":
		sfx("electric")
		spark(spine.global_position+Vector3.UP,MINT,18)
	if id=="close":arm_side=(arm_side+1)%2

func _pay(v:float)->bool:
	if reserve+.002<v:
		stamina_wait=1.35
		return false
	reserve=maxf(0.,reserve-v)
	stamina_wait=maxf(stamina_wait,1.47)
	heal_delay=.441
	return true
func _flat_input()->Vector3:
	var xy:=Input.get_vector("left","right","forward","back")
	var f:Vector3=-orbit_dir if phase>0 else Vector3.FORWARD
	return f.cross(Vector3.UP)*xy.x-f*xy.y
func press_duel(ev:InputEvent):
	if phase>0 and action_name!="advance" and action_name!="finish":
		if (ev is InputEventMouseButton and ev.pressed and ev.button_index==MOUSE_BUTTON_MIDDLE) or (ev is InputEventKey and ev.pressed and not ev.echo and ev.physical_keycode==KEY_V):
			cam_locked=not cam_locked
			if not cam_locked:
				free_yaw=atan2(orbit_dir.x,orbit_dir.z)
				free_pitch=-.22
			hint("视角已锁定首领（中键 / V 切换自由视角）" if cam_locked else "已切换自由视角（鼠标转视角 · 中键 / V 锁定）",1.8)
			sfx("click")
			return
		if not cam_locked and ev is InputEventMouseMotion:
			free_yaw-=ev.relative.x*.0038
			free_pitch=clampf(free_pitch-ev.relative.y*.0032,-.62,.22)
			return
	if reset_t>0.:
		if ev.is_action_pressed("alt_action") and phase>1:start_over=true
		return
	if action_name=="advance":
		pursuit.control(self,ev)
		return
	if stun_t>0. or action_name in ["handoff","finish"]:return
	if ev.is_action_pressed("sprint") and roll_cd<=0. and dash_t<=0. and action_cd<.21 and _pay(.149 if mem.get("tailwind",false) else .211):
		if mem.get("tailwind",false):spark(pos+Vector3.UP*.811,MINT,7,.824)
		dodge_dir=_flat_input()
		if dodge_dir.length()<.1:
			dodge_dir=_toward(pos,rig.position).rotated(Vector3.UP,.247 if arm_side==1 else -.247)
			if action_name in ["rush","rush_live"]:dodge_dir=Vector3.UP.cross(barrel_ray)
		dodge_dir=dodge_dir.normalized()
		invul=.552 if safe else .346
		dash_t=.448
		roll_cd=.569
		block_cd=0.
		axe_time=0.
		queued_t=0.
		act("roll",.456,true)
		burst(pos+Vector3.UP*.186,AZURE,1.)
		sfx("dash")
	elif ev.is_action_pressed("lens") and dash_t<=0. and parry_cd<=0. and action_cd<.38:
		parry_cd=.23
		action_cd=0.
		axe_time=0.
		block_cd=(.44 if safe else .34)+(.105 if boss_light&2 else 0.)
		act("guard",.371,true)
		ions.pulse()
		sfx("snap")
	elif ev.is_action_pressed("extra") and phase>0 and action_name=="down" and _gap()<3.31 and not desperation:
		_execute()
	elif action_name!="constellation" and (ev.is_action_pressed("alt_action") or ev.is_action_pressed("action")):
		queued_t=.186
		queued="hard" if ev.is_action_pressed("alt_action") else "cut"
func _execute():
	perfects+=1
	pos=planar(rig.position)+_toward(rig.position,pos)*1.69
	stop_dance()
	action_cd=.65
	invul=.893
	wounds+=35.
	poise=0.
	hp=mini(_max_hp(),hp+1)
	reserve=1.
	act("swing",.71,true)
	spark(spine.global_position+Vector3.UP*.31,GLOW,23,1.72)
	burst(spine.global_position,MINT,2.24,true)
	shake=.21
	sfx("lock")
	hit_pause=.087
	_windup("reel",1.063)
	glow_pulse=.986
func _brake():
	hook.hide()
	wire_box.hide()
	spark(SNAG_AT+Vector3.UP*.491,GLOW,24)
	sfx("snap")
	motion(uika,"push",1.313,brake.global_position)
	motion(sakiko,"recover",1.831)
	_windup("handoff",1.713)
	speak("hold",BOOK.text("u7edd915fdb"),BOOK.text("d56cd222c4249"),1.97)
func _swing():
	var aim:=_toward(pos,rig.position)
	if phase==0:
		if reflected>=2:
			aim=_toward(pos,SNAG_AT)
			if planar(pos-SNAG_AT).length()<2.263:_brake()
		burst(pos+aim+Vector3.UP,BRASS,.89,true)
		return
	var extent:=2.948 if axe_power else 2.566
	if action_name=="down" and desperation:extent=3.536
	var contact:=pos+aim*1.36+Vector3.UP*.99
	var side:=aim.cross(Vector3.UP)
	var tilt:=.24 if combo%2==0 else -.42
	var plane:Vector3=side if axe_power else (Vector3.UP+side*tilt).normalized()
	var v:=Quaternion(Vector3.BACK,plane).inverse()*aim
	ribbon_cut(pos+Vector3.UP*1.016,plane,1.911 if axe_power else 1.516,atan2(v.y,v.x)-1.237,2.47,GLOW if axe_power else MINT,.289 if axe_power else .192)
	if wingside.returning and wingside.charged!=0:extent=maxf(extent,3.823)
	if _gap()>extent or rig.position.y>pos.y+2.1 or action_name=="advance":return
	if axe_power:counter_hits+=1
	spark(contact,GLOW if axe_power else MINT,12)
	if phase==3 and desperation:
		if action_name=="down" and charge_available and pos.y>.367:
			_windup("finish",1.425)
			hit_pause=.097
			spark(spine.global_position,AZURE,39,2.13)
			burst(spine.global_position,AZURE,3.471,true)
			ring_contact(true)
			host.foley.play_cue("timpani",0.,.92)
			invul=4.3
			if perfects>=3:host.mark("ACH_SKILL_05")
		return
	var exposed:=action_name in ["reel","down"] or (phase==1 and attack_age>duration-.099)
	var dmg:=12.5 if axe_power else (8.9 if combo==3 else 5.7)
	var stamina:=42. if axe_power else 13.
	if phase==1:
		# The brass knees open during recovery. A quick cut still chips paint,
		# but can't loop a full stagger on an active swing.
		if action_name=="reel" and axe_power:
			stamina=49.
			spark(contact,GLOW,13,1.4)
		elif action_name!="down":
			stamina*=.216
			dmg*=.38
	if phase==2 and action_name not in ["down","reel"]:
		stamina*=.173
		dmg*=.691
	if axe_power and (boss_light&1) and exposed:
		stamina+=23.
		dmg+=5.
		burst(contact,LIGHTS[0],1.3,true)
		spark(contact,LIGHTS[0],7,1.153)
	var plunge:Vector2=wingside.attack(self)
	wounds+=plunge.x+dmg*(1.293 if exposed else .617)
	poise+=plunge.y+stamina*(1.174 if exposed else .676)
	warm_t=2.13
	hit_pause=.056 if axe_power else .026
	shake=.116 if axe_power else .044
	ring_contact(false)
	if poise>=100. and action_name not in ["down","advance","finish"] and phase==1:
		poise=0.
		_windup("down",3.52)
func _player_hurt(dir:Vector3,can_guard:=true)->bool:
	if invul>0. or reset_t>0.:return false
	if block_cd>0. and can_guard:
		ions.pulse(true)
		wingside.guard(self)
		burst_time=.319
		block_cd=0.
		parry_cd=.078


		reserve=minf(1.,reserve+.321)
		invul=.194
		hit_pause=PARRY_HOLD
		_start_punch()
		glow_pulse=.793
		ring_contact(true)
		if phase>0:
			perfects+=1
			poise+=39.5 if host and host.has_mark("raana:jam") else 31.4
			warm_t=3.01
		return true
	last_deflect=-9.
	hp-=1
	stun_t=.261
	knock=planar(dir).normalized()*7.61
	invul=1.043 if safe else .773
	shake=.161
	block_cd=0.
	action_cd=0.
	axe_time=0.
	queued_t=0.
	sfx("hit")
	spark(pos+Vector3.UP*.937,HOT,11)
	stamina_wait=2.43
	act("hit",.34,true)
	if hp<=0.:_retry_boss()
	return false
func _retry_boss():
	if reset_t>0.:return
	sfx("fail")
	reset_t=2.331 if phase>=2 else 1.126
	start_over=false
	perfects=0
	queued_t=0.
	act("fold",1.12,true)
func _inputs(dt:float):
	dash_t=maxf(0.,dash_t-dt)
	roll_cd=maxf(0.,roll_cd-dt)
	parry_cd=maxf(0.,parry_cd-dt)
	invul=maxf(0.,invul-dt)
	combo_age=maxf(0.,combo_age-dt)
	queued_t=maxf(0.,queued_t-dt)
	stun_t=maxf(0.,stun_t-dt)
	warm_t=maxf(0.,warm_t-dt)
	if warm_t<=0.:poise=maxf(0.,poise-6.85*dt)
	if heal_delay<=0.:reserve=minf(1.,reserve+dt*(.611 if safe else .419))
	if queued_t>0. and action_cd<=0. and dash_t<=.08:
		queued_t=0.
		var heavy:=queued=="hard"
		if _pay(.23 if heavy else .123):
			axe_power=heavy
			combo=(combo%3+1) if combo_age>0. and not heavy else 1
			combo_age=.798
			play_step(3 if heavy else combo,.73 if heavy else (.516 if combo==3 else .322))
			axe_time=flourish_contact
	if axe_time>0.:
		axe_time-=dt
		if axe_time<=0.:_swing()
	var xy:=_flat_input()
	var axis:=_toward(pos,rig.position)
	if phase==0:
		if reflected>=2:axis=_toward(pos,SNAG_AT)
		elif xy.length()>.2 and block_cd<=0.:axis=xy.normalized()
	var march:=5.93 if action_cd<=0. else 2.86
	if action_name=="constellation" and Input.is_action_pressed("crouch"):march=2.284
	if stun_t>0.:march=0.
	stride_v=stride_v.move_toward(xy*march,dt*46.)
	if dash_t>0.:
		stride_v=dodge_dir*(5.27+6.91*sin(dash_t/.448*PI))
		axis=dodge_dir
	elif axe_time>0. and _gap()>1.94:stride_v+=axis*.51
	if grounded:edge_t=.121
	else:edge_t=maxf(0.,edge_t-dt)
	if jump_hold>0. and edge_t>0. and stun_t<=0.:
		jump_hold=0.
		edge_t=0.
		air=8.231
		grounded=false
		act("jump",.451,true)
		wingside.launch(self)
		sfx("paper")
	wingside.soaring(self,dt)
	var prior:=pos
	pos+=(stride_v+knock)*dt
	knock=knock.move_toward(Vector3.ZERO,dt*28.)
	if phase==3 and action_name!="down":pos.x+=dt*(.765 if safe else 1.113)
	var dy:=pos.y
	air-=dt*21.83
	pos.y+=air*dt
	deck_height=0.
	if phase==0 and crate.visible and absf(pos.x-BOX_AT.x)<1.463 and absf(pos.z-BOX_AT.z)<1.335:
		if dy>=BOX_AT.y-.059:deck_height=BOX_AT.y
		elif pos.y<BOX_AT.y-.06:
			var gapx:=absf(pos.x-BOX_AT.x)-1.463
			var gapz:=absf(pos.z-BOX_AT.z)-1.335
			if gapx>gapz:pos.x=BOX_AT.x+signf(pos.x-BOX_AT.x)*1.47
			else:pos.z=BOX_AT.z+signf(pos.z-BOX_AT.z)*1.34
	var flat:Vector3=wingside.clip(self,planar(pos),prior)
	for p in poles:
		var ofs:Vector3=flat-p.position
		if ofs.length()<.841:flat=p.position+ofs.normalized()*.841
	# Let rolls slide along the sloping bow. A roll may still clear an active rush.
	var near_limit:=2.946 if action_name=="constellation" else 1.876
	if rig.position.y<1.82 and flat.distance_to(planar(rig.position))<near_limit and (dash_t<=.02 or action_name!="rush_live"):
		flat=planar(rig.position)+_toward(rig.position,flat)*near_limit
	pos=wingside.clip(self,flat,prior)+Vector3.UP*pos.y
	wingside.touch(self,pos,dy)
	if pos.y<=deck_height+.017 and air<=0.:
		if not grounded:act("land",.137)
		pos.y=deck_height
		grounded=true
		air=0.
	else:grounded=false
	nyamu.rotation.y=rotate_toward(nyamu.rotation.y,atan2(axis.x,axis.z),dt*14.1)
	nyamu.position=pos
	floor_mark.position=planar(pos)+Vector3.UP*(deck_height+.044)
	shields=reserve




func _shoot(is_coop:bool):
	target_from=tempest.point()
	if is_coop:
		mark_point=BOX_AT+Vector3.UP*.937
	else:mark_point=pos+Vector3.UP*.991
	barrel_ray=target_from.direction_to(mark_point)
	_windup("bolt",2.258)
	blade_shot.show()
	blade_shot.position=target_from
	sfx("electric")
func _flight(dt:float):
	var n:=blade_shot
	n.quaternion=Quaternion(Vector3.RIGHT,barrel_ray)
	if deflected:
		reflection.position=n.position
		reflection.quaternion=Quaternion(Vector3.UP,-barrel_ray)
		n.hide()
		reflection.show()
	if deflected:
		n.position=n.position.move_toward(target_from,dt*15.1)
		if n.position.distance_to(target_from)<.23:
			spark(target_from,AZURE,17)
			if phase==0:
				reflected+=1
				if reflected==1:
					speak("again",BOOK.text("u7edd915fdb"),BOOK.text("dd1b603c2ff45"),1.27)
					_windup("listen",1.414)
				else:
					speak("now",BOOK.text("u7edd915fdb"),BOOK.text("d809775283a7e"),1.98)
					_windup("snag",9999.)
			else:
				poise=0.
				_windup("down",3.631)
		return
	n.position+=barrel_ray*dt*(6.69 if safe else 8.61)
	var reach:=1.429 if block_cd>0. else .791
	var onbox:=phase>0 or deck_height>.6 and pos.y<1.15
	if not touched and n.position.distance_to(pos+Vector3.UP*.983)<reach and onbox:
		touched=true
		if _player_hurt(barrel_ray):
			deflected=true
			return
	if phase==0 and n.position.distance_to(target_from)>9.44:
		spark(n.position,HOT,9)
		# Each wave can be retried. Standing next to rather than on the crate
		# must not be counted as a successful defence.
		if not touched and pos.distance_to(BOX_AT)<2.3:burst(BOX_AT+Vector3.UP*.133,GLOW,1.3)
		_windup("listen",.895)
	elif duration<=0.:
		_windup("listen",.877) if phase==0 else _windup("reel",1.961)
func _cooperate(dt:float):
	upper.position.y=PLATFORM.y+sin(clock*1.94)*.163
	upper.rotation.z=.086*sin(clock*1.372)
	lit_hook.rotation.y=clock*2.6
	brake.rotation.z=sin(clock*3.18)*.209
	if action_name=="handoff":
		var f:=smoothstep(0.,1.449,attack_age)
		upper.rotation.z*=1.-f
		upper.position=STATION.lerp(LIFTED,f)
		crate.position.y=.371-f*1.166
		brake.rotation.z=-f*3.786
		if duration<=0.:
			crate.hide()
			upper.rotation.z=0.
			phase=1
			if mem.get("port_side",false):
				boarding_bonus=18.
				wounds=18.
				spark(spine.global_position+Vector3.UP*.631,HOT,24,1.674)
			hp=_max_hp()
			_windup("close",1.55)
			_checkpoint_duel()
			sfx("lock")
			speak("phase1",BOOK.text("u7edd915fdb"),"舞台封锁旗舰暴走了！击穿它的护盾，就能强行降下悬空控制台让小祥下来面对面谈清楚！",4.4)
			hint("目标：击毁封锁星舰（左键斩击 / 右键弹反 / 中键或 V 解锁自由视角）",4.4)
		return
	if action_name=="snag":
		if attack_age<2.2 or safe or planar(pos-SNAG_AT).length()<2.263:hud_line=key("action")+"   "+BOOK.text("6.cable")
		return
	if deck_height<.5:
		if stage_age<4.2 or safe or action_name=="listen":hud_line=key("jump")+"   "+BOOK.text("6.stand")
	elif reflected<2:hud_line=key("lens")+"   "+BOOK.text("6.deflect_now")+"   "+"◆".repeat(reflected)+"◇".repeat(2-reflected)
	if action_name=="listen" and duration<=0.:_windup("arc",.913)
	elif action_name=="arc":
		if duration<=0.:_shoot(true)
	elif action_name=="bolt":_flight(dt)
func _crack():
	wingside.reset()
	progress=phase
	if phase<3:
		# Grounded phase-break stagger right on the arena deck (no abrupt sky-lift detour!)
		invul=2.45
		shake=.24
		spark(spine.global_position,GLOW,34,1.65)
		burst(spine.global_position,HOT if phase==2 else AZURE,2.8,true)
		sfx("drop")
		host.foley.play_cue("timpani",-2.,1.0)
		if phase==1:
			speak("p2_shift",BOOK.text("u7edd915fdb"),"旗舰装甲崩开了！它进入二阶段过载——小心低空扫荡光缆和星幕弹幕！",4.0)
			hint("二阶段：跳过扫荡光缆 · 右键弹反弹幕核心击落旗舰！",3.8)
		else:
			speak("p3_shift",BOOK.text("u7edd915fdb"),"最后一道防线撑不住了！引它撞向场边钢柱露出核心，停下这场独角戏！",4.0)
			hint("终阶段：引旗舰冲锋撞击场边发光钢柱，起跳斩破暴露核心！",3.8)
		_windup("phase_shift",1.75)
	else:
		wounds=99.8
		desperation=true
		if action_name=="down" and charge_available:duration=maxf(duration,1.857)
		else:_windup("close",1.625)
func _pursue(dt:float):
	var aim:=_toward(rig.position,pos)
	var radius:=_gap()
	if phase==3 and rig.position.length()>6.02 and attack_age<1.344:
		# Clear a bent pylon before winding up again. Starting the next rush
		# within its previous collision radius used to cause an instant stun.
		rig.position=rig.position.move_toward(Vector3.ZERO,dt*3.84)
		return
	if radius>2.84:
		rig.position+=aim*dt*(3.261 if phase==1 else 4.89)
		rig.position=rig.position.limit_length(8.66)
	if duration<=0. or (radius<3.1 and attack_age>.44):
		if phase==1:
			circuit=0
			_windup("hammer",1.32)
		elif phase==2:
			circuit=0
			_windup("coil_arm",1.28)
		elif desperation or count_in%2==1:
			_windup("rush",1.38)
		else:
			circuit=0
			_windup("sweep",1.26)
func _melee(dt:float):
	var slow:=action_name=="smash"
	var wide:=action_name=="sweep"
	var span:=4.19 if wide else (3.059 if slow else 2.19)
	if duration>.342:
		mark_point=planar(pos)
		var d:=_toward(rig.position,mark_point)
		var speed:=minf(4.56,maxf(0.,_gap()-2.58)*2.58)
		rig.position=(rig.position+d*dt*speed).limit_length(8.871)
		barrel_ray=d
	hotspot.visible=not (touched and tempest.reflection_side>=0 and ions.decay>.12)
	hotspot.position=rig.position+Vector3.UP*.077+barrel_ray*(.821 if wide else 1.676)
	# Clear Sekiro-style glint & chime right as the parry window opens (0.38s before impact)
	if not parry_glinted and not slow and duration<=.38 and duration>.04:
		parry_glinted=true
		sfx("smallbell")
		if tempest and tempest.nav.size()>arm_side:
			burst(tempest.nav[arm_side].global_position,MILK,1.65,true)
			spark(tempest.nav[arm_side].global_position,AZURE,10,1.2)
	if duration<=.014 and not touched:
		touched=true
		var offset:=planar(pos-hotspot.position)
		var guarded:=false
		if offset.length()<span:guarded=_player_hurt(barrel_ray,not slow)
		if guarded:
			tempest.reflection_side=arm_side
			hotspot.hide()
		else:
			var blade_axis:=Vector3.UP if wide else barrel_ray.cross(Vector3.UP)
			var point:=Quaternion(Vector3.BACK,blade_axis).inverse()*barrel_ray
			ribbon_cut(rig.position+Vector3.UP*1.294,blade_axis,3.16 if wide else 2.53,atan2(point.y,point.x)-1.018,2.41,HOT,.331)
			spark(hotspot.position+Vector3.UP*.32,BRASS,15)
			burst(hotspot.position,HOT,span*1.12)

		sfx("drop" if slow else "hit")
		shake=.103 if slow else .061
		if guarded and phase==1 and grounded and deck_height<.28 and not clash.spent and not wingside.returning:
			clash.begin(self)
			return
		if guarded and poise>=100. and phase!=3:
			poise=0.
			_windup("down",3.37)
			return
	if duration<-.18:
		circuit+=1
		arm_side=1-arm_side
		if wide:
			if circuit==1:_windup("sweep",1.45)
			else:
				count_in+=1
				_windup("reel",1.589)
		elif slow:_windup("reel",2.061)
		elif circuit==3:_windup("smash",1.65)
		else:_windup("hammer",1.18)
func _whip():
	if action_name=="coil_arm":
		hotspot.show()
		hotspot.position=planar(rig.position)+Vector3.UP*.095
		if duration<=0.:
			var a:=_toward(rig.position,pos)
			barrel_ray=a
			_windup("coil",1.13 if safe else .942)
			sfx("rail")
		return
	var f:=clampf(attack_age/attack_limit,0.,1.)
	var b1:=_toward(Vector3.ZERO,barrel_ray)
	var rot:=(-2.5+f*TAU)*(1. if circuit%2==0 else -1.)
	var line:=b1.rotated(Vector3.UP,rot)
	cord.visible=true
	cord.position=rig.position+Vector3.UP*.368
	cord.rotation.y=atan2(-line.z,line.x)
	var near:=Geometry3D.get_closest_point_to_segment(planar(pos),rig.position,rig.position+line*11.1)
	if not touched and planar(near-pos).length()<.546 and pos.y<.461:
		touched=true
		_player_hurt(line,false)
	if duration<=0.:
		circuit+=1
		if circuit>=2 and not barrage_done:
			barrage_done=true
			nebula.begin(self)
		elif circuit<3:_windup("coil_arm",1.08)
		else:_windup("slam",1.548)
func _shock():
	var f:=clampf(attack_age/attack_limit,0.,1.)
	if action_name=="slam":
		rig.position=target_from.lerp(mark_point.limit_length(7.141),smoothstep(.2,.872,f))
		rig.position.y+=sin(f*PI)*3.92
		hotspot.position=mark_point.limit_length(7.141)+Vector3.UP*.027
		hotspot.show()
		if duration<=0.:
			rig.position.y=0.
			sfx("drop")
			spark(rig.position,GLOW,24,1.83)
			shake=.214
			_windup("quake",1.691)
	else:
		var radius:=attack_age*(8.72 if safe else 10.91)+.218
		if not touched and absf(_gap()-radius)<.618 and pos.y<.546:
			touched=true
			_player_hurt(_toward(rig.position,pos),false)
		if duration<=0.:_windup("flick",1.139)
func _ram(dt:float):
	if action_name=="rush":
		# Let players adjust the line in response to the visible tell.
		# A locked path stays fixed for the final half second.
		if duration>(.77 if safe else .56):
			mark_point=planar(pos)
			barrel_ray=_toward(rig.position,mark_point)
		charge_pole=-1
		for k in poles.size():
			var stud:Vector3=poles[k].position
			var strike:=Geometry3D.get_closest_point_to_segment(stud,rig.position,rig.position+barrel_ray*22.)
			if strike.distance_to(stud)<1.939 and stud.distance_to(rig.position)>2.:
				charge_pole=k
				break
		if duration<=0.:
			_windup("rush_live",1.62)
			sfx("motor")
		return
	var last:=rig.position
	rig.position+=barrel_ray*dt*(12.73 if safe else 16.71)
	if not touched and _gap()<1.86:
		touched=true
		_player_hurt(barrel_ray,false)
	for p in poles:
		var side:Vector3=Geometry3D.get_closest_point_to_segment(p.position,last,rig.position)
		if p.position.distance_to(side)<1.962 and p.position.distance_to(target_from)>2.:
			charge_available=true
			spark(p.position+Vector3.UP,GLOW,24,2.07)
			shake=.226
			sfx("drop")
			count_in+=1
			rig.position=rig.position.limit_length(8.67)
			_windup("down",3.)
			return
	if rig.position.length()>9.496 or duration<=0.:
		rig.position=rig.position.limit_length(9.234)
		count_in+=1
		charge_available=false
		_windup("reel",1.567)
func _fight(dt:float):
	if wounds>=100. and not desperation and action_name not in ["advance","phase_shift"]:
		_crack()
		return
	if action_name=="phase_shift":
		rig.position=rig.position.move_toward(START_RIG,dt*5.5)
		if int(attack_age*20.)%3==0:spark(spine.global_position,GLOW if phase==1 else HOT,4,1.15)
		if duration<=0.:
			phase+=1
			wounds=0.
			hull_now=100.
			hull_trail=100.
			poise=0.
			circuit=0
			hp=mini(_max_hp(),hp+1)
			hp_trail=hp
			reserve=1.
			invul=1.0
			_checkpoint_duel()
			_windup("close",1.55)
		return
	if action_name=="finish":
		if duration<=0.:go_to=4
		return


	if action_name=="close":_pursue(dt)
	elif action_name in ["hammer","sweep","smash"]:_melee(dt)
	elif action_name in ["coil_arm","coil"]:_whip()
	elif action_name=="constellation":nebula.tick(self,dt)
	elif action_name in ["slam","quake"]:_shock()
	elif action_name=="flick":
		if duration<=0.:_shoot(false)
	elif action_name=="bolt":_flight(dt)
	elif action_name in ["rush","rush_live"]:_ram(dt)
	elif action_name in ["reel","down"] and duration<=0.:
		charge_available=false
		poise=0.
		_windup("close",2.831)
	if action_name=="down":
		if desperation and charge_available:hud_line=key("jump")+"   "+key("action")+"   "+BOOK.text("key.6.core")
		elif not desperation:hud_line=(key("extra")+BOOK.text("uf0a51d1337")) if _gap()<=3.31 else BOOK.text("6.close")
	elif desperation or (phase==3 and action_name=="rush"):hud_line=""
	elif action_name=="reel" and phase==1 and counter_hits<2:hud_line=key("alt_action")+"   "+BOOK.text("u339876a125")
	elif action_name=="arc" or action_name=="flick":hud_line=key("lens")+"   "+BOOK.text("6.deflect_now")
	elif action_name=="coil_arm" and circuit==0:hud_line=key("jump")+"   "+BOOK.text("key.6.dodge")
	elif phase==1 and action_name in ["close","hammer"] and perfects==0 and wounds<16.:
		hud_line=key("sprint")+BOOK.text("u9d53de41fb")+key("lens")+BOOK.text("u3ab6e9f831")


func _animate_rig(dt:float):
	var fraction:=clampf(attack_age/maxf(.01,attack_limit),0.,1.)
	var slam:=action_name in ["hammer","smash","sweep"]
	var warning:=action_name in ["rush","rush_live"]
	var bent:=action_name in ["down","reel","finish"]
	var broken:=action_name=="down"
	var tilt:=sin(clock*.982)*.025
	if slam:tilt+=(1.-arm_side*2.)*sin(fraction*PI)*.061
	if action_name=="finish":tilt+=sin(attack_age*21.)*.067
	var turn:=barrel_ray if warning else _toward(rig.position,pos)
	var yaw_wanted:=atan2(turn.x,turn.z)
	if action_name!="advance":
		var rate:=5.711 if _gap()<4.06 else 3.441
		rig.rotation.y=rotate_toward(rig.rotation.y,yaw_wanted,dt*rate)
	var h:=1.591+.101*sin(clock*1.414)
	if warning:h=1.114+1.53*(1.-smoothstep(.63,2.214,_gap()))
	if bent:h=.768 if broken else 1.125
	if action_name=="constellation":h=2.291
	spine.position.y=lerpf(spine.position.y,h,1.-exp(-dt*11.))
	spine.rotation.x=lerpf(spine.rotation.x,.139 if broken else (.087 if bent or warning else .014),1.-exp(-dt*7.42))
	spine.rotation.z=lerpf(spine.rotation.z,tilt,1.-exp(-dt*8.187))

	tempest.set_cues(self,dt)
	if warning and action_name=="rush_live" and int(attack_age*30.)%2==0:spark(rig.position-.79*barrel_ray,GLOW,2)
func _start_punch():
	if host.get("foley") and host.foley.has_method("parry_duck"):host.foley.parry_duck()
	pulse_grade=mini(pulse_grade+1,2) if clock-last_deflect<3.1 else 0
	last_deflect=clock
	pulse_side=1. if arm_side==0 else -1.
	if not steady and high_view<.083 and not wingside.returning:
		parry_punch=CUT_IN+RELEASE

# The lens is composited over the unmodified follow rig. Its clock continues
# while gameplay is held, and no previous shake, roll or zoom feeds back in.
func _restore_lens():
	if not lens_applied:return
	cam.global_transform=lens_original
	cam.fov=lens_fov
	lens_applied=false

func _push_lens(dt:float):
	if parry_punch<=.0:return
	if not lens_applied:
		lens_original=cam.global_transform
		lens_fov=cam.fov
		lens_applied=true
	parry_punch=maxf(0.,parry_punch-dt)
	if is_zero_approx(parry_punch) or steady:
		parry_punch=0.
		_restore_lens()
		return
	var age:=CUT_IN+RELEASE-parry_punch
	var punch:=smoothstep(.0,CUT_IN,age)*(1.-smoothstep(PARRY_HOLD,CUT_IN+RELEASE,age))
	var base_view:=lens_original.basis
	cam.fov=lerpf(lens_fov,49.-pulse_grade*3.,punch)
	cam.global_position=lens_original.origin-base_view.z*.65*punch
	var contact:=pos+Vector3.UP*(1.216-.094*pulse_grade)+base_view.x*.631-base_view.z*.764
	var framing:=lens_original.origin-base_view.z*5.81
	cam.look_at(framing.lerp(contact,.94*punch))
	cam.rotate_object_local(Vector3.BACK,.08*pulse_side*punch)

func _duel_camera(dt:float):
	_restore_lens()
	var eye:Vector3
	var target:Vector3
	var fov:=72. if dash_t>0. else 68.
	if phase==0:
		var tracking:=smoothstep(0.,7.844,pos.x)
		eye=V(3.57+tracking*3.216,1.52+pos.y*.233,maxf(7.14,pos.z+4.45))
		target=V(2.81+tracking*1.91,2.85,-1.02)
		if stage_age<2.9 and reflected==0:
			var glance:=sin(PI*clampf(stage_age/2.9,0.,1.))
			eye=eye.lerp(V(3.2,2.6,11.6),glance*.72)
			target=target.lerp(upper.global_position+Vector3.UP*1.2,glance*.85)
		if action_name=="snag":
			eye=V(5.18,3.421,maxf(7.98,pos.z+5.71))
			target=V(6.392,1.681,-.08)
	else:
		var dir:=_toward(rig.position,pos)
		var found:=high_view
		high_view=move_toward(high_view,1. if action_name=="constellation" else 0.,dt*(.926 if action_name=="constellation" else 1.147))
		if high_view!=found:_twilight(high_view)
		if cam_locked:
			var moving:=(3.35 if dash_t>0. else 4.35)*(1.-smoothstep(0.,.47,high_view))
			var v:=rotate_toward(atan2(orbit_dir.x,orbit_dir.z),atan2(dir.x,dir.z),dt*moving)
			orbit_dir=V(sin(v),0,cos(v))
		else:
			orbit_dir=V(sin(free_yaw),0,cos(free_yaw))
		var right:=Vector3.UP.cross(orbit_dir)
		if cam_locked:
			eye=planar(pos)+orbit_dir*7.45+right*.48+Vector3.UP*(2.85+pos.y*.25)
			var bias:=clampf(2.636/maxf(_gap(),.36),.30,.68)
			target=planar(pos).lerp(planar(rig.position),bias)+right*.24+Vector3.UP*1.98-orbit_dir*.55
		else:
			var dist:=6.6
			var cp:=cos(free_pitch)
			var sp:=sin(free_pitch)
			eye=planar(pos)+orbit_dir*(dist*cp)+Vector3.UP*(2.15-dist*sp+pos.y*.3)
			target=planar(pos)-orbit_dir*4.2+Vector3.UP*(1.65+pos.y*.3+sp*3.2)
		if action_name=="finish":
			eye+=right*1.153-orbit_dir*.713
			target.y-=.526
			fov=51.

		if phase==2 and action_name in ["coil_arm","coil","slam","quake"]:
			eye.y+=2.892
			eye+=orbit_dir*1.1
			target+=Vector3.UP*(-.762+clampf(rig.position.y,0.,2.)*.261)-right*.631+orbit_dir*.847
			fov=65.
			# Keep the landing mark and eye in shot even directly under the leap.
			var lift:=clampf(rig.position.y/3.92,0.,1.)
			eye+=orbit_dir*(3.42*lift)+Vector3.UP*(.86*lift)
			target.y+=2.59*lift
			fov+=6.24*lift
		var branch:=smoothstep(8.16,14.132,absf(pos.x))*(1.-smoothstep(9.118,10.42,absf(pos.z)))
		if branch>.0 or wingside.returning:
			var jump:=smoothstep(2.136,3.834,pos.y) if wingside.returning else .0
			eye+=Vector3.UP*(1.931*branch+1.656*jump)+orbit_dir*(1.86*branch+1.58*jump)
			target.y+=1.229*branch+.561*jump
			fov+=5.11*branch
		if high_view>0.:
			var a:=smoothstep(0.,1.,high_view)
			var drift:=planar(pos)*.116
			eye=eye.lerp(drift+orbit_dir*6.8+Vector3.UP*9.4,a)
			target=target.lerp(drift+orbit_dir*.29+Vector3.UP*.85,a)
			fov=lerpf(fov,68.,a)
	if steady:shake=0.
	cam.position=cam.position.lerp(eye,1.-exp(-dt*10.128))
	camera_focus=camera_focus.lerp(target,1.-exp(-dt*12.))
	cam.fov=lerpf(cam.fov,fov,1.-exp(-dt*(24. if dash_t>0. else 8.2)))
	var kick:=V(cos(clock*171.95),sin(clock*148.27),0.)*shake
	cam.look_at(camera_focus+kick)
	shake=maxf(0.,shake-dt*.95)
	_push_lens(dt)
func duel_tick(dt:float):
	if clash_live:
		clash.step(self,dt)
		return
	health_limit=_max_hp()
	stamina_level=reserve
	hull_max=100. if phase>0 else 0.
	hull_now=maxf(0.,100.-wounds)
	combo_count=perfects
	incoming=0.
	block_window=block_cd
	if action_name in ["hammer","smash","sweep","rush","quake","coil_arm","arc","flick"]:
		incoming=clampf(attack_age/maxf(.1,attack_limit),0.,1.)
	if hit_pause>0.:
		hit_pause-=dt
		if hit_pause<.0015:hit_pause=0.
		_push_lens(dt)
		return
	if reset_t>0.:
		reset_t-=dt
		if phase>1:hud_line=BOOK.text("u0410620d17") if start_over else key("alt_action")+BOOK.text("key.u4f48da21fb")
		if reset_t<=0.:
			if start_over:phase=1
			_setup_duel()
		return
	attack_age+=dt
	duration-=dt
	if action_name=="advance":
		_restore_lens()
		parry_punch=0.
		pursuit.tick(self,dt)
		_animate_rig(dt)
		_mist(dt,false)
		upper.hide()
		davit.hide()
		_winches()
		gallow.hide()
		crown_line.hide()
		return
	if action_name!="finish":_inputs(dt)
	if phase==0:_cooperate(dt)
	else:_fight(dt)
	if clash_live:return
	wingside.step(self,dt)
	var request:String=wingside.cue(self)
	if request!="":hud_line=request
	_animate_rig(dt)
	_duel_camera(dt)
	_mist(dt,phase==3)
	stage_roof.visible=cam.position.y<10.4
	crown_line.visible=phase==0 and action_name!="handoff"
	if high_view>.176:
		gallow.hide()
		upper.hide()
		davit.hide()
		_winches()
		for p in poles:p.hide()
	for j in pylon_glints.size():
		var active:bool=phase==3 and action_name in ["rush","rush_live"]
		pylon_glints[j].visible=active
		if active:
			var lit:bool=charge_pole==j
			pylon_glints[j].material_override=mat(MINT,1.8) if lit else mat(GLOW,.27)
			pylon_glints[j].scale.y=1. if lit else .313
