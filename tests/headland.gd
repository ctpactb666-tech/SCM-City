extends SceneTree
# End-to-end coverage. Run using godot --headless --path client --script ../tests/headland.gd
var g
func _initialize():call_deferred("run")
func run():
	g=load("res://main.tscn").instantiate()
	root.add_child(g)
	g.test=true
	g.set_process(false)
	g.home()
	var h=g.hud
	var a=g.airspace
	var f=g.flight
	g.pos=Vector2(-476,0)
	g.set_vehicle(0)
	for n in range(0,1283):
		var x=-476.-n*.5
		var point=Vector2(x,g.Cape.street(x))
		var prev=g.pos
		g.shore.roll(point-prev,.05)
		assert(g.pos.distance_to(point)<.002,"road blocked "+str(point))
		assert(absf(a.surface(g.pos)-a.surface(prev))<.17)
	for i in range(22,28):
		g.properties.append(i)
		var x=g.PLOTS[i]
		var point=Vector2(x+19,g.Cape.street(x+19))
		g.pos=point
		var dest=g.ridge.bay(i)
		g.shore.roll(dest-point,1.)
		assert(g.pos.distance_to(dest)<.01,"garage "+str(i))
		assert(g.cape.lot(dest)==i)
		g.facing=PI
		g.set_vehicle(-1)
		assert(g.v<0,"garage exit "+str(i))
		g.pos=Vector2(x,-24.3)
		g.yaw=0.
		for j in 800:
			if g.shore.afloat():break
			g.drive(.04,Vector2.DOWN)
		assert(g.shore.afloat(),"beach "+str(g.pos))
		for j in 800:
			if g.pos.y< -23.8:break
			g.drive(.04,Vector2.UP)
		assert(g.pos.y< -23.8 and not g.shore.swimming,"climb "+str(g.pos))
		g.set_vehicle(0)
	print("HEADLAND_WALK_OK")
	g.home()
	g.house=22
	g.inside=true
	g.pos=g.room_center(22)+Vector2(0,-3.3)
	h.trigger("door")
	assert(not g.ridge.screens[22].visible)
	h.trigger("door")
	assert(g.ridge.screens[22].visible)
	g.pos=g.room_center(22)+Vector2(6.6,-4.8)
	g.hp=41
	h.trigger("door")
	assert(g.hp==100 and absf(g.weather.hour-8.)<.1)
	print("VILLA_TV_REST_OK")
	g.home()
	g.pos=Vector2(-710,55)
	h.trigger("quick")
	assert(g.shore.anchor==3)
	g.yaw=0.
	for j in 160:
		g.drive(.04,Vector2.DOWN)
		if g.shore.near():break
	assert(g.shore.near())
	h.trigger("reboard")
	for j in 70:g.drive(.04,Vector2.ZERO)
	assert(g.v==3)
	print("CALL_AND_REBOARD_OK")
	for k in g.BOATS:
		g.home()
		g.pos=Vector2(-802.,97.)
		g.facing=0.
		g.set_vehicle(k)
		for j in 220:g.drive(.04,Vector2.UP)
		assert(g.shore.sandy(g.pos) and g.speed<.1,"beach boat "+str(k)+" "+str(g.pos))
		g.shore.leave()
		assert(g.shore.swimming)
		for j in 35:g.drive(.04,Vector2.ZERO)
		g.yaw=0.
		for j in 320:
			if not g.shore.swimming:break
			g.drive(.04,Vector2.UP)
		assert(not g.shore.swimming,"step onto sand "+str(k)+" "+str(g.pos))
		print("BEACHED ",k)
	g.home()
	g.set_vehicle(0)
	for start in a.RAMPS:
		g.pos=start+Vector2.DOWN*40.
		g.facing=0.
		g.speed=29.
		var peak=0.
		var done=false
		for j in 155:
			g.drive(.04,Vector2.UP)
			g.animate(.04)
			if a.airborne:peak=maxf(peak,g.fleet[0].position.y-a.surface(g.pos))
			if peak>0. and not a.airborne:
				done=true
				break
		print("TAKEOFF ",start," ",g.pos," peak ",peak)
		assert(peak>1.5 and done)
	g.home()
	var d=g.depot
	if 9 in d.available:
		d.index=9
		h.trigger("depot")
		h.trigger("dpStart")
		d.height=10.
		d.altitude=10.
		g.pos=Vector2(0,-110)
		g.facing=0.
		h.fire=true
		for j in 52:d.tick(.05)
		h.fire=false
		assert(g.pos.y< -125. and absf(d.height-10.)<.1)
		g.pos=g.ridge.north.PAD
		g.speed=0.
		d.height=246.
		d.altitude=15.
		h.bindings[0]="down"
		for j in 90:d.tick(.05)
		h.bindings.clear()
		assert(d.altitude<.05)
		h.trigger("dpExit")
		assert(not d.active and d.beside_helicopter())
		h.trigger("boardHeli")
		assert(d.active and g.pos.distance_to(g.ridge.north.PAD)<.1)
		h.trigger("dpBack")
		print("HOVER_AND_BOARD_OK")
	if 1 in d.available:
		d.index=1
		h.trigger("depot")
		h.trigger("dpStart")
		g.pos=Vector2(102,-742)
		g.facing=0.
		g.speed=28.
		h.fire=true
		var fly=false
		for j in 125:
			d.tick(.025)
			if a.airborne:fly=true
			elif fly:break
		h.fire=false
		assert(fly and not a.airborne)
		h.trigger("dpBack")
		print("BIKE_OK")
	h.trigger("freefly")
	assert(f.free_flight and f.phase==f.FLY)
	for j in 120:f.tick(.05)
	assert(g.pos.y<0.)
	h.trigger("jumpout")
	for j in 420:
		f.tick(.05)
		if f.phase==f.LANDED:break
	assert(f.phase==f.LANDED)
	h.trigger("walk")
	assert(not f.phase and g.legal(g.pos))
	h.trigger("freefly")
	f.jet.position=Vector3(42,238,-1651)
	f.speed=16.
	h.joy=Vector2(0,-.52)
	for j in 90:
		f.tick(.05)
		if f.stopped:break
	print("LAND ",g.pos," ",f.altitude)
	assert(f.stopped)
	h.joy=Vector2.ZERO
	h.trigger("walk")
	assert(not f.phase and g.ridge.north.apron(g.pos))
	print("HEADLAND_OK")
	for voice in g.fx.voices:voice.stop()
	await create_timer(.14).timeout
	g.queue_free()
	await process_frame
	await process_frame
	quit()
