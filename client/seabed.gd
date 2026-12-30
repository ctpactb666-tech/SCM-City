extends RefCounted

# One geometry per species, positions and root normals follow the sand.
var a
var rng
var root
var reserved=[]
var coast
var origin=Vector2.ZERO
var rocks=[]
func depth_y(x,z):
	var r=floor_y(x,z)
	if not coast:return r
	return maxf(r,-.43-coast.get_ref().bottom(origin+Vector2(x,z)))
func camera_safe(focus,eye):
	# A sphere per large reef rock. Shorten the boom just before an obstruction.
	var arm=eye-focus
	var reach=arm.length()
	var ray=arm.normalized()
	for rock in rocks:
		var v=Vector3(rock.x,rock.y,rock.z)-focus
		var d=v.dot(ray)
		if d<.3 or d>reach+rock.w:continue
		var t=rock.w*rock.w-v.length_squared()+d*d
		if t>0.:reach=minf(reach,maxf(.7,d-sqrt(t)))
	return focus+ray*reach
var meadow=[]
var reef=[]
func floor_y(x,z):
	return -12.02+.155*sin(.39*x+.21*z)+.128*sin(.53*z+.18*sin(x))+.057*cos(.91*x-.62*z)
func free_site(p):
	if p.y> -3.2:return false
	for c in reserved:
		if Vector2(p.x-c.x,p.z-c.z).length_squared()<4.4:return false
	return true
func offset(p,r):
	var v=Vector2.from_angle(rng.randf()*TAU)*sqrt(rng.randf())*r
	return Vector3(p.x+v.x,depth_y(p.x+v.x,p.z+v.y),p.z+v.y)
func batch(label,points,material,reach):
	var tmp=a.part(root)
	var mm=MultiMesh.new()
	mm.transform_format=MultiMesh.TRANSFORM_3D
	mm.mesh=tmp.mesh
	mm.instance_count=points.size()
	for i in points.size():mm.set_instance_transform(i,points[i])
	var group=MultiMeshInstance3D.new()
	group.name=label
	group.multimesh=mm
	group.material_override=material
	group.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	group.visibility_range_end=reach
	root.add_child(group)
	tmp.free()
func pose(p,scale3):
	return Transform3D(Basis(Vector3.UP,rng.randf()*TAU).scaled_local(scale3),p)
func build(parent,art,random,sites):
	root=parent
	a=art
	rng=random
	reserved=sites
	var bottom=MeshInstance3D.new()
	bottom.name="SandBars"
	var plane=PlaneMesh.new()
	plane.size=Vector2(156.,156.)
	plane.subdivide_width=156
	plane.subdivide_depth=156
	bottom.mesh=plane
	bottom.position.y=-12.02
	bottom.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var sand=ShaderMaterial.new()
	sand.shader=preload("res://sand.gdshader")
	bottom.material_override=sand
	root.add_child(bottom)
	var flora=ShaderMaterial.new()
	flora.shader=preload("res://frond.gdshader")
	for i in 121:
		var p=offset(Vector3.ZERO,44.)
		if free_site(p):reef.append(p)
	if reef.is_empty():return
	for i in 168:meadow.append(offset(Vector3.ZERO,42.))
	for k in 3:
		var points=[]
		var col=Color(["74634d","506963","929074"][k])
		a.blob(Vector3.ZERO,Vector3(.88,.52,1.05),col,8)
		a.blob(Vector3(.45,.24,.0),Vector3(.4,.32,.6),col.lightened(.14),7)
		for j in 87:
			var p=offset(reef[rng.randi()%reef.size()],1.8)
			if not free_site(p):continue
			var h=rng.randf_range(.34,1.48)
			points.append(pose(p-Vector3.UP*.09,Vector3(h,h*rng.randf_range(.5,1.18),h)))
			rocks.append(Vector4(p.x,p.y-.15,p.z,h*.87))
		batch("Outcrop"+str(k),points,a.paint,66.)
		points=[]
		a.blob(Vector3.ZERO,Vector3(.092,.044,.123),col.lightened(.28),6)
		for j in 600:
			var p=offset(reef[j%reef.size()],rng.randf_range(.8,5.)) if j%3 else offset(Vector3.ZERO,41.)
			if p.y< -1.32:points.append(pose(p,Vector3.ONE*rng.randf_range(.28,1.64)))
		batch("Pebbles"+str(k),points,a.paint,44.)
		points=[]
		var green=Color(["789b4c","408855","96803b"][k])
		# Tapered, twisting leaf blades. Vertex height sets bending leverage.
		for j in [13,9,7][k]:
			var theta=j*2.399
			var dir=Vector3(cos(theta),0,sin(theta))
			var tall=rng.randf_range(.52,1.22)*[.56,1.55,2.38][k]
			var lean=rng.randf_range(.18,.67)
			var last=dir*.13
			var edge=dir.cross(Vector3.UP)*.018
			for i in range(1,8):
				var u=i/7.
				var p=dir*(.13+lean*u*u+.058*sin(6.*u+theta))+Vector3.UP*tall*u
				var side=dir.cross(Vector3.UP).rotated(Vector3.UP,u*1.72)
				var w=side*(.004+sin(PI*pow(u,.74))*[.028,.085,.136][k]*(1.+.23*cos(i*3.1)))
				a.quad(last-edge,last+edge,p+w,p-w,green.darkened(.56*(1.-u)).lightened(.13*u),side.cross(p-last).normalized())
				edge=w
				last=p
		for j in [462,175,70][k]:
			var p=offset(meadow[j%meadow.size()] if k==0 else reef[j%reef.size()],2.37)
			if free_site(p):points.append(pose(p-Vector3.UP*.09,Vector3.ONE*rng.randf_range(.6,1.21)))
		batch("SeaGrass"+str(k),points,flora,64.)
		points=[]
		var coral=Color(["e87945","c44c45","ba759d"][k])
		for j in 6:
			var p=Vector3.ZERO
			for level in 4:
				var tip=p+Vector3((j-2.5)*.084+rng.randf_range(-.12,.12),rng.randf_range(.146,.33),rng.randf_range(-.08,.08))
				a.link(p,tip,.071-level*.012,coral.lightened(.07*level),6)
				var fork=tip+Vector3((1 if j%2 else -1)*.122,.145,.096)
				a.link(tip,fork,.034,coral.lightened(.21),5)
				a.tube(fork+Vector3.UP*.054,.038,.12,coral.lightened(.41),Basis.IDENTITY,6,.019)
				p=tip
		for j in 34:
			var p=offset(reef[(j*3+k)%reef.size()],1.34)
			if free_site(p):points.append(pose(p-Vector3.UP*.037,Vector3.ONE*rng.randf_range(.54,1.45)))
		batch("Staghorn"+str(k),points,a.paint,56.)
	# Backlit shafts are camera-facing gradient strips with no depth writes.
	var rays=ShaderMaterial.new()
	rays.shader=preload("res://shafts.gdshader")
	var beams=[]
	for i in 54:
		var p=offset(Vector3.ZERO,36.)
		p.y=-6.
		beams.append(pose(p,Vector3.ONE*rng.randf_range(.82,1.21)))
	a.quad(Vector3(-1,-6,0),Vector3(1,-6,0),Vector3(1,6,0),Vector3(-1,6,0),Color.WHITE,Vector3.BACK)
	batch("Sunbeams",beams,rays,60.)
