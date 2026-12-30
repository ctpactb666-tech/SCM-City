extends RefCounted

# A single source for character props and the rotating display.
const BLACK=Color("171d23")
const SLOT=Color("090f15")
const IRON=Color("45505a")
const RUBBER=Color("25292b")
const LIP=Color("889298")
const TRIM=Color("c18949")
const TAN=Color("937d5d")
const GLASS=Color("3fa6b6")
const IDS=["P9","R4","M6"]
const SIZE=[18,24,30]
const PACK=[36,48,60]
const PRICE=[90,160,210]
const LIMIT=[360,480,600]
const CAPTION=["Пистолетные","Карабинные","Автоматные"]
var a
var detail=false
var k
var node

static func initial(guns):
	var result=[]
	for i in 3:result.append([SIZE[i],PACK[i]] if i in guns else [0,0])
	return result
static func checked(arr,guns):
	if not arr is Array or arr.size()!=3:return []
	var out=[]
	for i in 3:
		if not arr[i] is Array or arr[i].size()!=2:return []
		for value in arr[i]:
			if not (value is float or value is int) or not is_finite(value) or value<0 or value>LIMIT[i] or value!=floor(value):return []
		if arr[i][0]>SIZE[i] or arr[i][0]+arr[i][1]>LIMIT[i] or i not in guns and arr[i][0]+arr[i][1]!=0:return []
		out.append([int(arr[i][0]),int(arr[i][1])])
	return out

func build(art,index,display):
	k=index
	a=art
	detail=display
	node=Node3D.new()
	node.name=IDS[k]
	var id="Prop"+str(k)+str(display)
	if not a.cache.has(id):
		handle()
		if k==0:pistol()
		else:longarm()
	var shell=a.part(node,Vector3.ZERO,id)
	shell.name="Body"
	if not a.cache.has("finish"):
		var m=a.paint.duplicate()
		m.metallic=.29
		m.roughness=.36
		a.cache["finish"]=m
	shell.material_override=a.cache["finish"]
	if display:
		for s in [-1,1]:
			a.signboard(Vector3(s*(.021 if not k else .032),.041 if not k else .021,-.078 if not k else -.134),IDS[k]+"   /   SCM",Color("d4d7cf"),s*PI/2,node,.00019 if not k else .00025)
	return node

# Bevel the outline in the local Z/Y plane. The insets and end faces use
# separate normals to keep a crisp highlight along the machined edge.
func shell(points,w,c,bevel=.003):
	var path=PackedVector2Array()
	for i in range(0,points.size(),2):path.append(Vector2(points[i],points[i+1]))
	var poly=Geometry2D.triangulate_polygon(path)
	var sign_n=1. if Geometry2D.is_polygon_clockwise(path) else -1.
	var rim=[]
	for i in path.size():
		var v=(path[i]-path[i-1]).normalized().orthogonal()
		var u=(path[(i+1)%path.size()]-path[i]).normalized().orthogonal()
		rim.append(path[i]+(u+v).normalized()*sign_n*bevel)
	for i in path.size():
		var p=path[i-1]
		var q=path[i]
		var n=Vector3(0,q.x-p.x,p.y-q.y).normalized()*sign_n
		var b=w-bevel
		a.quad(Vector3(-b,p.y,p.x),Vector3(b,p.y,p.x),Vector3(b,q.y,q.x),Vector3(-b,q.y,q.x),c,n)
		for s in [-1,1]:
			var r=rim[i-1]
			var t=rim[i]
			a.quad(Vector3(s*b,p.y,p.x),Vector3(s*w,r.y,r.x),Vector3(s*w,t.y,t.x),Vector3(s*b,q.y,q.x),c.lightened(.084),(n+Vector3.RIGHT*s).normalized())
	for s in [-1,1]:
		for i in range(0,poly.size(),3):
			var p=rim[poly[i]]
			var q=rim[poly[i+1]]
			var r=rim[poly[i+2]]
			a.tri(Vector3(w*s,p.y,p.x),Vector3(w*s,q.y,q.x),Vector3(w*s,r.y,r.x),c,Vector3.RIGHT*s)
func pin(x,y,z,r):
	a.link(Vector3(-x,y,z),Vector3(x,y,z),r,LIP,10)
	if detail:a.link(Vector3(-x-.0004,y,z),Vector3(x+.0004,y,z),r*.56,SLOT,6)
func shaft(y,start,end,r,col):
	a.link(Vector3(0,y,start),Vector3(0,y,end),r,col,24 if detail else 12)
func handle():
	shell([.031,.02,.036,-.018,.06,-.121,.048,-.131,-.009,-.126,-.035,-.025,-.027,.011],.022,RUBBER)
	shell([.06,-.118,.064,-.136,-.01,-.136,-.013,-.122],.023,IRON)
	for s in [-1,1]:
		for j in (13 if detail else 6):
			var y=j*(.006 if detail else .013)
			a.box(Vector3(s*.022,-.036-y,.003+y*.246),Vector3(.002,.003,.042),BLACK,Basis(Vector3.RIGHT,-.09))
		a.link(Vector3(s*.0225,-.05,-.015),Vector3(s*.0225,-.105,-.002),.0014,IRON)
	pin(.023,-.026,.018,.004)
	pin(.023,-.112,.032,.003)
	var arc=[Vector3(0,.01,-.096),Vector3(0,-.038,-.087),Vector3(0,-.05,-.074),Vector3(0,-.048,-.012)]
	for j in 3:a.link(arc[j],arc[j+1],.005,BLACK)
	a.link(Vector3(0,.012,-.048),Vector3(0,-.019,-.045),.005,IRON)
	a.link(Vector3(0,-.019,-.045),Vector3(0,-.035,-.056),.004,IRON)
func pistol():
	shell([.042,.031,.048,.002,.025,-.009,-.112,-.004,-.157,.005,-.162,.027],.019,BLACK)
	shell([.044,.022,.044,.058,.032,.068,-.172,.068,-.189,.058,-.19,.023],.020,IRON,.004)
	shaft(.044,-.177,-.21,.0155,BLACK)
	shaft(.044,-.21,-.212,.013,LIP)
	shaft(.044,-.212,-.213,.01,SLOT)
	for s in [-1,1]:
		for j in 10:
			a.box(Vector3(s*.0202,.042,.032-.005*j),Vector3(.002,.030,.0026),BLACK,Basis(Vector3.RIGHT,.29))
		for j in 5:a.box(Vector3(s*.0202,.042,-.13-.006*j),Vector3(.002,.026,.003),RUBBER,Basis(Vector3.RIGHT,.29))
		a.box(Vector3(.021*s,.018,-.033),Vector3(.005,.009,.038),RUBBER)
		a.box(Vector3(.011*s,.072,.022),Vector3(.011,.013,.021),BLACK)
		a.box(Vector3(.011*s,.073,.033),Vector3(.004,.004,.002),LIP)
	a.box(Vector3(0,.073,-.166),Vector3(.007,.012,.014),BLACK)
	a.box(Vector3(0,.074,-.158),Vector3(.004,.006,.003),Color("f46931"))
	a.box(Vector3(.012,.062,-.068),Vector3(.018,.014,.053),BLACK)
	a.box(Vector3(.013,.062,-.07),Vector3(.017,.015,.045),LIP)
	pin(.021,.007,-.009,.005)
func longarm():
	var sand=k==2
	var color=TAN if sand else IRON
	var end=-.55 if sand else -.72
	var fore=-.399 if sand else -.485
	shaft(.044,fore+.05,end+.013,.018,BLACK)
	shaft(.044,end+.072,end,.025,IRON)
	shaft(.044,end,end-.001,.017,SLOT)
	for j in 4:shaft(.044,end+.014*j+.002,end+.014*j+.008,.026,BLACK)
	shell([.058,.06,.053,-.007,.008,-.019,-.085,-.009,-.098,-.041,-.189,-.036,-.223,.012,-.22,.075,.016,.075],.029,color,.005)
	shell([.043,.03,.039,.077,-.208,.077,-.239,.054,-.215,.029],.031,BLACK)
	shaft(.041,.045,.268,.025,IRON)
	shell([.106,.075,.324,.072,.345,.051,.341,.007,.257,.008,.221,.024,.122,.027],.032,color,.006)
	shell([.343,.037,.339,-.068,.31,-.069,.186,.018,.239,.026,.314,-.025,.314,.031],.025,color,.004)
	shell([.334,.071,.357,.066,.358,-.075,.333,-.073],.035,RUBBER)
	for j in 9:a.box(Vector3(0,.056-j*.014,.358),Vector3(.058,.006,.005),BLACK)
	shell([-.199,.069,fore+.014,.069,fore,.045,fore,-.006,fore+.024,-.023,-.214,-.023],.035,color,.006)
	for j in (16 if sand else 24):
		a.box(Vector3(0,.081,.017-.02*j),Vector3(.038,.012,.013),BLACK,Basis.IDENTITY,.84)
	for s in [-1,1]:
		a.box(Vector3(s*.031,.054,-.089),Vector3(.004,.022,.146),IRON)
		a.box(Vector3(s*.034,.055,-.092),Vector3(.004,.012,.105),SLOT)
		for j in (6 if sand else 9):
			for row in [0,1]:
				var p=Vector3(s*.035,.047-row*.029,-.238-.027*j)
				a.link(p,p+Vector3.BACK*.011,.006,SLOT)
		for j in 7:a.box(Vector3(.035*s,-.008,-.235-j*.022),Vector3(.007,.027,.009),RUBBER)
		a.box(Vector3(.032*s,.006,-.031),Vector3(.01,.009,.046),BLACK,Basis(Vector3.RIGHT,.25))
		if sand:a.box(Vector3(.032*s,.055,.23),Vector3(.004,.012,.118),RUBBER)
	for z in [-.028,-.195,.017]:pin(.033,.014,z,.006)
	# Ribbed magazine, with a different silhouette for each prop.
	var last=[]
	for j in 9:
		var u=j/8.
		var z=-.144-u*.019-u*u*(.055 if sand else .012)
		var y=-.029-u*(.199 if sand else .146)
		var line=[Vector3(-.022,y,z-.035),Vector3(.022,y,z-.035),Vector3(.022,y,z+.035),Vector3(-.022,y,z+.035)]
		if j>0:
			for m in 4:a.quad(last[m-1],last[m],line[m],line[m-1],RUBBER if j<8 else IRON,[Vector3.LEFT,Vector3.FORWARD,Vector3.RIGHT,Vector3.BACK][m])
			for s in [-1,1]:
				for n in [-.021,0,.021]:
					var off=Vector3(.023*s,0,n)
					a.link(last[0].lerp(last[2],.5)+off,Vector3(0,y,z)+off,.0023,IRON,5)
		last=line
	a.quad(last[0],last[1],last[2],last[3],BLACK,Vector3.DOWN)
	if sand:
		shell([.0,.084,.0,.108,-.123,.108,-.134,.084],.03,BLACK)
		for s in [-1,1]:
			a.link(Vector3(s*.024,.106,-.08),Vector3(s*.024,.156,-.087),.008,IRON)
		a.link(Vector3(-.024,.156,-.087),Vector3(.024,.156,-.087),.008,IRON)
		a.blob(Vector3(0,.122,-.082),Vector3.ONE*.004,Color("ff6938"))
	else:
		shaft(.139,.061,-.225,.026,BLACK)
		for j in [.037,-.121]:
			a.box(Vector3(0,.101,j),Vector3(.033,.043,.033),IRON)
			shaft(.139,j+.01,j-.01,.033,IRON)
		for j in [.079,-.221]:
			shaft(.139,j+.023,j-.022,.04,BLACK)
			shaft(.139,j+.016,j+.012,.041,TRIM)
			shaft(.139,j+.0235,j-.0225,.031,GLASS)
		a.tube(Vector3(0,.173,-.061),.022,.028,IRON)
		a.tube(Vector3(0,.186,-.061),.023,.008,BLACK)
