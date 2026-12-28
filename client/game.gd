extends Node3D
const TITLES=["Corsa","Terra 4×4","Veloce GT","Лодка Rio","Катер Jet","Яхта Sol"]
const COST=[0,3600,8400,0,6500,15000]
const SPEED=[32.,29.,48.,23.,39.,26.]
const LAND=[Vector2(96,0),Vector2(192,-96),Vector2(0,-192),Vector2(-192,-96),Vector2(-96,0),Vector2.ZERO]
const SEA=[Vector2(92,83),Vector2(218,210),Vector2(20,360),Vector2(-182,199),Vector2(-90,75),Vector2(0,37)]
const TARGETS=[Vector2(25,-5),Vector2(93,-23),Vector2(-48,5),Vector2(4,-93),Vector2(184,-99),Vector2(-94,-112),Vector2(4,-202),Vector2(195,4),Vector2(284,-195),Vector2(-190,3)]
var art
var cam=Camera3D.new()
var player
var fleet=[]
var drones=[]
var hp_list=[]
var cooldown=[]
var sea
var hud
var pos=Vector2.ZERO
var yaw=1.405
var facing=1.48
var pitch=.1
var speed=0.
var jump=0.
var vertical=0.
var v=-1
var last_car=0
var hp=100
var own=[0,3]
var cash=5000
var step=[0,0]
var laps=[0,0]
var clock=0.
var shot=-1.
var hurt=0.
var auto_camera=0.
var save_time=0.
var target=-1
var flash=0.
var message=""
var msg_time=0.
var online=false
var ws
var my_id=""
var peers={}
var addr="wss://bot-1797898958-8473-ivan-amen.bothost.tech/city"
var nick="Пилот"
var settings=ConfigFile.new()
var sent=0.
var connected_at=0.
var test=false
var beam
var marker
var walkers=[]
var traffic=[]
var sound=AudioStreamPlayer.new()
var reward=AudioStreamPlayer.new()
var engine=AudioStreamPlayer.new()
var muted=false
var driving_time=0.
var wheel
var wake
var parked=-1

func _ready():
	test="--test" in OS.get_cmdline_user_args() or "--network-test" in OS.get_cmdline_user_args()
	Engine.max_fps=60
	art=preload("res://art.gd").new(self)
	sea=art.setup()
	art.world()
	wheel=art.resort()
	for j in [-1,1]:
		art.box(Vector3(j*2.7,0,5),Vector3(.32,.08,9),Color("9dd5e3"),Basis(Vector3.UP,j*.32))
	wake=art.part(self)
	wake.hide()
	cam.fov=65
	cam.far=850
	cam.near=.08
	add_child(cam)
	player=art.person()
	add_child(player)
	for k in 6:
		var obj=art.vehicle(k)
		add_child(obj)
		obj.hide()
		fleet.append(obj)
	for point in TARGETS:
		var d=art.drone()
		d.position=ground(point,3)
		drones.append(d)
		hp_list.append(3)
		cooldown.append(0.)
	for i in 12:
		var w=art.person(1+i%3)
		add_child(w)
		walkers.append(w)
		var c=art.vehicle(i%3)
		add_child(c)
		traffic.append(c)
	for i in 9:
		var boat=art.vehicle(3+i%3)
		add_child(boat)
		boat.position=Vector3(i*91-365,-.36,44+(i%3)*6)
		boat.rotation.y=-.4+i*.2
	art.tube(Vector3.ZERO,.085,6.,Color("ffba31"))
	art.tube(Vector3.UP*3.1,.94,1.3,Color("ffdb47"),Basis.IDENTITY,6,.02)
	marker=art.part(self)
	beam=MeshInstance3D.new()
	beam.mesh=BoxMesh.new()
	var glow=StandardMaterial3D.new()
	glow.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	glow.albedo_color=Color("ffdb74")
	beam.material_override=glow
	add_child(beam)
	beam.hide()
	make_sound(sound,0)
	make_sound(reward,1)
	make_sound(engine,2)
	settings.load("user://options.cfg")
	addr=settings.get_value("user","host",addr)
	nick=settings.get_value("user","nick",nick)
	muted=settings.get_value("user","mute",false)
	AudioServer.set_bus_mute(0,muted)
	restore()
	hud=preload("res://hud.gd").new()
	hud.g=self
	add_child(hud)
	hud.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	if "--test" in OS.get_cmdline_user_args():self_test()
	if "--network-test" in OS.get_cmdline_user_args():network_test()
	if "--capture" in OS.get_cmdline_user_args():capture()

func make_sound(node,kind):
	add_child(node)
	var wav=AudioStreamWAV.new()
	wav.format=AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate=22050
	var samples=PackedByteArray()
	var n=[4200,7600,22050][kind]
	samples.resize(n*2)
	for i in n:
		var t=float(i)/22050
		var value=0.
		match kind:
			0:value=(randf_range(-.7,.7)+.3*sin(650*t))*exp(-22*t)
			1:value=.28*sin(t*TAU*(720 if t<.1 else 1050))*exp(-5*t)
			2:value=.1*sin(t*TAU*60)+.04*sin(t*TAU*120)+.03*sin(t*TAU*243)
		samples.encode_s16(i*2,int(value*32000))
	wav.data=samples
	if kind==2:
		wav.loop_mode=AudioStreamWAV.LOOP_FORWARD
		wav.loop_end=n
	node.stream=wav

func ground(pt,h=0.):
	return Vector3(pt.x,h,pt.y)
func forward(a):
	return Vector2(sin(a),-cos(a))
func mode():
	return int(v>=3)
func goal():
	return (SEA if v>=3 else LAND)[step[mode()]]
func note(s):
	message=s
	msg_time=2.8
func save_game():
	if test or online or ws!=null:return
	var cfg=ConfigFile.new()
	for k in ["pos","facing","yaw","cash","own","step","laps","v","last_car","hp"]:
		cfg.set_value("city",k,get(k))
	if cfg.save("user://progress.tmp")==OK:
		DirAccess.rename_absolute("user://progress.tmp","user://progress.cfg")
func restore():
	var cfg=ConfigFile.new()
	if not test:cfg.load("user://progress.cfg")
	pos=cfg.get_value("city","pos",Vector2.ZERO)
	facing=cfg.get_value("city","facing",1.405)
	yaw=cfg.get_value("city","yaw",facing)
	own=cfg.get_value("city","own",[0,3])
	cash=cfg.get_value("city","cash",5000)
	step=cfg.get_value("city","step",[0,0])
	laps=cfg.get_value("city","laps",[0,0])
	last_car=cfg.get_value("city","last_car",0)
	hp=cfg.get_value("city","hp",100)
	parked=-1
	v=-1
	set_vehicle(cfg.get_value("city","v",-1))
	hp_list.fill(3)
	cooldown.fill(0.)
func _notification(what):
	if what==NOTIFICATION_APPLICATION_PAUSED or what==NOTIFICATION_WM_CLOSE_REQUEST:save_game()
	if what==NOTIFICATION_WM_GO_BACK_REQUEST and hud:
		hud.panel("menu" if hud.page=="" else "")

func set_vehicle(k):
	speed=0.
	vertical=0.
	jump=0.
	if v>=0 and v<3 and k<0 and not online:
		parked=v
		var offset=pos+forward(facing+PI*.5)*2.
		if legal(offset):pos=offset
	v=k
	if v>=0:parked=-1
	if v>=0 and v<3:last_car=v
	for i in 6:fleet[i].visible=i==v or i==parked
	player.visible=v<0
	yaw=facing
	pitch=.105 if v<0 else .26
func ride(k):
	if k>=3 and v<3 and pos.y<10.:
		note("Подойди к воде у набережной")
		return
	if v>=3 and k<3 and (pos.y>43 or abs(pos.x)>478):
		note("Для высадки вернись к берегу")
		return
	if k>=0 and not own.has(k) and cash<COST[k]:
		note("Не хватает %d E"%(COST[k]-cash))
		return
	hud.panel("")
	if online:
		send_state()
		send({"t":"ride","i":k})
		return
	if k>=0 and not own.has(k):
		cash-=COST[k]
		own.append(k)
		if not test:reward.play()
	if k>=3 and v<3:
		pos.y=33
		facing=PI
	if v>=3 and k<3:
		pos.y=14
		facing=0.
	set_vehicle(k)
	save_game()
func legal(p):
	if v>=3:return p.y>=(32 if v==5 else 28) and max(abs(p.x),abs(p.y))<999990.
	var margin=16. if v<0 else 14.7
	return abs(p.x)<478 and p.y>=-766 and p.y<=(18 if v<0 else 16) and (abs(p.x-snappedf(p.x,96))<=margin or abs(p.y-snappedf(p.y,96))<=margin)
func clear_path(a,b):
	for i in 30:
		if not legal(a.lerp(b,float(i)/30)):return false
	return true

func drive(dt,stick):
	var dir
	if v==-1:
		if hud.action=="jump" and jump==0:vertical=6.9
		vertical-=18*dt
		jump=maxf(0,jump+vertical*dt)
		if jump==0:vertical=0.
		dir=forward(yaw)*(-stick.y)+forward(yaw+PI/2)*stick.x
		speed=dir.length()* (8. if stick.length()>.81 and not Input.is_key_pressed(KEY_SHIFT) else 4.2)
		if dir.length()>.05:facing=lerp_angle(facing,atan2(dir.x,-dir.y),minf(1,dt*15))
		if shot>-.2 or hud.fire:facing=yaw
		dir=dir.normalized()
	else:
		var gas=-stick.y
		var top=SPEED[v]
		var accel=[12,10,19,8,14,6][v]
		if hud.fire:gas=1.
		if hud.brake:gas=-1.
		if gas*speed<0:accel*=2.6
		speed=move_toward(speed,top*gas*(.32 if gas<0 else 1.),(accel if abs(gas)>.05 else 5)*dt)
		var steering=[1.93,1.7,2.1,1.35,1.6,.79][v]
		facing+=stick.x*dt*steering*clampf(speed*.25,-1,1)
		dir=forward(facing)
		if auto_camera<0:yaw=lerp_angle(yaw,facing,minf(1,dt*4.8))
	var move=dir*dt*speed
	var prev=pos
	if legal(pos+Vector2(move.x,0)):pos.x+=move.x
	if legal(pos+Vector2(0,move.y)):pos.y+=move.y
	if prev.distance_to(pos)<move.length()*.6 and v>=0:speed*=.32
	if not online and pos.distance_to(goal())<(14 if v>=3 else 9):
		var m=mode()
		step[m]=(step[m]+1)%6
		if step[m]==0:laps[m]+=1
		earn(2000 if step[m]==0 else 500)
func earn(amount):
	cash+=amount
	note("+ %d E"%amount)
	if not test:reward.play()
	save_game()

func pose(body,angle,walk,aim=false):
	body.rotation.y=-angle
	for i in 4:
		var a=walk*(1 if i==0 or i==3 else -1)
		if aim and i==3:a=1.55
		body.get_child(i+1).rotation.x=a
func animate(dt):
	if v<0:
		player.position=ground(pos,.11+jump)
		driving_time+=dt*maxf(0,speed)*1.95
		pose(player,facing,sin(driving_time)*clampf(speed*.11,0,.79),shot>-.24)
	else:
		fleet[v].position=ground(pos,.08 if v<3 else -.28+sin(clock*2)*.08)
		fleet[v].rotation=Vector3(0,-facing,0)
		if v>=3:fleet[v].rotation.z=.024*sin(clock*1.7)
	if not test and v>=0 and not engine.playing:engine.play()
	if v<0 and engine.playing:engine.stop()
	engine.pitch_scale=.75+abs(speed)*.043
	wheel.rotate_x(.08*dt)
	wake.visible=v>=3 and speed>3.
	if wake.visible:
		wake.position=ground(pos,-.35)
		wake.rotation.y=-facing
		wake.scale=Vector3(1.35 if v==5 else 1.,1.,.6+speed*.034)
	sea.position=ground(pos,-.43)
	marker.position=ground(goal(),3.2+sin(clock*3)*.35)
	for i in 12:
		var p=Vector2(fposmod(i*64+clock*1.46,700)-350, -13-96*(i%3))
		walkers[i].position=ground(p,.11)
		pose(walkers[i],PI/2,.47*sin(6*clock+i))
		traffic[i].position=ground(Vector2(fposmod(i*89+464+clock*(8+i%4),900)-450,-4-96*(i%4)),.04)
		traffic[i].rotation.y=-PI/2
	for i in drones.size():
		if not online and hp_list[i]==0 and cooldown[i]<clock:hp_list[i]=3
		var d=drones[i]
		d.visible=hp_list[i]>0
		d.position.y=3.1+.44*sin(2*clock+i)
		d.rotation.y=clock*2
		if d.visible and v<0 and not online and pos.distance_to(TARGETS[i])<13 and hurt<=0:
			hurt=2
			hp-=10
			if hp<=0:
				pos=Vector2.ZERO
				hp=100
				note("Возвращение на набережную")
	var dist=4.4 if v<0 else (19. if v==5 else 9.5)
	var focus=ground(pos,1.62+jump if v<0 else (3.4 if v==5 else 1.65))
	var right=ground(forward(yaw+PI/2))
	var view=ground(forward(yaw))*cos(pitch)-Vector3.UP*sin(pitch)
	if v<0:focus+=right*.58
	var offset=-view*dist
	for i in range(1,13):
		var check=focus+offset*(float(i)/12)
		if abs(check.x-snappedf(check.x,96))>16.9 and abs(check.z-snappedf(check.z,96))>16.9 and check.z<0 and check.z>-768 and abs(check.x)<480:
			offset*=maxf(.08,float(i-1)/12)
			break
	cam.position=focus+offset
	cam.position.y=maxf(.55,cam.position.y)
	cam.look_at(focus+view*1.5)
	target=-1
	var best=.956
	if v<0:
		for i in drones.size():
			var diff=drones[i].position-cam.position
			var dotp=diff.normalized().dot(view)
			if drones[i].visible and pos.distance_to(TARGETS[i])<58 and dotp>best and clear_path(pos,TARGETS[i]):
				best=dotp
				target=i
func shoot():
	if v>=0 or shot>0:return
	shot=.24
	flash=.077
	if not test:sound.play()
	var start=player.position+Vector3.UP*1.4+ground(forward(yaw+PI/2))*.32+ground(forward(yaw))*.7
	var end=cam.position-cam.global_basis.z*65
	if target>=0:
		end=drones[target].position
		if online:
			send_state()
			send({"t":"hit","i":target})
		else:
			hp_list[target]-=1
			if hp_list[target]==0:
				cooldown[target]=clock+18.
				earn(700)
	beam.position=(start+end)/2
	beam.look_at(end)
	beam.scale=Vector3(.034,.034,start.distance_to(end))
	beam.show()

func join_game(url,user):
	if ws!=null:disconnect_game()
	if not url.begins_with("wss://") and not (test and url.begins_with("ws://127.0.0.1:")):
		note("Укажи защищённый адрес wss://")
		return
	save_game()
	addr=url
	nick=user.left(14)
	if not test:
		settings.set_value("user","host",url)
		settings.set_value("user","nick",nick)
		settings.save("user://options.cfg")
	ws=WebSocketPeer.new()
	connected_at=clock
	if ws.connect_to_url(url)!=OK:
		ws=null
		note("Не удалось открыть сервер")
		return
	my_id=""
	hud.panel("")
	note("Подключаемся…")
func disconnect_game():
	if ws:ws.close()
	ws=null
	online=false
	my_id=""
	for p in peers.values():p.node.queue_free()
	peers.clear()
	restore()
	note("Одиночная игра")
func send(d):
	if ws and ws.get_ready_state()==WebSocketPeer.STATE_OPEN:ws.send_text(JSON.stringify(d))
func send_state():
	send({"t":"move","x":pos.x,"z":pos.y,"a":yaw if v<0 else facing})
func network():
	ws.poll()
	var state=ws.get_ready_state()
	if state==WebSocketPeer.STATE_CLOSED or (not online and clock-connected_at>9.):
		disconnect_game()
		note("Сервер недоступен. Одиночная игра")
		return
	if state!=WebSocketPeer.STATE_OPEN:return
	if my_id=="":
		send({"t":"join","name":nick,"token":settings.get_value("tokens",addr.sha256_text(),"")})
		my_id="pending"
	while ws.get_available_packet_count()>0:
		var packet=JSON.parse_string(ws.get_packet().get_string_from_utf8())
		if not packet is Dictionary:continue
		match packet.get("t",""):
			"join","me":
				if packet.t=="join":
					my_id=packet.id
					online=true
					parked=-1
					v=-1
					if not test:
						settings.set_value("tokens",addr.sha256_text(),packet.token)
						settings.save("user://options.cfg")
					note("Вход в общий город")
					pos=Vector2(packet.x,packet.z)
					set_vehicle(-1)
					last_car=0
				elif packet.cash>cash:
					note("+ %d E"%(packet.cash-cash))
					if not test:reward.play()
				if packet.hp<hp:hurt=2
				if packet.hp==100 and hp==10:pos=Vector2(packet.x,packet.z)
				if v!=int(packet.v):
					pos=Vector2(packet.x,packet.z)
					if packet.v>=3 and v<3:facing=PI
					if v>=3 and packet.v<3:facing=0.
					set_vehicle(int(packet.v))
				for k in ["cash","hp"]:set(k,int(packet[k]))
				for k in ["step","own","laps"]:
					set(k,packet[k].map(func(n):return int(n)))
			"world":
				hp_list=packet.drones
				var ids=[]
				for p in packet.players:
					if p.id==my_id:continue
					ids.append(p.id)
					var to=Vector2(p.x,p.z)
					if not peers.has(p.id) or peers[p.id].v!=p.v:
						if peers.has(p.id):peers[p.id].node.queue_free()
						var other=art.person(1) if p.v<0 else art.vehicle(int(p.v))
						add_child(other)
						other.position=ground(to)
						var tag=Label3D.new()
						tag.text=p.name
						tag.billboard=BaseMaterial3D.BILLBOARD_ENABLED
						tag.position.y=4.8 if p.v==5 else 2.7
						tag.font_size=42
						tag.pixel_size=.012
						tag.visibility_range_end=75
						other.add_child(tag)
						peers[p.id]={"node":other,"v":p.v}
					peers[p.id].to=to
					peers[p.id].a=p.a
					peers[p.id].fire=p.fire
				for key in peers.keys():
					if not ids.has(key):
						peers[key].node.queue_free()
						peers.erase(key)
			"error":note(packet.msg)
			"correct":
				pos=Vector2(packet.x,packet.z)
				if v!=int(packet.v):set_vehicle(int(packet.v))
	if online and clock>=sent:
		send_state()
		sent=clock+.08

func _process(delta):
	var dt=minf(delta,.05)
	clock+=delta
	msg_time-=delta
	auto_camera-=dt
	hurt-=dt
	shot-=dt
	flash-=dt
	beam.visible=flash>0
	if ws:network()
	if (hud.page=="" or online) and (ws==null or online):
		if hud.page=="":drive(dt,hud.input_axis())
		animate(dt)
		if hud.page=="" and (hud.fire or Input.is_key_pressed(KEY_F)):shoot()
		for p in peers.values():
			var dest=ground(p.to,-.26 if p.v>=3 else .11)
			var walk=clampf(dest.distance_to(p.node.position)*1.6,0,.7)
			p.node.position=p.node.position.lerp(dest,minf(1,dt*11))
			p.node.rotation.y=lerp_angle(p.node.rotation.y,-p.a,minf(1,dt*11))
			if p.v<0:pose(p.node,p.a,sin(clock*10)*walk)
	save_time+=dt
	if save_time>3:
		save_game()
		save_time=0.
	hud.action=""
	hud.queue_redraw()
func self_test():
	drive(.05,Vector2.UP)
	assert(pos.x>0)
	ride(1)
	assert(v==1 and cash==1400)
	drive(.05,Vector2.UP)
	assert(speed>0)
	ride(-1)
	pos=Vector2(0,14)
	ride(3)
	assert(v==3 and pos.y>=26)
	drive(.05,Vector2.UP)
	assert(pos.y>31)
	ride(-1)
	assert(v==-1 and pos.y==14)
	pos=Vector2.ZERO
	yaw=1.38
	pitch=.02
	for i in 3:
		shot=0.
		animate(.016)
		assert(target==0)
		shoot()
	assert(cash==2100 and hp_list[0]==0)
	print("CITY_TEST_OK")
	get_tree().quit()
func network_test():
	join_game("ws://127.0.0.1:31415/city","Pilot")
	await get_tree().create_timer(1.).timeout
	assert(online)
	ride(1)
	await get_tree().create_timer(.6).timeout
	assert(v==1 and cash==1400)
	print("CITY_NET_OK ",peers.size())
	disconnect_game()
	get_tree().quit()
func capture():
	for k in ["street","shop","sea"]:
		if k=="shop":hud.panel("shop")
		if k=="sea":
			hud.panel("")
			pos=Vector2(-56,75)
			facing=.7
			set_vehicle(5)
		for j in 4:await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("res://../../"+k+".png")
	get_tree().quit()
