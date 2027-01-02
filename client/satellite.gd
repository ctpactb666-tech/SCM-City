extends RefCounted

const W=Color("f4f1de")
const GOLD=Color("e99734")
const INK=Color("213449")
const METAL=Color("8597af")

# Paraboloid panels with radiator ribs, rim and tripod-mounted feed.
static func dish(a,p,r,tilt,heading):
	var basis=Basis(Vector3.UP,heading)*Basis(Vector3.RIGHT,tilt)
	for i in 32:
		var b=basis*Basis(Vector3.UP,i*TAU/32.)
		var c=basis*Basis(Vector3.UP,(i+1)*TAU/32.)
		var prev=p
		var prev2=p
		for j in range(1,7):
			var t=j/6.
			var arc=Vector3(t,.31*t*t,0)*r
			var q=p+b*arc
			var v=p+c*arc
			var n=(b.y-b.x*.57*t).normalized()
			if j==1:a.tri(p,q,v,W,n)
			else:a.quad(prev,q,v,prev2,W if i%4 else Color("d3d9df"),n)
			if i%2==0:a.link(prev-b.y*.18,q-b.y*.18,.082,METAL,5)
			prev=q
			prev2=v
		a.link(prev,prev2,r*.017,GOLD,6)
		if i%8==0:a.link(prev,p+b.y*r*.86,.062,INK)
	var tip=p+basis.y*r*.86
	a.link(tip-basis.y*.64,tip+basis.y*.24,r*.062,GOLD,12)
	a.link(tip+basis.y*.24,tip+basis.y*.57,r*.042,INK)
	a.link(p-basis.y*1.07,p+basis.y*.24,r*.155,METAL,16)

static func build(a,port):
	var group=Node3D.new()
	group.name="SatOne"
	port.add_child(group)
	for s in [-1,1]:
		var p=Vector3(s*28,17.,-32.)
		a.tube(p-Vector3.UP*3.1,1.04,6.99,METAL)
		for y in [13.,15.,16.6]:a.tube(Vector3(p.x,y,p.z),1.58,.44,GOLD)
		dish(a,p,7.44,1.01,s*.72)
		for j in 6:
			var q=Vector3(s*17.6,13.+2.61*j,-49.)
			a.link(q,q+Vector3(-s*5,0,0),.13,GOLD)
			a.link(q,q+Vector3(-s*5,2.61,0),.1,METAL)
		for k in [12.6,17.6]:a.link(Vector3(s*k,8.,-49),Vector3(s*k,28.6,-49),.22,W)
		a.link(Vector3(s*15.,27.,-49.),Vector3(0,29,-54),.31,METAL)
	a.tube(Vector3(0,30,-54),1.8,5.5,METAL)
	for i in 4:a.tube(Vector3(0,29.+.87*i,-54),2.3,.34,GOLD)
	a.part(group)
	dish(a,Vector3.ZERO,13.8,.76,0.)
	var antenna=a.part(group,Vector3(0,32.8,-54))
	antenna.name="HighGain"
	# Extend only the starboard rim, outside the landing envelope.
	a.box(Vector3(26.5,-.4,0),Vector3(13.45,.8,9.2),INK)
	a.box(Vector3(26.5,-.124,0),Vector3(13.4,.248,8.53),W)
	for k in 6:
		a.box(Vector3(21.75+2.*k,.013,0),Vector3(.048,.026,8.5),METAL)
		for s in [-1,1]:
			var p=Vector3(22.+k*2.,0,s*4.31)
			a.box(p+Vector3.UP*1.96,Vector3(.14,3.98,.15),W)
			a.link(p+Vector3.UP*3.91,p+Vector3(0,4.76,-s*1.18),.13,METAL)
			a.link(p+Vector3(0,4.76,-s*1.18),p+Vector3(0,4.76,-s*4.31),.11,W)
			a.box(p+Vector3.UP*.46,Vector3(2.,.92,.17),INK)
	for s in [-1,1]:
		a.box(Vector3(27.,1.02,s*4.12),Vector3(12.14,.11,.11),GOLD)
		a.box(Vector3(27.,.026,s*3.34),Vector3(11.9,.05,.1),GOLD)
	for z in [-4.25,-2.14,0,2.14,4.25]:
		a.box(Vector3(32.77,2.26,z),Vector3(.146,4.52,.146),METAL)
	a.box(Vector3(32.72,.44,0),Vector3(.38,.88,8.57),INK)
	a.box(Vector3(32.43,1.04,0),Vector3(.84,.24,8.4),METAL,Basis(Vector3.BACK,.24))
	for j in 5:a.box(Vector3(32.44,1.17,j*1.54-3.08),Vector3(.59,.04,1.23),INK,Basis(Vector3.BACK,.24))
	a.part(group).name="StarboardObservatory"
	var glass=StandardMaterial3D.new()
	glass.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	glass.albedo_color=Color(.13,.56,.78,.13)
	glass.roughness=.08
	for s in [-1,1]:a.box(Vector3(27.,2.34,s*4.34),Vector3(10.,3.13,.061),W)
	a.box(Vector3(32.86,2.52,0),Vector3(.06,3.35,8.48),W)
	a.box(Vector3(27.,4.79,0),Vector3(10.,.086,6.29),W)
	a.part(group).material_override=glass
	for s in [-1,1]:a.box(Vector3(26.8,3.89,s*4.18),Vector3(11.98,.063,.078),W)
	for i in 5:
		for j in 6:a.box(Vector3(32.21+j*.088,1.147+j*.021,i*1.54-3.08),Vector3(.045,.018,.6+sin(j)*.34),W)
	a.part(group).material_override=a.bulb_material("6ce9ff")
	return antenna

