extends "res://prologue/atelier.gd"

# A half-finished parfait and a celluloid pick. Neither owns an interaction.
const TINT=["","f68752","ee99ac","d95435","729652","ce9460","64d5ef","de4435","efb24d"]
var glint:MeshInstance3D
var clock:=0.
func dress(ch:int,at:Vector3,yaw:=.0):
	position=at
	rotation.y=yaw
	name="CornerParfait"
	var shade:String=TINT[clampi(ch,1,8)]
	# Footed fluted dessert glass and layered azuki gelato.
	rod(self,Vector3(.0,.002,0.),.104,.004,"fff1ce",0.,1.02)
	ring(self,Vector3(.0,.005,0.),.095,.0016,shade,.22)
	var glass:="d7fff562"
	rod(self,Vector3(0.,.009,0.),.044,.009,glass,.26,.82)
	rod(self,Vector3(0.,.034,0.),.011,.05,glass,.31,.8)
	rod(self,Vector3(0.,.067,0.),.012,.027,glass,.22,3.2)
	for layer in [[.092,.032,.033,"654142"],[.116,.017,.04,"ffe5b1"],[.132,.016,.043,"79983b"],[.145,.01,.046,"f3ebc7"],[.157,.015,.048,"51783a"]]:
		rod(self,Vector3(0,layer[0],0),layer[2],layer[1],layer[3],.15,1.085)
	rod(self,Vector3(0,.12,0),.033,.108,glass,.11,1.72)
	ring(self,Vector3(0,.174,0),.056,.0025,"e3fff1",.42)
	for i in 17:
		var n:=Vector3(cos(i*TAU/17),0.,sin(i*TAU/17))
		beam(self,n*.034+Vector3.UP*.072,n*.053+Vector3.UP*.153,.0015,"e3f9e055",.18)
	ball(self,Vector3(-.019,.188,.009),Vector3(.037,.035,.036),"9ab247",.17,.21)
	ball(self,Vector3(.023,.18,-.012),Vector3(.033,.036,.031),"e8cf97",.14)
	for j in 6:
		var th:=float(j)*2.4
		ball(self,Vector3(.023*sin(th)+.015,.192+.006*j,.023*cos(th)+.012),Vector3.ONE*(.020-.0012*j),"ffefcf",.18,.33)
	ball(self,Vector3(.021,.226,.009),Vector3(.016,.015,.016),"d4363e",.19,.72)
	beam(self,Vector3(.021,.239,.009),Vector3(.03,.254,.003),.0013,"694f22")
	for i in 2:
		var leaf=ball(self,Vector3(.032+.011*i,.249,.004),Vector3(.014,.003,.006),"568b3a",.22)
		leaf.rotation.z=.53-i*1.02
	var wafer=group(self,Vector3(-.034,.208,-.028))
	wafer.rotation.z=.35
	rod(wafer,Vector3.ZERO,.008,.127,"ffd586",.1)
	for i in 5:
		rod(wafer,Vector3.UP*(i*.018-.019),.0084,.009,"86552d").rotation.z=.36
	beam(self,Vector3(.021,.154,-.024),Vector3(.082,.255,-.045),.0023,"e1c090",.5)
	ball(self,Vector3(.082,.255,-.045),Vector3(.005,.009,.004),"dfbb89",.32).rotation.z=-.6
	var pick=group(self,Vector3(.058,.021,.077))
	pick.rotation=Vector3(-1.22,-.34,.3)
	# A rounded triangle with a pearl edge. Silhouette is readable at a distance.
	var path:=PackedVector2Array()
	var corners=[Vector2(-.035,.025),Vector2(.04,.026),Vector2(.002,-.044)]
	for j in 3:
		var prev:Vector2=corners[(j+2)%3]
		var curr:Vector2=corners[j]
		var nxt:Vector2=corners[(j+1)%3]
		var a:=prev.lerp(curr,.59)
		var b:=curr.lerp(nxt,.41)
		for k in 9:
			var t:=k/9.
			path.append(a.lerp(curr,t).lerp(curr.lerp(b,t),t))
	var cap:=SurfaceTool.new()
	cap.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in path.size():
		var a:=Vector3(path[i].x,path[i].y,0.)
		var b:=Vector3(path[(i+1)%path.size()].x,path[(i+1)%path.size()].y,0.)
		cap.add_vertex(Vector3.ZERO)
		cap.add_vertex(a)
		cap.add_vertex(b)
		beam(pick,a,b,.0012,"ffefb1",.68)
	cap.generate_normals()
	var shell=mesh(pick,cap.commit(),Vector3.ZERO,shade,.45,.76,.22)
	shell.material_override.cull_mode=BaseMaterial3D.CULL_DISABLED
	ball(pick,Vector3(0,-.001,.001),Vector3(.009,.007,.0015),"fff1cd",.51)
	for j in 3:
		ball(pick,Vector3((j-1)*.009,.009+(.003 if j==1 else .0),.001),Vector3(.003,.004,.0015),"fff1cd",.51)
	batch(self)
	glint=ball(self,Vector3(-.045,.174,.031),Vector3(.003,.003,.003),"ffebbf",2.7)
	for j in 2:
		var ray=box(glint,Vector3.ZERO,Vector3(.33,4.2-.8*j,.24),"ffebbd",false,1.87)
		ray.rotation.z=j*PI*.5

func _process(dt):
	clock+=dt
	if not is_instance_valid(glint):return
	var t:=pow(maxf(.0,sin(clock*1.83)),17.)
	glint.scale=Vector3.ONE*(.0016+t*.009)
	glint.rotation.z=clock*.44
