extends RefCounted

const STONE=Color("f1e7d5")
const IRON=Color("1a3040")
const WOOD=Color("995a33")
const GOLD=Color("d4a669")

# Normalised ceiling light and planting locations, never executable map scripts.
static func points(i):
	var file="res://mods/sites.scm"
	if FileAccess.file_exists(file):
		var entries=JSON.parse_string(FileAccess.get_file_as_string(file))
		if entries is Dictionary and entries.has(str(i)):return entries[str(i)]
	var rows=[]
	for j in 16:rows.append([cos(j*TAU/16.),sin(j*TAU/16.)])
	return rows

static func tower(a,p):
	for j in 7:
		if j==a.scene.floor_no-1:continue
		var y=j*4.
		a.box(p+Vector3(0,y+1.97,-.2),Vector3(18,3.98,13.93),Color("27495d"))
		a.box(p+Vector3(0,y+3.89,-.27),Vector3(19.2,.26,14.48),STONE)
		for s in [-1,1]:
			for k in 6:
				a.box(p+Vector3(s*(1.9+k*1.29),y+1.87,6.83),Vector3(.108,3.83,.24),IRON)
			for k in 7:a.box(p+Vector3(s*9.13,y+1.87,k*2-6),Vector3(.33,3.8,.26),GOLD)
			a.box(p+Vector3(s*5.46,y+.09,7.53),Vector3(7.46,.21,1.36),STONE)
			a.box(p+Vector3(s*5.46,y+1.14,8.15),Vector3(7.5,.07,.07),IRON)
			for k in 12:a.box(p+Vector3(s*(1.88+k*.65),y+.61,8.15),Vector3(.04,1.03,.04),IRON)
	for s in [-1,1]:
		for j in 5:a.box(p+Vector3(s*(1.76+.18*j),2.*(a.scene.floor_no-1),7.11),Vector3(.09,4.*(a.scene.floor_no-1),.53),WOOD)
		a.palm(p+Vector3(s*5.7,0,12.5),6.3)

static func suite(a,p,i,w):
	if i in [2,5]:
		for s in [-1,1]:
			for j in 17:
				a.tube(p+Vector3(s*(w+.11),.18+j*.234,0),.142,14.36,WOOD.lightened(.034*(j%3)),Basis(Vector3.RIGHT,PI*.5),8)
			for k in 4:
				a.tube(p+Vector3(s*(w+.68),2.,k*4.5-6.75),.18,4.2,WOOD,Basis.IDENTITY,10)
		if i==5:
			for s in [-1,1]:
				for n in 14:a.box(p+Vector3(s*(2.25+n*.58),4.4,8.82),Vector3(.18,.24,4.1),WOOD)
				for n in 3:a.box(p+Vector3(s*(2.43+n*3.4),2.02,10.48),Vector3(.28,4.15,.28),WOOD)
				for j in 13:a.box(p+Vector3(s*6.,.17,7.23+j*.38),Vector3(8.42,.15,.37),WOOD.lightened(.035*(j%4)))
				for j in 4:a.link(p+Vector3(s*(2.6+2.06*j),.18,7.5),p+Vector3(s*(2.6+2.06*j),1.2,11.86),.087,WOOD)
	if i==3:
		for s in [-1,1]:
			for j in 22:a.box(p+Vector3(s*(w-.12),4.22+j*.17,1.54),Vector3(.85,.147,12.2),WOOD)
			for j in 13:a.box(p+Vector3(s*(2.99+j*.36),5.95,7.55),Vector3(.091,3.94,.97),WOOD)
			for j in 9:a.blob(p+Vector3(s*10.51,.21,7.83-j*.69),Vector3(1.15,.56+.42*sin(j),.87),Color("768378"),8)
	for s in [-1,1]:
		for k in 5:
			var spot=p+Vector3(s*(1.48+k*(w-2.)*.23),2.05,6.92)
			a.box(spot,Vector3(.06,3.62,.08),IRON)
		# Slatted headboards and reading sconces.
		for j in 14:a.box(p+Vector3(s*(w-3.04+j*.205),1.44,-6.79),Vector3(.184,2.38,.15),WOOD)
		var pot=p+Vector3(s*(w-1.42),.296,5.63)
		a.tube(pot+Vector3.UP*.35,.27,.68,STONE,Basis.IDENTITY,16,.39)
		for j in 9:
			var leaf=Vector3(sin(2.4*j)*.49,1.43+.4*sin(j),cos(2.4*j)*.49)
			a.link(pot+Vector3.UP*.53,pot+leaf,.021,Color("48774c"))
			a.blob(pot+leaf,Vector3(.16,.29,.135),Color("416c49").lightened(.05*(j%4)),6)
	for j in 4:
		var q=p+Vector3(-w+1.18,.92,.19+1.04*j)
		a.blob(q,Vector3(.78,.158,.58),Color("679b91"),10)
		a.blob(q+Vector3(-.32,.37,.09),Vector3(.28,.51,.47),GOLD if j==1 else STONE,10)
	for j in 7:
		a.box(p+Vector3(w-2.085,.84,-1.34+.694*j),Vector3(.09,1.08,.678),WOOD)
		a.box(p+Vector3(w-2.152,1.19,-1.34+.694*j),Vector3(.042,.035,.23),GOLD)
	for j in 6:
		a.box(p+Vector3(-2.2+j*.83,.316,1.35),Vector3(.051,.007,3.91),STONE)
	for xy in points(i):a.tube(p+Vector3(xy[0]*(w-.63),3.825,xy[1]*6.24),.108,.049,Color("ffedb8"),Basis.IDENTITY,10)

static func summit(a,i):
	if i not in [6,7]:return
	for xy in points(i):a.tube(Vector3(xy[0]*9.,4.025,xy[1]*6.3),.115,.056,GOLD)
	if i==6:
		# Curved observation deck above the western wing.
		for j in 38:
			var angle=j*TAU/38.
			var r=Basis(Vector3.UP,angle)
			var q=Vector3(-7.,9.,.64)+r.z*5.
			a.box(q,Vector3(.87,.64,.34),STONE,r)
			a.box(q+Vector3.UP*.56,Vector3(.89,.064,.11),IRON,r)
			a.box(q+Vector3.UP*.36,Vector3(.053,.43,.048),IRON,r)
		a.tube(Vector3(-7,8.97,.64),5.,.28,Color("298ca1"),Basis.IDENTITY,40)
		for x in [-12.,-4.]:a.tube(Vector3(x,4.36,.1),.29,8.83,STONE)
		a.tube(Vector3(5,9.3,-1),2.36,1.5,STONE,Basis.IDENTITY,32)
		a.blob(Vector3(5,10.17,-1),Vector3(2.4,2.49,2.4),Color("ded9d1"),24)
		for k in 12:a.box(Vector3(5,10.53,-1)+Basis(Vector3.UP,TAU*k/12).z*2.35,Vector3(.056,.84,.056),IRON)
	else:
		for j in 22:
			a.box(Vector3(-10.+j*.87,8.81,4.67),Vector3(.19,.28,7.5),GOLD)
		for s in [-1,1]:
			for j in 4:a.box(Vector3(s*9.91,6.37,7.41-j*.47),Vector3(.22,4.58,.22),IRON)
			for j in 7:
				a.tube(Vector3(s*12.61,.68,j*1.56-3.),.48,1.32,STONE,Basis.IDENTITY,10,.61)
				a.blob(Vector3(s*12.61,1.61,j*1.56-3.),Vector3(.87,1.16,.81),Color("45804d"),10)
