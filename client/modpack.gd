extends RefCounted

# A mobile mesh stream contains only vertex buffers, materials and images.
# Nothing from the source archives is executed.
static func block(f,base,pair):
	f.seek(base+int(pair[0]))
	return f.get_buffer(int(pair[1]))

static func read_model(id):
	var f=FileAccess.open("res://mods/"+id+".scm",FileAccess.READ)
	if not f:return null
	var size=f.get_32()
	if size<=0 or size>1048576:return null
	var data=JSON.parse_string(f.get_buffer(size).get_string_from_utf8())
	if not data is Dictionary or data.get("id")!=id:return null
	var base=f.get_position()
	var root=Node3D.new()
	root.name=id
	var textures={}
	var finishes={}
	var bounds
	for section in data.sections:
		var part=root.get_node_or_null(NodePath(section[0]))
		if not part:
			part=MeshInstance3D.new()
			part.name=section[0]
			var xyz=data.pivots[section[0]]
			part.position=Vector3(xyz[0],xyz[1],xyz[2])
			part.set_meta("pivot",part.position)
			if section[0].begins_with("wheel_"):part.set_meta("radius",clampf(part.position.y-data.floor,.19,.95))
			part.mesh=ArrayMesh.new()
			root.add_child(part)
		var a=[]
		a.resize(Mesh.ARRAY_MAX)
		a[Mesh.ARRAY_VERTEX]=block(f,base,section[2]).to_vector3_array()
		a[Mesh.ARRAY_NORMAL]=block(f,base,section[3]).to_vector3_array()
		a[Mesh.ARRAY_TEX_UV]=block(f,base,section[4]).to_vector2_array()
		a[Mesh.ARRAY_INDEX]=block(f,base,section[5]).to_int32_array()
		part.mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,a)
		var key=section[1]
		if not finishes.has(key):
			var m=StandardMaterial3D.new()
			m.cull_mode=BaseMaterial3D.CULL_DISABLED
			m.albedo_color=Color(key[0])
			m.metallic=key[2]
			m.roughness=key[3]
			if m.roughness<.42 and m.metallic>.12:
				m.clearcoat_enabled=true
				m.clearcoat=.63
				m.clearcoat_roughness=.18
			var name=key[1]
			if data.images.has(name):
				if not textures.has(name):
					var im=Image.new()
					var bytes=block(f,base,data.images[name])
					var decoded=im.load_png_from_buffer(bytes) if bytes[0]==137 else im.load_jpg_from_buffer(bytes)
					if decoded==OK:
						im.generate_mipmaps()
						textures[name]=ImageTexture.create_from_image(im)
				m.albedo_texture=textures.get(name)
			if name=="" and key[2]>.2:
				var clear=ShaderMaterial.new()
				clear.shader=preload("res://autopaint.gdshader")
				clear.set_shader_parameter("tint",Color(key[0]))
				clear.set_shader_parameter("gloss",clampf(1.09-key[3],.48,1.))
				finishes[key]=clear
			else:finishes[key]=m
		part.mesh.surface_set_material(part.mesh.get_surface_count()-1,finishes[key])
	for part in root.get_children():
		var box=part.transform*part.mesh.get_aabb()
		bounds=box if bounds==null else bounds.merge(box)
	root.set_meta("bounds",bounds)
	root.position.y=-data.floor
	root.set_meta("ground_lift",root.position.y)
	return root
