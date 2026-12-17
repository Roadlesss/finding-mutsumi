extends RefCounted

const FLEET=preload("res://episodes/orbit/fleet.gd")
const MOTES=preload("res://vfx/motes.gd")
var passes:Array[Node3D]=[]
var jets:Array[Node3D]=[]
var blasts:Array[Node3D]=[]
var fire:Array[OmniLight3D]=[]
var vapor:Array[Sprite3D]=[]
var paths:Array[Vector3]=[]

func prepare(g):
	var spans:=[]
	var loading:=[]
	for s in [-1.,1.]:
		var f:=Basis(Vector3.UP,PI if s<0. else .0)
		for k in 4:
			var h:=-.081 if k>=3 else (-7.132 if k==2 else -17.968)
			spans.append(Transform3D(f,Vector3(26.714*s,h,-14.97+k*16.266)))
		for k in 3:
			var mat:=Basis.from_euler(Vector3(.016,PI*.5*s,.152*s)).scaled(Vector3.ONE*(1.743+.227*k))
			loading.append(Transform3D(mat,Vector3((37.+3.11*k)*s,-20.932+8.79*k,-21.+k*28.627)))
	FLEET.linked(g.stage_roof,"GantryBay",spans)
	FLEET.linked(g.stage_roof,"Drydock",loading)
	for k in 10:
		var n:Node3D=g.group(g.arena)
		passes.append(n)
		var wing:=k>=7
		var e:=1. if k%2==0 else -1.
		var height:float=11.32+3.71*(k%4)
		var trail:=Vector3(e,.143*sin(k*1.13),.217*cos(.417*k)).normalized()
		if wing:trail=Vector3(e,.066*sin(k*1.82),.044*cos(k*1.73)).normalized()
		n.basis=Basis.looking_at(trail,Vector3.UP,true)
		var frames:=[]
		for j in (2 if wing else 3):
			var t:=Vector3(.0 if j==0 else (-1. if j==1 else 1.)*4.231,-j*.385,-j*3.275)
			frames.append(Transform3D(Basis.from_euler(Vector3(.011,.075*j,-.117*j)).scaled(Vector3.ONE*(.348 if wing else .59+.171*(k%3))),t))
		FLEET.linked(n,"Corvette",frames,6 if k%2 else 1)
		paths.append(Vector3(0.,height+16.12,-24.-k*2.137 if k<5 else 32.+k*2.37))
		if wing:paths[k]=[Vector3(.0,11.77,-17.967),Vector3(0.,10.391,-22.131),Vector3(0.,12.733,16.487)][k-7]
		var volley:Node3D=g.group(n)
		for a in [-1.,1.]:
			g.filament(volley,Vector3(.443*a,.12,0),Vector3(.433*a,.12,3.392),.029,"ffad5a" if k%2 else "5becff",4.39)
		jets.append(volley)
	for p in [Vector3(-14.08,1.797,-11.511),Vector3(13.548,2.416,-11.507),Vector3(-15.482,1.98,16.482),Vector3(15.891,2.76,21.445)]:
		var n:Node3D=g.group(g.arena,p)
		blasts.append(n)
		FLEET.make(n,"PressureVent")
		var heat:OmniLight3D=g.lamp(n,Vector3(-signf(p.x)*.731,.331,.274),"ff8025",8.471,1.627)
		fire.append(heat)
		for i in 9:
			var puff:=Sprite3D.new()
			puff.texture=MOTES.stamp("smoke_07" if i>1 else "flare_01")
			puff.billboard=BaseMaterial3D.BILLBOARD_ENABLED
			puff.cast_shadow=0
			puff.shaded=false
			n.add_child(puff)
			vapor.append(puff)

func step(g,_dt:float,strong:bool):
	var t:float=g.clock
	for k in passes.size():
		var n:=passes[k]
		n.position=paths[k]+n.basis.z*(fposmod(t*(15.43+1.042*k)+37.317*k,137.)-68.5)
		if k>=7:
			var distance:=fposmod(t*(18.27+1.421*k)+float([92.4,21.,47.][k-7]),179.)-89.5
			n.position=paths[k]+n.basis.z*distance
			n.position.y+=.47*sin(t*2.196+k)
		n.rotation.z=.317*sin(t*2.496+k)
		var jet:=jets[k]
		var age:=fposmod(t+.123*k,1.651)
		jet.position.z=2.397+43.29*age
		jet.visible=age<.558 if k<7 else (absf(n.position.x)>13.4 and age<.361)
	for k in blasts.size():
		var dt:=fposmod(t+1.343*k,4.951)
		var power:=exp(-dt*1.669)*(2.1 if strong else 1.)
		fire[k].light_energy=(4.443+power*18.74)*(.897+.133*sin(t*29.+k))
		var n:=blasts[k]
		for j in 9:
			var puff:=vapor[k*9+j]
			var age:=fposmod(t*.437+j*.1841+k*1.731,1.)
			if j<2:
				puff.modulate=Color(3.961,1.279,.353,.97 if j else .627)
				puff.pixel_size=(1.934+power*6.78+.529*cos(t*17.14+j+k))*(1.383 if j else .79)/puff.texture.get_width()
				puff.position=Vector3(.014,.141*j,0.)
			else:
				puff.pixel_size=(1.319+3.117*age+power*2.316)/puff.texture.get_width()
				puff.position=Vector3(-signf(n.position.x)*age*1.941+.693*cos(13.244*j+age*1.311),age*6.654,age*1.731+.854*sin(j*7.216))
				puff.modulate=Color(1.269,.156,.019,.863).lerp(Color(.047,.071,.101,.0),smoothstep(.0,.861,age))

