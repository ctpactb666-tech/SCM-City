extends RefCounted

const W=Color("f4f3ea")
const SKIN=Color("b8c5cb")
const INK=Color("18324a")
const SKY=Color("38667c")
const METAL=Color("61727e")
const ROAD=Color("434c55")
const GOLD=Color("ffb446")

static func build(site):
	var a=site.a
	var root=Node3D.new()
	root.name="FoothillInternational"
	site.root.add_child(root)
	var bounds=site.AIRFIELD
	a.box(Vector3(bounds.get_center().x,-.21,bounds.get_center().y),Vector3(bounds.size.x,.4,bounds.size.y),Color("8b9292"))
	# Parallel GA strip and two taxiway connectors.
	a.box(Vector3(-332,-.038,-860),Vector3(32,.087,146),ROAD)
	for side in [-1,1]:
		var z=-860+side*56
		a.box(Vector3(-313,.001,z),Vector3(6.11,.013,16.),ROAD)
		a.box(Vector3(-332+side*13,.017,-860),Vector3(.32,.021,143.),W)
		for j in 8:a.box(Vector3(-340+j*2.35,.021,-860+side*65.),Vector3(1.11,.025,7.),W)
		a.box(Vector3(-310,.051,z),Vector3(43,.027,.22),GOLD)
	for i in 12:a.box(Vector3(-332,.021,i*10-915),Vector3(.32,.025,5.),W)
	# Vehicle court has a through lane on the right, a turning circle and a lay-by.
	a.box(Vector3(-192,.006,-803),Vector3(15,.033,53.8),ROAD)
	a.box(Vector3(-208,.008,-831),Vector3(47,.033,17),ROAD)
	var center=Vector3(-223,0,-831)
	a.tube(center+Vector3.UP*.009,23.,.04,ROAD,Basis.IDENTITY,64)
	a.tube(center+Vector3.UP*.038,13.16,.11,SKIN,Basis.IDENTITY,64)
	a.tube(center+Vector3.UP*.107,12.58,.087,Color("567e49"),Basis.IDENTITY,64)
	a.tube(center+Vector3.UP*.447,7.88,.62,W,Basis.IDENTITY,52)
	a.tube(center+Vector3.UP*.764,7.39,.054,Color("378eaa"),Basis.IDENTITY,52)
	for i in 40:
		var rot=Basis(Vector3.UP,TAU*i/40.)
		a.box(center+rot*Vector3(0,.068,18.22),Vector3(1.65,.027,.18),W,rot)
		if i%2:continue
		var prev=center+rot*Vector3(0,.82,5.86)
		for j in range(1,9):
			var t=j/8.
			var point=center+rot*Vector3(0,.8+sin(PI*t)*(3.1+.61*cos(i*3.)),5.86-5.3*t)
			a.link(prev,point,.072,Color("b1edf0"),5)
			prev=point
	site.block(-223,-831,15.77,15.77,4.7)
	for s in [-1,1]:
		a.box(Vector3(-192+s*6.92,.048,-799),Vector3(.22,.017,44.),W)
		for i in 4:
			var x=-223+s*(8.1+i*.7)
			a.orchard.bush(Vector3(x,.119,-831+cos(i*3.4)),.9,Color("226044"),true)
	for i in 5:a.box(Vector3(-192,.045,-781-i*4.9),Vector3(.18,.023,2.4),W)
	for i in 12:
		a.box(Vector3(-239+3.36*i,.018,-792),Vector3(.115,.025,9.),W)
		a.box(Vector3(-239+3.36*i,.018,-804),Vector3(.115,.025,7.),W)
		a.box(Vector3(-200+i*1.35,.07,-815),Vector3(.72,.023,3.8),W)
	for x in [-180,-248]:
		for i in 5:
			var z=-788-i*12
			site.plant("tree_oak" if i%2 else "tree_birch",x,z,8.5+sin(i))
			site.plant("bush_lrg",x-1.6,z-3.,2.8)
			site.block(x,z,1.,1.,9.)
	for i in 9:
		var x=-248+i*6
		a.box(Vector3(x,.032,-899),Vector3(.18,.03,40.),GOLD)
		for j in 5:a.box(Vector3(x+1.6,.035,-921+j*1.72),Vector3(1.22,.029,.15),W)
	a.part(root).visibility_range_end=1010.
	terminal(site,root)
	tower(site,root)
	for i in 14:
		var x=-250+i*4.8
		var at=Vector3(x,10.25,-875.71)
		a.box(at,Vector3(3.42,1.08,1.56),METAL)
		for j in 2:a.tube(at+Vector3(1.7*j-.826,.58,0),.614,.13,INK,Basis.IDENTITY,16)
	a.part(root).visibility_range_end=300.
	for j in 2:
		var aircraft=preload("res://bushplane.gd").new(site.g)
		var plane=aircraft.model
		plane.reparent(root)
		plane.position=Vector3(-241+34*j,2.295,-904-j*12.)
		plane.rotation.y=1.27+j*.31
		plane.show()
		site.block(plane.position.x,plane.position.z,11.,14.,5.)
	for i in 18:
		for s in [-1,1]:a.tube(Vector3(-332+s*14,.119,-928+i*8),.142,.23,W)
	a.part(root).material_override=a.bulb_material("aef4ff")

static func terminal(site,root):
	var a=site.a
	# Ribbed barrel vault with an inset glass curtain wall and sun fins.
	var o=Vector3(-219,0,-865)
	site.block(o.x,o.z,76.,23.,16.8)
	a.box(o+Vector3.UP*4.74,Vector3(76.,9.48,22.64),SKY)
	for i in 39:
		var at=o+Vector3(-38.+2.*i,0,11.38)
		a.box(at+Vector3.UP*4.7,Vector3(.126,9.4,.31),INK)
		a.box(at+Vector3(0,7.37,.136),Vector3(.09,3.59,.48),W)
		if i%7<2:
			a.box(at+Vector3(0,2.23,.23),Vector3(1.89,4.46,.18),INK)
			a.box(at+Vector3(0,2.14,.36),Vector3(1.65,3.99,.13),GLASS_COLOR)
			a.box(at+Vector3(0,1.39,.46),Vector3(1.75,.081,.09),SKIN)
		if i%4==1:
			var foot=at+Vector3.BACK*3.25
			a.tube(foot+Vector3.UP*1.54,.18,3.1,SKIN)
			for s in [-1.,1.]:a.link(foot+Vector3.UP*3.02,foot+Vector3(s*1.55,5.,.53),.14,W)
	for y in [4.67,9.5]:
		a.box(o+Vector3.UP*y,Vector3(77.8,.38,23.71),W)
	a.box(o+Vector3(0,5.,13.4),Vector3(78.,.31,6.53),SKIN)
	for i in 10:a.box(o+Vector3(0,5.18,11.4+i*.52),Vector3(77.,.065,.26),W)
	for j in 23:
		var t=j*PI/22.
		var rib=o+Vector3(0,9.58+6.6*sin(t),-11.92*cos(t))
		a.box(rib,Vector3(78.1,.2,1.85),W if j<6 or j>16 else SKY,Basis(Vector3.RIGHT,-atan2(6.6*cos(t),11.92*sin(t))))
		if j==0:continue
		var last=o+Vector3(0,9.58+6.6*sin(t-PI/22.),-11.92*cos(t-PI/22.))
		for k in 14:
			var off=Vector3(k*6.-39.,.19,0)
			a.link(rib+off,last+off,.136,W)
	for s in [-1,1]:
		var side=o+Vector3.RIGHT*s*38.06
		for i in 22:
			var t=i*PI/22.
			var u=(i+1)*PI/22.
			a.tri(side+Vector3.UP*9.39,side+Vector3(0,9.58+6.6*sin(t),-11.92*cos(t)),side+Vector3(0,9.58+6.6*sin(u),-11.92*cos(u)),SKY,Vector3.RIGHT*s)
		for j in range(-10,11,2):
			var high=6.6*sqrt(1.-pow(j/11.92,2.))
			a.box(side+Vector3(0,9.48+.5*high,j),Vector3(.22,high,.16),W)
	a.box(o+Vector3(0,7.18,11.84),Vector3(46.,2.86,.47),INK)
	a.signboard(o+Vector3(0,7.2,12.13),"SCM    /    СЕВЕРНЫЙ     •     ТЕРМИНАЛ   1",W,0.,root,.039)
	for i in 3:
		var foot=o+Vector3(i*25-25,0,16.9)
		a.box(foot+Vector3.UP*4.93,Vector3(7.7,.84,.21),INK)
		a.signboard(foot+Vector3(0,4.92,.143),["ПРИЛЁТ","↑    ВЫЛЕТ","ТАКСИ    →"][i],GOLD,0.,root,.014)
		var pier=o+Vector3(i*24-24,4.,-19.)
		a.box(pier,Vector3(4.,3.68,16.),SKIN)
		a.box(pier,Vector3(4.09,2.09,15.33),SKY)
		for k in 12:a.box(pier+Vector3(0,0,k*1.24-7.1),Vector3(4.2,3.71,.12),INK)
		a.tube(pier+Vector3(0,0,-8.),2.77,4.24,INK,Basis.IDENTITY,20)
		a.tube(pier+Vector3(0,-3.,-8.),.86,2.,METAL)
		site.block(pier.x,pier.z,5.45,21.5,6.5)
	a.part(root).visibility_range_end=1030.
	for i in 10:a.box(o+Vector3((i-4.5)*7.8,4.811,16.5),Vector3(6.48,.06,.12),W)
	a.part(root).material_override=a.bulb_material("ffe3a6")

const GLASS_COLOR=Color("456a76")
static func tower(site,root):
	var a=site.a
	var o=Vector3(-258,0,-820)
	site.block(o.x,o.z,9.,9.,45.)
	a.loft(o,[[0,4,4,0],[4,3.88,3.88,0],[5,3.04,3.04,0],[25,2.25,2.25,0],[29,6,6,0],[30,6.1,6.1,0]],SKIN,16)
	a.tube(o+Vector3.UP*32.,5.9,4.68,SKY,Basis.IDENTITY,16,7.2)
	for j in 16:
		var d=Vector3(sin(PI*j/8.),0,cos(PI*j/8.))
		a.link(o+d*5.89+Vector3.UP*29.8,o+d*7.26+Vector3.UP*34.54,.108,INK)
		a.link(o+d*2.67+Vector3.UP*5.,o+d*2.29+Vector3.UP*25.,.067,W)
	for y in [29.9,34.49]:a.tube(o+Vector3.UP*y,7.68,.46,W,Basis.IDENTITY,32)
	a.tube(o+Vector3.UP*35.39,5.1,1.46,INK,Basis.IDENTITY,24)
	a.link(o+Vector3.UP*36.,o+Vector3.UP*44.,.18,W)
	for j in 4:a.tube(o+Vector3.UP*(36.5+j*2.),.207,.97,Color("db4d39"))
	a.part(root).visibility_range_end=1110.
	a.tube(o+Vector3.UP*44.1,.25,.38,W)
	a.part(root).material_override=a.bulb_material("ff4736")

