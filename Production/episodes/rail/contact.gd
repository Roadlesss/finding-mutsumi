extends RefCounted
# Authored in the prop frame. A large suitcase presents its front panel
# for a beat; light accessories tumble faster on a tighter arc.
const DEVICE=["wind","fuse","spring","quilt"]
const SIZES={"table":.93,"heavy":.92,"cloth":1.13,"saddle":.79,"spring":.96,"quilt":.86,"fuse":.74}

func start(g,anchor:Vector2)->Vector3:
	var foot:=Vector2(clampf(anchor.x,260.,1340.),822.)
	return g.cam.project_position(g.hud.origin+foot*g.hud.unit,1.64)

func destination(g,aimed:bool,i:int)->Vector3:
	if aimed:return g.conductor.post_at(i)
	var p:Vector2=g.hud.origin+Vector2(819.,368.)*g.hud.unit
	return g.cam.project_position(p,2.334)

func send(g,f:Dictionary,progress:float):
	var p:=clampf(progress,.0,1.)
	var lift:=4.*p*(1.-p)
	var side:float=-1. if f.at.x<800. else 1.
	var height:=.661 if f.targeted else .474
	var slide:=.138 if g.reduced else .232
	var path:Vector3=f.start.lerp(f.end,p)+g.cam.global_basis.y*(lift*height)
	path+=g.cam.global_basis.x*(side*lift*slide)
	var roll:float=side*(-.708+.823*p+lift*.131)
	var pitch:float=.363-.725*p
	var yaw:float=-.073-.453*lift*side
	if f.prop in ["heavy","hook","glass","bash","shuttle"]:
		pitch-=1.038*p
		roll+=side*(1.37*p-.423)
	elif f.prop in ["stool","table","powder"]:
		yaw+=.63*side*p
		pitch+=.208
	elif f.prop in ["spring","pad","saddle","cover"]:
		pitch+=.791*lift
		roll+=side*.391
	else:roll-=side*(1.788*lift+2.43*p)
	var amount:float=SIZES.get(f.prop,1.)
	var size:float=amount*(.671+.327*p+.126*lift)
	var orient:Basis=g.cam.global_basis*Basis.from_euler(Vector3(pitch,yaw,roll))
	f.part.global_transform=Transform3D(orient.scaled(Vector3.ONE*size),path)
	f.part.show()
