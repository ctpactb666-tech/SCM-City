extends RefCounted

var g
var draft=[]
var editing=false
var preview_hat=false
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
	preview_hat=g.outfit[3]!=3
	g.spin=PI
	update()
func change(key):
	var pool=MEN if draft[0] in MEN else WOMEN
	match key:
		"male":draft[0]=MEN[0]
		"female":draft[0]=WOMEN[0]
		"prevface","nextface":draft[0]=pool[posmod(pool.find(draft[0])+(1 if key=="nextface" else -1),pool.size())]
		"hatPreview":preview_hat=not preview_hat
		"shape":draft[1]=(draft[1]+1)%FACES.size()
		"cut":draft[2]=(draft[2]+1)%HAIR.size()
		"applyface","discard":
			if key=="applyface":
				g.avatar=draft[0]
				g.face=draft.slice(1)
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
	if not preview_hat:outfit[3]=3
	if g.model:g.model.queue_free()
	g.model=make(draft[0],outfit,draft.slice(1),true)
	g.art.stage_root.add_child(g.model)
	g.gallery_tab=2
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
	if index!=8:preload("res://tailor.gd").trim(sk,g.AVATARS[index])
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
	# One curved surface follows the scalp and flows down to staggered tips.
	# Long sections fall behind the shoulders. Short sections hug the neck.
	var long_cut=cut in [2,3,6]
	var length=[0.,.03,.187,.395,.018,.018,.291,.027][cut]
	var radius=fit[3]
	var last=[]
	const SECTORS=112
	for j in 28:
		var row=[]
		var v=minf(1.,j/15.)
		var down=maxf(0.,(j-15.)/12.)
		for i in SECTORS+1:
			var angle=TAU*i/SECTORS
			var front=smoothstep(.12,.83,cos(angle))
			var side=smoothstep(.08,.81,absf(sin(angle)))
			var streak=sin(39.*angle+.7*sin(7.*angle)+v*1.6)+.48*cos(23.*angle-1.6*down)
			var wave=sin(angle*9.+v*1.6+down*7.)
			var phi=v*(1.71-.69*front+.043*cos(4.*angle)+.024*wave-(0. if long_cut else .122*side))
			var r=(1.017 if low else 1.061)+.009*streak+.012*wave
			var height=.126 if low else .158
			var a2=angle+.13*(1.-v)+.073*down
			var pos=Vector3(sin(a2)*width*r*sin(phi),cos(phi)*height,cos(a2)*radius*r*sin(phi))
			var flow=smoothstep(.98,1.58,minf(angle,TAU-angle))
			if j>15:
				var fall=(.047+length*(.92+.054*wave+.045*sin(angle*31.)))*flow
				if not long_cut:fall*=1.-.69*side
				pos.y-=down*fall
				if long_cut:
					pos.z-=flow*(.021*down+.049*down*down+.035*side*down)
					pos.x*=1.+.045*down-.092*down*down
					if cut==6:
						pos.x+=flow*.019*down*sin(16.*down+angle*3.)
						pos.z+=flow*.011*down*cos(17.*down+angle)
					if cut==2:pos.z+=.047*flow*pow(down,4.)
				else:
					pos.x*=1.-.223*flow*down*down
					pos.z-=.039*side*down*flow
					pos.z+=.028*down*down*flow
			if low:pos=tuck(pos,width)
			row.append(pos)
			if i and j and (j<=15 or flow>0. or cos(angle-TAU/SECTORS)<.55):
				var n=Vector3(sin(a2)*sin(phi),cos(phi)-down*.21,cos(a2)*sin(phi)).normalized()
				var tone=clampf(.36+.24*down-.15*streak+.071*wave+.22*(1.-v),0.,1.)
				var dye=color.lerp(dark,tone)
				a.quad(last[i-1],row[i-1],row[i],last[i],dye,n)
				if j==27:
					var tuck_in=Vector3(-.013*n.x,.008,-.012*n.z)
					a.quad(row[i-1],row[i-1]+tuck_in,pos+tuck_in,pos,dark,Vector3.DOWN)
		last=row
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
		var knot=Vector3(0,-.013 if low else .044,-radius)
		a.blob(knot,Vector3(.043,.029,.035),dark,16)
		a.tube(knot-Vector3.BACK*.024,.029,.018,Color("282334"),Basis(Vector3.RIGHT,PI*.5),20)
		for j in 26:
			var t=TAU*j/26.
			var prev=knot-Vector3.BACK*.03
			for k in range(1,14):
				var u=k/13.
				var q=knot+Vector3(sin(t+u*.44)*(.012+.021*sin(u*PI)),.026*sin(4.*u)-(.273+.014*cos(5.*t))*u*u,-.033-.067*sin(2.45*u)+.021*cos(t))
				a.link(prev,q,.012-.008*u,color.lerp(dark,.45+.37*sin(t*9)),6)
				prev=q
	var wig=a.part(attach)
	wig.transform=rest.affine_inverse()*Transform3D(Basis.IDENTITY,base)
	return body
func tuck(p,width):
	var f=smoothstep(.008,.045,p.y)
	return p.lerp(Vector3(p.x*.842,minf(.112,p.y),p.z*.852),f)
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
	h.rect(x,y,282,224,Color("071522f5"))
	h.label(x+23,y+44,"ЦВЕТ ВОЛОС",20,h.MINT)
	for i in 8:
		var p=Vector2(x+45+64*(i%4),y+105+76*(i/4))
		h.buttons["color"+str(i)]=Rect2(p-Vector2.ONE*31,Vector2.ONE*62)
		h.draw_circle(p,24.,Color(COLORS[i]))
		h.ring(p,28.,h.MINT if draft[2] and i==draft[3] else h.SOFT,3.)
	if g.outfit[3]!=3:
		h.button("hatPreview",x,y+232,280,52,"Скрыть кепку" if preview_hat else "Примерить кепку")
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
