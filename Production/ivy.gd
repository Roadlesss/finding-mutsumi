extends Node3D
# Individual folded leaves, arranged in overlapping strands on opposite sides of the panes.
var rng:=RandomNumberGenerator.new()
const DARK:=["164449","155353","185451","246855","346c51","1d564e"]
const LIGHT:=["43895d","509262","a2b967","6c9d50","6ca565","478054","4c8263"]
var s:=SurfaceTool.new()
func vertex(point:Vector3,tint:Color,uv:Vector2):
	s.set_color(tint)
	s.set_uv(uv)
	s.add_vertex(point)
func leaf(a:Vector3,side:int,r:float,angle:float,highlight:bool):
	if side<0 and a.z>10.29 and a.z<15.4:return
	if side<0 and a.z>36.12 and a.z<38.38 and a.y>2.86 and a.y<4.76:a.x-=1.25
	var y:=Vector3(-side*.11,-cos(angle),sin(angle))*r
	var x:=Vector3(0,sin(angle),cos(angle))*r
	var k:=Vector3(-side*r*.145,0,0)
	var core:=a+y*.44+k
	var ink:=Color((LIGHT if highlight else DARK)[rng.randi_range(0,6 if highlight else 5)]).srgb_to_linear()
	var pts:=[Vector2(0,0),Vector2(.39,-.13),Vector2(.62,.18),Vector2(.46,.32),Vector2(.64,.62),Vector2(.32,.57),Vector2(.0,1.08),Vector2(-.35,.66),Vector2(-.62,.69),Vector2(-.45,.36),Vector2(-.63,.22),Vector2(-.32,-.07)]
	for i in pts.size():
		var v:Vector2=pts[i]
		var u:Vector2=pts[(i+1)%pts.size()]
		var c:=ink*(.86+.11*cos(i*1.44))
		vertex(core,c,Vector2(0,.44))
		vertex(a+x*v.x+y*v.y,c,v)
		vertex(a+x*u.x+y*u.y,c,u)
func setup():
	rng.seed=12
	for side in [-1,1]:
		for hall in [true,false]:
			var h:=0. if hall else 1.8
			var at:float=-33. if hall else 9.
			var end:= -3. if hall else 46.
			s=SurfaceTool.new()
			s.begin(Mesh.PRIMITIVE_TRIANGLES)
			while at<end:
				var reach:=clampf(.44+.4*cos(at*1.15)+.24*sin(at*2.56)+.19*cos(at*5.3),.07,1.)
				var span:=rng.randf_range(.335,.715)
				for j in range(1+roundi(10*reach)):
					var z:=at+sin(j+side*1.6)*.13
					var a:=Vector3((4.29+rng.randf_range(-.11,.16))*side,h+3.82-j*.253,z)
					leaf(a,side,span*rng.randf_range(.76,1.24),rng.randf_range(-.89,.89),j<2 or rng.randf()<.25)
				for j in range(roundi((1.-reach)*4)+1):
					var a:=Vector3((4.32+rng.randf_range(-.14,.18))*side,h+1.11+j*.184,at)
					leaf(a,side,rng.randf_range(.28,.55),rng.randf_range(-.82,.82)+PI,rng.randf()<.47)
				at+=rng.randf_range(.27,.48)
			var vines:=MeshInstance3D.new()
			vines.mesh=s.commit()
			add_child(vines)
			var shade:=ShaderMaterial.new()
			shade.shader=load("res://ivy.gdshader")
			shade.set_shader_parameter("phase",float(side*8))
			vines.material_override=shade
