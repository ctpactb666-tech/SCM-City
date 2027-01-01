extends RefCounted

var g
var a
var people=[]
var level=0
var search=0.
var hold=0.
var victim=-1


var chase=[]
func _init(game):
	g=game
	a=g.art

func quadcopter():
	var root=Node3D.new()
	g.add_child(root)
	var ink=Color("12233a")
	var ice=Color("f0f5ff")
	var alloy=Color("788899")
	a.loft(Vector3.ZERO,[[-.18,.19,.38,0],[-.12,.34,.51,0],[.09,.39,.56,0],[.23,.25,.38,.06]],ice,22)
	a.box(Vector3(0,.01,0),Vector3(.78,.117,.82),ink)
	a.tube(Vector3.UP*.244,.14,.064,ink,Basis.IDENTITY,16)
	a.blob(Vector3(0,-.225,-.33),Vector3(.18,.18,.18),ink,16)
	a.tube(Vector3(0,-.223,-.486),.106,.084,alloy,Basis(Vector3.RIGHT,PI/2),22)
	a.tube(Vector3(0,-.223,-.532),.081,.031,Color("2060aa"),Basis(Vector3.RIGHT,PI/2),22)
	var points=[]
	for side in [-1,1]:
		a.link(Vector3(.29*side,-.43,-.45),Vector3(.29*side,-.43,.45),.026,ink)
		for j in [-1,1]:
			var p=Vector3(side*.694,.118,j*.636)
			points.append(p)
			a.link(Vector3(0,-.08,0),p,.081,ink)
			a.link(Vector3(.24*side,0,.37*j),p,.045,alloy)
			a.link(Vector3(.29*side,-.43,j*.25),Vector3(.2*side,-.06,j*.27),.024,ink)
			a.tube(p,.115,.22,ink)
			a.tube(p+Vector3.UP*.08,.122,.057,ice)
	a.part(root)
	for j in 4:
		a.box(Vector3.ZERO,Vector3(.91,.028,.074),ink)
		a.tube(Vector3.ZERO,.063,.071,alloy)
		a.part(root,points[j]+Vector3.UP*.154)
	for j in [-1,1]:
		a.box(Vector3.ZERO,Vector3(.42,.083,.162),ice)
		a.part(root,Vector3(.216*j,.144,-.437)).material_override=a.bulb_material("ff1842" if j<0 else "168eff")
	chase.append(Vector2.ZERO)
	return root

func register(i,w):
	var elder=i%8 in [1,6]
	var wide=[1.29,.99,.83,1.08,1.41,.94,1.19,1.02][i%8]
	var tall=.91 if elder else [.95,1.09,1.,1.02,.97][i%5]
	w.scale=Vector3(wide,tall,wide)
	if elder:
		a.link(Vector3(.32,.048,-.21),Vector3(.32,.94,-.19),.022,Color("6d3b20"))
		a.link(Vector3(.32,.94,-.3),Vector3(.32,.94,-.102),.033,Color("503420"))
		a.blob(Vector3(0,1.756,-.02),Vector3(.113,.087,.134),Color("c7c5c6"))
		a.part(w)
	var x=fposmod(i*113.+17.,868.)-434.
	var z=10. if i%4==0 else -14.-96.*(i%6)
	if i<8:
		x=7+i*10.
		z=11. if i%2==0 else -14.
	var home=1440 if i>=28 else 0
	people.append({"point":Vector2(home+x,z),"home":home,"dir":1 if i%2==0 else -1,"pace":.73 if elder else 1.15+.18*(i%4),"elder":elder,"down":0.,"hp":2,"panic":0.})
func crowd(dt):
	for i in people.size():
		var w=g.walkers[i]
		var p=people[i]
		if p.down>0:
			p.down-=dt
			w.visible=p.down>19 and not g.inside and p.point.distance_to(g.pos)<86
			w.rotation.x=-minf(1.54,(25.-p.down)*3.3)
			w.position.y=.12
			if p.down<=0:
				p.hp=2
				w.rotation.x=0.
				p.point.x=p.home-395*p.dir
			continue
		if g.beach.respond(i,w,p,dt):continue
		p.panic=maxf(0,p.panic-dt)
		var walk=p.pace*(2.76 if p.panic>0 else 1.)
		p.point.x+=dt*walk*p.dir
		if i>=28 and i%6 in [2,3,4,5] and i%4!=0:
			p.point.y=g.art.urban.east(p.point.x,i%6).y-10.2
		if absf(p.point.x-p.home)>435:p.dir*=-1
		w.position=g.ground(p.point,.119)
		w.visible=p.point.distance_squared_to(g.pos)<89*89 and not g.inside
		if w.visible:
			g.pose(w,p.dir*PI/2,walk,false,dt)
			if p.elder:
				var sk=w.get_meta("sk")
				a.turn_bone(sk,"Spine",Vector3.RIGHT,.164)
				a.turn_bone(sk,"RightArm",Vector3.RIGHT,-.41)
func alarm(amount):
	level=mini(3,level+amount)
	search=22.+level*8.
	g.note("Розыск  "+"★".repeat(level)+"  •  уйди от патруля")
func hit(i):
	var p=people[i]
	p.hp-=2 if g.weapon==1 else 1
	alarm(1)
	if p.hp<=0:p.down=25.
func scatter(at):
	for p in people:
		if p.point.distance_to(at)<27:
			p.panic=6.
			p.dir=1 if p.point.x>at.x else -1
func tick(dt):
	crowd(dt)
	if level:
		search-=dt
		if search<=0:
			level=0
			g.note("Патруль потерял след")
	var engaged=0
	var near=false
	for i in g.drones.size():
		if g.hp_list[i]==0 and g.cooldown[i]<g.clock:g.hp_list[i]=3
		var d=g.drones[i]
		var t=g.clock*(1.12+.09*(i%4))
		var pos=g.TARGETS[i]+Vector2(4.5*sin(t+i),2.6*sin(t*1.95+i))
		var y=3.55+1.23*sin(t*1.47+.4*i)
		if level and g.hp_list[i] and engaged<level and not g.inside and not g.on_wheel and not g.is_boat(g.v):
			if chase[i]==Vector2.ZERO:chase[i]=g.pos+Vector2.RIGHT.rotated(i*2.)*32.
			chase[i]=chase[i].move_toward(g.pos+Vector2.RIGHT.rotated(t+i*2.4)*7.4,dt*(10.+level*2.))
			pos=chase[i]
			y+=1.
			engaged+=1
		else:chase[i]=Vector2.ZERO
		d.position=g.ground(pos,y)
		d.visible=g.hp_list[i]>0 and not g.inside and g.pos.distance_to(pos)<130.
		if not d.visible:continue
		d.rotation=Vector3(.11*cos(t),-atan2(g.pos.x-pos.x,pos.y-g.pos.y),.15*sin(2*t))
		for j in 4:d.get_child(1+j).rotation.y=(1 if j in [1,2] else -1)*g.clock*67.
		d.get_child(5).visible=fposmod(g.clock, .32)<.16
		d.get_child(6).visible=not d.get_child(5).visible
		if (level or g.job==1) and not g.on_wheel and not g.is_boat(g.v) and g.pos.distance_to(pos)<14. and (chase[i]!=Vector2.ZERO or g.clear_path(g.pos,pos)):
			if level and g.v<0 and g.speed<.45 and g.shot<-.85 and g.pos.distance_to(pos)<10.:
				near=true
			elif g.hurt<=0 and g.intake<0:
				g.hurt=2.2
				if g.armor>0:g.armor-=1
				else:g.damage(10+level*3,"Полицейский патруль")
				if g.intake>=0:return
	hold=hold+dt if near else 0.
	if hold>=4.:g.admit(true,"Задержание патрулём")
func aim():
	g.target=-1
	victim=-1
	if g.intake>=0 or g.v>=0 or g.inside or g.on_wheel:return
	var ray=-g.cam.global_basis.z
	var best=1.
	for i in g.drones.size():
		var d=g.drones[i]
		if not d.visible:continue
		var diff=d.position-g.cam.position
		var accuracy=diff.cross(ray).length()/(1.14+.027*diff.length())
		if diff.dot(ray)>3 and diff.length()<62 and accuracy<best and g.clear_path(g.pos,Vector2(d.position.x,d.position.z)):
			best=accuracy
			g.target=i
	for i in people.size():
		var p=people[i]
		if p.down>0 or not g.walkers[i].visible:continue
		var diff=g.walkers[i].position+Vector3.UP*1.12-g.cam.position
		var accuracy=diff.cross(ray).length()/(.61+.009*diff.length())
		if diff.dot(ray)>3 and diff.length()<45 and accuracy<best and g.clear_path(g.pos,p.point):
			best=accuracy
			victim=i
			g.target=-1
