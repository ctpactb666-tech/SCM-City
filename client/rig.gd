extends RefCounted

# Targets, arm lengths and poles use character-local metres, regardless of skeleton scale.
const DARK=Color("202832")
const STRAP=Color("333c39")
const STEEL=Color("535f69")
const LEATHER=Color("1d2024")
var g
func _init(game):
	g=game
func joint(sk,name):
	return sk.find_bone("mixamorig_"+name)
func attach(person,bone,rest_y):
	var sk=person.get_meta("sk")
	var node=BoneAttachment3D.new()
	sk.add_child(node)
	node.bone_name="mixamorig_"+bone
	var gear=Node3D.new()
	node.add_child(gear)
	var rest=sk.get_bone_global_rest(joint(sk,bone))
	var space=person.global_transform.affine_inverse()*sk.global_transform
	gear.transform=(space*rest).affine_inverse()*Transform3D(Basis.IDENTITY,Vector3.UP*rest_y)
	return gear
func uniform(person,military):
	var a=g.art
	var vest=attach(person,"Spine2",1.3)
	var belt=attach(person,"Hips",.935)
	var cloth=Color("536046" if military else "253951")
	var web=Color("394535" if military else "141f2b")
	a.loft(Vector3(0,-.309,0),[[0,.163,.138,0],[.021,.18,.145,0],[.24,.202,.152,0],[.344,.191,.144,0],[.398,.147,.124,0]],web,24)
	for s in [-1,1]:
		var p=Vector3(s*.121,.123,0)
		a.link(p+Vector3.BACK*.104,p-Vector3.BACK*.102,.036,cloth)
		a.link(p+Vector3(0,0,-.102),p+Vector3(0,-.256,-.144),.033,cloth)
		a.box(p+Vector3(0,-.041,-.122),Vector3(.069,.048,.041),DARK)
		a.box(p+Vector3(0,-.041,-.147),Vector3(.047,.031,.009),web)
	for j in 5:
		a.box(Vector3(0,-.045*j-.03,-.148),Vector3(.235,.025,.014),cloth)
	for k in 4:
		var x=(k-1.5)*.073
		a.box(Vector3(x,-.205,-.151),Vector3(.067,.135,.054),cloth,Basis.IDENTITY,.9)
		a.box(Vector3(x,-.157,-.181),Vector3(.064,.037,.015),web)
		a.tube(Vector3(x,-.164,-.192),.006,.007,STEEL,Basis(Vector3.RIGHT,PI/2))
	a.box(Vector3(.129,.041,-.14),Vector3(.051,.091,.042),LEATHER)
	for i in 4:a.box(Vector3(.129,.052-i*.011,-.163),Vector3(.043,.004,.005),STEEL)
	a.link(Vector3(.132,.072,-.135),Vector3(.159,.178,-.107),.007,DARK)
	a.tube(Vector3(-.077,.026,-.156),.032,.013,Color("dba857"),Basis(Vector3.RIGHT,PI/2),7)
	a.box(Vector3(0,.002,.148),Vector3(.255,.091,.017),LEATHER)
	a.part(vest)
	var badge=Label3D.new()
	vest.add_child(badge)
	badge.position=Vector3(0,.003,.16)
	badge.text="ОХРАНА" if military else "ПОЛИЦИЯ"
	badge.font_size=42
	badge.pixel_size=.00115
	badge.outline_size=3
	badge.visibility_range_end=23.
	a.loft(Vector3(0,-.021,0),[[0,.187,.144,0],[.06,.185,.146,0]],DARK,22)
	a.box(Vector3(0,.015,-.147),Vector3(.072,.048,.021),STEEL)
	for s in [-1,1]:
		a.box(Vector3(s*.139,.002,.103),Vector3(.093,.119,.065),DARK)
		a.box(Vector3(s*.139,.033,.138),Vector3(.084,.035,.01),web)
	a.box(Vector3(.192,-.068,.011),Vector3(.07,.17,.106),LEATHER,Basis(Vector3.RIGHT,.16),.86)
	a.part(belt)
	if military:
		var head=attach(person,"Head",1.6)
		a.loft(Vector3(0,.097,0),[[0,.121,.158,-.013],[.048,.135,.159,0],[.099,.123,.144,0],[.155,.076,.099,0],[.168,.021,.029,0]],cloth,24)
		a.loft(Vector3(0,.12,0),[[0,.132,.165,0],[.019,.136,.164,0]],web,24)
		for s in [-1,1]:
			a.blob(Vector3(s*.11,.041,.016),Vector3(.029,.062,.047),web,10)
			a.link(Vector3(.099*s,.033,0),Vector3(.055*s,-.056,-.086),.009,web)
		a.box(Vector3(0,.168,-.157),Vector3(.052,.064,.021),DARK)
		a.part(head)
	person.set_meta("service",true)
func turn(sk,idx,child,goal):
	var b=sk.get_bone_global_pose(idx)
	var dir=sk.get_bone_global_pose(child).origin-b.origin
	b.basis=Basis(Quaternion(dir.normalized(),(goal-b.origin).normalized()))*b.basis
	sk.set_bone_global_pose(idx,b)
func fit(sk,space,inv,side,grip,axis,normal):
	var x=(inv.basis*axis).normalized()
	var y=(inv.basis*normal).slide(x).normalized()
	var anchor=sk.get_bone_global_pose(joint(sk,side+"Arm")).origin
	var fore=sk.get_bone_global_pose(joint(sk,side+"ForeArm")).origin
	var end=sk.get_bone_global_pose(joint(sk,side+"Hand")).origin
	var reach=anchor.distance_to(fore)+fore.distance_to(end)-.014
	var to_wrist=inv*grip-x*.073-y*.024-anchor
	return space.basis*(to_wrist.limit_length(reach)-to_wrist)
func solve(sk,inv,side,grip,axis,normal,weight):
	var j=joint(sk,side+"Arm")
	var o=joint(sk,side+"ForeArm")
	var k=joint(sk,side+"Hand")
	var s=sk.get_bone_global_pose(j).origin
	var elbow=sk.get_bone_global_pose(o).origin
	var hand=sk.get_bone_global_pose(k)
	var upper=s.distance_to(elbow)
	var lower=elbow.distance_to(hand.origin)
	var x=(inv.basis*axis).normalized()
	var y=(inv.basis*normal).slide(x).normalized()
	var goal=inv*grip-x*.073-y*.024
	goal=hand.origin.lerp(goal,weight)
	var dir=(goal-s).normalized()
	var dist=clampf(s.distance_to(goal),absf(upper-lower)+.002,upper+lower-.002)
	var mid=(upper*upper-lower*lower+dist*dist)/(2.*dist)
	var pole=inv.basis*Vector3(.51 if side=="Right" else -.51,-1.,.28)
	var bend=elbow.lerp(s+dir*mid+pole.slide(dir).normalized()*sqrt(maxf(.0,upper*upper-mid*mid)),weight)
	turn(sk,j,o,bend)
	turn(sk,o,k,goal)
	var wrist=sk.get_bone_global_pose(k)
	wrist.basis=hand.basis.orthonormalized().slerp(Basis(x,y,x.cross(y)),weight)
	sk.set_bone_global_pose(k,wrist)
	# Curl fingers around the volume while preserving the thumb's opposed rest pose.
	for finger in ["Index","Middle","Ring","Pinky"]:
		for seg in [1,2,3]:
			var n=joint(sk,side+"Hand"+finger+str(seg))
			if n<0:continue
			var q=sk.get_bone_rest(n).basis.get_rotation_quaternion()
			var curl=(.36 if seg==1 else .91)*(.46 if finger=="Index" and side=="Right" else 1.)
			sk.set_bone_pose_rotation(n,sk.get_bone_pose_rotation(n).slerp(q*Quaternion(Vector3.BACK,curl),weight))
func sling(body,gun,mode,shoulder):
	if not body.has_meta("webbing"):
		var a=g.art
		var straps=[]
		for j in 2:
			a.box(Vector3(0,0,-.5),Vector3(.032,.009,1.),STRAP)
			straps.append(a.part(body))
		body.set_meta("webbing",straps)
	for i in 2:
		var piece=body.get_meta("webbing")[i]
		piece.visible=mode
		if mode:
			var p=shoulder+Vector3(.112 if i==0 else -.13,.095,-.066)
			var q=gun.transform*Vector3(0,.04,.22 if i==0 else -.28)
			piece.transform=Transform3D(Basis.looking_at((q-p).normalized(),Vector3.UP).scaled_local(Vector3(1,1,p.distance_to(q))),p)
func hold(body,weapon,posture,dt,angle=0.,kick=0.,loading=0.):
	var gun=body.get_meta("gun")
	var sk=body.get_meta("sk")
	var space=body.global_transform.affine_inverse()*sk.global_transform
	var inv=space.affine_inverse()
	var right=space*sk.get_bone_global_pose(joint(sk,"RightArm")).origin
	var left=space*sk.get_bone_global_pose(joint(sk,"LeftArm")).origin
	var shoulder=(right+left)*.5
	var grip=move_toward(body.get_meta("grip",float(posture>0)),float(posture>0),dt*4.8)
	var aim=move_toward(body.get_meta("raise",float(posture==2)),float(posture==2),dt*5.5)
	if kick>0.:grip=1.;aim=1.
	body.set_meta("grip",grip)
	body.set_meta("raise",aim)
	for i in 3:gun.get_child(i).visible=i==weapon
	gun.visible=true
	var pistol=weapon==0
	var idle=Basis(Vector3.RIGHT,-1.47) if pistol else Basis(Vector3.UP,1.52)*Basis(Vector3.RIGHT,-.94)
	var ready=Basis(Vector3.UP,.65+.21*loading)*Basis(Vector3.RIGHT,-.38+.5*loading)*Basis(Vector3.FORWARD,.49*loading)
	var up=Basis(Vector3.RIGHT,clampf(angle+kick*.086,-.72,.59))
	var hip=space*sk.get_bone_global_pose(joint(sk,"Hips")).origin
	var p=hip+Vector3(.205,.012,.0) if pistol else shoulder+Vector3(.089,-.23,-.216)
	var low=shoulder+Vector3(.084,-.18,-.286)
	var sight=shoulder+Vector3(.083 if pistol else .124,.082 if pistol else .042,-.058)+up*Vector3(0,0,(-.454 if pistol else -.29)+kick*.036)
	var orient=idle.slerp(ready,grip).slerp(up,aim)
	var scale=.89 if not pistol else 1.
	gun.transform=Transform3D(orient.scaled(Vector3.ONE*scale),p.lerp(low,grip).lerp(sight,aim))
	var rear=Vector3(.021,-.054,.004)
	var front=Vector3(-.028,-.076,.007) if pistol else Vector3(-.017,-.015,-.335 if weapon==1 else -.306)
	if loading>0.:
		var rest=Vector3(-.022,-.129,.016) if pistol else Vector3(-.028,-.113,-.16)
		front=front.lerp(rest,smoothstep(.15,.83,loading))
	if aim>.01:
		g.art.turn_bone(sk,"Neck",Vector3.FORWARD,aim*(.033 if pistol else .108))
		g.art.turn_bone(sk,"Head",Vector3.RIGHT,aim*(.045 if pistol else .089))
	var along=(-orient.z+orient.x*.45).normalized()
	var normal=orient.x if pistol else orient.y
	if grip>.001:
		# Translate the entire weapon into reach instead of stretching either arm.
		gun.position+=fit(sk,space,inv,"Left",gun.transform*front,along,normal)*grip
		gun.position+=fit(sk,space,inv,"Right",gun.transform*rear,-orient.z,-orient.x)*grip
		solve(sk,inv,"Right",gun.transform*rear,-orient.z,-orient.x,grip)
		solve(sk,inv,"Left",gun.transform*front,along,normal,grip)
	sling(body,gun,not pistol and aim<.92,shoulder)
