extends SceneTree
var g
func _initialize():
	call_deferred("run")
func run():
	g=load("res://main.tscn").instantiate()
	root.add_child(g)
	g.test=true
	g.set_process(false)
	g.restore()
	g.cash=90000
	g.clock=10
	g.wheel_tick(0.)
	var m=g.blue
	var d=m.sea
	var hud=g.hud
	var c=g.club
	var law=g.patrol
	hud.trigger("store5")
	assert(hud.page=="fishing")
	for k in [2,3,4,5,6,7]:
		hud.trigger("tackle"+str(k))
		hud.trigger("tackle"+str(k))
	assert(g.kit==[4,2,2,8,8,8,1,1,0,0])
	hud.trigger("pier")
	assert(m.on_pier(g.pos))
	hud.trigger("store1")
	hud.trigger("prev")
	hud.trigger("choose")
	hud.trigger("choose")
	assert(g.v==11)
	hud.trigger("guest")
	assert(m.guest!=null)
	hud.trigger("helm")
	for i in 12:
		g.drive(.05,Vector2(.6,-1))
		g.animate(.05)
	assert(m.wheel.rotation.y<-.2)
	hud.trigger("seat")
	assert(not m.seated)
	g.pos=Vector2(0,93)
	g.speed=0.
	hud.trigger("seat")
	assert(m.seated)
	hud.trigger("cast")
	assert(m.phase==1 and g.kit[5]==7)
	m.fish_tick(6.)
	hud.trigger("cast")
	assert(m.phase==3)
	for i in 260:
		hud.fire=i%18<8
		m.fish_tick(.05)
		if not m.phase:break
	hud.fire=false
	assert(g.kit[8]==1)
	for j in 2:
		hud.trigger("dive")
		hud.trigger("dive"+str(j))
		assert(d.active and d.breath==120.)
		hud.bindings[0]="down"
		for i in 16:g.animate(.05)
		hud.bindings.clear()
		assert(d.water)
		for point in d.spots:
			d.at=point.position+Vector3.UP
			hud.trigger("collect")
		assert(d.step==3 and g.kit[9]==j+1)
		d.target=j+7
		hud.trigger("harpoon")
		assert(d.creatures[j+7].rage)
		d.creatures[j+7].node.position=d.at+Vector3.RIGHT
		g.hp=100
		g.animate(.05)
		assert(g.hp<100)
		d.at=Vector3.RIGHT*4.
		hud.trigger("climb")
		assert(not d.active and m.seated)
	assert(g.read_profile(g.profile_code())[17]==g.kit)
	g.home()
	m.pier()
	m.call_next()
	m.pier_tick()
	assert(m.chosen==3)
	g.home()
	g.animate(.05)
	var prior=g.drones[0].position
	g.clock+=.5
	g.animate(.05)
	assert(g.drones[0].position.distance_to(prior)>.25)
	var p=law.people[0]
	g.pos=p.point-Vector2(7.,0.)
	g.yaw=PI/2-.078
	g.pitch=.07
	g.weapon=1
	g.animate(.01)
	assert(law.victim==0)
	g.shoot()
	assert(law.level>0 and p.down>0)
	hud.trigger("pulse")
	assert(c.active and c.crowd.size()==15)
	hud.trigger("move1")
	c.tick(.05)
	assert(c.style==1)
	hud.trigger("sit")
	assert(c.chair>=0)
	for i in 4:
		hud.trigger("cocktail")
		c.tick(1.)
	assert(c.blackout>0)
	c.tick(3.)
	assert(not c.active and g.house==g.residence and not g.night)
	print("COAST_OK")
	quit()
