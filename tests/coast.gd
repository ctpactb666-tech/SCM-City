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
	hud.trigger("radio")
	assert(hud.page=="radio")
	for i in 10:
		var pt=Vector2(429,360)+Vector2.UP.rotated(TAU*i/10.)*195
		g.radio.pick(pt,Vector2(1280,720))
		assert(g.radio.selected==i)
	for page in 10:
		var count=mini(10,97-page*10)
		for j in count:
			g.radio.pick(Vector2(429,360)+Vector2.UP.rotated(TAU*j/count)*195,Vector2(1280,720))
			assert(g.radio.selected==page*10+j)
		hud.trigger("radio_next")
	assert(g.radio.selected==0)
	g.radio.level=60
	hud.trigger("quieter")
	assert(g.radio.level==50)
	hud.trigger("louder")
	hud.trigger("stopradio")
	assert(g.radio.level==60 and g.radio.current==-1)
	assert(g.radio.parse_list("Deep\nhttps://invalid.example/test.aacp").is_empty())
	hud.trigger("duck")
	hud.trigger("")
	assert(g.v==11 and hud.page=="")
	print("RADIO_DIAL_OK")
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
		assert(g.shore.climb.active)
		for frame in 340:
			g.drive(.05,Vector2.ZERO)
			g.animate(.05)
			if not g.shore.climb.active:break
		assert(g.v>=0 and g.blue.seated)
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
	g.purchase(0,1)
	g.purchase(0,1)
	assert(g.weapon==1 and 1 in g.guns)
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
	g.visit(false)
	g.testing_save=true
	law.level=2
	var amount=g.cash
	hud.trigger("surrender")
	assert(g.intake==1 and g.cash==amount-700 and law.level==0)
	g.restore()
	assert(g.cash==amount-700 and g.intake==1 and g.penalty==700)
	g.release()
	assert(g.legal(g.pos))
	g.damage(100,"Другой персонаж")
	assert(g.intake==0 and g.hp==100 and g.cash==amount-700)
	g.release()
	g.home()
	law.level=1
	law.search=30.
	law.chase[0]=g.pos+Vector2(7.,0.)
	g.shot=-1.
	for i in 85:
		g.clock+=.05
		law.tick(.05)
	assert(g.intake==1 and g.penalty==350)
	g.release()
	hud.trigger("store2")
	var current_hat=g.outfit[3]
	hud.trigger("fitting")
	g._process(.05)
	assert(g.model.get_meta("ap").current_animation=="Walk")
	hud.trigger("fitting")
	assert(g.fitting_motion==2 and not g.fit_detail)
	hud.trigger("detail")
	assert(g.fit_detail)
	hud.trigger("portrait")
	if current_hat!=3:
		assert(g.portrait.preview_hat)
		hud.trigger("hatPreview")
		assert(not g.portrait.preview_hat and g.outfit[3]==current_hat)
	hud.trigger("female")
	hud.trigger("shape")
	hud.trigger("cut")
	hud.trigger("cut")
	hud.trigger("color6")
	hud.trigger("applyface")
	hud.panel("")
	g.restore()
	assert(g.avatar==1 and g.face==[1,2,6] and g.outfit[3]==current_hat)
	assert(g.read_profile(g.profile_code())[18]==g.face)
	DirAccess.remove_absolute(g.progress_file())
	g.testing_save=false
	check_stock(g,hud)
	print("COAST_OK")
	quit()

func check_stock(g,h):
	g.home()
	g.cash=11000
	g.shop_at(3)
	for i in 3:
		g.browse(3,i)
		if i not in g.guns:
			h.trigger("pack")
			assert(g.ammo[i]==[0,0])
			h.trigger("choose")
			h.trigger("choose")
		else:h.trigger("choose")
		var before=g.ammo.duplicate(true)
		var money=g.cash
		h.trigger("pack")
		assert(before==g.ammo and g.cash==money)
		h.trigger("pack")
		assert(g.cash==money-g.Arsenal.PRICE[i])
		before[i][1]+=g.Arsenal.PACK[i]
		assert(before==g.ammo and i==g.weapon)
	var saved=g.read_profile(g.profile_code())
	assert(saved[20]==g.ammo)
	for n in [19,20]:
		var data=saved.slice(0,n)
		var copy=g.read_profile("SCM1-"+Marshalls.utf8_to_base64(JSON.stringify(data)))
		assert(copy[20]==g.Arsenal.initial(g.guns))
	var broken=saved.duplicate(true)
	broken[20][1][0]=-1
	assert(g.read_profile("SCM1-"+Marshalls.utf8_to_base64(JSON.stringify(broken))).is_empty())
	var old=g.ammo[2][1]
	g.cash=0
	h.trigger("pack")
	h.trigger("pack")
	assert(g.ammo[2][1]==old)
	g.home()
	g.ammo[2]=[1,8]
	g.shot=0.
	g.shoot()
	assert(g.ammo[2][0]==0 and g.reload_time>0.)
	g.reload_tick(2.)
	assert(g.ammo[2]==[8,0])
	g.ammo[2]=[0,0]
	g.shot=0.
	g.shoot()
	assert(g.shot==0. and g.ammo[2]==[0,0])
	print("AMMO_OK")
