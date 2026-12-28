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
		finish_building(front,r,h,style)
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
	if k<=4:boulevard()
	var asphalt=Color("414959")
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
		if j==61 or j==14:tree(Vector3(j,0,85))
		else:palm(Vector3(j,0,85),rng.randf_range(5.3,8.5))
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
			var k=rng.randi_range(0,4) if z==-1 else rng.randi_range(5,11)
			var key="block"+str(k)
			if not cache.has(key):block(k)
			var b=part(scene,Vector3(x*96,0,z*96),key)
			b.visibility_range_end=265.
			var distant_key="far"+str(k)
			if not cache.has(distant_key):
				for u in [32,64]:
					for v in [32,64]:
						var floors=11+4*posmod(u+v+k,4 if k<5 else 8)
						box(Vector3(u,floors*.5,v),Vector3(28,floors,28),Color("8da8b5"))
						box(Vector3(u,floors+1,v),Vector3(19,2,18),Color("a2b9c9"))
			var far_building=part(scene,Vector3(x*96,0,z*96),distant_key)
			far_building.visibility_range_begin=260.
			far_building.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			b.visibility_range_end_margin=30.
	box(Vector3(0,-.33,-384),Vector3(960,.24,768),Color("5c6872"))
	box(Vector3(0,-.55,9),Vector3(960,1.04,18),Color("414959"))
	box(Vector3(0,-.38,14),Vector3(960,.95,11),Color("f4d0a1"))
	box(Vector3(0,-.14,-769),Vector3(960,.24,16),Color("465164"))
	box(Vector3(-480,-.14,-384),Vector3(16,.24,770),Color("465164"))
	for j in range(-476,480,8):
		box(Vector3(j,0,4.2),Vector3(3.7,.02,.15),Color("fff7db"))
		if j%24==4 and abs(j-119)>5 and abs(j-28)>3:palm(Vector3(j,0,13.7),7.3)
	for j in range(-480,481,96):
		box(Vector3(j,-.32,21),Vector3(6,.65,9),Color("b67b50"))
		for i in [-2.7,2.7]:
			for l in [19,24]:
				tube(Vector3(j+i,.05,l),.23,1.6,Color("714533"))
	for j in range(-470,480,16):
		if abs(j-119)<9:continue
		box(Vector3(j,.24,18),Vector3(15,.32,.5),Color("ffe3bc"))
	part(scene)
	for r in [Basis.IDENTITY,Basis(Vector3.UP,PI/2),Basis(Vector3.UP,-PI/2)]:
		var last=[]
		for j in range(-50,51):
			var x=j*22.
			var ridge=106+42*sin(j*.36)+16*sin(j*.84)+rng.randf_range(-12,12)
			var col=Color("657e86")
			var row=[]
			for z in 4:
				var p=Vector3(x,[-12,ridge*.49,ridge*.91,ridge][z],-516-z*38+rng.randf_range(-9,9))
				row.append(r*p+Vector3(0,0,-384))
			if not last.is_empty():
				for z in 3:
					var n=(row[z]-last[z]).cross(row[z+1]-row[z]).normalized()
					quad(last[z],row[z],row[z+1],last[z+1],col.lightened(.07*z),n)
			last=row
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
			car_body(k,col)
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
	var body=part(parent,Vector3.ZERO,key)
	if k<3:
		body.material_override=car_paint()
		for side in [-1,1]:
			for end in [-1,1]:
				var wheel_key="tire"+str(k)
				if not cache.has(wheel_key):tire(k)
				var wheel=part(parent,Vector3(side*TRACK[k],RADIUS[k],end*AXLE[k]),wheel_key)
				wheel.rotation.y=PI if side<0 else 0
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
	sky.ground_horizon_color=Color("85b6cb")
	sky.ground_bottom_color=Color("5786a1")
	env.sky.sky_material=sky
	env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color=Color("d4e4ff")
	env.ambient_light_energy=.39
	env.fog_enabled=true
	env.fog_sky_affect=.13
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
 float dist=length(pos.xz-CAMERA_POSITION_WORLD.xz);
 float w=sin(u.x*.75+TIME+sin(u.y*1.6))+sin(u.y*4.+TIME*1.4+sin(u.x*.8));
 float v=sin(u.x*.37-TIME*.7+u.y*2.);
 vec3 c=mix(vec3(.015,.66,.68),vec3(.035,.31,.52),smoothstep(20.,95.,u.y));
 c+=(.038*w+.025*v+.26*smoothstep(2.46,2.93,w+v))*(1.-smoothstep(80.,390.,dist));
 c=mix(c,vec3(.18,.48,.66),smoothstep(160.,690.,dist));
 c+=vec3(.34)*(1.-smoothstep(19.5,20.3,u.y+.18*w));
 ALBEDO=evening?mix(c*vec3(.82,.51,.86),vec3(1.,.57,.29),.27+.11*w):c;
}"""
	sea.mesh=sheet
	sea.material_override=mat
	sea.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	scene.add_child(sea)
	return sea

const WHEEL_YAW=-.96
var cabins=[]
var displays=[]
func resort():
	var ivory=Color("f6ead1")
	var coral=Color("fa5042")
	var deep=Color("16536b")
	var pier=Vector3(119,0,45)
	box(Vector3(119,0,28),Vector3(5,.25,20),Color("ad794f"))
	for i in range(19,38):
		box(Vector3(119,.13,i),Vector3(5.,.03,.024),deep)
		for s in [-1,1]:
			if i%2==0:tube(Vector3(119+2.35*s,.64,i),.064,1.22,ivory)
	for s in [-1,1]:
		box(Vector3(119+2.35*s,1.28,28),Vector3(.1,.1,19),ivory)
	box(pier+Vector3(0,1.02,0),Vector3(12,2.1,10),Color("427685"))
	for i in 8:
		box(Vector3(119,.12+i*.25,37+i*.4),Vector3(5,.25,.4),ivory)
	box(pier+Vector3(0,-.52,0),Vector3(16,1,16),Color("946044"))
	var pivot=Basis(Vector3.UP,WHEEL_YAW)
	for x in [-4,4]:
		for z in [-6,6]:
			box(pier+pivot*Vector3(x,11,z*.5),Vector3(.58,22.72,.58),ivory,pivot*Basis(Vector3.RIGHT,atan2(-z,22)))
		tube(pier+pivot*Vector3(x,22,0),2.3,.7,coral,pivot*Basis(Vector3.FORWARD,PI/2))
	part(scene)
	for i in 20:
		var rot=Basis(Vector3.RIGHT,TAU*i/20)
		for s in [-2,2]:
			box(rot*Vector3(s,9,0),Vector3(.16,18,.16),ivory,rot)
			box(rot*Vector3(s,17.77,0),Vector3(.28,.35,5.75),coral,rot)
			box(rot*Vector3(s,18,0),Vector3(.81,.23,.23),deep,rot)
		for s in [-2,2]:
			link(rot*Vector3(s,14.4,0),rot*Vector3(-s,13.66,4.45),.06,ivory)
			link(rot*Vector3(s,16.9,0),rot*Vector3(s,16.1,5.25),.081,ivory)
	tube(Vector3.ZERO,.76,8.48,deep,Basis(Vector3.FORWARD,PI/2),14)
	var wheel=part(scene,pier+Vector3.UP*22)
	wheel.layers=2
	for i in 20:
		var col=[coral,deep,Color("f7ad33"),Color("247988")][i%4]
		var key="cab"+str(i%4)
		if not cache.has(key):
			box(Vector3(0,-1.7,0),Vector3(3.41,.2,2.28),col)
			box(Vector3(0,.66,0),Vector3(3.53,.14,2.38),col)
			for s in [-1,1]:
				box(Vector3(0,-1.36,s*1.07),Vector3(3.41,.78,.12),col)
				box(Vector3(0,-.98,s*1.09),Vector3(3.41,.09,.13),ivory)
				box(Vector3(s*1.64,-1.36,0),Vector3(.11,.78,2.17),col)
				box(Vector3(s*1.64,-.98,0),Vector3(.14,.09,2.19),ivory)
				box(Vector3(s*1.77,.43,0),Vector3(.43,.32,.32),deep)
				for v in [-1,1]:
					box(Vector3(s*1.64,-.17,v*1.06),Vector3(.085,1.82,.085),ivory)
				box(Vector3(0,-1.12,s*.71),Vector3(2.94,.17,.48),deep)
				box(Vector3(0,-1.21,s*1.142),Vector3(3.32,.091,.022),ivory)
		var cabin=part(wheel,Vector3.ZERO,key)
		cabins.append(cabin)
		cabin.position=Basis(Vector3.RIGHT,TAU*i/20)*Vector3(0,-18,0)
	for i in range(-445,458,28):
		if abs(i-119)<6:continue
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
		displays.append(car)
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

const RADIUS=[.347,.435,.371]
const AXLE=[1.32,1.51,1.45]
const TRACK=[.806,.895,.894]
var lacquer
func car_paint():
	if lacquer:return lacquer
	lacquer=ShaderMaterial.new()
	lacquer.shader=Shader.new()
	lacquer.shader.code="""shader_type spatial;
render_mode cull_disabled;
varying vec4 v;
void vertex(){v=COLOR;}
void fragment(){
 vec3 n=normalize(NORMAL);
 vec3 refl=mat3(INV_VIEW_MATRIX)*reflect(-VIEW,n);
 float fr=pow(1.-clamp(dot(n,VIEW),0.,1.),3.);
 float glass=step(.02,v.b-v.r)*step(v.r,.17);
 float light=step(.87,max(v.r,v.b));
 float metal=step(.12,max(v.r,v.b));
 vec3 sky=mix(vec3(.065,.078,.11),vec3(.39,.55,.72),smoothstep(-.06,.08,refl.y));
 float lines=smoothstep(.87,.99,cos(refl.x*12.+refl.z*3.))*smoothstep(.06,.32,refl.y);
 float band=1.-smoothstep(.012,.065,abs(refl.y-.32));
 ALBEDO=v.rgb;
 ROUGHNESS=mix(.56,.23,max(metal,glass));
 METALLIC=.22*metal;
 EMISSION=sky*(.04+fr*.36+glass*.19)*metal+vec3(1.,.96,.89)*(.32*lines+.21*band)*metal+light*v.rgb*.42;
}"""
	return lacquer

func link(a,b,r,col,sides=8):
	var vec=b-a
	tube((a+b)*.5,r,vec.length(),col,Basis(Quaternion(Vector3.UP,vec.normalized())),sides)

func tire(k):
	var r=RADIUS[k]
	var rot=Basis(Vector3.FORWARD,-PI/2)
	var rubber=Color("12161c")
	var alloy=Color("b7c7d2")
	var dark=Color("233142")
	tube(Vector3.ZERO,r,.218,rubber,rot,32)
	tube(Vector3(.11,0,0),r,.05,rubber,rot,32,r*.91)
	tube(Vector3(.136,0,0),r*.78,.009,alloy,rot,32)
	tube(Vector3(.144,0,0),r*.712,.012,Color("101726"),rot,32)
	tube(Vector3(.152,0,0),r*.566,.009,Color("565f6a"),rot,24)
	box(Vector3(.16,0,r*.44),Vector3(.026,r*.56,r*.19),Color("cc3327"))
	for i in (6 if k==1 else 5):
		for j in [-1,1]:
			var b=Basis(Vector3.RIGHT,TAU*i/(6. if k==1 else 5.)+.104*j)
			box(b*Vector3(.175,r*.41,0),Vector3(.036,r*.61,.038),alloy if k!=1 else Color("556372"),b*Basis(Vector3.RIGHT,j*.101))
	tube(Vector3(.181,0,0),.089,.04,dark,rot,14)
	tube(Vector3(.203,0,0),.046,.012,alloy,rot,12)

func car_body(k,col):
	var suv=k==1
	var sport=k==2
	var base=RADIUS[k]
	var length=[2.19,2.44,2.35][k]
	var half=TRACK[k]+.137
	var belt=[.93,1.16,.842][k]
	var top=[1.46,1.84,1.28][k]
	var silver=Color("b3c4cf")
	var shadow=Color("131a24")
	var glass=Color("214468")
	var lit=Color("edffff")
	var fender=col.darkened(.17)
	var stations=[-1.,-.976,-.91,-.76,-.60,-.48,-.31,-.15,.12,.32,.49,.63,.78,.9,.98,1.]
	var widths=[.78,.9,.966,.998,1.,.987,.976,.974,.973,.983,1.,1.,.999,.986,.94,.829]
	var heights=[.74,.81,.865,.91,.96,.985,.99,1.,1.,1.,1.02,1.04,1.06,1.06,1.03,1.]
	if suv:heights=[.88,.925,.94,.966,.978,.99,1.,1.,1.,1.,1.,1.,1.,1.,.994,.991]
	var last=[]
	for i in stations.size():
		var z=stations[i]*length
		var b=belt*heights[i]
		var w=half*widths[i]
		var row=[]
		for j in [[-.91,.24],[-.985,.33],[-1.,.69],[-.986,.889],[-.922,.97],[-.77,1.],[-.56,1.022],[0.,1.04],[.56,1.022],[.77,1.],[.922,.97],[.986,.889],[1.,.69],[.985,.33],[.91,.24]]:
			row.append(Vector3(w*j[0],b*j[1],z))
		if i>0:
			for m in row.size():
				var j=(m+1)%row.size()
				var dz=(row[m]-last[m]).normalized()
				var n=dz.cross(row[j]-row[m]).normalized()
				var n0=(n+dz.cross(row[m]-row[posmod(m-1,15)]).normalized()).normalized() if m in [3,4,5,6,7,8,9,10,11] else n
				var n1=(n+dz.cross(row[(j+1)%15]-row[j]).normalized()).normalized() if j in [3,4,5,6,7,8,9,10,11] else n
				mesh.set_color(shadow if m==14 else fender if m in [0,13] else col)
				for vert in [[last[m],n0],[row[m],n0],[row[j],n1],[last[m],n0],[row[j],n1],[last[j],n1]]:
					mesh.set_normal(vert[1])
					mesh.add_vertex(vert[0])
		if i==0 or i==stations.size()-1:
			for j in row.size():tri(Vector3(0,b*.6,z),row[j],row[(j+1)%row.size()],col,Vector3.FORWARD if i==0 else Vector3.BACK)
		last=row
	var roof_front=[-.53,-.79,-.41][k]
	var roof_rear=[.76,1.68,.58][k]
	var foot_front=[-1.21,-1.34,-1.32][k]
	var foot_rear=[1.58,2.,1.73][k]
	var prev=[]
	for row in [[foot_front,belt*.976,.83],[roof_front-.16,top-.084,.729],[roof_front,top-.019,.707],[roof_front+.17,top,.69],[roof_rear-.11,top,.695],[roof_rear,top-.03,.715],[foot_rear,belt*1.022,.86]]:
		var now=[]
		for x in [-1.,-.83,0.,.83,1.]:
			now.append(Vector3(x*row[2]*half,row[1]+.045*(1.-x*x),row[0]))
		if not prev.is_empty():
			for j in 4:
				var normal=(now[j]-prev[j]).cross(now[j+1]-now[j]).normalized()
				quad(prev[j],now[j],now[j+1],prev[j+1],glass if row[0]<=roof_front-.15 or row[0]==foot_rear else col,normal)
		prev=now
	for s in [-1,1]:
		var a=Vector3(s*half*.83,belt*.976,foot_front)
		var b=Vector3(s*half*.707,top-.019,roof_front)
		var c=Vector3(s*half*.715,top-.03,roof_rear)
		var d=Vector3(s*half*.86,belt*1.022,foot_rear)
		var normal=Vector3(s,.31,0).normalized()
		quad(a,b,c,d,glass,normal)
		link(a,b,.042,col)
		link(b,c,.04,col)
		link(c,d,.071,col)
		link(a,d,.025,silver)
		link(b.lerp(c,.52),a.lerp(d,.49),.048,shadow)
		if suv:
			link(b.lerp(c,.82),a.lerp(d,.78),.043,shadow)
			link(Vector3(.61*s,top+.085,-.58),Vector3(.61*s,top+.085,1.56),.041,shadow)
			for z in [-.58,1.56]:box(Vector3(.61*s,top+.04,z),Vector3(.068,.11,.14),shadow)
		var mirror=a.lerp(b,.15)
		link(mirror,mirror+Vector3(s*.23,.03,.05),.033,shadow)
		blob(mirror+Vector3(s*.245,.054,.09),Vector3(.136,.071,.089),col)
		blob(mirror+Vector3(s*.245,.054,.146),Vector3(.12,.054,.04),silver)
		box(Vector3(s*half*.965,.238,0),Vector3(.09,.116,AXLE[k]*1.57),shadow)
		for z in ([-.07,.88] if suv else [.38]):
			box(Vector3(s*half*.984,belt*.839,z),Vector3(.032,.036,.204),silver)
		for end in [-1,1]:
			var origin=Vector3(s*half,base,end*AXLE[k])
			var rot=Basis(Vector3.FORWARD,PI/2)
			tube(origin-Vector3(.044*s,0,0),base+.029,.118,shadow,rot,32)
			for i in range(-7,8):
				var r=Basis(Vector3.RIGHT,PI*i/16.)
				box(origin+r*Vector3(0,base+.048,0),Vector3(.065,.056,.104),shadow if suv else fender,r)
		var f=Vector3(s*.548,belt*.626,-length)
		box(f,Vector3(.364,.145,.045),shadow)
		if sport:
			for i in [-1,1]:box(f+Vector3(0,.042*i,-.028),Vector3(.347,.021,.013),lit,Basis(Vector3.BACK,s*.08))
		else:
			for i in [-1,1]:
				tube(f+Vector3(.084*i,0,-.021),.069,.043,silver,Basis(Vector3.RIGHT,PI/2),16)
				tube(f+Vector3(.084*i,0,-.048),.052,.019,lit,Basis(Vector3.RIGHT,PI/2),16)
		var tail=Vector3(s*.557,belt*.796,length)
		box(tail,Vector3(.424,.146,.043),Color("4c1120"))
		for i in [-1,1]:box(tail+Vector3(0,.042*i,.028),Vector3(.374,.025,.02),Color("ff2521"))
		tube(Vector3(s*.602,belt*.325,length),.078,.17,silver,Basis(Vector3.RIGHT,PI/2),16)
		tube(Vector3(s*.602,belt*.325,length+.09),.064,.015,shadow,Basis(Vector3.RIGHT,PI/2),16)
	box(Vector3(0,belt*.55,-length),Vector3(.716,.236,.05),shadow)
	for i in 5:box(Vector3(0,belt*.47+i*.039,-length-.03),Vector3(.706,.012,.014),silver)
	for s in [-1,1]:
		box(Vector3(0,belt*.31,length*s),Vector3(1.51,.092,.078),shadow)
		box(Vector3(0,belt*.415,length*s),Vector3(.389,.102,.11),Color("e1e6e5"))
		for i in range(-3,4):box(Vector3(i*.046,belt*.416,(length+.06)*s),Vector3(.023,.055,.009),shadow)
	if sport:
		for x in [-.56,.56]:box(Vector3(x,1.,2.04),Vector3(.05,.29,.12),shadow)
		box(Vector3(0,1.136,2.09),Vector3(1.86,.057,.257),shadow)

func blob(p,scale3,c,n=10):
	var rows=[]
	for i in 7:
		var theta=PI*(i/6.-.5)
		rows.append([scale3.y*sin(theta),scale3.x*cos(theta),scale3.z*cos(theta),0.])
	loft(p,rows,c,n)

func loft(p,rows,c,n=12):
	var last=[]
	for i in rows.size():
		var a=rows[i]
		var row=[]
		for j in n:
			var angle=TAU*j/n
			var prev=rows[maxi(i-1,0)]
			var following=rows[mini(i+1,rows.size()-1)]
			var normal=Vector3(sin(angle),-((following[1]-prev[1])*absf(sin(angle))+(following[2]-prev[2])*absf(cos(angle)))/maxf(.001,following[0]-prev[0]),cos(angle)).normalized()
			row.append([p+Vector3(a[1]*sin(angle),a[0],a[2]*cos(angle)+a[3]),normal])
		if i>0:
			mesh.set_color(c)
			for j in n:
				var k=(j+1)%n
				for v in [last[j],row[j],row[k],last[j],row[k],last[k]]:
					mesh.set_normal(v[1])
					mesh.add_vertex(v[0])
		last=row

const FABRICS=[["c94826","185795","e7e5d7","222733"],["223044","557485","aa9269","191f28"],["ede8d9","bc3830","30353a","64c6bc"],["24273a","c44b29","d3c7b5","31241c"]]
func person(k=0,look=[0,0,0,0],fitting=false):
	var parent=Node3D.new()
	if k>0:look=[k%4,(k+2)%4,k%4,k%4]
	var jacket=Color(FABRICS[0][look[0]])
	var pants=Color(FABRICS[1][look[1]])
	var shoes=Color(FABRICS[2][look[2]])
	var hat=Color(FABRICS[3][look[3]])
	var skin=[Color("b77550"),Color("e3ac85"),Color("754233")][k%3]
	var navy=Color("141c29")
	var trim=Color("eceade")
	var key="human"+str(k)+str(look)+str(fitting)
	if not cache.has(key):
		loft(Vector3.ZERO,[[.83,.12,.099,0],[.9,.182,.137,.012],[1.,.165,.113,.002],[1.09,.159,.119,0],[1.25,.195,.133,-.012],[1.38,.22,.141,-.021],[1.46,.209,.112,-.01],[1.495,.129,.091,0],[1.51,.062,.059,0]],jacket,18)
		blob(Vector3(0,.886,0),Vector3(.171,.119,.127),pants,14)
		tube(Vector3(0,.967,0),.142,.042,jacket.darkened(.24),Basis.IDENTITY,18)
		tube(Vector3(0,1.514,-.009),.069,.162,skin,Basis.IDENTITY,14)
		loft(Vector3(0,1.5,-.025),[[.038,.036,.035,-.054],[.053,.066,.086,-.035],[.093,.092,.098,-.017],[.166,.107,.116,0],[.233,.103,.119,.008],[.286,.077,.081,.013],[.31,.004,.004,0]],skin,18)
		blob(Vector3(0,1.7,.029),Vector3(.113,.125,.101),Color("35251f"),14)
		blob(Vector3(0,1.637,-.141),Vector3(.019,.032,.021),skin)
		box(Vector3(0,1.599,-.139),Vector3(.045,.009,.006),Color("753f32"))
		for side in [-1,1]:
			blob(Vector3(.104*side,1.652,-.021),Vector3(.021,.037,.023),skin)
			blob(Vector3(.046*side,1.677,-.136),Vector3(.046,.029,.017),navy)
			link(Vector3(.091*side,1.68,-.13),Vector3(.109*side,1.683,-.031),.005,navy)
			link(Vector3(side*.126,1.449,-.078),Vector3(side*.117,1.281,-.139),.006,trim)
		box(Vector3(0,1.681,-.143),Vector3(.032,.009,.006),navy)
		if look[3]!=3:
			loft(Vector3(0,1.704,-.012),[[0,.121,.143,0],[.035,.124,.144,0],[.083,.112,.128,.002],[.117,.076,.085,.003],[.135,0,0,0]],hat,18)
			blob(Vector3(0,1.713,-.155),Vector3(.109,.015,.118),hat,16)
			box(Vector3(0,1.76,-.153),Vector3(.049,.024,.009),trim)
		if look[0] in [0,1]:
			blob(Vector3(0,1.407,.113),Vector3(.192,.128,.105),jacket.darkened(.19),16)
			blob(Vector3(0,1.45,.121),Vector3(.167,.074,.1),jacket,16)
			for i in 3:box(Vector3(0,1.231-.021*i,.122),Vector3(.189-i*.031,.011,.013),trim)
		else:
			link(Vector3(0,1.47,-.111),Vector3(0,1.358,-.166),.006,navy)
			link(Vector3(0,1.36,-.166),Vector3(0,.985,-.121),.006,navy)
			for i in [-1,1]:box(Vector3(.119*i,1.354,-.14),Vector3(.082,.022,.013),trim)
	part(parent,Vector3.ZERO,key)
	for i in 4:
		var s=1 if i%2 else -1
		var point=Vector3(s*.089,.886,0) if i<2 else Vector3(s*.219,1.397,0)
		var upper=key+"u"+str(i)
		var lower=key+"l"+str(i)
		if not cache.has(upper):
			if i<2:
				loft(Vector3.ZERO,[[-.444,.059,.067,-.02],[-.385,.072,.077,-.026],[-.236,.079,.094,-.01],[-.09,.095,.113,.004],[0,.089,.111,0],[.063,.045,.052,0]],pants)
			else:
				loft(Vector3.ZERO,[[-.326,.054,.056,.008],[-.232,.068,.071,.01],[-.127,.075,.087,.003],[-.023,.081,.093,0],[.038,.064,.071,0],[.082,.015,.021,0]],jacket)
				if look[0]==1:box(Vector3(s*.071,-.116,0),Vector3(.021,.057,.127),trim)
		var joint=part(parent,point,upper)
		if not cache.has(lower):
			if i<2:
				loft(Vector3.ZERO,[[-.389,.058,.068,0],[-.332,.051,.056,0],[-.216,.066,.073,.01],[-.109,.073,.081,0],[0,.071,.079,-.014],[.054,.049,.05,-.012]],pants)
				loft(Vector3.ZERO,[[-.477,.059,.133,-.059],[-.45,.068,.146,-.059],[-.413,.068,.142,-.058],[-.378,.061,.092,-.008],[-.338,.059,.073,0]],shoes)
				blob(Vector3(0,-.467,-.061),Vector3(.071,.023,.151),navy)
				box(Vector3(0,-.418,.077),Vector3(.069,.023,.013),trim)
			else:
				loft(Vector3.ZERO,[[-.262,.043,.044,0],[-.181,.05,.052,0],[-.075,.064,.067,.006],[.003,.058,.062,.009],[.034,.046,.048,0]],skin if look[0]==2 else jacket)
				blob(Vector3(0,-.304,-.009),Vector3(.046,.082,.054),skin)
				blob(Vector3(-s*.04,-.283,-.039),Vector3(.016,.043,.02),skin)
				tube(Vector3(0,-.238,0),.049,.036,navy)
				if i==3 and k==0 and not fitting:
					box(Vector3(0,-.394,.006),Vector3(.046,.225,.057),navy)
					box(Vector3(0,-.309,.023),Vector3(.042,.073,.112),Color("333c4b"))
		part(joint,Vector3(0,-.405 if i<2 else -.308,0),lower)
	return parent

var exhibits=[]
var stage_root
var turntable
const STUDIO=Vector3(0,0,-3000)
func studio():
	stage_root=Node3D.new()
	scene.add_child(stage_root)
	stage_root.position=STUDIO
	var dark=Color("192739")
	var line=Color("78e5ff")
	var white=Color("e8faff")
	tube(Vector3(0,-.235,0),27,.18,dark,Basis.IDENTITY,64)
	tube(Vector3(0,-.12,0),3.29,.115,Color("263447"),Basis.IDENTITY,80)
	tube(Vector3(0,-.051,0),3.21,.04,line,Basis.IDENTITY,80)
	tube(Vector3(0,-.018,0),3.18,.06,Color("657e92"),Basis.IDENTITY,80)
	tube(Vector3(0,.01,0),3.03,.024,Color("aebec6"),Basis.IDENTITY,80)
	tube(Vector3(0,.023,0),2.98,.02,Color("8191a1"),Basis.IDENTITY,80)
	for i in range(-28,29):
		var r=Basis(Vector3.UP,i*.066)
		var p=r*Vector3(0,0,-9)
		box(p+Vector3.UP*4,Vector3(.621,9,.27),Color("204056") if i%2 else Color("22435a"),r)
		box(p+r*Vector3(0,4,.144),Vector3(.016,9,.055),dark,r)
		for y in [.18,.28,4.35]:
			box(p+r*Vector3(0,y,.19),Vector3(.607,.049,.12),line,r)
		if i%6==0:
			box(p+r*Vector3(0,2.4,.175),Vector3(.26,4,.1),dark,r)
			box(p+r*Vector3(0,2.4,.239),Vector3(.08,3.8,.06),white,r)
	for i in [-1,1]:
		for j in 4:
			box(Vector3(i*(4.7+j*.32),2.13,-3.3),Vector3(.113,4.34,.19),white,Basis(Vector3.BACK,-i*.34))
	for i in 36:
		var rot=Basis(Vector3.UP,i*TAU/36.)
		box(rot*Vector3(0,4.78,-5),Vector3(.89,.06,.12),white,rot)
	part(stage_root)
	for i in 48:
		var r=Basis(Vector3.UP,i*TAU/48.)
		box(r*Vector3(0,.035,2.925),Vector3(.024,.009,.083),white,r)
	turntable=part(stage_root)
	for s in [-1,1]:
		var light=OmniLight3D.new()
		light.omni_range=11
		light.light_energy=1.5
		light.light_color=Color("fce4c5") if s<0 else Color("b4deff")
		stage_root.add_child(light)
		light.position=Vector3(s*3,3.4,1.3*s)
	stage_root.hide()

func freighter(kind):
	var navy=Color("213b50")
	var white=Color("ebe7d7")
	var rust=Color("b14d30")
	var dark=Color("253443")
	var col=[Color("b44531"),Color("385571"),Color("aa722f"),Color("30827d")]
	var size=[36.,49.,28.][kind]
	var w=[8.,10.,7.][kind]
	box(Vector3(0,.23,0),Vector3(w,1.81,size),navy,Basis.IDENTITY,1.08)
	box(Vector3(0,-.1,0),Vector3(w*1.014,.66,size*1.016),rust)
	box(Vector3(0,1.21,0),Vector3(w*1.09,.22,size*1.09),white)
	for s in [-1,1]:
		for z in range(-15,16,3):
			tube(Vector3(s*.54*w,1.69,z*size/32.),.044,.86,white)
		box(Vector3(s*.54*w,2.09,0),Vector3(.09,.07,size),white)
		for z in [-.45,-.28,.28,.45]:tube(Vector3(s*.531*w,.666,z*size),.59,.23,dark,Basis(Vector3.FORWARD,PI/2))
	var stern=Vector3(0,0,size*.37)
	if kind==2:
		for i in 3:
			var p=Vector3(0,2.+i*1.29,1.4*i)
			box(p,Vector3(6.7-i,1.4,22-i*6),white)
			box(p+Vector3.UP*.15,Vector3(6.76-i,.72,22.07-i*6),navy)
			for side in [-1,1]:
				for j in range(-10+3*i,11-3*i,2):box(p+Vector3(side*(3.43-i*.5),0,j),Vector3(.12,1.2,.122),white)
		stern=Vector3(0,.48,5)
	else:
		box(stern+Vector3.UP*3.,Vector3(w*.67,4.,5.),white)
		box(stern+Vector3.UP*5.7,Vector3(w*.91,1.64,5.6),white)
		box(stern+Vector3.UP*5.77,Vector3(w*.92,.8,5.75),navy)
		for z in 4:
			for x in 3:
				for layer in (2 if kind==1 else 1):
					var base=Vector3((x-1)*w*.31,2.37+layer*2.15,(z-2.02)*size*.187)
					var tint=col[(x+z*2+layer)%4]
					box(base,Vector3(w*.298,2.09,size*.18),tint)
					for side in [-1,1]:
						for j in 5:box(base+Vector3(side*w*.15,0,(j-2)*size*.038),Vector3(.06,2.08,.085),tint.lightened(.18))
	tube(stern+Vector3.UP*7.,.11,4.7,white)
	box(stern+Vector3.UP*8.6,Vector3(3.,.24,.42),dark)
	for s in [-1,1]:
		tube(stern+Vector3(s*1.44,6.,1.62),.55,3.8,rust)
		tube(stern+Vector3(s*1.44,7.77,1.62),.59,.58,dark)
		box(Vector3(s*w*.63,-.315,size*.67),Vector3(.65,.048,size*.6),Color("b5dbdc"),Basis(Vector3.UP,s*.213))
	return part(scene)

func tree(p):
	var bark=Color("694d38")
	tube(p+Vector3.UP*1.72,.23,3.54,bark,Basis.IDENTITY,8,.115)
	for i in 6:
		var rot=Basis(Vector3.UP,i*2.39)
		var d=rot*Vector3(1.34,3.49+.46*i,0)
		link(p+Vector3.UP*(1.9+.3*i),p+d,.097,bark,6)
		var c=[Color("346444"),Color("427e4c"),Color("76a851")][i/2]
		blob(p+d,Vector3(1.91,1.67,1.73),c,7)
		blob(p+d+rot*Vector3(.88,.52,.65),Vector3(1.08,1.13,.97),c.lightened(.045),6)
	blob(p+Vector3(0,6.17,0),Vector3(2.2,1.88,2.1),Color("729e48"),8)
	box(p+Vector3.UP*.11,Vector3(2.61,.14,2.46),Color("918673"))
	box(p+Vector3.UP*.18,Vector3(2.38,.05,2.17),Color("5e553c"))

func boulevard():
	var start=Vector3(48,0,96)
	for side in [-1,1]:
		box(start+Vector3(0,.022,.21*side),Vector3(70,.019,.121),Color("ffd25d"))
		box(start+Vector3(0,.022,8.1*side),Vector3(72,.022,.137),Color("f1eed7"))
		for j in range(-7,8):
			box(start+Vector3(side*38,.032,j),Vector3(2.62,.023,.55),Color("f5f2e7"))
		box(start+Vector3(side*35,.032,-side*4.12),Vector3(.3,.024,7.36),Color("f5f2e7"))
		for j in range(0,35,3):
			box(start+Vector3(j*side,.034,0),Vector3(.34,.032,.119),Color("fff3d4"))
	for j in range(0,96,3):
		box(Vector3(j,.102,82),Vector3(.018,.012,10.8),Color("958a7d"))
		box(Vector3(j,.102,110),Vector3(.018,.012,10.8),Color("958a7d"))
	for side in [-1,1]:
		var place=start+Vector3(side*23,0,13)
		for j in [-1,1]:
			box(place+Vector3(1.01*j,.36,0),Vector3(.084,.59,.63),Color("253948"))
		for j in 4:
			box(place+Vector3(0,.623,.153*j-.22),Vector3(2.6,.084,.128),Color("975630"))
			box(place+Vector3(0,.75+j*.132,.32),Vector3(2.6,.104,.061),Color("9d6239"))

var bulbs
func intersections():
	var steel=Color("3b4854")
	var black=Color("111c23")
	for a in 4:
		var r=Basis(Vector3.UP,a*PI/2)
		var base=r*Vector3(-8.42,0,8.46)
		tube(base+Vector3.UP*2.72,.106,5.46,steel)
		tube(base+Vector3.UP*.45,.174,.9,steel)
		link(base+Vector3.UP*5.31,base+r*Vector3(0,5.31,-5.22),.084,steel)
		link(base+Vector3.UP*4.15,base+r*Vector3(0,5.31,-2.16),.036,steel)
		for j in 2:
			var p=base+r*Vector3(0,3.12+j*1.48,-4.58*j)
			box(p,Vector3(.36,1.41,.627),black,r)
			box(p+r*Vector3(-.193,0,0),Vector3(.03,1.34,.544),Color("b29e62"),r)
			for i in 3:
				box(p+r*Vector3(-.35,.609-i*.426,0),Vector3(.43,.047,.485),black,r)
	var pole=part(scene)
	for x in range(-4,5):
		for z in range(-7,1):
			if x==0 and z==0:continue
			var copy=MeshInstance3D.new()
			copy.mesh=pole.mesh
			copy.material_override=paint
			copy.position=Vector3(x*96,0,z*96)
			copy.visibility_range_end=156.
			scene.add_child(copy)
	for x in range(-4,5):
		for z in range(-7,1):
			for a in 4:
				var r=Basis(Vector3.UP,a*PI/2)
				var base=Vector3(x*96,0,z*96)+r*Vector3(-8.42,0,8.46)
				for j in 2:
					for i in 3:
						var p=base+r*Vector3(-.24,3.54+j*1.48-i*.426,-4.58*j)
						tube(p+r*Vector3(.24,0,0),.176,.58,Color(float(a%2),float(i)*.5,0),r*Basis(Vector3.FORWARD,PI/2),10)
	bulbs=ShaderMaterial.new()
	bulbs.shader=Shader.new()
	bulbs.shader.code="""shader_type spatial;
render_mode unshaded,cull_disabled;
uniform float phase;
varying vec3 tag;
void vertex(){ tag=COLOR.rgb; }
void fragment(){
 float t=mod(phase+step(.5,tag.r)*12.,24.);
 vec3 c=tag.g<.08?vec3(1.,.04,.01):(tag.g<.8?vec3(1.,.62,.02):vec3(.02,1.,.41));
 bool is_on=tag.g<.08?t>=11.:(tag.g<.8?(t>=9.&&t<11.):t<9.);
 ALBEDO=c*(is_on?1.:.09);
}"""
	var all=part(scene)
	all.material_override=bulbs
	all.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func finish_building(front,r,h,style):
	var steel=Color("404f55")
	var trim=Color("e7deca")
	var tint=Color("41657b")
	for j in range(-12,13,4):
		box(front+r*Vector3(j,1.9,.13),Vector3(3.49,3.21,.055),tint.lightened(posmod(style+j,5)*.043),r)
		box(front+r*Vector3(j,2.82,.17),Vector3(3.7,.073,.065),steel,r)
		box(front+r*Vector3(j,1.41,.15),Vector3(.078,2.84,.086),steel,r)
		box(front+r*Vector3(j,2.4,.18),Vector3(3.47,.27,.021),Color("85a4ad"),r)
	for i in range(-12,13,8):
		for y in range(6,int(h)-1,4):
			var p=front+r*Vector3(i+1.86,y,.28)
			if i==12:continue
			if posmod(i+y*3+style,7)<3:
				box(p,Vector3(2.99,2.1,.066),[Color("668093"),Color("7c979b"),Color("c89e72")][posmod(i+y,3)],r)
			box(p+r*Vector3(0,0,.053),Vector3(.084,2.34,.104),trim,r)
			if h<=29 and posmod(i+style,3)==1:
				box(p+r*Vector3(0,-.55,.539),Vector3(3.64,.065,.083),steel,r)
				for side in [-1,1]:
					box(p+r*Vector3(1.72*side,-.86,.539),Vector3(.062,.711,.074),steel,r)
			if h>29 and posmod(style,2)==0:
				box(p+r*Vector3(0,-1.23,.25),Vector3(3.65,.161,.84),trim,r)
