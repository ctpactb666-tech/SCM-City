extends RefCounted

# A single centre line is shared by the road mesh, tyres, GPS and map.
var roads=[]
var lots=[]
var fronts=preload("res://frontage.gd").new()
var scatter=[]
var spatial={}
var cells={}
var rng=RandomNumberGenerator.new()
const GRASS=Color("657e52")
const CURB=Color("a59986")
const ROAD=Color("404955")
const BAND=Color("e9dea5")
const WALL=["eee3cf","c27756","b8c5c6","e8c89f","94766a","e2e4e6","c99984","839ca7","d5c6ac","8e9798","fac675","f3bc9c"]
func outside(p):
	return (p.x< -480. or p.x>1920.) and p.y< -23. and p.y> -754.
func width_at(z,side):
	var u=clampf((-z-24.)/730.,0.,1.)
	return smoothstep(0.,.19,u)*smoothstep(0.,.21,1.-u)*(237.+29.*sin(u*14.+side)+17.*cos(u*29.+side*5.))
func ledge(p):
	if not outside(p):return 0.
	var d=maxf(-480.-p.x,p.x-1920.)
	var side=signf(p.x)
	var edge=width_at(p.y,side)
	if d>edge+8.:return 0.
	var hill=maxf(0.,d-edge+30.)*smoothstep(8.,65.,edge)
	return maxf(0.,d-12.)*smoothstep(12.,60.,d)*(.081+.023*sin(p.y*.022+side))+.014*hill*hill
func region(p):
	if outside(p):return true
	if p.y< -766.:return false
	return (absf(p.x)<=480. and p.y< -576.) or (absf(p.x-1440.)<=480. and p.y< -192.)
func grid_edge(p,q):
	return not region((p+q)*.5) and minf(p.y,q.y)>=-576.
func east(x,row):
	var u=(x-960.)/96.
	var offset=0.
	if row==3:offset=28.*sin(PI*u*.4)+12.*sin(PI*u*.8)
	if row==4:offset=-32.*sin(PI*u*.3)+10.*sin(PI*u*.7)
	if row==5:offset=31.*sin(PI*u*.5)*(1.-smoothstep(6.,7.,u))
	if x==960. or x==1920.:offset=0.
	return Vector2(x,-96.*row+offset)
func tangent(x,row):
	return (east(x+.4,row)-east(x-.4,row)).normalized()
func key(p):
	return Vector2i((p/48.).floor())
func index_at(dict,p,obj):
	var k=key(p)
	for i in range(-1,2):
		for j in range(-1,2):
			var cell=k+Vector2i(i,j)
			if not dict.has(cell):dict[cell]=[]
			dict[cell].append(obj)
func strip(a,line,wide=7.6):
	var last=[]
	for j in line.size():
		var p=line[j]
		var d=(line[mini(line.size()-1,j+1)]-line[maxi(0,j-1)]).normalized()
		var right=Vector3(-d.y,0,d.x)
		var origin=Vector3(p.x,-.016,p.y)
		var row=[]
		var colors=[CURB,ROAD,Color("f7f0d7"),ROAD,BAND,ROAD,Color("f7f0d7"),ROAD,CURB]
		for m in [-wide-1.6,-wide,-wide+.47,-wide+.62,-.09,.09,wide-.62,wide-.47,wide,wide+1.6]:
			var v=origin+right*m
			v.y+=ledge(Vector2(v.x,v.z))+(.002 if absf(m)<.11 else 0.)
			row.append(v)
		if j:
			var seg=[line[j-1],p,wide]
			roads.append(seg)
			index_at(spatial,p,seg)
			for k in colors.size():
				var c=ROAD if k==4 and j%2==0 and wide<7. else colors[k]
				a.quad(last[k],row[k],row[k+1],last[k+1],c,Vector3.UP)
		last=row
func arc(a,p,q,bend,wide=6.4):
	var line=[]
	var n=ceili(p.distance_to(q)/7.)
	for j in n+1:
		var t=float(j)/n
		line.append(p if j==0 else q if j==n else p.lerp(q,t)+bend*sin(PI*t))
	strip(a,line,wide)
func build(a):
	rng.seed=51551
	for row in range(3,6):
		var lane=[]
		for x in range(960,1921,6):lane.append(east(x,row))
		strip(a,lane,8.35)
	for data in [[960,960,960,960,960],[1056,1104,1080,1152,1152],[1248,1248,1248,1248,1248],[1440,1392,1464,1488,1440],[1632,1656,1572,1584,1632],[1824,1776,1812,1800,1824],[1920,1920,1920,1920,1920]]:
		for j in 4:
			var bend=0. if data[0] in [960,1248,1920] else 11.*sin(j*3.4+data[0])
			arc(a,east(data[j],j+2),east(data[j+1],j+3),Vector2(bend,0),7.8)
	for origin in [0,1440]:
		var north=[]
		var south=[]
		var rim=[]
		for n in 11:
			var x=origin-480+n*96
			north.append(Vector2(x,-768))
			south.append(Vector2(x,-576))
			rim.append(Vector2(x,-673+sin((n+origin)*1.37)*31))
		for j in 10:
			arc(a,north[j],north[j+1],Vector2.ZERO,8.6)
			arc(a,south[j],south[j+1],Vector2.ZERO,8.55)
			arc(a,rim[j],rim[j+1],Vector2(0,8.*sin(j*1.7)),6.7)
		for j in ([0,1,2,4,7,9,10] if not origin else [0,3,4,6,8,10]):
			var shift=0. if j in [0,2,10] or (origin and j in [3,6]) else 21.*cos(j*3.7)
			arc(a,south[j],rim[j],Vector2(shift,0.))
			arc(a,rim[j],north[j],Vector2(-shift*.75,0.))
	# Keep -576 connected across both ends of each bridge. Avoid a square lawn
	# floating over the western highway by putting all soil below the road bed.
	a.part(a.scene).cast_shadow=0
	for origin in [0,1440]:
		var rows=6 if origin else 2
		for i in 10:
			for j in rows:
				var p=Vector2(origin-432+i*96,-720+96*j)
				var tile=Vector3(p.x,0,p.y)
				a.box(tile-Vector3.UP*.246,Vector3(96,.35,96),Color("657e52e0"))
				for m in 17:
					var v=p+Vector2(rng.randf_range(-43,43),rng.randf_range(-43,43))
					if absf(v.x-1680)<23 and absf(v.y+485)<23 or v.distance_to(Vector2(-144,-677))<21:continue
					var home=j>=2 and m<7
					var r=rng.randf_range(10.,15.) if home else 2.45
					if clearance(v)<r+4. or not clear(v,r+2.):continue
					var world=Vector3(v.x,0,v.y)
					if home:
						var s=rng.randi_range(0,150)
						var h=8.+4.*(s%7)
						var rot=rng.randf_range(-.59,.59)
						house(a,world,h,s,Vector2(r*1.51,r*1.22),rot)
						index_at(cells,v,[v,r])
					else:
						pine(a,world,rng.randf_range(4.5,13.4))
						index_at(cells,v,[v,.23])
						scatter.append(v)
				var patch=a.part(a.scene)
				patch.visibility_range_end=518.
				fronts.flush(a)
	for side in [-1,1]:bypass(a,side)
func bypass(a,side):
	var edge=-480. if side<0 else 1920.
	var pts=[Vector2(edge,-96),Vector2(edge+side*53.,-119),Vector2(edge+side*97.,-177),Vector2(edge+side*(135.+29.*side),-258),Vector2(edge+side*(105.-42.*side),-310),Vector2(edge+side*(136.-22.*side),-384),Vector2(edge+side*(132.+31.*side),-482),Vector2(edge+side*76.,-552),Vector2(edge,-576)]
	var lane=[]
	for j in range(pts.size()-1):
		var p=pts[j]
		var q=pts[j+1]
		var n=ceili(p.distance_to(q)/4.)
		for m in n:
			lane.append(p if m==0 else p.cubic_interpolate(q,pts[maxi(0,j-1)],pts[mini(j+2,pts.size()-1)],float(m)/n))
	lane.append(pts[-1])
	strip(a,lane,7.)
	arc(a,Vector2(edge,-384),pts[5],Vector2(0,side*16.),6.4)
	a.part(a.scene).cast_shadow=0
	# Continuous shelves above the waterline, with a steep outer lip.
	var prev=[]
	var soil=Color("657e52")
	var rock=Color("746551")
	for j in range(0,183):
		var z=-24.-j*4.
		var end=width_at(z,side)
		var row=[]
		for n in range(0,83):
			var dist=n*4.
			var p=Vector2(edge+side*dist,z)
			var excess=maxf(0.,dist-end)
			# Taper the outer shoulder behind the last traversable point.
			# Sampling the last valid elevation avoids a four metre sawtooth along the rim.
			var lip=ledge(Vector2(edge+side*(end+6.),z))
			var h=ledge(p) if excess<=6. else lerpf(lip,-4.,smoothstep(6.,61.,excess))+.92*sin(z*.09+dist*.09)*sin(PI*smoothstep(6.,61.,excess))
			var pt=Vector3(p.x,h-.15,z)
			row.append(pt)
			if n==0 or j==0:continue
			var normal=(prev[n]-prev[n-1]).cross(row[n-1]-prev[n-1]).normalized()*side
			var color=soil.lerp(rock,1.-clampf(normal.y,0.,1.))
			if dist<maxf(end,width_at(z+4.,side))+67.:
				a.quad(prev[n-1],prev[n],pt,row[n-1],color,normal)
		prev=row
	var node=a.part(a.scene)
	node.cast_shadow=0
	var mat=ShaderMaterial.new()
	mat.shader=preload("res://north.gdshader")
	node.material_override=mat
	node.add_to_group("summits")
	for j in 9:
		var count=0
		for i in 62:
			var z=-58.-j*72.-rng.randf_range(0.,72.)
			var dist=rng.randf_range(14.,246.)
			if dist>width_at(z,side)-21.:continue
			var p=Vector2(edge+dist*side,z)
			if clearance(p)<4. or not clear(p,3.):continue
			var place=Vector3(p.x,ledge(p)-.22,z)
			if i%6==0:
				a.blob(place,Vector3(2.4,1.26,1.63)*rng.randf_range(.8,1.35),rock.lightened(rng.randf_range(.0,.32)),9)
				index_at(cells,p,[p,2.1])
			else:
				pine(a,place,rng.randf_range(5.2,15.))
				index_at(cells,p,[p,.26])
			scatter.append(p)
			count+=1
		if count:a.part(a.scene).visibility_range_end=400.
var park_trees=[]
var park_cache={}
func pine(a,p,h):
	if p.z>0:park_trees.append([p,h])
	else:a.spruce.plant(p-Vector3.UP*.13,h,1.,p.x*.1+p.z)
func clearance(p):
	var best=INF
	for s in spatial.get(key(p),[]):
		var q=Geometry2D.get_closest_point_to_segment(p,s[0],s[1])
		best=minf(best,p.distance_to(q)-s[2])
	return best
func clear(p,pad):
	if outside(p) and maxf(-480.-p.x,p.x-1920.)>width_at(p.y,signf(p.x))-pad:return false
	for obstacle in cells.get(key(p),[]):
		if p.distance_squared_to(obstacle[0])<pow(obstacle[1]+pad,2.):return false
	return true

# Separate floor plans, window cadence, roof profiles and setbacks.
func house(a,p,h,id,sz,angle=0.):
	var r=Basis(Vector3.UP,angle)
	# Keep each original plot and collider. Decouple facade cadence from the
	# 32 m lot grid, which produced the same modulo for adjacent buildings.
	var variant=posmod(id*23+floori(p.x/32.)*7+floori(p.z/32.)*5,8179)
	var wall=Color(WALL[variant%WALL.size()])
	var window=Color(["214255","426577","31576a","315564","244554","52748a"][id%6])
	window.a=.38
	var trim=wall.lightened(.42)
	var brick=wall.darkened(.24)
	var form=id%5
	wall.a=[.62,.68,.74,.62,.74][(variant/5)%5]
	var w=sz.x
	var d=sz.y
	var top=h if form!=1 else maxf(8.,h*.7)
	var base=top-4. if form in [2,3] else top
	lots.append([Vector2(p.x,p.z),sz,angle,form,top])
	a.box(p+Vector3.UP*base*.5,Vector3(w,base,d),wall,r)
	if base<top:
		a.box(p+r*Vector3(-w*.1,base+1.94,d*.04),Vector3(w*.74,3.98,d*.71),window if form==3 else trim,r)
		a.box(p+r*Vector3(-w*.1,top,d*.04),Vector3(w*.79,.35,d*.75),trim,r)
	a.box(p+Vector3.UP*base,Vector3(w+.62,.36,d+.62),trim,r)
	if form==1:
		var peak=Vector3.UP*(2.45+w*.062)
		var c=Color(["72473c","455867","9b4e3a"][id%3])
		c.a=.489
		for side in [-1,1]:
			var e=p+r*Vector3((w*.5+.58)*side,base,0)
			var span=r.z*(d*.5+.48)
			var ridge=p+Vector3.UP*base+peak
			a.quad(e-span,e+span,ridge+span,ridge-span,c,(r.x*side*(peak.y/(w*.5+.58))+Vector3.UP).normalized())
			var m=p+Vector3.UP*base+span*side
			a.tri(m-r.x*w*.5,m+r.x*w*.5,m+peak,brick,r.z*side)
	else:
		var raised=base<top
		var terrace=p+r*Vector3(-w*.1,top+.19,d*.04) if raised else p+Vector3.UP*(top+.19)
		fronts.roof(a,terrace,r,w*.79 if raised else w,d*.75 if raised else d,variant,trim)
	for side in 4:
		var t=r*Basis(Vector3.UP,side*PI*.5)
		var width=w if side%2==0 else d
		var face=p+t.z*(d if side%2==0 else w)*.5
		var bays=4+posmod(variant+side,4)
		var span=width/bays
		var forward=(p-Vector3(48,0,48)).dot(t.z)
		var outer=forward>0. if angle==0. else side in [0,1]
		var ledge=form in [0,2] and side%2==0
		var lobby=window.darkened(.24)
		lobby.a=.296
		a.box(face+t.y*1.75,Vector3(width-.6,3.42,.23),lobby,t)
		var frame=wall.lightened(.15)
		for s in [-1,1]:
			a.box(face+t*Vector3((width*.5-.25)*s,1.76,.11),Vector3(.58,3.52,.47),frame,t)
		if outer:fronts.entrance(a,face,t,width,variant,side,(posmod(variant+side,3)-1)*width*.123)
		a.box(face+t*Vector3(0,3.56,.76),Vector3(width,.29,1.71),brick,t)
		for j in range(bays):
			var x=(j+.5)*span-width*.5
			a.box(face+t*Vector3(x,1.8,.15),Vector3(.088,3.5,.128),Color("354348"),t)
			if form in [0,3,4]:a.box(face+t*Vector3(x,(base+3.6)*.5,.29),Vector3(.26 if form!=4 else .61,base-3.6,.68),trim,t)
		for floor_id in range(4,floori(base-2.),4):
			var at=face+Vector3.UP*(floor_id+1.56)
			if form in [1,2]:
				for j in range(bays):
					var x=(j+.5)*span-width*.5
					a.box(at+t.x*x,Vector3(span*.63,2.12,.18),window if posmod(j+floor_id+id,7) else Color("c29f78"),t)
					a.box(at+t*Vector3(x,-1.06,.12),Vector3(span*.72,.16,.38),trim,t)
					if outer and floor_id<=20 and (j+variant+side)%3==0:
						fronts.balcony(a,at+t.x*x,t,span*.92,variant+side+j+floor_id)
			else:
				a.box(at,Vector3(width-.78,2.83,.24),window,t)
				a.box(at+t*Vector3(0,.82,.144),Vector3(width-.88,.56,.05),window.lightened(.19),t)
			if ledge:
				a.box(at+t*Vector3(0,-1.39,.68),Vector3(width-.65,.24,1.5),trim,t)
				a.box(at+t*Vector3(0,-.8,1.37),Vector3(width-.72,.87,.13),window.lightened(.24),t)
				a.box(at+t*Vector3(0,-.29,1.37),Vector3(width-.7,.085,.16),brick,t)

# Shared templates reduce geometry on mobile. Layout is recorded per instance.
var catalog={}
func tile(a,x,z,k):
	var origin=Vector2(x*96,z*96)
	var center=origin+Vector2(48,48)
	a.districts[center]=k
	if region(center):return
	var id=posmod(x*5+z*13+x*z*3,4)
	var code=str(k)+"_"+str(id if k<20 else 0)
	var cache_id="district"+code
	if not a.cache.has(cache_id):
		var start=lots.size()
		park_trees=[]
		a.grove.block=code
		a.block(k)
		if park_trees:park_cache[code]=park_trees
		catalog[code]=lots.slice(start)
		lots.resize(start)
	var node=a.part(a.scene,Vector3(origin.x,0,origin.y),cache_id)
	a.grove.scatter(code,node.position)
	fronts.flush(a,node.position,code)
	node.visibility_range_end=300.
	if k>=30:
		for pair in park_cache.get(code,[]):
			a.spruce.plant(node.position+pair[0]-Vector3.UP*.12,pair[1],1.,pair[0].x+pair[0].z)
		node.visibility_range_end=520.
		return
	var far_key="far"+code
	for plan in catalog[code]:
		lots.append([plan[0]+origin,plan[1],plan[2],plan[3],plan[4]])
		if not a.cache.has(far_key):
			var p=Vector3(plan[0].x,0,plan[0].y)
			var h=plan[4]
			var r=Basis(Vector3.UP,plan[2])
			a.box(p+Vector3.UP*h*.5,Vector3(plan[1].x,h,plan[1].y),Color("8da8b587"),r)
			a.box(p+Vector3.UP*(h+.62),Vector3(plan[1].x*.72,1.3,plan[1].y*.66),Color("b8bfbd"),r)
	if catalog[code]:
		var far_node=a.part(a.scene,node.position,far_key)
		far_node.visibility_range_begin=299.
		far_node.visibility_range_end=1510.
		far_node.cast_shadow=0
func parcels(a,k):
	var style=a.rng.randi_range(0,499)
	for x in [32,64]:
		for z in [32,64]:
			var p=Vector3(x,0,z)
			var kind=a.footprint(k,x,z)
			if kind=="lot":continue
			var h=8+4*a.rng.randi_range(1,4 if k<5 else 12)
			var seed_id=style+x*7+z*3
			if kind=="block":
				var dims=Vector2(19+seed_id%10,18+posmod(seed_id*7,11))
				p.x+=a.rng.randf_range(-1.,1.)
				p.z+=a.rng.randf_range(-1.,1.)
				house(a,p,h,seed_id,dims)
				continue
			if kind=="chapel":a.chapel(p)
			elif kind=="villa":a.villa(p)
			elif kind=="tower":a.tower(p,float(h+12))
			lots.append([Vector2(x,z),Vector2(26.,26.),0.,{"tower":6,"villa":7,"chapel":8}[kind],h+12. if kind=="tower" else 11.])
func park_slots(p):
	var best=INF
	var s
	var q
	for road in spatial.get(key(p),[]):
		var u=Geometry2D.get_closest_point_to_segment(p,road[0],road[1])
		if u.distance_squared_to(p)<best:
			s=road
			q=u
			best=u.distance_squared_to(p)
	if not s:return []
	var dir=(s[1]-s[0]).normalized()
	var out=[]
	for along in [7.,-7.,11.,-11.]:
		for side in [1.,-1.]:
			out.append([q+dir*along+dir.orthogonal()*side*(s[2]-1.7),atan2(dir.x,-dir.y)])
	return out
