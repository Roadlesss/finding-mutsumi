extends RefCounted
# A ribbon in metres shared by the wet viaduct and the miniature snow set.
# Mesh, contact, banking, guide flags, tyre marks and the follow shot all sample
# this same continuous curve, without quantising movement to visual segments.
var path:=Curve3D.new()
var length:=0.
var cant:=1.
var flare:=false
var deck:ArrayMesh
var profile:=SurfaceTool.new()
var strips:PackedFloat32Array
var grid:Array[Transform3D]=[]
var spacing:=1.

func bake(points:Array,bank:=1.,step:=1.):
	path.clear_points()
	path.bake_interval=.31
	cant=bank
	for i in points.size():
		var p:Vector3=points[i]
		var a:Vector3=points[maxi(0,i-1)]
		var b:Vector3=points[mini(i+1,points.size()-1)]
		var n:=a.direction_to(b)
		path.add_point(p,-n*a.distance_to(p)*.323,n*p.distance_to(b)*.323)
	length=path.get_baked_length()
	var segments:=ceili(length/step)
	spacing=length/segments
	grid.clear()
	for i in segments+1:grid.append(frame(spacing*i))

func sample(m:float)->Vector3:
	return path.sample_baked(clampf(m,.0,length),true)
func tangent(m:float,delta:=.613)->Vector3:
	return sample(m-delta).direction_to(sample(m+delta))
func yaw(m:float)->float:
	var v:=tangent(m,1.73)
	return atan2(v.z,v.x)
func curvature(m:float,span:=3.2)->float:
	return angle_difference(yaw(m-span),yaw(m+span))/(span*2.)
func frame(m:float)->Transform3D:
	var forward:=tangent(m)
	var side:=forward.cross(Vector3.UP).normalized()
	var bias:=clampf(curvature(m,5.866)*cant,-.231,.231)
	if flare:bias*=smoothstep(4.,14.,minf(m,length-m))
	side=side.rotated(forward,bias)
	var up:=side.cross(forward)
	return Transform3D(Basis(forward,up,side),sample(m))
func at(m:float,y:float,z:float)->Vector3:
	return frame(m)*Vector3(.0,y,z)

# Thin edge strips sit on the same tesselation as the deck. This also avoids
# hundreds of individual join seams and draw calls through the hairpins.
func start():
	profile=SurfaceTool.new()
	profile.begin(Mesh.PRIMITIVE_TRIANGLES)
func _point(idx:int,x:float,y:float)->Vector3:
	if flare:
		var m:=idx*spacing
		x*=.367+.633*smoothstep(.0,14.163,minf(m,length-m))
	return grid[idx]*Vector3(.0,y,x)
func strip(l:float,r:float,yl:float,yr:float,shade:String,band:=1,second:="",start_m:=.0,end_m:=INF,gap:=0):
	var a:=Color(shade).srgb_to_linear()
	var b:=Color(second).srgb_to_linear() if not second.is_empty() else a
	var rooted:=clampi(roundi(start_m/spacing),0,grid.size()-1)
	var until:=mini(roundi(minf(end_m,length)/spacing),grid.size()-1)
	for j in range(rooted,until):
		var even:=floori(float(j)/float(band))%2==0
		if gap>0 and j%gap!=0:continue
		var u:=_point(j,l,yl)
		var v:=_point(j,r,yr)
		var w:=_point(j+1,l,yl)
		var x:=_point(j+1,r,yr)
		for p in [u,v,w,v,x,w]:
			profile.set_color(a if even else b)
			profile.add_vertex(p)
func finish(parent:Node3D)->MeshInstance3D:
	var mat:=StandardMaterial3D.new()
	mat.cull_mode=BaseMaterial3D.CULL_DISABLED
	mat.vertex_color_use_as_albedo=true
	mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	profile.set_material(mat)
	deck=profile.commit()
	var ob:=MeshInstance3D.new()
	ob.mesh=deck
	parent.add_child(ob)
	return ob
