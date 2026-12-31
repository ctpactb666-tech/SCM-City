extends RefCounted
var g

func travel(z):
	g.yaw=0.
	var dz=signf(z-g.pos.y)
	for n in 340:
		if absf(g.pos.y-z)<.15:break
		g.drive(.025,Vector2(0,dz*.7))
	if absf(g.pos.y-z)>=.16:print("BLOCK ",g.pos," target ",z," house ",g.house," open ",g.doors.opening)
	return absf(g.pos.y-z)<.16
func wait_ticks(frames):
	for j in frames:g.drive(.05,Vector2.ZERO)
func run(game):
	g=game
	g.test=true
	g.set_process(false)
	g.home()
	var h=g.hud
	var a=g.atlas
	g.cash=1200000000
	for i in g.HOMES.size():
		var p=g.room_center(i)
		var prev=g.pos
		h.trigger("house"+str(i))
		assert(g.house==-1 and g.pos==prev and a.name!="" and a.path.size()>=2)
		g.pos=p+Vector2(0,19.)
		var d=11. if i==0 else 7.
		var before=g.cash
		assert(travel(p.y+d+1.35),"walk to "+str(i))
		assert(not g.legal(p+Vector2(0,d)))
		if i not in g.properties:
			h.trigger("door")
			assert(i not in g.properties and g.cash==before)
			h.trigger("door")
			assert(i in g.properties and g.cash==before-g.VALUES[i])
		h.trigger("door")
		wait_ticks(14)
		if i==0:
			assert(travel(p.y+9.))
			h.trigger("door")
			wait_ticks(60)
			assert(g.doors.height()>3. and g.doors.height()<21.)
			wait_ticks(80)
			assert(travel(p.y+5.))
			assert(not g.legal(p+Vector2(0,3.5)))
			h.trigger("door")
			wait_ticks(15)
		assert(travel(p.y+2.),"entry "+str(i))
		assert(g.inside and g.house==i and g.legal(g.pos))
		wait_ticks(20)
		if i==0:
			var studio=g.studio
			assert(studio.opened[0])
			g.pos=p+Vector2(4.,-1.6)
			h.trigger("door")
			assert(not studio.tv.visible)
			h.trigger("door")
			assert(studio.tv.visible)
			g.pos=p+Vector2(5.7,5.6)
			assert(not g.legal(p+Vector2(5.7,7.)))
			h.trigger("door")
			wait_ticks(15)
			assert(travel(p.y+8.58))
			assert(not g.legal(p+Vector2(5.7,9.3)))
			assert(travel(p.y+2.))
			g.pos=p+Vector2(0.,2.)
			print("STUDIO_OK")
		assert(travel(p.y+5.5))
		if i==0:
			assert(travel(p.y+9.))
			h.trigger("door")
			wait_ticks(144)
			assert(g.doors.height()==0.)
		else:
			h.trigger("door")
			wait_ticks(15)
		assert(travel(p.y+18.),"exit "+str(i))
		assert(g.house==-1 and not g.inside)
		wait_ticks(18)
		print("ENTRY_OK ",i)
	g.pos=Vector2.ZERO
	a.home_pin(5)
	var bridge=false
	for p in a.path:
		if p.x==480 and p.y in [-96.,-576.]:bridge=true
	assert(bridge)
	print("BRIDGE ",a.path)
	for i in a.places.size():
		a.select(i)
		assert(a.path.size()>=3 and a.route_len>0.)
	assert(g.art.districts.size()==160)
	assert(a.crossing and a.path[-2]==a.PIER and g.blue.on_pier(a.PIER))
	g.v=3
	a.rebuild()
	assert(a.by_water and not a.crossing and a.path.size()==2)
	g.v=0
	g.pos=Vector2(25,3)
	g.facing=PI/2
	a.select(3)
	assert(a.maneuver_dir==-1 and a.street==g.streets.ALONG[0][6])
	assert(absf(a.turn_dist-71.)<.1)
	g.facing=-PI/2
	a.guidance()
	assert(a.maneuver_dir==2)
	g.pos=Vector2(97,-42)
	g.facing=0.
	a.frame()
	assert(a.maneuver_dir==1 and a.street==g.streets.ACROSS[0][1])
	g.pos=Vector2(128,-94)
	a.frame()
	assert(a.maneuver=="Дальше пешком")
	g.v=-1
	g.pos=g.DOORS[3]
	a.frame()
	assert(a.name=="")
	g.phone.place(0,Vector2(35,0),0.)
	a.park_route()
	assert(a.selected==a.PARKED and a.goal==Vector2(35,0))
	g.phone.place(0,Vector2(40,0),0.)
	a.frame()
	assert(a.goal==Vector2(40,0))
	g.phone.stash()
	a.frame()
	assert(a.name=="")
	print("TURN_BY_TURN_OK")
	for k in 2:
		g.pos=[a.FOOD,a.MED][k]
		g.hp=13
		var amount=g.cash
		h.trigger("eat"+str(k))
		assert(g.hp==[38,73][k] and amount-g.cash==[35,90][k])
	print("ATLAS_OK")
	g.home()
	g.own=[0,1,3]
	var ph=g.phone
	ph.open(true)
	ph.launch("slots")
	ph.selected=0
	ph.launch("cell0")
	ph.selected=1
	ph.launch("cell1")
	assert(g.bays.places.size()==2)
	g.testing_save=true
	g.save_game()
	h.panel("")
	g.restore()
	assert(g.bays.places.size()==2)
	g.testing_save=false
	var cell=g.bays.places[1]
	g.pos=g.bays.spot(cell.x,cell.y)+Vector2(0,3.)
	g.bays.frame()
	assert(g.bays.closest==1)
	g.bays.enter()
	assert(g.v==1)
	print("TWO_CARS_OK")
