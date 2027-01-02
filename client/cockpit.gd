extends RefCounted
# Mesh batches are built in local ship coordinates, including the pilot's eye.
const DARK=Color("111c2c")
const FRAME=Color("46596c")
const SILVER=Color("becdda")
const AMBER=Color("f18d32")
const AQUA=Color("62efff")
const EYE=Vector3(-.562,.712,-5.985)
var shutters=[]
var opening=0.
var systems=[]
var power=0.
var iris=[]
var stroke=0.
var crew=[]
var lamp
func _init(a,craft,port):
	for s in [-1,1]:
		var leaf=Node3D.new()
		craft.add_child(leaf)
		shutters.append(leaf)
		a.box(Vector3.ZERO,Vector3(.906,2.38,.118),FRAME)
		for y in [-.61,.49]:
			a.box(Vector3(0,y,0),Vector3(.77,.95,.136),SILVER)
			a.box(Vector3(0,y,0),Vector3(.66,.83,.143),DARK)
			for k in 6:a.box(Vector3(0,y+k*.079-.21,0),Vector3(.54,.034,.15),FRAME)
		a.box(Vector3(-s*.41,0,0),Vector3(.049,2.32,.19),AMBER)
		a.part(leaf)
	for s in [-1,1]:
		a.box(Vector3(s*1.3,.16,-4.88),Vector3(.793,2.4,.29),FRAME)
		a.box(Vector3(s*.911,.16,-4.74),Vector3(.054,2.32,.05),AMBER)
		var x=.562*s
		# Bucket seat, shoulder pads and restraint rails.
		a.tube(Vector3(x,-.81,-5.84),.212,.34,DARK)
		a.box(Vector3(x,-.535,-5.89),Vector3(.619,.16,.7),FRAME,Basis.IDENTITY,.89)
		a.box(Vector3(x,-.054,-5.59),Vector3(.636,1.055,.16),DARK,Basis(Vector3.RIGHT,.12),.76)
		a.blob(Vector3(x,.491,-5.535),Vector3(.221,.174,.129),FRAME,14)
		for d in [-1,1]:
			var rail=Vector3(x+.25*d,-.47,-5.68)
			a.link(rail,rail+Vector3(-.098*d,.8,.013),.065,FRAME)
			a.link(rail+Vector3(0,.15,0),rail+Vector3(0,.15,-.48),.043,DARK)
			a.link(rail+Vector3(0,.15,-.46),rail+Vector3(0,.38,-.58),.028,SILVER)
			a.blob(rail+Vector3(0,.389,-.58),Vector3(.047,.075,.05),DARK)
			a.box(rail+Vector3(0,.445,-.554),Vector3(.039,.02,.025),AMBER)
		a.box(Vector3(x,-.334,-7.11),Vector3(1.11,1.22,.5),DARK,Basis.IDENTITY,.946)
		a.box(Vector3(x,.248,-7.06),Vector3(1.09,.075,.509),FRAME,Basis(Vector3.RIGHT,.093),.92)
		for i in 3:
			var p=Vector3(x+(i-1)*.349,.058,-6.853)
			a.box(p,Vector3(.332,.29,.076),FRAME)
			a.box(p+Vector3.BACK*.045,Vector3(.298,.243,.022),DARK)
			for j in 6:
				a.box(p+Vector3(-.124+.049*j,-.157,.056),Vector3(.036,.024,.021),SILVER)
		# Sloping windshield gasket and switches above the pilot.
		a.link(Vector3(0,1.52,-6.31),Vector3(s*.975,1.5,-6.31),.068,DARK)
		a.link(Vector3(s*.967,1.516,-6.33),Vector3(s*.83,.237,-8.51),.052,DARK)
		a.link(Vector3(s*.90,.396,-8.3),Vector3(s*1.337,.265,-7.14),.054,FRAME)
		for j in 8:
			var p=Vector3(s*(.087+j*.119),1.376,-6.157)
			a.box(p,Vector3(.108,.076,.294),FRAME)
			a.link(p,p+Vector3(0,-.106,.037),.013,SILVER,6)
		for j in 7:
			var p=Vector3(s*1.212,-.158,-6.8+j*.138)
			a.box(p,Vector3(.237,.18,.129),DARK)
			for i in 3:a.box(p+Vector3(.067*(i-1),.101,0),Vector3(.04,.023,.052),AMBER if i==0 and j%2 else FRAME)
	a.box(Vector3(0,-1.053,-6.32),Vector3(2.81,.16,2.74),FRAME)
	a.box(Vector3(0,-.36,-6.717),Vector3(.31,.91,.382),FRAME)
	for s in [-1,1]:
		a.link(Vector3(s*.072,-.021,-6.63),Vector3(s*.072,.165,-6.551),.02,DARK)
		a.link(Vector3(s*.031,.164,-6.55),Vector3(s*.12,.164,-6.55),.038,AMBER)
	a.part(craft).name="CommandDeck"
	for i in 3:
		for s in [-1,1]:
			var p=Vector3(.562*s+.349*(i-1),.058,-6.791)
			for j in 11:
				if i==1:
					var v=Vector3(cos(j*.571),sin(j*.571),0)
					a.link(p+v*.071,p+v*.096,.003,AQUA,5)
					a.box(p+Vector3(.0,(j-5)*.012,0),Vector3(.047 if j%2 else .021,.003,.006),AQUA)
				else:
					a.box(p+Vector3(-.116,.018*j-.09,0),Vector3(.032,.009,.006),AQUA)
					a.box(p+Vector3(-.011,.018*j-.09,0),Vector3(.059+.052*sin(j*3.47+s),.007,.006),AQUA)
					a.box(p+Vector3(.083+.022*sin(j*1.8),.018*j-.09,0),Vector3(.018,.012,.006),AQUA)
			a.box(Vector3(s*(.173+i*.16),1.333,-6.072),Vector3(.101,.014,.042),AQUA)
		var live=a.part(craft)
		live.material_override=a.bulb_material(["6cf7ff","8bf9ac","ffb44c"][i])
		systems.append(live)
	for z in [-4.6,-2.,1.,4.,7.]:
		for s in [-1,1]:a.box(Vector3(s*.68,1.309,z),Vector3(.48,.026,.13),AQUA)
	a.part(craft).material_override=a.bulb_material("deefff")
	lamp=OmniLight3D.new()
	craft.add_child(lamp)
	lamp.position=Vector3(0,1.13,-5.99)
	lamp.light_cull_mask=1<<8
	lamp.omni_range=3.1
	lamp.shadow_enabled=false
	lamp.light_color=Color("9bddff")
	lamp.distance_fade_enabled=true
	lamp.distance_fade_begin=9.
	lamp.distance_fade_length=6.
	update(0.,false,false)
	habitat(a,port)
func update(dt,nearby,live):
	opening=move_toward(opening,float(nearby),dt*2.18)
	for i in 2:shutters[i].position=Vector3((i*2-1)*(.452+.77*smoothstep(0.,1.,opening)),.172,-4.88)
	power=move_toward(power,float(live),dt*1.64)
	for i in 3:systems[i].visible=power>.085+i*.31
	lamp.light_energy=.34+power*1.41
func habitat(a,port):
	# A sealed collar connects the open landing platform with the pressurised bay.
	for s in [-1,1]:
		a.box(Vector3(21.54,2.18,2.71*s),Vector3(.38,4.42,3.23),FRAME)
		for j in 6:a.box(Vector3(21.54,1.71+sin(j)*.25,s*(1.316+j*.537)),Vector3(.419,3.01,.44),SILVER)
		a.box(Vector3(21.54,1.231,s*1.146),Vector3(.53,2.47,.128),AMBER)
	a.box(Vector3(21.54,3.461,0),Vector3(.43,1.998,2.42),FRAME)
	for j in 2:
		var y=.437+j*1.182
		a.box(Vector3(26.56,y,3.496),Vector3(2.6,.24,1.38),SILVER)
		a.box(Vector3(26.54,y+.183,3.515),Vector3(2.47,.153,1.23),FRAME,Basis.IDENTITY,.905)
		a.blob(Vector3(25.71,y+.30,3.554),Vector3(.307,.13,.536),SILVER)
		a.box(Vector3(26.96,y+.276,3.525),Vector3(1.53,.168,1.21),Color("2d7792"),Basis.IDENTITY,.916)
	for x in [25.32,27.78]:
		a.link(Vector3(x,.21,2.856),Vector3(x,2.59,2.856),.051,AMBER)
	for x in [24.9,27.,29.1]:
		a.box(Vector3(x,.42,-3.681),Vector3(1.99,.85,1.034),FRAME)
		a.box(Vector3(x,.891,-3.637),Vector3(2.03,.12,1.139),SILVER)
		a.box(Vector3(x,1.373,-3.811),Vector3(1.75,.793,.172),DARK)
		for j in 8:a.box(Vector3(x+j*.18-.62,.964,-3.248),Vector3(.12,.03,.063),AMBER if j==2 else FRAME)
	a.part(port).name="Habitat"
	for i in [-1,1]:
		a.box(Vector3.ZERO,Vector3(.171,2.48,1.121),DARK)
		a.box(Vector3(0,.325,0),Vector3(.193,1.21,.9),FRAME)
		for j in 4:a.box(Vector3(0,-.883+.105*j,0),Vector3(.197,.058,.673),SILVER)
		a.box(Vector3(0,0,-.51*i),Vector3(.201,2.192,.045),AMBER)
		iris.append(a.part(port))
	for x in [24.9,27.,29.1]:
		for j in 25:
			var offset=Vector3(x+j*.059-.715,1.132,-3.702)
			var height=.11+.395*absf(sin(j*.6+x))
			a.box(offset+Vector3.UP*height*.5,Vector3(.026,height,.028),AQUA)
		for j in 3:a.box(Vector3(x,1.17+j*.18,-3.764),Vector3(1.562,.016,.143),AQUA)
	a.box(Vector3(21.54,2.62,0),Vector3(.486,.085,2.16),AQUA)
	for s in [-1,1]:a.box(Vector3(19.768,.063,s*.905),Vector3(3.59,.015,.069),AQUA)
	a.part(port).material_override=a.bulb_material("62f7eb")
	for k in [1,3]:
		var member=a.person(k,[1,0,0,0],true)
		port.add_child(member)
		crew.append(member)
		member.position=Vector3(24.91 if k==1 else 28.83,.05,-2.61 if k==1 else 1.99)
	cycle(0.,0.,false)
func cycle(dt,t,approach):
	stroke=move_toward(stroke,float(approach),dt*2.31)
	for i in 2:
		iris[i].position=Vector3(21.54,1.25,(2*i-1)*(.56+smoothstep(0.,1.,stroke)*1.12))
		var member=crew[i]
		var ap=member.get_meta("ap")
		var walk=i==1
		var clip="Walk" if walk else "Idle"
		if ap.current_animation!=clip:ap.play(clip,.21)
		if walk:
			member.position.x=28.99+1.86*sin(t*.65)
			member.rotation.y=PI*.5*tanh(-cos(t*.65)*8.)
		ap.advance(dt*(.69 if walk else .92))

