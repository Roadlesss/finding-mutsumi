extends RefCounted
# Carpet corridor. All positions are room-local, with at least a shoulder
# radius between the route and either the vanity or the rehearsal screen.
const ENTRY:=Vector3(.12,0.,-7.93)
const LANDING:=Vector3(0.,.012,-6.515)
var points:=PackedVector3Array()
var distances:=PackedFloat32Array()
var length:=0.
var landing_at:=0.
var destination:=Vector3.ZERO

func _lane(z:float,side:float,finish:Vector3)->Vector3:
	var x:=lerpf(.0,side,smoothstep(-6.515,-5.34,z))
	# Keep left of the writing desk until its front edge has cleared.
	x=lerpf(x,finish.x,smoothstep(-4.13,finish.z,z))
	return Vector3(x,0.,z)

func plan(player:Vector3):
	points.clear()
	distances.clear()
	length=0.
	var target:=Vector3(clampf(player.x*.42+.55,.36,1.34),.0,clampf(player.z-1.57,-3.48,-1.16))
	var best_score:=INF
	var route=PackedVector3Array()
	var flat:=Vector3(player.x,0.,player.z)
	for side in [.12,-.72,.53]:
		for x in [target.x,.36,1.33]:
			for z in [target.z,-1.2,-2.76,-3.48]:
				var goal:=Vector3(x,0,z)
				var score:=goal.distance_squared_to(target)+.4*absf(side)+26.*maxf(0.,1.39-goal.distance_to(flat))
				if score>=best_score:continue
				var candidate:=PackedVector3Array([ENTRY,LANDING])
				var nearest:=INF
				for n in range(1,33):
					var spot:=_lane(lerpf(LANDING.z,z,n/32.),side,goal)
					nearest=minf(nearest,spot.distance_to(flat))
					candidate.append(spot)
				score+=16.*maxf(.0,.78-nearest)
				if score<best_score:
					best_score=score
					route=candidate
					destination=goal
	points=route
	for i in points.size():
		if i>0:length+=points[i].distance_to(points[i-1])
		distances.append(length)
	landing_at=distances[1]

func at(distance:float)->Vector3:
	if distance<=0.:return ENTRY
	if distance>=length:return destination
	var to:=maxi(1,distances.bsearch(distance))
	return points[to-1].lerp(points[to],inverse_lerp(distances[to-1],distances[to],distance))
