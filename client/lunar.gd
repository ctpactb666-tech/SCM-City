extends RefCounted
# Inertial reference in compressed metres. The render origin follows the ship.
const MOON=Vector3(0,0,-16400)
const MARS=Vector3(18700,990,-29500)
const RED=1490.
const names=["Земля","Луна","Марс"]
var body=0
var destination=1
var ares
var maps=[]
var time_warp=1.
var offset=0.
var spin=0.
var solar=SUN.normalized()
var sidereal=0.
func center_of(i):
	return [Vector3.ZERO,MOON,MARS][i]
func radius_of(i):
	return [ER,MR,RED][i]
func clock_tick(dt):
	# UTC rotation rates with an artistic starting phase. World positions
	# use a compressed Earth/Moon co-rotating frame, not an ephemeris.
	offset+=dt*(time_warp-1.)
	var s=Time.get_unix_time_from_system()-1798848000.+offset
	var month=TAU*s/(27.32166*86400.)
	sidereal=wrapf(month,-PI,PI)
	f.angle=wrapf(TAU*s/86164.1-month,-PI,PI)
	solar=SUN.normalized().rotated(Vector3(0,.84,-.54).normalized(),TAU*s/(29.53059*86400.))
	var next=wrapf(TAU*s/88642.7-month,-PI,PI)
	if body==2 and not transfer:
		var turn=next-spin
		frame=frame.rotated(Vector3.UP,turn)
		pos=MARS+(pos-MARS).rotated(Vector3.UP,turn)
		if is_instance_valid(rocks):rocks.rotate_y(turn)
	spin=next
	f.sky.material_override.set_shader_parameter("sidereal",sidereal)
	f.sky.material_override.set_shader_parameter("solar",solar)
	globe.material_override.set_shader_parameter("sunlight",solar)
	ares.material_override.set_shader_parameter("sunlight",solar)
	ares.material_override.set_shader_parameter("spin",spin)
	g.art.sun.look_at(g.art.sun.global_position-solar,Vector3.UP)
const HOME=Vector3(0,3760,0)
const ER=2960.
const MR=1090.
const SUN=Vector3(-.72,.59,.56)
const CLEARANCE=2.42
const ROWS=128
const COLS=176
var f
var p
var g
var active=false
var moon=false
var landed=false
var outside=false
var transfer=false
var boost=false
var drive=false
var inertial=false
var pos=HOME
var frame=Basis.IDENTITY
var globe
var rocks
var topo:PackedByteArray
var height=0.
var vs=0.
var speed=0.
var course=0.
var steer=0.
var bank=0.
var pitch=0.
var path:Curve3D
var travelled=0.
var remaining=0.
var origin_up=Vector3.UP
var arrival=Basis.IDENTITY
var route_speed=0.
var gain=0.
var walk=Vector2.ZERO
var hop=0.
var jump=0.
var lateral=0.
var pad_bank=0.
var pad_pitch=0.
var lift=0.
var save_sun
var hint=""
func _init(flight):
	f=flight
	p=f.pilot
	g=f.g
func build():
	if globe:return
	topo=FileAccess.get_file_as_bytes("res://models/selen.scmr")
	assert(topo.size()==1024*512*3)
	var height_map=Image.create_from_data(1024,512,false,Image.FORMAT_RGB8,topo)
	var data=[]
	data.resize(Mesh.ARRAY_MAX)
	var vertices=PackedVector3Array()
	var faces=PackedInt32Array()
	# Dense contact patch at the near pole. Texture coordinates are in the
	# planet frame so rotating the tessellation never moves a crater.
	for i in ROWS+1:
		var theta=PI*pow(float(i)/ROWS,2.16)
		for j in COLS:
			var a=TAU*j/COLS
			vertices.append(Vector3(sin(theta)*cos(a),cos(theta),sin(theta)*sin(a)))
			if i==ROWS:continue
			var k=i*COLS+j
			var n=i*COLS+(j+1)%COLS
			faces.append_array(PackedInt32Array([k,n,n+COLS,k,n+COLS,k+COLS]))
	data[Mesh.ARRAY_VERTEX]=vertices
	data[Mesh.ARRAY_INDEX]=faces
	globe=MeshInstance3D.new()
	globe.name="Luna"
	globe.mesh=ArrayMesh.new()
	globe.mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,data)
	globe.custom_aabb=AABB(-Vector3.ONE*1150.,Vector3.ONE*2300.)
	globe.layers=f.SPACE_LAYER
	globe.cast_shadow=0
	var mat=ShaderMaterial.new()
	mat.shader=preload("res://regolith.gdshader")
	mat.set_shader_parameter("topo",ImageTexture.create_from_image(height_map))
	mat.set_shader_parameter("radius",MR)
	mat.set_shader_parameter("sunlight",SUN.normalized())
	globe.material_override=mat
	g.add_child(globe)
	ares=globe.duplicate()
	ares.name="Ares"
	g.add_child(ares)
	maps=[topo,FileAccess.get_file_as_bytes("res://models/ares.scmr")]
	var mars=mat.duplicate()
	var red_map=Image.create_from_data(1024,512,false,Image.FORMAT_RGB8,maps[1])
	mars.set_shader_parameter("topo",ImageTexture.create_from_image(red_map))
	mars.set_shader_parameter("radius",RED)
	mars.set_shader_parameter("red_world",true)
	ares.material_override=mars
	ares.custom_aabb=AABB(-Vector3.ONE*1550.,Vector3.ONE*3100.)
func pixel(i,j):
	return float(topo[3*(posmod(i,1024)+clampi(j,0,511)*1024)])
func soil(d):
	if body==2:d=d.rotated(Vector3.UP,-spin)
	var x=(.5+atan2(d.x,d.z)/TAU)*1024.-.5
	var y=clampf((.5-asin(clampf(d.y,-1.,1.))/PI)*512.-.5,0.,511.)
	var i=floori(x)
	var j=floori(y)
	return (lerpf(lerpf(pixel(i,j),pixel(i+1,j),x-i),lerpf(pixel(i,j+1),pixel(i+1,j+1),x-i),y-j)-128.)*.125
func start():
	build()
	lateral=0.
	lift=0.
	pad_bank=0.
	pad_pitch=0.
	save_sun=g.art.sun.basis
	g.art.sun.look_at(g.art.sun.global_position-SUN,Vector3.UP)
	globe.show()
	ares.show()
	body=0
	topo=maps[0]
	active=true
	moon=false
	transfer=false
	outside=false
	landed=false
	boost=false
	inertial=false
	drive=false
	gain=0.
	pos=HOME
	vs=0.
	speed=0.
	steer=0.
	bank=0.
	pitch=0.
	course=0.
	frame=Basis.IDENTITY
	height=HOME.length()-ER-CLEARANCE
	f.ship.port.hide()
	f.body.station.hide()
	f.ship.suit.hide()
	f.ship.heat(0.)
	f.chart=false
	p.opening=0.
	p.sealed=true
	p.heading=0.
	g.yaw=0.
	g.pitch=.24
	g.cam.cull_mask=f.SPACE_LAYER
	g.cam.far=55000.
	f.stick=Vector2.ZERO
	g.hud.panel("")
	var sky=f.sky.material_override
	f.sky.show()
	sky.set_shader_parameter("deep_space",true)
	sky.set_shader_parameter("axis",0.)
	sky.set_shader_parameter("transit",0.)
	sky.set_shader_parameter("opacity",1.)
	sky.set_shader_parameter("overcast",0.)
	sky.set_shader_parameter("solar",SUN.normalized())
	tick(0.)
func clear():
	active=false
	transfer=false
	outside=false
	landed=false
	globe.hide()
	ares.hide()
	time_warp=1.
	offset=0.
	if is_instance_valid(rocks):rocks.hide()
	g.art.sun.basis=save_sun
	f.ship.suit.hide()
	f.ship.suit.rotation=Vector3.ZERO
	g.cam.near=.08
	g.cam.fov=64.
	g.cam.far=850.
	f.sky.material_override.set_shader_parameter("deep_space",false)
	f.sky.material_override.set_shader_parameter("axis",p.sky_axis)
func port():
	clear()
	p.reset_bay()
	p.returning=false
	p.descending=false
	p.landing=false
	p.docked=false
	p.height=46.
	p.approach_time=1.86
	p.heading=f.bearing
	p.point=-g.forward(f.bearing)*306.
	p.planar=Vector2.ZERO
	p.forward_mode=true
	p.cruise=false
	p.precision=false
	p.vs=0.
	p.bank=0.
	p.nose=0.
	p.travel=0.
	p.roll_input=0.
	f.speed=0.
	f.airlock=false
	g.yaw=f.bearing
	g.pitch=.24
	g.auto_camera=0.
	f.stick=Vector2.ZERO
	g.hud.panel("")
	f.space(true)
	p.tick(0.)
func command(key):
	if key=="skytime":
		time_warp=3600. if time_warp==1. else (86400. if time_warp==3600. else 1.)
		if time_warp==1.:offset=0.
		return
	if outside:
		if key in ["open","hop"] and jump==0. and hop==0.:hop=3.22
		if key=="reenter" and ramp_distance()<3.35 and jump<.35:
			outside=false
			p.stand(true)
			f.local=Vector3(0,-2.36,11.11)
			g.yaw=0.
			g.pitch=.095
		return
	if key=="view" or key=="helm":
		p.camera=(p.camera+1)%4 if key=="view" else (0 if p.camera==2 else 2)
		g.auto_camera=0.
		g.pitch=.24
		g.yaw=0.
	elif key=="stand" and (landed or transfer or height>10.):
		p.stand(landed)
		if not transfer:
			drive=false
			lateral=0.
			vs=0.
			speed=0.
	elif key=="assist":drive=not drive
	elif key=="inertia":inertial=not inertial
	elif key=="boost":boost=not boost
	elif key in ["transfer","to0","to1","to2"] and not transfer and not landed and height>20.:
		destination=(0 if moon else 1) if key=="transfer" else int(key.right(1))
		if destination!=body:route()
	elif key=="station" and not transfer and not moon:port()
func route():
	# Round the departure limb first if the destination is below the horizon.
	# Cubic handles keep the pilot moving smoothly through the turning points.
	globe.material_override.set_shader_parameter("altitude",1000.)
	ares.material_override.set_shader_parameter("altitude",1000.)
	var center=center_of(body)
	var axis=(pos-center).normalized()
	var goal=(center_of(destination)-center).normalized()
	var normal=axis.cross(goal)
	if normal.length()<.001:normal=frame.x
	normal=normal.normalized()
	var r=maxf(pos.distance_to(center),(radius_of(body)+173. if moon else ER+680.))
	var angle=maxf(0.,axis.angle_to(goal)-1.20)
	var pts=[pos]
	if absf(r-pos.distance_to(center))>36.:pts.append(center+axis*r)
	var count=ceili(angle/.38)
	for i in count:
		pts.append(center+axis.rotated(normal,angle*(i+1)/count)*r)
	origin_up=frame.y
	var dest=Vector3(0,.91,.416).normalized() if destination==1 else Vector3.UP
	if destination==2:dest=Vector3(-.31,.86,.46).normalized()
	var end=center_of(destination)+dest*(radius_of(destination)+168.) if destination!=0 else HOME
	var z=(-goal).slide(dest).normalized()
	arrival=Basis.looking_at(-z,dest)
	pts.append(end+z*(1090. if destination!=0 else 2160.)+dest*149.)
	pts.append(end)
	path=Curve3D.new()
	path.bake_interval=6.
	for i in pts.size():
		var a=pts[maxi(0,i-1)]
		var b=pts[mini(pts.size()-1,i+1)]
		var tangent=(b-a).normalized()
		var handle=minf(pts[i].distance_to(a),pts[i].distance_to(b))*.31
		path.add_point(pts[i],-tangent*handle,tangent*handle)
	travelled=0.
	remaining=path.get_baked_length()
	route_speed=0.
	lateral=0.
	transfer=true
	drive=true
	boost=false
	g.hud.panel("")
	f.stick=Vector2.ZERO
	g.fx.hit("gear",.44,1.14,"Flight")
func fly_route(dt,throttle,brake):
	var top=1230. if boost else 498.
	var limit=sqrt(2.*126.*remaining)
	var target=top*maxf(0.,throttle)
	if inertial and absf(throttle)<.03:target=route_speed
	if brake:target=0.
	route_speed=move_toward(route_speed,minf(limit,target),dt*(416. if brake else (153. if route_speed>limit else 138.)))
	gain=clampf((target-route_speed)/top+.11*route_speed/top,0.,1.)
	if route_speed>.0:
		travelled=minf(path.get_baked_length(),travelled+route_speed*dt)
	remaining=maxf(0.,path.get_baked_length()-travelled)
	var u=travelled/path.get_baked_length()
	var prev=pos
	pos=path.sample_baked(travelled,true)
	var ahead=path.sample_baked(minf(travelled+72.,path.get_baked_length()),true)-pos
	var top_dir=origin_up.slerp(arrival.y,smoothstep(.02,.84,u))
	if origin_up.dot(arrival.y)<-.98:top_dir=origin_up.rotated(frame.x,PI*smoothstep(0.,1.,u))
	var look=arrival
	if ahead.length()>.05 and absf(top_dir.dot(ahead.normalized()))<.989:look=Basis.looking_at(ahead.normalized(),top_dir)
	frame=frame.slerp(look.slerp(arrival,1.-smoothstep(4.,1360.,remaining)),1.-exp(-dt*3.1)).orthonormalized()
	speed=route_speed
	var near=body if pos.distance_to(center_of(body))-radius_of(body)<pos.distance_to(center_of(destination))-radius_of(destination) else destination
	var center=center_of(near)
	var axis=(pos-center).normalized()
	height=pos.distance_to(center)-CLEARANCE-radius_of(near)
	vs=axis.dot(pos-prev)/maxf(dt,.001)
	bank=lerpf(bank,0.,1.-exp(-dt*5.))
	pitch=0.
	hint="Переход  ·  %.1f км   /   %s"%[remaining*.001,names[destination]]
	if remaining<=.01:
		transfer=false
		body=destination
		moon=body>0
		topo=maps[maxi(0,body-1)]
		drive=false
		boost=false
		speed=0.
		vs=0.
		steer=0.
		course=PI if not moon else 0.
		frame=arrival
		g.fx.hit("servo",.43,.93,"Flight")
func orbit(dt,throttle,vertical,brake):
	var stick=Vector2.ZERO if p.aboard else f.stick
	if landed:
		if vertical<=0. or p.opening>.001:
			hint="Посадка выполнена  ·  Можно встать"
			return
		landed=false
		if is_instance_valid(rocks):rocks.hide()
	steer=lerpf(steer,stick.x,1.-exp(-dt*5.2))
	var turn=steer*dt*(1.05 if height<53. else .798)
	# In free drift, yaw changes the attitude but not velocity. Thrusters
	# increment the velocity vector in the rotated body frame.
	var motion=Vector2(lateral,-speed).rotated(-turn)
	lateral=motion.x
	speed=-motion.y
	frame=frame.rotated(frame.y,-turn)
	course+=turn
	var max_speed=lerpf(2.,365. if boost else 142.,smoothstep(.0,160.,height)) if moon else (526. if boost else 238.)
	var accel=clampf(4.+height*.46,4.,77. if boost else 43.)
	var aim=throttle*max_speed
	if inertial and not brake:
		motion.y-=throttle*dt*accel
		motion=motion.limit_length(max_speed)
		speed=-motion.y
		lateral=motion.x
	else:
		if brake:aim=0.
		speed=move_toward(speed,aim,dt*accel*(3.25 if brake else 1.))
		lateral=move_toward(lateral,0.,dt*accel*4.)
	var velocity=frame.x*lateral-frame.z*speed
	var ground_speed=velocity.length()
	var max_rise=minf(85.,2.6+height*.48)
	var command=vertical*max_rise
	if vertical<0.:command=maxf(command,-1.02-height*.35)
	if inertial and absf(vertical)<.04:command=clampf(vs,-1.02-height*.35,max_rise)
	if brake or p.aboard:command=0.
	vs=move_toward(vs,command,dt*(14.+max_rise*.87))
	var center=center_of(body)
	var radius=pos.distance_to(center)
	if ground_speed>.0001:
		frame=frame.rotated(frame.y.cross(velocity).normalized(),ground_speed*dt/radius).orthonormalized()
	var surface=radius_of(body)+soil(frame.y) if moon else ER
	var floor_m=0. if moon and ground_speed<1.32 else (minf(108.,ground_speed*.21+2.) if moon else 288.)
	height=clampf(radius+vs*dt-CLEARANCE-surface,floor_m,1280. if moon else 2800.)
	if height<=floor_m:vs=maxf(0.,vs)
	if height>=(1280. if moon else 2800.):vs=minf(0.,vs)
	pos=center+frame.y*(surface+CLEARANCE+height)
	gain=clampf(maxf(0.,aim-speed)*.018+absf(throttle)*.28,0.,1.)
	bank=lerpf(bank,-steer*.32*smoothstep(1.,16.,height),1.-exp(-dt*4.))
	pitch=lerpf(pitch,clampf(vs*.007,-.297,.41)*smoothstep(.5,11.,height),1.-exp(-dt*4.))
	hint="Стик — курс и тяга  ·  Вверх / вниз — высота"
	if moon:
		hint="Снизьте скорость и удерживайте «Вниз»" if height<28. else names[body]+"   /   Выберите место посадки"
		if height<14.:fit_legs()
		else:
			pad_pitch=0.
			pad_bank=0.
			lift=0.
		if height<=.023 and ground_speed<1.32 and not p.aboard:
			landed=true
			lateral=0.
			drive=false
			boost=false
			vs=0.
			speed=0.
			bank=0.
			pitch=0.
			height=0.
			gain=0.
			f.ship.ground()
			g.fx.hit("rubber",.56,.86,"Flight")
			scatter()
func tick(dt):
	clock_tick(dt)
	var held=g.hud.bindings.values()
	var vertical=float("up" in held or Input.is_key_pressed(KEY_E))-float("down" in held or Input.is_key_pressed(KEY_Q))
	var brake="stopjet" in held or Input.is_key_pressed(KEY_SPACE)
	var throttle=-f.stick.y
	if p.aboard or outside:
		vertical=0.
		throttle=0.
		brake=false
	if throttle<-.14 or brake:drive=false
	if drive:throttle=1.
	if throttle<-.14 and transfer:brake=true
	if brake:vertical=0.
	p.opening=move_toward(p.opening,1. if landed and (outside or p.aboard and not p.sealed) else 0.,dt*.71)
	if transfer:fly_route(dt,throttle,brake)
	else:orbit(dt,throttle,vertical,brake)
	
	f.speed=Vector2(speed,lateral).length()
	f.altitude=height
	var mat=f.sky.material_override
	mat.set_shader_parameter("phase_time",p.elapsed)
	mat.set_shader_parameter("angle",f.angle)
	mat.set_shader_parameter("earth_dir",-pos.normalized())
	mat.set_shader_parameter("earth_radius",ER/pos.length())
	mat.set_shader_parameter("horizon",.46)
	mat.set_shader_parameter("dust",1.-smoothstep(0.,300.,pos.distance_to(MARS)-RED))
	f.sky.position=f.ORBIT
	var normal=(pos-MOON).normalized()
	globe.position=f.ORBIT+MOON-pos
	globe.basis=Basis.looking_at(Vector3.FORWARD if absf(normal.z)<.981 else Vector3.UP,normal)
	var red_normal=(pos-MARS).normalized()
	ares.position=f.ORBIT+MARS-pos
	ares.basis=Basis.looking_at(Vector3.FORWARD if absf(red_normal.z)<.981 else Vector3.UP,red_normal)
	f.jet.position=f.ORBIT+frame.y*lift
	f.jet.basis=frame*Basis(Vector3.RIGHT,pitch+pad_pitch)*Basis(Vector3.BACK,bank+pad_bank)
	var skin=ares.material_override if body==2 else globe.material_override
	if moon:
		skin.set_shader_parameter("vehicle",(pos-center_of(body)).rotated(Vector3.UP,-spin if body==2 else 0.))
		skin.set_shader_parameter("altitude",height)
		skin.set_shader_parameter("astronaut",(pos-center_of(body)+frame*Vector3(walk.x,0,walk.y)).rotated(Vector3.UP,-spin if body==2 else 0.))
		skin.set_shader_parameter("eva",outside)
	f.ship.frame(p.elapsed,gain,p.opening)
	f.ship.actuate(dt,height,bank,pitch,maxf(0.,vertical)*.79,steer)
	if outside:
		walk_tick(dt)
	elif p.aboard:
		p.walk_bay(dt,f.ship.suit)
	else:
		f.ship.bridge.update(dt,false,true)
		camera(dt)
func camera(dt):
	var c=g.cam
	c.fov=64.
	g.auto_camera-=dt
	f.ship.glass.visible=p.camera!=2
	if p.camera==2:
		p.flightdeck(dt)
		return
	if g.auto_camera<=0.:
		g.yaw=lerp_angle(g.yaw,0.,1.-exp(-dt*4.))
		g.pitch=lerpf(g.pitch,.24,1.-exp(-dt*4.))
	var side=g.yaw+(.98 if p.camera==1 else 0.)
	var rel=Vector3(-sin(side),0,cos(side))
	var lift=clampf(g.pitch*34.,2.7 if height<19. else -14.,32.)
	if p.camera==3:
		c.position=f.ORBIT+frame.y*43.
		c.look_at(f.ORBIT,-frame.z)
		return
	c.position=f.ORBIT+frame*(rel*(31.+minf(12.,absf(speed)*.012))+Vector3.UP*lift)
	c.look_at(f.ORBIT+frame.y*(1. if height<19. else 2.8),frame.y)

func fit_legs():
	var front=frame.y.dot(surface_offset(0.,-8.2))+CLEARANCE+height
	var left=frame.y.dot(surface_offset(-2.7,3.4))+CLEARANCE+height
	var right=frame.y.dot(surface_offset(2.7,3.4))+CLEARANCE+height
	var rear=.5*(left+right)
	var roll=atan((right-left)/5.4)
	var tilt=atan((front-rear)/11.6)
	var k=1.-smoothstep(.0,13.8,height)
	pad_pitch=clampf(tilt,-.227,.227)*k
	pad_bank=clampf(roll,-.227,.227)*k
	lift=clampf((rear+.293*(front-rear))*k,-1.7,1.7)
	if maxf(absf(tilt),absf(roll))>.225:
		height=maxf(3.1,height)
		vs=maxf(0.,vs)
		hint="Склон • сместись на ровное место"
		pos=center_of(body)+frame.y*(radius_of(body)+soil(frame.y)+CLEARANCE+height)
func surface_offset(x,z):
	var local=frame*Vector3(x,0,z)
	var dir=(pos-center_of(body)+local).normalized()
	return dir*(radius_of(body)+soil(dir)+.043)+center_of(body)-pos
func scatter():
	if is_instance_valid(rocks):rocks.queue_free()
	var rand=RandomNumberGenerator.new()
	rand.seed=hash(Vector3i(pos))
	var col=Color("a95738") if body==2 else Color("767577")
	for k in 328:
		var az=rand.randf()*TAU
		var distance=rand.randf_range(12.8,94.)
		var d=Vector2(cos(az),sin(az))*distance
		var r=rand.randf_range(.046,.86)*minf(distance/48.,1.)
		g.art.blob(surface_offset(d.x,d.y),Vector3(r,r*rand.randf_range(.38,.93),r*1.41),col.darkened(rand.randf()*.46),6)
	rocks=g.art.part(g,f.ORBIT)
	rocks.name="Ejecta"
	rocks.layers=f.SPACE_LAYER
func ramp_distance():
	return walk.distance_to(Vector2(0,11.4))
func eva():
	p.aboard=false
	outside=true
	jump=0.
	hop=0.
	walk=Vector2(0,14.18)
	f.stick=Vector2.ZERO
	g.yaw=PI
	g.pitch=-.073
	f.ship.suit.show()
	g.hud.panel("")
func walk_tick(dt):
	var d=g.forward(g.yaw)*(-f.stick.y)+g.forward(g.yaw+PI/2)*f.stick.x
	var next=(walk+d*dt*(3.74 if jump>0. else 2.71)).limit_length(159.)
	if absf(next.x)<2.57 and next.y<10.72 and next.y> -12.:next=walk
	if absf(next.x)<9.91 and next.y<8.76 and next.y> -3.:next=walk
	walk=next
	hop-=dt*(3.71 if body==2 else 1.62)
	jump=maxf(0.,jump+hop*dt)
	if jump==0.:hop=0.
	var at=surface_offset(walk.x,walk.y)
	var normal=(pos-center_of(body)+at).normalized()
	var facing=atan2(d.x,-d.y) if d.length()>.12 else g.yaw
	var actor=f.ship.suit
	actor.position=f.ORBIT+at+normal*jump
	actor.basis=Basis.IDENTITY
	g.pose(actor,facing,d.length()*(.71 if jump>0. else 1.81),false,dt)
	var align=Basis.looking_at((-frame.z).slide(normal).normalized(),normal)
	actor.basis=align*actor.basis
	var c=g.cam
	c.fov=71.
	var target=actor.position+normal*1.36
	var gaze=align*(g.ground(g.forward(g.yaw))*cos(g.pitch)-Vector3.UP*sin(g.pitch))
	c.position=target-gaze*4.55+normal*.38
	var radial=(pos-center_of(body)+c.position-f.ORBIT).normalized()
	var clip=radius_of(body)+soil(radial)+.54
	var rise=maxf(0.,clip-(pos-center_of(body)+c.position-f.ORBIT).length())
	c.position+=normal*rise
	# Sweep from the astronaut to the eye against the stern, hull and wings.
	var to_eye=frame.inverse()*(c.position-f.ORBIT)
	var obstruction=false
	for i in range(1,9):
		var q=Vector3(walk.x,0,walk.y).lerp(to_eye,i*.125)
		if absf(q.x)<4.57 and q.z<10.27 and q.z> -12. or absf(q.x)<10.3 and q.z<7.8 and q.z> -2.7:
			obstruction=true
			break
	if obstruction and walk.y>12.1 and to_eye.z<10.39:
		c.position+=frame.z*(10.39-to_eye.z)
		obstruction=false
	if g.pitch<-.34 or obstruction:
		actor.hide()
		c.position=target+normal*.304
		c.look_at(c.position+gaze,normal)
	else:
		actor.show()
		c.look_at(target+gaze*1.98,normal)
func hud(h):
	var w=h.size.x
	var y=h.size.y
	var name=names[body]
	if outside or landed or not transfer:
		var mode="Небо  1:1" if time_warp==1. else ("1 ч / с" if time_warp==3600. else "1 день / с")
		h.button("skytime",w-211,105,187,57,mode,h.INK,h.MINT,18)
	if outside:
		var relative=pos-center_of(body)
		var options=[[-pos,"Земля"],[solar,"Солнце"],[MOON-pos,"Луна"],[MARS-pos,"Марс"]]
		for item in options:
			var dir=item[0].normalized()
			if dir.dot(relative.normalized())<.015:continue
			var to=g.cam.position+dir*500.
			if g.cam.is_position_behind(to):continue
			var dot2=g.cam.unproject_position(to)
			if not Rect2(85,89,w-170,y-170).has_point(dot2):continue
			h.label(dot2.x-66,dot2.y-42,item[1],16,h.ICE,132)
		p.stick(h)
		h.rect(22,22,360,104,h.INK)
		h.label(43,60,name+"    /    Выход",22,h.MINT)
		h.label(43,102,"До трапа  %.1f м   ·   %.2f м/с²"%[ramp_distance(),3.71 if body==2 else 1.62],19)
		if ramp_distance()<3.35:h.button("reenter",w-271,y-193,245,66,"На трап",h.MINT,h.INK)
		h.button("hop",w-271,y-111,245,82,"Прыжок")
		return
	h.button("view",w-317,24,141,62,"Камера")
	h.button("helm",w-477,24,144,62,"Снаружи" if p.camera==2 else "Кабина",h.INK,h.MINT)
	h.rect(22,20,386,107,h.INK)
	h.label(41,58,("Переход   /   "+names[destination]) if transfer else name+("   /   На грунте" if landed else "   /   Орбита"),22,h.MINT)
	h.label(41,99,"%.0f м/с   ·   %.1f м   ·   %+.1f м/с"%[f.speed,height,vs],18)
	h.rect(w*.5-217,122,434,45,h.INK)
	h.label(w*.5-217,151,hint,17,h.WARM,434)
	if p.camera==2:
		p.console(h,f.speed,height,vs)
		h.ring(h.size*.5,8,h.MINT)
		for s in [-1,1]:
			var right=Vector2.RIGHT.rotated(-bank)*s
			h.draw_line(h.size*.5+right*16,h.size*.5+right*74,h.MINT,2.)
	if not transfer and not landed and height>20.:
		var row=0
		for i in 3:
			if i==body:continue
			h.button("to"+str(i),22,145+row*71,211,60,["К Земле","К Луне","К Марсу"][i],h.WARM if row==0 else h.INK,h.INK if row==0 else h.ICE)
			row+=1
		if body==0:h.button("station",22,287,211,60,"К станции")
	if landed or transfer or height>10.:
		h.button("stand",22,358 if not landed and not transfer else 148,211,60,"Встать",h.MINT,h.INK)
	if not landed:
		if not transfer:p.stick(h)
		h.button("stopjet",w-312,y-354,136,64,"Тормоз",Color("903d37e3"),h.ICE)
		h.button("assist",w-162,y-354,137,64,"Снять ход" if drive else "Дать ход",h.MINT if drive else h.INK,h.INK if drive else h.ICE,19)
		h.button("inertia",w-312,y-276,136,64,"Инерция" if inertial else "Стаб.",h.INK,h.WARM if inertial else h.MINT,18)
		h.button("boost",w-162,y-276,137,64,"Форсаж",h.WARM if boost else h.INK,h.INK if boost else h.WARM,19)
	if not transfer:
		if not landed:h.button("down",w-312,y-192,136,156,"Вниз")
		h.button("up",w-162,y-192,137,156,"Взлёт" if landed else "Вверх",h.MINT,h.INK,22)
	else:
		var progress=travelled/path.get_baked_length()
		h.rect(w*.5-185,181,370,9,h.INK)
		h.draw_rect(Rect2(w*.5-185,181,370*progress,9),h.MINT)

