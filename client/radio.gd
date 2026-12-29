extends RefCounted

# Station names from the user's playlist. Only load its text after an explicit request.
const CATALOG="https://gist.githubusercontent.com/Zoobdude/9777dd47310c55a9606a1ead8e0151f3/raw/f959412b7a70e31609108f40adc39074a7dd8b08/radioRecordLinks.txt"
const SOURCE="https://radiorecord.hostingradio.ru/"
const STATIONS=["Record","Deep","VIP House","EDM","Synthwave","Phonk","Trap","Russian Mix","Супердискотека 90-х","Нафталин FM","Tiesto","David Guetta","Armin van Buuren","Russian Hits","Chill-Out","Megamix","Remix","Рекорд 00-х","Big Hits","Маятник Фуко","Chill House","Trancemission","Record 80-х","Rock","Russian Gold","Pirate Station","Innocence","Party 24/7","Record Gold","Summer Dance","На Хайпе","Руки Вверх!","Rap Hits","Rap Classics","Trance Classics","Bass House","Organic","Black Rap","Summer Lounge","D'n'B Classics","10's Dance","Lo-Fi","Workout","Neurofunk","Breaks","Tropical","Tech House","Liquid Funk","Dubstep","House Hits","GOA/PSY","Trancehouse","Ambient","TOP 100 EDM","Dream Dance","Techno","Live DJ-sets","70's Dance","Technopop","Minimal/Tech","Dream Pop","House Classics","Uplifting","Eurodance","60's Dance","Future Rave","Future House","UK Garage","Reggae","Disco/Funk","Dancecore","Hard Bass","Electro","Old School","Progressive","EDM Classics","Hardstyle","Darkside","Latina Dance","Tecktonik","Future Bass","Гоп FM","Midtempo","Jungle","Hypnotic","Rave FM","Moombahton","2-step","Медляк FM","Веснушка FM","Groove/Tribal","Гастарбайтер FM","Симфония FM","Complextro","Christmas Chill","Christmas","Русская Зима"]
const TINT=["5af4cb","4bd9ff","c397ff","ff8dbd","eea6ff","ff805c","fbbe61","87eccc","ffd070","d1e998"]
var g
var selected=0
var master=1.
var duck=false
var level=60
var tuner
var current=-1
var sources={}
var pending
var message=""
var state=0
var poll=0.
var paused=false
func _init(game):
	g=game
	selected=clampi(g.settings.get_value("radio","station",0),0,STATIONS.size()-1)
	duck=g.settings.get_value("radio","soft_engine",false)
	level=clampi(g.settings.get_value("radio","volume",60),0,100)
	if OS.get_name()=="Android":
		tuner=JavaClassWrapper.wrap("com.amen.scmcity.CityTuner")
		if tuner!=null and tuner.status()==0:print("TUNER_READY")
	if FileAccess.file_exists("user://stations.txt"):
		sources=parse_list(FileAccess.get_file_as_string("user://stations.txt"))
func parse_list(data):
	var out={}
	var title=""
	for row in data.split("\n",false):
		var s=row.strip_edges()
		if s.is_empty() or s.begins_with("#"):continue
		if s.begins_with(SOURCE):
			var file=s.trim_prefix(SOURCE)
			if title in STATIONS and file.ends_with(".aacp") and ("x"+file.get_basename().replace("-","_")).is_valid_identifier():
				out[title]=s
		title=s
	return out
func remember():
	if g.test:return
	g.settings.set_value("radio","station",selected)
	g.settings.set_value("radio","soft_engine",duck)
	g.settings.set_value("radio","volume",level)
	g.settings.save("user://options.cfg")
func stop():
	if pending:
		pending.cancel_request()
		pending.queue_free()
		pending=null
	if tuner and current>=0:tuner.silence()
	current=-1
	state=0
	paused=false
	message=""
func disconnect_audio():
	var was_on=current>=0
	stop()
	paused=was_on
func reconnect_audio():
	if paused and g.v>=0:
		paused=false
		listen()
func volume(step):
	level=clampi(level+step,0,100)
	if tuner:tuner.volume(0 if g.muted else roundi(level*master))
	remember()
func listen():
	stop()
	remember()
	if g.test or tuner==null:
		message="Плеер доступен на Android"
		return
	if g.muted:
		message="Включи звук в меню игры"
		return
	current=selected
	state=1
	if sources.has(STATIONS[current]):
		tune()
		return
	pending=HTTPRequest.new()
	g.add_child(pending)
	pending.timeout=12
	pending.body_size_limit=65536
	pending.max_redirects=2
	pending.request_completed.connect(loaded.bind(pending))
	if pending.request(CATALOG)!=OK:
		stop()
		message="Список недоступен"
func loaded(result,code,_headers,data,req):
	if pending!=req:return
	pending.queue_free()
	pending=null
	if result==HTTPRequest.RESULT_SUCCESS and code==200:
		var contents=data.get_string_from_utf8()
		var items=parse_list(contents)
		if items.has(STATIONS[current]):
			sources=items
			var cache=FileAccess.open("user://stations.txt",FileAccess.WRITE)
			if cache:cache.store_string(contents)
			tune()
			return
	stop()
	message="Не удалось загрузить список"
func tune():
	tuner.volume(roundi(level*master))
	tuner.tune(sources[STATIONS[current]])
func tick(dt):
	if current<0 or pending or paused:return
	poll-=dt
	if poll>0:return
	poll=.25
	state=tuner.status()
	if state==3 or state==0:
		stop()
		message="Эфир недоступен • Повтори"
func change_page(by):
	selected=10*posmod(floori(selected/10.)+by,ceili(STATIONS.size()/10.))
	message=""
	remember()
func short_name(idx):
	if idx==8:return "90-е"
	if idx==9:return "Нафталин"
	var title=STATIONS[idx]
	return title.left(10)+"…" if title.length()>11 else title
func pick(pt,size):
	var delta=pt-Vector2(size.x*.5-211,size.y*.5)
	var radius=minf(273.,size.y*.4)
	if delta.length()<=radius*.39 or delta.length()>radius+16:return
	var first=10*floori(selected/10.)
	var count=mini(10,STATIONS.size()-first)
	selected=first+posmod(roundi((delta.angle()+PI/2)*count/TAU),count)
	message=""
func draw(h):
	var w=h.size.x
	var height=h.size.y
	var center=Vector2(w*.5-211,height*.5)
	var r=minf(273.,height*.4)
	var color=Color(TINT[selected%10])
	var first=10*floori(selected/10.)
	var count=mini(10,STATIONS.size()-first)
	h.draw_rect(Rect2(Vector2.ZERO,h.size),Color("030d1bdc"))
	h.draw_circle(center,r+9,Color("071526"))
	h.ring(center,r+9,Color("96c1d343"),1.5)
	var angle=TAU/count
	for i in count:
		var mid=-PI/2+i*angle
		var active=i+first==selected
		var tone=Color(TINT[i])
		var outer=r+(5 if active else 0)
		var arc=PackedVector2Array()
		for j in 17:arc.append(center+Vector2.RIGHT.rotated(mid+angle*(j/16.-.5)*.972)*outer)
		for j in range(16,-1,-1):arc.append(center+Vector2.RIGHT.rotated(mid+angle*(j/16.-.5)*.972)*r*.41)
		h.draw_colored_polygon(arc,tone if active else Color("1b3045"))
		h.draw_arc(center,outer-4,mid-angle*.458,mid+angle*.458,22,tone,4,true)
		var p=center+Vector2.RIGHT.rotated(mid)*r*.731
		h.label(p.x-67,p.y+6,short_name(first+i),18,h.INK if active else h.ICE,134)
		if current==first+i:h.draw_circle(center+Vector2.RIGHT.rotated(mid)*r*.495,5,h.INK if active else h.MINT)
	h.ring(center,r*.376,color,2)
	h.label(center.x-84,center.y-41,"RADIO",18,color,168)
	h.label(center.x-90,center.y-7,"RECORD",29,h.ICE,180)
	for i in range(-9,10):
		var length=6.+absf(sin(i*1.32+selected*.81+(Time.get_ticks_msec()*.008 if state==2 else 0.)))*12.
		h.draw_line(center+Vector2(i*6,28-length),center+Vector2(i*6,28+length),color,3.,true)
	h.label(center.x-60,center.y+70,"%02d / %d"%[selected+1,STATIONS.size()],15,h.SOFT,120)
	var x=w*.5+128
	var y=height*.5-291
	h.rect(x,y,404,582,Color("0c1d32fb"),25,Color("42546d"))
	x+=24
	h.label(x,y+43,"RADIO RECORD   /   AAC 96",18,color)
	h.label(x,y+91,STATIONS[selected],28,h.ICE)
	var line="Для эфира нужен интернет"
	if not message.is_empty():line=message
	elif current>=0:line=("В эфире  •  " if state==2 else "Подключение  •  ")+short_name(current)
	h.label(x,y+128,line,19,h.MINT if state==2 else h.SOFT)
	h.button("listen",x,y+151,232,64,"Слушать" if current<0 else ("К игре" if current==selected else "Переключить"),color,h.INK,21)
	h.button("stopradio",x+244,y+151,112,64,"Стоп",Color("283c50"),h.ICE)
	h.button("quieter",x,y+232,72,61,"−",h.INK,h.ICE,29)
	h.label(x+78,y+257,"Громкость  %d%%"%level,17,h.ICE,200)
	h.rect(x+90,y+273,176,7,Color("34455a"),4)
	if level>0:h.rect(x+90,y+273,176*level/100.,7,color,4)
	h.button("louder",x+284,y+232,72,61,"+",h.INK,h.ICE,26)
	h.button("duck",x,y+310,356,61,"Мотор тише  •  "+("да" if duck else "нет"),Color("20394f"),h.ICE)
	h.button("radio_prev",x,y+388,76,61,"‹",h.INK,h.ICE,30)
	h.label(x+78,y+426,"Станции  %d–%d"%[first+1,first+count],18,h.ICE,200)
	h.button("radio_next",x+280,y+388,76,61,"›",h.INK,h.ICE,30)
	h.button("",x,y+475,356,72,"К игре",h.INK,h.ICE)
