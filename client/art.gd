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
			var p=Vector3(x,0,z)
			if k in [20,21,22] and x==64 and z==64:continue
			if k in [12,13] and x==64 and z==64:chapel(p)
			elif (k+x/32+z/32)%4==0 and (z==32 or x==64):villa(p)
			elif k>4 and (k+x/32+z/32)%3==0 and x==64:tower(p,float(h+12))
			else:building(p,float(h),rng.randi_range(0,5))
	for j in [14,37,61,82]:
		if j==61 and k in [12,20,21,22]:continue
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
			if z==-1 and x in [0,-2]:k=20
			if z==-2 and x in [-3,2]:k=22
			if (x==0 and z==-2) or (x==-4 and z==-5):k=12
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
	mountains()
func vehicle(k,road=false):
	if k in [12,13]:return preload("res://cruiser.gd").new().build(self,k)
	if k==11:return jetski()
	if k in [0,1,2,6,7,10]:return auto_model(k,road)
	var parent=Node3D.new()
	var key="v"+str(k)
	var col=[Color("f35236"),Color("ffc037"),Color("26dcd5"),Color("ff862f"),Color("48cbee"),Color("fbf6df"),null,null,Color("d72419"),Color("214d45")][k]
	var dark=Color("152335")
	var glass=Color("24465a")
	var white=Color("fffadd")
	if not cache.has(key):
		var l=HULL[k][0]
		var w=HULL[k][1]
		var deck=Color("b98253")
		var metal=Color("b6ccd6")
		var navy=Color("10273e")
		var height=HULL[k][2]
		var last=[]
		for j in 35:
			var u=j/34.
			var z=l*(u-.5)
			var b=w*pow(maxf(.0001,1.-pow(1.-u,2.7 if k==8 else (7. if k==9 else 4.))),.85 if k==8 else .64)*(1.-.12*pow(u,5.))
			var y=height*(1.+.39*pow(1.-u,5.))
			var row=[]
			for step in [[-.03,-.39],[.57,-.19],[.89,.16],[.99,.61],[1.,.72],[1.,.94],[1.015,1.],[.89,1.],[0.,1.]]:
				row.append(Vector3(step[0]*b,step[1]*y,z))
			if j>0:
				for side in [-1,1]:
					var r=Vector3(side,1,1)
					for i in 8:
						var a=row[i]*r
						var d=last[i]*r
						var c=last[i+1]*r
						var n=(d-a).cross(c-d).normalized()*side
						quad(a,d,c,row[i+1]*r,[navy,navy,col if k<5 else white,navy,white,metal,white,deck][i],n)
						if j==34:quad(a,row[i+1]*r,Vector3(0,row[i+1].y,z),Vector3(0,a.y,z),white,Vector3.BACK)
					if k==9:
						link(last[6]*r,row[6]*r,.215,Color("263743"),12)
						if j%5==1:link(last[6]*r,row[6]*r,.225,Color("d87922"),12)
					if (j<=17 and k in [3,4]) or k==5:
						var rail=Vector3.UP*(.52 if k==5 else .28)
						link(last[7]*r+rail,row[7]*r+rail,.022,metal)
						if j%4==0:link(row[7]*r,row[7]*r+rail,.023,metal)
					if k==5 and j in [9,13,17,21,25,29]:
						tube(Vector3(side*b,y*.813,z),.115,.11,navy,Basis(Vector3.BACK,PI/2),16)
			last=row
		var base=Vector3.UP*height
		for i in range(-5,6):
			box(base+Vector3(i*w*.142,.008,l*.105),Vector3(.013,.012,l*.76),Color("7c553f"))
		if k==8:
			for j in 17:
				var u=j/34.
				var b=w*pow(maxf(.0001,1.-pow(1.-u,2.7)),.85)
				box(base+Vector3(0,.117,l*(u-.5)),Vector3(1.69*b,.24,l/33.),col)
				box(base+Vector3(0,.246,l*(u-.5)),Vector3(.27*b,.024,l/33.),white)
			box(base+Vector3(0,.24,.392*l),Vector3(w*1.63,.43,.21*l),col,Basis.IDENTITY,.89)
			for side in [-1,1]:
				for j in 7:box(base+Vector3(side*.53,.465,l*.35+j*.111),Vector3(.49,.026,.057),navy)
				link(Vector3(.57*side,.17,l*.495),Vector3(.57*side,.18,l*.543),.108,metal,18)
		if k in [3,4,8,9]:
			for side in [-1,1]:
				for j in [0,1]:
					var anchor=base+Vector3(side*w*.83,.059,l*(.28+j*.15))
					link(anchor,anchor+Vector3(0,0,.18),.024,metal)
				box(base+Vector3(side*w*.51,.32,.458*l),Vector3(.71*w,.21,.091),navy)
		if k==9:
			for side in [-1,1]:
				link(base+Vector3(side*.92,0,1.72),base+Vector3(side*.92,1.82,1.94),.062,metal)
				link(base+Vector3(side*.92,0,2.33),base+Vector3(side*.92,1.82,1.94),.052,metal)
			box(base+Vector3(0,1.84,1.94),Vector3(2.07,.16,.32),navy)
			link(base+Vector3(0,1.91,1.94),base+Vector3(0,2.86,1.94),.027,metal)
			for j in range(-2,3):tube(base+Vector3(.38*j,1.88,1.74),.135,.19,white,Basis(Vector3.RIGHT,PI/2),16)
		for side in [-1,1]:
			box(base+Vector3(.48*w*side,.23,.17*l),Vector3(w*.58,.35,l*.16),white,Basis.IDENTITY,.93)
			loft(base+Vector3(.48*w*side,.5,.222*l),[[-.31,w*.31,.14,0],[.22,w*.29,.14,.08],[.34,w*.23,.11,.09],[.35,.01,.01,.09]],Color("cb9562") if k in [3,4] else navy,16)
			for j in 4:box(base+Vector3(.48*w*side,.35+.078*j,.222*l+.18+j*.014),Vector3(w*.36,.019,.016),metal)
			box(base+Vector3(.48*w*side,.17,.411*l),Vector3(w*.88,.29,l*.12),Color("f7edda"),Basis.IDENTITY,.91)
		if k==5:
			for floor_id in 2:
				var p=base+Vector3(0,floor_id*1.52,.04*l)
				var width=w*(.91-floor_id*.16)
				loft(p,[[0,width,l*.322,0],[.43,width,.31*l,0],[.49,width,.31*l,0]],white,40)
				loft(p,[[.49,width,.31*l,0],[1.42,width*.82,.23*l,.055*l]],navy,40)
				loft(p,[[1.42,width*.92,.28*l,.05*l],[1.55,width*.97,.29*l,.05*l],[1.61,.01,.01,.05*l]],white,40)
				for s in [-1,1]:
					for a in [-.12,.02,.15]:
						link(p+Vector3(s*width*sqrt(1.-pow(a/.31,2)),.49,l*a),p+Vector3(s*width*.82*sqrt(1.-pow(a/.31,2)),1.42,l*(.055+a*.23/.31)),.072,white)
			for side in [-1,1]:
				box(base+Vector3(.58*side,3.42,.84),Vector3(.73,.38,.72),white)
				box(base+Vector3(.58*side,3.75,1.2),Vector3(.72,.74,.15),navy)
			box(base+Vector3(0,3.49,.03),Vector3(1.71,.56,.33),navy)
			tube(base+Vector3(0,3.8,2.1),.093,1.8,metal)
			tube(base+Vector3(0,4.2,2.1),.52,.22,white,Basis.IDENTITY,24)
			for s in [-1,1]:
				for i in 20:
					var f=i*.12
					var p=base+Vector3(s*1.7,.3,4.52+f)
					link(p,p+Vector3(0,0,.108),.052,metal)
				link(base+Vector3(s*1.57,3.18,-.91),base+Vector3(s*1.57,3.18,3.2),.034,metal)
				link(base+Vector3(s*1.44,3.31,2.18),base+Vector3(s*1.44,4.95,2.89),.093,white)
				blob(base+Vector3(s*.86,.31,-4.57),Vector3(.58,.17,.97),white)
				for m in 4:
					box(base+Vector3(s*1.36,3.25,2.91-m*.87),Vector3(.06,.3,.06),white)
			loft(base+Vector3(0,4.99,2.4),[[0,1.68,1.29,0],[.09,1.73,1.36,0],[.16,1.57,1.28,0]],white,36)
			for i in 4:box(Vector3(0,.39+i*.24,l*.58-i*.31),Vector3(w*1.64,.18,.39),white)
		else:
			box(base+Vector3(0,.26,.02*l),Vector3(1.63*w,.52,.52),white,Basis.IDENTITY,.86)
			box(base+Vector3(0,.54,.04*l),Vector3(1.45*w,.105,.32),navy)
			for i in 20:
				var a=(i-10)*.145
				var b=a+.145
				var p=base+Vector3(sin(a)*w*.85,.35,-cos(a)*l*.103)
				var q=base+Vector3(sin(b)*w*.85,.35,-cos(b)*l*.103)
				var tilt=Vector3(0,.53,.42)
				quad(p,q,q+tilt,p+tilt,glass,Vector3(sin(a),.38,-cos(a)).normalized())
				link(p+tilt,q+tilt,.022,metal)
				if i%10==0:link(p,p+tilt,.032,metal)
			for s in [-1,1]:
				link(base+Vector3(s*w*.91,.06,-.18),base+Vector3(s*w*.91,.07,.29*l),.057,white)
			for side in ([] if k==8 else ([0] if k==3 else [-1,1])):
				var motor=Vector3(side*.4,.26,l*.515)
				loft(motor,[[-.62,.12,.17,0],[.13,.14,.18,0],[.19,.25,.34,0],[.64,.24,.31,-.04],[.7,.02,.02,-.05]],dark,16)
				tube(motor+Vector3.UP*.43,.26,.043,col)
		for s in [-1,1]:
			for i in 4:
				var p=Vector3(s*w*.43,height+.076,l*(.28+i*.035))
				blob(p,Vector3(w*.32,.126,l*.023),Color("ebdbb8"),9)
			for i in 5:
				link(Vector3(s*w*.136*i,height+.009,.27*l),Vector3(s*w*.136*i,height+.009,.46*l),.009,Color("715035"),5)
		if k==5:
			for s in [-1,1]:
				link(Vector3(s*.97,6.32,2.78),Vector3(s*.84,7.16,3.04),.073,white)
			tube(Vector3(0,7.22,3.04),.58,.26,white,Basis.IDENTITY,24)
			tube(Vector3(0,7.19,3.04),.59,.055,navy,Basis.IDENTITY,24)
			link(Vector3(0,7.32,3.04),Vector3(0,8.48,3.04),.035,metal)
	var hull=part(parent,Vector3.ZERO,key)
	hull.name="Hull"
	parent.name="Yacht" if k==5 else "Boat"
	var lacquer=paint.duplicate()
	lacquer.roughness=.29
	lacquer.metallic=.16
	hull.material_override=lacquer
	var axis=Basis(Vector3.RIGHT,PI/2)
	tube(Vector3.ZERO,.073,.39,dark,axis,14)
	for i in 3:
		var rot=Basis(Vector3.BACK,TAU*i/3.)
		box(rot*Vector3.UP*.147,Vector3(.126,.237,.033),Color("ac9871"),rot*Basis(Vector3.UP,.51),.52)
	var screw=part(parent,Vector3(0,-.17,HULL[k][0]*.532))
	screw.name="Propeller"
	parent.set_meta("screw",screw)
	return parent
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
	sheet.subdivide_width=164
	sheet.subdivide_depth=164
	mat.shader.code="""shader_type spatial;
render_mode unshaded,cull_disabled;
uniform bool submerged=false;
uniform bool evening=false;
uniform bool night=false;
uniform vec2 wake_center;
uniform vec2 heading;
uniform float thrust;
varying vec3 pos;
float noise21(vec2 p){
 vec2 a=floor(p);
 vec2 f=fract(p); f=f*f*(3.-2.*f);
 vec4 d=fract(sin(dot(a,vec2(12.9898,78.233))+vec4(0.,12.9898,78.233,91.2228))*43758.54);
 return mix(mix(d.x,d.y,f.x),mix(d.z,d.w,f.x),f.y);
}
void vertex(){
 VERTEX.xz*=.084+.916*pow(max(abs(VERTEX.x),abs(VERTEX.z))/925.,1.65);
 pos=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
 float wave=.135*sin(pos.z*.73+TIME*1.63+sin(pos.x*.35))+.084*sin(pos.x*.61+pos.z*.29-TIME*1.4);
 VERTEX.y+=wave*smoothstep(19.,33.,pos.z);
 pos.y+=wave;
}
void fragment(){
 vec2 u=pos.xz;
 vec3 view=normalize(CAMERA_POSITION_WORLD-pos);
 float d=distance(CAMERA_POSITION_WORLD,pos);
 float t=TIME;
 float a=noise21(u*vec2(.65,1.2)+vec2(.3*t,.57*t));
 float b=noise21(u*vec2(1.7,3.4)+vec2(.72*t,-.86*t)+a);
 float c=noise21(u*vec2(5.,9.)+.8*t+b);
 float near_factor=1.-smoothstep(14.,93.,d);
 float slope=a*.119+b*.056*near_factor+c*.022*near_factor*near_factor;
 vec3 n=normalize(cross(dFdx(pos+vec3(0.,slope,0.)),dFdy(pos+vec3(0.,slope,0.))));
 if(n.y<0.)n=-n;
 n=normalize(mix(n,vec3(0.,1.,0.),.65*smoothstep(28.,175.,d)));
 n.xz+=vec2(.061*cos(u.x*.74+.31*t+sin(u.y*.21)),.097*cos(u.y*.73+1.63*t)+.024*cos(u.x*1.46+u.y*1.2-t));
 n=normalize(n);
 vec3 r=reflect(-view,n);
 float fres=pow(1.-clamp(dot(view,n),0.,1.),3.);
 vec3 sky=mix(evening?vec3(.94,.52,.36):vec3(.83,.91,.94),evening?vec3(.19,.16,.34):vec3(.17,.5,.78),smoothstep(.0,.57,r.y));
 vec3 deep=mix(vec3(.029,.62,.62),vec3(.016,.195,.32),smoothstep(20.,131.,u.y+12.*a));
 vec3 water=mix(deep*(evening?vec3(.58,.42,.65):vec3(1.))*(.77+.38*a),sky,.07+.75*fres);
 float sun=max(dot(r,normalize(vec3(.83,evening?.27:.65,-.48))),0.);
 water+=vec3(1.,.81,.57)*(1.55*pow(sun,230.)+.24*pow(sun,17.));
 vec2 diff=u-wake_center;
 float back=-dot(diff,heading);
 float x=abs(dot(diff,vec2(-heading.y,heading.x)));
 float rail=abs(x-.78-max(back,0.)*.29);
 float foam=thrust*smoothstep(-1.,3.,back)*(1.-smoothstep(5.,26.,back))*(1.-smoothstep(.03,1.8,rail)+.58*(1.-smoothstep(1.,3.,x)));
 foam+=(1.-smoothstep(18.9,21.7,u.y+a+sin(t+u.x)*.5))*(1.-smoothstep(480.,483.,min(abs(u.x),abs(u.x-1440.))));
 float island=(length((u-vec2(600.,370.))/vec2(213.,103.))-1.)*135.;
 water=mix(water,vec3(.04,.67,.67)*(.75+.25*b),.68*(1.-smoothstep(0.,25.,island)));
 foam+=1.-smoothstep(.6,3.1,island+a+sin(t*.72+u.x*.3));
 water=mix(water,vec3(.87,.98,1.),clamp(foam*(.45+b*.61+c*.39),0.,.94));
 float surf=max(0.,island)+a*.92;
 float breaker=sin(.94*surf+t*1.6+sin(u.x*.52)+.62*b);
 water=mix(water,vec3(.85,.96,.96),.69*smoothstep(.6,.95,breaker)*(1.-smoothstep(1.,16.,surf))*b);
 float swell=sin(.59*u.x+.24*u.y+t*.87)+.47*sin(.74*u.y-t*.81);
 water+=vec3(.09,.23,.22)*smoothstep(.48,1.32,swell)*(.25+.75*a);
 water+=vec3(.46,.51,.51)*smoothstep(1.23,1.49,swell)*smoothstep(.41,.9,b+c*.2)*near_factor;
 if(submerged){water=mix(vec3(.015,.20,.26),vec3(.35,.91,.89),clamp(.24+a*.38+.45*max(0.,-view.y)+.08*swell,0.,1.));}
 ALBEDO=mix(water,sky,smoothstep(240.,780.,d))*(night?vec3(.11,.22,.38):vec3(1.));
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
		part(scene)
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

const HULL={3:[5.,1.11,.60],4:[7.,1.31,.79],5:[13.,2.13,1.36],8:[9.6,1.27,.68],9:[6.5,1.18,.55],11:[3.48,.65,.49],12:[9.3,1.55,1.01],13:[17.2,2.57,1.72]}
const RADIUS={0:.37,1:.41,2:.38,6:.45,7:.43,10:.38}
const FINISH={"black":"151c25","grille":"090c11","chrome":"b3c1cd","tyre":"24252a","rim":"88909c","lens":"40546a","lamp":"daefff","rear":"e20a19","amber":"ff940f","glass":"081423"}
var coat
func auto_model(k,road):
	var key={0:"coupe",1:"sport",2:"gt",6:"truck",7:"defender",10:"gt"}[k]+("_road" if road else "")
	if not cache.has(key):cache[key]=load("res://models/"+key+".glb")
	var car=cache[key].instantiate()
	var wheels=[]
	for q in car.find_children("*","MeshInstance3D",true,false):
		if q.name.begins_with("Wheel"):wheels.append(q)
		for j in q.mesh.get_surface_count():
			var tag=q.mesh.surface_get_material(j).resource_name
			var id=tag+str(k) if tag=="paint" or tag=="rim" else tag
			if not cache.has(id):
				var m=ShaderMaterial.new()
				if not coat:
					coat=Shader.new()
					coat.code="""shader_type spatial;
render_mode cull_disabled;
uniform vec3 tint : source_color;
uniform float gloss;
uniform float light;
void fragment(){
 vec3 n=normalize(NORMAL);
 vec3 r=mat3(INV_VIEW_MATRIX)*reflect(-VIEW,n);
 float edge=pow(1.-clamp(dot(n,VIEW),0.,1.),3.);
 float sky=smoothstep(-.08,.22,r.y);
 vec3 env=mix(vec3(.045,.054,.072),vec3(.39,.54,.74),sky);
 float studio=1.-step(-2500.,CAMERA_POSITION_WORLD.z);
 float strip=smoothstep(.88,.985,cos(r.x*12.+r.z*3.))*smoothstep(.15,.43,r.y);
 float band=1.-smoothstep(.018,.064,abs(r.y-.23));
 float win=smoothstep(.93,.99,cos(r.z*23.+r.x*4.))*(1.-smoothstep(.12,.35,abs(r.y)));
 float lamps=strip*.63+band*.45+win*.34;
 ALBEDO=tint;
 METALLIC=.28*gloss;
 ROUGHNESS=.72-.56*gloss;
 EMISSION=tint*(light+gloss*.10)+gloss*(env*(.075+.6*edge)+vec3(.91,.97,1.)*mix(.04*band,lamps,studio));
}"""
				m.shader=coat
				m.set_shader_parameter("tint",Color({0:"be1622",1:"c77722",2:"00899c",6:"375780",7:"466852",10:"ff4608"}[k] if tag=="paint" else ("38414a" if tag=="rim" and k!=1 else FINISH[tag])))
				m.set_shader_parameter("gloss",{"paint":.81,"chrome":1.,"rim":.68,"lens":.66,"glass":.98,"tyre":.015,"black":.08,"grille":.05}.get(tag,.39))
				m.set_shader_parameter("light",.87 if tag=="lamp" else (.51 if tag=="rear" else 0.))
				cache[id]=m
			q.set_surface_override_material(j,cache[id])
	car.set_meta("wheels",wheels)
	if k==10:
		var carbon=Color("17212b")
		for side in [-1,1]:
			link(Vector3(side*.57,.91,1.7),Vector3(side*.57,1.31,1.93),.048,carbon)
			box(Vector3(side*1.04,1.32,1.93),Vector3(.043,.21,.45),carbon)
			box(Vector3(side*1.12,.13,0),Vector3(.12,.09,1.96),carbon)
		box(Vector3(0,1.316,1.93),Vector3(2.12,.058,.34),carbon,Basis(Vector3.RIGHT,-.21))
		box(Vector3(0,.14,-2.16),Vector3(1.69,.062,.27),carbon)
		part(car)
	var length={0:2.26,1:2.29,2:2.06,6:2.63,7:2.17,10:2.06}[k]
	var high={0:.86,1:1.04,2:.95,6:.96,7:1.15,10:.95}[k]
	for side in [-1,1]:
		box(Vector3(.57*side,high,length),Vector3(.44,.063,.078),Color("ff3930"))
		var tail_led=part(car)
		tail_led.material_override=bulb_material("ff3024")
		tail_led.visible=false
		tail_led.add_to_group("taillight")

	if not road:
		var shadow=MeshInstance3D.new()
		shadow.mesh=PlaneMesh.new()
		shadow.mesh.size=Vector2(2.7,5.5)
		var m=ShaderMaterial.new()
		m.shader=Shader.new()
		m.shader.code="""shader_type spatial;
render_mode unshaded,depth_draw_never;
void fragment(){
 vec2 d=abs(UV*2.-1.);
 ALBEDO=vec3(.012,.019,.032);
 ALPHA=.78*(1.-smoothstep(.46,1.,max(d.x,d.y)+.11*min(d.x,d.y)));
}"""
		shadow.material_override=m
		shadow.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		car.add_child(shadow)
		shadow.position.y=.008
	return car

func link(a,b,r,col,sides=8):
	var vec=b-a
	tube((a+b)*.5,r,vec.length(),col,Basis(Quaternion(Vector3.UP,vec.normalized())),sides)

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
	var id=["ethan_casual","emma_casual","andre_casual","leo_smart","mia_smart","carlos_casual","hannah_casual","james_formal"][k]
	if not cache.has(id):cache[id]=load("res://models/"+id+".glb")
	var rig=cache[id].instantiate()
	parent.add_child(rig)
	rig.rotation.y=PI
	var sk=rig.find_child("Skeleton3D",true,false)
	var ap=rig.find_child("AnimationPlayer",true,false)
	parent.set_meta("sk",sk)
	parent.set_meta("ap",ap)
	ap.callback_mode_process=AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	for clip in ["Idle","Walk"]:
		var anim=ap.get_animation(clip)
		if not anim.has_meta("fixed"):
			anim.loop_mode=Animation.LOOP_LINEAR
			for i in anim.get_track_count():
				if anim.track_get_type(i)==Animation.TYPE_POSITION_3D and "Hips" in str(anim.track_get_path(i)):
					for j in anim.track_get_key_count(i):
						var p=anim.track_get_key_value(i,j)
						anim.track_set_key_value(i,j,Vector3(0,p.y,0))
			anim.set_meta("fixed",true)
	ap.play("Idle")
	ap.advance(0)
	if k in range(8):
		for q in sk.get_children():
			var nm=str(q.name)
			if nm.ends_with("_tee"):q.visible=look[0]<2
			if nm.ends_with("_shirt"):q.visible=look[0]>=2
			var i=0 if nm.begins_with("Top_") else (1 if nm=="Trousers" else (2 if nm=="Shoes" else -1))
			if i>=0:
				var m=q.get_active_material(0).duplicate()
				m.albedo_color=Color(FABRICS[i][look[i]])
				q.material_override=m
		if look[3]!=3:
			var att=BoneAttachment3D.new()
			sk.add_child(att)
			att.bone_name="mixamorig_Head"
			var c=Color(FABRICS[3][look[3]])
			loft(Vector3.ZERO,[[0,.106,.129,0],[.055,.102,.126,-.002],[.091,.074,.091,0],[.11,.013,.012,0]],c,24)
			blob(Vector3(0,.003,.121),Vector3(.099,.009,.083),c.lightened(.09),20)
			var cap=part(att)
			cap.transform=sk.get_bone_global_rest(sk.find_bone(att.bone_name)).affine_inverse()*Transform3D(Basis.IDENTITY,Vector3(0,sk.get_bone_global_rest(sk.find_bone(att.bone_name)).origin.y+.145,.012))
		if not fitting:
			var gun=Node3D.new()
			parent.add_child(gun)
			parent.set_meta("gun",gun)
			for index in 3:gun.add_child(sidearm(index))
			gun.hide()
	return parent
func turn_bone(sk,bone,x,angle):
	var i=sk.find_bone("mixamorig_"+bone)
	var t=sk.get_bone_global_pose(i)
	t.basis=Basis(x,angle)*t.basis
	sk.set_bone_global_pose(i,t)

var exhibits=[]
var showroom_shell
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
	showroom_shell=part(stage_root)
	for i in 48:
		var r=Basis(Vector3.UP,i*TAU/48.)
		box(r*Vector3(0,.035,2.925),Vector3(.024,.009,.083),white,r)
	turntable=part(stage_root)
	for s in [-1,1]:
		var light=OmniLight3D.new()
		light.omni_range=11
		light.light_energy=.94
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

func signboard(at,title,tint,angle=0.):
	var ui=Label3D.new()
	ui.position=at
	ui.rotation.y=angle
	ui.text=title
	ui.pixel_size=.033
	ui.font_size=47
	ui.modulate=tint
	ui.outline_size=8
	ui.visibility_range_end=105.
	scene.add_child(ui)
func businesses(doors,titles,stations):
	var dark=Color("17344c")
	var white=Color("ecf2e9")
	for i in doors.size():
		var p=Vector3(doors[i].x,0,doors[i].y)
		var c=[Color("38edcb"),Color("7edffc"),Color("ffb29c"),Color("ff9368"),Color("e9cf67"),Color("65eaca")][i]
		tube(p+Vector3.UP*.135,1.42,.056,c,Basis.IDENTITY,28)
		if i in [1,5]:
			p.z+=2.
			box(p+Vector3(0,3.8,0),Vector3(16,2,.42),dark)
			for s in [-1,1]:box(p+Vector3(s*5,1.8,0),Vector3(.32,3.6,.32),white)
			signboard(p+Vector3(0,3.8,-.25),titles[i],c,PI)
		else:
			box(p+Vector3(0,4.9,-1.47),Vector3(16,2.1,.42),dark)
			box(p+Vector3(0,3.8,-1.3),Vector3(16,.13,.61),c)
			for s in [-1,1]:
				box(p+Vector3(s*1.13,1.9,-2.16),Vector3(2.16,3.6,.17),Color("36778c"))
				box(p+Vector3(s*.23,1.65,-2.05),Vector3(.1,1.,.12),white)
			signboard(p+Vector3(0,4.9,-1.2),titles[i],c)
	for i in stations.size():
		var water=i in [4,7]
		var p=Vector3(stations[i].x,0,stations[i].y-6.7)
		var red=Color("eb4823")
		if water:box(p-Vector3.UP*.19,Vector3(12,.53,2.7),Color("c27e4b"))
		box(p+Vector3(0,4.83,0),Vector3(14,.79,4.8),white)
		box(p+Vector3(0,5.08,0),Vector3(14.1,.35,4.9),red)
		for s in [-1,1]:
			box(p+Vector3(s*5.2,2.3,-.48),Vector3(.44,4.56,.52),dark)
			var a=p+Vector3(s*3.,.1,.75)
			box(a+Vector3.UP*.84,Vector3(1.13,1.68,.64),red)
			box(a+Vector3.UP*1.6,Vector3(1.24,1.12,.73),white)
			box(a+Vector3(0,1.76,.38),Vector3(.89,.43,.06),dark)
			link(a+Vector3(.58,1.82,0),a+Vector3(.96,.41,0),.052,dark)
			link(a+Vector3(.96,.41,0),a+Vector3(.61,.91,0),.052,dark)
		box(p+Vector3(0,4.8,2.53),Vector3(5,1.85,.26),dark)
		signboard(p+Vector3(0,4.8,2.7),"АЗС",white)
	part(scene)
func chapel(p):
	var ivory=Color("f7ead0")
	var gold=Color("d89e37")
	var copper=Color("367f76")
	box(p+Vector3.UP*5,Vector3(18,10,26),ivory)
	box(p+Vector3.UP*5,Vector3(26,10,16),ivory)
	for r in [Basis.IDENTITY,Basis(Vector3.UP,PI/2)]:
		box(p+Vector3.UP*11.4,Vector3(19,3.1,27),copper,r,.72)
		for s in [-1,1]:
			for j in range(-6,7,3):
				var u=p+r*Vector3(j,5,13.07*s)
				box(u,Vector3(1.5,4,.2),Color("39586e"),r)
				tube(u+Vector3.UP*2,.75,.22,Color("39586e"),r*Basis(Vector3.RIGHT,PI/2),24)
	for i in 5:
		var u=p if i==0 else p+Basis(Vector3.UP,i*PI/2)*Vector3(7,0,7)
		var r=4.4 if i==0 else 2.
		tube(u+Vector3.UP*(10+r),r,2*r,ivory,Basis.IDENTITY,20)
		for j in 12:
			var rot=Basis(Vector3.UP,j*TAU/12)
			box(u+rot*Vector3(0,10+r,r),Vector3(.29*r,r,.13),Color("416671"),rot)
		var top=u+Vector3.UP*(10+2*r)
		loft(top,[[0,r,r,0],[.5*r,1.06*r,1.06*r,0],[r,.8*r,.8*r,0],[1.5*r,.21*r,.21*r,0],[2*r,.02,.02,0]],gold,24)
		box(top+Vector3.UP*2.15*r,Vector3(.18,r,.18),gold)
		box(top+Vector3.UP*2.32*r,Vector3(.56*r,.17,.17),gold)
func villa(p):
	var roof=Color("af5539")
	var sand=Color("f0daae")
	for s in [-1,1]:
		var a=p+Vector3(s*7.,0,0)
		var h=7 if s>0 else 10
		box(a+Vector3.UP*h*.5,Vector3(13,h,27),sand if s<0 else Color("da9977"))
		for j in [-1,1]:
			box(a+Vector3(j*3.54,h+1.6,0),Vector3(8.13,.53,28),roof,Basis(Vector3.BACK,-j*.45))
			for z in [3.,6.,9.]:
				if z>h:continue
				for u in [-4,0,4]:
					box(a+Vector3(u,z,13.52*j),Vector3(2.18,2.09,.24),Color("254961"))
					for side in [-1,1]:box(a+Vector3(u+side*1.43,z,13.54*j),Vector3(.63,2.22,.31),Color("396d65"))
				for k in range(-11,12,4):box(a+Vector3(6.56*s,z,k),Vector3(.21,1.92,2.21),Color("27465b"))
				box(a+Vector3(0,z-1.11,14*j),Vector3(12,.24,1.55),sand)
		box(a+Vector3(2,h+2.6,-7),Vector3(1.45,4.,1.45),sand)
func tower(p,h):
	for j in int(h/4)+1:
		var r=13.8 if j<h/5 else 11.
		tube(p+Vector3.UP*(j*4+2),r,4,Color("315c73") if j%2 else Color("38708d"),Basis.IDENTITY,24)
		tube(p+Vector3.UP*(j*4+3.86),r+.51,.42,Color("dccdbb"),Basis.IDENTITY,24)
	for j in 24:
		var r=Basis(Vector3.UP,j*TAU/24)
		box(p+r*Vector3(0,h*.4,13.77),Vector3(.34,h*.8,.45),Color("8aa3ad"),r)
	tube(p+Vector3.UP*(h+2),.18,16,Color("9fb3bb"))
func mountains():
	var noise=FastNoiseLite.new()
	noise.seed=1873
	noise.frequency=.007
	noise.fractal_octaves=5
	for r in [Basis.IDENTITY,Basis(Vector3.UP,PI/2),Basis(Vector3.UP,-PI/2),Basis(Vector3.UP,TAU)]:
		var last=[]
		for j in range(-135,136):
			var row=[]
			for z in 43:
				var x=j*8.
				var a=noise.get_noise_2d(x,z*9)
				var h=(107+61*sin(x*.016)+76*a+54*noise.get_noise_2d(x*4,z*29))*sin(z*PI/48.)+z*2-18
				if r.z.x<-.8:row.append(r*Vector3(x,h,-492-z*8)+Vector3(1440,0,-384))
				elif r.z.x>.8:row.append(r*Vector3(x,h,-492-z*8)+Vector3(0,0,-384))
				else:row.append(r*Vector3(x,h,-492-z*8)+Vector3(1440 if r.z.x<0 else 0,0,-384))
			if last:
				for z in 42:
					var n=(row[z]-last[z]).cross(row[z+1]-row[z]).normalized()
					var c=Color("456858").lerp(Color("877e77"),smoothstep(42.,139.,row[z].y))
					c=c.lerp(Color("e5edf1"),smoothstep(157.,196.,row[z].y+14*n.y))
					quad(last[z],row[z],row[z+1],last[z+1],c.darkened((1.-n.y)*.32),n)
			last=row
		part(scene).cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func bulb_material(hex):
	var id="bulb"+hex
	if not cache.has(id):
		var m=StandardMaterial3D.new()
		m.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
		m.albedo_color=Color(hex)
		cache[id]=m
	return cache[id]

func sidearm(k):
	var node=Node3D.new()
	var black=Color("191f28")
	var steel=Color("536175")
	var grip=[Color("35373b"),Color("895238"),Color("aa9162")][k]
	var l=[.208,.68,.51][k]
	box(Vector3(0,.037,.044-l*.5),Vector3(.051,.062,l),steel,Basis.IDENTITY,.89)
	box(Vector3(0,-.045,.009),Vector3(.044,.144,.065),grip,Basis(Vector3.RIGHT,-.18))
	box(Vector3(0,-.021,-.054),Vector3(.026,.015,.083),black)
	for i in 7:
		box(Vector3(0,.04,.021-.008*i),Vector3(.054,.036,.004),black)
		box(Vector3(0,-.025-i*.013,.005+.002*i),Vector3(.046,.004,.067),black)
	link(Vector3(0,.043,-l+.06),Vector3(0,.043,-l-.03),.018,black,16)
	box(Vector3(0,.076,-l+.055),Vector3(.011,.022,.021),black)
	if k>0:
		box(Vector3(0,.022,.19),Vector3(.052,.085,.31),grip,Basis(Vector3.RIGHT,.12))
		box(Vector3(0,-.002,.345),Vector3(.06,.148,.031),black)
		box(Vector3(0,-.073,-.147),Vector3(.042,.19,.077),black,Basis(Vector3.RIGHT,.16))
		box(Vector3(0,.018,-l*.66),Vector3(.068,.084,.24),grip)
		for i in 10:box(Vector3(0,.001,-l*.66-.094+i*.021),Vector3(.07,.058,.006),black)
		link(Vector3(0,.115,-.04),Vector3(0,.115,-.212),.034,black,16)
		link(Vector3(0,.115,-.21),Vector3(0,.115,-.22),.027,Color("368bb3"),16)
		box(Vector3(0,.083,-.115),Vector3(.042,.06,.105),black)
	part(node)
	return node

func archipelago(plots,titles):
	var edge=Color("ded1b2")
	var road=Color("414959")
	var bay=Vector3(1440,0,-384)
	box(bay-Vector3.UP*.43,Vector3(960,.63,768),road)
	box(Vector3(1440,-.55,9),Vector3(960,1.04,18),road)
	box(Vector3(1440,-.38,14),Vector3(960,.95,11),edge)
	for x in [480,960,1920]:
		box(Vector3(x,-.2,-384),Vector3(17,.36,768),road)
	for x in range(963,1918,8):
		box(Vector3(x,.02,4.2),Vector3(3.7,.02,.15),Color("fff7db"))
		if x%24==3:palm(Vector3(x,0,15),6.8+1.6*sin(x))
	for x in range(960,1920,96):
		box(Vector3(x,-.28,21),Vector3(5,.63,8),Color("a97345"))
	part(scene)
	for x in range(10,20):
		for z in range(-8,0):
			var k=3 if z==-1 else (6+(x+z)%6)
			if z==-1 and plots.has(x*96+64):k=21
			elif z==-1:k=posmod(x,5)
			elif z==-2 or z==-3:k=14+posmod(x+z,3)
			var key="block"+str(k)
			if not cache.has(key):block(k)
			var b=part(scene,Vector3(x*96,0,z*96),key)
			b.visibility_range_end=292.
			var far_key="skyline"+str(k)
			if not cache.has(far_key):
				for u in [32,64]:
					for v in [32,64]:
						var h=15+6*posmod(u+v+k,6)
						box(Vector3(u,h*.5,v),Vector3(27,h,27),Color("8799a6"))
			var f=part(scene,Vector3(x*96,0,z*96),far_key)
			f.visibility_range_begin=288.
			f.visibility_range_end=840.
			f.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for z in [-96,-576]:crossing(z)
	for i in plots.size():residential(Vector3(plots[i],0,-32),i,titles[i])
	for x in range(990,1900,48):
		var p=Vector3(x,0,-224)
		tube(p+Vector3.UP*33,6,66,Color("236077"),Basis.IDENTITY,24)
		for y in range(28,66,4):tube(p+Vector3.UP*y,6.12,.41,edge,Basis.IDENTITY,24)
		tube(p+Vector3.UP*69,3.8,7,Color("4b677a"))
	part(scene)
func crossing(z):
	var asphalt=Color("343d49")
	var white=Color("eae8d8")
	var iron=Color("273b52")
	var orange=Color("c7512c")
	for i in 60:
		var x=484+i*8
		var p=Vector3(x,0,z)
		box(p-Vector3.UP*.53,Vector3(8.02,1.04,20),asphalt)
		for s in [-1,1]:
			box(p+Vector3(0,.01,s*.17),Vector3(8,.022,.13),Color("f7c04e"))
			box(p+Vector3(0,.012,s*4.25),Vector3(4,.022,.14),white)
			box(p+Vector3(0,.01,s*8),Vector3(8,.02,.16),white)
			box(p+Vector3(0,.34,s*9.39),Vector3(8.02,.76,.53),white)
			box(p+Vector3(0,1.11,s*9.39),Vector3(8,.105,.15),iron)
			box(p+Vector3(0,.91,s*9.39),Vector3(.14,.55,.13),iron)
			if i%4==0:
				link(p+Vector3(0,0,s*9.29),p+Vector3(0,7,s*9.29),.105,iron)
				link(p+Vector3(0,7,s*9.29),p+Vector3(0,7.6,s*6.37),.089,iron)
				box(p+Vector3(0,7.54,s*6.24),Vector3(.39,.18,1.21),white)
			if z==-96:
				var a=p+Vector3(0,4.+32.*pow((x-720.)/240.,2.),s*10.1)
				if x<600:a.y=4.+(x-480.)*.285
				elif x>840:a.y=4.+(960.-x)*.285
				else:a.y=5.+33.*pow((x-720.)/120.,2.)
				if i>0:link(Vector3(x-8,cord(x-8),z+s*10.1),a,.235,orange)
				link(p+Vector3(0,1,s*9.49),a,.061,iron)
			elif i%10!=0:
				var start=x-4
				var b=p+Vector3(-4,1.1+14*sin(PI*(i%10)/10.),10*s)
				link(b,p+Vector3(4,1.1+14*sin(PI*((i+1)%10)/10.),10*s),.49,white)
				link(b,Vector3(start,0,z+s*10),.12,iron)
	if z==-96:
		for x in [600,840]:
			for s in [-1,1]:
				box(Vector3(x,19,z+s*10.7),Vector3(3.4,41,2.4),orange,Basis.IDENTITY,.65)
			for y in [12,29,37]:box(Vector3(x,y,z),Vector3(2,2,22),orange)
	for x in [502,935]:
		var p=Vector3(x,0,z)
		for s in [-1,1]:box(p+Vector3(0,3.7,s*8.83),Vector3(.28,7.4,.28),iron)
		box(p+Vector3.UP*7.4,Vector3(.48,.46,18),iron)
		box(p+Vector3.UP*7.4,Vector3(.57,3.18,13.4),white)
		box(p+Vector3.UP*7.4,Vector3(.6,2.97,13.14),Color("08685d"))
		signboard(p+Vector3(-.34,7.4,0),"↑   ЛАЗУРНЫЙ",white,-PI/2)
		signboard(p+Vector3(.34,7.4,0),"↑   МАРИНА",white,PI/2)
	part(scene)
func cord(x):
	return 4.+minf(x-480,960-x)*.285 if absf(x-720)>120 else 5.+33.*pow((x-720.)/120.,2.)

func residential(p,i,title):
	var cream=Color("f4e3c9")
	var dark=Color("25384b")
	var wood=Color("a46b46")
	var wall=Color(["dbb685","dce5eb","f7e1be","eef4ff","b5764c","ccc5b8"][i])
	var wide=[5.,7.,8.,9.,8.,10.][i]
	var floors=[4,8,1,2,1,2][i]
	var h=4.*floors
	var roof=Color("a94e37") if i%2==0 else dark
	box(p+Vector3.UP*.09,Vector3(27,.12,29),Color("739353"))
	box(p+Vector3(0,.15,11),Vector3(3,.08,9),cream)
	box(p+Vector3.UP*.19,Vector3(2*wide,.15,14),wood)
	box(p+Vector3(0,2,-7),Vector3(2*wide,4,.26),wall)
	for s in [-1,1]:
		box(p+Vector3(s*wide,2,0),Vector3(.27,4,14),wall)
		box(p+Vector3(s*(wide-.29),2,7),Vector3(.58,4,.23),wall)
		box(p+Vector3(s*1.23,2,7),Vector3(.21,4,.24),dark)
		box(p+Vector3(s*(wide+1)/2,1.12,7),Vector3(wide-1,.06,.12),dark)
		box(p+Vector3(s*(wide+1)/2,.48,7),Vector3(wide-1,.62,.22),wall)
		for j in 3:tree(p+Vector3(s*12,0,-9+9*j))
	for j in floors:
		var y=j*4.
		box(p+Vector3(0,y+3.99,.51),Vector3(wide*2+1.22,.3,16),cream)
		if j>0:
			box(p+Vector3(0,y+2,0),Vector3(2*wide,4,14),wall)
			for s in [-1,1]:
				box(p+Vector3(s*wide*.5,y+2,7.08),Vector3(wide*.78,2.92,.17),Color("345368"))
				box(p+Vector3(s*wide*.5,y+1.2,8.35),Vector3(wide,.12,.12),dark)
				for m in 8:box(p+Vector3(s*wide*(m+.5)/8,y+.71,8.35),Vector3(.06,1.1,.07),dark)
	if i in [2,4]:
		for s in [-1,1]:
			box(p+Vector3(s*wide*.54,h+2,0),Vector3(wide*1.24,.45,16),roof,Basis(Vector3.BACK,-s*.44))
			tri(p+Vector3(0,8.18,s*7),p+Vector3(-wide,4,s*7),p+Vector3(wide,4,s*7),wall,Vector3(0,0,s))
	elif i==5:
		for m in range(-8,10,2):box(p+Vector3(m,9.,5),Vector3(.28,.22,10),wood)
	box(p+Vector3(0,3.58,7.23),Vector3(2*wide,.76,.32),dark)
	signboard(p+Vector3(0,4.61,8.71),title,cream)
	tube(p+Vector3(0,.16,17),1.53,.04,Color("fdc659"),Basis.IDENTITY,26)
	# Furnished ground floor with open sea-facing windows
	for j in 19:box(p+Vector3(0,.273,-6.57+.713*j),Vector3(wide*2-.21,.015,.022),Color("895337"))
	for s in [-1,1]:
		box(p+Vector3(s*(wide-1.6),.65,-4.55),Vector3(2.6,.76,3.98),dark)
		box(p+Vector3(s*(wide-1.6),1.,-4.55),Vector3(2.57,.37,3.94),cream)
		box(p+Vector3(s*(wide-1.6),1.21,-4),Vector3(2.58,.13,2.84),Color("417079"))
		blob(p+Vector3(s*(wide-1.6),1.31,-5.95),Vector3(.9,.19,.52),cream)
		if i==0:
			box(p+Vector3(s*(wide-1.6),2.63,-4.55),Vector3(2.6,.32,3.98),cream)
			for off in [-1,1]:box(p+Vector3(s*(wide-2.85),1.53,-4.55+off*1.91),Vector3(.1,2.8,.1),dark)
	box(p+Vector3(0,1.96,-6.82),Vector3(3.7,2.04,.16),dark)
	box(p+Vector3(0,1.96,-6.71),Vector3(3.51,1.81,.06),Color("162430"))
	box(p+Vector3(0,.29,1.35),Vector3(5.3,.035,4),Color("c29572"))
	if i>0:
		box(p+Vector3(-wide+1.2,.58,1.8),Vector3(1.59,.66,4.3),Color("39696c"))
		box(p+Vector3(-wide+.61,1.,1.8),Vector3(.46,1.34,4.25),Color("38656a"))
		box(p+Vector3(wide-1.1,.86,.75),Vector3(1.92,1.23,5.3),dark)
		box(p+Vector3(wide-1.1,1.54,.75),Vector3(2.03,.15,5.45),cream)
		for j in 3:tube(p+Vector3(wide-2.74,.65,j*1.32-.55),.39,.83,wood,Basis.IDENTITY,20)
	for s in [-1,1]:
		tube(p+Vector3(2.2*s,3.49,0),.043,.97,dark)
		tube(p+Vector3(2.2*s,3,0),.41,.4,cream,Basis.IDENTITY,16,.22)
	part(scene).visibility_range_end=480.

func night_lamps():
	var glow=Color("ffdaa2")
	var dark=Color("263744")
	for x in range(-450,1920,48):
		for z in [-96,-576,0]:
			if x>480 and x<960:continue
			for s in [-1,1]:
				var p=Vector3(x,0,z+s*9.5)
				link(p,p+Vector3.UP*7,.096,dark)
				link(p+Vector3.UP*7,p+Vector3(0,7.44,-s*3),.082,dark)
				box(p+Vector3(0,7.44,-s*3),Vector3(.38,.17,1.3),dark)
	part(scene)
	for x in range(-450,1920,48):
		for z in [-96,-576,0]:
			if x>480 and x<960:continue
			for s in [-1,1]:
				var p=Vector3(x,0,z+s*9.5)
				box(p+Vector3(0,7.31,-s*3),Vector3(.41,.14,1.21),glow)
	for x in range(484,960,32):
		for s in [-1,1]:
			for z in [-96,-576]:box(Vector3(x,7.45,z+s*6.24),Vector3(.44,.19,1.3),glow)
	var lamps=part(scene)
	lamps.add_to_group("lamps")
	lamps.material_override=bulb_material("ffdc91")
	lamps.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for x in range(-450,1920,48):
		for z in [-96,-576,0]:
			if x>480 and x<960 and z==0:continue
			for s in [-1,1]:
				var p=Vector3(x,.049,z+s*5.4)
				for i in 20:
					mesh.set_normal(Vector3.UP)
					mesh.set_color(Color(1,.79,.42,.29))
					mesh.add_vertex(p)
					for a in [TAU*i/20,TAU*(i+1)/20]:
						mesh.set_color(Color(1,.87,.56,0.))
						mesh.add_vertex(p+Vector3(12*sin(a),0,4.26*cos(a)))
	var pools=part(scene)
	pools.add_to_group("lamps")
	var m=paint.duplicate()
	m.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	pools.material_override=m
	pools.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func jetski():
	var parent=Node3D.new()
	var black=Color("142332")
	var gold=Color("f79f16")
	var ice=Color("eef8f7")
	var cyan=Color("20dad3")
	var prev=[]
	for i in 44:
		var t=i/43.
		var z=3.45*(t-.5)
		var b=.64*pow(1.-pow(1.-t,5.),.54)*(1.-.19*pow(t,6.))
		var y=.42+.31*pow(1.-t,4.)
		var h=.53*exp(-pow((t-.337)*6.,2.))+.18*exp(-pow((t-.73)*5.,2.))
		var row=[]
		for e in [[0,-.074],[.69,.06],[1,.34],[1.025,.4],[.97,y],[.61,y+.04],[.47,y+.05+h*.54],[.28,y+.06+h],[0,y+.085+h]]:
			row.append(Vector3(e[0]*b,e[1],z))
		if i>0:
			for s in [-1,1]:
				var side=Vector3(s,1,1)
				for j in 8:
					var p=row[j]*side
					var q=prev[j]*side
					var r=prev[j+1]*side
					var n=(q-p).cross(r-q).normalized()*s
					quad(p,q,r,row[j+1]*side,[black,ice,black,gold,black,gold,cyan if i<17 else black,black][j],n)
					if i==43:quad(p,row[j+1]*side,Vector3(0,row[j+1].y,z),Vector3(0,p.y,z),black,Vector3.BACK)
		prev=row
	loft(Vector3(0,.644,.52),[[0,.221,.72,0],[.131,.23,.69,0],[.176,.192,.63,0]],black,28)
	for s in [-1,1]:
		for m in 12:box(Vector3(.437*s,.466,.18+.109*m),Vector3(.103,.024,.044),Color("274156"))
		link(Vector3(.19*s,.87,-.68),Vector3(.31*s,.91,-.94),.038,ice)
		link(Vector3(.24*s,.74,.84),Vector3(.24*s,.81,1.22),.034,cyan)
	blob(Vector3(0,.98,-.505),Vector3(.24,.182,.34),black,24)
	tube(Vector3(0,.183,1.748),.118,.16,black,Basis(Vector3.RIGHT,PI/2),22)
	part(parent)
	return parent

func facility(p,index):
	var white=Color("f3f5ef")
	var ink=Color("26344a")
	var stripe=Color("175899") if index else Color("11a59f")
	var wall=Color("aec3cd") if index else Color("ebf6f1")
	var nameplate="ПОЛИЦИЯ   02" if index else "БОЛЬНИЦА"
	box(p+Vector3.UP*.1,Vector3(24,.14,24),Color("8799a6"))
	box(p+Vector3(0,2.4,-9),Vector3(22,4.8,.26),wall)
	box(p+Vector3(0,2.34,-8.81),Vector3(22,1.58,.18),stripe)
	box(p+Vector3(0,5.08,0),Vector3(22,.31,19.5),white)
	box(p+Vector3(0,7.3,0),Vector3(21,4.5,18.3),wall)
	box(p+Vector3(0,4.03,9.23),Vector3(22,1.94,.39),stripe)
	signboard(p+Vector3(0,4.02,9.57),nameplate,white)
	scene.get_child(-1).pixel_size=.016
	signboard(p+Vector3(0,2.49,-8.64),nameplate,white)
	scene.get_child(-1).pixel_size=.015
	for j in range(-9,10,3):box(p+Vector3(j,7.28,9.19),Vector3(2.57,2.75,.12),Color("284469"))
	for s in [-1,1]:
		box(p+Vector3(s*10.86,2.52,0),Vector3(.32,5.,18.5),wall)
		box(p+Vector3(s*6.51,1.65,9.05),Vector3(9.,3.3,.28),Color("456480"))
		box(p+Vector3(s*6.,4.7,0),Vector3(1.,.11,14.),white)
		for j in 4:
			var b=p+Vector3(5.3*s,.18,-5.7+j*3.1)
			if index:
				box(b+Vector3.UP*.5,Vector3(1.47,1.,2.77),ink)
				box(b+Vector3.UP*1.03,Vector3(1.65,.095,2.89),Color("a98667"))
				box(b+Vector3.UP*1.46,Vector3(.24,.76,.93),ink)
			else:
				box(b+Vector3.UP*.49,Vector3(3.47,.73,1.55),stripe)
				box(b+Vector3.UP*.91,Vector3(3.52,.23,1.59),white)
				blob(b+Vector3(s*1.14,1.09,0),Vector3(.51,.21,.65),white)
	box(p+Vector3(0,.71,-5.34),Vector3(5.26,1.21,.95),stripe)
	box(p+Vector3(0,1.35,-5.34),Vector3(5.42,.09,1.13),white)
	for s in [-1,1]:
		var desk=p+Vector3(1.7*s,1.42,-5.31)
		box(desk+Vector3.UP*.23,Vector3(.11,.5,.09),ink)
		box(desk+Vector3.UP*.48,Vector3(.8,.49,.11),ink)
	if not index:
		box(p+Vector3(0,3.98,-8.64),Vector3(1.24,.39,.2),Color("e4434b"))
		box(p+Vector3(0,3.98,-8.64),Vector3(.39,1.24,.2),Color("e4434b"))
	part(scene).visibility_range_end=300.
	var clerk=person(4 if not index else 5,[2 if not index else 1,3,2,3],true)
	scene.add_child(clerk)
	clerk.position=p+Vector3(0,.19,-6.43)
	clerk.rotation.y=PI
