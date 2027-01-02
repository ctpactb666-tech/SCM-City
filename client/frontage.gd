extends RefCounted

# A separate short-range surface per block. Coordinates in metres, origin
# at the sill, +Z pointing out towards the pavement. No per-shop viewports.
var batch
var instances=[]
const BRONZE=Color("ad8559")
const METAL=Color("24303b")
const LAMP=Color("ffe5a32c")
const LINEN=Color("f4ebd2")
const PALETTES=["23554f","9e4532","2d4458","9b653b","4b4457","5c652c","235668"]
const NAMES=["АРКА","РИФ","ВОЛНА","ПОРТ","МАЯК","БРИЗ","ЛИРА","ПАРК","ЛИМАН","ОПАЛ","НАВА"]
# Small geometric capitals for the names of the residential buildings.
# Each pair of digits represents a point on a 4 x 6 grid.
const STROKES={
	"А":["002640","1131"],"Б":["4606003041423303"],"В":["00063645443303","3342413000"],
	"З":["05163645443313","334241301001"],"И":["06004640"],"К":["0600","460340"],
	"Л":["0011164640"],"М":["0006234640"],"Н":["0600","0343","4046"],
	"О":["011030414536160501"],"П":["00064640"],"Р":["00063645443303"],
	"Т":["0646","2620"],"Ф":["2620","041535444231110204"],"Я":["40461605041343","2300"]
}

func begin(a):
	var keep=a.mesh
	if not batch:
		batch=SurfaceTool.new()
		batch.begin(Mesh.PRIMITIVE_TRIANGLES)
	a.mesh=batch
	return keep

func flush(a,pos=Vector3.ZERO,code=""):
	var key="arcade"+code if code!="" else ""
	if not batch and (key=="" or not a.cache.has(key)):return
	var original=a.mesh
	if batch:a.mesh=batch
	var entry=a.part(a.scene,pos,key)
	a.mesh=original
	batch=null
	entry.name="StreetDetail"
	entry.visibility_range_end=144.
	instances.append(entry)

func quality(q):
	for item in instances:
		item.visibility_range_end=[114.,147.,188.][q]
		item.cast_shadow=int(q!=0)

func inscription(a,p,t,label,step_size):
	var origin=p-t.x*(label.length()*7.-3.)*.5*step_size
	for i in label.length():
		for path in STROKES[label[i]]:
			var prev
			for j in range(0,path.length(),2):
				var s=origin+(t.x*float(int(path[j])+7*i)+t.y*float(int(path[j+1])))*step_size
				if j:
					var v=(s-prev).normalized()*.41*step_size
					var w=t.z.cross(v)
					a.quad(prev-v-w,prev-v+w,s+v+w,s+v-w,LAMP,t.z)
				prev=s

func canopy(a,p,t,span,dye):
	var plate=p+t.y*3.23+t.z*.17
	var awning=Basis(Vector3.RIGHT,.31)
	var reach=awning.z*1.67
	var count=2*maxi(3,roundi(span*1.32))+1
	for k in count:
		var u=(float(k)/count-.5)*span
		var x=t.x*(span/count)
		var start=plate+t.x*u
		var lip=start+t*reach
		var tone=dye if k%2==0 else LINEN
		a.quad(start,start+x,lip+x,lip,tone,t*awning.y)
		a.quad(lip,lip+x,lip+x-t.y*.196,lip-t.y*.196,tone.darkened(.055),t.z)
	for s in [-1,1]:
		var edge=plate+t.x*s*(span*.5-.065)
		a.link(edge-t.y*.83,edge+t*reach,.027,METAL,5)

func entrance(a,face,t,width,id,side,offset):
	var prev=begin(a)
	var p=face+t.x*offset
	var dye=Color(PALETTES[posmod(id+side*2,PALETTES.size())])
	var stone=Color("dbcbb6") if id%2 else Color("968c80")
	var color=dye.darkened(.47)
	var warm=BRONZE if id%3 else Color("b9c9c7")
	# Recessed double doors with a stone surround, closing rail and paired pulls.
	a.box(p+t*Vector3(0,1.52,.19),Vector3(2.84,2.91,.16),METAL,t)
	a.box(p+t*Vector3(0,1.52,.289),Vector3(2.52,2.55,.046),Color("27465a60"),t)
	a.box(p+t*Vector3(0,1.5,.336),Vector3(.059,2.79,.084),warm,t)
	a.box(p+t*Vector3(0,.168,.34),Vector3(3.43,.13,.74),stone,t)
	a.box(p+t*Vector3(0,2.99,.48),Vector3(3.78,.18,1.03),color,t)
	for k in [-1,1]:
		a.box(p+t*Vector3(k*1.55,1.55,.29),Vector3(.275,2.94,.52),stone,t)
		a.box(p+t*Vector3(k*.166,1.37,.415),Vector3(.045,.76,.063),BRONZE,t)
		a.box(p+t*Vector3(k*1.559,2.21,.595),Vector3(.112,.55,.13),LAMP,t)
		var dist=width*.5-k*offset
		var len=dist-2.37
		var center=p+t.x*k*(dist*.5+.64)
		# The canopy clears both the pavement and the first-floor windows.
		if len>3.7 and (id+side)%3==0:
			canopy(a,center,t,len,dye)
		else:
			a.box(center+t*Vector3(0,3.15,.42),Vector3(len,.11,.73),color,t)
			a.box(center+t*Vector3(0,3.07,.75),Vector3(len,.041,.046),LAMP,t)
			for j in range(1,4):
				var x=(j*.25-.5)*len
				a.box(center+t*Vector3(x,1.69,.184),Vector3(.047,2.86,.074),METAL,t)
		a.box(center+t*Vector3(0,.313,.208),Vector3(len,.37,.31),METAL,t)
	a.box(face+t*Vector3(0,3.617,1.62),Vector3(width+.025,.493,.16),color,t)
	a.box(face+t*Vector3(0,3.35,1.623),Vector3(width+.026,.056,.17),warm,t)
	inscription(a,p+t*Vector3(0,3.451,1.724),t,NAMES[(id/3+side*5)%NAMES.size()],.056)
	a.mesh=prev

func balcony(a,at,t,span,style):
	var p=at-t.y*1.166
	var wood=Color("885d47") if style%2 else METAL
	a.box(p+t.z*.658,Vector3(span,.158,1.47),Color("d8cfc0"),t)
	var prev=begin(a)
	a.box(p+t*Vector3(0,1.024,1.343),Vector3(span,.073,.093),wood,t)
	for s in [-1,1]:
		a.box(p+t*Vector3(s*(span*.5-.033),.51,.72),Vector3(.07,.99,1.32),Color("47657960"),t)
	var count=ceili(span*3.47)
	for j in count+1:
		var x=(float(j)/count-.5)*(span-.084)
		var v=p+t.x*x+t.z*1.344
		var w=t.x*(.039 if j%4 else .06)
		a.quad(v,v+w,v+w+t.y,v+t.y,METAL,t.z)
	a.mesh=prev
	if style%3:
		var planter=p+t*Vector3((span*.5-.79)*(-1 if style%2 else 1),.247,1.)
		a.box(planter,Vector3(1.39,.422,.54),wood,t,.93)
		a.orchard.bush(planter+t.y*.171,.81,Color("346042"),style%4==0,7)


# Work in the roof frame. The membrane, coping and access enclosure stay in
# the skyline mesh. Small service equipment shares the existing facade batch.
func roof(a,p,t,w,d,variant,trim):
	var metal=Color("657079")
	var sheet=Color(["8a8b86","837c70","646f74","737c82"][variant%4])
	sheet.a=.575
	var x=t.x*(w*.5-.08)
	var z=t.z*(d*.5-.08)
	a.quad(p-x-z,p+x-z,p+x+z,p-x+z,sheet,t.y)
	for sign0 in [-1,1]:
		a.box(p+(x-t.x*.09)*sign0+t.y*.224,Vector3(.228,.5,d-.12),trim,t)
		a.box(p+(z-t.z*.09)*sign0+t.y*.224,Vector3(w-.12,.5,.228),trim,t)
	var lift=p+t*Vector3(.21*w,.964,-.16*d)
	var width=clampf(w*.29,2.38,4.9)
	var depth=clampf(d*.32,2.18,5.3)
	a.box(lift,Vector3(width,2.,depth),trim.darkened(.22),t)
	a.box(lift+t.y*1.04,Vector3(width+.28,.166,depth+.28),metal,t)
	var old=begin(a)
	var door=lift+t.z*depth*.5
	a.box(door,Vector3(1.05,1.94,.075),METAL,t)
	a.box(door+t.z*.042,Vector3(.912,1.84,.06),metal,t)
	a.box(door+t*Vector3(-.278,.11,.105),Vector3(.214,.045,.099),BRONZE,t)
	for j in 4:
		a.box(lift+t*Vector3(-.5*width,.27+j*.129,0),Vector3(.145,.076,1.4),METAL,t)
	if variant%4==0:
		# Two metal flues with cowls and rain collars.
		for j in 2:
			var stack=lift+t*Vector3((j-.5)*.8,1.09,0)
			var h=1.69-j*.54
			a.tube(stack+t.y*(h*.5),.184,h,metal,t,10)
			a.tube(stack+t.y*(h-.17),.205,.34,METAL,t,10)
			a.tube(stack+t.y*h,.302,.163,trim,t,10,.041)
	var count=clampi(floori(w*.43/1.82),2,5)
	if variant%3!=1:
		# Tilted banks of PV modules, back rails and trestles.
		var rot=t*Basis(Vector3.RIGHT,.32)
		var start=p+t*Vector3(-w*.18,.646,d*.219)
		for j in (2 if d>=14. else 1):
			var line=start-t.z*(j*2.52)
			for k in count:
				var c=line+t.x*((k-(count-1)*.5)*1.71)
				a.box(c,Vector3(1.687,.112,2.18),metal,rot)
				var l=rot.x*.802
				var r=rot.z*1.047
				var top=c+rot.y*.063
				a.quad(top-l-r,top+l-r,top+l+r,top-l+r,Color("19354f75"),rot.y)
			for s in [-1,1]:
				var foot=line+t.x*((count*.84-.43)*s)
				for tip in [-1,1]:
					var h=.6-tip*.27
					a.box(foot+t*Vector3(0,h*.5-.646,tip*.815),Vector3(.083,h,.112),METAL,t)
	if variant%3==1 or (w>17. and d>15.):
		for j in (2 if w>=14. else 1):
			var pt=p+t*Vector3(-w*.264+j*2.41,0,-.254*d)
			a.box(pt+t.y*.52,Vector3(1.96,1.08,1.81),metal,t)
			a.box(pt+t.y*1.064,Vector3(2.07,.108,1.93),Color("b1b8b8"),t)
			a.tube(pt+t.y*1.114,.721,.052,METAL,t,12)
			a.tube(pt+t.y*1.152,.167,.063,metal,t,8)
			for i in 6:
				var rot=t*Basis(Vector3.UP,i*TAU/6.)
				var v=pt+t.y*1.148
				a.quad(v,v+rot.z*.659,v+rot.z*.588+rot.x*.266,v+rot.x*.118,metal,t.y)
			for i in 4:
				a.box(pt+t*Vector3(0,.204+i*.195,.915),Vector3(1.55,.088,.061),METAL,t)
	a.mesh=old
