extends RefCounted

const OAK=Color("ad744c")
const LINEN=Color("ebe6d9")
const INK=Color("213344")
const GOLD=Color("e5bc77")
const GREEN=Color("30605e")
var g
var a
var room=Node3D.new()
var panels=[]
var opened=[false,false,false]
var progress=[0.,0.,0.]
var tv=MeshInstance3D.new()
var cooling=true
var grille
var unit

func _init(game):
	g=game
	a=g.art
	unit=g.floor_no*100+2
	g.add_child(room)
	room.name="Zenith_%d"%unit
	room.position=g.ground(g.room_center(0),g.doors.TOP+.28)
	build()
	furnish()
	for point in [Vector3(.32,2.77,.58),Vector3(5.71,2.84,1.47)]:
		var lamp=OmniLight3D.new()
		lamp.position=point
		lamp.omni_range=6.9
		lamp.light_color=Color("ffdfb4")
		lamp.light_energy=1.19
		lamp.distance_fade_enabled=true
		lamp.distance_fade_begin=12.
		lamp.distance_fade_length=6.
		room.add_child(lamp)
	reset()
func reset():
	opened=[false,false,false]
	progress=[0.,0.,0.]
	tv.visible=true
	cooling=true
	tick(0.)
func store(cfg):
	cfg.set_value("city","floor_no",g.floor_no)
	cfg.set_value("city","interior",[tv.visible,cooling,opened[0],opened[1]])
func restore(cfg):
	reset()
	var saved=cfg.get_value("city","interior",[])
	if saved is Array and saved.size()==4:
		tv.visible=saved[0]
		cooling=saved[1]
		opened[0]=saved[2]
		opened[1]=saved[3]
	if g.house==0:
		var q=g.doors.offset(0)
		if absf(q.y-3.5)<.51 and absf(q.x)<1.:opened[0]=true
		if absf(q.y-7.)<.51 and absf(q.x-5.7)<1.33:opened[1]=true
	for j in 2:progress[j]=float(opened[j])
	tick(0.)

func path(q,camera=false):
	var x=q.x
	var z=q.y
	var r=.085 if camera else .35
	if x< -8.85+r or x>8.85-r or z< -3.2+r:return false
	if x<2.65+r and z>3.5-r:
		if x>2.65-r:return false
		if z<3.5+r:return absf(x)<1.08-r and progress[0]>.91
		if z>7.-r:return absf(x)<1.34-r and z<10.55
		return true
	if z>7.-r:
		if z<7.+r:return absf(x-5.7)<1.31-r and progress[1]>.91
		return z<9.36-r or camera
	if x< -2.2+r:return false
	if camera:return true
	if z< -2.14 and x<2.39:return false
	if x>6.04 and z<-.29:return false
	if x>8.19:return false
	if progress[2]>.04 and x< -1.02 and z< -1.1:return false
	if x>4.55 and x<6.87 and z>.44 and z<1.98:return false
	return true

func action(q):
	if absf(q.x)<1.62 and absf(q.y-3.5)<2.84:return 0
	if absf(q.x-5.7)<2.08 and absf(q.y-7.)<2.52:return 1
	if q.distance_to(Vector2(-1.59,-2.36))<1.9:return 2
	if q.distance_to(Vector2(4.16,-2.9))<4.22:return 3
	if q.distance_to(Vector2(7.11,-.86))<2.15:return 4
	if q.distance_to(Vector2(8.42,4.27))<2.14:return 5
	return -1
func use(q):
	var k=action(q)
	if k<0:return
	if k<3:
		if k<2 and opened[k] and absf(q.y-[3.5,7.][k])<.52:return
		if k==2 and q.y< -1.65 and q.x<-.62:
			g.note("Отступи на шаг")
			return
		opened[k]=not opened[k]
	elif k==3:tv.visible=not tv.visible
	elif k==4:
		g.weather.rest()
		g.hp=100
		g.note("Утро  •  08:00")
	else:cooling=not cooling
	g.fx.hit("lock",.22,1.12)
	g.save_game()
func ui(h,q):
	var k=action(q)
	var w=h.size.x
	var y=h.size.y-157
	var title="Этаж %d   ·   Квартира %d"%[g.floor_no,unit]
	if q.y>3.55 and q.x<2.6 and q.x< -1.75:title="Соседняя квартира   ·   Закрыто"
	h.rect(w*.5-170,y-42,340,43,h.INK,14)
	h.label(w*.5-170,y-13,title,19,h.ICE,340)
	if k<0:return
	if k<2 and opened[k] and absf(q.y-[3.5,7.][k])<.52:return
	var labels=["Закрыть дверь" if opened[0] else "Открыть квартиру","Закрыть балкон" if opened[1] else "На балкон","Закрыть холодильник" if opened[2] else "Открыть холодильник","Выключить ТВ" if tv.visible else "Включить ТВ","Спать до утра","Выключить кондиционер" if cooling else "Включить кондиционер"]
	h.button("door",w*.5-170,y,340,64,labels[k],h.MINT,h.INK,19)
func tick(dt):
	for i in 3:
		progress[i]=move_toward(progress[i],float(opened[i]),dt*1.82)
	for j in 2:panels[j].position.x=(0. if j==0 else 5.7)+(2.26 if j==0 else 2.71)*smoothstep(0.,1.,progress[j])
	panels[2].rotation.y=-1.82*smoothstep(0.,1.,progress[2])
	grille.rotation.z=lerpf(grille.rotation.z,-.89 if cooling else 0.,minf(1.,dt*5.))

func box(x,y,z,w,h,d,c):
	a.box(Vector3(x,y,z),Vector3(w,h,d),c)
func build():
	box(0,-.153,0,18.3,.28,14.18,LINEN)
	box(0,3.55,0,18.65,.23,14.44,LINEN)
	box(0,1.71,-5.1,18.,3.45,3.76,LINEN)
	box(-5.59,1.71,.16,6.8,3.45,6.68,GREEN)
	for s in [-1,1]:
		box(s*8.95,1.69,1.94,.2,3.5,10.11,LINEN)
		box(s*1.12,1.37,3.5,.1,2.77,.25,INK)
		box(s*(1.14+.5*(1.5 if s>0 else 1.07)),1.71,3.5,1.53 if s>0 else 1.09,3.45,.17,GREEN)
	box(0,3.09,3.5,2.24,.72,.21,GREEN)
	box(2.65,1.71,5.25,.18,3.45,3.59,LINEN)
	box(-5.11,1.71,6.93,7.65,3.45,.18,INK)
	box(2.,1.71,6.93,1.37,3.45,.18,INK)
	for j in 27:box(3.35,.002,-3.+j*.38,10.99,.017,.374,OAK.lightened(.04*(j%3)))
	box(-3.1,.017,5.26,11.38,.026,3.39,Color("d4c8b3"))
	box(-3.1,.033,5.26,10.9,.015,1.49,GREEN)
	for x in [-5.7,0.]:
		if x<0.:box(x,1.34,3.54,2.06,2.68,.16,OAK.darkened(.41))
		box(x-1.52,1.68,3.62,.75,.44,.066,INK)
		a.signboard(Vector3(x-1.52,1.68,3.67),str(unit if x==0. else unit-1),GOLD,0.,room,.0039)
		box(x,3.41,5.3,1.84,.045,.36,Color("fff5d5"))
	# Sea-facing terrace, accessible only through a glazed sliding door.
	box(5.77,-.14,8.15,6.24,.28,2.59,LINEN)
	for j in 17:box(5.77,.009,7.03+j*.144,6.14,.02,.138,OAK)
	for x in [2.77,4.34,7.06,8.79]:box(x,1.74,7.,.085,3.49,.12,INK)
	box(5.75,3.11,7.,6.15,.72,.15,INK)
	for j in 5:box(2.75+j*1.51,.56,9.34,.05,1.12,.05,INK)
	box(5.77,1.12,9.34,6.13,.061,.064,INK)
	for x in [2.75,8.79]:box(x,1.12,8.16,.061,.061,2.39,INK)
	a.part(room)
	for x in [3.56,7.93]:box(x,1.36,7.,1.62,2.73,.02,LINEN)
	box(5.77,.54,9.33,6.04,1.06,.02,LINEN)
	for x in [2.75,8.79]:box(x,.54,8.15,.02,1.08,2.34,LINEN)
	a.part(room).material_override=g.ridge.glass
	box(0,1.35,0,2.14,2.7,.1,OAK.darkened(.31))
	for j in 12:box(-.94+j*.17,1.34,0,.155,2.64,.12,OAK.darkened(.24))
	for z in [-.116,.116]:box(-.83,1.18,z,.048,.55,.084,GOLD)
	panels.append(a.part(room,Vector3(0,0,3.5)))
	for s in [-1,1]:box(s*1.32,1.37,0,.085,2.74,.083,INK)
	box(-1.14,1.18,0,.042,.62,.18,GOLD)
	panels.append(a.part(room,Vector3(5.7,0,6.93)))
	box(0,1.37,0,2.64,2.74,.02,LINEN)
	a.part(panels[1]).material_override=g.ridge.glass

func furnish():
	# Kitchen, inset sink, induction hob, shelves and hinged refrigerator.
	box(.45,.46,-2.82,3.03,.92,.72,INK)
	box(.45,.956,-2.82,3.19,.084,.79,LINEN)
	for j in 5:
		var x=-.77+j*.61
		box(x,.49,-2.44,.59,.79,.05,GREEN)
		box(x,.81,-2.399,.31,.026,.042,GOLD)
		box(x,2.16,-2.97,.59,.86,.43,OAK)
		box(x,1.72,-2.88,.59,.026,.24,Color("fff3bc"))
	box(-.36,1.,-2.79,.79,.012,.44,INK)
	a.link(Vector3(-.36,1.,-3.06),Vector3(-.36,1.37,-3.06),.022,GOLD)
	a.link(Vector3(-.36,1.37,-3.06),Vector3(-.36,1.37,-2.8),.022,GOLD)
	box(1.37,1.,-2.81,.9,.025,.59,INK)
	for x in [1.16,1.58]:a.tube(Vector3(x,1.017,-2.81),.17,.012,Color("63808c"),Basis.IDENTITY,18)
	box(-1.59,1.1,-3.11,.94,2.2,.1,LINEN)
	for x in [-2.04,-1.14]:box(x,1.1,-2.77,.072,2.2,.73,LINEN)
	for j in 6:
		box(-1.59,.05+.42*j,-2.77,.91,.048,.68,LINEN)
		for n in 3:a.tube(Vector3(-1.86+n*.22,.204+.42*j,-2.59),.078,.26,[GREEN,GOLD,Color("ab543c")][(j+n)%3])
	a.part(room)
	box(.46,1.1,0,.947,2.19,.093,Color("b9c9cc"))
	box(.46,.64,.053,.91,.016,.018,INK)
	box(.82,1.41,.092,.032,.78,.061,INK)
	panels.append(a.part(room,Vector3(-2.05,0,-2.34)))
	# Upholstered double bed and reading lights.
	for j in 21:box(5.97+j*.138,1.35,-3.12,.117,2.71,.12,OAK.darkened(.19))
	box(7.38,.23,-1.91,1.94,.37,2.26,INK)
	box(7.38,.51,-1.9,1.91,.27,2.23,LINEN)
	box(7.38,.69,-1.62,2.01,.14,1.76,GREEN)
	box(7.38,.787,-1.13,2.02,.083,.46,GOLD)
	for x in [6.94,7.82]:
		a.blob(Vector3(x,.75,-2.66),Vector3(.45,.18,.33),LINEN,14)
		a.tube(Vector3(x,2.48,-2.61),.012,1.94,INK)
		a.tube(Vector3(x,1.52,-2.61),.15,.22,GOLD,Basis.IDENTITY,16,.09)
	box(4.13,1.71,-3.102,2.85,1.63,.153,INK)
	box(4.13,.43,-2.94,3.18,.39,.45,OAK)
	box(4.13,.704,-2.88,1.96,.14,.12,INK)
	box(4.33,.023,-.08,4.37,.024,4.42,Color("d0be9f"))
	for j in 4:
		var x=4.98+j*.48
		box(x,.27,1.25,.48,.32,.82,GREEN)
		a.blob(Vector3(x,.48,1.21),Vector3(.34,.152,.52),GREEN.lightened(.12),14)
		a.blob(Vector3(x,.72,1.57),Vector3(.34,.43,.19),GOLD if j==0 else GREEN,14)
	box(8.68,2.56,4.24,.32,.51,1.38,LINEN)
	box(8.51,2.4,4.24,.05,.106,1.22,INK)
	for x in [1.25,4.3,7.16]:
		for z in [-1.,2.,5.]:
			if x>2. or z<3.:a.tube(Vector3(x,3.423,z),.133,.03,Color("ffefcc"),Basis.IDENTITY,16)
	a.part(room)
	box(0,0,0,.12,.028,1.22,LINEN)
	grille=a.part(room,Vector3(8.47,2.39,4.24))
	var screen=QuadMesh.new()
	screen.size=Vector2(2.76,1.54)
	tv.mesh=screen
	tv.position=Vector3(4.13,1.71,-3.018)
	tv.name="CoastTV"
	var mat=ShaderMaterial.new()
	mat.shader=preload("res://coast_tv.gdshader")
	tv.material_override=mat
	room.add_child(tv)
