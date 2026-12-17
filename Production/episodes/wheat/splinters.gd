extends RefCounted

# The camera flies past freestanding facets. Their clocks follow the same
# progress as the mileposts, so a retry restores the same composition.
const PRISM=preload("splinters.gdshader")
const HALO=preload("aureole.gdshader")
var pieces:=[]
var root:Node3D
var rng:=RandomNumberGenerator.new()

func _fragment(style:int)->ArrayMesh:
	var glass:=SurfaceTool.new()
	glass.begin(Mesh.PRIMITIVE_TRIANGLES)
	var ring:=PackedVector2Array()
	if style in [1,7]:ring=PackedVector2Array([Vector2(.0,.076),Vector2(1.,.0),Vector2(1.,.833),Vector2(.0,1.)])
	else:
		var sides:=rng.randi_range(4,7)
		for i in sides:
			var arc:=(i+rng.randf_range(-.202,.202))*TAU/float(sides)
			ring.append(Vector2(cos(arc),sin(arc))*rng.randf_range(.31,.571)+Vector2.ONE*.5)
	for i in ring.size():
		for p:Vector2 in [ring[i],ring[(i+1)%ring.size()],Vector2(.5,.5)]:
			var center:=p==Vector2(.5,.5)
			glass.set_uv(p)
			glass.set_color(Color(1. if center else 0.,0.,0.))
			glass.add_vertex(Vector3(p.x-.5,.5-p.y,.038 if center else .0))
	glass.generate_normals()
	return glass.commit()

func install(parent:Node3D):
	root=Node3D.new()
	parent.add_child(root)
	rng.seed=99174237
	var rose:=Image.new()
	if rose.load_png_from_buffer(FileAccess.get_file_as_bytes("res://episodes/gala/palace/Vesper.png"))!=OK:return
	rose.generate_mipmaps()
	var tracery:=ImageTexture.create_from_image(rose)
	for i in 56:
		var style:int=[5,2,4,1,6,3][(i*5+i/10)%6]
		if style==1 and i>9 and i%3==2:style=7
		var pane:=MeshInstance3D.new()
		root.add_child(pane)
		pane.mesh=_fragment(style)
		pane.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var mat:=ShaderMaterial.new()
		mat.shader=PRISM
		mat.set_shader_parameter("motif",style)
		if style==5:mat.set_shader_parameter("rose",tracery)
		mat.set_shader_parameter("seed",i*.893)
		var aura:=ShaderMaterial.new()
		aura.shader=HALO
		aura.set_shader_parameter("seed",i*.893)
		mat.next_pass=aura
		pane.material_override=mat
		var sz:=rng.randf_range(.31,1.42) if i%4==0 else rng.randf_range(.082,.61)
		if i<6:sz=[1.044,.317,.641,.971,.452,.616][i]
		pane.scale=Vector3(sz*(.474 if style==1 else rng.randf_range(.537,1.01)),sz*1.18,sz)
		var seed0:=Vector3(rng.randf_range(.0,.65),rng.randf_range(.28,3.27),i*.661+1.4)
		if i<6:seed0=Vector3(.0,[1.353,.729,.271,1.521,2.064,1.041][i],[.117,-.195,.17,.023,1.33,2.57][i])
		pieces.append([pane,mat,seed0,rng.randf_range(-.54,.54)])

func stream(game):
	if not root:return
	var d:float=game.run_d
	root.visible=not game.driving and not game.assembled and not game.engaged
	if not root.visible:return
	var sky:=smoothstep(-8.4,-2.25,d)*(1.-smoothstep(2280.,2354.,d))
	var start:=1.-smoothstep(2.,11.,d)
	var advance:float=game.age*(.108 if game.steady else .51)
	for i in pieces.size():
		var item:Array=pieces[i]
		var n:MeshInstance3D=item[0]
		var q:Vector3=item[2]
		var flow:=fposmod(q.z-d*.633+3.73,32.)-3.73
		var beat:=advance+q.z*.43
		var twirl:=sin(beat+q.y*1.5)
		var side:=1. if i%2==1 else -1.
		var pos_x:=5.276+q.x*4.713+.112*flow+.41*twirl
		var pos_y:=q.y+1.247+.718*cos(beat*.74+i)
		pos_x=lerpf(pos_x,1.629+q.x*3.857+flow*.261+.171*twirl,start)
		pos_y=lerpf(pos_y,q.y+.206*twirl,start)
		if i<6 and start>0.:
			var left:float=[1.437,1.076,1.164,1.359,1.285,2.014][i]
			pos_x=lerpf(pos_x,left+.166*flow+.112*twirl,start)
		n.position=Vector3(side*pos_x,pos_y,-flow)
		n.rotation=Vector3(.32*twirl,.524*cos(beat*1.019),item[3]+.374*twirl)
		var power:=sky*smoothstep(-3.71,-1.847,flow)*(1.-smoothstep(12.,26.,flow))
		n.visible=power>.001
		if n.visible:
			item[1].set_shader_parameter("flight",power)
			item[1].next_pass.set_shader_parameter("flight",power)

