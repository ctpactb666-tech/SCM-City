extends RefCounted
const INK=Color("202b34")
const STONE=Color("a99d88")
const SNOW=Color("eae8d8")
const OAK=Color("90603d")
func build(g,root,i,elevation,z):
	var a=g.art
	var style=i-16
	var w=g.WIDTH[i]
	var wood=Color(["915435","695145","b07445","634839","895e3e","755644"][style])
	var roof=Color(["374655","663c36","35423f","4c5563","8b4935","242934"][style])
	var peak=[4.1,5.3,3.8,5.7,4.7,6.1][style]
	var eave=3.68+.21*(style%3)
	var building=Node3D.new()
	building.name="Chalet_%02d"%(style+1)
	root.add_child(building)
	building.position=Vector3(g.PLOTS[i],elevation,z-25.)
	# Stone foundation, floorboards, front veranda and steps.
	a.box(Vector3(0,-.96,2),Vector3(w*2+3.,2.21,17),STONE)
	a.box(Vector3(0,.201,3.4),Vector3(2*w+2,.16,21.),wood)
	a.box(Vector3(0,-.13,15.9),Vector3(3.68,.29,5.4),STONE)
	for j in 35:a.box(Vector3(0,.283,j*.595-6.57),Vector3(w*2+2,.008,.015),wood.darkened(.29))
	for s in [-1,1]:
		a.box(Vector3(w*s,eave*.5,0),Vector3(.34,eave,14.),wood)
		a.box(Vector3(s*w* .5,eave*.5+.09,7.),Vector3(w,.4,.27),INK)
		for j in 16:
			a.box(Vector3(s*(w+.15),.38+j*.202,0),Vector3(.081,.185,14.1),wood.lightened(.045*(j%3)))
		for j in 4:
			var x=s*lerpf(1.63,w,j/3.)
			a.box(Vector3(x,eave*.5,7.),Vector3(.18,eave,.25),INK)
			a.box(Vector3(x,1.,13.61),Vector3(.13,1.43,.13),wood)
		a.box(Vector3(s*(w+1.6)*.5,1.65,13.61),Vector3(w-1.42,.15,.17),wood)
		for j in 17:a.box(Vector3(s*lerpf(1.68,w,j/16.),.91,13.6),Vector3(.065,1.34,.067),INK)
		a.box(Vector3(s*w*.5,eave,7),Vector3(w,.32,.28),wood)
		# Visible roof rafters, metal seams, angled glazed gables.
		var rot=Basis(Vector3.BACK,-s*atan2(peak,w))
		var length=Vector2(w,peak).length()
		for q in [-7.,-4.,-.3,3.5,7.,8.35]:
			a.box(Vector3(s*w*.5,eave+peak*.5,q),Vector3(length+2.7,.32,.236),wood,rot)
		var center=Vector3(s*w*.5,eave+peak*.5+.26,0.)
		a.box(center,Vector3(length+2.91,.236,17.4),roof,rot)
		for j in 22:a.box(center+Vector3(0,.14,-8.51+j*.81),Vector3(length+2.89,.077,.06),INK,rot)
		for q in [-7.,7.]:
			for j in 5:
				var x=s*w*j/5.
				var h=peak*(1.-float(j)/5.)
				a.box(Vector3(x,eave+h*.5,q),Vector3(.103,h,.18),wood)
		a.tri(Vector3(0,eave+peak,-7),Vector3(s*w,eave,-7),Vector3(0,eave,-7),wood,Vector3.BACK)
		a.box(Vector3(s*(w-.38),eave*.5,8.35),Vector3(.31,eave+.49,.29),wood)
		# Furniture placed along the perimeter, leaving a continuous central aisle.
		var bed=Vector3(s*(w-1.82),0,-4.72)
		a.box(bed+Vector3.UP*.56,Vector3(2.62,.61,3.79),wood)
		a.box(bed+Vector3.UP*.94,Vector3(2.55,.29,3.75),SNOW)
		a.box(bed+Vector3(0,1.11,.47),Vector3(2.54,.19,2.7),roof)
		a.blob(bed+Vector3(0,1.21,-1.23),Vector3(.85,.21,.53),SNOW,12)
		for j in 2:
			var p=Vector3(s*(w-1.51),.61,1.3+j*1.35)
			a.box(p,Vector3(1.39,.48,1.344),wood)
			a.blob(p+Vector3.UP*.28,Vector3(.73,.18,.7),Color("c7baa3"))
			a.blob(p+Vector3(s*.54,.64,0),Vector3(.23,.66,.72),Color("bea88f"))
		for n in 3:
			a.box(Vector3(s*(w-.91),.55+n*.43,10.8),Vector3(1.7,.15,3.1),wood)
	a.box(Vector3(0,eave*.5,-7),Vector3(2*w,eave,.31),wood)
	a.box(Vector3(0,.303,1.13),Vector3(4.3,.032,5.18),roof)
	a.box(Vector3(0,1.26,-6.51),Vector3(3.69,2.5,.91),STONE)
	for k in 6:a.box(Vector3(0,.41+k*.38,-6.02),Vector3(3.74,.026,.067),Color("756c63"))
	a.box(Vector3(0,1.1,-5.95),Vector3(2.56,1.37,.16),INK)
	a.box(Vector3(0,eave*.5+peak*.5,-6.26),Vector3(1.62,eave+peak+3.,1.24),STONE)
	a.box(Vector3(0,eave+peak+1.5,-6.26),Vector3(1.83,.21,1.46),INK)
	if style%2:
		var x=-w-3.32
		a.box(Vector3(x,1.83,-2.62),Vector3(6.7,3.73,9.24),wood)
		a.box(Vector3(x,3.82,-2.62),Vector3(7.5,.32,10.),INK)
		a.box(Vector3(x,1.99,2.04),Vector3(5.43,2.4,.15),Color("284359"))
		for j in 6:a.box(Vector3(x-2.5+j,1.98,2.16),Vector3(.105,2.5,.11),INK)
	# Open, driveable carport to the east.
	a.box(Vector3(18,-.34,10.7),Vector3(8.7,.7,16.3),Color("6b747c"))
	for s in [-1,1]:
		for t in [3.1,11.8]:a.box(Vector3(18+s*3.97,1.91,t),Vector3(.34,3.9,.34),wood)
		a.box(Vector3(18+s*3.2,.03,10.2),Vector3(.14,.02,11.5),SNOW)
	a.box(Vector3(18,1.94,3.04),Vector3(8.29,3.91,.25),wood)
	a.box(Vector3(18,4.,7.48),Vector3(9.48,.36,10.6),roof)
	a.box(Vector3(5.,1.33,14.37),Vector3(5.6,2.62,.39),INK)
	a.part(building)
	a.signboard(Vector3(5.,1.5,14.59),g.HOMES[i],SNOW,0.,building,.007)
	a.signboard(Vector3(5.,.83,14.59),"%d м   /   %02d"%[elevation,style+1],Color("dfbd89"),0.,building,.005)
	for s in [-1,1]:
		a.tri(Vector3(0,eave+peak,7),Vector3(s*w,eave,7),Vector3(0,eave,7),SNOW,Vector3.BACK)
		a.box(Vector3(s*(w+1.63)*.5,eave*.5,7.),Vector3(w-1.63,eave-.15,.025),SNOW)
	var glass=StandardMaterial3D.new()
	glass.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	glass.cull_mode=BaseMaterial3D.CULL_DISABLED
	glass.albedo_color=Color("5f9dbd68")
	glass.roughness=.12
	glass.metallic=.55
	a.part(building).material_override=glass
	for s in [-1,1]:
		a.box(Vector3(s*(w+1.6)*.5,1.54,13.62),Vector3(w-1.43,.038,.18),SNOW)
		a.box(Vector3(18+s*2.6,3.76,8.48),Vector3(.13,.04,5.),SNOW)
		a.box(Vector3(s*1.9,2.83,7.23),Vector3(.19,.62,.18),SNOW)
	for k in 11:
		a.blob(Vector3(k*.197-.99,.73,-5.82),Vector3(.185,.24+.17*cos(k),.097),SNOW,6)
	a.part(building).material_override=a.bulb_material("ffbd69")
