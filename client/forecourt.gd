extends RefCounted

const Pack=preload("res://modpack.gd")
const IVORY=Color("f6edd6")
const RED=Color("bf3029")
const INK=Color("1f303a")
const COPPER=Color("d49953")
const LIGHT=Color("fff0c72c")

static func portable(a,p):
	# A curved meter housing for installations without the optional pump mesh.
	a.box(p+Vector3.UP*.096,Vector3(.99,.192,.81),INK,Basis.IDENTITY,.93)
	a.box(p+Vector3.UP*.799,Vector3(.88,1.34,.72),RED,Basis.IDENTITY,.88)
	a.box(p+Vector3.UP*1.516,Vector3(.99,.64,.87),IVORY)
	a.tube(p+Vector3.UP*1.804,.417,.98,IVORY,Basis(Vector3.BACK,PI/2),24)
	for s in [-1,1]:
		var f=p+Vector3(.0,1.5,s*.441)
		a.box(f,Vector3(.79,.431,.033),INK)
		a.box(f+Vector3(.0,.068,s*.023),Vector3(.62,.119,.022),LIGHT)
		for j in 4:a.tube(f+Vector3(-.26+.173*j,-.111,s*.035),.044,.05,COPPER,Basis(Vector3.RIGHT,PI/2),8)
	var last=p+Vector3(-.38,1.74,0)
	for j in 16:
		var t=(j+1)/16.
		var v=p+Vector3(-.38-.354*sin(t*PI),1.74-1.11*sin(t*PI*.78)-.386*t,.33*t)
		a.link(last,v,.04,INK,7)
		last=v

static func build(a,stations):
	var pump=Pack.read_model("pump")
	var roof=Pack.read_model("awning")
	for i in stations.size():
		var sea=i in [4,7]
		var p=Vector3(stations[i].x,.117 if not sea else .36,stations[i].y-6.7)
		var parent=Node3D.new()
		parent.name="Fuel_%02d"%(i+1)
		parent.position=p
		a.scene.add_child(parent)
		var tint=Color("196576") if sea else RED
		if sea:
			a.box(Vector3.DOWN*.296,Vector3(14.86,.576,4.35),INK)
			for j in 27:a.box(Vector3(0,.01,(j-13)*.161),Vector3(14.75,.035,.153),Color("926144").lightened(.047*(j%3)))
			for s in [-1,1]:
				for n in 6:a.tube(Vector3((n-2.5)*2.65,-.33,2.1*s),.27,1.14,INK,Basis.IDENTITY,12)
				for k in [-6,0,6]:a.tube(Vector3(k,.212,s*1.84),.122,.428,INK)
		else:
			a.box(Vector3(0,.042,0),Vector3(14.5,.081,4.39),Color("87857f"))
			for j in range(-6,7):a.box(Vector3(j,.084,.0),Vector3(.014,.007,4.25),INK)
		if roof:
			var canopy=roof.duplicate()
			parent.add_child(canopy)
			canopy.position.y=.36
			canopy.get_child(0).visibility_range_end=171.
		a.box(Vector3(0,4.74,0),Vector3(14.56,.33,5.21),IVORY)
		a.box(Vector3(0,5.25,0),Vector3(14.61,.71,5.29),tint)
		a.box(Vector3(0,5.604,0),Vector3(14.66,.102,5.37),INK)
		for s in [-1,1]:
			var ft=Vector3(s*4.74,0,-.52)
			a.box(ft+Vector3.UP*2.35,Vector3(.57,4.7,.58),IVORY)
			a.box(ft+Vector3.UP*.53,Vector3(.68,1.06,.69),tint)
			for dir in [-1,1]:
				a.link(ft+Vector3.UP*3.1,ft+Vector3(dir*1.48,4.64,0),.142,INK)
				a.box(Vector3(s*3.7,4.52,dir*1.74),Vector3(4.54,.085,.24),LIGHT)
			var at=Vector3(3.21*s,.218,.476)
			a.box(at-Vector3.UP*.07,Vector3(2.62,.272,1.81),IVORY,Basis.IDENTITY,.953)
			if pump:
				var dispenser=pump.duplicate()
				parent.add_child(dispenser)
				dispenser.position=at+Vector3.UP*.06
				dispenser.get_child(0).visibility_range_end=116.
			else:portable(a,at)
			for j in [-1,1]:
				var guard=at+Vector3(j*1.1,0,.61)
				a.tube(guard+Vector3.UP*.37,.087,.76,COPPER,Basis.IDENTITY,10)
				a.tube(guard+Vector3.UP*.55,.091,.113,INK)
			a.box(Vector3(0,4.91,s*2.667),Vector3(14.53,.066,.059),LIGHT)
			a.signboard(Vector3(0,5.25,s*2.711),("SCM   /   MARINE" if sea else "SCM   /   PETROL")+"     0"+str(i+1),IVORY,PI if s<0 else 0.,parent,.0108)
		var post=Vector3(6.7,0,1.486)
		a.box(post+Vector3.UP*1.72,Vector3(.288,3.54,.223),INK)
		a.box(post+Vector3.UP*2.67,Vector3(1.48,1.89,.325),INK)
		a.box(post+Vector3.UP*3.31,Vector3(1.49,.602,.332),tint)
		a.signboard(post+Vector3(0,2.73,.19),"АЗС\n\n"+("ДТ" if sea else "95\n98"),IVORY,0.,parent,.0083)
		var shell=a.part(parent)
		shell.visibility_range_end=258.
		shell.material_override=a.scene.flight.world.snow if a.scene.flight else a.paint
	if pump:pump.free()
	if roof:roof.free()

static func blocked(at,sites,water,vehicle):
	for i in sites.size():
		if water!=(i in [4,7]):continue
		var d=at-sites[i]
		if absf(d.x)>8.:continue
		if water:
			if d.y< -3.27 and d.y> -10.2:return true
		elif absf(d.y+6.57)<(1.96 if vehicle else 1.19) and absf(absf(d.x)-3.91)<(2.91 if vehicle else 2.):return true
	return false
