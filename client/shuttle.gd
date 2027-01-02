extends RefCounted
const WHITE=Color("dfded5")
const TILE=Color("b1b8bf")
const HOT=Color("f47521")
const DARK=Color("253443")
const EDGE=Color("48596a")
const INK=Color("101923")
const GLASS=Color("183950")
const AX=Basis(Vector3.RIGHT,PI*.5)
var a
var model=Node3D.new()
var gear=Node3D.new()
var port=Node3D.new()
var antenna
var lane_lights=[]
var ramp
var glow=[]
var fans=[]
var plume_material
var suit
var jets=[]
var shield
var heat_mat
var glass
var beacons=[]
var petals=[]
var leg=1.
var thrust=0.
var hover=0.
var previous_time=0.
var exhaust=[]
var elevators=[]
var bridge
func _init(g):
	a=g.art
	g.add_child(model)
	model.name="Meridian"
	model.add_child(gear)
	g.add_child(port)
	port.hide()
	var last=[]
	var glazing=[]
	# Section stations from the chin to the rectangular cargo lock.
	for row in [[-12.,.09,-.94,-.84],[-11.3,.83,-1.12,-.48],[-9.,1.4,-1.24,.04],[-6.3,1.83,-1.34,1.58],[-4.,2.,-1.42,1.62],[-1.,2.15,-1.48,1.69],[3.,2.19,-1.42,1.74],[6.,2.09,-1.36,1.65],[8.,1.91,-1.24,1.55]]:
		var ring=[]
		for uv in [[-.71,0],[.71,0],[1,.18],[1,.55],[.78,.93],[.58,1],[-.58,1],[-.78,.93],[-1,.55],[-1,.18],[-.71,0]]:
			var p=Vector3(row[1]*uv[0],lerpf(row[2],row[3],uv[1]),row[0])
			var j=ring.size()
			if last and j:
				var tint=INK if j in [1,2,10] else (TILE if j in [5,7] else WHITE)
				if row[0] in [-6.3,-4.] and j in range(4,9):tint=GLASS
				var n=(p-ring[-1]).cross(p-last[j]).normalized()
				if tint==GLASS:glazing.append([last[j-1],last[j],p,ring[-1],n])
				else:a.quad(last[j-1],last[j],p,ring[-1],tint,n)
				a.link(p,ring[-1],.022,DARK,5)
				a.link(p,last[j],.041 if tint==GLASS else .012,DARK,6)
				if j in [3,9]:
					for t in [.47,.54]:
						a.link(last[j-1].lerp(last[j],t),ring[-1].lerp(p,t),.048,HOT if t>.5 else DARK)
				if j==6 and row[0]==-6.3:a.link(last[j-1].lerp(last[j],.5),ring[-1].lerp(p,.5),.054,INK)
			ring.append(p)
		last=ring
	for s in [-1,1]:
		for i in 12:
			var z=7.25-i*1.07
			a.box(Vector3(.61*s,1.703,z),Vector3(1.16,.16,1.01),WHITE if i%4 else EDGE)
			for j in 4:
				a.box(Vector3(.61*s,1.793,z+.14*j-.27),Vector3(.68,.023,.058),EDGE if i%4 else INK)
		a.link(Vector3(1.14*s,1.67,-4),Vector3(1.14*s,1.83,6.8),.05,DARK)
		var prev=[]
		for v in [[1.55,-4.,7.,.47,.36],[4.,-1.61,6.53,.61,.49],[6.8,.47,5.94,.39,.39],[9.3,3.2,5.62,-.09,.21],[10.,4.18,5.45,-.58,.13]]:
			var section=[]
			for b in [[0,0],[.065,.4],[.26,.55],[.66,.47],[1,.1],[1,-.12],[.45,-.49],[.085,-.33],[0,0]]:
				var p=Vector3(s*v[0],v[3]+b[1]*v[4],lerpf(v[1],v[2],b[0]))
				var j=section.size()
				if j and prev:
					var n=(prev[j]-p).cross(section[-1]-p).normalized()
					a.quad(prev[j-1],prev[j],p,section[-1],HOT if v[0]==10. else (DARK if j in [1,5,6,7,8] else WHITE),n*signf(n.y)*(1 if j<=4 else -1))
					a.link(p,prev[j],.019,EDGE,5)
					a.link(p,section[-1],.017,EDGE,5)
				section.append(p)
			prev=section
		var fin=Vector3(s*2.7,.74,2.1)
		var tip=fin+Vector3(s*1.95,3.27,3.87)
		for offset in [Vector3.LEFT*.098,Vector3.RIGHT*.098]:
			var p=fin+offset
			var q=tip+offset
			a.quad(p,q,q+Vector3.BACK*1.18,p+Vector3.BACK*4.55,WHITE,Vector3.RIGHT*signf(offset.x))
			a.link(p,q,.128,DARK)
			a.link(q,q+Vector3.BACK*1.18,.117,HOT)
			a.link(q+Vector3.BACK*.91,p+Vector3.BACK*3.89,.023,EDGE)
		var hub=Vector3(s*3.17,-.27,0)
		for v in [[-2.6,.27,1.39,TILE],[-2.37,.18,1.4,HOT],[-2.17,.23,1.41,EDGE],[.68,5.49,1.37,WHITE],[4.27,1.77,1.4,TILE],[5.3,.37,1.47,DARK],[5.61,.17,1.46,HOT],[6.7,2.1,1.38,EDGE],[8.02,.58,1.26,INK]]:
			a.tube(hub+Vector3.BACK*v[0],v[2],v[1],v[3],AX,36)
		for j in 24:
			var rot=Basis(Vector3.BACK,TAU*j/24.)
			var radial=rot*Vector3.UP
			a.box(hub+radial*1.36+Vector3.BACK*6.79,Vector3(.321,.09,1.95),DARK if j%3 else EDGE,rot)
			a.link(hub+radial*1.39-Vector3.BACK*2.,hub+radial*1.39+Vector3.BACK*4.9,.015,EDGE,5)
			a.link(hub+radial*1.39+Vector3.BACK*7.7,hub+radial*1.22+Vector3.BACK*8.46,.04,TILE,6)
		for z in [-2.76,8.35]:
			a.tube(hub+Vector3.BACK*z,1.2,.09,INK,AX,36)
			a.tube(hub+Vector3.BACK*(z+.079*signf(z)),.94,.09,DARK,AX,36)
		a.box(Vector3(1.68*s,.06,8.),Vector3(.39,2.45,.19),INK)
		for j in 3:a.box(Vector3(1.68*s,.84-j*.81,8.13),Vector3(.13,.21,.08),HOT)
		# Equipment bays, ribbed deck, grab bars and recessed cabin lighting.
		for i in 9:
			var z=7.2-1.41*i
			a.box(Vector3(1.51*s,.12,z),Vector3(.19,2.52,1.43),INK)
			for j in 3:
				var p=Vector3(1.39*s,-.62+j*.77,z)
				a.box(p,Vector3(.16,.71,1.24),TILE if j==2 else EDGE)
				a.box(p-Vector3.RIGHT*.093*s,Vector3(.045,.31,.74),DARK)
				for k in 4:a.box(p+Vector3(-.12*s,.058*k-.11,0),Vector3(.024,.024,.52),INK)
			a.link(Vector3(1.24*s,-.88,z+.61),Vector3(1.24*s,1.12,z+.61),.043,HOT)
			a.box(Vector3(1.08*s,1.29,z),Vector3(.5,.12,1.4),TILE)
			a.box(Vector3(.84*s,-.973,z),Vector3(.049,.021,1.19),HOT)
		for j in 7:a.link(Vector3(.22*s+j*.105*s,-1.,-5.),Vector3(.22*s+j*.105*s,-1.,7.97),.009,INK,5)
	a.box(Vector3(0,-1.094,1.5),Vector3(3.24,.18,13),EDGE)
	a.box(Vector3(0,1.4,1.5),Vector3(3.18,.145,13),DARK)
	var hull=a.part(model)
	hull.name="PressureHull"
	var finish=ShaderMaterial.new()
	finish.shader=preload("res://aeroshell.gdshader")
	hull.material_override=finish
	shield=hull.duplicate()
	shield.name="Reentry"
	model.add_child(shield)
	shield.scale=Vector3(1.025,1.068,1.022)
	heat_mat=ShaderMaterial.new()
	heat_mat.shader=preload("res://entry.gdshader")
	shield.material_override=heat_mat
	shield.hide()
	for face in glazing:a.quad(face[0],face[1],face[2],face[3],GLASS,face[4])
	glass=a.part(model)
	var canopy=StandardMaterial3D.new()
	canopy.albedo_color=Color("2d5a7194")
	canopy.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	canopy.roughness=.12
	canopy.cull_mode=BaseMaterial3D.CULL_DISABLED
	glass.material_override=canopy
	for s in [-1,1]:
		for z in [-1.6,4.35]:
			var p=Vector3(s*3.16,-1.47,z)
			a.tube(p,.78,.28,EDGE,Basis.IDENTITY,24)
			a.tube(p-Vector3.UP*.15,.69,.14,INK,Basis.IDENTITY,24)
			for j in 12:
				var r=Basis(Vector3.UP,TAU*j/12.)
				a.box(p+r*Vector3(0,-.21,.56),Vector3(.07,.1,.19),TILE,r)
	a.part(model)
	for s in [-1,1]:
		a.box(Vector3(s*.82,-.38,-5.62),Vector3(.54,.91,.26),DARK)
		a.box(Vector3(s*.82,.06,-5.82),Vector3(.42,.35,.19),INK)
		a.link(Vector3(s*.33,-.55,-6.84),Vector3(s*.27,.17,-6.92),.039,INK)
		a.link(Vector3(s*.27,.17,-6.92),Vector3(s*.13,.187,-6.91),.046,DARK)
		a.box(Vector3(s*.6,-.13,-7.11),Vector3(1.13,.53,.18),EDGE)
		a.box(Vector3(s*.6,-.11,-7.),Vector3(.87,.41,.035),INK)
	a.part(model)
	for s in [-1,1]:
		for j in 7:a.box(Vector3(s*.61,.029-j*.048,-6.976),Vector3(.31+.21*sin(j),.014,.01),WHITE)
		for j in 15:a.box(Vector3(s*(.19+j*.057),-.354,-6.99),Vector3(.032,.026,.015),WHITE)
	a.part(model).material_override=a.bulb_material("65dbff")
	for i in 9:
		a.box(Vector3(0,1.32,7.2-1.41*i),Vector3(.41,.069,1.22),WHITE)
	a.part(model).material_override=a.bulb_material("fff3db")
	for s in [-1,1]:
		var hub=Vector3(s*3.17,-.27,0)
		for j in 22:
			var rot=Basis(Vector3.BACK,TAU*j/22.)
			a.box(rot*Vector3.UP*.66,Vector3(.14,.94,.055),EDGE,rot*Basis(Vector3.UP,.76))
		a.blob(Vector3.ZERO,Vector3(.31,.31,.31),INK,16)
		fans.append(a.part(model,hub-Vector3.BACK*2.91))
		for q in [[1.09,7.2]]:
			a.tube(Vector3.BACK*q[1]*.5,q[0],q[1],WHITE,AX,26,.016)
			var plume=a.part(model,hub+Vector3.BACK*8.48)
			if not plume_material:
				plume_material=ShaderMaterial.new()
				plume_material.shader=preload("res://plasma.gdshader")
			plume.material_override=plume_material
			glow.append(plume)
		for z in [-1.6,4.35]:
			a.tube(Vector3.BACK*3.6,.64,7.2,WHITE,AX,20,.035)
			var plume=a.part(model,Vector3(s*3.16,-1.71,z))
			plume.rotation.x=PI*.5
			plume.material_override=plume_material
			jets.append(plume)
	lift(0.)
	for i in 2:
		for j in 3:
			var p=Vector3((i-.5)*1.46,.41+.798*j,0)
			a.box(p,Vector3(1.43,.78,.14),INK)
			a.box(p,Vector3(1.19,.57,.181),TILE)
			for k in 6:a.box(p+Vector3(.143*k-.36,0,.101),Vector3(.069,.31,.026),EDGE)
	for j in 14:
		a.box(Vector3(0,.085+j*.169,-.096),Vector3(2.78,.033,.053),EDGE)
	for s in [-1,1]:
		a.box(Vector3(s*1.418,1.21,-.104),Vector3(.061,2.38,.05),HOT)
	ramp=a.part(model,Vector3(0,-1.,8.02))
	# Control surfaces, formation lights and directional trim nozzles.
	for s in [-1,1]:
		var hinge=Vector3(s*4.54,.487,6.31)
		var chord=Vector3(s*3.93,-.604,-.858)
		var back=Vector3(0,-.071,.526)
		a.quad(Vector3.ZERO,chord,chord+back,back,EDGE,Vector3.UP)
		for i in 12:
			var p=chord*(i+.1)/12.
			a.link(p,p+back,.019,DARK,5)
		a.link(back,chord+back,.032,TILE)
		elevators.append(a.part(model,hinge))
		var tip=Vector3(9.98*s,-.55,5.25)
		a.blob(tip,Vector3(.119,.09,.19),WHITE,16)
		a.part(model).material_override=a.bulb_material("ff3030" if s<0 else "17efa6")
		a.blob(tip+Vector3.BACK*.23,Vector3(.112,.097,.083),WHITE,12)
		var light=a.part(model)
		light.material_override=a.bulb_material("f0fbff")
		beacons.append(light)
		var exhaust_at=Vector3(3.17*s,-.27,8.48)
		for j in 28:
			var rot=Basis(Vector3.BACK,TAU*j/28.)
			a.box(rot*Vector3.UP*.897,Vector3(.159,.066,.094),WHITE,rot)
		var annulus=a.part(model,exhaust_at)
		annulus.material_override=a.bulb_material("80dafe")
		exhaust.append(annulus)
		for outward in [-1,1]:
			for j in 12:
				var rot=Basis(Vector3.BACK,(j+.5)*PI/12.-PI*.5)
				var radial=rot*Vector3.UP*outward
				a.link(radial*1.194,radial*1.039+Vector3.BACK*.491,.134,DARK,8)
				a.link(radial*1.235,radial*1.075+Vector3.BACK*.483,.043,TILE,6)
			petals.append(a.part(model,exhaust_at))
	for x in [-2.7,0.,2.7]:
		var p=Vector3(x,-2.,3.4 if x else -8.2)
		a.link(p,p+Vector3.UP*1.28,.116,EDGE)
		a.link(p,p+Vector3(0,1.,1.13),.082,TILE)
		for s in [-1,1]:
			a.tube(p+Vector3.RIGHT*s*.17,.41,.275,INK,Basis(Vector3.BACK,PI/2),24)
			a.tube(p+Vector3.RIGHT*s*.17,.216,.29,TILE,Basis(Vector3.BACK,PI/2),20)
	a.part(gear)
	for x in range(-4,5):
		for z in range(-5,5):
			a.box(Vector3(x*5,-.51,z*5),Vector3(4.976,1.,4.98),EDGE if (x+z)%2 else Color("506174"))
	for s in [-1,1]:
		for j in 55:a.box(Vector3(22.11*s,.01,-27+j*.9),Vector3(.57,.04,.68),HOT if j%2 else INK)
		a.box(Vector3(s*8,.012,0),Vector3(.14,.054,29),WHITE)
		a.box(Vector3(s*15,2,-23),Vector3(12,4,5),TILE)
		for j in 7:a.box(Vector3(s*(10+j*1.58),2.6,-20.4),Vector3(1.19,.78,.22),GLASS)
	for x in [-21.85,21.85]:
		for z in range(-25,22,3):
			if x>0 and absf(z)<4.35:continue
			a.link(Vector3(x,0,z),Vector3(x,1.26,z),.066,WHITE)
			a.link(Vector3(x,-.81,z),Vector3(x*.88,-3.6,z+1.5),.21,EDGE)
		for y in [.49,1.2]:
			a.link(Vector3(x,y,-25),Vector3(x,y,-4.32 if x>0. else 22.),.064,HOT)
			if x>0:a.link(Vector3(x,y,4.32),Vector3(x,y,22),.064,HOT)
		for z in [-15,0,15]:
			var joint=Vector3(x,-3.8,z)
			a.link(joint,joint+Vector3(sign(x)*26,0,0),.46,TILE)
			for j in 5:
				for k in range(-5,5):
					var p=joint+Vector3(sign(x)*(4.+j*4.5),0,k*1.31)
					a.box(p,Vector3(4.32,.19,1.25),Color("1c3966"))
					for m in 4:a.box(p+Vector3(m-1.5,.105,0),Vector3(.029,.031,1.25),EDGE)
	for j in 48:
		var rot=Basis(Vector3.UP,TAU*j/48.)
		a.box(rot*Vector3(0,.045,12.1),Vector3(1.43,.045,.36),WHITE if j%3 else HOT,rot)
	for j in range(0,18,3):
		a.tube(Vector3(0,3,-22-j),3.12,.42,EDGE,AX,24)
		a.tube(Vector3(0,3,-23.5-j),2.88,2.94,TILE,AX,24)
	a.part(port)
	build_dock()
	antenna=preload("res://satellite.gd").build(a,port)
	for s in [-1,1]:
		for j in range(-21,22,3):
			a.tube(Vector3(s*19,.12,j),.17,.23,TILE)
		a.link(Vector3(s*21.88,1.36,-23),Vector3(s*21.88,1.36,-4.32 if s>0 else 20.),.034,TILE)
		if s>0:a.link(Vector3(s*21.88,1.36,4.32),Vector3(s*21.88,1.36,20),.034,TILE)
	a.part(port).material_override=a.bulb_material("62edff")
	suit=a.person(0,[2,0,0,3],true)
	g.add_child(suit)
	for q in suit.get_meta("sk").get_children():
		if q is MeshInstance3D and q.material_override:
			q.material_override.albedo_color=WHITE
	a.blob(Vector3(0,1.64,0),Vector3(.236,.265,.245),WHITE,24)
	a.blob(Vector3(0,1.64,-.121),Vector3(.216,.178,.192),Color("bb8133"),24)
	a.box(Vector3(0,1.19,.235),Vector3(.43,.58,.21),TILE)
	for i in 4:a.box(Vector3(0,1.07+i*.082,.353),Vector3(.32,.048,.03),EDGE)
	for s in [-1,1]:
		var cell=Vector3(s*.183,1.173,.257)
		a.tube(cell,.07,.53,WHITE,Basis.IDENTITY,14)
		for y in [-.22,-.13,.14,.22]:a.tube(cell+Vector3.UP*y,.074,.035,HOT if y<0 else DARK)
		var prev=cell-Vector3.UP*.26
		for i in 12:
			var ang=PI*(i+1)/12.
			var tip=Vector3(s*(.19+.078*sin(ang)),.927-.121*sin(ang)+.108*(1.-cos(ang)),.042+.214*cos(ang))
			a.link(prev,tip,.023,EDGE if i%2 else DARK,6)
			prev=tip
		a.tube(Vector3(.225*s,1.647,0),.089,.053,EDGE,Basis(Vector3.BACK,PI/2),16)
		a.link(Vector3(.151*s,1.761,-.14),Vector3(.151*s,1.761,-.224),.038,TILE)
		a.link(Vector3(.151*s,1.761,-.224),Vector3(.151*s,1.761,-.233),.029,WHITE)
		a.box(Vector3(.139*s,1.24,-.139),Vector3(.062,.352,.075),TILE,Basis(Vector3.BACK,-s*.21))
	a.tube(Vector3(0,1.435,0),.191,.094,EDGE,Basis.IDENTITY,24)
	a.tube(Vector3(0,1.46,0),.204,.032,HOT,Basis.IDENTITY,24)
	a.box(Vector3(0,1.212,-.177),Vector3(.265,.157,.086),DARK)
	for j in 4:a.box(Vector3(-.092+.061*j,1.227,-.226),Vector3(.035,.071,.019),HOT if j==3 else WHITE)
	a.part(suit)
	suit.hide()
	preload("res://finish.gd").meridian(a,model)
	bridge=preload("res://cockpit.gd").new(a,model,port)
func frame(t,burn,opening):
	if port.visible:antenna.rotation.y=.56*sin(t*.1)
	var dt=clampf(t-previous_time,0.,.1)
	previous_time=t
	if port.visible:
		for i in lane_lights.size():lane_lights[i].visible=i==posmod(floori(6.*t),lane_lights.size())
	thrust=lerpf(thrust,burn,1.-exp(-dt*5.2)) if t>0 else burn
	burn=thrust
	plume_material.set_shader_parameter("clock",t)
	heat_mat.set_shader_parameter("clock",t)
	for light in beacons:light.visible=fposmod(t,1.58)<.092 or absf(fposmod(t,1.58)-.23)<.042
	for ring in exhaust:ring.visible=burn>.06
	for i in petals.size():petals[i].rotation.x=(1.-burn)*(.24 if i%2 else -.24)
	ramp.rotation.x=2.19*opening
	for i in glow.size():
		glow[i].visible=burn>.01
		glow[i].scale.z=burn*(1.+.054*sin(t*33+i))
	for fan in fans:fan.rotation.z=t*19.
func actuate(dt,height,bank,pitch,vertical,turn):
	leg=move_toward(leg,1. if height<17. else 0.,dt*.76)
	gear.visible=leg>.001
	gear.position.y=(1.-smoothstep(0.,1.,leg))*1.36
	hover=lerpf(hover,vertical,1.-exp(-dt*6.))
	lift(hover)
	for i in elevators.size():
		var side=1. if i else -1.
		elevators[i].rotation.x=clampf(pitch*.52+bank*side,-.55,.55)
		glow[i].rotation.y=turn*.075
	for jet in jets:jet.rotation.z=turn*.14
func ground():
	leg=1.
	gear.position.y=0.
	gear.show()
	hover=0.
	thrust=0.
	actuate(0.,0.,0.,0.,0.,0.)

func lift(value):
	for jet in jets:
		jet.visible=value>.01
		jet.scale.z=maxf(.01,value)
func heat(value):
	shield.visible=value>.001
	heat_mat.set_shader_parameter("intensity",value)

# Hinged paired photovoltaic wings and pressurised port. The entire apron and
# the approach from +Z remain clear, including the swept volume of the wings.
func build_dock():
	port.name="OrbitalPort"
	var copper=Color("df933b")
	var spar=Color("c6ccd4")
	var tip=Vector3(0,29,-54)
	for j in 3:
		var root=Vector3(j*3-3,3,-42)
		a.link(root,tip,.31,WHITE,12)
		for k in 6:
			var p=root.lerp(tip,k/6.)
			a.link(p,p+Vector3(1.73,2.,-.9),.086,EDGE)
	a.link(Vector3(0,9,-45),Vector3(0,9,-65),2.02,WHITE,22)
	for s in [-1,1]:
		var right=Vector3.RIGHT*s
		for i in 15:
			var p=Vector3(i*5.*s,8.,-46.)
			for h in [-1.,1.]:
				var w=Vector3(0,h*1.5,0)
				a.link(p+w,p+w+right*5.,.172,WHITE)
				a.link(p+w,p-w+right*5.,.093,EDGE)
			if i%3==1:a.tube(p,1.76,.49,EDGE,Basis(Vector3.BACK,PI*.5),16)
		for j in 2:
			var hub=Vector3(s*(28.+j*23.),9.,-31.+j*3.)
			a.tube(hub,3.25,24.,TILE,AX,28)
			for k in 8:
				a.tube(hub+Vector3.BACK*(k*3.-10.),3.42,.34,EDGE,AX,24)
			a.tube(hub+Vector3.BACK*12.7,3.21,1.46,WHITE,AX,24,1.86)
			a.tube(hub+Vector3.BACK*13.53,1.86,.34,DARK,AX,24)
			a.tube(hub+Vector3.BACK*13.75,1.48,.13,GLASS,AX,26)
			a.link(hub+Vector3.FORWARD*12.,hub+Vector3.FORWARD*19.,1.35,EDGE,16)
			for h in [-1.,1.]:
				var axis=Basis(Vector3.RIGHT,-.41)
				var pivot=Vector3((39.+j*23.)*s,8.,-46.)
				a.link(pivot,pivot+axis.y*h*32.,.27,spar)
				for m in 2:
					for k in 15:
						var at=pivot+axis*Vector3((m-.5)*8.57,h*(3.+k*1.94),0)
						a.box(at,Vector3(8.13,1.83,.112),copper if k%4 else Color("ad5623"),axis)
						a.box(at+axis.y*.932,Vector3(8.25,.042,.17),spar,axis)
						for c in [-3,-2,-1,0,1,2,3]:
							a.box(at+Vector3(c,0,0),Vector3(.034,1.8,.151),DARK,axis)
		for z in [-17,16]:
			var p=Vector3(21.33*s,0.,z)
			a.link(p,p+Vector3.UP*3.1,.139,TILE)
			a.box(p+Vector3.UP*3.17,Vector3(.71,.61,.77),INK)
	a.part(port).name="Helios"
	for s in [-1,1]:
		for z in [-17,16]:
			a.box(Vector3(s*20.94,3.17,z),Vector3(.137,.39,.62),WHITE)
		for j in 2:
			var p=Vector3(s*(28.+23*j),9.,-31.+j*3.)
			for k in 12:
				var turn=Basis(Vector3.BACK,TAU*k/12.)
				a.box(p+turn*Vector3.UP*1.664+Vector3.BACK*13.88,Vector3(.59,.104,.104),WHITE,turn)
	a.part(port).material_override=a.bulb_material("ffdfaa")
	for i in 6:
		for s in [-1,1]:
			for j in 2:
				var z=20.-i*2.7-j*16.
				a.link(Vector3(13.71*s,.114,z),Vector3(12.16*s,.114,z-1.42),.134,WHITE)
		var pulse=a.part(port)
		pulse.material_override=a.bulb_material("5ffff1")
		lane_lights.append(pulse)
