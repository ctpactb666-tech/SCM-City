extends RefCounted
var g
var a
var season=0
var setting=-1
var snow=ShaderMaterial.new()
var trees=Node3D.new()
var gulls=[]
var predators=[]
var alps=Node3D.new()
var cloud=[]
var noise=FastNoiseLite.new()
const CENTER=Vector3(720,0,-5050)
const SEASONS=["Зима","Весна","Лето","Осень"]
func _init(game):
	g=game
	a=g.art
	snow.shader=preload("res://seasonal.gdshader")
	snow.set_shader_parameter("field",a.detail)
	for item in g.get_children():
		if item is MeshInstance3D and item.material_override==a.paint and (item.visibility_range_end!=0. or item.mesh.get_aabb().size.length()>80):
			item.material_override=snow
	g.cape.lane_mesh.material_override=snow
	g.add_child(trees)
	g.add_child(alps)
	alps.hide()
	noise.seed=186
	noise.frequency=.00152
	noise.fractal_octaves=4
	noise.fractal_gain=.34
	noise.fractal_type=FastNoiseLite.FRACTAL_RIDGED
	coast()
	winter()
	setting=-1
	set_season()
	for i in 12:
		var b=Node3D.new()
		g.add_child(b)
		var white=Color("f7f6ec")
		a.blob(Vector3.ZERO,Vector3(.087,.096,.32),white,8)
		a.blob(Vector3(0,.071,-.26),Vector3(.078,.08,.102),white,8)
		a.link(Vector3(0,.069,-.31),Vector3(0,.054,-.46),.022,Color("f5ac23"))
		a.part(b)
		for s in [-1,1]:
			var p=Vector3(s*.43,.18,.04)
			a.quad(Vector3(0,0,-.16),p-Vector3.BACK*.13,p+Vector3.BACK*.09,Vector3(0,0,.19),white,Vector3.UP)
			a.tri(p-Vector3.BACK*.13,p+Vector3(s*.42,-.19,.13),p+Vector3.BACK*.09,Color("8192a0"),Vector3.UP)
			a.tri(p+Vector3(s*.31,-.14,.074),p+Vector3(s*.53,-.24,.19),p+Vector3(s*.25,-.11,.144),Color("2b3c4b"),Vector3.UP)
			a.part(b)
		gulls.append(b)
	for i in 2:
		var animal=g.blue.sea.animal(7+i,g)
		animal.name="Orca" if i else "Shark"
		predators.append(animal)
func set_season():
	season=setting if setting>=0 else floori((Time.get_date_dict_from_system().month%12)/3.)
	trees.visible=season==0
	a.spruce.material.set_shader_parameter("season",season)
	snow.set_shader_parameter("season",season)
	a.orchard.material.set_shader_parameter("season",season)
	g.ridge.north.surface.set_shader_parameter("season",season)
	for peak in g.get_tree().get_nodes_in_group("summits"):peak.material_override.set_shader_parameter("season",season)
	if alps.get_child_count():
		for n in alps.get_children():n.queue_free()
		cloud.clear()
func cycle():
	setting=setting+1 if setting<3 else -1
	g.settings.set_value("user","season",setting)
	g.settings.save("user://options.cfg")
	set_season()
func winter():
	for pt in [Vector3(-19,0,14),Vector3(67,0,14),Vector3(1361,0,14),Vector3(1500,0,14),Vector3(509,0,350)]:
		a.tube(pt+Vector3.UP*2,.24,4,Color("764f38"))
		for i in 7:
			var r=2.16-i*.25
			a.tube(pt+Vector3.UP*(1.72+i*.84),r,2.4,Color("105046"),Basis.IDENTITY,19,.08)
			a.tube(pt+Vector3.UP*(1.99+i*.84),r*.81,2.02,Color("e1f3fc"),Basis.IDENTITY,19,.025)
		a.part(trees,Vector3.ZERO)
		for i in 92:
			var p=pt+Vector3.UP*(.79+i*.069)+Vector3(cos(i*.39),0,sin(i*.39))*(2.08-i*.018)
			a.blob(p,Vector3.ONE*.083,Color.WHITE,6)
		for i in 5:
			a.link(pt+Vector3.UP*8.01,pt+Vector3.UP*8.01+Basis(Vector3.BACK,TAU*i/5.)*Vector3.UP*.61,.105,Color.WHITE)
		a.part(trees).material_override=a.bulb_material("ffe076")
	for z in [-96,-576]:
		for s in [-1,1]:
			for i in 60:
				var x=480+i*8
				a.link(Vector3(x,.91+a.arch(x),z+s*9.15),Vector3(x+8,.91+a.arch(x+8),z+s*9.15),.067,Color.WHITE)
			for i in 30:
				a.link(Vector3(482+16*i,.08+a.arch(482+16*i),z+s*8.26),Vector3(488+16*i,.08+a.arch(488+16*i),z+s*8.26),.033,Color.WHITE)
		var band=a.part(g)
		band.material_override=a.bulb_material("78e6ff" if z==-96 else "ffb94b")
		band.add_to_group("lamps")
func coast():
	var sand=Color("eac795")
	var white=Color("fcf4df")
	for i in 96:
		var r=Vector3(213,0,103)
		var u=Vector3(sin(TAU*i/96.),0,cos(TAU*i/96.))*r
		var v=Vector3(sin(TAU*(i+1)/96.),0,cos(TAU*(i+1)/96.))*r
		a.tri(Vector3.ZERO,v*.965,u*.965,sand,Vector3.UP)
		a.quad(u*.965,v*.965,v-Vector3.UP*.71,u-Vector3.UP*.71,sand.darkened(.074),Vector3.UP)
		for j in 18:
			var rim=[]
			for point in [u,v]:
				var normal=Vector3(point.x/(213.*213.),0,point.z/(103.*103.)).normalized()
				for d in [2.*j,2.*j+2.]:
					rim.append(point+normal*d-Vector3.UP*(.71+d*.145+maxf(0.,d-8.)*.34))
			a.quad(rim[0],rim[1],rim[3],rim[2],sand.darkened(.05+.03*sin(i*j)),Vector3.UP)
	a.part(g,Vector3(600,0,370))
	for i in 46:
		var t=TAU*i/46.
		var p=Vector3(600+177*cos(t),-1.,370+83*sin(t))
		if p.z>425 and absf(p.x-604)<39:continue
		if absf(p.z-370)<25 or p.z<310 and p.x>538 and p.x<669:continue
		a.blob(p,Vector3(18+5*sin(i),3.7+1.3*sin(i*3),10),sand.lightened(.033*(i%4)),12)
		if i%6==0:a.palm(p,9.)
	a.part(g)
	for x in [-288,1536,600]:
		var rot=Basis(Vector3.UP,-PI/2 if x==600 else 0.)
		var p=Vector3(x,0,370 if x==600 else (-860 if x== -288 else -824))
		var length=306. if x==600 else (166. if x== -288 else 126.)
		a.box(p-Vector3.UP*.34,Vector3(44,.69,length),Color("393f4a"),rot)
		for i in range(-int(length*.46),int(length*.46),10):
			a.box(p+rot*Vector3(0,.021,i),Vector3(.43,.025,5.),white,rot)
		for s in [-1,1]:
			a.box(p+rot*Vector3(16*s,.026,0),Vector3(.27,.025,length),white,rot)
			for i in 6:
				a.box(p+rot*Vector3(s*(2.+2.*i),.025,length*.46),Vector3(1.,.02,8.),white,rot)
		a.part(g)
		for s in [-1,1]:
			for i in range(-int(length*.48),int(length*.48),8):
				a.tube(p+rot*Vector3(s*18,.18,i),.18,.25,white)
		a.part(g).material_override=a.bulb_material("ffdc87")
	var tower=Vector3(525,0,324)
	a.loft(tower,[[0,6,6,0],[4,4,4,0],[22,3.,3.,0],[25,7,7,0],[30,7.6,7.6,0],[31,1,1,0]],white,16)
	a.tube(tower+Vector3.UP*27.3,7.33,4.,Color("29506a"),Basis.IDENTITY,16,7.8)
	for i in 16:
		var dir=Vector3(cos(i*PI/8.),0,sin(i*PI/8.))
		a.link(tower+dir*7.33+Vector3.UP*25,tower+dir*7.89+Vector3.UP*30,.12,white)
	a.link(tower+Vector3.UP*30,tower+Vector3.UP*42,.21,Color("ac4832"))
	for x in [570,619,668]:
		var p=Vector3(x,0,313)
		a.box(p+Vector3.UP*7,Vector3(43,14,39),Color("839aa7"))
		a.box(p+Vector3(0,6.1,19.5),Vector3(35,12.2,.15),Color("304057"))
		for j in 17:a.box(p+Vector3(0,.75*j,19.61),Vector3(35,.061,.14),white)
		for j in 12:a.box(p+Vector3(0,14,-18+3*j),Vector3(44,.45,.25),white)
	a.part(g)
func frame(t):
	for i in gulls.size():
		var b=gulls[i]
		var phase=t*.33+4*i
		var point=Vector2(7 if i<6 else 590,25 if i<6 else 417)
		if i<6 and g.Cape.local(g.pos):point=Vector2(g.pos.x,g.Cape.beach(g.pos.x)+6.)
		if i<6 and g.on_land(g.pos.x):point.x=g.pos.x*.94+point.x*.06
		if g.is_boat(g.v):point=g.pos+g.forward(g.facing)*17.
		var r=7+i*.95
		b.position=g.ground(point+Vector2(cos(phase),sin(phase))*r,5+i*.67+sin(phase*3.))
		b.rotation=Vector3(0,PI-phase,.28)
		var lift=.67*sin(t*8.+i)*smoothstep(-.4,.74,sin(t+i))
		b.get_child(1).rotation.z=-lift
		b.get_child(2).rotation.z=lift
	for i in 2:
		var b=predators[i]
		b.visible=g.is_boat(g.v) and g.pos.y>48 and not g.blue.sea.active
		if b.visible:
			var phase=t*(.19+.061*i)+i*PI
			if not b.has_meta("center") or b.get_meta("center").distance_to(g.pos)>53:
				b.set_meta("center",g.pos+g.forward(g.facing)*15.)
			var next=b.get_meta("center")+Vector2(sin(phase),cos(phase))*(11.+6*i)
			if g.Cape.local(next):next.y=maxf(next.y,g.Cape.beach(next.x)+13.)
			b.position=g.ground(next,-1.23-i*.63+.41*sin(phase*3.4))
			b.rotation.y=phase-PI/2
			b.get_meta("tail").rotation.y=.52*sin(t*4.)
func height(x,z):
	var r=Vector2(x,z).length()
	var ridge=clampf(noise.get_noise_2d(x*.72,z+x*.25)*.64+.44,0.,1.1)
	return 58.+smoothstep(68.,270.,r)*(301.*ridge+24.*sin(x*.012)+42.*sin(z*.008)+42.)
func terrain():
	if cloud:return
	var rock=NoiseTexture2D.new()
	rock.noise=FastNoiseLite.new()
	rock.noise.frequency=.032
	rock.seamless=true
	var mat=ShaderMaterial.new()
	mat.shader=preload("res://alpine.gdshader")
	mat.set_shader_parameter("rock",rock)
	mat.set_shader_parameter("snowline",124. if season==0 else 253.)
	for x0 in range(-2000,2000,500):
		for z0 in range(-2000,2000,500):
			var count=44 if max(abs(x0+250),abs(z0+250))<1100 else 22
			var prev=[]
			for i in count+1:
				var row=[]
				for j in count+1:
					var x=x0+i*500./count
					var z=z0+j*500./count
					var y=height(x,z)
					var stride=500./count
					if count==44 and ((i%2 and absf(z)==1000.) or (j%2 and absf(x)==1000.)):
						y=(height(x-stride,z)+height(x+stride,z))*.5 if i%2 else (height(x,z-stride)+height(x,z+stride))*.5
					var p=Vector3(x,y,z)
					var n=Vector3(height(x-8,z)-height(x+8,z),16.,height(x,z-8)-height(x,z+8)).normalized()
					if i and j:
						for v in [prev[j-1],prev[j],[p,n],prev[j-1],[p,n],row[j-1]]:
							a.mesh.set_normal(v[1])
							a.mesh.add_vertex(v[0])
					row.append([p,n])
				prev=row
			var tile=a.part(alps,CENTER)
			tile.material_override=mat
			tile.visibility_range_end=1820.
	var grad=Gradient.new()
	grad.colors=PackedColorArray([Color("f0f9ff71"),Color("e6f4ff00")])
	var tex=GradientTexture2D.new()
	tex.gradient=grad
	tex.fill=GradientTexture2D.FILL_RADIAL
	tex.fill_from=Vector2(.5,.5)
	tex.fill_to=Vector2(.98,.5)
	for i in 36:
		var puff=Sprite3D.new()
		puff.texture=tex
		puff.billboard=BaseMaterial3D.BILLBOARD_ENABLED
		puff.pixel_size=6.
		puff.scale.y=.21
		puff.position=CENTER+Vector3(1420*sin(i*1.71),228+83*sin(i),1230*cos(i*3.4))
		alps.add_child(puff)
		cloud.append(puff)
