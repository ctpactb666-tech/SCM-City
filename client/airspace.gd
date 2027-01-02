extends RefCounted
# Flight altitude is absolute. Never lift aircraft by the ground delta at a block boundary.
var g
var towers={}
var urban
const RAMPS=[Vector2(102,-778),Vector2(-197,-778)]
var airborne=false
var launch_y=0.
var previous=Vector2.INF
var vertical=0.
var in_air=0.
func _init(game):
	g=game
	urban=g.art.urban
	for lot in urban.lots:
		add(lot[0],lot[1],lot[2],surface(lot[0])+lot[4]+3.)
	for item in g.cape.houses:add(item[0],item[1],0.,item[2])
	for i in 22:
		var p=g.room_center(i)
		add(p,Vector2(g.WIDTH[i]*2+4.,20.),0.,surface(p)+(38. if i==0 else 13.))
	for p in g.SERVICES:add(p,Vector2(31,26),0.,16.)
	for x in [570,619,668]:add(Vector2(x,313),Vector2(44,40),0.,19.)
	add(Vector2(119,45),Vector2(28,28),0.,52.)
	for start in RAMPS:ramp(start)
func add(p,size,az,top):
	urban.index_at(towers,p,[p,size*.5,az,top])
func surface(p):
	if g.Cape.local(p):return maxf(-.43,g.Cape.floor_at(p))
	return g.ground(p).y+g.art.road_height(p)
func obstacle(p,r):
	var h=surface(p)
	var key=urban.key(p)
	for lot in towers.get(key,[]):
		var q=(p-lot[0]).rotated(lot[2]).abs()-lot[1]
		if maxf(q.x,q.y)<r:h=maxf(h,lot[3])
	for tree in urban.cells.get(key,[]):
		if tree[1]<1.1 and tree[0].distance_squared_to(p)<pow(r+1.6,2.):h=maxf(h,surface(tree[0])+12.)
	if p.distance_squared_to(g.flight.hangar)<pow(15.+r,2.):h=maxf(h,surface(g.flight.hangar)+8.)
	if p.x< -479. or p.x>1919. or p.y< -766.:
		var cell=Vector2i((p/8.).round())
		for x in [-1,0,1]:
			for z in [-1,0,1]:h=maxf(h,g.art.backdrop.get(cell+Vector2i(x,z),-10.))
	return h
func landing(p,r=4.):
	var h=surface(p)
	if not g.legal(p) or obstacle(p,r)>h+.6 or g.Cape.local(p) and p.y>13.:return false
	for offset in [Vector2.LEFT,Vector2.RIGHT,Vector2.UP,Vector2.DOWN]:
		var q=p+offset*r
		if not g.legal(q) or absf(surface(q)-h)>.53:return false
	return true
func bound(p):
	return p.x>=-1270. and p.x<2320. and p.y> -2170. and p.y<1170.
# Fit the same three points when driving the rotorcraft and when parking it.
func undercarriage(p,az):
	var forward=g.forward(az)
	var side=forward.orthogonal()
	var front=surface(p+forward*3.65)
	var left=surface(p-forward*.91-side*1.55)
	var right=surface(p-forward*.91+side*1.55)
	var rear=(left+right)*.5
	var slope=clampf((front-rear)/4.56,-.16,.16)
	return Vector3(atan(slope),maxf(0.,rear+.91*slope-surface(p)),atan(clampf((right-left)/3.1,-.16,.16)))
func rotor(d,dt,p):
	var h=surface(p)
	var bottom=obstacle(p,7.)
	var moving=absf(g.speed)>3.4
	var clearance=bottom+(.0 if not moving and d.height-h<5. and landing(p) else 2.6)
	var next_y=minf(620.,d.height+d.climb*dt)
	if not bound(p) or bottom>maxf(next_y,d.height)+.025 or (moving and d.height-h<1.6):
		if d.timeout<.1:d.notice("Препятствие впереди  ·  Набери высоту")
		g.speed=0.
		p=g.pos
		h=surface(p)
		clearance=obstacle(p,7.)+(.0 if landing(p) else 2.6)
	if next_y<=clearance and d.climb<0.:
		d.climb=0.
		if clearance>h+.2 and d.timeout<.1:d.notice("Для посадки нужна ровная свободная площадка")
	d.height=maxf(h,maxf(minf(clearance,d.height),next_y))
	d.altitude=maxf(0.,d.height-h)
	g.pos=p
func reset():
	airborne=false
	previous=Vector2.INF
	vertical=0.
	in_air=0.
func ramp(start):
	var a=g.art
	var v=g.ground(start,.08)
	var end=g.ground(start+Vector2.UP*12,2.34)
	var side=Vector3.RIGHT*3.68
	var normal=Vector3.RIGHT.cross(end-v).normalized()
	a.quad(v-side,v+side,end+side,end-side,Color("4b5160"),normal)
	for sign_x in [-1,1]:
		var off=side*sign_x
		a.quad(v+off,end+off,end+off-Vector3.UP*2.7,v+off-Vector3.UP*.38,Color("263344"),Vector3.RIGHT*sign_x)
		for j in 12:a.link(v.lerp(end,j/12.)+off,v.lerp(end,(j+1)/12.)+off,.087,Color("ffb735") if j%2==0 else Color("313135"),6)
		for j in 3:
			var point=v.lerp(end,.32+.24*j)+Vector3.UP*.026
			var foot=point+Vector3.RIGHT*sign_x*2.86-(end-v)*.11
			a.quad(point,point+(end-v)*.04,foot+(end-v)*.04,foot,Color("ffd67e"),normal)
	a.quad(end-side,end+side,end+side-Vector3.UP*2.7,end-side-Vector3.UP*2.7,Color("333a43"),Vector3.FORWARD)
	a.part(g).visibility_range_end=520.
func jump(node,dt):
	var p=g.pos
	if previous!=Vector2.INF and previous.distance_squared_to(p)>25.:reset()
	for start in RAMPS:
		var z=start.y-p.y
		if absf(p.x-start.x)>3.64 or z<0.:continue
		var slope=(surface(start+Vector2.UP*12.)+2.34-surface(start)-.08)/12.
		if z<=12.:
			node.position.y=surface(start)+.09+z*slope
			node.rotation.x=atan(slope*-g.forward(g.facing).y)
			airborne=false
		elif previous.y>=start.y-12. and previous.y<=start.y and absf(previous.x-start.x)<3.65:
			airborne=true
			launch_y=surface(start+Vector2.UP*12.)+2.35
			vertical=clampf(-g.forward(g.facing).y*g.speed*slope,0.,9.)
			in_air=0.
	previous=p
	if airborne:
		in_air+=dt
		launch_y+=vertical*dt-4.905*dt*dt
		vertical-=9.81*dt
		if launch_y<=node.position.y:
			airborne=false
			g.fx.hit("rubber",.36,.74,"Drive0")
		else:
			node.position.y=launch_y
			node.rotation.x=clampf(atan2(vertical,maxf(3.,absf(g.speed))),-.34,.38)
			node.rotation.z*=.16

func camera(focus):
	var c=g.cam
	var ray=c.position-focus
	for j in range(1,9):
		var look=focus+ray*j*.125
		var point=Vector2(look.x,look.z)
		if look.y<obstacle(point,.35)+.6:
			c.position=focus+ray*maxf(.14,(j-1)*.125)
			break
	c.position.y=maxf(c.position.y,surface(Vector2(c.position.x,c.position.z))+1.36)

func sea(p):
	return p.y>46. and not preload("res://sites.gd").deck(p) and g.flight.metric(p)>1.12 and (not g.Cape.local(p) or p.y>g.Cape.beach(p.x)+13.) and p.distance_to(Vector2(119,45))>25.
func takeoff(f):
	g.home()
	f.surface_mask=g.cam.cull_mask
	f.t=0.
	f.suspended=false
	f.side=false
	f.stick=Vector2.ZERO
	f.free_flight=true
	f.stopped=false
	f.phase=f.FLY
	f.jet=f.floatplane.model
	f.jet.position=Vector3(0,79,148)
	f.jet.rotation=Vector3.ZERO
	f.jet.show()
	f.speed=38.
	f.yaw=0.
	f.altitude=79.
	g.cam.far=maxf(g.cam.far,2020.)
	g.art.env.fog_density=.00056
	g.player.hide()
	g.marker.hide()
	g.lights.hide()
	g.msg_time=0.
	plane(f,.0)
func walk(f):
	var p=g.pos
	if not sea(p) and not g.legal(p):
		var ok=false
		for radius in [3.,6.,12.,18.,30.,54.,100.]:
			for i in 16:
				var q=p+Vector2.RIGHT.rotated(TAU*i/16.)*radius
				if g.legal(q) and obstacle(q,.48)<surface(q)+1.:
					p=q
					ok=true
					break
			if ok:break
		if not ok:p=g.atlas.project(p)[0]
	f.finish(p)
	if sea(p):g.shore.enter()
	g.note("На воде" if sea(p) else "Посадка выполнена")
	g.save_game()
func plane(f,dt):
	var c=g.cam
	var jet=f.jet
	if f.phase==f.FLY:
		var turn=-f.stick.x*lerpf(1.09,.61,smoothstep(12.,60.,f.speed))
		var current=Vector2(jet.position.x,jet.position.z)
		var heading=Vector2(-sin(f.yaw),-cos(f.yaw))
		var ahead=current+heading*maxf(22.,f.speed*1.35)
		if not bound(ahead):
			turn=clampf(wrapf(atan2(current.x-520.,current.y+380.)-f.yaw,-PI,PI),-1.42,1.42)
		if f.stopped:
			f.speed=0.
			jet.rotation=Vector3(0,f.yaw,0)
			if sea(current):jet.position.y=1.53+g.weather.wave(current)
		else:
			f.yaw+=turn*dt
			var pitch=f.stick.y*.71
			var future=obstacle(ahead,6.4)
			var floor_y=surface(ahead)
			if future>floor_y+.5 and jet.position.y<future+5.:pitch=maxf(.53,pitch)
			jet.rotation=Vector3(lerpf(jet.rotation.x,pitch,1.-exp(-dt*3.4)),f.yaw,lerpf(jet.rotation.z,turn*.79,1.-exp(-dt*3.6)))
			var q=jet.position-jet.basis.z*f.speed*dt
			var p=Vector2(q.x,q.z)
			var floats=sea(p)
			var floor_next=1.53+g.weather.wave(p) if floats else surface(p)+2.29
			var high=obstacle(p,6.4)
			var approach=f.speed<=22. and (floats or landing(p,5.)) and high<floor_next
			if high>jet.position.y-1.4 and not approach:
				# Steep escarpment or wall. Halt horizontal travel, climb with bounded vertical velocity.
				q=jet.position+Vector3.UP*minf(32.,f.speed)*dt
			elif approach and q.y<=floor_next+.12 and f.stick.y<=.01:
				q.y=floor_next
				f.stopped=true
				f.speed=0.
				jet.rotation=Vector3(0,f.yaw,0)
			else:q.y=maxf(q.y,minf(jet.position.y,floor_next+(.0 if approach else 2.7)))
			jet.position=q
			jet.position.y=minf(620.,jet.position.y)
		g.pos=Vector2(jet.position.x,jet.position.z)
		f.altitude=maxf(0.,jet.position.y-(1.53+g.weather.wave(g.pos) if sea(g.pos) else surface(g.pos)+2.29))
		var aim=jet.position
		var desired=aim+Basis(Vector3.UP,f.yaw)*Vector3(17 if f.side else 0,5.7,20.)
		c.position=c.position.lerp(desired,1. if f.t<.06 else 1.-exp(-dt*8.))
		camera(aim)
		c.look_at(aim)
		f.floatplane.frame(dt,f.stick,f.speed)
	else:
		var pilot=g.player
		if f.phase!=f.LANDED:
			jet.position-=jet.basis.z*dt*60.
			f.yaw-=f.stick.x*dt*1.72
			f.speed=(11.-f.stick.y*9.) if f.phase==f.GLIDE else 6.
			f.fall_speed=move_toward(f.fall_speed,7. if f.phase==f.GLIDE else 53.,dt*(32. if f.phase==f.GLIDE else 12.))
			var q=pilot.position+Basis(Vector3.UP,f.yaw)*Vector3(0,-f.fall_speed,-f.speed)*dt
			var p=Vector2(q.x,q.z)
			var land_y=obstacle(p,.45)
			if land_y>q.y+.8:
				q.x=pilot.position.x
				q.z=pilot.position.z
				p=Vector2(q.x,q.z)
				land_y=obstacle(p,.45)
			g.pos=p
			f.altitude=maxf(0.,q.y-land_y)
			q.y=maxf(land_y+.065,q.y)
			pilot.position=q
			g.pose(pilot,-f.yaw,0.,false,dt)
			for s in ["Left","Right"]:g.art.turn_bone(pilot.get_meta("sk"),s+"Arm",Vector3.RIGHT,-2.72)
			f.body.canopy.position=q
			f.body.canopy.rotation.y=f.yaw
			f.body.canopy.scale=Vector3.ONE*maxf(.01,smoothstep(0.,.77,f.t))
			if f.phase==f.FALL and f.altitude<71.:f.cmd("open")
			if f.altitude<=.085:
				f.phase=f.LANDED
				f.body.canopy.hide()
				g.pose(pilot,-f.yaw,0.)
				f.speed=0.
		var aim=pilot.position+Vector3.UP*(2.5 if f.phase==f.GLIDE else .9)
		c.position=aim+Basis(Vector3.UP,f.yaw)*Vector3(8 if f.side else 0,4,10)
		camera(aim)
		c.look_at(aim)
	g.clock+=dt
	g.weather.light_clock(dt)
	g.weather.sea_state()
	g.sea.position=Vector3(g.pos.x,-.43,g.pos.y)
	g.street_tick(dt)
