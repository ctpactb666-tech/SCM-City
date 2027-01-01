extends RefCounted

# A single translucent draw, shared by tyre fans, shins and breaking waves.
const LIMIT=216
var g
var spray=MultiMeshInstance3D.new()
var pool=MultiMesh.new()
var points=PackedVector3Array()
var speeds=PackedVector3Array()
var radii=PackedFloat32Array()
var active=0
var ripple=1.
var cooldown=0.
var previous=[0.,0.]
var residual=[0.,0.]
var crest=[0.,0.]
var emitted=0
var surge=0.
var bow=0.

func _init(game):
	g=game
	spray.name="ShoreSpray"
	spray.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	g.add_child(spray)
	var bead=SphereMesh.new()
	bead.radius=1.
	bead.height=2.
	bead.radial_segments=6
	bead.rings=3
	var mat=StandardMaterial3D.new()
	mat.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_color=Color(.84,.96,1.,.71)
	mat.roughness=.21
	bead.material=mat
	pool.mesh=bead
	pool.transform_format=MultiMesh.TRANSFORM_3D
	pool.instance_count=LIMIT
	pool.visible_instance_count=0
	spray.multimesh=pool
	points.resize(LIMIT)
	speeds.resize(LIMIT)
	radii.resize(LIMIT)

func burst(center,outward,amount,force):
	for j in mini(amount,LIMIT-active):
		var dir=outward.rotated(randf_range(-.96,.96))
		var v=dir*randf_range(.27,1.)*force
		points[active]=center+Vector3(dir.x,.02,dir.y)*randf_range(.02,.15)
		speeds[active]=Vector3(v.x,force*randf_range(.34,1.04),v.y)
		radii[active]=randf_range(.009,.029)*(1.+force*.094)
		active+=1
		emitted+=1

func interact(slot,at,angle,speed,dt,car=null):
	var wheels=slot==1
	var d=g.shore.distance(at)
	if d<(-3.55 if wheels else -1.6) or d>10. or g.jump>.02 and not wheels:
		residual[slot]=0.
		previous[slot]=0.
		return Vector4.ZERO
	var sea=g.weather
	var wave=sea.wave(at)
	var front=g.forward(angle)
	var normal=g.shore.normal(at)
	var depth=d*.133+wave+.055
	if wheels:depth+=absf(normal.dot(front))*.22+.086
	var wet=smoothstep(-.042,.16,depth)
	var incoming=sin(1.05*d+1.62*sea.clock+.55)
	var pulse=smoothstep(.22,.96,incoming)*smoothstep(.01,.19,sea.weather.x)
	var hit=wet>.18 and (previous[slot]<=.18 or (pulse>.53 and crest[slot]<=.53))
	previous[slot]=wet
	crest[slot]=pulse
	if wet<.001:return Vector4.ZERO
	var foot=not wheels and g.fx.contact
	var force=clampf((.64+speed*(.38 if wheels else .43)+pulse*.95)*(.67+.33*wet),.41,6.6)
	var energy=clampf(speed*.25+pulse,0.,1.)
	if not wheels and speed<.1 and pulse>0. and crest[slot]<=0.:ripple=0.
	residual[slot]+=dt*wet*(speed*(23. if wheels else 5.)+pulse*(48. if wheels else 17.))
	if hit or foot:
		residual[slot]+=float(25 if wheels else 12)*wet
		if not wheels:ripple=0.
		if cooldown<=0. and sea.volume>0:
			var volume=sea.volume*.01*(.13+.25*energy)*wet*(1.-smoothstep(3.,22.,at.distance_to(g.pos)))
			g.fx.hit("surge" if wheels and speed>3. else "lap",volume,randf_range(.91,1.19)+(.24 if foot else 0.),"Marine")
			cooldown=.47 if foot else .91
	if wheels:
		var hubs=car.get_meta("wheels")
		var count=floori(residual[slot]/maxi(hubs.size(),1))
		residual[slot]-=count*hubs.size()
		if count>0:
			for hub in hubs:
				var wheel=hub.global_position
				var p=Vector2(wheel.x,wheel.z)
				if g.shore.distance(p)*.133+sea.wave(p)<-.09:continue
				var sign_x=signf(hub.position.x) if absf(hub.position.x)>.06 else (-1. if randf()<.5 else 1.)
				var side=g.forward(angle+PI*.5)*sign_x
				var direction=side-front*randf_range(-.23,.57)*signf(g.speed) if speed>.5 else side*.6-normal
				burst(g.ground(p+side*.13,-.41+sea.wave(p)),direction.normalized(),count,force)
	else:
		var count=floori(residual[slot])
		residual[slot]-=count
		if count>0:
			var side=g.forward(angle+PI*.5)*(1. if g.fx.last_foot else -1.)
			var offset=side*.14+front*.14 if speed>.1 else normal*.12
			burst(Vector3(at.x+offset.x,-.41+wave,at.y+offset.y),front+side*.3 if speed>.1 else -normal,count,force)
	return Vector4(at.x,at.y,angle if wheels else ripple,wet*(.052+.93*energy))

func tick(dt):
	var legs=Vector4.ZERO
	var auto=Vector4.ZERO
	ripple=minf(.999,ripple+dt*1.52)
	cooldown-=dt
	surge=move_toward(surge,0.,dt*37.)
	if g.depot.active and g.depot.index<6 and not g.depot.water:
		surge=maxf(surge,absf(g.speed))
		auto=interact(1,g.pos,g.facing,surge,dt,g.depot.model)
	elif not g.inside and not g.flight.phase and not g.blue.sea.water and not g.depot.active and not g.on_wheel:
		if g.is_boat(g.v) and absf(g.speed)>3.:
			var hull=g.art.HULL[g.v]
			var forward=g.forward(g.facing)*signf(g.speed)
			var rate=smoothstep(3.,27.,absf(g.speed))
			bow+=dt*rate*84.
			var count=floori(bow)
			bow-=count
			for s in [-1,1]:
				var side=forward.orthogonal()*s
				var at=g.pos+forward*hull[0]*.285+side*hull[1]*.83
				burst(Vector3(at.x,-.415+g.weather.wave(at),at.y),(side*.7-forward*.52).normalized(),count,1.45+rate*3.1)
		if g.v<0 and not g.shore.afloat() and not g.shore.climb.active:
			legs=interact(0,g.pos,g.facing,g.speed,dt)
		var k=g.v if g.v in g.CARS else g.parked
		if k in g.CARS:
			var car=g.fleet[k]
			var at=g.pos if k==g.v else g.phone.point()
			if at.distance_squared_to(g.pos)<625.:
				if k==g.v:surge=maxf(surge,absf(g.speed))
				auto=interact(1,at,-car.rotation.y,surge,dt,car)
	else:active=0
	g.sea.material_override.set_shader_parameter("contact_car",auto)
	g.sea.material_override.set_shader_parameter("contact_legs",legs)
	var kept=0
	for i in active:
		var v=speeds[i]-Vector3.UP*(dt*10.8)
		var p=points[i]+v*dt
		if v.y<0. and p.y<-.46+g.weather.wave(Vector2(p.x,p.z)):continue
		var r=radii[i]
		var b=Basis.IDENTITY.scaled(Vector3(r,r*(1.18+absf(v.y)*.17),r))
		pool.set_instance_transform(kept,Transform3D(b,p))
		points[kept]=p
		speeds[kept]=v
		radii[kept]=r
		kept+=1
	active=kept
	pool.visible_instance_count=active
