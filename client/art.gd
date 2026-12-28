extends RefCounted

var mesh = SurfaceTool.new()
var paint = StandardMaterial3D.new()
var cache = {}
var rng = RandomNumberGenerator.new()
var scene
func _init(parent):
	scene = parent
	rng.seed=707
	paint.vertex_color_use_as_albedo=true
	paint.cull_mode=BaseMaterial3D.CULL_DISABLED
	paint.roughness=0.82
	mesh.begin(Mesh.PRIMITIVE_TRIANGLES)

func tri(a,b,c,col,n):
	mesh.set_color(col)
	mesh.set_normal(n)
	mesh.add_vertex(a)
	mesh.add_vertex(b)
	mesh.add_vertex(c)
func quad(a,b,c,d,col,n):
	tri(a,b,c,col,n)
	tri(a,c,d,col,n)
func box(p,s,col,rot=Basis.IDENTITY,top=1.0):
	var x=rot.x*s.x*.5
	var y=rot.y*s.y*.5
	var z=rot.z*s.z*.5
	var t=x*top
	var f=z*top
	var a=p-y-x-z
	var b=p-y+x-z
	var c=p-y+x+z
	var d=p-y-x+z
	var e=p+y-t-f
	var g=p+y+t-f
	var h=p+y+t+f
	var j=p+y-t+f
	quad(e,g,h,j,col,rot.y)
	quad(d,c,b,a,col,-rot.y)
	quad(a,b,g,e,col,-rot.z)
	quad(c,d,j,h,col,rot.z)
	quad(d,a,e,j,col,-rot.x)
	quad(b,c,h,g,col,rot.x)

func tube(p,r,ht,col,rot=Basis.IDENTITY,sides=10,r2=-1.):
	if r2<0:r2=r
	var top=p+rot.y*ht*.5
	var bot=p-rot.y*ht*.5
	for i in sides:
		var a=rot*Vector3(sin(TAU*i/sides),0,cos(TAU*i/sides))
		var b=rot*Vector3(sin(TAU*(i+1)/sides),0,cos(TAU*(i+1)/sides))
		quad(bot+a*r,top+a*r2,top+b*r2,bot+b*r,col,(a+b).normalized())
		tri(top,top+a*r2,top+b*r2,col,rot.y)
		tri(bot,bot+b*r,bot+a*r,col,-rot.y)
func part(parent,pos=Vector3.ZERO,key=""):
	var mi=MeshInstance3D.new()
	if cache.has(key):
		mi.mesh=cache[key]
	else:
		mi.mesh=mesh.commit()
		if key!="":cache[key]=mi.mesh
		mesh.clear()
		mesh.begin(Mesh.PRIMITIVE_TRIANGLES)
	mi.material_override=paint
	parent.add_child(mi)
	mi.position=pos
	return mi
func palm(p,height):
	var head=p+Vector3(0,height,0)
	tube(p+Vector3(0,height*.5,0),.24,height,Color("965c40"),Basis.IDENTITY,7,.14)
	for k in 6:
		tube(head-Vector3(0,.35*k,0),.22,.13,Color("644435"),Basis.IDENTITY,6)
	for i in 12:
		var u=Vector3(sin(i*2.4),0,cos(i*2.4))
		var w=u.cross(Vector3.UP)
		var a=head+u*1.35+Vector3.UP*(1.15-i*.095)
		var b=a+u*(1.6+i*.05)-Vector3.UP*(1+i*.12)
		var col=[Color("449a56"),Color("79be4d"),Color("21865b"),Color("90c957")][i%4]
		var l=a-w*.58-Vector3.UP*.25
		var r=a+w*.58-Vector3.UP*.25
		quad(head,l,b,a,col,Vector3.UP)
		quad(head,a,b,r,col.darkened(.17),Vector3.UP)

func building(p,h,style):
	var wall=[Color("f8ce98"),Color("ed9072"),Color("ffefcf"),Color("73c6c4"),Color("d9d4db"),Color("ffc075")][style%6]
	var glass=Color("22516b") if h<30 else Color("367796")
	var w=29.
	box(p+Vector3(0,h/2.,0),Vector3(w,h,w),wall)
	box(p+Vector3(0,h,0),Vector3(w+.8,.55,w+.8),Color("fff0cc"))
	box(p+Vector3(2,h+1.5,4),Vector3(11,3,7),wall.darkened(.16))
	for side in 4:
		var r=Basis(Vector3.UP,side*PI/2)
		var front=p+r*Vector3(0,0,w/2)
		box(front+Vector3.UP*1.95,Vector3(w,3.8,.14),Color("153349"),r)
		for a in range(-14,15,4):
			box(front+r*Vector3(a,2,.15),Vector3(.29,4,.34),Color("eed7b9"),r)
		box(front+r*Vector3(0,4,.65),Vector3(w+.1,.44,1.9),Color("fdedce"),r)
		box(front+r*Vector3(0,3.67,1.49),Vector3(w,.29,.2),[Color("ff7254"),Color("2be0cf"),Color("ffc55a")][style%3],r)
		for k in range(5,int(h)-1,4):
			box(front+Vector3.UP*(k+1),Vector3(w-1.6,2.38,.14),glass,r)
			box(front+r*Vector3(0,k+1.81,.08),Vector3(w-1.6,.59,.03),Color("659bb6"),r)
			if h<=29:
				box(front+r*Vector3(0,k-.27,.34),Vector3(w-.7,.31,1.1),Color("fff2d6"),r)
		for a in range(-12,13,4):
			box(front+r*Vector3(a,(h+4)/2,.18),Vector3(.45 if h>29 else .91,h-4,.44),wall,r)
func block(k):
	var asphalt=Color("434f63")
	var line=Color("fff7db")
	box(Vector3(48,-.17,48),Vector3(96,.3,96),asphalt)
	box(Vector3(48,.01,48),Vector3(79,.12,79),Color("d6c9b9"))
	box(Vector3(48,.075,48),Vector3(78,.04,78),Color("c4b8ac"))
	for i in 2:
		var r=Basis(Vector3.UP,PI/2*i)
		var start=Vector3(48,0,48)+r*Vector3(0,0,-48)
		for side in [-1,1]:
			box(start+r*Vector3(0,0,.19*side),Vector3(75,.022,.12),Color("f9bb59"),r)
			for j in range(-32,33,8):box(start+r*Vector3(j,0,4.2*side),Vector3(3.7,.02,.15),line,r)
			for j in range(-7,8):box(start+r*Vector3(38*side,.026,j),Vector3(2.6,.02,.52),line,r)
		box(start+r*Vector3(0,0,7.9),Vector3(74,.02,.15),line,r)
	for x in [32,64]:
		for z in [32,64]:
			var h=5+4*rng.randi_range(1,5 if k<5 else 14)
			building(Vector3(x,0,z),float(h),rng.randi_range(0,5))
	for j in [14,37,61,82]:
		palm(Vector3(j,0,85),rng.randf_range(5.3,8.5))
		palm(Vector3(11,0,j),rng.randf_range(5.,8.))
		palm(Vector3(j,0,11),rng.randf_range(5.,8.))
		palm(Vector3(85,0,j),rng.randf_range(6.,8.))
	for x in [10,86]:
		for z in [10,86]:
			var p=Vector3(x,0,z)
			tube(p+Vector3.UP*3.1,.105,6.2,Color("243849"))
			box(p+Vector3(0,6.1,0),Vector3(.6,.65,.6),line)
			box(p+Vector3(0,6.5,0),Vector3(.82,.15,.82),asphalt)
func world():
	for z in range(-8,0):
		for x in range(-5,5):
			var k=rng.randi_range(0,4) if z==-1 else rng.randi_range(1,9)
			var key="block"+str(k)
			if not cache.has(key):block(k)
			var b=part(scene,Vector3(x*96,0,z*96),key)
			b.visibility_range_end=265.
			b.visibility_range_end_margin=30.
	box(Vector3(0,-.55,9),Vector3(960,1.04,18),Color("465164"))
	box(Vector3(0,-.38,14),Vector3(960,.95,11),Color("f4d0a1"))
	box(Vector3(0,-.14,-769),Vector3(960,.24,16),Color("465164"))
	box(Vector3(-480,-.14,-384),Vector3(16,.24,770),Color("465164"))
	for j in range(-476,480,8):
		box(Vector3(j,0,4.2),Vector3(3.7,.02,.15),Color("fff7db"))
		if j%24==4:palm(Vector3(j,0,13.7),7.3)
	for j in range(-480,481,96):
		box(Vector3(j,-.32,21),Vector3(6,.65,9),Color("b67b50"))
		for i in [-2.7,2.7]:
			for l in [19,24]:
				tube(Vector3(j+i,.05,l),.23,1.6,Color("714533"))
	for j in range(-470,480,16):
		box(Vector3(j,.24,18),Vector3(15,.32,.5),Color("ffe3bc"))
	part(scene)
	for i in range(-6,7):
		for p in [Vector3(108*i,0,-850),Vector3(694,0,108*i-336),Vector3(-694,0,108*i-336)]:
			tube(p,120,rng.randf_range(140,205),Color("568092"),Basis.IDENTITY,7,17)
	part(scene)
	for i in range(-5,5):
		var sign=Label3D.new()
		sign.text=["MARINA","SUNSET  HOTEL","CITY  MOTORS","BAHIA","OASIS"][posmod(i,5)]
		sign.pixel_size=.044
		sign.font_size=52
		sign.modulate=Color("fff2bd")
		sign.outline_size=9
		sign.position=Vector3(96*i+32,5.9,-16.63)
		sign.visibility_range_end=100
		scene.add_child(sign)

func vehicle(k):
	var parent=Node3D.new()
	var key="v"+str(k)
	var col=[Color("f35236"),Color("ffc037"),Color("26dcd5"),Color("ff862f"),Color("48cbee"),Color("fbf6df")][k]
	var dark=Color("152335")
	var glass=Color("24465a")
	var white=Color("fffadd")
	if not cache.has(key):
		if k<3:
			var h=[.85,1.18,.69][k]
			var l=[4.2,4.8,4.6][k]
			box(Vector3(0,.45,0),Vector3(2,.31,l),dark)
			box(Vector3(0,h*.5+.29,0),Vector3(2.05,h-.14,l),col,Basis.IDENTITY,.95)
			box(Vector3(0,h+.43,.17),Vector3(1.86,.8 if k==1 else .68,3.22 if k==1 else 2.64),glass,Basis.IDENTITY,.69)
			box(Vector3(0,h+.8,.17),Vector3(1.45,.11,2.33 if k==1 else 1.91),col)
			for side in [-1,1]:
				box(Vector3(side*.79,h+.36,.34),Vector3(.13,.74,.15),dark)
				box(Vector3(side*1.05,h+.22,-.72),Vector3(.26,.17,.27),col)
				for z in [-1,1]:
					var r=Basis(Vector3.FORWARD,PI/2)
					tube(Vector3(side*.94,.4,z*l*.32),.43,.34,Color("0d1926"),r,14)
					tube(Vector3(side*1.12,.4,z*l*.32),.28,.03,Color("9fb5bb"),r,10)
					tube(Vector3(side*1.14,.4,z*l*.32),.17,.03,dark,r,6)
					box(Vector3(side*.67,h*.7+.21,z*l*.499),Vector3(.55,.18,.07),white if z<0 else Color("ff2318"))
			box(Vector3(0,.55,-l/2),Vector3(.86,.25,.06),dark)
			box(Vector3(0,.5,l/2),Vector3(.51,.16,.05),white)
			if k==2:box(Vector3(0,1.15,2),Vector3(2,.1,.35),dark)
		else:
			var l=[5.,7.,13.][k-3]
			var w=[2.3,2.7,4.5][k-3]
			box(Vector3.ZERO,Vector3(w*.71,1.,l*.78),col,Basis.IDENTITY,1.38)
			box(Vector3(0,.5,0),Vector3(w,.2,l*1.1),white)
			box(Vector3(0,.66,0),Vector3(w*.9,.14,l*.98),Color("ca8c5f"))
			box(Vector3(0,.97,.05),Vector3(w*.84,.65,l*.43),white)
			box(Vector3(0,1.5,.05),Vector3(w*.82,.64,l*.42),glass,Basis.IDENTITY,.74)
			box(Vector3(0,1.88,.12),Vector3(w*.69,.14,l*.35),white)
			for j in [-1,1]:
				box(Vector3(j*w*.49,.88,0),Vector3(.08,.27,l),white)
			if k==5:
				box(Vector3(0,2.3,.65),Vector3(2.75,.85,3.8),glass,Basis.IDENTITY,.8)
				box(Vector3(0,2.78,.65),Vector3(2.87,.15,3.83),white)
				tube(Vector3(0,3.42,1),.077,1.4,dark)
				box(Vector3(0,4.2,1),Vector3(1.37,.17,.25),white)
			else:box(Vector3(0,.54,l*.55),Vector3(.68,1.1,.48),dark)
	part(parent,Vector3.ZERO,key)
	return parent

func person(k=0):
	var parent=Node3D.new()
	var jacket=[Color("ff693e"),Color("39cec2"),Color("ffc134"),Color("6b63d9")][k%4]
	var skin=[Color("b26a45"),Color("edb788"),Color("88432f")][k%3]
	var navy=Color("142537")
	var sole=Color("fff0d6")
	var key="p"+str(k)
	if not cache.has(key):
		box(Vector3(0,1.22,0),Vector3(.42,.64,.29),jacket,Basis.IDENTITY,1.27)
		box(Vector3(0,1.51,.02),Vector3(.5,.12,.43),jacket.darkened(.2))
		tube(Vector3(0,1.7,-.02),.20,.38,skin,Basis.IDENTITY,8, .207)
		tube(Vector3(0,1.84,-.015),.247,.2,navy,Basis.IDENTITY,9,.21)
		box(Vector3(0,1.79,-.23),Vector3(.38,.045,.27),navy)
		box(Vector3(0,1.68,-.195),Vector3(.4,.085,.075),navy)
		box(Vector3(0,1.26,.214),Vector3(.38,.48,.19),navy)
		box(Vector3(0,1.19,.3),Vector3(.34,.18,.07),Color("34546a"))
		box(Vector3(0,1.34,.3),Vector3(.17,.045,.04),sole)
	part(parent,Vector3.ZERO,key)
	for i in 4:
		key="joint"+str(k)+"_"+str(i)
		var side=1 if i%2 else -1
		var point=Vector3(.125*side,.94,0)
		if i>=2:point=Vector3(.32*side,1.45,0)
		if not cache.has(key):
			if i<2:
				box(Vector3(0,-.39,0),Vector3(.21,.82,.26),navy)
				box(Vector3(0,-.815,-.044),Vector3(.22,.16,.35),sole)
				box(Vector3(0,-.85,-.045),Vector3(.23,.05,.36),Color("25384c"))
			else:
				box(Vector3(0,-.17,0),Vector3(.18,.42,.26),jacket)
				box(Vector3(0,-.5,-.05),Vector3(.145,.32,.16),skin,Basis(Vector3.RIGHT,.28))
				box(Vector3(0,-.64,-.1),Vector3(.15,.16,.17),navy)
				if i==3:
					box(Vector3(0,-.78,-.125),Vector3(.12,.52,.14),Color("283d52"))
					box(Vector3(0,-.67,-.03),Vector3(.11,.12,.3),navy)
		part(parent,point,key)
	return parent
func drone():
	var dark=Color("22273b")
	var red=Color("ff4936")
	box(Vector3.ZERO,Vector3(1.7,.58,1),dark,Basis.IDENTITY,.7)
	tube(Vector3(0,-.24,0),.55,.29,red)
	for j in [-1,1]:
		box(Vector3(.99*j,.08,0),Vector3(1,.13,.24),dark)
		tube(Vector3(j*1.28,.19,0),.58,.13,red)
		tube(Vector3(j*1.28,.28,0),.47,.07,dark)
	return part(scene)
var sun
var env
func setup():
	sun=DirectionalLight3D.new()
	sun.rotation_degrees=Vector3(-39,-42,0)
	sun.light_color=Color("fff1d9")
	sun.light_energy=.55
	sun.shadow_enabled=true
	sun.directional_shadow_max_distance=95
	sun.directional_shadow_mode=DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	scene.add_child(sun)
	env=Environment.new()
	env.background_mode=Environment.BG_SKY
	env.sky=Sky.new()
	var sky=ProceduralSkyMaterial.new()
	sky.sky_top_color=Color("318dce")
	sky.sky_horizon_color=Color("ffebc8")
	sky.sky_curve=.28
	sky.ground_horizon_color=Color("f8dfbe")
	env.sky.sky_material=sky
	env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color=Color("d4e4ff")
	env.ambient_light_energy=.39
	env.fog_enabled=true
	env.fog_density=.0027
	env.fog_light_color=Color("82bcdc")
	var world_env=WorldEnvironment.new()
	world_env.environment=env
	scene.add_child(world_env)
	var sea=MeshInstance3D.new()
	var sheet=PlaneMesh.new()
	sheet.size=Vector2(1850,1850)
	var mat=ShaderMaterial.new()
	mat.shader=Shader.new()
	mat.shader.code="""shader_type spatial;
render_mode unshaded;
uniform bool evening=false;
varying vec3 pos;
void vertex(){pos=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;}
void fragment(){
 vec2 u=pos.xz;
 float w=sin(u.x*.75+TIME+sin(u.y*1.6))+sin(u.y*4.+TIME*1.4+sin(u.x*.8));
 float v=sin(u.x*.37-TIME*.7+u.y*2.);
 vec3 c=mix(vec3(.015,.66,.68),vec3(.035,.31,.52),smoothstep(20.,95.,u.y));
 c+=.038*w+.025*v+.26*smoothstep(2.46,2.93,w+v);
 c+=vec3(.34)*(1.-smoothstep(19.5,20.3,u.y+.18*w));
 ALBEDO=evening?mix(c*vec3(.82,.51,.86),vec3(1.,.57,.29),.27+.11*w):c;
}"""
	sea.mesh=sheet
	sea.material_override=mat
	sea.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	scene.add_child(sea)
	return sea

func resort():
	var ivory=Color("f6ead1")
	var coral=Color("fa5042")
	var deep=Color("16536b")
	var pier=Vector3(119,0,45)
	box(pier+Vector3(0,-.52,0),Vector3(16,1,16),Color("946044"))
	for x in [-4,4]:
		for z in [-6,6]:
			box(pier+Vector3(x,11,z*.5),Vector3(.58,24,.58),ivory,Basis(Vector3.RIGHT,atan2(-z,22)))
		tube(pier+Vector3(x,22,0),2.3,.7,coral,Basis(Vector3.FORWARD,PI/2))
	part(scene)
	for i in 20:
		var rot=Basis(Vector3.RIGHT,TAU*i/20)
		for s in [-2,2]:
			box(rot*Vector3(s,9,0),Vector3(.16,18,.16),ivory,rot)
			box(rot*Vector3(s,17.77,0),Vector3(.28,.35,5.75),coral,rot)
		box(rot*Vector3(0,18,0),Vector3(5,.3,.3),deep,rot)
		tube(rot*Vector3(0,18,0),1.85,3.8,[coral,deep,Color("efaa39")][i%3],Basis(Vector3.FORWARD,PI/2),8)
		tube(rot*Vector3(0,18,0),1.36,3.93,Color("26516a"),Basis(Vector3.FORWARD,PI/2),8)
	var wheel=part(scene,pier+Vector3.UP*22)
	for i in range(-445,458,28):
		var p=Vector3(i,0,17)
		tube(p+Vector3.UP*1.52,.055,3,deep)
		tube(p+Vector3.UP*2.7,1.9,.78,coral if i%3 else deep,Basis.IDENTITY,8,.08)
		tube(p+Vector3.UP*2.43,1.62,.65,ivory,Basis.IDENTITY,8,.05)
		for j in [-1,1]:
			box(p+Vector3(j,.39,-.25),Vector3(.75,.35,2.1),ivory)
			box(p+Vector3(j,.68,-1.),Vector3(.75,.23,.87),coral,Basis(Vector3.RIGHT,.62))
	part(scene)
	return wheel

func showroom():
	var ivory=Color("eee6d4")
	var navy=Color("123454")
	var mint=Color("32eacf")
	var p=Vector3(0,0,-1600)
	box(p+Vector3(0,-.12,0),Vector3(26,.24,24),Color("63788d"))
	for side in [-1,1]:
		box(p+Vector3(0,4,side*11),Vector3(26,8,.35),navy)
		box(p+Vector3(side*13,4,0),Vector3(.4,8,22),navy)
		for y in [.3,5.6]:
			box(p+Vector3(0,y,side*10.8),Vector3(26,.18,.1),mint)
			box(p+Vector3(side*12.8,y,0),Vector3(.1,.18,22),mint)
		for j in range(-10,11,4):
			box(p+Vector3(side*12.7,3,j),Vector3(.55,6,.45),ivory)
	for i in 3:
		var b=p+Vector3((i-1)*7,0,-2)
		tube(b,3.1,.19,mint,Basis.IDENTITY,24)
		tube(b+Vector3.UP*.1,3.,.15,navy,Basis.IDENTITY,24)
		var car=vehicle(i)
		scene.add_child(car)
		car.position=b+Vector3.UP*.18
		car.rotation.y=PI+.55
	for j in [-1,1]:
		box(p+Vector3(j*1.1,1.9,10.6),Vector3(2.12,3.8,.28),Color("387798"))
		box(Vector3(32+j*1.05,1.8,-17.29),Vector3(2.,3.6,.18),Color("387798"))
		box(Vector3(32+j*.2,1.6,-17.15),Vector3(.085,1.,.12),ivory)
	tube(Vector3(32,.12,-14.5),1.43,.04,mint,Basis.IDENTITY,24)
	part(scene)
	for i in 2:
		var sign=Label3D.new()
		sign.text="SCM    /    M O T O R S" if i==0 else "ВЫХОД"
		sign.position=p+Vector3(0,4.35,-10.65 if i==0 else 10.37)
		sign.rotation.y=i*PI
		sign.font_size=72
		sign.pixel_size=.022 if i==0 else .013
		sign.modulate=mint
		scene.add_child(sign)
