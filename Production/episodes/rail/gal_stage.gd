extends RefCounted
# Carriage dialogue shares the live world, apart from hearings and card play.
# Portrait anchors and state names are independent of localized line breaks.
const INK=preload("res://episodes/rail/foils.gd")
const TYPE=preload("res://ui/cinema_type.gd")
const STYLES={
	"3.umiri_badges_nyamu":[["serious","calm"],["shocked","calm"]],
	"3.umiri_badges_reply":[["shocked","calm"]],
	"3.ride_one":[["shocked","calm"],["shocked","smile"]],
	"3.ride_two":[["smug","calm"],["shocked","surprised"]],
	"3.ride_three":[["serious","sharp"],["shocked","smile"]],
	"3.loop_reveal":[["serious","surprised"],["serious","sharp"]],
	"3.climb_call":[["serious","sharp"],["shocked","sharp"]],
	"3.umiri_quest":[["calm","surprised"],["serious","sharp"],["serious","calm"]],
	"3.umiri_trial":[["smug","surprised"],["serious","surprised"],["smug","calm"]],
	"3.umiri_thanks":[["calm","surprised"],["serious","smile"],["smug","smile"]],
	"3.raana_quest":[["calm","curious"],["calm","happy"]],
	"4.raana_quest":[["calm","curious"],["calm","calm"]],
	"4.raana_thanks":[["calm","curious"],["calm","happy"]],
	"6.raana_jam":[["calm","curious"],["calm","calm"]],
	"6.raana_jam_done":[["calm","happy"],["calm","happy"]],
	"selfie.raana.1":[["calm","calm"]],
	"selfie.raana.2":[["calm","happy"]],
	"chapter1_raana_found":[["calm","curious"]],
	"8.greet.umiri_raana.reply":[["calm","happy"]],
	"8.relay.raana":[["calm","happy"]],
	"d82355898ff":[["calm","calm"],["shocked","sharp"]],
	"d63d4f08685":[["smug","smile"]],
	"d3768a37428":[["serious","sharp"]],
	"dd95d96e186":[["calm","sharp"]]
}
# Eye midpoint in the 1344 x 1792 masters, plus crown-to-chin height.
const MATCH={
	"raana_calm":Vector3(692,395,526),"raana_curious":Vector3(690,388,518),"raana_happy":Vector3(710,420,514),
	"nyamu_serious":Vector3(692,438,576),
	"nyamu_calm":Vector3(742,408,583),"nyamu_shocked":Vector3(717,425,549),"nyamu_smug":Vector3(718,459,561),
	"umiri_calm":Vector3(610,470,539),"umiri_sharp":Vector3(670,414,504),
	"umiri_smile":Vector3(634,458,626),"umiri_surprised":Vector3(596,368,453)
}
var active:=false
var weight:=0.
var entered:=0.
var drift:=0.
var depth:=0.
var last_face:=["",""]
var changed:=[0.,0.]
var haze:ColorRect
var available:={}
var turns:=0
var shift:=.0
var glancing:=false
var lead_key:=""
var last_id:=""
var held_camera:=false
var still_pose:=Transform3D.IDENTITY
var still_fov:=64.
var tail:=0.
var plate:TextureRect
var partner:="umiri"

func install(c:Control):
	haze=ColorRect.new()
	haze.material=ShaderMaterial.new()
	haze.material.shader=preload("gal_focus.gdshader")
	haze.mouse_filter=Control.MOUSE_FILTER_IGNORE
	haze.hide()
	haze.show_behind_parent=true
	c.add_child(haze)
	haze.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	plate=TextureRect.new()
	plate.mouse_filter=Control.MOUSE_FILTER_IGNORE
	plate.show_behind_parent=true
	plate.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	plate.texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	plate.material=ShaderMaterial.new()
	plate.material.shader=preload("gal_paper.gdshader")
	plate.hide()
	c.add_child(plate)

func depart():
	active=false
	weight=0.
	depth=0.
	entered=0.
	held_camera=false
	shift=0.
	lead_key=""
	tail=0.
	if is_instance_valid(haze):haze.hide()
	if is_instance_valid(plate):plate.hide()

func glance():
	if not active:return
	held_camera=false

func begin(role:String,id:String):
	if role!=lead_key:
		turns+=1
		shift=.0
	lead_key=role
	last_id=id
	partner="raana" if role in ["raana","raana_bay"] else "nyamu" if role=="nyamu" else "umiri"
	glancing=id.begins_with("3.ride_")
	if not active:entered=0.

func tick(c,dt:float):
	if c.game.chapter!=3 or not is_instance_valid(c.game.live):
		if active or weight>0.:depart()
		return
	var g=c.game.live
	if not g.has_method("in_panel") or g.in_panel() or not g.phase in ["intro","walk","roof","safe"] or g.lens or c.game.menu.visible:
		depart()
		return
	# When the player heads for a passage, let the recorded line finish
	# under normal subtitles. Don't cover a climb, an open door or its handle.
	# The climb-down hotspot overlaps the recess by the luggage. Only the
	# singer's live line wins over that hotspot, and only beside her.
	var listening:bool=g.phase=="roof" and c.performance.track_id=="3.raana_quest" and g.pos.z>3.806 and g.cam.is_position_in_frustum(g.cat.global_position+Vector3.UP*.969)
	if g.phase in ["walk","roof"] and not listening and (g.focus in ["door","roof","down"] or g.doors_open or (g.cleared_here() and g.pos.z<-2.14) or c.performance.track_id=="3.umiri_win"):
		if active or weight>0.:depart()
		return
	var who:String=c.performance.role
	var speaking:bool=who in ["nyamu","umiri","raana","raana_bay"] and c.remaining>0. and not c.current.is_empty() and not c.performance.track_id.begins_with("snap.react.")
	if not speaking and not active:return
	if speaking:
		if last_id!=c.performance.track_id or lead_key!=who or not active:begin(who,c.performance.track_id)
		active=true
		tail=.43
	elif not c.queued.is_empty() or g.hearing.closing>0.:
		tail=.43
	else:
		tail=maxf(0.,tail-dt)
		if tail<=0.:
			depart()
			return
	entered+=dt
	drift+=dt
	shift+=dt
	# Actual movement releases the eyeline. Merely moving the mouse never
	# unpeels the print, even during the breath between two recorded lines.
	var moving:bool=Input.get_vector("left","right","forward","back").length()>.12 or g.person_walk
	var ease:=1. if g.reduced else smoothstep(.0,.24,entered)
	weight=ease*smoothstep(.0,.235,tail)
	depth=move_toward(depth,.24 if moving else 1.,dt*(3.5 if moving else 5.2))
	haze.visible=weight>.001
	haze.material.set_shader_parameter("attention",(.20+.79*depth)*weight)
	haze.material.set_shader_parameter("skylight",glancing)
	for j in 2:changed[j]=maxf(.0,changed[j]-dt)
	var row:int=maxi(0,c.track.index)
	var choice:Array=STYLES.get(last_id.substr(0,11) if last_id.begins_with("d") else last_id,[["calm","calm"]])
	if partner=="raana" and choice.size()>1 and c.track.cuts.size()<=1:
		row=1 if entered>=1.15 else 0
	var pose:String=choice[mini(row,choice.size()-1)][0 if partner=="nyamu" else 1]
	_actor(c,partner,pose,ease,weight,g.reduced)


func focus(g):
	# Speech controls only the drawing above the scene. Hold the inertial
	# camera during a line, but never turn, zoom or pin a moving player.
	var active_input:bool=Input.get_vector("left","right","forward","back").length_squared()>.001 or g.hop>.0001 or g.lower>.0 or g.lens
	if not active or g.in_panel() or active_input or g.phase not in ["walk","intro","roof","safe"]:
		held_camera=false
		return
	if not held_camera:
		still_pose=g.cam.global_transform
		still_fov=g.cam.fov
		held_camera=true
	else:
		g.cam.global_transform=still_pose
		g.cam.fov=still_fov

func layout(size:Vector2,fs:int)->Vector2:
	var u:=minf(size.x/1920.,size.y/1080.)
	var w:=minf(size.x*.88,maxf(1438.*u,fs*34.+96.*u))
	return Vector2(w,maxf(140.*u,fs*2.2))

func _load(key:String,who:String)->Texture2D:
	var id:="gal/"+who+"_"+key
	if not available.has(id):available[id]=FileAccess.file_exists("res://art/"+id+".png")
	if available[id]:return INK.ink(id)
	if key!="calm":return _load("calm",who)
	return INK.ink("standee_"+who)

func _actor(c:Control,who:String,pose:String,ratio:float,alpha:float,quiet:bool):
	var s:=c.size
	var lift:=.0 if quiet else sin(PI*clampf(shift/.196,.0,1.))
	var art:=_load(pose,who)
	if not art:
		plate.hide()
		return
	var card:bool=art==INK.library.get("standee_"+who)
	var focus_point:Vector3=MATCH.get(who+"_"+pose,Vector3(672.,440.,563.))
	# Lock the eye line, not the uncropped bounding rectangle, when poses change.
	var u:=minf(s.y/1080.,s.x/1516.)
	var slider:=smoothstep(0.,.32,shift)
	var focus_y:=.388 if not glancing else .412
	var external:float=maxf(1.-depth,1. if glancing else .0)
	var scale:=u*(1.-.29*external)
	var h:float=(2130. if card else 1792.*382./focus_point.z)*scale
	var w:=art.get_size().aspect()*h
	var eyes:=Vector2(.50,.124) if card else Vector2(focus_point.x/1344.,focus_point.y/1792.)
	var center:=s*Vector2(.5+.215*external,focus_y+.173*(1.-depth))
	if not quiet:
		center.x+=u*(8.*sin(drift*1.37)+54.*(1.-ratio))
		center.y+=u*(3.1*sin(drift*2.12)-7.8*lift+23.*(1.-ratio))
	var visible_h:=h+(.0 if quiet else 2.15*u*sin(drift*3.4))
	plate.texture=art
	plate.size=Vector2(w,visible_h)
	plate.position=(center-eyes*plate.size).round()
	plate.visible=alpha>.001
	plate.material.set_shader_parameter("alpha_scale",alpha)
	plate.material.set_shader_parameter("resting",1.-slider)
	plate.material.set_shader_parameter("edge_pixels",clampf(u*2.65,1.85,3.))

func paint(c,face:Font,fs:int,line:String,age:float,alpha:float):
	line=preload("res://ui/line_track.gd").printed(line)
	var quiet:bool=c.game.controls.prefs.reduced
	var s:Vector2=c.size
	var u:=minf(s.x/1920.,s.y/1080.)
	var intensity:=weight
	var r:=1. if quiet else smoothstep(.0,.222,entered)
	var scale:=layout(s,fs)
	var box:=Rect2(Vector2((s.x-scale.x)*.5,s.y-56.*u-scale.y+u*25.*(1.-r)),scale)
	TYPE.mist(c,box.get_center(),box.size*Vector2(1.41,1.97),Color(.024,.008,.036,.89*intensity))
	INK.banner(c,"testimony_idle",box,Color(1.,1.,1.,.95*intensity))
	var side:=-1.
	var size_name:=maxf(59.*u,float(fs)*1.76)
	var width:=maxf(267.*u,6.12*float(fs))
	var b:=Rect2(Vector2(box.get_center().x+side*(scale.x*.5-width*.5-92.*u)-width*.5,box.position.y-size_name*.666),Vector2(width,size_name))
	INK.banner(c,"button_plaque",b,Color(1.,1.,1.,intensity))
	var bright:=Color("edbcff") if lead_key=="nyamu" else Color("ffdc96") if partner=="raana" else Color("7fe6db")
	var ct:=b.get_center()
	var fsi:=maxi(15,roundi(float(fs)*.91))
	c.letters(TYPE.face(3,"name"),c.current[0],ct+Vector2.DOWN*(face.get_ascent(fsi)-face.get_descent(fsi))*.5,fsi,Color(bright,intensity),true)
	var sign:=box.get_center()+Vector2(.0,(face.get_ascent(fs)-face.get_descent(fs))*.5)
	var lift:=.0 if quiet else (1.-smoothstep(.0,.137,age))
	c.letters(face,line,sign+Vector2(7.*lift,0.),fs,Color("fff4df",alpha*intensity*(1.-.5*lift)),true)
	if c.track.cuts.size()>1:
		var start:=box.get_center()+Vector2(-side*(scale.x*.5-161.*u),-.534*scale.y)
		for i in c.track.cuts.size():
			var point:=start+Vector2(i*19.*u,0.)
			c.draw_circle(point,3.25*u,Color("ffd78e",intensity if i==c.track.index else .42*intensity),true,-1.,true)
