extends RefCounted
# Ground, waterline, pathfinding and rendering share one cross-section in metres.
const LEVELS=[10.,14.,11.,16.,12.,14.]
const FIRST=22
const GREY=Color("343e48")
const WOOD=Color("ac7854")
const CHALK=Color("eae2d0")
var g
var a
var roads=[]
var houses=[]
var surface=ShaderMaterial.new()
var whitewater=ShaderMaterial.new()
var rocks=[]
var lane_mesh
static func local(p):
	return p.x< -480. and p.x>=-1140. and p.y>=-54. and p.y<99.
static func index(x):
	return clampi(roundi((-618.-x)/92.),0,5)
static func center_x(x):
	return -618.-92.*index(x)
static func street(x):
	var t=-x-480.
	return (4.8*sin(t*.036)+2.2*sin(t*.071))*smoothstep(0.,66.,t)
static func sandy(x):
	return x>=-1126. and x< -536. and absf(x-center_x(x))<26.
static func beach(x):
	var u=smoothstep(480.,570.,-x)
	return lerpf(23.8,62.7+3.6*cos((x+618.)*TAU/92.)+1.65*sin(x*.14),u)
static func grade(x):
	var k=index(x)
	var d=-618.-92.*k-x
	if k==0 and d<0:return LEVELS[0]*smoothstep(480.,585.,-x)
	return lerpf(LEVELS[k],LEVELS[clampi(k+int(signf(d)),0,5)],smoothstep(32.,60.,absf(d)))
static func bed(p):
	return -.43-(p.y-beach(p.x))*.118
static func land(p):
	var z=p.y
	var x=p.x
	var h=grade(x)
	if z<11.:
		var verge=smoothstep(32.,43.,absf(x-center_x(x)))*smoothstep(9.,23.,street(x)-z)
		return h+verge*(1.9+sin(x*.65)*.63+cos(z*.32)*.45)
	var flat=lerpf(1.05,bed(p),smoothstep(47.,55.,z))
	var spine=smoothstep(5.,30.,absf(x-center_x(x)))
	var toe=42.+spine*(10.+3.*sin(x*.37))
	var rough=spine*(.48*sin(x*.49+z*.31)+.23*sin(z*.42-x*.34)+1.4*sin(.34*x)+.56*cos(z*.46+x*.22))
	var slope=clampf((z-12.)/(toe-12.),0.,1.)
	var cliff=h+(flat-h)*smoothstep(.0,1.,slope)+rough*sin(PI*slope)
	if z>=14. and z<=47.:
		var footway=lerpf(h,1.05,(z-14.)/33.)
		cliff=lerpf(minf(footway-.1,cliff),cliff,smoothstep(2.,6.,absf(x-center_x(x))))
	return lerpf(lerpf(0.,bed(p),smoothstep(16.,24.,z)),cliff,smoothstep(504.,549.,-x))
static func floor_at(p):
	if p.y>=14. and p.y<=47. and absf(p.x-center_x(p.x))<2.1:
		return lerpf(grade(p.x),1.05,(p.y-14.)/33.)
	return land(p)
func lot(p):
	var i=FIRST+index(p.x)
	if p.y>=-30. and p.y<=street(p.x)+6. and absf(p.x-g.PLOTS[i]-19.)<4.4:return i
	return -1
func valid(p,foot):
	var dx=p.x-center_x(p.x)
	var z=p.y
	if p.x< -1128.:return false
	if p.distance_to(Vector2(-1116.,street(-1116.)))<12.:return true
	if z>=47.:return foot and (sandy(p.x) or z>beach(p.x)+3.)
	if z>13.9:return foot and absf(dx)<1.48
	var lane=street(p.x)
	if absf(z-lane)<(8.7 if foot else 6.35):return true
	if foot and z>lane and z<14.:return absf(dx)<36.
	if absf(dx-19.)<(3.44 if foot else 2.45):
		return z> -20. or (FIRST+index(p.x) in g.properties and z> (-28.1 if foot else -26.6))
	if not foot:return false
	return z>=-18.7 and absf(dx)<30. and absf(dx-3.71)>2.43 or (absf(dx)<1.42 and z> -25.6)
func _init(game):
	g=game
	a=g.art
	surface.shader=preload("res://limestone.gdshader")
	surface.set_shader_parameter("field",a.detail)
	whitewater.shader=preload("res://spindrift.gdshader")
	for x in range(-1140,-480,60):section(x)
	road()
	for i in range(FIRST,FIRST+6):
		var x=g.PLOTS[i]
		var h=grade(x)
		var home=Vector2(x,-33)
		houses.append([home,Vector2(30,18),h+11.])
		houses.append([home+Vector2(19,8),Vector2(9,9),h+4.3])
		g.ridge.build(i,true)
		garden(x,h,i)
	breakers()
func section(x0):
	var prev=[]
	var normals=[]
	for z in range(-54,99,2):
		var slopes=[]
		var row=[]
		for j in 31:
			var x=x0+j*2.
			var p=Vector3(x,land(Vector2(x,z))-.052,z)
			var dx=land(Vector2(x-1,z))-land(Vector2(x+1,z))
			var dz=land(Vector2(x,z-1))-land(Vector2(x,z+1))
			slopes.append(Vector3(dx,2.,dz).normalized())
			if not prev.is_empty() and j>0:
				var col=Color("7e945ac0") if z<14 else (Color("e5c597") if z>=47 else Color("ad938281"))
				a.mesh.set_color(col)
				for k in [0,1,2,0,2,3]:
					match k:
						0:
							a.mesh.set_normal(normals[j-1])
							a.mesh.add_vertex(prev[j-1])
						1:
							a.mesh.set_normal(normals[j])
							a.mesh.add_vertex(prev[j])
						2:
							a.mesh.set_normal(slopes[j])
							a.mesh.add_vertex(p)
						3:
							a.mesh.set_normal(slopes[j-1])
							a.mesh.add_vertex(row[-1])
			row.append(p)
		prev=row
		normals=slopes
	for side in [-54,98]:
		for j in 30:
			var x=x0+j*2.
			var p=Vector3(x,land(Vector2(x,side))-.052,side)
			var q=Vector3(x+2,land(Vector2(x+2,side))-.052,side)
			a.quad(p,q,q-Vector3.UP*24,p-Vector3.UP*24,Color("89776977"),Vector3.BACK*signf(side))
	# Close the cliff behind the houses, down to the mountain shelf.
	for j in 30:
		var x=x0+j*2.
		var p=Vector3(x,land(Vector2(x,-54))-.06,-54.)
		var q=Vector3(x+2,land(Vector2(x+2,-54))-.06,-54.)
		var hills=Vector3(0,0,-12.)
		var last=p
		var prev_q=q
		for k in range(1,9):
			var r=p+hills*k+Vector3.UP*(k*(1.54+.52*sin(x*.053))+.61*sin(x*.69+k))
			var s=q+hills*k+Vector3.UP*(k*(1.54+.52*sin((x+2)*.053))+.61*sin((x+2)*.69+k))
			var n=(prev_q-last).cross(r-last).normalized()
			if x< -550.:a.quad(last,prev_q,s,r,Color("748953c0") if k<5 else Color("85776671"),n)
			last=r
			prev_q=s
	if x0==-1140:
		for z in range(-54,98,2):
			var p=Vector3(x0,land(Vector2(x0,z))-.05,z)
			var q=Vector3(x0,land(Vector2(x0,z+2))-.05,z+2)
			a.quad(p,q,q-Vector3.UP*22,p-Vector3.UP*22,Color("89776977"),Vector3.LEFT)
	a.part(g).material_override=surface
func road():
	for j in 324:
		var x=-480.-2*j
		var p=Vector2(x,street(x))
		var q=Vector2(x-2,street(x-2))
		roads.append([p,q])
		var u=Vector3(x,grade(x),p.y)
		var v=Vector3(q.x,grade(q.x),q.y)
		for s in [-1,1]:
			var r=Vector3.BACK*s
			a.quad(u,v,v+r*6.7,u+r*6.7,GREY,Vector3.UP)
			a.quad(u+r*6.7,v+r*6.7,v+r*8.6,u+r*8.6,Color("958a7a"),Vector3.UP)
			for offset in [.105,6.17]:
				if offset<1. and j%4>1:continue
				var delta=r*offset+Vector3.UP*.021
				a.quad(u+delta,v+delta,v+delta+r*.12,u+delta+r*.12,Color("f3bb5d") if offset<1. else CHALK,Vector3.UP)
		if j%8==4 and absf(x-center_x(x))>8.:
			a.tube(u+Vector3(0,.45,7.14),.075,.94,CHALK)
			a.tube(u+Vector3(0,.71,7.14),.083,.16,GREY)
		if j%36==7 and absf(x-center_x(x)+0.)>4. and absf(x-center_x(x)-19.)>6.:
			var post=u+Vector3(0,0,-7.42)
			a.tube(post+Vector3.UP*3.4,.11,6.8,GREY,Basis.IDENTITY,8,.066)
			a.link(post+Vector3.UP*6.4,post+Vector3(0,7.2,2.1),.072,GREY)
			a.box(post+Vector3(0,7.17,2.32),Vector3(.34,.1,.84),CHALK)
	var bulb=Vector3(-1116.,LEVELS[-1],street(-1116.))
	a.tube(bulb-Vector3.UP*.044,12.85,.108,GREY,Basis.IDENTITY,52)
	for j in 35:
		var az=j*.127-2.16
		var point=bulb+Vector3(-cos(az),0,sin(az))*12.37
		a.tube(point+Vector3.UP*.47,.056,.94,GREY)
		if j>0:
			var before=bulb+Vector3(-cos(az-.127),0,sin(az-.127))*12.37
			a.link(point+Vector3.UP*.86,before+Vector3.UP*.86,.087,CHALK)
	lane_mesh=a.part(g)
func garden(x,h,i):
	var base=Vector3(x,h,0)
	var steps=ceili((h-1.05)/.174)
	var dy=(h-1.05)/steps
	var dz=33./steps
	roads.append([Vector2(x,street(x)),Vector2(x,-24.55)])
	roads.append([Vector2(x+18,street(x+18)),Vector2(x+19,-23)])
	for n in steps:
		var here=base+Vector3(0,-dy*(n+.5),14.+dz*(n+.5))
		a.box(here-Vector3.UP*.135,Vector3(3.43,.27,dz+.015),WOOD)
		a.box(here+Vector3(0,.004,dz*.46),Vector3(3.47,.022,.048),CHALK)
		if n%5==0:
			for s in [-1,1]:
				var foot=here+Vector3(s*1.61,0,0)
				a.tube(foot-Vector3.UP*2.,.071,5.98,GREY)
	for s in [-1,1]:
		for k in [0.,.39,.9]:
			a.link(base+Vector3(s*1.61,k,14),base+Vector3(s*1.61,k-h+1.05,47),.038 if k>.5 else .021,GREY)
		for j in 7:
			var post=base+Vector3(s*(2.3+j*2.7),.5,12.8)
			a.tube(post,.042,1.,GREY)
			if j<6:a.link(post+Vector3.UP*.49,post+Vector3(s*2.72,.49,0),.046,WOOD)
		a.palm(base+Vector3(s*23.,0,9),7.+cos(i+s))
	for k in 6:
		var z=street(x)-8.5
		a.box(base+Vector3(0,.012,z+(13.96-z)*(k+.5)/6.),Vector3(3.38,.05,(13.96-z)/6.-.036),CHALK)
	var end=street(x+19.)-6.63
	a.box(base+Vector3(19,.007,(-16.+end)*.5),Vector3(8.58,.075,end+16.8),Color("b8ad96"))
	for j in range(2,8):
		var z=lerpf(-16.,end,j*.125)
		a.box(base+Vector3(19,.05,z),Vector3(8.43,.012,.023),GREY)
	for j in [-1,1]:
		for k in 3:
			var pillar=base+Vector3(19.+4.34*j,.4,lerpf(-16.,end,.42*k))
			a.tube(pillar,.112,.8,GREY)
			a.tube(pillar+Vector3.UP*.41,.111,.095,CHALK)
	# Dense ground cover and native clumps frame, but never block, the beach access.
	var rng=RandomNumberGenerator.new()
	rng.seed=1600+i
	for s in [-1,1]:
		for t in 36:
			var px=x+s*rng.randf_range(3.,41.)
			var z=rng.randf_range(14.1,46.)
			var y=land(Vector2(px,z))
			var place=Vector3(px,y-.25,z)
			var size=rng.randf_range(.65,1.56)
			if t%4==0:a.orchard.bush(place,size,Color("475d32"),i%2==0)
			else:a.orchard.grass(place,size,Color("a59857") if t%2 else Color("939b4d"))
		for j in 27:
			var px=x+s*rng.randf_range(3.,32.)
			var z=46.5+rng.randf_range(-1.,3.)
			var place=Vector3(px,land(Vector2(px,z))-.12,z)
			a.orchard.grass(place,rng.randf_range(.38,.88),Color("ad9e51"))
		for j in 4:
			var place=base+Vector3(s*24.+s*j*2.8,-.25,8.+2.*cos(j*3.))
			if j==1 or (j==3 and i%2==0):a.palm(place,5.3+rng.randf()*3.)
			a.orchard.bush(place,2.3,Color("366138"),true,16)
	var features=a.part(g)
	features.material_override=a.paint.duplicate()
	features.visibility_range_end=630.
	a.signboard(base+Vector3(-3.1,1.14,10.6),g.HOMES[i],CHALK,PI,null,.009)
	a.box(base+Vector3(-3.1,.78,10.75),Vector3(2.42,1.64,.24),GREY)
	a.part(g).visibility_range_end=115.
func boulder(pt,r,rng):
	var tilt=rng.randf_range(-.23,.23)
	var phase=rng.randf_range(-PI,PI)
	var tone=Color("796857").lightened(rng.randf_range(0.,.26))
	tone.a=.4
	var last=[]
	for tier in [Vector2(-1.,1.02),Vector2(.16,1.),Vector2(.73,.81),Vector2(.94,.48),Vector2(1.,.04)]:
		var row=[]
		for j in 10:
			var az=phase+TAU*j*.1
			var radius=tier.y*(.95+.19*sin(az*3.+phase)+.126*cos(az*5.+3.+tier.x)+.053*sin(tier.x*12.+az*6.))
			var x=radius*sin(az)
			var z=radius*cos(az)
			row.append(pt+Vector3(x+tilt*tier.x,tier.x+tilt*x+.136*cos(3.*az+phase)+.102*sin(az*4.-tier.x),z)*r)
		if last:
			for j in 10:
				var k=(j+1)%10
				var n=(last[k]-last[j]).cross(row[j]-last[j]).normalized()
				a.quad(last[j],last[k],row[k],row[j],tone,n)
		last=row
	for j in range(1,9):a.tri(last[0],last[j],last[j+1],tone,Vector3.UP)
func breakers():
	var rng=RandomNumberGenerator.new()
	rng.seed=664
	for i in 7:
		var x=-572.-92.*i
		for k in 25:
			var px=x+rng.randf_range(-15.,15.)
			var z=beach(px)+rng.randf_range(-8.2,4.8)
			var r=rng.randf_range(.62,3.8)
			var pt=Vector3(px,bed(Vector2(px,z))-r*.22,z)
			var scale3=Vector3(r*1.16,r*rng.randf_range(.7,1.7),r*.78)
			rocks.append([Vector2(px,z),r])
			boulder(pt,scale3,rng)
		for j in 34:
			var px=x+rng.randf_range(-32.,32.)
			var z=rng.randf_range(24.,49.)
			var r=rng.randf_range(1.33,4.71)
			var pt=Vector3(px,land(Vector2(px,z))-r*.45,z)
			boulder(pt,Vector3(r*1.36,r,r*.79),rng)
		a.part(g).material_override=surface
		for j in 70:
			var px=x+rng.randf_range(-13.,13.)
			var q=Vector3(px,-.56,beach(px)+6.+rng.randf_range(-1.,1.5))
			var r=rng.randf_range(.022,.102)
			a.tri(q+Vector3.LEFT*r,q+Vector3.UP*r*2,q+Vector3.RIGHT*r,Color.WHITE,Vector3.BACK)
		var foam=a.part(g)
		foam.material_override=whitewater
		foam.extra_cull_margin=6.
		foam.visibility_range_end=170.
func blocks(p,r):
	if absf(p.x-center_x(p.x))<25.-r or absf(p.y-beach(p.x))>13.+r:return false
	for rock in rocks:
		if rock[0].distance_squared_to(p)<pow(rock[1]*1.18+r,2.):return true
	return false
func tick():
	whitewater.set_shader_parameter("strength",g.weather.weather.x)
	surface.set_shader_parameter("tide",g.weather.tide)
	surface.set_shader_parameter("strength",g.weather.weather.x)
	surface.set_shader_parameter("elapsed",g.weather.clock)
