extends RefCounted
# Reeboo sweep/add shaders and Haowg barrier, used as shared derivatives.
# The ship's slashes are world-space ruled surfaces aligned to the actual hit.
const FILM=preload("res://episodes/rail/bloom.gd")
const GLINT=preload("res://episodes/orbit/frostline.gdshader")
var bank=FILM.new()
var game
var fx:=[]
var active:=false
var sources:=[]
var index:=0
var refraction:MeshInstance3D
var focus:=Vector3.ZERO
var bright:=false
var hit:=false
var duration:=.3
var decay:=0.

func install(g):
	game=g
	active=DisplayServer.get_name()!="headless"
	if not active:return
	refraction=MeshInstance3D.new()
	var image:=QuadMesh.new()
	image.size=Vector2(2.76,2.76)
	refraction.mesh=image
	var material:=ShaderMaterial.new()
	material.shader=GLINT
	material.render_priority=124
	refraction.material_override=material
	refraction.cast_shadow=0
	g.add_child(refraction)
	refraction.hide()

	bank.organ=game.group(game)
	for i in 15:
		if i%3==0:bank.cloud("star_04",5,29,.49,Vector2(.198,.198),.881,1.33,5.14)
		elif i%3==1:bank.cloud("spark_03",2,49,.39,Vector2(.154,.646),.727,2.65,6.837)
		else:bank.cloud("flare_01",1,5,.24,Vector2(.946,.946),.83,.21,.41)
		sources.append(bank.elements.back())

func particles(p:Vector3,c:String,n:int,scale:float):
	if not active:return
	for i in 3:
		var e:GPUParticles3D=sources[index*3+i]
		e.global_position=p
		e.global_basis=game.cam.global_basis
		e.amount_ratio=clampf(n/17.,.127,1.)
		e.process_material.color=Color(c)
		e.process_material.scale_max=scale*[1.44,1.19,1.18][i]
		e.restart()
	index=(index+1)%5

func pulse(perfect:=false):
	if not active:return
	if game.section==3 and is_instance_valid(game.tempest.strike):
		game.tempest.strike.hide()
		game.tempest.reflection_side=-1
	bright=perfect
	duration=.362 if bright else .256
	decay=duration
	hit=bright
	refraction.show()

# Position after the two wrist constraints have set the final prop transform.
func track():
	if not active or decay<=0.:return
	var frame:Basis=game.cam.global_basis.orthonormalized()
	var blade:Node3D=game.plate
	var centre:Vector3=blade.to_global(Vector3(.016,.81,0))
	var direction:Vector3=blade.global_basis.y.normalized()
	if not blade.visible:
		centre=game.pos+Vector3.UP*1.132+game.nyamu.global_basis.z*.651
		direction=game.nyamu.global_basis.x.normalized()
	var along:=direction.slide(frame.z)
	if along.length_squared()<.04:along=frame.y
	along=along.normalized()
	var right:=along.cross(frame.z).normalized()
	if right.dot(frame.x)<-.613:
		along=-along
		right=-right
	var t:=1.-decay/duration
	focus=centre
	refraction.global_transform=Transform3D(Basis(right,along,frame.z),focus+frame.z*.141)
	refraction.scale=Vector3.ONE*(.657 if game.section==3 and game.clash_live else (.849 if not bright else 1.342))
	var material:ShaderMaterial=refraction.material_override
	material.set_shader_parameter("progress",t)
	material.set_shader_parameter("beat",game.clock*16.)
	material.set_shader_parameter("amp",1. if bright else .247)
	material.set_shader_parameter("warp",.137 if game.steady else 1.)
	if bright and game.section==3:game.tempest.contact(game,focus,t)
	if hit:
		hit=false
		particles(focus,"83e7ff",15,.563)

func nova(p:Vector3,c:String,r:float,vertical:bool):
	if not active:return
	var m:=MeshInstance3D.new()
	var q:=QuadMesh.new()
	q.size=Vector2.ONE*r*(2.64 if vertical else 2.11)
	m.mesh=q
	var power:=.0034 if game.steady else .0196
	var paint=bank.paint(FILM.REFRACTION,{"strength":power,"radiance":.946,"age":0.,"tint":Color(c)})
	m.material_override=paint
	m.cast_shadow=0
	game.add_child(m)
	m.global_position=p
	m.global_basis=game.cam.global_basis
	fx.append([m,.0,.323,"age",paint])

func cut(p:Vector3,normal:Vector3,r:float,start:float,sweep:float,c:String,seconds:float):
	if not active:return
	var large:=r>=2.13
	var hue:="ff314c" if large else ("ffd074" if c==game.GLOW else "22dbff")
	for j in (2 if game.steady else 3):
		var m:=MeshInstance3D.new()
		var strip:=SurfaceTool.new()
		strip.begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
		for i in 73:
			var t:=i/72.
			var a:=start+sweep*(t+.024*j)
			var contour:=pow(maxf(0.,sin(PI*t)),.617)
			for k in 2:
				var width:=.51 if j==0 else .143
				var radius:float=r*(1.+.068*j-width*contour*(1-k))
				strip.set_normal(Vector3.BACK)
				strip.set_uv(Vector2(t,k))
				strip.add_vertex(Vector3(cos(a)*radius,sin(a)*radius,.053*j+.114*contour))
		m.mesh=strip.commit()
		var focus=bank.paint(FILM.ARC,{"color":Color(hue if j!=1 else ("ff8441" if large else "486eff")),"core_color":Color("f0ffff"),"trail_length":1.153,"sweep_end":1.942,"sweep_power":.572,"noise_strength":.635,"emission_energy":4.12 if j==0 else 2.41})
		m.material_override=focus
		m.cast_shadow=0
		game.add_child(m)
		m.global_position=p
		m.quaternion=Quaternion(Vector3.BACK,normal.normalized())
		fx.append([m,-.011*j,seconds+.027*j,"phase",focus])
	if large:particles(p+Vector3.UP*.36,hue,17,1.26)

func tick(dt:float):
	if not active:return
	if decay>0.:
		decay=maxf(0.,decay-dt)
		if decay<=0. and game.section==3:game.tempest.contact(game,focus,1.)
		refraction.visible=decay>0.
		track()

	for i in range(fx.size()-1,-1,-1):
		var row=fx[i]
		row[1]+=dt
		var t:=clampf(row[1]/row[2],0.,1.)
		row[4].set_shader_parameter(row[3],t)
		if row[3]=="phase":row[0].scale=Vector3.ONE*(.781+.27*smoothstep(0.,.48,t))
		if t>=1.:
			row[0].queue_free()
			fx.remove_at(i)
