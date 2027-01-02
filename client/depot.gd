extends RefCounted
const MeshPack=preload("res://modpack.gd")
const IDS=["g2020s","bf400","flatbed","mule","vofh4","dozerb","fxho","urchin","ordc","mi35m"]
const LIMIT=[42.,54.,24.,21.,27.,13.,38.,12.,6.,68.]
const RANGE=[9.,5.4,15.,19.,23.,24.,7.,386.,365.,30.]
var credits=preload("res://credits.gd").new()
var g
var index=0
var active=false
var frame
var model
var trailer
var load_car
var available=[]
var restore=[]
var lift=0.
var spin=0.
var travel=0.
var water=false
var operating=false
var amount=0.
var swing=0.
var altitude=0.
var height=0.
var climb=0.
var bank=0.
var pitch=0.
var suspended=false
var enlarged=false
var close=false
var message=""
var timeout=0.
var start_pos
var store_pose
func _init(game):
	g=game
	for j in IDS.size():
		if FileAccess.file_exists("res://mods/"+IDS[j]+".scm"):available.append(j)
	if available:index=available[0]
func clear():
	if is_instance_valid(frame):frame.queue_free()
	frame=null
	trailer=null
	load_car=null
	model=null
func showroom():
	var h=g.hud
	if not restore:
		restore=[g.cam.transform,g.cam.fov,g.cam.far,g.art.env.fog_density]
	clear()
	model=MeshPack.read_model(IDS[index])
	if not model:
		h.panel("menu")
		g.note("Не удалось прочитать модель")
		return
	preload("res://finish.gd").imported(g.art,model,IDS[index])
	enlarged=false
	frame=Node3D.new()
	g.art.stage_root.add_child(frame)
	frame.add_child(model)
	g.art.stage_root.show()
	var box=model.get_meta("bounds")
	lift=model.position.y
	if index<6:preload("res://detailing.gd").contact(g.art,frame,box.size.x,box.size.z)
	model.position-=box.get_center()*Vector3(1,0,1)
	var scale_factor=5./box.get_longest_axis_size()
	frame.scale=Vector3.ONE*scale_factor
	g.art.turntable.scale=Vector3.ONE
	g.art.showroom_shell.scale=Vector3.ONE
	g.spin=2.24
	g.drag_pause=0.
	spin=box.size.y*scale_factor
	g.cam.fov=36.
	g.cam.far=850.
	tick(0.)
func close_stage():
	g.art.stage_root.hide()
	if not active:clear()
	if restore:
		g.cam.transform=restore[0]
		g.cam.fov=restore[1]
		g.cam.far=restore[2]
		g.art.env.fog_density=restore[3]
		restore=[]
func beside_helicopter():
	return 9 in available and not active and g.v<0 and not g.online and not g.inside and not g.flight.phase and not g.shore.swimming and g.pos.distance_to(g.streets.pad)<9.2
func command(key):
	if credits.command(g.hud,key):return true
	match key:
		"depot":
			if available:g.hud.panel("depot")
		"dpNext","dpPrev":
			index=available[posmod(available.find(index)+(1 if key=="dpNext" else -1),available.size())]
			showroom()
		"dpStart":start()
		"dpZoom":enlarged=not enlarged
		"boardHeli":
			if beside_helicopter():
				index=9
				g.hud.panel("depot")
				start()
		"dpExit":exit_vehicle()
		"dpBack":exit_vehicle(true)
		"dpPause":
			suspended=not suspended
			g.hud.panel("")
		"dpCamera":close=not close
		"dpAct":
			if absf(g.speed)<.5:operating=not operating
			else:notice("Сначала остановись")
		_:return false
	return true
func notice(s):
	message=s
	timeout=2.
func start():
	if not model:return
	if g.parked>=0:g.phone.stash()
	active=true
	g.hud.panel("")
	store_pose=[g.cam.far,g.cam.fov,g.art.env.fog_density]
	start_pos=[g.pos,g.facing]
	frame.reparent(g,false)
	model.position=Vector3.UP*lift
	frame.scale=Vector3.ONE
	frame.rotation=Vector3.ZERO
	g.player.hide()
	g.marker.hide()
	g.lights.hide()
	g.cam.far=maxf(1900.,g.cam.far)
	g.airspace.reset()
	g.cam.fov=61.
	g.speed=0.
	g.rudder=0.
	g.pitch=.24
	g.auto_camera=0.
	g.facing=PI/2
	g.pos=Vector2(-28.,-92.)
	g.powertrain.stop()
	g.engine.stop()
	water=index in [6,7,8]
	altitude=0.
	swing=0.
	travel=0.
	operating=false
	amount=0.
	close=false
	timeout=0.
	suspended=false
	if water:
		g.pos=Vector2(703,132) if index==6 else Vector2(220,990)
		g.art.env.fog_density=.00052 if index>=7 else .00185
		g.facing=0. if index==6 else PI/2
		model.position.y=[-.61,-.3,-.25][index-6]
	elif index==5:
		g.pos=Vector2(48,4)
		g.facing=PI
	elif index==9:
		g.pos=g.streets.pad
		g.facing=g.streets.bearing
		height=g.airspace.surface(g.pos)
		climb=0.
		bank=0.
		pitch=0.
		g.streets.heli_visible(false)
	g.yaw=g.facing
	if index==4:
		trailer=MeshPack.read_model("tral4")
		if trailer:
			preload("res://finish.gd").imported(g.art,trailer,"tral4")
			frame.add_child(trailer)
	if index==2:
		load_car=g.art.vehicle(0,true)
		frame.add_child(load_car)
		load_car.hide()
	if index in [1,6]:
		var rider=g.portrait.make(g.avatar,g.outfit,g.face)
		frame.add_child(rider)
		rider.position=Vector3(0,-.046,.28) if index==1 else Vector3(0,-.98,.16)
		var sk=rider.get_meta("sk")
		for side in ["Left","Right"]:
			g.art.turn_bone(sk,side+"UpLeg",Vector3.RIGHT,-1.34)
			g.art.turn_bone(sk,side+"Leg",Vector3.RIGHT,1.63)
			g.art.turn_bone(sk,side+"UpLeg",Vector3.BACK,.39 if side=="Left" else -.39)
			var sign_x=-1 if side=="Left" else 1
			var inv=sk.global_transform.affine_inverse()
			g.blue.point_bone(sk,side+"Arm",side+"ForeArm",inv*frame.to_global(rider.position+Vector3(.32*sign_x,1.16,-.31)))
			g.blue.point_bone(sk,side+"ForeArm",side+"Hand",inv*frame.to_global(rider.position+Vector3(.31*sign_x,1.31,-.64)))
	g.engine.stream=g.motor_sounds[11 if index==6 else 5]
	tick(0.)
func exit_vehicle(return_home=false):
	if not active:return
	if not return_home:
		if absf(g.speed)>.7 or altitude>.1 or g.airspace.airborne or index==9 and not g.airspace.landing(g.pos):
			notice("Сначала остановись и приземлись" if index==9 else "Сначала остановись")
			return
		if index in [7,8]:g.pos=Vector2(35,14)
		elif water:
			g.pos+=g.forward(g.facing+PI*.5)*(1.6 if index==6 else 3.8)
			g.shore.enter()
		else:
			var dest=g.exit_point(g.pos,g.facing,[2.,1.4,2.25,2.36,2.5,3.8,2.,2.,2.,5.7][index])
			if dest==null:
				notice("Нет места для выхода")
				return
			if index==9:g.streets.relocate(g.pos,g.facing)
			g.pos=dest
	else:
		g.pos=start_pos[0]
		g.facing=start_pos[1]
	g.airspace.reset()
	g.streets.heli_visible(true)
	active=false
	clear()
	g.cam.far=store_pose[0]
	g.cam.fov=store_pose[1]
	g.art.env.fog_density=store_pose[2]
	g.player.show()
	g.rudder=0.
	g.speed=0.
	g.pitch=.16
	g.yaw=g.facing
	g.engine.stop()
	g.powertrain.stop()
	g.hud.panel("")
	g.animate(0.)
	g.save_game()
func wheels(obj,metres,turn):
	for p in obj.get_children():
		var key=str(p.name)
		if key.begins_with("wheel_"):
			var angle=-turn*.47 if key.ends_with("f") else 0.
			if angle!=0.:angle*=1.+signf(p.position.x*turn)*.106*absf(turn)
			p.basis=Basis(Vector3.UP,angle)*Basis(Vector3.RIGHT,-metres/p.get_meta("radius",.48))
		elif key.begins_with("rudder"):p.rotation.y=-turn*.51
		elif key.begins_with("static_prop"):p.rotation.z=metres*5.2
func tick(dt):
	if not active:
		g.drag_pause-=dt
		if g.drag_pause<0:g.spin+=dt*.39
		frame.rotation.y=g.spin
		g.art.turntable.rotation.y=g.spin
		var aspect=g.hud.size.aspect()
		var distance=maxf(7.85,5.25+spin*1.55)*maxf(1.,1.54/aspect)
		g.cam.position=g.art.STUDIO+Vector3(0,2.1+spin*.64,distance*(.7 if enlarged else 1.))
		g.cam.look_at(g.art.STUDIO+Vector3.UP*spin*.51)
		return
	if suspended:
		g.powertrain.stop()
		g.engine.stop()
		return
	timeout-=dt
	g.clock+=dt
	g.auto_camera-=dt
	var input=g.hud.input_axis()
	var accel=1. if g.hud.fire else (-1. if g.hud.brake else -input.y)
	g.rudder=lerpf(g.rudder,input.x,1.-exp(-dt*6.))
	var top=LIMIT[index]
	var heavy=index in [7,8]
	var desired=accel*top*(.31 if accel<0 else 1.)
	if index==9:
		var bind=g.hud.bindings.values()
		var up=float("up" in bind or Input.is_key_pressed(KEY_E))-float("down" in bind or Input.is_key_pressed(KEY_Q))
		var rate_y=minf(34.,4.7+altitude*.78)
		if g.hud.brake:up=0.
		climb=move_toward(climb,up*rate_y,dt*(25. if up==0. else 14.))
		if up<0. and altitude<16.:climb=maxf(climb,-rate_y)
		if g.hud.brake or altitude<1.6:desired=0.
		else:desired*=lerpf(.24,1.,smoothstep(2.,24.,altitude))
	if operating and index in [2,8]:desired=0.
	var response=24. if index==9 and g.hud.brake else (1.8 if heavy else (4. if water else 8.))
	g.speed=move_toward(g.speed,desired,dt*response*(2.3 if accel*g.speed<0 else 1.))
	var rate=1.35 if index in [0,1,6] else (.13 if heavy else .74)
	g.facing+=dt*rate*g.rudder*(1. if index==9 else clampf(g.speed/4.,-1.,1.))
	if g.auto_camera<0:g.yaw=lerp_angle(g.yaw,g.facing,minf(1.,dt*5.))
	var move=g.forward(g.facing)*g.speed*dt
	var p=g.pos+move
	if index==9:
		g.airspace.rotor(self,dt,p)
	elif heavy:
		if p.y>680:g.pos=p
		else:g.speed=0.
	elif index==5 and g.on_land(p.x) and p.y>=0.:
		if p.y>32 or g.shore.strip(p.x):g.pos=p
		else:g.speed=0.
		water=g.pos.y>24.
		model.position.y=lerpf(lift,-.39,smoothstep(16.,28.,g.pos.y))
	else:
		var prev=g.pos
		g.v=11 if water else 1
		if water:g.shore.sail(move)
		else:
			g.shore.roll(move,dt)
			for car in g.traffic_points:
				if g.pos.distance_to(car)<3.9 and g.pos.distance_squared_to(car)<prev.distance_squared_to(car):
					g.pos=prev
					g.speed=0.
					break
		g.v=-1
	g.street_tick(dt)
	g.patrol.crowd(dt)
	frame.position=Vector3(g.pos.x,height+.04,g.pos.y) if index==9 else g.ground(g.pos,.04)
	frame.rotation=Vector3(0,-g.facing,0)
	if index==9:
		var flying=smoothstep(.15,3.,altitude)
		bank=lerpf(bank,-g.rudder*(.11+absf(g.speed)*.005)*flying,1.-exp(-dt*4.))
		pitch=lerpf(pitch,clampf(-g.speed*.003-.08*accel,-.23,.16)*flying,1.-exp(-dt*3.))
		var rest=g.airspace.undercarriage(g.pos,g.facing) if flying<1. else Vector3.ZERO
		frame.position.y+=rest.y*(1.-flying)
		frame.rotation.x=lerpf(rest.x,pitch,flying)
		frame.rotation.z=lerpf(rest.z,bank,flying)
		g.sea.position=Vector3(g.pos.x,-.43,g.pos.y)
	travel+=g.speed*dt
	wheels(model,travel,g.rudder)
	if model.has_meta("stops"):model.get_meta("stops").visible=g.hud.brake or accel<-.04 and g.speed>0.
	if index<6:frame.get_node("Contact").visible=not water
	if water:
		frame.rotation.z=-.07*g.rudder*absf(g.speed)/top
		frame.position.y+=g.weather.wave(g.pos)
		g.weather.rock(frame,g.pos,g.facing,.24 if index in [7,8] else 1.)
	elif index!=9:
		frame.position.y+=g.art.road_height(g.pos)
		frame.rotation.x=g.art.incline(g.pos,g.forward(g.facing))
		if g.pos.y< -766 or g.art.urban.outside(g.pos) or g.Cape.local(g.pos):
			var e=g.forward(g.facing)
			var r=g.forward(g.facing+PI*.5)
			frame.rotation.x+=atan((g.ridge.level(g.pos+e)-g.ridge.level(g.pos-e))*.5)
			frame.rotation.z+=atan((g.ridge.level(g.pos+r)-g.ridge.level(g.pos-r))*.5)
		if index==1:frame.rotation.z-=g.rudder*clampf(g.speed*.034,-.2,.54)
		else:frame.rotation.z+=g.rudder*clampf(g.speed*.0023,-.033,.056)
		g.shore.suspension(frame)
		if index==1:g.airspace.jump(frame,dt)
	amount=move_toward(amount,1. if operating else 0.,dt*.38)
	if trailer:
		swing=lerpf(swing,clampf(g.rudder*g.speed*.051,-.89,.89),dt*2.)
		trailer.rotation.y=swing
		var hitch=Vector3(0,trailer.position.y,1.46)
		trailer.position=hitch+trailer.basis.z*4.24
		wheels(trailer,travel,0.)
	if index==2:
		var bed=model.get_node("tiltbed")
		bed.rotation.x=.22*sin(amount*PI)
		bed.position=bed.get_meta("pivot")+Vector3.BACK*sin(amount*PI)*1.12
		load_car.visible=amount>.01
		load_car.position=Vector3(0,.04+1.23*smoothstep(.18,.95,amount),lerpf(9.1,2.09,amount))
		load_car.rotation.x=bed.rotation.x
	if index==8:
		for arm in ["jib15","jib16"]:
			if model.has_node(arm):model.get_node(arm).rotation.y=(.46 if arm=="jib15" else -.46)*amount
	if index==9:
		model.get_node("Slipstream").show()
		model.get_node("Beacon").visible=fposmod(g.weather.clock,1.55)<.15
		model.get_node("rotor_main").rotate_y(dt*21.)
		model.get_node("rotor_rear").rotate_x(dt*37.)
	g.sea.position=Vector3(roundf(g.pos.x),-.43,roundf(g.pos.y))
	g.sea.material_override.set_shader_parameter("wake_center",g.pos)
	g.sea.material_override.set_shader_parameter("heading",g.forward(g.facing))
	g.sea.material_override.set_shader_parameter("thrust",clampf(g.speed*.1,0.,1.) if water else 0.)
	if not g.test:
		if index==9:
			g.powertrain.stop()
			g.engine.stop()
		elif water:
			g.powertrain.stop()
			if not g.engine.playing:g.engine.play()
			g.engine.pitch_scale=(.54 if heavy else 1.)+absf(g.speed)/top
			g.engine.volume_db=-6.+absf(g.speed)/top*3.
		else:
			g.engine.stop()
			g.powertrain.tick(index+20,dt)
	var offset=RANGE[index]*(.71 if close else 1.)
	var center=frame.position+Vector3.UP*([1.3,1.1,1.8,2.,2.,1.8,.7,25.,57.,2.][index])
	g.cam.position=center-g.ground(g.forward(g.yaw))*offset+Vector3.UP*offset*clampf(g.pitch,.07,1.)
	if index==9:
		g.airspace.camera(center)
	if water and not heavy:g.shore.limit_camera(center)
	g.cam.look_at(center)
func draw(h):
	var w=h.size.x
	var y=h.size.y
	var title=credits.BOOK[index][0]
	if not active:
		h.rect(22,20,w-44,77,h.INK)
		h.label(44,68,"%02d   /   %s"%[index+1,title],22,h.MINT)
		h.button("credits",w-339,30,176,56,"Об авторах")
		h.button("menu",w-151,30,114,56,"Назад")
		h.button("dpPrev",25,y*.5-40,83,80,"‹",h.INK,h.ICE,42)
		h.button("dpNext",w-108,y*.5-40,83,80,"›",h.INK,h.ICE,42)
		h.button("dpZoom",36,y-102,173,61,"Общий вид" if enlarged else "Приблизить",h.INK,h.ICE,19)
		h.button("dpStart",w*.5-172,y-111,344,77,"За штурвал" if index>=5 else "За руль",h.MINT,h.INK,24)
		return
	if suspended:
		h.rect(0,0,w,y,h.INK)
		h.button("dpPause",w*.5-164,y*.5-82,328,72,"Продолжить",h.MINT,h.INK)
		h.button("dpBack",w*.5-164,y*.5+14,328,72,"Завершить поездку")
		return
	h.rect(21,22,360,104,h.INK)
	h.label(39,59,("Площадка свободна" if g.airspace.landing(g.pos) else "Ищи ровную площадку") if index==9 and altitude<8. else title,19,h.MINT)
	h.label(39,101,"%d км/ч"%roundi(absf(g.speed)*3.6)+("    %d м"%altitude if index==9 else ""),26)
	h.button("dpPause",w-149,22,126,60,"Пауза")
	h.button("dpCamera",w-292,22,131,60,"Камера")
	h.button("dpExit",w-211,99,188,61,"В порт" if index in [7,8] else "Выйти")
	if index in [2,8]:h.button("dpAct",w-275,173,252,65,("Снять авто" if operating else "Погрузить авто") if index==2 else ("Свести краны" if operating else "Развести краны"))
	if timeout>0:
		h.rect(w*.5-235,140,470,55,h.INK)
		h.label(w*.5-230,176,message,19,h.WARM,460)
	if g.controls.value[4]==2 or index==9:
		h.draw_circle(h.joystick(),90,h.INK)
		h.draw_circle(h.joystick()+h.joy*65,31,h.MINT)
	else:g.controls.draw(h,h.joystick())
	h.button("fire",w-170,y-188,146,153,"Газ",h.MINT,h.INK,25)
	h.button("brake",w-316,y-167,130,132,"Зависнуть" if index==9 else "Тормоз",h.INK,h.ICE,19)
	if index==9:
		h.button("up",w-170,y-282,146,77,"Вверх")
		h.button("down",w-316,y-282,130,77,"Вниз")
