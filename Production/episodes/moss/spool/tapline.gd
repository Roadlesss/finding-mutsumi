extends Control

# The little punch-roll is readable with the music off. All glyphs are
# resolved from the live input map, even after pausing to change a key.
const SONG:=preload("phrase.gd")
const CREAM:=Color("fff5d5")
const BRASS:=Color("e6b467")
const BASE:=Color("321a41")
const PALETTE:=[Color("196867"),Color("ad374b"),Color("5553a0")]
const SHINE:=[Color("5aefca"),Color("ffac85"),Color("c7b7ff")]
var room
var score
var face:Font
var ticket:Texture2D
var entrance:=.0
var stamp:Tween
var shine:=.0
var gap:=.0
var tile_labels:=[]
var burst_time:=.0
var past:=-1

func setup(stage):
	room=stage
	score=stage.pm
	ticket=stage.PIGMENT.sample("paper","tone")
	face=stage.host.signs.font
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	pop()

func pop():
	if stamp:stamp.kill()
	entrance=.0
	stamp=create_tween()
	stamp.tween_property(self,"entrance",1.,.213 if room.reducer else .488).set_trans(Tween.TRANS_SINE if room.reducer else Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

func _process(dt:float):
	if not is_instance_valid(room):return
	shine=fposmod(shine+dt*.342,1.)
	if past!=score.hits:
		past=score.hits
		burst_time=.27
	burst_time=maxf(.0,burst_time-dt)
	queue_redraw()

func _type(at:Vector2,msg:String,px:int,ink:Color,max_width:=143.):
	var f:=px
	while f>10 and face.get_string_size(msg,HORIZONTAL_ALIGNMENT_LEFT,-1,f).x>max_width:f-=1
	var baseline:=roundf(at.y+.5*(face.get_ascent(f)-face.get_descent(f)))
	draw_string(face,Vector2(at.x-max_width*.5,baseline),msg,HORIZONTAL_ALIGNMENT_CENTER,max_width,f,ink)

func _foil(at:Vector2,w:float,tone:Color,fill:=false):
	var strokes:=PackedVector2Array()
	var tex:=PackedVector2Array()
	for i in 40:
		var a:=TAU*float(i)/40.
		var r:=w*(.676 if i%2 else 1.)
		var dir:=Vector2(cos(a),sin(a))
		strokes.append(at+r*dir)
		tex.append(.5*Vector2.ONE+dir*.48)
	if fill:draw_polygon(strokes,PackedColorArray([tone]),tex,ticket)
	else:draw_colored_polygon(strokes,tone)

func _star(at:Vector2,r:float,gel:Color,points:=5,angle:=.0):
	# The last fraction of a beat can quantise multiple tips onto one pixel.
	if r<.36 or points<3:return
	var v:=PackedVector2Array()
	for i in (2*points):
		var a:=angle+PI*float(i)/float(points)
		v.append(at+Vector2(sin(a),-cos(a))*r*(.454 if i%2 else 1.))
	draw_colored_polygon(v,gel)

func _paper(bounds:Rect2):
	var x:=bounds.position.x
	var y:=bounds.position.y
	var w:=bounds.size.x
	var h:=bounds.size.y
	var seal:=PackedVector2Array()
	var uv:=PackedVector2Array()
	for point in [Vector2(8,0),Vector2(w-12,0),Vector2(w,5),Vector2(w-6,h*.44),Vector2(w,h-7),Vector2(w-9,h),Vector2(14,h),Vector2(0,h-4),Vector2(6,h*.49),Vector2(0,7)]:
		seal.append(point+Vector2(x,y))
		uv.append(point/Vector2(w,h))
	draw_polygon(seal,PackedColorArray([Color("fff4dc")]),uv,ticket)
	seal.append(seal[0])
	draw_polyline(seal,BRASS,1.4,true)
	for d in [6.,h-6.]:
		draw_dashed_line(Vector2(x+14,y+d),Vector2(x+w-12,y+d),Color("ad6646"),1.,4.,true,true)

func _text_key(at:Vector2,binding:String,description:String,tint:Color,icon:=0):
	var caption:String=room.host.line(description) if not description.is_empty() else ""
	var label:String=room.host.prompt_label(binding)
	var wide:=maxf(70.,minf(145.,face.get_string_size(label,HORIZONTAL_ALIGNMENT_LEFT,-1,22).x+34.))
	var label_width:=minf(127.,face.get_string_size(caption,HORIZONTAL_ALIGNMENT_LEFT,-1,21).x+9.)
	var width:=wide+label_width+44.
	_paper(Rect2(at-Vector2(width*.5,33.),Vector2(width,66.)))
	var centre:=at+Vector2(-label_width*.5-6.,.0)
	var rect:=Rect2(centre-Vector2(wide*.5,21.),Vector2(wide,42.))
	var style:=StyleBoxFlat.new()
	style.bg_color=tint
	style.set_corner_radius_all(15)
	style.set_border_width_all(2)
	style.border_color=Color("e7bf86")
	draw_style_box(style,rect)
	_type(centre,label,22,CREAM,wide-12.)
	if icon==0:
		_type(at+Vector2(wide*.5,.0),caption,20,BASE,label_width+9.)
	else:
		var u:=Vector2(centre.x+wide*.5+12.,at.y)
		draw_colored_polygon(PackedVector2Array([u+Vector2(-5,-9),u+Vector2(6,0),u+Vector2(-5,9)]),tint)

func _beat(x:float,y:float,lane:int,r:float,alpha:float):
	var gel:Color=PALETTE[lane]
	var hi:Color=SHINE[lane]
	var at:=Vector2(x,y)
	var b:=Color(1.,1.,1.,alpha)
	draw_circle(at+Vector2(1,3),r+1.,Color("34172dad")*b,true,-1.,true)
	draw_circle(at,r+1.,CREAM*b,true,-1.,true)
	draw_circle(at,r-.8,gel*b,true,-1.,true)
	draw_arc(at,r-3.6,.12,6.17,42,hi*b,1.27,true)
	draw_arc(at,r-5.9,3.57,5.26,11,Color(1.,1.,1.,.32*alpha),1.2,true)
	_type(at,tile_labels[lane],19,CREAM*b,r*1.69)
	if lane!=1:
		var d:float=float(lane-1)
		var mid:=at+Vector2(.0,r*.76)
		draw_polyline(PackedVector2Array([mid+Vector2(-4.*d,-2),mid+Vector2(4.*d,0.),mid+Vector2(-4.*d,2)]),hi*b,2.,true)

func _lane():
	var at:=Vector2(-179.,.0)
	var r:=32.
	var note_width:=103.
	var elapsed:float=score.elapsed
	var next:int=score.next
	_paper(Rect2(-404,-29.,808.,58.))
	var path:=PackedVector2Array()
	for n in 6:
		var y:float=(n-2.5)*6.
		draw_line(at+Vector2(.0,y),Vector2(367.,y),Color("7c524591"),.85,true)
	# The dark leading rosette is a keyhole. The travelling coins fit it
	# at their exact beat. A hit flashes the correct colour on the keyhole.
	var dot:float=room.downbeat
	_foil(at,r+12.+3.*dot,Color("7a442f"))
	_foil(at,r+8.+3.*dot,BRASS)
	draw_circle(at,r,BASE,true,-1.,true)
	var bloom:=Color("ffc678") if score.miss<=.0 else Color("f07169")
	if score.accent>.0:bloom=Color("4cfdb6")
	draw_arc(at,29.+1.3*dot,.0,TAU,65,bloom,2.3,true)
	_star(at,18.,Color("ffeaba6f"),4,shine*TAU)
	tile_labels.clear()
	for control in SONG.STEPS:tile_labels.append(room.host.prompt_label(control))
	for n in range(mini(score.chart.size()-1,next+7),next-1,-1):
		var delay:float=score.chart[n].x-elapsed
		if delay>2.42:continue
		var x:float=at.x+delay*note_width*16./SONG.ANCHOR
		var scale0:=1.-smoothstep(269.,364.,x)
		if scale0<.04:continue
		_beat(x,.0,int(score.chart[n].y),24.+2.*smoothstep(.0,1.,1.-absf(delay)*4.),scale0)
	if burst_time>.0 and score.hits>0:
		var u:=1.-burst_time/.27
		for i in 7:
			var a:=TAU*i/7.+.063
			_star(at+Vector2(cos(a),sin(a))*(34.+u*23.),5.*(1.-u),Color("fff6ba"),4,a)
	draw_circle(Vector2(-347.,.0),19.,PALETTE[1],true,-1.,true)
	_star(Vector2(-347.,.0),12.,CREAM,5)
	_type(Vector2(-297.,.0),str(score.hits),22,BASE,60.)
	var series:float=score.combo
	if series>0:_type(Vector2(-248.,.0),"×"+str(score.combo),17,Color("854263"),54.)
	var hint:String=room.host.line("key.4.dance")
	if elapsed<5.74 or score.miss>.0:
		var k:=int(score.chart[next].y) if next<score.chart.size() else 1
		var mark:String=tile_labels[k]+"  "+hint
		var half:=minf(183.,maxf(61.,face.get_string_size(mark,HORIZONTAL_ALIGNMENT_LEFT,-1,19).x*.5+20.))
		var label:=Rect2(at.x-half,-79.,2.*half,34.)
		var tag:=StyleBoxFlat.new()
		tag.bg_color=BASE
		tag.set_border_width_all(1)
		tag.border_color=BRASS
		tag.set_corner_radius_all(13)
		draw_style_box(tag,label)
		_type(Vector2(at.x,-62.),mark,19,CREAM,2.*half-6.)
	var rail:=Rect2(-337.,37.,674.,3.)
	draw_rect(rail,Color("411733c7"))
	rail.size.x*=clampf(elapsed/score.duration,.0,1.)
	draw_rect(rail,BRASS)
	_star(rail.end-Vector2(0,1.),7.2,CREAM,4)

func _ending():
	_text_key(Vector2(-82.,0.),"retry","key.4.encore",PALETTE[2])
	_text_key(Vector2(113.,0.),"extra","",PALETTE[0],1)
	var n:float=score.stars
	for j in 3:
		var pt:=Vector2(45.*(j-1.),-59.)
		_star(pt,23.,BASE)
		_star(pt,20.,Color("ffe88a") if j<n else Color("d89479"))
	_type(Vector2(-113.,-59.),str(score.hits),21,CREAM,63.)

func _draw():
	if not is_instance_valid(room) or not face:return
	var k:=minf(1.234,minf(size.x/943.,size.y/699.))
	var base:=size.y-maxf(size.y*.087,66.*k)
	var shift:float=(1.-entrance)*88.*k if not room.reducer else .0
	draw_set_transform(Vector2(size.x*.5,base+shift),.0,Vector2.ONE*k)
	match score.mode:
		SONG.INTRO:_text_key(Vector2.ZERO,"extra","key.4.curtain",PALETTE[0])
		SONG.LIVE:_lane()
		SONG.BOW:_ending()

