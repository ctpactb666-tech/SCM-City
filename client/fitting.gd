extends RefCounted

# Head and shirt are separate skins in the imported rigs. Adjust only lower
# neck vertices in bind space. Retain the original UVs, weights and materials.
static func prepare(a,sk,index,look):
	var male=index not in [1,4,6]
	var piece=sk.get_node_or_null("Body")
	if not piece:return
	var high=look[0]<2
	var key="Collar_%d_%s"%[index,high]
	if not a.cache.has(key):
		var src=piece.mesh
		var m=ArrayMesh.new()
		for i in src.get_surface_count():
			var data=src.surface_get_arrays(i)
			var v=data[Mesh.ARRAY_VERTEX]
			var low=1.475 if male else 1.382
			for j in v.size():
				var p=v[j]
				var slide=1.-smoothstep(low-.034,low+.046,p.y)
				if p.z>(.02 if male else -.04):
					p.z-=slide*(.038 if high else .013)
					p.x*=1.-.098*slide
					v[j]=p
			data[Mesh.ARRAY_VERTEX]=v
			m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,data)
			var old=src.surface_get_material(i)
			if old is StandardMaterial3D and old.normal_texture:
				var skin=ShaderMaterial.new()
				skin.shader=preload("res://complexion.gdshader")
				skin.set_shader_parameter("skin_map",old.albedo_texture)
				skin.set_shader_parameter("normal_tex",old.normal_texture)
				m.surface_set_material(i,skin)
			else:m.surface_set_material(i,old)
		a.cache[key]=m
	piece.mesh=a.cache[key]

static func textiles(sk):
	for q in sk.get_children():
		if not q is MeshInstance3D or not q.visible:continue
		var m=q.material_override
		if not m is StandardMaterial3D or not m.albedo_texture or not m.normal_texture:continue
		var cloth=ShaderMaterial.new()
		cloth.shader=preload("res://sewn.gdshader")
		cloth.set_shader_parameter("fabric",m.albedo_texture)
		cloth.set_shader_parameter("weave",m.normal_texture)
		cloth.set_shader_parameter("dye",m.albedo_color)
		cloth.set_shader_parameter("leather",q.name=="Shoes")
		q.material_override=cloth

# Pull the original, painted scalp behind the new hairstyle. Preserve the
# forehead, brows, ear rims, eyelids and jaw. This mesh belongs to one avatar.
static func undercut(sk,index,center,dye):
	var part=sk.get_node_or_null("Bundle_head" if index==8 else "Body")
	if not part:return
	var src=part.mesh
	var mesh=ArrayMesh.new()
	for i in src.get_surface_count():
		var data=src.surface_get_arrays(i)
		var points=data[Mesh.ARRAY_VERTEX]
		var mask=PackedColorArray()
		for k in points.size():
			var p=points[k]-center
			var forward=smoothstep(.002,.092,p.z)
			var back=1.-smoothstep(-.05,.031,p.z)
			var line=-.019-.083*back+.088*forward
			if index==4:line-=.034*back
			var hair=smoothstep(line-.012,line+.009,p.y)
			var width=.088 if index in [1,4,6] else .094
			var radius=Vector2(p.x/width,p.z/.112).length()
			var zone=1.-smoothstep(.045,.078,p.z)
			var radial=minf(1.,.91/maxf(.1,radius))
			var shift=clampf(hair+zone*smoothstep(1.,1.16,radius)*smoothstep(-.101,-.04,p.y),0.,1.)
			var fixed=p.lerp(Vector3(p.x*radial,minf(.118,p.y),p.z*radial),shift)
			# The bob and the optional model both carry hair on the head mesh.
			# Collapse the painted shell at the cheek and nape, but not the jaw.
			if index in [4,8]:
				var mask0=smoothstep(.04,.074,absf(p.x))*(1.-smoothstep(.042,.073,p.z))
				mask0=maxf(mask0,1.-smoothstep(-.068,-.04,p.z))
				mask0*=smoothstep(-.143,-.089,p.y)
				fixed=fixed.lerp(Vector3(p.x*.635,maxf(p.y*.51,-.059),p.z*.59),mask0)
				hair=maxf(hair,mask0)
			points[k]=center+fixed
			# This bob has a dark fringe painted onto the actual neck UVs.
			# Mark a broad region, then isolate the dark pixels in the shader.
			var neck=(1.-smoothstep(.032,.066,p.z))*smoothstep(-.153,-.111,p.y) if index==4 else 0.
			mask.append(Color(hair,neck,0))
		data[Mesh.ARRAY_VERTEX]=points
		data[Mesh.ARRAY_COLOR]=mask
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,data)
		var mat=src.surface_get_material(i)
		if mat is ShaderMaterial:
			mat=mat.duplicate()
			mat.set_shader_parameter("roots",dye)
			mat.set_shader_parameter("override_cut",true)
		mesh.surface_set_material(i,mat)
	part.mesh=mesh

