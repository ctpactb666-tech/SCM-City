extends SceneTree
# Drive the actual movement controller from spawn to the end of both circuits.
var g
func _initialize():
	call_deferred("run")
func travel(to):
	var fuel=3200
	while g.pos.distance_to(to)>(.3 if g.v<0 else 1.4) and fuel>0:
		var delta=to-g.pos
		var steer=delta.normalized()
		if g.v<0:
			g.yaw=atan2(steer.x,-steer.y)
			g.drive(1./30,Vector2.UP)
		else:
			var diff=wrapf(atan2(steer.x,-steer.y)-g.facing,-PI,PI)
			var steer_axis=clampf(diff*2,-1.,1.)
			var gas=.14 if absf(diff)>.49 else minf(.64,delta.length()*.027+.13)
			g.drive(1./30,Vector2(steer_axis,-gas))
		assert(g.legal(g.pos))
		fuel-=1
	if fuel==0:
		push_error("Blocked at %s, goal %s"%[g.pos,to])
		quit(1)
		return false
	return true

func run():
	g=load("res://main.tscn").instantiate()
	root.add_child(g)
	g.test=true
	g.restore()
	g.ride(0)
	for p in [Vector2(96,0),Vector2(192,0),Vector2(192,-96),Vector2(192,-192),Vector2(0,-192),Vector2(-192,-192),Vector2(-192,-96),Vector2(-96,-96),Vector2(-96,0),Vector2.ZERO]:
		if not travel(p):return
	assert(g.laps==[1,0] and g.cash==9500)
	g.ride(-1)
	if not travel(Vector2(0,14)):return
	g.ride(3)
	for p in g.SEA:
		if not travel(p):return
	assert(g.laps==[1,1] and g.cash==14000)
	g.ride(-1)
	if not travel(g.ENTRY):return
	g.visit(true)
	if not travel(g.ROOM+Vector2(0,1.5)):return
	assert(g.display_car()==1)
	g.visit(false)
	g.start_job(0)
	for p in [Vector2(32,-7),Vector2(32,0),Vector2(-288,0),Vector2(-288,-192),Vector2(-96,-192),Vector2(-96,-576),Vector2(384,-576),Vector2(384,-384),Vector2(384,0),Vector2(224,0),Vector2(224,-7)]:
		if not travel(p):return
	assert(g.job==-1 and g.cash==18200)
	g.home()
	g.start_job(2)
	g.ride(5)
	for p in g.POINTS[2]:
		if p==Vector2(97,38) and not travel(Vector2(96,94)):return
		if not travel(p):return
	assert(g.job==-1 and g.cash==8200)
	g.home()
	g.start_job(1)
	for p in [Vector2.ZERO,Vector2(96,0),Vector2(96,-96),Vector2(192,-96),Vector2(192,-27)]:
		if not travel(p):return
		if p==Vector2(96,-96):continue
		var d=g.goal()-g.pos
		g.yaw=atan2(d.x,-d.y)
		g.pitch=-.05
		for i in 3:
			g.shot=0.
			g.sight_on(g.POINTS[1][g.stage])
			assert(g.target==g.POINTS[1][g.stage])
			g.shoot()
	assert(g.job==-1 and g.cash==14100 and g.completed==[1,1,1])
	g.home()
	var legacy=g.read_profile(g.profile_code()).slice(0,14)
	legacy[13]=legacy[13].slice(0,6)
	var imported=g.read_profile("SCM1-"+Marshalls.utf8_to_base64(JSON.stringify(legacy)))
	assert(imported[13].size()==g.TITLES.size() and imported[15]==[0])
	g.traffic_points.clear()
	g.intercity()
	for point in g.TOUR:
		if not travel(point):return
	assert(g.tour==-1 and g.cash==21000)
	g.ride(-1)
	g.pos=g.room_center(1)+Vector2(0,8.4)
	g.hud.trigger("door")
	assert(g.cash==21000 and g.house==-1 and not g.legal(g.room_center(1)))
	g.hud.trigger("door")
	assert(g.cash==17800 and g.residence==1 and g.house==-1)
	g.home()
	g.hud.panel("shop")
	g.browse(2,1)
	g.change_hero()
	g.hud.panel("")
	g.cash=100000
	for k in [6,7,10]:
		g.ride(k)
		assert(k not in g.own and g.cash==100000)
	for k in [8,9,11,12,13]:
		g.home()
		g.ride(k)
		assert(g.v==k and g.legal(g.pos))
		g.animate(.016)
	var saved=g.read_profile(g.profile_code())
	assert(saved[14]==1 and saved[15]==[0,1] and saved[16]==1 and 9 in saved[1])
	var scenarios=load("res://../tests/addresses.gd").new()
	scenarios.run(g)
	test_driving(g)
	print("TRAVEL_OK")
	g.queue_free()
	await process_frame
	quit()
func test_driving(g):
	g.home()
	var sample_old=g.read_profile(g.profile_code())
	var before=sample_old[0]
	sample_old[1].append_array([6,7,10])
	sample_old[21].append_array([3,5,4])
	var converted=g.read_profile("SCM1-"+Marshalls.utf8_to_base64(JSON.stringify(sample_old)))
	assert(converted[0]==before+23700 and converted[21].size()==3)
	assert(g.retire(converted[1])==0)
	g.testing_save=true
	var cfg=ConfigFile.new()
	cfg.set_value("city","own",[0,3,6,7,10])
	cfg.set_value("city","v",7)
	cfg.set_value("city","last_car",7)
	cfg.set_value("city","cash",1000)
	cfg.set_value("city","pos",Vector2(12.,3.))
	cfg.save(g.progress_file())
	for j in 2:
		g.restore()
		assert(g.cash==24700 and g.last_car==0 and g.v==0 and g.own==[0,3])
		g.save_game()
	g.testing_save=false
	g.restore()
	assert(g.CARS==[0,1,2])
	for k in g.CARS:
		g.set_vehicle(k)
		g.rudder=0.
		g.speed=18.
		var car=g.fleet[k]
		var hubs=car.get_meta("wheels")
		var points=[]
		for hub in hubs:points.append(hub.position)
		for j in 72:
			g.pos=Vector2(12.+j*.6,3.)
			g.animate(1./30.)
			assert(absf(car.rotation.x)<.0001 and absf(car.rotation.z)<.0001)
			for i in hubs.size():
				var cal=hubs[i].get_meta("caliper")
				assert(hubs[i].position==points[i] and cal.position==points[i] and cal.basis.is_equal_approx(Basis.IDENTITY))
	g.set_vehicle(1)
	for x in [0.,1100.]:
		g.pos=Vector2(x,-761)
		for n in 72:g.shore.roll(Vector2.UP*.5,.04)
		assert(g.pos.y< -796 and g.ground(g.pos).y>0.)
		for n in 72:g.shore.roll(Vector2.DOWN*.5,.04)
		assert(g.pos.y> -762.)
	var graph=g.atlas.graph
	var origin=graph.get_closest_point(Vector2.ZERO)
	var bad=0
	for s in g.art.urban.roads:
		if not g.legal(s[0]):
			print("UNREACHABLE ",s[0])
			bad+=1
	assert(bad==0)
	for x in [1170.,1380.,1692.]:
		for row in [3,4,5]:
			var p=g.art.urban.east(x,row)
			var road_node=graph.get_closest_point(p)
			assert(graph.get_point_position(road_node).distance_to(p)<.1 and graph.get_id_path(origin,road_node).size()>2)
	print("DRIVETRAIN_AND_HILLS_OK ",g.art.urban.roads.size())
