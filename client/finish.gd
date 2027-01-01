extends RefCounted

const ALLOY=Color("a5b1b8")
const GRAPHITE=Color("253443")
const DARK=Color("10181e")
const BRASS=Color("c39148")
const AX=Basis(Vector3.RIGHT,PI*.5)
const CROSS=Basis(Vector3.BACK,PI*.5)

static func lamp(a,obj,p,size,tint):
	a.blob(p,size,Color.WHITE,10)
	var node=a.part(obj)
	node.material_override=a.bulb_material(tint)
	return node

static func brakes(a,car,k):
	var fit=preload("res://detailing.gd").FIT[k]
	for hub in car.get_meta("wheels"):
		var s=signf(hub.position.x)
		var r=hub.position.y
		var face=s*minf(.147,fit[4]-absf(hub.position.x)+.008)
		for j in 28:
			var spin=Basis(Vector3.RIGHT,TAU*j/28.)
			var p=spin*Vector3(0,r*.565,0)
			a.tube(p+Vector3.RIGHT*face,.011,.006,DARK,CROSS,6)
			if j%2==0:a.link(p*.819+Vector3.RIGHT*face,p*1.08+Vector3(face,0,.026),.004,GRAPHITE,5)
		var ring=a.part(hub)
		ring.visibility_range_end=18.
		for j in 7:
			var spin=Basis(Vector3.RIGHT,signf(hub.position.z)*1.5+(j-3)*.125)
			a.box(spin*Vector3(face,r*.51,0),Vector3(.028,r*.253,.038),Color("bc422a") if k in [0,2,10] else BRASS,spin)
		# Flush before the next disc. A caliper steers but never spins with a rim.
		var caliper=a.part(car,hub.position)
		caliper.name="Caliper_"+str(hub.name)
		caliper.visibility_range_end=23.
		hub.set_meta("caliper",caliper)
	for s in [-1,1]:
		var pipes=2 if k in [2,10] else 1
		if k!=7:
			for j in pipes:
				var p=Vector3(s*(fit[2]*.94-.126*j),.253 if k<6 or k==10 else .344,fit[0]+.024)
				a.tube(p,.061,.16,ALLOY,AX,16)
				a.tube(p+Vector3.BACK*.081,.049,.008,DARK,AX,16)
		# Sill insert and rubber edging, inside the wheelbase.
		var w=fit[4]-.028
		var y=.236 if k in [0,2,10] else .373
		a.link(Vector3(w*s,y,-.87),Vector3(w*s,y,.84),.028,GRAPHITE)
		a.link(Vector3(w*s,y+.021,-.86),Vector3(w*s,y+.021,.82),.012,ALLOY)
	a.part(car).visibility_range_end=32.

static func boat(a,ship,k):
	var profile=a.HULL[k]
	var w=profile[1]
	var h=profile[2]
	var l=profile[0]
	if k==11:
		for s in [-1,1]:
			a.link(Vector3(.31*s,.41,1.04),Vector3(.31*s,.51,1.18),.025,ALLOY)
			a.link(Vector3(.31*s,.51,1.18),Vector3(.31*s,.41,1.33),.025,ALLOY)
	else:
		for s in [-1,1]:
			for z in [-.12,.21,.38]:
				var p=Vector3(w*s*(.81 if z<0. else .872),h*1.016,l*z)
				a.box(p,Vector3(.099,.033,.29),GRAPHITE)
				for m in [-1,1]:a.tube(p+Vector3(0,.039,m*.067),.022,.075,ALLOY)
				a.link(p+Vector3(0,.08,-.166),p+Vector3(0,.08,.166),.022,ALLOY)
			var corner=Vector3(s*w*.867,h*1.043,.31*l)
			a.blob(corner,Vector3(.09,.064,.151),GRAPHITE,10)
			if k in [5,12,13]:
				for z in [.27,.38]:
					var anchor=Vector3(s*w*.916,h*1.14,l*z)
					var top=anchor+Vector3(.105*w*s,-.192,0)
					a.link(anchor,top,.019,GRAPHITE)
					a.blob(top-Vector3.UP*.343,Vector3(.144,.416,.144),Color("e5ebe8"),14)
					for y in [-.641,-.043]:a.tube(top+Vector3.UP*y,.114,.069,GRAPHITE)
	a.part(ship).visibility_range_end=75.
	if k!=11:
		for s in [-1,1]:lamp(a,ship,Vector3(s*w*.867,h*1.043+.045,.31*l),Vector3(.071,.044,.116),"f32b16" if s<0 else "13db8b")

static func rig(a,obj):
	for side in [-1,1]:
		a.box(Vector3(side*.436,-.411,.61),Vector3(.167,.276,3.54),GRAPHITE)
		for z in [-.71,.12,.87,1.58,2.1]:
			a.box(Vector3(0,-.413,z),Vector3(.96,.192,.099),GRAPHITE)
		var tank=Vector3(.867*side,-.58,.151)
		a.tube(tank,.341,1.35,ALLOY,AX,24)
		for z in [-.55,-.33,.33,.55]:a.tube(tank+Vector3.BACK*z,.352,.062,GRAPHITE,AX,24)
		a.tube(tank+Vector3(side*.203,.271,.13),.089,.046,DARK)
		a.box(Vector3(side*.865,-.229,.115),Vector3(.616,.05,1.39),GRAPHITE)
		for j in 14:a.box(Vector3(side*.86,-.191,-.5+j*.093),Vector3(.565,.013,.024),ALLOY)
		for i in 16:
			var rot=Basis(Vector3.RIGHT,(i-7.5)*.178)
			a.box(Vector3(.89*side,-.75,1.6)+rot*Vector3.UP*.582,Vector3(.74,.054,.116),DARK,rot)
		for z in [1.24,1.91]:
			a.tube(Vector3(.57*side,-.56,z),.097,.35,GRAPHITE)
			a.tube(Vector3(.57*side,-.353,z),.061,.12,ALLOY)
		a.box(Vector3(.894*side,-.879,2.21),Vector3(.637,.52,.056),DARK)
		for j in 7:a.box(Vector3(side*(.636+.081*j),-.503,2.39),Vector3(.067,.098,.019),Color("d83e1f") if j<5 else Color("fdb739"))
		var last=Vector3(.17*side,.62,-.54)
		for j in 60:
			var f=(j+1)/60.
			var p=Vector3(.17*side+.062*sin(f*TAU*8.),.62-.83*f-.24*sin(PI*f)+.061*cos(f*TAU*8.),-.54+f*1.27)
			a.link(last,p,.017,BRASS if side<0 else DARK,6)
			last=p
	a.tube(Vector3(0,-.754,1.6),.105,1.84,GRAPHITE,CROSS)
	a.blob(Vector3(0,-.754,1.6),Vector3(.226,.221,.216),DARK,12)
	a.link(Vector3(0,-.52,-1.03),Vector3(0,-.75,1.6),.083,ALLOY)
	a.box(Vector3(0,-.214,1.49),Vector3(1.,.139,1.12),DARK)
	a.tube(Vector3(0,-.082,1.5),.484,.149,GRAPHITE,Basis.IDENTITY,28)
	a.tube(Vector3(0,.018,1.5),.093,.103,ALLOY)
	a.part(obj).name="Chassis"

static func imported(a,obj,id):
	var wheels=[]
	if id=="g2020s":
		# This asset contains only the front pair and a tailgate spare.
		for side in ["l","r"]:
			var copy=obj.get_node("wheel_"+side+"f").duplicate()
			copy.name="wheel_"+side+"r"
			copy.position.z=1.583
			copy.set_meta("pivot",copy.position)
			obj.add_child(copy)
	if id=="vofh4":rig(a,obj)
	for wheel in obj.get_children():
		if not str(wheel.name).begins_with("wheel_"):continue
		wheels.append(wheel)
		var bounds=wheel.mesh.get_aabb()
		var radius=bounds.size.y*.5
		wheel.set_meta("radius",radius)
		if id!="dozerb" and id!="tral4":
			wheel.position.y=-obj.position.y-bounds.position.y
			wheel.set_meta("pivot",wheel.position)
		if id=="mi35m" or id=="bf400":continue
		var s=signf(wheel.position.x)
		var x=bounds.end.x if s>0 else bounds.position.x
		var center=Vector3(x,0,0)
		a.tube(center,radius*.216,.023,GRAPHITE,CROSS,14)
		for j in 8:
			var p=center+Basis(Vector3.RIGHT,TAU*j/8.)*Vector3.UP*radius*.162
			a.tube(p+Vector3.RIGHT*.016*s,.016,.024,ALLOY,CROSS,6)
		a.part(wheel).visibility_range_end=26.
	obj.set_meta("wheels",wheels)
	if id=="mi35m":
		lamp(a,obj,Vector3(.084,3.521,11.63),Vector3(.101,.084,.118),"ff4723").name="Beacon"
		for s in [-1,1]:
			a.link(Vector3(s*1.55,-1.13,.91),Vector3(s*.61,-.53,.39),.097,GRAPHITE)
			a.link(Vector3(s*1.54,-1.13,.91),Vector3(s*.78,-.51,1.32),.041,ALLOY)
			a.tube(Vector3(s*.385,-.826,-5.27),.134,.207,GRAPHITE,AX,16)
			a.part(obj)
			lamp(a,obj,Vector3(s*.385,-.826,-5.38),Vector3(.095,.095,.037),"fff3cf")
		var rotor=obj.get_node("rotor_main")
		var disc=MeshInstance3D.new()
		disc.mesh=PlaneMesh.new()
		disc.mesh.size=Vector2(16.26,16.26)
		disc.name="Slipstream"
		disc.position=rotor.position+Vector3.UP*.2
		var blur=ShaderMaterial.new()
		blur.shader=preload("res://rotor.gdshader")
		disc.material_override=blur
		disc.cast_shadow=0
		disc.hide()
		obj.add_child(disc)
	if id in ["mule","flatbed","vofh4","g2020s","bf400"]:
		var size=obj.get_meta("bounds")
		var rear=size.end.z+.006
		if id=="flatbed":rear=5.39
		if id=="g2020s":rear=2.53
		if id=="bf400":rear=1.022
		var y={"mule":-.13,"flatbed":-.074,"vofh4":-.508,"g2020s":.174,"bf400":.28}[id]
		var w={"mule":1.12,"flatbed":1.035,"vofh4":.82,"g2020s":.803,"bf400":.049}[id]
		var root=obj
		if id=="flatbed":
			root=obj.get_node("tiltbed")
			rear-=root.position.z
			y-=root.position.y
		for s in [-1,1]:
			var p=Vector3(s*w,y,rear)
			a.box(p,Vector3(.089 if id=="bf400" else .21,.058,.048),Color.WHITE)
		var light=a.part(root)
		light.material_override=a.bulb_material("ff2b0d")
		obj.set_meta("stops",light)
		light.hide()
	if id in ["urchin","ordc","dozerb","fxho"]:
		var point={"urchin":Vector3(20.,6.,69.),"ordc":Vector3(46.,15.,12.),"dozerb":Vector3(2.49,1.02,2.),"fxho":Vector3(.48,.23,.47)}[id]
		var r=clampf(point.x*.032,.034,.56)
		for s in [-1,1]:
			var p=point*Vector3(s,1.,1.)
			a.link(p-Vector3.UP*4.*r,p,r*.29,ALLOY)
			a.part(obj)
			lamp(a,obj,p,Vector3.ONE*r,"e83d14" if s<0 else "43ffa5")

static func aviation(a,ship,tip):
	for s in [-1,1]:
		var p=tip*Vector3(s,1,1)
		lamp(a,ship,p,Vector3(.06,.064,.103),"ff3121" if s<0 else "16df8a")
		for i in 3:
			var root=p+Vector3(-s*(.64+i*.76),-.055,.12)
			a.link(root,root+Vector3(0,-.015,.45),.021,ALLOY)
		a.part(ship)

static func meridian(a,ship):
	for s in [-1,1]:
		var hub=Vector3(s*3.17,-.27,0)
		for j in 32:
			var rot=Basis(Vector3.BACK,TAU*j/32.)
			var radial=rot*Vector3.UP
			var blade=hub+radial*1.226
			a.box(blade+Vector3.BACK*8.27,Vector3(.208,.068,.51),ALLOY if j%4 else GRAPHITE,rot)
			for z in [-2.722,3.37,5.51]:
				a.tube(hub+radial*(1.487 if z>5. else 1.402)+Vector3.BACK*z,.031,.047,GRAPHITE,rot,6)
		for z in [-1.6,-.19,1.23,2.66]:
			for n in 9:
				var rot=Basis(Vector3.BACK,(n-4)*.123)
				var p=hub+rot*Vector3.UP*1.39+Vector3.BACK*z
				a.box(p,Vector3(.151,.046,.68),GRAPHITE,rot)
				for j in 5:a.box(p+Vector3.BACK*(.115*j-.23),Vector3(.148,.087,.033),ALLOY,rot*Basis(Vector3.RIGHT,.32))
		for i in 4:
			var p=Vector3(s*1.26,.19+i*.134,8.17)
			a.link(p,p+Vector3(s*.34,0,0),.027,BRASS)
	a.part(ship).visibility_range_end=96.
