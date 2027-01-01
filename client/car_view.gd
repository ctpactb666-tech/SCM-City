extends RefCounted

# Driver's eye frame. Coordinates are metres relative to the neutral head position.
const LEATHER=Color("202735")
const RUBBER=Color("10151d")
const ALLOY=Color("9dacb4")
const SEAM=Color("687889")
const PANEL=Color("09111a")
const EYES={0:1.168,1:1.478,2:1.019,6:1.603,7:1.685,10:1.058}
const ACCENTS={0:"fa6644",1:"ecab61",2:"65f4f2",6:"7cdfff",7:"e9c47f",10:"fa5a43"}
const WHEEL=Vector3(0,-.382,-.582)
const AX=Basis(Vector3.RIGHT,PI*.5)
var active=false
var reversing=false
var vehicle=-1
var root
var wheel
var hands=[]
var arms=[]
var readout
var gear
var repeat_speed
var fuel
var pointers=[]
var glance=Vector2.ZERO
var linger=0.
var steering=0.
var saved
var a
var accent
var skin
var sport
var utility
func leave(g):
	if not active:return
	active=false
	reversing=false
	g.fleet[vehicle].show()
	g.cam.fov=saved
	g.yaw=g.facing
	g.pitch=.138
	g.auto_camera=0.
	root.hide()
	root.queue_free()
	root=null
	wheel=null
	hands.clear()
	arms.clear()
	pointers.clear()
	a=null
func toggle(g):
	if active:
		leave(g)
		g.update_camera(.05)
		return
	if g.online or g.v not in g.CARS or g.intake>=0 or g.depot.active or g.flight.phase:return
	saved=g.cam.fov
	vehicle=g.v
	sport=vehicle in [2,10]
	utility=vehicle in [1,6,7]
	steering=0.
	linger=0.
	glance=Vector2.ZERO
	root=Node3D.new()
	root.name="DriverCabin"
	g.add_child(root)
	a=g.art
	accent=Color(ACCENTS[vehicle])
	skin=Color(preload("res://grip_view.gd").SKIN[g.avatar])
	var paint=g.finish.shade(vehicle,g.finish.chosen.get(vehicle,0))
	dashboard(g,paint)
	steering_wheel()
	for s in [-1,1]:driver(s,g)
	active=true
	frame(g,.0)
func look(delta):
	glance.x=clampf(glance.x+delta.x*.0028,-.81,.81)
	glance.y=clampf(glance.y+delta.y*.0023,-.24,.23)
	linger=.76
func part(parent,glow=false):
	var mesh=a.part(parent)
	mesh.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var key="DashGlow" if glow else "DashLeather"
	if not a.cache.has(key):
		var mat
		if glow:
			mat=a.paint.duplicate()
			mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
		else:
			var soft=ShaderMaterial.new()
			soft.shader=Shader.new()
			soft.shader.code="""shader_type spatial;
render_mode unshaded, cull_disabled;
void fragment() {
	vec3 n=normalize(NORMAL);
	float light=.64+.38*dot(n,normalize(vec3(-.36,.74,.56)));
	float shine=pow(max(0.,dot(n,normalize(vec3(-.3,.51,.81)))),22.);
	ALBEDO=COLOR.rgb*light+.091*shine;
}"""
			mat=soft
		a.cache[key]=mat
	mesh.material_override=a.cache[key]
	return mesh
func label(p,s,color):
	var l=Label3D.new()
	root.add_child(l)
	l.position=p
	l.font_size=64
	l.pixel_size=s/64.
	l.modulate=color
	l.outline_size=0
	l.cast_shadow=0
	l.shaded=false
	l.texture_filter=BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	return l
func dashboard(g,paint):
	var top=-.264 if utility else -.285
	# Closed footwells for downward glances and wide Android displays.
	a.box(Vector3(.418,-.859,-.204),Vector3(1.919,.108,1.936),RUBBER)
	a.box(Vector3(.418,-.642,-.823),Vector3(1.919,.641,.144),RUBBER)
	a.box(Vector3(.454,-.678,-.293),Vector3(.326,.314,.994),LEATHER)
	for side in [-1,1]:
		var edge=.454+side*.164
		a.link(Vector3(edge,-.519,.107),Vector3(edge,-.519,-.55),.006,SEAM)
		a.link(Vector3(edge,-.519,-.55),Vector3(edge,-.391,-.712),.009,ALLOY)
	a.box(Vector3(.454,-.512,-.425),Vector3(.208,.018,.226),PANEL)
	a.tube(Vector3(.454,-.486,-.436),.045,.042,ALLOY,Basis.IDENTITY,24)
	a.tube(Vector3(.454,-.464,-.436),.041,.009,RUBBER,Basis.IDENTITY,24)
	a.link(Vector3(.454,-.458,-.456),Vector3(.454,-.458,-.475),.0025,accent)
	# Rolled dashboard sections, centre console, trim and windscreen pillars.
	var profile=[[-1.31,top-.107],[-1.17,top-.011],[-.91,top],[-.803,top-.018],[-.772,top-.045],[-.757,top-.08],[-.735,top-.15],[-.65,-.61]]
	for j in range(1,profile.size()):
		var p=Vector3(-.648,profile[j-1][1],profile[j-1][0])
		var q=Vector3(-.648,profile[j][1],profile[j][0])
		var span=Vector3.RIGHT*2.52
		a.quad(p,q,q+span,p+span,LEATHER if j<=4 else RUBBER,(q-p).cross(span).normalized())
	for s in [-1,1]:
		var x=.425+s*.915
		var p=Vector3(x,top-.06,-1.207)
		var q=Vector3(x-s*.166,.628,-(.329 if sport else .529))
		a.link(p,q,.061 if sport else .072,LEATHER,12)
		a.link(p+Vector3(s*.056,0,0),q+Vector3(s*.056,0,0),.043,RUBBER)
		a.link(p,Vector3(x,top+.035,.18),.049,RUBBER)
		a.box(Vector3(x,top-.319,-.3),Vector3(.108,.6,1.916),LEATHER)
		a.link(Vector3(x-s*.062,top-.044,.13),p-Vector3(s*.049,0,0),.009,ALLOY)
		var left=Vector3(.425,top-.113,-1.102)
		var right=Vector3(x,top-.098,-1.128)
		var end=Vector3(.425,top-.195,-2.36 if utility else -2.046)
		a.quad(left,right,end+Vector3(.72*s,-.022,0),end,paint,Vector3.UP)
		a.link(left.lerp(right,.68),end+Vector3(.42*s,0,0),.017,paint.lightened(.18))
		a.link(Vector3(.425,top-.009,-1.16),Vector3(x*.92,top-.009,-1.117),.012,RUBBER)
	a.link(Vector3(-.449,top-.108,-.73),Vector3(1.331,top-.108,-.73),.012,ALLOY)
	a.link(Vector3(-.449,top-.121,-.73),Vector3(1.331,top-.121,-.73),.005,accent)
	a.box(Vector3(.468,-.387,-.716),Vector3(.328,.221,.044),RUBBER)
	a.box(Vector3(.468,-.385,-.691),Vector3(.311,.201,.015),PANEL)
	for j in 3:
		var x=[-.326,.788,1.134][j]
		a.box(Vector3(x,-.354,-.731),Vector3(.159,.076,.032),RUBBER)
		for k in 4:a.link(Vector3(x-.067,-.38+.015*k,-.709),Vector3(x+.067,-.38+.015*k,-.709),.003,SEAM)
		a.box(Vector3(x,-.359,-.704),Vector3(.036,.012,.008),ALLOY)
	a.blob(Vector3(0,-.337,-.921),Vector3(.304,.135,.184),RUBBER,32)
	a.box(Vector3(0,-.326,-.792),Vector3(.497,.18,.094),RUBBER)
	a.box(Vector3(0,-.326,-.738),Vector3(.468,.164,.025),PANEL)
	for s in [-1,1]:
		var p=Vector3(s*.151,-.316,-.721)
		a.tube(p,.077,.014,SEAM,AX,42)
		a.tube(p+Vector3.BACK*.008,.074,.014,PANEL,AX,42)
	part(root)
	for s in [-1,1]:
		var p=Vector3(s*.151,-.316,-.704)
		for i in 41:
			var b=Basis(Vector3.BACK,2.24-i*.112)
			var c=accent if i<32 else Color("fa5645")
			var l=.012 if i%5==0 else .006
			a.box(p+b*Vector3.UP*.063,Vector3(.0026,l,.002),c,b)
		a.tube(p,.008,.01,ALLOY,AX,12)
		var arm=Node3D.new()
		root.add_child(arm)
		arm.position=p+Vector3.BACK*.004
		pointers.append(arm)
	part(root,true)
	for arm in pointers:
		a.link(Vector3.DOWN*.009,Vector3.UP*.057,.0023,Color("ff5935"),6)
		part(arm,true)
	readout=label(Vector3(0,-.307,-.704),.051,Color.WHITE)
	gear=label(Vector3(0,-.348,-.704),.019,accent)
	label(Vector3(-.151,-.345,-.698),.012,Color.WHITE).text="PWR" if vehicle==6 else "RPM"
	label(Vector3(.151,-.345,-.698),.012,Color.WHITE).text="KM/H"
	label(Vector3(.468,-.33,-.679),.026,accent).text="SCM    /    "+g.TITLES[vehicle].to_upper()
	repeat_speed=label(Vector3(.468,-.379,-.679),.042,Color.WHITE)
	fuel=label(Vector3(.468,-.424,-.679),.022,Color.WHITE)
	for i in 26:
		var x=.344+i*.01
		a.box(Vector3(x,-.46,-.679),Vector3(.006,.007+.018*absf(sin(i*.64)),.002),accent)
	part(root,true)
func steering_wheel():
	var axis=Node3D.new()
	root.add_child(axis)
	axis.position=WHEEL
	axis.rotation.x=-.26
	wheel=Node3D.new()
	axis.add_child(wheel)
	wheel.name="SteeringWheel"
	for i in 68:
		var pts=[]
		for j in [i,i+1]:
			var t=TAU*j/68.
			pts.append(Vector3(sin(t),maxf(-.834,cos(t)) if sport else cos(t),0))
		var c=accent if i in [0,67] else LEATHER
		a.link(pts[0]*.183,pts[1]*.183,.017,c,12)
		a.link(pts[0]*.172+Vector3.BACK*.013,pts[1]*.172+Vector3.BACK*.013,.0017,SEAM if utility else accent,5)
	for s in [-1,1]:
		var rot=Basis(Vector3.BACK,.106*s)
		a.box(Vector3(s*.115,.013,0),Vector3(.121,.042,.024),ALLOY,rot)
		a.box(Vector3(s*.111,.015,.009),Vector3(.105,.029,.015),RUBBER,rot)
		for j in 3:a.box(Vector3(s*(.087+j*.019),.016,.018),Vector3(.012,.006,.003),SEAM)
		a.link(Vector3(.024*s,-.031,0),Vector3(.051*s,-.153,0),.013,ALLOY)
	a.blob(Vector3.ZERO,Vector3(.093,.071,.032),LEATHER,28)
	a.tube(Vector3.BACK*.032,.026,.008,ALLOY,AX,26)
	a.tube(Vector3.BACK*.037,.022,.005,PANEL,AX,26)
	for s in [-1,1]:a.link(Vector3(.012*s,.007,.041),Vector3(0,-.007,.041),.0025,accent)
	part(wheel)
func driver(s,g):
	var hand=Node3D.new()
	wheel.add_child(hand)
	hands.append(hand)
	hand.position=Vector3(s*.177,.041,.002)
	hand.rotation.z=-s*.225
	a.blob(Vector3(.009*s,-.01,.003),Vector3(.035,.056,.031),skin,16)
	for i in 4:
		var y=.031-i*.018
		var knuckle=Vector3(.017*s,y,-.021)
		var end=Vector3(-.008*s,y,-.025)
		a.link(Vector3(.028*s,y,.005),knuckle,.011,skin)
		a.link(knuckle,end,.010,skin)
		a.blob(end,Vector3.ONE*.01,skin)
	a.link(Vector3(.013*s,-.029,.025),Vector3(-.017*s,.014,.017),.014,skin,12)
	a.blob(Vector3(-.017*s,.014,.017),Vector3(.014,.019,.014),skin)
	a.blob(Vector3(-.018*s,.022,.029),Vector3(.008,.009,.002),skin.lightened(.23))
	part(hand)
	# Wrist and sleeve are stretched only along their own long axis.
	var arm=Node3D.new()
	root.add_child(arm)
	arms.append(arm)
	var shirt=Color(g.art.FABRICS[0][g.outfit[0]])
	a.tube(Vector3.UP*.44,.032,.91,skin,Basis.IDENTITY,16,.059)
	a.tube(Vector3.UP*.841,.058,.342,shirt,Basis.IDENTITY,20,.074)
	a.tube(Vector3.UP*.681,.059,.028,shirt.darkened(.29),Basis.IDENTITY,18)
	if s<0:
		a.tube(Vector3.UP*.148,.041,.068,RUBBER,Basis.IDENTITY,18)
		a.tube(Vector3(0,.15,.039),.021,.009,ALLOY,AX,20)
		a.tube(Vector3(0,.15,.045),.018,.006,PANEL,AX,20)
	part(arm)

func frame(g,dt):
	if vehicle!=g.v:
		leave(g)
		return false
	var car=g.fleet[vehicle]
	var back=g.speed<(-.06 if reversing else -.32)
	if back!=reversing:
		reversing=back
		g.yaw=g.facing
		g.pitch=.17
		g.auto_camera=0.
		glance=Vector2.ZERO
		g.cam.fov=saved if back else 72.
	root.visible=not reversing
	car.visible=reversing
	if reversing:return false
	linger-=dt
	if linger<=0.:glance=glance.lerp(Vector2.ZERO,1.-exp(-5.*dt))
	g.yaw=g.facing+glance.x
	root.global_transform=car.global_transform*Transform3D(Basis.IDENTITY,Vector3(-.371,EYES[vehicle],.127))
	var sway=clampf(g.speed*.00058,-.022,.022)*g.rudder
	g.cam.global_transform=root.global_transform*Transform3D(Basis(Vector3.UP,-glance.x)*Basis(Vector3.RIGHT,-.171-glance.y),Vector3(sway,0,0))
	g.cam.fov=72.
	steering=lerpf(steering,-.981*g.rudder,1.-exp(-18.*dt))
	wheel.rotation.z=steering
	for j in 2:
		var start=root.to_local(hands[j].to_global(Vector3(0,-.039,.014)))
		var d=Vector3(.29 if j else -.29,-.625,-.153)-start
		var axis=d.normalized()
		var lateral=axis.cross(Vector3.BACK).normalized()
		arms[j].transform=Transform3D(Basis(lateral,d,lateral.cross(axis)),start)
	var km=roundi(absf(g.speed)*3.6)
	var speed_ratio=clampf(absf(g.speed)/g.SPEED[vehicle],0.,1.)
	pointers[0].rotation.z=2.24-4.48*(speed_ratio if vehicle==6 else .08+.92*g.powertrain.rpm)
	pointers[1].rotation.z=2.24-4.48*speed_ratio
	readout.text=str(km)
	repeat_speed.text=str(km)+"  км/ч"
	gear.text=("D" if vehicle==6 else "D"+str(g.powertrain.gear+1))+"   KM/H"
	fuel.text="БАК    %d%%    ·    АЗС   %d м"%[ceili(g.tanks[vehicle]),roundi(g.pos.distance_to(g.STATIONS[g.station()]))]
	g.patrol.aim()
	return true
