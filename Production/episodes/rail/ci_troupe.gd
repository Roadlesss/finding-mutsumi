extends RefCounted
# The carriage and the combat camera share a single set of articulated dolls.
# "orb", "drone" etc are stable save identifiers. The actual parts are clockwork.
const ARCHIVE="res://episodes/rail/ci_operetta.cast"
const STOCK=preload("res://set/reel_stock.gd")
const CUE=preload("ci_ramp.gd")
const CAST=[
	["usher"],["porter","clapper"],["cardsharp","sommelier"],
	["maestro","seal","whistle"],["diva","chime","jester"]]
const DRESS={
	"usher":["Servant","Head","Cap",1.611,1.553],
	"porter":["Porter","Head","PorterCap",1.699,1.372],
	"clapper":["Reporter","Head","Board",1.826,1.289],
	"cardsharp":["Magician","Domino","TopHat",1.825,1.723],
	"sommelier":["Spectre","Head","Horn",1.906,1.758],
	"diva":["Soloist","Domino","Crown",1.983,1.695],
	"maestro":["General","Gilt","GeneralCap",1.655,1.655],
	"jester":["Reporter","Domino","FoolHat",1.903,1.336],
	"chime":["","","",1.695,1.098],"seal":["","","",1.755,1.339],"whistle":["","","",1.755,1.366]}
const HUES={
	"ivory":["porcelain","fff2cf"],"ebony":["enamel","150e19"],"gold":["brass","ffd271"],
	"darkgold":["brass","ac6034"],"red":["velour","c01731"],"navy":["nap","20223c"],
	"rose":["enamel","df5352"],"plum":["velour","51214a"],"cream":["porcelain","f6e6c8"],
	"pant":["nap","251928"],"ochre":["hide","d8752a"],"sole":["rubber","230f12"],
	"ruby":["rubyglass","ef1a32"],"leather":["leather","8f3b1d"],"rubber":["rubber","230f19"],
	"silver":["silver","ebf4ff"],"braid":["brass","ffc472"],"glass":["emerald","0c502e"],
	"butter":["light","ffc055"],"white":["light","fff6de"]}
static var pieces:={}
static var cuts:={}
static var dyes:={}
# Preserve the face and the curved metalwork from the heavy printed screen
# on the carriage. Use exactly the existing PBR maps with the cast stencil.
static func negative(src:ShaderMaterial)->Material:
	if dyes.has(src):return dyes[src]
	if not cuts.has(src.shader):
		var code:=Shader.new()
		code.code=src.shader.code.replace("shader_type spatial;", "shader_type spatial;\nstencil_mode write, compare_always, 7;").replace("vec3(.187,.0031,.0143)*clamp","pigment.rgb*.97*clamp")
		cuts[src.shader]=code
	var m:=ShaderMaterial.new()
	m.shader=cuts[src.shader]
	for p in src.shader.get_shader_uniform_list():
		var value=src.get_shader_parameter(p.name)
		if value!=null:m.set_shader_parameter(p.name,value)
	dyes[src]=m
	return m
var g
var lights=CUE.new()
var volley=preload("ci_volley.gd").new()
var curtain:=[]
var parting:=.0
var standing:=false
var scene:=0

func v(a:float,b:float,c:float)->Vector3:return Vector3(a,b,c)

func palette(key:String)->Material:
	var refs:Array=HUES[key]
	var label:String=refs[0]
	var tone:String=refs[1]
	if label=="light":return g.mat(tone,2.69 if key=="butter" else 1.9)
	if label in ["wall","nap","velour","brass"]:return negative(g.Fabric.dye(label,tone))
	if not g.EXPRESS.service_palette.has(label):label="alloy" if key=="silver" else "enamel"
	return negative(g.EXPRESS.enamel(g,label,tone,.121 if key=="ruby" else .0))

func prepare():
	if not pieces.is_empty():return
	g.EXPRESS.prepare()
	var library:Node3D=STOCK.model(ARCHIVE)
	if library==null:return
	for mesh in library.find_children("*","MeshInstance3D",true,false):
		var id:=String(mesh.name)
		var label:=id.get_slice("__",0)
		var colour:=id.get_slice("__",1)
		if not pieces.has(label):pieces[label]=[]
		pieces[label].append([mesh.mesh,palette(colour),colour])
	library.free()

func put(parent:Node3D,name:String,point:=Vector3.ZERO,s:=1.)->Node3D:
	var node:Node3D=g.group(parent,point)
	node.name=name
	node.scale=Vector3.ONE*s
	for mat in pieces[name]:
		var part:=MeshInstance3D.new()
		part.mesh=mat[0]
		part.material_override=mat[1]
		part.gi_mode=0
		part.name=mat[2]
		if mat[2] in ["white","butter"]:part.cast_shadow=0
		node.add_child(part)
	return node

func stage(game,which:int):
	g=game
	scene=which
	standing=false
	prepare()
	curtain.clear()
	parting=.0
	lights.setup(g,which)
	var names:Array=CAST[which]
	for i in names.size():
		var name:String=names[i]
		var size:Array=DRESS[name]
		var side:float=0. if names.size()==1 else (-1. if i==0 else 1.) if names.size()==2 else (.0 if i==0 else -1. if i==1 else 1.)
		var spot:float=side*(1.072 if names.size()==2 else 1.65)
		var factor:float=(1.287 if names.size()==2 else (1.411 if i==0 else 1.15) if names.size()==3 else 1.359)/size[3]
		if name=="maestro":factor=1.312/size[3]
		elif name=="jester":factor=1.117/size[3]
		elif name=="clapper":factor=1.243/size[3]
		elif name=="sommelier":factor=1.286/size[3]
		factor*=.938
		var depth:float=-1.002 if names.size()==2 else -1.104 if i==0 else -.889
		var home:=v(spot,-.013 if which==3 else .017,depth)
		var rig:Node3D=g.group(g.base_robot,home)
		rig.name=name
		rig.rotation.y=-.15*side
		rig.scale=Vector3.ONE*factor
		var cab:Node3D=g.group(rig,v(0,.783,0))
		var center:Node3D=g.group(cab,v(0.,.064,.301))
		var eye:OmniLight3D=g.lamp(cab,v(.0,.116,.395),"ffbd41",.711,.061)
		var costume:={"rig":rig,"body":cab,"base":cab.position,"role":name,"eye":eye,"factor":factor,
			"parked":home,"face":rig.rotation.y,"optics":center,"arms":[],"hands":[],"spools":[],
			"pin":g.group(rig,v(0,size[3],.0)),"slim":float(size[4]),
			"side_index":side,"sign":(-1 if side<0 else 1),"min_y":home.y,
			"plate":-1,"turn":-1,"swing":.0,"burn":.0,"glint":.0,"hit":.0,"winds":.0}
		for s in [-1.,1.]:
			var piece:=put(cab,"Cog",v(s*.178,-.176,.158),.248)
			costume.spools.append(piece)
		if name in ["seal","whistle"]:control(costume)
		elif name=="chime":organ(costume)
		else:puppet(costume,size)
		if name=="diva" or name=="maestro":wings(rig,name)
		costume.rest=center.position
		g._contact(rig,v(.0,.021,.04),Vector2(1.272,.968))
		for s in [-1.,1.]:g._contact(rig,v(.151*s,.022,.066+.041*s),Vector2(.387,.559))
		if name=="jester":rig.position.y+=.026
		g.robots.append(costume)
		lights.add(rig,side,i,name,home)
	# The passage is narrower beside the seats. As the camera moves into
	# the performance the pairs fan out, with the principal always centred.
	pose_seats(.0)
	volley.mount(g,which)

func pose_seats(t:float):
	for r in g.robots:
		var dest:Vector3=r.parked
		dest.x*=lerpf(.653 if scene!=3 else .906,1.,t)
		r.rig.position=dest

func wings(rig:Node3D,main:String):
	for side in [-1.,1.]:
		var parent:Node3D=rig if main=="diva" else g.base_robot
		var c:=put(parent,"Curtain",v(side*.56,-.057,-.399) if main=="diva" else v(side*.674,-.094,-2.133),1. if main=="diva" else 1.271)
		c.rotation.y=-side*.253
		if main=="diva":c.scale.x*=.615
		else:c.scale.x*=1.31
		curtain.append([c,c.position,side,c.scale])

func puppet(r:Dictionary,dress:Array):
	var rig:Node3D=r.rig
	var cab:Node3D=r.body
	var name:String=r.role
	var jacket:=put(cab,dress[0])
	r.legs=put(rig,"Legs")
	r.head=put(cab,dress[1],v(0,.46,.0))
	r.hat=put(r.head,dress[2],v(0,.154,.0))
	r.hat.rotation.z=.139 if name in ["usher","porter","cardsharp","clapper"] else -.049
	if name in ["maestro","usher","sommelier"]:put(r.head,"Moustache")
	r.key=put(cab,"Key",v(-.21,.209,-.239),1.122)
	r.key.rotation.z=.861
	for j in 2:
		var side:float=2*j-1
		var arm:Node3D=g.group(cab,v(.312*side,.121,.0))
		var sleeve:=put(arm,"Arm")
		sleeve.scale.x=side
		r.arms.append(arm)
		r.hands.append(g.group(arm,v(.151*side,-.086,.338)))
	var palm:Node3D=r.hands[0]
	var right:Node3D=r.hands[1]
	match name:
		"usher":
			r.beaks=[]
			for j in 2:
				var press:=put(r.hands[j],"TicketPunch",Vector3.ZERO,1.085)
				for s in [-1.,1.]:
					var beak:Node3D=g.group(press,v(0,.174,0))
					var tip:=put(beak,"Beak")
					tip.scale.x=s
					r.beaks.append([beak,s])
			r.wrist=watch(put(cab,"Dial",v(0,-.033,.233),.497))
			r.ticket=put(right,"Ticket",v(0,.354,.0),.893)
			r.ticket.rotation.z=.26
		"porter":
			jacket.scale.x=1.267
			r.luggage=[]
			r.scarf=[]
			for j in 3:
				var size:=1.11-.103*j
				var c:=put(cab,"Case",v(-.037+.031*j,-.329+j*.244,.361),size)
				c.rotation=Vector3(-.057,.142-.127*j,-.064+.057*j)
				r.luggage.append([c,c.transform])
			for j in 4:
				var rip:=put(cab,"Ribbon",Vector3.ZERO,.733)
				rip.hide()
				r.scarf.append(rip)
			r.optics.position.z=.56
		"clapper":
			r.snap=put(r.hat,"Snap",v(-.25,.251,.0))
			r.bell=put(palm,"Bell")
			r.paper=put(right,"Packet")
			r.paper.rotation.x=-.221
		"cardsharp":
			r.cards=[]
			for palm_node in r.hands:put(palm_node,"Fan",v(0,.013,.042),1.191)
			for k in 7:
				var ticket:=put(cab,"Ticket",Vector3.ZERO,.48)
				r.cards.append(ticket)
		"sommelier":
			r.cover=put(palm,"Dome",v(0,.078,0))
			r.ice=put(right,"Pail",v(0,.0,.039))
			r.bottle=put(right,"Bottle",v(.0,.095,.037))
			r.guard=.0
		"diva","jester":
			if name=="diva":
				put(right,"Rod")
				put(palm,"Fan",v(.0,.0,.036),.927)
			else:
				put(right,"Bell",Vector3.ZERO,.761)
				put(palm,"Packet",v(.0,.0,.073),.81)
			r.yoke=put(rig,"Yoke",v(.0,1.931 if name=="diva" else 1.816,.039),.933)
			r.cords=[]
			for j in 4:
				var line:MeshInstance3D=g.drum(rig,Vector3.ZERO,.0069,1.,"ffda77",.716,1.,12)
				line.cast_shadow=0
				r.cords.append(line)
			if name=="jester":
				r.head.scale*=1.082
				jacket.scale.x*=.81
		"maestro":
			put(right,"Rod",Vector3.ZERO,1.201)
			r.seal=put(palm,"Stamp",v(.0,-.01,0),.78)
			jacket.scale.x=1.111
			r.hat.scale*=1.154
			r.wrist=watch(put(cab,"Dial",v(.0,-.019,.251),.408))
			r.head.scale*=1.078

func control(r:Dictionary):
	var parent:Node3D=r.body
	var s:float=r.side_index
	var machinery:=put(parent,"Panel",v(.0,-.759,.0))
	put(parent,"Curtain",v(.034*s,-.781,-.172))
	var sh:Node3D=g.group(parent,v(-.213*s,-.007,.183))
	r.shaft=sh
	r.arms.append(sh)
	var right:Node3D=g.group(parent,v(.282*s,.018,-.028))
	r.arms.append(right)
	var arm:=put(sh,"Arm",Vector3.ZERO,1.226)
	arm.scale.x*=-s
	var mount:Node3D=g.group(sh,v(-.178*s,-.071,.387))
	r.optics.position=v(.0,.054,.476)
	if r.role=="seal":
		r.stamp=put(mount,"Stamp",Vector3.ZERO,1.339)
		r.disc=g.group(machinery,v(.0,1.173,.257))
		g.EXPRESS.dress(g,r.disc,"Reel",[Transform3D(Basis.IDENTITY.scaled(Vector3.ONE*1.061),Vector3.ZERO)],3)
		put(r.disc,"Cog",v(.0,.0,.084),.416)
		for j in 2:put(right,"Ticket",v(.043*j*s,.146+.173*j,.227),.72).rotation.z=-.308+.081*j
	else:
		r.pipe=put(parent,"Pipe",v(.023,.212,.245),1.011)
		r.haze=[]
		for j in 4:
			var mist:=lights.steam(r.pipe,v(.102*(j-1.5),.49-.083*j,0))
			mist.hide()
			r.haze.append(mist)
		r.barrel=g.group(mount)
		g.EXPRESS.dress(g,r.barrel,"Lens",[Transform3D(Basis.IDENTITY.scaled(Vector3.ONE*.792),Vector3.ZERO)],3)
		r.filament=g.lamp(r.barrel,v(.0,.0,.323),"ffdc73",1.219,.324)
		var lens:Node3D=g.oval(r.barrel,v(.0,.0,.235),v(.196,.196,.078),"fffbd8",4.2)
		lens.cast_shadow=0
		for s0 in [-1.,1.]:
			var rim:=g.ring(r.barrel,v(.0,.0,.189+s0*.044),.135,.013,"ffb837",1.1) as Node3D
			rim.rotation.x=PI*.5

func watch(base:Node3D)->Array:
	var big:=put(base,"Hand",v(.0,.0,.088))
	var small:=put(base,"Hand",v(.0,.0,.114),.709)
	return [big,small]

func organ(r:Dictionary):
	var base:Node3D=r.body
	var a:=put(base,"Clock",v(.0,-.769,.0))
	r.wrist=watch(put(a,"Dial",v(.0,1.018,.214)))
	r.pendulum=put(a,"Pendulum",v(.0,.802,.162),.939)
	r.optics.position=v(.0,.238,.291)
	for s in [-1.,1.]:
		var clamp_node:Node3D=g.group(base,v(.434*s,.049,.079))
		var stick:=put(clamp_node,"Rod",Vector3.ZERO,.714)
		stick.rotation.z=-.575*s
		r.arms.append(clamp_node)
	r.haze=[]
	for j in 3:r.haze.append(lights.steam(a,v((j-1)*.239,1.68 if j==1 else 1.532,-.142)))


func advance(dt:float,d,attack:float):
	if g.phase=="wind":
		pose_seats(smoothstep(.031,.694,g.age))
		standing=false
	elif not standing and g.phase in ["fight","list","strike"]:
		standing=true
		pose_seats(1.)
	elif g.phase in ["intro","walk","roof"]:pose_seats(.0)
	volley.begin_frame()
	var time:float=g.clock
	var open:bool=d.cracked if scene==3 else d.dome==0
	parting=move_toward(parting,1. if open else .0,dt*1.8)
	var spread:=smoothstep(.0,1.,parting)
	for offset in curtain:
		var fabric:Node3D=offset[0]
		fabric.position=offset[1]+v(offset[2]*spread*(2.143 if scene==3 else .271),.068*spread,.068*spread)
		fabric.scale=offset[3]*v(1.-spread*.371,1.-.028*spread,1.)
	for i in g.robots.size():
		if i>=d.enemies.size():break
		var r:Dictionary=g.robots[i]
		var seat:Node3D=r.rig
		var e:Dictionary=d.enemies[i]
		var casting:bool=g.fx.age<g.fx.cut_time+g.fx.lead+g.conductor.TIMING-.00001
		var wait:bool=casting and g.fx.projected.has(i)
		if e.hp>0 and r.has("fallen"):
			seat.show()
			seat.rotation=v(.0,r.face,.0)
			seat.position=r.parked
			r.erase("fallen")
			r.erase("bump")
			r["rise"]=.0
		if r.has("rise"):
			r.rise+=dt
			var a:=smoothstep(.0,.35,r.rise)
			seat.scale=Vector3.ONE*r.factor*maxf(.01,a+.089*sin(PI*a))
			seat.position.y=r.min_y+.181*sin(PI*a)
			if a>=1.:r.erase("rise")
		if g.fx.act.photo_stop>.0 and e.hp>0 and g.fx.target==i and not r.has("bump"):continue
		var ready:float=1. if d.incoming(i)>0 else .1
		var excite:float=1. if not d.cracked else 1.513
		var t:float=time*excite+i*2.014
		var w:=sin(t*3.193)
		var stress:=1. if e.stopped or e.jam or e.shorted else .0
		var energy:float=volley.take*(1.-.861*stress) if volley.started and volley.lit==i else .0
		var cab:Node3D=r.body
		var stool:bool=r.role in ["seal","whistle","chime"]
		var amp:=.0 if stool else 1.
		cab.position=r.base+v(.0,w*.009+.014*ready,.142*energy)*amp
		cab.rotation=v(.077*energy-.029*ready+.142*stress,.101*sin(t*1.71),w*.033+.052*sin(t*34.)*stress)*amp
		r.optics.position=r.rest
		r.eye.light_color=Color("92daff") if stress>0. else Color("ffd36f")
		r.eye.light_energy=.076+energy*.194+.22*stress
		for j in 2:
			var sign_x:float=2.*j-1.
			r.spools[j].rotation.z+=dt*(1.534+6.74*energy)*excite*sign_x
			var hand:Node3D=r.arms[j]
			hand.rotation.x=(-.117+sign_x*w*.17-.61*energy+.533*stress)*amp
			hand.rotation.y=sign_x*(.061+sin(t*1.716)*.083-.159*energy)
			hand.rotation.z=sign_x*(.228+w*.117+.198*energy-.363*stress)*amp
		if r.has("head"):
			r.head.rotation=v(.042+.214*stress+.083*energy+.026*sin(t*4.17),.111*cos(t*2.38),sin(2.11*t)*.089+.193*stress)
			r.key.rotation.y=t*1.43+.6*sin(t*2.)+4.1*energy
		if r.has("wrist"):
			if r.role=="chime":
				r.wrist[0].rotation.z=lerp_angle(r.wrist[0].rotation.z,e.timer*PI/6.+.013*w,1.-exp(-dt*9.32))
				r.wrist[1].rotation.z=.03
			else:
				r.wrist[0].rotation.z=-t*1.877-energy*.669
				r.wrist[1].rotation.z=-t*.222-.37
		match r.role:
			"usher":
				var closed:=pow(maxf(0.,sin(t*(5.7 if ready<.2 else 4.637))),3.) if energy<.4 else 1.
				for beak in r.beaks:
					beak[0].rotation.z=beak[1]*(closed*.455-.371)
				r.ticket.rotation.z=.182+.073*w
				if ready<.2 and stress==.0:r.eye.light_energy=.369+sin(t*8.2)*.214
			"porter":
				if not wait and r.plate!=e.plate:
					if r.plate>0 and e.plate==0:r.burn=.673
					r.plate=e.plate
				r.burn=maxf(.0,r.burn-dt)
				var broken:bool=r.plate==0
				for j in 3:
					var box:Node3D=r.luggage[j][0]
					var home:Transform3D=r.luggage[j][1]
					var kick:=.0 if r.burn<=.0 else sin(PI*r.burn/.673)
					var p:=home.origin+v(.163*(j-1),.15*j,.043*j)*kick
					if broken:p+=v(.141*(j-1),-.083*j,.0)
					box.position=p
					box.rotation=home.basis.get_euler()+v(-.16*j*kick,.03*j*w,-.063*(j-1)*kick-.31*(j-1) if broken else .0)
				for k in r.scarf.size():
					var cloth:Node3D=r.scarf[k]
					cloth.visible=r.burn>.0
					if not cloth.visible:continue
					var u:float=1.-r.burn/.673
					cloth.position=v((k-1.5)*u*.553,.167+u*1.378-u*u*2.247,.499+u*.239)
					cloth.rotation=v(u*6.1,-u*4.09+k,u*8.675+k)
					cloth.scale=Vector3.ONE*(.174+.521*(1.-u))
			"clapper":
				r.snap.rotation.z=.082+.297*pow(maxf(.0,cos(t*4.1)),.731)
				r.bell.rotation.z=.559*w+energy
				r.arms[1].rotation.x-=.237*energy
			"cardsharp":
				for j in r.cards.size():
					var q:float=t*1.231+j*TAU/7.
					var c:Node3D=r.cards[j]
					c.position=v(.293*cos(q),-.119+.097*sin(q),.311*sin(q))
					c.rotation=v(.109,.419*sin(q),q)
				r.arms[0].rotation.z-=.24
				r.arms[1].rotation.z+=.23
			"sommelier":
				var reflex:bool=e.echo and stress==.0
				r.guard=move_toward(r.guard,1. if reflex else .0,dt*3.6)
				var turn:=smoothstep(0.,1.,r.guard)
				r.arms[0].rotation=v(-.137+.298*turn,.967*turn,-.352+.499*turn)
				r.cover.rotation.x=.014+turn*1.327
				r.cover.position.y=.081-.154*turn
				r.cover.position.z=turn*.121
				r.cover.rotation.z=.042*w
				r.ice.rotation.z=.132*w
				if reflex:r.eye.light_color=Color("d1e8ff")
			"diva","jester":
				var yoke:Node3D=r.yoke
				yoke.rotation=v(.087,.289+.185*sin(t*1.673),.059*w)
				if r.role=="jester":
					r.body.rotation.z+=.096*cos(t*3.721)
					r.arms[0].rotation.z-=.52
					r.arms[1].rotation.z+=.24
			"chime":
				r.pendulum.rotation.z=.33*sin(t*(5.841 if e.timer==1 else 3.171))
				for j in 2:r.arms[j].rotation.z=(1. if j==0 else -1.)*(.184+energy*1.291+.182*sin(t*4.))
				for j in 3:r.haze[j].visible=e.timer==1 or energy>.041 or fmod(time+.231*j,2.611)<.519
			"seal":
				r.disc.rotation.z+=dt*(.774+5.243*energy)
				r.stamp.rotation.x=-1.247+.086*w+.926*energy
				r.shaft.rotation.z=.229+.076*w-.727*energy
			"whistle":
				r.barrel.rotation.x=.221+.133*absf(w)
				r.barrel.rotation.y=-.47+.146*w
				r.filament.light_energy=.46+energy*2.571
				for h in r.haze:h.hide()
				r.shaft.rotation.x=-.122-.167*sin(t*3.3)
			"maestro":
				cab.rotation.x+=.04*w
				r.arms[1].rotation.z+=.319+.119*w+.285*spread
				r.arms[0].rotation.z-=.252+.237*energy
		volley.body(r,i)
		if r.has("bump"):g.metal_reaction(r,dt,e.hp<=0)
		if r.has("cords"):
			var bar:Node3D=r.yoke
			for j in r.cords.size():
				var line:MeshInstance3D=r.cords[j]
				var p:Vector3=seat.to_local(bar.to_global(v((2.*(j%2)-1.)*(.63 if j<2 else .241),.0,.0)))
				var q:Vector3=seat.to_local(r.hands[j].global_position if j<2 else r.arms[j-2].global_position)
				line.position=(p+q)*.5
				line.basis=Basis(Quaternion(Vector3.UP,(p-q).normalized())).scaled_local(v(1.,p.distance_to(q),1.))
		var striking:float=.0 if not r.has("bump") else (1.-smoothstep(.0,.29,r.bump))
		if e.hp<=0 and not wait and (not r.has("bump") or float(r.bump)>.146):
			var fallen:float=r.get("fallen",.0)+dt
			r.fallen=fallen
			var tip:=smoothstep(.089,.421,fallen)
			seat.rotation.z=r.sign*(1.301*tip+.089*sin(fallen*29.)*(1.-tip))
			seat.position.y=r.min_y+.128*tip+.131*absf(sin(minf(1.,fallen/.531)*TAU))
			seat.position.z-=dt*.52*(1.-tip)
			seat.scale=Vector3.ONE*r.factor*lerpf(1.,.021,smoothstep(.46,.714,fallen))
			if fallen>.716:seat.hide()
		lights.follow(r,e,i,dt,volley.first if volley.started and volley.lit==i else .0,striking,spread)
	volley.wavefront()
	lights.players(dt)


func vintage(game,base:Node3D,rolls:Array):
	g=game
	prepare()
	put(base,"Optical")
	for s in [-1.,1.]:
		var roll:Node3D=g.group(base,v(s*.323,.641,.0))
		g.EXPRESS.dress(g,roll,"Reel",[Transform3D.IDENTITY],2)
		rolls.append(roll)
	var key:=SpotLight3D.new()
	base.add_child(key)
	key.position=v(.0,.0,.902)
	key.rotation.y=PI
	key.light_color=Color("ffce83")
	key.spot_range=4.517
	key.spot_angle=16.43
	key.light_energy=.941
	key.light_specular=.343
	key.shadow_enabled=false
	var housing:=CylinderMesh.new()
	housing.top_radius=.141
	housing.bottom_radius=.614
	housing.height=1.
	housing.cap_bottom=false
	housing.cap_top=false
	housing.radial_segments=48
	var cone:=MeshInstance3D.new()
	cone.mesh=housing
	var haze:=ShaderMaterial.new()
	haze.shader=preload("ci_air.gdshader")
	haze.set_shader_parameter("tint",Color("ffcb7a"))
	haze.set_shader_parameter("opacity",.214)
	cone.material_override=haze
	cone.gi_mode=0
	cone.cast_shadow=0
	base.add_child(cone)
	cone.rotation.x=-PI*.5
	cone.scale.y=3.81
	cone.position=v(.0,.0,2.761)

