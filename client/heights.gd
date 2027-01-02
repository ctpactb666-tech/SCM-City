extends RefCounted
# Northern ridge of Lazurny. Keep plot IDs 0..5 compatible with SCM1.
const ROAD=-976.
const CENTRE=-1001.
const RAMP=1248.
const HEIGHT=52.
const STONE=Color("eae4d7")
const METAL=Color("253443")
const BRASS=Color("dbab66")
var north
var preview=false
var arc=0.
var g
var a
var water=ShaderMaterial.new()
var glass=ShaderMaterial.new()
var finish=ShaderMaterial.new()
var lamps=StandardMaterial3D.new()
var screens={}
func _init(game):
	g=game
	a=g.art
	lamps.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	lamps.albedo_color=Color("ffe5ad")
	glass.shader=preload("res://glazing.gdshader")
	water.shader=preload("res://lagoon.gdshader")
	finish.shader=preload("res://residence.gdshader")
	for m in [glass,water,finish]:m.set_shader_parameter("field",a.detail)
	landscape()
	valley()
	for i in range(6,16):build(i)
	north=preload("res://north.gd").new(game)
func facade(dt):
	arc+=dt
	var target=g.ground(g.room_center(g.house),2.85)
	var angle=.67*sin(arc*.47-.86)
	g.cam.position=target+Vector3(sin(angle)*29.,6.+2.*cos(arc*.6),cos(angle)*29.)
	g.cam.look_at(target)
func grade(pt):
	if north and pt.x<930. and pt.y< -766.:return north.level(pt)
	if pt.x<1030. or pt.x>1866. or pt.y> -766.:return 0.
	# Keep the entire eastern runway and its verges at sea level.
	var apron=maxf(absf(pt.x-1536.)-28.,absf(pt.y+824.)-70.)
	return HEIGHT*smoothstep(778.,962.,-pt.y)*smoothstep(0.,70.,apron)
func meadow(pt):
	if absf(pt.x-1536.)<=28. and pt.y>=-894.:return false
	return pt.x>=1032. and pt.x<=1864. and pt.y< -777. and pt.y> -966. and absf(pt.x-RAMP)>10.
func level(pt):
	if g.Cape.local(pt):return g.Cape.floor_at(pt)
	if a.urban.outside(pt):return a.urban.ledge(pt)
	if not meadow(pt):return grade(pt)
	# Same diagonal and eight-metre samples as the visible eastern foothills.
	var x=floorf(pt.x/8.)*8.
	var z=floorf((pt.y+766.)/8.)*8.-766.
	var u=(pt.x-x)/8.
	var v=(pt.y-z)/8.
	var p=terrain_pt(x,z).y
	var q=terrain_pt(x+8.,z+8.).y
	var b=terrain_pt(x+8.,z).y if u>=v else terrain_pt(x,z+8.).y
	var y=p*(1.-maxf(u,v))+q*minf(u,v)+b*absf(u-v)
	var blend=smoothstep(10.,15.,absf(pt.x-RAMP))*smoothstep(777.,784.,-pt.y)*smoothstep(-966.,-961.,pt.y)
	return lerpf(grade(pt),y,blend)
func bay(i):
	if i>=22:return g.room_center(i)+Vector2(19.,9.4)
	if i>=16:return north.bay(i)
	return Vector2(g.PLOTS[i]+19.,CENTRE+9.4)
func lot_at(p):
	if g.Cape.local(p):return g.cape.lot(p)
	if p.x<930.:return north.lot_at(p)
	if p.y< -997 or p.y>ROAD-7.:return -1
	for i in range(6,16):
		if absf(p.x-bay(i).x)<4.8:return i
	return -1
func valid(p,foot):
	if p.x<930.:return north.valid(p,foot)
	var width=8. if foot else 6.7
	if p.x>=1056-width and p.x<=1840+width and (absf(p.y+1104)<width or (p.y>=-1104 and p.y<=ROAD and minf(absf(p.x-1056.),absf(p.x-1840.))<width)):return true
	var lot=lot_at(p)
	if lot>=6 and lot in g.properties and p.y>=CENTRE+(5. if foot else 7.) and absf(p.x-bay(lot).x)<(3.43 if foot else 2.48):return true
	if absf(p.x-1536.)<=28. and p.y>=-894.:return true
	if meadow(p):
		if absf(p.x-RAMP)<(11.25 if foot else 12.2) and guard(p.y):return false
		if not a.urban.clear(p,.44 if foot else 1.18):return false
		var dx=level(p+Vector2.RIGHT*2.)-level(p-Vector2.RIGHT*2.)
		var dz=level(p+Vector2.DOWN*2.)-level(p-Vector2.DOWN*2.)
		return Vector2(dx,dz).length()<(3.7 if foot else 2.85)
	var m=(10.2 if foot else 9.5) if guard(p.y) else 11.
	return (absf(p.x-RAMP)<=m and p.y>=ROAD) or (p.x>=1050 and p.x<=1846 and absf(p.y-ROAD)<=m)
func guard(z):
	return z< -801. and z> -950. and absf(z+870.)>17.
func terrain_pt(x,z):
	var h=grade(Vector2(x,z))
	if z>=-782.:return Vector3(x,-.52,z)
	var d=minf(absf(x-RAMP),absf(z-ROAD))
	if z<=-965. and z>=-1130.:return Vector3(x,HEIGHT-.32,z)
	if absf(x-1536.)<=32. and z>=-894.:return Vector3(x,-.54,z)
	var w=smoothstep(12.,61.,d)*smoothstep(785.,849.,-z)*smoothstep(0.,55.,absf(x-1536.)+maxf(0.,-z-894.)-30.)
	return Vector3(x,h-.41+w*(4.1*sin(x*.057)+2.1*sin(x*.12+z*.089)+1.4*cos(z*.112)-2.+maxf(0.,-z-1022.)*.55),z)
func landscape():
	var green=Color("588054")
	for i in range(1032,1864,8):
		for z in range(-1190,-766,8):
			var p=terrain_pt(i,z)
			var b=terrain_pt(i+8,z)
			var c=terrain_pt(i,z+8)
			var n=(c-p).cross(b-p).normalized()
			a.quad(p,b,terrain_pt(i+8,z+8),c,green.lerp(Color("8b8475"),1.-n.y),n)
	a.part(g)
	for j in 52:
		var x=1040.+j*16.
		for z in [-1050.-21.*sin(x*.09),-932.+18.*cos(x*.08),-871.+11.*sin(x*.07)]:
			if absf(x-1056)>12 and absf(x-1840)>12 and absf(x-RAMP)>21 and (absf(x-1536)>30 or z< -900):
				a.tree(terrain_pt(x,z))
				a.urban.index_at(a.urban.cells,Vector2(x,z),[Vector2(x,z),.31])
	a.part(g).visibility_range_end=460.
	var asphalt=Color("38414b")
	for j in 105:
		var z=-766.-j*2.
		var p=Vector3(RAMP,level(Vector2(RAMP,z)),z)
		var q=Vector3(RAMP,level(Vector2(RAMP,z-2)),z-2)
		var rot=Basis(Vector3.RIGHT,atan2(q.y-p.y,2.))
		var mid=(p+q)*.5
		var length=p.distance_to(q)+.02
		a.box(mid-Vector3.UP*.15,Vector3(22,.3,length),asphalt,rot)
		if j<99:
			if j%4<2:a.box(mid+Vector3.UP*.014,Vector3(.18,.018,length),STONE,rot)
			for s in [-1,1]:
				a.box(mid+Vector3(s*8.6,.02,0),Vector3(.11,.025,length),STONE,rot)
				if not guard(mid.z):continue
				a.box(mid+Vector3(s*10.8,.37,0),Vector3(.24,.74,length),STONE,rot)
				a.box(mid+Vector3(s*10.8,.78,0),Vector3(.28,.11,length),METAL,rot)
	a.box(Vector3(1448,HEIGHT-.13,ROAD),Vector3(820,.26,22),asphalt)
	for x in range(1040,1856,8):
		a.box(Vector3(x,HEIGHT+.016,ROAD),Vector3(4,.016,.14),STONE)
		for s in [-1,1]:
			if s==1 and absf(x-RAMP)<16:continue
			a.box(Vector3(x,HEIGHT+.016,ROAD+s*8.6),Vector3(8,.022,.1),STONE)
			a.box(Vector3(x,HEIGHT+.022,ROAD+s*10),Vector3(8,.058,2.5),Color("b8b8b5"))
	a.part(g)
	a.box(Vector3(RAMP+11.,2.6,-779),Vector3(.17,5.2,.17),METAL)
	a.box(Vector3(RAMP+11.,5,-779),Vector3(12,2.7,.3),METAL)
	a.signboard(Vector3(RAMP+11.,5,-778.8),"ВЫСОТЫ   ↑",BRASS)
	for x in range(1056,1850,32):
		if absf(x-RAMP)<16:continue
		var base=Vector3(x,HEIGHT,ROAD+10.75)
		a.tube(base+Vector3.UP*2.7,.095,5.4,METAL)
		a.box(base+Vector3(0,5.4,-.78),Vector3(.36,.14,1.8),METAL)
	a.part(g)
	for x in range(1056,1850,32):
		if absf(x-RAMP)>=16:a.box(Vector3(x,HEIGHT+5.31,ROAD+9.55),Vector3(.3,.055,.85),STONE)
	a.part(g).material_override=lamps
func build(i,coastal=false):
	var p=g.ground(g.room_center(i)) if coastal else Vector3(g.PLOTS[i],HEIGHT,CENTRE)
	var j=i-6
	var w=g.WIDTH[i]
	var sign=-1. if j%2 else 1.
	var wood=Color(["9d5a35","764e38","b37650","664534","b3815b"][j%5])
	var stucco=Color(["faf3e6","c9d0d5","dfd6cc","b9b8ad","fff1d9"][j%5])
	var node=Node3D.new()
	node.name="Residence_%02d"%(j+1)
	g.add_child(node)
	node.position=p
	a.box(Vector3(0,-.17,0),Vector3(70. if coastal else 79.99,.32,37),Color("66965d19"))
	a.box(Vector3(0,.1,3.8),Vector3(2*w+12,.3,21),stucco)
	a.box(Vector3(0,.255,0),Vector3(w*2,.055,14),wood)
	for n in 30:a.box(Vector3(0,.286,n*.46-6.73),Vector3(w*2,.005,.014),wood.darkened(.31))
	a.box(Vector3(0,2.31,-7),Vector3(w*2,4.14,.28),stucco)
	for s in [-1,1]:
		a.box(Vector3(w*s,2.31,0),Vector3(.26,4.14,14),stucco)
		for x in [1.75,4.6,7.4,w]:a.box(Vector3(x*s,2.24,7),Vector3(.096,4.,.14),METAL)
		# Bed and headboard
		var at=Vector3(s*(w-1.7),0,-4.58)
		a.box(at+Vector3.UP*.63,Vector3(2.6,.69,3.8),METAL)
		a.box(at+Vector3.UP*.99,Vector3(2.56,.29,3.74),STONE)
		a.box(at+Vector3(0,1.15,.42),Vector3(2.58,.14,2.77),Color("708e8a"))
		a.blob(at+Vector3(0,1.24,-1.23),Vector3(.92,.17,.46),STONE)
		for n in 6:a.box(Vector3(s*(w-2.95+n*.52),1.42,-6.8),Vector3(.495,2.16,.19),wood)
		if s<0:continue
		for n in 3:
			var seat=Vector3(-w+1.23,0,n*1.25)
			a.box(seat+Vector3.UP*.63,Vector3(1.38,.67,1.23),Color("e6d3bc"))
			a.blob(seat+Vector3(-.54,1.09,0),Vector3(.29,.64,.65),STONE)
			a.box(Vector3(w-1.6,.87,n*1.43),Vector3(2,1.2,1.44),wood)
		a.box(Vector3(w-1.6,1.5,1.44),Vector3(2.14,.11,4.44),STONE)
		a.palm(Vector3(23*s,0,9),6.2+j*.24)
		a.palm(Vector3(28*s,0,4),8.9-j*.17)
	a.box(Vector3(0,2.15,-6.82),Vector3(5.2,2.7,.16),METAL)
	a.box(Vector3(0,2.15,-6.71),Vector3(5.,2.5,.04),Color("101c28"))
	a.box(Vector3(0,.3,1),Vector3(6,.03,4),Color("ccbaa381"))
	# Slatted media wall, floating console, soundbar and a live screen.
	for s in [-1,1]:
		for r in 12:a.box(Vector3(s*(2.86+.194*r),2.22,-6.76),Vector3(.128,3.8,.29),wood.lightened(.1*(r%2)))
		for j0 in 3:
			var offset=Vector3(s*(2.96+j0*.77),.74,-6.33)
			a.box(offset,Vector3(.755,.51,.64),wood)
			a.box(offset+Vector3(0,.15,.328),Vector3(.31,.022,.03),BRASS)
		a.tube(Vector3(5.41*s,.68,-6.09),.32,.81,METAL,Basis.IDENTITY,14,.414)
		for j0 in 8:
			var stem=Vector3(5.41*s,1.08,-6.09)
			var tip=stem+Vector3(.38*sin(j0*5.),.55+.45*cos(j0*3.),.32*cos(j0*5.))
			a.link(stem,tip,.024,Color("586943"))
			a.blob(tip,Vector3(.16,.29,.12),Color("497459").lightened(.03*j0),8)
	a.box(Vector3(0,.673,-6.46),Vector3(5.28,.15,.44),wood)
	a.box(Vector3(0,.812,-6.37),Vector3(2.48,.13,.17),METAL)
	var tv=MeshInstance3D.new()
	tv.name="CoastTV"
	tv.mesh=QuadMesh.new()
	tv.mesh.size=Vector2(4.91,2.44)
	tv.position=Vector3(0,2.15,-6.674)
	tv.material_override=ShaderMaterial.new()
	tv.material_override.shader=preload("res://coast_tv.gdshader")
	tv.visibility_range_end=57.
	node.add_child(tv)
	screens[i]=tv
	for n in 4:
		a.link(Vector3(-2+n*1.3,4,0),Vector3(-2+n*1.3,3.1-.24*sin(n),0),.017,METAL)
		a.tube(Vector3(-2+n*1.3,3.-.24*sin(n),0),.25,.27,BRASS,Basis.IDENTITY,16,.14)
	var u=Vector3(sign*(2+j%3),0,-.6)
	var length=6.9+j%4
	if i==27:
		# Four slabs around an open stairwell, no horizontal plane through the flight.
		for rect in [Rect2(-13.8,-8.2,19.9,17.4),Rect2(8.52,-8.2,5.28,17.4),Rect2(6.1,-8.2,2.42,4.1),Rect2(6.1,4.,2.42,5.2)]:
			var center=rect.get_center()
			a.box(Vector3(center.x,4.25,center.y),Vector3(rect.size.x,.42,rect.size.y),stucco)
			a.box(Vector3(center.x,4.48,center.y),Vector3(rect.size.x,.08,rect.size.y),METAL)
	else:
		a.box(Vector3(0,4.25,.5),Vector3(w*2+3.6,.42,17.4),stucco)
		a.box(Vector3(0,4.48,.5),Vector3(w*2+3.62,.08,17.42),METAL)
	a.box(u+Vector3.UP*6.37,Vector3(length*2,3.84,11),wood)
	a.box(u+Vector3(0,6.42,5.52),Vector3(length*2-.25,3.36,.1),Color("27496033"))
	for n in 9:a.box(u+Vector3((n-4)*length*.24,6.39,5.61),Vector3(.08,3.53,.1),METAL)
	a.box(u+Vector3(0,8.4,.4),Vector3(length*2+1.7,.36,13.66),stucco)
	a.box(u+Vector3(0,8.62,.4),Vector3(length*2+1.74,.11,13.7),METAL)
	for n in 9:
		a.box(u+Vector3(sign*(length-2.8+n*.36),6.4,5.92),Vector3(.14,3.89,.51),wood)
		a.box(Vector3((n-4)*w*.25,5.01,8.76),Vector3(.044,1.04,.05),METAL)
	a.box(Vector3(0,5.54,8.76),Vector3(w*2,.075,.08),METAL)
	for n in 18:
		a.box(Vector3(sign*(w+1.9),4.77,-4.+n*.68),Vector3(4.5,.17,.32),wood)
	for n in [-4,7]:a.box(Vector3(sign*(w+3.9),2.49,n),Vector3(.21,4.55,.21),METAL)
	# Private lane and pool on opposite sides, so the entrance is always accessible.
	# Vary the exposed wing and roof profile along the ridge.
	var wing=-sign*(w-1.42)
	if j%3!=1 and i!=27:
		a.box(Vector3(wing,5.25,-2.8),Vector3(3.14,10.5,4.81),METAL)
		for r in 31:
			a.box(Vector3(wing, .17+r*.331,-.36),Vector3(3.1,.303,.14),wood if j%3==2 else stucco)
		a.box(Vector3(wing,10.54,-2.8),Vector3(3.41,.2,5.),stucco)
	if j%3==1:
		for end in [-1,1]:
			a.box(u+Vector3(end*(length+.32),6.34,1.53),Vector3(.58,4.,10.82),stucco)
		for r in 24:
			a.box(Vector3(-w+1+r*.22,2.18,7.44),Vector3(.09,3.98,.49),wood)
	if j%2==0:
		for n in 4:
			a.box(Vector3(wing+sign*(n*.51-1),2.13,8.48),Vector3(.21,4.09,.96),wood)
	for n in 18:
		a.box(Vector3(-w-5.9+n*1.86,.252,10.79),Vector3(.018,.006,6.3),Color("b8ad9b"))
	for n in 6:
		a.box(Vector3(0,.252,8+n*1.1),Vector3(w*2+12,.006,.02),Color("b8ad9b"))
	for side in [-1,1]:
		var place=Vector3(side*(w-1.25),4.52,7.56)
		a.box(place+Vector3.UP*.31,Vector3(1.76,.66,1.14),stucco)
		for n in 4:a.orchard.bush(place+Vector3(.4*n-.6,.6,.02),.52,Color("43764b"),true)
	var pool=Vector3(-sign*7.7,.285,10.84)
	a.box(pool,Vector3(10.23,.09,5.5),STONE)
	for n in 2:
		var deck=Vector3(sign*(6.4+2.1*n),0,10.7)
		a.box(deck+Vector3.UP*.55,Vector3(1.27,.28,3.1),wood)
		a.box(deck+Vector3.UP*.75,Vector3(1.21,.17,3.01),STONE)
		a.box(deck+Vector3(0,1.07,-1.12),Vector3(1.23,.21,1.2),STONE,Basis(Vector3.RIGHT,.58))
	for n in 8:a.box(Vector3(0,.031,14.4+n*.39),Vector3(3.21,.09,.34),STONE)
	a.box(Vector3(3.71,1.1,14.16),Vector3(4.27,2.18,.27),METAL)
	for n in range(-16,17):
		if abs(n)<3 or (n>=7 and n<=12) or absf(absf(n*2)-32.)<9.:continue
		var hedge=Vector3(n*2,.02,14.1)
		for j0 in 3:
			a.orchard.bush(hedge+Vector3(.68*(j0-1),0,.22*cos(n)),.87+.28*cos(n+j0),Color("2d5a39"),(n+i)%3==0,11)
			a.orchard.grass(hedge+Vector3(.64*(j0-1),0,.8),.54,Color("708e3f"))
	# Recessed carport next to the garden. Driveway joins the upper road.
	a.box(Vector3(19,-.04,10.43),Vector3(8.7,.11,15.87),Color("727981"))
	a.box(Vector3(19,1.94,3.8),Vector3(8.7,3.91,.37),wood)
	a.box(Vector3(19,4.02,7.77),Vector3(9.18,.34,8.52),stucco)
	a.box(Vector3(19,4.21,7.77),Vector3(9.21,.06,8.55),METAL)
	for s in [-1,1]:
		a.box(Vector3(19+s*4.06,1.95,7.74),Vector3(.32,3.9,8.1),METAL)
		a.box(Vector3(19+s*3.1,.025,8.56),Vector3(.08,.02,6.6),STONE)
	for n in 17:a.box(Vector3(19,.16+.22*n,4.),Vector3(7.86,.035,.038),METAL)
	preload("res://estate.gd").summit(a,6+i%2 if coastal and i<24 else i)
	var house=a.part(node)
	house.name="StoneAndTimber"
	house.material_override=finish
	house.visibility_range_end=790 if coastal else 480
	furnish(node,pool,w,sign,j,wood)
	for n in 12:
		a.box(u+Vector3((n-5.5)*length*.16,6.4,5.64),Vector3(.038,3.41,.039),STONE)
	a.part(node).material_override=glass
	a.box(pool+Vector3.UP*.074,Vector3(9.86,.075,5.15),STONE)
	a.part(node).material_override=water
	a.box(Vector3(0,5.,8.75),Vector3(2*w,.92,.026),STONE)
	for s in [-1,1]:
		var left=Vector3(s*1.14,.28,7.012)
		var right=Vector3(s*w,.28,7.012)
		a.quad(left,right,right+Vector3.UP*3.76,left+Vector3.UP*3.76,STONE,Vector3.BACK)
		a.box(Vector3(s*1.31,2.18,7.043),Vector3(.058,3.8,.051),METAL)
	a.quad(Vector3(-1.14,3.04,7),Vector3(1.14,3.04,7),Vector3(1.14,4.07,7),Vector3(-1.14,4.07,7),STONE,Vector3.BACK)
	a.part(node).material_override=glass
	a.box(Vector3(19.,3.79,11.76),Vector3(7.8,.074,.11),BRASS)
	for y in [4.1,8.31]:
		a.box(Vector3(0,y,9.21) if y<5 else u+Vector3(0,y,7.24),Vector3(w*2+3 if y<5 else length*2+1,.044,.04),BRASS)
	a.part(node).material_override=lamps
	if i==27:preload("res://panorama.gd").build(a,node,glass,lamps)
	a.signboard(p+Vector3(3.71,1.1,14.32),"%02d"%(i-21 if coastal else j+1),BRASS)

func valley():
	var road=Color("39454e")
	for x in [1056,1840]:
		a.box(Vector3(x,HEIGHT-.15,-1040),Vector3(17,.3,128),road)
		for j in 15:a.box(Vector3(x,HEIGHT+.02,-988-j*7),Vector3(.17,.02,3.8),BRASS)
	a.box(Vector3(1448,HEIGHT-.15,-1104),Vector3(801,.3,17),road)
	for j in 98:
		var x=1060+j*8
		a.box(Vector3(x,HEIGHT+.017,-1104),Vector3(3.75,.02,.17),BRASS)
		for s in [-1,1]:a.box(Vector3(x,HEIGHT+.013,-1104+s*7.8),Vector3(8,.018,.12),STONE)
		if j%4==0:
			a.tube(Vector3(x,HEIGHT+3.,-1113),.096,6.,METAL)
			a.box(Vector3(x,HEIGHT+6,-1112),Vector3(.34,.18,2.4),STONE)
	a.part(g)
	for q in preload("res://estate.gd").points(22):
		var z=-1068+q[1]*18.
		a.tree(Vector3(1448+q[0]*366.,HEIGHT-.34,z))
	a.part(g).visibility_range_end=470.
	a.signboard(Vector3(1056,HEIGHT+4.,-1025),"СОЛНЕЧНАЯ ДОЛИНА",BRASS)

func lighting(dusk,dark):
	var glow=maxf(dusk*.62,dark)
	for m in [glass,water,finish]:m.set_shader_parameter("lamps",glow)

# One short-range batch per lot. Keep the centre path, steps and carport clear.
func furnish(node,pool,w,side,design,wood):
	var warm=Color("f9d79c68")
	var linen=Color("ded2b94f")
	var trim=Color("b1babe")
	var accent=Color(["246766","995145","2a465d","986e35"][design%4])
	for s in [-1,1]:
		# Pleats on the inside of the glazed wall
		for i in 12:
			var start=Vector3(s*(w-.2-.11*i),.32,6.65+.068*cos(PI*i))
			var next=Vector3(s*(w-.31-.11*i),.32,6.65-.068*cos(PI*i))
			a.quad(start,next,next+Vector3.UP*3.66,start+Vector3.UP*3.66,linen.darkened(.13*(i%2)),Vector3(.46*cos(i*PI),0,.87))
		var table=Vector3(s*(w-3.54),0,-5.95)
		a.box(table+Vector3.UP*.63,Vector3(.88,.71,1.14),wood)
		a.box(table+Vector3.UP*.98,Vector3(.92,.08,1.18),STONE)
		a.tube(table+Vector3.UP*1.1,.194,.11,BRASS)
		a.tube(table+Vector3.UP*1.45,.039,.71,METAL)
		a.tube(table+Vector3.UP*1.74,.329,.42,warm,Basis.IDENTITY,16,.224)
		a.box(Vector3(s*(w-1.71),1.237,-3.22),Vector3(2.612,.093,.611),accent)
		for j in 3:
			var q=Vector3((w-2.46+j*.71)*s,1.37,-5.64)
			a.blob(q,Vector3(.38,.261,.437),linen if j!=1 else accent,10)
		var edge=Vector3(4.66*s,2.33,-6.57)
		a.box(edge,Vector3(.041,3.12,.038),warm)
		for i in 4:
			var plank=Vector3((w+3.46)*s,.248,-5.08+i*3.02)
			a.box(plank,Vector3(2.46,.46,2.58),STONE)
			a.orchard.bush(plank+Vector3.UP*.34,1.4,Color("346342"),i%2==0,13)
	# Pendant glow and recessed ceiling lights
	for j in 4:a.tube(Vector3(-2+j*1.3,2.859-.24*sin(j),0),.228,.026,warm,Basis.IDENTITY,16)
	for dx in [-7,-3,3,7]:
		for z in [-4.3,2.8,8.35]:
			a.tube(Vector3(dx,4.023,z),.138,.039,warm,Basis.IDENTITY,12)
	# Cabinet hardware, backsplash, inset sink and blade mixer
	for i in 3:
		var y=1.44*i
		a.box(Vector3(w-2.61,.91,y),Vector3(.04,1.02,1.34),wood.lightened(.12))
		a.box(Vector3(w-2.65,1.25,y),Vector3(.062,.04,.47),BRASS)
		a.box(Vector3(w-.52,2.78,y),Vector3(.773,1.18,1.384),wood)
		a.box(Vector3(w-.938,2.185,y),Vector3(.078,.024,1.393),warm)
	var sink=Vector3(w-1.54,1.565,.4)
	a.box(sink,Vector3(.89,.038,1.08),trim)
	a.box(sink+Vector3.UP*.02,Vector3(.75,.038,.94),METAL)
	a.tube(sink+Vector3(.48,.217,0),.034,.43,trim)
	a.link(sink+Vector3(.48,.42,0),sink+Vector3(.16,.42,0),.032,trim)
	a.tube(sink+Vector3(.16,.373,0),.035,.13,trim)
	# Coping, safety rails and ladder
	for s in [-1,1]:
		a.box(pool+Vector3(s*5.046,.1,0),Vector3(.208,.159,5.51),STONE)
		a.box(pool+Vector3(0,.1,s*2.676),Vector3(9.89,.16,.19),STONE)
		var foot=pool+Vector3(side*5.03,.15,.83+s*.37)
		a.link(foot,foot+Vector3.UP*.69,.041,trim)
		var pivot=foot+Vector3(-side*.256,.69,0.)
		var last=foot+Vector3.UP*.69
		for k in range(1,9):
			var q=pivot+Vector3(side*cos(PI*k/8.),sin(PI*k/8.),0)*.256
			a.link(last,q,.041,trim,6)
			last=q
		a.link(last,last-Vector3.UP*.72,.041,trim)
	# A canvas sunshade with scalloped edge and underside ribs
	var pole=Vector3(side*7.42,.25,12.34)
	a.tube(pole+Vector3.UP*.1,.325,.174,METAL)
	a.tube(pole+Vector3.UP*1.42,.045,2.84,wood)
	var peak=pole+Vector3.UP*3.08
	for j in 24:
		var az=j*PI/12.
		var next=az+PI/12.
		var r=Vector3(sin(az),0,cos(az))
		var v=Vector3(sin(next),0,cos(next))
		var q=peak+r*2.17-Vector3.UP*(.79+.096*(j%2))
		var end=peak+v*2.17-Vector3.UP*(.79+.096*((j+1)%2))
		var shade=STONE if design%3==0 or j%4<2 else accent
		a.tri(peak,q,end,shade,(Vector3.UP+.34*r).normalized())
		a.quad(q,end,end-Vector3.UP*.118,q-Vector3.UP*.118,shade.darkened(.16),r)
		if j%2==0:a.link(pole+Vector3.UP*2.78,q,.019,wood,5)
	var batch=a.part(node)
	batch.name="TerraceAndInterior"
	batch.material_override=finish
	batch.visibility_range_end=115.
