extends RefCounted

const RINGS=17
const SECTORS=84
var tool=SurfaceTool.new()
var points=0
var origin
var hat=false
var width
var depth
var style
var bob_base=false
var long_hair
var fall
var height
func point(pt,n,u,v,tone):
	tool.set_normal(n.normalized())
	tool.set_uv(Vector2(u,v))
	tool.set_color(Color(tone,tone,tone))
	tool.add_vertex(pt)
	points+=1
func strip(a,b,c,d):
	for x in [a,b,c,a,c,d]:tool.add_index(x)

func scalp(t,v):
	var side=absf(sin(t))
	var fore=smoothstep(.035,.925,cos(t))
	var nape=1.-smoothstep(-.86,.11,cos(t))
	var rolled=style in [4,5,7]
	var flow=sin(9.*t+v*1.6)+.41*sin(23.*t-1.6*v)
	var edge=1.65-.541*fore+.643*nape+.049*flow+.041*cos(t*4.)+.085*side
	if not long_hair:edge-=.106*side
	if rolled:edge-=.054*fore
	if not long_hair:edge+=.136*side*(1.-fore)
	if style==1:edge+=.058*fore*cos(5.1*t)
	var phi=v*edge
	var radial=1.+.017*flow+.01*cos(44.*t+v)
	var angle=t+(.12 if rolled else .44)*(1.-v)+.03*sin(t*8.+v*.72)
	var wave=.0 if rolled else .006*(.4+sin(2.1*t))*(1.-v*.75)*sin(phi)
	var pos=Vector3(sin(angle)*width*radial*sin(phi),height*cos(phi)+wave,cos(angle)*depth*radial*sin(phi))
	pos.z+=.006*sin(phi)*fore
	if hat:
		var press=smoothstep(.0,.038,pos.y)
		pos.x*=1.-.118*press
		pos.z*=1.-.163*press
		pos.y=minf(.123,pos.y)
	return pos

func dome():
	var rows=RINGS+(10 if long_hair else 2)
	for j in rows+1:
		var u=minf(1.,j/float(RINGS))
		var tail=maxf(.0,(j-RINGS)/float(rows-RINGS))
		for k in SECTORS+1:
			var t=TAU*k/SECTORS
			var p=scalp(t,u)
			var n=Vector3(p.x/width,p.y/height,p.z/depth)
			var side=smoothstep(.65,1.37,minf(t,TAU-t))
			var strand=sin(t*19.+.31)+.42*cos(t*36.)
			if tail>0.:
				var flow=tail*side
				if bob_base:
					var drape=smoothstep(.95,1.56,minf(t,TAU-t))*(1.-smoothstep(1.7,2.7,minf(t,TAU-t)))
					p.y-=.058*flow*drape
					p.z-=.026*flow*drape
				p.y-=flow*fall*(.944+.061*strand)
				p.x*=1.+(.085*flow-.064*flow*flow if long_hair else -.134*flow)
				p.z-=(.024+.077*tail)*flow if long_hair else .005*flow
				if style==6:
					p.x+=.014*flow*sin(14.*tail+t*3.)
					p.z+=.015*flow*cos(17.*tail+t*4.)
				if style==2:p.z+=.043*pow(flow,4.)
				if long_hair:
					var contact=smoothstep(0.,.119,1.532-origin.y-p.y)
					var brushed=minf(p.z,-origin.z-.192+.012*sin(t*12.+tail*3.))
					p.z=lerpf(p.z,brushed,contact*side)
				n.y*=1.-.98*flow
			var col=.88+.076*strand+.041*sin(t*43.+u*2.)-.08*tail
			point(p,n,float(k)/SECTORS,float(j)/rows,col)
			var i=j*(SECTORS+1)+k
			if j and k and (j<=RINGS or side>.001 or cos(t-.075)<.78):strip(i-SECTORS-2,i-SECTORS-1,i,i-1)

# Variable radius sweeps. The cross-section frame follows the strand rather
# than a fixed axis, including the turns of each braid.
func sweep(path,thickness,hue,phase,sides=7):
	var first=points
	var prev=Vector3.RIGHT
	for i in path.size():
		var axis=(path[mini(i+1,path.size()-1)]-path[maxi(0,i-1)]).normalized()
		var lateral=prev-axis*axis.dot(prev)
		if lateral.length_squared()<.0001:lateral=axis.cross(Vector3.UP)
		lateral=lateral.normalized()
		prev=lateral
		var deep=axis.cross(lateral)
		var v=i/float(path.size()-1)
		for j in sides+1:
			var t=TAU*j/sides
			var n=cos(t)*lateral+sin(t)*deep
			point(path[i]+n*thickness[i],n,phase+.056*j/sides,v,hue)
			var k=first+i*(sides+1)+j
			if i and j:strip(k-sides-2,k-sides-1,k,k-1)

func fringe():
	for j in 59:
		var theta=TAU*(j+.29*sin(j*9.))/59.
		var path=[]
		var radii=[]
		var side=smoothstep(.77,1.33,minf(theta,TAU-theta))
		for i in 8:
			var t=i/7.
			var u=lerpf(.72 if hat else .26,1.,t)
			var start=scalp(theta+.04*sin(t*4.+j),u)
			var normal=Vector3(start.x,start.y*.74,start.z).normalized()
			var amount=sin(t*PI)
			var weight=(1.-smoothstep(.006,.026,start.y)) if hat else 1.
			start+=normal*(.0029*amount-.0022)
			start.y-=pow(t,4.)*(.002+.003*(1.+cos(j*32.))+.015*side)
			path.append(start)
			radii.append(.00042+weight*amount*(.0031+.0017*cos(j)))
		sweep(path,radii,.79+.19*sin(j*39.),theta/TAU,4)

func gathered():
	var knot=Vector3(0,.0 if hat else .035,-depth*.994)
	if style==4:
		for j in 16:
			var phase=2.4*j
			var path=[]
			var radii=[]
			for i in 16:
				var t=i/15.
				var p=Vector3(sin(phase+t*.7)*(.009+.022*sin(t*3.1)),.021*sin(4.*t)-(.231+.023*cos(phase))*t*t,-.018-.088*sin(2.27*t)+.014*cos(phase))
				path.append(knot+p)
				radii.append(.001+.015*pow(1.-t,.51))
			sweep(path,radii,.87+.11*cos(j*2.7),j*.063)
		sweep([knot+Vector3.BACK*.022,knot,knot-Vector3.BACK*.031],[.023,.031,.023],.68,.37,11)
	if style==5:
		for j in 14:
			var path=[]
			var radii=[]
			var phase=TAU*j/14.
			for i in 15:
				var u=i/14.
				var t=phase+u*2.
				var r=.006+.059*sin(PI*u)
				path.append(Vector3(r*sin(t),.066+.084*u+.018*sin(u*PI),-.054-.049*u+r*cos(t)))
				radii.append(.013+.005*sin(PI*u))
			sweep(path,radii,.91+.08*sin(j*2.4),phase*.14)
	if style==7:
		for side in [-1,1]:
			for j in 3:
				var path=[]
				var radii=[]
				for i in 49:
					var v=i/48.
					var ang=TAU*(j/3.+v*5.)
					var size=.014*(1.-.62*v)
					path.append(Vector3(side*(.063+.051*v)+size*sin(ang),.015-.367*v,-.079-.095*sin(v*1.96)+size*cos(ang*2.)))
					radii.append(.013*(1.-.66*v))
				sweep(path,radii,.93-j*.118,j*.29)

func build(sk,index,cut,dye,capped):
	var data=preload("res://tailor.gd").FIT[index]
	hat=capped
	style=4 if hat and cut==5 else cut
	long_hair=style in [2,3,6]
	bob_base=index==4 and not long_hair
	var feminine=index in [1,4,6,8]
	var top=data[0]-(.014 if index==6 else .0)
	var base=Vector3(0,top-.128,data[1]+(.0 if feminine else .009))
	origin=base
	if index!=8:preload("res://tailor.gd").trim(sk,index)
	preload("res://fitting.gd").undercut(sk,index,base,dye)
	var anchor=BoneAttachment3D.new()
	anchor.name="Hairstyle"
	anchor.bone_name="mixamorig_Head"
	sk.add_child(anchor)
	for obj in sk.get_children():
		if str(obj.name)=="Hair":obj.hide()
	fall=[0.,.019,.157,.328,.016,.027,.265,.022][style]
	var loose=style in [1,2,3,6]
	width=(.093 if feminine else .098)+(.007 if loose else .0)
	depth=.114 if feminine else .119
	height=.141 if loose else .133
	if hat:height=.123
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	dome()
	fringe()
	gathered()
	var piece=MeshInstance3D.new()
	piece.name="Locks"
	piece.mesh=tool.commit()
	var mat=ShaderMaterial.new()
	mat.shader=preload("res://locks.gdshader")
	mat.set_shader_parameter("shade",dye)
	piece.material_override=mat
	anchor.add_child(piece)
	piece.transform=sk.get_bone_global_rest(sk.find_bone(anchor.bone_name)).affine_inverse()*Transform3D(Basis.IDENTITY,base)
