extends RefCounted
const PORT=Vector2(600,370)
const PAD=Vector2(484,370)
const FIELD=[Vector2(-288,-824),Vector2(1536,-824),Vector2(673,370)]
const NAMES=["Марина","Восточный","Космодром"]
const LON=[-1.6,-3.82,-5.75]
const LAT=[.38,-.24,.08]
const ORBIT=Vector3(0,6000,0)
const RATE=TAU/54.
enum {CITY,CLIMB,SPACE,RETURN,FLY,FALL,GLIDE,LANDED,BAY,DECK}
var ship
var local=Vector3.ZERO
var chart=false
var airlock=false
var g
var world
var body
var jet
var floatplane
var sky=MeshInstance3D.new()
var phase=CITY
var t=0.
var target=0
var angle=0.
var fast=false
var altitude=0.
var speed=0.
var yaw=0.
var side=false
var suspended=false
var tilt=false
var zero=Vector2.ZERO
var stick=Vector2.ZERO
var fall_speed=0.
var drift=0.
func _init(game):
	g=game
	world=preload("res://coast_air.gd").new(g)
	ship=preload("res://shuttle.gd").new(game)
	body=preload("res://airframe.gd").new(g)
	floatplane=preload("res://bushplane.gd").new(game)
	park()
	sky.mesh=QuadMesh.new()
	sky.mesh.size=Vector2(2,2)
	sky.custom_aabb=AABB(-Vector3.ONE*150,Vector3.ONE*300)
	sky.cast_shadow=0
	sky.position=ORBIT
	var m=ShaderMaterial.new()
	m.shader=preload("res://orbit.gdshader")
	m.set_shader_parameter("day_tex",preload("res://models/earth-blue-marble.jpg"))
	m.set_shader_parameter("night_tex",preload("res://models/earth-night.jpg"))
	m.set_shader_parameter("vapour",preload("res://models/clouds.png"))
	sky.material_override=m
	g.add_child(sky)
	sky.hide()
func metric(p):
	return ((p-PORT)/Vector2(213,103)).length()
func park():
	floatplane.model.hide()
	body.jet.hide()
	ship.suit.hide()
	jet=ship.model
	jet.position=g.ground(PAD,2.42)
	jet.rotation=Vector3(0,-PI/2,0)
	jet.show()
	ship.gear.show()
	ship.frame(0.,0.,1.)
func cmd(key):
	if key=="season":
		world.cycle()
		return
	if key=="island" or key=="alps":
		if g.online:return
		g.home()
		g.pos=Vector2(474,358)
		g.facing=2.42
		g.yaw=g.facing
		g.pitch=.135
		g.msg_time=0.
		g.save_game()
		if key=="island":return
	if key=="alps" or key=="boardplane":
		if g.online or g.pos.distance_to(PAD)>18:return
		g.hud.panel("")
		g.player.hide()
		g.lights.hide()
		g.marker.hide()
		g.engine.stop()
		g.cam.far=1900.
		suspended=false
		side=false
		t=0.
		drift=0.
		target=0
		fast=false
		angle=0.
		stick=Vector2.ZERO
		chart=false
		airlock=false
		g.cam.fov=64.
		phase=BAY
		local=Vector3(0,-.98,7.44)
		g.yaw=0.
		g.pitch=.09
		if key=="alps":
			world.terrain()
			world.alps.show()
			g.art.env.fog_density=.00144
			g.art.env.fog_light_color=Color("c4d2e2")
			g.art.sun.light_energy=.77
			g.art.sun.rotation_degrees=Vector3(-26,-55,0)
			g.art.sun.light_color=Color("ffd8b3")
			phase=FLY
			if jet!=body.jet:jet.hide()
			jet=body.jet
			jet.show()
			speed=49.
			yaw=0.
			jet.position=world.CENTER+Vector3(0,509,830)
			jet.rotation=Vector3.ZERO
			body.gear.hide()
		return
	if key=="pause":
		suspended=not suspended
		g.hud.panel("")
		return
	if key=="leave":
		finish(PAD+Vector2(-10,-12))
		return
	if key=="view":side=not side
	if phase==BAY:
		if key=="launch":
			g.hud.panel("")
			if airlock:
				ship.suit.hide()
				phase=SPACE
				chart=true
				t=10.
			else:
				g.player.hide()
				phase=CLIMB
				t=0.
		elif key=="backout":
			if airlock:deck()
			else:finish(PAD+Vector2(-12,0))
		return
	if phase==DECK:
		if key=="reenter":
			ship.suit.rotation.x=0.
			phase=BAY
			local=Vector3(0,-.98,7.4)
			g.yaw=0.
			g.pitch=.08
			airlock=true
			t=0.
		return
	if key=="aircraft" and phase==FLY:
		var pose=jet.transform
		jet.hide()
		jet=body.jet if jet==floatplane.model else floatplane.model
		jet.transform=pose
		jet.show()
		speed=minf(speed,64.) if jet==floatplane.model else speed
	if key=="tilt":tilt=not tilt
	if key in ["tilt","calibrate"]:zero=gravity()
	if phase==SPACE:
		if key=="maporbit":chart=not chart
		if key=="walk" and t>=8.:
			g.hud.panel("")
			deck()
			return
		if key.begins_with("pick") or key.begins_with("point"):target=int(key.right(1))
		if key=="faster":fast=not fast
		if key=="land" and ready() and t>=8.:
			chart=false
			phase=RETURN
			t=0.
	elif phase==FLY:
		if key=="jumpout":
			g.player.show()
			g.player.position=jet.position+jet.basis.x*2.
			phase=FALL
			fall_speed=3.
			t=0.
		if key=="gas":speed=minf(64. if jet==floatplane.model else 99.,speed+10.)
		if key=="slow":speed=maxf(28.,speed-10.)
	elif phase==FALL and key=="open":
		phase=GLIDE
		t=0.
		body.canopy.show()
	elif phase==LANDED and key=="again":cmd("alps")
func gravity():
	var v=Input.get_gravity()
	if v.length()<.1:v=Input.get_accelerometer()
	return Vector2(v.x,v.z)
func ready():
	return t>=8. and phase==SPACE and absf(wrapf(angle+LON[target],-PI,PI))<.29
func space(on):
	sky.material_override.set_shader_parameter("transit",0.)
	sky.visible=on
	body.station.visible=on
	ship.port.visible=on
	g.art.env.fog_density=0. if on else .00185
	if on:
		phase=SPACE
		t=0.
		g.art.sun.light_energy=1.1
		g.art.sun.light_color=Color("f6f7ff")
		body.station.position=ORBIT+Vector3(0,14,-23)
		body.station.rotation=Vector3(.06,0,PI/2)
		ship.port.position=ORBIT
		jet.rotation=Vector3.ZERO
		orbit_pose()
	else:
		g.evening_light()
		sky.material_override.set_shader_parameter("heat",0.)
func deck():
	phase=DECK
	chart=false
	g.yaw=PI
	g.pitch=.21
	local=Vector3(0,0,11.)
	t=0.
	ship.frame(0.,0.,1.)
func walk(dt):
	var actor=ship.suit if phase==DECK or airlock else g.player
	actor.show()
	var d=g.forward(g.yaw)*(-stick.y)+g.forward(g.yaw+PI/2)*stick.x
	var c=g.cam
	local+=g.ground(d)*dt*(2.85 if phase==BAY else 5.3)
	var turn=atan2(d.x,-d.y) if d.length()>.12 else g.yaw
	if phase==BAY:
		local.x=clampf(local.x,-.89,.89)
		local.z=clampf(local.z,-4.,7.65)
		actor.position=jet.to_global(local)
		g.pose(actor,turn-jet.rotation.y,d.length()*2.,false,dt)
		var focus=local+Vector3.UP*1.35
		var eye=focus-g.ground(g.forward(g.yaw))*1.56+Vector3.UP*.43
		eye.x=clampf(eye.x,-1.13,1.13)
		eye.z=clampf(eye.z,-4.32,9.3)
		c.position=jet.to_global(eye+g.ground(g.forward(g.yaw+PI/2))*.095)
		c.look_at(jet.to_global(focus+g.ground(g.forward(g.yaw))*1.07-Vector3.UP*g.pitch))
	else:
		local.x=clampf(local.x,-29.,29.)
		local.z=clampf(local.z,-18.,31.)
		if local.z<9. and absf(local.x)<10.3:local.z=9.
		var float_m=clampf(maxf(absf(local.x)-22.,local.z-22.),0.,3.)/3.
		actor.position=ORBIT+local+Vector3.UP*(.04+float_m*(1.9+.43*sin(t)))
		g.pose(actor,turn,d.length()*3.,false,dt)
		actor.rotation.x=-float_m*1.12
		var focus=actor.position+Vector3.UP*1.31
		c.position=focus-g.ground(g.forward(g.yaw))*4.+Vector3.UP*clampf(g.pitch*5.,.04,4.7)
		c.look_at(focus)
func orbit_pose():
	var c=g.cam
	var u=1.-smoothstep(0.,8.,t)
	jet.position=ORBIT+Vector3(0,2.42+u*17.,u*u*102.)
	jet.rotation=Vector3(.11*u,0,-sin(u*TAU)*.15)
	ship.gear.visible=t>4.65
	ship.frame(t,u*.86,smoothstep(7.,8.,t))
	if chart:
		c.position=ORBIT+Vector3(0,84,0)
		c.rotation=Vector3.ZERO
	else:
		c.position=jet.position+Vector3(22 if side else 0,7.+u*2.,21. if side else 26.)
		c.look_at(jet.position+Vector3.UP*(1.2+u))
	sky.material_override.set_shader_parameter("horizon",0. if chart else 1.)
func passage(dt):
	var c=g.cam
	if phase==BAY or phase==DECK:
		if airlock or phase==DECK:sky.material_override.set_shader_parameter("horizon",1.)
		walk(dt)
		return
	if phase==SPACE:
		if t>=8.:
			angle=fposmod(angle+dt*RATE*(4. if fast else 1.),TAU)
			if ready():fast=false
		sky.material_override.set_shader_parameter("angle",angle)
		orbit_pose()
		return
	if phase==CLIMB:
		sky.material_override.set_shader_parameter("angle",0.)
		var s=maxf(0.,t-1.1)
		var up=smoothstep(3.55,9.,s)
		jet.position=g.ground(PAD,2.42)+Vector3(7.*s*s,11.*pow(maxf(0.,s-3.1),2.),0)
		jet.rotation=Vector3(1.09*up,-PI/2,.095*sin(s)*up)
		ship.gear.visible=s<4.2
		ship.frame(t,smoothstep(.42,2.,t),1.-smoothstep(0.,1.,t))
		speed=14.*s
		c.position=jet.to_global(Vector3(21,5,11) if side else Vector3(0,6,26))
		c.look_at(jet.position)
		if t>9.:
			g.art.env.fog_density=0.
			sky.show()
			sky.position=jet.position
			sky.material_override.set_shader_parameter("horizon",1.)
			sky.material_override.set_shader_parameter("transit",smoothstep(9.,10.8,t)*(1.-smoothstep(12.,13.,t)))
		if t>=13.:
			sky.position=ORBIT
			space(true)
	elif phase==RETURN:
		if t<5.:
			var u=smoothstep(.8,5.,t)
			jet.position=ORBIT+Vector3(0,2.42+u*49.,-u*106.)
			jet.rotation=Vector3(-.32*u,0,-.36*u)
			ship.gear.visible=t<2.
			ship.frame(t,smoothstep(.5,2.,t),1.-smoothstep(0.,.75,t))
			c.position=jet.to_global(Vector3(11 if side else 0,7,26))
			c.look_at(jet.position)
			sky.material_override.set_shader_parameter("horizon",1.)
			sky.material_override.set_shader_parameter("heat",smoothstep(2.,5.,t))
			return
		if sky.visible:space(false)
		var u=minf((t-5.)/20.,1.)
		var lock=1.-smoothstep(.42,.93,u)
		drift=clampf(drift+dt*stick.x*28.,-140.,140.)
		var along=Vector2.RIGHT if target==2 else Vector2.UP
		var pt=FIELD[target]-along*1050.*(1.-u)*(1.-u*.49)+along.rotated(PI/2)*drift*lock
		jet.position=g.ground(pt,2.42+144.*pow(1.-smoothstep(.1,.94,u),.82))
		jet.rotation=Vector3(-.14*sin(PI*u),-PI/2 if target==2 else 0.,-.43*stick.x*lock)
		ship.gear.visible=u>.72
		ship.frame(t,.45*lock,0.)
		speed=(1.49-.98*u)*52.
		c.position=jet.to_global(Vector3(16 if side else 0,7.+9.*lock,27))
		c.look_at(jet.position-Vector3.UP*lock*4.)
		if u>=1.:
			finish(FIELD[target]+Vector2(6,5))
			return
	altitude=jet.position.y if phase==CLIMB or not sky.visible else maxf(144.,408000.*(1.-smoothstep(.8,5.,t)))
func finish(pt):
	space(false)
	world.alps.hide()
	body.canopy.hide()
	park()
	g.cam.far=850.
	g.player.rotation=Vector3.ZERO
	g.pos=pt
	g.facing=PI
	g.set_vehicle(-1)
	phase=CITY
	g.hud.panel("")
	g.save_game()
	g.note("Посадка • "+NAMES[target] if pt.y<0 else "Космодром • остров")
func tick(dt):
	if suspended:return
	t+=dt
	var control=g.hud.input_axis()
	if tilt:
		var v=(gravity()-zero)*.27
		control+=Vector2(sign(v.x)*maxf(0.,absf(v.x)-.075),sign(v.y)*maxf(0.,absf(v.y)-.075))
	stick=stick.lerp(control.limit_length(),1.-exp(-dt*6.))
	var c=g.cam
	var burn=.0
	if phase in [BAY,DECK,SPACE,RETURN,CLIMB]:
		passage(dt)
		return
	else:
		for n in world.cloud:n.position.x+=dt*2.
		var pilot=g.player
		if phase==FLY:
			var offset=jet.position-world.CENTER
			var turn=-stick.x*1.04
			if Vector2(offset.x,offset.z).length()>1140.:turn=clampf(wrapf(atan2(offset.x,offset.z)-yaw,-PI,PI),-1.24,1.24)
			yaw+=turn*dt
			jet.rotation=Vector3(lerpf(jet.rotation.x,stick.y*.79,dt*4.),yaw,lerpf(jet.rotation.z,turn*.79,dt*4.))
			jet.position-=jet.basis.z*speed*dt
			var floor_y=world.height(jet.position.x-world.CENTER.x,jet.position.z-world.CENTER.z)
			jet.position.y=clampf(jet.position.y,floor_y+31.,785.)
			altitude=jet.position.y-floor_y
			burn=speed*.009
			var desired=jet.position+Basis(Vector3.UP,yaw)*Vector3(21 if side else 0,8,26)
			c.position=c.position.lerp(desired,1. if t<=.06 else 1.-exp(-dt*9.))
			c.look_at(jet.position)
		else:
			if phase!=LANDED:
				jet.position-=jet.basis.z*dt*78.
				yaw-=stick.x*dt*1.72
				speed=(11.-stick.y*9.) if phase==GLIDE else 6.
				fall_speed=move_toward(fall_speed,7. if phase==GLIDE else 53.,dt*(32. if phase==GLIDE else 12.))
				var p=pilot.position-world.CENTER
				p+=Basis(Vector3.UP,yaw)*Vector3(0,-fall_speed,-speed)*dt
				p.x=clampf(p.x,-1580.,1580.)
				p.z=clampf(p.z,-1580.,1580.)
				var terrain=world.height(p.x,p.z)
				altitude=maxf(0.,p.y-terrain)
				p.y=maxf(terrain+.14,p.y)
				pilot.position=world.CENTER+p
				g.pose(pilot,-yaw,0.,false,dt)
				for s in ["Left","Right"]:g.art.turn_bone(pilot.get_meta("sk"),s+"Arm",Vector3.RIGHT,-2.72)
				body.canopy.position=pilot.position
				body.canopy.rotation.y=yaw
				body.canopy.scale=Vector3.ONE*maxf(.01,smoothstep(0.,.77,t))
				if phase==FALL and altitude<71.:cmd("open")
				if altitude<=.15:
					phase=LANDED
					body.canopy.hide()
					g.pose(pilot,-yaw,0.)
					speed=0.
			var focus=pilot.position+Vector3.UP*(2.5 if phase==GLIDE else .9)
			c.position=focus+Basis(Vector3.UP,yaw)*Vector3(8 if side else 0,4,10)
			c.position.y=maxf(c.position.y,world.height(c.position.x-world.CENTER.x,c.position.z-world.CENTER.z)+2.5)
			c.look_at(focus)

	if jet==floatplane.model:floatplane.frame(dt,stick,speed)
	else:body.animate(t,stick.x,stick.y,burn)
func draw(h):
	var w=h.size.x
	var y=h.size.y
	if suspended:
		h.rect(0,0,w,y,h.INK)
		h.button("pause",w/2-160,y/2-86,320,70,"Продолжить",h.MINT,h.INK)
		h.button("leave",w/2-160,y/2+8,320,70,"Вернуться на остров")
		return
	h.button("pause",w-162,24,139,62,"Пауза")
	if phase in [BAY,DECK]:
		h.draw_circle(h.joystick(),90,h.INK)
		h.ring(h.joystick(),86,h.SOFT)
		h.draw_circle(h.joystick()+stick*62,33,h.MINT)
		h.rect(25,24,414,68,h.INK)
		h.label(44,67,"МЕРИДИАН   /   Грузовой отсек" if phase==BAY else "СТАНЦИЯ   /   Внешняя палуба",21,h.MINT)
		if phase==BAY:
			h.button("launch",w-346,y-105,320,78,"К навигации" if airlock else "В кабину  •  Старт",h.WARM,h.INK)
			h.button("backout",w-264,y-187,238,66,"Выйти")
		else:
			if local.distance_to(Vector3(0,0,10))<5:h.button("reenter",w-298,y-105,272,74,"В корабль",h.MINT,h.INK)
			else:h.label(w-387,y-58,"До трапа  %d м"%local.distance_to(Vector3(0,0,10)),24,h.ICE)
		return
	if phase==SPACE and not chart:
		h.rect(24,22,392,74,h.INK)
		h.label(44,68,"Заход на станцию" if t<8. else "МЕРИДИАН  /  На станции",22,h.MINT)
		h.button("view",w-318,24,143,62,"Камера")
		if t>=8.:
			h.button("walk",28,y-107,316,78,"На палубу",h.MINT,h.INK)
			h.button("maporbit",w-364,y-107,336,78,"Карта посадки",h.WARM,h.INK)
		return
	if phase==SPACE:
		h.button("maporbit",w-371,24,190,62,"К станции")
		h.rect(24,22,289,72,h.INK)
		h.label(42,66,"SCM    /    ОРБИТА   408 км",19,h.MINT)
		for i in 3:
			var phi=angle+LON[i]
			if cos(phi)>.05:
				var p=h.size*.5+.402*minf(w,y)*Vector2(sin(phi)*cos(LAT[i]),-sin(LAT[i]))
				h.ring(p,16.,h.WARM,3.)
				h.draw_circle(p,7,h.MINT if i==target else h.WARM)
				h.buttons["point"+str(i)]=Rect2(p-Vector2.ONE*30,Vector2.ONE*60)
				h.rect(p.x-71,p.y+22,142,36,h.INK)
				h.label(p.x-71,p.y+47,NAMES[i],17,h.ICE,142)
			h.button("pick"+str(i)+"",24,y-325+i*74,220,63,NAMES[i],h.MINT if i==target else h.INK,h.INK if i==target else h.ICE)
		h.button("faster",24,y-97,220,66,"Время  ×4" if fast else "Ускорить  ×4")
		var secs=ceili(fposmod(-angle-LON[target]-.29,TAU)/RATE)
		h.button("land",w-356,y-97,330,66,"Спуск • "+NAMES[target] if ready() else "Окно посадки через %d с"%secs,h.WARM if ready() else h.INK,h.INK if ready() else h.ICE)
		return
	var title=["","Взлёт","Орбита","Заход • "+NAMES[target],"Горный полёт","Свободное падение","Под куполом","Посадка выполнена"][phase]
	h.rect(24,22,378,98,h.INK)
	h.label(45,60,title,23,h.MINT)
	h.label(45,98,"%d м    /    %d км/ч"%[altitude,speed*3.6],21)
	h.button("view",w-318,24,143,62,"Камера")
	if phase in [FLY,FALL,GLIDE,RETURN]:
		h.draw_circle(h.joystick(),90,h.INK)
		h.ring(h.joystick(),86,h.SOFT)
		h.draw_circle(h.joystick()+stick*62,33,h.MINT)
		h.button("tilt",25,135,222,58,"Наклон включён" if tilt else "Включить наклон")
		if tilt:h.button("calibrate",25,205,222,58,"Калибровать")
	if phase==FLY:
		h.button("aircraft",w-284,104,256,61,"На космоплан" if jet==floatplane.model else "На гидросамолёт",h.INK,h.MINT)
		h.button("gas",w-166,y-273,138,70,"Газ +")
		h.button("slow",w-166,y-187,138,70,"Тормоз")
		h.button("jumpout",w-246,y-101,218,73,"Прыжок",h.WARM,h.INK)
	elif phase==FALL:h.button("open",w-342,y-107,316,78,"Раскрыть парашют",h.WARM,h.INK)
	elif phase==LANDED:
		h.button("again",w/2-251,y-103,238,72,"Ещё полёт",h.MINT,h.INK)
		h.button("leave",w/2+13,y-103,238,72,"На остров")
