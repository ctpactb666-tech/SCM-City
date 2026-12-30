extends Node3D
# All dimensions in metres. +Z points towards the tail.
const NAMES=["Вельш-корги","Сибирский хаски","Померанский шпиц","Такса","Золотистый ретривер"]
const CALL=["Рэй","Тайга","Персик","Чарли","Санни"]
const COST=[0,3200,1800,1200,2600]
const DESC=["Короткие лапы и большие уши","Серо-белая шерсть и голубые глаза","Миниатюрный рыжий шпиц","Гладкая шерсть и длинные уши","Светлая шерсть и пушистый хвост"]
const COAT=["b4561c","394354","de741e","271d1d","d7a051"]
const CHEST=["fff1d2","f6f7fa","ffe1b0","b05325","f9d793"]
const STRAP=["088881","e4452d","318c95","3d9bb5","a12a3c"]
const SIZES=[.76,1.,.51,.64,1.]
const FRONT=[.275,.253,.205,.317,.285]
const HIPS=[.26,.235,.174,.307,.251]
const LEGS=[.278,.475,.295,.212,.452]
const HEIGHT=[.68,.928,.51,.464,.88]
var id
var head
var ears=[]
var tail
var limbs=[]
var gait=0.
var age=0.
var torso
var mat
var st=SurfaceTool.new()
var coat
var cream
var black=Color("191723")
var gold=Color("efb94c")
var seedling=RandomNumberGenerator.new()

func begin():
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
func bake(parent,label,pos=Vector3.ZERO):
	var obj=MeshInstance3D.new()
	obj.name=label
	obj.mesh=st.commit()
	obj.material_override=mat
	parent.add_child(obj)
	obj.position=pos
	st.clear()
	begin()
	return obj

# Variable, elliptical sections. Build indexed vertices with smooth vertex normals.
var cursor=0
func loft(center,rings,color,rot=Basis.IDENTITY,n=16,mark=""):
	var offset=cursor
	for j in rings.size():
		var r=rings[j]
		var diff=rings[mini(j+1,rings.size()-1)]-rings[maxi(0,j-1)]
		for i in n:
			var a=TAU*i/n
			var x=cos(a)
			var y=sin(a)
			var q=Vector3(x*r.z,r.y+y*r.w,r.x)
			var tangent=Vector3(-y*r.z,x*r.w,0)
			var shaft=Vector3(diff.z*x,diff.y+diff.w*y,diff.x)
			var normal=tangent.cross(shaft).normalized()
			if diff.x<0:normal=-normal
			var tinted=color
			if mark=="coat":
				var bib=1.-smoothstep(-.48,-.17,y)
				if id in [0,1,2]:bib=maxf(bib,1.-smoothstep(.028,.095,absf(r.x+.19)))
				if id==3:bib*=.23
				tinted=color.lerp(cream,bib)
			if mark=="mask":
				var blaze=1.-smoothstep(.07,.22,absf(x))
				var edge=.00-.51*absf(x)+.14*cos(4*a)
				var mask=maxf(blaze,1.-smoothstep(edge-.12,edge+.07,y))
				if id==3:mask=0.
				if id==4:mask*=.3
				if id==2:mask*=.52
				tinted=color.lerp(cream,mask)
			if mark=="paws":tinted=color.lerp(cream,smoothstep(.04,.152,r.x))
			var grain=.022*sin(73.*q.y+17.*q.x)*cos(329.*q.z)
			st.set_color(tinted.darkened(grain+.065*(1.-y)))
			st.set_normal(rot*normal)
			st.add_vertex(center+rot*q)
			cursor+=1
			if j:
				var p=offset+(j-1)*n+i
				var next=offset+(j-1)*n+(i+1)%n
				for idx in [p,p+n,next,next,p+n,next+n]:st.add_index(idx)
func oval(pos,r,c,rot=Basis.IDENTITY,n=12):
	var rows=[]
	for j in range(9):
		var a=PI*(j/8.-.5)
		var radius=maxf(.004,cos(a))
		rows.append(Vector4(sin(a)*r.z,0,radius*r.x,radius*r.y))
	loft(pos,rows,c,rot,n)
func strand(origin,dir,r,c):
	var b=Basis(Quaternion(Vector3.BACK,dir.normalized()))
	loft(origin,[Vector4(0,0,r*.5,r*.5),Vector4(dir.length()*.38,0,r,r*.79),Vector4(dir.length(),0,.0003,.0003)],c,b,6)
func reset_mesh(parent,label,pos=Vector3.ZERO):
	cursor=0
	return bake(parent,label,pos)
func _init(breed=0):
	id=breed
	name=CALL[id]
	seedling.seed=236+id
	mat=StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo=true
	mat.cull_mode=BaseMaterial3D.CULL_DISABLED
	mat.roughness=.77
	coat=Color(COAT[id])
	cream=Color(CHEST[id])
	var f=FRONT[id]
	var r=HIPS[id]
	var h=LEGS[id]
	var radius=[.131,.144,.139,.111,.168][id]
	scale=Vector3.ONE*SIZES[id]
	begin()
	var p=Vector3(0,h,0)
	loft(p,[Vector4(-f-.133,.00,.002,.003),Vector4(-f-.106,.003,.086,.102),Vector4(-f-.04,.006,radius,.154),Vector4(-f+.06,0,radius*1.03,.168),Vector4(-.07,0,radius,.161),Vector4(.055,.016,radius*.9,.136),Vector4(r*.68,.03,radius*.79,.105),Vector4(r,.017,radius*.91,.128),Vector4(r+.079,.005,radius*.69,.109),Vector4(r+.127,0,.002,.002)],coat,Basis.IDENTITY,24,"coat")
	var neck=Vector3(0,h+.14,-f-.036)
	var lean=Basis(Vector3.RIGHT,-.41)
	oval(neck,Vector3(.128,.211,.136),coat,lean,20)
	oval(neck+Vector3(0,-.025,-.054),Vector3(.118,.18,.117),cream,lean,20)
	var shag=id in [1,2,4]
	if shag:
		for i in (84 if id==2 else 31):
			var a=TAU*i/31.
			var ring=Vector3(cos(a),0,sin(a))
			var lift=.13*floori(i/31.)-.1
			var reach=.083 if id==2 else .037
			var pt=neck+ring*.111+Vector3.UP*lift
			strand(pt,ring*reach*seedling.randf_range(.65,1.19)+Vector3.DOWN*seedling.randf_range(.048,.107),.031,(cream if ring.z<-.3 else coat).lightened(seedling.randf_range(0,.12)))
	var collar=neck+Vector3(0,.057,-.033)
	oval(collar,Vector3(.141,.039,.159),Color(STRAP[id]),lean,20)
	oval(collar+Vector3(0,-.099,-.145),Vector3(.027,.031,.009),gold)
	torso=reset_mesh(self,"Chest")
	build_head(Vector3(0,h+.285,-f-.114))
	build_tail(Vector3(0,h+.057,r+.066))
	for back in [false,true]:
		for side in [-1,1]:
			build_leg(Vector3(side*radius*.63,h,r if back else -f),back)
func build_head(pos):
	var floppy=id>=3
	var width=[.149,.141,.161,.122,.153][id]
	var muzzle=[.115,.126,.069,.154,.133][id]
	loft(Vector3.ZERO,[Vector4(-.155,-.021,.003,.003),Vector4(-.125,-.008,width*.59,.086),Vector4(-.08,.002,width*.9,.132),Vector4(-.02,.003,width,.149),Vector4(.04,.006,width*.985,.141),Vector4(.097,0,width*.71,.112),Vector4(.137,-.01,.003,.003)],coat,Basis.IDENTITY,40,"mask")
	var snout=Vector3(0,-.042,-.108)
	var snout_color=cream if id!=3 else coat.lightened(.05)
	loft(snout,[Vector4(-muzzle,.014,.026,.015),Vector4(-muzzle*.87,.009,.057,.032),Vector4(-muzzle*.56,.006,.065,.044),Vector4(-.012,0,.081,.064),Vector4(.042,.008,.09,.078)],snout_color,Basis.IDENTITY,20)
	var nose=snout+Vector3(0,.032,-muzzle)
	oval(nose,Vector3(.042,.029,.024),black)
	oval(nose+Vector3(-.011,.019,-.012),Vector3(.014,.004,.006),Color("988889"))
	oval(snout+Vector3(0,-.033,-muzzle*.46),Vector3(.062,.025,muzzle*.56),black)
	oval(snout+Vector3(0,-.053,-muzzle*.43),Vector3(.057,.021,muzzle*.51),cream)
	if id!=3:oval(snout+Vector3(0,-.052,-muzzle*.9),Vector3(.028,.014,.041),Color("d36e75"),Basis(Vector3.RIGHT,-.46))
	for side in [-1,1]:
		var sign_x=float(side)
		var eye=Vector3(sign_x*width*.47,.025,-.122)
		var tilt=Basis(Vector3.BACK,sign_x*.22)
		oval(eye,Vector3(.031,.024,.016),black,tilt,16)
		oval(eye+Vector3(0,0,-.011),Vector3(.018,.019,.011),Color("75c6ed") if id==1 else Color("8d4a20"))
		oval(eye+Vector3(0,.001,-.019),Vector3(.013,.015,.006),Color("0c0f17"))
		oval(eye+Vector3(-.005,.009,-.024),Vector3.ONE*.0059,Color.WHITE)
		oval(eye+Vector3(.007,-.004,-.024),Vector3.ONE*.0025,Color.WHITE)
		oval(eye+Vector3(.004*sign_x,.031,.034),Vector3(.038,.015,.022),cream if id in [1,3] else coat.lightened(.07),tilt)
		oval(nose+Vector3(sign_x*.022,-.005,-.019),Vector3(.009,.007,.004),Color("060812"))
		if id!=3:
			for j in 3:oval(snout+Vector3(sign_x*(.054+.002*j),-.007+.009*j,-muzzle*.75),Vector3.ONE*.0032,Color("684738"))
		if id in [1,2]:
			for j in 22:
				var a=j/21.*1.8-1.
				var direction=Vector3(sign_x*cos(a),sin(a),-.02)
				strand(direction*.12+Vector3(0,-.025,-.014),direction*seedling.randf_range(.038,.076)+Vector3(0,-.024,.018),.019,coat.lerp(cream,1.-smoothstep(-.3,.24,a)))
	head=reset_mesh(torso,"Head",pos)
	for side in [-1,1]:
		var length=[.182,.155,.086,.232,.196][id]
		var x=float(side)
		if floppy:
			oval(Vector3(x*.038,-length*.37,.024),Vector3(.046,length*.64,.09),coat.darkened(.22),Basis(Vector3.RIGHT,-.17),18)
		else:
			var up=Basis(Vector3.BACK,-.32*x)*Basis(Vector3.RIGHT,-PI/2)
			loft(Vector3.ZERO,[Vector4(-.033,.0,.059,.046),Vector4(.039,.0,.071,.032),Vector4(length*.75,.0,.033,.02),Vector4(length,0,.004,.004)],coat,up)
			loft(Vector3(0,0,-.027),[Vector4(.003,0,.015,.008),Vector4(.034,0,.049,.012),Vector4(length*.83,0,.004,.004)],Color("ce8a78"),up,12)
		ears.append(reset_mesh(head,"Ear"+str(side),Vector3(x*width*.74,.083,.01)))
func build_tail(base):
	var prev=Vector3.ZERO
	var length=[.112,.38,.35,.29,.403][id]
	var r=[.046,.058,.068,.017,.05][id]
	for j in 12:
		var t=float(j+1)/12.
		var a=.12+.9*t
		if id in [1,2]:a=.18+t*(3.46 if id==2 else 2.67)
		if id==4:a=-.52+.72*t
		var point=prev+Vector3(.015*t,sin(a),cos(a))*length/12.
		var rr=r*(.36+.65*sin(PI*(.03+.94*t)))
		oval(point,Vector3(rr,maxf(rr,length*.059),rr+length*.085),coat.lerp(cream,smoothstep(.64,.94,t)))
		if id in [1,2,4]:
			for i in 6:
				var q=Vector3(cos(i),-sin(i)*cos(a),sin(i)*sin(a))
				strand(point+q*rr*.55,q*.041+Vector3(0,.018,.014),.018,cream if t>.7 else coat)
		prev=point
	tail=reset_mesh(torso,"Tail",base)
func build_leg(p,back):
	var length=p.y
	var h=length*.51
	var dz=-.068 if back else .021
	var vertical=Basis(Vector3.RIGHT,PI*.5)
	var r=.082 if back else .059
	loft(Vector3.ZERO,[Vector4(-.069,0,.025,.042),Vector4(.014,0,r,r*1.24),Vector4(.087,dz*.32,r*.94,r*1.15),Vector4(h,dz,.036,.041),Vector4(h+.03,dz,.019,.023)],coat,vertical)
	var thigh=reset_mesh(self,"Upper"+str(limbs.size()),p)
	var lower=length-h
	var end=.088 if back else -.012
	loft(Vector3.ZERO,[Vector4(-.04,0,.022,.03),Vector4(.004,0,.04,.043),Vector4(lower*.46,end*.78,.029,.031),Vector4(lower*.8,end,.025,.027),Vector4(lower-.014,end,.023,.02)],coat,vertical,12,"paws")
	var shin=reset_mesh(thigh,"Shin",Vector3(0,-h,dz))
	oval(Vector3(0,.006,-.013),Vector3(.039,.034,.057),cream)
	for j in [-1,0,1]:oval(Vector3(.021*j,-.006,-.051),Vector3(.016,.02,.025),cream.darkened(.08))
	var foot=reset_mesh(shin,"Paw",Vector3(0,-lower+.027,end))
	limbs.append([thigh,shin,foot])
func move(dt,speed,watch=0.):
	age+=dt
	var drive=smoothstep(.012,.67,speed)
	gait=fposmod(gait+dt*clampf(speed/(LEGS[id]*scale.x)*3.65,4.,21.)*drive,TAU)
	torso.position.y=.006*sin(age*3.)+.014*absf(sin(gait))*drive
	head.rotation=Vector3(.042*sin(age*2.35)+.12*drive,.15*sin(age*1.88)+watch,.085*sin(age*1.16))
	tail.rotation.z=sin(age*6.6)*.56
	tail.rotation.y=sin(age*6.6)*.51
	for j in 2:ears[j].rotation.x=sin(age*4.29+j*.49)*.067+.23*sin(gait*2.)*drive
	for j in 4:
		var t=gait+(PI if j in [1,2] else 0.)
		var lift=maxf(.0,sin(t))*drive
		var swing=.57*cos(t)*drive
		var bend=lift*(.94 if j<2 else -.86)
		var limb=limbs[j]
		limb[0].rotation.x=swing+bend*.53
		limb[1].rotation.x=-bend
		limb[2].rotation.x=-swing+bend*.47
		limb[0].position.y=LEGS[id]*cos(swing)+.025*lift
