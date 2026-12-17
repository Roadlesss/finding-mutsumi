extends Node3D
# Rectilinear navigation, cut directly from the installed school collision set.
# Shared edge coordinates give the two walkers the same continuous portals.
const H:=1.80
const CHANNEL:=1<<8
const RADIUS:=.366
const ROOMS:=[Rect2(-33.78,-4.287,21.207,31.714),Rect2(-13.36,11.36,10.914,2.916),Rect2(-3.67,9.987,7.34,95.22),Rect2(3.35,17.1,6.683,7.28),Rect2(-10.01,20.728,6.73,11.38),Rect2(-11.24,20.728,2.16,11.277),Rect2(9.673,18.212,6.276,1.108),Rect2(9.673,22.305,6.276,1.079),Rect2(15.859,17.228,2.417,7.028)]
var school
var g
var region:NavigationRegion3D
var mesh0:NavigationMesh
var blocked:Array[Rect2]=[]
var requests:=0
var graphRID:RID
var rays:=0
var max_depth:=0
var in_tree:=false
var built:=false
var no_path:=0
var valid:=false

func install(s):
	school=s
	g=school.game
	region=NavigationRegion3D.new()
	region.name="AfterHoursNavigation"
	region.navigation_layers=CHANNEL
	region.use_edge_connections=false
	add_child(region)
	graphRID=get_world_3d().navigation_map
	mesh0=NavigationMesh.new()
	mesh0.agent_radius=RADIUS
	mesh0.agent_height=2.08
	_refresh()

func _refresh():
	var xs:=[10.673,15.409,1.268,2.21,3.24]
	var zs:=[76.288,81.024,91.088,95.824]
	blocked.clear()
	# Disjoint floor intervals leave a continuous portal at each landing.
	# The gallery has a sealed underside, never a competing floor.
	blocked.append(Rect2(1.268,76.288,.942,19.536))
	blocked.append(Rect2(3.24,76.288,.91,19.536))
	for r in ROOMS:
		xs.append(r.position.x);xs.append(r.end.x)
		zs.append(r.position.y);zs.append(r.end.y)
	for c:CollisionShape3D in school.find_children("*","CollisionShape3D",true,false):
		if not c.shape is BoxShape3D:continue
		if c.get_parent().is_in_group("escort_dynamic"):continue
		if school.garden.gate.is_ancestor_of(c) or school.steps.is_ancestor_of(c):continue
		if school.passage.is_ancestor_of(c):continue
		if school.garden.annex and school.garden.annex.has_method("excluded") and school.garden.annex.excluded(c):continue
		var sz:Vector3=c.shape.size
		var rect3:AABB=c.global_transform*AABB(-sz*.5,sz)
		var high:float=H+2.656 if rect3.position.x>15.14 else H
		if rect3.end.y<high+.176 or rect3.position.y>high+2.046:continue
		# The prefect has a wider span when its paper wings open in the
		# sprint. The classroom route stays unchanged.
		var sweep:float=c.get_parent().get_meta("prefect_margin",RADIUS)
		var footprint:=Rect2(rect3.position.x,rect3.position.z,rect3.size.x,rect3.size.z).grow(sweep)
		if footprint.position.y>106. or footprint.end.y< -5. or footprint.position.x>18.41 or footprint.end.x< -34.:continue
		var touches:=false
		for rect in ROOMS:
			if rect.intersects(footprint):
				touches=true
				break
		if not touches:continue
		blocked.append(footprint)
		xs.append(footprint.position.x);xs.append(footprint.end.x)
		zs.append(footprint.position.y);zs.append(footprint.end.y)
	var X:=_sorted(xs)
	var Z:=_sorted(zs)
	var points=PackedVector3Array()
	for z in Z:
		for x in X:points.push_back(Vector3(x,elevation(x,z),z))
	mesh0.vertices=points
	for j in range(Z.size()-1):
		for i in range(X.size()-1):
			var sample:=Vector2((X[i]+X[i+1])*.5,(Z[j]+Z[j+1])*.5)
			if not clear(sample):continue
			var id:int=j*X.size()+i
			mesh0.add_polygon(PackedInt32Array([id,id+1,id+X.size()+1,id+X.size()]))
	region.navigation_mesh=mesh0
	built=true
	if g.host and g.host.automated:print("SCHOOL_NAV ",mesh0.get_polygon_count()," polygons, ",blocked.size()," prop footprints")

static func elevation(x:float,z:float)->float:
	if x>10.673 and z>=16.737 and z<=24.766:
		return H+2.656*clampf((x-10.673)/4.736,.0,1.)
	if x>1.68 and z>76.288 and z<95.824:
		return H+2.656*clampf(minf(z-76.288,95.824-z)/4.736,.0,1.)
	return H

static func floor_at(p:Vector3)->Vector3:
	return Vector3(p.x,elevation(p.x,p.z),p.z)

func _sorted(a:Array)->PackedFloat32Array:
	a.sort()
	var out:=PackedFloat32Array()
	for x in a:
		if out.is_empty() or absf(x-out[-1])>=.038:out.push_back(x)
	return out

func clear(p:Vector2)->bool:
	var inside:=false
	for zone in ROOMS:
		if zone.has_point(p):
			inside=true;break
	if not inside:return false
	for obstacle in blocked:
		if obstacle.has_point(p):return false
	return true

func synced()->bool:
	if valid:return true
	if not built or NavigationServer3D.map_get_iteration_id(graphRID)<=0:return false
	valid=NavigationServer3D.map_get_closest_point_owner(graphRID,Vector3(0,H,12.87))==region.get_rid()
	return valid

func path(start:Vector3,target:Vector3)->PackedVector3Array:
	if not synced():return PackedVector3Array()
	requests+=1
	start=floor_at(start)
	target=floor_at(target)
	var result:=NavigationServer3D.map_get_path(graphRID,start,target,true,CHANNEL)
	if result.is_empty():no_path+=1
	# Reject the redundant collinear seam crossings returned by 4.8's fine mesh.
	var bends:=PackedVector3Array()
	for step in result:
		step=floor_at(step)
		if not bends.is_empty() and step.distance_to(bends[-1])<.012:continue
		if bends.size()>1 and bends[-2].direction_to(bends[-1]).dot(bends[-1].direction_to(step))>.999995:
			bends[-1]=step
		else:bends.push_back(step)
	max_depth=maxi(max_depth,bends.size())
	return bends

func unobstructed(start:Vector3,destination:Vector3)->bool:
	rays+=1
	var omit:Array[RID]=[g.player.get_rid()]
	if school.company and school.company.support:omit.append(school.company.support.get_rid())
	var ray:=PhysicsRayQueryParameters3D.create(start,destination,1,omit)
	return get_world_3d().direct_space_state.intersect_ray(ray).is_empty()

