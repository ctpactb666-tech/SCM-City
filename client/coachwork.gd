extends RefCounted
# Section-built bodywork. Wheels are separate local nodes for the existing suspension.
const INK=Color("11171e")
const RUBBER=Color("1c2127")
const SILVER=Color("ccd4d9")
const ALLOY=Color("87929e")
const GLASS=Color("102d4b")
const RED=Color("ea1c28")
const CROSS=Basis(Vector3.BACK,PI/2)
const AX=Basis(Vector3.RIGHT,PI/2)
var a
var paint
var l
var w
var r
var axle
var sport
var ute
var belt
func build(art,k,road):
	a=art
	sport=k==10
	ute=k==6
	l={6:2.735,7:2.22,10:2.31}[k]
	w={6:1.034,7:.984,10:1.025}[k]
	r=a.RADIUS[k]
	axle={6:1.68,7:1.33,10:1.42}[k]
	belt={6:1.24,7:1.33,10:.84}[k]
	paint=Color({6:"245d83",7:"b89c6b",10:"cf1b12"}[k])
	paint.a=.5 # Vertex mask for the body panels only.
	var car=Node3D.new()
	car.name=["Atlas","Ridge","Nova"][[6,7,10].find(k)]
	var key="scm_body"+str(k)+str(road)
	lod=road
	if not a.cache.has(key):
		for s in [-1,1]:
			shell(s)
			glazing(s)
			trim(s)
		ends()
	if not road:
			for s in [-1,1]:
				for z in [-axle,axle]:
					var radius=r*(.785 if sport else (.669 if ute else .566))
					for j in 6:
						var spin=Basis(Vector3.RIGHT,1.11+(j-2.5)*.136)
						var p=Vector3(s*(w-.021),r,z)+spin*Vector3.UP*radius*.68
						a.box(p,Vector3(.014,radius*.303,.039),Color("c03117") if sport else Color("be8542"),spin)
	var shell_node=a.part(car,Vector3.ZERO,key)
	shell_node.name="Shell"
	if not a.cache.has("enamel"):
		var m=ShaderMaterial.new()
		m.shader=preload("res://enamel.gdshader")
		a.cache["enamel"]=m
	shell_node.material_override=a.cache["enamel"]
	var wheels=[]
	for s in [-1,1]:
		for z in [-axle,axle]:
			var id="wheel"+str(k)+str(road)+str(s)
			if not a.cache.has(id):rim(s)
			wheels.append(a.part(car,Vector3(s*(w-.158),r,z),id))
	car.set_meta("wheels",wheels)
	return car

var lod
const LED=Color("d4f7ff")
const SEAL=Color("070b11")
const DARK=Color("263443")

# Clockwise winding on either side of the centre line. Keep the tangent
# across the mirror plane horizontal, even at the edge of a curved window.
func loft(rows,s,colors):
	var norms=[]
	for i in rows.size():
		var ns=[]
		var row=rows[i]
		for j in row.size():
			var d=rows[mini(i+1,rows.size()-1)][j]-rows[maxi(i-1,0)][j]
			var t=row[mini(j+1,row.size()-1)]-row[maxi(j-1,0)]
			if absf(row[j].x)<.00001:t=Vector3.RIGHT*signf(t.x)
			ns.append(d.cross(t).normalized()*s)
		norms.append(ns)
	for i in range(1,rows.size()):
		for j in range(1,rows[i].size()):
			a.mesh.set_color(colors[j-1])
			var seq=[[i-1,j-1],[i,j-1],[i,j],[i-1,j-1],[i,j],[i-1,j]]
			if s>0:seq.reverse()
			for p in seq:
				a.mesh.set_normal(norms[p[0]][p[1]])
				a.mesh.add_vertex(rows[p[0]][p[1]])
func waist(z):
	if sport:return .849-.27*smoothstep(1.05,l,-z)-.043*smoothstep(1.87,l,z)
	return belt-(.116 if ute else .082)*smoothstep(1.18,l,-z)
func flare(z):
	return exp(-pow(absf(absf(z)-axle)/(.56 if sport else .64),2.))
func breadth(z):
	return w-(.118 if sport else .063)*(1.-flare(z))-(.12 if sport else .067)*smoothstep(l-.44,l,absf(z))
func side_x(z,t):
	var v=1.-t
	var f=flare(z)
	return breadth(z)-.016+.015*exp(-pow((v-.14)/.075,2.))-(.055 if sport else .022)*(1.-f)*exp(-pow((v-.66)/.18,2.))+.012*smoothstep(.78,.97,v)
func shell(s):
	var rows=[]
	var m=38 if lod else 102
	var gap=r+(.034 if sport else .06)
	var base=.142 if sport else .289
	var zs=PackedFloat32Array()
	for i in m+1:zs.append(l*(2.*i/m-1.))
	for center in [-axle,axle]:
		for sign_z in [-1,1]:
			for d in [-.032,-.01,0.,.016,.031]:zs.append(center+(gap+d)*sign_z)
	zs.sort()
	var last
	for z in zs:
		if last!=null and absf(z-last)<.003:continue
		last=z
		var b=breadth(z)
		var y=waist(z)
		var f=flare(z)
		var dist=absf(absf(z)-axle)
		var low=lerpf(r,base,smoothstep(gap,gap+.031,dist))+sqrt(maxf(0.,gap*gap-dist*dist))
		var hip=maxf(y+(.17 if sport else .028)*f-.02,low+.105)
		var deck=y+.023
		if ute and z>1.17:deck-=.41*smoothstep(1.17,1.22,z)*(1.-smoothstep(l-.19,l-.143,z))
		var coords=[[0.,deck],[b*.43,deck-.007],[b*.661,deck-.018],[b*.726,deck-.026],[b*.769,hip-.016],[b*.829,hip],[b*.912,hip-.012],[b*.968,hip-.035]]
		for t in [.915,.86,.81,.70,.53,.35,.21,.091,.044,0.]:
			coords.append([side_x(z,t),lerpf(low,hip,t)])
		coords.append_array([[b-.12,low-.006],[0.,low-.006]])
		var row=[]
		for p in coords:row.append(Vector3(s*p[0],p[1],z))
		rows.append(row)
	var colors=[]
	colors.resize(rows[0].size()-3)
	colors.fill(paint)
	colors.append_array([INK,SEAL])
	loft(rows,s,colors)
	for e in [-1,1]:
		var row=rows[-1 if e>0 else 0]
		var mid=Vector3(.34*s,(row[0].y+row[-1].y)*.5,row[0].z)
		for j in row.size():
			var p=row[j-1]
			var q=row[j]
			if s*e>0:a.tri(p,q,mid,paint,Vector3.BACK*e)
			else:a.tri(q,p,mid,paint,Vector3.BACK*e)
	for center in [-axle,axle]:
		var sections=[]
		var count=14 if lod else 38
		for i in range(-1,count+2):
			var t=clampf(float(i)/count,0.,1.)*PI
			var y=r if i>=0 and i<=count else base
			var row=[]
			var lip=.025 if sport else .071
			for pair in [[-.155,-.008],[-.008,-.008],[.01,.003],[.011,lip*.55],[.002,lip*.91],[-.037,lip]]:
				var z=center-(gap+pair[1])*cos(t)
				row.append(Vector3((breadth(z)+pair[0])*s,y+(gap+pair[1])*sin(t),z))
			sections.append(row)
		var edge=paint if sport else DARK
		loft(sections,-s,[SEAL,edge,edge,edge,edge])
	a.box(Vector3(s*.32,base+.14,0),Vector3(.641,.28,l*1.95),SEAL)

# Curved screen, B pillars and door glass form a continuous greenhouse.
func point(s,h,u):
	var front=-1.38 if sport else (-1.432 if ute else -1.062)
	var rear=1.56 if sport else (1.076 if ute else 2.155)
	var x=(.852 if sport else .913)-(.218 if sport else (.145 if ute else .089))*pow(h,1.27)
	var z1=front+(.99 if sport else (.644 if ute else .335))*pow(h,1.14)
	var z2=rear-(.994 if sport else (.153 if ute else .111))*pow(h,1.14)
	var y=lerpf(belt-.085,(1.273 if sport else (1.89 if ute else 1.99)),h)
	var z
	if u<0.:
		x*=1.+u
		z=z1-(.137 if sport else .087)*(1.-pow(u+1.,2.))
	elif u>1.:
		x*=2.-u
		z=z2+.065*(1.-pow(2.-u,2.))
	else:
		z=lerpf(z1,z2,u)
		var bow=sin(PI*u)
		x+=.034*bow
		y+=.037*bow*h
		if sport:y+=.087*pow(u,3.)*(1.-h)
	return Vector3(x*s,y,z)
func glazing(s):
	var roof=paint if ute else INK
	var levels=[0.,.142,.166,.183,.32,.5,.68,.83,.875,.91,.969,1.]
	var cuts=[-1.,-.74,-.49,-.25,-.11,-.075,0.,.047,.07,.224,.438,.454,.497,.518,.66,.69,.741,.862,.912,.944,1.,1.077,1.128,1.32,1.58,1.8,2.]
	var prev=[]
	for h in levels:
		var row=[]
		var colors=[]
		for j in cuts.size():
			row.append(point(s,h,cuts[j]))
			if j==0:continue
			var u=(cuts[j]+cuts[j-1])*.5
			var c=GLASS
			if absf(u)<.047 or absf(1.-u)<.066:c=paint if ute or sport else DARK
			elif absf(u)<.075 or absf(1.-u)<.098:c=SEAL
			if not sport and u>.454 and u<.497:c=INK
			if not ute and u>.69 and u<.741:c=INK
			if sport and u>.741 and u<1.128:c=paint
			if h<=.183 or h>.875:c=(roof if h>.91 else paint) if h>.91 or h<=.142 else INK
			colors.append(c)
		if prev:loft([prev,row],s,colors)
		prev=row
	var top=[]
	for u in cuts:
		if u<0 or u>1:continue
		var p=point(s,1.,u)
		var row=[]
		for x in [0.,.26,.51,.75,.89,.925,1.]:
			var v=p
			v.x*=x
			v.y+=.057*(1.-pow(x,3.))*sin(PI*u)
			v.z+=lerpf(-.137 if sport else -.087,.065,u)*(1.-x*x)
			row.append(v)
		top.append(row)
	loft(top,s,[roof,roof,roof,roof,roof,roof])
	if lod:return
	for h in [.168,.893]:
		for j in range(7,21):
			a.link(point(s,h,cuts[j-1]),point(s,h,cuts[j]),.009,ALLOY if not sport else INK)
	if not sport and not ute:
		a.link(Vector3(.654*s,2.112,-.59),Vector3(.654*s,2.112,1.896),.036,INK)
		for z in [-.59,.66,1.896]:a.box(Vector3(.654*s,2.052,z),Vector3(.077,.132,.149),DARK)
func trim(s):
	var post=point(s,.235,.09)
	var mirror=post+Vector3(s*.219,.055,-.04)
	a.link(post-Vector3(s*.08,.079,0),mirror,.029,INK)
	var sz=Vector3(.138,.061,.084) if sport else Vector3(.149,.091,.092)
	a.blob(mirror,sz,INK,10)
	a.blob(mirror+Vector3(0,.026,-.012),sz*Vector3(1.,.79,.94),paint,12)
	a.blob(mirror+Vector3.BACK*.057,sz*Vector3(.837,.734,.373),ALLOY,10)
	var sill=axle-r-.087
	var bottom=.162 if sport else .317
	var x=breadth(0.)*s
	a.box(Vector3(x,bottom,0),Vector3(.118,.089,sill*2.),INK)
	a.link(Vector3(x+s*.053,bottom+.014,-sill),Vector3(x+s*.053,bottom+.014,sill),.016,paint if sport else ALLOY)
	if ute:
		a.box(Vector3(s*.857,1.238,1.83),Vector3(.184,.048,1.656),INK)
		for i in 7:a.box(Vector3(s*(.055+i*.098),.856,1.877),Vector3(.065,.067,1.38),DARK)
	if sport:
		var p=Vector3(x,.306,.05)
		var q=Vector3(s*.987,.711,.825)
		var t=Vector3(s*.99,.534,.946)
		var u=Vector3(s*.965,.29,.791)
		a.quad(p,q,t,u,SEAL,Vector3.RIGHT*s)
		a.link(p,q,.021,paint)
		a.link(u,t,.034,DARK)
		a.link(t,q,.03,DARK)
		for i in 4:a.link(p.lerp(u,.64+i*.085),p.lerp(q,.62+i*.085),.009,DARK)
	if lod:return
	var breaks=[-.895,.659] if sport else ([-1.077,.03,1.045] if ute else [-.799,.11,.803])
	for z in breaks:
		var prev
		for i in 19:
			var t=lerpf(.089,.92,i/18.)
			var dz=z+(.108*(1.-t) if z<0 else -.098*(1.-t))
			var hip=waist(dz)+(.17 if sport else .028)*flare(dz)-.02
			var y=lerpf(.142 if sport else .289,hip,t)
			var p=Vector3(s*(side_x(dz,t)+.003),y,dz)
			if prev:a.link(prev,p,.006,INK,5)
			prev=p
	for j in range(1,breaks.size()):
		var z=breaks[j]-.167
		var p=Vector3((breadth(z)-.006)*s,belt-.175,z)
		a.blob(p,Vector3(.022,.032,.123),SEAL,9)
		a.box(p+Vector3(s*.018,.006,0),Vector3(.022,.028,.181),ALLOY if not sport else paint)
	if not sport and not ute:
		for i in 3:a.box(Vector3(s*.999,1.104,-1.286+i*.065),Vector3(.046,.131,.034),INK,Basis(Vector3.RIGHT,-.21))
	for i in 13:
		var z=lerpf(-l+.118,-1.51,i/13.)
		var t=lerpf(-l+.118,-1.51,(i+1)/13.)
		a.link(Vector3(s*(.44+.012*i),waist(z)+.014,z),Vector3(s*(.452+.012*i),waist(t)+.014,t),.008,paint.darkened(.41))

func ends():
	var fit=preload("res://detailing.gd").FIT[10 if sport else (6 if ute else 7)]
	var y=fit[1]
	var x=fit[2]
	var n=.46 if sport else y-.07
	var lower=.22 if sport else .393
	var cover=.132 if sport else .214
	a.box(Vector3(0,lower,-l),Vector3(1.63,cover,.114),INK,Basis.IDENTITY,1.048)
	a.box(Vector3(0,lower,l),Vector3(1.72,cover,.119),DARK)
	a.box(Vector3(0,.367 if sport else .615,l),Vector3(1.63,.196,.091),paint)
	a.box(Vector3(0,y,l+.026),Vector3(1.675,.137,.071),INK)
	a.box(Vector3(0,y,l+.064),Vector3(1.576,.026,.008),RED)
	a.box(Vector3(0,n,-l-.03),Vector3(1.62,.166,.068),INK)
	if sport:
		for i in 7:
			a.box(Vector3(0,.914-i*.009,1.54+i*.112),Vector3(1.21,.042,.107),INK,Basis(Vector3.RIGHT,.16))
			a.link(Vector3(-.571,.944-i*.009,1.486+i*.112),Vector3(.571,.944-i*.009,1.486+i*.112),.007,DARK)
		for i in 9:a.box(Vector3((i-4)*.162,.184,l-.037),Vector3(.021,.158,.285),INK,Basis(Vector3.RIGHT,-.216))
		for i in 4:a.box(Vector3(0,.26+i*.04,-l-.06),Vector3(.911,.013,.024),DARK)
		a.blob(Vector3(0,.838,l-.092),Vector3(.886,.052,.125),paint,24)
	elif ute:
		a.box(Vector3(0,n+.055,-l-.066),Vector3(1.412,.029,.012),LED)
		for i in 8:a.box(Vector3(0,.521+i*.046,-l-.019),Vector3(1.47,.032,.041),DARK)
		a.box(Vector3(0,.864,l+.017),Vector3(1.48,.154,.056),paint)
		a.box(Vector3(0,.944,l+.043),Vector3(.387,.06,.021),INK)
	else:
		a.box(Vector3(0,.998,-l-.03),Vector3(.999,.378,.078),SEAL)
		for i in 11:a.box(Vector3((i-5)*.084,1.002,-l-.075),Vector3(.034,.32,.022),ALLOY)
		a.tube(Vector3(0,1.068,l+.14),.406,.268,RUBBER,AX,42)
		a.tube(Vector3(0,1.068,l+.285),.345,.061,DARK,AX,42)
		a.tube(Vector3(0,1.068,l+.319),.31,.016,paint,AX,42)
		a.tube(Vector3(0,1.068,l+.332),.105,.016,INK,AX,20)
		for i in 36:
			var spin=Basis(Vector3.BACK,TAU*i/36.)
			a.box(Vector3(0,1.068,l+.14)+spin*Vector3.UP*.407,Vector3(.049,.018,.213),DARK,spin)
	for s in [-1,1]:
		var front=Vector3(x*s*1.025,n,-l-.063)
		# Side return on each bumper, integrated grille and front cooling ducts.
		if sport:
			var inside=Vector3(.404*s,.309,-l-.068)
			var corner=Vector3(.774*s,.359,-l-.068)
			a.quad(inside,corner,corner+Vector3(0,-.148,0),inside+Vector3(.068*s,-.104,0),SEAL,Vector3.FORWARD)
			for j in 4:
				var p=inside+Vector3(s*(.087+j*.071),-.083,0)
				a.link(p,p+Vector3(-s*.041,.091,0),.009,DARK)
			a.link(corner+Vector3(0,-.177,0),Vector3(s*.938,.17,-l+.28),.032,INK)
		else:
			var p=Vector3(.549*s,.742,-l-.045)
			a.box(p,Vector3(.352,.153,.045),INK)
			for j in 3:a.box(p+Vector3(0,(j-1)*.043,-.027),Vector3(.271,.012,.014),ALLOY)
			a.link(Vector3(.61*s,.334,-l-.067),Vector3(.863*s,.36,-l+.104),.046,INK)
			a.link(Vector3(.863*s,.36,-l+.104),Vector3(.959*s,.36,-l+.291),.046,INK)
			a.box(Vector3(.433*s,.398,-l-.058),Vector3(.664,.037,.036),ALLOY)
		if ute or sport:
			a.box(front,Vector3(.406,.128,.021),SEAL)
			for j in [-1,1]:a.link(front+Vector3(-s*.154,j*.029,-.011),front+Vector3(s*.162,j*.029+.019,-.011),.014,LED)
			if sport:
				for i in 2:
					var exhaust=Vector3((.502+.147*i)*s,.272,l+.057)
					a.tube(exhaust,.068,.126,ALLOY,AX,20)
					a.tube(exhaust+Vector3.BACK*.065,.054,.005,SEAL,AX,20)
		else:
			for ring in [[.194,0.,INK],[.161,-.029,ALLOY],[.137,-.047,LED],[.117,-.056,DARK],[.066,-.066,GLASS]]:
				a.tube(front+Vector3.BACK*ring[1],ring[0],.027,ring[2],AX,24)
			a.box(Vector3(s*.776,.979,l+.042),Vector3(.11,.431,.046),RED)
		for i in 8:a.box(Vector3(s*(x+(i-3.5)*.045),y,l+.062),Vector3(.036,.073,.01),RED)
		a.box(Vector3(.655*s,lower+.165,-l-.023),Vector3(.32,.107,.067),SEAL)
		a.box(Vector3(.656*s,lower+.166,-l-.06),Vector3(.232,.02,.016),ALLOY)

func rim(s):
	var count=16 if lod else 44
	var radius=r*(.785 if sport else (.669 if ute else .566))
	var rows=[]
	for i in count+1:
		var rot=Basis(Vector3.RIGHT,TAU*i/count)
		var row=[]
		for pair in [[-.138,radius],[-.142,r*.889],[-.11,r*.985],[-.079,r],[.098,r],[.132,r*.974],[.149,r*.927],[.154,(radius+r*.927)*.5],[.151,radius],[.149,radius*.949],[.123,radius*.923]]:
			row.append(rot*Vector3(s*pair[0],pair[1],0))
		rows.append(row)
	loft(rows,s,[RUBBER,RUBBER,INK,RUBBER,INK,RUBBER,RUBBER,RUBBER,SILVER,DARK])
	var axis=Vector3.RIGHT*s
	a.tube(Vector3.ZERO,radius,.225,SEAL,CROSS,count)
	a.tube(axis*.119,radius*.823,.014,Color("58616b"),CROSS,count)
	a.tube(axis*.127,radius*.435,.012,INK,CROSS,count)
	var spokes=5 if sport else (6 if ute else 8)
	for i in spokes:
		var rot=Basis(Vector3.RIGHT,TAU*i/spokes)
		var v=rot*Vector3.UP
		var f=rot*Vector3.BACK
		var p=axis*.164+v*.063
		var q=axis*.143+v*radius*.968
		if sport:
			for j in [-1,1]:a.link(p,q+f*j*.061,.018,SILVER,6)
		else:
			var width=.092 if ute else .056
			var mid=p.lerp(q,.48)
			a.box(mid,Vector3(.036,radius-.056,width),ALLOY,rot)
			a.box(mid+axis*.02,Vector3(.012,radius-.044,width*.48),DARK,rot)
		if not lod:a.tube(axis*.184+v*.055,.011,.014,ALLOY,CROSS,8)
	a.tube(axis*.163,.079,.033,SEAL,CROSS,16)
	a.tube(axis*.182,.039,.013,ALLOY,CROSS,16)
	if lod:return
	for i in 36:
		var rot=Basis(Vector3.RIGHT,TAU*i/36.)
		a.tube(axis*.128+rot*Vector3.UP*radius*.704,.008,.006,INK,CROSS,5)
		if not sport:a.box(rot*Vector3(0,r-.004,0),Vector3(.241,.016,.027),INK,rot)
		a.link(rot*Vector3(s*.155,r*.864,0),rot*Vector3(s*.155,r*.851,.054),.004,INK,5)
