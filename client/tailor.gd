extends RefCounted

# Crown measurements in bind space. Front is +Z before the avatar's root rotation.
const FIT=[
	[1.814,.012,.109,.137],[1.739,-.052,.101,.136],
	[1.806,.014,.1,.132],[1.81,.018,.104,.133],
	[1.734,-.045,.106,.133],[1.815,.013,.105,.134],
	[1.745,-.047,.101,.137],[1.806,.009,.112,.14],[1.71,-.04,.104,.135]]
static func crown(t,h):
	var q=pow(maxf(.0001,1.-pow(h,2.4)),.43)
	return Vector3(sin(t)*q,h*.119+.007*cos(t)*(1.-h),cos(t)*q-.029*h)
static func fit(a,sk,index,look):
	var data=FIT[index]
	var center=Vector3(0,data[0]-.102+[.003,.022,.005,.009,.019,.007,.012,.007,.033][index],data[1])
	var shape=Vector3(data[2],1.,data[3])
	var node=BoneAttachment3D.new()
	node.name="Ballcap"
	node.bone_name="mixamorig_Head"
	sk.add_child(node)
	var c=Color(a.FABRICS[3][look])
	var thread=c.lightened(.23)
	var edge=c.darkened(.41)
	var key="TailoredCap_%d_%d"%[index,look]
	if not a.cache.has(key):
		for j in 48:
			var t=TAU*j/48.
			var u=TAU*(j+1)/48.
			for i in 10:
				var h=sin(i*PI/20.)
				var end=sin((i+1)*PI/20.)
				var p=crown(t,h)*shape
				var q=crown(u,h)*shape
				var r=crown(u,end)*shape
				var s=crown(t,end)*shape
				a.quad(p,q,r,s,c,(q-p).cross(s-p).normalized())
				if j%8==0:a.link(p,s,.0009,thread,5)
			a.link(crown(t,0.)*shape,crown(u,0.)*shape,.0029,edge,6)
			if j%8==0:a.blob(crown(t,.644)*shape,Vector3.ONE*.004,edge,6)
		for j in 36:
			var pts=[]
			for side in [j,j+1]:
				var x=(side/18.-1.)
				var z=shape.z*sqrt(1.-.695*x*x)-.008
				var end=z+.014+.073*pow(1.-x*x,.56)
				pts.append([Vector3(x*shape.x*.823,.009-.013*x*x,z),Vector3(x*shape.x*.859,.007-.022*x*x,end)])
			var p=pts[0][0]
			var q=pts[1][0]
			var r=pts[1][1]
			var s=pts[0][1]
			var dy=Vector3.UP*.0046
			a.quad(p,q,r,s,c,(s-p).cross(q-p).normalized())
			a.quad(p-dy,q-dy,r-dy,s-dy,edge,Vector3.DOWN)
			a.quad(s,r,r-dy,s-dy,thread,Vector3.BACK)
			for k in [.86,.93]:a.link(p.lerp(s,k),q.lerp(r,k),.00068,thread,5)
		a.tube(Vector3.UP*.12,.0084,.006,c,Basis.IDENTITY,14)
		for s in [-1,1]:
			var p=Vector3(.022*s,.058,shape.z*.933)
			a.link(p,p+Vector3(-s*.022,-.019,.008),.003,Color("efecdc"),6)
	var cap=a.part(node,Vector3.ZERO,key)
	cap.name="CrownAndVisor"
	cap.transform=sk.get_bone_global_rest(sk.find_bone(node.bone_name)).affine_inverse()*Transform3D(Basis.IDENTITY,center)
	compress(sk,center,shape)
	if index==6:trim(sk,index,false)
static func compress(sk,center,shape):
	for piece in sk.get_children():
		if not piece is MeshInstance3D or piece.name!="Hair":continue
		var src=piece.mesh
		var mesh=ArrayMesh.new()
		for i in src.get_surface_count():
			var data=src.surface_get_arrays(i)
			var vertices=data[Mesh.ARRAY_VERTEX]
			for k in vertices.size():
				var v=vertices[k]-center
				if v.y<-.028:continue
				var mask=smoothstep(-.028,.002,v.y)
				var h=minf(.102,v.y)
				var norm=Vector2(v.x/shape.x,v.z/shape.z).length()
				var taper=.932*sqrt(1.-pow(maxf(h,0.)/.12,2.))
				var factor=minf(1.,taper/maxf(norm,.01))
				vertices[k]=center+v.lerp(Vector3(v.x*factor,h,v.z*factor),mask)
			data[Mesh.ARRAY_VERTEX]=vertices
			mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,data)
			mesh.surface_set_material(i,src.surface_get_material(i))
		piece.mesh=mesh

# The opaque centre of the stock ponytail and bun is part of the head surface.
# Fold it inside the hairline on a private copy. Keep the rig and face UVs.
static func trim(sk,index,custom=true):
	if index!=6 and (index!=1 or not custom):return
	var body=sk.get_node_or_null("Body")
	if not body or body.has_meta("trimmed"):return
	var src=body.mesh
	var mesh=ArrayMesh.new()
	for i in src.get_surface_count():
		var data=src.surface_get_arrays(i)
		var points=data[Mesh.ARRAY_VERTEX]
		for k in points.size():
			var p=points[k]
			if index==1 and p.z<-.109:
				var amount=smoothstep(.109,.151,-p.z)
				points[k]=p.lerp(Vector3(.61*p.x,1.569+(p.y-1.569)*.29,-.117),amount)
			elif index==6 and p.y>1.635 and p.z<-.092:
				var amount=smoothstep(1.635,1.712,p.y)*smoothstep(.092,.161,-p.z)
				points[k]=p.lerp(Vector3(.8*p.x,1.671+(p.y-1.69)*.55,-.118),amount)
		data[Mesh.ARRAY_VERTEX]=points
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,data)
		mesh.surface_set_material(i,src.surface_get_material(i))
	body.mesh=mesh
	body.set_meta("trimmed",true)
