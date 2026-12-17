extends RefCounted
# Split only this copy of Minuit's silver service. Keep the existing UVs,
# normals, tableware, garnishes and pigments. Each glass pivots at its foot.
const FEET:=[Vector3(-.104,.012,-.038),Vector3(.0,.012,.046),Vector3(.104,.012,-.038)]
var stems:Array[MeshInstance3D]=[]
var parts:=PackedInt32Array()

func arrange(plate:MeshInstance3D):
	var source:=plate.mesh
	var meshes:=[ArrayMesh.new(),ArrayMesh.new(),ArrayMesh.new(),ArrayMesh.new()]
	for s in source.get_surface_count():
		var surfaces:=source.surface_get_arrays(s)
		var points:PackedVector3Array=surfaces[Mesh.ARRAY_VERTEX]
		var indices:PackedInt32Array=surfaces[Mesh.ARRAY_INDEX]
		var stacked:=[PackedInt32Array(),PackedInt32Array(),PackedInt32Array(),PackedInt32Array()]
		var top:=.0
		for vertex in points:top=maxf(top,vertex.y)
		if top<.117:
			stacked[0]=indices
		else:
			for k in range(0,indices.size(),3):
				var a:=points[indices[k]]
				var b:=points[indices[k+1]]
				var c:=points[indices[k+2]]
				var group:=0
				if minf(a.y,minf(b.y,c.y))>.0108:
					var center:=(a+b+c)/3.
					for j in 3:
						var d:Vector3=center-FEET[j]
						if d.x*d.x+d.z*d.z<.00267:
							group=j+1
							break
				stacked[group].append(indices[k])
				stacked[group].append(indices[k+1])
				stacked[group].append(indices[k+2])
		for j in 4:
			if stacked[j].is_empty():continue
			surfaces[Mesh.ARRAY_INDEX]=stacked[j]
			var item:ArrayMesh=meshes[j]
			item.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,surfaces)
			item.surface_set_material(item.get_surface_count()-1,plate.get_active_material(s))
	plate.mesh=meshes[0]
	for j in 3:
		var cup:=MeshInstance3D.new()
		plate.add_child(cup)
		cup.name="Coupes"+str(j)
		cup.mesh=meshes[j+1]
		stems.append(cup)
		parts.append(cup.mesh.get_surface_count())
	if parts!=PackedInt32Array([3,3,3]):push_error("Silver service: unexpected cup sections "+str(parts))

func tip(rise:float,arc:float,turn:float,success:bool):
	for j in 3:
		var d:=float(j)-1.
		var left:=smoothstep(.0,.49,rise-.054*j)
		var settle:=1.-smoothstep(.39+.054*j,.71+.048*j,turn)
		var wave:=left*settle
		var toss:=sin(arc*PI)*wave
		var wrist:=sin(clampf((turn-.31-.063*j)*3.7,.0,1.)*PI) if success else .0
		var weight:=.044*wave+.015*toss
		var angle:=(.247+.119*d)*wave-.105*wrist
		var tilt:=Basis.from_euler(Vector3(-.134*toss,0,d*angle+.136*wave))
		var foot:Vector3=FEET[j]
		var hop:=Vector3(d*.025*wave,weight+.056*wrist,-.011*toss)
		stems[j].transform=Transform3D(tilt,foot-tilt*foot+hop)
