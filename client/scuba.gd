extends RefCounted
# Build the equipment in joint-centred metres in the avatar's anatomical rest pose.
# BoneAttachment3D then carries both position and orientation through animation.
const RUBBER=Color("0c1921")
const GRAPHITE=Color("253948")
const GOLD=Color("ffb92c")
const STEEL=Color("a5b4b9")
const BLUE=Color("168494")
const SEAL=Color("121516")
var a
var sk
var body
var space
func joint(bone):
	return sk.find_bone("mixamorig_"+bone)
func rest(bone):
	return space*sk.get_bone_global_rest(joint(bone))
func fit(label,bone,alignment=Basis.IDENTITY):
	var mount=BoneAttachment3D.new()
	mount.name=label+"Mount"
	sk.add_child(mount)
	mount.bone_name="mixamorig_"+bone
	var mi=a.part(mount)
	mi.name=label
	var t=rest(bone)
	mi.transform=t.affine_inverse()*Transform3D(alignment,t.origin)
	return mi
func hose(points,r,color):
	for i in range(1,points.size()):
		a.link(points[i-1],points[i],r,color,8)
		if i<points.size()-1:a.blob(points[i],Vector3.ONE*r,color,7)
func equip(diving):
	body=diving.rig
	sk=body.get_meta("sk")
	space=body.global_transform.affine_inverse()*sk.global_transform
	a=diving.a
	for q in sk.get_children():
		if not q is MeshInstance3D:continue
		var nm=str(q.name)
		if nm in ["Hair","Shoes"]:
			q.hide()
		elif nm!="Body":
			var suit=StandardMaterial3D.new()
			suit.albedo_color=GRAPHITE if nm.begins_with("Top") else RUBBER
			suit.roughness=.38
			suit.cull_mode=BaseMaterial3D.CULL_DISABLED
			q.material_override=suit
	for side in ["Left","Right"]:
		diving.fins.append(flipper(side))
		a.blob(Vector3.ZERO,Vector3(.053,.057,.058),GRAPHITE,10)
		if side=="Left":
			a.tube(Vector3(0,.05,0),.038,.029,RUBBER)
			a.tube(Vector3(0,.066,0),.03,.007,BLUE)
		fit(side+"Cuff",side+"Hand")
		a.blob(Vector3(0,.011,-.051),Vector3(.067,.097,.034),RUBBER,12)
		a.blob(Vector3(0,.019,-.084),Vector3(.046,.068,.011),GRAPHITE,12)
		fit(side+"Knee",side+"Leg")
	mask(diving.g.kit[6]!=0)
	vest(diving.g.kit[6]!=0)
func flipper(side):
	var foot=side+"Foot"
	var ankle=rest(foot).origin
	var toe=rest(side+"ToeBase").origin-ankle
	var align=Basis.looking_at(Vector3(toe.x,0,toe.z),Vector3.UP)
	# Fully enclosed boot replaces street shoes. Its collar straddles the ankle.
	a.loft(Vector3.ZERO,[[-.114,.061,.118,-.06],[-.086,.072,.16,-.075],[-.042,.074,.153,-.068],[.002,.068,.095,-.012],[.056,.059,.069,0],[.083,.054,.06,0]],SEAL,18)
	a.tube(Vector3(0,.045,0),.069,.033,GRAPHITE,Basis.IDENTITY,16)
	a.tube(Vector3(0,.052,0),.07,.009,GOLD,Basis.IDENTITY,16)
	a.blob(Vector3(0,-.076,.042),Vector3(.071,.047,.046),RUBBER,12)
	var last=[]
	for j in 15:
		var t=j/14.
		var w=.072+.059*smoothstep(.04,.9,t)
		var row=[]
		for k in range(-4,5):
			var u=k*.25
			var z=-.12-.565*t+.064*(1.-absf(u))*pow(t,8.)
			var p=Vector3(w*u,-.091+.029*u*u-.086*t*t+.008*cos(k*PI),z)
			if j and k> -4:
				var col=GOLD if k in [-2,3] else (GRAPHITE if k in [0,1] else RUBBER)
				if j not in [3,4] or k not in [-1,2]:a.quad(last[k+3],last[k+4],p,row.back(),col,Vector3.UP)
			if j and abs(k)==4:a.link(last[k+4],p,.009,RUBBER,6)
			row.append(p)
		last=row
	for s in [-1,1]:
		hose([Vector3(s*.069,-.064,-.148),Vector3(s*.067,-.036,.027),Vector3(0,-.027,.085)],.012,GOLD)
		a.blob(Vector3(s*.066,-.041,-.052),Vector3(.015,.026,.031),GRAPHITE,10)
	var mi=fit(side+"Fin",foot,align)
	mi.set_meta("socket",mi.transform)
	return mi
func mask(air):
	var axis=Basis(Vector3.RIGHT,PI*.5)
	a.blob(Vector3(0,.079,.03),Vector3(.123,.158,.131),RUBBER,22)
	a.blob(Vector3(0,.175,-.012),Vector3(.108,.065,.114),GRAPHITE,18)
	for s in [-1,1]:
		var p=Vector3(.052*s,.095,-.138)
		a.blob(p,Vector3(.071,.057,.045),SEAL,20)
		a.blob(p+Vector3.FORWARD*.023,Vector3(.065,.049,.029),BLUE,16)
		a.blob(p+Vector3.FORWARD*.033,Vector3(.058,.041,.023),Color("16334a"),16)
		a.link(p+Vector3(-.037,.018,-.052),p+Vector3(.021,.026,-.052),.004,Color("98d9e8"))
		hose([p+Vector3(.048*s,.0,0),Vector3(.124*s,.09,.015),Vector3(0,.103,.155)],.014,SEAL)
	a.blob(Vector3(0,.061,-.143),Vector3(.033,.04,.031),RUBBER,14)
	a.tube(Vector3(0,.016,-.161),.052,.07,GRAPHITE,axis,16)
	a.tube(Vector3(0,.016,-.199),.041,.014,STEEL,axis,16)
	a.tube(Vector3(0,.016,-.21),.029,.012,RUBBER,axis,16)
	hose([Vector3(-.037,.024,-.168),Vector3(-.124,.011,-.116),Vector3(-.144,.12,.038),Vector3(-.144,.269,.082)],.017,GRAPHITE)
	a.tube(Vector3(-.144,.273,.082),.019,.051,GOLD)
	if air:hose([Vector3(.044,.014,-.171),Vector3(.173,-.019,-.125),Vector3(.225,-.065,.017),Vector3(.208,-.051,.174),Vector3(.05,-.083,.25)],.016,SEAL)
	fit("Mask","Head")
func vest(air):
	var v=Vector3(0,-.056,.224)
	a.loft(Vector3.ZERO,[[-.307,.147,.122,.012],[-.23,.181,.14,.012],[-.06,.227,.162,.012],[.067,.221,.151,.02],[.128,.162,.112,.02]],RUBBER,20)
	for s in [-1,1]:
		a.blob(Vector3(s*.147,-.079,.138),Vector3(.095,.273,.097),GRAPHITE,16)
		a.blob(Vector3(s*.171,-.221,-.076),Vector3(.082,.109,.094),GRAPHITE,14)
		hose([Vector3(s*.134,-.24,-.11),Vector3(s*.127,.043,-.149),Vector3(s*.14,.143,-.05),Vector3(s*.14,.149,.079),Vector3(s*.13,.043,.15)],.033,SEAL)
		a.box(Vector3(s*.129,-.03,-.176),Vector3(.072,.048,.023),STEEL)
		a.box(Vector3(s*.129,-.03,-.19),Vector3(.05,.024,.021),RUBBER)
		for j in 3:a.box(Vector3(s*.213,-.177+.027*j,.082),Vector3(.015,.016,.148),BLUE)
	if air:
		a.tube(v,.119,.508,GOLD,Basis.IDENTITY,26)
		for s in [-1,1]:
			a.blob(v+Vector3.UP*s*.251,Vector3(.119,.078,.119),GOLD,20)
			a.tube(v+Vector3.UP*s*.158,.124,.057,RUBBER,Basis.IDENTITY,26)
			a.tube(v+Vector3.UP*s*.171,.125,.009,STEEL,Basis.IDENTITY,26)
		a.tube(v+Vector3.UP*.268,.123,.064,SEAL,Basis.IDENTITY,24)
		a.tube(v+Vector3.UP*.337,.036,.053,STEEL,Basis.IDENTITY,14)
		a.link(v+Vector3(-.072,.36,0),v+Vector3(.061,.36,0),.024,STEEL)
		a.tube(v+Vector3(-.072,.36,0),.036,.054,RUBBER,Basis(Vector3.BACK,PI/2),12)
		hose([v+Vector3.UP*.356,Vector3(-.152,.221,.19),Vector3(-.252,.132,.066),Vector3(-.24,-.122,-.126),Vector3(-.162,-.22,-.16)],.016,GOLD)
	fit("Tank","Spine2")
	a.tube(Vector3(0,.066,0),.187,.084,SEAL,Basis.IDENTITY,20)
	for i in 8:
		var r=Basis(Vector3.UP,PI*i*.25)
		a.box(r*Vector3(0,.073,.178),Vector3(.094,.071,.044),STEEL if i==4 else GRAPHITE,r)
	fit("Ballast","Hips")
