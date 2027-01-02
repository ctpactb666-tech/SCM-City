extends RefCounted

const STONE=Color("f6efdb")
const SLATE=Color("273439")
const OAK=Color("ac7951")
const BRASS=Color("deae6c")
const LINEN=Color("eae7d9")
const FOLIAGE=Color("3c734e")

# The original sea plot retains its title deed, approach, garage and front door.
static func build(a,h,glass,lamps):
	var wing=Node3D.new()
	h.add_child(wing)
	wing.name="Panorama"
	var p=h.position
	# Timber-lined outdoor lounge, an overhung second floor and a planted roof.
	a.box(Vector3(-16.58,4.39,2.77),Vector3(13.13,.53,15.92),SLATE)
	a.box(Vector3(-16.58,4.72,2.77),Vector3(13.21,.19,16.),STONE)
	a.box(Vector3(-16.85,4.92,2.77),Vector3(11.62,.26,15.12),Color("497d43"))
	a.box(Vector3(-17.48,.08,4.54),Vector3(11.38,.36,13.43),SLATE)
	for j in 17:
		a.box(Vector3(-17.43,.272,-1.69+j*.77),Vector3(11.13,.036,.751),OAK)
		a.box(Vector3(-20.12+j*.405,4.071,2.84),Vector3(.32,.096,15.61),OAK)
	for k in range(0,22):
		var r=Vector3(-22.2,2.13,-2.16+.5*k)
		a.box(r,Vector3(.74,4.1,.19),OAK,Basis(Vector3.UP,.27))
	for j in 6:
		var col=Vector3(-21.18+1.53*j,2.15,-2.21)
		a.box(col,Vector3(1.51,4.05,.51),SLATE.lightened(.026*(j%3)))
		for i in 3:
			var start=col+Vector3(-.72,.91-i*1.1,.263)
			a.link(start,start+Vector3(1.41,.57*sin(j*6.+i*2.),0),.012,Color("798184"),4)
	for s in [-1,1]:
		var place=Vector3(-17.71+2.42*s,.44,3.8)
		for j in 4:
			var seat=place+Vector3(0,0,(j-1)*1.13)
			a.box(seat,Vector3(1.36,.34,1.13),SLATE)
			a.box(seat+Vector3.UP*.305,Vector3(1.32,.27,1.109),LINEN)
			a.box(seat+Vector3(s*.53,.61,0),Vector3(.32,.82,1.109),LINEN,Basis(Vector3.BACK,-s*.14))
			if j%2==0:a.blob(seat+Vector3(s*.31,.702,.14),Vector3(.25,.36,.35),FOLIAGE,10)
		a.tube(Vector3(-17.67+s*4.44,2.17,10.19),.124,4.14,SLATE)
		a.box(Vector3(-17.64,4.1+s*.003,4.1+s*4.64),Vector3(7.46,.1,.095),BRASS)
	a.box(Vector3(-17.71,.56,4.32),Vector3(1.44,.55,2.61),SLATE)
	a.box(Vector3(-17.71,.9,4.32),Vector3(1.68,.125,2.89),STONE)
	a.tube(Vector3(-17.71,1.1,4.32),.253,.31,SLATE)
	for j in 17:
		var planter=Vector3(-22.21+.675*j,5.04,9.23+.53*cos(j))
		a.orchard.bush(planter,.72+.26*sin(j),FOLIAGE,j%3==0)
	# Fins above the sun deck with a clear central view of the ocean.
	for x in [-12.32,-3.18]:
		for z in [8.88,13.76]:a.tube(Vector3(x,2.13,z),.107,3.76,SLATE)
		a.box(Vector3(x,4.01,11.31),Vector3(.27,.27,5.66),SLATE)
	for i in 25:a.box(Vector3(-12.61+i*.407,4.24,11.32),Vector3(.211,.22,5.57),OAK,Basis(Vector3.BACK,-.24))
	for i in 3:
		a.box(Vector3(2.42+i*4.99,.306,10.74),Vector3(.29,.144,5.41),SLATE)
	for z in [8.16,13.46]:a.box(Vector3(7.56,.306,z),Vector3(10.49,.14,.21),SLATE)
	for j in 8:
		var q=Vector3(12.32+j*.294,4.76,-.36)
		a.box(q+Vector3.UP*2.08,Vector3(.056,4.09,12.76),OAK)
	a.box(Vector3(10.27,6.53,-6.61),Vector3(8.42,4.1,.19),SLATE)
	a.box(Vector3(12.18,6.54,0),Vector3(.14,4.11,13.33),OAK)
	a.box(Vector3(10.35,4.89,-6.08),Vector3(3.21,.69,1.01),SLATE)
	a.box(Vector3(10.35,5.32,-6.08),Vector3(3.14,.2,1.04),LINEN)
	for i in 25:
		var tread=Vector3(7.31,.207+(i+1)*4.23/25.,3.838-i*.324)
		a.box(tread,Vector3(2.42,.168,.325),OAK)
		a.box(tread+Vector3(.0,-.014,.159),Vector3(2.39,.104,.022),BRASS)
		if i%2==0:
			for s in [-1,1]:
				a.tube(tread+Vector3(s*1.14,.58,0),.029,1.,SLATE)
	for x in [6.17,8.45]:
		a.link(Vector3(x,1.46,3.84),Vector3(x,5.54,-3.94),.055,OAK)
		a.box(Vector3(x,5.49,.18),Vector3(.092,.13,8.38),SLATE)
		for j in 17:a.tube(Vector3(x,5.01,4.15-j*.49),.028,1.,SLATE)
	a.box(Vector3(7.31,5.,4.31),Vector3(2.44,1.,.092),OAK)
	a.box(Vector3(10.45,4.535,2.),Vector3(2.4,.03,4.41),FOLIAGE)
	for z in [-3.45,-1.47,.52,2.52,4.53]:
		a.box(Vector3(12.,6.47,z),Vector3(.12,3.8,.062),BRASS)
		a.tube(Vector3(10.52,8.35,z),.18,.06,BRASS)
		for j in 3:a.box(Vector3(5.96,6.51,z+.27*j),Vector3(.081,3.88,.014),SLATE)
	for j in 13:
		a.box(Vector3(10.45,4.552,.044+j*.32),Vector3(2.08,.007,.012),BRASS)
	for x in [-1,1]:a.box(Vector3(10.45+x*1.093,4.554,2.),Vector3(.032,.007,4.21),BRASS)
	for i in 3:
		a.box(Vector3(12.04,6.4,-2.61+i*1.46),Vector3(.19,1.76,1.11),SLATE)
		a.box(Vector3(11.93,6.4,-2.61+i*1.46),Vector3(.03,1.57,.96),[FOLIAGE,LINEN,BRASS][i])
	a.box(Vector3(10.14,8.59,.48),Vector3(8.21,.42,13.24),LINEN)
	a.box(Vector3(8.06,8.94,.76),Vector3(14.1,.5,15.3),STONE)
	a.box(Vector3(8.06,9.22,.76),Vector3(14.17,.142,15.41),SLATE)
	a.box(Vector3(8.06,9.39,.76),Vector3(13.87,.26,14.92),FOLIAGE)
	for x in [1.32,14.9]:a.box(Vector3(x,6.43,.1),Vector3(.32,4.47,13.2),SLATE)
	for i in 8:a.box(Vector3(1.31+i*1.94,6.46,6.67),Vector3(.084,4.24,.099),SLATE)
	a.part(wing).visibility_range_end=600.
	a.box(Vector3(8.07,6.46,6.64),Vector3(13.74,4.29,.041),STONE)
	a.box(Vector3(-17.61,1.,11.18),Vector3(10.83,1.38,.055),STONE)
	a.part(wing).material_override=glass
	a.box(Vector3(8.06,8.77,8.46),Vector3(14.02,.054,.041),BRASS)
	a.box(Vector3(-16.56,4.25,10.76),Vector3(13.16,.037,.036),BRASS)
	for i in 6:a.tube(Vector3(-21.73+i*1.64,4.01,6.3),.14,.074,STONE)
	a.part(wing).material_override=lamps
	for pt in [Vector3(-24.47,0,9.),Vector3(-27.,0,-1.),Vector3(25.1,0,2.),Vector3(26.77,0,11.11)]:
		if a.grove.available:
			a.grove.put("palm_huge",pt+p,14.87+2.1*sin(pt.z),pt.x)
			a.grove.put("palm_sm_01a",pt+p+Vector3(1.02,0,2.32),6.2,pt.z)
		else:
			a.palm(pt,13.74)
	if not a.grove.available:a.part(wing).visibility_range_end=380.


# A single continuous walkable profile includes the stairs and the upper return.
# The opening starts at the east end of the lounge, in front of the kitchen.
static func rise(q):
	if q.x>=8.57:return 4.23
	if q.x<6.05:return 0.
	return 4.23*clampf((4.-q.y)/8.1,0.,1.)

static func hall(q):
	if q.y< -6.2 or q.y>6.16 or q.x>11.71:return false
	if q.x<6.05:return q.x<5.78 or q.y>4.36
	if q.x<6.49 or (q.x>8.11 and q.x<8.93):
		return q.y< -4.59 or (q.y>4.36 and q.x<6.49)
	if q.x<8.57:return true
	return q.y> -5.23

static func eye_ok(q,y):
	if q.x<5.8:return y<4. and q.x> -11.45 and absf(q.y)<6.71
	if q.x>12.01 or absf(q.y)>6.38:return false
	if q.x>6.07 and q.x<8.48 and q.y> -4.1 and q.y<4.1:
		return y>rise(q)+.4 and y<8.22
	return y<4.0 or (y>4.65 and y<8.22)
