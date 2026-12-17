extends RefCounted
# Track length, tangent and launch speed all come from the same physical stroke.
# World XY coordinates in metres. Integrate impact times separately from render rate.
const START=Vector2(-2.786,1.018)
const SHEET=Vector2(-1.178,-.592)
const PACE:=5.92
const GRAVITY:=10.736
var sail:=false
var points:PackedVector2Array
var dist:PackedFloat32Array
var travel:float
var span:float
var flight:Vector2
var endpoint:Vector2
var stop:Vector2
var duration:=.0
var result:=""
var left:=false
var start:Vector2
var low:Vector2
var high:Vector2
var max_y:=.0
var input_amount:=0.
func start_at(cloth:bool):
	sail=cloth
	start=SHEET if sail else START
	low=Vector2(-1.333,-1.342) if sail else Vector2(-4.152,.182)
	high=Vector2(1.336,1.355) if sail else Vector2(1.813,3.026)
	span=3.431 if sail else 5.027
	points=PackedVector2Array([start])
	dist=PackedFloat32Array([.0])
	travel=.0
	max_y=start.y
	input_amount=0.
	result=""
	left=false
func add(v:Vector2)->bool:
	if travel>=span:return false
	var a=points[-1]
	var q:Vector2=(a+v).clamp(low,high)
	var n:float=a.distance_to(q)
	if n<.002:return false
	var reach=minf(n,span-travel)
	q=a.lerp(q,reach/n)
	if points.size()>=3 and points[-2].distance_to(a)<.031 and (q-a).normalized().dot((a-points[-2]).normalized())>.92:
		points.resize(points.size()-1)
		dist.resize(dist.size()-1)
		travel=dist[-1]
		reach=points[-1].distance_to(q)
	input_amount+=v.length()
	travel+=reach
	points.append(q)
	dist.append(travel)
	max_y=maxf(max_y,q.y)
	return true
# For two taps the anchored end is the mechanism's chalk mark. Retargeting
# a preview must never spend distance on mouse jitter or intermediate bends.
func link(to:Vector2)->bool:
	var end=to.clamp(low,high)
	var from=start
	var d=from.distance_to(end)
	if d>.0001:end=from.lerp(end,minf(1.,span*.991/d))
	var previous=points[-1]
	if previous.distance_to(end)<.001:return false
	start_at(sail)
	if d<.002:return true
	var rise=minf(.136,from.distance_to(end)*.045)
	for i in range(1,33):
		var u=float(i)/32.
		# Zero endpoint derivatives preserve the player's chosen launch angle.
		var aim=from.lerp(end,u)+Vector2(0.,rise*pow(sin(PI*minf(1.,u/.79)),2.))
		add(aim-points[-1])
	return true

func sample(s:float)->Vector2:
	if s<=.0:return start+Vector2.RIGHT*s
	if s>=travel:return points[-1]
	var lo=1
	var hi=dist.size()-1
	while hi>lo:
		var mid:int=(lo+hi)>>1
		if dist[mid]<s:lo=mid+1
		else:hi=mid
	var i:int=lo
	return points[i-1].lerp(points[i],(s-dist[i-1])/maxf(.00001,dist[i]-dist[i-1]))
func curve(t:float)->Vector2:
	return endpoint+flight*t-Vector2(0.,.5*GRAVITY*t*t)
func tangent():
	var d=points[-1]-sample(travel-(.27 if not sail else .232))
	if d.length()<.048:d=points[-1]-sample(travel-.55)
	return d.normalized()
func compute()->String:
	result=""
	if travel<(.41 if sail else .26):return result
	endpoint=points[-1]
	var tip:Vector2=tangent()
	left=tip.x<-.106 or endpoint.x<start.x-.124
	if sail:
		var upward:float=max_y-start.y
		var reach:float=endpoint.x-start.x
		if reach<.85 or tip.x<-.05 or endpoint.y<-1.08 or travel<.75:
			result="stall"
		elif upward>1.15 or (tip.y>.62 and endpoint.y>.22):
			result="gantry"
		else:
			result="sky"
		return result
	var speed=PACE*clampf(.977-.0078*(travel-absf(endpoint.x-start.x)),.891,1.)
	var vy=clampf(tip.y/maxf(.43,absf(tip.x)),-1.113,1.194)*speed
	# A sprung roller under the rail kicks up to its physical travel stop.
	vy=minf(vy,sqrt(maxf(.0,2.*GRAVITY*(3.108-endpoint.y))))
	flight=Vector2(-speed if left else speed,vy)
	var last:=endpoint
	for j in range(1,441):
		duration=j/240.
		var p=curve(duration)
		var x=p.x
		var y=p.y
		if left and (x< -2.92 or duration>.466):result="reverse"
		elif x>2.312 and x<3.139 and y>=2.011 and y<3.286:result="bell"
		elif x>1.916 and x<3.261 and y<=.347 and last.y>.279:result="catch"
		elif x>2.971 and x<3.287 and y>.281 and y<.797:result="catch"
		elif x>5.373 or y<=-1.073:result="splash"
		stop=p
		last=p
		if not result.is_empty():break
	if result.is_empty():result="splash"
	return result
func arrive(i:int)->float:
	return (.317+i*.507+travel)/PACE+duration
func pose(t:float,i:int)->Vector3:
	var dist_now=t*PACE-(.317+i*.507)
	if dist_now<=travel:
		var at=sample(dist_now)
		var dir=sample(minf(travel,dist_now+.039))-sample(dist_now-.051)
		return Vector3(at.x,at.y,atan2(dir.y,dir.x))
	var sec=(dist_now-travel)/PACE
	var a=curve(minf(duration,sec))
	return Vector3(a.x,a.y,atan2(flight.y-GRAVITY*sec,flight.x))
