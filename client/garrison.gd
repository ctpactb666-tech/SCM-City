extends RefCounted

const COAL=Color("222e36")
const SAGE=Color("737b65")
const CLOTH=Color("586041")
const GREY=Color("9aaba9")
const HULL=Color("495965")
const RED=Color("a83e26")
const GLASS=Color("254453")
const WHITE=Color("f7f3e7")
const YELLOW=Color("f5b531")
const AX=Basis(Vector3.RIGHT,PI/2.)

static func build(site):
	var a=site.a
	var root=Node3D.new()
	root.name="RockIsland"
	site.root.add_child(root)
	var apron=Vector3(620,0,422)
	a.box(apron-Vector3.UP*.135,Vector3(138,.28,44),Color("707b7b"))
	for side in [-1,1]:
		var x=620+side*36
		fence(a,Vector3(x,0,402),57.)
		site.block(x,402,57.,.36,3.54)
		var post=Vector3(620+side*60,0,412)
		watchtower(a,post)
		site.block(post.x,post.z,5.75,5.75,13.2)
		for j in 3:
			var p=Vector3(620+side*(20+j*13),0,428.)
			shelter(a,p,side*3+j+4)
			site.block(p.x,p.z,11.8,21.,6.44)
		for i in 6:
			a.box(Vector3(620+side*6.67,.054,403.+5.48*i),Vector3(.14,.02,3.7),YELLOW)
		for i in 4:
			var z=401.+6.2*i
			site.plant("palm_sm_01a",620+side*69.,z,7.+cos(i))
		var mast=Vector3(620+side*7.7,0,402)
		a.box(mast+Vector3.UP*3.36,Vector3(.47,6.72,.47),COAL)
		for i in 7:a.tube(mast+Vector3.UP*(.24+i*.42),.38,.21,YELLOW)
	a.box(Vector3(620,6.32,402),Vector3(16.,1.62,.45),COAL)
	a.signboard(Vector3(620,6.32,401.73),"КПП    /    СКАЛА    07",WHITE,PI,root,.023)
	a.signboard(Vector3(620,6.32,402.28),"АЭРОДРОМ     ↑",WHITE,0.,root,.023)
	site.g.airspace.add(Vector2(620,402),Vector2(16.,.58),0.,7.14)
	# Search radar and the warning band above each aircraft door.
	var radar=Vector3(566,0,435)
	site.block(radar.x,radar.z,11.,11.,20.)
	a.loft(radar,[[0,5.24,5.24,0],[1,5.24,5.24,0],[2.,4.,4.,0],[7,4.,4.,0],[8.6,5.53,5.53,0]],SAGE,20)
	a.blob(radar+Vector3.UP*13.06,Vector3.ONE*6.8,WHITE,20)
	for i in 14:
		var r=Basis(Vector3.UP,TAU*i/14.)
		a.link(radar+r*Vector3(0,8.48,5.25),radar+r*Vector3(0,9.43,5.25),.056,COAL)
		a.link(radar+r*Vector3(0,9.43,5.25),radar+r*Vector3(2.28,9.43,4.73),.061,YELLOW)
	for x in [570,619,668]:
		var door=Vector3(x,0,333)
		a.box(door+Vector3.UP*13.13,Vector3(43.6,1.52,1.04),COAL)
		a.signboard(door+Vector3(0,13.17,.586),"SCM    /    H - 0"+str(1+int((x-570)/49.)),WHITE,0.,root,.031)
		for j in 28:
			var pos=door+Vector3((j-13.5)*1.59,14.25,-20)
			a.box(pos,Vector3(.126,.27,39.),GREY)
		for s in [-1,1]:
			for i in 10:a.box(door+Vector3(18.6*s,.61+i*1.17,-.32),Vector3(1.,.51,.21),YELLOW,Basis(Vector3.BACK,s*.39))
	a.part(root).visibility_range_end=850.
	for x in [608,632]:
		var man=a.person(2,[2,1,1,3],false)
		root.add_child(man)
		man.position=Vector3(x,.055,400.5)
		a.scene.rig.uniform(man,true)
	platforms(site)

static func fence(a,p,span):
	for j in 20:
		var pt=p+Vector3.RIGHT*(j/19.-.5)*span
		a.tube(pt+Vector3.UP*1.49,.061,2.98,HULL)
		a.link(pt+Vector3.UP*2.9,pt+Vector3(0,3.36,-.48),.043,HULL)
	for k in 8:a.box(p+Vector3(0,.35+.35*k,0),Vector3(span,.024,.024),GREY)
	for k in 3:a.box(p+Vector3(0,3.+.16*k,-.116-.16*k),Vector3(span,.03,.03),COAL)

static func watchtower(a,p):
	for x in [-1,1]:
		for z in [-1,1]:
			a.link(p+Vector3(x*2.29,0,z*2.29),p+Vector3(x*1.8,8.2,z*1.8),.22,COAL)
			a.link(p+Vector3(x*2.29,0,z*2.29),p+Vector3(x*1.8,7.44,-z*1.8),.09,SAGE)
			a.link(p+Vector3(x*2.29,0,z*2.29),p+Vector3(-x*1.8,7.44,z*1.8),.09,SAGE)
	for y in [7.6,11.38]:a.box(p+Vector3.UP*y,Vector3(6.6,.38,6.6),COAL)
	a.box(p+Vector3.UP*8.46,Vector3(5.,1.46,5.),CLOTH)
	a.box(p+Vector3.UP*10.14,Vector3(4.9,2.,4.9),GLASS)
	for i in 4:
		var rot=Basis(Vector3.UP,PI*i*.5)
		for j in 4:a.box(p+rot*Vector3(j*1.64-2.46,10.06,2.46),Vector3(.094,2.24,.099),GREY,rot)
	a.tube(p+Vector3.UP*12.39,.11,1.81,WHITE)

static func shelter(a,p,id):
	for i in 16:
		var t=PI*(i+.5)/16.
		var q=Vector3(5.74*cos(t),1.25+4.98*sin(t),0)
		var r=Basis(Vector3.BACK,t)
		a.box(p+q,Vector3(.31,1.27,20.56),SAGE if i%2 else CLOTH,r)
		for z in [-10.26,0.,10.26]:a.box(p+q+Vector3.BACK*z,Vector3(.51,1.34,.32),COAL,r)
		for s in [-1,1]:
			var end=p+Vector3(.0,1.24,10.1*s)
			a.tri(end,end+Vector3(5.78*cos(t-.104),5.*sin(t-.104),0),end+Vector3(5.78*cos(t+.104),5.*sin(t+.104),0),CLOTH,Vector3.BACK*s)
	a.box(p+Vector3.UP*.64,Vector3(11.76,1.36,20.67),GREY)
	a.box(p+Vector3(0,2.08,-10.23),Vector3(7.78,4.12,.31),COAL)
	for i in 14:a.box(p+Vector3(0,.16+.28*i,-10.42),Vector3(7.63,.24,.14),HULL)
	a.signboard(p+Vector3(0,4.86,-10.55),"0"+str(id),WHITE,PI,null,.023)

static func rail(a,start,end):
	var n=ceili(start.distance_to(end)/3.2)
	for i in range(n+1):
		var spot=start.lerp(end,float(i)/n)
		a.link(spot,spot+Vector3.UP*1.18,.05,YELLOW)
	for y in [.49,1.18]:a.link(start+Vector3.UP*y,end+Vector3.UP*y,.046,YELLOW)

static func platforms(site):
	var a=site.a
	var h=Node3D.new()
	h.name="OffshoreBase"
	site.root.add_child(h)
	var o=Vector3(620,site.TOP,555)
	for rect in [site.MAIN,site.EAST,site.LINK]:
		var p=Vector3(rect.get_center().x,site.TOP,rect.get_center().y)
		var w=rect.size.x
		var d=rect.size.y
		a.box(p-Vector3.UP*1.31,Vector3(w,2.21,d),RED)
		a.box(p-Vector3.UP*.249,Vector3(w,.517,d),HULL)
		for i in 2:
			a.box(p-Vector3.UP*(.58+i*1.36),Vector3(w+.084,.18,d+.084),COAL)
		for s in [-1,1]:
			for k in [-1,1]:
				if d<10:continue
				var leg=p+Vector3(s*(w*.5-5.),0,k*(d*.5-5.))
				a.tube(leg-Vector3.UP*9.,3.34,14.,HULL,Basis.IDENTITY,16)
				a.tube(leg-Vector3.UP*3.,3.71,.56,YELLOW,Basis.IDENTITY,16)
			var side=p+Vector3.RIGHT*(w*.5*s)
			if d>10:
				rail(a,side-Vector3.BACK*d*.5,side-Vector3.BACK*4.11)
				rail(a,side+Vector3.BACK*4.11,side+Vector3.BACK*d*.5)
			var run=p+Vector3.BACK*(d*.5*s)
			if rect==site.MAIN and s==-1:
				rail(a,run-Vector3.RIGHT*33.,run-Vector3.RIGHT*5.)
				rail(a,run+Vector3.RIGHT*5.,run+Vector3.RIGHT*33.)
			else:rail(a,run-Vector3.RIGHT*(w*.5),run+Vector3.RIGHT*(w*.5))
	# Shore ramp and trussed causeway. Deck heights and ramp profile are shared.
	for pair in [[433.,464.],[464.,528.]]:
		var v=Vector3(620,site.height(Vector2(620,pair[0])),pair[0])
		var w=Vector3(620,site.height(Vector2(620,pair[1])),pair[1])
		var rot=Basis(Vector3.RIGHT,-atan2(w.y-v.y,w.z-v.z))
		a.box((v+w)*.5-rot.y*.364,Vector3(10.,.74,w.distance_to(v)+.02),HULL,rot)
		for x in [-4.94,4.94]:
			rail(a,v+Vector3.RIGHT*x,w+Vector3.RIGHT*x)
			a.box((v+w)*.5+Vector3.RIGHT*x*.85+rot.y*.035,Vector3(.17,.043,w.distance_to(v)),WHITE,rot)
	for i in 5:
		for x in [-4,4]:
			var u=Vector3(620+x,2.9,467+i*12.)
			a.tube(u-Vector3.UP*3.,.78,7.26,COAL)
			a.link(u,u+Vector3(0,-3.14,12),.31,RED)
	# Helideck at (620,555), second deck kept clear along its central lane.
	for i in 72:
		var rot=Basis(Vector3.UP,TAU*i/72.)
		a.box(o+rot*Vector3(0,.036,17.),Vector3(1.51,.042,.46),YELLOW,rot)
	for s in [-1,1]:a.box(o+Vector3(s*3,.04,0),Vector3(1.67,.038,12.),WHITE)
	a.box(o+Vector3.UP*.047,Vector3(6.,.038,1.69),WHITE)
	for i in 3:
		var store=o+Vector3(-25,0,-15+i*15.)
		a.tube(store+Vector3.UP*4.,5.48,8.,WHITE,Basis.IDENTITY,24)
		for y in [.26,3.9,7.94]:a.tube(store+Vector3.UP*y,5.58,.44,RED if y==3.9 else COAL,Basis.IDENTITY,24)
		a.tube(store+Vector3.UP*8.56,.84,1.16,COAL)
		site.block(store.x,store.z,11.14,11.14,13.21)
	var hub=Vector3(704,site.TOP,542)
	for j in 4:
		var v=hub+Vector3.UP*(1.9+j*3.76)
		a.box(v,Vector3(23.-j*2.,3.8,12),WHITE)
		a.box(v,Vector3(23.1-j*2.,2.,12.1),GLASS)
		a.box(v+Vector3.UP*1.87,Vector3(24.-j*2.,.34,13.),COAL)
		for i in 7:a.box(v+Vector3((i-3)*2.71,0,0),Vector3(.22,3.,12.18),WHITE)
	a.box(hub+Vector3(0,2.,6.28),Vector3(16.,2.52,.25),RED)
	a.signboard(hub+Vector3(0,2.,6.46),"SCM    /    OCEAN   01",WHITE,0.,h,.022)
	a.tube(hub+Vector3.UP*19,.19,8.,COAL)
	a.blob(hub+Vector3.UP*23.,Vector3.ONE*2.61,WHITE,16)
	site.block(704,542,24.,13.,30.)
	crane(a,o+Vector3(24,0,16))
	site.block(644,571,6.,6.,32.)
	for i in 6:
		var cargo=Vector3(691+4.6*i,5.46,568)
		var tint=[RED,SAGE,HULL][i%3]
		a.box(cargo,Vector3(3.55,2.91,8.2),tint)
		for n in 14:a.box(cargo+Vector3(0,0,-3.9+n*.6),Vector3(3.74,2.89,.12),tint)
		site.block(cargo.x,cargo.z,3.74,8.2,7.)
	a.part(h).visibility_range_end=1180.
	for i in 16:a.tube(o+Basis(Vector3.UP,TAU*i/16.)*Vector3(0,.125,18.3),.19,.24,WHITE)
	for i in 8:
		for s in [-1,1]:a.box(Vector3(620+s*4.93,5.19,469.+8.*i),Vector3(.19,.21,.53),WHITE)
	a.part(h).material_override=a.bulb_material("73ffff")

static func crane(a,p):
	a.tube(p+Vector3.UP*1.75,3.,3.52,COAL)
	for x in [-1.6,1.6]:
		for z in [-1.6,1.6]:
			a.link(p+Vector3(x,2.,z),p+Vector3(x,24.,z),.19,YELLOW)
			for i in 7:
				var q=p+Vector3(x,2.7+3.*i,z)
				a.link(q,q+Vector3(-2*x,3.,0),.093,YELLOW)
				a.link(q,q+Vector3(0,3.,-2*z),.093,YELLOW)
		a.box(p+Vector3(x,24.,8.),Vector3(.36,.34,31.),YELLOW)
		a.link(p+Vector3(x,24.,-7.),p+Vector3(0,29.,0),.083,COAL)
		a.link(p+Vector3(x,24.,23.),p+Vector3(0,29.,0),.083,COAL)
	for j in 16:a.box(p+Vector3(0,24.,j*2.-7.),Vector3(3.4,.33,.23),YELLOW)
	a.box(p+Vector3(0,23.,-6.),Vector3(4.47,2.14,3.),GREY)
	a.box(p+Vector3(1.79,22.,1.),Vector3(2.49,3.64,4.),YELLOW)
	a.box(p+Vector3(1.79,22.58,1.),Vector3(2.57,1.84,4.18),GLASS)
	a.link(p+Vector3(0,24.,18.),p+Vector3(0,10.,18.),.089,COAL)
	a.tube(p+Vector3(0,9.64,18.),.44,.88,YELLOW)

