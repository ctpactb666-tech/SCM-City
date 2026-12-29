extends RefCounted
const SPOT=Vector2(604,445)
const ACTIONS=["Привет","Аплодисменты","Поклон","Шаг","Волна","Диско"]
var g
var guests=[]
var action=-1
var timer=0.
var partner=-1
var invited=false
func _init(game):
	g=game
	var a=g.art
	var wood=Color("ad794f")
	var linen=Color("fff1d3")
	var base=g.ground(SPOT)
	for i in 35:
		a.box(base+Vector3((i-17)*.33,.012,0),Vector3(.32,.08,7.36),wood.lightened(.025*(i%4)))
	for s in [-1,1]:
		for z in [-3.45,3.45]:
			var p=base+Vector3(5.58*s,0,z)
			a.link(p,p+Vector3.UP*4.63,.092,wood)
			a.link(p+Vector3.UP*4.53,p+Vector3(-11.16*s,4.53,0),.026,wood)
			for i in 12:
				var p1=p+Vector3(-i*.47*s,4.52-.36*sin(i*.27),0)
				a.link(p1,p1+Vector3(-.47*s,.36*(sin(i*.27)-sin((i+1)*.27)),0),.018,wood)
		for j in 4:
			var p=base+Vector3(s*(8+j*4.6),0,-1.+1.7*sin(j*3.4))
			a.link(p,p+Vector3.UP*2.7,.044,wood)
			for k in 18:
				var v=Vector3.UP*2.87
				var l=Basis(Vector3.UP,k*TAU/18.)*Vector3(1.81,2.1,0)
				var r=Basis(Vector3.UP,(k+1)*TAU/18.)*Vector3(1.81,2.1,0)
				a.tri(p+v,p+l,p+r,linen if k%2 else Color("ea6538") if s==1 else Color("008e9b"),Vector3.UP)
			for i in [-1,1]:
				var seat=p+Vector3(.73*i,.43,.85)
				a.box(seat,Vector3(.68,.054,1.42),linen)
				a.box(seat+Vector3(0,.27,-.98),Vector3(.68,.047,.84),linen,Basis(Vector3.RIGHT,.76))
				for side in [-1,1]:
					a.link(seat+Vector3(side*.31,-.42,-.57),seat+Vector3(side*.31,0,.57),.034,wood)
					a.link(seat+Vector3(side*.31,-.42,.57),seat+Vector3(side*.31,0,-.57),.034,wood)
	a.part(g).visibility_range_end=215.
	for z in [-3.45,3.45]:
		for i in range(-11,12):a.blob(base+Vector3(.47*i,4.1+.36*(1.-cos(i*.135)),z),Vector3.ONE*.083,linen,7)
	a.part(g).material_override=a.bulb_material("ffd070")
	for i in 7:
		var w=a.person([1,4,0,6,2,7,5][i],[i%4,(i+2)%4,i%3,3],true)
		g.add_child(w)
		var phi=i*TAU/7.
		w.position=base+Vector3(sin(phi)*3.3,.085,cos(phi)*2.21)
		w.rotation.y=phi
		w.hide()
		guests.append(w)
func start(k):
	action=k
	timer=0.
	partner=-1
	invited=false
	g.aiming=false
	if k<0:return
	var nearest=5.
	for i in g.patrol.people.size():
		var p=g.patrol.people[i]
		var d=p.point.distance_to(g.pos)
		if d<nearest and not p.down and not p.panic:
			nearest=d
			partner=i
	if partner>=0:
		var p=g.patrol.people[partner].point
		g.facing=g.pos.angle_to_point(p)+PI/2
	elif g.pos.distance_to(SPOT)<6:
		invited=true
		g.facing=g.yaw+PI
	else:g.facing=g.yaw+PI
func pose(w,k,t):
	if k>=3:
		g.club.dance(w,k-3,t*9.)
		return
	var sk=w.get_meta("sk")
	var f=smoothstep(0.,.31,t)*(1.-smoothstep(2.1,2.6,t))
	if k==0:
		g.art.turn_bone(sk,"RightArm",Vector3.RIGHT,-2.14*f)
		g.art.turn_bone(sk,"RightArm",Vector3.BACK,.36*f)
		g.art.turn_bone(sk,"RightForeArm",Vector3.RIGHT,-.87*f)
		g.art.turn_bone(sk,"RightForeArm",Vector3.BACK,.55*sin(t*9.)*f)
	elif k==1:
		for s in ["Left","Right"]:
			var x=1 if s=="Left" else -1
			g.art.turn_bone(sk,s+"Arm",Vector3.RIGHT,-1.09*f)
			g.art.turn_bone(sk,s+"ForeArm",Vector3.RIGHT,-.81*f)
			g.art.turn_bone(sk,s+"ForeArm",Vector3.UP,x*f*(.46+.39*sin(t*14.)))
	else:
		g.art.turn_bone(sk,"Spine",Vector3.RIGHT,-.68*f)
		g.art.turn_bone(sk,"Head",Vector3.RIGHT,-.18*f)
func frame(dt):
	if g.v>=0 or g.inside or g.on_wheel or g.speed>.1 or g.jump>0. or g.aiming or g.shot>-.2 or g.intake>=0:
		if action>=0:start(-1)
	var close=g.pos.distance_to(SPOT)<64 and not g.inside
	for i in guests.size():
		var w=guests[i]
		w.visible=close
		if close:
			if invited and action>=0 and timer>.36:
				g.pose(w,-w.rotation.y,0.,false,dt)
				pose(w,action,timer-.36)
				w.position.y+=.046 if action>=3 else 0.
			else:
				g.club.dance(w,i%3,g.clock*9.+i*.75)
				w.position.y+=.046
	if action<0:return
	timer+=dt
	pose(g.player,action,timer)
	if partner>=0:
		var p=g.patrol.people[partner]
		if p.down or p.panic or p.point.distance_to(g.pos)>6.:partner=-1
	elif invited and not close:invited=false
	if action<3 and timer>3.1:start(-1)
func respond(i,w,p,dt):
	if i!=partner or p.panic>0:return false
	w.visible=true
	w.position=g.ground(p.point,.119)
	g.pose(w,p.point.angle_to_point(g.pos)+PI/2,0.,false,dt)
	if timer>.4:pose(w,action,timer-.4)
	return true
