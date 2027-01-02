extends RefCounted

const MINT=Color("50ffcf")
const ROUTE=Color("1ae7fa")
const INK=Color("0c1a29")
const ROW=Color("1c3246")
const FOOD=Vector2(157,-14)
const PIER=Vector2(-58,19)
var crossing=false
const MED=Vector2(-218,-14)
const TYPES=["Все места","Магазины","Жильё","Службы","Досуг"]
var g
var graph=AStar2D.new()
var ids={}
var roads=[]
var street_cells={}
var places=[]
var path=PackedVector2Array()
var name=""
var goal=Vector2.ZERO
var route_len=0.
var bearing=Vector2.ZERO
var last=Vector2.INF
var center=Vector2.ZERO
var zoom=1.84
var mid
var hits=[]
var group=0
var page=0
var tracking=-99
var down
var moved=0.
var by_water=false
var selected=-1
const PARKED=-2
var maneuver=""
var street=""
var turn_dist=0.
var maneuver_dir=0
var route_mode=-1
var hint_pos=Vector2.ZERO
var layout=[]
var area
var filtered=[]
func _init(game):
	g=game
	for x0 in [-480,960]:
		for x in range(x0,x0+961,96):
			for z in range(-768,1,96):
				var u=Vector2(x,z)
				if x<x0+960 and g.art.urban.grid_edge(u,u+Vector2(96,0)) and z!=-576:edge(u,u+Vector2(96,0))
				if z<0 and g.art.urban.grid_edge(u,u+Vector2(0,96)):edge(u,u+Vector2(0,96))
	for seg in g.cape.roads:edge(seg[0],seg[1])
	for seg in g.art.urban.roads:edge(seg[0],seg[1])
	for z in [-576,-96]:edge(Vector2(480,z),Vector2(960,z))
	edge(Vector2(1248,-768),Vector2(1248,-976))
	for x in [1056,1840]:edge(Vector2(x,-976),Vector2(x,-1104))
	for z in [-976,-1104]:
		edge(Vector2(1056,z),Vector2(1248,z))
		edge(Vector2(1248,z),Vector2(1840,z))
	for line in g.ridge.north.routes:
		var p=Vector2(line[0].x,line[0].z)
		var prev=graph.get_point_position(graph.get_closest_point(p))
		for j in range(0,line.size(),2):
			var q=Vector2(line[j].x,line[j].z)
			edge(prev,q)
			prev=q
		if absf(line[-1].z+766.)<3.:edge(prev,Vector2(line[-1].x,-768.))
	for i in 6:add(g.STORES[i],g.DOORS[i],["car","boat","shirt","gun","gear","fish"][i],1)
	add("Бистро «Маяк»",FOOD,"food",1)
	add("Аптека",MED,"med",1)
	add("Зоомаркет",g.park.CENTERS[0]+g.park.PET,"pet",1)
	for i in g.HOMES.size():add(g.HOMES[i],g.room_center(i)+Vector2(0,12.4 if i==0 else 8.45),"house",2,i)
	add("Больница № 1",g.SERVICES[0]+Vector2(0,18),"med",3)
	add("Участок полиции",g.SERVICES[1]+Vector2(0,18),"pol",3)
	for j in g.STATIONS.size():add(("Морская АЗС " if j in [4,7] else "АЗС ")+str(j+1),g.STATIONS[j],"fuel",3)
	add("Клуб PULSE",g.club.DOOR,"music",4)
	add("Городской парк",g.park.CENTERS[0]+Vector2(0,10.6),"tree",4)
	add("Пирс 01",PIER,"boat",4)
	add("Колесо обозрения",g.DOCK,"wheel",4)
	add("Солнечная долина",Vector2(1440,-1104),"tree",4)
	add("Трамплин • Восток",preload("res://airspace.gd").RAMPS[0],"car",4)
	add("Трамплин • Запад",preload("res://airspace.gd").RAMPS[1],"car",4)
	add("Высотный аэродром",g.ridge.north.PAD,"plane",4)
	for j in range(2,g.ridge.north.routes.size()):
		var end=g.ridge.north.routes[j][-1]
		add(g.ridge.north.LAKES[j-2][3],Vector2(end.x,end.z),"fish",4)
	add("Космодром",g.flight.PAD,"plane",4)
	add("Аэропорт Северный",Vector2(-201,-831),"plane",4)
	add("Военная база Скала",Vector2(620,399),"pol",3)
	add("Морская платформа",Vector2(620,555),"plane",4)
	edge(Vector2(-192,-768),Vector2(-192,-831))
	edge(Vector2(-192,-831),Vector2(-201,-831))
	for k in 2:
		var p=g.ground([FOOD,MED][k],.12)+Vector3.FORWARD*2.7
		var tint=Color("e1723f") if not k else Color("009c7d")
		var a=g.art
		a.box(p+Vector3.UP*1.48,Vector3(5.8,2.96,2.14),INK)
		a.box(p+Vector3(0,1.73,1.08),Vector3(5.,1.62,.05),Color("cbe4de"))
		for j in 17:a.box(p+Vector3((j-8)*.36,2.68,1.32),Vector3(.357,.16,1.35),tint if j%2==0 else Color.WHITE,Basis(Vector3.RIGHT,.16))
		a.box(p+Vector3(0,3.04,1.19),Vector3(5.86,.66,.28),tint)
		a.box(p+Vector3(0,1.01,1.16),Vector3(5.12,.12,.58),Color("ab794d"))
		a.signboard(p+Vector3(0,3.06,1.36),"+   АПТЕКА" if k else "БИСТРО   /   МАЯК",Color.WHITE,0.,null,.009)
		a.part(g).visibility_range_end=186
func point(p):
	if not ids.has(p):
		ids[p]=ids.size()
		graph.add_point(ids[p],p)
	return ids[p]
func edge(p,q):
	if p.distance_to(q)<.001:return
	graph.connect_points(point(p),point(q))
	roads.append([p,q])
	if p.y>=-768 and q.y>=-768 and p.distance_squared_to(q)<=10000.:
		var cell=Vector2i((p/128.).floor())
		if not street_cells.has(cell):street_cells[cell]=[]
		street_cells[cell].append([p,q])
func visible_streets(bounds):
	var out=[]
	var lo=Vector2i((bounds.position/128.).floor())
	var hi=Vector2i((bounds.end/128.).floor())
	for x in range(lo.x,hi.x+1):
		for z in range(lo.y,hi.y+1):
			out.append_array(street_cells.get(Vector2i(x,z),[]))
	return out
func add(title,p,kind,k,house=-1):
	places.append([title,p,kind,k,house])
func clear():
	name=""
	path.clear()
	selected=-1
func project(p):
	var best=INF
	var found
	for seg in roads:
		var q=Geometry2D.get_closest_point_to_segment(p,seg[0],seg[1])
		var d=p.distance_squared_to(q)
		if d<best:
			best=d
			found=[q,seg]
	return found
func rebuild():
	last=g.pos
	route_mode=g.v
	path.clear()
	by_water=g.is_boat(g.v) or g.shore.swimming
	var on_island=g.flight.metric(g.pos)<=1.02 or preload("res://sites.gd").deck(g.pos)
	crossing=not by_water and not on_island and (g.flight.metric(goal)<=1.02 or (goal.y>30. and not g.Cape.local(goal)))
	if not by_water and on_island and goal==Vector2(620,555):
		path.append(g.pos)
		if g.pos.x>=653. and g.pos.y>528.:
			path.append(Vector2(g.pos.x,555))
		elif g.pos.y<433.:
			path.append(Vector2(g.pos.x,396))
			path.append(Vector2(620,396))
		path.append(goal)
	elif by_water or on_island or (g.pos.distance_to(goal)<32. and g.v<0 and g.clear_path(g.pos,goal)):
		path=PackedVector2Array([g.pos,goal])
	else:
		var from=project(g.pos)
		var to=project(PIER if crossing else goal)
		var a=ids.size()
		var b=a+1
		graph.add_point(a,from[0])
		graph.add_point(b,to[0])
		for p in from[1]:graph.connect_points(a,ids[p])
		for p in to[1]:graph.connect_points(b,ids[p])
		if from[1]==to[1]:graph.connect_points(a,b)
		path.append(g.pos)
		path.append_array(graph.get_point_path(a,b))
		graph.remove_point(a)
		graph.remove_point(b)
		if crossing:path.append(PIER)
		path.append(goal)
	route_len=0.
	bearing=goal
	var found=false
	for i in range(1,path.size()):
		route_len+=path[i].distance_to(path[i-1])
		if not found and g.pos.distance_to(path[i])>9.:
			bearing=path[i]
			found=true
	guidance()
func guidance():
	# Ignore the short connector between a lane and its centre line.
	var car=g.v in g.CARS
	maneuver_dir=0
	maneuver="К цели"
	turn_dist=route_len
	hint_pos=goal
	street=g.streets.place(goal)
	if by_water:
		maneuver="Курс"
		return
	if crossing and g.pos.distance_to(PIER)<23.:
		maneuver="К лодке"
		if car:maneuver="К пирсу"
		hint_pos=PIER
		turn_dist=g.pos.distance_to(PIER)
		street="Пирс 01"
		bearing=PIER if turn_dist>3. else goal
		return
	var end=path.size()-1-(1 if crossing else 0)
	if end<=1:return
	var parking=path[end-1]
	var close=parking.distance_to(g.pos)
	if car and close<13. and parking.distance_to(path[end])>9.:
		maneuver="Дальше пешком"
		street="До входа" if not crossing else "К пирсу"
		turn_dist=g.pos.distance_to(path[end])
		hint_pos=path[end]
		return
	var incoming=Vector2.ZERO
	var dist=0.
	for i in range(1,end+1):
		var leg=path[i]-path[i-1]
		if leg.length()<.45:continue
		if i==1 and leg.length()<10.:continue
		if i==end and leg.length()<=9.:break
		if i==end:
			if car:
				maneuver="Парковка"
				turn_dist=dist
				hint_pos=parking
				street=g.streets.place(parking)
			break
		if incoming==Vector2.ZERO:
			if car and leg.length()>7. and g.forward(g.facing).dot(leg.normalized())<-.73:
				maneuver="Разворот"
				maneuver_dir=2
				turn_dist=0.
				street=g.streets.place(path[i-1].lerp(path[i],.5))
				return
		elif dist>2.:
			var angle=incoming.angle_to(leg)
			if absf(angle)>.64:
				maneuver_dir=1 if angle>0 else -1
				maneuver="Направо" if angle>0 else "Налево"
				turn_dist=dist
				hint_pos=path[i-1]
				street=g.streets.place(path[i-1].lerp(path[i],.5))
				return
		dist+=leg.length()
		incoming=leg
func instructions(h):
	var x=234.
	var y=101.
	h.rect(x,y,281,61,INK,15)
	var bright=Color("ffcc70") if turn_dist<=25. else ROUTE
	var c=Vector2(x+29,y+31)
	var d=Vector2.UP
	var start=c+Vector2.DOWN*13
	var tip=c+Vector2.UP*13
	if maneuver_dir==2:
		h.draw_arc(c+Vector2.UP*4,10,PI,TAU,18,bright,3,true)
		h.draw_line(start+Vector2.LEFT*10,c+Vector2(-10,-4),bright,3,true)
		start=c+Vector2(10,-4)
		tip=c+Vector2(10,11)
		d=Vector2.DOWN
	elif maneuver_dir:
		d=Vector2(maneuver_dir,0)
		var corner=c-d*9+Vector2.UP*8
		h.draw_line(start-d*9,corner,bright,3,true)
		start=corner
		tip=corner+d*22
	elif maneuver in ["К цели","Курс","К лодке","Дальше пешком"]:
		d=(hint_pos-g.pos).normalized().rotated(-g.yaw)
		if d==Vector2.ZERO:d=Vector2.UP
		start=c-d*11
		tip=c+d*12
	h.draw_line(start,tip,bright,3,true)
	h.draw_polyline(PackedVector2Array([tip-d.rotated(.77)*10,tip,tip-d.rotated(-.77)*10]),bright,3,true)
	var dist=ceili(turn_dist)
	h.label(x+55,y+25,maneuver+("  ·  %d м"%dist if dist>0 else ""),17,bright)
	h.label(x+55,y+47,street,15,Color("d4e4eb"))
func select(i):
	selected=i
	name=places[i][0]
	goal=places[i][1]
	rebuild()
func home_pin(i):
	for j in places.size():
		if places[j][4]==i:
			select(j)
			g.hud.panel("")
			g.note("Маршрут • "+name)
			return
func park_route():
	if g.parked<0:return
	selected=PARKED
	name="Авто · "+g.TITLES[g.parked]
	goal=g.phone.point()
	rebuild()
func frame():
	if name=="" or g.inside:return
	if selected==PARKED:
		if g.parked<0 or g.v>=0:
			clear()
			return
		if goal!=g.phone.point():park_route()
	if g.pos.distance_to(goal)<(4.6 if selected==PARKED else 6. if g.v>=0 else 2.85):
		g.note("Вы на месте • "+name)
		clear()
	elif g.pos.distance_squared_to(last)>20 or route_mode!=g.v or by_water!=(g.is_boat(g.v) or g.shore.swimming):rebuild()
	elif g.v in g.CARS:
		guidance()
		if maneuver_dir in [-1,1] or maneuver=="Парковка":
			turn_dist=maxf(0.,turn_dist-(g.pos-last).dot((hint_pos-last).normalized()))
func kiosk(h):
	if g.online:return
	for i in 2:
		if g.pos.distance_to([FOOD,MED][i])<3.2:
			h.button("eat"+str(i),h.size.x*.5-174,h.size.y-157,348,64,["Обед   +25 HP  ·  35 E","Аптечка   +60 HP  ·  90 E"][i],h.MINT,h.INK,19)
func buy(i):
	if g.online or g.v>=0 or g.inside or g.pos.distance_to([FOOD,MED][i])>3.2:return
	var cost=[35,90][i]
	if g.hp>=100:g.note("Здоровье уже полное");return
	if g.cash<cost:g.note("Недостаточно средств");return
	g.hp=mini(100,g.hp+[25,60][i])
	g.cash-=cost
	g.note("Здоровье • %d / 100"%g.hp)
	g.save_game()
func fit_map(world):
	var bounds=Rect2(Vector2(-1190,-2155),Vector2(3390,2635))
	if not world and not path.is_empty():
		bounds=Rect2(g.pos,Vector2.ZERO)
		for p in path:bounds=bounds.expand(p)
	var view=Rect2(area.position+Vector2(35,40),area.size-Vector2(174,217))
	zoom=clampf(minf(view.size.x/maxf(1.,bounds.size.x),view.size.y/maxf(1.,bounds.size.y)),.11,2.4)
	center=bounds.get_center()+(area.get_center()-view.get_center())/zoom
func show():
	center=g.pos if name=="" else goal
	zoom=1.58
	group=0
	page=0
	tracking=-99
func command(key):
	match key:
		"zoom+":zoom=minf(4.5,zoom*1.65)
		"zoom-":zoom=maxf(.2,zoom/1.65)
		"here":center=g.pos;zoom=1.8
		"all":fit_map(true)
		"route":fit_map(false)
		"mycar":park_route();fit_map(false)
		"stop":clear()
		"cat":group=(group+1)%TYPES.size();page=0
		"more":page=(page+1)%maxi(1,ceili(filtered.size()/6.))
		"go":g.hud.panel("")
		_:
			if key.begins_with("pick"):
				select(int(key.substr(4)))
				fit_map(false)
	g.hud.queue_redraw()
func press(idx,p,on):
	if on:
		if tracking==-99 and area and area.has_point(p):
			down=p
			tracking=idx
			moved=0.
	elif idx==tracking:
		tracking=-99
		if moved>10. or not area.has_point(p):return
		var d=25.
		var best=-1
		for hit in hits:
			var dist=p.distance_to(hit[0])
			if dist<d:best=hit[1];d=dist
		if best==-999:
			park_route()
			fit_map(false)
			g.hud.queue_redraw()
			return
		if best< -1:
			center=places[-best-2][1]
			zoom=minf(4.5,maxf(1.48,zoom*2.35))
			g.hud.queue_redraw()
			return
		if best>=0:select(best)
		else:
			selected=-1
			goal=(p-mid)/zoom
			if not g.is_boat(g.v) and not g.shore.swimming and g.flight.metric(goal)>1.:
				goal=project(goal)[0]
			name="Метка на карте"
			rebuild()
		g.hud.queue_redraw()
func drag(idx,delta):
	if idx!=tracking:return
	moved+=delta.length()
	center=(center-delta/zoom).clamp(Vector2(-1240,-1900),Vector2(2250,640))
	g.hud.queue_redraw()
func pin(h,p,item,r):
	var kind=item[2]
	var c=[MINT,Color("ffbb68"),Color("92baff"),Color("f48083"),Color("b8a2ff")][item[3]]
	if item[4] in g.properties or kind=="med":c=MINT
	h.draw_circle(p,r+2,INK)
	h.draw_circle(p,r,c)
	if r<6:return
	var pts=[]
	match kind:
		"house":pts=[[-.65,-.06],[0,-.64],[.65,-.06],[.5,-.06],[.5,.51],[.11,.51],[.11,.13],[-.11,.13],[-.11,.51],[-.5,.51],[-.5,-.06]]
		"gun":pts=[[-.71,-.38],[.65,-.38],[.65,-.04],[-.08,-.04],[-.24,.57],[-.61,.57],[-.46,-.04],[-.71,-.04]]
		"med":pts=[[-.21,-.65],[.21,-.65],[.21,-.21],[.65,-.21],[.65,.21],[.21,.21],[.21,.65],[-.21,.65],[-.21,.21],[-.65,.21],[-.65,-.21],[-.21,-.21]]
		"food":
			h.draw_arc(p+Vector2(0,-.08)*r,.52*r,PI,TAU,16,INK,r*.22,true)
			for j in 3:h.draw_line(p+Vector2(-.59,.01+j*.23)*r,p+Vector2(.59,.01+j*.23)*r,INK,r*.155,true)
			return
		"shirt":pts=[[-.74,-.3],[-.32,-.6],[0,-.38],[.32,-.6],[.74,-.3],[.58,.01],[.4,-.07],[.4,.57],[-.4,.57],[-.4,-.07],[-.58,.01]]
		"fish":
			h.draw_circle(p+Vector2(-.18,0)*r,r*.41,INK)
			h.draw_circle(p+Vector2(-.34,-.07)*r,r*.09,c)
			pts=[[.1,0],[.59,-.41],[.59,.41]]
		"boat":pts=[[-.7,.06],[-.08,.06],[-.08,-.65],[.5,-.05],[.05,-.05],[.05,.06],[.7,.06],[.39,.51],[-.39,.51]]
		"tree":pts=[[0,-.74],[.56,.04],[.23,.04],[.66,.47],[.1,.47],[.1,.75],[-.1,.75],[-.1,.47],[-.66,.47],[-.23,.04],[-.56,.04]]
		"fuel":
			h.draw_rect(Rect2(p-Vector2(.48,.62)*r,Vector2(.78,1.14)*r),INK)
			h.draw_rect(Rect2(p-Vector2(.34,.48)*r,Vector2(.49,.39)*r),c)
			pts=[[.23,.04],[.46,.04],[.46,-.25],[.32,-.43],[.42,-.54],[.63,-.31],[.63,.19],[.23,.19]]
		"pet":
			h.draw_circle(p+Vector2(0,.23)*r,.35*r,INK)
			for j in [-1,1]:
				h.draw_circle(p+Vector2(j*.21,-.37)*r,.167*r,INK)
				h.draw_circle(p+Vector2(j*.5,-.05)*r,.145*r,INK)
			return
		"car":
			h.draw_rect(Rect2(p-Vector2(.65,.2)*r,Vector2(1.3,.52)*r),INK)
			for j in [-1,1]:h.draw_circle(p+Vector2(.42*j,.35)*r,r*.14,INK)
			pts=[[-.53,-.15],[-.32,-.51],[.32,-.51],[.53,-.15]]
		_:
			var s={"pet":"Л","wheel":"◎","gear":"Р","music":"♪","fuel":"АЗ","pol":"★","plane":"✈"}.get(kind,"•")
			h.label(p.x-r,p.y+r*.37,s,int(r*1.15),INK,r*2)
			return
	var arr=PackedVector2Array()
	for q in pts:arr.append(p+Vector2(q[0],q[1])*r)
	h.draw_colored_polygon(arr,INK)
func line(h,p,q,clip,c,w):
	if not Rect2(p,Vector2.ZERO).expand(q).grow(w).intersects(clip):return
	var d=q-p
	var lo=0.
	var hi=1.
	for k in 2:
		if absf(d[k])<.0001:
			if p[k]<clip.position[k] or p[k]>clip.end[k]:return
			continue
		var m=(clip.position[k]-p[k])/d[k]
		var n=(clip.end[k]-p[k])/d[k]
		lo=maxf(lo,minf(m,n))
		hi=minf(hi,maxf(m,n))
	if hi>lo:h.draw_line(p+d*lo,p+d*hi,c,w,true)
func trail(h,o,s,clip):
	if not path:return
	for j in range(1,path.size()):
		var p=o+path[j-1]*s
		var q=o+path[j]*s
		if crossing and j==path.size()-1:
			var n=clampi(ceili(p.distance_to(q)/16.),1,210)
			for k in n:line(h,p.lerp(q,float(k)/n),p.lerp(q,(k+.6)/n),clip,MINT,3.8)
		else:
			line(h,p,q,clip,Color("073550"),8)
			line(h,p,q,clip,ROUTE,4.6)
	var end=o+goal*s
	if clip.has_point(end):h.ring(end,16,ROUTE,3.)
func mini(h,o,s,clip):
	trail(h,o,s,clip)
	for item in places:
		var p=o+item[1]*s
		if item[3]!=2 and clip.grow(-9).has_point(p):pin(h,p,item,8.)
func draw(h):
	var w=h.size.x
	var ht=h.size.y
	var side=clampf(w*.25,238,330)
	area=Rect2(side,0,w-side,ht)
	mid=area.get_center()-center*zoom
	h.draw_rect(Rect2(Vector2.ZERO,h.size),Color("103547"))
	# Parks, buildings and navigation use the same metre coordinates as the mesh.
	draw_land(h)
	for origin in [0,1440]:
		var surf=mid+Vector2(origin-480,11)*zoom
		h.draw_rect(Rect2(surf,Vector2(960,10)*zoom),Color("c89b68"))
		for j in range(origin-480,origin+480,96):
			h.draw_rect(Rect2(mid+Vector2(j-3,18)*zoom,Vector2(6,7)*zoom),Color("ac9879"))
	for j in [-58,119]:
		h.draw_rect(Rect2(mid+Vector2(j-2,18)*zoom,Vector2(4,17 if j<0 else 21)*zoom),Color("d7b283"))
	for i in g.HOMES.size():
		var p=mid+g.room_center(i)*zoom
		if not area.grow(62*zoom).has_point(p):continue
		var span=g.WIDTH[i]*zoom
		h.draw_rect(Rect2(p-Vector2(span,7*zoom),Vector2(span*2.,14*zoom)),Color("ae9479"))
		if i>=6:
			h.draw_rect(Rect2(p+Vector2(15,4)*zoom,Vector2(8,9)*zoom),Color("7896a9"))
		h.draw_line(p,p+Vector2(0,22)*zoom,Color("b1ae9c"),maxf(1.,zoom*2))
	for pair in roads:
		var city=pair[0].y>=-768 and pair[1].y>=-768
		if not area.grow(20).intersects(Rect2(mid+pair[0]*zoom,Vector2(.1,.1)).expand(mid+pair[1]*zoom)):continue
		var main=city and (pair[0].y==pair[1].y and pair[0].y in [0.,-96.,-576.] or pair[0].x==pair[1].x and pair[0].x in [0.,1248.])
		var width=maxf(2.5 if main else 1.24,(14. if main else 9.5)*zoom)
		var x=mid+pair[0]*zoom
		var y=mid+pair[1]*zoom
		if zoom>.64 and city:line(h,x,y,area,Color("92a6ac"),width+2.6)
		line(h,x,y,area,Color("d4b989") if main else Color("73899c") if city else Color("a6b097"),width)
		if zoom>1.3 and city:line(h,x,y,area,Color("8799a6"),1.1)
	if zoom>1.1:
		for n in 2:
			for z in [0,1,2,3,4,5,6]:
				if n and z in [3,4,5]:continue
				for x in [-288,0,288]:
					var anchor=mid+Vector2(n*1440+x,-96*z)*zoom
					if not area.grow(-22).has_point(anchor):continue
					var label=g.streets.ACROSS[n][z]
					h.rect(anchor.x-78,anchor.y-10,156,20,Color("203344c5"),7.)
					h.label(anchor.x-78,anchor.y+5,label,14,Color("e1edf4"),156)
	for stop in g.streets.shelters:
		var bus=mid+stop*zoom
		if zoom>1. and area.has_point(bus):
			h.rect(bus.x-8,bus.y-8,16,16,Color("308fcc"),4.)
			h.label(bus.x-8,bus.y+4,"А",12,Color.WHITE,16)
	for shift in [0,1440]:
		var p=mid+Vector2(shift,-365)*zoom
		if area.has_point(p):h.label(p.x-100,p.y,"ПРИМОРСКИЙ" if not shift else "ЛАЗУРНЫЙ",19,Color("e3eaf0"),200)
	trail(h,mid,zoom,area)
	hits.clear()
	filtered.clear()
	layout.clear()
	var you=mid+g.pos*zoom
	var clip=area.grow(-22)
	for i in places.size():
		var item=places[i]
		var anchor=mid+item[1]*zoom
		if group==0 or item[3]==group:filtered.append(i)
		elif selected!=i:continue
		if not clip.has_point(anchor):continue
		var merged=false
		if zoom<1.12 and i!=selected:
			for mark in layout:
				if mark[1]!=selected and mark[0].distance_to(anchor)<40.:
					mark[2]+=1
					merged=true
					break
		if not merged:layout.append([anchor,i,1])
	# Stagger badges, retaining a leader to each true entrance.
	var used=[you]
	if g.parked>=0:
		var car_pin=mid+g.phone.point()*zoom
		if clip.has_point(car_pin):
			if car_pin.distance_to(you)<39.:
				var offset=Vector2(42,0) if car_pin.x<clip.get_center().x else Vector2(-42,0)
				h.draw_line(car_pin,car_pin+offset,MINT,1.8,true)
				car_pin+=offset
			used.append(car_pin)
			hits.append([car_pin,-999])
			h.draw_circle(car_pin,18,INK)
			h.ring(car_pin,16,MINT,2)
			h.label(car_pin.x-16,car_pin.y+7,"P",19,MINT,32)
	for mark in layout:
		var anchor=mark[0]
		var index=mark[1]
		var pos=anchor
		for j in 49:
			if j:
				var n=j-1
				pos=anchor+Vector2.UP.rotated((n%12)*TAU/12.)*(43+33*floori(n/12.))
			if not clip.has_point(pos):continue
			if pos.x>w-115 and pos.y<493 or pos.x>w-172 and pos.y<90:continue
			if name!="" and pos.y>ht-159 and absf(pos.x-area.get_center().x)<330:continue
			var ok=true
			for other in used:
				if pos.distance_squared_to(other)<1700:ok=false;break
			if ok:break
		if not clip.has_point(pos):pos=anchor
		if pos!=anchor:
			h.draw_line(anchor,pos,Color("c4e6ed"),1.8,true)
			h.draw_circle(anchor,3,Color("c4e6ed"))
		used.append(pos)
		if mark[2]>1:
			h.draw_circle(pos,18,INK)
			h.ring(pos,16,Color("84cdde"),2)
			h.label(pos.x-17,pos.y+6,str(mark[2]),17,Color.WHITE,34)
			hits.append([pos,-index-2])
		else:
			hits.append([pos,index])
			pin(h,pos,places[index],16.)
			if index==selected:h.ring(pos,21,ROUTE,3.)
	if area.has_point(you):
		h.draw_circle(you,17,INK)
		var dir=g.forward(g.yaw)
		h.draw_colored_polygon(PackedVector2Array([you+dir*14,you+dir.rotated(2.42)*12,you+dir.rotated(-2.42)*12]),Color.WHITE)
	h.draw_rect(Rect2(0,0,side,ht),INK)
	h.label(21,46,"SCM    /    КАРТА",22,MINT)
	h.button("@cat",16,68,side-32,56,TYPES[group]+"    ›",ROW,MINT,20)
	var dy=clampf((ht-280.)/6.,54.,82.)
	for i in range(6*page,mini(6*page+6,filtered.size())):
		var index=filtered[i]
		var y=139+dy*(i%6)
		h.button("@pick"+str(index),14,y,side-28,dy-6,"",Color("275566") if index==selected else ROW)
		pin(h,Vector2(41,y+dy*.5-3),places[index],15)
		h.label(68,y+dy*.5+3,places[index][0].left(20),16 if side<280 else 18)
	h.button("@more",16,152+dy*6,side-32,51,"Дальше    %d / %d  ›"%[page+1,ceili(filtered.size()/6.)],ROW)
	h.button("shortcuts",16,ht-64,side-32,50,"Быстрые действия",ROW,h.ICE,17)
	h.button("",w-152,16,134,54,"Закрыть",INK,h.ICE,18)
	for j in 4:h.button(["@zoom+","@zoom-","@here","@all"][j],w-92,88+j*65,74,56,["+","−","Я","Вся"][j],INK,h.ICE,22)
	if g.parked>=0:h.button("@mycar",w-92,413,74,56,"Авто",INK,MINT,17)
	if name!="":
		h.button("@route",w-92,348,74,56,"Путь",INK,MINT,17)
		var width=minf(650.,w-side-26.)
		var x=side+(w-side-width)*.5
		h.rect(x,ht-140,width,124,INK,20)
		var meta="Через пирс 01" if crossing else g.streets.place(goal)
		if selected>=0 and places[selected][4]>=0:
			var id=places[selected][4]
			meta="Ваш дом" if id in g.properties else "%d E"%g.VALUES[id]
		elif goal==FOOD:meta="Обед  ·  35 E"
		elif goal==MED:meta="Аптечка  ·  90 E"
		h.label(x+17,ht-104,name+"   ·   %d м"%roundi(route_len),18,MINT)
		h.label(x+width-215,ht-104,meta,16,Color("ffd093"),202)
		h.button("@stop",x+12,ht-84,width*.4-17,56,"Снять",ROW)
		h.button("@go",x+width*.4+6,ht-84,width*.6-18,56,"В путь",MINT,INK)
	else:
		h.rect(side+14,ht-72,minf(422.,w-side-28),54,INK)
		h.label(side+34,ht-38,"Нажми на точку или выбери место",17,MINT)

func polygon(h,poly,c):
	var points=PackedVector2Array()
	for v in poly:points.append(mid+v*zoom)
	h.draw_colored_polygon(points,c)
func draw_land(h):
	var cliff=[Vector2(-1140,-54),Vector2(-480,-54)]
	var strand=[]
	for x in range(-480,-1141,-6):
		var p=Vector2(x,g.Cape.beach(x))
		cliff.append(p)
		strand.append(p)
	polygon(h,cliff,Color("48624f"))
	for i in range(1,strand.size()):
		if g.Cape.sandy(strand[i].x):h.draw_line(mid+strand[i-1]*zoom,mid+strand[i]*zoom,Color("cdb587"),maxf(1.,zoom*8.))

	for home in [0.,1440.]:
		var origin=Vector2(home-480,-768)
		h.draw_rect(Rect2(mid+origin*zoom,Vector2(960,787)*zoom),Color("23394a"))
		h.draw_rect(Rect2(mid+origin*zoom,Vector2(960,192)*zoom),Color("335c50"))
		for j in 17:
			var c=mid+Vector2(home-447+j*55,-694+29*sin(j+home))*zoom
			h.draw_circle(c,(49.+16*sin(j*4.))*zoom,Color("305747"))
	for side in [-1,1]:
		var edge=-480. if side<0 else 1920.
		var outline=[]
		for j in range(4,92):
			var z=-24.-j*8.
			outline.append(Vector2(edge+side*g.art.urban.width_at(z,side),z))
		polygon(h,outline,Color("385847"))
	for c in g.art.districts:
		if g.art.districts[c]>=30 and not g.art.urban.region(c):
			h.draw_rect(Rect2(mid+(c-Vector2.ONE*38)*zoom,Vector2.ONE*76*zoom),Color("3b6857"))
	# Shade successive elevation bands around the two mountain roads.
	for i in 5:
		var contour=[]
		for j in range(25):
			var x=-710.+j*62.
			contour.append(Vector2(x,-775.-i*166.-(26.+19.*i)*sin(.74*j+i*.76)-25.*cos(j*1.64)))
		contour.append_array([Vector2(793,-1570),Vector2(602,-1810),Vector2(160,-1890),Vector2(-443,-1835),Vector2(-740,-1620)])
		polygon(h,contour,Color("2b5145").lerp(Color("4a6364"),i/4.))
	polygon(h,[Vector2(1017,-768),Vector2(1032,-1120),Vector2(1200,-1210),Vector2(1320,-1163),Vector2(1584,-1250),Vector2(1835,-1190),Vector2(1894,-768)],Color("385847"))
	var island=[]
	for i in 44:
		var d=Vector2.from_angle(i*TAU/44.)
		island.append(Vector2(600,370)+d*Vector2(213,103))
	polygon(h,island,Color("887651"))
	var sites=preload("res://sites.gd")
	h.draw_rect(Rect2(mid+sites.AIRFIELD.position*zoom,sites.AIRFIELD.size*zoom),Color("5a686c"))
	for deck in sites.DECKS:
		h.draw_rect(Rect2(mid+deck.position*zoom,deck.size*zoom),Color("ac7c54"))
	h.draw_circle(mid+Vector2(620,555)*zoom,16.*zoom,Color("324e60"))
	for x in [-332,-288]:
		h.draw_rect(Rect2(mid+Vector2(x-12,-934)*zoom,Vector2(24,148)*zoom),Color("2d3e51"))
		h.draw_line(mid+Vector2(x,-930)*zoom,mid+Vector2(x,-792)*zoom,Color("e7debb"),maxf(.75,zoom*.8))
	h.draw_rect(Rect2(mid+Vector2(-257,-877)*zoom,Vector2(76,23)*zoom),Color("b1c6cb"))
	h.draw_circle(mid+Vector2(-223,-831)*zoom,19.*zoom,Color("3e515d"))
	h.draw_circle(mid+Vector2(-223,-831)*zoom,12.*zoom,Color("538966"))
	for s in [-1,1]:
		for i in 3:h.draw_rect(Rect2(mid+Vector2(614+s*(20+i*13),418)*zoom,Vector2(12,21)*zoom),Color("344249"))
	h.draw_rect(Rect2(mid+Vector2(447,348)*zoom,Vector2(306,44)*zoom),Color("3c5262"))
	if zoom<.252:return
	for center in g.art.urban.scatter:
		var p=mid+center*zoom
		if area.has_point(p):h.draw_circle(p,4.*zoom,Color("46765a"))
	for plan in g.art.urban.lots:
		var pos=mid+plan[0]*zoom
		if not area.grow(23*zoom).has_point(pos):continue
		var tint=Color("426073").lerp(Color("92a6ac"),minf(1.,plan[4]/80.))
		if plan[3]==6:
			h.draw_circle(pos,13.*zoom,tint)
			h.draw_circle(pos,8.*zoom,Color("324456"))
		elif plan[3]==8:
			for sz in [Vector2(22,12),Vector2(12,26)]:h.draw_rect(Rect2(pos-sz*zoom*.5,sz*zoom),Color("bbac82"))
		else:
			var corners=[]
			for v in [Vector2(-1,-1),Vector2(1,-1),Vector2(1,1),Vector2(-1,1)]:
				corners.append(plan[0]+(v*plan[1]*.5).rotated(-plan[2]))
			polygon(h,corners,Color("846759") if plan[3] in [1,7] else tint)
			if zoom>.98:
				var u=Vector2.RIGHT.rotated(-plan[2])*plan[1].x*zoom*.34
				h.draw_line(pos-u,pos+u,Color("293f52"),maxf(1.,zoom*1.8))
