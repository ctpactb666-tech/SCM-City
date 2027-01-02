extends RefCounted
# Signed metres to the wet sand. Positive is seaward.
const RAD=Vector2(213,103)
const CURB=6.0
var g
var phase=0.
var power=0.
var swimming=false # Includes the wading zone
var depth=0.
var breath=24.
var recovering=false
var shoal=[]
var reef_patch
var shelf
func reef_frame():
	if reef_patch and g.pos.distance_to(shelf.origin)<29.:return
	if reef_patch:reef_patch.queue_free()
	reef_patch=Node3D.new()
	g.add_child(reef_patch)
	reef_patch.name="CoastalGarden"
	reef_patch.position=g.ground(g.pos)
	shelf=preload("res://seabed.gd").new()
	shelf.coast=weakref(self)
	shelf.origin=g.pos
	var rng=RandomNumberGenerator.new()
	rng.seed=roundi(g.pos.x*936.+g.pos.y*231.)
	shelf.build(reef_patch,g.art,rng,[])
func bottom(p):
	if g.Cape.local(p):return clampf(distance(p)*.118+maxf(0.,p.y-76.)*.37,0.,13.)
	var d=distance(p)
	if p.y<200 and not g.on_land(p.x):return 13.
	return clampf(d*.145+maxf(0.,d-10.)*.34,0.,13.)
func afloat():
	return swimming and (bottom(g.pos)>1.24 or splash>0)
func submerge(on):
	g.blue.sea.set_water(on)
	if on:reef_frame()
	if reef_patch:reef_patch.visible=on
	if on and shoal.is_empty():
		for i in 12:shoal.append(g.blue.sea.animal(i%6,g))
	for f in shoal:f.visible=on
func enter():
	swimming=true
	g.pitch=.19
	g.hud.action=""
	g.aiming=false

var climb=preload("res://boarding.gd").new()
var anchor=-1
var at=Vector2.ZERO
var heading=0.
var splash=0.
var push=0.
var bump_cooldown=0.
var hop=0.
var impact=0.
var origin=Vector2.ZERO
var aim=Vector2.ZERO
var launch_from=Vector2.ZERO
func _init(game):
	g=game
func reset():
	climb.cancel()
	power=0.
	phase=0.
	if swimming:submerge(false)
	depth=0.
	breath=24.
	recovering=false
	if anchor>=0:g.fleet[anchor].hide()
	anchor=-1
	swimming=false
	splash=0.
	push=0.
	hop=0.
	impact=0.
	g.player.rotation.x=0.
func store(cfg):
	if swimming or anchor>=0:cfg.set_value("city","mooring",[anchor,at,heading,swimming])
func restore(cfg):
	var r=cfg.get_value("city","mooring",[])
	if r.size()!=4 or (r[0]!=-1 and r[0] not in g.BOATS) or g.v>=0:return
	anchor=r[0]
	at=r[1]
	heading=r[2]
	swimming=r[3]
	if anchor>=0:park()
func launch_site(p):
	return g.Cape.local(p) and p.y>=48. and absf(p.x-g.Cape.center_x(p.x))<18.
func call_to_beach():
	if not launch_site(g.pos) or g.v>=0 or g.online or g.blue.chosen not in g.own:return
	if anchor>=0:g.fleet[anchor].hide()
	anchor=g.blue.chosen
	heading=0.
	at=Vector2(g.pos.x,g.Cape.beach(g.pos.x)+g.art.HULL[anchor][0]*.5+1.6)
	park()
	g.note("У кромки воды • "+g.TITLES[anchor])
	g.save_game()
func wading(p):
	if g.Cape.local(p):return g.Cape.sandy(p.x) and distance(p)>-.82
	return p.y>23. and p.y<30. and strip(p.x)
func strip(x):
	if g.Cape.sandy(x):return true
	var d=fposmod(x,96.)
	return g.on_land(x) and d>9. and d<87. and absf(x+58)>9. and absf(x-119)>17.
func channel(p):
	return p.x>489 and p.x<951 and p.y<35. and p.y> -784.
func passage(p,height,margin):
	if p.x<489+margin or p.x>951-margin or p.y< -766+margin:return false
	if minf(absf(p.y+96),absf(p.y+576))<12.+margin:
		var x=p.x+signf(p.x-720.)*margin
		if g.art.arch(x)<height+1.6 or minf(absf(p.x-600),absf(p.x-840))<margin+3:return false
	return true
func normal(p):
	if p.y<200:return Vector2.DOWN
	return ((p-g.flight.PORT)/(RAD*RAD)).normalized()
func distance(p):
	if g.Cape.local(p):return p.y-g.Cape.beach(p.x)+g.weather.tide/.118
	if p.y<200:return p.y-24.
	return (g.flight.metric(p)-.985)/maxf(.004,(normal(p)/RAD).length())
func radius(p,k,angle):
	var hull=g.art.HULL[k]
	var dot=normal(p).dot(g.forward(angle))
	return Vector2(hull[0]*.49*dot,hull[1]*sqrt(maxf(0.,1.-dot*dot))).length()
func allowed(p):
	if g.Cape.local(p):
		var r=radius(p,g.v,g.facing)
		return distance(p)>=maxf(.3,r-.85 if strip(p.x) else r+6.) and not g.cape.blocks(p,g.art.HULL[g.v][1]+.27)
	if channel(p):return passage(p,6.8 if g.v in [5,13] else 3.4,g.art.HULL[g.v][0]*.52)
	if p.y<200 and not strip(p.x):return p.y>=(32. if g.v in [5,13] else 28.)
	return distance(p)>=maxf(.15,radius(p,g.v,g.facing)-1.12)
func sandy(p):
	return (p.y>=200 or strip(p.x)) and distance(p)<radius(p,g.v,g.facing)+1.55
func sail(move):
	var count=maxi(1,ceili(move.length()/.25))
	for i in count:
		var next=g.pos+move/count
		if not g.legal(next):
			if distance(next)<distance(g.pos) and sandy(g.pos):
				g.speed=0.
				return
			# A broadside turn may leave the keel touching. Always allow retreat.
			if (g.Cape.local(next) and g.cape.blocks(next,g.art.HULL[g.v][1]+.27)) or not (sandy(g.pos) and distance(next)>distance(g.pos) and (next.y>200 or strip(next.x))):
				g.speed=0.
				return
		g.pos=next
		if sandy(next) and move.dot(normal(next))<0:
			g.speed=clampf(g.speed,-3.,3.)
func trim(obj,p,k,angle):
	if p.y<200 and not strip(p.x):return
	var weight=1.-smoothstep(-.9,1.3,distance(p)-radius(p,k,angle))
	obj.position.y+=weight*.21
	obj.rotation.x-=.109*weight*normal(p).dot(g.forward(angle))
func park():
	var obj=g.fleet[anchor]
	obj.show()
	obj.position=Vector3(at.x,-.32+g.weather.wave(at),at.y)
	obj.rotation=Vector3(0,-heading,0)
	g.weather.rock(obj,at,heading)
	trim(obj,at,anchor,heading)
func leave():
	if not g.is_boat(g.v) or g.online or g.blue.seated:return
	var k=g.v
	var n=normal(g.pos)
	at=g.pos
	heading=g.facing
	g.set_vehicle(-1)
	anchor=k
	g.hud.panel("")
	enter()
	park()
	g.yaw=atan2(-n.x,n.y)
	g.facing=g.yaw
	origin=at
	var side=g.forward(heading+PI*.5)
	if side.dot(n)>0:side=-side
	aim=at+side*(g.art.HULL[k][1]+.92)
	if channel(at) and not passage(aim,1.4,.6):aim=at-side*(g.art.HULL[k][1]+.92)
	if (at.y>=200 or strip(at.x)) and distance(at)<radius(at,k,heading)+1.55:aim-=n*minf(4.,maxf(0.,distance(aim)-2.5))
	splash=.72
	g.save_game()
func near():
	if anchor<0 or splash>0. or climb.active:return false
	var delta=(g.pos-at).rotated(heading).abs()
	var h=g.art.HULL[anchor]
	return delta.x<h[1]+3. and delta.y<h[0]*.5+3.4
func board():
	if not near() or push>0 or depth>.4:return
	if not afloat() and distance(at)<radius(at,anchor,heading)+1.7:
		launch_from=at
		push=1.
		g.facing=atan2(at.x-g.pos.x,g.pos.y-at.y)
		return
	if afloat():climb.begin(g)
	else:helm()
func from_dive():
	var k=g.v
	var offset=g.blue.sea.at
	var rel=Vector2(offset.x,offset.z).rotated(g.facing)
	at=g.pos
	heading=g.facing
	g.set_vehicle(-1)
	anchor=k
	enter()
	park()
	var h=g.art.HULL[k]
	if absf(rel.y)<h[0]*.5+.64 and absf(rel.x)<h[1]+.55:rel.x=(h[1]+.55)*(-1 if rel.x<0 else 1)
	g.pos=at+rel.rotated(-heading)
	climb.begin(g,true)
func helm():
	var k=anchor
	g.pos=at
	g.facing=heading
	g.set_vehicle(k)
	g.hud.panel("")
	g.save_game()
func tick(dt,stick):
	if climb.active:
		climb.tick(g,dt)
		return
	if push>0:
		push=maxf(0.,push-dt)
		at=launch_from+normal(launch_from)*(1.-smoothstep(0.,.77,push))*3.2
		if push<=0:helm()
		return
	var dir=g.forward(g.yaw)*(-stick.y)+g.forward(g.yaw+PI/2)*stick.x
	var strength=clampf(dir.length(),0.,1.)
	power=lerpf(power,strength,1.-exp(-dt*5.4))
	var pace=.47+.27*power
	var before=phase
	phase=fposmod(phase+dt*pace,1.)
	if afloat() and power>.32 and depth<.2 and before<.29 and phase>=.29:g.fx.hit("splash",.145*power,1.08,"Marine")
	var thrust=.84+.26*sin(TAU*(phase-.11))+.41*sin(TAU*(phase-.53))**8
	g.speed=strength*lerpf(2.8,2.38*thrust,smoothstep(1.05,1.74,bottom(g.pos)))
	if splash>0:
		splash=maxf(0.,splash-dt)
		g.pos=origin.lerp(aim,1.-splash/.72)
		return
	if dir.length()>.05:g.facing=lerp_angle(g.facing,atan2(dir.x,-dir.y),minf(1.,dt*9.))
	var p=g.pos+dir.normalized()*dt*g.speed
	if g.Cape.local(p):
		if (not strip(p.x) and distance(p)<6.) or g.cape.blocks(p,.37):p=g.pos
	elif p.y<200 and p.y<24. and not strip(p.x):
		if channel(g.pos):
			if not passage(p,1.4,.56):p=g.pos
		elif not g.on_land(p.x) or absf(p.x-119)<16.:p.y=24.
		elif absf(p.x+58)<4. and p.y>20.:
			if p.y<23.:p.y=20.
		elif p.y<18.:p.y=18.
	if absf(p.x-119)<10. and absf(p.y-45)<10.:p=g.pos
	if anchor>=0 and depth<1.6:
		var delta=p-at
		var f=g.forward(heading)
		var hull=g.art.HULL[anchor]
		if absf(delta.dot(f))<hull[0]*.49+.32 and absf(delta.cross(f))<hull[1]+.29:p=g.pos
	if g.parked in g.CARS and depth<1.6:
		var rel=p-g.phone.point()
		var dir_car=g.forward(-g.fleet[g.parked].rotation.y)
		if absf(rel.dot(dir_car))<2.32 and absf(rel.cross(dir_car))<1.15:p=g.pos
	if depth<3. and (g.anchorage.blocked(p,.32) or preload("res://shipping.gd").obstructed(g,p)):p=g.pos
	var b=bottom(p)
	var buttons=g.hud.bindings.values()
	var lift=float("down" in buttons or Input.is_key_pressed(KEY_Q))-float("up" in buttons or Input.is_key_pressed(KEY_E))
	# Exhaustion overrides held dive input until the swimmer breathes and releases it.
	if breath<=0.:recovering=true
	if recovering and depth<=0. and breath>=6. and lift<=0.:recovering=false
	depth=clampf(depth+dt*(-5. if recovering else lift*3.6),0.,maxf(0.,minf(12.,b)-1.19))
	if depth>.33:breath=maxf(0.,breath-dt)
	else:breath=minf(24.,breath+dt*6.)
	submerge(depth>.33)

	g.speed=p.distance_to(g.pos)/maxf(.0001,dt)
	g.pos=p
	if distance(p)<=-1.15 and (p.y>200 or p.y<=18. or strip(p.x)):
		recovering=false
		breath=24.
		swimming=false
		g.player.rotation.x=0.
		g.speed=0.
		g.save_game()
func frame(dt):
	if anchor>=0:park()
	if climb.active and climb.path.is_empty():
		climb.pose(g)
		return
	if not swimming and push<=0:return
	var p=g.player
	var sk=p.get_meta("sk")
	if push>0:
		for s in ["Left","Right"]:g.art.turn_bone(sk,s+"Arm",Vector3.RIGHT,-1.62*sin(push*PI))
		return
	var u=splash/.72
	var d=bottom(g.pos)
	var blend=1. if splash>0. else smoothstep(1.02,1.47,d)
	var lift=sin(PI*smoothstep(.145,.65,phase))**2*power
	var under=smoothstep(.02,.85,depth)
	var reach=maxf(power,.89*under)
	var flat=lerpf(.29,1.385,reach)-.245*lift*(1.-under)
	var angle=flat*(1.-u)*blend
	p.rotation.x=-angle
	var wave=g.weather.wave(g.pos)*(1.-smoothstep(.0,1.3,depth))
	var surface=-.43+wave
	var standing=g.Cape.bed(g.pos) if g.Cape.local(g.pos) else -.43-distance(g.pos)*.145
	var space=p.global_transform.affine_inverse()*sk.global_transform
	var shoulder=(space*sk.get_bone_global_pose(g.rig.joint(sk,"LeftArm")).origin).y
	# Keep the shoulders at water level throughout the pitch change.
	var level=surface-.052+.113*lift-.035*(1.-power)+.019*sin(TAU*phase)-depth
	p.position.y=lerpf(standing,level-shoulder*cos(angle),blend)
	p.position.y=lerpf(p.position.y,.61,u)+1.14*sin(u*PI)
	if blend>0.:
		preload("res://swim.gd").stroke(sk,space,phase,power,blend*(1.-u))
		g.art.turn_bone(sk,"Neck",Vector3.RIGHT,-angle*(.26-.16*under))
		g.art.turn_bone(sk,"Head",Vector3.RIGHT,-angle*(.46-.31*under)-lift*.15)
	if depth>.33:
		for i in shoal.size():
			var a=g.clock*.34+i*2.35
			var offset=Vector2(sin(a),cos(a))*(3.+i*.75)
			var fish=shoal[i]
			fish.position=g.ground(g.pos+offset,-1.7-depth+sin(a+i)*.76)
			fish.rotation.y=a-PI*.5
			fish.get_meta("tail").rotation.y=.43*sin(g.clock*5.7+i)
			fish.visible=bottom(g.pos+offset)>-fish.position.y
func elevation(p):
	if preload("res://sites.gd").deck(p):return 0.
	if g.Cape.local(p):return .0
	if p.y>200:return -.71*clampf((g.flight.metric(p)-.965)/.035,0.,1.)
	if p.y>24.:return -.52-(p.y-24.)*.145
	if p.y>19.:return -.104*(p.y-19.)
	return 0.
func raised(p):
	if g.Cape.local(p):return false
	if g.art.urban.region(p):return false
	return p.y>=-766 and p.y<100 and g.on_land(p.x) and (p.y>8.5 or (absf(p.x-snappedf(p.x,96))>8.5 and absf(p.y-snappedf(p.y,96))>8.5))
func lane(p):
	if p.y>=0:
		if p.y>8.5:
			var west=p.x<720
			if absf(p.x-snappedf(p.x-(4 if west else 3),24)-(4 if west else 3))<1.38 and p.y>11.8 and p.y<16.:return false
		return p.y<=16. or (p.y<=26.4 and strip(p.x-1.6) and strip(p.x+1.6))
	var d=(p-p.snapped(Vector2(96,96))).abs()
	if minf(d.x,d.y)>14.7:return false
	for j in [14,35]:
		if d.distance_to(Vector2(11,j))<1.38 or d.distance_to(Vector2(j,11))<1.38:return false
	return d.distance_to(Vector2(10,10))>1.43 and d.distance_to(Vector2(8.42,8.46))>1.16
func roll(move,dt):
	hop=maxf(0.,hop-dt)
	bump_cooldown=maxf(0.,bump_cooldown-dt)
	var count=maxi(1,ceili(move.length()/.28))
	for i in count:
		var p=g.pos+move/count
		if not g.legal(p):
			g.speed=0.
			return
		if raised(p) and not raised(g.pos) and not (p.y>8.5 and strip(p.x)):
			var cross=absf(move.y if p.y>8.5 or absf(g.pos.y-snappedf(g.pos.y,96))<=8.5 else move.x)/dt
			if bump_cooldown<=0. and cross>1.8:
				g.fx.hit("rubber",.38,.84,"Drive0")
				bump_cooldown=.52
			if cross<CURB:
				g.speed=0.
				return
			impact=clampf(cross*.018,.14,.52)
			hop=.46
			g.speed*=.79
		g.pos=p
func sand(car,p,heading_angle):
	if p.y<17. or p.y>35.:return
	car.position.y+=elevation(p)
	var dir=g.forward(heading_angle)
	var right=g.forward(heading_angle+PI*.5)
	car.rotation.x+=atan((elevation(p+dir)-elevation(p-dir))*.5)
	car.rotation.z+=atan((elevation(p+right)-elevation(p-right))*.5)
func suspension(car):
	sand(car,g.pos,g.facing)
	var u=hop/.46
	car.position.y+=(.104 if raised(g.pos) else 0.)+4.*impact*u*(1.-u)
	car.rotation.x-=impact*.34*sin(TAU*u)*signf(g.speed)

func limit_camera(focus):
	if not channel(g.pos):return
	var offset=g.cam.position-focus
	for j in range(1,21):
		var eye=focus+offset*(j/20.)
		if minf(absf(eye.z+96),absf(eye.z+576))<11. and eye.y>g.art.arch(eye.x)-1.5:
			g.cam.position=focus+offset*(maxi(1,j-1)/20.)
			break
