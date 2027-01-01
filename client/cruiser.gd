extends RefCounted

# Section-built open express cruiser and a longer pilothouse yacht.
const FOAM=Color("f4eee1")
const SEAL=Color("102434")
const CHROME=Color("b8ced7")
const TEAK=Color("ae754a")
const SKY=Color("20495c")
const BRASS=Color("c89b5e")
const AX=Basis(Vector3.RIGHT,PI/2)
func build(a,k):
	var big=k in [5,13]
	var open=k in [3,4,8,9]
	var boat=Node3D.new()
	boat.name="Yacht" if big else "Boat"
	var l=a.HULL[k][0]
	var w=a.HULL[k][1]
	var h=a.HULL[k][2]
	var lacquer=Color({3:"752d21",4:"155991",5:"dcd7ce",8:"cd382b",9:"374c50",12:"126768",13:"142539"}[k])
	var shape={3:4.7,4:3.85,5:4.9,8:2.94,9:7.,12:4.15,13:5.12}[k]
	var prev=[]
	var edge={}
	for j in 57:
		var t=j/56.
		var z=(t-.5)*l
		var b=w*pow(maxf(.0001,1.-pow(1.-t,shape)),.71)*(1.-.112*pow(t,6.))
		var y=h*(1.+.32*pow(1.-t,5.))
		var row=[]
		for step in [[0,-.54],[.71,-.09],[.89,.084],[.976,.47],[.989,.49],[1.,.88],[1.016,.93],[1.,.97],[.94,1.],[.84,1.],[.84,.93],[0,.93]]:
			row.append(Vector3(b*step[0],y*step[1],z+.38*(1.-step[1])*pow(1.-t,8.)))
		if j:
			for s in [-1,1]:
				var r=Vector3(s,1,1)
				for m in 11:
					var v=row[m]*r
					var p=prev[m]*r
					var q=prev[m+1]*r
					var n=(p-v).cross(q-p).normalized()*s
					a.quad(v,p,q,row[m+1]*r,[SEAL,SEAL,lacquer,CHROME,lacquer,FOAM,SEAL,FOAM,FOAM,CHROME,TEAK][m],n)
					if j==56:
						a.quad(v,row[m+1]*r,Vector3(0,row[m+1].y,z),Vector3(0,v.y,z),FOAM,Vector3.BACK)
				var pt=row[8]*r
				var post=pt+Vector3.UP*(.61 if big else .37)
				if k==9:
					a.link(row[7]*r,prev[7]*r,.215,Color("263743"),12)
					if j%7==1:a.link(row[7]*r,prev[7]*r,.226,Color("e27b21"),12)
				if (j<25 and k not in [8,9]) or big:
					if edge.has(s):
						a.link(edge[s],post,.027,CHROME)
						a.link(edge[s]-Vector3.UP*.19,post-Vector3.UP*.19,.012,CHROME)
					if j%4==1:a.link(pt,post,.024,CHROME)
					edge[s]=post
				if j in [17,22,27,32,37,42] and k not in [3,9]:
					var glass=row[4]*r+Vector3.UP*y*.197
					a.blob(glass,Vector3(.048,h*.126,l*.036),CHROME,12)
					a.blob(glass+Vector3.RIGHT*s*.018,Vector3(.049,h*.108,l*.034),SEAL,12)
		prev=row
	var shell=a.part(boat)
	shell.name="Hull"
	var finish=ShaderMaterial.new()
	finish.shader=preload("res://enamel_marine.gdshader")
	shell.material_override=finish
	var deck=Vector3.UP*.93*h
	var level=2.15 if k==13 else 1.94
	for i in range(-10,11):
		var x=w*i*.068
		a.link(deck+Vector3(x,.007,l*(-.41+.014*abs(i))),deck+Vector3(x,.007,l*.497),.008,Color("543727"),4)
	for j in 3:
		a.loft(deck+Vector3(0,-.19*j,l*.485+.255*j),[[-.15,w*.78,.54,0],[-.045,w*.79,.53,0],[0,w*.765,.51,0],[.008,.01,.01,0]],FOAM,24)
	for s in [-1,1]:
		for i in 4:
			var p=deck+Vector3(s*.36*w,.15,.318*l+.223*i)
			a.loft(p,[[-.14,.29*w,.114,0],[.055,.305*w,.12,0],[.106,.299*w,.116,0],[.137,.25*w,.11,0],[.151,0.,0.,0]],FOAM,18)
		for j in range(2):
			var p=deck+Vector3(s*(.29+j*.25)*w,.12,-l*.295)
			a.blob(p,Vector3(.122*w,.127,l*.093),FOAM,16)
			a.blob(p+Vector3(0,.091,l*.074),Vector3(.121*w,.086,.128),Color("e2d5c3"),16)
		for sign_z in [-1,1]:
			var p=deck+Vector3(.812*w*s,.146,sign_z*l*.247)
			a.link(p-Vector3.BACK*.14,p+Vector3.BACK*.14,.028,CHROME)
			a.link(p,p-Vector3.UP*.137,.034,CHROME)
	if k==13:
		a.loft(deck,[[0,2.1,4.28,.6],[.49,2.16,4.26,.62],[.57,2.17,4.25,.62]],FOAM,48)
		a.loft(deck,[[.57,2.17,4.25,.62],[1.92,1.96,3.54,1.08]],SKY,48)
		for i in 14:
			var t=TAU*i/14.
			a.link(deck+Vector3(sin(t)*2.166,.558,.62+cos(t)*4.25),deck+Vector3(sin(t)*1.964,1.94,1.08+cos(t)*3.54),.063,SEAL)
		a.loft(deck,[[1.92,2.23,4.05,1.21],[2.12,2.24,4.13,1.22],[2.16,.01,.01,1.22]],FOAM,48)
		for i in 9:
			a.box(deck+Vector3(-1.83,.24*i,5.84-.246*i),Vector3(.77,.097,.264),TEAK)
		a.link(deck+Vector3(-2.18,.73,5.84),deck+Vector3(-2.18,2.65,3.87),.033,CHROME)
	if k==5:
		a.loft(deck,[[0,1.81,3.54,.48],[.5,1.95,3.35,.61],[.64,1.87,3.19,.67]],FOAM,44)
		a.loft(deck,[[.64,1.87,3.19,.67],[1.76,1.62,2.4,.85]],SKY,44)
		a.loft(deck,[[1.76,1.91,2.92,.91],[1.94,1.86,2.84,.93],[1.95,.01,.01,.93]],FOAM,44)
		for j in 12:
			var t=TAU*j/12.
			a.link(deck+Vector3(1.87*sin(t),.64,3.19*cos(t)+.67),deck+Vector3(1.62*sin(t),1.76,2.4*cos(t)+.85),.04,SEAL)
	if big:
		for s in [-1,1]:
			for i in 12:
				var p=deck+Vector3(s*w*.937,.37,l*(i*.046-.144))
				a.link(p,p+Vector3.BACK*l*.037,.022,CHROME)
			for i in 4:
				var p=deck+Vector3(s*w*.46,.25,l*.354+.18*i)
				a.blob(p,Vector3(w*.31,.11,.14),Color("c49f76"),12)
	var helm=deck+Vector3.UP*(level if big else 0.)
	var dz=(1.38 if k==13 else .84) if big else l*(.165 if open else .11)
	var radius=minf(l*.2,1.6)
	var last=[]
	for i in 37:
		var phi=(i-18)*.098
		var p=helm+Vector3(sin(phi)*w*.73,.18 if open else .36,dz-.66-radius*cos(phi))
		var q=p+Vector3(-.17*sin(phi),(.39 if k in [3,8] else .61 if k in [4,9] else .78),(.48 if open else .681)*cos(phi))
		if i:
			a.quad(last[0],p,q,last[1],SKY,Vector3(sin(phi),.5,-cos(phi)).normalized())
			a.link(last[1],q,.025,CHROME)
			a.link(last[0],p,.072,FOAM)
		if i%9==0:a.link(p,q,.038,SEAL)
		last=[p,q]
	for s in [-1,1]:
		var p=helm+Vector3(.48*w*s,0,dz)
		a.tube(p+Vector3.UP*.25,.089,.51,CHROME)
		a.blob(p+Vector3.UP*.43,Vector3(.394,.13,.359),FOAM,16)
		a.loft(p+Vector3.BACK*.31,[[.34,.32,.11,0],[.63,.37,.11,.056],[.94,.26,.085,.117],[.99,.01,.01,.117]],FOAM,18)
		if k in [3,4,8]:continue
		a.link(helm+Vector3(s*w*.71,0,dz+.86),helm+Vector3(s*w*.55,2.13,dz+.21),.085,SEAL)
		if big:a.link(helm+Vector3(s*w*.66,.86,dz-1.24),helm+Vector3(s*w*.53,2.15,dz-.92),.054,CHROME)
	if k in [3,4,8]:
		for s in [-1,1]:
			for j in 6:
				var q=deck+Vector3(.34*w*s,.29,l*.31+.087*j)
				a.blob(q,Vector3(w*.327,.13,.087),Color("c48f68") if k==3 else FOAM,16)
			var p=deck+Vector3(s*w*.72,.31,-l*.265)
			a.link(p,p+Vector3.BACK*.55,.033,CHROME)
			if k in [4,8]:
				var motor=Vector3(s*w*.38,.24,l*.536)
				a.loft(motor,[[-.58,.084,.144,0],[-.031,.126,.177,0],[.15,.237,.356,.025],[.56,.247,.346,.043],[.64,.202,.286,.043],[.68,.02,.02,0]],SEAL,24)
				a.loft(motor,[[.33,.25,.367,.043],[.37,.25,.367,.043]],lacquer,24)
	elif k in [9,12,13,5]:
		a.loft(helm,[[2.09,w*.67,1.88,dz],[2.17,w*.71,1.91,dz],[2.24,w*.62,1.73,dz],[2.25,.01,.01,dz]],FOAM if big else SEAL,36)
		a.tube(helm+Vector3(0,2.44,dz+.47),.088,.45,CHROME)
		a.tube(helm+Vector3(0,2.73,dz+.47),.37,.19,FOAM,Basis.IDENTITY,24)
		a.link(helm+Vector3(.42,2.24,dz),helm+Vector3(.42,3.62,dz+.35),.017,CHROME)
	var top=a.part(boat)
	top.name="Deck"
	top.material_override=finish
	for j in 4:
		var r=Basis(Vector3.BACK,j*PI/2)
		a.box(r*Vector3.UP*.157,Vector3(.162,.24,.048),BRASS,r*Basis(Vector3.UP,.51),.47)
	a.tube(Vector3.ZERO,.088,.36,CHROME,AX,16)
	var screw=a.part(boat,Vector3(0,-.43,l*.495))
	screw.name="Propeller"
	boat.set_meta("screw",screw)
	fittings(a,boat,k,l,w,h,deck,big)
	return boat

# Keep grab lines and stern steps clear of the actual boarding arc.
func fittings(a,boat,k,l,w,h,deck,big):
	var radius=.28 if big else .195
	var aft=deck+Vector3(w*.58,.56 if big else .414,l*.414)
	for j in 40:
		var az=j*TAU/40.
		var arc=Vector3(cos(az),sin(az),0.)
		var b=Vector3(cos(az+TAU/40.),sin(az+TAU/40.),0.)
		var band=Color("f65c26") if j%10<7 else FOAM
		a.link(aft+arc*radius,aft+b*radius,.067 if big else .049,band,8)
		a.link(aft+arc*(radius+.088),aft+b*(radius+.088),.009,FOAM,5)
		if j%10==0:a.link(aft+arc*(radius+.088),aft+arc*(radius-.04),.015,FOAM)
	for s in [-1,1]:
		var p=aft+Vector3(.126*s,-.14,-.098)
		a.link(p,p-Vector3.UP*.49,.018,CHROME)
		var stern=deck+Vector3(w*s*.43,-.367,l*.485+.54)
		for j in 7:a.box(stern+Vector3(0,.01,(j-3)*.07),Vector3(w*.53,.02,.055),TEAK)
		if k in [4,8]:
			var p0=deck+Vector3(s*w*.38,.24,l*.536)
			for j in 5:a.box(p0+Vector3(0,.523-j*.027,.354),Vector3(.157,.013,.024),CHROME)
			a.link(p0+Vector3(.06,.18,-.34),p0+Vector3(.14,.08,-.64),.034,SEAL)
		if big:
			var mount=deck+Vector3(w*.81*s,.09,l*.34)
			for j in 42:
				var u=j*TAU/21.
				var cord=Vector3(.148*cos(u),j*.0009,.196*sin(u))
				var next=Vector3(.148*cos(u+.299),j*.0009+.0009,.196*sin(u+.299))
				a.link(mount+cord,mount+next,.011,Color("d4b481"),5)
			for j in 13:
				var t=j/12.
				var start=deck+Vector3(s*w*.79,.42,l*(.14+.26*t))
				a.link(start,start+Vector3.UP*.145,.013,CHROME)
				if j<12:
					for dy in [.0,.144]:a.link(start+Vector3.UP*dy,start+Vector3(0,dy,l*.26/12.),.019,CHROME)
			var winch=deck+Vector3(s*w*.24,.115,l*(-.384))
			a.tube(winch,.109,.21,CHROME,Basis.IDENTITY,16)
			for dy in [-.05,.081]:a.tube(winch+Vector3.UP*dy,.136,.029,SEAL,Basis.IDENTITY,16)
	var detail=a.part(boat)
	detail.name="RescueRingAndMooringGear"
	detail.visibility_range_end=96.
	detail.material_override=boat.get_node("Hull").material_override
