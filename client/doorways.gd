extends RefCounted

var TOP=24.
const TRAVEL=5.8
const WOOD=Color("805038")
const FRAME=Color("202e3c")
const GOLD=Color("e1b671")
var g
var leaves=[]
var opening=-1
var target=-1
var fraction=0.
var ticket=-1
var cabin
var elevation=0.
var phase=0.
var direction=0
var lift_inside=false

func _init(game):
	g=game
	TOP=(g.floor_no-1)*4.
	var a=g.art
	for i in g.HOMES.size():
		var p=g.ground(g.room_center(i),.28)
		var z=11. if i==0 else 7.
		var holder=Node3D.new()
		holder.name="Entry_%02d"%i
		g.add_child(holder)
		holder.position=p+Vector3.BACK*z
		for side in [-1,1]:
			a.box(Vector3(side*1.14,1.36,0),Vector3(.12,2.72,.24),FRAME)
			a.box(Vector3(side*1.13,1.32,.132),Vector3(.033,2.59,.02),GOLD)
		a.box(Vector3(0,2.71,0),Vector3(2.4,.15,.25),FRAME)
		a.box(Vector3(0,2.593,0),Vector3(2.1,.04,.16),GOLD)
		a.box(Vector3(0,-.076,0),Vector3(2.56,.14,.67),FRAME)
		if i>=6:
			a.box(Vector3(0,-.132,8.52),Vector3(3.12,.19,4.7),Color("ccc3ad"))
			for j in 9:a.box(Vector3(0,-.03,6.65+.46*j),Vector3(3.09,.025,.38),Color("b89c82"))
		a.part(holder).visibility_range_end=150
		var pair=[]
		for side in [-1,1]:
			a.box(Vector3.ZERO,Vector3(1.075,2.59,.104),FRAME)
			for k in 8:
				a.box(Vector3(.059*side,.138+k*.281-1.11,0),Vector3(.856,.266,.118),WOOD.lightened(.045*(k%3)) if i else Color("506072"))
			for face in [-1,1]:
				for y in [-.29,.29]:a.box(Vector3(-side*.374,y,face*.107),Vector3(.046,.036,.105),GOLD)
				a.tube(Vector3(-side*.374,0,face*.156),.022,.64,GOLD,Basis.IDENTITY,8)
			var panel=a.part(holder,Vector3(.54*side,1.29,0))
			panel.visibility_range_end=110
			pair.append(panel)
		leaves.append(pair)
		if i==0:
			cabin=Node3D.new()
			g.add_child(cabin)
			cabin.name="GlassLift"
			cabin.position=p+Vector3.BACK*9.
			for s in [-1,1]:
				a.box(Vector3(s*1.49,TOP*.5,0),Vector3(.12,TOP+5.,.13),FRAME)
				for dz in [-2.,2.]:a.box(Vector3(s*1.45,TOP*.5+1.5,dz),Vector3(.14,TOP+3.,.14),FRAME)
			a.part(g,p+Vector3.BACK*9.)
			for y in [-.087,3.52]:a.box(Vector3(0,y,0),Vector3(2.93,.18,4.),FRAME)
			for s in [-1,1]:
				a.box(Vector3(s*1.4,1.03,0),Vector3(.068,.065,3.95),GOLD)
				a.box(Vector3(s*1.37,3.39,0),Vector3(.042,.052,3.78),Color("fff1c7"))
			a.part(cabin)
			for s in [-1,1]:a.box(Vector3(s*1.46,1.72,0),Vector3(.018,3.48,4.),Color.WHITE)
			a.part(cabin).material_override=g.ridge.glass
			a.signboard(p+Vector3(0,3.23,11.1),"ЗЕНИТ   •   %02d"%g.floor_no,GOLD,0.,null,.0049)

func nearby(p):
	if g.online or g.v>=0 or (g.inside and g.house<0):return -1
	if g.house>=0:return g.house
	for i in g.PLOTS.size():
		if absf(p.x-g.PLOTS[i])>3.:continue
		var z=p.y-g.room_center(i).y
		if z>=6.3 and z<19.:return i
	return -1

func offset(i):
	return g.pos-g.room_center(i)
func at_door(i):
	if i<0:return false
	var q=offset(i)
	return absf(q.x)<1.86 and absf(q.y-(11. if i==0 else 7.))<2.8
func path(i,p):
	var q=p-g.room_center(i)
	var x=absf(q.x)
	var z=q.y
	if i==0 and g.house==0 and not lift_inside and (z<=6.34 or q.x>2.):return g.studio.path(q)
	if g.house==i and z<=6.34:return g.room_ok(p,i)
	if i==0:
		if lift_inside:
			return x<1.12 and z>=7.48 and z<=10.55
		if g.house==0 and z>6.34:return elevation>=TOP and x<1.05 and z<=10.51
		if g.house<0 and z<=11.41:return x<1.02 and opening==0 and fraction>.92 and elevation<.01 and z>=7.48
	if z>=7.46:return x<(1.29 if z<15. else 1.53)
	if i not in g.properties or opening!=i or fraction<.92:return false
	if z>6.34:return x<.94
	return g.room_ok(p,i)

func lounge(i,q):
	if i!=g.house or not g.ridge.screens.has(i):return ""
	if i==27 and height()>.4:return ""
	if q.y< -2.35:
		if absf(q.x)<2.57:return "Выключить ТВ" if g.ridge.screens[i].visible else "Включить ТВ"
		if absf(q.x)>g.WIDTH[i]-5.28:return "Спать до утра"
	return ""
func use():
	var i=nearby(g.pos)
	if i<0 or direction!=0:return
	var q=offset(i)
	var action=lounge(i,q)
	if action!="":
		if action=="Спать до утра":
			g.weather.rest()
			g.hp=100
			g.note("Утро  •  08:00")
		else:g.ridge.screens[i].visible=not g.ridge.screens[i].visible
		g.fx.hit("lock",.23,1.12)
		g.save_game()
		return
	if i==0 and q.y>7.1 and q.y<10.58 and absf(q.x)<1.1:
		direction=-1 if g.house==0 else 1
		target=-1
		lift_inside=true
		phase=0.
		g.speed=0.
		return
	if i==0 and g.house==0:
		g.studio.use(q)
		return
	if not at_door(i):return
	if i not in g.properties:
		if g.cash<g.VALUES[i]:g.note("Не хватает %d E"%(g.VALUES[i]-g.cash));return
		if ticket!=i:ticket=i;return
		ticket=-1
		g.cash-=g.VALUES[i]
		g.properties.append(i)
		g.residence=i
		g.note("Ключи получены • "+g.HOMES[i])
		g.save_game()
		return
	if target==i:
		if i==0 and q.y<11.:return
		if absf(q.y-(11. if i==0 else 7.))>.56:target=-1
	else:target=i
	g.fx.hit("lock",.43,1.1)

func restore():
	ticket=-1
	direction=0
	lift_inside=false
	target=-1
	if g.house>=0 and g.house not in g.properties:
		g.pos=g.entrance(g.house)
		g.house=-1
		g.inside=false
	if g.house>=0 and not g.room_ok(g.pos,g.house):
		var q=offset(g.house)
		if q.y>6.3 and absf(q.x)<1.08 and q.y<10.52:
			if g.house!=0:target=g.house
		else:g.pos=g.room_center(g.house)
	elevation=TOP if g.house==0 else 0.
	cabin.position.y=.28+elevation
	if g.house<0:
		var i=nearby(g.pos)
		if at_door(i) and i in g.properties:target=i
	set_open(target,1. if target>=0 else 0.)

func set_open(i,t):
	if opening>=0 and i!=opening:
		for j in 2:leaves[opening][j].position.x=(2*j-1)*.54
	opening=i
	fraction=t
	if i>=0:
		for j in 2:leaves[i][j].position.x=(2*j-1)*(.54+1.07*smoothstep(0.,1.,t))

func tick(dt):
	if g.house==0:g.studio.tick(dt)
	var i=nearby(g.pos)
	if i!=ticket or not at_door(i):ticket=-1
	if i!=target or (i>=0 and not at_door(i)):target=-1
	if i==0 and g.house<0 and not lift_inside and offset(i).y<11.38:target=0
	if target>=0 and opening!=target:set_open(target,0.)
	if opening>=0:
		var f=move_toward(fraction,1. if target==opening else 0.,dt*1.94)
		set_open(-1 if f<=0. and target<0 else opening,f)
	if lift_inside and i!=0:restore()
	if lift_inside:
		if fraction>0.:return true
		phase=minf(1.,phase+dt/TRAVEL)
		elevation=TOP*smoothstep(0.,1.,phase if direction==1 else 1.-phase)
		cabin.position.y=.28+elevation
		if phase>=1.:
			g.house=0 if direction>0 else -1
			g.inside=direction>0
			target=0 if direction<0 else -1
			lift_inside=false
			direction=0
			g.save_game()
		return true
	if g.house!=0 and elevation>0.:elevation=0.;cabin.position.y=.28
	return false

func crossing():
	var i=nearby(g.pos)
	if i<=0 or i not in g.properties:return
	var z=offset(i).y
	if (g.house<0 and z<7.) or (g.house==i and z>=7.):
		g.inside=z<7.
		g.house=i if g.inside else -1
		g.aiming=false
		g.save_game()

func height():
	if g.house==27:return preload("res://panorama.gd").rise(offset(27))
	return elevation if g.house==0 or lift_inside else 0.

func ui(h):
	var i=nearby(g.pos)
	if i<0:return
	var w=h.size.x
	var y=h.size.y-157
	var q=offset(i)
	var text=""
	var c=h.MINT
	if g.house==0 and not lift_inside and (q.y<=7.1 or absf(q.x)>1.1):
		g.studio.ui(h,q)
		return
	if lounge(i,q)!="":text=lounge(i,q)
	elif lift_inside:text="Этаж   %d  /  %d"%[roundi(1.+elevation/4.),g.floor_no]
	elif i==0 and q.y>7.1 and q.y<10.58:text="Лифт  ↓  На улицу" if g.house==0 else "Лифт  ↑  Этаж %d"%g.floor_no
	elif at_door(i) and not (i==0 and g.house==0):
		if i==0 and target==0 and q.y<11.46:text="Пройди в лифт"
		elif i not in g.properties:
			c=h.WARM
			text=("Подтвердить  ·  " if ticket==i else "Купить  ·  ") + str(g.VALUES[i])+" E"
		elif target==i:text="Закрыть дверь" if absf(q.y-(11. if i==0 else 7.))>.56 else ""
		else:text="Открыть дверь"
	elif g.house<0:text="К двери   ·   %d м"%ceili(q.y-(11. if i==0 else 7.))
	if text!="":
		h.rect(w*.5-170,y-42,340,43,h.INK,14)
		h.label(w*.5-170,y-13,g.HOMES[i],19,h.ICE,340)
		if lift_inside or text.begins_with("К двери") or text=="Пройди в лифт":
			h.rect(w*.5-170,y,340,60,h.INK,16)
			h.label(w*.5-170,y+38,text,22,c,340)
		else:h.button("door",w*.5-170,y,340,64,text,c,h.INK,20)
