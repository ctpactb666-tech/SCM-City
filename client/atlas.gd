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
var area
var filtered=[]
func _init(game):
	g=game
	for x0 in [-480,960]:
		for x in range(x0,x0+961,96):
			for z in range(-768,1,96):
				var u=Vector2(x,z)
				if x<x0+960:edge(u,u+Vector2(96,0))
				if z<0:edge(u,u+Vector2(0,96))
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
	add("Высотный аэродром",g.ridge.north.PAD,"plane",4)
	add("Космодром",g.flight.PAD,"plane",4)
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
	path.clear()
	by_water=g.is_boat(g.v) or g.shore.swimming
	crossing=not by_water and g.flight.metric(g.pos)>1.02 and (g.flight.metric(goal)<=1.02 or goal.y>30.)
	if by_water or g.flight.metric(g.pos)<=1.02 or (g.pos.distance_to(goal)<32. and g.v<0 and g.clear_path(g.pos,goal)):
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
func frame():
	if name=="" or g.inside:return
	if g.pos.distance_to(goal)<(6. if g.v>=0 else 2.85):
		g.note("Вы на месте • "+name)
		clear()
	elif g.pos.distance_squared_to(last)>20 or by_water!=(g.is_boat(g.v) or g.shore.swimming):rebuild()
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
		"all":center=Vector2(700,-680);zoom=minf(area.size.x/2630.,area.size.y/2300.)
		"stop":clear()
		"cat":group=(group+1)%TYPES.size();page=0
		"more":page=(page+1)%maxi(1,ceili(filtered.size()/6.))
		"go":g.hud.panel("")
		_:
			if key.begins_with("pick"):
				select(int(key.substr(4)))
				center=goal
				zoom=1.82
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
	center=(center-delta/zoom).clamp(Vector2(-900,-1900),Vector2(2250,640))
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
	for zone in [Rect2(-480,-768,960,787),Rect2(960,-768,960,787),Rect2(-600,-1740,1410,972),Rect2(1032,-1180,832,412),Rect2(420,285,360,182)]:
		var rect=Rect2(mid+zone.position*zoom,zone.size*zoom)
		h.draw_rect(rect,Color("25433f") if zone.position.y< -768 else Color("203447"))
	for shift in [0,1440]:
		for x in range(shift-480,shift+480,96):
			for z in range(-768,0,96):
				var block=Vector2(x+48,z+48)
				if not area.grow(85*zoom).has_point(mid+block*zoom):continue
				var district=g.art.districts[block]
				var corner=mid+(block-Vector2.ONE*38)*zoom
				if district>=30:
					h.draw_rect(Rect2(corner,Vector2.ONE*76*zoom),Color("386b57"))
					if zoom>.64:
						for k in 6:h.draw_circle(corner+Vector2(12+k*10,19+posmod(k*41+x+z,39))*zoom,7*zoom,Color("488868"))
				elif zoom>.43:
					for u in [32,64]:
						for v in [32,64]:
							var pos=mid+Vector2(x+u,z+v)*zoom
							var kind=g.art.footprint(district,u,v)
							match kind:
								"tower":
									h.draw_circle(pos,14*zoom,Color("477188"))
									h.draw_circle(pos,10*zoom,Color("325569"))
								"villa":
									for j in [-1,1]:
										h.draw_rect(Rect2(pos+Vector2(j*7-6.5,-13)*zoom,Vector2(13,26)*zoom),Color("97796a") if j==1 else Color("75625e"))
								"chapel":
									for dim in [Vector2(26,16),Vector2(18,26)]:h.draw_rect(Rect2(pos-dim*zoom*.5,dim*zoom),Color("b8ad89"))
									h.draw_circle(pos,4*zoom,Color("f4d276"))
								"block":
									h.draw_rect(Rect2(pos-Vector2.ONE*14.5*zoom,Vector2.ONE*29*zoom),Color("405265"))
									if zoom>1.:h.draw_rect(Rect2(pos+Vector2(-3.5,.5)*zoom,Vector2(11,7)*zoom),Color("506578"))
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
		var width=maxf(1.5,12.*zoom)
		var x=mid+pair[0]*zoom
		var y=mid+pair[1]*zoom
		if zoom>.64 and city:line(h,x,y,area,Color("92a6ac"),width+2.6)
		line(h,x,y,area,Color("566e80") if city else Color("829587"),width)
		if zoom>1.3 and city:line(h,x,y,area,Color("8799a6"),1.1)
	if zoom>1.1:
		for n in 2:
			for z in 9:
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
	for i in places.size():
		var item=places[i]
		var p=mid+item[1]*zoom
		if group==0 or item[3]==group:filtered.append(i)
		elif selected!=i:continue
		if not area.grow(-14).has_point(p):continue
		hits.append([p,i])
		pin(h,p,item,16. if zoom>.65 else 8. if zoom>.36 else 5.)
		if i==selected:h.ring(p,22,ROUTE,3.)
	var you=mid+g.pos*zoom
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
	if name!="":
		var width=minf(620.,w-side-26.)
		var x=side+(w-side-width)*.5
		h.rect(x,ht-140,width,124,INK,20)
		h.label(x+17,ht-104,name+"   •   %d м"%roundi(route_len)+("   ·   через пирс" if crossing else ""),19,MINT)
		h.button("@stop",x+12,ht-84,width*.4-17,56,"Снять",ROW)
		h.button("@go",x+width*.4+6,ht-84,width*.6-18,56,"В путь",MINT,INK)
	else:
		h.rect(side+14,ht-72,minf(422.,w-side-28),54,INK)
		h.label(side+34,ht-38,"Нажми на точку или выбери место",17,MINT)
