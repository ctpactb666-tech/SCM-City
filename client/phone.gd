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
var prefs=preload("res://phone_settings.gd").new()
var history=[]
var recent=[]
func describe(k):
	for entries in PAGES:
		for item in entries:
			if item[0]==k:return [item[1],item[2]]
	return {"settings":["Настройки","4d748b"],"depot":["Техника","536691"],"menu":["Меню","387781"]}.get(k,["Город","426378"])
func remember(k):
	if k=="recent":return
	recent.erase(k)
	recent.push_front(k)
	if recent.size()>6:recent.pop_back()
func navigate(k):
	prefs.finish(self)
	prefs.tracks.clear()
	prefs.copy=[]
	prefs.message=""
	app=k
	slide=0.
	refresh()
func panel_app(k):
	if g.hud.page!="phone":open()
	if g.hud.page=="phone":launch(k)

func _init(game):
	g=game
func eligible():
	return g.v<0 and not g.inside and not g.online and not g.ws and not g.on_wheel and not g.club.active and g.intake<0 and not g.flight.phase and not g.shore.swimming and g.house<0 and g.jump<.02
func open(garage=false):
	if not eligible():return
	history.clear()
	cars.clear()
	for k in g.CARS:
		if k in g.own:cars.append(k)
	if not cars and garage:return
	selected=g.parked if g.parked in cars else g.last_car if g.last_car in cars else cars[0] if cars else -1
	start=3 if cars.find(selected)>=3 else 0
	why=""
	opened=0.
	g.beach.start(-1)
	g.hud.panel("phone")
	if g.hud.page!="phone":return
	if not device:build()
	g.aiming=false
	app="garage" if garage and cars else ""
	sheet=0
	slide=0.
	memory=[g.cam.global_transform,g.cam.fov,g.cam.near]
	pointer=-99
	device.show()
	refresh()
	raise_hand(0.)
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
	if pt.y>8.5 and pt.y<32.:
		car.position.y+=.104
		g.shore.sand(car,pt,az)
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
	if p.y< -990 and p.x>1030 and g.ridge.valid(p,true):
		var near=g.atlas.project(p)[0]
		for step in [-7.,7.]:
			var horizontal=absf(near.y+1104.)<1.
			slots.append([near+Vector2(step,3.7) if horizontal else near+Vector2(3.7,step),PI*.5 if horizontal else 0.])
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
	if not eligible() and not (g.shore.swimming and g.shore.depth<.4 and g.shore.splash<=0. and not g.shore.afloat()):return
	if not close_enough() or g.parked not in g.own:return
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
func paint(h):
	contents(h)
	# Android navigation strip, with separated full finger-width targets.
	h.draw_rect(Rect2(0,599,410,63),Color("08151f"))
	h.buttons["navBack"]=Rect2(0,599,137,63)
	h.buttons["navHome"]=Rect2(137,599,136,63)
	h.buttons["navRecent"]=Rect2(273,599,137,63)
	h.draw_polyline(PackedVector2Array([Vector2(74,619),Vector2(63,630),Vector2(74,641)]),PALE,3.8,true)
	h.ring(Vector2(205,630),10.7,PALE,3.4)
	for j in 3:h.draw_line(Vector2(332+j*9,621),Vector2(332+j*9,639),PALE,3.4,true)
func contents(h):
	var w=410.
	var x=0.
	var y=0.
	h.draw_rect(Rect2(0,0,w,662),INK)
	if app=="slots":g.bays.draw(h,self);return
	if app!="garage":
		if app=="":launcher(h)
		else:prefs.draw(h,self)
		return
	h.rect(x+9,y+9,w-18,154,Color("14354a"),39)
	h.rect(x+9,y+119,w-18,60,Color("14354a"),0)
	h.rect(x+147,y+17,116,29,Color("020608"),18)
	h.draw_circle(Vector2(x+243,y+31),6,Color("162837"))
	h.label(x+36,y+41,"%02d:%02d"%[int(g.weather.hour),int(g.weather.hour*60)%60],17,PALE)
	for i in 4:h.rect(x+333+8*i,y+37-4*i,5,5+4*i,PALE,2)
	h.label(x+31,y+80,"SCM    /    МОЙ ТРАНСПОРТ",15,MINT)
	h.label(x+30,y+124,"Гараж",34,PALE)
	if cars:h.button("slots",x+161,y+66,146,52,"2 места",Color("2a5667"),MINT,18)
	h.button("home",x+322,y+65,57,54,"‹",Color("264d62"),PALE,29)
	h.label(x+32,y+157,"Мои автомобили   •   %d"%cars.size(),17,MUTED)
	for i in range(start,mini(start+3,cars.size())):
		var k=cars[i]
		var sy=y+184+(i-start)*82
		var active=k==selected
		h.buttons["my_car"+str(k)]=Rect2(x+23,sy,364,79)
		h.rect(x+23,sy,364,79,Color("193948") if active else Color("132638"),17,MINT if active else Color("254050"))
		icon(h,Vector2(x+92,sy+39),k)
		h.label(x+164,sy+32,g.TITLES[k],22,PALE)
		h.label(x+164,sy+59,("Улица" if k==g.parked else SERIES[k])+"   •   %d%% бак"%ceili(g.tanks[k]),16,MINT if active else MUTED)
	if cars.size()>3:h.button("car_page",x+202,y+127,174,45,"Дальше  ›" if not start else "‹  Назад",Color("215165"),PALE,17)
	elif cars.size()==1:
		h.label(x+30,y+343,"Пополнить гараж можно",18,MUTED,350)
		h.button("shop",x+59,y+361,292,57,"Открыть автосалон",Color("213a4b"),MINT,18)
	var lot=g.ridge.lot_at(g.pos)
	var info="Гараж виллы  •  "+g.HOMES[lot] if lot>=6 and lot in g.properties else "Доставка рядом  •  Бесплатно"
	if g.parked>=0:
		info=g.TITLES[g.parked]+"  •  %d м"%ceili(point().distance_to(g.pos))
		h.button("find_car",x+23,y+475,176,50,"Показать",Color("20364a"),PALE,18)
		h.button("stash",x+207,y+475,180,50,"В гараж",Color("20364a"),PALE,18)
	h.label(x+15,y+464,why if why else info,17,h.WARM if why else MUTED,380)
	var near_car=selected==g.parked and close_enough()
	h.button("pickup" if near_car else "deliver_car",x+23,y+532,364,59,"Сесть за руль" if near_car else "Вызвать • "+g.TITLES[selected],MINT,INK,21)
	h.rect(x+133,y+638,144,5,PALE,4)

# The launcher and garage render on one physical touchscreen. Inputs use its local UVs.
const GLASS=Vector2(.084,.145)
const PX=Vector2(410,662)
const PAGES=[
	[["garage","Гараж","3180e6"],["shop","Автосалон","df603d"],["store1","Яхты","1baba5"],["store2","Одежда","a060d6"],["store3","Оружие","53687c"],["store4","Снаряжение","209370"],["store5","Рыбалка","1687ae"],["homes","Жильё","ca8c36"],["gesture","Жесты","c54c85"]],
	[["jobs","Работа","3787cf"],["map","Карта","218a7b"],["climate","Погода","477ed5"],["beach","Пляж","d39130"],["island","Космопорт","8850ce"],["north","Перевал","309794"],["dive","Погружение","146494"],["backup","Прогресс","476588"],["pets","Питомцы","a066ce"]]]
var device
var display
var screen
var memory=[]
var app=""
var sheet=0
var slide=0.
var pointer=-99
var last_minute=-1
var origin=Vector2.ZERO
var motion=Vector2.ZERO
func build():
	display=SubViewport.new()
	display.size=Vector2i(PX)
	display.disable_3d=true
	display.gui_disable_input=true
	g.add_child(display)
	screen=g.hud.get_script().new()
	screen.handset=true
	screen.g=g
	screen.size=PX
	display.add_child(screen)
	device=Node3D.new()
	device.name="Phone"
	g.add_child(device)
	var a=g.art
	var w=GLASS.x*.5
	var h=GLASS.y*.5
	for i in 4:
		var s=1 if i in [0,1] else -1
		var t=1 if i in [0,3] else -1
		a.tube(Vector3((w-.005)*s,(h-.005)*t,-.005),.009,.009,Color("3a495b"),Basis(Vector3.RIGHT,PI*.5),16)
	a.box(Vector3(0,0,-.005),Vector3(GLASS.x+.008,GLASS.y-.009,.009),Color("273443"))
	a.box(Vector3(0,0,-.005),Vector3(GLASS.x-.01,GLASS.y+.008,.009),Color("273443"))
	for side in [-1,1]:a.box(Vector3(side*(w+.004),.015,-.005),Vector3(.002,.021,.004),Color("8197a1"))
	a.part(device)
	var glass=MeshInstance3D.new()
	glass.name="Display"
	glass.mesh=QuadMesh.new()
	glass.mesh.size=GLASS
	var mat=StandardMaterial3D.new()
	mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_texture=display.get_texture()
	mat.texture_filter=BaseMaterial3D.TEXTURE_FILTER_LINEAR
	glass.material_override=mat
	glass.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	device.add_child(glass)
func lower():
	if not device or not memory:return
	prefs.finish(self)
	device.hide()
	display.render_target_update_mode=SubViewport.UPDATE_DISABLED
	g.cam.global_transform=memory[0]
	g.cam.fov=memory[1]
	g.cam.near=memory[2]
	memory.clear()
	pointer=-99
	g.pose(g.player,g.facing,0.,false,.03)
func raise_hand(dt):
	opened+=dt
	var b=g.player
	g.pose(b,g.facing,0.,false,dt)
	if b.has_meta("gun"):b.get_meta("gun").hide()
	for strap in b.get_meta("webbing",[]):strap.hide()
	var sk=b.get_meta("sk")
	var rig=g.rig
	var space=b.global_transform.affine_inverse()*sk.global_transform
	var inv=space.affine_inverse()
	var shoulder=space*sk.get_bone_global_pose(rig.joint(sk,"LeftArm")).origin
	var lift=smoothstep(.0,.48,opened)
	var rest=shoulder+Vector3(-.04,-.51,-.14)
	var hand=shoulder+Vector3(.09,-.092,-.414)
	var basis=Basis(Vector3.UP,.19)*Basis(Vector3.RIGHT,-.49*lift)*Basis(Vector3.BACK,-.038)
	var center=rest.lerp(hand,lift)
	var target=center+basis*Vector3(-.016,-.026,-.008)
	var along=(basis.x*.76+basis.y*.65).normalized()
	var normal=basis.z
	var adjust=rig.fit(sk,space,inv,"Left",target,along,normal)
	rig.solve(sk,inv,"Left",target+adjust,along,normal,1.)
	device.global_transform=b.global_transform*Transform3D(basis,center+adjust)
	# Pad of the thumb on the bezel, fingertips curled around the opposite edge.
	var local=sk.global_transform.affine_inverse()*device.global_transform
	for i in 5:
		var name="LeftHand"+["Index","Middle","Ring","Pinky","Thumb"][i]
		var y=.007-i*.019
		var second=Vector3(.048,y,-.024) if i<4 else Vector3(-.061,.002,-.006)
		var tip=Vector3(.056,y,-.021 if i==0 else .004) if i<4 else Vector3(-.058,.026,.008)
		rig.turn(sk,rig.joint(sk,name+"1"),rig.joint(sk,name+"2"),local*second)
		rig.turn(sk,rig.joint(sk,name+"2"),rig.joint(sk,name+"3"),local*tip)
	g.art.turn_bone(sk,"Head",Vector3.RIGHT,.29*lift)
	var zoom=smoothstep(.13,.76,opened)
	var aim=device.global_transform*Transform3D(Basis.IDENTITY,Vector3(0,0,.209))
	# Approach on a shoulder arc in the avatar's frame. Interpolating directly
	# from the follow camera cuts through the chest on the last few frames.
	var start=b.to_local(memory[0].origin)
	var end=b.to_local(aim.origin)
	var from_angle=atan2(start.x,start.z)
	var to_angle=atan2(end.x,end.z)
	var heading=lerp_angle(from_angle,to_angle,smoothstep(.26,1.,zoom))
	var from_radius=Vector2(start.x,start.z).length()
	var to_radius=Vector2(end.x,end.z).length()
	var radius=lerpf(from_radius,maxf(.63,to_radius),1.-pow(1.-zoom,3.))
	radius=lerpf(radius,to_radius,smoothstep(.79,1.,zoom))
	var eye=Vector3(sin(heading)*radius,lerpf(start.y,end.y,zoom)+.13*sin(PI*zoom),cos(heading)*radius)
	var camera=memory[0].interpolate_with(aim,zoom)
	camera.origin=b.to_global(eye)
	g.cam.global_transform=camera
	if zoom>0. and zoom<1.:
		var focus=device.global_position.lerp(b.global_position+Vector3.UP*1.35,(1.-zoom)*.38)
		g.cam.look_at(focus)
		var orientation=g.cam.global_basis.get_rotation_quaternion()
		orientation=memory[0].basis.get_rotation_quaternion().slerp(orientation,smoothstep(0.,.27,zoom))
		g.cam.global_basis=Basis(orientation.slerp(aim.basis.get_rotation_quaternion(),smoothstep(.85,1.,zoom)))
	g.cam.near=.023
	var fov=43.
	if g.cam.keep_aspect==Camera3D.KEEP_WIDTH:
		var ratio=g.hud.size.aspect()
		fov=rad_to_deg(2.*atan(maxf(.254,.394*ratio)))
	g.cam.fov=lerpf(memory[1],fov,zoom)
	if slide!=0. or int(g.weather.hour*60)!=last_minute:
		if pointer==-99:slide=move_toward(slide,0.,dt*1700.)
		refresh()
func refresh():
	last_minute=int(g.weather.hour*60)
	display.render_target_update_mode=SubViewport.UPDATE_ONCE
	screen.queue_redraw()
func pixel(pt):
	var t=device.global_transform.affine_inverse()
	var p=t*g.cam.project_ray_origin(pt)
	var ray=t.basis*g.cam.project_ray_normal(pt)
	if ray.z>=-.001:return Vector2.INF
	var hit=p-ray*p.z/ray.z
	return (Vector2(hit.x,-hit.y)/GLASS+Vector2.ONE*.5)*PX
func back():
	if app!="":navigate(history.pop_back() if history else "")
	else:g.hud.panel("")
func drag(i,p):
	if pointer!=i:return
	motion=pixel(p)-origin
	if prefs.current>=0:prefs.change(self,origin.x+motion.x);return
	if app=="":slide=clampf(motion.x,-410.,410.)
func touch(i,pt,on):
	if opened<.72:return
	var p=pixel(pt)
	if on:
		if pointer!=-99:return
		pointer=i
		origin=p
		motion=Vector2.ZERO
		prefs.begin(self,p)
	elif pointer==i:
		refresh()
		drag(i,pt)
		pointer=-99
		if prefs.current>=0:prefs.finish(self);return
		if not Rect2(Vector2.ZERO,PX).has_point(origin):
			if motion.length()<22.:back()
			return
		if absf(motion.x)>65. and absf(motion.x)>absf(motion.y)*1.3:
			if app=="":
				sheet=1-sheet
				slide-=signf(slide)*410.
			elif app=="garage" and cars.size()>3:cmd("car_page")
			else:back()
			return
		if motion.length()>32.:return
		if p.y>=599. and origin.y>=599.:
			launch("navBack" if p.x<137 else "navHome" if p.x<273 else "navRecent")
			return
		for k in screen.buttons:
			if screen.buttons[k].has_point(p) and screen.buttons[k].has_point(origin):
				launch(k)
				return
func launch(k):
	refresh()
	if k in ["home","navBack"]:back();return
	if k=="navHome":
		history.clear()
		navigate("")
		return
	if k=="navRecent":
		if app=="recent":back()
		else:
			if app!="":history.append(app)
			navigate("recent")
		return
	if prefs.command(self,k):return
	if g.bays.command(self,k):return
	if app=="recent":history.clear()
	if app=="settings" and k in prefs.SECTIONS:
		history.append("settings")
		navigate(k)
		return
	if k in ["settings","climate","backup","garage"]:
		remember(k)
		navigate(k)
		return
	if k=="next":sheet=1-sheet;slide=410.
	elif app=="garage" and k!="shop":cmd(k)
	elif k=="close":g.hud.panel("")
	else:
		remember(k)
		g.hud.panel("")
		if k=="dive":g.hud.trigger("scuba")
		else:g.hud.trigger(k)
func launcher(h):
	for j in 52:
		h.draw_rect(Rect2(0,j*13,410,14),Color("233c65").lerp(Color("07141f"),float(j)/51.))
	var paper=g.portrait.wardrobe.screen(g.settings.get_value("phone","paper",1))
	if paper:
		h.draw_texture_rect(paper,Rect2(-126,0,662,662),false)
		h.draw_rect(Rect2(0,0,410,662),Color("05132580"))
	for i in (0 if paper else 6):
		h.draw_arc(Vector2(276,505),178.+i*17,0.,TAU,72,Color("49c1cc18"),12.,true)
	h.label(27,36,"%02d:%02d"%[int(g.weather.hour),int(g.weather.hour*60)%60],19,PALE)
	h.rect(154,12,102,25,Color("020408"),15)
	h.label(296,35,"SCM  5G",16,PALE)
	h.label(24,92,"Мой город" if sheet==0 else "Сервисы",31)
	h.label(223,91,"%d E"%g.cash,19,MINT,177)
	for j in [0,1]:
		var shift=slide if sheet==j else slide+(-410. if slide>0. else 410.)
		if absf(shift)>=409.:continue
		for i in 9:
			var data=["depot","Техника","536691"] if j==1 and i==7 and g.depot.available else PAGES[j][i]
			var x=shift+73+132*(i%3)
			var y=156+123*(i/3)
			h.buttons[data[0]]=Rect2(x-60,y-38,120,110)
			h.rect(x-37,y-37,74,74,Color(data[2]),21,Color("ffffff56"))
			glyph(h,Vector2(x,y),j*9+i)
			h.label(x-65,y+63,data[1],18,PALE,130)
	h.button("next",115,477,180,49,"",Color("ffffff0b"))
	for j in 2:h.draw_circle(Vector2(192+j*26,502),6,MINT if sheet==j else MUTED)
	h.button("settings",16,532,119,58,"Настройки",Color("26465c"),PALE,17)
	h.button("menu",145,532,119,58,"Меню",Color("26465c"),PALE,20)
	h.button("close",274,532,119,58,"Убрать",MINT,INK,19)
	h.rect(137,637,136,6,PALE,3)
func glyph(h,p,k):
	if k==17:
		h.draw_circle(p+Vector2(0,8),12,PALE)
		for j in 4:h.draw_circle(p+Vector2(-17+j*11.3,-7 if j in [0,3] else -16),5.3,PALE)
		return
	var paths=[
		"-21,17 -21,-6 0,-20 21,-6 21,17 13,17 13,-3 -13,-3 -13,17 -21,17",
		"-21,10 -21,-3 -15,-6 -10,-16 10,-16 15,-6 21,-3 21,10 -21,10|-15,-6 15,-6|-14,10 -14,16|14,10 14,16",
		"-22,1 -14,14 13,14 22,1 -22,1|-14,0 -8,-10 11,-10 15,0|0,-10 0,-18",
		"-11,19 -11,-4 -18,2 -24,-9 -11,-18 0,-11 11,-18 24,-9 18,2 11,-4 11,19 -11,19",
		"-22,-11 22,-11 22,0 0,0 -5,16 -17,16 -13,0 -22,0 -22,-11",
		"-16,18 -16,-10 16,-10 16,18 -16,18|-9,-10 -7,-19 7,-19 9,-10|-16,4 16,4",
		"0,-21 0,6 -5,15 -15,15 -20,4 -12,9|0,6 5,15 15,15 20,4 12,9",
		"-22,0 0,-20 22,0|16,-5 16,18 4,18 4,4 -4,4 -4,18 -16,18 -16,-5",
		"-17,-11 -8,-3 8,-3 17,-11|0,-3 0,7 -12,19|0,7 13,19",
		"-21,-10 21,-10 21,16 -21,16 -21,-10|-8,-10 -8,-17 8,-17 8,-10|-21,1 21,1",
		"-20,-12 -7,-19 7,-12 20,-19 20,12 7,19 -7,12 -20,19 -20,-12|-7,-19 -7,12|7,-12 7,19",
		"0,-22 0,-16|0,16 0,22|-22,0 -16,0|16,0 22,0|-16,-16 -12,-12|16,-16 12,-12|-16,16 -12,12|16,16 12,12",
		"-22,0 22,0 13,-12 0,-17 -13,-12 -22,0|0,0 0,18|0,-17 0,-22|-15,18 15,18",
		"-20,6 -20,0 -5,-7 0,-21 5,-7 20,0 20,6 4,4 4,13 11,20 -11,20 -4,13 -4,4 -20,6",
		"-23,14 -5,-17 13,14 -23,14|4,-2 11,-11 24,14 13,14",
		"-19,-8 19,-8 19,5 12,11 4,11 0,6 -4,11 -12,11 -19,5 -19,-8|19,0 24,-6 24,-19",
		"-18,5 -18,17 18,17 18,5|0,-19 0,7|-10,-3 0,7 10,-3",
		"-19,-13 19,-13|-19,0 19,0|-19,13 19,13"]
	for path in paths[k].split("|"):
		var points=PackedVector2Array()
		for coord in path.split(" "):
			var v=coord.split(",")
			points.append(p+Vector2(int(v[0]),int(v[1])))
		h.draw_polyline(points,PALE,3.8,true)
	if k==11:h.ring(p,10,PALE,3)
	if k==8:h.draw_circle(p+Vector2(0,-14),5,PALE)
	if k==17:
		for i in 3:h.draw_circle(p+Vector2(9 if i==1 else -9,13*(i-1)),5,PALE)
