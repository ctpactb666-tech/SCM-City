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
	for j in 3:
		h.trigger("island")
		h.trigger("boardplane")
		assert(f.phase==f.BAY)
		h.trigger("launch")
		for i in 425:f.tick(.05)
		h.trigger("walk")
		f.tick(.05)
		assert(f.phase==f.DECK and f.ship.suit.visible)
		h.trigger("reenter")
		h.trigger("launch")
		assert(f.chart)
		assert(f.phase==f.SPACE)
		h.trigger("pick"+str(j))
		h.trigger("land")
		assert(f.phase==f.SPACE)
		h.trigger("faster")
		for i in 300:
			f.tick(.05)
			if f.ready():break
		assert(f.ready())
		h.trigger("land")
		for i in 510:
			if not f.phase:break
			f.tick(.05)
		assert(not f.phase and g.pos.distance_to(f.FIELD[j])<9 and g.legal(g.pos))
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
	assert(not d.active)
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
		if car!=6:assert(g.powertrain.gear>=4)
	g.home()
	assert(not g.powertrain.running)
	h.trigger("homes")
	h.trigger("district")
	h.trigger("district")
	h.trigger("house15")
	assert(g.house==15)
	h.trigger("facade")
	g.animate(.05)
	assert(g.ridge.preview and g.cam.position.y>55)
	h.trigger("facade")
	h.trigger("settle")
	assert(15 not in g.properties)
	g.cash=50000001
	h.trigger("settle")
	assert(g.cash==50000001)
	h.trigger("settle")
	h.trigger("settle")
	assert(g.cash==1 and g.residence==15 and 15 in g.properties)
	assert(15 in g.read_profile(g.profile_code())[15])
	g.testing_save=true
	g.save_game()
	g.restore()
	assert(g.residence==15 and g.house==15 and g.cash==1)
	g.testing_save=false
	g.visit(false)
	assert(g.legal(g.pos) and g.nearest_plot()==15 and g.phone.request(0))
	assert(g.fleet[0].position.y>51)
	h.trigger("return")
	h.trigger("carport")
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
	g.inspect_house(15)
	g.visit(false)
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
	g.set_vehicle(6)
	h.panel("")
	g.controls.value[4]=0
	h.press(0,h.joystick()+Vector2.UP*96,true)
	h.drag(0,h.joystick()+Vector2.RIGHT*96,Vector2(96,96))
	assert(h.joy.x>.7 and h.joy.y==0.)
	h.press(0,Vector2.ZERO,false)
	assert(h.joy==Vector2.ZERO)
	print("SHORE_AND_CONTROLS_OK")
	print("EXPEDITION_OK")
	quit()
