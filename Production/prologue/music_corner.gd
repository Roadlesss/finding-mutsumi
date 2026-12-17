extends "res://prologue/atelier.gd"
const April=preload("res://prologue/joinery.gd")
const Campus=preload("res://prologue/campus/pigment.gd")
# Sheet music is folded through the sightline from the bridge to the piano.
const LACQUER="3e3541"
const WOOD="oak/8e4e3b"
const MOSS="307765"
const COPPER="metal/d2a063"
const CANDY="cc5a78"
const CREPE="fff6da"
var garden
var school
var breeze:Node3D
var ribbon:Node3D
var keys:=[]
var planes:=[]
var trail:=[]
var warm:OmniLight3D
var t:=0.
var recital=preload("res://prologue/kawai.gd").new()
var was:=0.
var arm:=false
var rand=RandomNumberGenerator.new()
var landmark:Node3D
var net:Node3D
var floor_lamps:=[]
var lids:=[]
var last_air:=0.
var bench:Node3D
var screen:MeshInstance3D

func build(owner0):
	garden=owner0
	g=garden.g
	school=garden.s
	rand.seed=4894
	breeze=group(self)
	ribbon=group(self)
	var room=group(self)
	# Four lines of broken growth leave the main aisle open.
	for p in [Vector3(14.,0,12.95),Vector3(19.,0,14.85),Vector3(27.28,0,10.24),Vector3(32.17,0,6.87),Vector3(27.23,0,3.23),Vector3(15.84,0,-8.28),Vector3(26.,0,-12.01),Vector3(34.31,0,-7.88)]:
		_flowerbed(room,p)
	for p in [Vector3(15.24,0,-5.51),Vector3(24.36,0,-8.46),Vector3(30.8,0,-14.63),Vector3(20.44,0,16.34),Vector3(29.08,0,14.511)]:
		_orchestra(room,p)
	_piano(room,Vector3(20.34,0,8.157))
	# The piano and the locker form a quiet, protected recess.
	wall(room,Vector3(21.42,1.12,6.54),Vector3(.264,2.24,3.71))
	screen=April.put(room,"Screen",Vector3(21.409,.0,6.541),-PI*.5)
	for i in 5:
		var sleeve=group(room,Vector3(21.168,1.751,6.227+i*.311))
		sleeve.rotation.y=-PI*.5
		sleeve.rotation.z=.033*sin(float(i)*2.34)
		_score(sleeve,.282,.385,3+i)
	warm=light(self,Vector3(18.67,2.57,6.8),"ffdbac",1.19,5.72)
	warm.light_cull_mask &= ~(1<<11)
	landmark=group(self,Vector3(19.67,1.226,6.34))
	for x in [17.31,23.47,28.36]:
		for z in [5.7,13.1,-8.76]:
			var p=Vector3(x,3.85,z)
			garden.task_lamp(p,1.56,"ffe1a7",1.264,7.)
			beam(room,p+Vector3.UP*.132,p+Vector3.UP*4.39,.012,LACQUER)
	# A red wool runner around the music alcove, without any raised seams.
	box(room,Vector3(19.48,.008,7.03),Vector3(4.926,.011,4.97),"velvet/b35151")
	for x in [17.136,21.81]:box(room,Vector3(x,.017,7.017),Vector3(.041,.005,4.8),CREPE)
	for z in [4.718,9.315]:box(room,Vector3(19.479,.018,z),Vector3(4.745,.005,.041),CREPE)
	for p in [Vector3(10.94,.04,.67),Vector3(13.69,.02,2.0),Vector3(15.51,.02,3.51),Vector3(18.21,.032,6.151)]:
		_tape(room,p)
	for p in [Vector3(-3.51,.045,1.227),Vector3(-.65,.044,.761),Vector3(2.836,.044,-.44),Vector3(7.741,.027,.47)]:_tape(room,p)
	for i in 110:
		var f=rand.randf()
		var p=Vector3(10.45+f*7.75,.039,1.21+f*5.2+rand.randf_range(-1.33,1.433))
		var pet=ball(room,p,Vector3(.039,.004,.021),"feadb7" if i%3 else "c84566")
		pet.rotation.y=rand.randf_range(-PI,PI)
		# Plane guide along the curved path. Let it return in a gentle arc.
	for p in [Vector3(.51,1.42,5.8),Vector3(.28,1.52,10.78),Vector3(-1.116,1.31,12.78),Vector3(-5.934,1.485,12.793),Vector3(-12.89,1.303,12.656),Vector3(-15.,1.627,11.041),Vector3(-18.66,1.314,8.429),Vector3(-22.96,1.012,6.441)]:
		trail.append(p+Vector3.UP*1.8)
	for j in 3:
		planes.append(_plane(breeze))
	_rehearsal(room)
	batch(room)

var page_num:=1
func _score(parent:Node3D,w:float,h:float,page:=0):
	if page==0:
		page_num=1+page_num%9
		page=page_num
	preload("res://prologue/campus/scores/folio.gd").put(parent,page,Vector3(.0,.0,.006),minf(w,h*.716),h)

func _tape(n:Node3D,p:Vector3):
	var fix=group(n,p)
	fix.rotation.x=-PI*.5
	fix.rotation.z=.533+sin(p.x*6.)*.353
	for side in [-1.,1.]:
		bezel(fix,Vector3(0,0,.006+side*.004),Vector3(.31,.073,.004),.028,"e3ad86").rotation.z=side*.811
		for j in [-1.,1.]:
			for k in [-1.,1.]:
				var q=Vector3(.107*j,.015*k,.015)
				q=q.rotated(Vector3.BACK,side*.811)
				rod(fix,q,.006,.002,"ab6a54").rotation.x=PI*.5
	bezel(fix,Vector3(.0,.0,.018),Vector3(.048,.048,.006),.011,CREPE)
	box(fix,Vector3(0,0,.024),Vector3(.032,.01,.007),CANDY)
	box(fix,Vector3(0,0,.025),Vector3(.01,.032,.007),CANDY)

func _plane(n:Node3D):
	var plane0=group(n)
	var geo=SurfaceTool.new()
	geo.begin(Mesh.PRIMITIVE_TRIANGLES)
	for d in [-1.,1.]:
		for pair in [[Vector3(.061*d,.0,-.238),Vector3(.281*d,.071,-.212)],[Vector3(.061*d,0,-.238),Vector3(0,-.101,-.243)]]:
			for i in [Vector3(0,.0,.37),pair[0],pair[1],pair[1],pair[0],Vector3(0,.0,.37)]:geo.add_vertex(i)
		for j in 5:
			var x=.091+j*.011
			beam(plane0,Vector3(d*x,(x-.06)*.322+.004,-.221),Vector3(d*x*.374,(x-.06)*.116+.004,.147),.00145,"875466")
		for j in 2:
			var p=Vector3(d*(.08+j*.023),.016,-.12+j*.041)
			ball(plane0,p,Vector3(.011,.005,.017),CANDY)
		beam(plane0,Vector3(.153*d,.036,-.196),Vector3(.264*d,.069,-.191),.008,CANDY)
	geo.generate_normals()
	mesh(plane0,geo.commit(),Vector3.ZERO,CREPE,.217)
	batch(plane0)
	return plane0

func _piano(n:Node3D,p:Vector3):
	var stand=group(n,p)
	stand.rotation.y=-PI*.5
	April.put(stand,"Pianoforte")
	wall(stand,Vector3(0,.684,-.13),Vector3(1.813,1.367,.489))
	wall(stand,Vector3(0,.766,.227),Vector3(1.846,.091,.38))
	# A0 to C8. Every natural pivots at the felt and has its own action.
	for j in 52:
		var x=.031*(j-25.5)
		var key=April.put(stand,"Ivory",Vector3(x,.813,.188))
		keys.append(key)
		if j<51 and j%7 not in [1,4]:
			April.put(stand,"Ebony",Vector3(x+.0155,.848,.196))
	for i in [-1.,1.]:
		var paper=group(stand,Vector3(i*.133,1.139,.212))
		paper.rotation=Vector3(-.134,i*.102,.0)
		_score(paper,.267,.374,1 if i<.0 else 2)
	bench=April.put(stand,"Bench",Vector3(.3,.0,.914))
	wall(stand,Vector3(.3,.294,.914),Vector3(.966,.589,.411))
	recital.install(self,stand)

func stop_solo():
	recital.stop()

func _exit_tree():
	stop_solo()

func _orchestra(n:Node3D,p:Vector3):
	var m=group(n,p)
	m.rotation.y=rand.randf_range(.82,1.91)
	school._furniture(m,Vector3.ZERO,true)
	for j in 3:
		var slip=group(m,Vector3(.16*(j-1),.838+j*.017,.0))
		slip.rotation=Vector3(-1.569,.339*j,0.)
		_score(slip,.239,.288)
	preload("res://prologue/joinery.gd").put(m,"Chair",Vector3(.0,.0,.242),PI)
	wall(m,Vector3(0,.464,.653),Vector3(.553,.063,.41))

func _flowerbed(n,p):
	var bin0=group(n,p)
	box(bin0,Vector3.UP*.263,Vector3(4.06,.522,1.36),WOOD,true)
	box(bin0,Vector3.UP*.516,Vector3(3.96,.069,1.288),"4a3642")
	for i in 24:
		var x=rand.randf_range(-1.812,1.825)
		var z=rand.randf_range(-.521,.523)
		var h=rand.randf_range(.304,.98)
		var stem=Vector3(x,.523+h,z)
		beam(bin0,Vector3(x,.521,z),stem,.011,MOSS)
		for side in [-1.,1.]:
			garden.petal(bin0,stem+Vector3.DOWN*(.056+.126*side),.331,.153,"64925c" if side<0. else MOSS,Vector3(.33,side*2.22,.31))
		var color=["eb8d8c","f7ddd0","e78299","ede8a5"][i%4]
		for j in range(5):
			var a0=1.257*j
			var b=garden.petal(bin0,stem,.127,.117,color,Vector3.ZERO)
			b.rotation=Vector3(0,-a0,.369)
		rod(bin0,stem+Vector3.UP*.06,.036,.028,"e09b57")

func dark():
	for k in screen.mesh.get_surface_count():
		var m=screen.mesh.surface_get_material(k)
		if m==Campus.varnish("maple","91694a"):screen.set_surface_override_material(k,Campus.varnish("peel"))
	breeze.hide()
	warm.hide()
	for l in garden.find_children("*","Light3D",true,false):
		if l.is_in_group("task_light"):l.hide()

func tick(dt:float,p:Vector3):
	recital.tick(dt)
	t+=dt
	var show0=p.z> -5.
	breeze.visible=show0
	if not show0:return
	for i in range(planes.size()):
		var phase=fposmod(t*.61+i*2.35,7.)
		var idx=mini(6,floori(phase))
		var r=phase-idx
		var d=trail[idx+1]-trail[idx]
		var target=trail[idx].lerp(trail[idx+1],r)
		var m=planes[i]
		m.global_position=target+Vector3(.096*cos(t+i),.227*sin(t*2.+i),.09*cos(t*1.23+i))
		var near:float=1.-smoothstep(.129,1.414,m.global_position.distance_to(g.cam.global_position))
		m.global_position+=Vector3(.129*near,.662*near,.456*near*(1. if i%2 else -1.))
		m.visible=m.global_position.distance_to(g.cam.global_position)>.387
		m.global_rotation=Vector3(.129*sin(t*1.62+i),atan2(d.x,d.z),.245*cos(t*2.+i)+near*.35)
		m.scale=Vector3.ONE*maxf(.01,smoothstep(0,.41,phase)*(1.-smoothstep(6.56,6.965,phase)))


func _rehearsal(room:Node3D):
	# A recital set in rehearsal: basswood chairs, angled rests and the conductor's carpet.
	var gallery=group(room,Vector3(21.333,0,-6.382))
	var rug=bezel(gallery,Vector3(0,.012,.0),Vector3(10.94,.021,4.98),.01,"velvet/914b58")
	for side in [-1.,1.]:
		box(rug,Vector3(side*5.322,.015,0),Vector3(.036,.005,4.636),COPPER)
		box(rug,Vector3(0,.015,side*2.329),Vector3(10.685,.006,.039),COPPER)
		for k in 5:
			for j in 2:
				var t=group(gallery,Vector3((.86+1.01*k)*side,.031,1.02-1.83*j+.123*k))
				t.rotation.y=-.127*k*side+.035*j
				preload("res://prologue/joinery.gd").put(t,"Chair")
				beam(t,Vector3(0,.053,.226),Vector3(0,.998,.226),.016,COPPER)
				for j2 in 3:
					var a=j2*TAU/3.
					beam(t,Vector3(0,.19,.226),Vector3(.226*cos(a),.0,.226+.211*sin(a)),.012,LACQUER)
				var rest=group(t,Vector3(0,1.057,.221))
				rest.rotation.x=.336
				bezel(rest,Vector3.ZERO,Vector3(.526,.366,.031),.014,LACQUER)
				bezel(rest,Vector3(0,-.169,-.051),Vector3(.526,.032,.094),.013,WOOD)
				if (j+int(side)+k)%3:
					for u in [-1.,1.]:
						box(rest,Vector3(.119*u,.017,-.028),Vector3(.227,.316,.004),CREPE)
						for l in 5:box(rest,Vector3(.119*u,.067-l*.04,-.032),Vector3(.197,.009,.002),"746a6b")
				wall(t,Vector3(0,.505,-.186),Vector3(.568,.987,1.08))
	var conductor=group(gallery,Vector3(0,.029,1.901))
	bezel(conductor,Vector3(0,.087,0),Vector3(1.431,.174,.959),.054,WOOD)
	box(conductor,Vector3(0,.658,.0),Vector3(.071,1.,.107),COPPER)
	wall(conductor,Vector3(0,.576,.0),Vector3(.637,1.152,.534))
	bezel(conductor,Vector3(0,1.151,.0),Vector3(.947,.041,.575),.02,WOOD).rotation.x=.094
	for j in 4:
		var slip=group(conductor,Vector3(.153*j-.22,1.187+j*.01,.0))
		slip.rotation=Vector3(-1.484,.19*j-.21,0.)
		_score(slip,.229,.346)
	# A rose and linen velvet valance behind the sightline of the windows.
	for side in [-1.,1.]:
		for k in 7:
			var x=10.447+k*4.114
			for j in 6:
				var pleat=box(room,Vector3(x+.136*j,4.14,side*(17.126+.13*sin(j*3.981))),Vector3(.179,7.52,.16),"velvet/763345" if j%2 else "velvet/a3464d")
				pleat.rotation.y=.566 if j%2 else -.57
			bezel(room,Vector3(x+.357,3.16,side*17.092),Vector3(.973,.119,.602),.041,COPPER)
			var line0=Vector3(x+.651,6.949,side*16.93)
			for j in 12:
				var q=Vector3(x+.651+.287*(j+1),6.949-1.175*sin((j+1)*PI/12.),side*16.93)
				beam(room,line0,q,.036,COPPER)
				beam(room,line0+Vector3.UP*.251,q+Vector3.UP*.251,.212,"velvet/833a54")
				if j%3==1:ball(room,q+Vector3.DOWN*.088,Vector3(.056,.082,.056),COPPER)
				line0=q
	for j in 5:
		var line0=Vector3(11.,6.33,12.5-j*6.54)
		for k in 18:
			var turn=Vector3(11.+(k+1)*1.467,6.33-2.214*sin(PI*(k+1)/18.),line0.z)
			beam(room,line0,turn,.008,COPPER)
			var bow=group(room,line0.lerp(turn,.5)+Vector3.DOWN*.337)
			bow.rotation.x=.112*cos(1.18*k)
			bow.rotation.y=PI*.5
			beam(bow,Vector3.ZERO,Vector3.UP*.353,.006,COPPER)
			var colors=["b95b5a","f4ccd1","f8e5cb","6a9384"]
			var card=bezel(bow,Vector3.DOWN*.181,Vector3(.236,.362,.027),.013,colors[(k+j)%4])
			bezel(card,Vector3(0,.0,.014),Vector3(.179,.278,.006),.002,CREPE)
			ring(bow,Vector3(0,-.183,.021),.043,.009,COPPER).rotation.x=PI*.5
			line0=turn

