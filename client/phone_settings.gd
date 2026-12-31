extends RefCounted

const INK=Color("091623")
const ROW=Color("172f42")
const TXT=Color("f1f8ff")
const SUB=Color("a3bacc")
const MINT=Color("65f2cd")
const ORANGE=Color("ffc575")
const SECTIONS=["sound","graphics","steering","climate","backup","credits"]
const TITLES=["Звук","Графика и экран","Управление","Погода и сезон","Перенос прогресса","Моды и авторы"]
var current=-1
var tracks={}
var copy=[]
var message=""

func draw(h,p):
	var g=p.g
	var a=p.app
	var cfg=g.controls
	var world=g.flight.world
	var weather=g.weather
	h.label(24,36,"%02d:%02d"%[int(weather.hour),int(weather.hour*60)%60],17,TXT)
	h.rect(154,12,102,25,Color("020408"),15)
	h.label(298,35,"SCM  5G",16,SUB)
	tracks.clear()
	var i=SECTIONS.find(a)
	var title=TITLES[i] if i>=0 else ("Недавние" if a=="recent" else "Настройки")
	h.label(22,99,title,29,TXT)
	if a=="settings":
		for j in 6:
			var y=125+j*76
			h.button(SECTIONS[j],18,y,374,67,"",ROW)
			h.rect(30,y+14,39,39,[Color("168c83"),Color("516dd3"),Color("b56d44"),Color("297fa1"),Color("9057b4"),Color("446479")][j],12)
			h.label(30,y+41,["♫","◈","✥","☀","↺","i"][j],22,TXT,39)
			h.label(84,y+42,TITLES[j],21,TXT)
			h.label(353,y+42,"›",27,SUB)
	elif a=="recent":
		if p.recent.is_empty():h.label(0,322,"Пока ничего не открыто",20,SUB,410)
		for j in p.recent.size():
			var key=p.recent[j]
			var y=124+74*j
			var data=p.describe(key)
			h.button(key,18,y,374,66,"",ROW)
			h.rect(31,y+12,42,42,Color(data[1]),13)
			h.label(31,y+41,data[0].left(1),22,TXT,42)
			h.label(89,y+41,data[0],22,TXT)
			h.label(350,y+43,"›",27,MINT)
	elif a=="sound":
		for j in 5:slider(h,g,[0,1,2,6,7][j],120+83*j)
		h.button("audio",22,537,366,51,"Включить звук" if g.muted else "Отключить звук",ROW,MINT,20)
	elif a=="steering":
		h.label(22,154,"Управление транспортом",19,SUB)
		for j in 3:option(h,"scheme"+str(j),22,178+73*j,366,62,["Руль","Стрелки","Джойстик"][j],cfg.value[4]==j)
		slider(h,g,5,400)
		slider(h,g,9,495)
	elif a=="graphics":
		h.label(22,155,"Качество графики",19,SUB)
		if FileAccess.file_exists(g.portrait.wardrobe.SCREENS):
			h.button("paper",214,113,176,53,["Без обоев","Волна","Призма","Капли"][g.settings.get_value("phone","paper",1)]+"   ›",ROW,MINT,18)
		for j in 3:option(h,"quality"+str(j),22,174+72*j,366,62,["Низкая   ·   30 FPS","Средняя   ·   45 FPS","Высокая   ·   60 FPS"][j],cfg.value[3]==j)
		h.label(22,425,"Ориентация экрана",19,SUB)
		option(h,"landscape",22,445,366,60,"Горизонтально",not g.free_rotation)
		option(h,"portrait",22,516,366,60,"Автоповорот",g.free_rotation)
	elif a=="climate":
		h.rect(20,119,370,208,ROW,24)
		h.label(43,160,"SCM CITY   /   ДЕНЬ %d"%weather.day,17,MINT)
		h.label(40,224,"%02d:%02d"%[int(weather.hour),int(weather.hour*60)%60],52,TXT)
		h.label(211,216,weather.NAMES[weather.current],24,TXT,162)
		h.label(42,265,world.SEASONS[world.season]+"    ·    "+("Прилив" if cos(weather.clock*TAU/weather.TIDAL_PERIOD)>0 else "Отлив"),21,TXT)
		h.label(42,302,"Рассвет в 06:00   ·   Закат в 18:00",17,SUB)
		slider(h,g,8,351)
		h.button("bolts",20,454,370,65,"Вспышки молний   ·   "+("Вкл" if weather.flashes else "Выкл"),ROW,TXT)
		h.label(0,566,"Погода меняется сама",17,SUB,410)
	elif a=="backup":
		h.label(22,151,"Код сохранения SCM City",19,SUB)
		h.button("copy",20,180,370,66,"Скопировать код",ROW,TXT)
		h.button("paste",20,259,370,66,"Прочитать из буфера",ROW,TXT)
		h.label(21,364,message,18,MINT)
		if copy:
			h.label(22,416,"%d E    ·    Транспорт   %d"%[copy[0],copy[1].size()],20,TXT)
			h.label(22,456,"Текущий профиль будет заменён.",17,ORANGE)
			h.button("restore",20,501,370,65,"Заменить профиль",Color("9d4146"),TXT)
	elif a=="credits":
		var book=g.depot.credits
		var item=book.BOOK[book.index]
		var y=137
		for j in 5:
			var line=""
			var size=20 if j==0 else 16
			for word in item[j].split(" "):
				if h.fonts.get_string_size(line+" "+word,HORIZONTAL_ALIGNMENT_LEFT,-1,size).x>367 and line:
					h.label(21,y,line,size,MINT if j==0 else TXT)
					y+=23
					line=""
				line+=((" " if line else "")+word)
			h.label(21,y,line,size,MINT if j==0 else TXT)
			y+=34
		var links=item[5]
		for j in links.size():
			var width=376./links.size()
			h.button("refUrl"+str(j),19+j*width,448,width-6,55,links[j][0]+" ↗",ROW,MINT,15)
		h.button("refPrev",19,518,115,60,"‹",ROW,TXT,28)
		h.label(140,556,"%d / %d"%[book.index+1,book.BOOK.size()],18,SUB,130)
		h.button("refNext",276,518,115,60,"›",ROW,TXT,28)

func option(h,key,x,y,w,height,title,selected):
	h.button(key,x,y,w,height,title,MINT if selected else ROW,INK if selected else TXT,18 if w<144 else 21)

func slider(h,g,i,y):
	var c=g.controls
	var value=c.opacity if i==9 else g.weather.volume if i==8 else c.value[i]
	h.label(24,y+23,"Видимость кнопок" if i==9 else "Море и погода" if i==8 else c.NAMES[i],20,TXT)
	h.label(294,y+23,str(value)+"%",19,MINT,100)
	var cx=32+346*float(value)/100.
	h.rect(32,y+48,346,8,Color("334f63"),4)
	if value>0:h.rect(32,y+48,cx-32,8,MINT,4)
	h.draw_circle(Vector2(cx,y+52),12,TXT,true,-1.,true)
	tracks[i]=Rect2(16,y+25,378,54)

func begin(p,pt):
	current=-1
	if p.app not in ["sound","climate","steering"]:return
	for i in tracks:
		if tracks[i].has_point(pt):
			current=i
			change(p,pt.x)
			return
func change(p,x):
	if current<0:return
	var value=clampi(roundi((x-32.)/346.*100.),10 if current in [5,9] else 0,100)
	if current==9:p.g.controls.opacity=value
	elif current==8:p.g.weather.volume=value
	else:p.g.controls.value[current]=value
	p.refresh()
func finish(p):
	if current<0:return
	var g=p.g
	if current==9:g.settings.set_value("controls","opacity",g.controls.opacity)
	elif current==8:g.settings.set_value("sea","volume",g.weather.volume)
	else:
		g.settings.set_value("controls","v"+str(current),g.controls.value[current])
		g.controls.apply()
	g.settings.save("user://options.cfg")
	current=-1
func command(p,key):
	var g=p.g
	if key.begins_with("scheme") or key.begins_with("quality"):
		var i=4 if key.begins_with("scheme") else 3
		g.controls.change(i,int(key.right(1))-g.controls.value[i])
	elif key in ["landscape","portrait"]:
		if g.free_rotation!=(key=="portrait"):g.hud.trigger("orientation")
	elif key=="paper":
		g.settings.set_value("phone","paper",(g.settings.get_value("phone","paper",1)+1)%4)
		g.settings.save("user://options.cfg")
	elif key=="audio":g.hud.trigger("audio")
	elif key=="bolts":g.weather.command(key)
	elif key.begins_with("ref"):g.depot.credits.command(g.hud,key)
	elif key=="copy":
		copy=[]
		DisplayServer.clipboard_set(g.profile_code())
		message="Код скопирован"
	elif key=="paste":
		copy=g.read_profile(DisplayServer.clipboard_get().strip_edges())
		message="Код прочитан" if copy else "В буфере нет кода SCM City"
	elif key=="restore" and copy:
		var data=copy
		copy=[]
		g.hud.panel("")
		g.load_profile(data)
	else:return false
	return true
