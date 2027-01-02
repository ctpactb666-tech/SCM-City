extends RefCounted

# A shared needle and crown atlas. All trees retain their world-space roots
# under a change of season, animation or level of detail.
var atlas=Image.create(512,512,false,Image.FORMAT_RGBA8)
var material=ShaderMaterial.new()
var rng=RandomNumberGenerator.new()
var groups={}
var clusters=[]
var surface=SurfaceTool.new()
var count=0

func stroke(p,q,w,shade):
	var length=maxi(1,ceili(p.distance_to(q)))
	var color=Color(shade,shade,shade,1.)
	for k in length+1:
		var ratio=float(k)/length
		var sz=roundi(w*(1.-ratio*.81))
		var b=Vector2i(p.lerp(q,ratio))
		if b.x-sz>1 and b.x+sz<511 and b.y-sz>0 and b.y+sz<511:
			atlas.fill_rect(Rect2i(b-Vector2i.ONE*sz,Vector2i.ONE*(sz*2+1)),color)

func _init():
	rng.seed=1772
	# Left half, projected crown with individually tapered sprays.
	for j in 128:
		var t=float(j)/128.
		var size=106.*pow(1.-t,.66)+5.
		var w=size*rng.randf_range(.43,1.02)*(-1 if j%2 else 1)
		var a=Vector2(128,392.-t*374.)
		var b=a+Vector2(w,absf(w)*rng.randf_range(.24,.57)-4.)
		var shade=.45+.21*t+rng.randf_range(.0,.31)
		stroke(a,b,5.,shade*.74)
		for n in 14:
			var base=a.lerp(b,float(n)/14.)
			var tip=base+Vector2(w*.13,(-1 if n%3 else 1)*rng.randf_range(3.,11.+absf(w)*.082))
			stroke(base,tip,4.,shade)
	stroke(Vector2(128,93),Vector2(128,7),7.,.7)
	# Right half, one drooping bough used at arm's length.
	stroke(Vector2(384,504),Vector2(383,12),6.,.32)
	for k in 69:
		var v=k/69.
		var span=(1.-v*.71)*rng.randf_range(85.,119.)
		var a=Vector2(384,485.-v*456.)
		var b=a+Vector2(span*(-1 if k%2 else 1),-13.-span*.59)
		var shade=rng.randf_range(.48,1.)
		stroke(a,b,6.,shade)
		for n in 21:
			var base=a.lerp(b,n/21.)
			stroke(base,base+Vector2((b.x-a.x)*.14,rng.randf_range(-18.,13.)),2.1,shade*rng.randf_range(.7,1.))
	atlas.generate_mipmaps()
	material.shader=preload("res://needles.gdshader")
	material.set_shader_parameter("bough",ImageTexture.create_from_image(atlas))

func point(p,n,uv):
	surface.set_normal(n)
	surface.set_uv(uv)
	surface.add_vertex(p)

func card(p,q,left,right,n0,n1,atlas_x):
	var x=atlas_x+.007
	var y=atlas_x+.493
	point(p-left,n0,Vector2(x,.985))
	point(p+left,n1,Vector2(y,.985))
	point(q+right,n1,Vector2(y,.016))
	point(q+right,n1,Vector2(y,.016))
	point(q-right,n0,Vector2(x,.016))
	point(p-left,n0,Vector2(x,.985))

func make_mesh():
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	for k in 6:
		var r=Basis(Vector3.UP,TAU*k/6.)
		var d=r.z*.152
		var w=r.x*.091
		card(d,Vector3.UP*7.+d*.28,w,w*.28,r.z,r.z,-1.)
	for k in 3:
		var r=Basis(Vector3.UP,PI*k/3.)
		card(Vector3.UP*.43,Vector3.UP*10.1,r.x*2.42,r.x*2.42,(-r.x+.36*Vector3.UP).normalized(),(r.x+.36*Vector3.UP).normalized(),0.)
	var core=PackedInt32Array()
	for i in 54:core.append(i)
	for k in 52:
		var r=Basis(Vector3.UP,k*2.4)
		var fraction=k/52.
		var p=Vector3.UP*(2.37+fraction*7.42)
		var arm=2.24*pow(1.-fraction,.72)*rng.randf_range(.79,1.18)+.11
		var w=(r.x+Vector3.UP*.33*cos(k*8.))*(arm*.48+.061)
		var tip=p+r.z*arm-Vector3.UP*(.33+.36*arm-.31*fraction)
		card(p,tip,w,w*.81,(r.z+Vector3.UP*.57-r.x*.45).normalized(),(r.z+Vector3.UP*.57+r.x*.45).normalized(),.5)
	var data=surface.commit_to_arrays()
	var ids=PackedInt32Array()
	for i in data[Mesh.ARRAY_VERTEX].size():ids.append(i)
	data[Mesh.ARRAY_INDEX]=ids
	var mesh=ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,data,[],{.255:core})
	return mesh

func plant(p,h,aspect=1.,angle=0.):
	var id=Vector2i(floori(p.x/164.),floori(p.z/164.))
	if not groups.has(id):groups[id]=[]
	var root=Vector3(id.x*164.+82.,0.,id.y*164.+82.)
	var scale=Vector3(aspect,1.,aspect)*h*.1
	groups[id].append(Transform3D(Basis(Vector3.UP,angle).scaled(scale),p-root))
	count+=1

func finish(parent):
	var mesh=make_mesh()
	for key in groups:
		var chunk=MultiMeshInstance3D.new()
		var set0=MultiMesh.new()
		set0.transform_format=MultiMesh.TRANSFORM_3D
		set0.mesh=mesh
		var trees=groups[key]
		set0.instance_count=trees.size()
		for j in trees.size():set0.set_instance_transform(j,trees[j])
		chunk.multimesh=set0
		chunk.material_override=material
		chunk.position=Vector3(key.x*164.+82.,0.,key.y*164.+82.)
		chunk.extra_cull_margin=.52
		parent.add_child(chunk)
		clusters.append(chunk)
	groups.clear()
	quality(1)
func quality(q):
	material.set_shader_parameter("wind",q!=0)
	for item in clusters:
		item.cast_shadow=int(q==2)
		item.visibility_range_end=[310.,505.,673.][q]
