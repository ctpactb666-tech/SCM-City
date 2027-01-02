extends RefCounted

# Imported assets are optional in the public build. Local tree batches share
# one mesh and texture set per species, even on repeated district templates.
const Pack=preload("res://modpack.gd")
var templates={}
var block=""
var planted={}
var models={}
var dyes=[]
var batches=[]
var available=FileAccess.file_exists("res://mods/poplar.scm")
var focus=Vector3.INF
var active=[]
var forests=[]
var pools={}
var quality=1

func record(p):
	if not available or block=="":return false
	if not templates.has(block):templates[block]=[]
	templates[block].append(p)
	return true

func put(id,p,h,az):
	if not available:return
	var tile=Vector2i(floori(p.x/280.),floori(p.z/280.))
	if not planted.has(tile):planted[tile]={}
	if not planted[tile].has(id):planted[tile][id]=[]
	planted[tile][id].append(Transform3D(Basis(Vector3.UP,az).scaled(Vector3.ONE*h*.1),p))

func scatter(code,offset):
	block=""
	for p in templates.get(code,[]):
		var spot=p+offset
		var seed_value=sin(spot.x*.332+spot.z*.678)
		put("poplar",spot,7.99+seed_value*1.31,spot.x+.3*spot.z)

func mesh(id):
	if not models.has(id):
		var tree=Pack.read_model(id)
		if not tree:return null
		var model=tree.get_child(0).mesh
		for i in model.get_surface_count():
			var old=model.surface_get_material(i)
			var shader=ShaderMaterial.new()
			shader.shader=preload("res://canopy.gdshader")
			shader.set_shader_parameter("diffuse",old.albedo_texture)
			shader.set_shader_parameter("leaves",i>0 or model.get_surface_count()==1 or (id=="palm_sm_01a" and i==0))
			model.surface_set_material(i,shader)
			dyes.append(shader)
		models[id]=model
		tree.free()
	return models[id]

func group(parent,id,number):
	var model=mesh(id)
	if not model:return null
	var island=MultiMeshInstance3D.new()
	var batch=MultiMesh.new()
	batch.transform_format=MultiMesh.TRANSFORM_3D
	batch.mesh=model
	batch.instance_count=number
	island.multimesh=batch
	island.extra_cull_margin=.52
	island.name=id.capitalize().replace(" ","")
	parent.add_child(island)
	return island

func finish(parent,clusters):
	if not available:return
	for tile in planted:
		for id in planted[tile]:
			var values=planted[tile][id]
			var patch=group(parent,id,values.size())
			if not patch:continue
			patch.position=Vector3(tile.x*280.+140.,0.,tile.y*280.+140.)
			patch.cast_shadow=int(id=="poplar")
			for i in values.size():
				var tf=values[i]
				tf.origin-=patch.position
				patch.multimesh.set_instance_transform(i,tf)
			batches.append(patch)
	planted.clear()
	for id in ["cedar","poplar"]:
		var near=group(parent,id,18)
		if not near:continue
		pools[id]=near.multimesh
		near.multimesh.visible_instance_count=0
		near.cast_shadow=0
	for cluster in clusters:
		var positions=[]
		for j in cluster.multimesh.instance_count:positions.append(cluster.multimesh.get_instance_transform(j))
		forests.append([cluster,positions])

func detail(q):
	quality=q
	focus=Vector3.INF
	for node in batches:node.visibility_range_end=[166.,266.,366.][q]

func wind(season,gust):
	for dye in dyes:
		dye.set_shader_parameter("season",season)
		dye.set_shader_parameter("gust",gust)

func update(camera):
	if pools.size()!=2 or camera.distance_squared_to(focus)<25.:return
	focus=camera
	# Keep the far canopy in place. Swap only the nearest individual trunks,
	# with a hard cap on both the number of cedars and close triangles.
	for item in active:item[1].set_instance_transform(item[2],item[3])
	active.clear()
	var candidates=[]
	var r2=[24.*24.,49.*49.,69.*69.][quality]
	for pair in forests:
		var node=pair[0]
		if Vector2(node.position.x-camera.x,node.position.z-camera.z).length_squared()>190.*190.:continue
		for i in pair[1].size():
			var t=pair[1][i]
			var dist=camera.distance_squared_to(node.position+t.origin)
			if dist<r2:candidates.append([dist,node.multimesh,i,t,node.position])
	candidates.sort_custom(func(a,b):return a[0]<b[0])
	var n={"cedar":0,"poplar":0}
	for item in candidates:
		var tf=item[3]
		tf.origin+=item[4]
		var id="cedar" if tf.origin.y>10. or sin(tf.origin.x*2.+tf.origin.z)>.28 else "poplar"
		if n[id]>=([1,3,5][quality] if id=="cedar" else 18):continue
		pools[id].set_instance_transform(n[id],tf)
		n[id]+=1
		var off=item[3]
		off.basis=Basis.IDENTITY.scaled(Vector3.ONE*.0001)
		off.origin.y-=.91
		item[1].set_instance_transform(item[2],off)
		active.append(item)
	for id in pools:pools[id].visible_instance_count=n[id]

