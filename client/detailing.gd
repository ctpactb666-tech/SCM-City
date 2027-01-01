extends RefCounted

# Per-body rear plane, waist height, width to the light centres, roof and door skin.
const FIT={
	0:[2.38,.83,.62,1.414,.952],
	1:[2.43,1.01,.64,1.804,.983],
	2:[2.31,.86,.744,1.218,1.096],
	6:[2.735,1.055,.616,1.942,1.019],
	7:[2.22,1.149,.585,2.105,.975],
	10:[2.31,.659,.61,1.334,1.017]}
static func contact(a,car,width,length):
	var shadow=MeshInstance3D.new()
	shadow.name="Contact"
	shadow.mesh=PlaneMesh.new()
	shadow.mesh.size=Vector2(width*1.41,length*1.22)
	if not a.cache.has("underbody"):
		var m=ShaderMaterial.new()
		m.shader=Shader.new()
		m.shader.code="""shader_type spatial;
render_mode unshaded,depth_draw_never;
void fragment(){
 vec2 d=abs(UV*2.-1.);
 float shell=max(d.x,d.y)+.11*min(d.x,d.y);
 vec2 p=(d-vec2(.55,.53))*vec2(1.,1.72);
 ALBEDO=vec3(.008,.015,.029);
 ALPHA=min(.93,.65*(1.-smoothstep(.41,1.,shell))+.54*(1.-smoothstep(.06,.29,length(p))));
}"""
		a.cache["underbody"]=m
	shadow.material_override=a.cache["underbody"]
	shadow.cast_shadow=0
	shadow.visibility_range_end=55.
	shadow.position.y=.008
	car.add_child(shadow)
	return shadow
static func build(a,car,k,road):
	var fit=FIT[k]
	var z=fit[0]
	var y=fit[1]
	var x=fit[2]
	contact(a,car,fit[4]*2.,z*2.)
	if road:return
	var lights=[]
	if k<3:
		for node in car.find_children("*","MeshInstance3D",true,false):
			for i in node.mesh.get_surface_count():
				var mat=node.mesh.surface_get_material(i)
				if mat and mat.resource_name in ["lamp","rear"]:
					var lens=node.get_surface_override_material(i).duplicate()
					node.set_surface_override_material(i,lens)
					lights.append([lens,mat.resource_name=="rear"])
	else:
		for sign_x in [-1,1]:
			for j in 9:
				a.box(Vector3(x*sign_x+(j-4)*.045,y,z+.069),Vector3(.037,.042,.008),Color.WHITE)
		var rear=a.part(car)
		rear.material_override=a.bulb_material("ff2c16").duplicate()
		rear.name="BrakeLED"
		rear.hide()
		for s in [-1,1]:
			var p=Vector3(s*x*1.025,.46 if k==10 else y-.07,-z-.077)
			if k==7:a.tube(p+Vector3.FORWARD*.061,.058,.018,Color.WHITE,Basis(Vector3.RIGHT,PI*.5),20)
			else:for j in [-1,1]:a.link(p+Vector3(-s*.154,j*.029,0),p+Vector3(s*.162,j*.029+.019,0),.014,Color.WHITE)
		var front=a.part(car)
		front.name="RunningLights"
		front.material_override=a.bulb_material("def8ff")
		front.hide()
	car.set_meta("lenses",lights)
	# Recessed plate bracket and twin reversing lamps.
	var at=Vector3(0,[.455,.631,.416,0.,0.,0.,.572,.572,0.,0.,.341][k],z+.057)
	if k==7:at.x=-.57
	a.box(at,Vector3(.54,.154,.034),Color("111820"))
	a.box(at+Vector3.BACK*.019,Vector3(.5,.123,.01),Color("e1e4dc"))
	for s in [-1,1]:
		a.box(at+Vector3(.306*s,0,0),Vector3(.077,.061,.027),Color("48494a"))
		a.tube(at+Vector3(.235*s,0,.026),.009,.008,Color("3b444a"),Basis(Vector3.RIGHT,PI*.5))
	a.part(car)
	a.signboard(at+Vector3.BACK*.03,"SCM  %03d"%(107+41*k),Color("172333"),0.,car,.00166)
	var plate=car.get_child(-1)
	plate.outline_size=0
	plate.visibility_range_end=18.
	for s in [-1,1]:a.box(at+Vector3(.306*s,0,.015),Vector3(.065,.049,.008),Color.WHITE)
	var rev=a.part(car)
	rev.name="Reverse"
	rev.material_override=a.bulb_material("ecfdff")
	rev.hide()
static func lamps(car,brake,reverse,night):
	var mask=int(brake)+int(reverse)*2+int(night)*4
	if car.get_meta("lighting",-1)==mask:return
	car.set_meta("lighting",mask)
	car.get_node("Reverse").visible=reverse
	if car.has_node("BrakeLED"):
		car.get_node("BrakeLED").visible=brake or night
		car.get_node("BrakeLED").material_override.albedo_color=Color("ff2c16") if brake else Color("be1520")
		car.get_node("RunningLights").visible=night
	for entry in car.get_meta("lenses"):
		var intensity=(3. if brake else (.86 if night else .15)) if entry[1] else (1.84 if night else .28)
		entry[0].set_shader_parameter("light",intensity)
static func livery(a,car,k):
	var fit=FIT[k]
	for q in car.find_children("*","MeshInstance3D",true,false):
		if q.material_override is ShaderMaterial and q.material_override.shader==a.cache.get("enamel").shader:
			q.material_override=q.material_override.duplicate()
			q.material_override.set_shader_parameter("service",true)
		for j in q.mesh.get_surface_count():
			var m=q.mesh.surface_get_material(j)
			if m and m.resource_name=="paint":
				var white=q.get_surface_override_material(j).duplicate()
				white.set_shader_parameter("tint",Color("a7bbd0"))
				q.set_surface_override_material(j,white)
	var y=fit[3]+.042
	var h=fit[1]-.04
	for s in [-1,1]:
		a.box(Vector3(.418*s,y-.046,0),Vector3(.083,.103,.15),Color("111b28"))
		var p=Vector3(s*fit[4],h,0)
		a.box(p,Vector3(.04,.226,2.32),Color("0c428e"))
		a.box(p+Vector3.UP*.15,Vector3(.042,.018,2.33),Color("155ca1"))
		a.signboard(p+Vector3(.026*s,0,0),"ПОЛИЦИЯ",Color.WHITE,s*PI/2,car,.0036)
	return y

# Only swap the shell. Wheels, lights and service markings retain their transforms.
static func prepare(traffic,fine):
	var shell=traffic.get_node_or_null("Shell")
	var detail=fine.get_node_or_null("Shell")
	if not shell or not detail or shell.mesh.get_surface_count()!=detail.mesh.get_surface_count():return
	for j in shell.mesh.get_surface_count():
		if shell.mesh.surface_get_material(j).resource_name!=detail.mesh.surface_get_material(j).resource_name:return
	traffic.set_meta("lod_shell",[shell,shell.mesh,detail.mesh])
static func distance_lod(car,distance2):
	if not car.has_meta("lod_shell"):return
	var m=car.get_meta("lod_shell")
	var near=distance2<324. if m[0].mesh==m[1] else distance2<576.
	var target=m[2] if near else m[1]
	if m[0].mesh!=target:m[0].mesh=target
