extends RefCounted

# Solo valet. Keep one physical parked car, shared with the existing exit logic.
const SERIES={0:"Купе",1:"Внедорожник",2:"Спорткупе",6:"Пикап",7:"Вездеход",10:"Суперкар"}
const PALETTE={0:"ed7953",1:"dfc679",2:"3bd2c0",6:"a7bacc",7:"a7ba89",10:"b091ff"}
const MINT=Color("65f2cd")
const INK=Color("091623")
const PALE=Color("eff9ff")
const MUTED=Color("a7bdd1")
var g
var selected=0
var cars=[]
var start=0
var tracked=false
var why=""
var opened=0.
func _init(game):
	g=game
func eligible():
	return g.v<0 and not g.inside and not g.online and not g.ws and not g.on_wheel and not g.club.active and g.intake<0 and not g.flight.phase
func open():
	if not eligible():return
	cars.clear()
	for k in g.CARS:
		if k in g.own:cars.append(k)
	if not cars:return
	selected=g.parked if g.parked in cars else g.last_car if g.last_car in cars else cars[0]
	start=3 if cars.find(selected)>=3 else 0
	why=""
	opened=0.
	g.beach.start(-1)
	g.hud.panel("phone")
func point():
	if g.parked<0:return Vector2.INF
	var p=g.fleet[g.parked].position
	return Vector2(p.x,p.z)
func close_enough():
	return g.parked>=0 and point().distance_to(g.pos)<=4.8
func place(k,pt,az):
	if g.parked>=0:g.fleet[g.parked].hide()
	g.parked=k
	g.last_car=k
	var car=g.fleet[k]
	car.position=g.ground(pt,.017+g.art.road_height(pt))
	car.rotation=Vector3(0,-az,0)
	if pt.y< -766. and pt.x<900:
		car.rotation.x=g.ridge.north.slope(pt,az)
		car.rotation.z=g.ridge.north.slope(pt,az+PI*.5)
	car.show()
	tracked=true
func stash():
	if not eligible() or g.parked<0:return
	g.fleet[g.parked].hide()
	g.parked=-1
	tracked=false
	g.save_game()
	why="Машина в гараже"
func clear_slot(p,az):
	if p.distance_to(g.pos)<4.35 or p.distance_to(g.pos)>34:return false
	var along=g.forward(az)
	for s in [-1,1]:
		for t in [-1,1]:
			var corner=p+along*s*2.83+along.orthogonal()*t*1.22
			if not g.legal(corner):return false
	for other in g.traffic_points:
		if other.distance_squared_to(p)<46:return false
	for other in g.patrol.people:
		if other.point.distance_squared_to(p)<10:return false
	for pump in g.STATIONS:
		if pump.distance_squared_to(p)<48:return false
	return true
func candidate_slots():
	var slots=[]
	var p=g.pos
	if g.flight.metric(p)<1.:
		# The beach has a dedicated clear strip inland of the cabanas.
		for dx in [0.,6.,-6.,12.,-12.]:
			var q=Vector2(clampf(p.x+dx,451,749),428. if p.y>407. else 387. if p.y>365. else 353.)
			if g.flight.metric(q)<.89 and q.distance_to(g.flight.PAD)>16:slots.append([q,PI*.5])
		return slots
	var bay=g.ridge.lot_at(p)
	if bay>=6 and bay in g.properties:
		slots.append([g.ridge.bay(bay),PI])
		return slots
	if p.y< -766 and g.ridge.valid(p,true):
		if p.x<900.:return g.ridge.north.slots(p)
		for step in [-7.,7.,-14.,14.]:
			for side in [-1,1]:
				if absf(p.y-g.ridge.ROAD)<12:
					slots.append([Vector2(p.x+step,g.ridge.ROAD+side*5.8),side*PI*.5])
		return slots
	if p.y< -766:
		var x=-288 if p.x<720 else 1536
		for z in [-9.,9.]:
			for s in [-1,1]:slots.append([Vector2(x+8.*s,clampf(p.y+z,-862.,-774.)),PI])
		return slots
	if g.blue.on_pier(p) and p.y>=25:return slots
	if p.x>=480 and p.x<=960:
		for z in [-96,-576]:
			for s in [-1,1]:
				for d in [6.,12.,-6.,-12.]:
					slots.append([Vector2(p.x+d,z+s*6.46),PI*.5*s])
		return slots
	var city=0 if p.x<720 else 1440
	for vertical in [false,true]:
		var origin=Vector2(clampf(snappedf(p.x,96),city-480,city+480),clampf(snappedf(p.y,96),-768,0))
		for s in [-1,1]:
			var az=(0. if s==1 else PI) if vertical else PI*.5*s
			for dx in [0.,6.,-6.,12.,-12.,18.,-18.,24.,-24.]:
				var q=Vector2(origin.x+6.32*s,p.y+dx) if vertical else Vector2(p.x+dx,origin.y+6.32*s)
				if absf(q.x-city)>477 or q.y< -764 or q.y>7.1:continue
				var along=q.y if vertical else q.x
				if absf(along-snappedf(along,96.))<13:continue
				slots.append([q,az])
	return slots
func request(k):
	if not eligible() or not k in g.own or not k in g.CARS:return false
	var score=INF
	var slot=[]
	for entry in candidate_slots():
		var p=entry[0]
		var d=p.distance_to(g.pos)
		var rank=absf(d-7.)+4.*(1.-g.forward(g.yaw).dot((p-g.pos).normalized()))
		if rank<score and clear_slot(p,entry[1]):
			slot=entry
			score=rank
	if slot.is_empty():
		why="Нет места. Подойди ближе к дороге"
		return false
	place(k,slot[0],slot[1])
	g.hud.panel("")
	g.yaw=g.pos.angle_to_point(point())+PI/2
	g.pitch=.12
	g.auto_camera=2.
	g.save_game()
	g.note(g.TITLES[k]+"  •  Подойди к машине")
	return true
func enter():
	if not eligible() or not close_enough() or g.parked not in g.own:return
	var k=g.parked
	g.pos=point()
	g.facing=-g.fleet[k].rotation.y
	g.set_vehicle(k)
	tracked=false
	g.hud.panel("")
	g.msg_time=0.
	g.save_game()
func store(cfg):
	if g.parked in g.CARS and g.v<0:
		cfg.set_value("city","parked_car",[g.parked,point(),-g.fleet[g.parked].rotation.y])
func load_state(cfg):
	tracked=false
	var data=cfg.get_value("city","parked_car",[])
	if not data is Array or data.size()!=3 or g.v>=0:return
	if data[0] in g.CARS and data[0] in g.own and data[1] is Vector2 and data[1].is_finite() and data[2] is float and is_finite(data[2]):
		place(data[0],data[1],data[2])
func cmd(key):
	if key=="phone":open()
	elif key=="pickup":enter()
	elif g.hud.page=="phone":
		why=""
		if key=="deliver_car":request(selected)
		elif key=="stash":stash()
		elif key=="find_car" and g.parked>=0:
			tracked=true
			g.yaw=g.pos.angle_to_point(point())+PI/2
			g.hud.panel("")
		elif key=="car_page":
			start=3 if start==0 else 0
			selected=cars[start]
		elif key.begins_with("my_car"):
			var id=int(key.trim_prefix("my_car"))
			if id in cars:selected=id
func marker(h):
	if g.parked<0 or not eligible():return
	var p=point()
	var distance=g.pos.distance_to(p)
	if tracked or distance<28.:
		var screen=h.size*.5
		var b=g.ground(p,2.38)
		var ahead=not g.cam.is_position_behind(b)
		var at=g.cam.unproject_position(b) if ahead else Vector2.ZERO
		if not ahead or not Rect2(175,144,h.size.x-350,h.size.y-344).has_point(at):
			at=Vector2(screen.x,164)
		var dir=g.forward(g.pos.angle_to_point(p)+PI/2-g.yaw)
		h.rect(at.x-118,at.y-27,236,48,h.INK,17)
		h.label(at.x-80,at.y+4,g.TITLES[g.parked]+"  ·  %d м"%ceili(distance),18,MINT,188)
		var c=at-Vector2(88,3)
		h.draw_colored_polygon(PackedVector2Array([c+dir*13,c+dir.rotated(2.42)*11,c+dir.rotated(-2.42)*11]),MINT)
func icon(h,p,k):
	var c=Color(PALETTE[k])
	var tall=k in [1,6,7]
	var high=17 if tall else 12
	var rear=2 if k==6 else 30 if tall else 11
	var poly=PackedVector2Array([Vector2(-54,8),Vector2(-51,-3),Vector2(-31,-7),Vector2(-19,-high),Vector2(rear,-high),Vector2(32,-5),Vector2(53,-4),Vector2(55,10),Vector2(-52,10)])
	for i in poly.size():poly[i]+=p
	h.draw_colored_polygon(poly,c)
	h.draw_colored_polygon(PackedVector2Array([p+Vector2(-25,-6),p+Vector2(-17,-high+2),p+Vector2(rear-1,-high+2),p+Vector2(23,-6)]),INK)
	h.draw_line(p+Vector2(-3,-high),p+Vector2(-3,-4),c,3.)
	h.rect(p.x-53,p.y,11,4,PALE,2)
	h.rect(p.x+48,p.y-2,6,7,Color("f84c39"),2)
	for x in [-34,34]:
		var wheel=p+Vector2(x,10)
		h.draw_circle(wheel,10,INK)
		h.ring(wheel,6,Color("a5b2bf"),2.6)
		h.draw_circle(wheel,2,PALE)
func draw(h):
	var w=410.
	var x=roundf(h.size.x*.5-w*.5)
	var y=roundf(h.size.y*.5-331.)+pow(1.-minf(1.,opened/.18),3)*160.
	h.draw_rect(Rect2(Vector2.ZERO,h.size),Color("04162777"))
	h.rect(x-7,y+104,7,57,Color("637881"),3)
	h.rect(x-7,y+172,7,57,Color("637881"),3)
	h.rect(x-4,y-4,w+8,670,Color("4e6577"),48,Color("b1c8cc"))
	h.rect(x,y,w,662,Color("020608"),46)
	h.rect(x+9,y+9,w-18,644,INK,39)
	h.rect(x+9,y+9,w-18,154,Color("14354a"),39)
	h.rect(x+9,y+119,w-18,60,Color("14354a"),0)
	h.rect(x+147,y+17,116,29,Color("020608"),18)
	h.draw_circle(Vector2(x+243,y+31),6,Color("162837"))
	h.label(x+36,y+41,Time.get_time_string_from_system().left(5),17,PALE)
	for i in 4:h.rect(x+333+8*i,y+37-4*i,5,5+4*i,PALE,2)
	h.label(x+31,y+80,"SCM    /    МОЙ ТРАНСПОРТ",15,MINT)
	h.label(x+30,y+124,"Гараж",34,PALE)
	h.button("",x+322,y+65,57,54,"×",Color("264d62"),PALE,29)
	h.label(x+32,y+157,"Мои автомобили   •   %d"%cars.size(),17,MUTED)
	for i in range(start,mini(start+3,cars.size())):
		var k=cars[i]
		var sy=y+190+(i-start)*87
		var active=k==selected
		h.buttons["my_car"+str(k)]=Rect2(x+23,sy,364,79)
		h.rect(x+23,sy,364,79,Color("193948") if active else Color("132638"),17,MINT if active else Color("254050"))
		icon(h,Vector2(x+92,sy+39),k)
		h.label(x+164,sy+32,g.TITLES[k],22,PALE)
		h.label(x+164,sy+59,("Улица" if k==g.parked else SERIES[k])+"   •   %d%% бак"%ceili(g.tanks[k]),16,MINT if active else MUTED)
	if cars.size()>3:h.button("car_page",x+202,y+127,174,45,"Дальше  ›" if not start else "‹  Назад",Color("215165"),PALE,17)
	elif cars.size()==1:
		h.label(x+30,y+343,"Пополнить гараж можно",18,MUTED,350)
		h.button("shop",x+59,y+365,292,57,"Открыть автосалон",Color("213a4b"),MINT,18)
	var lot=g.ridge.lot_at(g.pos)
	var info="Гараж виллы  •  "+g.HOMES[lot] if lot>=6 and lot in g.properties else "Доставка рядом  •  Бесплатно"
	if g.parked>=0:
		info=g.TITLES[g.parked]+"  •  %d м"%ceili(point().distance_to(g.pos))
		h.button("find_car",x+23,y+499,176,53,"Показать",Color("20364a"),PALE,18)
		h.button("stash",x+207,y+499,180,53,"В гараж",Color("20364a"),PALE,18)
	h.label(x+15,y+481,why if why else info,17,h.WARM if why else MUTED,380)
	var near_car=selected==g.parked and close_enough()
	h.button("pickup" if near_car else "deliver_car",x+23,y+562,364,64,"Сесть за руль" if near_car else "Вызвать • "+g.TITLES[selected],MINT,INK,21)
	h.rect(x+133,y+638,144,5,PALE,4)
