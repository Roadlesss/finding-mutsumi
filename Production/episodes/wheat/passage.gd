extends RefCounted

var places:Array=[]
var active:Array=[]
var cut:=-99
var birds:Array=[]
var mills:Array=[]
var lights:Array=[]
var skies:ShaderMaterial
var bay:ShaderMaterial
var ocean:Node3D
var land:Node3D
var coast
var current:=0
var clock:=0.
var root:Node3D
var splash_at:=-13.
var movement:Dictionary={}
var local:=RandomNumberGenerator.new()

func v(x:float,y:float,z:float)->Vector3:
	return Vector3(x,y,z)
func group(base:Node3D,at:=Vector3.ZERO)->Node3D:
	var n:=Node3D.new()
	n.position=at
	base.add_child(n)
	return n

func place(id:String,at:Vector3,yaw:=.0,size:=1.,tip:=Vector3.ZERO)->Node3D:
	var n:Node3D=coast.place(root,id,at,yaw,Vector3.ONE*size)
	n.rotation+=tip
	return n
func _shore(s:float,i:int):
	if i%7==1 and i>1:
		mills.append([place("sea/Porpoise",v(s*8.71,2.371,0),s*1.311,2.823,v(.31,0,.159*s)),"leap"])
	elif i%7==5:
		mills.append([place("Yacht",v(s*18.79,-1.581,0),s*.731,1.409),"sail"])
	else:
		for k in 2:
			place("Hay",v(s*(7.012+k*.917),.022,3.454*k),k*1.37,1.313+.513*k)
		place("Broom",v(s*7.2,.223,-1.791),.32,1.479,v(0,0,s*.27))

func _campus(s:float,i:int):
	if i%4==0:
		place("school/BellTower",v(s*16.61,-.1,-3.17),-.316*s,.842)
	else:
		var q:=v(s*10.346,-.111,1.113)
		var z:=1.28+.23*sin(i*1.815)
		var turn:=i*.831
		place("school/Sakura",q,turn,z)
		place("Blossom",q+Vector3.UP*4.231*z,turn,z*1.11)
		place("Blossom",q+Vector3.UP*5.471*z,turn*.54,z*.764)
		if i%4==3:place("school/Panelling",v(s*8.662,-.173,-5.614),-s*PI*.5,1.255)
		else:
			for j in 3:place("school/Desk",v(s*7.864,.018,-j*1.89),s*.714,1.279)
			place("PublicLight",v(7.331*s,.012,-6.016),PI if s>0 else 0.,1.193)

func _express(s:float,i:int):
	var rise:=3.44+.581*sin(i*.746)
	var track:=v(11.476*s,rise,.0)
	for k in range(-3,3):
		coast.place(root,"Walk",v(track.x,rise-3.34,k*4.+2.),.0,v(1.332,2.618,1.014))
		for q in [-1.,1.]:
			coast.place(root,"Rail",v(track.x+2.769*q,rise-3.34,k*4.+2.),-PI*.5,v(2.213,1,1))
	for m in range(-1,2):
		var origin:=track+v(0,0,m*8.0)
		var unit:Node3D=coast.place(root,"Sleeper",origin,PI*.5,v(.908,.773,.642))
		mills.append([unit,"car"])
	if i%2:
		place("PublicLight",v(7.144*s,0,-6.51),PI if s>0 else .0,1.681)
		for j in 3:place("train/Luggage",v(-7.521*s,.31+.641*j,1.879),j*.521,1.214-.126*j)
	else:place("train/Courser",v(-8.322*s,0,0),s*.98,2.321)

func _music(s:float,i:int):
	var x:=s*10.672
	place("garden/Toadstool",v(x,.631,1.917),i*2.75,19.821+sin(i*2.731)*1.83)
	place("garden/Daisy" if i%2 else "garden/Poppy",v(x,.851,-3.818),i*1.61,17.184,v(0.,0.,s*.626))
	if i%3!=1:
		place("garden/Saucer",v(17.64*s,.187,0),0,16.7)
		place("garden/Cup",v(17.64*s,.749,0),-s*1.463,23.6)
	else:
		mills.append([place("garden/Paper",v(12.061*s,1.16,-9.524),s*.641,8.772),"sail"])
	for j in 5:
		var key:=place("garden/Key",v(s*(8.631+j*.479),.42+j*.752,6.618+j*1.096),s*1.641,5.826,v(.0,.0,.07))
		mills.append([key,"piano"])
		if j%3:place("garden/Black",key.position+v(s*1.946,.633,.52),s*1.641,4.614)

func _ball(s:float,i:int):
	for j in range(-1,2):
		var point:=v(9.031*s,.0,-j*7.12)
		place("hall/Arcade",point,-PI*.5*s,1.42)
		place("hall/Column",point+v(0,0,-3.523),-PI*.5*s,1.421)
		place("hall/Balustrade",point,-PI*.5*s,1.456)
	if i%2==0:
		place("hall/Rotunda",v(21.871*s,0,4.531),-.12*s,1.451)
	if s<0 and i%2:
		var chandelier:=place("hall/Chandelier",v(0,8.903,0),.71,1.79)
		coast.place(root,"Aperture",Vector3.ZERO,0.,v(4.53,2.513,1.821))
		mills.append([chandelier,"light"])
	if i%2:
		place("hall/Swan",v(7.412*s,.0,.0),-s*.621,1.371)
func _orbit(s:float,_i:int):
	var segment:=roundi(-root.position.z/24.)
	if s>0.:
		var flyby:=place("sky/Corvette",v(12.41,5.76,-1.271),PI-.221,1.11,v(.263,0,.132))
		mills.append([flyby,"fighter"])
		place("sky/YardWing",v(1.211,-.419,-1.873),0.,.694)
		if segment%5==1:
			place("sky/Meridian",v(61.12,14.2,9.654),-.274,.435,v(.016,0,.082))
	else:
		if segment%2==0:
			place("sky/Tower",v(-20.271,-2.749,1.18),-.213,.811,v(.084,0,.17))
		else:
			var pier:=place("sky/Bastion",v(-15.89,-1.19,3.1),-.366,2.041)
			place("sky/Baywall",pier.position+v(-4.21,-4.6,.0),PI*.563,1.114)
		var scout:=place("sky/Glider",v(-10.317,5.41,5.271),-.321,1.43,v(.275,0,-.282))
		mills.append([scout,"fighter"])

func _lab(s:float,i:int):
	var r:=Vector3(9.832*s,.0,1.43)
	place("print/Enlarger",r,-s*1.237,6.221)
	var spool:=place("print/Spool",v(s*7.944,1.269,-5.234),1.541,6.117)
	mills.append([spool,"film"])
	if i%2==0:
		place("print/Timer",v(s*10.471,.0,7.121),-s*.493,9.27)
		place("PublicLight",v(7.631*s,0,-7.11),PI if s>0 else .0,1.132)
func _cape(s:float,i:int):
	if s>0:
		if i%2==1:mills.append([place("Yacht",v(26.13,-2.71,-4.171),-.815,1.681),"sail"])
		for j in range(-6,7):place("Rail",v(6.914,0,1.818*j),-PI*.5)
	else:
		place("Broom",v(-7.529,0,2.411),i*.728,2.)
		if i%3==1:place("Coffee",v(-13.733,0,-3.98),.946,1.828)
	if i%3==0:place("PublicLight",v(7.019*s,0,-4.43),PI if s>0 else 0.,1.27)
func layout(g):
	coast=g.coast
	land=g.road
	ocean=g.field_set
	skies=g._sunrise(ocean)
	bay=g._channel(ocean,v(0,-2.193,-31.281))
	bay.set_shader_parameter("surf",-3108.)
	for k in range(-6,8):
		var sz:=local.randf_range(17.3,39.7)
		coast.place(ocean,"Boulder"+str(posmod(k,5)),v(k*18.98,-5.712,-117.721-13.*cos(k*1.473)),k*.631,v(sz,sz*(.716 if abs(k)>1 else .381),sz))
	for i in 14:
		var p:=v(local.randf_range(-31.,33.),local.randf_range(5.2,9.341),local.randf_range(-71.,-31.))
		birds.append([g._gull(ocean,p,local.randf_range(.847,1.421)),p])
	# A single walk crosses four overlaps, with both worlds in view.
	for i in range(14):
		var d:=float(i)*24.
		var s:=1. if i%2 else -1.
		root=group(land,v(0,0,-d))
		root.name="Coast"+str(i)
		root.hide()
		mills=[]
		if i in [1,12]:
			var at:=v(-23.61 if i==1 else 25.46,-.09,-10.98)
			var lamp:Node3D=coast.beacon(root,at,.443 if at.x<0 else -.716)
			mills.append([lamp,"beacon"])
			coast.place(root,"Walk",at,0.,v(2.753,3.16,2.918))
		if d<60.:
			_shore(-1.,i+2)
			mills.append([place("Yacht",v(12.87+4.2*i,-1.976,-4.151),-1.16+.327*i,1.462+float(i%2)*.442),"sail"])
			if i==1:_shore(1.,i)
		elif d<139.:
			_campus(-1.,i)
			_express(1.,i)
		elif d<209.:
			_music(1.,i)
			_ball(-1.,i)
		elif d<277.:
			_orbit(-1.,i)
			_cape(1.,i)
		else:
			_cape(-1.,i)
			_cape(1.,i)
		var offsets:=[]
		for item in mills:offsets.append([item[0],item[1],item[0].position])
		places.append([root,offsets])
	root=null

func stream(progress:float):
	var k:=floori(progress/24.)
	if k==cut:return
	cut=k
	for group0 in active:group0[0].hide()
	active=[]
	for i in range(maxi(0,k-1),mini(k+6,places.size())):
		var data:Array=places[i]
		data[0].show()
		active.append(data)

func spin(g):
	var d:float=g.run_d
	clock=g.age
	stream(d)
	var coach:=smoothstep(44.,77.,d)*(1.-smoothstep(123.,146.,d))
	var sunset:=smoothstep(130.,155.,d)*(1.-smoothstep(196.,211.,d))
	var deep:=smoothstep(197.,226.,d)*(1.-smoothstep(273.,290.,d))
	var amber:=.0
	var tone:=clampf(1.-.808*coach-.394*sunset-.864*deep,.066,1.)
	skies.set_shader_parameter("ink",amber)
	skies.set_shader_parameter("train",coach)

	var light:=Vector3(.173+.138*sin(d*.004),.117+.059*cos(.0024*d),-1.)
	skies.set_shader_parameter("daylight",tone)
	skies.set_shader_parameter("space",deep)
	skies.set_shader_parameter("sun",light)
	bay.set_shader_parameter("sun",light)
	bay.set_shader_parameter("tide",tone)
	bay.set_shader_parameter("drift",d)
	coast.sway(d,g.steady,.477+.369*tone)
	var light_level:=Color("2e386d").lerp(Color("ffc389"),tone).lerp(Color("a32532"),amber)
	g.cam.environment.fog_light_color=light_level
	g.cam.environment.fog_density=.0086+.0063*deep+.0221*amber+.0048*coach
	g.cam.environment.fog_light_energy=.569
	g.cam.environment.fog_sky_affect=.0
	g.cam.environment.ambient_light_color=Color("aab5ff").lerp(Color("fff3dc"),tone).lerp(Color("ff8c77"),amber)
	g.cam.environment.ambient_light_energy=.278+.407*tone
	g.sun.light_energy=.316+.906*tone
	g.sun.light_color=Color("d8d4ff").lerp(Color("ffddb2"),tone).lerp(Color("ff5653"),amber)
	for region in active:
		for moving in region[1]:
			var n:Node3D=moving[0]
			var q:Vector3=moving[2]
			
			match moving[1]:
				"beacon":n.rotation.y=clock*.69
				"light":n.rotation.y=clock*.35
				"film":n.rotation.x=clock*1.46
				"leap":
					n.position.y=q.y+2.1*sin(clock*1.01)
					n.rotation.x=.641*cos(clock*1.01)
				"piano":n.position.y=q.y+.37*sin(clock*3.33+q.z)
				"fighter":
					n.position.z=q.z+7.91*sin(clock*.612)
					n.position.y=q.y+.931*cos(clock*.827)
				"sail":
					n.position.y=q.y+.139*sin(clock*1.68+q.z)
					n.rotation.z=.047*cos(clock*1.72)
				"car":n.position.z=q.z+sin(clock*1.31)*2.194
	for i in birds.size():
		var b:Node3D=birds[i][0]
		var at:Vector3=birds[i][1]
		b.visible=deep<.5
		b.position=at+v(13.3*sin(.181*clock+.411*i),1.772*cos(clock*.41+.226*i),fposmod(d*.56+61.*i,61.)-29.7)
		b.rotation.y=PI*.73
		for j in 2:b.get_child(j).rotation.z=(1.-2.*j)*sin(clock*3.974+i)*.476

