extends RefCounted
const RADIUS=13.
const RANGE=95.
var g
var center=Vector2.ZERO
var eye=Vector2.ZERO
var trapped=false
var start=Vector2.ZERO
var elapsed=0.
var strength=0.
var proximity=0.
var distance=INF
var drift=Vector2.ZERO
var clouds
var column
var spray
var bolt
var layers=[]
var rng=RandomNumberGenerator.new()
func _init(game):
	g=game
	rng.randomize()
	var ceiling=PlaneMesh.new()
	ceiling.size=Vector2(1700,1700)
	clouds=layer(ceiling,0,-12)
	var tube=CylinderMesh.new()
	tube.height=115.
	tube.radial_segments=40
	tube.rings=74
	tube.cap_top=false
	tube.cap_bottom=false
	column=layer(tube,1,-9)
	column.extra_cull_margin=90.
	var mist=QuadMesh.new()
	mist.size=Vector2(64,24)
	spray=layer(mist,2,-6)
	bolt=MeshInstance3D.new()
	bolt.mesh=ImmediateMesh.new()
	bolt.cast_shadow=0
	var mat=StandardMaterial3D.new()
	mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.cull_mode=BaseMaterial3D.CULL_DISABLED
	mat.disable_fog=true
	mat.vertex_color_use_as_albedo=true
	mat.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.render_priority=-7
	bolt.material_override=mat
	g.add_child(bolt)
	bolt.hide()
func layer(mesh,id,priority):
	var node=MeshInstance3D.new()
	node.mesh=mesh
	node.cast_shadow=0
	var mat=ShaderMaterial.new()
	mat.shader=preload("res://storm.gdshader")
	mat.set_shader_parameter("layer",id)
	mat.set_shader_parameter("grain",g.sea.material_override.get_shader_parameter("ripples"))
	mat.render_priority=priority
	node.material_override=mat
	g.add_child(node)
	layers.append(node)
	node.hide()
	return node
func store(cfg):
	cfg.set_value("sky","eye",eye)
func strike():
	var target=center+Vector2.RIGHT.rotated(rng.randf()*TAU)*rng.randf_range(42.,105.)
	if strength<.1 or distance>430.:
		target=g.pos+g.forward(g.yaw+rng.randf_range(-.71,.71))*rng.randf_range(130.,435.)
	var d=g.pos.distance_to(target)
	bolt.position=g.ground(target)
	bolt.rotation.y=atan2(g.cam.position.x-target.x,g.cam.position.z-target.y)
	var mesh=bolt.mesh
	mesh.clear_surfaces()
	mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	var p=Vector3.ZERO
	for i in 37:
		var q=p+Vector3(rng.randf_range(-3.2,3.2),3.12,0.)
		segment(mesh,p,q,clampf(d*.0015,.15,.65))
		if i in [9,19,28,33]:
			var a=p
			var dir=1. if i%2 else -1.
			for j in 10:
				var b=a+Vector3(dir*rng.randf_range(-1.,4.),-rng.randf_range(.8,3.),0.)
				segment(mesh,a,b,.18*(1.-j*.084))
				a=b
		p=q
	mesh.surface_end()
	return d
func segment(mesh,p,q,width):
	for i in [6.,1.]:
		var edge=Vector3.RIGHT*width*i
		mesh.surface_set_color(Color(.56,.74,1.,.17) if i>1. else Color.WHITE)
		for v in [p-edge,p+edge,q-edge,q-edge,p+edge,q+edge]:mesh.surface_add_vertex(v)
func tick(dt,active):
	var w=g.weather
	if w.current==4 and eye==Vector2.ZERO:
		eye=Vector2(rng.randf_range(-176.,214.),rng.randf_range(213.,322.))
	if w.current!=4 and not trapped:eye=Vector2.ZERO
	var t=w.clock
	center=eye+Vector2(22.*sin(t*.018),17.*cos(t*.027))
	distance=g.pos.distance_to(center)
	strength=1. if trapped else smoothstep(.71,.95,w.weather.x) if w.current==4 else 0.
	proximity=strength*(1.-smoothstep(12.,222.,distance))
	var sky=smoothstep(.21,.82,w.weather.z)
	clouds.visible=active and sky>.001
	column.visible=active and strength>.0 and distance<785.
	spray.visible=column.visible
	bolt.visible=active and w.flashes and w.flash>.27 and bolt.mesh.get_surface_count()>0
	g.sea.material_override.set_shader_parameter("vortex",Vector3(center.x,center.y,strength if active else .0))
	if not active:
		if g.hud.page=="":drift=Vector2.ZERO
		return
	var light=w.flash if w.flashes else .0
	if bolt.visible:bolt.material_override.albedo_color=Color(.89,.94,1.,smoothstep(.26,.57,light))
	if clouds.visible:clouds.position=g.ground(g.pos,105.)
	if column.visible:
		column.position=g.ground(center,55.)
		spray.position=g.ground(center,9.5)
		spray.rotation.y=atan2(g.cam.position.x-center.x,g.cam.position.z-center.y)
	for node in layers:
		if not node.visible:continue
		var m=node.material_override
		m.set_shader_parameter("time_s",t)
		m.set_shader_parameter("light",light)
		m.set_shader_parameter("night",w.dark_mix)
		m.set_shader_parameter("fade",sky if node==clouds else strength*(1.-smoothstep(585.,785.,distance)))
	if trapped:return
	var d=g.depot
	var exposed=(d.water if d.active else g.is_boat(g.v) or g.shore.afloat())
	if not exposed or g.online or g.blue.sea.active or strength<.04 or distance>RANGE:
		drift=Vector2.ZERO
		return
	var radial=(center-g.pos).normalized()
	var ramp=clampf((RANGE-distance)/(RANGE-RADIUS),0.,1.)
	var pull=(1.8*ramp+31.*ramp**3)*strength
	drift=drift.lerp((radial+radial.orthogonal()*(.23+.46*ramp))*pull,1.-exp(-dt*3.3))
	if g.shore.climb.active:
		if drift.length()<.8:return
		g.shore.climb.cancel()
		g.note("Течение снесло с трапа")
	g.pos+=drift*dt
	if g.pos.distance_to(center)>RADIUS or strength<.52:return
	start=g.pos-center
	trapped=true
	elapsed=0.
	drift=Vector2.ZERO
	if d.active:d.exit_vehicle(true)
	g.pos=center+start
	g.set_vehicle(-1)
	g.hud.panel("")
	g.msg_time=0.
	g.marker.hide()
	g.sea.material_override.set_shader_parameter("thrust",0.)
	g.sea.material_override.set_shader_parameter("swimming",Vector2.ZERO)
func lift(dt):
	elapsed+=dt
	var u=minf(1.,elapsed/4.6)
	var a=start.angle()-TAU*(u*.86+u*u*1.63)
	var radius=lerpf(start.length(),8.,smoothstep(0.,.39,u))
	g.pos=center+Vector2.RIGHT.rotated(a)*radius
	var height=37.*smoothstep(0.,1.,u)+.85*sin(u*PI*6.)
	var p=g.player
	p.position=g.ground(g.pos,height)
	g.pose(p,a,0.,false,dt)
	p.rotation.z=sin(u*9.)*1.14
	p.rotation.x=u*TAU
	var sk=p.get_meta("sk")
	for side in ["Left","Right"]:
		g.art.turn_bone(sk,side+"Arm",Vector3.FORWARD,(1. if side=="Left" else -1.)*(1.17+.28*sin(23.*u)))
		g.art.turn_bone(sk,side+"Leg",Vector3.RIGHT,.63+.45*cos(32.*u+(PI if side=="Left" else .0)))
	var watch=g.ground(center,height+1.)
	var eye_pos=watch+g.ground(Vector2.RIGHT.rotated(a)*6.8+Vector2.UP.rotated(a)*10.,3.5)
	g.cam.position=g.cam.position.lerp(eye_pos,1.-exp(-dt*10.))
	g.cam.look_at(p.position+Vector3.UP*.94)
	if u>=1.:
		trapped=false
		p.rotation=Vector3.ZERO
		g.damage(100,"Морской смерч")
		g.update_camera(.1)
func draw(h):
	if not column.visible or (not trapped and (distance>460. or not (g.shore.swimming or g.is_boat(g.v) or g.depot.active and g.depot.water))):return
	var message="Смерч   ·   %d м"%roundi(distance)
	if trapped:message="Вас затянуло в смерч"
	elif distance<RANGE:message+="   ·   Уходи от воронки!"
	var width=370. if distance<RANGE else 215.
	var x=(h.size.x-width)*.5+(68. if not trapped and g.is_boat(g.v) else 0.)
	h.rect(x,24,width,46,Color("141c2dd8"),20)
	h.label(x,54,message,19,h.WARM if distance<RANGE else h.ICE,width)
