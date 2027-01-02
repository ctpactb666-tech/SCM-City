extends Node3D
const TITLES=["Arden S","Terra 4×4","Veloce GT","Лодка Rio","Катер Jet","Яхта Sol","","","Стрела","Риф","","Вихрь X2","Лагуна 9","Аврора 17"]
const COST=[0,3600,8400,0,6500,15000,5600,4700,11200,4100,13400,2900,7800,22500]
const SPEED=[32.,29.,48.,23.,39.,26.,35.,27.,52.,31.,62.,38.,41.,29.]
const LAND=[Vector2(96,0),Vector2(192,-96),Vector2(0,-192),Vector2(-192,-96),Vector2(-96,0),Vector2.ZERO]
const SEA=[Vector2(92,83),Vector2(218,210),Vector2(20,360),Vector2(-182,199),Vector2(-90,75),Vector2(0,37)]
const TARGETS=[Vector2(25,-5),Vector2(93,-23),Vector2(-48,5),Vector2(4,-93),Vector2(184,-99),Vector2(-94,-112),Vector2(4,-202),Vector2(195,4),Vector2(284,-195),Vector2(-190,3)]
var art
var cam=Camera3D.new()
var fitting_motion=0
var fit_detail=false
var finish=preload("res://garage_finish.gd").new()
var cabin=preload("res://car_view.gd").new()
var player
var fleet=[]
var drones=[]
var hp_list=[]
var cooldown=[]
var sea
var hud
var pos=Vector2.ZERO
var yaw=1.405
var facing=1.48
var pitch=.1
var speed=0.
var jump=0.
var vertical=0.
var v=-1
var last_car=0
var hp=100
var own=[0,3]
var cash=5000
var step=[0,0]
var laps=[0,0]
var clock=0.
var shot=-1.
var hurt=0.
var auto_camera=0.
var save_time=0.
var target=-1
var flash=0.
var message=""
var msg_time=0.
var online=false
var ws
var my_id=""
var peers={}
var addr=""
var nick="Пилот"
var settings=ConfigFile.new()
var sent=0.
var connected_at=0.
var test=false
var beam
var marker
var walkers=[]
var traffic=[]
var sound=AudioStreamPlayer.new()
var reward=AudioStreamPlayer.new()
var blue
var intake=-1
var penalty=0
var cause=""
const SERVICES=[Vector2(-224,-128),Vector2(256,-128)]
var portrait
var face=[0,0,0]
var radio
var club
var patrol
var rudder=0.
const EMPTY_KIT=[0,0,0,0,0,0,0,0,0,0]
var kit=EMPTY_KIT.duplicate()
var engine=AudioStreamPlayer.new()
var muted=false
var wheel
var slip=0.
var park
var parked=-1

var free_rotation=false
func configure_display():
	if OS.get_name()=="Android":
		DisplayServer.screen_set_orientation(DisplayServer.SCREEN_SENSOR if free_rotation else DisplayServer.SCREEN_LANDSCAPE)
	adapt_view()
func adapt_view():
	var ratio=get_viewport().get_visible_rect().size.aspect()
	cam.keep_aspect=Camera3D.KEEP_WIDTH if ratio<1. else Camera3D.KEEP_HEIGHT
	if hud:
		if phone:phone.prefs.finish(phone);phone.pointer=-99
		hud.bindings.clear()
		hud.fire=false
		hud.brake=false
		hud.joy=Vector2.ZERO
		hud.buttons.clear()
		hud.queue_redraw()
	if flight and flight.tilt:flight.zero=flight.gravity()
var fx
var powertrain
const Cape=preload("res://headland.gd")
var cape
var airspace
var ridge
var doors
var wash
var studio
var floor_no=7
var atlas
var bays
var weather
var funnel
var anchorage
var moorings=[]
var phone
var beach
var flight
var shore
var controls
var depot
const Sites=preload("res://sites.gd")
var sites
var streets
var rig
var carry=false
var recoil=0.
func _ready():
	test="--test" in OS.get_cmdline_user_args() or "--network-test" in OS.get_cmdline_user_args()
	if not test:
		var profile=ConfigFile.new()
		if profile.load(progress_file())==OK:
			floor_no=clampi(profile.get_value("city","floor_no",7),5,7)
		else:floor_no=randi_range(5,7)
	Engine.max_fps=60
	art=preload("res://art.gd").new(self)
	rig=preload("res://rig.gd").new(self)
	portrait=preload("res://portrait.gd").new(self)
	sea=art.setup()
	art.world()
	for j in 2:art.facility(ground(SERVICES[j]),j)
	art.archipelago(PLOTS.slice(0,6),HOMES)
	ridge=preload("res://heights.gd").new(self)
	art.spruce.finish(self)
	cape=Cape.new(self)
	art.night_lamps()
	art.intersections()
	art.env.fog_density=.00185
	wheel=art.resort()
	for i in 5:ships.append(art.freighter(i))
	cam.fov=65
	cam.far=850
	cam.near=.08
	add_child(cam)
	player=art.person()
	add_child(player)
	for k in TITLES.size():
		if k in RETIRED:
			fleet.append(null)
			continue
		var obj=art.vehicle(k)
		if is_boat(k):preload("res://boarding.gd").fit(art,obj,k)
		add_child(obj)
		obj.hide()
		fleet.append(obj)
	patrol=preload("res://patrol.gd").new(self)
	for point in TARGETS:
		var d=patrol.quadcopter()
		d.position=ground(point,3)
		drones.append(d)
		hp_list.append(3)
		cooldown.append(0.)
	for i in 42:
		var w=art.person(1+i%7,[i%4,(i/2)%4,(i/3)%4,3],true)
		add_child(w)
		walkers.append(w)
		patrol.register(i,w)
		var c=art.vehicle(CARS[i%CARS.size()],true)
		add_child(c)
		traffic.append(c)
		preload("res://detailing.gd").prepare(c,fleet[CARS[i%CARS.size()]])
		var road=i%7
		var sense=1 if i%2==0 else -1
		var p=Vector2(fposmod(i*173+43,895)-447,-96*road+sense*5.6)
		if i==0:p.x=17
		if i==7:p.x=61
		if i>=21:p=Vector2((road-3)*96-sense*5.6, -70-road*89)
		if i>=28:
			p=Vector2(1440+fposmod(i*173+43,895)-447,-96*road+sense*5.6)
			if i in [28,29,30,31]:p=Vector2(495+(i-28)*119,(-96 if i<30 else -576)+sense*5.6)
		traffic_points.append(p)
	art.showroom()
	art.businesses(DOORS,STORES,STATIONS)
	art.studio()
	blue=preload("res://marine.gd").new(self)
	club=preload("res://club.gd").new(self)
	art.box(Vector3.ZERO,Vector3(2.4,1.8,2.4),Color("fa6726"))
	for i in [-.79,.79]:art.box(Vector3(i,0,0),Vector3(.2,1.85,2.44),Color("ffefc2"))
	cargo=art.part(self)
	cargo.hide()
	for i in 9:
		var boat=art.vehicle(3+i%3)
		add_child(boat)
		boat.position=Vector3(i*91-365,-.36,44+(i%3)*6)
		boat.rotation.y=-.4+i*.2
		moorings.append(boat)
	art.tube(Vector3.ZERO,.085,6.,Color("ffba31"))
	art.tube(Vector3.UP*3.1,.94,1.3,Color("ffdb47"),Basis.IDENTITY,6,.02)
	marker=art.part(self)
	beam=MeshInstance3D.new()
	beam.mesh=BoxMesh.new()
	var glow=StandardMaterial3D.new()
	glow.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	glow.albedo_color=Color("ffdb74")
	beam.material_override=glow
	add_child(beam)
	beam.hide()
	make_sound(sound,0)
	make_sound(reward,1)
	add_child(engine)
	powertrain=preload("res://powertrain.gd").new(self)
	for k in TITLES.size():motor_sounds.append(motor(k) if is_boat(k) else null)
	lights=SpotLight3D.new()
	lights.light_color=Color("f7f6d9")
	lights.spot_angle=32
	lights.spot_range=36
	lights.light_energy=5.
	add_child(lights)
	lights.hide()
	settings.load("user://options.cfg")
	phone=preload("res://phone.gd").new(self)
	beach=preload("res://beach.gd").new(self)
	flight=preload("res://expedition.gd").new(self)
	shore=preload("res://shore.gd").new(self)
	radio=preload("res://radio.gd").new(self)
	night=false
	evening=false
	evening_light()
	nick=settings.get_value("user","nick",nick)
	muted=settings.get_value("user","mute",false)
	AudioServer.set_bus_mute(0,muted)
	controls=preload("res://controls.gd").new(self)
	fx=preload("res://acoustics.gd").new(self)
	weather=preload("res://weather.gd").new(self)
	wash=preload("res://wash.gd").new(self)
	funnel=preload("res://waterspout.gd").new(self)
	anchorage=preload("res://anchorage.gd").new(self)
	weather.moorings=moorings
	park=preload("res://promenade.gd").new(self)
	bays=preload("res://garages.gd").new(self)
	doors=preload("res://doorways.gd").new(self)
	studio=preload("res://studio.gd").new(self)
	atlas=preload("res://atlas.gd").new(self)
	depot=preload("res://depot.gd").new(self)
	streets=preload("res://streets.gd").new(self)
	airspace=preload("res://airspace.gd").new(self)
	sites=Sites.new(self)
	art.grove.finish(self,art.spruce.clusters)
	art.grove.detail(controls.value[3])
	restore()
	hud=preload("res://hud.gd").new()
	hud.g=self
	add_child(hud)
	hud.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	free_rotation=settings.get_value("user","rotation",false)
	get_viewport().size_changed.connect(adapt_view)
	configure_display()
	if OS.get_name()=="Android":print("SCM_CITY_READY")
	if "--test" in OS.get_cmdline_user_args():self_test()
	if "--network-test" in OS.get_cmdline_user_args():network_test()
	if "--capture" in OS.get_cmdline_user_args():
		test=true
		capture()

func make_sound(node,kind):
	add_child(node)
	var wav=AudioStreamWAV.new()
	wav.format=AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate=22050
	var samples=PackedByteArray()
	var n=[4200,7600][kind]
	samples.resize(n*2)
	for i in n:
		var t=float(i)/22050
		var value=0.
		match kind:
			0:value=(randf_range(-.7,.7)+.3*sin(650*t))*exp(-22*t)
			1:value=.28*sin(t*TAU*(720 if t<.1 else 1050))*exp(-5*t)
		samples.encode_s16(i*2,int(value*32000))
	wav.data=samples
	node.stream=wav

func ground(pt,h=0.):
	if Sites.deck(pt):return Vector3(pt.x,Sites.height(pt)+h,pt.y)
	if Cape.local(pt) and pt.y<Cape.beach(pt.x)+1.:return Vector3(pt.x,h+Cape.floor_at(pt),pt.y)
	return Vector3(pt.x,h+(ridge.level(pt) if ridge and pt.y< -766 else art.urban.ledge(pt) if art else 0.),pt.y)
func forward(a):
	return Vector2(sin(a),-cos(a))
func mode():
	return int(is_boat(v))
func goal():
	if house>=0:return room_center(house)+Vector2(0,6)
	if inside:return ROOM+Vector2(0,9)
	if tour>=0:return TOUR[tour]
	if mission():
		var a=POINTS[job][stage]
		return TARGETS[a] if job==1 else a
	return (SEA if is_boat(v) else LAND)[step[mode()]]
func note(s):
	message=s
	msg_time=2.8
func save_game():
	if funnel and (funnel.trapped or shore.climb.active):return
	if depot and depot.active:return
	if online or ws!=null or (test and not testing_save) or "--capture" in OS.get_cmdline_user_args():return
	var cfg=ConfigFile.new()
	for k in ["pos","facing","yaw","cash","own","step","laps","v","last_car","hp","job","stage","timer","records","completed","kills","inside","closet","outfit","guns","weapon","ammo","armor","cans","tanks","avatar","house","residence","properties","tour","kit","intake","penalty","cause","face"]:
		cfg.set_value("city",k,get(k))
	cfg.set_value("city","car_colors",finish.chosen)
	studio.store(cfg)
	var screens_off=[]
	for i in ridge.screens:
		if not ridge.screens[i].visible:screens_off.append(i)
	cfg.set_value("city","screens_off",screens_off)
	phone.store(cfg)
	cfg.set_value("city","slots",bays.places)
	if streets:cfg.set_value("sky","helipad",[streets.pad,streets.bearing])
	cfg.set_value("city","pets",park.pets.inventory())
	flight.store(cfg)
	shore.store(cfg)
	weather.store(cfg)
	cfg.set_value("sky","temporary_boat",anchorage.taken)
	var path=progress_file()
	if cfg.save(path+".tmp")!=OK or DirAccess.rename_absolute(path+".tmp",path)!=OK:
		note("Не удалось сохранить игру. Проверь свободное место")
var testing_save=false
func progress_file():
	return "user://test.cfg" if test else "user://progress.cfg"
func restore():
	var cfg=ConfigFile.new()
	if not test or testing_save:cfg.load(progress_file())
	intake=cfg.get_value("city","intake",-1)
	penalty=cfg.get_value("city","penalty",0)
	cause=cfg.get_value("city","cause","")
	kit=cfg.get_value("city","kit",EMPTY_KIT.duplicate())
	face=cfg.get_value("city","face",[0,0,0])
	avatar=cfg.get_value("city","avatar",0)
	house=cfg.get_value("city","house",-1)
	residence=cfg.get_value("city","residence",0)
	properties=cfg.get_value("city","properties",[0])
	tour=cfg.get_value("city","tour",-1)
	guns=cfg.get_value("city","guns",[0])
	weapon=cfg.get_value("city","weapon",0)
	ammo=Arsenal.checked(cfg.get_value("city","ammo",[]),guns)
	if ammo.is_empty():ammo=Arsenal.initial(guns)
	reload_time=0.
	cans=cfg.get_value("city","cans",0)
	armor=cfg.get_value("city","armor",0)
	tanks=cfg.get_value("city","tanks",FULL.duplicate())
	while tanks.size()<TITLES.size():tanks.append(100.)
	job=cfg.get_value("city","job",-1)
	stage=cfg.get_value("city","stage",0)
	timer=cfg.get_value("city","timer",0.)
	records=cfg.get_value("city","records",[0.,0.,0.])
	completed=cfg.get_value("city","completed",[0,0,0])
	kills=cfg.get_value("city","kills",0)
	closet=cfg.get_value("city","closet",[0,4,8,12,15])
	outfit=cfg.get_value("city","outfit",[0,0,0,0])
	change_clothes()
	inside=cfg.get_value("city","inside",false)
	pos=cfg.get_value("city","pos",Vector2.ZERO)
	facing=cfg.get_value("city","facing",1.405)
	yaw=cfg.get_value("city","yaw",facing)
	own=cfg.get_value("city","own",[0,3]).duplicate()
	var refund=retire(own)
	finish.restore(self,cfg)
	if blue.chosen not in own:blue.chosen=3
	cash=cfg.get_value("city","cash",5000)+refund
	step=cfg.get_value("city","step",[0,0])
	laps=cfg.get_value("city","laps",[0,0])
	last_car=cfg.get_value("city","last_car",0)
	if last_car not in CARS or last_car not in own:last_car=0
	hp=cfg.get_value("city","hp",100)
	parked=-1
	v=-1
	var previous=cfg.get_value("city","v",-1)
	set_vehicle(last_car if previous in RETIRED else previous)
	flight.resume_pad(cfg)
	if streets:
		var apron=cfg.get_value("sky","helipad",[streets.BASE,PI/2])
		if apron is Array and apron.size()==2 and apron[0] is Vector2 and typeof(apron[1]) in [TYPE_INT,TYPE_FLOAT]:streets.relocate(apron[0],apron[1])
	phone.load_state(cfg)
	bays.restore(cfg.get_value("city","slots",{}))
	studio.restore(cfg)
	var screens_off=cfg.get_value("city","screens_off",[])
	for i in ridge.screens:ridge.screens[i].visible=i not in screens_off
	doors.restore()
	park.pets.restore(cfg.get_value("city","pets",[[0],0 if settings.get_value("park","pet",false) else -1]))
	shore.restore(cfg)
	weather.restore(cfg)
	anchorage.restore(cfg)
	yaw=cfg.get_value("city","yaw",facing)
	hp_list.fill(3)
	cooldown.fill(0.)
	if refund:note("Возврат за снятые с продажи авто   +%d E"%refund)
func _exit_tree():
	if radio:radio.stop()
func _notification(what):
	if depot and depot.active and what in [NOTIFICATION_WM_GO_BACK_REQUEST,NOTIFICATION_APPLICATION_PAUSED]:
		depot.suspended=not depot.suspended if what==NOTIFICATION_WM_GO_BACK_REQUEST else true
		hud.panel("")
		if what==NOTIFICATION_APPLICATION_PAUSED:radio.disconnect_audio()
		return
	if flight and flight.phase and what in [NOTIFICATION_WM_GO_BACK_REQUEST,NOTIFICATION_APPLICATION_PAUSED]:
		if what==NOTIFICATION_APPLICATION_PAUSED:
			flight.suspended=true
			hud.panel("")
			radio.disconnect_audio()
		else:flight.cmd("pause")
		return
	if what==NOTIFICATION_APPLICATION_RESUMED and radio:radio.reconnect_audio()
	if what==NOTIFICATION_APPLICATION_PAUSED or what==NOTIFICATION_WM_CLOSE_REQUEST:
		if powertrain:powertrain.stop()
		if radio:radio.disconnect_audio()
		if hud and hud.page=="phone":phone.prefs.finish(phone);phone.pointer=-99
		if hud and hud.page=="" and not online:hud.panel("resume" if club.active or blue.sea.active else "menu")
		save_game()
	if what==NOTIFICATION_WM_GO_BACK_REQUEST and hud:
		if hud.page=="phone":phone.back();return
		hud.panel(("resume" if club.active or blue.sea.active else "menu") if hud.page=="" else "")

func set_vehicle(k):
	if airspace:
		if airspace.airborne and k<0 and hp>0 and v in CARS:return
		airspace.reset()
	if k in RETIRED:return
	cabin.leave(self)
	if park:park.work=0.
	slip=0.
	shore.reset()
	ridge.preview=false
	powertrain.stop()
	engine.stop()
	if k<0 and radio:radio.stop()
	if club.active:club.exit()
	blue.reset()
	rudder=0.
	speed=0.
	vertical=0.
	jump=0.
	if v in CARS:
		preload("res://detailing.gd").lamps(fleet[v],false,false,night)
	if v>=0 and not is_boat(v) and k<0 and not online:
		parked=v
		var old=v
		v=-1
		var safe=exit_point(pos,facing)
		v=old
		if safe==null:
			note("Нет места для выхода. Отъедь от препятствия")
			return
		pos=safe
		fx.hit("lock",.58,1.-.016*(old%5))
		if shore.wading(pos):shore.enter()
	v=k
	aiming=false
	if skipper:
		skipper.queue_free()
		skipper=null
	if v>=0:
		phone.tracked=false
		engine.stream=motor_sounds[v]
		parked=-1
		if is_boat(v):
			skipper=portrait.make(avatar,outfit,face)
			fleet[v].add_child(skipper)
			blue.board()
	if v>=0 and not is_boat(v):last_car=v
	for i in fleet.size():
		if fleet[i]:fleet[i].visible=i==v or i==parked
	player.visible=v<0
	yaw=facing
	pitch=.105 if v<0 else (.26 if is_boat(v) else .138)
func ride(k):
	if k in RETIRED:return
	if shore.swimming or shore.push>0:return
	if k<0 and is_boat(v) and not online:
		shore.leave()
		return
	if on_wheel:return
	if house>=0:return
	if (inside or flight.metric(pos)<1.) and is_boat(k):
		note("Лодки доступны на набережной")
		return
	if is_boat(k) and not is_boat(v) and not shore.launch_site(pos) and (pos.y<10. or not on_land(pos.x)):
		note("Подойди к воде у набережной")
		return
	if is_boat(v) and not is_boat(k) and (pos.y>43 or not on_land(pos.x)):
		note("Для высадки вернись к берегу")
		return
	if k>=0 and not own.has(k) and cash<COST[k]:
		note("Не хватает %d E"%(COST[k]-cash))
		return
	hud.panel("")
	if online:
		send_state()
		send({"t":"ride","i":k})
		return
	if k>=0 and not own.has(k):
		cash-=COST[k]
		own.append(k)
		if not test:reward.play()
	if inside:visit(false)
	msg_time=0.
	if is_boat(k):blue.chosen=k
	if is_boat(k) and not is_boat(v):
		pos.y=Cape.beach(pos.x)+art.HULL[k][0]*.5+3. if shore.launch_site(pos) else 33.
		facing=PI
	if is_boat(v) and not is_boat(k):
		if absf(pos.x+58)<8 and pos.y<42:pos=Vector2(-58,24)
		else:pos.y=14
		facing=0.
	if is_boat(k) and Cape.local(pos) and pos.y<Cape.beach(pos.x)+art.HULL[k][0]*.5:pos.y=Cape.beach(pos.x)+art.HULL[k][0]*.5+3.
	if is_boat(k) and absf(pos.x+58)<4.4 and pos.y<38:pos=Vector2(-53.,33.)
	if k in [5,13]:pos.y=maxf(33,pos.y)
	if is_boat(k) and absf(pos.x-119)<16 and pos.y<62:pos.x=101
	if k in CARS and v<0 and Cape.local(pos):
		var lot=cape.lot(pos)
		if lot>=22 and lot in properties:
			pos=ridge.bay(lot)
			facing=PI
		else:
			pos.y=Cape.street(pos.x)
			facing=-PI*.5
	elif k in CARS and v<0 and pos.y< -766. and ridge.valid(pos,true):
		var bay=ridge.lot_at(pos)
		if bay>=6 and bay in properties:
			pos=ridge.bay(bay)
			facing=PI
		elif pos.x<930:
			var slots=ridge.north.slots(pos)
			if slots:
				pos=slots[0][0]
				facing=slots[0][1]
			elif absf(pos.x+288.)>22.:
				var lane=ridge.north.sample(pos)
				if lane.w<150:pos=Vector2(lane.x,lane.z)
		elif absf(pos.y-ridge.ROAD)<12:
			pos.y=ridge.ROAD+5.
			facing=PI*.5 if pos.x<1448 else -PI*.5
		elif pos.y>ridge.ROAD:pos.x=ridge.RAMP
	if k>=0 and not is_boat(k) and (v<0 or is_boat(v)) and flight.metric(pos)>1. and pos.y>=-766 and not Cape.local(pos):
		if art.urban.region(pos):
			var projection=atlas.project(pos)
			pos=projection[0]
			var delta_road=projection[1][1]-projection[1][0]
			facing=atan2(delta_road.x,-delta_road.y)
			set_vehicle(k)
			save_game()
			return
		var line=pos.snapped(Vector2(96,96))
		if absf(pos.y-line.y)<absf(pos.x-line.x) or pos.y>9:
			pos.y=clampf(line.y,-761,6)
			if absf(pos.y)<1:pos.y=2
		else:pos.x=clampf(line.x,966,1914) if pos.x>720 else clampf(line.x,-474,474)
	set_vehicle(k)
	save_game()
func exit_point(center,az,width=2.,length=3.35):
	var across=forward(az+PI*.5)
	for along in [0.,1.,-1.,length,-length]:
		for side in [1.,-1.]:
			var p=center+forward(az)*along+across*width*side
			if not legal(p) or not clear_path(center,p):continue
			var ok=true
			for c in traffic_points:
				if c.distance_to(p)<3.15:ok=false
			if ok:return p
	return null
func legal(p):
	if not online and preload("res://forecourt.gd").blocked(p,STATIONS,is_boat(v),v>=0):return false
	if anchorage and is_boat(v) and anchorage.blocked(p,art.HULL[v][1]+.5):return false
	if (is_boat(v) or shore.swimming) and preload("res://shipping.gd").obstructed(self,p):return false
	if streets and not streets.clear(p,v>=0):return false
	if sites and Sites.region(p):
		if is_boat(v):
			if not Sites.water_clear(p,art.HULL[v][1]+.65):return false
		elif shore.swimming:
			if not Sites.water_clear(p,.33):return false
		else:
			var r=.4 if v<0 else 1.24
			if not sites.clear(p,r):return false
			if Sites.AIRFIELD.has_point(p):return true
			if Sites.deck(p):return Sites.on_walk(p,r)
	if not online and absf(p.x-SERVICES[1].x)<12. and absf(p.y-SERVICES[1].y)<18.5:
		if v<0:return preload("res://precinct.gd").access(p-SERVICES[1])
		return p.y>SERVICES[1].y+13.75
	if shore.swimming and p.y>=18. and (p.y<200 or flight.metric(p)>.95):return true
	if house>=0:return doors.path(house,p)
	if bays and not inside and not online and not is_boat(v) and bays.apron(p):return true
	if doors and not inside and v<0 and not online:
		var lot=doors.nearby(p)
		if lot>=0 and p.y-room_center(lot).y<16.2:return doors.path(lot,p)
	if inside:
		if absf(p.x)>12 or absf(p.y-ROOM.y)>9.7:return false
		for i in 3:
			if p.distance_to(ROOM+Vector2((i-1)*7,-2))<2.86:return false
		return true
	if is_boat(v) and not online and not shore.allowed(p):return false
	if not online and not is_boat(v) and p.x>=-480. and p.x< -477. and absf(p.y)<=8.45:return true
	if not online and not is_boat(v) and Cape.local(p):return cape.valid(p,v<0)
	if not is_boat(v) and p.y>200:return flight.metric(p)<(.985 if v<0 else .955)
	if not online and p.y< -766 and not is_boat(v) and ridge.valid(p,v<0):return true
	if not is_boat(v) and p.y< -766:
		if p.y>=-777 and minf(absf(p.x),absf(p.x-1440.))<=480.:return true
		return p.y>=-872 and (absf(p.x+288)<20 or absf(p.x-1536)<20)
	if v<0 and blue.on_pier(p):return true
	if is_boat(v) and absf(p.x+58)<4.4 and p.y<38:return false
	if is_boat(v) and absf(p.x-119)<(15 if v in [5,13] else 11) and absf(p.y-45)<(15 if v in [5,13] else 11):return false
	if is_boat(v) and online:return flight.metric(p)>=1.056 and p.y>=(32 if v in [5,13] else 28)
	if is_boat(v):return max(abs(p.x),abs(p.y))<999990.
	if 477.5<=p.x and p.x<=962.5 and p.y>=-766. and minf(absf(p.y+96.),absf(p.y+576.))<7.6:return true
	if 480.<p.x and p.x<960. and p.y>=-766.:
		var half=8.95 if v<0 else 7.6
		return absf(p.y+96)<half or absf(p.y+576)<half
	if art.urban.region(p):
		return art.urban.clear(p,.44 if v<0 else 1.18)
	if v<0:
		if park and park.index(p)>=0:return park.clear(p)
		var tile=Vector2(fposmod(p.x,96),fposmod(p.y,96))
		var e=Vector2(minf(tile.x,96-tile.x),minf(tile.y,96-tile.y))
		if p.y<0 and (e.distance_to(Vector2(10,10))<.46 or e.distance_to(Vector2(8.42,8.46))<.47):return false
		if p.y<0:
			for j in [14,37,61,82]:
				if tile.distance_to(Vector2(j,85))<.6 or tile.distance_to(Vector2(j,11))<.55 or tile.distance_to(Vector2(11,j))<.55 or tile.distance_to(Vector2(85,j))<.55:return false
	if not online and v in CARS:return (on_land(p.x) or (p.y<0 and minf(absf(p.x),absf(p.x-1440.))<=480.)) and shore.lane(p)
	if v<0 and on_land(p.x) and (0<=p.y and p.y<=18 or p.y>18 and p.y<=29. and shore.strip(p.x)):return true
	var margin=16. if v<0 else 8.5
	return (on_land(p.x) or (p.y<0 and minf(absf(p.x),absf(p.x-1440.))<=480.)) and p.y>=-766 and p.y<=(18 if v<0 else 8.5) and (abs(p.x-snappedf(p.x,96))<=margin or abs(p.y-snappedf(p.y,96))<=margin)
func clear_path(a,b):
	for i in 30:
		if not legal(a.lerp(b,float(i)/30)):return false
	return true

func drive(dt,stick):
	if stick.length()>.02:ridge.preview=false
	if intake>=0:return
	if doors.tick(dt):return
	if park and park.tick(dt,stick):return
	if shore.swimming or shore.push>0:
		shore.tick(dt,stick)
		return
	if blue.seated:
		speed=0.
		rudder=0.
		return
	var sensitivity=lerpf(1.,.51,clampf(absf(speed)/50.,0.,1.)) if v in CARS else 1.
	rudder=move_toward(rudder,stick.x*sensitivity,dt*(4.6 if absf(stick.x)<.01 else 3.2))
	var dir
	if v==-1:
		if hud.action=="jump" and jump==0:vertical=6.9
		vertical-=18*dt
		jump=maxf(0,jump+vertical*dt)
		if jump==0:vertical=0.
		dir=forward(yaw)*(-stick.y)+forward(yaw+PI/2)*stick.x
		var run=0. if Input.is_key_pressed(KEY_SHIFT) else smoothstep(.72,1.,stick.length())
		speed=minf(dir.length(),1.)*lerpf(2.65,7.6,run)
		if dir.length()>.05:facing=lerp_angle(facing,atan2(dir.x,-dir.y),minf(1,dt*15))
		if shot>-.2 or hud.fire or aiming:facing=yaw
		dir=dir.normalized()
	else:
		var gas=-stick.y
		var top=SPEED[v]
		var accel=[12,10,19,8,14,6,16,10,20,13,24,21,15,7][v]
		if hud.fire:gas=1.
		var beach_drag=0.
		if v in CARS and not online and pos.y>15. and pos.y<32.:
			beach_drag=smoothstep(19.,25.,pos.y)
			top=lerpf(minf(14.,top),3.7,beach_drag)
			accel=lerpf(accel,3.,beach_drag)
		if v in CARS and not online:
			var rough=art.urban.region(pos) and art.urban.clearance(pos)>1.8
			if pos.y< -777. and pos.x<900. and absf(pos.x+288.)>24.:
				rough=ridge.north.sample(pos).w>116. and not ridge.north.apron(pos) and ridge.north.lot_at(pos)<0
			if ridge.meadow(pos):rough=true
			if rough:
				top=minf(top,16. if v==1 else 11.)
				accel*=.57
		if hud.brake:gas=0. if v in CARS and controls.value[4]==2 else -1.
		if gas*speed<0:accel*=2.6
		var target_speed=top*gas*(lerpf(.32,.68,beach_drag) if gas<0 else 1.)
		var force=accel if absf(gas)>.05 else 5.
		if absf(speed)>top:force=maxf(force,22.)
		if gas==0. and hud.brake:force=17.
		speed=move_toward(speed,target_speed,force*dt)
		var steering=[1.93,1.7,2.1,1.35,1.6,.79,1.5,1.56,1.22,1.91,2.14,2.58,1.34,.72][v]
		var drift=smoothstep(4.,15.,speed)*rudder if v in CARS else 0.
		slip=lerpf(slip,drift*(.79 if hud.brake else .19),1.-exp(-dt*(6. if hud.brake else 4.)))
		facing+=dt*(rudder*steering*clampf(speed*.25,-1,1)+slip*.67)
		dir=forward(facing-slip)
		if auto_camera<0:yaw=lerp_angle(yaw,facing,minf(1,dt*4.8))
	if v>=0 and not online and tanks[v]<=0.:speed=0.
	var move=dir*dt*speed
	var prev=pos
	if not online and v in CARS:shore.roll(move,dt)
	elif not online and is_boat(v):shore.sail(move)
	else:
		if legal(pos+Vector2(move.x,0)):pos.x+=move.x
		if legal(pos+Vector2(0,move.y)):pos.y+=move.y
	if v<0:speed=prev.distance_to(pos)/maxf(.0001,dt)
	if v<0 and not online:doors.crossing()
	if v>=0 and not is_boat(v) and not online:
		for car in traffic_points:
			if pos.distance_to(car)<3.75 and pos.distance_squared_to(car)<prev.distance_squared_to(car):
				pos=prev
				speed=0.
				break
	if v>=0 and not online:
		tanks[v]=maxf(0.,tanks[v]-prev.distance_to(pos)*100./REACH[v])
	if v<0 and not inside and not online and not shore.swimming and (shore.wading(pos) or (pos.y>200 and not Sites.deck(pos) and flight.metric(pos)>.979)):
		shore.enter()
	if prev.distance_to(pos)<move.length()*.6 and v>=0:speed*=.32
	if inside:return
	if tour>=0:
		if v in CARS and pos.distance_to(goal())<13:
			tour+=1
			if tour==TOUR.size():
				tour=-1
				earn(6900)
				note("Два моста  •  +6 900 E")
			save_game()
		return
	if mission():
		timer+=dt
		if (job==0 and not is_boat(v) and pos.distance_to(goal())<8) or (job==2 and is_boat(v) and pos.distance_to(goal())<15):advance()
		return
	if not online and pos.distance_to(goal())<(14 if is_boat(v) else 9):
		var m=mode()
		step[m]=(step[m]+1)%6
		if step[m]==0:laps[m]+=1
		earn(2000 if step[m]==0 else 500)
func earn(amount):
	cash+=amount
	note("+ %d E"%amount)
	if not test:reward.play()
	save_game()

func pose(body,angle,walk,aim=false,dt=.016):
	body.rotation.y=-angle
	var ap=body.get_meta("ap")
	var clip="Walk" if absf(walk)>.01 else "Idle"
	if ap.current_animation!=clip:ap.play(clip,.17)
	var stride=clampf(absf(walk)/maxf(.75,1.24*body.scale.y),.56,2.52) if clip=="Walk" else .93
	if (body==player or body==model) and clip=="Walk":
		# Two foot contacts per animation loop. Lengthen the stride into a run.
		var gait=smoothstep(2.55,6.,walk)
		var cadence=lerpf(1.02,1.87,gait)*clampf(walk/1.82,.33,1.)
		stride=ap.current_animation_length*cadence
	ap.advance(dt*stride)
	if body==player and v<0 and fx and park:fx.footfall(ap,clip=="Walk")
	if body==player or body.position.distance_squared_to(player.position)<169.:
		portrait.expression(body,clock,aim)
		if body==player and v<0 and not aim and clip=="Idle" and not hud.page and not shore.swimming:
			var sk=body.get_meta("sk")
			var breathe=sin(clock*1.63)
			art.turn_bone(sk,"Spine",Vector3.RIGHT,.008*breathe)
			art.turn_bone(sk,"Head",Vector3.UP,.115*sin(clock*.81)*smoothstep(.1,.92,sin(clock*.61)))
			art.turn_bone(sk,"Head",Vector3.RIGHT,-.011*breathe)
	if absf(walk)>2.7:
		var sk=body.get_meta("sk")
		var run=smoothstep(2.7,6.,absf(walk))
		art.turn_bone(sk,"Spine",Vector3.RIGHT,.21*run)
		for side in ["Left","Right"]:
			art.turn_bone(sk,side+"ForeArm",Vector3.RIGHT,-.91*run)
			var lift=0.
			if body==player or body==model:
				var phase=TAU*ap.current_animation_position/ap.current_animation_length
				lift=sin(phase)*(1. if side=="Left" else -1.)
				art.turn_bone(sk,side+"UpLeg",Vector3.RIGHT,-lift*.28*run)
				if not aim and (body==model or not carry):art.turn_bone(sk,side+"Arm",Vector3.RIGHT,lift*.21*run)
			art.turn_bone(sk,side+"Leg",Vector3.RIGHT,(.23+.28*maxf(0.,-lift))*run)
	if body==player and body.has_meta("gun"):
		var visible_gear=not (inside or house>=0 or shore.swimming or on_wheel or intake>=0 or club.active or beach.action>=0 or (park and park.work>0) or flight.phase)
		if visible_gear:
			var loading=reload_time>0. and carry
			var motion=sin(PI*reload_time/[1.06,1.56,1.38][weapon]) if loading else .0
			rig.hold(body,weapon,1 if loading else 2 if aim else (1 if carry else 0),dt,-pitch,recoil if not loading else .0,motion)
		else:
			body.get_meta("gun").hide()
			for strap in body.get_meta("webbing",[]):strap.hide()
func animate(dt):
	recoil=move_toward(recoil,0.,dt*9.)
	flight.world.frame(clock)
	art.grove.update(cam.position)
	if hp<=0 and intake<0:admit(false,"Травма")
	blue.pier_tick()
	anchorage.update()
	if v<0:
		player.position=ground(pos,(.295 if house>=0 else .11 if inside or pos.y>8 or (absf(pos.x-snappedf(pos.x,96))>8 and absf(pos.y-snappedf(pos.y,96))>8) else .013)+jump)
		player.position.y+=doors.height()
		if not inside and doors.nearby(pos)>=0:player.position.y+=.16
		if not inside and house<0:player.position.y+=shore.elevation(pos)+(0. if shore.swimming else art.road_height(pos))
		pose(player,facing,0. if shore.afloat() else speed,shot>-.24 or aiming,dt)
		shore.frame(dt)
		if park:park.pose()
	else:
		fleet[v].position=ground(pos,.012) if not is_boat(v) else Vector3(pos.x,(-.28 if v==11 else -.33)+weather.wave(pos),pos.y)
		fleet[v].rotation=Vector3(0,-facing,0)
		if v in CARS:
			roll(fleet[v],speed*dt,art.RADIUS[v],rudder)
			var braking=hud.brake or hud.input_axis().y>.35
			preload("res://detailing.gd").lamps(fleet[v],braking and speed>-.25,speed<-.25,night)
			var load_ratio=clampf(absf(speed)/24.,0.,1.)
			fleet[v].rotation.z=-.064*rudder*load_ratio
			shore.suspension(fleet[v])
			if Sites.deck(pos):
				var z=forward(facing).y
				fleet[v].rotation.x+=atan((Sites.height(pos+Vector2(0,z))-Sites.height(pos-Vector2(0,z)))*.5)
			fleet[v].position.y+=art.road_height(pos)
			fleet[v].rotation.x+=art.incline(pos,forward(facing))
			if pos.y< -766 or art.urban.outside(pos) or Cape.local(pos):
				var edge=forward(facing)
				fleet[v].rotation.x+=atan((ridge.level(pos+edge*1.65)-ridge.level(pos-edge*1.65))/3.3)
				var right=Vector2(-edge.y,edge.x)
				fleet[v].rotation.z+=atan((ridge.level(pos+right*1.3)-ridge.level(pos-right*1.3))/2.6)
			if not online:airspace.jump(fleet[v],dt)
		if is_boat(v):
			if fleet[v].has_meta("screw"):fleet[v].get_meta("screw").rotate_z(dt*(1.9+speed*2.7))
			fleet[v].rotation.z=-rudder*clampf(speed*.006,-.08,.21)
			fleet[v].rotation.x=speed*.0015
			weather.rock(fleet[v],pos,facing)
			shore.trim(fleet[v],pos,v,facing)
	if not test and v in CARS:powertrain.tick(v,dt)
	if not test and is_boat(v) and not blue.seated and not blue.sea.active and not engine.playing:engine.play()
	if (v<0 or blue.seated or blue.sea.active) and engine.playing:engine.stop()
	if is_boat(v):
		var load_factor=clampf(absf(speed)/SPEED[v],0.,1.)
		var rpm=load_factor
		engine.pitch_scale=lerpf(engine.pitch_scale,.81+1.79*rpm,clampf(dt*9.,0.,1.))
		engine.volume_db=-5.+load_factor*4.-(14. if radio.duck else 0.)
	lights.visible=night and v in CARS
	if lights.visible:
		lights.position=ground(pos+forward(facing)*2.8,1.15)
		lights.rotation=Vector3(-.14,-facing,0)

	sea.material_override.set_shader_parameter("wake_center",pos)
	sea.material_override.set_shader_parameter("swimming",Vector2(shore.power if shore.afloat() and shore.depth<.32 else .0,shore.phase))
	sea.material_override.set_shader_parameter("heading",forward(facing))
	sea.material_override.set_shader_parameter("thrust",clampf(speed*.083,0.,1.) if is_boat(v) else 0.)
	sea.position=Vector3(pos.x,-.43,pos.y)
	bays.frame()
	atlas.frame()
	marker.position=ground(goal(),3.2+sin(clock*3)*.35)
	marker.visible=not inside and intake<0 and atlas.name==""
	cargo.visible=mission() and job==2 and stage in [1,2,3]
	if cargo.visible:cargo.position=ground(goal(),.4+sin(clock*2)*.15)
	if intake<0 and not online and hurt<=-4 and hp<100:
		heal+=dt
		if heal>=.5:
			hp=mini(100,hp+2)
			heal=0.
	art.bulbs.set_shader_parameter("phase",fposmod(clock,24.))
	street_tick(dt)
	beach.frame(dt)
	patrol.tick(dt)
	if is_boat(v) and blue.frame(dt):return
	if on_wheel:
		wheel_camera()
		return
	update_camera(dt)
func street_tick(dt):
	streets.tick(dt)
	for i in traffic_points.size():
		var walk_dir=1 if i%2==0 else -1
		var vertical_street=i>=21 and i<28
		var point=traffic_points[i]
		var along=Vector2.DOWN*walk_dir if vertical_street else Vector2.RIGHT*walk_dir
		var stop=fposmod(-point.dot(along),96.)
		var red=not art.urban.region(point) and not (point.x>480 and point.x<960) and fposmod(clock+(12. if vertical_street else 0.),24.)>=9.
		var meters=dt*(8+i%4)
		if red and stop>=13:meters=minf(meters,maxf(0.,stop-13.))
		var ahead=point+along*meters
		if vertical_street:
			if ahead.y>0:ahead.y=-573
			if ahead.y< -575:ahead.y=-1
		elif i in [28,29,30,31]:
			if ahead.x>1912:ahead.x=-469
			if ahead.x< -471:ahead.x=1910
		elif i>=28:
			if absf(ahead.x-1440)>464:ahead.x=1440-463*walk_dir
		elif absf(ahead.x)>464:ahead.x=-463*walk_dir
		if i>=32 and i%7 in [3,4,5]:
			var dir=art.urban.tangent(ahead.x,i%7)
			ahead.y=art.urban.east(ahead.x,i%7).y+walk_dir*4.2
			along=dir*walk_dir
		var blocked=ahead.distance_to(pos)<(5. if v>=0 else 3.) and ahead.distance_squared_to(pos)<point.distance_squared_to(pos)
		if not streets.clear(ahead,true) and streets.clear(point,true):blocked=true
		if parked>=0 and ahead.distance_squared_to(phone.point())<20. and ahead.distance_squared_to(phone.point())<point.distance_squared_to(phone.point()):blocked=true
		for j in traffic_points.size():
			if i==j:continue
			var d=traffic_points[j]-point
			if d.dot(along)>0 and d.length_squared()<33 and absf(d.cross(along))<2.:blocked=true
		if not blocked:
			traffic_points[i]=ahead
			if point.distance_to(pos)<95:roll(traffic[i],meters,art.RADIUS[CARS[i%CARS.size()]])
		traffic[i].visible=point.distance_squared_to(pos)<215*215
		preload("res://detailing.gd").distance_lod(traffic[i],point.distance_squared_to(pos))
		traffic[i].position=ground(traffic_points[i],.01)
		traffic[i].rotation.y=-atan2(along.x,-along.y)
		traffic[i].position.y+=art.road_height(ahead)
		traffic[i].rotation.x=art.incline(ahead,along)
func update_camera(dt):
	if cabin.active and cabin.frame(self,dt):return
	if v<0 and pos.distance_squared_to(SERVICES[1])<256. and pos.y<SERVICES[1].y+13.:
		var head=ground(pos,1.58+jump)
		var look=ground(forward(yaw))*cos(pitch)-Vector3.UP*sin(pitch)
		var span=3.35
		for i in range(1,13):
			var eye=head-look*(.27*i)+Vector3.UP*.044*i
			if eye.y>4.35 or not preload("res://precinct.gd").access(Vector2(eye.x,eye.z)-SERVICES[1]):
				span=maxf(.41,(i-1)*.27)
				break
		cam.fov=68.
		cam.position=head-look*span+Vector3.UP*minf(.47,.16*span)
		cam.look_at(head+look*2.)
		return
	if intake==0:
		cam.fov=59.
		cam.position=ground(pos,2.1)+Vector3(1.59,0,4.32)
		cam.look_at(ground(pos,1.48)+Vector3(.1,0,-2.61))
		return
	if shore.climb.active:
		shore.climb.camera(self,dt)
		return
	if ridge.preview and house>=6:
		ridge.facade(dt)
		return
	var zoom=v<0 and (aiming or shot>-.18) and not inside
	cam.fov=lerpf(cam.fov,48. if zoom else (62.+absf(speed)*.135 if v in CARS else 65.),minf(1,dt*11))
	var dist=(1.68 if zoom else (2.45 if house>=0 else 4.4)) if v<0 else (23. if v==13 else 19. if v==5 else (7.2 if v in CARS else (12. if v in [8,12] else (5.55 if v==11 else 9.5))))
	var focus=ground(pos,1.62+jump if v<0 else (3.4 if v in [5,13] else 1.65))
	if not shore.swimming and not is_boat(v):focus.y+=art.road_height(pos)
	if v in CARS:focus.y=fleet[v].position.y+1.65
	var lot=doors.nearby(pos)
	if lot>=0:
		focus.y+=doors.height()+.21
		var distance=doors.offset(lot).y
		if lot==0 and absf(doors.offset(lot).x)<1.36 and distance>6.2 and distance<11.55:
			var center=ground(room_center(0),doors.height())
			var view_weight=sin(PI*doors.phase) if doors.lift_inside else 0.
			var arc=1.38*smoothstep(0.,.42,view_weight)
			cam.position=center+Vector3(sin(arc)*6.8,2.52,9.+4.2*cos(arc))
			cam.look_at(player.position+Vector3.UP*.95)
			return
	var right=ground(forward(yaw+PI/2))
	var view_pitch=pitch
	if Cape.local(pos) and v in CARS:view_pitch-=fleet[v].rotation.x*.8
	if Cape.local(pos) and pos.y>=14. and pos.y<47. and v<0:view_pitch+=.25*forward(yaw).y
	if pos.y< -766. and pos.x<900 and v in CARS:
		view_pitch-=clampf(ridge.north.slope(pos,yaw),-.31,.31)*.92
	var view=ground(forward(yaw))*cos(view_pitch)-Vector3.UP*sin(view_pitch)
	if shore.swimming:
		var buoy=smoothstep(1.02,1.47,shore.bottom(pos))
		if shore.splash>.0:buoy=1.
		focus.y=lerpf(player.position.y+1.53,-.16+shore.splash*2.-shore.depth,buoy)
		focus+=ground(forward(facing))*.66*buoy*shore.power
		dist=lerpf(dist,3.54,buoy)
		if shore.depth>.33:
			cam.position=focus-view*3.4
			if shore.shelf:
				var patch=shore.reef_patch.position
				cam.position=patch+shore.shelf.camera_safe(focus-patch,cam.position-patch)
			cam.position.y=clampf(cam.position.y,maxf(-11.25,-shore.bottom(Vector2(cam.position.x,cam.position.z))-.16),-.86)
			cam.look_at(focus+view*1.5)
			return
	elif v<0 and lot<0:focus+=right*(.12 if park and park.work>0 else .58)
	var offset=-view*dist
	for i in range(1,13):
		if intake>=0:break
		var check=focus+offset*(float(i)/12)
		if house>=0:
			var local=Vector2(check.x,check.z)-room_center(house)
			if house==27 and pos.x>PLOTS[house]+4.:
				if not preload("res://panorama.gd").eye_ok(local,check.y-ground(room_center(house)).y):
					offset*=maxf(.08,float(i-1)/12.)
					break
				continue
			if house==0:
				if not studio.path(local,true) or check.y>doors.TOP+3.62:
					offset*=maxf(.08,float(i-1)/12.)
					break
				continue
			var through=absf(local.x)<.97 and ((doors.opening==house and doors.fraction>.85) or house==0)
			if absf(local.x)>WIDTH[house]-.36 or (local.y>6.63 and not through) or local.y< -6.63 or check.y>ground(room_center(house),doors.height()+3.72).y:
				offset*=maxf(.08,float(i-1)/12)
				break
			continue
		if lot>=0:
			var offset_z=check.z-room_center(lot).y
			if offset_z<(11.4 if lot==0 else 7.4):
				offset*=maxf(.08,float(i-1)/12)
				break
			continue
		if inside:
			if absf(check.x)>12.5 or absf(check.z-ROOM.y)>10.25:
				offset*=maxf(.08,float(i-1)/12)
				break
			continue
		if park and park.index(Vector2(check.x,check.z))>=0:
			if park.clear(Vector2(check.x,check.z),true):continue
			dist=dist*maxi(1,i-1)/12.
			offset=-view*dist
			break
		var eye_xz=Vector2(check.x,check.z)
		if Cape.local(eye_xz):continue
		if sites and not sites.clear(eye_xz,.19):
			offset*=maxf(.08,float(i-1)/12)
			break
		if art.urban.region(eye_xz):
			if art.urban.clear(eye_xz,.17):continue
			offset*=maxf(.08,float(i-1)/12)
			break
		if not Cape.local(Vector2(check.x,check.z)) and abs(check.x-snappedf(check.x,96))>16.9 and abs(check.z-snappedf(check.z,96))>16.9 and check.z<0 and check.z>-768 and on_land(check.x):
			offset*=maxf(.08,float(i-1)/12)
			break
	cam.position=focus+offset
	cam.position.y=maxf(.55,cam.position.y)
	var eye_pt=Vector2(cam.position.x,cam.position.z)
	if not inside and (eye_pt.y< -766 or art.urban.outside(eye_pt)) and not is_boat(v):
		cam.position.y=maxf(cam.position.y,ridge.level(eye_pt)+1.09)
	var bluff=Vector2(cam.position.x,cam.position.z)
	if Cape.local(bluff) and not shore.swimming and house<0:cam.position.y=maxf(cam.position.y,Cape.floor_at(bluff)+1.05)
	if shore.swimming or is_boat(v):shore.limit_camera(focus)
	elif art.road_height(eye_pt)>0:cam.position.y=maxf(cam.position.y,art.road_height(eye_pt)+1.4)
	cam.look_at(focus+view*1.5)
	patrol.aim()
func buy_pack(i):
	if online or hud.page!="shop" or gallery_tab!=3 or selection!=i:return
	if i not in guns:
		note("Сначала приобрети "+GEAR[0][i])
		return
	var count=mini(Arsenal.PACK[i],Arsenal.LIMIT[i]-ammo[i][0]-ammo[i][1])
	if count<=0:
		note("Боезапас полный")
		return
	var cost=ceili(float(Arsenal.PRICE[i]*count)/Arsenal.PACK[i])
	if cash<cost:
		note("Не хватает %d E"%(cost-cash))
		return
	if hud.confirm!=40+i:
		hud.confirm=40+i
		return
	hud.confirm=-1
	ammo[i][1]+=count
	cash-=cost
	note("%s   •   +%d патронов"%[Arsenal.IDS[i],count])
	save_game()
func reload_start():
	if reload_time>0. or ammo[weapon][1]<=0 or ammo[weapon][0]>=Arsenal.SIZE[weapon]:return
	reload_time=[1.06,1.56,1.38][weapon]
	if not test:fx.hit("lock",.31,1.17)
func reload_tick(dt):
	empty_notice=maxf(.0,empty_notice-dt)
	if reload_time<=0.:return
	reload_time=maxf(.0,reload_time-dt)
	if reload_time>0.:return
	var stock=ammo[weapon]
	var add=mini(Arsenal.SIZE[weapon]-stock[0],stock[1])
	stock[0]+=add
	stock[1]-=add
	if not test:fx.hit("lock",.35,.86)
func shoot():
	if shore.swimming or shore.push>0 or flight.phase or depot.active:return
	if intake>=0 or inside or on_wheel or club.active or v>=0 or shot>0:return
	if not online:
		if reload_time>0.:return
		if ammo[weapon][0]<=0:
			if ammo[weapon][1]>0:reload_start()
			elif empty_notice<=0.:
				note("Нет патронов %s • телефон → Оружие"%Arsenal.IDS[weapon])
				empty_notice=3.
				if not test:fx.hit("lock",.17,1.7)
			return
		ammo[weapon][0]-=1
		if ammo[weapon][0]==0:reload_start()
	shot=.115 if weapon==2 else .24
	flash=.041
	recoil=1.
	facing=yaw
	player.rotation.y=-facing
	rig.hold(player,weapon,2,.016,-pitch,1.)
	if not test:fx.hit("shot"+str(weapon),.76,randf_range(.963,1.03))
	var start=player.get_meta("gun").to_global(Vector3(0,.044,-[.213,.72,.55][weapon]))
	var end=cam.position-cam.global_basis.z*65
	if patrol.victim>=0 and not online:
		end=walkers[patrol.victim].position+Vector3.UP*1.12
		patrol.hit(patrol.victim)
		patrol.scatter(patrol.people[patrol.victim].point)
	elif target>=0:
		end=drones[target].position
		if online:
			send_state()
			send({"t":"hit","i":target})
		else:
			if job!=1 and patrol.level==0 and hp_list[target]<=(2 if weapon==1 else 1):patrol.alarm(1)
			hp_list[target]=maxi(0,hp_list[target]-(2 if weapon==1 else 1))
			if hp_list[target]==0:
				cooldown[target]=clock+18.
				kills+=1
				earn(700)
				if job==1 and target==POINTS[1][stage]:advance()
	patrol.scatter(pos)
	beam.position=(start+end)/2
	beam.look_at(end)
	beam.scale=Vector3(.009,.009,start.distance_to(end))
	beam.show()

func join_game(url,user):
	if not test:return
	if ws!=null:disconnect_game()
	if not url.begins_with("wss://") and not (test and url.begins_with("ws://127.0.0.1:")):
		note("Укажи защищённый адрес wss://")
		return
	save_game()
	addr=url
	nick=user.left(14)
	if not test:
		settings.set_value("user","host",url)
		settings.set_value("user","nick",nick)
		settings.save("user://options.cfg")
	ws=WebSocketPeer.new()
	connected_at=clock
	if ws.connect_to_url(url)!=OK:
		ws=null
		note("Не удалось открыть сервер")
		return
	my_id=""
	hud.panel("")
	note("Подключаемся…")
func disconnect_game():
	if ws:ws.close()
	ws=null
	online=false
	my_id=""
	for p in peers.values():p.node.queue_free()
	peers.clear()
	restore()
	note("Одиночная игра")
func send(d):
	if ws and ws.get_ready_state()==WebSocketPeer.STATE_OPEN:ws.send_text(JSON.stringify(d))
func send_state():
	send({"t":"move","x":pos.x,"z":pos.y,"a":yaw if v<0 else facing})
func network():
	ws.poll()
	var state=ws.get_ready_state()
	if state==WebSocketPeer.STATE_CLOSED or (not online and clock-connected_at>9.):
		disconnect_game()
		note("Сервер недоступен. Одиночная игра")
		return
	if state!=WebSocketPeer.STATE_OPEN:return
	if my_id=="":
		send({"t":"join","name":nick,"token":settings.get_value("tokens",addr.sha256_text(),"")})
		my_id="pending"
	while ws.get_available_packet_count()>0:
		var packet=JSON.parse_string(ws.get_packet().get_string_from_utf8())
		if not packet is Dictionary:continue
		match packet.get("t",""):
			"join","me":
				if packet.t=="join":
					my_id=packet.id
					online=true
					parked=-1
					v=-1
					if not test:
						settings.set_value("tokens",addr.sha256_text(),packet.token)
						settings.save("user://options.cfg")
					note("Вход в общий город")
					pos=Vector2(packet.x,packet.z)
					set_vehicle(-1)
					last_car=0
				elif packet.cash>cash:
					note("+ %d E"%(packet.cash-cash))
					if not test:reward.play()
				if packet.hp<hp:hurt=2
				if packet.hp==100 and hp==10:pos=Vector2(packet.x,packet.z)
				if v!=int(packet.v):
					pos=Vector2(packet.x,packet.z)
					if is_boat(packet.v) and not is_boat(v):facing=PI
					if is_boat(v) and not is_boat(packet.v):facing=0.
					set_vehicle(int(packet.v))
				for k in ["cash","hp"]:set(k,int(packet[k]))
				for k in ["step","own","laps"]:
					set(k,packet[k].map(func(n):return int(n)))
			"world":
				hp_list=packet.drones
				var ids=[]
				for p in packet.players:
					if p.id==my_id:continue
					ids.append(p.id)
					var to=Vector2(p.x,p.z)
					if not peers.has(p.id) or peers[p.id].v!=p.v:
						if peers.has(p.id):peers[p.id].node.queue_free()
						var other=art.person(1) if p.v<0 or int(p.v) in RETIRED else art.vehicle(int(p.v))
						add_child(other)
						other.position=ground(to)
						var tag=Label3D.new()
						tag.text=p.name
						tag.billboard=BaseMaterial3D.BILLBOARD_ENABLED
						tag.position.y=4.8 if p.v==5 else 2.7
						tag.font_size=42
						tag.pixel_size=.012
						tag.visibility_range_end=75
						other.add_child(tag)
						peers[p.id]={"node":other,"v":p.v}
					peers[p.id].to=to
					peers[p.id].a=p.a
					peers[p.id].fire=p.fire
				for key in peers.keys():
					if not ids.has(key):
						peers[key].node.queue_free()
						peers.erase(key)
			"error":note(packet.msg)
			"correct":
				pos=Vector2(packet.x,packet.z)
				if v!=int(packet.v):set_vehicle(int(packet.v))
	if online and clock>=sent:
		send_state()
		sent=clock+.08

func _process(delta):
	radio.tick(delta)
	fx.tick(minf(delta,.1))
	if depot and (depot.active or hud.page=="depot"):
		depot.tick(minf(delta,.05))
		if depot.active and not depot.suspended:wash.tick(minf(delta,.05))
		hud.queue_redraw()
		return
	if flight.phase:
		flight.tick(minf(delta,.05))
		hud.queue_redraw()
		return
	var dt=minf(delta,.05)
	msg_time-=delta
	if club.active:
		club.music.stream_paused=hud.page!=""
		if hud.page=="":club.tick(dt)
		hud.queue_redraw()
		return
	if hud.page=="phone":phone.raise_hand(dt)
	if hud.page=="pets":park.pets.frame(dt)
	if hud.page=="shop":
		show_model(delta)
		if gallery_tab==2:
			pose(model,-spin,0. if portrait.editing else [0.,1.82,6.][fitting_motion],false,delta)
			portrait.expression(model,clock+model.get_meta("ap").current_animation_position,false)
	if hud.page!="" and not online and not ws:
		powertrain.stop()
		if engine.playing:engine.stop()
		hud.queue_redraw()
		return
	if funnel.trapped:
		funnel.lift(minf(delta,.1))
		hud.queue_redraw()
		return
	clock+=delta
	auto_camera-=dt
	hurt-=dt
	shot-=dt
	reload_tick(dt)
	flash-=dt
	beam.visible=flash>0
	if ws:network()
	if (hud.page=="" or online) and (ws==null or online):
		wheel_tick(delta)
		if hud.page=="" and not on_wheel:drive(dt,hud.input_axis())
		animate(dt)
		if park:park.spray(dt)
		if park.work<=0 and hud.page=="" and (hud.fire or Input.is_key_pressed(KEY_F)):shoot()
		for p in peers.values():
			var dest=ground(p.to,-.26 if is_boat(p.v) else .11)
			var walk=clampf(dest.distance_to(p.node.position)*1.6,0,.7)
			p.node.position=p.node.position.lerp(dest,minf(1,dt*11))
			p.node.rotation.y=lerp_angle(p.node.rotation.y,-p.a,minf(1,dt*11))
			if p.v<0:pose(p.node,p.a,sin(clock*10)*walk)
	save_time+=dt
	if save_time>3:
		save_game()
		save_time=0.
	hud.action=""
	hud.queue_redraw()
func sight_on(i):
	animate(0.)
	var diff=drones[i].position-ground(pos,1.62)
	yaw=atan2(diff.x,-diff.z)
	pitch=-atan2(diff.y,Vector2(diff.x,diff.z).length())
	animate(.016)
func self_test():
	drive(.05,Vector2.UP)
	assert(pos.x>0)
	ride(1)
	assert(v==1 and cash==1400)
	drive(.05,Vector2.UP)
	assert(speed>0)
	ride(-1)
	pos=Vector2(0,14)
	ride(3)
	assert(v==3 and pos.y>=26)
	drive(.05,Vector2.UP)
	assert(pos.y>31)
	ride(-1)
	assert(v==-1 and shore.swimming)
	for i in 130:drive(.05,Vector2.UP)
	assert(not shore.swimming and pos.y<18)
	home()
	pos=Vector2.ZERO
	yaw=1.38
	pitch=.02
	for i in 3:
		shot=0.
		sight_on(0)
		assert(target==0)
		shoot()
	assert(cash==2100 and hp_list[0]==0)
	patrol.level=0
	testing_save=true
	save_game()
	cash=-999
	own=[]
	restore()
	assert(cash==2100 and own==[0,3,1])
	for m in 2:
		if m==1:
			pos=Vector2(0,14)
			ride(3)
		var prev=cash
		for i in 6:
			pos=goal()
			drive(.016,Vector2.ZERO)
		assert(cash-prev==4500 and step[m]==0 and laps[m]==1)
	home()
	visit(true)
	assert(inside and legal(pos))
	pos=ROOM+Vector2(0,1.3)
	assert(display_car()==1)
	ride(1)
	assert(v==1 and not inside and legal(pos))
	start_job(0)
	for i in 5:
		pos=goal()
		drive(.016,Vector2.ZERO)
		if i==1:
			restore()
			assert(job==0 and stage==2 and v==1)
	assert(job==-1 and completed[0]==1)
	ride(-1)
	start_job(1)
	for i in POINTS[1]:
		target=i
		for j in 3:
			shot=0.
			shoot()
	assert(job==-1 and completed[1]==1 and kills==5)
	home()
	start_job(2)
	ride(5)
	assert(v==5 and legal(pos))
	for i in 5:
		pos=goal()
		drive(.016,Vector2.ZERO)
	assert(job==-1 and completed==[1,1,1])
	restore()
	assert(laps==[1,1] and own.has(5) and v==5 and completed==[1,1,1])
	home()
	hud.press(0,hud.joystick()+Vector2.UP*82,true)
	hud.press(1,Vector2(710,399),true)
	hud.drag(1,Vector2(760,399),Vector2(50,0))
	drive(.04,hud.input_axis())
	assert(speed>7 and yaw>PI)
	hud.press(0,Vector2.ZERO,false)
	assert(hud.input_axis()==Vector2.ZERO)
	hud.panel("shop")
	browse(2,1)
	var before=cash
	select_item()
	assert(cash==before and outfit[0]==0)
	select_item()
	assert(cash==before-540 and outfit[0]==1)
	select_item()
	assert(cash==before-540)
	hud.panel("")
	restore()
	assert(outfit[0]==1 and closet.has(1))
	var code=profile_code()
	assert(read_profile("not a save").is_empty())
	assert(read_profile("SCM1-"+Marshalls.utf8_to_base64("[1,[],2]")).is_empty())
	var profile=read_profile(code)
	assert(profile.size()==22 and profile[21]==finish.record(self) and profile[19]==park.pets.inventory() and profile[20]==ammo)
	cash=0
	own=[0,3]
	load_profile(profile)
	assert(cash==profile[0] and own.has(5) and completed==[1,1,1])
	assert(outfit[0]==1)
	pos=DOCK
	board()
	wheel_tick(0.)
	assert(on_wheel and absf(art.cabins[seat].global_position.y-4.)<.01)
	wheel_tick(150.)
	assert(absf(art.cabins[seat].global_position.y-40.)<.01)
	assert(art.cabins[seat].global_basis.y.dot(Vector3.UP)>.999)
	wheel_tick(149.9)
	assert(on_wheel)
	wheel_tick(.1)
	assert(not on_wheel and player.visible and pos==DOCK)
	shop_at(0)
	assert(inside)
	shop_at(1)
	assert(not inside and gallery_tab==1)
	shop_at(2)
	assert(gallery_tab==2)
	shop_at(3)
	var funds=cash
	purchase(0,1)
	assert(weapon==0 and funds==cash)
	purchase(0,1)
	assert(weapon==1 and funds-cash==1800)
	shop_at(4)
	purchase(1,2)
	purchase(1,2)
	assert(cans==1)
	hud.panel("")
	pos=Vector2(70,0)
	ride(0)
	tanks[0]=0.
	var old_pos=pos
	drive(.1,Vector2.UP)
	assert(pos==old_pos)
	service("can")
	assert(tanks[0]==25 and cans==0)
	drive(.1,Vector2.UP)
	assert(tanks[0]<25.)
	tanks[0]=0.
	service("recover")
	assert(can_fill())
	funds=cash
	service("fill")
	assert(tanks[0]==100 and cash==funds-200)
	shop_at(1)
	ride(3)
	tanks[3]=0.
	service("recover")
	assert(can_fill() and pos==STATIONS[4])
	service("fill")
	drive(.1,Vector2.UP)
	save_game()
	restore()
	assert(tanks[3]<100 and tanks[3]>99 and tanks[0]==100 and weapon==1)
	var old_data=read_profile(profile_code()).slice(0,9)
	var converted=read_profile("SCM1-"+Marshalls.utf8_to_base64(JSON.stringify(old_data)))
	assert(converted[9]==[0] and converted[13][0]==100.)
	print("STORES_FUEL_OK")
	DirAccess.remove_absolute(progress_file())
	testing_save=false
	print("CITY_TEST_OK")
	get_tree().quit()
func network_test():
	join_game("ws://127.0.0.1:31415/city","Pilot")
	await get_tree().create_timer(1.).timeout
	assert(online)
	ride(1)
	await get_tree().create_timer(.6).timeout
	assert(v==1 and cash==1400)
	print("CITY_NET_OK ",peers.size())
	disconnect_game()
	get_tree().quit()
func capture():
	for k in ["street","shop","terra","veloce","look","boat","room","ferris","external","sea","bazaar","gun","fuel","church"]:
		if k=="shop":hud.panel("shop")
		if k=="terra":browse(0,1)
		if k=="veloce":browse(0,2)
		if k=="look":browse(2,2)
		if k=="boat":browse(1,1)
		if k=="bazaar":hud.panel("stores")
		if k=="gun":shop_at(3)
		if k=="fuel" or k=="church":
			hud.panel("")
			set_vehicle(0)
			evening=false
			evening_light()
			pos=STATIONS[0] if k=="fuel" else Vector2(63,-96)
			facing=PI/2
			yaw=.04
			pitch=-.11
			auto_camera=10.
			tanks[0]=62.
		if k=="jobs":hud.panel("jobs")
		if k=="backup":hud.panel("backup")
		if k=="ferris":
			visit(false)
			clock=2.
			pos=DOCK
			board()
			ride_time=149.
		if k=="room":
			hud.panel("")
			visit(true)
		if k=="external":outside_cam=true
		if k=="sea":
			disembark()
			msg_time=0
			evening=true
			evening_light()
			hud.panel("")
			pos=Vector2(-56,75)
			facing=.7
			set_vehicle(5)
		for j in 4:await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("res://../../"+k+".png")
	get_tree().quit()

# Solo contracts are independent of the two free-roam circuits.
const JOBS=["Экспресс","Небесный патруль","Груз за бортом"]
const PAY=[4200,3100,5000]
const POINTS=[
	[Vector2(32,-7),Vector2(-288,-192),Vector2(-96,-576),Vector2(384,-384),Vector2(224,-7)],
	[0,1,4,7],
	[Vector2(0,37),Vector2(-351,180),Vector2(10,394),Vector2(410,219),Vector2(97,38)]]
const TASKS=[
	["Забери посылку у автосалона","Отвези в западный квартал","Заедь на северный склад","Восточные башни","Доставка в City Motors"],
	["Сбей дрон над набережной","Сбей дрон у перекрёстка","Сбей дрон в деловом центре","Защити пристань"],
	["Сядь в лодку у причала","Подбери первый контейнер","Подбери второй контейнер","Подбери третий контейнер","Верни груз в порт"]]
var job=-1
var stage=0
var timer=0.
var records=[0.,0.,0.]
var completed=[0,0,0]
var kills=0
var heal=0.
var cargo
var evening=false
var traffic_points=[]
var inside=false
const ENTRY=Vector2(32,-15)
const ROOM=Vector2(0,-1600)
func mission():
	return job>=0 and not online
func start_job(k):
	if online:return
	if on_wheel:disembark()
	if inside:visit(false)
	tour=-1
	job=k
	stage=0
	timer=0.
	hud.panel("")
	if k==1:
		for i in POINTS[1]:hp_list[i]=3
	note(TASKS[k][0] if k>=0 else "Свободная поездка")
	save_game()
func advance():
	stage+=1
	if stage<POINTS[job].size():
		if job==1:hp_list[POINTS[1][stage]]=3
		note(TASKS[job][stage])
		if not test:reward.play()
		save_game()
		return
	var k=job
	completed[k]+=1
	var faster=records[k]==0 or timer<records[k]
	if faster:records[k]=maxf(timer,.01)
	job=-1
	stage=0
	earn(PAY[k])
	note(("Рекорд!" if faster else "Готово!")+"   %.1f с   + %d E"%[timer,PAY[k]])
func admit(arrest,reason):
	if intake>=0 or online:return
	if on_wheel:disembark()
	if club.active:club.exit()
	if blue.sea.active:blue.sea.stop()
	hud.panel("")
	intake=1 if arrest else 0
	penalty=mini(cash,clampi(patrol.level,1,3)*350) if arrest else 0
	cash-=penalty
	cause=reason
	patrol.level=0
	patrol.hold=0.
	patrol.search=0.
	inside=false
	house=-1
	parked=-1
	v=-1
	job=-1
	tour=-1
	pos=SERVICES[intake]
	facing=0.
	set_vehicle(-1)
	shot=-1.
	hurt=-5.
	hp=100
	msg_time=0.
	player.position=ground(pos,.15)
	save_game()
func damage(points,reason):
	if intake>=0 or online:return
	hp=maxi(0,hp-points)
	if hp==0:admit(false,reason)
func release():
	if intake<0:return
	pos=SERVICES[intake]+Vector2(0,18)
	intake=-1
	facing=PI
	yaw=PI
	penalty=0
	cause=""
	save_game()
func home():
	if atlas:atlas.clear()
	beach.start(-1)
	if online:return
	if on_wheel:disembark()
	inside=false
	house=-1
	parked=-1
	v=-1
	pos=Vector2(0,14)
	facing=PI
	hp=100
	set_vehicle(-1)
	hud.panel("")
	save_game()
	note("Ты на набережной. Здесь можно сесть в лодку")
func visit(entering):
	if online or v!=-1:return
	if house>=0:return
	inside=entering
	pos=ROOM+Vector2(0,6) if inside else ENTRY+Vector2(0,1)
	facing=0. if inside else PI
	set_vehicle(-1)
	note("Подойди к машине и нажми «Осмотр»" if inside else "Набережная")
func display_car():
	if not inside or house>=0:return -1
	for i in 3:
		if pos.distance_to(ROOM+Vector2((i-1)*7,-2))<4.5:return i
	return -1
func evening_light():
	var sun=art.sun
	var env=art.env
	var sky=env.sky.sky_material
	sun.rotation_degrees=Vector3(-19,-76,0) if evening else Vector3(-39,-42,0)
	sun.light_color=Color("ff9765") if evening else Color("fff1d9")
	env.ambient_light_color=Color("abb2ef") if evening else Color("d4e4ff")
	env.ambient_light_energy=.28 if evening else .39
	env.fog_light_color=Color("ed9076") if evening else Color("82bcdc")
	sky.set_shader_parameter("sky_top_color",Color("392a76") if evening else Color("318dce"))
	sky.set_shader_parameter("sky_horizon_color",Color("ff9343") if evening else Color("ffebc8"))
	sea.material_override.set_shader_parameter("evening",evening)
	sea.material_override.set_shader_parameter("night",night)
	if night:
		sky.set_shader_parameter("sky_top_color",Color("070d20"))
		sky.set_shader_parameter("sky_horizon_color",Color("3a4267"))
		sky.set_shader_parameter("ground_horizon_color",Color("272c4b"))
		sun.light_energy=.19
		sun.light_color=Color("abc7ff")
		env.ambient_light_color=Color("8aa2d5")
		env.ambient_light_energy=.21
		env.fog_light_color=Color("111934")
	else:
		sun.light_energy=.55
		sky.set_shader_parameter("ground_horizon_color",Color("85b6cb"))
	get_tree().call_group("taillight","set_visible",night)
	get_tree().call_group("lamps","set_visible",night)

# A portable solo profile has no server credentials and stores no executable objects.
func profile_code():
	var data=[cash,own,step,laps,records,completed,kills,closet,outfit,guns,weapon,armor,cans,tanks,avatar,properties,residence,kit,face,park.pets.inventory(),ammo,finish.record(self)]
	return "SCM1-"+Marshalls.utf8_to_base64(JSON.stringify(data))

func read_profile(code):
	if not code.begins_with("SCM1-") or code.length()>1024:return []
	var data=JSON.parse_string(Marshalls.base64_to_utf8(code.substr(5)))
	if not data is Array or data.size() not in [7,9,14,17,18,19,20,21,22]:return []
	for i in [0,6]:
		if not profile_number(data[i],2147483647):return []
		data[i]=int(data[i])
	for i in range(1,6):
		if not data[i] is Array:return []
		if i==1:
			if data[i].size()<2 or data[i].size()>TITLES.size():return []
		elif data[i].size()!=(2 if i<=3 else 3):return []
		for j in data[i].size():
			var value=data[i][j]
			if i==4:
				if not value is float or not is_finite(value) or value<0 or value>1e9:return []
			else:
				if not profile_number(value,TITLES.size()-1 if i==1 else (5 if i==2 else 2147483647)):return []
				data[i][j]=int(value)
	if not data[1].has(0) or not data[1].has(3):return []
	if data[1].size()!=unique_count(data[1]):return []
	if data.size()==7:
		data.append([0,4,8,12,15])
		data.append([0,0,0,0])
	else:
		if not data[7] is Array or not data[8] is Array or data[7].size()>16 or data[8].size()!=4:return []
		for i in [7,8]:
			for j in data[i].size():
				if not profile_number(data[i][j],15 if i==7 else 3):return []
				data[i][j]=int(data[i][j])
		for j in 4:
			if not data[7].has(j*4+data[8][j]) or not data[7].has(j*4):return []
	if data.size()>=14:
		if not data[9] is Array or not data[13] is Array or data[13].size() not in [6,11,12,TITLES.size()] or data[9].size()>3:return []
		for i in data[9].size():
			if not profile_number(data[9][i],2):return []
			data[9][i]=int(data[9][i])
		for i in [10,11,12]:
			if not profile_number(data[i],[2,5,3][i-10]):return []
			data[i]=int(data[i])
		if not 0 in data[9] or not data[10] in data[9]:return []
		for value in data[13]:
			if not value is float or not is_finite(value) or value<0 or value>100:return []
	else:data.append_array([[0],0,0,0,[100.,100.,100.,100.,100.,100.]])
	while data[13].size()<TITLES.size():data[13].append(100.)
	if data.size()>=17:
		if not profile_number(data[14],AVATARS.size()-1) or not profile_number(data[16],HOMES.size()-1):return []
		data[14]=int(data[14])
		data[16]=int(data[16])
		if not data[15] is Array or data[15].size()>HOMES.size():return []
		for i in data[15].size():
			if not profile_number(data[15][i],HOMES.size()-1):return []
			data[15][i]=int(data[15][i])
		if 0 not in data[15] or data[16] not in data[15]:return []
	else:data.append_array([0,[0],0])
	if data.size()>=18:
		if not data[17] is Array or data[17].size()!=10:return []
		for i in 10:
			if not profile_number(data[17][i],[7,2,2,999,999,999,1,1,2147483647,2147483647][i]):return []
			data[17][i]=int(data[17][i])
		if data[17][0] and not (data[17][0]&(1<<data[17][1])):return []
	else:data.append(EMPTY_KIT.duplicate())
	if data.size()>=19:
		if not data[18] is Array or data[18].size()!=3:return []
		for i in 3:
			if not profile_number(data[18][i],[3,portrait.HAIR.size()-1,7][i]):return []
			data[18][i]=int(data[18][i])
	else:data.append([0,0,0])
	if data.size()>=20:
		data[19]=park.pets.checked(data[19])
		if not data[19]:return []
	else:data.append([[0],-1])
	if data.size()>=21:
		data[20]=Arsenal.checked(data[20],data[9])
		if not data[20]:return []
	else:data.append(Arsenal.initial(data[9]))
	if data.size()==22:
		if not data[21] is Array or data[21].size() not in [3,6]:return []
		data[21]=data[21].slice(0,CARS.size())
		for j in CARS.size():
			if not profile_number(data[21][j],finish.COLORS.size()-1):return []
			data[21][j]=int(data[21][j]) if CARS[j] in data[1] else 0
	else:data.append([0,0,0])
	data[0]+=retire(data[1])
	return data

func unique_count(a):
	var values={}
	for i in a:values[i]=true
	return values.size()
func profile_number(value,cap):
	return value is float and is_finite(value) and value>=0 and value<=cap and value==floor(value)

func load_profile(data):
	if online or data.is_empty():return
	cash=data[0]
	own=data[1]
	var paint_cfg=ConfigFile.new()
	if data.size()>21:
		var colors={}
		for j in CARS.size():colors[CARS[j]]=data[21][j]
		paint_cfg.set_value("city","car_colors",colors)
	finish.restore(self,paint_cfg)
	step=data[2]
	laps=data[3]
	records=data[4]
	completed=data[5]
	kills=data[6]
	closet=data[7]
	outfit=data[8]
	guns=data[9]
	weapon=data[10]
	ammo=data[20].duplicate(true) if data.size()>20 else Arsenal.initial(guns)
	reload_time=0.
	armor=data[11]
	cans=data[12]
	tanks=data[13]
	avatar=data[14]
	properties=data[15]
	bays.restore({})
	residence=data[16]
	kit=data[17]
	face=data[18]
	park.pets.restore(data[19] if data.size()>19 else [[0],-1])
	if blue.chosen not in own:blue.chosen=3
	tour=-1
	change_clothes()
	last_car=0
	job=-1
	stage=0
	timer=0.
	home()
	note("Профиль восстановлен")

const CLOTHES=["Верх","Брюки","Обувь","Головной убор"]
const NAMES=[["Футболка «Коралл»","Футболка «Кобальт»","Белая рубашка","Рубашка «Графит»"],["Ночные карго","Синие джинсы","Чиносы","Чёрные джинсы"],["Белые кеды","Красные кроссовки","Чёрные кроссовки","Мятные кеды"],["Тёмная кепка","Бейсболка «Ралли»","Песочная кепка","Без кепки"]]
const PRICE=[[0,540,750,1100],[0,360,470,610],[0,300,520,680],[0,190,230,0]]
var outfit=[0,0,0,0]
var closet=[0,4,8,12,15]
var model
var spin=0.
var drag_pause=0.
var gallery_tab=0
var selection=0
var part_id=0
var camera_memory
func change_clothes():
	if player:player.queue_free()
	player=portrait.make(avatar,outfit,face,false)
	add_child(player)
	player.visible=v<0 and not on_wheel
	player.position=ground(pos,.11)
	player.rotation.y=-facing
func browse(t,index):
	gallery_tab=t
	selection=index
	hud.confirm=-1
	spin=-2.4 if t!=2 else PI
	drag_pause=0.
	if model:model.queue_free()
	if t==2:
		var look=outfit.duplicate()
		look[part_id]=index
		model=portrait.make(avatar,look,face)
	elif t==3:
		model=Node3D.new()
		var prop=art.sidearm(index,true)
		prop.position.z=[.076,.181,.097][index]
		model.add_child(prop)
	else:model=art.vehicle(LISTS[t][index])
	if t==0:finish.begin(self,LISTS[0][index])
	art.stage_root.add_child(model)
	model.position.y=.044 if t!=1 else .58
	if t==3:
		model.position.y=1.255 if index==0 else 1.16
		model.scale=Vector3.ONE*[6.12,2.77,3.21][index]
		spin=1.41
		drag_pause=2.
	show_model(0.)
func open_gallery(wear=false):
	if cabin.active:
		cabin.leave(self)
		update_camera(.05)
	fitting_motion=0
	fit_detail=true
	camera_memory=[cam.transform,cam.fov]
	art.stage_root.show()
	part_id=0
	var car=display_car()
	if wear:browse(2,outfit[0])
	elif car>=0:browse(0,car)
	elif pos.distance_to(DOORS[1])<6:browse(1,0)
	elif pos.distance_to(DOORS[2])<6:browse(2,outfit[0])
	else:browse(0,CARS.find(last_car))
func show_model(dt):
	drag_pause-=dt
	if gallery_tab!=2 and drag_pause<=0:spin+=dt*(.24 if gallery_tab==3 else .42)
	model.rotation.y=spin
	art.turntable.rotation.y=spin
	art.fitting_room.visible=gallery_tab==2
	var platform=[1.11,1.45,2.77,1.95,1.39,1.95,3.2,.91][selection] if gallery_tab==1 else 1.
	art.showroom_shell.scale=Vector3.ONE*platform
	art.turntable.scale=Vector3.ONE*platform
	var distance=8.9 if gallery_tab==0 and selection==3 else 7.92
	var lift=2.11
	var h=.86
	if gallery_tab==0 and selection>=3:
		h=.94 if selection==5 else 1.24
		lift=2.03 if selection==5 else 2.64
	if portrait.editing:
		distance=1.014
		h=1.621 if portrait.draft[0] in portrait.MEN else 1.552
		lift=h+.056
	elif gallery_tab==3:
		distance=4.05
		lift=1.41
		h=1.17
	elif gallery_tab==2 and fit_detail and part_id==3:
		distance=1.48
		h=1.63 if avatar in portrait.MEN else 1.56
		lift=h+.09
	elif gallery_tab==2 and fit_detail:
		distance=[2.82,2.52,1.67][part_id]
		h=[1.32,.66,.23][part_id]
		lift=h+.21
	elif gallery_tab==2:
		distance=4.85
		lift=1.28
		h=1.04
	elif gallery_tab==1:
		distance=[8.9,11.4,23.,15.,11.,16.,28.,6.4][selection]
		lift=distance*.35
		h=3.82 if selection in [2,6] else 1.94 if selection==5 else 1.36
	var aspect=get_viewport().get_visible_rect().size.aspect()
	if gallery_tab==0:
		lift+=finish.elevation
	cam.fov=28. if gallery_tab==0 and finish.zoom else 36.
	cam.position=art.STUDIO+Vector3(0,lift,distance*maxf(1.,1.61/aspect))
	cam.look_at(art.STUDIO+Vector3.UP*(h-.034*distance))
func close_gallery():
	portrait.editing=false
	if not art.stage_root.visible:return
	art.stage_root.hide()
	if model:model.queue_free()
	model=null
	cam.transform=camera_memory[0]
	cam.fov=camera_memory[1]
func select_item():
	if gallery_tab==3:
		purchase(0,selection)
		return
	if gallery_tab!=2:
		var k=LISTS[gallery_tab][selection]
		if not k in own and hud.confirm!=k:
			hud.confirm=k
			return
		ride(k)
		if gallery_tab==0 and v==k:finish.commit(self,k)
		return
	var key=part_id*4+selection
	if not key in closet:
		var cost=PRICE[part_id][selection]
		if cost>cash:
			note("Не хватает %d E"%(cost-cash))
			return
		if hud.confirm!=key:
			hud.confirm=key
			return
		cash-=cost
		closet.append(key)
		if not test:reward.play()
	outfit[part_id]=selection
	change_clothes()
	save_game()
	hud.confirm=-1
	note("Надето • "+NAMES[part_id][selection])
var on_wheel=false

const DOCK=Vector2(119,16)
const PERIOD=300.
var ride_time=0.
var wheel_angle=0.
var seat=0
var ships=[]
var outside_cam=false
var passenger
func board():
	if v!=-1 or inside or online or pos.distance_to(DOCK)>6:return
	hud.panel("")
	pos=DOCK
	on_wheel=true
	ride_time=0.
	outside_cam=false
	wheel_angle=snappedf(wheel_angle,TAU/20.)
	seat=posmod(-roundi(wheel_angle*20./TAU),20)
	passenger=portrait.make(avatar,outfit,face)
	art.cabins[seat].add_child(passenger)
	passenger.position=Vector3(0,-1.925,.66)
	var sk=passenger.get_meta("sk")
	for side in ["Left","Right"]:
		art.turn_bone(sk,side+"UpLeg",Vector3.RIGHT,-PI*.5)
		art.turn_bone(sk,side+"Leg",Vector3.RIGHT,PI*.5)
	passenger.visible=false
	player.hide()
	msg_time=0
	yaw=PI-.24
	pitch=.16
	jump=0.
	speed=0.
	shot=-1.
	flash=0.
	target=-1
	save_game()
func disembark():
	if passenger:passenger.queue_free()
	passenger=null
	cam.set_cull_mask_value(2,true)
	on_wheel=false
	pos=DOCK
	facing=0.
	set_vehicle(-1)
	ride_time=0.
	hud.panel("")
	note("Ты на пирсе")
	save_game()
func wheel_tick(dt):
	if on_wheel:
		ride_time+=dt
		wheel_angle=TAU*(minf(1.,ride_time/PERIOD)-seat/20.)
		if ride_time>=PERIOD:disembark()
	else:wheel_angle=fposmod(wheel_angle+TAU*dt/PERIOD,TAU)
	wheel.basis=Basis(Vector3.UP,art.WHEEL_YAW)*Basis(Vector3.RIGHT,wheel_angle)
	for c in art.cabins:c.rotation.x=-wheel_angle
	for obj in art.displays:obj.rotate_y(.32*dt)
func wheel_camera():
	var center=art.cabins[seat].global_position
	var ray=ground(forward(yaw))*cos(pitch)-Vector3.UP*sin(pitch)
	passenger.visible=outside_cam
	cam.set_cull_mask_value(2,outside_cam)
	if outside_cam:
		cam.position=center+art.cabins[seat].global_basis*Vector3(4,1.7,-6.8)
		cam.look_at(center)
	else:
		cam.position=center-Vector3.UP*.235+art.cabins[seat].global_basis.x*.99
		cam.look_at(cam.position+ray)

func roll(car,meters,r,steer=0.):
	for wheel in car.get_meta("wheels"):
		var base=wheel.position
		var turn=-steer*(.46+.05*signf(base.x*steer)) if base.z<0. else 0.
		var yaw_axis=Basis(Vector3.UP,turn)
		var phase=fposmod(wheel.get_meta("spin",0.)-meters/wheel.get_meta("radius",r),TAU)
		wheel.set_meta("spin",phase)
		wheel.basis=yaw_axis*Basis(Vector3.RIGHT,phase)
		if wheel.has_meta("caliper"):wheel.get_meta("caliper").basis=yaw_axis

const STORES=["Автосалон","Лодочный салон","Одежда","Оружейный","Снаряжение","Рыболовный"]
const DOORS=[ENTRY,Vector2(-76,16),Vector2(-32,-15),Vector2(128,-111),Vector2(-160,-111),Vector2(-104,16)]
const STATIONS=[Vector2(144,-5),Vector2(-240,-197),Vector2(240,-485),Vector2(-144,-677),Vector2(-76,34),Vector2(1200,-5),Vector2(1680,-485),Vector2(1250,34)]
const REACH=[5300.,4700.,4200.,6500.,5600.,5000.,7400.,4500.,4000.,5900.,3900.,3250.,6300.,8800.]
const GEAR=[["Пистолет P9","Карабин R4","Автомат M6"],["Аптечка","Бронежилет","Канистра"]]
const EFFECT=[["3 попадания по дрону","2 попадания по дрону","Повышенная скорострельность"],["Восстановить здоровье до 100","Защита от пяти попаданий","Запас топлива на 25% бака"]]
const PRICES=[[0,1800,2700],[65,250,90]]
var tanks=FULL.duplicate()
const Arsenal=preload("res://arsenal.gd")
var ammo=[[18,36],[0,0],[0,0]]
var reload_time=0.
var empty_notice=0.
var guns=[0]
var weapon=0
var armor=0
var cans=0
func nearby(arr):
	for j in arr.size():
		if pos.distance_to(arr[j])<6.:return j
	return -1
func shop_at(i):
	if house>=0:
		note("Сначала выйди из дома")
		return
	if online or on_wheel:return
	hud.panel("")
	if inside:visit(false)
	parked=-1
	v=-1
	pos=DOORS[i]
	facing=PI if i==1 else 0.
	set_vehicle(-1)
	animate(0.)
	if i==5:hud.panel("fishing")
	elif i==0:visit(true)
	elif i<4:
		hud.panel("shop")
		browse(i,outfit[0] if i==2 else 0)
	else:hud.panel("gear")
	save_game()
func purchase(t,j):
	if online:return
	var price=PRICES[t][j]
	if t==0 and j in guns:
		reload_time=0.
		weapon=j
	elif t==1 and ((j==0 and hp>=100) or (j==1 and armor>=5) or (j==2 and cans>=3)):
		note("Запас уже полный")
		return
	elif price>cash:note("Не хватает %d E"%(price-cash));return
	elif hud.confirm!=j:hud.confirm=j;return
	else:
		cash-=price
		if t==0:
			guns.append(j)
			ammo[j]=[Arsenal.SIZE[j],Arsenal.PACK[j]]
			reload_time=0.
			weapon=j
		elif j==0:hp=100
		elif j==1:armor=5
		else:cans+=1
	hud.confirm=-1
	note(GEAR[t][j]+(" • выбрано" if t==0 else " • куплено"))
	save_game()
func station():
	var nearest=-1
	for i in STATIONS.size():
		if (is_boat(v))==(i in [4,7]) and (nearest<0 or pos.distance_to(STATIONS[i])<pos.distance_to(STATIONS[nearest])):nearest=i
	return nearest
func can_fill():
	return v>=0 and absf(speed)<1.5 and pos.distance_to(STATIONS[station()])<11
func fill_cost():
	return ceili((100.-tanks[v])*2.)
func service(key):
	if v<0 or online:return
	if key=="recover" and tanks[v]<=0.:
		pos=STATIONS[station()]
		speed=0.
		facing=PI if is_boat(v) else PI*.5
		yaw=facing
	elif key=="can" and cans>0 and tanks[v]<100:
		cans-=1
		tanks[v]=minf(100.,tanks[v]+25.)
	elif key=="fill" and can_fill():
		var cost=mini(cash,fill_cost())
		if cost==0 and tanks[v]<1.:
			tanks[v]=15.
			note("Аварийный запас 15% • бесплатно")
		elif cost>0:
			cash-=cost
			tanks[v]=minf(100.,tanks[v]+cost*.5)
			note("Заправлено • %d%%  /  −%d E"%[roundi(tanks[v]),cost])
		else:note("Недостаточно средств")
	save_game()

# Keep tombstones so older boat, fuel and save indices remain stable.
const CARS=[0,1,2]
const RETIRED=[6,7,10]
func retire(owned):
	var refund=0
	for k in RETIRED:
		if k in owned:
			refund+=COST[k]
			while k in owned:owned.erase(k)
	return refund
const BOATS=[3,4,5,8,9,12,13,11]
const LISTS=[CARS,BOATS,[0,1,2,3],[0,1,2]]
const FULL=[100.,100.,100.,100.,100.,100.,100.,100.,100.,100.,100.,100.,100.,100.]
const AVATARS=[0,4,5,6,1,2,3,7,1]
const HEROES=["Иван","Мия","Карлос","Анна","Эмма","Андре","Лев","Джеймс","Зои"]
const PLOTS=[64,-128,1024,1216,1408,1696,1088, 1168, 1248, 1328, 1408, 1488, 1568, 1648, 1728, 1808,254,68,-235,180,249,-148,-618,-710,-802,-894,-986,-1078]
const HOMES=["Пентхаус «Зенит»","Квартира • Центральная","Тайный пляж","Модерн 7","Шале «Сосны»","Вилла «Мыс»","Галилео", "Панорама", "Атриум", "Ривьера", "Санторини", "Оникс", "Солярис", "Верона", "Горизонт", "Альта","Сосновый бор","Тихая долина","Гранит","Кедровый склон","Облака","Вершина","Белый риф","Коралловая бухта","Лагуна","Соль и ветер","Каменный пляж","Маяк • вид на море"]
const VALUES=[0,3200,5900,9800,7600,14500,50000000, 50000000, 50000000, 50000000, 50000000, 50000000, 50000000, 50000000, 50000000, 50000000,42000,89000,165000,310000,650000,1200000,50000000,50000000,50000000,50000000,50000000,50000000]
const WIDTH=[9.,7.,8.,9.,8.,10.,10.0, 11.0, 12.0, 11.0, 10.0, 10.0, 11.0, 12.0, 11.0, 10.0,7.,8.,8.,9.,9.,10.,11.,10.,12.,11.,10.,12.]
const TOUR=[Vector2(0,-96),Vector2(480,-96),Vector2(960,-96),Vector2(1248,-96),Vector2(1248,-576),Vector2(960,-576),Vector2(480,-576),Vector2(0,-576),Vector2.ZERO]
var house=-1
var residence=0
var properties=[0]
var avatar=0
var tour=-1
var aiming=false
var night=false
var lights
var motor_sounds=[]
var skipper
func is_boat(id):
	return id in BOATS
func on_land(x):
	return absf(x)<479 or absf(x-1440)<479
func motor(id):
	var wav=AudioStreamWAV.new()
	wav.format=AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate=22050
	wav.loop_mode=AudioStreamWAV.LOOP_FORWARD
	wav.loop_end=22050
	var data=PackedByteArray()
	data.resize(44100)
	var freq=[68,47,114,92,104,39,168,41,131,84,150,123,88,36][id]
	var timbre=[.56,.31,.81,.62,.7,.21,.08,.28,.8,.42,.91,.68,.66,.28][id]
	for j in 22050:
		var t=TAU*j/22050.
		var a=t*freq+.14*sin(t*(id+4))
		var pulse=pow(.5+.5*cos(a+.19*sin(2.*a)),5.)-.246
		var y=.26*pulse+.064*sin(a)+.051*sin(2.*a+.23*sin(t*9.))+timbre*(.041*sin(3*a)+.021*sin(6*a))
		y*=.83+.14*sin((12+id)*t)+.03*sin(t*3)
		if is_boat(id):y+=.049*sin(a*.5+.76*sin(2.*a))+.016*randf_range(-1,1)
		data.encode_s16(j*2,int(30200*y))
	wav.data=data
	return wav
func room_ok(p,house=-1):
	if house<0:house=self.house
	if house==0:return studio.path(p-room_center(0))
	if house==27 and p.x>PLOTS[house]+5.7:return preload("res://panorama.gd").hall(p-room_center(house))
	var a=absf(p.x-PLOTS[house])
	var z=p.y-room_center(house).y
	if house>=6 and z>6.38:
		if z<7.6:return a<1.46
		return a<4.4 and z<13.45 and (z<12.5 or a<2.8)
	if house>=16 and z< -5.52 and a<2.2:return false
	var w=WIDTH[house]
	if a>w-.44 or absf(z)>6.38:return false
	if z<-2.15 and a>w-3.27:return false
	if z>-2.37 and z<4.3:
		if p.x>PLOTS[house]+w-3.51 or p.x<PLOTS[house]-w+2.36:return false
	return true
func room_center(i):
	if i>=22:return Vector2(PLOTS[i],-33.)
	if i>=16:return ridge.north.center(i)
	return Vector2(PLOTS[i],-32. if i<6 else ridge.CENTRE)
func entrance(i):
	return room_center(i)+Vector2(0,17.)
func nearest_plot():
	for i in PLOTS.size():
		if pos.distance_to(entrance(i))<5:return i
	return -1
func inspect_house(i):
	if online or on_wheel or i not in properties:return
	beach.start(-1)
	hud.panel("")
	if v in CARS:
		fleet[v].position=ground(pos,.017)
		fleet[v].rotation.y=-facing
		parked=v
	v=-1
	house=i
	inside=true
	pos=room_center(i)+Vector2(0,-2)
	doors.restore()
	facing=PI
	set_vehicle(-1)
	animate(0.)
	save_game()
func live_here():
	if house<0 or online or house not in properties:return
	residence=house
	save_game()
	note("Теперь дома • "+HOMES[house])
func change_hero():
	avatar=(avatar+1)%portrait.count()
	change_clothes()
	browse(2,selection)
	save_game()
func intercity():
	if online:return
	if tour>=0:
		tour=-1
		hud.panel("")
		save_game()
		return
	if job>=0 and hud.confirm!=95:
		hud.confirm=95
		return
	home()
	job=-1
	tour=0
	pos=Vector2.ZERO
	facing=0.
	set_vehicle(last_car)
	save_game()
	note("Два моста  •  пройди все точки на машине")
