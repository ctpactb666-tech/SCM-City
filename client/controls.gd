extends RefCounted
var g
var value=[90,65,75,1,2,65,75,80]
var opacity=23
var angle=0.
var previous=Vector2.ZERO
var radial=false
const NAMES=["Общий звук","Двигатели машин","Моторы лодок","Графика","Управление","Чувствительность","Полёт","Шаги и эффекты"]
func _init(game):
	g=game
	opacity=clampi(g.settings.get_value("controls","opacity",23),10,100)
	for i in value.size():value[i]=clampi(g.settings.get_value("controls","v"+str(i),value[i]),0,2 if i in [3,4] else 100)
	for name in ["Marine","Flight","Foley"]:
		if AudioServer.get_bus_index(name)<0:
			AudioServer.add_bus()
			AudioServer.set_bus_name(AudioServer.bus_count-1,name)
	g.engine.bus="Marine"
	apply()
func apply():
	for name in ["Master","Drive0","Drive1","Drive2","Marine","Flight","Foley"]:
		var i={"Master":0,"Marine":2,"Flight":6,"Foley":7}.get(name,1)
		AudioServer.set_bus_volume_db(AudioServer.get_bus_index(name),linear_to_db(maxf(.00001,value[i]*.01)))
	g.radio.master=value[0]*.01
	if g.radio.tuner:g.radio.tuner.volume(0 if g.muted else roundi(g.radio.level*g.radio.master))
	var q=value[3]
	g.cam.far=[1000.,1550.,2180.][q]
	g.get_viewport().scaling_3d_scale=[.57,.79,1.][q]
	# Restrict multisampling to the opt-in full-resolution profile.
	g.get_viewport().msaa_3d=Viewport.MSAA_2X if q==2 else Viewport.MSAA_DISABLED
	g.art.orchard.quality(q)
	g.art.spruce.quality(q)
	g.art.grove.detail(q)
	g.art.urban.fronts.quality(q)
	g.flight.world.snow.set_shader_parameter("reduced",q==0)
	g.art.sun.shadow_enabled=q!=0
	g.art.env.sky.sky_material.set_shader_parameter("reduced",q==0)
	g.art.sun.directional_shadow_max_distance=[25.,48.,95.][q]
	Engine.max_fps=[30,45,60][q]
func change(i,d):
	if i in [3,4]:value[i]=posmod(value[i]+d,3)
	else:value[i]=clampi(value[i]+d*5,10 if i==5 else 0,100)
	g.settings.set_value("controls","v"+str(i),value[i])
	g.settings.save("user://options.cfg")
	apply()
func menu(h,x,y):
	for i in value.size():
		var row=y+i*46.
		h.label(x,row+32,NAMES[i],20,h.ICE)
		h.button("cfg-"+str(i),x+285,row,72,43,"−")
		h.button("cfg+"+str(i),x+612,row,72,43,"+")
		var title=str(value[i])+"%"
		if i==3:title=["Низкая","Средняя","Высокая"][value[i]]
		if i==4:title=["Руль","Стрелки","Джойстик"][value[i]]
		h.label(x+357,row+30,title,19,h.MINT,255)
		if i not in [3,4]:
			h.rect(x+380,row+37,208,4,h.INK,2)
			if value[i]>0:h.rect(x+380,row+37,2.08*value[i],4,h.MINT,2)
	h.button("menu",x,y+372,158,58,"Назад")
	h.button("credits",x+171,y+372,262,58,"Моды и авторы",Color("295268"),h.MINT)
	h.button("audio",x+446,y+372,244,58,"Включить звук" if g.muted else "Выключить звук")
func steer(pt,start):
	var gain=.46+value[5]*.012
	if value[4]==1:return signf(pt.x-29.)
	if start:
		previous=pt
		radial=pt.length()>54.
		angle=g.rudder
	elif radial and pt.length()>25. and previous.length()>25.:
		angle+=previous.angle_to(pt)*gain*.72
	elif not radial:angle+=(pt.x-previous.x)*gain/107.
	previous=pt
	angle=clampf(angle,-1.,1.)
	return signf(angle)*smoothstep(.028,1.,absf(angle))
func draw(h,p):
	if value[4]==1:
		for s in [-1,1]:
			var q=p+Vector2(29+s*82,0)
			h.rect(q.x-75,q.y-66,150,132,h.MINT if s*h.joy.x>0 else h.INK,24)
			h.draw_polyline(PackedVector2Array([q+Vector2(-16*s,-30),q+Vector2(16*s,0),q+Vector2(-16*s,30)]),h.ICE,10,true)
		return
	h.draw_circle(p,119.,Color("09182e87"))
	var rot=g.rudder*1.52
	h.ring(p,102.,Color("7e96a9"),26.)
	h.ring(p,102.,Color("121f2b"),21.)
	h.ring(p,94.,Color("556572"),2.)
	for a in [-.11,PI+.11,PI*.5]:
		var spoke=Vector2.RIGHT.rotated(a+rot)
		h.draw_line(p,p+spoke*98,Color("abb6bf"),23,true)
		h.draw_line(p,p+spoke*96,Color("233748"),16,true)
	h.draw_circle(p,43,Color("111e2a"))
	h.ring(p,41.,Color("8193a6"),2.)
	h.label(p.x-40,p.y+6,"SCM",17,h.ICE,80)
	h.draw_arc(p,102,rot-1.67,rot-1.47,12,h.WARM,19,true)


# Only the drawing shrinks. HUD input still uses the original multi-touch zones.
func disc(h,p,radius,held=false):
	var alpha=clampf(float(opacity)*.01+(.27 if held else 0.),.1,.94)
	var stroke=Color("f7ffff",minf(.95,alpha*1.35+.09))
	h.draw_circle(p,radius,Color("071526",alpha),true,-1.,true)
	h.ring(p,radius,stroke,1.8)
	return stroke
func car_stick(h,p):
	var held=h.joy.length()>.02
	if value[4]==1:
		for side in [-1,1]:
			var q=p+Vector2(29+side*60,0)
			var c=disc(h,q,39.,side*h.joy.x>0)
			h.draw_polyline(PackedVector2Array([q+Vector2(-7*side,-13),q+Vector2(7*side,0),q+Vector2(-7*side,13)]),c,3.8,true)
	else:
		var color=disc(h,p,62.,held)
		if value[4]==2:
			h.draw_circle(p+h.joy*42.,19.,color,true,-1.,true)
		else:
			h.ring(p,51.,color,6.)
			for a in [-.11,PI+.11,PI*.5]:h.draw_line(p,p+Vector2.RIGHT.rotated(a+g.rudder*1.52)*50.,color,6.,true)
			h.draw_circle(p,13.,color)
func car_button(h,key,center,r,hit,pressed=false):
	h.buttons[key]=Rect2(center-hit*.5,hit)
	var col=disc(h,center,r,pressed)
	var path=[]
	match key:
		"driverView":
			path=[[-15,-8],[-7,-8],[-4,-13],[5,-13],[8,-8],[15,-8],[15,11],[-15,11],[-15,-8]]
			h.ring(center+Vector2(0,1),6.5,col,3.)
		"menu":
			for x in [-1,1]:h.rect(center.x+x*5-2,center.y-9,5,18,col,2)
		"radio":
			for i in 5:
				var ht=[6,11,15,8,5][i]
				h.draw_line(center+Vector2(i*6-12,-ht),center+Vector2(i*6-12,ht),col,3.5,true)
		"exit":
			path=[[-1,-13],[-12,-13],[-12,13],[-1,13]]
			h.draw_line(center+Vector2(-5,0),center+Vector2(14,0),col,3.,true)
			h.draw_polyline(PackedVector2Array([center+Vector2(6,-8),center+Vector2(14,0),center+Vector2(6,8)]),col,3.,true)
		"brake":
			h.ring(center,15.,col,3.)
			for a in [0.,PI]:h.draw_arc(center,23.,a-.85,a+.85,14,col,3.,true)
			h.draw_line(center+Vector2(0,-8),center+Vector2(0,1),col,3.5,true)
			h.draw_circle(center+Vector2(0,7),2.3,col)
		"fire":
			for j in 4:h.rect(center.x-14+j*8,center.y-15,4,30,col,2)
	if path:
		var points=PackedVector2Array()
		for q in path:points.append(center+Vector2(q[0],q[1]))
		h.draw_polyline(points,col,3.,true)
