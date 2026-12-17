extends "res://prologue/atelier.gd"
const April=preload("res://prologue/joinery.gd")
const Campus=preload("res://prologue/campus/pigment.gd")
const BANK=preload("res://prologue/campus/mist_bank.gdshader")
const HALO=preload("res://prologue/campus/clock_flare.gdshader")
const HANDS=Vector3(50.382,8.817,-42.528)
const LOOKOUT=Vector3(9.047,1.44,-52.632)
const MAGNIFY=1.868
const RAIL_H=1.44
const TINT="metal/d29d47"
var face:Node3D
var arm:=false
var sparkle:ShaderMaterial
var heading:=.0

func fit(court,base:Node3D,watch:Node3D):
	g=court.g
	face=watch
	var sight=Vector2(LOOKOUT.x-HANDS.x,LOOKOUT.z-HANDS.z)
	heading=atan2(sight.x,sight.y)
	base.position=HANDS-Vector3.UP*19.*MAGNIFY
	base.rotation.y=heading
	base.scale=Vector3.ONE*MAGNIFY
	# This narrow spur occupies one real break between terminal pilasters.
	# The roof below remains sealed while the lens bridge is lowered.
	var foot=group(self,Vector3(6.851,RAIL_H,-52.879),"BellCrossing")
	var top=bezel(foot,Vector3(0,-.144,0),Vector3(5.751,.288,2.979),.059,"oak/cea17b")
	top.material_override=Campus.varnish("strips","e6cfaa")
	wall(foot,Vector3(.012,-.177,0),Vector3(5.737,.354,2.98))
	bezel(foot,Vector3(0,-.374,0),Vector3(5.713,.177,2.836),.058,"metal/468f88")
	for d in [-1.,1.]:
		for k in 4:
			var rail=April.put(foot,"Handrail",Vector3((k-1.5)*1.433,0.,d*1.438),PI*.5)
			rail.scale.z=1.434/1.54
		wall(foot,Vector3(.0,.494,d*1.436),Vector3(5.723,.979,.116))
		bezel(foot,Vector3(.0,.004,d*1.245),Vector3(5.717,.012,.037),.004,TINT)
		bezel(foot,Vector3(.0,.007,d*1.162),Vector3(5.717,.014,.107),.006,"oak/9f5b44")
	court._rail(9.659,-54.371,-51.391,RAIL_H)
	for side in [-1.,1.]:
		var at=Vector3(9.709,RAIL_H-.11,-52.861+1.406*side)
		rod(self,at-Vector3.UP*.439,.113,.756,"metal/509491",.0,.691)
		ring(self,at-Vector3.UP*.716,.151,.031,TINT)
		beam(self,at+Vector3(-.31,-.281,0),at+Vector3(-3.67,-1.78,0),.077,"metal/339d97")
	var a=group(self,Vector3(26.019,-1.871,-47.51),"AnabaticClouds")
	a.rotation.y=heading
	for job in [[-6.48,-2.319,10.024,3.42],[.0,-4.8,.0,7.17],[6.42,-2.71,-18.123,1.34]]:
		var puff:=panel(a,Vector3(job[0],job[1],job[2]),Vector2(67.38,15.33),BANK,{"distance_bank":job[3],"wind":.211 if g.controls.prefs.reduced else 1.})
		puff.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# The warm reflection shares the face's actual axis. Close detail (the
	# four numerals, enamel and moving hands) is not drawn on the flare.
	var flare=panel(watch,Vector3(-2.564,2.513,1.247),Vector2(10.62,10.62),HALO,{"light":.59})
	sparkle=flare.material_override
	var sun=light(watch,Vector3(-1.429,1.558,1.816),"ffd490",16.7,18.73)
	sun.light_volumetric_fog_energy=.0
	sun.light_cull_mask=1
	sun.light_size=1.218
	batch(foot)

func updraft(academy):
	for j in 6:
		var side:float=1. if j%2==0 else -1.
		var start:=Vector3(11.858+1.514*j,-3.951+.331*j,-52.341+side*(2.916+.366*j))
		var end:=start+Vector3(1.713,11.51+1.567*cos(3.412*j),-side*1.348)
		academy._trail(start,end,1.378,19 if g.controls.prefs.reduced else 47)

func tick(p:Vector3):
	if p.x>6.363 and p.z> -54.381 and p.z< -51.36 and absf(p.y-1.44)<.227 and not arm:
		arm=true
		g.record("cloud:terrace")
	sparkle.set_shader_parameter("light",.117+smoothstep(-.621,6.524,p.x)*.476)
