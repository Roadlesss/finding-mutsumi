extends RefCounted
# The painted ramp is sampled by arc length. Airborne samples are
# integrated once at release so a quick tap at 30/60/144 Hz takes the
# same route, including the compression and loss at each collision.
const H:=1./240.
const PAD_X:=[1.011,1.411]
const PAD_Y:=[.498,1.117]
const CATCH:=[Vector2(2.784,2.724),Vector2(-.776,3.076)]
const CRANK:=[Vector2(2.444,.862),Vector2(.552,1.146)]
const BAFFLE_MIN:=Vector2(-1.75,2.05)
const BAFFLE_MAX:=Vector2(-.35,2.55)
var points:=PackedVector2Array()
var slopes:=PackedFloat32Array()
var contact:=-1.
var contact_pos:=Vector2.ZERO
var blocked:=false
var block_time:=-1.
var block_pos:=Vector2.ZERO
var launch:=.0
var caught:=false
var apex:=.0
var end:=.0
var last:=Vector2.ZERO
var power:=0.

func build(line,index:int,gentle:bool):
	contact=-1.
	contact_pos=Vector2.ZERO
	blocked=false
	block_time=-1.
	block_pos=Vector2.ZERO
	caught=false
	points.clear()
	slopes.clear()
	if line.travel<.12:
		last=line.start
		end=.0
		return
	var speed:=4.846
	apex=line.start.y
	launch=line.travel/speed
	var p:Vector2=line.start
	var v:Vector2=Vector2.RIGHT*speed
	var spring:=Vector2(PAD_X[index],PAD_Y[index])
	var ball:Vector2=CATCH[index]
	var snap:=(.64 if gentle else .56) if index==1 else (.584 if gentle else .493)
	var dir:float=1. if index==0 else -1.
	var bound:=.923 if gentle else .84
	var breeze:=1.
	var bounced_baffle:=false
	for i in 960:
		var t:=float(i)*H
		if t<=launch and not bounced_baffle:
			p=line.sample(speed*t)
			v=(line.sample(speed*t+.035)-line.sample(speed*t-.038)).normalized()*speed
			if index==1 and p.x>=BAFFLE_MIN.x and p.x<=BAFFLE_MAX.x and p.y>=BAFFLE_MIN.y and p.y<=BAFFLE_MAX.y:
				blocked=true
				bounced_baffle=true
				block_time=t
				block_pos=p
				v=Vector2(-absf(v.x)*.45,-absf(v.y)*.35-1.5)
		else:
			if not bounced_baffle and float(i-1)*H<=launch:
				p=line.points[-1]
				var tip:Vector2=line.tangent()
				if tip.is_zero_approx():tip=Vector2.RIGHT
				v=tip*speed
			var prev:=p
			var gravity:=Vector2(0.,-10.736)
			if contact>=0.:
				var air:Vector2=CRANK[index]
				# Finite fan jet; outside the brass duct the duck coasts.
				breeze=(1.-smoothstep(.236,.855,absf(p.x-air.x)))*(1.-smoothstep(1.24,2.244,p.y-air.y))
				gravity+=Vector2(dir*1.352,8.756)*breeze
			p+=v*H+.5*gravity*H*H
			v+=gravity*H
			if index==1 and not bounced_baffle and p.x>=BAFFLE_MIN.x and p.x<=BAFFLE_MAX.x and p.y>=BAFFLE_MIN.y and p.y<=BAFFLE_MAX.y:
				blocked=true
				bounced_baffle=true
				block_time=t
				block_pos=p
				p=prev
				v=Vector2(-v.x*.42,-absf(v.y)*.35-1.6)
			if not bounced_baffle and contact<.0 and v.y<0. and prev.y>=spring.y and p.y<=spring.y and absf(p.x-spring.x)<bound:
				contact=t
				contact_pos=Vector2(p.x,spring.y)
				p.y=spring.y
				power=clampf(.13*absf(v.y),.37,.91)
				v.y=6.16+1.358*power
				v.x=dir*(3.42+.173*absf(p.x-spring.x)+.116*absf(v.x))
			if not bounced_baffle and contact>=0. and p.distance_to(ball)<snap:
				caught=true
		points.append(p)
		apex=maxf(apex,p.y)
		slopes.append(clampf(v.angle() if v.x>=0 else atan2(-v.y,-v.x),-1.22,1.22))
		if caught or p.y<-.097 or p.y>4.124 or p.x< -3.439 or p.x>3.436:break
	last=points[-1]
	end=(points.size()-1)*H

func where(t:float)->Vector2:
	var k:=clampf(t/H,0.,points.size()-1)
	var i:=int(k)
	return points[i].lerp(points[mini(points.size()-1,i+1)],k-i)
func slope(t:float)->float:
	return slopes[clampi(roundi(t/H),0,slopes.size()-1)]
