extends RefCounted
var model=Node3D.new()
var prop
var ailerons=[]
var elevator
var fin
const AX=Basis(Vector3.RIGHT,PI/2)
const YELLOW=Color("f9a51f")
const STEEL=Color("bdcbd5")
const RED=Color("cd3d27")
const INK=Color("1a2733")
const GLASS=Color("214462")
func _init(g):
	g.add_child(model)
	model.name="Albatross"
	model.hide()
	var a=g.art
	var last=[]
	for row in [[-4.23,.33,.32,0],[-4.02,.58,.54,0],[-2.63,.69,.66,0],[-2.01,.81,.82,.09],[-1.28,.88,1.,.15],[.92,.88,.99,.15],[1.74,.71,.83,.18],[4.3,.29,.45,.47],[5.41,.138,.26,.61],[5.68,.016,.026,.64]]:
		var points=[]
		for j in 33:
			var t=TAU*j/32.
			var p=Vector3(sin(t)*row[1],cos(t)*row[2]+row[3],row[0])
			points.append(p)
			if j and last:
				var col=YELLOW if j<12 or j>21 else STEEL
				if j in [10,23]:col=RED
				if j in [11,22]:col=INK
				if row[0]>-2.5 and row[0]<1.4 and (j<=7 or j>=26):col=GLASS
				a.quad(last[j-1],last[j],p,points[j-1],col,Vector3(sin(t-.1),cos(t-.1),0))
		last=points
	for s in [-1,1]:
		for z in [-1.46,-.37,.8]:
			a.link(Vector3(s*.87,.32,z),Vector3(s*.525,1.02,z),.045,YELLOW)
		for j in 3:
			a.blob(Vector3(s*(.732-.096*j),.34+.035*j,1.28+j*.49),Vector3(.09,.252,.189),GLASS,12)
		var prev=[]
		for row in [[0,2.38,1.14,-.69],[4.21,2.11,1.24,-.55],[6.68,1.61,1.37,-.29],[7.09,1.32,1.42,-.22],[7.24,.39,1.47,-.16]]:
			var pts=[]
			for i in 21:
				var t=TAU*i/20.
				var p=Vector3(s*row[0],row[2]+.16*sin(t)*(1.-.49*cos(t)),row[3]+.5*row[1]*cos(t))
				if prev and i:
					a.quad(prev[i-1],prev[i],p,pts[i-1],RED if row[0]>6.8 else YELLOW,Vector3(0,sin(t),.27*cos(t)).normalized())
				pts.append(p)
			prev=pts
		for z in [-1.23,.16]:
			a.link(Vector3(s*.59,-.41,-.49),Vector3(s*4.9,1.24,z),.051,INK)
		a.blob(Vector3(1.23*s,.74,4.76),Vector3(1.59,.091,.78),YELLOW,18)
		var pontoon=Vector3(s*1.38,-1.92,-.9)
		a.blob(pontoon,Vector3(.414,.373,3.54),STEEL,18)
		a.blob(pontoon-Vector3.UP*.13,Vector3(.415,.235,3.52),INK,16)
		a.link(pontoon+Vector3(.39*s,0,-1.86),pontoon+Vector3(.39*s,0,1.87),.045,RED)
		for z in [-1.39,.56]:
			a.link(Vector3(.5*s,-.4,z),pontoon+Vector3(0,0,z+.91),.071,STEEL)
			a.link(Vector3(.5*s,-.4,z),pontoon+Vector3(0,0,.4-z),.036,INK)
			a.link(pontoon+Vector3(0,.15,z),Vector3(0,-1.77,z-.9),.061,INK)
	a.tube(Vector3(0,0,-3.96),.58,.27,RED,AX,24)
	a.quad(Vector3(0,.68,3.25),Vector3(0,.68,5.61),Vector3(0,2.71,5.34),Vector3(0,2.64,4.47),YELLOW,Vector3.RIGHT)
	a.link(Vector3(0,2.65,4.44),Vector3(0,2.72,5.41),.064,INK)
	a.part(model).name="Fuselage"
	a.quad(Vector3.ZERO,Vector3(0,0,.49),Vector3(0,2,.29),Vector3(0,2,-.18),RED,Vector3.RIGHT)
	fin=a.part(model,Vector3(0,.71,5.47))
	a.box(Vector3.BACK*.154,Vector3(4.62,.088,.37),RED)
	elevator=a.part(model,Vector3(0,.75,5.27))
	for s in [-1,1]:
		a.box(Vector3.BACK*.146,Vector3(3.21,.084,.331),INK)
		ailerons.append(a.part(model,Vector3(4.96*s,1.29,.49)))
	for i in 3:
		var b=Basis(Vector3.BACK,i*TAU/3)
		a.box(b*Vector3.UP*.865,Vector3(.148,1.55,.055),INK,b*Basis(Vector3.UP,.27),.61)
		a.box(b*Vector3.UP*1.54,Vector3(.153,.132,.068),YELLOW,b)
	a.blob(Vector3.ZERO,Vector3(.29,.29,.41),RED,16)
	prop=a.part(model,Vector3(0,0,-4.43))
	prop.name="Propeller"
	preload("res://finish.gd").aviation(a,model,Vector3(7.21,1.48,-.17))
func frame(dt,stick,speed):
	prop.rotate_z(dt*(23.+speed*.66))
	fin.rotation.y=-stick.x*.39
	elevator.rotation.x=stick.y*.44
	for i in 2:ailerons[i].rotation.x=stick.x*(.52 if i else -.52)
