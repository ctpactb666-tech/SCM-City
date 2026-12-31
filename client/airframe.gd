extends RefCounted
var a
var jet=Node3D.new()
var gear=Node3D.new()
var flames=[]
var rotors=[]
var flaps=[]
var rudders=[]
var elevators=[]
var canopy=Node3D.new()
var station=Node3D.new()
const WHITE=Color("f1f3eb")
const SEAM=Color("a7b3b9")
const BLUE=Color("132944")
const INK=Color("0e1821")
const HOT=Color("f45f1a")
const AX=Basis(Vector3.RIGHT,PI/2)
func _init(game):
	a=game.art
	for n in [jet,canopy,station]:
		game.add_child(n)
		n.hide()
	jet.name="Plane"
	jet.add_child(gear)
	gear.name="LandingGear"
	var prev=[]
	for row in [[-8.6,.035,-.52],[-8.,.47,-.43],[-6.9,.87,-.24],[-5.3,1.17,-.03],[-3.4,1.33,0],[.5,1.49,0],[3.,1.4,.05],[5.3,1.05,.24],[6.9,.52,.62],[7.6,.14,.79]]:
		var ring=[]
		for j in 33:
			var t=TAU*j/32.
			var p=Vector3(sin(t)*row[1],cos(t)*row[1]*.92+row[2],row[0])
			ring.append(p)
			if prev:
				if j:
					var col=WHITE
					if j in [8,25]:col=HOT
					if j in [9,24] or j in range(12,22):col=BLUE
					a.quad(prev[j-1],prev[j],p,ring[j-1],col,Vector3(sin(t-.098),cos(t-.098),-.13 if row[0]<-3 else .06).normalized())
				if j%4==0:a.link(prev[j],p,.009,SEAM,5)
		prev=ring
	a.blob(Vector3(0,.82,-3.91),Vector3(.96,.84,2.24),BLUE,24)
	a.blob(Vector3(0,.84,-3.95),Vector3(.95,.86,2.1),Color("326484"),24)
	for z in [-5.,-3.54]:
		for i in 14:
			var p=Vector3(.93*cos(i*PI/14.),.82+.87*sin(i*PI/14.),z)
			a.link(p,Vector3(.93*cos((i+1)*PI/14.),.82+.87*sin((i+1)*PI/14.),z),.048,WHITE)
	for s in [-1,1]:
		for i in 4:
			a.blob(Vector3(s*1.387,.38,-1.7+.91*i),Vector3(.09,.185,.27),BLUE,12)
		var root=Vector3(s*.87,-.21,-4.3)
		var tip=Vector3(s*8.15,.16,3.54)
		var rear=tip+Vector3.BACK*1.66
		var inner=Vector3(s*.82,-.22,4.59)
		for y in [0.,-.19]:
			var v=Vector3.UP*y
			a.quad(root+v,tip+v,rear+v,inner+v,WHITE,Vector3.UP)
		a.link(root,tip,.11,SEAM)
		a.link(tip,rear,.099,HOT)
		a.quad(tip,rear,rear+Vector3(0,.84,.27),tip+Vector3(0,.84,1.23),HOT,Vector3.RIGHT)
		for i in [0.,.11,.66]:
			var left=root.lerp(inner,i)
			var right=tip.lerp(rear,i)
			a.link(left,right,.022,SEAM)
		a.quad(root.lerp(tip,.72),root.lerp(tip,.8),inner.lerp(rear,.8),inner.lerp(rear,.72),HOT,Vector3.UP)
		var fin=Vector3(s*2.39,.32,2.29)
		a.quad(fin,fin+Vector3(0,0,3.6),fin+Vector3(.81*s,3.41,4.36),fin+Vector3(.81*s,3.41,3.37),BLUE,Vector3.RIGHT)
		a.link(fin+Vector3(.81*s,3.41,4.36),fin+Vector3(.81*s,3.41,3.37),.089,HOT)
		a.quad(Vector3(0,.4,4),Vector3(s*4.9,.6,6),Vector3(s*4.9,.6,7),Vector3(0,.4,6.6),WHITE,Vector3.UP)
		var hub=Vector3(1.93*s,-.07,2.8)
		a.tube(hub,.86,5.6,WHITE,AX,28,.76)
		for i in [0.,.33,4.64,4.88,5.28,5.58]:
			a.tube(hub+Vector3.BACK*(i-2.8),.875,.13,HOT if i==4.64 else BLUE,AX,28)
		a.tube(hub+Vector3.BACK*3.13,.77,.71,INK,AX,28,.88)
		for j in 16:
			var rot=Basis(Vector3.BACK,TAU*j/16.)
			a.link(hub+Vector3.BACK*2.8+rot*Vector3.UP*.78,hub+Vector3.BACK*3.46+rot*Vector3.UP*.881,.025,SEAM)
	a.part(jet).name="Fuselage"
	for s in [-1,1]:
		var suffix="L" if s<0 else "R"
		a.box(Vector3(0,0,.33),Vector3(3.41,.138,.72),SEAM,Basis(Vector3.UP,-s*.078))
		var flap=a.part(jet,Vector3(s*5.73,.038,4.98))
		flap.name="Aileron"+suffix
		flaps.append(flap)
		a.box(Vector3(0,0,.21),Vector3(4.,.11,.48),HOT)
		elevators.append(a.part(jet,Vector3(2.76*s,.49,6.89)))
		a.quad(Vector3.ZERO,Vector3(0,0,.7),Vector3(s*.79,3.4,1.04),Vector3(s*.79,3.4,.43),HOT,Vector3.RIGHT)
		rudders.append(a.part(jet,Vector3(s*2.39,.32,5.89)))
		for j in 14:
			var b=Basis(Vector3.BACK,j*TAU/14.)
			a.box(b*Vector3.UP*.44,Vector3(.12,.59,.071),SEAM,b*Basis(Vector3.UP,.46))
		a.blob(Vector3.ZERO,Vector3(.22,.22,.33),BLUE)
		rotors.append(a.part(jet,Vector3(s*1.93,-.07,6.29)))
		a.tube(Vector3.BACK*1.61,.63,3.22,Color.WHITE,AX,22,.04)
		var flame=a.part(jet,Vector3(s*1.93,-.07,6.42))
		flame.material_override=a.bulb_material("74ddff")
		flames.append(flame)
	elevators[0].name="Elevator"
	rudders[0].name="Rudder"
	rotors[0].name="Propeller"
	for x in [-1.77,0.,1.77]:
		var p=Vector3(x,-2.,2.2 if x else -4.8)
		a.link(p,p+Vector3.UP*1.65,.094,SEAM)
		a.link(p,p+Vector3(0,1.37,.86),.066,BLUE)
		for s in [-1,1]:
			a.tube(p+Vector3.RIGHT*s*.17,.4,.24,INK,Basis(Vector3.BACK,PI/2),24)
			a.tube(p+Vector3.RIGHT*s*.17,.23,.26,SEAM,Basis(Vector3.BACK,PI/2),18)
	a.part(gear)
	for j in range(-6,7):
		var mid=Vector3(.48*j,5.2-.038*j*j,0)
		a.blob(mid,Vector3(.34,.38,1.46),WHITE if abs(j) in [3,4] else HOT,12)
		for s in [-1,1]:
			a.link(mid+Vector3.BACK*s,Vector3(sign(j)*.34,1.39,s*.126),.015,WHITE,5)
	a.part(canopy).name="Canopy"
	a.tube(Vector3.ZERO,1.84,18,WHITE,AX,24)
	for z in range(-9,10,3):a.tube(Vector3.BACK*z,1.96,.29,SEAM,AX,24)
	a.link(Vector3.LEFT*18,Vector3.RIGHT*18,.54,SEAM)
	for s in [-1,1]:
		a.tube(Vector3.RIGHT*s*5,1.21,9,WHITE,AX,20)
		for i in 3:
			var p=Vector3(s*(9.+i*4),0,0)
			a.link(p-Vector3.UP*11,p+Vector3.UP*11,.123,WHITE)
			for j in range(-11,11):
				a.box(p+Vector3.UP*(j+.5),Vector3(3.55,.97,.09),Color("234e97") if j%2 else Color("152f70"))
				a.box(p+Vector3.UP*j,Vector3(3.56,.034,.15),SEAM)
	a.part(station)
	station.rotation=Vector3(.21,-.54,.22)
	preload("res://finish.gd").aviation(a,jet,Vector3(8.15,.22,3.54))
func animate(t,x,y,burn):
	for i in 2:
		rotors[i].rotation.z=t*15.
		flaps[i].rotation.x=x*(.49 if i else -.49)
		rudders[i].rotation.y=-x*.38
		elevators[i].rotation.x=y*.38
		flames[i].visible=burn>0.
		flames[i].scale.z=maxf(.01,burn*(1.28+.28*sin(t*53.+i)))
