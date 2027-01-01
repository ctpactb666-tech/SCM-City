extends RefCounted

var g
var draft=[]
var editing=false
const MEN=[0,2,5,6,7]
var WOMEN=[1,3,4]
var wardrobe=preload("res://wardrobe.gd").new()
func count():return MEN.size()+WOMEN.size()
const FACES=["Исходная","Широкая","Узкая","Округлая"]
const HAIR=["Своя","Короткие","Каре","Длинные","Хвост","Высокий пучок","Волнистые","Две косы"]
const COLORS=["191722","553128","ab643a","e3bc75","d4d2cc","932642","363489","cc5992"]
func _init(game):
	g=game
	if FileAccess.file_exists(wardrobe.PATH):WOMEN.append(8)
func start():
	if g.hud.page!="shop":g.hud.panel("shop")
	draft=[g.avatar]+g.face
	editing=true
	update()
func change(key):
	var pool=MEN if draft[0] in MEN else WOMEN
	match key:
		"male":draft[0]=MEN[0]
		"female":draft[0]=WOMEN[0]
		"prevface","nextface":draft[0]=pool[posmod(pool.find(draft[0])+(1 if key=="nextface" else -1),pool.size())]
		"shape":draft[1]=(draft[1]+1)%FACES.size()
		"cut":draft[2]=(draft[2]+1)%HAIR.size()
		"applyface","discard":
			if key=="applyface":
				g.avatar=draft[0]
				g.face=draft.slice(1)
				g.outfit[3]=3
				g.change_clothes()
				g.save_game()
			editing=false
			g.part_id=0
			g.browse(2,g.outfit[0])
			return
		_:
			draft[3]=int(key.right(1))
			if draft[2]==0:draft[2]=1
	update()
func update():
	var outfit=g.outfit.duplicate()
	outfit[3]=3
	if g.model:g.model.queue_free()
	g.model=make(draft[0],outfit,draft.slice(1),true)
	g.art.stage_root.add_child(g.model)
	g.gallery_tab=2
	g.spin=PI
	g.drag_pause=3600.
	g.show_model(0.)
func make(index,outfit,style,fitting=true):
	var a=g.art
	var body=a.person(g.AVATARS[index],outfit,fitting)
	var sk=body.get_meta("sk")
	if index==8:
		wardrobe.dress(sk,outfit)
		var cap=sk.get_node_or_null("Ballcap")
		if cap:
			cap.free()
			preload("res://tailor.gd").fit(a,sk,8,outfit[3])
	var face=style[0]
	var cut=style[1]
	var color=Color(COLORS[style[2]])
	var key=sk.find_bone("mixamorig_Head")
	var rest=sk.get_bone_global_rest(key)
	var scale3=[Vector3.ONE,Vector3(1.134,1.,1.02),Vector3(.902,1.05,1.),Vector3(1.103,.944,1.08)][face]
	if face:sk.set_bone_pose_scale(key,scale3)
	if not cut:return body
	for mesh in sk.get_children():
		if str(mesh.name)=="Hair":mesh.hide()
	var attach=BoneAttachment3D.new()
	sk.add_child(attach)
	attach.bone_name="mixamorig_Head"
	var fit=preload("res://tailor.gd").FIT[8 if index==8 else g.AVATARS[index]]
	var z=fit[1]
	var top=fit[0]
	var width=fit[2]
	var base=Vector3(0,top-.128,z)
	var low=outfit[3]!=3
	if low and cut==5:cut=4
	var dark=color.darkened(.29)
	var length=[0.,.042,.212,.415,.059,.046,.314,.078][cut]
	# Continuous scalp with a recessed hairline and layered, tapered locks.
	var last=[]
	for j in 17:
		var row=[]
		for i in 57:
			var angle=TAU*i/56.
			var f=j/16.
			var front=smoothstep(.22,.88,cos(angle))
			var phi=f*(2.08-.98*front+.046*cos(angle*8))
			var wide=width*(1.025+.021*cos(18*angle))
			var pos=Vector3(sin(angle)*sin(phi)*wide,cos(phi)*(.124 if low else .155),cos(angle)*sin(phi)*.143)
			if low:pos=tuck(pos,width)
			row.append(pos)
			if i and j:
				a.quad(last[i-1],row[i-1],row[i],last[i],color.lerp(dark,f*.68),pos.normalized())
		last=row
	for j in 79:
		var t=1.08+4.123*j/78.
		var r=Vector3(sin(t),0,cos(t))
		var delta=length*(1.+.084*cos(j*51.))
		if cut in [5,7]:delta*=.33+.25*sin(j*.36)
		var start=Vector3(r.x*width*.37,.137,r.z*.066)
		var prev=tuck(start,width) if low else start
		var tint=color.lerp(dark,.46+.45*sin(j*17.))
		for k in range(1,8):
			var f=k/7.
			var wide=.37+.76*sin(minf(1.,f*2.35)*PI*.5)
			var q=Vector3(r.x*width*wide,.137-(.163+delta)*pow(f,1.53),r.z*.135*wide-.031*f*f)
			if cut in [1,4,5,7]:q.x*=1.-.224*f*f
			if cut in [5,7]:
				q.x*=1.-.49*f*f
				q.z=lerpf(q.z,-.113,f*f)
				q.y+=.045*f*f
			if cut==6:
				q.x+=.022*f*sin(15.*f+t*2.)+.011*f*sin(j*.337+f*10.)
				q.z+=.015*f*cos(13.*f+t)
			if cut==3:q.x+=.014*sin(f*6.+t)
			if low:q=tuck(q,width)
			a.link(prev,q,.0076*(1.16-.62*f),tint,6)
			prev=q
	if cut==5:
		a.blob(Vector3(0,.145,-.079),Vector3(.081,.071,.089),dark,16)
		for j in 17:
			var t=TAU*j/17.
			var p=Vector3(0,.107,-.075)
			for step in 9:
				var u=step/8.
				var q=Vector3(.078*sin(t+u)*sin(u*PI),.105+.116*u,-.077+.081*cos(t+u)*sin(u*PI))
				a.link(p,q,.012,color.lerp(dark,.5+.48*sin(j*23)),6)
				p=q
	if cut==7:
		for side in [-1,1]:
			for j in 3:
				var p=Vector3(side*.089,.015,-.088)
				for k in 32:
					var f=k/31.
					var angle=f*38+TAU*j/3.
					var q=Vector3(side*(.091+.046*f)+.018*sin(angle),.016-.352*f,-.095-.079*sin(f*1.73)+.01*cos(angle))
					a.link(p,q,.014-.007*f,color.lerp(dark,j*.26),9)
					p=q
			a.tube(Vector3(side*.137,-.325,-.173),.026,.018,Color("d9a95a"))
	if cut==4:
		a.blob(Vector3(0,.068,-.15),Vector3(.056,.067,.067),dark)
		for j in 15:
			var t=TAU*j/15
			var prev=Vector3(0,.083,-.145)
			for k in range(1,9):
				var u=k/8.
				var q=Vector3(.042*sin(t)*sin(u*PI),.105-.402*u*u,-.15-.12*sin(2.6*u)+.033*cos(t))
				a.link(prev,q,.021-.015*u,color.lerp(dark,absf(sin(t))),6)
				prev=q
	var wig=a.part(attach)
	wig.transform=rest.affine_inverse()*Transform3D(Basis.IDENTITY,base)
	return body
func tuck(p,width):
	var f=smoothstep(-.012,.045,p.y)
	return p.lerp(Vector3(p.x*.75,minf(.092,p.y),p.z*.73),f)
func ui(h):
	var w=h.size.x
	var height=h.size.y
	var x=36.
	var y=height*.5-218
	h.rect(x,y,318,436,Color("071522f5"))
	h.label(x+23,y+38,"ВНЕШНОСТЬ",22,h.MINT)
	var male=draft[0] in MEN
	h.button("male",x+16,y+60,139,52,"Мужчина",h.MINT if male else h.INK,h.INK if male else h.ICE)
	h.button("female",x+163,y+60,139,52,"Женщина",h.INK if male else h.MINT,h.ICE if male else h.INK)
	h.button("prevface",x+16,y+128,57,51,"‹")
	h.label(x+74,y+162,g.HEROES[draft[0]],23,h.ICE,171)
	h.button("nextface",x+245,y+128,57,51,"›")
	h.label(x+22,y+219,"Форма лица",18,h.SOFT)
	h.button("shape",x+16,y+234,286,61,FACES[draft[1]]+"   ›")
	h.label(x+22,y+339,"Причёска",18,h.SOFT)
	h.button("cut",x+16,y+351,286,60,HAIR[draft[2]]+"   ›")
	x=w-318.
	h.rect(x,y,282,248,Color("071522f5"))
	h.label(x+23,y+44,"ЦВЕТ ВОЛОС",20,h.MINT)
	for i in 8:
		var p=Vector2(x+45+64*(i%4),y+105+76*(i/4))
		h.buttons["color"+str(i)]=Rect2(p-Vector2.ONE*31,Vector2.ONE*62)
		h.draw_circle(p,24.,Color(COLORS[i]))
		h.ring(p,28.,h.MINT if draft[2] and i==draft[3] else h.SOFT,3.)
	h.button("discard",x,y+295,280,60,"Отмена")
	h.button("applyface",x,y+369,280,67,"Сохранить",h.MINT,h.INK)
	h.rect(w/2-195,height-82,390,56,h.INK)
	h.label(w/2-195,height-47,"Проведи по модели для поворота",18,h.ICE,390)

# Local eyelid movement in the parent's basis. Never integrate over a previous blink.
func expression(body,t,aim):
	var sk=body.get_meta("sk")
	if not body.has_meta("lids"):
		var keys=[]
		for side in ["L","R"]:
			for edge in ["Top","Bottom"]:
				var n=sk.find_bone("Bip01 "+side+"EyeBlink"+edge)
				if n<0:continue
				var inv=sk.get_bone_global_rest(sk.get_bone_parent(n)).basis.inverse()
				keys.append([n,sk.get_bone_rest(n).origin,inv*Vector3.UP*(-.009 if edge=="Top" else .004)])
		body.set_meta("lids",keys)
		body.set_meta("pace",float(body.get_instance_id()%129)*.037)
	var offset=body.get_meta("pace")
	var phase=fposmod(t+offset,3.54+.35*sin(offset))
	var blink=sin(PI*minf(1.,phase/.153))
	for eye in body.get_meta("lids"):
		sk.set_bone_pose_position(eye[0],eye[1]+eye[2]*blink)
	if not aim and body!=g.player and sk.find_bone("mixamorig_Head")>=0:
		g.art.turn_bone(sk,"Head",Vector3.UP,.085*sin(t*1.65+offset))
