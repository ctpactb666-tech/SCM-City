extends SceneTree
var g
var f
var h
var l
func _initialize():call_deferred("run")
func step(n):
	for i in n:f.tick(.05)
func log_flight(id):
	print("TRACE ",id," ",l.pos," ",l.height," ",f.phase," ",f.local)
func run():
	g=load("res://main.tscn").instantiate()
	root.add_child(g)
	g.test=true
	g.set_process(false)
	g.home()
	f=g.flight
	h=g.hud
	l=f.lunar
	var north=g.ridge.north
	for line in north.routes.slice(2):
		for q in line:
			var pt=Vector2(q.x,q.z)
			assert(north.valid(pt,false))
			assert(absf(north.level(pt)-q.y)<.6)
	g.pos=Vector2(42,-1665)
	g.streets.relocate(g.pos,PI*.5)
	g.streets.tick(.05)
	if g.streets.helicopter:
		var root_h=g.streets.helicopter
		assert(root_h.position.y-g.airspace.surface(g.pos)>1.)
	h.trigger("island")
	h.trigger("boardplane")
	h.joy=Vector2.UP
	step(45)
	h.trigger("hatch")
	step(76)
	assert(f.pilot.sealed and f.pilot.opening==0. and f.ship.bridge.opening>.8)
	h.trigger("launch")
	step(20)
	assert(f.pilot.camera==2 and f.ship.bridge.power>.97)
	h.bindings[1]="up"
	step(49)
	h.trigger("mode")
	h.trigger("assist")
	for i in 560:
		f.tick(.05)
		if f.phase==f.SPACE:break
	assert(f.phase==f.SPACE)
	h.bindings.clear()
	h.joy=Vector2.ZERO
	h.trigger("orbitflight")
	assert(l.active)
	h.trigger("to1")
	step(54)
	h.bindings[1]="stopjet"
	step(26)
	assert(l.speed<.05)
	h.bindings.clear()
	h.trigger("assist")
	h.trigger("stand")
	h.joy=Vector2.UP
	step(37)
	assert(f.pilot.aboard and f.local.z> -3.)
	h.trigger("feeds")
	var trip=l.remaining
	step(14)
	h.trigger("feednext")
	step(3)
	assert(f.pilot.recorder.channel==1 and l.remaining<trip)
	h.trigger("monitor")
	h.joy=Vector2.DOWN
	step(51)
	h.trigger("launch")
	assert(not f.pilot.aboard)
	for planet in [1,2,0]:
		if planet!=1:h.trigger("to"+str(planet))
		h.trigger("boost")
		for i in 1190:
			f.tick(.05)
			assert(f.jet.basis.is_finite() and g.cam.basis.is_finite())
			assert(l.pos.distance_to(l.MOON)>l.MR and l.pos.distance_to(l.MARS)>l.RED and l.pos.length()>l.ER)
			if not l.transfer:break
		log_flight("arrival")
		assert(l.body==planet and not l.transfer)
		if planet==0:break
		step(4)
		h.bindings[3]="down"
		for i in 430:
			f.tick(.05)
			if l.landed:break
		h.bindings.clear()
		log_flight("landed")
		assert(l.landed and l.height<.1 and f.ship.gear.visible)
		h.trigger("stand")
		h.joy=Vector2.UP
		step(125)
		h.trigger("backout")
		step(1)
		assert(l.outside and f.ship.suit.visible)
		h.trigger("hop")
		step(12)
		assert(l.jump>.7)
		h.trigger("skytime")
		step(89)
		assert(l.jump==0. and l.time_warp==3600.)
		h.trigger("skytime")
		h.trigger("skytime")
		step(3)
		h.trigger("reenter")
		h.joy=Vector2.UP
		step(121)
		h.trigger("launch")
		h.bindings[2]="up"
		step(133)
		h.bindings.clear()
		log_flight("lift")
		assert(not l.landed and not l.outside and l.height>20.)
	h.trigger("station")
	assert(not l.active and f.phase==f.SPACE and f.ship.port.visible)
	h.trigger("leave")
	assert(f.phase==f.CITY and not l.globe.visible and not l.ares.visible)
	print("FRONTIER_OK")
	for voice in root.find_children("*","AudioStreamPlayer",true,false):voice.stop()
	g.queue_free()
	await create_timer(.17).timeout
	quit()
