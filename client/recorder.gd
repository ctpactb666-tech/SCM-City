extends RefCounted
# Cameras share one viewport. No permanent off-screen render target on phones.
const FEEDS=["Носовая","Левый борт","Хвостовая","Посадочная"]
const FOLDER="user://Meridian/"
var p
var channel=-1
var capturing=false
var picture
var images=[]
var index=0
var note=""
var until=0.
func _init(pilot):
	p=pilot
func close():
	channel=-1
	picture=null
	images.clear()
	capturing=false
func command(key):
	if key=="feeds":
		channel=0
		p.g.hud.panel("")
		p.f.stick=Vector2.ZERO
		return true
	if channel<0:return false
	if capturing:return true
	if key=="monitor":
		if picture:picture=null
		else:close()
	if key=="photo":
		if DisplayServer.get_name()=="headless":return true
		capturing=true
		p.g.hud.hide()
		RenderingServer.frame_post_draw.connect(capture,CONNECT_ONE_SHOT)
	if key=="album":
		images.clear()
		if DirAccess.dir_exists_absolute(FOLDER):
			for file in DirAccess.get_files_at(FOLDER):
				if file.ends_with(".jpg"):images.append(file)
			images.sort()
		if images:load_image(images.size()-1)
		else:notify("В альбоме пока нет снимков")
	if key in ["feedprev","feednext"]:
		var shift=1 if key=="feednext" else -1
		if picture:load_image(posmod(index+shift,images.size()))
		else:channel=posmod(channel+shift,FEEDS.size())
	return true
func load_image(i):
	var photo=Image.load_from_file(FOLDER+images[i])
	if photo and not photo.is_empty():
		picture=ImageTexture.create_from_image(photo)
		index=i
	else:notify("Не удалось открыть снимок")
func notify(s):
	note=s
	until=p.elapsed+2.7
func capture():
	p.g.hud.show()
	if not capturing:return
	capturing=false
	var shot=p.g.get_viewport().get_texture().get_image()
	var file=FOLDER+"SCM-%d-%03d.jpg"%[int(Time.get_unix_time_from_system()),Time.get_ticks_msec()%1000]
	DirAccess.make_dir_recursive_absolute(FOLDER)
	if shot and shot.save_jpg(file,.935)==OK:
		notify("Снимок в альбоме корабля")
		p.g.fx.hit("servo",.26,1.3,"Flight")
	else:notify("Не удалось записать снимок")
func view():
	var ship=p.f.jet
	var c=p.g.cam
	c.fov=71.
	var here=[Vector3(0,.29,-10.04),Vector3(-13.,4.61,7.),Vector3(0,4.35,21.),Vector3(.32,-1.69,-3.04)][channel]
	var target=[Vector3(0,.63,-37.),Vector3(2.,0.,-3.),Vector3(0,.01,1.),Vector3(0,-29.,-3.04)][channel]
	c.position=ship.to_global(here)
	c.look_at(ship.to_global(target),ship.basis.y if channel!=3 else -ship.basis.z)
func hud(h):
	var w=h.size.x
	var y=h.size.y
	if picture:
		h.draw_rect(Rect2(0,0,w,y),Color.BLACK)
		var extent=Vector2(picture.get_size())
		extent*=minf(w/extent.x,y/extent.y)
		h.draw_texture_rect(picture,Rect2((h.size-extent)/2.,extent),false)
		h.button("pause",w-162,24,139,62,"Пауза")
	else:
		h.button("photo",w/2.-115,y-94,230,68,"Снимок",h.MINT,h.INK)
		h.button("album",25,y-94,178,68,"Альбом")
		if until>p.elapsed:h.label(w/2.-238,y-115,note,19,h.MINT,476)
	h.rect(22,22,341,65,h.INK)
	h.label(43,64,("СНИМОК    %d  /  %d"%[index+1,images.size()]) if picture else ("CAM  0%d    /   "%(channel+1))+FEEDS[channel],21,h.MINT)
	h.button("monitor",w-233,y-94,209,68,"К камере" if picture else "Отойти")
	h.button("feedprev",25,y*.5-39,78,78,"‹",h.INK,h.ICE,36)
	h.button("feednext",w-103,y*.5-39,78,78,"›",h.INK,h.ICE,36)

