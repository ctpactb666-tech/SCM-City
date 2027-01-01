extends RefCounted
# North Pass, separate from the eastern heights and the alpine flight scene.
const FIRST=16
const Z=[-998.,-1152.,-1352.,-1352.,-1604.,-1604.]
const HEIGHTS=[42.,95.,144.,172.,219.,241.]
const PAD=Vector2(42,-1665)
const APRON=231.
const WHITE=Color("f4edd4")
const AMBER=Color("fbb144")
const ROCK=Color("374451")
const RAIL=Color("9ba5a6")
const W=285
const H=237
const CELL=48.
var g
var a
var root=Node3D.new()
var field
var surface=ShaderMaterial.new()
var routes=[]
var cells={}
var pins=[]
var lodges
var stage=-1
func _init(game):
	g=game
	a=g.art
	root.name="NorthPass"
	g.add_child(root)
	var file=FileAccess.open("res://models/north.scmr",FileAccess.READ)
	for i in 2:
		var line=file.get_buffer(4*file.get_32()).to_vector3_array()
		routes.append(line)
		index_line(line)
	var pines=file.get_buffer(4*file.get_32()).to_vector3_array()
	field=file.get_buffer(4*file.get_32()).to_float32_array()
	file.close()
	# The road at z=-768 used to intersect the first terrain triangles.
	# Let the verge rise only beyond the white edge marking.
	for row in 5:
		for col in W:
			var idx=row*W+col
			field[idx]=lerpf(-.37,field[idx],smoothstep(2.,4.,row))
	surface.shader=preload("res://north.gdshader")
	terrain()
	forest(pines)
	for line in routes:pave(line)
	terminal()
	lodges=preload("res://chalets.gd").new()
	for j in Z.size():lodges.build(g,root,j+FIRST,HEIGHTS[j],Z[j])
func index_line(line):
	for i in range(1,line.size()):
		var u=line[i-1]
		var v=line[i]
		var p=Vector2(u.x,u.z)
		var d=Vector2(v.x,v.z)-p
		var seg=[p,d,1./d.length_squared(),u.y,v.y]
		var lo=Vector2i(((p-Vector2.ONE*21.)/CELL).floor())
		var hi=Vector2i(((p+Vector2.ONE*21.)/CELL).floor())
		for x in range(lo.x,hi.x+1):
			for z in range(lo.y,hi.y+1):
				var key=Vector2i(x,z)
				if not cells.has(key):cells[key]=[]
				cells[key].append(seg)
# XZ foot of perpendicular, Y road height, W squared distance to centre line.
func sample(p):
	var cell=Vector2i((p/CELL).floor())
	var best=Vector4(0.,0.,0.,INF)
	for s in cells.get(cell,[]):
		var t=clampf((p-s[0]).dot(s[1])*s[2],0.,1.)
		var q=s[0]+s[1]*t
		var d=q.distance_squared_to(p)
		if d<best.w:best=Vector4(q.x,lerpf(s[3],s[4],t),q.y,d)
	return best
func raw(p):
	var x=clampf((p.x+780.)/6.,0.,W-1.001)
	var z=clampf((-p.y-766.)/6.,0.,H-1.001)
	var k=int(z)*W+int(x)
	var u=x-int(x)
	var v=z-int(z)
	# Interpolate on the same triangles as terrain(), not a bilinear surface.
	if u+v<=1.:return field[k]+u*(field[k+1]-field[k])+v*(field[k+W]-field[k])
	return field[k+W+1]+(1.-u)*(field[k+W]-field[k+W+1])+(1.-v)*(field[k+1]-field[k+W+1])
func center(i):
	return Vector2(g.PLOTS[i],Z[i-FIRST]-25.)
func bay(i):
	return center(i)+Vector2(18,9.4)
func lot_at(p):
	for j in Z.size():
		var q=p-bay(FIRST+j)
		if absf(q.x)<4.4 and q.y> -5. and q.y<8.5:return FIRST+j
	return -1
func apron(p):
	return absf(p.x-PAD.x)<=31. and p.y>=PAD.y-28. and p.y<=PAD.y+28. or (absf(p.x-PAD.x)<9.4 and p.y>PAD.y and p.y< -1603.)
func valid(p,foot):
	if p.y>=-766. or p.x>900 or p.y< -2176:return false
	if apron(p):return true
	if p.x>=571 and p.x<749 and p.y> -875 and p.y< -832:return true
	var lot=lot_at(p)
	if lot>=FIRST and lot in g.properties and absf(p.x-bay(lot).x)<(3.42 if foot else 2.45) and p.y>bay(lot).y-(3.5 if foot else 2.):return true
	if foot:
		for j in Z.size():
			var q=p-center(j+FIRST)
			if absf(q.x)<2. and q.y>13. and q.y<19:return true
	if sample(p).w<(105. if foot else 68.):return true
	if p.y>=-779. and absf(p.x)<479.:return true
	if p.x< -776 or p.x>896 or p.y> -778. or (p.x>474 and p.y> -880):return false
	for j in Z.size():
		var q=(p-center(j+FIRST)).abs()
		if q.x<24 and q.y<20:return false
	if raw(p)<-1. or not a.urban.clear(p,.44 if foot else 1.18):return false
	var dx=raw(p+Vector2.RIGHT*2.)-raw(p-Vector2.RIGHT*2.)
	var dz=raw(p+Vector2.DOWN*2.)-raw(p-Vector2.DOWN*2.)
	return Vector2(dx,dz).length()<(3.7 if foot else 2.85)
func level(p):
	if p.y>=-766. or p.x>916. or p.x< -775. or p.y< -2180.:return 0.
	if absf(p.x+288.)<=26 and p.y>=-894:return 0.
	if apron(p):return APRON
	if p.x>=570 and p.x<751 and p.y> -875 and p.y< -801:return 65.
	for j in Z.size():
		if absf(p.x-g.PLOTS[j+FIRST])<=29 and absf(p.y-Z[j]+21.)<27.:return HEIGHTS[j]
	var r=sample(p)
	var soil=raw(p)
	if p.y> -790. and absf(p.x)<479.:soil=lerpf(0.,soil,smoothstep(778.,790.,-p.y))
	if r.w>400.:return soil
	return lerpf(r.y,soil,smoothstep(10.9,19.5,sqrt(r.w)))
func slope(p,az):
	var d=g.forward(az)
	return atan((level(p+d*1.65)-level(p-d*1.65))/3.3)
func slots(p):
	if apron(p) and p.y< -1624.:
		return [[Vector2(64,-1644),PI],[Vector2(19,-1644),PI],[Vector2(62,-1660),0.]]
	var q=sample(p)
	if q.w>160:return []
	var tangent=Vector2.RIGHT
	var best=INF
	for s in cells.get(Vector2i((p/CELL).floor()),[]):
		var m=p.distance_squared_to(s[0])
		if m<best:
			best=m
			tangent=s[1].normalized()
	var out=[]
	for dist in [-7.,7.,-11.,11.]:
		for side in [-1,1]:
			var at=Vector2(q.x,q.z)+tangent*dist+tangent.orthogonal()*side*4.6
			if sample(at).w<36:out.append([at,atan2(tangent.x,-tangent.y)])
	return out
func terrain():
	var points=PackedVector3Array()
	var normals=PackedVector3Array()
	var indices=PackedInt32Array()
	for z in H:
		for x in W:
			var k=z*W+x
			points.append(Vector3(x*6.-780.,field[k],-766.-z*6.))
			var dx=field[k-1]-field[k+1] if x>0 and x<W-1 else 0.
			var dz=field[k+W]-field[k-W] if z>0 and z<H-1 else 0.
			normals.append(Vector3(dx,12.,dz).normalized())
			if x<W-1 and z<H-1:indices.append_array(PackedInt32Array([k,k+W,k+1,k+1,k+W,k+W+1]))
	var arrays=[]
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX]=points
	arrays[Mesh.ARRAY_NORMAL]=normals
	arrays[Mesh.ARRAY_INDEX]=indices
	var land=MeshInstance3D.new()
	land.mesh=ArrayMesh.new()
	land.mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	land.material_override=surface
	land.cast_shadow=0
	root.add_child(land)
func forest(centers):
	var rng=RandomNumberGenerator.new()
	rng.seed=1604
	a.tube(Vector3.UP*2.35,.27,4.7,Color("483a32"),Basis.IDENTITY,6,.12)
	for k in 6:
		var y=2.+k*1.35
		var w=2.35-k*.268
		var tint=Color("173f34").lerp(Color("618452"),k/10.)
		for j in 9:
			var d=TAU*(j+k*.42)/9.
			var edge=Vector3(sin(d),0,cos(d))
			var side=Vector3(edge.z,0,-edge.x)
			var p=Vector3.UP*(y+rng.randf_range(-.4,.15))+edge*w
			var top=Vector3.UP*(y+3.46)
			for s in [-1,1]:
				var q=p-edge*w*.32+side*(s*w*.49)+Vector3.UP*.46
				a.tri(top,p,q,tint.darkened(.05*(j%3)),(edge+Vector3.UP*.34+side*s*.44).normalized())
	var pine=a.part(root)
	pine.hide()
	var groups={}
	for p in centers:
		if p.z< -804.:a.urban.index_at(a.urban.cells,Vector2(p.x,p.z),[Vector2(p.x,p.z),.22])
		var key=Vector2i(floori(p.x/190),floori(p.z/190))
		if not groups.has(key):groups[key]=[]
		groups[key].append(p)
	for key in groups:
		var group=groups[key]
		var node=MultiMeshInstance3D.new()
		node.multimesh=MultiMesh.new()
		node.multimesh.transform_format=MultiMesh.TRANSFORM_3D
		node.multimesh.mesh=pine.mesh
		node.multimesh.instance_count=group.size()
		node.material_override=a.paint
		node.visibility_range_end=526.
		node.cast_shadow=0
		node.position=Vector3(key.x*190+95,0,key.y*190+95)
		for j in group.size():
			var s=rng.randf_range(.62,1.48)
			node.multimesh.set_instance_transform(j,Transform3D(Basis(Vector3.UP,j*2.33).scaled(Vector3(s,s*rng.randf_range(.73,1.28),s)),group[j]-node.position))
		root.add_child(node)
func opening(p):
	if absf(p.x-440.)<17 and absf(p.z+1072.)<17:return true
	if absf(p.x-PAD.x)<15 and absf(p.z+1604.)<16:return true
	if p.x>565 and p.z> -888:return true
	for j in Z.size():
		if absf(p.z-Z[j])<15 and absf(p.x-g.PLOTS[j+FIRST]-8)<20:return true
	return false
func pave(line):
	var last=[]
	var colors=[Color("82928d"),Color("45505a"),WHITE,Color("3c4651"),AMBER,Color("3c4651"),WHITE,Color("45505a"),Color("82928d")]
	for i in line.size():
		var p=line[i]
		var dir=(line[mini(i+1,line.size()-1)]-line[maxi(i-1,0)]).normalized()
		var right=dir.cross(Vector3.UP).normalized()
		var normal=right.cross(dir)
		var row=[]
		for x in [-11.,-10.1,-8.25,-8.07,-.118,.118,8.07,8.25,10.1,11.]:
			row.append(p+right*x)
		if i>0:
			for k in colors.size():
				var c=colors[k] if k!=4 or i%5<3 else colors[3]
				a.quad(last[k],last[k+1],row[k+1],row[k],c,normal)
			for k in [0,9]:
				var s=-1. if k==0 else 1.
				a.quad(last[k],row[k],row[k]-Vector3.UP*2.3,last[k]-Vector3.UP*2.3,ROCK,right*s)
				if opening(p) or (i/40)%4==0 or i<4 or i>line.size()-4:continue
				var post=row[k]+Vector3.UP*.78
				a.quad(row[k]+Vector3.UP*.58,post,last[k]+Vector3.UP*.78,last[k]+Vector3.UP*.58,RAIL,-right*s)
				if i%2==0:
					a.box(row[k]+Vector3.UP*.4,Vector3(.108,.8,.108),ROCK)
					if i%6==0:a.box(post,Vector3(.162,.181,.162),AMBER)
		last=row
		if i>0 and (i%115==0 or i==line.size()-1):
			var part=a.part(root)
			part.cast_shadow=0
func terminal():
	var at=Vector3(PAD.x,APRON,PAD.y)
	a.box(at-Vector3.UP*.45,Vector3(65,.9,59),ROCK)
	a.box(at+Vector3(0,-.335,45),Vector3(20,.67,33),Color("424e57"))
	for s in [-1,1]:
		a.box(at+Vector3(s*9,.018,45),Vector3(.12,.03,32),WHITE)
		a.box(at+Vector3(s*20,.017,0),Vector3(.24,.023,51),AMBER)
		for i in 8:a.box(at+Vector3(s*(2+i*1.74),.017,23),Vector3(.72,.022,5.),WHITE)
	for s in [-1,1]:a.box(at+Vector3(s*3,.041,0),Vector3(1.76,.04,12),WHITE)
	a.box(at+Vector3.UP*.042,Vector3(6,.04,1.7),WHITE)
	for i in 72:
		var rot=Basis(Vector3.UP,TAU*i/72.)
		a.box(at+rot*Vector3(0,.026,15),Vector3(1.34,.04,.45),WHITE,rot)
	a.box(Vector3(655,64.68,-853),Vector3(188,.64,48),Color("747979"))
	for i in 14:a.box(Vector3(594+i*11,65.02,-843),Vector3(.097,.025,16),WHITE)
	for s in [-1,1]:
		var sign=Vector3(-96 if s<0 else -384,0,-780)
		for j in [-1,1]:a.tube(sign+Vector3(j*11,3.8,0),.14,7.6,ROCK)
		a.box(sign+Vector3.UP*7.,Vector3(22,2.4,.3),Color("174341"))
		a.signboard(sign+Vector3(0,7,.19),"↑   СЕВЕРНЫЙ ПЕРЕВАЛ    /    ШАЛЕ",WHITE,0.,root,.020)
	var fork=Vector3(458,65,-1061)
	a.tube(fork+Vector3.UP*2.5,.12,5.,ROCK)
	a.box(fork+Vector3.UP*4.7,Vector3(11,2,.22),Color("165059"))
	a.signboard(fork+Vector3(0,4.7,.16),"СКАЛЫ   →",WHITE,0.,root,.024)
	a.part(root)
	for j in range(0,36):
		var rot=Basis(Vector3.UP,TAU*j/36.)
		a.tube(at+rot*Vector3(0,.042,15.),.136,.064,WHITE,Basis.IDENTITY,8)
	for s in [-1,1]:
		for j in range(-24,25,4):a.tube(at+Vector3(s*28,.16,j),.15,.28,WHITE)
	a.part(root).material_override=a.bulb_material("75faff")

func go():
	if g.online:return
	var car=g.v
	g.home()
	g.pos=Vector2(-96,-797)
	g.facing=0.
	g.yaw=0.
	g.pitch=.19
	if car in g.CARS:g.set_vehicle(car)
	g.save_game()
	g.note("Северный перевал  •  4,6 км")
func draw_map(h,mid,area,scale_m,full):
	var region=Rect2(mid+Vector2(-619,-1760)*scale_m,Vector2(1400,994)*scale_m).intersection(area)
	if not region.has_area():return
	h.draw_rect(region,Color("28493e"))
	for k in [0,1]:
		var inner=Rect2(mid+Vector2(-486.+k*65,-1716.+k*65)*scale_m,Vector2(1010.-130*k,480.-130*k)*scale_m).intersection(area)
		if inner.has_area():h.draw_rect(inner,Color("486456" if k==0 else "627463"))
	for line in routes:
		var pair=PackedVector2Array()
		for i in range(0,line.size(),5 if full else 2):
			var q=mid+Vector2(line[i].x,line[i].z)*scale_m
			if area.has_point(q):pair.append(q)
			elif not pair.is_empty():
				if pair.size()>1:h.draw_polyline(pair,WHITE,6 if not full else 2.5,true)
				pair.clear()
		if pair.size()>1:h.draw_polyline(pair,WHITE,6 if not full else 2.5,true)
	var dest=mid+PAD*scale_m
	if area.has_point(dest):
		h.draw_line(dest,dest+Vector2.DOWN*61*scale_m,WHITE,3.)
		h.draw_circle(dest,6,h.WARM)
		h.ring(dest,9,h.WARM)
		if full:h.label(dest.x+14,dest.y+4,"Порт",14,h.WARM)
	var point=mid+Vector2(654,-869)*scale_m
	if area.has_point(point):
		h.draw_circle(point,5,h.MINT)
		if full:h.label(point.x-41,point.y-14,"Скалы",15,h.MINT,83)
func title(p):
	if apron(p):return "ГОРНЫЙ ПОРТ"
	if p.x>512. and p.y> -1082:return "СКАЛЫ"
	return "СЕВЕРНЫЙ ПЕРЕВАЛ"
