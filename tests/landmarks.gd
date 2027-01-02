extends SceneTree
# Exercise the same movement, height, collision and inventory functions as the HUD.
var g
func _initialize():call_deferred("run")

func walk(target):
	for n in 3700:
		var delta=target-g.pos
		if delta.length()<.13:return
		var prev=g.pos
		var y=g.ground(prev).y+g.doors.height()
		g.yaw=0.
		g.drive(.025,delta.normalized()*.76)
		assert(not g.shore.swimming and g.pos.distance_to(prev)>.001,"blocked at "+str(prev)+" to "+str(target))
		assert(absf(y-g.ground(g.pos).y-g.doors.height())<.2,"surface step "+str(prev))
	assert(false,"unreachable "+str(target))

func run():
	g=load("res://main.tscn").instantiate()
	root.add_child(g)
	g.test=true
	g.set_process(false)
	g.home()
	var police=g.SERVICES[1]
	g.admit(true,"Проверка")
	assert(g.intake==1 and g.pos==police)
	g.release()
	walk(police)
	assert(not g.legal(police+Vector2(0,-4.)))
	walk(police+Vector2(0,19.))
	print("PRECINCT_OK")
	for i in g.STATIONS.size():
		g.pos=g.STATIONS[i]
		var water=i in [4,7]
		g.v=3 if water else 0
		assert(g.has_node("Fuel_%02d"%(i+1)))
		g.speed=0.
		assert(g.can_fill() and g.station()==i)
		var prev=g.cash
		g.tanks[g.v]=70.
		g.service("fill")
		assert(g.tanks[g.v]>99. and g.cash==prev-60)
		assert(not g.legal(g.pos+Vector2(3.21,-6.3)))
		if not water:assert(g.legal(g.pos))
	print("EIGHT_STATIONS_OK")
	g.v=0
	g.pos=Vector2(-192,-768)
	g.shore.roll(Vector2(0,-63),2.)
	assert(g.pos.distance_to(Vector2(-192,-831))<.2)
	assert(not g.legal(Vector2(-221,-860)))
	for p in [Vector2(-332,-860),Vector2(-288,-824),Vector2(-288,-916)]:
		assert(absf(g.ground(p).y)<.01 and g.airspace.landing(p))
	g.atlas.goal=Vector2(-201,-831)
	g.pos=Vector2(-192,-576)
	g.atlas.rebuild()
	assert(g.atlas.path.size()>2 and g.atlas.route_len>220.)
	print("AIRPORT_OK")
	g.pos=Vector2(620,395)
	g.shore.roll(Vector2(0,160),4.)
	assert(g.pos.distance_to(Vector2(620,555))<.1)
	g.v=-1
	g.pos=Vector2(620,395)
	walk(Vector2(620,555))
	assert(g.airspace.landing(g.pos) and not g.airspace.sea(g.pos))
	walk(Vector2(705,555))
	assert(not g.legal(Vector2(704,542)))
	g.v=3
	assert(not g.legal(Vector2(620,510)) and not g.legal(Vector2(620,555)))
	print("HELIDECK_OK")
	g.v=-1
	var home=g.room_center(27)
	g.pos=home+Vector2(0,8.4)
	assert(not g.legal(home+Vector2(0,7.)))
	g.properties.append(27)
	g.doors.target=27
	g.doors.set_open(27,1.)
	walk(home+Vector2(0,5.25))
	assert(g.house==27)
	var route=[Vector2(7.21,5.25),Vector2(7.21,-4.86),Vector2(10.21,-4.86),Vector2(10.21,5.03)]
	for q in route:walk(home+q)
	assert(absf(g.doors.height()-4.23)<.02)
	route.reverse()
	for q in route:walk(home+q)
	walk(home+Vector2(0,5.25))
	g.doors.target=27
	g.doors.set_open(27,1.)
	walk(home+Vector2(0,9.3))
	assert(g.house==-1 and not g.inside)
	print("PANORAMA_OK")
	var f=g.flight
	f.space(true)
	f.phase=f.DECK
	f.bearing=0.
	f.ship.port.rotation.y=0.
	f.jet.global_position=f.ORBIT+Vector3.UP*2.42
	f.jet.rotation=Vector3.ZERO
	f.local=Vector3(18,0,0)
	g.yaw=0.
	f.stick=Vector2.RIGHT
	for i in 69:f.pilot.walk(.05)
	assert(f.local.x>31. and f.local.x<32.)
	f.stick=Vector2.UP
	for i in 27:f.pilot.walk(.05)
	assert(f.local.x>31. and absf(f.local.z)<3.73)
	f.stick=Vector2.LEFT
	# The module now has a pressure wall. Walking along the window must
	# stop there; line up with the illuminated door before exiting.
	for i in 52:f.pilot.walk(.05)
	assert(f.local.x>21.5 and absf(f.local.z)>.9)
	f.stick=Vector2.DOWN
	for i in 12:f.pilot.walk(.05)
	f.stick=Vector2.LEFT
	for i in 11:f.pilot.walk(.05)
	assert(f.ship.bridge.stroke>.8)
	for i in 10:f.pilot.walk(.05)
	assert(f.local.x<20.)
	assert(f.ship.port.has_node("SatOne/HighGain"))
	print("LANDMARKS_OK")
	for voice in root.find_children("*","AudioStreamPlayer",true,false):voice.stop()
	g.queue_free()
	await create_timer(.17).timeout
	quit()
