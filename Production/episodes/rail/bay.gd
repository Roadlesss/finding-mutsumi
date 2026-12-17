extends "res://episodes/rail/atelier.gd"
# Dawn over the river. Roof segments retain the same livery as the sleeping cars.
const EXPRESS=preload("res://episodes/rail/express.gd")
const PLUM="542c4d"
var sunset:Node3D
var bay:Node3D
var chase:Node3D
var cable_nodes=[]
var express=[]
var signs=[]
var tower:Node3D
var spools=[]

const SKY="""
shader_type spatial;
render_mode unshaded, fog_disabled, cull_disabled;
uniform float seconds;
float rand(float p){return fract(sin(p*13.2)*8947.16);}
float silhouettes(vec2 uv, float n, float hmax, float overshoot) {
	float x=uv.x*n;
	float city = abs((floor(x)+.5)/n-.545)*3.35;
	float h=(.34+rand(floor(x))*1.23)*hmax*clamp(city-.072,.03,1.0);
	h+=step(.35,fract(x))*step(fract(x),.46)*.009;
	return step(uv.y,.41+h+overshoot)*step(.07,fract(x))*.9;
}
void fragment() {
	vec2 uv=vec2(UV.x,1.-UV.y);
	float y=uv.y;
	float d=length((uv-vec2(.548,.528))*vec2(1.8,1.));
	vec3 dusk=mix(vec3(1.,.439,.154),vec3(.827,.143,.218),smoothstep(.41,.57,y));
	dusk=mix(dusk,vec3(.196,.059,.317),smoothstep(.54,.73,y));
	dusk=mix(dusk,vec3(.028,.036,.155),smoothstep(.69,.91,y));
	dusk+=vec3(.44,.225,.08)*exp(-d*7.);
	float streak=0.;
	for(int i=0;i<5;i++) {
		float k=float(i);
		float liner=uv.x*(8.0-k)+k*3.0+seconds*.02;
		float v=uv.y-.57-.049*k-.02*uv.x;
		streak+=step(abs(v),.005*max(0.,sin(liner*4.))*rand(floor(liner)))*.25;
		streak+=step(abs(v+.012),.0016*max(0.,cos(liner*6.)))*.29;
	}
	dusk+=streak*vec3(.69,.355,.14);
	float shine=1.-smoothstep(.0715,.073,d);
	dusk=mix(dusk,vec3(2.31,1.34,.589),shine);
	dusk=mix(dusk,vec3(.34,.115,.238),silhouettes(uv,96.,.178,.016));
	dusk=mix(dusk,vec3(.149,.065,.173),silhouettes(uv,78.,.173,.0));
	if(y<.413) {
		float line=floor(y*720.);
		float xshift=rand(line)*.07;
		vec3 sea=mix(vec3(.047,.04,.123),vec3(.5,.143,.168),smoothstep(.234,.42,y));
		float shadow=abs(uv.x-.548+sin(line*24.+seconds*1.6)*.019);
		sea+=vec3(1.12,.48,.078)*exp(-shadow*31.)*step(.39,rand(line));
		sea+=step(.88,rand(line*19.))*step(.6,cos((uv.x+xshift)*280.+seconds*.54))*vec3(.29,.126,.113);
		dusk=sea;
	}
	ALBEDO=dusk;
}
"""
func backdrop():
	sunset=group(chase)
	var plane:=QuadMesh.new()
	plane.size=Vector2(126,70)
	var n:=mesh(sunset,plane,V(0,0,-56),Vector3.ONE,MILK)
	var sh:=Shader.new()
	sh.code=SKY
	var m:=ShaderMaterial.new()
	m.shader=sh
	n.material_override=m
	n.cast_shadow=0
	n.name="Sky"
	bay=group(chase)
	_bridge()
	var frames:=[[],[],[],[],[],[],[]]
	for i in 24:
		if i in [5,6,7,8,9]:continue
		var h:=rng.randf_range(5.31,11.681)
		var x:float=i*5.877-31
		var pose:=Basis(Vector3.UP,float(i)*.131).scaled(V(4.06,h/3.514,4.251))
		frames[i%7].append(Transform3D(pose,V(x,-9.,-24)))
	for i in 19:
		if i in [3,4,5,10,11]:continue
		var x:float=i*5.797-14
		var h:=rng.randf_range(6.0,10.12)
		var pose:=Basis(Vector3.UP,float(i)*.237).scaled(V(4.129,h/3.941,4.847))
		frames[(i+2)%7].append(Transform3D(pose,V(x,-9.,-12.141)))
	for i in 7:EXPRESS.dress(self,bay,"District"+str(i),frames[i],0)
	for j in 3:
		var near:=group(chase,V(0,-2.04-j*.92,-3.73-j*1.23))
		express.append(near)
		for i in 16:
			var x:float=i*4-28
			b(near,V(x,0,0),V(3.975,.32,.426),NIGHT)
			b(near,V(x,.174,.176),V(3.93,.047,.054),["eb6456","7afbf5","dc89ff"][j],1.54)
			b(near,V(x,-1.46,0),V(.244,3.28,.27),NIGHT)
			bar(near,V(x-.1,-.17,0),V(x+3.9,-2.51,0),.104,"3b2652")
			for t in [-.62,.91]:
				b(near,V(x+t,.034,.235),V(.682,.172,.08),"9474fb",.75)
		batch(near)
	for i in range(4):
		var train:=group(bay,V(i*10,-4.9,-19))
		for j in 6:
			b(train,V(-j*.99,.59,0),V(.964,.844,.81),"3d315b")
			b(train,V(-j*.99,.67,.42),V(.794,.41,.043),["f29764",SUN][j%2],.95)
		b(train,V(-2.61,.15,0),V(6.08,.22,1.13),INK)
		b(train,V(-2.61,.258,.61),V(6.06,.058,.014),BERRY,1.19)
		batch(train)
		signs.append(train)
	for i in 90:
		var x:=rng.randf_range(-24,80)
		var z:=rng.randf_range(-34,-9)
		b(bay,V(x,rng.randf_range(-8.98,-6.1),z),V(rng.randf_range(.17,2.11),.028,.055),[WARM,MINT,BERRY][i%3],1.34)
	batch(bay)

func _bridge():
	var bkg:=group(bay,V(16,-5.29,-32))
	for s in [-1,1]:
		var bx:float=s*19
		for z in [-.9,.9]:
			for k in [-1,1]:
				bar(bkg,V(bx+k*1.26,-2.5,z),V(bx+k*.363,10.85,z),.298,"39224b")
			for j in 3:b(bkg,V(bx,j*3.7+1.23,z),V(1.89-j*.36,.224,.291),"39224b")
			oval(bkg,V(bx,10.89,z),V(.291,.181,.226),RED,1.46)
		for j in 11:
			var x:float=j*1.9
			var y:=1.17+.026*x*x
			b(bkg,V(x*s,.5*y,.92),V(.09,y,.099),PLUM)
			bar(bkg,V(x*s,y,.89),V((x+1.9)*s,1.17+.026*(x+1.9)*(x+1.9),.89),.119,WARM,.33)
			oval(bkg,V(x*s,y,.93),V(.165,.165,.165),SUN,1.53)
	b(bkg,V(0,-.25,0),V(105,.59,2.31),NIGHT)
	b(bkg,V(0,.046,1.21),V(105,.088,.083),"ffa866",1.65)
	batch(bkg)

func roofwalk(left:float,right:float,h:float,kind:int):
	var deck:=group(chase,V(left,h,0))
	var w:=right-left
	var repeats:=maxi(1,roundi(w/1.974))
	var pitch:=w/repeats
	var frames:=[]
	for i in repeats:
		var span:=V(pitch/1.974,1.,1.)
		frames.append(Transform3D(Basis.IDENTITY.scaled(span),V((i+.5)*pitch,0,0)))
	EXPRESS.dress(self,deck,"RunningCar",frames,kind)

func hookpoint(at:Vector3,finish:int):

	var anchor:=group(chase,at)
	# Hooded metal sheaves, bolted to the gantry in roof_watch.
	for kind in ["brass","bronze","gilt","gunmetal"]:
		for cut in EXPRESS.pieces["Catcher"]:
			if cut[1]!=kind:continue
			var jacket:MeshInstance3D=mesh(anchor,cut[0],Vector3.ZERO,Vector3.ONE*.53,"c89353")
			jacket.material_override=Fabric.dye("brass","d4a465" if kind!="gunmetal" else "57383a")
	var color:="e6f2f3" if finish==0 else "ffc678"
	ring(anchor,Vector3(0,0,.042),.277,.024,color,.907).rotation.x=PI*.5
	for z in [-.092,.092]:
		var bob:=drum(anchor,Vector3(0,.382,z),.067,.123,"d6af6b",.0,.826,24)
		bob.rotation.x=PI*.5
	cable_nodes.append(anchor)

func pass_city(t:float,rx:float,y:float):
	sunset.position=V(5+rx*.82,y*.68+3.12,0)
	sunset.get_node("Sky").material_override.set_shader_parameter("seconds",t)
	for j in express.size():express[j].position.x=rx-fposmod(t*(12-j*2.73),8)
	for j in signs.size():signs[j].position.x=fposmod(t*6.9+j*17,68)-7
