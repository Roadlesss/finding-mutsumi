extends "res://episodes/rail/scenery.gd"
# Four adjoining sets plus a rooftop stage. Rebase at the gangway to keep the ratio between
# player and scenery constant while combat cameras use a local origin.
var hot_air:=[]
var fair_lamps:=[]
var wheels:=[]
var platforms:=[]
var glints:=[]
var dessert:Node3D
var cakes:=[]
var film_reels:=[]
var bass:Node3D
var redlight:OmniLight3D
var cases:=[]
var roof_access:Node3D
var skylight:Node3D

func house():
	for i in 4:
		await preload("res://set/reel_stock.gd").next_frame(46.0/100.+.009*i)
		var n:Node3D=cabins[i][0]
		var trim:=group(n)
		if i==0:_dining(trim)
		if i==1:_storage(trim)
		if i==2:_salon(trim)
		if i==3:_projection(trim)
		_window_light(n,i)
		batch(trim)
	await preload("res://set/reel_stock.gd").next_frame(50.0/100.)
	_carnival()
	await preload("res://set/reel_stock.gd").next_frame(51.0/100.)
	_roof()
	_bass()
	activate(0)

func _see_room(car:Node3D,seen:bool):
	if seen==car.visible:return
	car.visible=seen
	if not seen or not is_instance_valid(host):return
	var relay=host.get("film_light")
	if is_instance_valid(relay) and relay.has_method("room_opened"):relay.room_opened(car)

func activate(i:int,on_roof:=false):
	ambient_car=i
	train_shell.position=V(0,-3.554 if on_roof else 0.,PITCH_CAR*i)
	door=cabins[i][1]
	signage=cabins[i][2]
	deck_light=cabins[i][3]
	window=cabins[i][4]
	spot("window",window,.92,3.66,T.t("key.3.scenery"))
	for j in cabins.size():
		var n:Node3D=cabins[j][0]
		# The aft portal is open. The next interior stays behind the solid
		# forward bulkhead until the handle is pulled. Keep both live on a
		# reverse crossing so there is no hide/show cycle at the seam.
		_see_room(n,j==i or j==i-1 or (j==i+1 and door.position.x>1.37))
		cabins[j][3].shadow_enabled=j==i and not on_roof
	for sky in film_sky:
		sky.set_shader_parameter("scene",mini(2,i))
		sky.set_shader_parameter("flying",on_roof)
	for set_group in scenery_groups:set_group[0].visible=mini(2,i)==set_group[1]
	for lane in skyline:lane[0].visible=i==0 or (i==1 and lane[1]<8.) or (i>=2 and lane[1]>8.)
	loggia.enter(self,i,on_roof)
	cat.visible=on_roof and i==3
	hideaway.collision_layer=1 if on_roof and i==3 else 0
	wind_stage.visible=on_roof and i==3
	roof_room.visible=on_roof and i==3
	carriage.get_node("Ladder").visible=i==3 and not on_roof
	valve.visible=false
	redlight.visible=i==3 and not on_roof
	cam.environment.ambient_light_energy=.437 if on_roof else .254
	cam.environment.fog_density=.0069 if on_roof else .011
	cam.environment.fog_light_color=Color("394e8f" if on_roof else "594461")
	cam.environment.ambient_light_color=Color("93b9ff" if on_roof else "a7c7ff")
	sun.light_energy=.616 if on_roof else .436
	sun.light_color=Color("c0d6ff" if on_roof else "f6d8ba")

func _window_light(wagon:Node3D,index:int):
	# The two pools on the carpet are cast by the existing ceiling fixtures.
	for side in [-1,1]:
		var z:float=2.095*side
		var key:=SpotLight3D.new()
		wagon.add_child(key)
		key.position=V(.054*side,2.817,z)
		key.rotation.x=-1.538
		key.spot_range=4.247
		key.spot_angle=31.
		key.spot_angle_attenuation=1.27
		key.light_color=Color("ffb971") if index!=2 else Color("ffd598")
		key.light_energy=2.71
		key.light_size=.123
		key.light_volumetric_fog_energy=4.21
		key.light_specular=.72
		var shaft:=FogVolume.new()
		wagon.add_child(shaft)
		shaft.position=V(0.,1.628,z)
		shaft.shape=RenderingServer.FOG_VOLUME_SHAPE_ELLIPSOID
		shaft.size=V(2.34,3.67,2.39)
		var mist:=FogMaterial.new()
		mist.density=.032
		mist.albedo=Color("ffe0bb")
		mist.edge_fade=1.78
		shaft.material=mist

func _salon(p:Node3D):
	# A quiet club car between the ticket desk and the dark projection room.
	# The aft tea service holds the third clue. The window recess stays open.
	for side in [-1.,1.]:
		var axis:=Basis(Vector3.UP,PI if side<0 else 0.)
		var seats:=[]
		var tables:=[]
		for j in [-1.,1.]:
			var z:float=j*2.117
			seats.append(Transform3D(axis,V(side*1.715,0.,z+j*1.01)))
			tables.append(Transform3D(axis,V(side*1.693,0.,z-j*.478)))
		EXPRESS.dress(self,p,"Berth",seats,2)
		EXPRESS.dress(self,p,"Bistro",tables,2)
		EXPRESS.dress(self,p,"Porcelain",tables,2)

func _dining(p:Node3D):
	var tables:=[]
	for side in [-1,1]:
		for k in ([-1] if side<0 else [-1,1]):
			tables.append(Transform3D(Basis(Vector3.UP,PI if side<0 else 0.),V(side*1.737,0,k*1.937)))
	EXPRESS.dress(self,p,"Bistro",tables,0)
	EXPRESS.dress(self,p,"Porcelain",tables,0)
	dessert=group(p,V(1.688,.0,.036))
	EXPRESS.dress(self,dessert,"Trolley",[Transform3D.IDENTITY],0)
	for setpiece in [["Tier",V(-.04,.957,.012)],["Silverpot",V(.036,.957,-.342)],["Pastry",V(-.087,.957,.366)]]:
		var holder:=group(dessert,setpiece[1])
		EXPRESS.dress(self,holder,setpiece[0],[Transform3D.IDENTITY],0)
		cakes.append(holder)
	spot("cake",group(dessert,V(0,1.179,0)),.425,2.57,T.t("key.3.cake") if T.BOOK._bank.has("key.3.cake") else "")

func _flight_case(p:Node3D,at:Vector3,size:Vector3,finish:int):
	var local:=Transform3D(Basis.IDENTITY.scaled(size/V(.822,.614,1.23)),at)
	EXPRESS.dress(self,p,"Luggage",[local],finish)

func _storage(p:Node3D):
	for side in [-1,1]:
		for j in range(1,4):
			var z:float=[-4.11,-1.969,2.227,4.098][j]
			if j in [1,2] and side<0:continue
			for k in 3:
				if k>0 and j==2:break
				var trunk:=group(p,V(side*1.791,.342+.628*k,z))
				trunk.rotation.y=(j*.071-.117)*side
				_flight_case(trunk,Vector3.ZERO,V(.822,.614,1.23),(k+j)%3)
				cases.append(trunk)
	var chest:=group(p,V(-1.705,.016,2.255))
	chest.rotation.y=PI*.5
	_flight_case(chest,V(0,.35,0),V(1.365,.683,.739),3)
	EXPRESS.dress(self,chest,"Intel",[Transform3D.IDENTITY],0)
	lamp(chest,V(0.,1.671,.417),"ffcd8b",1.327,.863)
	var camera:=group(p,V(1.757,.043,.036))
	camera.rotation.y=-PI*.48
	EXPRESS.dress(self,camera,"Tripod",[Transform3D.IDENTITY],0)
	_film_lamp(camera,V(0,1.465,0),.885)

func _film_lamp(parent:Node3D,at:Vector3,scale_fac:float)->Node3D:
	var projector:=group(parent,at)
	preload("res://episodes/rail/ci_troupe.gd").new().vintage(self,projector,film_reels)
	projector.scale=Vector3.ONE*scale_fac*.547
	return projector

func _projection(p:Node3D):
	var loose:=[]
	for s in [-1,1]:
		for j in 4:
			if j==2:continue
			var z:float=j*2.095-3.31
			var pose:=Basis(Vector3.UP,-s*.543)*Basis(Vector3.RIGHT,-PI*.5)
			loose.append(Transform3D(pose.scaled(Vector3.ONE*1.087),V(s*1.864,.136,z)))
			if j==3:
				_flight_case(p,V(s*1.651,.703,z),V(.84,.693,1.06),3)
				var show:=_film_lamp(p,V(s*1.651,1.293,z),1.02)
				show.rotation.y=PI-.329*s
	EXPRESS.dress(self,p,"Reel",loose,2)
	redlight=lamp(p,V(0,2.614,-3.501),"ff532b",4.9,2.114)
	skylight=group(p,V(-.051,3.204,-4.296))
	EXPRESS.dress(self,skylight,"Hatch",[Transform3D.IDENTITY],2)

func _quay(parent:Node3D):
	# Structural line from the axle to the two plinths to the masonry.
	# The masonry descends below the waterline for every view on the terrace.
	var pier:=group(parent,V(-1.825,-3.61,-.538))
	for k in [-1.,1.]:
		var x:float=k*1.3
		for j in 3:
			var w:=.416+.158*j
			panel(pier,V(x,.03-.143*j,.0),V(w,.155,w*.94),.038,"7c5144" if j!=1 else "cd9261")
		for j in 5:
			var y:=.428+.731*j
			oval(pier,V(x*(1.-y/6.09),y,.123),V(.047,.052,.041),"ffda88",1.78)
	for j in 5:
		for i in 12:
			var x:float=(i-5.5)*.872+.425*(j%2)
			panel(pier,V(x,-.478-.318*j,-.138),V(.867,.314,1.381),.021,["564052","634258","724c4b"][(j+i*13)%3])
	for y in [-.304,-.953]:
		panel(pier,V(.0,y,.0),V(11.092,.084,1.73),.027,"c99452",.32)
	for k in 9:
		var x:float=(k-4)*1.266
		var frame:=V(x,-.389,.824)
		bar(pier,frame,frame+V(0.,.421,0.),.03,"694045")
		oval(pier,frame+V(0.,.452,0.),V(.098,.118,.087),"ffc973",1.935)
		if k<8:bar(pier,frame+V(0.,.118,.0),frame+V(1.265,.118,.0),.024,"e19d51",.337)
	batch(pier)

func _carnival():
	var rides:=group(city)
	scenery_groups.append([rides,1])
	for s in [-1,1]:
		var county:=group(rides,V(s*13.56,0.,0))
		county.rotation.y=-s*PI*.5
		county.position.y=.104
		county.scale=Vector3(.927,.927,.927)
		_quay(county)
		var wheel:=group(county,V(-1.825,2.48,-1.))
		wheels.append(wheel)
		for j in [2.967,3.156,3.33]:
			ring(wheel,Vector3.ZERO,j,.046,"e6ad6f",1.31 if j!=3.156 else .48).rotation.x=PI*.5
		for n in 144:
			var a:=n*TAU/144.
			var bead:=V(3.315*cos(a),3.315*sin(a),.027)
			oval(wheel,bead,V(.029,.029,.022),"ffdf98",4.235)
			if n%2==0:oval(wheel,bead*.894,V(.027,.027,.022),"ffb379",2.51)
			if n%6==0:
				for offset in [-.36,.36]:
					var inner:=V(1.148*cos(a+offset),1.148*sin(a+offset),.04)
					bar(wheel,inner,.894*bead,.014,"e89157",1.36)
					oval(wheel,inner,V(.046,.046,.038),"ffce7d",3.84)
		for j in [1.145,1.253,.557,.459]:
			ring(wheel,Vector3(.0,.0,.04),j,.024,"ffd05e",1.623).rotation.x=PI*.5
		for n in 24:
			var a:=n*TAU/24.
			var loc:=V(3.24*cos(a),3.24*sin(a),0.)
			bar(wheel,V(0,0,.236),loc,.026,"c16a5d",1.04)
			bar(wheel,V(0,0,-.236),loc,.022,WARM,.44)
			oval(wheel,loc,V(.144,.144,.164),MILK,2.06)
			if n%2:continue
			var gondola:=group(wheel,loc)
			platforms.append(gondola)
			panel(gondola,V(0,-.36,.126),V(.397,.391,.226),.086,["ab3162","306d73","c68f5a"][int(n/2.)%3])
			panel(gondola,V(0,-.339,.257),V(.329,.162,.039),.046,"ffcf75",1.64)
			bar(gondola,V(0,-.272,.081),V(0,0,.071),.06,BRASS)
		for sign0 in [-1,1]:
			bar(county,V(1.3*sign0-1.825,-3.61,-.538),V(-1.825,2.48,-.494),.15,PLUM)
		oval(county,V(-1.825,2.48,-.438),V(.684,.684,.217),SUN,2.43)
		for j in [.396,.427]:
			ring(county,V(-1.825,2.48,-.389),j,.029,"ffc778",2.86).rotation.x=PI*.5
		# Keep the rotating hub and pendulums outside the static scenery batch.
		var moving_glints:=[]
		for k in 8:
			var phi:=TAU*k/8.
			var pin:=group(wheel,V(3.335*cos(phi),3.335*sin(phi),.092))
			oval(pin,Vector3.ZERO,V(.109,.109,.087),SUN,2.41)
			moving_glints.append(pin)
		fair_lamps.append(moving_glints)
		batch(wheel)
		for n in 8:
			var origin:=V(n*3.197-8.17,1.526+fmod(n*1.793,5.721),rng.randf_range(2.497,4.85))
			var airship:=group(county,origin)
			var color:String=["bd3a4a","477e91","cc6757"][n%3]
			for j in 10:
				var a:=j*TAU/10.
				var at:=V(.216*sin(a),0,.216*cos(a))
				oval(airship,at,V(.384,1.016,.342),color if j%2 else "ffc773",.39 if j%2 else 1.16)
			drum(airship,V(0,-.436,0),.096,.332,color,.394,2.81)
			drum(airship,V(0,-.784,0),.123,.166,"60352e")
			oval(airship,V(0,-.621,0),V(.076,.165,.075),SUN,3.01)
			for side in [-1,1]:bar(airship,V(.079*side,-.523,0),V(.112*side,-.755,0),.017,BRASS)
			hot_air.append([airship,origin,.76*n])
			airship.scale*=.84+.211*(n%4)
			batch(airship)
	loggia.connect_set(self,rides)
	var skyline2:=group(city)
	scenery_groups.append([skyline2,2])
	for s in [-1,1]:
		var inverted:=group(skyline2,V(s*14.409,0,0))
		inverted.rotation.y=-s*PI*.5
		inverted.position.y=11.582
		inverted.rotate_z(PI)
		var frames:=[[],[],[],[],[],[],[]]
		var plan:=RandomNumberGenerator.new()
		plan.seed=29678+72*s
		for n in 35:
			var offset:float=(n-17)*1.416
			var lift:float=minf(2.974,absf(offset)*.49)
			var h:float=plan.randf_range(2.84,4.913)+lift
			if s<0 and absf(offset-1.7)<5.84:h=minf(h,3.58+absf(offset-1.7)*.115)
			var dist:=plan.randf_range(-1.029,.197)
			var axis:=Basis(Vector3.UP,plan.randf_range(-.169,.112)).scaled(V(plan.randf_range(.981,1.357),h/3.65,plan.randf_range(1.23,2.193)))
			frames[plan.randi_range(0,6)].append(Transform3D(axis,V(offset,0,dist)))
		for i in 7:
			if not frames[i].is_empty():EXPRESS.dress(self,inverted,"District"+str(i),frames[i],0)

func _roof():
	var lights:=[]
	for side in [-1,1]:
		for j in 4:lights.append(Transform3D(Basis.IDENTITY,V(1.92*side,.0,-4.125+j*2.61)))
	EXPRESS.dress(self,roof_room,"Sidelight",lights,2)
	for i in 52:
		var streak:=b(roof_room,V(0,0,0),V(.008,.007,.536+.032*i),MILK if i%4 else WARM,.955)
		glints.append([streak,float(i),rng.randf_range(-2.19,2.19),rng.randf_range(.312,3.211)])
	# A real opening on the side of the gantry gives the operator a clear path.
	roof_access=group(roof_room,V(0,.127,4.189))
	EXPRESS.dress(self,roof_access,"Grab",[Transform3D.IDENTITY],2)
	spot("down",group(roof_access,V(0,.51,0)),.92,2.11,T.t("ub5e470c002"))

func _bass():
	# Hand-carved offset waist, continuous curved contour and layered binding.
	# A strap on the shoulder suspends the instrument at the back of the hip.
	bass=group(umi,V(.027,.889,-.211))
	bass.rotation=V(.026,PI,.337)
	bass.scale=Vector3.ONE*.84
	var silhouette:=PackedVector2Array([
		Vector2(-.046,.293),Vector2(-.086,.217),Vector2(-.137,.191),Vector2(-.156,.137),Vector2(-.101,.081),
		Vector2(-.112,.027),Vector2(-.176,-.063),Vector2(-.182,-.134),Vector2(-.141,-.205),Vector2(-.06,-.248),
		Vector2(.079,-.247),Vector2(.151,-.219),Vector2(.187,-.151),Vector2(.168,-.064),Vector2(.103,.026),
		Vector2(.127,.106),Vector2(.149,.187),Vector2(.11,.246),Vector2(.079,.294),Vector2(.059,.151),Vector2(-.042,.146)])
	for count in 2:
		var next:=PackedVector2Array()
		for i in silhouette.size():
			var v:=silhouette[i]
			var n:=silhouette[(i+1)%silhouette.size()]
			next.append(v.lerp(n,.216))
			next.append(v.lerp(n,.784))
		silhouette=next
	var surface:=SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	surface.set_smooth_group(-1)
	var faces:=Geometry2D.triangulate_polygon(silhouette)
	for j in range(0,faces.size(),3):
		for pair in [[0,1,2],[0,2,1]]:
			for index in pair:
				var v:=silhouette[faces[j+index]]
				surface.add_vertex(V(v.x,v.y,-.029 if pair[1]==1 else .029))
	for j in silhouette.size():
		var a:=silhouette[j]
		var b2:=silhouette[(j+1)%silhouette.size()]
		var a1:=V(a.x,a.y,.029)
		var a2:=V(a.x,a.y,-.029)
		var b1:=V(b2.x,b2.y,.029)
		var b3:=V(b2.x,b2.y,-.029)
		for row in [a1,a2,b3,a1,b3,b1]:surface.add_vertex(row)
		bar(bass,a1,b1,.0041,BRASS)
	surface.generate_normals()
	mesh(bass,surface.commit(),Vector3.ZERO,Vector3.ONE,"164636")
	panel(bass,V(0,.427,.012),V(.069,.782,.05),.021,"8c5435")
	panel(bass,V(0,.412,.039),V(.053,.742,.012),.014,"211521")
	panel(bass,V(.017,.844,.028),V(.095,.166,.036),.025,"72342f").rotation.z=-.127
	for k in range(16):
		var y:=.113+.025*k+.00105*k*k
		b(bass,V(0,y,.048),V(.054,.002,.003),BRASS)
		if k%3==1:oval(bass,V(0,y+.014,.05),V(.009,.009,.003),MILK)
	for y in [-.148,-.071,.022]:
		panel(bass,V(0,y,.042),V(.099,.036,.019),.007,TRIM if y<-.12 else "1c131a")
	for i in 4:
		var x:float=(i-1.5)*.012
		bar(bass,V(x,-.149,.055),V(x,.84+.024*i,.055),.0022,"f8d6a1")
		oval(bass,V(.064,.789+.034*i,.038),V(.032,.021,.021),TRIM)
		oval(bass,V(.092-.018*i,-.091-.031*i,.043),V(.019,.019,.018),BRASS)
	# Concealed backpack harness. The neck stands behind the left shoulder.
	for side in [-1.,1.]:
		var last:=V(.023+side*.097,.828,-.198)
		for pnt in [V(side*.118,.978,-.139),V(side*.133,1.167,-.094),V(side*.137,1.236,-.059),V(side*.14,1.243,.009),V(side*.14,1.226,.065),V(side*.145,1.157,.082),V(side*.164,1.092,.043),V(side*.172,1.076,-.05),V(side*.14,1.086,-.114),V(.023+side*.1,1.041,-.196)]:
			bar(umi,last,pnt,.024,"123335")
			last=pnt
		panel(umi,V(side*.14,1.202,.075),V(.032,.026,.012),.004,BRASS)
	batch(bass)
	EXPRESS.dress_prop(self,bass,true)

