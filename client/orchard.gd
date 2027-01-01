extends RefCounted
# Opaque, cut-out leaf cards are batched per existing city block. No per-tree nodes.
var leaves=SurfaceTool.new()
var atlas=Image.create(512,512,false,Image.FORMAT_RGBA8)
var material=ShaderMaterial.new()
var cache={}
var pending=false
var rng=RandomNumberGenerator.new()
var range_m=340.
var instances=[]
func _init():
	rng.seed=45187
	# Upper left: a full fan of feathered pinnae.
	for side in [-1,1]:
		for i in 49:
			var u=(i+rng.randf())/49.
			var length=sin(PI*(.054+.94*u))*.82+.16
			var x=length*rng.randf_range(89.,120.)
			var y=33.*(1.-u)+10.
			var start=Vector2(128,12.+226.*u)
			var bend=start+Vector2(x*side*.44,y*.24)
			var end=start+Vector2(x*side,y)
			var tone=rng.randf_range(.66,1.)
			stroke(start,bend,1.5,2.7,tone)
			stroke(bend,end,2.7,.58,tone*.92)
	stroke(Vector2(128,2),Vector2(128,249),3.7,.56,1.)
	# Upper right: a branch with graduated stems and overlapping leaf pairs.
	for j in 17:
		var t=j/17.
		var a=Vector2(383,240-205*t)
		var b=a+Vector2((1 if j%2 else -1)*rng.randf_range(61.,100.)*(1.-.56*t*t),-rng.randf_range(22.,59.))
		b.y=maxf(16.,b.y)
		stroke(a,b,1.85,.78,.56)
		for k in 17:
			var origin=a.lerp(b,k/17.)
			origin+=Vector2(rng.randf_range(-6.,6.),rng.randf_range(-8.,8.))
			var tip=origin+Vector2((b.x-a.x)*.18,(-1 if k%2 else 1)*rng.randf_range(9.,23.))
			tip.y=clampf(tip.y,7.,248.)
			tip.x=clampf(tip.x,264.,505.)
			var col=rng.randf_range(.54,1.)
			stroke(origin,origin.lerp(tip,.51),.6,5.55,col)
			stroke(origin.lerp(tip,.51),tip,5.55,.61,col)
	stroke(Vector2(383,252),Vector2(383,16),2.6,.59,.56)
	# Lower left: grasses. Lower right: a spray of wildflowers.
	for j in 91:
		var root=Vector2(128.+rng.randf_range(-68.,68.),510.)
		var tip=Vector2(rng.randf_range(6.,249.),rng.randf_range(265.,433.))
		var joint=root.lerp(tip,.53)-Vector2(0,21)
		var v=rng.randf_range(.46,1.)
		stroke(root,joint,2.7,1.75,v*.81)
		stroke(joint,tip,1.75,.48,v)
	for j in 54:
		var v=Vector2(384,387)+Vector2.from_angle(2.4*j)*rng.randf_range(0.,104.)
		for k in 5:stroke(v,v+Vector2.from_angle(k*1.257)*10.,1.4,4.,rng.randf_range(.75,1.))
	atlas.generate_mipmaps()
	material.shader=preload("res://leaf.gdshader")
	material.set_shader_parameter("leaves",ImageTexture.create_from_image(atlas))
	leaves.begin(Mesh.PRIMITIVE_TRIANGLES)
func stroke(a,b,r,s,tint):
	var count=maxi(1,ceili(a.distance_to(b)))
	var c=Color(tint,tint,tint,1.)
	for j in count+1:
		var t=float(j)/count
		var point=a.lerp(b,t)
		var w=roundi(lerpf(r,s,t))
		var rect=Rect2i(Vector2i(point)-Vector2i(w,w),Vector2i.ONE*(2*w+1))
		atlas.fill_rect(rect.intersection(Rect2i(0,0,512,512)),c)
func vert(pt,uv,col,n):
	leaves.set_color(col)
	leaves.set_normal(n)
	leaves.set_uv(uv)
	leaves.add_vertex(pt)
func sheet(a,b,l,r,kind,tint,u0=0.,u1=1.):
	pending=true
	var offset=Vector2(kind%2,kind/2)*.5
	var n=(b-a).cross(l).normalized()
	if n.y<0.:n=-n
	var v0=offset+Vector2(.004,.004+u0*.492)
	var v1=offset+Vector2(.496,.004+u0*.492)
	var v2=offset+Vector2(.496,.004+u1*.492)
	var v3=offset+Vector2(.004,.004+u1*.492)
	vert(a-l,v0,tint,n)
	vert(a+l,v1,tint,n)
	vert(b+r,v2,tint,n)
	vert(b+r,v2,tint,n)
	vert(b-r,v3,tint,n)
	vert(a-l,v0,tint,n)
func bush(p,size,col,flower=false,count=9):
	var start=rng.randf()*6.
	for i in count:
		var az=start+2.4*i
		var f=Vector3(sin(az),0,cos(az))
		var side=Vector3(-f.z,0,f.x)*size*.67
		var a=p+f*size*.14
		var b=p+(f*(.93-.19*(i%4))+Vector3.UP*(.61+.264*(i%4)))*size
		var leaf=col.lerp(Color("99a948"),.118*(i%4))
		sheet(b,a,side,side*.73,1,leaf)
		if flower and i%3==0:
			var petals=Color("df547a") if count%2==1 else Color("f1c89d")
			sheet(b+Vector3.UP*size*.22,b-Vector3.UP*size*.21,side*.51,side*.5,3,petals)
func grass(p,size,col):
	for j in 3:
		var axis=Vector3(sin(2.1*j),0,cos(2.1*j))
		var side=axis*.58*size
		sheet(p+Vector3.UP*size,p,side,side*.73,2,col)
func attach(to,key):
	if not pending and (key=="" or not cache.has(key)):return
	var m=MeshInstance3D.new()
	m.name="Foliage"
	if pending:
		m.mesh=leaves.commit()
		if key!="":cache[key]=m.mesh
		leaves.clear()
		leaves.begin(Mesh.PRIMITIVE_TRIANGLES)
		pending=false
	else:m.mesh=cache[key]
	m.material_override=material
	m.extra_cull_margin=.45
	to.add_child(m)
	instances.append(m)
	m.visibility_range_end=range_m+m.mesh.get_aabb().size.length()*.38
func quality(q):
	range_m=[135.,225.,350.][q]
	for m in instances:
		if not is_instance_valid(m):continue
		m.visibility_range_end=range_m+m.mesh.get_aabb().size.length()*.38
		m.cast_shadow=1 if q==2 else 0
	material.set_shader_parameter("wind",q!=0)

