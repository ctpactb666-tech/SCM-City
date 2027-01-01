extends RefCounted

var g
var art
var seated=false
var helm=false
var boat
var deck
var wheel
var rod
var spool
var sections=[]
var cast_time=0.
var float_tip
var string_line
var seat
var phase=0
var timer=0.
var pull=0.
var tension=0.
var specie=0
var sea
var shop_tab=0
const ITEMS=["Спиннинг «Маяк»","Удилище «Прибой»","Троллинг «Шторм»","Червь × 8","Креветка × 8","Блесна × 8","Акваланг","Подводное ружьё"]
const COST=[350,1100,2450,32,76,144,1350,980]
const DESC=["Лёгкая снасть","Быстрее вываживает рыбу","Для крупной рыбы","Бычок, кефаль, окунь","Окунь, сибас, дорадо","Дорадо, тунец, марлин","Баллон на 120 секунд","Гарпун для охоты"]
const FISH=["Бычок","Кефаль","Морской окунь","Сибас","Дорадо","Тунец","Марлин","Акула","Косатка"]
const PAY=[85,120,165,240,370,580,920,1100,1600]
func _init(game):
	g=game
	art=g.art
	build_pier()
	sea=preload("res://dive.gd").new(game)
func reset():
	if sea.active:sea.stop()
	if is_instance_valid(guest):guest.queue_free()
	guest=null
	if is_instance_valid(deck):deck.queue_free()
	boat=null
	helm=false
	seated=false
	phase=0
func board():
	boat=g.fleet[g.v]
	var h=art.HULL[g.v]
	deck=Node3D.new()
	boat.add_child(deck)
	seat=Vector3(.48*h[1],.93*h[2]-.51,.165*h[0]) if g.v!=5 else Vector3(.48*h[1],.93*h[2]+1.43,.84)
	if g.v in [12,13]:seat=Vector3(.48*h[1],.93*h[2]-.51+(2.15 if g.v==13 else 0.),1.38 if g.v==13 else .11*h[0])
	if g.v==11:seat=Vector3(0,-.093,.27)
	var hub=seat+Vector3(0,1.39,-.52)
	var steel=Color("abb9bf")
	var black=Color("142332")
	art.link(hub,hub+Vector3(0,-.37,-.21),.05,black)
	art.box(hub+Vector3(0,-.176,-.165),Vector3(.52,.26,.12),black)
	art.box(hub+Vector3(0,-.13,-.101),Vector3(.4,.13,.015),Color("2dabae"))
	art.part(deck)
	if g.v==11:
		art.link(Vector3(-.39,0,0),Vector3(.39,0,0),.029,steel)
		for s in [-1,1]:art.link(Vector3(.19*s,0,0),Vector3(.41*s,0,.037),.042,black)
	else:
		for j in 36:
			var a=Vector3(sin(j*TAU/36),cos(j*TAU/36),0)
			var b=Vector3(sin((j+1)*TAU/36),cos((j+1)*TAU/36),0)
			art.link(a*.207,b*.207,.023,Color("f1ac35") if j in [0,35] else black)
			if j in [9,18,27]:art.link(Vector3.ZERO,a*.207,.024,steel)
		art.tube(Vector3.ZERO,.068,.074,black,Basis(Vector3.RIGHT,PI/2),22)
	wheel=art.part(deck,hub)
	g.skipper.position=seat
	var sk=g.skipper.get_meta("sk")
	for side in ["Left","Right"]:
		art.turn_bone(sk,side+"UpLeg",Vector3.RIGHT,-1.37)
		art.turn_bone(sk,side+"Leg",Vector3.RIGHT,1.22)
	rod=null
	hands()
func point_bone(sk,name,end,goal):
	var j=sk.find_bone("mixamorig_"+name)
	var now=sk.get_bone_global_pose(j)
	var from=sk.get_bone_global_pose(sk.find_bone("mixamorig_"+end)).origin-now.origin
	var to=goal-now.origin
	if to.length()<.001:return
	now.basis=Basis(Quaternion(from.normalized(),to.normalized()))*now.basis
	sk.set_bone_global_pose(j,now)
func hands():
	var sk=g.skipper.get_meta("sk")
	var inv=sk.global_transform.affine_inverse()
	for side in ["Left","Right"]:
		var sign_x=-1 if side=="Left" else 1
		var goal=wheel.to_global(Vector3(sign_x*(.3 if g.v==11 else .198),.025,.052))
		if seated:
			goal=g.skipper.to_global(Vector3(sign_x*.14,1.07,-.38))
			if rod and phase:goal=rod.to_global(Vector3(0,0,-.19 if sign_x==1 else -.05))
		var joint=sk.get_bone_global_pose(sk.find_bone("mixamorig_"+side+"Arm")).origin
		var dst=inv*goal
		var direction=(dst-joint).normalized()
		var bend=Vector3(-.25*sign_x,-1,-.38).slide(direction).normalized()
		var elbow=joint.lerp(dst,.51)+bend*sqrt(maxf(.001,.297*.297-joint.distance_squared_to(dst)*.25))
		point_bone(sk,side+"Arm",side+"ForeArm",elbow)
		point_bone(sk,side+"ForeArm",side+"Hand",dst)
func swap():
	if absf(g.speed)>.6:g.note("Сначала останови судно");return
	if sea.active:return
	g.speed=0.
	helm=false
	seated=not seated
	phase=0
	if rod:
		rod.hide()
		float_tip.hide()
		string_line.hide()
	g.skipper.position=(seat+Vector3(0,.038,.57) if g.v==11 and not guest else (seat if g.v==11 else seat*Vector3(-1,1,1))) if seated else seat
	g.skipper.rotation.y=1.42 if seated else 0.
	g.yaw=g.facing-1.42 if seated else g.facing
	g.pitch=.18
	g.msg_time=0.
	hands()
func buy(i):
	var e=g.kit
	var owned=(i<3 and (e[0]&(1<<i))!=0) or (i>=6 and e[i]>0)
	if not owned:
		if i>=3 and i<=5 and e[i]>991:g.note("Запас полный");return
		if g.cash<COST[i]:g.note("Не хватает %d E"%(COST[i]-g.cash));return
		if g.hud.confirm!=i:g.hud.confirm=i;return
		g.cash-=COST[i]
		if i<3:e[0]|=1<<i
		elif i<6:e[i]+=8
		else:e[i]=1
	if i<3:e[1]=i
	elif i<6:e[2]=i-3
	g.hud.confirm=-1
	g.note(ITEMS[i]+("  •  выбрано" if owned else "  •  куплено"))
	g.save_game()
func catch_fish(id):
	var gain=PAY[id]
	g.kit[8]+=1
	g.earn(gain)
	g.note(FISH[id]+"  •  %.2f кг  •  +%d E"%[randf_range(.27,.58)*pow(1.86,id),gain])
	g.save_game()
func cast():
	if not seated or sea.active:return
	var e=g.kit
	if phase==1:finish("Снасть смотана");return
	if phase==2:
		phase=3
		tension=.23
		pull=.04
		timer=18.
		return
	if phase:return
	if not e[0] or e[3+e[2]]<=0:
		g.hud.panel("fishing")
		return
	e[3+e[2]]-=1
	specie=e[2]*2+randi_range(0,2)
	timer=randf_range(2.2,5.1)
	phase=1
	g.save_game()
	if rod:rod.queue_free();string_line.queue_free();float_tip.queue_free()
	var base=g.skipper.position+Vector3(-.29,1.13,-.04)
	art.link(Vector3(0,0,.25),Vector3(0,0,-.43),.036,Color("ad7944"))
	art.tube(Vector3(0,-.093,-.14),.089,.091,Color("476178"),Basis(Vector3.BACK,PI/2),18)
	rod=art.part(deck,base)
	rod.name="Rod"
	art.link(Vector3.ZERO,Vector3.UP*.113,.012,Color("d4ae62"))
	art.link(Vector3.UP*.113,Vector3(.064,.113,0),.016,Color("0c1c26"))
	spool=art.part(rod,Vector3(.053,-.093,-.14))
	spool.name="Reel"
	cast_time=0.
	sections.clear()
	var last=rod
	for j in 9:
		art.link(Vector3.ZERO,Vector3.FORWARD*.267,.021-.0017*j,Color(["1c2b43","ef5d38","ffc14c"][e[1]]))
		art.link(Vector3.ZERO,Vector3.UP*.045,.011,Color("dedede"))
		last=art.part(last,Vector3.FORWARD*(.26 if j else .4))
		sections.append(last)
	art.blob(Vector3.ZERO,Vector3(.077,.16,.077),Color("ff4923"))
	art.tube(Vector3.UP*.15,.029,.22,Color("fff5c3"))
	float_tip=art.part(deck)
	art.link(Vector3.ZERO,Vector3.UP,.006,Color("e7f2eb"))
	string_line=art.part(deck)
	string_line.name="Line"
func finish(msg):
	phase=0
	rod.hide()
	string_line.hide()
	float_tip.hide()
	if msg:g.note(msg)
func fish_tick(dt):
	timer-=dt
	if phase==1 and timer<=0:
		phase=2
		timer=2.1
		if not g.test:g.reward.play()
	elif phase==2 and timer<=0:finish("Сорвалась! Подсекай при поклёвке")
	elif phase==3:
		if g.hud.fire:
			tension+=dt*(.49+.058*specie)
			pull+=dt*(.37+.117*g.kit[1])/(1.+specie*.142)
		else:tension=maxf(.01,tension-dt*.72)
		if tension>=1.:finish("Леска оборвалась")
		elif timer<=0:finish("Рыба ушла")
		elif pull>=1.:
			catch_fish(specie)
			finish("")
	if not phase:return
	cast_time+=dt
	var cast_arc=sin(PI*minf(1.,cast_time/.77))
	if phase==3 and g.hud.fire:spool.rotation.x+=dt*16.
	for segment in sections:segment.rotation.x=-.014-(.092*tension if phase==3 else .03*cast_arc)
	rod.rotation=Vector3(.32+.81*cast_arc+(.18*sin(g.clock*8.) if phase==2 else (.32*tension if phase==3 else 0.)),1.42,0)
	float_tip.position=Vector3(-8.2+3.75*(pull if phase==3 else 0.),-.05+.11*sin(g.clock*4.)-(.22 if phase==2 else 0.),-1.2)
	var a=deck.to_local(sections[-1].to_global(Vector3.FORWARD*.26))
	float_tip.position=a.lerp(float_tip.position,smoothstep(.15,.94,cast_time))+Vector3.UP*cast_arc*1.6
	var d=float_tip.position-a
	if d.length()<.001:d=Vector3.DOWN*.001
	string_line.transform=Transform3D(Basis(Quaternion(Vector3.UP,d.normalized())).scaled_local(Vector3(1,d.length(),1)),a)
func frame(dt):
	if sea.active:
		sea.frame(dt)
		return true
	wheel.rotation=Vector3(0,-g.rudder*.54,0) if g.v==11 else Vector3(0,0,-g.rudder*1.11)
	if phase:fish_tick(dt)
	hands()
	if not (helm or seated):return false
	var cam=g.cam
	var at=boat.to_global(g.skipper.position+Vector3.UP*1.45)
	var dir=g.ground(g.forward(g.yaw))*cos(g.pitch)-Vector3.UP*sin(g.pitch)
	cam.fov=67
	if seated:
		cam.position=at-dir*3.35+Vector3.UP*.79+g.ground(g.forward(g.yaw+PI/2))*.91
		cam.look_at(at+dir*1.64)
	else:
		cam.position=boat.to_global(seat+Vector3(-.46,1.94,.76))
		cam.look_at(boat.to_global(seat+Vector3(.06,1.42,-1.33)))
	return true

var guest
var moored=[]
var chosen=3
func passenger():
	if guest:guest.queue_free();guest=null;return
	if g.v!=11 or absf(g.speed)>.6 or g.pos.y>43:g.note("Пригласи пассажира у берега");return
	guest=art.person(4 if g.avatar!=1 else 0,[1,1,0,3],true)
	boat.add_child(guest)
	guest.position=seat+Vector3(0,.06,.584)
	var sk=guest.get_meta("sk")
	for s in ["Left","Right"]:
		art.turn_bone(sk,s+"UpLeg",Vector3.RIGHT,-1.34)
		art.turn_bone(sk,s+"Leg",Vector3.RIGHT,1.21)
		art.turn_bone(sk,s+"Arm",Vector3.RIGHT,-1.23)
func on_pier(p):
	return absf(p.x+58)<1.9 and p.y>=17.5 and p.y<35.
func build_pier():
	for i in 41:
		art.box(Vector3(-58,-.052,18.+i*.42),Vector3(4.,.32,.405),Color("af7750") if i%2 else Color("be895f"))
		if i%10==0:
			for s in [-1,1]:
				var p=Vector3(-58+s*1.92,-.27,18+i*.42)
				art.tube(p,.117,2.19,Color("524546"))
				art.tube(p+Vector3.UP,.136,.11,Color("f6dc9a"))
	art.signboard(Vector3(-58,3.55,19),"ПИРС  01",Color("3bcdef"),PI)
	g.get_child(-1).pixel_size=.016
	for s in [-1,1]:art.box(Vector3(-58+1.87*s,1.73,19),Vector3(.125,3.55,.125),Color("254061"))
	art.part(g)
	for i in [3,11,4]:
		var obj=art.vehicle(i)
		g.add_child(obj)
		moored.append(obj)
func pier_tick():
	if moored[0].get_meta("id",3)!=chosen:
		moored[0].queue_free()
		moored[0]=art.vehicle(chosen)
		g.add_child(moored[0])
		moored[0].set_meta("id",chosen)
	for i in 3:
		var obj=moored[i]
		obj.position=Vector3([-53.,-62.,-63.][i],-.31,[33.,23.,31.][i])
		obj.rotation=Vector3(0,PI,0)
		var p=Vector2(obj.position.x,obj.position.z)
		obj.position.y+=g.weather.wave(p)
		g.weather.rock(obj,p,PI)
		obj.visible=(i!=0 or g.shore.anchor!=chosen) and g.pos.distance_to(Vector2(-58,32))<185 and not g.is_boat(g.v)
func pier():
	g.home()
	g.pos=Vector2(-58,17.6)
	g.facing=PI
	g.yaw=PI
	g.note("Иди вдоль пирса • твоё судно у дальних свай")
	g.save_game()
func call_next():
	var i=g.BOATS.find(chosen)
	for j in g.BOATS.size():
		i=(i+1)%g.BOATS.size()
		if g.BOATS[i] in g.own:
			chosen=g.BOATS[i]
			break
	g.note(("Вызвать • " if g.shore.launch_site(g.pos) else "У причала • ")+g.TITLES[chosen])
