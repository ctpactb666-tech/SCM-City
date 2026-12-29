extends RefCounted
var g
var a
var active=false
var root
var diver
var rig
var water=false
var breath=0.
var at=Vector3.ZERO
var creatures=[]
var spots=[]
var bubbles=[]
var target=-1
var quest=0
var step=0
var cooldown=0.
var blood
var red=0.
var spear
var hurt=0.
var rng=RandomNumberGenerator.new()
var original_far
var dead=false
const SCALE=[.39,.65,.71,.83,.76,1.35,1.8,3.55,5.6]
const LOCATIONS=[Vector2(1,10),Vector2(-15,19),Vector2(17,16)]
var carrying=false
var transfer=0.
var origin=Vector3.ZERO
var gun
var close_cam=false
var fins=[]
const NAMES=["Жемчужный риф","Затонувший груз","Груз на борт"]
const BONUS=[1800,2750,4600]
func _init(game):
	g=game
	a=g.art
func start(index):
	if active or not g.blue.seated:return
	if g.pos.y<50:
		g.note("Отойди от берега на глубину • ещё %d м"%ceili(50.-g.pos.y))
		return
	if index==2 and g.v==11:
		g.note("Для перевозки нужен катер или яхта")
		return
	for item in g.blue.deck.get_children():
		if item.has_meta("salvaged"):item.queue_free()
	carrying=false
	transfer=0.
	fins.clear()
	gun=null
	quest=index
	step=0
	active=true
	dead=false
	target=-1
	hurt=0.
	cooldown=0.
	red=0.
	original_far=g.cam.far
	g.skipper.hide()
	g.hud.panel("")
	if g.blue.phase:g.blue.finish("")
	breath=limit()
	g.pitch=.19
	g.yaw=g.facing
	at=g.ground(g.forward(g.facing-PI/2))*4.
	g.cam.far=96.
	root=Node3D.new()
	g.add_child(root)
	root.position=g.ground(g.pos)
	rng.seed=int(absf(g.pos.x*187.+g.pos.y*324.))+8142
	build_reef()
	swimmer()
	var forward=g.ground(g.forward(g.facing))
	var right=g.ground(g.forward(g.facing+PI/2))
	for j in 28:
		var kind=j if j<9 else rng.randi_range(0,5)
		var home=Vector3(rng.randf_range(-18,18),rng.randf_range(-10,-2),rng.randf_range(-20,20))
		if j<9:home=at+forward*(8+j*.8)+right*((j-4)*2.)-Vector3.UP*(2+j*.4)
		var obj=animal(kind)
		obj.position=home
		creatures.append({"kind":kind,"node":obj,"center":home,"health":(5 if j==7 else 8 if j==8 else 1),"rage":false,"phase":j*1.72,"time":0.})
	for i in 3:
		var pt=at+forward*[7.,16.,10.][i]+right*[0.,6.,-9.][i]
		if quest==2:pt=forward*LOCATIONS[i].y+right*LOCATIONS[i].x
		pt.y=-11.63
		if quest==0:
			a.blob(Vector3.ZERO,Vector3(.51,.17,.42),Color("815486"))
			a.blob(Vector3.UP*.21,Vector3.ONE*.2,Color("ffffdf"))
		else:
			var metal=Color("314450")
			for j in 8:
				a.box(Vector3(-.385+j*.11,0,0),Vector3(.106,.56,.58),Color("cb8843").darkened((j%3)*.07))
			for s in [-1,1]:
				a.box(Vector3(.32*s,0,0),Vector3(.068,.589,.61),metal)
				a.link(Vector3(.455*s,0,-.106),Vector3(.455*s,0,.106),.023,metal)
				for v in [-1,1]:
					a.box(Vector3(0,.247*v,.301*s),Vector3(.9,.066,.032),Color("e5a84e"))
					a.blob(Vector3(.32*s,.204*v,.313),Vector3.ONE*.021,Color("bed1d1"),6)
				a.box(Vector3(0,0,.298*s),Vector3(.282,.198,.016),Color("ead8ae"))
				for k in 6:a.box(Vector3(-.087+k*.031,0,.309*s),Vector3(.011+.006*(k%2),.124,.01),metal)
		if quest!=2:
			a.tube(Vector3.UP*.8,.045,1.13,Color("fff0ab"))
			a.blob(Vector3.UP*1.35,Vector3.ONE*.13,Color("ffc230"))
		var obj=a.part(root,pt)
		if quest:obj.name="Crate_%02d"%(i+1)
		obj.visibility_range_end=48.
		spots.append(obj)
	for j in 17:
		a.blob(Vector3(rng.randf_range(-.52,.52),rng.randf_range(-.38,.38),rng.randf_range(-.4,.4)),Vector3.ONE*rng.randf_range(.04,.19),Color("a30c28"))
	blood=a.part(root)
	blood.hide()
	g.note("Джойстик — плыть, свайп — обзор")
	frame(0.)
func limit():
	return 120. if g.kit[6] else 34.
func stop():
	if not active:return
	set_water(false)
	root.queue_free()
	root=null
	g.cam.far=original_far
	creatures.clear()
	bubbles.clear()
	spots.clear()
	g.skipper.show()
	active=false
	g.yaw=g.facing-1.42
	g.pitch=.17
	g.hud.fire=false
	g.hud.joy=Vector2.ZERO
	g.hud.bindings.clear()
func set_water(on):
	if water==on:return
	water=on
	var env=a.env
	g.sea.material_override.set_shader_parameter("submerged",on)
	env.fog_density=.053 if on else .00185
	env.fog_sky_affect=1. if on else .13
	if on:
		env.fog_light_color=Color("12748c")
		env.ambient_light_color=Color("91e6f4")
		env.ambient_light_energy=.58
	else:g.evening_light()
func build_reef():
	a.box(Vector3(0,-12.4,0),Vector3(164,.6,164),Color("d9d59e"))
	var bottom=a.part(root)
	var mat=ShaderMaterial.new()
	mat.shader=Shader.new()
	mat.shader.code="""shader_type spatial;
render_mode cull_disabled;
varying vec3 p;
void vertex(){p=VERTEX;}
void fragment(){
 vec2 uv=p.xz*1.87;
 float t=TIME*.54;
 float s=sin(uv.x+t+cos(uv.y*.7))+cos(uv.y-t+.74*sin(uv.x+t));
 float rays=pow(1.-abs(.5*s),10.);
 ALBEDO=vec3(.44,.67,.54)*(.79+.16*sin(uv.x*.38+uv.y*.12)+rays*.76);
 EMISSION=vec3(.02,.14,.12)*rays;
}"""
	bottom.material_override=mat
	for j in 116:
		var base=Vector3(rng.randf_range(-31,31),-12.14,rng.randf_range(-31,31))
		var r=rng.randf_range(.19,1.25)
		a.blob(base,Vector3(r,r*.62,r*1.35),Color(["426565","577b74","87785e"][j%3]),7)
		var kelp=Color(["339262","378957","a84939","dd794c","9674ab"][j%5])
		for i in 6:
			var b=base+Vector3(rng.randf_range(-.81,.81),.04,rng.randf_range(-.9,.9))
			var c=b+Vector3(rng.randf_range(-.39,.39),rng.randf_range(.56,1.6),.12)
			a.link(b,c,.051,kelp,5)
			if j%5>1:a.link(b.lerp(c,.63),c+Vector3(.23,.18,.18),.043,kelp,5)
	a.part(root)
	for i in 6:
		a.blob(Vector3.ZERO,Vector3(.122,.063,.149),Color(["77878a","abb198","6d8381"][i%3]),6)
		var pebble=a.part(root)
		var mm=MultiMesh.new()
		mm.transform_format=MultiMesh.TRANSFORM_3D
		mm.mesh=pebble.mesh
		mm.instance_count=144
		for j in 144:
			var pt=Vector3(rng.randf_range(-27,27),-12.084,rng.randf_range(-27,27))
			mm.set_instance_transform(j,Transform3D(Basis(Vector3.UP,j).scaled(Vector3.ONE*rng.randf_range(.43,1.94)),pt))
		var group=MultiMeshInstance3D.new()
		group.multimesh=mm
		group.material_override=a.paint
		root.add_child(group)
		pebble.queue_free()
	for j in 60:
		a.blob(Vector3(rng.randf_range(-13,13),rng.randf_range(-6.,6.),rng.randf_range(-13,13)),Vector3.ONE*.018,Color("a6e3df"),5)
	bubbles.append(a.part(root))
	for j in 10:
		a.blob(Vector3.ZERO,Vector3.ONE*rng.randf_range(.016,.047),Color("dbffff"),6)
		bubbles.append(a.part(root))
func swimmer():
	diver=Node3D.new()
	root.add_child(diver)
	rig=g.portrait.make(g.avatar,g.outfit,g.face)
	diver.add_child(rig)
	rig.position.y=-1.
	if g.kit[6]:
		a.tube(Vector3(0,.35,.244),.144,.61,Color("eed539"),Basis.IDENTITY,18)
		for y in [.12,.51]:a.tube(Vector3(0,y,.244),.15,.084,Color("19394c"))
		a.link(Vector3(0,.65,.24),Vector3(.17,.79,-.08),.028,Color("1c3038"))
	a.box(Vector3(0,.71,-.123),Vector3(.23,.101,.082),Color("0d3148"))
	var rubber=Color("122837")
	a.blob(Vector3(0,.25,.056),Vector3(.262,.405,.197),rubber)
	a.tube(Vector3(0,.015,0),.202,.089,Color("242e31"),Basis.IDENTITY,16)
	a.tube(Vector3(.151,.797,-.044),.018,.45,rubber)
	a.link(Vector3(.151,.58,-.044),Vector3(0,.602,-.144),.022,rubber)
	for s in [-1,1]:
		a.blob(Vector3(.064*s,.707,-.161),Vector3(.069,.052,.041),Color("25b7c5"))
		a.box(Vector3(.115*s,.017,-.167),Vector3(.084,.093,.041),Color("a0a9a9"))
	a.part(diver).name="Tank"
	diver.name="Diver"
	rig.name="Body"
	for i in 2:
		a.loft(Vector3.ZERO,[[-.38,.118,.024,.12],[-.32,.128,.021,.11],[0,.077,.034,0],[.09,.061,.061,0]],Color("12334a"))
		a.link(Vector3(0,-.37,.095),Vector3(0,0,-.035),.014,Color("ffc542"))
		fins.append(a.part(diver))
	if g.kit[7]:
		a.link(Vector3(.28,.44,-.45),Vector3(.28,1.54,-.45),.035,Color("283d48"))
		a.link(Vector3(.28,1.11,-.45),Vector3(.28,1.94,-.45),.013,Color("e5f2ee"))
		a.tube(Vector3(.28,1.94,-.45),.052,.15,Color("eaa338"),Basis.IDENTITY,8,.001)
		a.link(Vector3(.28,.62,-.45),Vector3(.28,.51,-.31),.034,Color("101c28"))
		for s in [-1,1]:a.link(Vector3(.28,.61,-.45),Vector3(.28+.043*s,1.46,-.45),.013,Color("f8a237"))
		gun=a.part(diver)
		gun.name="Harpoon"
	a.link(Vector3.ZERO,Vector3.FORWARD*.94,.022,Color("efab41"))
	spear=a.part(root)
	spear.hide()
func animal(k,parent=null):
	var node=Node3D.new()
	(root if parent==null else parent).add_child(node)
	var c=Color(["876844","99b6be","e68147","9ebec5","dcd598","42629a","284b89","426175","14202b"][k])
	var pale=Color("e2eeec")
	var fin=c.darkened(.24)
	var tall=.105 if k>=5 else .157
	a.blob(Vector3(0,.006,-.086),Vector3(.103,tall,.379),c,16)
	a.blob(Vector3(0,-.041,-.084),Vector3(.094,tall*.76,.368),pale,16)
	a.blob(Vector3(0,0,.209),Vector3(.052,.052,.18),c)
	if k==6:a.link(Vector3.FORWARD*.36,Vector3.FORWARD*.77,.012,fin)
	for s in [-1,1]:
		var fl=Vector3(.24*s,-.073,.139)
		a.tri(Vector3(.038*s,-.02,-.16),fl,Vector3(.034*s,-.024,.065),fin,Vector3.UP)
		a.blob(Vector3(.069*s,.021,-.327),Vector3.ONE*.014,Color("14202b"))
		if k==8:a.blob(Vector3(.091*s,.032,-.19),Vector3(.014,.028,.064),pale)
		elif k==7:
			for m in 4:a.link(Vector3(.103*s,.036,-.16+.021*m),Vector3(.099*s,-.037,-.14+.021*m),.003,fin,5)
		else:
			for m in 3:a.blob(Vector3(.1*s,0,-.12+.071*m),Vector3(.008,.066,.013),fin,6)
	a.tri(Vector3(0,.067,-.127),Vector3(0,.23 if k!=8 else .35,.053),Vector3(0,.08,.102),fin,Vector3.RIGHT)
	a.part(node)
	for s in [-1,1]:
		var tip=Vector3(.142*s,0,.19) if k==8 else Vector3(0,.158*s,.19)
		a.tri(Vector3(0,0,-.064),tip,Vector3(0,0,.092),fin,Vector3.UP if k==8 else Vector3.RIGHT)
	var tail=a.part(node,Vector3(0,0,.323))
	node.set_meta("tail",tail)
	node.scale=Vector3.ONE*SCALE[k]
	return node
func goal():
	if step>=3 or carrying:return Vector3.ZERO
	if quest==2:
		for i in range(step+1,3):
			if at.distance_squared_to(spots[i].position)<at.distance_squared_to(spots[step].position):
				var tmp=spots[i]
				spots[i]=spots[step]
				spots[step]=tmp
	return spots[step].position
func alongside():
	return at.length()<6.7 and at.y> -1.35
func deliver():
	if carrying and alongside() and transfer==0.:
		transfer=.01
		origin=spots[step].position
func grip():
	if step>=3 or carrying or goal().distance_to(at)>2.6:return
	carrying=true
	g.note("К судну • всплыви и передай груз")
func collect():
	if quest==2:
		grip()
		return
	if step==3 or at.distance_to(spots[step].position)>2.6:return
	spots[step].hide()
	step+=1
	if step==3:
		g.kit[9]+=1
		g.earn(BONUS[quest])
		g.note(NAMES[quest]+"  •  +%d E"%BONUS[quest])
	else:g.note("Найдено %d из 3"%step)
func fire():
	if carrying or cooldown>0 or not g.kit[7]:return
	cooldown=.72
	if not g.test:g.sound.play()
	var ray=-g.cam.global_basis.z
	spear.position=at+ray
	spear.look_at(spear.global_position+ray)
	if target<0:return
	var fish=creatures[target]
	if fish.health<=0:return
	fish.health-=1
	blood.position=fish.node.position
	red=.7
	if fish.health<=0:
		fish.node.hide()
		g.blue.catch_fish(fish.kind)
		target=-1
	elif fish.kind>=7:
		if not fish.rage:g.note("Хищник атакует! Возвращайся на борт")
		fish.rage=true
func frame(dt):
	var hud=g.hud
	var stick=hud.input_axis()
	var dir=g.ground(g.forward(g.yaw))
	var right=g.ground(g.forward(g.yaw+PI/2))
	var view=dir*cos(g.pitch)-Vector3.UP*sin(g.pitch)
	cooldown-=dt
	hurt-=dt
	red-=dt
	var vertical=float(hud.bindings.values().has("up"))-float(hud.bindings.values().has("down"))
	at+=(dir*-stick.y+right*stick.x+Vector3.UP*vertical)*dt*4.25
	at.y=clampf(at.y,-11.22,0.)
	var flat=Vector2(at.x,at.z).limit_length(36.)
	at.x=flat.x
	at.z=maxf(flat.y,25.-g.pos.y)
	if at.y< -1.:
		breath-=dt
		if breath<=0:at.y=minf(0.,at.y+dt*8.)
	else:breath=minf(limit(),breath+dt*13.)
	set_water(at.y< -1.)
	diver.position=at+Vector3.UP*(-.86 if not water else 0.)
	diver.rotation=Vector3(-1.44+vertical*.44 if water else -.38,-g.yaw,0)
	var sk=rig.get_meta("sk")
	rig.get_meta("ap").advance(dt)
	for s in ["Left","Right"]:
		var shift=0. if s=="Left" else PI
		a.turn_bone(sk,s+"UpLeg",Vector3.RIGHT,.32*sin(shift+g.clock*5.2))
		a.turn_bone(sk,s+"Leg",Vector3.RIGHT,.28+.26*cos(shift+g.clock*5.2))
		a.turn_bone(sk,s+"Arm",Vector3.RIGHT,-2.62 if s=="Right" and g.kit[7] else -1.32-.97*sin(shift+g.clock*2.9))
		var j=0 if s=="Left" else 1
		var fin=fins[j]
		fin.global_position=sk.to_global(sk.get_bone_global_pose(sk.find_bone("mixamorig_"+s+"Foot")).origin)
		fin.rotation.x=.37*sin(shift+g.clock*5.2)
		if carrying or gun:
			var hand=Vector3((j-.5)*.88,.75,-.43) if carrying else Vector3(.28,.54 if j else .833,-.4)
			var inv=sk.global_transform.affine_inverse()
			g.blue.point_bone(sk,s+"Arm",s+"ForeArm",inv*diver.to_global(Vector3((j-.5)*.67,.448,-.294)))
			g.blue.point_bone(sk,s+"ForeArm",s+"Hand",inv*diver.to_global(hand))
	if gun:
		gun.visible=not carrying
		gun.rotation.x=clampf(-g.pitch+.126,-.72,.72)
		gun.position=Vector3(0,.56,-.44)-gun.basis*Vector3(0,.56,-.44)
	if carrying:
		var obj=spots[step]
		if transfer>0:
			transfer=minf(1.,transfer+dt*1.24)
			var h=a.HULL[g.v]
			var dest=g.blue.deck.to_global(Vector3((step-1)*.92,h[2]+.32,h[0]*.373))
			if h[1]<1.4:dest=g.blue.deck.to_global(Vector3(-.23,h[2]+.32+.61*step,h[0]*.37))
			obj.position=origin.lerp(root.to_local(dest),smoothstep(0.,1.,transfer))+Vector3.UP*sin(PI*transfer)*1.6
			obj.quaternion=obj.quaternion.slerp(g.blue.deck.global_basis.get_rotation_quaternion(),transfer)
			if transfer>=1.:
				obj.set_meta("salvaged",true)
				obj.reparent(g.blue.deck)
				transfer=0.
				carrying=false
				step+=1
				if step==3:
					g.kit[9]+=1
					g.earn(BONUS[2])
					g.save_game()
					g.note("Миссия выполнена • +4 600 E")
				else:g.note("На борту %d из 3 • ныряй за следующим"%step)
		else:
			obj.position=diver.transform*Vector3(0,.75,-.43)
			obj.rotation=diver.rotation
	var cam=g.cam
	cam.fov=65.
	cam.position=root.position+at-view*(1.71 if close_cam else 3.1)+right*.69+Vector3.UP*.43
	cam.position.y=clampf(cam.position.y,-11.73,-1.03) if water else maxf(cam.position.y,1.14)
	cam.look_at(root.position+at+view*5.2)
	bubbles[0].position=at
	for i in range(1,bubbles.size()):
		var h=fposmod(i*.38+g.clock*1.72,3.8)
		bubbles[i].position=at+dir*.68+Vector3(.09*sin(i+h*7),h,.13*sin(i*3+h))
	blood.visible=red>0
	blood.scale=Vector3.ONE*maxf(.1,1.45-red)
	spear.visible=cooldown>.45
	if spear.visible:spear.position-=spear.basis.z*dt*42.
	target=-1
	var best=1.
	for i in creatures.size():
		var f=creatures[i]
		if f.health<=0:continue
		var node=f.node
		f.time+=dt*(.24 if f.kind>=7 else .47)
		var t=f.time+f.phase
		var radius=5.8 if f.kind>=7 else 2.45
		if f.kind<7 and node.position.distance_to(at)<3.2:
			f.center=(f.center+(node.position-at).normalized()*dt*4.).limit_length(29.)
			f.center.y=clampf(f.center.y,-10.,-2.)
		var next=f.center+Vector3(cos(t)*radius,sin(t*1.3)*.51,sin(t)*radius)
		if f.rage:
			next=node.position.move_toward(at,dt*(6.6 if f.kind==7 else 7.7))
			if next.distance_to(at)<SCALE[f.kind]*.43+.64 and hurt<=0:
				hurt=1.38
				g.damage(34 if f.kind==7 else 51,g.blue.FISH[f.kind])
				if not active:return
		if node.position.distance_squared_to(next)>.000001:node.look_at(root.position+next)
		node.position=next
		node.get_meta("tail").rotation=Vector3(.47*sin(g.clock*5.) if f.kind==8 else 0.,.49*sin(g.clock*7.+i) if f.kind!=8 else 0.,0.)
		var d=node.global_position-cam.position
		var perp=d.cross(cam.global_basis.z).length()/(.53+SCALE[f.kind]*.29)
		if d.dot(-cam.global_basis.z)>1. and d.length()<24 and perp<best:
			target=i
			best=perp
