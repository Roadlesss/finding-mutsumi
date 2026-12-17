extends RefCounted
# A separate look-at target on the service trolley. This inspection does not
# count as a receipt, change a trial state or reserve any inventory slot.
const FOILS=preload("foils.gd")
const FABRIC=preload("furnishings.gd")
const PLATE=preload("badge.gdshader")
const FACES=preload("gal_stage.gd").MATCH
const REQUEST="3.umiri_badges_nyamu"
const REPLY="3.umiri_badges_reply"
const PORTRAITS=["umiri_calm","umiri_sharp","umiri_smile"]
const LEATHERS=["0a544b","132c51","8a2533"]
const SPIGOT=Vector3(-.321,1.035,.457)
const PIVOT=Vector3(0.,.437,.142)
var hinge:Node3D
var faces:Array[Node3D]=[]
var plates:Array[ShaderMaterial]=[]
var waiting:=0
var turn:=.0
var fan:=.0
var raised:=.0
var restart:=.0
var reading:=false
var roaming:=false
var view_yaw:=.0
const LINK=.062

func mount(g,trolley:Node3D):
	# Center of the brass cap on the near trolley upright, in model space.
	var hook:Node3D=g.group(trolley,SPIGOT)
	hook.rotation.y=-1.151
	hinge=g.group(hook,PIVOT)
	g.spot("badges",g.group(hinge,Vector3(.0,-.191,.019)),.229,2.22,g.T.t("key.3.badges"))
	if DisplayServer.get_name()=="headless":return
	var gold:=FABRIC.dye("brass","efb85f")
	var bronze:=FABRIC.dye("brass","af6840")
	var braid:=FABRIC.dye("velour","1a574e")
	var shaft:=[Vector3.ZERO,Vector3(.0,.615,.0)]
	for j in range(1,25):
		var t:=PI*j/24.
		shaft.append(Vector3(.0,.615+.071*sin(t),.071-.071*cos(t)))
	shaft.append(Vector3(.0,.603,.142))
	_tube(hook,shaft,.0118,bronze)
	for y in [.035,.057,.585,.613]:
		_band(hook,Vector3(.0,y,.0),.015,.0043,gold,true)
	_band(hook,Vector3(.0,.587,.142),.021,.006,gold)
	# Twin ribbons straddle the swivel. The narrower gold stripe follows
	# each strand along its entire arc, including the ferrules.
	for side in [-1.,1.]:
		var route:=[]
		var edge:=[]
		for j in 17:
			var u:=j/16.
			var p:=Vector3(side*(.007+.014*sin(PI*u)),lerpf(.572,.458,u),.142+.007*sin(PI*u))
			route.append(p)
			edge.append(p+Vector3(side*.0032,0.,.005))
		_tube(hook,route,.0056,braid)
		_tube(hook,edge,.00096,gold,8)
	_band(hook,PIVOT+Vector3(.0,.023,.0),.015,.0054,gold)
	_tube(hinge,[Vector3(.0,.0,-.012),Vector3(.0,.0,.044)],.0083,bronze)
	for i in 3:
		var key:String=PORTRAITS[i]
		var leaf:Node3D=g.group(hinge,Vector3(0.,0.,[.0,.028,.014][i]))
		var drop:float=.0 if i==1 else LINK
		faces.append(leaf)
		var backing:MeshInstance3D=g.panel(leaf,Vector3(.0,-.136-drop,.0),Vector3(.162,.245,.009),.012,"321821")
		backing.material_override=g.EXPRESS.enamel(g,"leather",LEATHERS[i],.0)
		_tube(leaf,[Vector3(.0,.0,.0),Vector3(.0,-.027-drop,.0)],.0076,gold)
		if i!=1:
			_band(leaf,Vector3(.0,-.031,.0),.013,.0047,bronze)
			_band(leaf,Vector3(.0,-drop,.0),.014,.005,gold)
		_band(leaf,Vector3(.0,.0,.0),.013,.0049,gold)
		var ink:=ShaderMaterial.new()
		ink.shader=PLATE
		ink.set_shader_parameter("profile",FOILS.ink("gal/"+key))
		ink.set_shader_parameter("alignment",FACES[key])
		ink.set_shader_parameter("crest",i)
		ink.set_shader_parameter("dye",Color(LEATHERS[i]))
		for channel in ["tone","normal","rough"]:
			ink.set_shader_parameter("foil_"+channel,FABRIC.load_map("brass",channel))
		var face:MeshInstance3D=g.panel(leaf,Vector3(.0,-.136-drop,.0049),Vector3(.157,.239,.0017),.011,"edce83")
		face.material_override=ink
		plates.append(ink)
	var pin:MeshInstance3D=g.oval(hinge,Vector3(.0,.0,.044),Vector3(.027,.027,.012),"fff4aa")
	pin.material_override=gold
	var local_light:OmniLight3D=g.lamp(hook,Vector3(.0,.49,.48),"ffddae",.84,.367)
	local_light.light_specular=.286
	_pose(.0,true)

func _band(parent:Node3D,c:Vector3,r:float,width:float,metal:Material,horizontal:=false):
	var route:=[]
	for j in 33:
		var a:=TAU*j/32.
		route.append(c+Vector3(cos(a)*r,.0 if horizontal else sin(a)*r,sin(a)*r if horizontal else .0))
	_tube(parent,route,width,metal,12)

func _tube(parent:Node3D,path:Array,r:float,metal:Material,sides:=16):
	var shape:=SurfaceTool.new()
	shape.begin(Mesh.PRIMITIVE_TRIANGLES)
	var across:=Vector3.RIGHT
	for j in path.size():
		var v:Vector3=(path[mini(j+1,path.size()-1)]-path[maxi(j-1,0)]).normalized()
		if across.slide(v).length_squared()<.001:across=Vector3.BACK if absf(v.z)<.9 else Vector3.UP
		across=across.slide(v).normalized()
		var normal:=v.cross(across).normalized()
		for k in sides:
			var a:=TAU*k/sides
			var n:=across*cos(a)+normal*sin(a)
			shape.set_normal(n)
			shape.add_vertex(path[j]+n*r)
			if j>0:
				var first:=(j-1)*sides+k
				var second:=(j-1)*sides+(k+1)%sides
				for idx in [first,first+sides,second,second,first+sides,second+sides]:shape.add_index(idx)
	var strip:=MeshInstance3D.new()
	strip.mesh=shape.commit()
	strip.material_override=metal
	parent.add_child(strip)

func inspect(g):
	if waiting or restart>0. or not g.host.has_method("voice"):return
	waiting=1
	reading=false
	turn=.0
	raised=1.
	g.sfx("paper")

func _pose(stamp:float,steady:bool):
	if faces.is_empty():return
	var swing:=.0 if steady else .028*sin(stamp*2.073)+raised*.116*sin(turn*12.)
	hinge.rotation=Vector3(.0,view_yaw*fan,swing)
	for i in faces.size():
		var leaf:=faces[i]
		var angle:float=(i-1)*(.365+.544*fan)
		leaf.rotation.z=angle
		plates[i].set_shader_parameter("sheen",fan*(.45 if steady else .53+.47*sin(stamp*3.+i)))

func step(g,dt:float):
	restart=maxf(.0,restart-dt)
	var active:bool=g.ambient_car==0 and g.phase in ["intro","walk"] and not g.hearing.active
	if not active:
		roaming=false
		waiting=0
		reading=false
		if fan>.0:
			fan=.0
			_pose(.0,true)
		return
	roaming=true
	turn+=dt
	raised=maxf(.0,raised-1.21*dt)
	fan=move_toward(fan,1. if waiting or g.focus=="badges" else .0,dt*3.91)
	# Turn on the hanging pin while the player is examining the pictures.
	# Its anchor stays attached, independent of the local camera pitch.
	var v:Vector3=hinge.get_parent().to_local(g.cam.global_position)-PIVOT
	view_yaw=move_toward(view_yaw,clampf(atan2(v.x,v.z),-.375,.375),dt*2.467)
	_pose(g.clock,g.reduced)
	if not waiting:return
	var panel=g.host.get("signs")
	# Never expire a player request behind a longer recorded greeting.
	# Leaving the carriage or walking away still cancels the exchange.
	if not is_instance_valid(panel) or g.pos.distance_to(hinge.global_position)>3.18 or (turn>25. and panel.remaining<=.0 and panel.queued.is_empty() and waiting==2 and not reading):
		waiting=0
		return
	if waiting==1:
		# Allow the old conversation to finish. New controls never get locked.
		# The automatic invitation follows the greeting on a physics tick.
		# Wait for both, including a render frame in between the two cues.
		if turn<.594 or g.companion_wait>0. or (g.meet_seen and not g.hearing.started):return
		if panel.remaining>0. or not panel.queued.is_empty():return
		waiting=2
		g.host.voice(REQUEST,5.59)
		return
	var speaking:bool=panel.current.size()>=5 and panel.current[4]==REQUEST
	if speaking:reading=true
	if not reading or speaking and panel.remaining>.132:return
	if not panel.queued.is_empty() or (not speaking and panel.remaining>0.):return
	waiting=0
	restart=3.22
	g.host.voice(REPLY,2.72)
	g.host.perform(g.umi,"talk",2.43,g.cam.position)
	g.folio.leaf()

