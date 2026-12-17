extends RefCounted
# citadel.cast / Gangway, in dock coordinates. Its sloping deck consists of
# thirty straight panels. Interpolate panel ends, not the smooth curve
# between them, so the actor and the model agree even near the two lips.
const TOE:=-2.830
const HEAD:=-4.609
const LEVEL:=1.452
const MID:=-6.318
const PANELS:=30
const WALK_HALF:=.653 # .865 half tread, less a shoulder
const RAIL_HALF:=1.262 # .865 + trim + a shoulder
const DECK_HALF:=1.554
const CLEARANCE:=.218
const PARKED_LIMIT:=-4.285
# Courser extends 0.955 m including the two rims and 0.351 across the
# saddle. Mirror its path into the side berth so the gangway opens gradually.
const LENGTH_CLEAR:=.955+CLEARANCE
const SIDE_CLEAR:=.351+CLEARANCE

static func around_bike(from:Vector3,wish:Vector3,center:Vector3)->Vector3:
	if from.x>=TOE or absf(from.z-MID)>WALK_HALF+.001:return wish
	var p:=wish
	if absf(p.x-center.x)<LENGTH_CLEAR and p.z<center.z+SIDE_CLEAR:
		if from.x>=center.x+LENGTH_CLEAR:p.x=center.x+LENGTH_CLEAR
		elif from.x<=center.x-LENGTH_CLEAR:p.x=center.x-LENGTH_CLEAR
		else:p.z=center.z+SIDE_CLEAR
	return p

static func elevation(x:float)->float:
	var t:=clampf((x-TOE)/(HEAD-TOE),0.,1.)*PANELS
	var f:=floorf(t)
	var a:=smoothstep(0.,float(PANELS),f)
	var b:=smoothstep(0.,float(PANELS),f+1.)
	return LEVEL*lerpf(a,b,t-f)

# A walker enters from the foot or slides along a side. Resolve just the
# obstructed component; don't project a person beside the deck onto its top.
static func follow(from:Vector3,wish:Vector3,parked:bool)->Vector3:
	var next:=wish
	next.y=0.
	if next.x>=TOE:return next
	var lane:=absf(from.z-MID)
	var dz:=absf(next.z-MID)
	var aboard:=lane<=WALK_HALF+.001 if from.x<TOE else dz<=WALK_HALF
	if aboard:
		next.z=clampf(next.z,MID-WALK_HALF,MID+WALK_HALF)
		if parked:next.x=maxf(PARKED_LIMIT,next.x)
		next.y=elevation(next.x)
	elif from.x>=TOE and dz<RAIL_HALF:
		next.x=TOE
	else:
		if from.x>=HEAD+CLEARANCE and next.x<HEAD+CLEARANCE and dz<DECK_HALF:
			next.x=HEAD+CLEARANCE
		var keep:=DECK_HALF if next.x<HEAD+CLEARANCE else RAIL_HALF
		if dz<keep:
			next.z=MID+keep*signf(from.z-MID)
	return next
