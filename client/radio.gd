extends RefCounted

# Public station pages. Audio, login and media controls stay in the user's player.
const STATIONS=["Record","Deep","VIP House","EDM","Synthwave","Phonk","Trap","Russian Mix","90-е","Нафталин"]
const SLUG=["record","deep","vip","club","synth","phonk","trap","rus","sd90","naft"]
const TITLE=["Radio Record","Deep","VIP House","EDM","Synthwave","Phonk","Trap","Russian Mix","Супердискотека 90-х","Нафталин FM"]
const TINT=["5af4cb","4bd9ff","c397ff","ff8dbd","eea6ff","ff805c","fbbe61","87eccc","ffd070","d1e998"]
var g
var selected=0
var duck=false
func _init(game):
	g=game
	selected=clampi(g.settings.get_value("radio","station",0),0,SLUG.size()-1)
	duck=g.settings.get_value("radio","soft_engine",false)
func remember():
	if g.test:return
	g.settings.set_value("radio","station",selected)
	g.settings.set_value("radio","soft_engine",duck)
	g.settings.save("user://options.cfg")
func url():
	return "https://www.radiorecord.ru/station/"+SLUG[selected]
func pick(pt,size):
	var delta=pt-Vector2(size.x*.5-211,size.y*.5)
	var radius=minf(273.,size.y*.4)
	if delta.length()<=radius*.39 or delta.length()>radius+16:return
	selected=posmod(roundi((delta.angle()+PI/2)*SLUG.size()/TAU),SLUG.size())
func open():
	remember()
	g.save_game()
	if g.test:return
	if OS.shell_open(url())!=OK:
		DisplayServer.clipboard_set(url())
		g.note("Ссылка на станцию скопирована")
func draw(h):
	var w=h.size.x
	var height=h.size.y
	var center=Vector2(w*.5-211,height*.5)
	var r=minf(273.,height*.4)
	var color=Color(TINT[selected])
	h.draw_rect(Rect2(Vector2.ZERO,h.size),Color("030d1bdc"))
	h.draw_circle(center,r+9,Color("071526"))
	h.ring(center,r+9,Color("96c1d343"),1.5)
	var angle=TAU/STATIONS.size()
	for i in STATIONS.size():
		var mid=-PI/2+i*angle
		var active=i==selected
		var tone=Color(TINT[i])
		var outer=r+(5 if active else 0)
		var arc=PackedVector2Array()
		for j in 17:arc.append(center+Vector2.RIGHT.rotated(mid+angle*(j/16.-.5)*.972)*outer)
		for j in range(16,-1,-1):arc.append(center+Vector2.RIGHT.rotated(mid+angle*(j/16.-.5)*.972)*r*.41)
		h.draw_colored_polygon(arc,tone if active else Color("1b3045"))
		h.draw_arc(center,outer-4,mid-angle*.458,mid+angle*.458,22,tone,4,true)
		var p=center+Vector2.RIGHT.rotated(mid)*r*.731
		h.label(p.x-67,p.y+6,STATIONS[i],18,h.INK if active else h.ICE,134)
	h.ring(center,r*.376,color,2)
	h.label(center.x-84,center.y-41,"RADIO",18,color,168)
	h.label(center.x-90,center.y-7,"RECORD",29,h.ICE,180)
	for i in range(-9,10):
		var length=6.+absf(sin(i*1.32+selected*.81))*12.
		h.draw_line(center+Vector2(i*6,28-length),center+Vector2(i*6,28+length),color,3.,true)
	h.label(center.x-60,center.y+70,"%02d / 10"%(selected+1),15,h.SOFT,120)
	var x=w*.5+128
	var y=height*.5-252
	h.rect(x,y,404,504,Color("0c1d32fb"),25,Color("42546d"))
	h.label(x+27,y+49,"СТАНЦИИ   /   RADIO RECORD",19,color)
	h.label(x+27,y+110,TITLE[selected],29,h.ICE)
	h.label(x+27,y+161,"Откроется официальный плеер.",19,h.SOFT)
	h.label(x+27,y+191,"Нужен интернет. Нажми Play,",19,h.SOFT)
	h.label(x+27,y+221,"затем вернись в игру.",19,h.SOFT)
	h.button("listen",x+25,y+249,354,68,"Открыть эфир  ↗",color,h.INK,23)
	h.button("duck",x+25,y+333,354,61,"Мотор тише  •  "+("да" if duck else "нет"),Color("20394f"),h.ICE)
	h.button("",x+25,y+415,354,61,"К игре",h.INK,h.ICE)
