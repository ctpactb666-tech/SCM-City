extends RefCounted

const CENTERS=[Vector2(240,-48),Vector2(-336,-240),Vector2(336,-432)]
const BAR=Vector2(0,8)
const SPA=Vector2(-10,-13)
const PET=Vector2(14,-13)
var g
var work=0.
var spray_mesh
var drops=[]
var dog
var legs=[]
var tail
var adopted=false
var gait=0.
var emit_time=0.

static func landscape(a):
	var base=Vector3(48,0,48)
	var rail=Color("2a4256")
	var white=Color("fff2d6")
	var wood=Color("af6239")
	var pool=Color("227975")
	var amber=Color("ffb64a")
	a.box(base+Vector3(0,.1,0),Vector3(65,.018,65),Color("e7d6ba"))
	for side in [-1,1]:
		for z in [-2,16]:
			var p=base+Vector3(side*21,.11,z)
			a.box(p,Vector3(19,.02,14),Color("79a85c"))
			for dx in [-7,7]:
				for dz in [-4,4]:a.tree(p+Vector3(dx,0,dz))
			a.palm(p,7.)
			for dx in [-.27,0,.27]:
				a.box(p+Vector3(dx-side*10,.46,0),Vector3(.22,.08,4),wood)
			for dz in [-1.6,1.6]:a.box(p+Vector3(-10*side,.22,dz),Vector3(.76,.44,.15),rail)
			for y in [.7,1.]:a.box(p+Vector3(-9.64*side,y,0),Vector3(.1,.22,4),wood)
	# Recessed glazing, balcony slabs and a stepped entrance.
	for k in 2:
		var center=base+Vector3(14 if k else -10,.11,-23)
		var width=14 if k else 28
		for i in (2 if k else 6):
			var p=center+Vector3(0,i*3.47,0)
			a.box(p+Vector3(0,1.78,0),Vector3(width,3.54,12),Color("efd2bb") if k else white)
			a.box(p+Vector3(0,1.85,6.04),Vector3(width-.6,2.77,.16),Color("306376") if i%2 else Color("447b90"))
			for x in range(-width/2+1,width/2,2):
				a.box(p+Vector3(x,1.82,6.17),Vector3(.105,2.83,.18),rail)
				if i:a.box(p+Vector3(x,.83,7.3),Vector3(.06,1.19,.08),rail)
			if i:
				for y in [.54,.97,1.39]:a.box(p+Vector3(0,y,7.31),Vector3(width,.05,.06),rail)
			a.box(p+Vector3(0,3.4,.74),Vector3(width+.55,.25,14.4),pool if k else white)
			if not k and i%2==0:
				for x in [-12,10]:a.box(p+Vector3(x,1.69,6.64),Vector3(1.,3.45,1.22),wood)
		for j in 4:a.box(center+Vector3(0,.07+.065*j,7.2-.29*j),Vector3(8.-j*.32,.14+.13*j,2.7-.58*j),white)
		a.box(center+Vector3(0,1.56,6.28),Vector3(3.2,2.45,.14),rail)
		for s in [-1,1]:
			a.box(center+Vector3(s*.77,1.56,6.37),Vector3(1.43,2.28,.075),Color("69a0a9"))
			a.link(center+Vector3(s*.13,1.24,6.46),center+Vector3(s*.13,1.96,6.46),.036,amber)
			a.tube(center+Vector3(3.5*s,1.54,8.2),.098,3.08,wood)
		a.box(center+Vector3(0,3.,7.45),Vector3(8,.74,2.5),pool if k else rail)
	# Rubber running track, three pull-up bars, dip bars and weight benches.
	a.box(base+Vector3(0,.117,10),Vector3(16,.028,13),Color("34676a"))
	for x in [-7.6,7.6]:a.box(base+Vector3(x,.137,10),Vector3(.08,.013,12),white)
	for x in [-3,0,3]:
		var p=base+Vector3(x,.13,8)
		for s in [-1,1]:
			var feet=p+Vector3(.94*s,0,0)
			a.tube(feet+Vector3.UP*1.12,.071,2.24,rail)
			for y in [.12,2.09]:a.tube(feet+Vector3.UP*y,.092,.17,amber)
		a.link(p+Vector3(-.94,2.12,0),p+Vector3(.94,2.12,0),.038,amber)
	for s in [-1,1]:
		var p=base+Vector3(s*5,.13,13)
		for dx in [-.42,.42]:
			for z in [-1,1]:a.tube(p+Vector3(dx,.56,z),.055,1.12,rail)
			a.link(p+Vector3(dx,1.12,-1),p+Vector3(dx,1.12,1),.057,amber)
		var b=base+Vector3(6*s,.13,7)
		a.box(b+Vector3(0,.5,0),Vector3(.62,.14,2),rail)
		for z in [-.71,.71]:a.box(b+Vector3(0,.22,z),Vector3(.43,.44,.19),wood)
		for x in [-.58,.58]:a.tube(b+Vector3(x,.59,-.57),.048,1.18,amber)
		a.link(b+Vector3(-1.22,1.21,-.57),b+Vector3(1.22,1.21,-.57),.037,white)
		for x in [-.94,-.8,.8,.94]:a.tube(b+Vector3(x,1.21,-.57),.31,.11,rail,Basis(Vector3.BACK,PI/2),16)
func _init(game):
	g=game
	adopted=g.settings.get_value("park","pet",false)
	for c in CENTERS:
		for shop in [SPA,PET]:
			var sign=Label3D.new()
			sign.text="M A R E    /    ОТЕЛЬ" if shop==SPA else "Л А П А    /    ЗООМАРКЕТ"
			sign.font_size=56
			sign.pixel_size=.008
			sign.position=g.ground(c+shop-Vector2(0,1.22),3.12)
			sign.visibility_range_end=90
			g.add_child(sign)
	make_dog()
	var spray=MultiMeshInstance3D.new()
	spray_mesh=MultiMesh.new()
	spray_mesh.transform_format=MultiMesh.TRANSFORM_3D
	var bead=SphereMesh.new()
	bead.radius=.038
	bead.height=.126
	bead.radial_segments=5
	bead.rings=2
	var mat=StandardMaterial3D.new()
	mat.albedo_color=Color("cceff7")
	bead.material=mat
	spray_mesh.mesh=bead
	spray_mesh.instance_count=96
	spray_mesh.visible_instance_count=0
	spray.multimesh=spray_mesh
	spray.cast_shadow=0
	g.add_child(spray)
func index(p):
	for i in CENTERS.size():
		var d=(p-CENTERS[i]).abs()
		if maxf(d.x,d.y)<33.:return i
	return -1
func clear(p,camera=false):
	var q=p-CENTERS[index(p)]
	var x=absf(q.x)
	if (absf(q.x+10)<14.6 or absf(q.x-14)<7.6) and absf(q.y+23)<6.65:return false
	if minf(absf(q.x+10),absf(q.x-14))<4.2 and q.y< -14.1:return false
	if camera:return true
	for z in [-2,16]:
		if Vector2(x,q.y).distance_to(Vector2(21,z))<.61 or (absf(x-11)<.81 and absf(q.y-z)<2.33):return false
		if minf(absf(x-14),absf(x-28))<.57 and absf(absf(q.y-z)-4)<.57:return false
	if absf(x-6.)<1.38 and absf(q.y-7)<1.36 or absf(x-5.)<.85 and absf(q.y-13)<1.4:return false
	if absf(q.y-8)<.45:
		for j in [.94,2.06,3.94]:
			if absf(x-j)<.41:return false
	return true
func action():
	var i=index(g.pos)
	if i<0 or g.online or g.inside or g.v>=0 or g.intake>=0:return ""
	var p=g.pos-CENTERS[i]
	if p.distance_to(BAR)<3.1 and absf(p.x)<1.9:return "gym"
	if p.distance_to(SPA)<3.6:return "rest"
	if p.distance_to(PET)<3.6:return "pet"
	return ""
func command(key):
	if g.online:return
	if key=="park":
		if g.on_wheel:g.disembark()
		g.inside=false
		g.house=-1
		g.beach.start(-1)
		g.set_vehicle(-1)
		g.hud.panel("")
		g.msg_time=0.
		work=0.
		g.pos=CENTERS[0]+Vector2(0,10.6)
		g.facing=0.
		g.yaw=0.
		g.pitch=.13
		g.save_game()
		return
	if key!=action():return
	if key=="gym":
		if work>0.:work=0.;return
		g.beach.start(-1)
		g.pos=CENTERS[index(g.pos)]+BAR+Vector2(0,.15)
		g.facing=0.
		g.speed=0.
		g.jump=0.
		g.aiming=false
		work=.001
	elif key=="rest":
		g.hp=100
		g.weather.hour=8.
		g.weather.command("solar-1")
		g.note("Утро в отеле  •  Здоровье восстановлено")
	elif key=="pet":
		adopted=not adopted
		g.settings.set_value("park","pet",adopted)
		g.settings.save("user://options.cfg")
		dog.position=g.ground(g.pos+Vector2(1,1),.12)
		g.note("Рэй идёт с тобой" if adopted else "Рэй остался в зоомаркете")
func tick(dt,stick):
	if work<=0:return false
	if stick.length()>.12 or action()!="gym" or g.hud.fire:
		work=0.
		return false
	work+=dt
	if work>=8.:
		work=0.
		g.hp=mini(100,g.hp+15)
		g.note("5 подтягиваний  •  Здоровье +15")
	return true
func pose():
	if work<=0.:return
	var sk=g.player.get_meta("sk")
	var space=g.player.global_transform.affine_inverse()*sk.global_transform
	var shoulder=space*sk.get_bone_global_pose(g.rig.joint(sk,"LeftArm")).origin
	var lift=sin(work*PI/1.6)**2
	g.player.position.y=2.25-shoulder.y-.51+lift*.51
	for side in ["Left","Right"]:
		var x=-1. if side=="Left" else 1.
		var grip=Vector3(.32*x,2.25-g.player.position.y,-.15)
		g.rig.solve(sk,space.affine_inverse(),side,grip,Vector3.UP,Vector3.FORWARD,1.)
		g.art.turn_bone(sk,side+"Leg",Vector3.RIGHT,-.45-.43*lift)
func make_dog():
	dog=Node3D.new()
	g.add_child(dog)
	var a=g.art
	var fur=Color("bd7031")
	var sock=Color("fff1d2")
	var dark=Color("382723")
	a.blob(Vector3(0,.39,0),Vector3(.146,.19,.33),fur)
	a.blob(Vector3(0,.45,-.21),Vector3(.17,.22,.16),sock)
	a.blob(Vector3(0,.64,-.29),Vector3(.17,.17,.17),fur)
	a.blob(Vector3(0,.6,-.435),Vector3(.11,.076,.114),sock)
	a.blob(Vector3(0,.627,-.53),Vector3(.052,.031,.038),dark)
	for s in [-1,1]:
		a.blob(Vector3(s*.079,.69,-.433),Vector3.ONE*.025,dark)
		a.tube(Vector3(s*.096,.808,-.255),.079,.219,fur,Basis(Vector3.BACK,-s*.245),9,.011)
	a.part(dog)
	for z in [-.21,.21]:
		for s in [-1,1]:
			a.blob(Vector3(0,-.116,0),Vector3(.057,.163,.068),fur)
			a.blob(Vector3(0,-.28,-.022),Vector3(.053,.06,.076),sock)
			legs.append(a.part(dog,Vector3(.093*s,.339,z)))
	a.link(Vector3.ZERO,Vector3(0,.23,.18),.046,fur)
	a.blob(Vector3(0,.23,.18),Vector3(.045,.067,.067),sock)
	tail=a.part(dog,Vector3(0,.42,.252))
	dog.hide()
func follow(dt):
	var i=index(g.pos)
	dog.visible=g.v<0 and not (g.inside or g.online or g.shore.swimming or g.club.active or g.house>=0 or g.on_wheel) and (adopted or i>=0)
	if not dog.visible:return
	var target=g.pos-g.forward(g.facing)*1.13+g.forward(g.facing+PI*.5)*.8 if adopted else CENTERS[i]+PET+Vector2(1.7,0)
	var pt=Vector2(dog.position.x,dog.position.z)
	var dist=pt.distance_to(target)
	var p=pt.move_toward(target,dt*minf(8.7,dist*4.)) if adopted and dist<9. else target
	if not g.legal(p):
		if dist>9.:dog.hide()
		return
	dog.position=g.ground(p,.12+g.art.road_height(p)+g.shore.elevation(p))
	if dist>.15:dog.rotation.y=-pt.angle_to_point(target)-PI/2
	if not adopted:dog.rotation.y=PI+sin(g.clock)*.35
	gait+=minf(18.,dist*12.)*dt
	for j in 4:legs[j].rotation.x=sin(gait)*minf(.63,dist)*(-1 if j in [1,2] else 1)
	tail.rotation.z=sin(g.clock*12.)*.66
func spray(dt):
	follow(dt)
	if g.v in g.CARS and g.pos.y>20. and g.pos.y<30. and absf(g.speed)>.29:
		emit_time=minf(.1,emit_time+dt)
		var amount=floori(emit_time*48.)
		emit_time-=amount/48.
		var nose=g.forward(g.facing)
		var side=Vector2(-nose.y,nose.x)
		for s in [-1,1]:
			for z in [-1,1]:
				var p=g.pos+side*s*.93+nose*z*1.38
				var sea=-.43+g.weather.wave(p)
				if sea<g.shore.elevation(p)+.095:continue
				var rate=minf(1.,absf(g.speed)*.29)
				for k in amount:
					if drops.size()>=96:break
					var vel=side*s*randf_range(1.25,4.2)-nose*signf(g.speed)*randf_range(.1,2.)
					drops.append([g.ground(p,sea),g.ground(vel,randf_range(1.2,4.4))*rate,0.])
	var count=0
	for j in range(drops.size()-1,-1,-1):
		var d=drops[j]
		d[2]+=dt
		d[1].y-=dt*10.
		d[0]+=d[1]*dt
		if d[2]>.54 or d[0].y<-.55:drops.remove_at(j);continue
		spray_mesh.set_instance_transform(count,Transform3D(Basis.IDENTITY.scaled(Vector3.ONE*(1.-d[2])),d[0]))
		count+=1
	spray_mesh.visible_instance_count=count
