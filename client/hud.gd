extends Control
var g
var page=""
var action=""
var fire=false
var brake=false
var joy=Vector2.ZERO
var bindings={}
var buttons={}
var fonts=ThemeDB.fallback_font
var confirm=-1
var tab=0
var pending=[]
const INK=Color("0a1c30ef")
const ICE=Color("ecfaff")
const MINT=Color("5af4cb")
const WARM=Color("ffc65d")
const RED=Color("ff6555")
const SOFT=Color("adbed1")
func panel(p):
	page=p
	pending=[]
	tab=int(g.v>=3 or g.pos.y>=10)
	confirm=-1
	buttons.clear()
	bindings.clear()
	fire=false
	brake=false
	joy=Vector2.ZERO
	action=""
	if p!="":
		g.msg_time=0
		g.save_game()
	queue_redraw()

func input_axis():
	var keys=Input.get_vector("ui_left","ui_right","ui_up","ui_down")
	keys+=Vector2(int(Input.is_key_pressed(KEY_D))-int(Input.is_key_pressed(KEY_A)),int(Input.is_key_pressed(KEY_S))-int(Input.is_key_pressed(KEY_W)))
	return (keys+joy).limit_length()
func trigger(key):
	match key:
		"menu","shop","jobs","help","map","backup","":panel(key)
		"copy":
			pending=[]
			DisplayServer.clipboard_set(g.profile_code())
			g.note("Код скопирован. Сохрани его в заметках")
		"paste":
			pending=g.read_profile(DisplayServer.clipboard_get().strip_edges())
			if pending.is_empty():g.note("Скопируй код SCM1 из заметок")
		"restore":
			if not pending.is_empty():g.load_profile(pending)
		"home":g.home()
		"visit":g.visit(not g.inside)
		"view":
			panel("shop")
			confirm=-1
		"sky":
			g.evening=not g.evening
			g.evening_light()
			g.settings.set_value("user","evening",g.evening)
			g.settings.save("user://options.cfg")
		"cancel":g.start_job(-1)
		"job0","job1","job2":
			var id=int(key.right(1))
			if g.job==id:panel("")
			elif g.job<0 or confirm==id:g.start_job(id)
			else:confirm=id
		"audio":
			g.muted=not g.muted
			AudioServer.set_bus_mute(0,g.muted)
			g.settings.set_value("user","mute",g.muted)
			g.settings.save("user://options.cfg")
		"jump":action="jump"
		"exit":g.ride(-1)
		"quick":g.ride(3 if g.pos.y>=10 else g.last_car)
		"land","sea":
			tab=int(key=="sea")
			confirm=-1
		_:
			if key.begins_with("buy"):
				var k=int(key.right(1))
				if g.own.has(k) or confirm==k:g.ride(k)
				else:confirm=k
func joystick():
	return Vector2(157,size.y-144)
func press(idx,pt,on):
	if g.ws!=null and not g.online and on:
		g.disconnect_game()
		return
	if not on:
		var b=bindings.get(idx,"")
		if b=="joy":joy=Vector2.ZERO
		if b=="fire":fire=false
		if b=="brake":brake=false
		bindings.erase(idx)
		return
	for k in buttons:
		if buttons[k].has_point(pt):
			if k=="fire":
				bindings[idx]=k
				fire=true
				if g.v<0:g.shoot()
			elif k=="brake":
				bindings[idx]=k
				brake=true
			else:trigger(k)
			return
	if page!="":return
	if pt.x<size.x*.38 and pt.y>size.y*.46:
		bindings[idx]="joy"
		joy=((pt-joystick())/82.).limit_length()
	else:bindings[idx]="look"
func drag(idx,pt,delta):
	match bindings.get(idx,""):
		"joy":joy=((pt-joystick())/82.).limit_length()
		"look":
			g.yaw+=delta.x*.0042
			g.pitch=clampf(g.pitch+delta.y*.003,-.42,1.03)
			g.auto_camera=2.2
func _input(e):
	if e is InputEventScreenTouch:press(e.index,e.position,e.pressed)
	elif e is InputEventScreenDrag:drag(e.index,e.position,e.relative)
	elif e is InputEventMouseButton and e.device!=-1 and e.button_index==1:press(-2,e.position,e.pressed)
	elif e is InputEventMouseMotion and e.device!=-1:drag(-2,e.position,e.relative)
	elif e is InputEventKey and e.pressed and not e.echo:
		if e.keycode==KEY_ESCAPE:panel("menu" if page=="" else "")
		elif page=="":
			match e.keycode:
				KEY_SPACE:action="jump"
				KEY_G:panel("shop")
				KEY_M:panel("map")
				KEY_E:trigger("quick" if g.v<0 else "exit")

func rect(x,y,w,h,c,r=16.,border=Color.TRANSPARENT):
	var box=StyleBoxFlat.new()
	box.bg_color=c
	box.set_corner_radius_all(int(r))
	if border.a>0:
		box.border_color=border
		box.set_border_width_all(2)
	draw_style_box(box,Rect2(x,y,w,h))
func label(x,y,s,fs=20,c=ICE,w=0):
	draw_string(fonts,Vector2(x,y),str(s),HORIZONTAL_ALIGNMENT_CENTER if w>0 else HORIZONTAL_ALIGNMENT_LEFT,w if w>0 else -1,fs,c)
func button(k,x,y,w,h,s,col=INK,fg=ICE,fs=20):
	buttons[k]=Rect2(x,y,w,h)
	rect(x,y,w,h,col,17,Color("ffffff29"))
	label(x,y+h/2+fs*.35,s,fs,fg,w)
func ring(p,r,col,width=2.):
	draw_arc(p,r,0,TAU,56,col,width,true)
func radar(full):
	var w=920. if full else 184.
	var h=554. if full else 146.
	var x=(size.x-w)*.5 if full else 32.
	var y=(size.y-h)*.5 if full else 28.
	var center=Vector2(x+w*.5,y+h*.5)
	var scale_m=.44 if full else .81
	var origin=Vector2(0,-190) if full else g.pos
	var mid=center-origin*scale_m
	var area=Rect2(x+6,y+6,w-12,h-12)
	rect(x-3,y-3,w+6,h+6,INK,20,Color("ffffff66"))
	rect(x,y,w,h,Color("166b7d"),17)
	var land=Rect2(mid+Vector2(-480,-768)*scale_m,Vector2(960,787)*scale_m).intersection(area)
	if land.has_area():
		draw_rect(land,Color("27415a"))
		for i in range(-8,6):
			var a=mid+Vector2(i,i)*96*scale_m
			if a.x>land.position.x and a.x<land.end.x:draw_line(Vector2(a.x,land.position.y),Vector2(a.x,land.end.y),Color("668094"),6.)
			if a.y>land.position.y and a.y<land.end.y:draw_line(Vector2(land.position.x,a.y),Vector2(land.end.x,a.y),Color("668094"),6.)
	for i in g.drones.size():
		var a=mid+g.TARGETS[i]*scale_m
		if area.has_point(a) and g.hp_list[i]>0:draw_circle(a,4.,RED)
	for p in g.peers.values():
		var a=mid+p.to*scale_m
		if area.has_point(a):draw_circle(a,5.,MINT)
	var pier=mid+Vector2(119,45)*scale_m
	if area.has_point(pier):draw_rect(Rect2(pier-Vector2.ONE*9*scale_m,Vector2.ONE*18*scale_m),Color("c68b60"))
	var dealer=mid+g.ENTRY*scale_m
	if area.has_point(dealer):draw_rect(Rect2(dealer-Vector2(4,4),Vector2(9,9)),MINT)
	if not full and g.inside:
		label(x,y+59,"MARINA",19,MINT,w)
		label(x,y+95,"Автосалон",17,ICE,w)
		return
	var dest=mid+(g.ENTRY if g.inside else g.goal())*scale_m
	dest=dest.clamp(area.position+Vector2(6,6),area.end-Vector2(6,6))
	draw_circle(dest,6,WARM)
	ring(dest,9,WARM)
	var point=(mid+(g.ENTRY if g.inside else g.pos)*scale_m).clamp(area.position,area.end)
	draw_colored_polygon(PackedVector2Array([point+g.forward(g.yaw)*13,point+g.forward(g.yaw+2.42)*10,point+g.forward(g.yaw-2.42)*10]),ICE)
	if full:
		label(x+22,y+41,"SCM  /  CITY",23)
		label(x+22,y+89,"Маршрут",19,WARM)
		label(x+22,y+120,"Дроны",19,RED)
		label(x+22,y+151,"Автосалон",19,MINT)
		button("home",x+w-210,y+h-80,193,58,"К набережной",MINT,INK)
		button("jobs",x+w-210,y+h-151,193,58,"Задания")
		label(x+22,y+h-29,"До берега  %d м"%Vector2(g.pos.x,g.pos.y).distance_to(Vector2(clampf(g.pos.x,-478,478),18)),18)
		button("",x+w-165,y+14,150,55,"Закрыть")
func play():
	var w=size.x
	var h=size.y
	radar(false)
	buttons["map"]=Rect2(28,24,193,157)
	rect(32,183,184,39,INK,13)
	label(45,209,"+",24,RED)
	rect(69,197,108,10,Color("405064"),5)
	rect(69,197,g.hp*1.08,10,MINT,5)
	label(181,208,g.hp,14)
	rect(234,25,281,69,INK)
	buttons["jobs"]=Rect2(234,25,281,69)
	if g.inside:
		label(251,52,"MARINA",16,WARM)
		label(251,80,"Выход   ·   %d м"%g.pos.distance_to(g.goal()),20)
	elif g.mission():
		label(251,52,g.JOBS[g.job].to_upper()+"   %.0f с"%g.timer,16,WARM)
		label(251,80,"Этап %d/%d   ·   %d м"%[g.stage+1,g.POINTS[g.job].size(),g.pos.distance_to(g.goal())],20)
		rect(234,102,360,44,INK)
		label(247,131,g.TASKS[g.job][g.stage],18)
	else:
		label(251,52,"РЕГАТА" if g.v>=3 else "ГОРОДСКОЙ ЗАЕЗД",16,WARM)
		label(251,80,"Точка %d/6    ·    %d м"%[g.step[g.mode()]+1,g.pos.distance_to(g.goal())],20)
	var az=g.pos.angle_to_point(g.goal())+PI/2-g.yaw
	var p=Vector2(485,60)
	draw_colored_polygon(PackedVector2Array([p+g.forward(az)*13,p+g.forward(az+2.35)*12,p+g.forward(az-2.35)*12]),WARM)
	rect(w-387,26,195,66,INK)
	label(w-370,52,"В СЕТИ   %d"%(g.peers.size()+1) if g.online else "ОДИНОЧНАЯ",15,SOFT)
	label(w-370,80,"%d E"%g.cash,23,MINT)
	button("shop",w-182,26,150,66,"Гараж",MINT,INK,22)
	button("menu",w-118,106,86,54,"Меню",INK,ICE,18)
	var joypos=joystick()
	draw_circle(joypos,92.,Color("09182e87"))
	ring(joypos,92.,Color("f8ffffae"),3)
	ring(joypos,56.,Color("ffffff44"))
	draw_circle(joypos+joy*62,35.,Color("e8ffffc9"))
	if g.inside:
		button("visit",w-211,h-110,179,73,"На улицу")
		if g.display_car()>=0:button("view",w-211,h-204,179,74,"Осмотр",MINT,INK)
		return
	if g.v<0:
		if g.pos.distance_to(g.ENTRY)<6:button("visit",w/2-103,h-157,206,64,"В автосалон",MINT,INK)
		var cross=size*.5
		if g.target>=0:
			cross=g.cam.unproject_position(g.drones[g.target].position)
			ring(cross,25.,RED,3.)
			for j in 3:
				rect(cross.x-25+j*17,cross.y-38,15,5,RED if j<g.hp_list[g.target] else INK,2)
		draw_circle(cross,3,ICE)
		ring(cross,12.,ICE,1.7)
		button("quick",w-345,h-100,157,63,"В лодку" if g.pos.y>=10 else "В машину")
		button("jump",w-173,h-100,141,63,"Прыжок")
		p=Vector2(w-113,h-202)
		buttons["fire"]=Rect2(p-Vector2(71,71),Vector2(142,142))
		draw_circle(p,64.,Color("b74234eb") if fire else INK)
		ring(p,64.,Color("ff967d"),3.)
		ring(p,22.,ICE,3.)
		draw_circle(p,5.,ICE)
		for i in 4:draw_line(p+g.forward(i*PI/2)*15,p+g.forward(i*PI/2)*34,ICE,3,true)
	else:
		button("exit",w-174,h-272,142,58,"Выйти")
		button("fire",w-168,h-201,136,157,"ГАЗ",MINT,INK,26)
		button("brake",w-337,h-148,153,104,"Тормоз / R")
		rect(w*.5-108,h-103,216,74,INK)
		label(w*.5-108,h-75,g.TITLES[g.v],17,SOFT,216)
		label(w*.5-108,h-43,"%d км/ч"%abs(g.speed*3.6),26,ICE,216)
	if g.hurt>1.75:draw_rect(Rect2(Vector2.ZERO,size),Color("ea503657"),false,24)
	if not g.mission() and g.clock<8 and g.v<0 and g.msg_time<=0:
		rect(w/2-267,h-83,534,51,INK)
		label(w/2-267,h-50,"Слева движение  ·  Справа обзор  ·  Прицел для огня",18,ICE,534)

func _draw():
	if not g:return
	buttons.clear()
	var w=size.x
	var h=size.y
	if page=="":play()
	else:
		draw_rect(Rect2(Vector2.ZERO,size),Color("031224a0"))
		if page=="map":radar(true)
		else:dialog()
	if g.msg_time>0:
		var y=h*.5+116 if page=="" else h*.5-345
		rect(w*.5-260,y,520,55,INK)
		label(w*.5-260,y+35,g.message,20,MINT,520)
func dialog():
	var x=size.x*.5-375
	var y=size.y*.5-277
	rect(x,y,750,554,Color("0a1d32fb"),28,Color("526b7e"))
	x+=30
	y+=23
	label(x,y+30,"SCM  /  CITY",26,MINT)
	button("",x+550,y-3,140,51,"Закрыть",Color("273a4e"),ICE,18)
	y+=74
	match page:
		"menu":
			label(x,y+27,"Одиночная игра",28)
			label(x,y+62,"Маршруты пройдены     Город  %d      Море  %d"%[g.laps[0],g.laps[1]],20,SOFT)
			button("jobs",x,y+100,337,68,"Задания",MINT,INK,23)
			button("sky",x+353,y+100,337,68,"Включить день" if g.evening else "Включить закат",Color("233c54"))
			button("map",x,y+182,337,64,"Карта",Color("233c54"))
			button("shop",x+353,y+182,337,64,"Транспорт",Color("233c54"))
			button("help",x,y+262,337,64,"Как играть",Color("233c54"))
			button("audio",x+353,y+262,337,64,"Включить звук" if g.muted else "Выключить звук",Color("233c54"))
			button("backup",x,y+355,337,62,"Перенос прогресса",Color("314d62"))
			button("",x+353,y+355,337,62,"Продолжить",Color("314d62"))
		"backup":
			label(x,y+29,"Перенос прогресса",26)
			label(x,y+71,"Код хранит деньги, транспорт, рекорды и точки заездов.",19,SOFT)
			label(x,y+103,"Скопируй его в заметки до удаления игры.",19,SOFT)
			button("copy",x,y+130,335,66,"Скопировать код",MINT,INK)
			button("paste",x+355,y+130,335,66,"Прочитать из буфера",Color("305169"))
			if not pending.is_empty():
				label(x,y+236,"В копии    %d E     ·     Транспорт    %d из 6"%[pending[0],pending[1].size()],20,WARM)
				label(x,y+269,"Текущий профиль заменится. Задание придётся начать заново.",18,ICE)
				button("restore",x,y+291,690,59,"Заменить профиль",Color("9d4146"))
			button("menu",x,y+367,690,58,"Назад",Color("31536a"))
		"jobs":
			label(x,y+20,"Задания",26)
			label(x+365,y+18,"Сбито дронов   %d"%g.kills,19,SOFT)
			for i in 3:
				var yy=y+40+100*i
				rect(x,yy,690,88,Color("19364f"))
				label(x+17,yy+36,g.JOBS[i],23)
				label(x+325,yy+36,"+ %d E"%g.PAY[i],19,WARM)
				var desc=["Доставь посылку через весь город","Сбей четыре отмеченных дрона","Найди три контейнера в море"][i]
				if g.records[i]>0:desc="Пройдено %d   ·   Рекорд %.1f с"%[g.completed[i],g.records[i]]
				if i==g.job:desc=g.TASKS[i][g.stage]
				label(x+17,yy+66,desc,17,SOFT)
				var word="Продолжить" if g.job==i else ("Сменить?" if confirm==i else "Начать")
				button("job"+str(i),x+475,yy+12,199,64,word,MINT if g.job==i else Color("305169"),INK if g.job==i else ICE)
			if g.mission():button("cancel",x,y+351,333,63,"Снять задание",Color("8b383b"))
			button("menu",x+355,y+351,335,63,"Меню",Color("31536a"))
		"shop":
			label(x+321,y-44,"%d E"%g.cash,23,WARM)
			button("land",x,y,335,58,"Автомобили",MINT if not tab else Color("20374c"),INK if not tab else ICE)
			button("sea",x+355,y,335,58,"Лодки и яхты",MINT if tab else Color("20374c"),INK if tab else ICE)
			for j in 3:
				var k=j+tab*3
				var yy=y+76+j*101
				rect(x,yy,690,89,Color("18334b"),16,MINT if g.display_car()==k else Color.TRANSPARENT)
				var tint=[Color("fa674c"),WARM,MINT,Color("ff8741"),Color("56cdf4"),ICE][k]
				rect(x+17,yy+17,6,54,tint,3)
				label(x+42,yy+39,g.TITLES[k],24)
				label(x+42,yy+67,"%d км/ч    ·    "%int(g.SPEED[k]*3.6)+["Город","Внедорожник","Спорт","Прогулочная","Скоростной","Круизная"][k],17,SOFT)
				var title="Выбрать" if g.own.has(k) else ("Купить за " if confirm==k else "")+str(g.COST[k])+" E"
				button("buy"+str(k),x+450,yy+12,223,65,title,Color("274862") if confirm!=k else WARM,ICE if confirm!=k else INK)
			label(x,y+417,"Для спуска на воду подойди к морю." if tab else "Купленный транспорт можно вызвать в любой точке города.",18,SOFT)
		"help":
			for i in 8:
				label(x,y+25+i*45,["Веди джойстик до края, чтобы бежать. Свайпом меняй обзор.","Зажми прицел для огня. Красная рамка отмечает цель.","За сбитый дрон получишь 700 E. Держи дистанцию.","Жёлтые метки ведут по маршруту. За круг получишь 4500 E.","Управляй рулём слева. Газ и тормоз находятся справа.","В гараже выбери транспорт. Покупку подтверди вторым тапом.","Подойди к морю. Для высадки вернись к набережной.","Одиночная игра сохраняется на телефоне каждые 3 секунды."][i],18,ICE)
			button("menu",x,y+367,690,58,"Назад",MINT,INK)
