extends RefCounted

var g
var places={}
var house=0
var closest=-1
func _init(game):
	g=game
	var a=g.art
	for s in [-1,1]:
		var p=g.ground(g.room_center(0)+Vector2(11.62*s,10.))
		a.box(p+Vector3.UP*.097,Vector3(4.05,.14,13.),Color("727981"))
		a.box(p+Vector3(0,3.54,-1.85),Vector3(4.18,.27,7.72),Color("253443"))
		for j in [-1,1]:
			a.box(p+Vector3(1.95*j,1.81,-2.14),Vector3(.19,3.51,7.2),Color("b78b67"))
			a.box(p+Vector3(1.52*j,.18,-1.23),Vector3(.09,.02,6.1),Color.WHITE)
		a.signboard(p+Vector3(0,3.54,2.04),"P   ·   "+("01" if s<0 else "02"),Color.WHITE,0.,null,.006)
	a.part(g).visibility_range_end=156.
func valid(i):
	return i in g.properties and (i==0 or i>=6)
func spot(i,slot):
	if i==0:return g.room_center(0)+Vector2((slot*2-1)*11.62,9.3)
	return g.ridge.bay(i)+Vector2((slot*2-1)*1.81,-.65)
func apron(p):
	var q=p-g.room_center(0)
	return q.y>=6.8 and q.y<=18. and absf(absf(q.x)-11.62)<(1.71 if g.v<0 else 1.21)
func restore(data):
	for id in places:
		if id!=g.parked and id!=g.v:g.fleet[id].hide()
	places.clear()
	if data is Dictionary:
		for id in data:
			var a=data[id]
			if id in g.CARS and id in g.own and a is Vector2i and valid(a.x) and a.y in [0,1] and not places.values().has(a):places[id]=a
	house=g.residence if valid(g.residence) else 0
	frame()
func frame():
	closest=-1
	var d=4.2
	for id in places:
		if id==g.v or id==g.parked:continue
		var cell=places[id]
		var p=spot(cell.x,cell.y)
		var car=g.fleet[id]
		car.visible=not g.online and p.distance_squared_to(g.pos)<170*170
		if car.visible:
			car.position=g.ground(p,.18 if cell.x==0 else .039)
			car.rotation=Vector3(0,PI,0)
			if not g.inside and g.v<0 and p.distance_to(g.pos)<d:
				d=p.distance_to(g.pos)
				closest=id
func enter():
	if closest<0 or not g.phone.eligible():return
	var cell=places[closest]
	var p=spot(cell.x,cell.y)
	if g.pos.distance_to(p)>4.2:return
	g.pos=p
	g.facing=PI
	g.set_vehicle(closest)
	g.save_game()
func command(p,key):
	if key=="slots":
		house=g.residence if valid(g.residence) else 0
		p.history.append("garage")
		p.navigate("slots")
		return true
	if p.app!="slots":return false
	if key=="which":
		for j in g.HOMES.size():
			house=(house+1)%g.HOMES.size()
			if valid(house):break
	elif key in ["cell0","cell1"] and valid(house) and p.selected in g.own and p.selected in g.CARS:
		var cell=Vector2i(house,int(key.right(1)))
		var old=places.find_key(cell)
		if old!=null:
			if old!=g.parked:g.fleet[old].hide()
			places.erase(old)
		if old!=p.selected:
			if p.selected==g.parked:p.stash()
			places[p.selected]=cell
		frame()
		g.save_game()
	elif key=="toBay":
		var dest=spot(house,0)+Vector2(0,6.)
		g.hud.panel("")
		g.atlas.clear()
		g.atlas.name="Гараж • "+g.HOMES[house]
		g.atlas.goal=dest
		g.atlas.rebuild()
	else:return false
	return true
func draw(h,p):
	h.label(27,56,"ГАРАЖ   /   2 МЕСТА",21,p.MINT)
	h.button("which",21,91,368,66,g.HOMES[house]+"    ›",Color("273f55"))
	h.label(24,207,"Выбрано    ·    "+g.TITLES[p.selected],21)
	for i in 2:
		var y=229+112*i
		var id=places.find_key(Vector2i(house,i))
		h.button("cell"+str(i),21,y,368,100,"",Color("16334b"))
		if id!=null:p.icon(h,Vector2(88,y+48),id)
		else:h.label(30,y+63,"0"+str(i+1),32,p.MUTED,106)
		h.label(165,y+43,g.TITLES[id] if id!=null else "Свободно",21)
		h.label(165,y+74,"Освободить" if id==p.selected else "Заменить" if id!=null else "Поставить",19,p.MINT)
	h.button("toBay",21,485,368,64,"Маршрут к гаражу",p.MINT,p.INK)
