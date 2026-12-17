extends RefCounted
# One static mesh per district. The quays, awnings, roofs, water stairs and
# underwater masonry remain true geometry as the boat passes the water line.
var p:=PackedVector3Array()
var f:=PackedVector3Array()
var dyes:=PackedColorArray()
var atlas:={}
var frame:=Transform3D.IDENTITY
var material:ShaderMaterial
func colour(id:String)->Color:
	if not atlas.has(id):atlas[id]=Color(id).srgb_to_linear()
	return atlas[id]
func _triangle(a:Vector3,b:Vector3,c:Vector3,tint:Color):
	var normal:Vector3=(c-a).cross(b-a).normalized()
	p.append(a);p.append(b);p.append(c)
	f.append(normal);f.append(normal);f.append(normal)
	dyes.append(tint);dyes.append(tint);dyes.append(tint)
func _quad(a:Vector3,b:Vector3,c:Vector3,d:Vector3,tint:Color):
	_triangle(a,b,c,tint)
	_triangle(a,c,d,tint)
func slab(point:Vector3,span:Vector3,shade:String,basis:=Basis.IDENTITY):
	var center:Vector3=frame*point
	var pose:=frame.basis*basis
	var u:=pose.x*span.x*.5
	var v:=pose.y*span.y*.5
	var w:=pose.z*span.z*.5
	var a:=center-u-v-w
	var b:=center+u-v-w
	var c:=center+u+v-w
	var d:=center-u+v-w
	var e:=center-u-v+w
	var h:=center+u-v+w
	var i:=center+u+v+w
	var j:=center-u+v+w
	var tint:=colour(shade)
	_quad(a,b,c,d,tint)
	_quad(h,e,j,i,tint)
	_quad(d,c,i,j,tint)
	_quad(a,e,h,b,tint)
	_quad(a,d,j,e,tint)
	_quad(b,h,i,c,tint)
func triangular(a:Vector3,b:Vector3,c:Vector3,shade:String):
	_triangle(frame*a,frame*b,frame*c,colour(shade))
func sheet(a:Vector3,b:Vector3,c:Vector3,d:Vector3,shade:String):
	_quad(frame*a,frame*b,frame*c,frame*d,colour(shade))
func post(center:Vector3,height:float,radius:float,finish:float,shade:String,n:=10,turn:=Basis.IDENTITY):
	var low:=frame*(center-turn.y*height*.5)
	var high:=frame*(center+turn.y*height*.5)
	var tint:=colour(shade)
	var dir:=frame.basis*turn
	for j in n:
		var a:=TAU*j/n
		var b:=TAU*(j+1)/n
		var x:Vector3=dir*Vector3(cos(a),.0,sin(a))
		var z:Vector3=dir*Vector3(cos(b),.0,sin(b))
		if radius>.0:_triangle(low,low+z*radius,low+x*radius,tint)
		if finish>.0:_triangle(high,high+x*finish,high+z*finish,tint)
		if finish>.0:_quad(low+x*radius,low+z*radius,high+z*finish,high+x*finish,tint)
		else:_triangle(low+x*radius,low+z*radius,high,tint)
func beam(a:Vector3,b:Vector3,width:float,shade:String):
	var tangent:Vector3=a.direction_to(b)
	if tangent.is_zero_approx():return
	var turn:=Basis.looking_at(-tangent,Vector3.RIGHT if absf(tangent.y)>.98 else Vector3.UP)
	slab((a+b)*.5,Vector3(width,width,a.distance_to(b)),shade,turn)
func instance(parent:Node3D,eye:ShaderMaterial)->MeshInstance3D:
	var args:=[]
	args.resize(Mesh.ARRAY_MAX)
	args[Mesh.ARRAY_VERTEX]=p
	args[Mesh.ARRAY_NORMAL]=f
	args[Mesh.ARRAY_COLOR]=dyes
	var geo:=ArrayMesh.new()
	geo.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,args)
	var ob:=MeshInstance3D.new()
	ob.mesh=geo
	ob.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	ob.material_override=eye
	parent.add_child(ob)
	p.clear()
	f.clear()
	dyes.clear()
	return ob
