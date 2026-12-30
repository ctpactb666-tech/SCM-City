extends RefCounted

const Dog=preload("res://canine.gd")
const STAGE=Vector3(250,102,-7300)
var g
var owned=[0]
var active=-1
var dog
var stage
var sample
var selected=0
var confirmed=false
var angle=0.
var delay=0.
var memo=[]
var time=0.
var stride=0.
var waiting=0.
var trail=[]
var last=Vector2.INF
var feedback=""

func _init(game):
	g=game
func inventory():
	return [owned.duplicate(),active]
func checked(values):
	if not values is Array or values.size()!=2 or not values[0] is Array:return []
	if values[0].is_empty() or values[0].size()>Dog.NAMES.size():return []
	var list=[]
	for k in values[0]:
		if not (k is int or k is float) or not is_finite(k) or k!=floor(k) or k<0 or k>=Dog.NAMES.size() or int(k) in list:return []
		list.append(int(k))
	var choice=values[1]
	if not (choice is int or choice is float) or not is_finite(choice) or choice!=floor(choice):return []
	if 0 not in list or (choice!=-1 and int(choice) not in list):return []
	return [list,int(choice)]
func restore(data):
	var valid=checked(data)
	owned=valid[0] if valid else [0]
	equip(valid[1] if valid else -1)
func equip(k):
	active=k
	if dog:dog.queue_free()
	dog=Dog.new(maxi(0,active))
	g.add_child(dog)
	dog.hide()
	trail.clear()
	stride=0.
	last=Vector2.INF
	waiting=0.
func follow(dt):
	var i=g.park.index(g.pos)
	if g.v>=0 or g.inside or g.online or g.shore.swimming or g.club.active or g.house>=0 or g.on_wheel or g.flight.phase or g.intake>=0 or g.pos.y>21. or (active<0 and i<0):
		dog.hide()
		return
	if active<0:
		dog.position=g.ground(g.park.CENTERS[i]+g.park.PET+Vector2(1.7,0),.12)
		dog.rotation.y=PI+.22*sin(dog.age)
		dog.show()
		dog.move(dt,0.)
		return
	var f=g.forward(g.facing)
	var side=Vector2(-f.y,f.x)
	var target=g.pos-f*.83+side*.96
	if not g.legal(target):target=g.pos-f*1.14
	if not g.legal(target):target=g.pos
	if not dog.visible or last.distance_to(g.pos)>5.:
		trail.clear()
		dog.position=g.ground(target)
		dog.rotation.y=-g.facing
		dog.show()
	var pos=Vector2(dog.position.x,dog.position.z)
	if last.distance_to(g.pos)>.38:
		trail.append(g.pos)
		last=g.pos
		if trail.size()>32:trail.pop_front()
	while trail.size()>1 and pos.distance_to(trail[0])<.57:trail.pop_front()
	if not g.clear_path(pos,target) and trail:
		for j in range(trail.size()-1,-1,-1):
			if g.clear_path(pos,trail[j]):
				target=trail[j]
				break
	var gap=pos.distance_to(target)
	var desired=minf(9.4,gap*3.25) if gap>.13 else 0.
	stride=move_toward(stride,desired,dt*13.)
	var p=pos.move_toward(target,dt*stride)
	if not g.legal(p):
		waiting+=dt
		if waiting>1.3 and pos.distance_to(g.pos)>4.:dog.hide()
		p=pos
	else:waiting=0.
	var floor_y=.11 if p.y>8. or (absf(p.x-snappedf(p.x,96))>8 and absf(p.y-snappedf(p.y,96))>8) else .01
	dog.position=g.ground(p,floor_y+g.art.road_height(p)+g.shore.elevation(p))
	if gap>.15:dog.rotation.y=lerp_angle(dog.rotation.y,-pos.angle_to_point(target)-PI/2.,1.-exp(-dt*9.))
	var watch=wrapf(-p.angle_to_point(g.pos)-PI/2.-dog.rotation.y,-PI,PI)
	dog.move(dt,p.distance_to(pos)/maxf(dt,.001),clampf(watch,-.52,.52)*(1.-smoothstep(.0,2.,stride)))
func make_stage():
	stage=Node3D.new()
	g.add_child(stage)
	stage.position=STAGE
	var a=g.art
	a.tube(Vector3(0,-.17,0),.98,.27,Color("19374b"),Basis.IDENTITY,72)
	a.tube(Vector3(0,-.049,0),.98,.023,Color("50ddc0"),Basis.IDENTITY,72)
	a.tube(Vector3(0,-.021,0),.98,.04,Color("406273"),Basis.IDENTITY,72,.946)
	for i in 48:
		var b=Basis(Vector3.UP,TAU*i/48.)
		a.box(b*Vector3(0,.001,.863),Vector3(.008,.002,.048 if i%4==0 else .019),Color("8caab2"),b)
	a.part(stage)
	for pos in [Vector3(-1,1.8,1.1),Vector3(.7,1.,-1.)]:
		var light=OmniLight3D.new()
		light.omni_range=3.7
		light.light_energy=1.2 if pos.x<0 else .86
		light.light_color=Color("ffefdd") if pos.x<0 else Color("94e6ff")
		stage.add_child(light)
		light.position=pos
func open():
	if g.hud.page=="pets" or not g.phone.eligible():return
	g.hud.panel("pets")
	if g.hud.page!="pets":return
	if not stage:make_stage()
	stage.show()
	memo=[g.cam.transform,g.cam.fov,g.cam.far,g.cam.environment,g.cam.keep_aspect]
	var env=Environment.new()
	env.background_mode=Environment.BG_COLOR
	env.background_color=Color("0c2332")
	env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color=Color("d9edf9")
	env.ambient_light_energy=.64
	g.cam.environment=env
	g.cam.keep_aspect=Camera3D.KEEP_HEIGHT
	g.cam.far=12.
	g.cam.fov=33.
	time=0.
	select(maxi(active,0))
	frame(.0)
func close():
	if memo.is_empty():return
	stage.hide()
	if sample:sample.queue_free()
	sample=null
	g.cam.transform=memo[0]
	g.cam.fov=memo[1]
	g.cam.far=memo[2]
	g.cam.environment=memo[3]
	g.cam.keep_aspect=memo[4]
	memo.clear()
func select(i):
	selected=posmod(i,Dog.NAMES.size())
	confirmed=false
	feedback=""
	if sample:sample.queue_free()
	sample=Dog.new(selected)
	stage.add_child(sample)
	var h=Dog.HEIGHT[selected]
	sample.scale*=minf(.91/h,1.26/Dog.SIZES[selected])
	var shadow=MeshInstance3D.new()
	var disc=SphereMesh.new()
	disc.radius=.5
	disc.height=.02
	var shade=StandardMaterial3D.new()
	shade.albedo_color=Color("1a3540")
	disc.material=shade
	shadow.mesh=disc
	shadow.scale=Vector3(.48,.4,.91)
	sample.add_child(shadow)
	angle=PI-.93
	delay=1.1
func frame(dt):
	if memo.is_empty():return
	time+=dt
	delay-=dt
	if delay<=0.:angle+=dt*.32
	sample.rotation.y=angle
	sample.move(dt,0.,.11*sin(time*1.45))
	var span=maxf(1.,1.78/g.hud.size.aspect())
	g.cam.position=STAGE+Vector3(0,1.09,2.88)*span
	g.cam.look_at(STAGE+Vector3(0,.405,0))
func command(k):
	if k=="pets":
		open()
		return
	if g.hud.page!="pets":return
	if k=="petClose":g.hud.panel("")
	elif k=="petPrev":select(selected-1)
	elif k=="petNext":select(selected+1)
	elif k.begins_with("petSlot"):select(int(k.right(1)))
	elif k=="petLeave":
		equip(-1)
		g.hud.panel("")
		g.note("Питомец отдыхает дома")
		g.save_game()
	elif k=="petTake":
		if selected not in owned:
			var price=Dog.COST[selected]
			if g.cash<price:
				feedback="Не хватает %d E"%(price-g.cash)
				return
			if not confirmed:
				confirmed=true
				return
			g.cash-=price
			owned.append(selected)
		equip(selected)
		g.hud.panel("")
		g.note(Dog.CALL[selected]+" идёт с тобой")
		g.save_game()
func draw(h):
	var w=h.size.x
	var ht=h.size.y
	var mid=w*.5
	var y=ht-124
	h.label(42,59,"Л А П А    /    ЗООМАРКЕТ",22,h.MINT)
	h.label(42,91,"Мои питомцы   %d / %d"%[owned.size(),Dog.NAMES.size()],18,h.SOFT)
	h.label(w-384,60,"%d E"%g.cash,22,h.MINT,174)
	h.button("petClose",w-188,23,150,60,"Закрыть")
	h.label(mid-260,62,Dog.NAMES[selected],33,h.ICE,520)
	h.label(mid-260,95,Dog.DESC[selected],18,h.SOFT,520)
	var left=mid-567.
	for j in Dog.CALL.size():
		var top=ht*.5-184+j*75
		var on=j==selected
		h.button("petSlot"+str(j),left,top,244,64,"",Color("264956") if on else Color("142f40"))
		h.rect(left+11,top+14,6,36,Color(Dog.STRAP[j]),3)
		h.label(left+30,top+40,Dog.CALL[j],21,h.ICE)
		h.label(left+127,top+38,"Рядом" if j==active else "Мой" if j in owned else "%d E"%Dog.COST[j],16,h.MINT if j in owned else h.WARM,109)
	h.button("petPrev",mid-298,ht*.48,60,74,"‹",h.INK,h.ICE,35)
	h.button("petNext",mid+238,ht*.48,60,74,"›",h.INK,h.ICE,35)
	h.label(mid+310,ht*.5-47,"Поверни модель",20,h.ICE,239)
	h.label(mid+310,ht*.5-17,"движением пальца",18,h.SOFT,239)
	if active>=0:h.button("petLeave",mid+310,ht*.5+22,239,58,"Отправить домой",h.INK,h.MINT,18)
	h.label(mid-290,y+10,feedback if feedback else "Кличка   ·   "+Dog.CALL[selected],20,h.WARM if feedback else h.SOFT,580)
	var title="Гулять вместе" if selected in owned else ("Подтвердить  ·  " if confirmed else "Купить  ·  ")+"%d E"%Dog.COST[selected]
	h.button("petTake",mid-180,y+26,360,68,title,h.WARM if confirmed else h.MINT,h.INK,22)
