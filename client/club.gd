extends RefCounted

const DOOR=Vector2(-64,-14)
const MOVES=["Шаг","Волна","Диско"]
const PURPLE=Color("a24cfe")
const PINK=Color("ff3e8d")
const AQUA=Color("2af6f3")
const DARK=Color("150d29")
var g
var a
var active=false
var room
var dancer
var crowd=[]
var tables=[]
var fixtures=[]
var music=AudioStreamPlayer.new()
var local=Vector2.ZERO
var style=-1
var chair=-1
var drinks=0.
var blackout=0.
var last_sip=0.
var beat=0.
var look=0.
var glass
var skew
func _init(game):
	g=game
	a=g.art
	var door=g.ground(DOOR)
	a.box(door+Vector3(0,3,-2),Vector3(12,6,.45),DARK)
	for s in [-1,1]:
		a.box(door+Vector3(s,1.81,-1.69),Vector3(1.95,3.54,.18),Color("37234e"))
		a.box(door+Vector3(s*2.15,1.94,-1.41),Vector3(.14,3.91,.13),PINK)
	a.tube(door+Vector3.UP*.13,1.39,.06,PURPLE)
	a.part(g)
	a.signboard(door+Vector3(0,4.79,-1.53),"P U L S E",AQUA)
	g.add_child(music)
	music.stream=preload("res://venue.ogg")
	music.stream.loop=true
	music.volume_db=-6.
func enter():
	if active or g.on_wheel or g.online:return
	g.home()
	g.pos=DOOR
	g.yaw=0.
	g.facing=0.
	g.pitch=.135
	active=true
	local=Vector2(0,4.5)
	style=-1
	chair=-1
	look=0.
	beat=0.
	g.msg_time=0.
	drinks=0.
	blackout=0.
	last_sip=0.
	room=Node3D.new()
	g.add_child(room)
	room.position=Vector3(0,270,-3900)
	build()
	dancer=a.person(g.AVATARS[g.avatar],g.outfit,true)
	room.add_child(dancer)
	a.tube(Vector3.ZERO,.058,.193,Color("fce8bb"),Basis.IDENTITY,18,.088)
	a.tube(Vector3.UP*.021,.066,.148,Color("e05651"),Basis.IDENTITY,18,.091)
	a.link(Vector3(0,.053,0),Vector3(.048,.179,0),.007,AQUA)
	glass=a.part(room)
	glass.hide()
	for i in 15:
		var w=a.person(i%8,[i%4, (i/2)%4, i%3,3],true)
		room.add_child(w)
		var x=(i%5-2)*1.84+.36*sin(i*7.)
		w.position=Vector3(x,.08,(i/5-1)*2.21+.53*cos(i*11.)) if i<14 else Vector3(0,.68,-7.51)
		w.rotation.y=1.55*sin(i*1.17) if i<14 else PI
		crowd.append(w)
	g.player.hide()
	if not g.test:music.play()
	g.save_game()
	tick(0.)
func exit():
	if not active:return
	active=false
	room.queue_free()
	crowd.clear()
	fixtures.clear()
	tables.clear()
	music.stop()
	g.player.show()
	g.pos=DOOR
	g.yaw=PI
	g.facing=PI
	g.pitch=.135
	g.save_game()
func build():
	a.box(Vector3(0,-.17,0),Vector3(24,.3,20),DARK)
	a.box(Vector3(0,7,0),Vector3(24,.2,20),DARK)
	for s in [-1,1]:
		a.box(Vector3(0,3.4,s*10),Vector3(24,7,.25),DARK)
		a.box(Vector3(s*12,3.4,0),Vector3(.25,7,20),DARK)
		for j in 3:
			var p=Vector3(s*8,.0,-5.+5.*j)
			tables.append(p)
			a.tube(p+Vector3.UP*.386,.117,.78,Color("3c4664"))
			a.tube(p+Vector3.UP*.78,.87,.11,Color("411e4a"),Basis.IDENTITY,24)
			for k in 3:
				a.tube(p+Vector3(k*.34-.34,.98,0),.081,.29,AQUA if k==1 else PINK,Basis.IDENTITY,14,.118)
			a.box(p+Vector3(s*1.38,.29,0),Vector3(.97,.56,3.42),Color("651747"))
			a.box(p+Vector3(s*1.91,.65,0),Vector3(.29,1.27,3.42),Color("982961"))
	a.box(Vector3(0,.28,-7.7),Vector3(10,.62,4.27),Color("2d2340"))
	a.box(Vector3(0,1.09,-6.47),Vector3(4.7,1.13,1.16),DARK)
	for s in [-1,1]:
		a.box(Vector3(3.75*s,1.7,-6.83),Vector3(1.57,2.52,1.5),Color("080810"))
		for y in [1.17,2.23]:
			a.tube(Vector3(3.75*s,y,-6.01),.5,.12,Color("303548"),Basis(Vector3.RIGHT,PI/2),26)
	a.part(room)
	for j in 3:
		var tint=[AQUA,PINK,PURPLE][j]
		for s in [-1,1]:
			for i in 4:
				a.box(Vector3(s*11.73,2.+j*.82,-7.5+i*5.),Vector3(.1,.043,4.64),tint)
			a.box(Vector3(0,2.2+j*1.9,s*9.8),Vector3(23,.06,.12),tint)
		for i in range(-14+j,16,3):
			var h=1.32+1.23*sin(i*2.43)
			a.box(Vector3(i*.59,1.7+h*.5,-9.6),Vector3(.34,h,.13),tint)
		a.box(Vector3(0,.79+j*.32,-5.85),Vector3(4.66,.054,.03),tint)
		a.part(room).material_override=a.bulb_material(tint.to_html(false))
	var floor_mesh=MeshInstance3D.new()
	room.add_child(floor_mesh)
	floor_mesh.mesh=PlaneMesh.new()
	floor_mesh.mesh.size=Vector2(11.9,10.)
	var mat=ShaderMaterial.new()
	mat.shader=Shader.new()
	mat.shader.code="""shader_type spatial;
render_mode unshaded;
void fragment(){
 vec2 uv=UV*vec2(12.,10.);
 vec2 q=abs(fract(uv)-.5);
 float t=TIME*3.141593;
 float beam=.5+.5*sin(length(floor(uv)-vec2(6.,5.))*1.68-t*2.);
 vec3 col=mix(vec3(.015,.57,.62),vec3(.69,.018,.34),.5+.5*cos(t+floor(uv.x)*.71));
 ALBEDO=vec3(.014,.007,.04)+col*(.14+.72*beam)*(1.-smoothstep(.46,.48,max(q.x,q.y)));
}"""
	floor_mesh.material_override=mat
	a.signboard(room.position+Vector3(0,5.08,-9.31),"P U L S E",AQUA)
	var title=g.get_child(-1)
	if title is Label3D:title.reparent(room)
	for i in 4:
		var lamp=SpotLight3D.new()
		room.add_child(lamp)
		lamp.position=Vector3(-6+4*i,6.52,-2.)
		lamp.light_color=[PINK,AQUA,PURPLE,PINK][i]
		lamp.light_energy=8
		lamp.spot_range=16.
		lamp.spot_angle=28.
		fixtures.append(lamp)
	skew=ColorRect.new()
	skew.size=g.hud.size
	skew.mouse_filter=Control.MOUSE_FILTER_IGNORE
	var fx=ShaderMaterial.new()
	fx.shader=Shader.new()
	fx.shader.code="""shader_type canvas_item;
uniform sampler2D screen : hint_screen_texture,filter_linear,repeat_disable;
uniform float strength=0.;
void fragment(){
 vec2 uv=SCREEN_UV;
 vec2 shift=vec2(.0045*sin(uv.y*13.+TIME*2.7),.0025*cos(uv.x*9.+TIME*2.1))*strength;
 COLOR=vec4((texture(screen,uv+shift).rgb+texture(screen,uv+shift*2.8).rgb+texture(screen,uv-shift).rgb)/3.,1.);
}"""
	skew.material=fx
	skew.hide()
	room.add_child(skew)
func sit():
	if chair>=0:
		local=Vector2(signf(local.x)*6.,local.y)
		chair=-1
		return
	style=-1
	chair=0
	for i in tables.size():
		if tables[i].distance_to(g.ground(local))<tables[chair].distance_to(g.ground(local)):chair=i
	var p=tables[chair]
	local=Vector2(p.x+signf(p.x)*1.42,p.z)
	g.yaw=-signf(p.x)*PI/2
	look=g.yaw
func sip(water):
	if chair<0 or blackout>0 or last_sip>0:return
	if not water:
		if g.cash<60:g.note("Не хватает денег");return
		g.cash-=60
		g.save_game()
	drinks=maxf(0.,drinks+(-1.28 if water else 1.))
	last_sip=.94
	if drinks>3.32:blackout=3.45
func dance(w,k,t):
	var sk=w.get_meta("sk")
	w.get_meta("ap").advance(.016)
	var wave=sin(t)
	var sway=cos(t*.5)
	a.turn_bone(sk,"Spine",Vector3.FORWARD,.15*sway)
	a.turn_bone(sk,"Spine1",Vector3.UP,.27*wave)
	for s in ["Left","Right"]:
		var x=1 if s=="Left" else -1
		a.turn_bone(sk,s+"Arm",Vector3.RIGHT,[-.65+.55*wave*x,-2.53+.47*sway*x,-1.62+1.15*sway*x][k])
		a.turn_bone(sk,s+"Arm",Vector3.BACK,-x*(.36+.19*wave))
		a.turn_bone(sk,s+"ForeArm",Vector3.RIGHT,-.59+.33*sway)
		a.turn_bone(sk,s+"UpLeg",Vector3.RIGHT,-.36*maxf(0,wave*x))
		a.turn_bone(sk,s+"Leg",Vector3.RIGHT,.54*maxf(0,wave*x))
	w.position.y=.052+.079*absf(wave)
func tick(dt):
	last_sip-=dt
	drinks=maxf(0.,drinks-dt*.032)
	beat+=dt*TAU*2.
	if blackout>0:
		blackout-=dt
		if blackout<=0:
			exit()
			g.night=false
			g.evening=false
			g.settings.set_value("user","night",false)
			g.settings.set_value("user","evening",false)
			g.settings.save("user://options.cfg")
			g.evening_light()
			g.inspect_house(g.residence)
			g.note("Следующее утро • ты дома")
			return
	var axis=g.hud.input_axis()
	if chair<0 and axis.length()>.12:
		style=-1
		var d=g.forward(g.yaw)*(-axis.y)+g.forward(g.yaw+PI/2)*axis.x
		local=(local+d*dt*3.6).clamp(Vector2(-6.51,-4.73),Vector2(6.51,7.37))
		look=atan2(d.x,-d.y)
	dancer.transform=Transform3D(Basis(Vector3.UP,-look),g.ground(local,.03))
	g.pose(dancer,look,axis.length()*2.,false,dt)
	glass.visible=chair>=0 and last_sip>0
	if chair>=0:
		var sk=dancer.get_meta("sk")
		dancer.position.y=-.354
		for s in ["Left","Right"]:
			a.turn_bone(sk,s+"UpLeg",Vector3.RIGHT,-1.45)
			a.turn_bone(sk,s+"Leg",Vector3.RIGHT,1.27)
			a.turn_bone(sk,s+"Arm",Vector3.RIGHT,-1.77 if s=="Right" and last_sip>0 else -.54)
		if glass.visible:
			var hand=sk.get_bone_global_pose(sk.find_bone("mixamorig_RightHand"))
			glass.global_position=sk.to_global(hand.origin)+Vector3.UP*.072
		if blackout>0:dancer.rotation.z=minf(1.5,(3.45-blackout)*2.46)
	elif style>=0:dance(dancer,style,beat)
	for i in crowd.size():
		dance(crowd[i],i%3,beat+i*.38)
		if i==14:crowd[i].position.y+=.62
	for i in fixtures.size():fixtures[i].rotation=Vector3(-1.14+.32*sin(beat*.27+i),.98*sin(beat*.23+i*2.),0)
	var focus=dancer.global_position+Vector3.UP*1.51
	var offset=-g.ground(g.forward(g.yaw))*3.24+Vector3.UP*(.79+g.pitch*2.)
	if chair>=0:
		focus.y+=.19
		focus.x-=signf(local.x)*.44
		offset=Vector3(-signf(local.x)*1.38,.67,2.44 if local.y<1 else -2.44)
	g.cam.position=focus+offset
	g.cam.position.z=minf(room.position.z+9.32,g.cam.position.z)
	g.cam.position.x=clampf(g.cam.position.x,room.position.x-11.52,room.position.x+11.52)
	g.cam.look_at(focus)
	g.cam.fov=65.+drinks*1.1*sin(beat*.16)
	g.cam.rotate_object_local(Vector3.FORWARD,.025*drinks*sin(beat*.21))
	skew.visible=drinks>.17
	if skew.visible:skew.material.set_shader_parameter("strength",drinks*.52)
