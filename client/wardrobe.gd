extends RefCounted

# Private, non-executable buffers. Geometry is already retargeted to the local rest pose.
const PATH="res://mods/wardrobe.scm"
const SCREENS="res://mods/screens.scm"
var sections=[]
var bind_skin
var wallpapers=[]
static func open(path):
	if not FileAccess.file_exists(path):return []
	var file=FileAccess.open(path,FileAccess.READ)
	if not file:return []
	var size=file.get_32()
	if size<1 or size>65536:return []
	var header=JSON.parse_string(file.get_buffer(size).get_string_from_utf8())
	return [file,file.get_position(),header] if header else []

static func buffer(pack,pair):
	pack[0].seek(pack[1]+int(pair[0]))
	return pack[0].get_buffer(int(pair[1]))

static func texture(pack,pair):
	var img=Image.new()
	if img.load_webp_from_buffer(buffer(pack,pair))!=OK:return null
	if img.get_width()>1024:img.resize(1024,1024,Image.INTERPOLATE_TRILINEAR)
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)

func screen(id):
	if id<=0:return null
	if not wallpapers:
		var pack=open(SCREENS)
		if pack:
			for pair in pack[2]:wallpapers.append(texture(pack,pair))
	return wallpapers[id-1] if id<=wallpapers.size() else null

func build(sk):
	var pack=open(PATH)
	if not pack:return false
	var skin=Skin.new()
	for bone in pack[2].names:
		var idx=sk.find_bone("mixamorig_"+bone)
		if idx<0:return false
		skin.add_bind(idx,sk.get_bone_global_rest(idx).affine_inverse())
	var parts=[]
	for desc in pack[2].surfaces:
		var arrays=[]
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX]=buffer(pack,desc[2]).to_vector3_array()
		arrays[Mesh.ARRAY_NORMAL]=buffer(pack,desc[3]).to_vector3_array()
		arrays[Mesh.ARRAY_TEX_UV]=buffer(pack,desc[4]).to_vector2_array()
		arrays[Mesh.ARRAY_BONES]=buffer(pack,desc[5]).to_int32_array()
		arrays[Mesh.ARRAY_WEIGHTS]=buffer(pack,desc[6]).to_float32_array()
		arrays[Mesh.ARRAY_INDEX]=buffer(pack,desc[7]).to_int32_array()
		if desc[0]=="uppr":
			var masks=PackedColorArray()
			for vertex in arrays[Mesh.ARRAY_VERTEX]:
				var shoes=1.-smoothstep(.129,.173,vertex.y)
				var upper=smoothstep(.81,.985,vertex.y)
				var trouser=(1.-shoes)*(1.-smoothstep(.84,.93,vertex.y))*(1.-smoothstep(.29,.393,absf(vertex.x)))
				masks.append(Color(upper,trouser,shoes))
			arrays[Mesh.ARRAY_COLOR]=masks
		var mesh=ArrayMesh.new()
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
		var materials=[]
		for pair in desc[1]:
			var mat=StandardMaterial3D.new()
			mat.albedo_texture=texture(pack,pair)
			if not mat.albedo_texture:return false
			mat.cull_mode=BaseMaterial3D.CULL_DISABLED
			mat.roughness=.74
			if desc[0]=="hair":
				mat.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
				mat.alpha_scissor_threshold=.4
			materials.append(mat)
		parts.append([desc[0],mesh,materials])
	sections=parts
	bind_skin=skin
	return true

func dress(sk,look):
	if not sections and not build(sk):return
	for old in sk.get_children():
		if old is MeshInstance3D:old.free()
	for part in sections:
		var obj=MeshInstance3D.new()
		obj.name="Hair" if part[0]=="hair" else "Bundle_"+part[0]
		obj.mesh=part[1]
		obj.skin=bind_skin
		obj.skeleton=NodePath("..")
		obj.material_override=part[2][1 if part[2].size()>1 and look[0]>=2 else 0]
		if part[0]=="uppr":
			var cloth=ShaderMaterial.new()
			cloth.shader=preload("res://cloth.gdshader")
			cloth.set_shader_parameter("diffuse",obj.material_override.albedo_texture)
			cloth.set_shader_parameter("original",look[0]==0)
			for k in 3:cloth.set_shader_parameter(["jacket","denim","footwear"][k],Color(preload("res://art.gd").FABRICS[k][look[k]]))
			obj.material_override=cloth
		obj.custom_aabb=AABB(Vector3(-1,-.4,-1),Vector3(2,2.7,2))
		sk.add_child(obj)
