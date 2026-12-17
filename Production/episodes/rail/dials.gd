extends RefCounted
const T=preload("res://episodes/rail/tickets.gd")
# Station enamel. Triangular punch = impact, scallop = buffer, loop = feed.
# Outlines, symbols and tines keep cues readable without relying on hue.
const S=preload("res://episodes/rail/signal.gd")
const TINT=[Color("ff8b77"),Color("73e7cf"),Color("ffe098")]
const DARK=Color("11273a")
const BRASS=Color("bfa05f")
const WARM=Color("fff2ce")
const SLATE=Color("385769")
const CLIP=Color("6a8aaa")

static func seal(u,p:Vector2,kind:int,rad:float,flash:=false,dim:=false):
	var tone:Color=SLATE if dim else TINT[kind]
	var ink:Color=CLIP if dim else DARK
	if flash:
		u.draw_circle(p,rad*1.29,DARK,true,-1,true)
		u.draw_arc(p,rad*1.19,0,TAU,32,WARM,rad*.12,true)
	u.draw_circle(p,rad*1.06,DARK,true,-1,true)
	u.draw_circle(p,rad*.92,tone,true,-1,true)
	var points:=PackedVector2Array()
	match kind:
		S.HIT:
			for v in [Vector2(.03,-.71),Vector2(-.59,.07),Vector2(-.09,.02),Vector2(-.26,.71),Vector2(.63,-.17),Vector2(.12,-.13)]:
				points.append(p+v*rad)
			u.draw_colored_polygon(points,ink)
		S.GUARD:
			for v in [Vector2(-.58,-.48),Vector2(0,-.67),Vector2(.58,-.48),Vector2(.50,.21),Vector2(0,.68),Vector2(-.50,.21)]:
				points.append(p+v*rad)
			u.draw_colored_polygon(points,ink)
			u.draw_line(p+Vector2(0,-.40)*rad,p+Vector2(0,.37)*rad,tone,rad*.14,true)
		S.FEED:
			u.draw_arc(p,.54*rad,-.25,5.10,30,ink,rad*.25,true)
			for v in [Vector2(-.06,-.79),Vector2(.59,-.46),Vector2(-.02,-.14)]:
				points.append(p+v*rad)
			u.draw_colored_polygon(points,ink)
			u.draw_circle(p,rad*.19,ink,true,-1,true)

static func stamp(u,p:Vector2,token:int,scale:=1.,active:=false,dim:=false):
	var c:Color=TINT[token%10] if not dim else SLATE
	var seq:=PackedVector2Array()
	for k in 8:seq.append(p+Vector2.from_angle((k+.5)*TAU/8.)*(26.*scale))
	u.draw_colored_polygon(seq,DARK)
	seq.append(seq[0])
	u.draw_polyline(seq,WARM if active else BRASS if not dim else CLIP,2*scale,true)
	seal(u,p,token%10,15.5*scale,false,dim)
	var tier:=int(token/10.)
	for i in tier:
		var x:float=(i-(tier-1)*.5)*.42
		var v:=Vector2(sin(x),cos(x))
		u.draw_line(p+v*(18.2*scale),p+v*(22.8*scale),c,3*scale,true)

