extends RefCounted

# A continuous height field is split for frustum culling. All LODs reference
# the exact same edge samples, so adjoining patches can switch independently.
const CHUNK=96
static func indices(width,height,stride):
	var ids=PackedInt32Array()
	for row in range(0,height-1,stride):
		var h=mini(stride,height-1-row)
		for col in range(0,width-1,stride):
			var w=mini(stride,width-1-col)
			var a=row*width+col
			var b=a+h*width
			var c=b+w
			var d=a+w
			if stride==1 or (row>0 and col>0 and col+w<width-1 and row+h<height-1):
				ids.append_array(PackedInt32Array([a,b,d,d,b,c]))
				continue
			# The outer ring is a triangle fan. At a 1-cell end strip the
			# entire strip stays full-resolution, including the shared corner.
			if w==1 or h==1:
				for x in w:
					for z in h:
						var k=a+x+z*width
						ids.append_array(PackedInt32Array([k,k+width,k+1,k+1,k+width,k+width+1]))
				continue
			var middle=a+(h/2)*width+w/2
			var ring=PackedInt32Array([a])
			if col==0:
				for k in range(1,h):ring.append(a+k*width)
			ring.append(b)
			if row+h==height-1:
				for k in range(1,w):ring.append(b+k)
			ring.append(c)
			if col+w==width-1:
				for k in range(1,h):ring.append(c-k*width)
			ring.append(d)
			if row==0:
				for k in range(1,w):ring.append(d-k)
			ring.append(a)
			for k in ring.size()-1:
				ids.append_array(PackedInt32Array([middle,ring[k],ring[k+1]]))
	return ids

static func build(root,points,width,height,material,seasonal):
	var normals=PackedVector3Array()
	normals.resize(width*height)
	for j in height:
		for i in width:
			var k=i+width*j
			var dx=points[k+int(i<width-1)]-points[k-int(i>0)]
			var dz=points[k+width*int(j<height-1)]-points[k-width*int(j>0)]
			var n=dx.cross(dz).normalized()
			normals[k]=n if n.y>0. else -n
	var patterns={}
	for y in range(0,height-1,CHUNK):
		for x in range(0,width-1,CHUNK):
			var w=mini(width-x,CHUNK+1)
			var h=mini(height-y,CHUNK+1)
			var shape=Vector2i(w,h)
			if not patterns.has(shape):
				patterns[shape]=[indices(w,h,1),{.46:indices(w,h,2),1.16:indices(w,h,4)}]
			var v=PackedVector3Array()
			var n=PackedVector3Array()
			for j in h:
				var p=(y+j)*width+x
				v.append_array(points.slice(p,p+w))
				n.append_array(normals.slice(p,p+w))
			var arrays=[]
			arrays.resize(Mesh.ARRAY_MAX)
			arrays[Mesh.ARRAY_VERTEX]=v
			arrays[Mesh.ARRAY_NORMAL]=n
			arrays[Mesh.ARRAY_INDEX]=patterns[shape][0]
			var patch=MeshInstance3D.new()
			patch.mesh=ArrayMesh.new()
			patch.mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays,[],patterns[shape][1])
			patch.material_override=material
			patch.cast_shadow=0
			root.add_child(patch)
			if seasonal:patch.add_to_group("summits")
