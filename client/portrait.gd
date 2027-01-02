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
	var scale3=[Vector3.ONE,Vector3(1.134,1.,1.02),Vector3(.902,1.05,1.),Vector3(1.103,.944,1.08)][face]
	if face:sk.set_bone_pose_scale(key,scale3)
	if index!=8:preload("res://fitting.gd").textiles(sk)
	if cut:
		var template=8 if index==8 else g.AVATARS[index]
		preload("res://hairstyle.gd").new().build(sk,template,cut,color,outfit[3]!=3)
	return body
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
