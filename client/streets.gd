extends RefCounted
const MeshPack=preload("res://modpack.gd")
const BASE=Vector2(527,405)
const STOPS=[Vector2(46,5.75),Vector2(238,5.75),Vector2(334,5.75),Vector2(334,-197.75),Vector2(238,-197.75),Vector2(46,-197.75)]
const WAY=[Vector2(-5.75,5.75),STOPS[0],STOPS[1],STOPS[2],Vector2(389.75,5.75),Vector2(389.75,-197.75),STOPS[3],STOPS[4],STOPS[5],Vector2(-5.75,-197.75)]
const STATIONS=[["Морской сквер","Южный пляж","Маячная","Солнечная","Театральная","Центральная"],["Парусная","Песчаная","Восточный пляж","Каштановая","Садовая","Площадь Мира"]]
const ACROSS=[["Южная наб.","Мостовая ул.","Театральная ул.","Сиреневая ул.","ул. Капитанов","Лесная ул.","Северная ул.","Полярная ул.","Западное шоссе"],["Лазурная наб.","ул. Строителей","Садовая ул.","Курортный пр.","Берёзовая ул.","Озёрная ул.","Восточная ул.","Сосновая ул.","Восточное шоссе"]]
const ALONG=[["Тихий пер.","ул. Рыбаков","Портовая ул.","Медицинская ул.","Почтовая ул.","Центральная ул.","Парковая ул.","Кленовая ул.","Солнечная ул.","Маячная ул.","Кольцевая ул."],["Акациевая ул.","Речная ул.","Ореховая ул.","ул. Геологов","Школьная ул.","пр. Мира","Парусная ул.","Янтарная ул.","Песчаная ул.","Каштановая ул.","Скальная ул."]]
func place(p):
	if preload("res://sites.gd").AIRFIELD.has_point(p):return "Аэропорт Северный"
	if preload("res://sites.gd").deck(p):return "Морская платформа"
	if Rect2(548,397,145,48).has_point(p):return "База Скала"
	if g.Cape.local(p):return "Шоссе Западного мыса" if p.y<13. else "Пляж • "+g.HOMES[22+g.Cape.index(p.x)] if p.y<g.Cape.beach(p.x)+1. else "Западные бухты"
	if g.flight.metric(p)<1.:return "Космодром"
	if p.y>25.:return "Открытое море"
	if p.y>9.:return "Южная наб." if p.x<720 else "Лазурная наб."
	if a.urban.outside(p):return "Западный объезд" if p.x<0 else "Скальный тракт"
	if p.y< -768.:return "Северный перевал" if p.x<960 else "Высоты"
	if p.x>480. and p.x<960.:
		if absf(p.y+96)<14.:return "Южный мост"
		if absf(p.y+576)<14.:return "Северный мост"
		return "Пролив"
	if p.y< -597.:return "Лесной тракт" if p.x<720 else "Кедровая дуга"
	if p.x>=960. and p.y< -210.:
		for row in [3,4,5]:
			if absf(p.y-g.art.urban.east(p.x,row).y)<12.:return ACROSS[1][row]
		return "Предгорная дорога"
	var district=int(p.x>=960.)
	var x=p.x-1440.*district
	if absf(p.y-snappedf(p.y,96.))<=absf(x-snappedf(x,96.)):
		return ACROSS[district][clampi(roundi(-p.y/96.),0,8)]
	return ALONG[district][clampi(5+roundi(x/96.),0,10)]
var g
var a
var patrols=[]
var signals=[]
var routes=[]
var helicopter
var pad=BASE
var bearing=PI/2
func relocate(p,az):
	pad=p
	bearing=az
	if helicopter:
		var support=g.airspace.undercarriage(p,az)
		helicopter.rotation=Vector3(support.x,-az,support.z)
		# The exported pivot is above the tyres, not at their contact plane.
		helicopter.position=Vector3(p.x,g.airspace.surface(p)+.04+support.y,p.y)+helicopter.basis.y*helicopter.get_meta("ground_lift")
var deployed=false
var shelters=[]
var prototype
func _init(game):
	g=game
	a=g.art
	prototype=MeshPack.read_model("mule")
	for home in [0.,1440.]:
		for i in STOPS.size():
			var stop=STOPS[i]+Vector2(home,0)
			var sign_z=1 if i<3 else -1
			var node=Node3D.new()
			g.add_child(node)
			node.position=g.ground(stop+Vector2(0,sign_z*6.92),.12)
			node.rotation.y=0 if sign_z==1 else PI
			shelters.append(Vector2(node.position.x,node.position.z))
			for x in [-2.64,2.64]:
				a.link(Vector3(x,0,1),Vector3(x,2.96,1),.093,Color("19364a"))
				a.link(Vector3(x,2.94,1),Vector3(x,3.04,-1.2),.068,Color("19364a"))
			a.box(Vector3(0,2.98,0),Vector3(5.8,.18,2.65),Color("187d94"))
			a.box(Vector3(0,1.52,1),Vector3(5.2,2.23,.1),Color("325569"))
			for j in 4:a.box(Vector3(0,.54,.11*j),Vector3(4.4,.077,.102),Color("cf9461"))
			for x in [-1.9,1.9]:a.box(Vector3(x,.23,.17),Vector3(.1,.53,.42),Color("243649"))
			a.box(Vector3(0,2.56,.84),Vector3(5.3,.55,.13),Color("105177"))
			a.signboard(Vector3(0,2.56,.76),"А  0"+("1" if home==0 else "2")+"   •   "+STATIONS[int(home>0)][i],Color.WHITE,PI,node,.005)
			var part=a.part(node)
			part.visibility_range_end=156.
		var bus=Node3D.new()
		g.add_child(bus)
		bus.add_child(prototype if prototype and home==0 else (prototype.duplicate() if prototype else local_bus()))
		var line={"node":bus,"at":Vector2(18,5.75),"home":home,"wp":1,"dwell":0.,"count":0,"waiting":[],"heading":PI/2,"odo":0.,"stops":0}
		for j in 5:
			var person=a.person(1+j,[j%4,1,1,3],true)
			g.add_child(person)
			line.waiting.append(person)
		routes.append(line)
	for i in [0,4,8,17,29,33,38]:
		var car=g.traffic[i]
		var y=preload("res://detailing.gd").livery(a,car,g.CARS[i%g.CARS.size()])
		a.box(Vector3(0,y,0),Vector3(1.21,.09,.26),Color("15283c"))
		a.part(car)
		for side in [-1,1]:
			a.box(Vector3(side*.38,y+.086,0),Vector3(.45,.11,.21),Color.WHITE)
			var lamp=a.part(car)
			lamp.material_override=a.bulb_material("087cff" if side<0 else "fd3138")
			signals.append(lamp)
	for j in 16:
		var army=j<6
		var guy=a.person([0,2,3,5][j%4],[2,1,1,3 if army else 0],false)
		g.add_child(guy)
		var cloth=Color("657352" if army else "26456a")
		for obj in guy.get_meta("sk").get_children():
			if obj is MeshInstance3D and (str(obj.name).begins_with("Top_") or obj.name=="Trousers") and obj.material_override:obj.material_override.albedo_color=cloth
		g.rig.uniform(guy,army)
		var base=Vector2(495+(j%3)*49,344+53*(j%2)) if army else Vector2(1440 if j>10 else 0,10.4-96*((j-6)%5))
		patrols.append([guy,base,army,j*1.68,1.12+.09*(j%5)])
func local_bus():
	var paint=Color("238bc0")
	var dark=Color("172d42")
	a.loft(Vector3.ZERO,[[.27,1.19,5.77,0],[.46,1.29,5.95,0],[2.91,1.29,5.95,0],[3.16,1.21,5.85,0]],paint,32)
	a.box(Vector3(0,2.25,-5.93),Vector3(1.9,1.46,.12),dark)
	for s in [-1,1]:
		for j in 8:a.box(Vector3(s*1.28,2.22,j*1.24-4.34),Vector3(.08,1.35,1.18),dark)
		for z in [-3.88,3.62]:
			a.tube(Vector3(s*1.2,.51,z),.51,.31,Color("171d23"),Basis(Vector3.BACK,PI/2),22)
			a.tube(Vector3(s*1.2,.51,z),.32,.33,Color("c4d2de"),Basis(Vector3.BACK,PI/2),22)
		a.box(Vector3(s*.82,.82,-5.75),Vector3(.34,.21,.33),Color("fbf6e1"))
	var root=Node3D.new()
	a.part(root)
	return root
func heli_visible(on):
	deployed=not on
	if helicopter:helicopter.visible=on
func clear(p,driving):
	var extra=1.16 if driving else .37
	if not g.flight.clear(p,extra):return false
	if p.y>260 and p.y<475:
		if p.distance_to(Vector2(525,324))<6.+extra:return false
		for x in [570,619,668]:
			if absf(p.x-x)<22+extra and absf(p.y-313)<20+extra:return false
	if helicopter and not deployed and p.distance_to(pad)<5.+extra:return false
	if p.y> -210 and p.y<20:
		for pt in shelters:
			if absf(p.x-pt.x)<2.8+extra and absf(p.y-pt.y)<.8+extra:return false
		for route in routes:
			var delta=p-route.at-Vector2(route.home,0)
			var front=g.forward(route.heading)
			if absf(delta.dot(front))<6.7+extra and absf(delta.cross(front))<1.38+extra:return false
	return true
func bus_tick(line,dt):
	var offset=Vector2(line.home,0)
	var pos=line.at+offset
	var dist=g.pos.distance_to(pos)
	var end=WAY[line.wp]
	var diff=end-line.at
	var next_stop=STOPS.find(end)
	var f=g.forward(line.heading)
	if line.dwell>0:
		line.dwell=maxf(0.,line.dwell-dt)
		if line.dwell<=0:
			line.count=mini(24,line.count-mini(line.count,2)+3)
			line.stops+=1
			line.wp=(line.wp+1)%WAY.size()
	else:
		var red=fposmod(g.clock+(12 if absf(f.y)>.6 else 0),24.)>=9.
		var gap=fposmod(-line.at.dot(f),96.)
		var drive=minf(diff.length(),dt*clampf(diff.length()*.75,2.,11.))
		if red and gap>=14.99 and gap<23:drive=minf(drive,maxf(0.,gap-15.))
		var ahead=g.pos-pos
		if ahead.dot(f)>0 and ahead.dot(f)<11 and absf(ahead.cross(f))<2.8 and not g.shore.swimming:drive=0.
		for pt in g.traffic_points:
			var gap_car=pt-pos
			if gap_car.dot(f)>0 and gap_car.dot(f)<10.3 and absf(gap_car.cross(f))<2.3:drive=0.
		line.at=line.at.move_toward(end,drive)
		line.odo+=drive
		line.heading=lerp_angle(line.heading,atan2(diff.x,-diff.y),minf(1.,dt*5.))
		if line.at.distance_to(end)<.005:
			if next_stop>=0:line.dwell=5.5
			else:line.wp=(line.wp+1)%WAY.size()
	line.node.position=g.ground(line.at+offset,.01)
	line.node.rotation.y=-line.heading
	line.node.visible=dist<205
	if line.node.visible and prototype:g.depot.wheels(line.node.get_child(0),line.odo/.5,0.)
	var stop=end+offset
	var sign_z=1 if end.y>0 else -1
	for j in 5:
		var person=line.waiting[j]
		var leave=j>=3
		var passed=5.5-line.dwell
		var pct=clampf((passed-(j-3 if leave else j)*.67)/2.6,0.,1.) if line.dwell>0 else 0.
		person.visible=next_stop>=0 and stop.distance_to(g.pos)<94 and ((line.dwell>0 and line.count>0) if leave else pct<1.)
		if person.visible:
			var door=stop+Vector2((-2.5 if leave else 4.4)*sign_z,1.45*sign_z)
			var curb=stop+Vector2(((-3.-j) if leave else (1.7-j*1.45))*sign_z,5.36*sign_z)
			var point=door.lerp(curb,pct if leave else 1.-pct)
			person.position=g.ground(point,.127)
			g.pose(person,PI if (sign_z>0)==leave else 0,1.5 if pct>0 and pct<1 else 0.,false,dt)
func tick(dt):
	for i in signals.size():signals[i].visible=g.patrol.level<=0 or (int(g.clock*8.)+i)%2==0
	if not helicopter and 9 in g.depot.available and g.pos.distance_to(pad)<225:
		helicopter=MeshPack.read_model("mi35m")
		if helicopter:
			preload("res://finish.gd").imported(g.art,helicopter,"mi35m")
			g.add_child(helicopter)
			relocate(pad,bearing)
	if helicopter:helicopter.visible=not deployed and g.pos.distance_to(pad)<235
	for entry in patrols:
		var guy=entry[0]
		var point=entry[1]
		var army=entry[2]
		var span=21. if army else 384.
		var pace=entry[4]
		var phase=g.clock*pace+entry[3]
		var dx=pingpong(phase+span,2.*span)-span
		point.x+=dx
		var distance=point.distance_to(g.pos)
		guy.visible=distance<88. and not g.inside
		if not guy.visible:continue
		guy.position=g.ground(point,.035 if army else .12)
		var dir=1 if fposmod(phase+span,4.*span)<2.*span else -1
		var alert=g.patrol.level>0 and distance<32. and g.v<0
		var angle=atan2(g.pos.x-point.x,point.y-g.pos.y) if alert else dir*PI/2
		if alert:entry[3]-=dt*pace
		var heading=lerp_angle(-guy.rotation.y,angle,1.-exp(-dt*7.))
		g.pose(guy,heading,0. if alert else pace,false,dt)
		var sk=guy.get_meta("sk")
		a.turn_bone(sk,"Head",Vector3.UP,.23*sin(phase*1.35) if not alert else 0.)
		var weapon=1 if army or int(entry[3]*10)%5==1 else 0
		if not guy.has_meta("service_gun"):guy.set_meta("service_gun",weapon)
		weapon=guy.get_meta("service_gun")
		var ready=weapon==1 and sin(g.clock*.25+entry[3])>(-.58 if army else .54)
		g.rig.hold(guy,weapon,2 if alert else (1 if ready else 0),dt)
	for route in routes:bus_tick(route,dt)
