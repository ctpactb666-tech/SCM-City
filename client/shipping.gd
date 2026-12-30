extends RefCounted

const LENGTH=[68.,84.,98.,106.,120.]
const BEAM=[13.,15.,17.,19.,21.]
const TYPES=["Feeder","Coaster","Tanker","Ferry","Panamax"]
const WHITE=Color("f1e9d8")
const WINDOW=Color("142b40")
const DARK=Color("252f39")
const OCHRE=Color("f2aa3a")
const PAINT=[Color("225475"),Color("314456"),Color("14655c"),Color("eae8db"),Color("9b382f")]
static func build(a,i):
	var l=LENGTH[i]
	var w=BEAM[i]*.5
	var ship=Node3D.new()
	ship.name=TYPES[i]
	a.scene.add_child(ship)
	var prev=[]
	# Stations along the keel, styled after broad-beam coastal freight hulls.
	for point in [[-.515,.014,1.3],[-.502,.26,1.15],[-.474,.59,.79],[-.432,.84,.42],[-.36,.98,.08],[-.30,1.,0.],[.36,1.,0.],[.45,.99,.14],[.485,.88,.25],[.5,.74,.27]]:
		var now=[]
		for level in [[-2.85,.56],[-.11,.94],[.56,.96],[3.32,1.],[3.56,1.]]:
			now.append(Vector3(w*point[1]*level[1],level[0]+point[2]*maxf(0.,level[0]/3.56),point[0]*l))
		if prev:
			a.quad(prev[4],now[4],now[4]*Vector3(-1,1,1),prev[4]*Vector3(-1,1,1),Color("5c6564"),Vector3.UP)
			for s in [-1,1]:
				var sign_v=Vector3(s,1,1)
				for k in 4:
					var f=prev[k]*sign_v
					var t=now[k]*sign_v
					var n=(prev[k+1]*sign_v-f).cross(t-f).normalized()*s
					a.quad(f,t,now[k+1]*sign_v,prev[k+1]*sign_v,[Color("af432e"),Color("272d34"),PAINT[i],WHITE if i!=3 else WINDOW][k],n)
				for h in [.49,.93]:a.link(prev[4]*sign_v+Vector3.UP*h,now[4]*sign_v+Vector3.UP*h,.045,WHITE,5)
				var count=ceili((prev[4]-now[4]).length()/3.)
				for j in count:
					var q=prev[4].lerp(now[4],float(j)/count)*sign_v
					a.link(q,q+Vector3.UP*.96,.045,WHITE,5)
		else:a.link(now[0],now[4],.13,PAINT[i])
		prev=now
	for k in 4:a.quad(prev[k],prev[k+1],prev[k+1]*Vector3(-1,1,1),prev[k]*Vector3(-1,1,1),PAINT[i],Vector3.BACK)
	var base=Vector3(0,3.54,l*(-.21 if i==3 else .367))
	for j in (4 if i==3 else 3):
		var mid=base+Vector3(0,1.21+j*2.39,0)
		var width=w*(1.72 if j==2 else 1.28)
		var span=l*.69 if i==3 and j<3 else 9.2
		if span>10:mid.z=0.
		a.box(mid,Vector3(width,2.38,span),WHITE)
		a.box(mid+Vector3.UP*1.14,Vector3(width+.62,.18,span+.56),Color("aebcc1"))
		for s in [-1,1]:
			for z in int(span/2.):
				a.box(mid+Vector3(s*width*.5,.13,-span*.5+1.+2*z),Vector3(.09,.86,1.33),WINDOW)
			for x in int(width/1.53):
				a.box(mid+Vector3(-width*.5+.92+x*1.53,.1,span*.501*s),Vector3(1.18,1.,.12),WINDOW)
	for s in [-1,1]:
		var cabin=Vector3(s*w*.82,5.23,l*.31)
		a.blob(cabin,Vector3(1.,.87,3.23),Color("fb5a1f"))
		a.blob(cabin+Vector3.UP*.55,Vector3(.83,.57,1.85),WHITE)
		for z in [-2.,2.]:a.link(cabin+Vector3(0,-1.62,z),cabin+Vector3(-s,1.54,z),.11,WHITE)
		a.tube(Vector3(w*s*.5,4.35,-l*.409),.35,1.56,DARK)
	var chimney=Vector3(0,10.1,l*(.196 if i==3 else .432))
	a.tube(chimney,1.59,6.6,Color("d75835"))
	a.tube(chimney+Vector3.UP*3.5,1.63,.88,DARK)
	var mast=base+Vector3.UP*(9.6 if i==3 else 7.24)
	a.tube(mast+Vector3.UP*2.65,.18,5.3,WHITE,Basis.IDENTITY,8,.073)
	for h in [1.73,3.6]:
		a.box(mast+Vector3.UP*h,Vector3(4.5,.13,.24),WHITE)
	a.blob(mast+Vector3(1.77,.68,0),Vector3.ONE*.76,WHITE)
	if i in [0,4]:
		for row in (5 if i==0 else 8):
			for col in (4 if i==0 else 7):
				for j in (1+(row+col)%2 if i==0 else 2+(row+col)%3):
					var size=Vector3(2.46,2.48,7.86 if i==0 else 8.82)
					var p=Vector3((col-(1.5 if i==0 else 3.))*2.55,4.82+j*2.51,-l*.298+row*(size.z+.22))
					var color=[Color("b6402c"),Color("486c86"),Color("379687"),Color("b4bdbe"),Color("c8933e")][(row*7+col*3+j*j)%5]
					a.box(p,size,color)
					if col==0 or col==(3 if i==0 else 6):
						for rib in range(-3,4):a.box(p+Vector3(signf(p.x)*1.24,0,rib),Vector3(.076,2.34,.08),color.darkened(.24))
	elif i==2:
		for s in [-1,1]:
			for j in 5:
				var p=Vector3(s*w*.48,3.85,(j-2.34)*12.)
				a.tube(p,3.04,.56,Color("a46244"),Basis.IDENTITY,16)
				a.link(p+Vector3.UP*.46,Vector3(0,4.31,p.z),.14,WHITE)
			for x in 3:a.link(Vector3(s*(.29+x*.47),4.6,-l*.36),Vector3(s*(.29+x*.47),4.6,l*.27),.21,WHITE if x!=1 else OCHRE)
	elif i==1:
		for j in 3:
			var p=Vector3(0,4.,(j-1.18)*17.)
			a.box(p,Vector3(11.34,1.,15.4),Color("984633"))
			for k in 6:a.blob(p+Vector3(k%2*4.-2.,.39,4.*(k/2-1)),Vector3(3.2,1.74,3.53),Color("443e39"))
			var foot=p+Vector3(-5.84,0,-8.)
			var top=foot+Vector3(0,9.,0)
			var hook=top+Vector3(8,3,7)
			a.tube(foot+Vector3.UP*4.5,.63,9.,OCHRE)
			a.link(top,hook,.42,OCHRE)
			a.link(top+Vector3.UP*3.,hook,.055,DARK)
			a.link(top,top+Vector3.UP*3.,.14,OCHRE)
			a.link(hook,hook-Vector3.UP*5.,.057,DARK)
			a.box(top,Vector3(2,2,2),OCHRE)
	else:
		for s in [-1,1]:
			for j in 22:a.tube(Vector3(s*w,2.14,(j-11)*3.),.37,.24,WINDOW,Basis(Vector3.FORWARD,PI/2))
	a.part(ship).name="Hull"
	var wake=MeshInstance3D.new()
	wake.mesh=PlaneMesh.new()
	wake.mesh.size=Vector2(w*4.7,64.)
	wake.position=Vector3(0,.27,l*.5+29.)
	wake.material_override=ShaderMaterial.new()
	wake.material_override.shader=preload("res://freight_wake.gdshader")
	wake.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	wake.name="Wake"
	ship.add_child(wake)
	return ship

static func travel(g,sea,i,dt):
	var ship=g.ships[i]
	var along=ship.get_meta("phase",[4.12,5.13,3.47,1.8,.33][i])
	var speed=4.2+i*.74
	var dx=-1120.*sin(along)
	var dz=119.*cos(along)
	var step=(1. if i%2==0 else -1.)*dt*speed/maxf(1.,Vector2(dx,dz).length())
	# Brake for divers and small craft instead of pushing them through the hull.
	var pos=Vector2(594.+1120.*cos(along),798.+324.*i+119.*sin(along))
	var range2=pos.distance_squared_to(g.pos)
	if range2<150.*150.:
		var r=g.ground(g.pos)-g.ground(pos)
		var offset=Basis(Vector3.UP,ship.rotation.y).inverse()*r
		if absf(offset.x)<BEAM[i]*.5+14. and absf(offset.z)<LENGTH[i]*.5+20.:step=0.
	ship.set_meta("phase",along+step)
	ship.visible=range2<pow(g.cam.far+LENGTH[i],2)
	ship.position=g.ground(pos,-.43+sea.tide)
	if not ship.visible:return
	ship.position.y+=(sea.wave(pos)-sea.tide)*.21
	ship.rotation=Vector3(.006*sea.weather.x*sin(sea.clock+i),atan2(-dx,-dz)+(PI if i%2 else 0.),.017*sea.weather.x*cos(.72*sea.clock+i))
	var wake=ship.get_node("Wake")
	wake.visible=range2<420.*420. and absf(step)>.0000001
	if wake.visible:wake.material_override.set_shader_parameter("night",g.night)
static func obstructed(g,p):
	if p.y<600.:return false
	for i in g.ships.size():
		var ship=g.ships[i]
		var margin=2. if g.shore.swimming else g.art.HULL[g.v][0]*.55
		var loc=ship.to_local(g.ground(p))
		if absf(loc.x)<BEAM[i]*.5+margin and absf(loc.z)<LENGTH[i]*.5+margin:
			return p.distance_squared_to(Vector2(ship.position.x,ship.position.z))<g.pos.distance_squared_to(Vector2(ship.position.x,ship.position.z))
	return false
