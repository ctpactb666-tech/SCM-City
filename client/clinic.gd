extends RefCounted

const FRAME=Color("657e8d")
const GREEN=Color("117875")
const LINEN=Color("f1faf9")
const SCREEN=Color("0c2333")
const OAK=Color("af815a")
const SKY=Color("bfe4f8")

static func ward(a,p):
	var light=OmniLight3D.new()
	light.name="WardFill"
	light.position=p+Vector3(0,4.35,-3.3)
	light.light_color=Color("fff4df")
	light.light_energy=1.32
	light.omni_range=10.4
	light.distance_fade_enabled=true
	light.distance_fade_begin=16.
	light.distance_fade_length=6.
	a.scene.add_child(light)
	for i in range(-10,11):
		a.box(p+Vector3(i,.172,0),Vector3(.013,.005,18.),FRAME)
		a.box(p+Vector3(0,.172,i),Vector3(21.3,.005,.013),FRAME)
	for i in range(-26,27):
		a.box(p+Vector3(i*.097,.746,-4.849),Vector3(.052,1.065,.044),OAK)
	for s in [-1,1]:
		for i in 12:a.box(p+Vector3(s*(3.92+.135*i),2.52,-8.59),Vector3(.089,4.62,.12),OAK)
		for j in 3:
			var win=p+Vector3(s*10.64,2.52,-5.7+j*5.36)
			a.box(win,Vector3(.128,2.82,4.64),FRAME)
			for k in [-1,1]:a.box(win+Vector3(-s*.076,0,k*1.126),Vector3(.063,2.69,2.18),SKY)
			a.box(win+Vector3(-s*.121,-1.37,0),Vector3(.236,.103,4.63),LINEN)
			a.box(p+Vector3(3.43*s,4.852,-5.14+j*5.18),Vector3(1.38,.13,2.92),SKY)
		var pot=p+Vector3(s*3.13,.53,-4.845)
		a.tube(pot,.262,.71,LINEN,Basis.IDENTITY,16,.381)
		a.tube(pot+Vector3.UP*.36,.341,.021,Color("422f22"))
		for i in 14:
			var t=2.4*i
			var root=pot+Vector3.UP*.36
			var tip=root+Vector3(.51*sin(t),.67+.47*sin(t*4.),.48*cos(t))
			var m=root.lerp(tip,.51)+Vector3.UP*.187
			var v=Vector3(cos(t),0,-sin(t))*.124
			a.quad(root,m+v,tip,m-v,Color("398868") if i%2 else Color("529745"),Vector3.UP)
		for j in 3:
			var z=-4.23+j*3.1
			a.link(p+Vector3(4.09*s,4.595,z),p+Vector3(9.*s,4.595,z),.026,FRAME)
			for i in 22:a.tube(p+Vector3((7.757+.064*i)*s,2.687,z+.037*cos(i*PI)),.058,3.8,Color("a5d6d3"),Basis.IDENTITY,8)
		var screen=p+Vector3(s*1.7,1.902,-5.247)
		a.box(screen,Vector3(.751,.433,.021),SCREEN)
		for j in 5:a.box(screen+Vector3(-.092,.133-.063*j,.018),Vector3(.433-.119*sin(j),.014,.016),SKY)
static func bed(a,b,s):
	a.box(b+Vector3.UP*.48,Vector3(2.45,.086,1.138),FRAME)
	a.box(b+Vector3.UP*.628,Vector3(2.34,.234,1.077),LINEN)
	a.box(b+Vector3(-s*.377,.729,0),Vector3(1.632,.14,1.104),Color("70b9bc"))
	a.blob(b+Vector3(s*.793,.799,0),Vector3(.323,.124,.47),LINEN,14)
	for k in [-1,1]:
		a.box(b+Vector3(k*1.188,.768,0),Vector3(.077,.523,1.14),GREEN)
		a.link(b+Vector3(k*1.19,1.039,-.541),b+Vector3(k*1.19,1.039,.541),.046,LINEN)
		for j in [-1,1]:
			var p=b+Vector3(k*1.039,.108,j*.461)
			a.tube(p,.109,.063,SCREEN,Basis(Vector3.RIGHT,PI*.5),14)
			a.link(p,p+Vector3.UP*.363,.04,FRAME)
			a.link(b+Vector3(k*.724,.51,j*.571),b+Vector3(k*.724,.953,j*.571),.024,FRAME)
		a.link(b+Vector3(-.724,.953,k*.571),b+Vector3(.724,.953,k*.571),.024,FRAME)
	var t=b+Vector3(s*1.49,0,-.55)
	a.link(t,t+Vector3.UP*2.236,.025,FRAME)
	a.link(t+Vector3.UP*2.21,t+Vector3(s*.28,2.21,0),.021,FRAME)
	a.tube(t+Vector3(s*.235,2.,0),.095,.334,SKY)
	a.box(t+Vector3(0,1.313,0),Vector3(.617,.426,.203),LINEN)
	a.box(t+Vector3(0,1.313,.113),Vector3(.567,.372,.03),SCREEN)
	for i in 17:
		var y=.095*sin(i*1.49)*exp(-pow((i-8.)/3.,2.))
		a.box(t+Vector3((i-8)*.028,1.315+y,.134),Vector3(.027,.022,.01),Color("52ffc4"))
