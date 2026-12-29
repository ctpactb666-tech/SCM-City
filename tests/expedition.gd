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
		for i in 230:f.tick(.05)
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
		for i in 402:
			if not f.phase:break
			f.tick(.05)
		assert(not f.phase and g.pos.distance_to(f.FIELD[j])<9 and g.legal(g.pos))
	h.trigger("alps")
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
	print("EXPEDITION_OK")
	quit()
