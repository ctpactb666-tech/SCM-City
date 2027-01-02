extends RefCounted

# Public hall and the secured side of the counter share a single entrance.
const WHITE=Color("f4f0e2")
const STONE=Color("bcc6c6")
const BLUE=Color("164a78")
const INK=Color("182f40")
const WOOD=Color("956244")
const BRASS=Color("e1b552")
const GLASS=Color("37536a")
const AX=Basis(Vector3.RIGHT,PI/2.)

static func access(d):
	var x=absf(d.x)
	if d.y>=9.54:return x<11.9
	if d.y>8.38:return x<1.78
	if x>=10.3 or d.y< -6.94:return false
	if d.x>4.76 and d.y<1.8:return false
	if d.x< -6.52 and d.y<3.:return false
	if x<4.88 and d.y< -2.8:return false
	if x>5.04 and d.y>5.68:return false
	return true

static func build(a,p):
	var h=Node3D.new()
	h.name="PoliceStation02"
	a.scene.add_child(h)
	h.position=p
	a.box(Vector3(0,-.045,4.6),Vector3(24,.3,27.7),STONE)
	a.box(Vector3(0,2.4,-9),Vector3(22,4.8,.26),WHITE)
	a.box(Vector3(0,4.85,0),Vector3(22.7,.45,19.5),WHITE)
	a.box(Vector3(0,8.52,-.72),Vector3(20.8,7.1,16.9),STONE)
	for level in [6.64,10.05]:
		for side in [-1,1]:
			a.box(Vector3(0,level,-.72+8.49*side),Vector3(19.9,2.51,.1),GLASS)
			a.box(Vector3(side*10.44,level,-.72),Vector3(.1,2.52,16.24),GLASS)
			for i in 12:a.box(Vector3(side*10.53,level,(i-6)*1.46),Vector3(.32,2.92,.1),WHITE)
			for i in 15:a.box(Vector3((i-7)*1.41,level,-.72+8.6*side),Vector3(.13,2.69,.34),INK)
		a.box(Vector3(0,level+1.48,-.72),Vector3(21.83,.27,17.69),WHITE)
	a.box(Vector3(0,12.37,-.72),Vector3(22.08,.44,17.83),INK)
	a.box(Vector3(0,4.01,9.24),Vector3(22.3,1.52,.47),BLUE)
	a.box(Vector3(0,4.96,10.33),Vector3(12.05,.32,4.68),WHITE)
	a.signboard(Vector3(0,4.02,9.53),"П О Л И Ц И Я     /     0 2",WHITE,0.,h,.019)
	for s in [-1.,1.]:
		a.box(Vector3(s*10.9,2.42,0),Vector3(.33,4.85,18.5),STONE)
		a.box(Vector3(s*6.53,1.74,9),Vector3(8.7,3.27,.17),GLASS)
		for j in 6:a.box(Vector3(s*(2.21+j*1.72),1.69,9.),Vector3(.1,3.4,.34),INK)
		a.box(Vector3(s*6.51,.38,9.),Vector3(8.9,.54,.42),STONE)
		for i in 4:a.box(Vector3(s*(6.2+i*1.13),1.58,10.76),Vector3(.83,.03,2.5),INK,Basis(Vector3.RIGHT,PI/2.))
		a.box(Vector3(s*8,1.62,10.71),Vector3(4.44,2.71,.12),BLUE)
		a.signboard(Vector3(s*8,1.68,10.82),"02    •    112",WHITE,0.,h,.012)
		a.tube(Vector3(s*10.,2.52,11.72),.16,4.84,INK)
		a.box(Vector3(s*10,3.,11.72),Vector3(1.05,1.54,.19),BLUE)
		a.signboard(Vector3(s*10,3.,11.86),"P",WHITE,0.,h,.026)
		a.box(Vector3(s*2.35,.125,12.35),Vector3(.068,.03,6.65),BRASS)
	for i in 4:
		var r=Vector3(6,13.2,-4+i*1.76)
		a.box(r,Vector3(3.41,1.34,1.5),STONE)
		for n in 5:a.box(r+Vector3(.0,n*.17-.4,.76),Vector3(3.,.08,.07),INK)
	a.tube(Vector3(-7,16.7,-5),.093,8.4,INK)
	for j in 7:a.link(Vector3(-8.1,19.6-j*.45,-5),Vector3(-5.9,19.6-j*.45,-5),.055,WHITE)
	a.part(h).visibility_range_end=430.
	# Terrazzo joints, acoustic ceiling, walnut counter and two workstations.
	for n in 22:a.box(Vector3(n-10.5,.108,0),Vector3(.014,.004,18),Color("8e9da2"))
	for n in 18:a.box(Vector3(0,.108,n-8.5),Vector3(21.5,.004,.014),Color("8e9da2"))
	a.box(Vector3(0,2.36,-7.53),Vector3(11,4.6,.24),BLUE)
	for i in 45:a.box(Vector3((i-22)*.235,2.4,-7.37),Vector3(.032,4.1,.07),INK)
	a.box(Vector3(0,2.53,-7.27),Vector3(7.7,.97,.076),INK)
	a.signboard(Vector3(0,2.54,-7.18),"ДЕЖУРНАЯ ЧАСТЬ",WHITE,0.,h,.013)
	a.tube(Vector3(0,3.67,-7.23),.53,.1,BRASS,AX,6)
	a.tube(Vector3(0,3.67,-7.17),.44,.05,BLUE,AX,6)
	a.signboard(Vector3(0,3.67,-7.13),"★",BRASS,0.,h,.013)
	a.box(Vector3(0,.61,-3.96),Vector3(8.86,1.02,1.09),INK)
	for i in 65:a.box(Vector3((i-32)*.136,.63,-3.38),Vector3(.108,.92,.1),WOOD)
	a.box(Vector3(0,1.175,-3.96),Vector3(9.16,.135,1.37),WHITE)
	for s in [-1,1]:
		var desk=Vector3(s*2.85,1.26,-4.12)
		a.tube(desk+Vector3.UP*.18,.05,.35,INK)
		a.box(desk+Vector3.UP*.48,Vector3(.93,.57,.085),INK)
		a.box(desk+Vector3(0,.48,-.05),Vector3(.88,.52,.025),Color("4a8aaa"))
		a.box(desk+Vector3(0,0,-.38),Vector3(.57,.043,.19),INK)
		for j in 5:
			var seat=Vector3(s*(5.74+.9*j),.57,6.97)
			a.box(seat,Vector3(.78,.13,.7),BLUE)
			a.box(seat+Vector3(0,.36,.33),Vector3(.78,.69,.1),BLUE,Basis(Vector3.RIGHT,.15))
			for x in [-.27,.27]:a.tube(seat+Vector3(x,-.23,0),.044,.46,INK)
			a.link(seat+Vector3(.42,0,0),seat+Vector3(.42,.27,0),.027,INK)
	# Lockup, bench, duty office and briefing board.
	for i in 33:a.tube(Vector3(-7,1.92,-8.6+i*.34),.043,3.71,INK)
	for i in 12:a.tube(Vector3(-7-i*.328,1.92,2.32),.041,3.71,INK)
	for y in [.18,1.16,3.69,4.49]:
		a.box(Vector3(-7,y,-3.14),Vector3(.14,.14,11.12),INK)
		a.box(Vector3(-8.85,y,2.32),Vector3(3.84,.14,.12),INK)
	a.box(Vector3(-10.2,.56,-4),Vector3(.72,.15,7.8),WOOD)
	a.box(Vector3(7.94,.76,1.15),Vector3(5.41,1.31,.18),STONE)
	a.box(Vector3(5.31,.76,-3.8),Vector3(.2,1.32,10.),STONE)
	for i in 9:a.box(Vector3(5.31,2.84,1.16-i*1.24),Vector3(.12,3.56,.075),INK)
	for i in 5:a.box(Vector3(5.31+i*1.32,2.84,1.16),Vector3(.1,3.56,.11),INK)
	for i in 7:
		a.box(Vector3(6.14+i*.63,1.3,-8.35),Vector3(.61,2.36,.62),GLASS)
		for j in 4:a.box(Vector3(6.14+i*.63,2.3-.064*j,-8.02),Vector3(.34,.03,.044),INK)
	a.box(Vector3(8.11,2.46,1.29),Vector3(3.59,1.72,.1),WOOD)
	for i in 8:a.box(Vector3(6.95+i%4*.76,2.84-.74*int(i/4.),1.36),Vector3(.55,.65,.025),WHITE if i%3 else BRASS,Basis(Vector3.BACK,sin(i)*.08))
	a.part(h).visibility_range_end=90.
	var glass=StandardMaterial3D.new()
	glass.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	glass.albedo_color=Color(.34,.69,.89,.23)
	glass.roughness=.14
	a.box(Vector3(5.31,2.92,-3.74),Vector3(.02,3.18,9.91),WHITE)
	a.box(Vector3(7.96,2.92,1.16),Vector3(5.31,3.18,.02),WHITE)
	a.part(h).material_override=glass
	for i in 5:
		for j in 4:a.box(Vector3(i*4.68-9.36,4.59,j*4.33-6.55),Vector3(1.6,.062,.51),WHITE)
	a.box(Vector3(0,4.77,12.51),Vector3(11.9,.06,.076),WHITE)
	a.box(Vector3(0,1.047,-3.31),Vector3(8.9,.044,.024),WHITE)
	a.part(h).material_override=a.bulb_material("ffe4bc")
	var cop=a.person(5,[2,0,1,0],false)
	h.add_child(cop)
	cop.position=Vector3(0,.11,-4.97)
	cop.rotation.y=PI
	a.scene.rig.uniform(cop,false)

