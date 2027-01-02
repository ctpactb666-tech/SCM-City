extends RefCounted
const PORT=Vector2(600,370)
const PAD=Vector2(484,370)
const FIELD=[Vector2(-288,-824),Vector2(1536,-824),Vector2(673,370),Vector2(42,-1665)]
const NAMES=["Северный","Восточный","Космодром","Перевал"]
const LON=[-1.6,-3.82,-5.75,-2.61]
const LAT=[.38,-.24,.08,.71]
var bearing=0.
const SPACE_LAYER=1<<8
var surface_mask=0
var ORBIT=Vector3(0,6000,0)
const RATE=TAU/240.
var hangar=PAD
var mooring=PI*.5
var pilot
var lunar
func ramp():
	return hangar-g.forward(mooring)*11.3
func approach():
	return g.pos.distance_to(ramp())<8.7 and g.pos.distance_to(hangar)<=19.
func store(cfg):
	cfg.set_value("city","meridian",[hangar,mooring])
func resume_pad(cfg):
	var data=cfg.get_value("city","meridian",[])
	hangar=PAD
	mooring=PI*.5
	if data is Array and data.size()==2 and data[0] is Vector2 and data[1] is float and is_finite(data[1]):
		for goal in FIELD:
			if data[0].distance_to(goal)<8.4:
				hangar=data[0]
				mooring=data[1]
				break
	park()
func clear(p,extra):
	if phase!=CITY or p.distance_squared_to(hangar)>256.:return true
	var local_point=(p-hangar).rotated(-mooring)
	var x=absf(local_point.x)
	var z=local_point.y
	if x<2.22+extra and z> -12.-extra and z<10.1+extra:return false
	if x<4.64+extra and z> -3.-extra and z<8.67+extra:return false
	if x<10.+extra and z> -4.+x*.76-extra and z<6.9+extra:return false
	return true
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
var free_flight=false
var stopped=false
var fall_speed=0.
var drift=0.
func _init(game):
	g=game
	pilot=preload("res://pilot.gd").new(self)
	world=preload("res://coast_air.gd").new(g)
	lunar=preload("res://lunar.gd").new(self)
	ship=preload("res://shuttle.gd").new(game)
	body=preload("res://airframe.gd").new(g)
	floatplane=preload("res://bushplane.gd").new(game)
	park()
	sky.mesh=QuadMesh.new()
	sky.mesh.size=Vector2(2,2)
	sky.custom_aabb=AABB(-Vector3.ONE*150,Vector3.ONE*300)
	sky.cast_shadow=0
	sky.extra_cull_margin=1800.
	sky.position=ORBIT
	var m=ShaderMaterial.new()
	m.shader=preload("res://orbit.gdshader")
	m.set_shader_parameter("day_tex",preload("res://models/earth-blue-marble.jpg"))
	m.set_shader_parameter("night_tex",preload("res://models/earth-night.jpg"))
	m.set_shader_parameter("vapour",preload("res://models/clouds.png"))
	sky.material_override=m
	g.add_child(sky)
	sky.hide()
	# Leave the rest of the city untouched. Above the opaque cloud layer only
	# orbital geometry is submitted, even when looking straight down.
	sky.layers=SPACE_LAYER
	for branch in [ship.model,ship.port,ship.suit,body.station]:
		for mesh in branch.find_children("*","GeometryInstance3D",true,false):mesh.layers=SPACE_LAYER
func metric(p):
	return ((p-PORT)/Vector2(213,103)).length()
func park():
	floatplane.model.hide()
	body.jet.hide()
	ship.suit.hide()
	jet=ship.model
	jet.position=g.ground(hangar,2.42)
	jet.rotation=Vector3(0,-mooring,0)
	jet.show()
	ship.glass.show()
	ship.ground()
	ship.frame(0.,0.,1.)
func cmd(key):
	if key=="freefly" and phase==CITY and not g.online:
		g.airspace.takeoff(self)
		return
	if free_flight:
		if key=="walk" and (stopped or phase==LANDED):
			g.airspace.walk(self)
			return
		if key=="again" and phase==LANDED:
			body.canopy.hide()
			g.airspace.takeoff(self)
			return
		if key=="aircraft" or (key=="jumpout" and (stopped or altitude<7.)):return
		if key=="gas" and stopped:
			stopped=false
			jet.rotation.x=.31
			speed=27.
			return
	if key=="season":
		world.cycle()
		return
	if key=="island" or key=="alps":
		if g.online:return
		g.home()
		hangar=PAD
		mooring=PI*.5
		park()
		g.pos=Vector2(469,366)
		g.facing=1.84
		g.yaw=g.facing
		g.pitch=.135
		g.msg_time=0.
		g.save_game()
		if key=="island":return
	if key=="alps" or key=="boardplane":
		if g.online or not approach():return
		g.hud.panel("")
		g.player.hide()
		g.lights.hide()
		g.marker.hide()
		g.engine.stop()
		surface_mask=g.cam.cull_mask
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
		pilot.begin()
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
		hangar=PAD
		mooring=PI*.5
		finish(PAD+Vector2(-10,-12))
		return
	if phase in [BAY,DECK] and pilot.inside_action(key):return
	if phase==BAY:
		if key=="launch" and not pilot.touchdown:pilot.board()
		elif key=="backout" and local.z>=9.8:
			if airlock:deck()
			else:
				var p=jet.to_global(Vector3(0,0,12.6))
				if pilot.touchdown:
					hangar=pilot.point
					mooring=pilot.heading
				finish(Vector2(p.x,p.z))
		return
	if phase==DECK:
		if key=="reenter" and local.distance_to(pilot.ramp_point())<3.6:
			ship.suit.rotation.x=0.
			phase=BAY
			pilot.reset_bay()
			local=Vector3(0,-2.36,11.15)
			g.yaw=0.
			g.pitch=.08
			airlock=true
			t=0.
			g.hud.panel("")
		return
	if phase in [SPACE,CLIMB,RETURN]:
		pilot.command(key)
		return
	if key=="view":side=not side
	if key=="aircraft" and phase==FLY:
		var pose=jet.transform
		jet.hide()
		jet=body.jet if jet==floatplane.model else floatplane.model
		jet.transform=pose
		jet.show()
		speed=minf(speed,64.) if jet==floatplane.model else speed
	if key=="tilt":tilt=not tilt
	if key in ["tilt","calibrate"]:zero=gravity()
	if phase==FLY:
		if key=="jumpout":
			g.player.show()
			g.player.position=jet.position+jet.basis.x*2.
			phase=FALL
			fall_speed=3.
			t=0.
		if key=="gas":speed=minf(64. if jet==floatplane.model else 99.,speed+10.)
		if key=="slow" and not stopped:speed=maxf(12. if free_flight else 28.,speed-10.)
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
	return chart and absf(wrapf(angle+LON[target],-PI,PI))<.29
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
		body.station.position=ORBIT+Vector3(0,9,-38).rotated(Vector3.UP,-bearing)
		body.station.rotation=Vector3(.06,.17-bearing,0)
		ship.port.position=ORBIT
		ship.port.rotation.y=-bearing
		sky.position=ORBIT
	else:
		g.evening_light()
		sky.material_override.set_shader_parameter("heat",0.)
func deck():
	pilot.reset_bay()
	phase=DECK
	chart=false
	g.yaw=pilot.sky_axis+1.49
	g.pitch=.29
	airlock=true
	local=pilot.ramp_point()
	local.y=0.
	t=0.
	ship.frame(0.,0.,1.)
func finish(pt):
	if lunar.active:lunar.clear()
	pilot.reset_bay()
	free_flight=false
	stopped=false
	ship.lift(0.)
	ship.heat(0.)
	airlock=false
	chart=false
	tilt=false
	space(false)
	world.alps.hide()
	body.canopy.hide()
	park()
	g.cam.cull_mask=surface_mask
	g.cam.far=[1000.,1550.,2180.][g.controls.value[3]]
	g.cam.fov=65.
	g.player.rotation=Vector3.ZERO
	g.pos=pt
	g.facing=PI
	g.set_vehicle(-1)
	phase=CITY
	g.hud.panel("")
	g.save_game()
	g.note("Посадка • "+NAMES[target] if pilot.touchdown else "Космодром • остров")
func tick(dt):
	if suspended:return
	t+=dt
	var control=g.hud.input_axis()
	if tilt:
		var v=(gravity()-zero)*.27
		control+=Vector2(sign(v.x)*maxf(0.,absf(v.x)-.075),sign(v.y)*maxf(0.,absf(v.y)-.075))
	stick=stick.lerp(control.limit_length(),1.-exp(-dt*6.))
	if free_flight:
		g.airspace.plane(self,dt)
		return
	var c=g.cam
	var burn=.0
	if phase in [BAY,DECK,SPACE,RETURN,CLIMB]:
		pilot.tick(dt)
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
	if phase in [BAY,DECK,SPACE,RETURN,CLIMB] and not chart:
		pilot.hud(h)
		return
	if chart:
		h.button("maporbit",w-371,24,190,62,"К станции" if pilot.docked else "К полёту")
		h.rect(24,22,289,72,h.INK)
		h.label(42,66,"SCM    /    ОРБИТА   408 км",19,h.MINT)
		for i in FIELD.size():
			var phi=angle+LON[i]
			if cos(phi)>.05:
				var p=h.size*.5+.402*minf(w,y)*Vector2(sin(phi)*cos(LAT[i]),-sin(LAT[i]))
				h.ring(p,16.,h.WARM,3.)
				h.draw_circle(p,7,h.MINT if i==target else h.WARM)
				h.buttons["point"+str(i)]=Rect2(p-Vector2.ONE*30,Vector2.ONE*60)
				h.rect(p.x-71,p.y+22,142,36,h.INK)
				h.label(p.x-71,p.y+47,NAMES[i],17,h.ICE,142)
			h.button("pick"+str(i)+"",24,y-396+i*74,220,63,NAMES[i],h.MINT if i==target else h.INK,h.INK if i==target else h.ICE)
		h.button("faster",24,y-97,220,66,"Время  ×18" if fast else "Ускорить  ×18")
		var secs=ceili(fposmod(-angle-LON[target]-.29,TAU)/RATE/(18. if fast else 1.))
		if pilot.returning:h.button("land",w-356,y-97,330,66,"Спуск • "+NAMES[target] if ready() else "Окно посадки через %d с"%secs,h.WARM if ready() else h.INK,h.INK if ready() else h.ICE)
		return
	var title=["","Взлёт","Орбита","Заход • "+NAMES[target],"Горный полёт","Свободное падение","Под куполом","Посадка выполнена"][phase]
	h.rect(24,22,378,98,h.INK)
	if free_flight and phase==FLY:title="Посадка • Газ для взлёта" if stopped else "Малый ход • Посадка" if speed<=22. else "Свободный полёт"
	h.label(45,60,title,23,h.MINT)
	h.label(45,98,"%d м    /    %d км/ч"%[altitude,speed*3.6],21)
	h.button("view",w-318,24,143,62,"Камера")
	if phase in [FLY,FALL,GLIDE]:
		h.draw_circle(h.joystick(),90,h.INK)
		h.ring(h.joystick(),86,h.SOFT)
		h.draw_circle(h.joystick()+stick*62,33,h.MINT)
		h.button("tilt",25,135,222,58,"Наклон включён" if tilt else "Включить наклон")
		if tilt:h.button("calibrate",25,205,222,58,"Калибровать")
	if phase==FLY:
		if not free_flight:h.button("aircraft",w-284,104,256,61,"На космоплан" if jet==floatplane.model else "На гидросамолёт",h.INK,h.MINT)
		h.button("gas",w-166,y-273,138,70,"Газ +")
		h.button("slow",w-166,y-187,138,70,"Тормоз")
		if stopped:h.button("walk",w-246,y-101,218,73,"Выйти",h.MINT,h.INK)
		else:h.button("jumpout",w-246,y-101,218,73,"Прыжок",h.WARM,h.INK)
	elif phase==FALL:h.button("open",w-342,y-107,316,78,"Раскрыть парашют",h.WARM,h.INK)
	elif phase==LANDED:
		h.button("again",w/2-251,y-103,238,72,"Ещё полёт",h.MINT,h.INK)
		h.button("walk" if free_flight else "leave",w/2+13,y-103,238,72,"Продолжить" if free_flight else "На остров")
