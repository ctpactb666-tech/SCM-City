extends SceneTree
func _initialize():call_deferred("run")
func run():
	var g=load("res://main.tscn").instantiate()
	root.add_child(g)
	g.test=true
	g.set_process(false)
	g.restore()
	var h=g.hud
	var f=g.flight
	h.trigger("island")
	assert(g.legal(g.pos))
	for j in f.FIELD.size():
		h.trigger("island")
		h.trigger("boardplane")
		assert(f.phase==f.BAY)
		h.trigger("launch")
		assert(f.phase==f.BAY)
		h.joy=Vector2.UP
		for i in 106:f.tick(.05)
		h.trigger("launch")
		for i in 52:f.tick(.05)
		assert(f.phase==f.CLIMB and f.pilot.height==0.)
		h.bindings[1]="up"
		for i in 47:f.tick(.05)
		assert(f.pilot.height>4 and f.pilot.point.distance_to(f.PAD)<.1)
		h.trigger("mode")
		h.joy=Vector2.UP
		var last=f.jet.position
		var eye=g.cam.position
		h.trigger("assist")
		for i in 540:
			f.tick(.05)
			assert(last.distance_to(f.jet.position)<11.)
			assert(eye.distance_to(g.cam.position)<12.)
			last=f.jet.position
			eye=g.cam.position
			if f.phase==f.SPACE:break
		assert(f.phase==f.SPACE and not f.pilot.docked and not f.ship.gear.visible)
		assert(f.pilot.forward_mode and f.speed>28 and h.bindings.has(1))
		assert(f.pilot.point.length()>600. and absf(f.pilot.heading-PI/2.)<.003)
		h.bindings.clear()
		h.joy=Vector2.ZERO
		for i in 410:
			f.tick(.05)
			if f.pilot.point.length()<21:break
		h.bindings[4]="stopjet"
		for i in 15:f.tick(.05)
		assert(not f.pilot.cruise and f.speed<.5)
		h.bindings.clear()
		h.trigger("mode")
		for i in 3:h.trigger("view")
		assert(f.pilot.camera==3)
		for i in 320:
			h.joy=(-f.pilot.point).rotated(-f.pilot.heading).limit_length()
			f.tick(.05)
			if f.pilot.point.length()<3:break
		h.joy=Vector2.ZERO
		h.trigger("assist")
		assert(f.pilot.precision)
		for i in 8:f.tick(.05)
		h.trigger("assist")
		h.trigger("view")
		h.bindings[2]="down"
		for i in 220:
			f.tick(.05)
			if f.pilot.docked:break
		assert(f.pilot.docked and f.ship.leg>.99)
		for i in 40:f.tick(.05)
		h.trigger("walk")
		f.tick(.05)
		assert(f.phase==f.DECK and f.ship.suit.visible)
		h.trigger("reenter")
		h.joy=Vector2.UP
		for i in 106:f.tick(.05)
		h.trigger("launch")
		assert(f.phase==f.RETURN)
		h.bindings[1]="up"
		for i in 148:f.tick(.05)
		h.trigger("mode")
		h.joy=Vector2.UP
		for i in 180:
			f.tick(.05)
			if f.pilot.return_window():break
		assert(not f.chart)
		h.trigger("maporbit")
		assert(f.chart)
		h.trigger("pick"+str(j))
		h.trigger("faster")
		for i in 385:
			f.tick(.05)
			if f.ready():break
		assert(f.ready())
		h.trigger("land")
		h.bindings[1]="down"
		for i in 630:
			f.tick(.05)
			if not f.sky.visible:break
		assert(not f.sky.visible)
		h.joy=Vector2.UP
		for i in 260:
			f.tick(.05)
			if f.pilot.point.distance_to(f.FIELD[j])<22:break
		h.trigger("mode")
		h.joy=Vector2.ZERO
		h.bindings[1]="down"
		for i in 460:
			h.joy=(f.FIELD[j]-f.pilot.point).rotated(-f.pilot.heading).limit_length()
			f.tick(.05)
			if f.phase==f.BAY:break
		assert(f.phase==f.BAY and f.pilot.touchdown)
		h.joy=Vector2.UP
		for i in 125:f.tick(.05)
		h.trigger("backout")
		assert(not f.phase and g.pos.distance_to(f.FIELD[j])<18 and g.legal(g.pos))
		assert(f.approach() and f.hangar.distance_to(f.FIELD[j])<8.4)
		assert(absf(f.jet.position.y-(233.42 if j==3 else 2.42))<.04)
		h.trigger("boardplane")
		assert(f.phase==f.BAY and not f.pilot.touchdown)
		h.trigger("backout")
		assert(not f.phase and f.approach())
	print("VTOL_RETURN_OK")
	h.trigger("alps")
	h.trigger("aircraft")
	assert(f.jet==f.floatplane.model)
	h.joy=Vector2(.6,-.41)
	for i in 20:f.tick(.05)
	assert(f.yaw<0)
	h.joy=Vector2.ZERO
	h.trigger("jumpout")
	f.tick(.05)
	h.trigger("open")
	for i in 2300:
		f.tick(.05)
		if f.phase==f.LANDED:break
	assert(f.phase==f.LANDED)
	h.trigger("leave")
	g.home()
	g.set_vehicle(3)
	g.pos=Vector2(39,94)
	g.kit[6]=1
	g.kit[7]=1
	h.trigger("seat")
	h.trigger("dive2")
	var d=g.blue.sea
	assert(d.active and d.quest==2)
	assert(d.root.has_node("SandBars") and d.root.has_node("SeaGrass2"))
	assert(d.spots[0].position.distance_to(d.spots[1].position)>9.)
	assert(d.spots[1].position.distance_to(d.spots[2].position)>9.)
	check_kit(d)

	var money=g.cash
	for i in 3:
		d.at=d.goal()+Vector3.UP
		d.frame(.04)
		h.trigger("collect")
		assert(d.carrying and d.step==i)
		h.trigger("deliver")
		assert(d.transfer==0.)
		d.at=Vector3(3,-.25,0)
		d.frame(.04)
		h.trigger("deliver")
		for j in 25:d.frame(.05)
		assert(d.step==i+1 and not d.carrying)
	assert(g.cash==money+4600)
	h.trigger("climb")
	assert(g.shore.climb.active)
	for frame in 340:
		g.drive(.05,Vector2.ZERO)
		g.animate(.05)
		if not g.shore.climb.active:break
	assert(g.v>=0 and g.blue.seated)
	assert(not d.active)
	var old_avatar=g.avatar
	for k in g.AVATARS.size():
		g.avatar=k
		d.start(2)
		check_kit(d)
		d.stop()
	g.avatar=old_avatar
	print("SCUBA_GEAR_OK")
	h.trigger("beach")
	assert(g.legal(g.pos))
	for j in 6:
		h.trigger("gesture")
		h.trigger("emote"+str(j))
		for i in 15:
			g.clock+=.05
			g.animate(.05)
		assert(g.beach.action==j and g.beach.invited)
	h.trigger("stopmove")
	g.home()
	var person=g.patrol.people[0]
	g.pos=person.point+Vector2.RIGHT
	g.beach.start(0)
	assert(g.beach.partner>=0)
	g.beach.start(-1)
	for i in [5,6,7]:
		g.face=[1,i,4]
		g.change_clothes()
		assert(g.read_profile(g.profile_code())[18][1]==i)
	for k in ["sail","angling","scuba"]:
		h.trigger(k)
		assert(g.v==3)
	assert(h.page=="dive")
	g.home()
	g.pos=Vector2.ZERO
	h.trigger("phone")
	assert(h.page=="phone" and not g.phone.request(10))
	h.trigger("deliver_car")
	assert(g.parked==0 and g.v<0)
	g.testing_save=true
	g.save_game()
	g.restore()
	assert(g.parked==0)
	g.testing_save=false
	g.pos=g.phone.point()+Vector2.RIGHT*2.
	h.trigger("pickup")
	assert(g.v==0)
	g.ride(-1)
	h.trigger("phone")
	h.trigger("stash")
	assert(g.parked==-1)
	g.home()
	for car in g.CARS:
		g.set_vehicle(car)
		for j in 121:
			g.speed=g.SPEED[car]*j/120.
			g.powertrain.tick(car,.033)
		assert(g.powertrain.running)
		assert(g.powertrain.gear>=4)
	g.home()
	assert(not g.powertrain.running)
	h.trigger("homes")
	h.trigger("district")
	h.trigger("district")
	var previous=g.pos
	h.trigger("house15")
	assert(g.house==-1 and previous==g.pos and g.atlas.name==g.HOMES[15])
	g.pos=g.room_center(15)+Vector2(0,8.4)
	g.cash=1
	h.trigger("door")
	assert(15 not in g.properties and g.house==-1)
	g.cash=50000001
	h.trigger("door")
	assert(g.cash==50000001)
	h.trigger("door")
	h.trigger("door")
	assert(g.cash==1 and g.residence==15 and 15 in g.properties)
	assert(15 in g.read_profile(g.profile_code())[15])
	g.yaw=0.
	for j in 28:g.drive(.05,Vector2.UP*.55)
	assert(g.house==15 and g.legal(g.pos))
	g.testing_save=true
	g.save_game()
	g.restore()
	assert(g.residence==15 and g.house==15 and g.cash==1)
	g.testing_save=false
	g.home()
	g.pos=g.entrance(15)
	assert(g.legal(g.pos) and g.nearest_plot()==15 and g.phone.request(0))
	assert(g.fleet[0].position.y>51)
	g.pos=g.ridge.bay(15)+Vector2(0,5.7)
	g.phone.open(true)
	assert(h.page=="phone" and g.legal(g.pos))
	h.trigger("deliver_car")
	assert(g.parked==0 and g.phone.point()==g.ridge.bay(15))
	g.pos=g.phone.point()+Vector2(0,3.)
	h.trigger("pickup")
	assert(g.v==0 and g.legal(g.pos))
	for j in 35:g.drive(.04,Vector2.UP)
	assert(g.pos.y>g.ridge.ROAD-7.7)
	g.ride(-1)
	var parked_at=g.phone.point()
	g.atlas.home_pin(15)
	assert(g.phone.point()==parked_at)
	g.home()
	for z in range(-887,-760):
		for x in [1514.,1536.,1558.]:
			assert(g.ground(Vector2(x,z)).y==0.)
	for z in range(-976,-764):
		assert(g.legal(Vector2(1248,z)))
	for x in range(1050,1847):
		assert(g.legal(Vector2(x,-976)))
	g.home()
	g.traffic_points.clear()
	for k in g.CARS:
		g.set_vehicle(k)
		assert(g.fleet[k].get_meta("wheels").size()==4)
		for j in 40:
			g.roll(g.fleet[k],.26,g.art.RADIUS[k],.45)
			for hub in g.fleet[k].get_meta("wheels"):
				var caliper=hub.get_meta("caliper")
				assert(caliper.position==hub.position and caliper.basis.y.is_equal_approx(Vector3.UP))
				assert(absf(hub.position.y-hub.get_meta("radius"))<.0001)
		g.pos=Vector2(24,-7.95)
		g.facing=0.
		g.speed=1.5
		for i in 10:g.drive(.05,Vector2(0,-.08))
		assert(g.pos.y>=-8.5 and g.shore.hop==0.)
		g.pos.y=-7.95
		g.speed=18.
		g.drive(.05,Vector2.UP)
		assert(g.pos.y< -8.5 and g.shore.hop>0.)
		for i in 14:g.drive(.05,Vector2.ZERO)
		assert(g.pos.y>=-14.71 and g.shore.hop==0.)
	g.home()
	g.set_vehicle(3)
	g.pos=Vector2(45,34)
	g.facing=0.
	g.speed=14.
	for i in 62:g.drive(.05,Vector2.UP)
	assert(g.pos.y<26 and g.pos.y>24 and absf(g.speed)<.01)
	h.trigger("exit")
	for i in 18:g.drive(.05,Vector2.ZERO)
	assert(g.shore.swimming and not g.shore.afloat() and g.shore.near())
	h.trigger("reboard")
	for i in 24:g.drive(.05,Vector2.ZERO)
	assert(g.v==3 and g.pos.y>27)
	h.trigger("exit")
	for i in 20:g.drive(.05,Vector2.ZERO)
	for i in 80:g.drive(.05,Vector2.DOWN)
	assert(g.shore.afloat())
	h.bindings[8]="down"
	for i in 25:g.drive(.05,Vector2.ZERO)
	h.bindings.clear()
	assert(g.shore.depth>1. and g.blue.sea.water)
	h.bindings[8]="down"
	for i in 600:g.drive(.05,Vector2.ZERO)
	assert(g.shore.depth==0. and not g.blue.sea.water and g.shore.recovering)
	h.bindings.clear()
	for i in 194:g.drive(.05,Vector2.UP)
	assert(not g.shore.swimming and not g.blue.sea.water and g.pos.y<18)
	for k in g.BOATS:
		g.set_vehicle(k)
		g.facing=PI
		g.pos=Vector2(600,244)
		g.speed=14.
		for i in 125:g.drive(.05,Vector2.UP)
		assert(g.shore.sandy(g.pos))
		h.trigger("exit")
		for i in 90:g.drive(.05,Vector2.UP)
		assert(not g.shore.swimming and g.flight.metric(g.pos)<.96)
	g.home()
	g.set_vehicle(1)
	h.panel("")
	g.controls.value[4]=0
	h.press(0,h.joystick()+Vector2.UP*96,true)
	h.drag(0,h.joystick()+Vector2.RIGHT*96,Vector2(96,96))
	assert(h.joy.x>.7 and h.joy.y==0.)
	h.press(0,Vector2.ZERO,false)
	assert(h.joy==Vector2.ZERO)
	print("SHORE_AND_CONTROLS_OK")
	g.home()
	await check_city(g,h)
	check_pass(g,h)
	check_sea(g,h)
	check_park(g,h)
	check_ocean(g,h)
	check_cars(g,h)
	print("EXPEDITION_OK")
	quit()

func check_city(g,h):
	var d=g.depot
	var s=g.streets
	h.panel("")
	for k in g.CARS:
		var car=g.fleet[k]
		g.set_vehicle(k)
		g.speed=-2.
		g.animate(.05)
		assert(car.get_node("Reverse").visible)
		g.speed=21.
		h.brake=true
		g.animate(.05)
		assert(not car.get_node("Reverse").visible)
		g.fx.tick(.05)
		assert(g.fx.targets.get("skid",0.)>0.)
		h.brake=false
	g.home()
	assert(g.controls.value.size()==8)
	assert(g.traffic[0].has_meta("lod_shell"))
	print("DETAIL_OK")
	h.panel("menu")
	h.trigger("settings")
	assert(h.page=="phone" and g.phone.app=="settings")
	g.phone.launch("credits")
	assert(h.page=="phone" and g.phone.app=="credits")
	assert(d.credits.BOOK.size()>=20)
	for i in d.credits.BOOK.size():
		assert(d.credits.index==i and d.credits.BOOK[i].size()==6)
		g.phone.launch("refNext")
	assert(d.credits.index==0)
	g.phone.launch("navBack")
	assert(h.page=="phone" and g.phone.app=="settings")
	g.home()
	print("CREDITS_OK")
	for j in d.available:
		d.index=j
		h.trigger("depot")
		assert(h.page=="depot" and d.model)
		h.trigger("dpStart")
		if j==9:
			h.bindings[0]="up"
			for i in 30:d.tick(.05)
		var prev=g.pos
		h.fire=true
		for i in 24:d.tick(.05)
		print("Vehicle movement ",j)
		assert(d.active and g.pos.distance_to(prev)>.35)
		h.trigger("dpBack")
		assert(not d.active and g.player.visible)
		await process_frame
	if d.available:print("DEPOT_OK")
	for z in [-96,-576]:
		g.set_vehicle(3)
		g.pos=Vector2(720,z+35)
		g.facing=0.
		for i in 70:g.shore.sail(Vector2.UP)
		assert(g.pos.y<z-33)
		g.set_vehicle(-1)
		g.pos=Vector2(465,z)
		g.set_vehicle(0)
		g.facing=PI/2
		for i in 510:
			g.speed=20.
			g.shore.roll(Vector2.RIGHT,.05)
			if i==254:
				g.animate(.016)
				assert(g.fleet[0].position.y>14.)
		assert(g.pos.x>=974.)
		g.pos=Vector2(720,z+7)
		g.set_vehicle(-1)
		g.animate(.016)
		assert(g.player.position.y>=15 and g.legal(g.pos))
	print("BRIDGE_OK")
	g.home()
	for i in 1850:
		g.clock+=.05
		g.street_tick(.05)
	print("BUS ",s.routes[0].count," ",s.routes[0].stops," ",s.routes[1].count," ",s.routes[1].stops)
	assert(s.routes[0].stops>=2 and s.routes[1].stops>=2)
	print("BUS_OK")

func check_pass(g,h):
	var r=g.ridge.north
	g.home()
	g.set_vehicle(0)
	h.trigger("north")
	assert(g.v==0 and g.legal(g.pos) and not h.page)
	for line in r.routes:
		g.pos=Vector2(line[0].x,line[0].z)
		for j in range(1,line.size()):
			var q=line[j]
			var p=Vector2(q.x,q.z)
			g.speed=21.
			g.shore.roll(p-g.pos,.133)
			assert(g.pos.distance_to(p)<.02)
			assert(absf(g.ground(p).y-q.y)<.22)
			if j%55==0:
				g.facing=atan2(q.x-line[j-1].x,line[j-1].z-q.z)
				assert(g.exit_point(p,g.facing)!=null)
	g.home()
	h.trigger("homes")
	for n in 3:h.trigger("district")
	assert(h.homes_tab==3)
	g.cash=3500000
	for k in range(16,22):
		h.trigger("house"+str(k))
		assert(g.house==-1 and g.atlas.name==g.HOMES[k])
		g.pos=g.room_center(k)+Vector2(0,8.4)
		assert(g.legal(g.pos) and absf(g.ground(g.pos).y-r.HEIGHTS[k-16])<.01)
		var before=g.cash
		h.trigger("door")
		assert(before==g.cash)
		h.trigger("door")
		assert(g.cash==before-g.VALUES[k] and g.residence==k)
		h.trigger("door")
		assert(g.cash==before-g.VALUES[k])
		g.pos=r.bay(k)+Vector2(0,5.7)
		g.phone.open(true)
		assert(g.legal(g.pos) and h.page=="phone")
		h.trigger("deliver_car")
		assert(g.parked==0 and g.phone.point()==r.bay(k))
		g.pos=g.phone.point()+Vector2(0,3.)
		h.trigger("pickup")
		assert(g.v==0 and g.legal(g.pos))
		for j in 35:g.drive(.04,Vector2.UP)
		assert(g.pos.y>r.Z[k-16]-7.7)
		g.ride(-1)
		assert(g.legal(g.pos))
	assert(21 in g.read_profile(g.profile_code())[15])
	g.testing_save=true
	g.save_game()
	g.restore()
	assert(g.residence==21 and g.legal(g.pos))
	g.testing_save=false
	print("NORTH_PASS_OK")

func check_kit(d):
	var sk=d.rig.get_meta("sk")
	assert(d.fins.size()==2)
	assert(sk.has_node("TankMount/Tank") and sk.has_node("MaskMount/Mask"))
	d.at.y=-6.
	for j in 17:
		d.frame(.052)
		for i in 2:
			var side=["Left","Right"][i]
			var fin=d.fins[i]
			var mount=fin.get_parent()
			var bone=sk.find_bone("mixamorig_"+side+"Foot")
			assert(mount is BoneAttachment3D and mount.bone_idx==bone)
			assert(fin.transform.is_equal_approx(fin.get_meta("socket")))
			var joint=sk.global_transform*sk.get_bone_global_pose(bone)
			var pose=joint*fin.transform
			assert(pose.origin.distance_to(joint.origin)<.001)
			var tip=sk.to_global(sk.get_bone_global_pose(sk.find_bone("mixamorig_"+side+"ToeBase")).origin)
			assert((-pose.basis.z).dot((tip-pose.origin).normalized())>.68)

func check_sea(g,h):
	g.home()
	var weather=g.weather
	weather.volume=80
	weather.remaining=9.
	weather.current=0
	weather.weather=weather.STATES[0]
	g.pos=Vector2(12.,23.)
	g.fx.tick(.05)
	assert(g.fx.targets.surf==0. and g.fx.targets.swell==0.)
	weather.weather=weather.STATES[1]
	g.fx.tick(.05)
	assert(g.fx.targets.surf>.1)
	g.pos=Vector2(12.,-130.)
	g.fx.tick(.05)
	assert(g.fx.targets.surf==0.)
	weather.current=4
	weather.weather=weather.STATES[4]
	g.fx.tick(.05)
	assert(g.fx.targets.rain>0.)
	g.blue.sea.set_water(true)
	g.fx.tick(.05)
	assert(g.fx.targets.rain==0. and g.fx.targets.deep>0.)
	g.blue.sea.set_water(false)
	weather.rng.seed=879
	var visited={}
	for k in 160:
		weather.light_clock(weather.remaining*weather.CYCLE/24.+.01)
		visited[weather.current]=true
		assert(weather.remaining>0. and weather.remaining<=28.)
		if weather.current==4:assert(weather.remaining>5.99)
	assert(visited.size()==5)
	var day=weather.day
	weather.hour=23.99
	weather.light_clock(1.)
	assert(weather.day==day+1 and weather.hour<.1)
	weather.rest()
	assert(absf(weather.hour-8.)<.01 and not g.night)
	print("AUTOMATIC_WEATHER_OK")
	weather.hour=19.99
	weather.light_clock(1.)
	assert(g.night)
	for i in 5:
		var ship=g.ships[i]
		var start=ship.position
		weather.tick(.05)
		assert(ship.position.z>670. and ship.position!=start)
	g.pos=Vector2(20,0)
	g.animate(.05)
	h.trigger("phone")
	var ph=g.phone
	var view=g.cam.global_transform
	var fov=g.cam.fov
	for i in 16:
		ph.raise_hand(.05)
		assert(g.cam.global_transform.is_equal_approx(view) and is_equal_approx(g.cam.fov,fov))
	assert(ph.device.get_node("CloseGrip").visible)
	assert(ph.device.visible and ph.pixel(h.size*.5).distance_to(ph.PX*.5)<1.)
	var at=h.size*.5
	ph.touch(4,at,true)
	ph.touch(4,at-Vector2(123,0),false)
	assert(ph.sheet==1 and ph.pointer==-99)
	assert(g.cam.global_transform.is_equal_approx(view) and is_equal_approx(g.cam.fov,fov))
	ph.launch("climate")
	assert(h.page=="phone" and ph.app=="climate" and ph.device.visible)
	ph.launch("navHome")
	ph.launch("settings")
	ph.launch("graphics")
	var quality=g.controls.value[3]
	ph.launch("quality1")
	assert(g.controls.value[3]==1 and h.page=="phone" and ph.device.visible)
	ph.launch("quality"+str(quality))
	ph.launch("navBack")
	assert(ph.app=="settings")
	ph.launch("navRecent")
	assert(ph.app=="recent" and "settings" in ph.recent)
	ph.launch("navHome")
	assert(ph.app=="" and h.page=="phone")
	ph.launch("navBack")
	assert(h.page=="" and not ph.device.visible and g.cam.near>.07)
	h.panel("")
	print("WEATHER_PHONE_OK")

func check_park(g,h):
	g.home()
	g.controls.value[4]=2
	g.pos=Vector2(38,5)
	g.facing=PI
	if 0 not in g.own:g.own.append(0)
	g.set_vehicle(0)
	g.tanks[0]=100.
	g.traffic_points.clear()
	g.speed=18.
	h.brake=true
	g.drive(.04,Vector2(.6,-.8))
	assert(g.speed<18. and g.slip>0.)
	h.brake=false
	g.facing=PI
	g.rudder=0.
	g.slip=0.
	var wet=false
	for i in 200:
		g.drive(.04,Vector2.UP)
		g.animate(.04)
		g.park.spray(.04)
		wet=wet or g.wash.active>0
		if g.pos.y>25.4:break
	print("BEACH_DRIVE ",g.pos," wet=",wet)
	assert(wet and g.pos.y>25. and g.pos.y<27.)
	g.animate(.016)
	h.trigger("exit")
	assert(g.v<0 and g.shore.swimming and g.phone.close_enough() and not g.shore.afloat())
	var start=g.pos
	g.yaw=PI
	for i in 88:g.drive(.05,Vector2.UP)
	assert(g.shore.afloat())
	for i in 116:
		g.drive(.05,Vector2.DOWN)
		if g.pos.distance_to(start)<.22:break
	h.trigger("pickup")
	assert(g.v==0 and not g.shore.swimming)
	for i in 135:g.drive(.04,Vector2.DOWN)
	assert(g.pos.y<16.)
	h.trigger("park")
	assert(g.park.action()=="gym")
	h.trigger("gym")
	g.hp=65
	g.animate(.02)
	assert(g.park.work>0.)
	for angle in [-.8,-.25,0.,.25,.8]:
		g.yaw=angle
		g.update_camera(.05)
		assert(g.cam.position.distance_to(g.player.position)>3.)
	for i in 162:g.drive(.05,Vector2.ZERO)
	assert(g.park.work==0. and g.hp==80)
	g.pos=g.park.CENTERS[0]+g.park.PET
	var pets=g.park.pets
	g.cash=3500
	h.trigger("pet")
	assert(h.page=="pets")
	for i in 5:
		pets.select(i)
		pets.frame(.03)
		assert(pets.sample.limbs.size()==4 and pets.sample.ears.size()==2)
	h.trigger("petSlot1")
	h.trigger("petTake")
	assert(g.cash==3500 and pets.confirmed)
	h.trigger("petTake")
	assert(g.cash==300 and pets.active==1 and h.page=="")
	var copy=g.read_profile(g.profile_code())
	assert(copy[19]==[[0,1],1])
	assert(pets.checked([[0,1,1],1]).is_empty() and pets.checked([[0],3]).is_empty())
	g.testing_save=true
	g.save_game()
	pets.equip(-1)
	g.restore()
	g.testing_save=false
	assert(pets.active==1 and g.cash==300)
	h.trigger("pets")
	h.trigger("petSlot2")
	h.trigger("petTake")
	assert(g.cash==300 and not pets.feedback.is_empty())
	h.trigger("petSlot1")
	h.trigger("petTake")
	assert(g.cash==300 and pets.active==1)
	h.trigger("pets")
	h.trigger("petLeave")
	assert(pets.active==-1 and pets.owned==[0,1])
	g.home()
	g.shore.enter()
	g.pos=Vector2(45,42)
	g.yaw=PI
	g.facing=PI
	for i in 52:
		g.drive(.04,Vector2.UP)
		g.animate(.04)
		var sk=g.player.get_meta("sk")
		var space=g.player.global_transform.affine_inverse()*sk.global_transform
		var left=space*sk.get_bone_global_pose(g.rig.joint(sk,"LeftHand")).origin
		var right=space*sk.get_bone_global_pose(g.rig.joint(sk,"RightHand")).origin
		assert(left.is_finite() and right.is_finite() and absf(left.y-right.y)<.12 and left.x<right.x)
	print("PETS_AND_BREASTSTROKE_OK")
	print("PARK_AND_WADING_OK")

func check_ocean(g,h):
	var a=g.anchorage
	g.home()
	var w=g.weather
	w.current=1
	w.weather=w.STATES[1]
	var sh=g.shore
	sh.enter()
	var owned=g.own.duplicate()
	for i in [1,0]:
		g.pos=a.SITES[i]+Vector2(3.55,0).rotated(-a.HEADINGS[i])
		assert(a.nearby()==i)
		h.trigger("takeYacht")
		if i==1:
			h.trigger("helmYacht")
			assert(h.page=="" and a.taken<0 and g.v<0)
			continue
		assert(h.page=="start_yacht")
		h.trigger("helmYacht")
		assert(g.v<0)
		for j in 3:
			for n in 4-a.rings[j]:h.trigger("ring"+str(j))
		h.trigger("helmYacht")
		assert(sh.climb.active and sh.climb.ladder)
		for j in 260:
			g.drive(.05,Vector2.ZERO)
			g.animate(.05)
			if not sh.climb.active:break
		assert(g.v==5 and g.own==owned and not a.hulls[i].visible)
	for k in [3,4,8,9,11,12,13]:
		g.home()
		g.pos=Vector2(0,104)
		g.set_vehicle(k)
		h.trigger("exit")
		for j in 18:g.drive(.05,Vector2.ZERO)
		h.trigger("reboard")
		assert(sh.climb.active)
		for j in 280:
			g.drive(.05,Vector2.ZERO)
			g.animate(.05)
			assert(g.player.position.is_finite())
			var sk=g.player.get_meta("sk")
			for bone in ["LeftHand","RightHand","LeftFoot","RightFoot"]:
				var limb=sk.get_bone_global_pose(g.rig.joint(sk,bone))
				assert(limb.is_finite() and limb.origin.length()<3. and limb.basis.x.length()<1.25)
			if not sh.climb.active:break
		assert(g.v==k)
	print("BOARDING_AND_SECURITY_OK")
	g.home()
	g.set_vehicle(3)
	var f=g.funnel
	w.current=4
	w.weather=w.STATES[4]
	w.remaining=12.
	w.next_bolt=0.
	f.eye=Vector2(88,245)
	f.tick(.05,true)
	g.pos=f.center+Vector2(65,0)
	w.tick(.05)
	assert(w.thunder>0. and f.column.visible and f.bolt.visible and f.drift.x<0.)
	var slow=f.drift.length()
	g.pos=f.center+Vector2(22,0)
	w.tick(.05)
	assert(f.drift.length()>slow)
	g.pos=f.center+Vector2(11,0)
	w.tick(.05)
	assert(f.trapped and g.v==-1)
	for i in 45:f.lift(.05)
	assert(g.player.position.y>10.)
	for i in 51:
		if f.trapped:f.lift(.05)
	assert(g.intake==0 and g.hp==100 and g.pos==g.SERVICES[0] and g.cause=="Морской смерч")
	g.hud.trigger("release")
	assert(g.intake==-1 and g.pos==g.SERVICES[0]+Vector2(0,18))
	g.pos=f.center
	sh.enter()
	w.tick(.05)
	assert(f.trapped)
	f.lift(5.)
	assert(g.intake==0)
	g.release()
	print("STORM_RESCUE_OK")

func check_cars(g,h):
	g.home()
	h.panel("shop")
	for i in g.CARS.size():
		var k=g.CARS[i]
		if k not in g.own:g.own.append(k)
		g.browse(0,i)
		h.trigger("lacquer"+str(i+1))
		assert(g.model.get_meta("finish")==i+1 and g.fleet[k].get_meta("finish")==0)
		h.trigger("repaint")
		assert(g.fleet[k].get_meta("finish")==i+1)
		h.trigger("inspect")
		assert(g.finish.zoom and g.cam.fov==28.)
	h.panel("")
	var copy=g.read_profile(g.profile_code())
	assert(copy[21]==[1,2,3])
	var legacy=copy.duplicate(true)
	legacy[21].append_array([4,5,6])
	legacy[1].append_array([6,7,10])
	var upgraded=g.read_profile("SCM1-"+Marshalls.utf8_to_base64(JSON.stringify(legacy)))
	assert(upgraded[21]==copy[21] and upgraded[1]==copy[1] and upgraded[0]==copy[0]+23700)
	for old in g.RETIRED:assert(g.fleet[old]==null and old not in g.CARS)
	assert(g.read_profile("SCM1-"+Marshalls.utf8_to_base64(JSON.stringify(copy.slice(0,21))))[21]==[0,0,0])
	for k in g.CARS:
		g.set_vehicle(k)
		var prev=g.cam.fov
		h.trigger("driverView")
		g.speed=10.
		g.rudder=.66
		g.update_camera(.05)
		assert(g.cabin.active and g.cabin.root.visible and not g.fleet[k].visible)
		assert(g.cabin.readout.text=="36" and g.cabin.steering<0.)
		g.speed=-2.
		g.update_camera(.05)
		assert(g.cabin.reversing and g.fleet[k].visible and not g.cabin.root.visible)
		g.speed=0.
		g.update_camera(.05)
		assert(g.cabin.root.visible)
		g.set_vehicle(-1)
		assert(not g.cabin.active and g.cam.fov==prev)
	print("DRIVER_PAINT_OK")
