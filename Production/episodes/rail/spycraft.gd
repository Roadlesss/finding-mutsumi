extends "res://episodes/rail/saloon.gd"
# Save keys are historical. A single model bank feeds the card studio, flight
# case and encounters. No illustration depends on a filename or display string.
const LAPIS="18385a"
const EBONY="161627"
const GILT="f7c15f"
const OX="8a1730"
const FERN="155650"

func _axial(p:Node3D,at:Vector3,r:float,len:float,paint:String,shine:=0.,tip:=1.,cuts:=32)->MeshInstance3D:
	var wheel:=drum(p,at,r,len,paint,shine,tip,cuts)
	wheel.rotation.x=PI*.5
	return wheel

func _seal(o:Node3D,p:Vector3,size:float,tone:String):
	var layer:=group(o,p)
	_axial(layer,Vector3.ZERO,size,.019,GILT,.137,1.,10)
	_axial(layer,V(0,0,.011),size*.821,.015,EBONY)
	for s in [-1,1]:
		bar(layer,V(0,-.625*size,.023),V(s*.496*size,0,.023),size*.112,tone,.81)
		bar(layer,V(0,.625*size,.023),V(s*.496*size,0,.023),size*.112,tone,.81)
		oval(layer,V(.561*size*s,0,.024),V(.006,.006,.006),MILK,.51)
	oval(layer,V(0,0,.026),V(.363,.516,.124)*size,tone,1.127)
	batch(layer)

func _handle(o:Node3D,location:Vector3,span:float,radius:float,leather:=EBONY)->Node3D:
	var grip:=group(o,location)
	drum(grip,Vector3.ZERO,radius,span,leather,.0,1.,32)
	for k in [-1.,1.]:
		drum(grip,V(.0,k*span*.453,.0),radius*1.136,.009,GILT,.0,1.,32)
		ring(grip,V(.0,k*span*.393,.0),radius*1.054,.0026,BRASS)
		for i in 3:ring(grip,V(.0,k*span*(.089+i*.103),.0),radius*1.038,.0016,INK)
	return grip

func _briefcase(o:Node3D,armoured:bool):
	var tint:=FERN if armoured else OX
	panel(o,V(0,-.018,0),V(.574,.353,.173),.044,EBONY)
	panel(o,V(0,-.018,.009),V(.579,.359,.034),.041,GILT)
	panel(o,V(0,-.018,.076),V(.561,.337,.056),.041,TRIM)
	panel(o,V(0,-.018,.088),V(.538,.316,.052),.034,tint)
	# A pair of inset shield stays makes the heavy case usable with both arms.
	for sign_x in [-1.,1.]:
		var mount:=V(sign_x*.168,-.012,-.176)
		_handle(o,mount,.183,.0198)
		for k in [-1.,1.]:
			_axial(o,mount+V(0,.087*k,.047),.016,.097,BRASS)
			_axial(o,mount+V(0,.087*k,.0),.021,.012,GILT)
	if armoured:
		for k in 6:
			var y:float=.073-k*.043
			for side in [-1.,1.]:
				bar(o,V(0,y-.031,.122),V(.232*side,y+.012,.122),.024,LAPIS)
				bar(o,V(0,y-.039,.135),V(.218*side,y+.0,.135),.004,MINT,.29)
	else:
		for j in 11:
			var y:float=.119-j*.028
			for side in [-1,1]:b(o,V(side*.237,y,.122),V(.004,.011,.006),GILT)
	for s in [-1.,1.]:
		var x:float=.171*s
		panel(o,V(x,-.018,.112),V(.049,.329,.023),.009,EBONY if armoured else "50251f")
		panel(o,V(x,.087,.126),V(.065,.081,.022),.011,GILT)
		b(o,V(x,.095,.138),V(.043,.037,.012),EBONY)
		b(o,V(x,.087,.147),V(.027,.021,.011),BRASS)
		bar(o,V(.085*s,.147,.0),V(.076*s,.213,.0),.032,GILT)
		for y in [.122,-.154]:
			panel(o,V(.245*s,y,.112),V(.069,.063,.021),.02,BRASS)
			_axial(o,V(.245*s,y,.126),.012,.011,MILK,.0,1.,6)
	bar(o,V(-.076,.215,0),V(.076,.215,0),.043,EBONY)
	b(o,V(0,.226,.021),V(.157,.007,.004),BRASS)
	_seal(o,V(0,-.019,.144),.068,MINT if armoured else WARM)
	if armoured:
		for s in [-1,1]:
			var wing:=group(o,V(s*.28,-.017,0))
			wing.rotation.y=s*.546
			panel(wing,V(s*.058,.0,.0),V(.123,.293,.043),.031,EBONY)
			for j in 4:b(wing,V(s*.061,.074-.051*j,.023),V(.069,.021,.012),MINT,.48)
			batch(wing)
	batch(o)

func _umbrella(o:Node3D,id:String):
	var open:=id!="bash"
	var aura:=id=="pad"
	var tint:=LAPIS if aura else OX if not open else FERN
	drum(o,V(.0,.011,.0),.016,.497,BRASS)
	_handle(o,V(.0,-.166,.0),.161,.0188)
	var before:=V(.0,-.236,0)
	for i in 10:
		var a:float=PI*(i+1)/10.
		var next:=V(.049*(1.-cos(a)),-.235-.054*sin(a),0.)
		bar(o,before,next,.029,GILT)
		before=next
	var width:=.328 if open else .077
	var drop:=.184 if open else .347
	for j in 10:
		var phi:=j*TAU/10.
		var theta:float=(j+1)*TAU/10.
		var a:=V(cos(phi),0,sin(phi))
		var z:=V(cos(theta),0,sin(theta))
		var high:=V(0,.251,0)
		var k1:=high+a*width*.583-Vector3.UP*drop*.248
		var k2:=high+z*width*.583-Vector3.UP*drop*.248
		var w1:=high+a*width-Vector3.UP*drop
		var w2:=high+z*width-Vector3.UP*drop
		var trim:=MINT if aura else GILT
		var weave:=SurfaceTool.new()
		weave.begin(Mesh.PRIMITIVE_TRIANGLES)
		for tri in [[high,k1,k2],[k1,w1,w2],[k1,w2,k2]]:
			for i in [0,1,2,2,1,0]:weave.add_vertex(tri[i])
		weave.generate_normals()
		mesh(o,weave.commit(),Vector3.ZERO,Vector3.ONE,(tint if j%2 else "3971ba" if aura else "221932") if not aura else ("34bfeb93" if j%2 else "6283eeae"),.738 if aura else .0)
		bar(o,high,k1,.008,trim,.33)
		bar(o,k1,w1,.007,trim,.48)
		bar(o,w1,w2,.009,trim,.71)
		oval(o,w1,V(.026,.026,.026),trim,.81)
	drum(o,V(.0,.261,.0),.027,.065,GILT,.0,.46)
	if aura:
		for i in 3:ring(o,V(.0,.046-.027*i,.0),.281-.047*i,.006,MINT,1.21)
	if not open:drum(o,V(.0,-.049,.0),.077,.067,OX)
	batch(o)

func _cufflinks(o:Node3D):
	for sign_x in [-1,1]:
		var gem:=group(o,V(.107*sign_x,-.053*sign_x,.0))
		gem.rotation.z=.436*sign_x
		gem.rotation.y=.37*sign_x
		_axial(gem,V(.0,.0,-.072),.087,.027,GILT)
		_axial(gem,V(0,0,.0),.022,.133,BRASS)
		_axial(gem,V(0,0,.058),.106,.049,OX,.0,1.,12)
		_seal(gem,V(0,0,.076),.102,"7affd9")
		for i in 4:
			var p:=V(.094*cos(PI*.5*i),.094*sin(PI*.5*i),.087)
			oval(gem,p,V(.041,.04,.032),GILT)
		batch(gem)

func _essence(o:Node3D):
	drum(o,V(0,-.115,0),.228,.024,GILT,.0,1.07,36)
	drum(o,V(0,-.096,0),.214,.026,MILK,.0,1.057,36)
	drum(o,V(0,.006,0),.116,.213,"ddd1c3",.0,1.361,36)
	for y in [-.063,.083,.105]:ring(o,V(0,y,0),.114+(y+.1)*.196,.008,GILT,.171)
	drum(o,V(0,.114,0),.151,.012,"3a1113",.0,1.,36)
	ring(o,V(0,.121,.0),.132,.006,"ba662d")
	ring(o,V(.18,.027,.0),.095,.021,GILT).rotation.x=PI*.5
	_handle(o,V(.259,.027,.0),.146,.037,GILT)
	_seal(o,V(.0,.013,.144),.054,"eb452f")
	for j in [-1.,1.]:
		var old:=V(.043*j,.113,.0)
		for i in 7:
			var p:=V(.043*j+.014*sin(i*.971+j*2.),.119+.019*i,.0)
			bar(o,old,p,.008,"ffdfb391",.529)
			old=p
	batch(o)


func _carry(o:Node3D,id:String):
	var round_tip:=id=="heavy"
	var height:=.532 if round_tip else .434
	var r:=.114 if round_tip else .034 if id=="glass" else .023
	drum(o,Vector3.ZERO,r,height,EBONY,.0,1.,32)
	for i in 5:
		var y:float=.067*i-.127
		drum(o,V(0,y,.0),r*1.076,.041,OX if id!="wedge" else LAPIS,.0,1.,32)
	for side in [-1,1]:
		var z:float=side*height*.413
		drum(o,V(.0,z,.0),r*1.146,.033,GILT,.0,1.,14)
	if round_tip:
		for side in [-1,1]:
			bar(o,V(.065*side,-.097,0),V(.183*side,-.097,0),.047,GILT)
			bar(o,V(.065*side,.102,0),V(.183*side,.102,0),.047,GILT)
			_handle(o,V(.184*side,.0,.0),.206,.021)
		drum(o,V(.0,.239,.0),.153,.127,"6b7989",.0,.94,10)
		drum(o,V(.0,.307,.0),.097,.034,OX,.0,1.,12)
		drum(o,V(.0,.325,.0),.071,.009,WARM,1.082,1.,10)
		_seal(o,V(.0,.0,.12),.077,"f8543f")
		return
	drum(o,V(.0,.247,.0),r*1.143,.099,GILT,.0,.127,12)
	if id=="glass":
		drum(o,V(.0,.146,.0),r*2.624,.072,"99c1d3",.0,.748,12)
		for k in 5:
			drum(o,V(.0,-.184+.028*k,.0),.037,.006,BRASS,.0,1.,32)
	else:
		b(o,V(.034,.041,.004),V(.011,.193,.019),GILT)
		drum(o,V(.0,-.247,.0),.031,.041,MINT,1.133)
		for j in 2:ring(o,V(0,.139+j*.034,0),.037,.008,MINT,.956)
		oval(o,V(0,-.275,0),V(.052,.057,.052),"69dfff",1.3)
	batch(o)

func _powerpack(o:Node3D,pulse:bool):
	var tint:="ffe287" if pulse else MINT
	var coat:=OX if pulse else LAPIS
	_handle(o,V(.231,.01,.0),.211,.028)
	for k in [-1.,1.]:bar(o,V(.123,.01+.105*k,.0),V(.231,.01+.105*k,.0),.031,GILT)
	drum(o,Vector3.ZERO,.121,.277,EBONY,.0,1.,24)
	drum(o,Vector3.ZERO,.114,.225,tint,1.121,1.,12)
	for s in [-1.,1.]:
		drum(o,V(.0,.133*s,.0),.137,.063,coat,.0,1.,12)
		drum(o,V(.0,.173*s,.0),.113,.023,BRASS,.0,1.,12)
		drum(o,V(.0,.191*s,.0),.084,.03,EBONY)
	for j in 8:
		var a:float=TAU*j/8.
		var p:=V(.108*sin(a),.0,.108*cos(a))
		b(o,p,V(.019,.254,.027),GILT).rotation.y=a
		b(o,p*1.137,V(.012,.197,.019),tint,.74).rotation.y=a
	if pulse:
		for j in [-1.,1.]:
			ring(o,V(.035*j,.181,.0),.069,.013,GILT).rotation.x=PI*.43
		_seal(o,V(.0,.0,.133),.08,"ff5636")
	else:
		drum(o,V(.0,.211,.0),.052,.049,MINT,1.36)
		for j in 3:b(o,V(-.041+.041*j,.0,.143),V(.026,.121,.013),MINT if j<2 else MILK,1.27)
	batch(o)

func _bracer(o:Node3D):
	for j in 9:
		var shape:float=.144+.018*cos(j*.813)
		var y:float=-.186+.044*j
		ring(o,V(0,y,0),shape,.022,FERN if j%2 else INK)
		if j%2==0:ring(o,V(0,y,0),shape+.022,.006,GILT)
	for s in [-1.,1.]:
		panel(o,V(.0,.0,.151*s),V(.193,.272,.051),.041,LAPIS)
		panel(o,V(.0,.0,.171*s),V(.171,.249,.041),.041,TRIM)
	_seal(o,V(.0,.0,.19),.079,MINT)
	batch(o)

func _tether(o:Node3D,wide:bool):
	_handle(o,V(.0,-.126,.0),.178,.0188,LAPIS if not wide else OX)
	drum(o,V(0,.0,0),.052,.11,EBONY,.0,1.,32)
	for j in 3:ring(o,V(.0,-.038+.036*j,.0),.054,.009,BRASS)
	ring(o,V(.0,-.24,.0),.046,.012,BRASS).rotation.x=PI*.5
	drum(o,V(0,.07,0),.108,.057,EBONY,.0,1.,12)
	for j in (3 if wide else 2):
		var a:float=TAU*j/(3 if wide else 2)
		var v:=V(cos(a),0.,sin(a))
		var anchor:=v*.071+Vector3.UP*.078
		var corner:=v*(.206 if wide else .154)+Vector3.UP*.159
		var hook:=v*(.121 if wide else .083)+Vector3.UP*.287
		bar(o,anchor,corner,.059,TRIM)
		bar(o,corner,hook,.043,BRASS)
		oval(o,corner,V(.063,.066,.063),GILT)
		oval(o,hook,V(.036,.059,.034),MINT,.739)
	if not wide:
		for k in 4:
			var path:=ring(o,V(.03*k,.0,-.091-.021*k),.126+.006*k,.008,MINT,.457)
			path.rotation.x=PI*.5+.036*k
	else:
		drum(o,V(.0,.111,.0),.076,.052,"ffe398",1.364)
	_seal(o,V(.0,-.029,.064),.054,MINT)
	batch(o)

func _mantle(o:Node3D):
	var st:=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for j in 36:
		for k in 14:
			for t in [0,1,2,2,3,0]:
				var x:float=2.*(j+int(t==1 or t==2))/36.-1.
				var h:float=(k+int(t>=2))/14.
				st.add_vertex(V(x*(.151+.149*h),.226-.457*h-.034*cos(x*8.)*h,.076*cos(x*11.+h*.84)*(.47+h*.56)))
	st.generate_normals()
	var veil:=mesh(o,st.commit(),Vector3.ZERO,Vector3.ONE,LAPIS)
	veil.material_override=veil.material_override.duplicate()
	veil.material_override.cull_mode=BaseMaterial3D.CULL_DISABLED
	for j in [-1,1]:
		bar(o,V(.149*j,.222,.048),V(.302*j,-.214,.014),.017,BRASS)
		bar(o,V(.0,.113,.081),V(.166*j,.232,.073),.049,FERN)
		oval(o,V(.09*j,.159,.081),V(.093,.058,.073),BRASS)
	for side in [-1.,1.]:
		_handle(o,V(.131*side,.126,-.117),.132,.016)
		bar(o,V(.13*side,.186,.018),V(.13*side,.186,-.117),.019,GILT)
	_seal(o,V(0,.121,.091),.059,MINT)
	batch(o)

func _static_signal(o:Node3D):
	_handle(o,V(.0,-.231,.0),.171,.019)
	ring(o,Vector3.ZERO,.178,.016,BRASS).rotation.x=PI*.5
	for j in 8:
		var h:float=.1+.256*absf(sin(j*.856))
		b(o,V((j-3.5)*.043,.0,.019),V(.026,h,.021),"bd4274" if j%2==0 else "feddd5",.676)
	bar(o,V(-.181,.181,.049),V(.181,-.181,.049),.03,OX)
	batch(o)

func model(parent:Node3D,id:String)->Node3D:
	var o:=group(parent)
	match id:
		"stool","table":_briefcase(o,id=="table")
		"cloth":_cufflinks(o)
		"fuse":_essence(o)
		"heavy","wedge","glass":_carry(o,id)
		"cover","pad","bash":_umbrella(o,id)
		"wind","rivet":_powerpack(o,id=="rivet")
		"spring":_bracer(o)
		"shuttle","hook":_tether(o,id=="hook")
		"saddle":_mantle(o)
		"quilt":_static_signal(o)
		"powder":
			panel(o,Vector3.ZERO,V(.437,.262,.152),.043,INK)
			panel(o,V(.0,.111,0),V(.433,.058,.159),.019,MILK)
			panel(o,V(.0,-.116,0),V(.431,.032,.163),.011,TRIM)
			panel(o,V(-.166,-.009,.071),V(.113,.19,.108),.037,"512032")
			for j in 8:bar(o,V(-.181,-.078+.019*j,.124),V(-.121,-.068+.019*j,.106),.005,TRIM)
			for sign_x in [-1,1]:
				drum(o,V(.157*sign_x,.151,0),.049,.023,TRIM)
				drum(o,V(.157*sign_x,.169,0),.036,.018,INK)
				drum(o,V(.157*sign_x,.182,0),.027,.01,"bf4134" if sign_x<0 else MILK)
				for j in 13:
					var a:=TAU*j/13.
					b(o,V(.157*sign_x+.038*cos(a),.169,.038*sin(a)),V(.004,.012,.005),BRASS)
			panel(o,V(.0,.142,0),V(.162,.109,.134),.022,INK)
			panel(o,V(.0,.149,.068),V(.135,.076,.041),.014,TRIM)
			panel(o,V(.0,.15,.093),V(.122,.051,.018),.009,"bcf7ff",1.22)
			for j in 4:b(o,V(0,.134+.011*j,.103),V(.108,.003,.004),MILK)
			for j in 5:_axial(o,V(.011,0,.098+j*.029),.127-.004*j,.031,[BRASS,INK,TRIM,INK,"232031"][j])
			for j in 32:
				var a:=TAU*j/32.
				b(o,V(.011+.114*sin(a),.114*cos(a),.19),V(.005,.011,.039),BRASS if j%8==0 else "504451").rotation.z=-a
			ring(o,V(.011,0,.238),.101,.006,BRASS).rotation.x=PI*.5
			_axial(o,V(.011,0,.241),.096,.008,INK)
			oval(o,V(.011,0,.25),V(.166,.166,.048),"125068",.44)
			oval(o,V(.011,0,.263),V(.122,.122,.041),"201938")
			oval(o,V(.048,.033,.278),V(.046,.026,.014),"cdeffd",1.742)
			oval(o,V(.027,.018,.285),V(.016,.012,.006),MILK,2.14)
			_axial(o,V(.171,.073,.09),.017,.011,"da3845",1.45)
			for j in 6:b(o,V(.164,-.041+j*.013,.077),V(.069,.006,.004),TRIM if j%3==2 else "56828a")
			batch(o)
	return o
