extends RefCounted
# Section-built bodywork. Wheels are separate local nodes for the existing suspension.
const INK=Color("11171e")
const RUBBER=Color("1c2127")
const SILVER=Color("ccd4d9")
const ALLOY=Color("87929e")
const GLASS=Color("172f40")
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
	paint=Color({6:"45759a",7:"cab68d",10:"fa4615"}[k])
	var car=Node3D.new()
	car.name=["Atlas","Ridge","Nova"][[6,7,10].find(k)]
	var key="scm_body"+str(k)+str(road)
	if not a.cache.has(key):
		for s in [-1,1]:
			shell(s,road)
			cabin(s,road)
			fascia(s,road)
			bumper(s)
		if k==7:
			a.tube(Vector3(0,1.08,l+.14),.404,.26,RUBBER,AX,32)
			a.tube(Vector3(0,1.08,l+.28),.284,.038,INK,AX,32)
			a.tube(Vector3(0,1.08,l+.3),.238,.033,ALLOY,AX,32)
			for i in 8:a.tube(Vector3(.17*sin(i*PI/4),1.08+.17*cos(i*PI/4),l+.32),.041,.018,INK,AX,10)
		if sport:
			a.box(Vector3(0,1.03,l-.24),Vector3(1.86,.047,.246),INK,Basis(Vector3.RIGHT,-.11))
			for j in 7:a.box(Vector3(0,.89-.009*j,1.16+j*.115),Vector3(1.05,.038,.085),INK)
		if ute:
			for i in 14:a.box(Vector3(0,1.253,.998+i*.113),Vector3(1.67,.029,.109),RUBBER)
			for s in [-1,1]:a.link(Vector3(s*.86,1.278,.91),Vector3(s*.86,1.27,2.52),.038,INK)
	var shell_node=a.part(car,Vector3.ZERO,key)
	if not a.cache.has("enamel"):
		var m=ShaderMaterial.new()
		m.shader=preload("res://enamel.gdshader")
		a.cache["enamel"]=m
	shell_node.material_override=a.cache["enamel"]
	var wheels=[]
	for s in [-1,1]:
		for z in [-axle,axle]:
			var id="wheel"+str(k)+str(road)
			if not a.cache.has(id):
				var count=16 if road else 36
				a.tube(Vector3.ZERO,r,.245,RUBBER,CROSS,count)
				for side in [-1,1]:
					var p=Vector3.RIGHT*side
					a.tube(p*.123,r*.94,.028,RUBBER,CROSS,count)
					a.tube(p*.139,r*.735,.028,ALLOY,CROSS,count)
					a.tube(p*.153,r*.67,.016,INK,CROSS,count)
					a.tube(p*.162,r*.49,.015,Color("58616b"),CROSS,count)
					for i in 10:
						var rot=Basis(Vector3.RIGHT,TAU*i/10.)
						a.link(p*.185+rot*Vector3.UP*.058,p*.174+rot*Vector3(0,r*.689,.051),.021 if sport else .033,SILVER,6)
					a.tube(p*.186,.087,.031,INK,CROSS,16)
					if not road:
						for j in 24:
							var spin=Basis(Vector3.RIGHT,TAU*j/24.)
							a.tube(p*.171+spin*Vector3.UP*r*.412,.008,.006,INK,CROSS,5)
							a.box(spin*Vector3(0,r-.001,0),Vector3(.228,.009,.014),INK,spin)
						for j in 6:a.tube(p*.203+Basis(Vector3.RIGHT,PI*j/3.)*Vector3.UP*.057,.011,.014,ALLOY,CROSS,6)
			wheels.append(a.part(car,Vector3(s*(w-.158),r,z),id))
	car.set_meta("wheels",wheels)
	return car
func shell(s,road):
	var last=[]
	var count=40 if road else 112
	for i in count+1:
		var z=l*(2.*i/count-1.)
		var t=absf(z)/l
		var gap=absf(absf(z)-axle)
		var lower=.143 if sport else .287
		var arch=sqrt(maxf(0.,pow(r+.053,2.)-gap*gap))
		if gap<r+.084:lower=lerpf(r+arch,lower,smoothstep(r+.05,r+.084,gap))
		var b=w*(.977+.033*exp(-gap*gap*4.)-(.18 if sport else .084)*pow(t,12.))
		var upper=belt-(.33 if sport and z<0 else .092)*pow(t,6.)
		var crown=maxf(upper,lower+.071)
		var row=[]
		for uv in [[.74,0],[.96,0],[.98,.09],[1,.56],[1,.78],[.976,.91],[.921,.985],[.81,1],[.55,.98],[0,.98]]:
			var q=Vector3(s*b*uv[0],lerpf(lower,crown,uv[1]),z)
			if uv[0]<.8 and uv[1]>.8:q.y=upper-.019
			var j=row.size()
			if j and last:
				var n=(q-row[-1]).cross(q-last[j]).normalized()*s
				a.quad(last[j-1],last[j],q,row[-1],INK if j<=2 else paint,n)
				if i==count:a.quad(q,row[-1],Vector3(0,row[-1].y,z),Vector3(0,q.y,z),paint,Vector3.BACK)
				if j==2:a.link(last[j],q,.016 if sport else .036,INK,5)
				if j==5 and not road:a.link(last[j],q,.006,paint.lightened(.23),5)
			row.append(q)
		last=row
	for end in [-1,1]:
		a.box(Vector3(0,.364 if sport else .681,end*(l-.032)),Vector3(w*1.68,.37 if sport else .741,.083),paint)
		a.box(Vector3(0,.192 if sport else .322,end*l),Vector3(w*1.72,.085,.097),INK)
func cabin(s,road):
	var start=-1.24 if sport else -1.16
	var rear=1.41 if sport else (.895 if ute else 2.101)
	var high=1.304 if sport else (1.89 if ute else 2.034)
	var lead=-.345 if sport else (-.523 if ute else -.788)
	var end=.68 if sport else rear-.145
	var low=w*.854
	var top=w*(.598 if sport else .727)
	var y=belt-.036
	var first=Vector3(s*low,y,start)
	var front=Vector3(s*top,high-.065,lead)
	var back=Vector3(s*top,high-.065,end)
	var last=Vector3(s*low,y,rear)
	var n=Vector3(s,.36,0).normalized()
	a.quad(first,front,back,last,GLASS,n)
	var prev=[first,front,back,last]
	for i in range(1,9):
		var u=i/8.
		var curve=1.-pow(1.-u,2.)
		var d=1.-u
		var row=[Vector3(s*low*d,y,start-.14*curve),Vector3(s*top*d,front.y+.065*curve,lead-.105*curve),Vector3(s*top*d,back.y+.065*curve,end+.051*curve),Vector3(s*low*d,y,rear+.064*curve)]
		for j in 3:
			var normal=(prev[j+1]-prev[j]).cross(row[j]-prev[j]).normalized()*-s
			a.quad(prev[j],prev[j+1],row[j+1],row[j],paint if j==1 else GLASS,normal)
		for j in [1,2]:a.link(prev[j],row[j],.031,paint)
		prev=row
	for pair in [[first,front],[front,back],[back,last],[last,first]]:
		a.link(pair[0],pair[1],.035 if sport else .052,paint)
	a.link(first,last,.017,SILVER)
	a.link(first+Vector3(s*.13,-.023,.39),first+Vector3(s*.19,.16,.32),.034,INK)
	a.blob(first+Vector3(s*.227,.16,.327),Vector3(.137,.061,.101),paint,12)
	if not sport:
		for z in [.041,end-.49]:
			a.link(Vector3(s*low,y,z),Vector3(s*top,high-.06,z),.065,INK)
		if not ute:a.link(front+Vector3.UP*.11,back+Vector3.UP*.11,.026,INK)
		a.box(Vector3(s*w,.292,0),Vector3(.142,.075,1.63),INK)
	else:
		var p=Vector3(.996*s,.38,.77)
		a.tri(p+Vector3(0,.25,-.53),p+Vector3(0,.31,.16),p+Vector3(0,-.077,-.047),INK,n)
		a.link(Vector3(s*.525,.76,1.91),Vector3(s*.525,1.039,2.072),.034,INK)
	if road:return
	for z in ([-.79,.745] if sport else [-.759,.041,.72]):
		a.link(Vector3(s*w*.965,y-.061,z),Vector3(s*w*.989,.378,z),.008,INK,5)
		a.link(Vector3(s*w*.99,y-.135,z),Vector3(s*w*.99,y-.135,z-.171),.017,INK,6)
func fascia(s,road):
	var height=.46 if sport else belt-.263
	var nose=Vector3(s*w*.61,height,-l-.023)
	var rear=Vector3(s*w*.595,belt-.193,l+.022)
	a.blob(nose,Vector3(.216,.084,.053),INK,16)
	for j in [-1,1]:
		a.link(nose+Vector3(-s*.154,j*.029,-.05),nose+Vector3(s*.162,j*.029+.019,-.05),.014,Color("e9faff"))
	a.box(rear,Vector3(.47,.139,.052),INK)
	a.box(rear+Vector3(0,.012,.033),Vector3(.435,.061,.022),RED)
	a.box(Vector3(s*.22,height-.061,-l-.026),Vector3(.46,.196,.073),INK)
	a.box(Vector3(s*.211,.341 if sport else .572,l+.036),Vector3(.428,.193,.041),INK)
	for i in 8:
		a.box(Vector3(s*(.037+i*.049),height-.061,-l-.07),Vector3(.009,.17,.01),ALLOY)
	if not ute:
		var p=Vector3(s*.64,.232 if sport else .36,l+.046)
		a.tube(p,.078,.152,ALLOY,AX,16)
		a.tube(p+Vector3.BACK*.08,.061,.02,INK,AX,16)
	if road:return
	for j in 5:a.box(Vector3(s*(.11+.086*j),.206,l+.029),Vector3(.033,.12,.199),RUBBER)
func bumper(s):
	var z=-l-.056
	if sport:
		var low=Vector3(s*.088,.264,z)
		var outer=Vector3(s*.845,.244,z+.054)
		a.quad(low,outer,outer+Vector3(-s*.048,.112,-.042),low+Vector3(s*.164,.081,0),INK,Vector3.FORWARD)
		a.link(low,outer,.033,RUBBER)
		for j in 3:
			a.link(Vector3(s*(.55+j*.082),.287,z-.029),Vector3(s*(.574+j*.085),.35,z-.032),.012,ALLOY)
		a.link(Vector3(s*.72,.475,z),Vector3(s*.852,.662,z+.346),.032,Color("d2ecff"))
		a.link(Vector3(s*.904,.274,z+.099),Vector3(s*.91,.156,z+.01),.035,INK)
		a.link(Vector3(s*.33,.544,z+.112),Vector3(s*.49,.827,-1.27),.017,paint.lightened(.11))
		a.link(Vector3(s*.99,.178,.95),Vector3(s*.988,.178,-.91),.046,INK)
		return
	var nose=Vector3(.456*s,.491,z)
	a.box(nose,Vector3(.94,.229,.157),RUBBER)
	a.box(nose+Vector3(0,-.116,0),Vector3(.914,.044,.171),ALLOY)
	a.box(nose+Vector3(0,.202,.012),Vector3(.89,.123,.068),INK)
	a.box(nose+Vector3(.239*s,.02,-.087),Vector3(.293,.143,.031),INK)
	a.box(nose+Vector3(.239*s,.031,-.11),Vector3(.171,.034,.023),SILVER)
	for j in 3:
		a.box(nose+Vector3(-.233*s,.17+.037*j,-.078),Vector3(.456,.013,.055),ALLOY)
	a.box(Vector3(s*.443,.746,l+.021),Vector3(.861,.047,.049),ALLOY)
	a.box(Vector3(s*.466,.417,l+.024),Vector3(.94,.146,.114),INK)
	if ute:
		a.box(Vector3(0,1.093,z-.037),Vector3(1.59,.036,.034),Color("e8ffff"))
		a.box(Vector3(0,.95,l+.04),Vector3(1.26,.043,.039),RED)
	else:
		var lamp=Vector3(s*.622,1.06,z-.07)
		a.tube(lamp,.182,.123,INK,AX,24)
		a.tube(lamp-Vector3.BACK*.071,.142,.023,SILVER,AX,24)
		a.tube(lamp-Vector3.BACK*.09,.109,.029,GLASS,AX,24)
		a.tube(lamp-Vector3.BACK*.116,.065,.037,WHITE_LED,AX,18)
		for i in 5:
			a.box(Vector3(s*.31,2.079,-.57+i*.54),Vector3(.61,.052,.082),INK)
		for end in [-1,1]:
			for j in 15:
				var p=Vector3(w*s,r,axle*end)
				a.link(p+Basis(Vector3.RIGHT,-PI*j/15.)*Vector3.BACK*.537,p+Basis(Vector3.RIGHT,-PI*(j+1)/15.)*Vector3.BACK*.537,.053,RUBBER)
const WHITE_LED=Color("f1fcff")
