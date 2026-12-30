extends RefCounted

# Public moorings are world instances, never inventory entries.
const TYPES=[5,13,13,5]
const SITES=[Vector2(45,68),Vector2(-81,75),Vector2(201,124),Vector2(1332,79)]
const SECURITY=[false,true,false,true]
const HEADINGS=[2.92,-2.61,1.9,2.38]
var g
var hulls=[]
var taken=-1
var candidate=-1
var rings=[]
var moves=0
var rng=RandomNumberGenerator.new()
func _init(game):
	g=game
	rng.randomize()
	for i in TYPES.size():
		var hull=g.fleet[TYPES[i]].duplicate(0)
		hull.name="Anchorage%d"%i
		g.add_child(hull)
		hull.hide()
		hulls.append(hull)
func restore(cfg):
	var id=cfg.get_value("sky","temporary_boat",-1)
	taken=id if id is int and id>=0 and id<TYPES.size() and not SECURITY[id] and TYPES[id] in [g.v,g.shore.anchor] else -1
func update():
	if taken>=0 and TYPES[taken] not in [g.v,g.shore.anchor]:taken=-1
	for i in hulls.size():
		var boat=hulls[i]
		var at=SITES[i]
		boat.visible=i!=taken and not g.flight.phase and not g.inside and g.pos.distance_to(at)<362.
		if not boat.visible:continue
		boat.position=g.ground(at,-.32+g.weather.wave(at))
		boat.rotation=Vector3(0,-HEADINGS[i],0)
		g.weather.rock(boat,at,HEADINGS[i])
func local(i,p):
	return (p-SITES[i]).rotated(HEADINGS[i]).abs()
func blocked(p,pad):
	for i in TYPES.size():
		if taken==i or p.distance_squared_to(SITES[i])>625.:continue
		var h=g.art.HULL[TYPES[i]]
		var pt=local(i,p)
		if pt.x<h[1]+pad and pt.y<h[0]*.5+pad+.64:return true
	return false
func nearby():
	var s=g.shore
	if not s.swimming or s.depth>.32 or s.splash>0 or s.climb.active or g.online or g.v>=0:return -1
	for i in TYPES.size():
		if i==taken:continue
		var h=g.art.HULL[TYPES[i]]
		var pt=local(i,g.pos)
		if pt.x<h[1]+3. and pt.y<h[0]*.5+3.:return i
	return -1
func request():
	candidate=nearby()
	if candidate<0:return
	if SECURITY[candidate]:
		g.note("Охрана активна • штурвал заблокирован")
		candidate=-1
		return
	rings=[rng.randi_range(1,3),rng.randi_range(1,3),rng.randi_range(1,3)]
	moves=0
	g.hud.panel("start_yacht")
func command(key):
	if key=="takeYacht":
		request()
		return
	if g.hud.page!="start_yacht" or candidate<0 or candidate!=nearby() or SECURITY[candidate]:return
	if key in ["ring0","ring1","ring2"]:
		var i=int(key.right(1))
		rings[i]=(rings[i]+1)%4
		g.fx.hit("lock",.24,1.21)
		moves+=1
		if moves>=10 and rings!=[0,0,0]:
			g.hud.panel("")
			g.note("Запуск сброшен. Попробуй ещё раз")
	elif key=="helmYacht" and rings==[0,0,0]:
		var s=g.shore
		if s.anchor>=0:g.fleet[s.anchor].hide()
		taken=candidate
		s.anchor=TYPES[taken]
		s.at=SITES[taken]
		s.heading=HEADINGS[taken]
		hulls[taken].hide()
		g.hud.panel("")
		s.park()
		s.climb.begin(g)
		candidate=-1
func draw(h,x,y):
	h.label(x,y+21,g.TITLES[TYPES[candidate]]+"   /   Без охраны",26,h.MINT)
	h.label(x,y+70,"Поверни все три стрелки вверх, чтобы запустить двигатель.",20)
	for i in 3:
		var mid=Vector2(x+128+i*217,y+186)
		var c=h.MINT if rings[i]==0 else h.WARM
		h.button("ring"+str(i),mid.x-86,mid.y-74,172,148,"",Color("19384b"))
		h.ring(mid,49,c,3.)
		var d=Vector2.UP.rotated(rings[i]*PI*.5)
		h.draw_line(mid-d*24,mid+d*24,c,5,true)
		for j in [-1,1]:h.draw_line(mid+d*24,mid+d*5+d.orthogonal()*j*18,c,5,true)
	h.label(x,y+309,"Осталось поворотов  ·  %d     /     В гараж яхта не добавится."%(10-moves),20)
	if rings==[0,0,0]:h.button("helmYacht",x,y+352,690,67,"Угнать яхту",h.MINT,h.INK)
	else:h.button("",x,y+352,690,67,"Отмена")
