extends Control
var g
var page=""
var action=""
var fire=false
var brake=false
var joy=Vector2.ZERO
var bindings={}
var buttons={}
var fonts=ThemeDB.fallback_font
var homes_tab=0
var confirm=-1
var tab=0
var pending=[]
const INK=Color("0a1c30ef")
const ICE=Color("ecfaff")
const MINT=Color("5af4cb")
const WARM=Color("ffc65d")
const RED=Color("ff6555")
const SOFT=Color("adbed1")
func panel(p):
	if (g.intake>=0 or g.club.active or g.blue.sea.active or g.funnel.trapped or g.shore.climb.active) and p not in ["","resume"]:p="resume"
	if g.on_wheel and p not in ["","menu"]:return
	if page=="depot":g.depot.close_stage()
	if page=="radio":g.radio.remember()
	if page=="shop":g.close_gallery()
	if page=="pets":g.park.pets.close()
	if page=="phone" and p!="phone":g.phone.lower()
	if p=="homes":homes_tab=0
	if p=="map":g.atlas.show()
	page=p
	if p=="depot":g.depot.showroom()
	if p=="shop":g.open_gallery()
	pending=[]
	tab=int(g.is_boat(g.v) or (g.pos.y>=10 and g.flight.metric(g.pos)>1.))
	confirm=-1
	buttons.clear()
	bindings.clear()
	fire=false
	brake=false
	joy=Vector2.ZERO
	action=""
	if p!="":
		g.msg_time=0
		g.save_game()
	queue_redraw()

func input_axis():
	var keys=Input.get_vector("ui_left","ui_right","ui_up","ui_down")
	keys+=Vector2(int(Input.is_key_pressed(KEY_D))-int(Input.is_key_pressed(KEY_A)),int(Input.is_key_pressed(KEY_S))-int(Input.is_key_pressed(KEY_W)))
	return (keys+joy).limit_length()
func trigger(key):
	if key in ["fitting","detail"]:
		if page=="shop" and g.gallery_tab==2 and not g.portrait.editing:
			if key=="detail":g.fit_detail=not g.fit_detail
			else:
				g.fitting_motion=(g.fitting_motion+1)%3
				if g.fitting_motion:g.fit_detail=false
			g.show_model(0.)
		return
	if key=="driverView":
		if page=="":g.cabin.toggle(g)
		return
	if key in ["inspect","repaint"] or key.begins_with("lacquer"):
		g.finish.select_color(g,key)
		return
	if key.begins_with("@"):g.atlas.command(key.substr(1));return
	if key=="shortcuts":panel(key);return
	if key in ["eat0","eat1"]:g.atlas.buy(int(key.right(1)));return
	if key=="pack":
		g.buy_pack(g.selection)
		return
	if key=="reload":
		g.reload_start()
		return
	if key in ["takeYacht","helmYacht","ring0","ring1","ring2"]:
		g.anchorage.command(key)
		return
	if key in ["settings","backup","climate"] and page=="menu" and g.phone.eligible():
		g.phone.panel_app(key)
		return
	if key in ["climate","sea-","sea+","bolts"]:
		g.weather.command(key)
		return
	if g.depot.command(key):return
	if key.begins_with("pet") and key!="pet":
		g.park.pets.command(key)
		return
	if key in ["park","gym","pet","rest"]:
		g.park.command(key)
		return
	if key=="north":
		g.ridge.north.go()
		return
	if key=="settings":
		panel(key)
		return
	if key.begins_with("cfg"):
		g.controls.change(int(key.right(1)),1 if key[3]=="+" else -1)
		return
	if key=="reboard":
		g.shore.board()
		return
	if key in ["phone","deliver_car","pickup","stash","find_car","car_page"] or key.begins_with("my_car"):
		g.phone.cmd(key)
		return
	if key=="orientation":
		g.free_rotation=not g.free_rotation
		g.settings.set_value("user","rotation",g.free_rotation)
		g.settings.save("user://options.cfg")
		g.configure_display()
		return
	if key=="beach":
		g.home()
		g.pos=g.beach.SPOT
		g.facing=PI
		g.yaw=PI
		g.pitch=.19
		g.msg_time=0.
		g.save_game()
		return
	if key=="gesture":
		panel("gesture")
		return
	if key=="stopmove" or key.begins_with("emote"):
		panel("")
		g.beach.start(-1 if key=="stopmove" else int(key.right(1)))
		return
	if key in ["sail","angling","scuba"]:
		if g.online:return
		g.home()
		g.pos=Vector2(12,86)
		g.facing=PI
		g.set_vehicle(3)
		g.msg_time=0.
		if key!="sail":
			g.blue.swap()
			if key=="scuba":panel("dive")
		return
	if g.flight.phase or key in ["island","boardplane","alps","season","freefly"]:
		g.flight.cmd(key)
		return
	var m=g.blue
	var d=m.sea
	if key=="radio":
		panel("radio")
		return
	if key=="listen":
		if g.radio.current==g.radio.selected:panel("")
		else:g.radio.listen()
		return
	if key=="stopradio":
		g.radio.stop()
		return
	if key=="radio_next" or key=="radio_prev":
		g.radio.change_page(1 if key=="radio_next" else -1)
		return
	if key=="louder" or key=="quieter":
		g.radio.volume(10 if key=="louder" else -10)
		return
	if key=="duck":
		g.radio.duck=not g.radio.duck
		g.radio.remember()
		return
	if key=="portrait":
		g.portrait.start()
		return
	if g.portrait.editing and key!="":
		g.portrait.change(key)
		return
	if key.begins_with("tackle"):
		m.buy(int(key.right(1)))
		return
	match key:
		"homes","menu","shop","stores","jobs","help","map","backup","":panel(key)
		"pier":m.pier()
		"summon":m.call_next()
		"embark":g.ride(m.chosen)
		"seat":m.swap()
		"guest":m.passenger()
		"helm":m.helm=not m.helm
		"cast":m.cast()
		"fishing","dive":panel(key)
		"gear0","gear1","gear2":
			m.shop_tab=int(key.right(1))
			confirm=-1
		"bait":
			g.kit[2]=(g.kit[2]+1)%3
			g.save_game()
		"dive0","dive1","dive2":d.start(int(key.right(1)))
		"climb":
			if d.carrying:g.note("Сначала передай ящик")
			elif d.alongside():g.shore.from_dive()
			else:g.note("Всплыви рядом с судном")
		"deliver":d.deliver()
		"dcam":d.close_cam=not d.close_cam
		"releasefish":m.finish("Рыба отпущена")
		"collect":d.collect()
		"harpoon":d.fire()
		"surrender":
			if g.patrol.level>0:g.admit(true,"Добровольная сдача")
		"release":g.release()
		"pulse":g.club.enter()
		"outside":g.club.exit()
		"sit":g.club.sit()
		"cocktail","water":g.club.sip(key=="water")
		"move0","move1","move2":
			if g.club.chair>=0:g.club.sit()
			var move_id=int(key.right(1))
			g.club.style=move_id if move_id!=g.club.style else -1
			g.club.look=g.yaw+PI
		"hero":g.change_hero()
		"door":g.doors.use()
		"baycar":g.bays.enter()
		"facade":
			g.ridge.preview=not g.ridge.preview
			g.ridge.arc=0.
			confirm=-1
		"district":homes_tab=(homes_tab+1)%5
		"settle":g.live_here()
		"return":g.atlas.home_pin(g.residence)
		"tour":g.intercity()
		"aim":g.aiming=not g.aiming
		"carry":
			g.aiming=false
			g.carry=not g.carry
		"fill","recover","can":g.service(key)
		"copy":
			pending=[]
			DisplayServer.clipboard_set(g.profile_code())
			g.note("Код скопирован. Сохрани его в заметках")
		"paste":
			pending=g.read_profile(DisplayServer.clipboard_get().strip_edges())
			if pending.is_empty():g.note("Скопируй код SCM1 из заметок")
		"restore":
			if not pending.is_empty():g.load_profile(pending)
		"home":g.home()
		"board":g.board()
		"leave":g.disembark()
		"camera":g.outside_cam=not g.outside_cam
		"dock":
			g.home()
			g.pos=g.DOCK
			g.facing=PI
			g.yaw=PI
			g.note("Нажми «В кабину», чтобы прокатиться")
			g.save_game()
		"visit":g.visit(not g.inside)
		"view":
			panel("shop")
			confirm=-1
		"cancel":g.start_job(-1)
		"job0","job1","job2":
			var id=int(key.right(1))
			if g.job==id:panel("")
			elif g.job<0 or confirm==id:g.start_job(id)
			else:confirm=id
		"audio":
			g.muted=not g.muted
			if g.muted:g.radio.stop()
			AudioServer.set_bus_mute(0,g.muted)
			g.settings.set_value("user","mute",g.muted)
			g.settings.save("user://options.cfg")
		"jump":action="jump"
		"exit":g.ride(-1)
		"quick":
			if g.shore.near():g.shore.board()
			elif g.phone.close_enough():g.phone.enter()
			elif g.shore.launch_site(g.pos):g.shore.call_to_beach()
			elif g.Cape.local(g.pos) and g.pos.y>=13.:g.note("Спустись по лестнице в центр бухты")
			elif g.pos.y>=10 and g.flight.metric(g.pos)>1. and not g.Cape.local(g.pos):g.ride(3)
			elif g.parked>=0:g.phone.open()
			else:g.ride(g.last_car)
		"choose":g.select_item()
		"prev","next":
			g.browse(g.gallery_tab,posmod(g.selection+(-1 if key=="prev" else 1),g.LISTS[g.gallery_tab].size()))
		_:
			var i=int(key.right(1))
			if key.begins_with("house"):g.atlas.home_pin(int(key.trim_prefix("house")))
			elif key.begins_with("store"):g.shop_at(i)
			elif key.begins_with("buy"):g.purchase(int(page=="gear"),i)
			elif key.begins_with("slot"):
				g.part_id=i
				g.browse(2,g.outfit[i])
			elif key.begins_with("swatch") or key.begins_with("pick"):g.browse(g.gallery_tab,i)
func joystick():
	return Vector2(157,size.y-144)
func press(idx,pt,on):
	if page=="phone":
		g.phone.touch(idx,pt,on)
		return
	if g.ws!=null and not g.online and on:
		g.disconnect_game()
		return
	if page=="map" and not on:g.atlas.press(idx,pt,on);return
	if not on:
		var b=bindings.get(idx,"")
		if b=="dial":g.radio.remember()
		if b in ["joy","steer"]:joy=Vector2.ZERO
		if b=="fire":fire=false
		if b=="brake":brake=false
		bindings.erase(idx)
		return
	for k in buttons:
		if buttons[k].has_point(pt):
			if k in ["up","down","stopjet"]:bindings[idx]=k
			elif k=="fire":
				bindings[idx]=k
				fire=true
				if g.v<0 and not g.depot.active and not g.flight.phase:g.shoot()
			elif k=="brake":
				bindings[idx]=k
				brake=true
			else:trigger(k)
			return
	if page=="map":g.atlas.press(idx,pt,on);return
	if page=="radio":
		bindings[idx]="dial"
		g.radio.pick(pt,size)
		return
	if page=="pets":bindings[idx]="petSpin"
	if page in ["shop","depot"]:bindings[idx]="spin"
	if page!="":return
	if not g.on_wheel and pt.x<size.x*.38 and pt.y>size.y*.46:
		if (g.v>=0 or g.depot.active and g.depot.index!=9) and not g.flight.phase and not g.blue.seated and g.controls.value[4]!=2:
			if "steer" in bindings.values():return
			bindings[idx]="steer"
			joy=Vector2(g.controls.steer(pt-joystick(),true),0)
			return
		if "joy" in bindings.values():return
		bindings[idx]="joy"
		joy=((pt-joystick())/82.).limit_length()
	else:bindings[idx]="look"
func drag(idx,pt,delta):
	if page=="map":g.atlas.drag(idx,delta);return
	if page=="phone":
		g.phone.drag(idx,pt)
		return
	match bindings.get(idx,""):
		"dial":g.radio.pick(pt,size)
		"steer":joy=Vector2(g.controls.steer(pt-joystick(),false),0)
		"joy":joy=((pt-joystick())/82.).limit_length()
		"petSpin":
			g.park.pets.angle+=delta.x*.012
			g.park.pets.delay=3.
		"spin":
			g.spin+=delta.x*.011
			if page=="shop" and g.gallery_tab==0:
				g.finish.elevation=clampf(g.finish.elevation+delta.y*.011,-1.34,2.4)
			g.drag_pause=3.
		"look":
			if g.cabin.active and not g.cabin.reversing:
				g.cabin.look(delta)
				return
			g.yaw+=delta.x*.0042
			g.pitch=clampf(g.pitch+delta.y*.003,-1.47 if (g.flight.lunar.active and g.flight.lunar.outside) else (-1.28 if g.blue.sea.active else -.42),1.35 if g.blue.sea.active else 1.03)
			g.auto_camera=2.2
func _input(e):
	if handset:return
	if page=="" and (g.funnel.trapped or g.shore.climb.active):return
	if e is InputEventJoypadButton and e.pressed and e.button_index==JOY_BUTTON_DPAD_UP and page in ["","phone"] and g.phone.eligible():
		if page=="phone":panel("")
		else:trigger("phone")
		return
	if e is InputEventScreenTouch and e.canceled and page=="phone":g.phone.prefs.finish(g.phone);g.phone.pointer=-99;return
	if e is InputEventScreenTouch:press(e.index,e.position,e.pressed)
	elif e is InputEventScreenDrag:drag(e.index,e.position,e.relative)
	elif e is InputEventMouseButton and e.device!=-1 and e.button_index==1:press(-2,e.position,e.pressed)
	elif e is InputEventMouseMotion and e.device!=-1:drag(-2,e.position,e.relative)
	elif e is InputEventKey and e.pressed and not e.echo:
		if g.depot.active:
			if e.keycode==KEY_ESCAPE:trigger("dpPause")
			return
		if g.flight.phase:
			if e.keycode==KEY_ESCAPE:trigger("pause")
			if e.keycode==KEY_M:trigger("mode")
			if e.keycode==KEY_C:trigger("view")
			if e.keycode==KEY_ENTER:trigger("launch")
			if e.keycode==KEY_SPACE:trigger("jumpout" if g.flight.phase==g.flight.FLY else "open")
			return
		if e.keycode==KEY_R and page=="" and g.carry and g.v<0:g.reload_start()
		if e.keycode==KEY_P and page in ["","phone"]:
			if page=="phone":panel("")
			else:trigger("phone")
			return
		if e.keycode==KEY_ESCAPE and page=="phone":g.phone.back()
		elif e.keycode==KEY_ESCAPE:panel("menu" if page=="" else "")
		elif page=="":
			match e.keycode:
				KEY_SPACE:action="jump"
				KEY_G:panel("shop")
				KEY_C:trigger("driverView")
				KEY_M:panel("map")
				KEY_E:
					if not g.shore.swimming:trigger("quick" if g.v<0 else "exit")

func rect(x,y,w,h,c,r=16.,border=Color.TRANSPARENT):
	var box=StyleBoxFlat.new()
	box.bg_color=c
	box.set_corner_radius_all(int(r))
	if border.a>0:
		box.border_color=border
		box.set_border_width_all(2)
	draw_style_box(box,Rect2(x,y,w,h))
func label(x,y,s,fs=20,c=ICE,w=0):
	draw_string(fonts,Vector2(x,y),str(s),HORIZONTAL_ALIGNMENT_CENTER if w>0 else HORIZONTAL_ALIGNMENT_LEFT,w if w>0 else -1,fs,c)
func button(k,x,y,w,h,s,col=INK,fg=ICE,fs=20):
	buttons[k]=Rect2(x,y,w,h)
	rect(x,y,w,h,col,17,Color("ffffff29"))
	if k in ["pulse","pickup","gym","rest","pet","embark","quick","boardplane"] or k.begins_with("store") and k!="stores":
		var palm=Vector2(x+29,y+h*.5+3)
		draw_circle(palm,10,fg)
		for j in 4:
			var start=palm+Vector2(-7.5+5*j,-2)
			draw_line(start,start-Vector2(0,16.-absf(j-1.)*3),fg,3.7,true)
		draw_line(palm-Vector2(5,-5),palm-Vector2(15,6),fg,4.,true)
		x+=37
		w-=41
	label(x,y+h/2+fs*.35,s,fs,fg,w)
func ring(p,r,col,width=2.):
	draw_arc(p,r,0,TAU,56,col,width,true)
func radar(full):
	var w=920. if full else 184.
	var h=554. if full else 146.
	var x=(size.x-w)*.5 if full else 32.
	var y=(size.y-h)*.5 if full else 28.
	var center=Vector2(x+w*.5,y+h*.5)
	var scale_m=.182 if full else .68
	var origin=Vector2(720,-540) if full else g.pos
	var mid=center-origin*scale_m
	var area=Rect2(x+6,y+6,w-12,h-12)
	rect(x-3,y-3,w+6,h+6,INK,20,Color("ffffff66"))
	rect(x,y,w,h,Color("166b7d"),17)
	if not full and g.flight.metric(g.pos)<1.9:
		for i in 72:
			var z=area.position.y+2.+i*1.84
			var delta=(z-mid.y-370*scale_m)/(103.*scale_m)
			if absf(delta)>1.:continue
			var width=213.*scale_m*sqrt(maxf(0.,1.-delta*delta))
			var row=Rect2(mid.x+600.*scale_m-width,z,width*2.,2.05).intersection(area)
			if row.has_area():draw_rect(row,Color("968262"))
		var strip=Rect2(mid+Vector2(447,348)*scale_m,Vector2(306,44)*scale_m).intersection(area)
		if strip.has_area():draw_rect(strip,Color("40485b"))
		for dest_pt in [g.beach.SPOT]:
			var pin=mid+dest_pt*scale_m
			if area.has_point(pin):draw_circle(pin,5,MINT)
	if not g.online:g.ridge.north.draw_map(self,mid,area,scale_m,full)
	if not g.online and (full or g.pos.x< -300.):
		for ix in range(0,ceili(area.size.x),3):
			var wx=(area.position.x+ix-mid.x)/scale_m
			if wx< -1140. or wx> -480.:continue
			var high=mid.y-54.*scale_m
			var low=mid.y+g.Cape.beach(wx)*scale_m
			var patch=Rect2(area.position.x+ix,high,3.,low-high).intersection(area)
			if patch.has_area():draw_rect(patch,Color("3e6754"))
			var sand=Rect2(area.position.x+ix,low-9.*scale_m,3.,9.*scale_m).intersection(area)
			if g.Cape.sandy(wx) and sand.has_area():draw_rect(sand,Color("b89668"))
	var visible_roads=g.atlas.visible_streets(Rect2((area.position-mid)/scale_m,area.size/scale_m).grow(100.))
	for side in [-1,1]:
		var edge=-480. if side<0 else 1920.
		var x_edge=mid.x+edge*scale_m
		if x_edge<area.position.x-300.*scale_m or x_edge>area.end.x+300.*scale_m:continue
		for j in range(0,ceili(area.size.y),3):
			var y_row=area.position.y+j
			var reach=g.art.urban.width_at((y_row-mid.y)/scale_m,side)*scale_m
			var span=Rect2(x_edge+minf(0.,side*reach),y_row,reach,3.).intersection(area)
			if span.has_area():draw_rect(span,Color("345845"))
	for shift in [0,1440]:
		var land=Rect2(mid+Vector2(shift-480,-768)*scale_m,Vector2(960,787)*scale_m).intersection(area)
		if land.has_area():
			draw_rect(land,Color("27415a" if shift==0 else "25504f"))
			if full:
				label(land.position.x,land.position.y+26,"ПРИМОРСКИЙ" if shift==0 else "ЛАЗУРНЫЙ",19,ICE,land.size.x)
	for seg in visible_roads:
		g.atlas.line(self,mid+seg[0]*scale_m,mid+seg[1]*scale_m,area,Color("819ba9"),2.8)
	for stop in g.streets.shelters:
		var dot=mid+stop*scale_m
		if area.has_point(dot):
			draw_circle(dot,4,Color("65d9ff"))
	for route in g.streets.routes:
		var dot=mid+(route.at+Vector2(route.home,0))*scale_m
		if area.has_point(dot):
			rect(dot.x-10,dot.y-10,20,20,Color("186db5"),4)
			label(dot.x-10,dot.y+5,"А",14,ICE,20)
	for z in [-96,-576]:
		var way=Rect2(mid+Vector2(480,z-9)*scale_m,Vector2(480,18)*scale_m).intersection(area)
		if way.has_area():draw_rect(way,ICE)
	if full:
		for i in range(1,g.TOUR.size()):
			draw_line(mid+g.TOUR[i-1]*scale_m,mid+g.TOUR[i]*scale_m,WARM,3.,true)
	for strip in [Rect2(1040,-1020,816,60),Rect2(1236,-976,24,210)]:
		var b=Rect2(mid+strip.position*scale_m,strip.size*scale_m).intersection(area)
		if b.has_area():draw_rect(b,Color("527063"))
	if full:
		var hill=mid+Vector2(1040,-1020)*scale_m
		label(hill.x,hill.y-12,"ВЫСОТЫ",16,WARM,218)
	for i in g.PLOTS.size():
		var a=mid+g.entrance(i)*scale_m
		if area.has_point(a):
			var c=MINT if i in g.properties else ICE
			draw_rect(Rect2(a-Vector2(5,3),Vector2(10,9)),c)
			draw_colored_polygon(PackedVector2Array([a+Vector2(-7,-3),a+Vector2(7,-3),a-Vector2(0,10)]),c)
	for i in g.anchorage.TYPES.size():
		if i==g.anchorage.taken:continue
		var point=mid+g.anchorage.SITES[i]*scale_m
		if area.has_point(point):
			var color=WARM if g.anchorage.SECURITY[i] else MINT
			draw_colored_polygon(PackedVector2Array([point+Vector2(-7,1),point+Vector2(7,1),point+Vector2(4,5),point+Vector2(-4,5)]),color)
			draw_colored_polygon(PackedVector2Array([point+Vector2(-4,-1),point+Vector2(2,-8),point+Vector2(2,-1)]),color)
	if g.funnel.strength>.08:
		var vortex=mid+g.funnel.center*scale_m
		if area.has_point(vortex):
			ring(vortex,10,Color("ff6443"),3.)
			draw_circle(vortex,4,Color("ff6443"))
	var ship_pin=mid+g.flight.hangar*scale_m
	if area.has_point(ship_pin):
		var bow=g.forward(g.flight.mooring)
		draw_colored_polygon(PackedVector2Array([ship_pin+bow*11,ship_pin-bow*8+bow.orthogonal()*7,ship_pin-bow*5,ship_pin-bow*8-bow.orthogonal()*7]),WARM)
	for i in g.drones.size():
		var a=mid+Vector2(g.drones[i].position.x,g.drones[i].position.z)*scale_m
		if area.has_point(a) and g.hp_list[i]>0:draw_circle(a,4.,RED)
	for p in g.peers.values():
		var a=mid+p.to*scale_m
		if area.has_point(a):draw_circle(a,5.,MINT)
	var pier=mid+Vector2(119,45)*scale_m
	if area.has_point(pier):draw_rect(Rect2(pier-Vector2.ONE*9*scale_m,Vector2.ONE*18*scale_m),Color("c68b60"))
	for i in g.DOORS.size():
		var dealer=mid+g.DOORS[i]*scale_m
		if area.has_point(dealer):
			draw_circle(dealer,6,MINT)
			if full:label(dealer.x-5,dealer.y-10,str(i+1),17)
	for f in g.STATIONS:
		var pump=mid+f*scale_m
		if area.has_point(pump):
			draw_rect(Rect2(pump-Vector2(5,5),Vector2(10,10)),WARM)
			if full and f.y< -100:label(pump.x-13,pump.y+23,"АЗС",14,WARM)
	if not full and g.inside:
		label(x,y+59,"ЖИЛЬЁ" if g.house>=0 else "CITY MOTORS",19,MINT,w)
		label(x,y+95,"Дом" if g.house>=0 else "Автосалон",17,ICE,w)
		return
	if not full:g.atlas.mini(self,mid,scale_m,area)
	var dest=mid+(g.atlas.bearing if g.atlas.name!="" else g.ENTRY if g.inside and g.house<0 else g.goal())*scale_m
	dest=dest.clamp(area.position+Vector2(6,6),area.end-Vector2(6,6))
	draw_circle(dest,6,WARM)
	ring(dest,9,WARM)
	if g.parked>=0:
		var car_pin=mid+g.phone.point()*scale_m
		if area.has_point(car_pin):
			draw_circle(car_pin,10,MINT)
			label(car_pin.x-9,car_pin.y+5,"P",14,INK,18)
	var point=(mid+(g.ENTRY if g.inside and g.house<0 else g.pos)*scale_m).clamp(area.position,area.end)
	draw_colored_polygon(PackedVector2Array([point+g.forward(g.yaw)*13,point+g.forward(g.yaw+2.42)*10,point+g.forward(g.yaw-2.42)*10]),ICE)
	if full:
		label(x+22,y+41,g.streets.place(g.ENTRY if g.inside else g.pos),17,MINT)
		label(x+22,y+89,"Два моста  ·  +6 900 Е",17,WARM)
		if not g.online:
			button("park",x+565,y+9,197,47,"Городской парк",INK,MINT,18)
			button("north",x+247,y+9,307,47,"К перевалу   ·   4,6 км",MINT,INK,18)
			button("beach",x+16,y+117,178,57,"Пляж",INK,MINT)
			button("freefly",x+253,y+108,293,58,"Полёт над городом",INK,MINT,19)
			button("alps",x+16,y+190,178,57,"Полёт в горах",MINT,INK,18)
			button("island",x+16,y+261,178,57,"Космодром",WARM,INK,19)
		button("stores",x+16,y+332,178,57,"Магазины")
		button("homes",x+16,y+403,178,57,"Жильё",INK,MINT)
		button("tour",x+261,y+405,380,58,"Снять маршрут" if g.tour>=0 else ("Сменить задание?" if confirm==95 else "Два моста    •    В путь"),WARM,INK)
		if not g.online:
			button("sail",x+w-210,y+108,193,58,"Катер",INK,MINT)
			button("angling",x+w-210,y+181,193,58,"Рыбалка",INK,MINT)
			button("scuba",x+w-210,y+254,193,58,"Погружение",INK,MINT)
		button("dock",x+w-210,y+h-222,193,58,"К колесу",INK,WARM)
		button("home",x+w-210,y+h-80,193,58,"К набережной",MINT,INK)
		button("jobs",x+w-210,y+h-151,193,58,"Задания")
		label(x+22,y+h-29,"Твоё жильё • бирюза",17)
		button("pulse",x+225,y+h-80,193,58,"Клуб PULSE",Color("903b9a"))
		button("pier",x+431,y+h-80,210,58,"К пирсу",INK,MINT)
		button("",x+w-165,y+14,150,55,"Закрыть")
func play():
	if g.intake>=0:
		rect(32,27,394,104,INK)
		label(52,69,"ПОЛИЦИЯ   /   УЧАСТОК 02" if g.intake==1 else "Городская больница № 1",23,WARM if g.intake==1 else MINT)
		label(52,106,g.cause,19)
		rect(size.x*.5-361,size.y-135,722,101,INK)
		label(size.x*.5-335,size.y-93,"Штраф   −%d E"%g.penalty if g.intake==1 else "Здоровье восстановлено",22)
		label(size.x*.5-335,size.y-60,"Баланс   %d E"%g.cash,19,MINT)
		button("release",size.x*.5+77,size.y-117,256,66,"Выйти",MINT,INK)
		return
	if g.club.active:
		nightclub()
		return
	if g.blue.sea.active:
		underwater()
		return
	if g.blue.seated:
		fishing()
		return
	var w=size.x
	var h=size.y
	if g.shore.swimming:
		draw_circle(joystick(),90,INK)
		draw_circle(joystick()+joy*62,33,MINT)
		rect(30,26,390,84,INK)
		var s=g.shore
		var deep=s.bottom(g.pos)
		label(49,60,("Прыжок" if s.splash>0 else ("Вплавь" if s.afloat() else "По дну"))+"   /   Глубина %.1f м"%deep,21,MINT)
		label(49,89,"Восстанови дыхание • отпусти нырок" if s.recovering else ("Воздух %d с   •   Погружение %.1f м"%[ceili(s.breath),s.depth] if s.depth>.1 else "Брасс  •  Двигай джойстик, чтобы плыть" if s.afloat() else "Иди к берегу или плыви на глубину"),18)
		if deep>1.5:
			button("down",w-225,h-204,192,72,"Нырнуть")
			button("up",w-225,h-292,192,72,"Всплыть")
		button("menu",w-185,28,151,64,"Меню")
		var mooring=g.anchorage.nearby()
		if mooring>=0:
			var locked=g.anchorage.SECURITY[mooring]
			button("takeYacht",w-275,h-117,242,80,"Под охраной" if locked else "Завести яхту",WARM if locked else MINT,INK)
		elif g.phone.close_enough() and not s.afloat():button("pickup",w-275,h-117,242,80,"За руль",MINT,INK)
		elif g.shore.near() and s.depth<.4:button("reboard",w-275,h-117,242,80,"На борт" if s.afloat() else "Сесть за руль",MINT,INK)
		return
	if g.on_wheel:
		var left=ceili(g.PERIOD-g.ride_time)
		rect(32,28,351,78,INK)
		label(52,59,"КОЛЕСО ОБОЗРЕНИЯ",17,WARM)
		label(52,88,"До высадки   %d мин %02d с"%[left/60,left%60],20)
		button("camera",w-276,28,244,64,"Из кабины" if g.outside_cam else "Вид снаружи")
		button("leave",w-276,h-103,244,64,"Завершить поездку",INK,WARM)
		return
	radar(false)
	if g.patrol.level>0:
		if g.v<0 and not g.inside:
			button("surrender",size.x*.5-115,108,230,54,"Сдаться • %d E"%mini(g.cash,350*g.patrol.level),INK,WARM)
			if g.patrol.hold>0:
				rect(size.x*.5-151,171,302,52,INK)
				label(size.x*.5-151,206,"Задержание через %d с"%ceili(4.-g.patrol.hold),19,RED,302)
		rect(w*.5-95,28,190,57,INK)
		label(w*.5-95,65,"★".repeat(g.patrol.level)+"  %d с"%ceili(g.patrol.search),21,RED,190)
	buttons["map"]=Rect2(28,24,193,157)
	rect(32,183,184,39,INK,13)
	label(45,209,"+",24,RED)
	rect(69,197,108,10,Color("405064"),5)
	rect(69,197,g.hp*1.08,10,MINT,5)
	label(181,208,g.hp,14)
	rect(234,25,281,69,INK)
	buttons["jobs"]=Rect2(234,25,281,69)
	if g.inside:
		label(251,52,g.HOMES[g.house] if g.house>=0 else "CITY MOTORS",16,WARM)
		label(251,80,"Выход   ·   %d м"%g.pos.distance_to(g.goal()),20)
	elif g.atlas.name!="":
		g.atlas.instructions(self)
		label(251,52,g.atlas.name.left(21),16,MINT)
		label(251,80,("Пирс + море" if g.atlas.crossing else "Путь")+"   ·   %d м"%ceili(g.atlas.route_len),18)
	elif g.pos.y< -771 and g.pos.x<808 and not g.online and not g.mission() and g.tour<0:
		label(251,52,g.ridge.north.title(g.pos),16,WARM)
		label(251,80,"Высота   %d м"%roundi(g.ridge.level(g.pos)),20)
	elif g.tour>=0:
		label(251,52,"ДВА МОСТА   /   +6 900 E",16,WARM)
		label(251,80,"Точка %d/9    ·    %d м"%[g.tour+1,g.pos.distance_to(g.goal())],20)
	elif g.mission():
		label(251,52,g.JOBS[g.job].to_upper()+"   %.0f с"%g.timer,16,WARM)
		label(251,80,"Этап %d/%d   ·   %d м"%[g.stage+1,g.POINTS[g.job].size(),g.pos.distance_to(g.goal())],20)
		rect(234,102,360,44,INK)
		label(247,131,g.TASKS[g.job][g.stage],18)
	else:
		label(251,52,"РЕГАТА" if g.is_boat(g.v) else "ГОРОДСКОЙ ЗАЕЗД",16,WARM)
		label(251,80,"Точка %d/6    ·    %d м"%[g.step[g.mode()]+1,g.pos.distance_to(g.goal())],20)
	var az=g.pos.angle_to_point(g.goal())+PI/2-g.yaw
	if g.pos.y< -771 and g.pos.x<808 and not g.inside and not g.online and not g.mission() and g.tour<0:az=g.pos.angle_to_point(g.ridge.north.PAD)+PI/2-g.yaw
	if g.atlas.name!="" and not g.inside:az=g.pos.angle_to_point(g.atlas.bearing)+PI/2-g.yaw
	var p=Vector2(485,60)
	draw_colored_polygon(PackedVector2Array([p+g.forward(az)*13,p+g.forward(az+2.35)*12,p+g.forward(az-2.35)*12]),WARM)
	if g.phone.eligible():
		var cx=w-114.
		var cy=59.
		buttons["phone"]=Rect2(cx-43,cy-43,86,86)
		draw_circle(Vector2(cx,cy),32,Color("071d2bef"),true,-1.,true)
		ring(Vector2(cx,cy),31.,Color("bde5f247"),1.6)
		rect(cx-11,cy-18,22,36,MINT,5)
		rect(cx-8,cy-15,16,30,Color("123646"),3)
		rect(cx-3,cy-16,6,3,MINT,1)
		rect(cx-4,cy+10,8,2,MINT,1)
		g.phone.marker(self)
	else:
		if g.v in g.CARS:g.controls.car_button(self,"menu",Vector2(w-110,56),29.,Vector2(108,78))
		else:button("menu",w-180,26,146,58,"Меню",INK,ICE,19)
		if g.online:label(w-183,111,"В сети  %d"%(g.peers.size()+1),18,ICE,147)
	var joypos=joystick()
	if g.v in g.CARS:g.controls.car_stick(self,joypos)
	elif g.v>=0 and g.controls.value[4]!=2:g.controls.draw(self,joypos)
	else:
		draw_circle(joypos,92.,Color("09182e87"))
		ring(joypos,92.,Color("f8ffffae"),3)
		ring(joypos,56.,Color("ffffff44"))
		draw_circle(joypos+joy*62,35.,Color("e8ffffc9"))
	if g.inside:
		if g.house>=0:
			g.doors.ui(self)
			if g.house!=g.residence:button("settle",w-235,h-112,202,67,"Сделать домом",MINT,INK,18)
			return
		button("visit",w-211,h-110,179,73,"На улицу")
		if g.display_car()>=0:button("view",w-211,h-204,179,74,"Осмотр",MINT,INK)
		return
	if g.v<0:
		g.atlas.kiosk(self)
		var act=g.park.action()
		if act!="":
			var count=int(g.park.work/1.6)
			var title={"gym":"Стоп   %d / 5"%count if g.park.work>0 else "Подтянуться","rest":"Отель  ·  Отдохнуть","pet":"Зоомаркет"}[act]
			button(act,w/2-142,h-157,284,64,title,MINT,INK)
		if g.depot.beside_helicopter():button("boardHeli",w*.5-157,h-165,314,72,"Вертолёт  ·  Сесть",MINT,INK,22)
		if not g.online and g.flight.approach():button("boardplane",w*.5-157,h-165,314,72,"В космоплан",WARM,INK,23)
		if g.pos.distance_to(g.club.DOOR)<5.:button("pulse",w/2-130,h-157,260,64,"Войти в PULSE",MINT,INK)
		if g.shore.launch_site(g.pos) and not g.shore.near():button("summon",w/2-140,h-184,280,64,g.TITLES[g.blue.chosen]+"  ›",INK,MINT,20)
		if g.blue.on_pier(g.pos):
			button("summon",w/2-132,h-230,264,60,"Сменить судно")
			button("embark",w/2-132,h-159,264,60,"Сесть • "+g.TITLES[g.blue.chosen],MINT,INK)
		if g.pos.distance_to(g.DOCK)<6:button("board",w/2-124,h-160,248,65,"В кабину  ·  5 мин",MINT,INK)
		g.doors.ui(self)
		if g.beach.action>=0:button("stopmove",w-188,103,153,57,"Стоп",INK,MINT)
		if g.park.work>0.:return
		if g.carry:
			button("aim",w-188,h-337,153,57,"Опустить" if g.aiming else "Прицел",MINT if g.aiming else INK,INK if g.aiming else ICE)
		var shop_id=g.nearby(g.DOORS)
		if shop_id>=0:button("store"+str(shop_id),w/2-122,h-157,244,64,g.STORES[shop_id],MINT,INK)
		button("carry",32,231,184,52,"Убрать" if g.carry else g.GEAR[0][g.weapon],INK,MINT,17)
		if g.carry:
			if not g.online:
				var ammo=g.ammo[g.weapon]
				var count="%s    %d  /  %d"%[g.Arsenal.IDS[g.weapon],ammo[0],ammo[1]]
				button("reload",32,290,184,48,"Перезарядка…" if g.reload_time>0. else count,INK,WARM if ammo[0]<=4 else ICE,17)
			var cross=size*.5
			if g.patrol.victim>=0:ring(cross,21,RED,3.)
			if g.target>=0:
				cross=g.cam.unproject_position(g.drones[g.target].position)
				ring(cross,25.,RED,3.)
				for j in 3:
					rect(cross.x-25+j*17,cross.y-38,15,5,RED if j<g.hp_list[g.target] else INK,2)
			draw_circle(cross,3,ICE)
			ring(cross,12.,ICE,1.7)
		if g.shore.near():button("reboard",w*.5-173,h-166,346,64,"Оттолкнуть и сесть",MINT,INK)
		if g.bays.closest>=0:
			button("baycar",w-345,h-100,157,63,"За руль",MINT,INK)
		elif g.phone.close_enough():
			button("pickup",w-345,h-100,157,63,"За руль",MINT,INK)
		elif not g.blue.on_pier(g.pos) and not g.shore.near() and g.park.index(g.pos)<0 and g.park.action()=="" and (g.parked<0 or g.shore.launch_site(g.pos)) and (not g.Cape.local(g.pos) or g.pos.y<13. or g.shore.launch_site(g.pos)):
			var water=g.pos.y>=10 and g.flight.metric(g.pos)>1. and not g.Cape.local(g.pos)
			button("quick",w-345,h-100,157,63,"Вызвать" if g.shore.launch_site(g.pos) else "В лодку" if water else "Вызвать" if g.parked>=0 else "В машину")
		button("jump",w-173,h-100,141,63,"Прыжок")
		if not g.carry:return
		p=Vector2(w-113,h-202)
		buttons["fire"]=Rect2(p-Vector2(71,71),Vector2(142,142))
		draw_circle(p,64.,Color("b74234eb") if fire else INK)
		ring(p,64.,Color("ff967d"),3.)
		ring(p,22.,ICE,3.)
		draw_circle(p,5.,ICE)
		for i in 4:draw_line(p+g.forward(i*PI/2)*15,p+g.forward(i*PI/2)*34,ICE,3,true)
	else:
		if g.v in g.CARS:
			g.controls.car_button(self,"radio",Vector2(w-246,131),29.,Vector2(108,82))
			if not g.online:g.controls.car_button(self,"driverView",Vector2(w-110,144),30.,Vector2(100,82),g.cabin.active)
		else:button("radio",w-357,106,223,56,("Эфир  •  " if g.radio.state==2 else "Радио  •  ")+g.radio.short_name(g.radio.current if g.radio.current>=0 else g.radio.selected),INK,MINT,17)
		var tank=g.tanks[g.v]
		if not g.cabin.active or g.cabin.reversing or tank<15:
			rect(32,231,184,65,INK)
			label(45,257,"Бак    %d%%"%ceili(tank),19,RED if tank<15 else MINT)
			label(45,283,"АЗС    %d м"%g.pos.distance_to(g.STATIONS[g.station()]),16,WARM)
		if g.can_fill() and tank<100.:
			button("fill",w*.5-155,h-187,310,64,"Заправить  ·  %d E"%mini(g.cash,g.fill_cost()),MINT,INK)
		elif tank<=0.:button("recover",w*.5-150,h-187,300,64,"Буксир до АЗС",WARM,INK)
		elif tank<15 and g.pos.distance_to(g.STATIONS[g.station()])<11:label(w*.5-130,h-135,"Остановись на АЗС",20,WARM,260)
		if g.cans>0 and tank<=75:button("can",32,305,184,52,"Канистра ×%d"%g.cans,INK,MINT,17)
		if g.is_boat(g.v):
			label(w*.5-108,h-116,"Курс %03d°"%posmod(roundi(rad_to_deg(g.facing)),360),18,ICE,216)
			button("helm",w-192,182,160,56,"Общий вид" if g.blue.helm else "У руля",INK,MINT)
			if absf(g.speed)<.61:
				button("seat",w-218,h-342,186,58,"Пересесть",MINT,INK)
				if g.v==11 and g.pos.y<=43:button("guest",w-432,h-342,202,58,"Высадить" if g.blue.guest else "+ Пассажир",INK,WARM)
		if g.v in g.CARS:
			g.controls.car_button(self,"exit",Vector2(w-107,h-240),32.,Vector2(128,85))
			if g.controls.value[4]!=2:g.controls.car_button(self,"fire",Vector2(w-107,h-115),45.,Vector2(138,144),fire)
			g.controls.car_button(self,"brake",Vector2(w-(107 if g.controls.value[4]==2 else 259),h-115),45.,Vector2(150,144),brake)
		else:
			button("exit",w-174,h-272,142,58,"Выйти")
			button("fire",w-168,h-201,136,157,"ГАЗ",MINT,INK,26)
			button("brake",w-337,h-148,153,104,"Тормоз / R")
		if not g.cabin.active or g.cabin.reversing:
			rect(w*.5-108,h-103,216,74,INK)
			label(w*.5-108,h-75,"Задний ход" if g.cabin.reversing else g.TITLES[g.v],17,SOFT,216)
			label(w*.5-108,h-43,"%d км/ч"%abs(g.speed*3.6),26,ICE,216)
	if g.hurt>1.75:draw_rect(Rect2(Vector2.ZERO,size),Color("ea503657"),false,24)
	if g.park.index(g.pos)<0 and not g.mission() and g.clock<8 and g.v<0 and g.msg_time<=0:
		rect(w/2-267,h-83,534,51,INK)
		label(w/2-267,h-50,"Слева движение  ·  Справа обзор  ·  Сервисы в телефоне",18,ICE,534)

var handset=false
func _draw():
	if handset:
		buttons.clear()
		g.phone.paint(self)
		return
	if not g:return
	buttons.clear()
	var w=size.x
	var h=size.y
	if g.depot.active or page=="depot":
		g.depot.draw(self)
		if g.depot.active and not g.depot.suspended:g.funnel.draw(self)
		return
	if g.flight.phase:
		g.flight.draw(self)
		return
	if page=="":
		if not g.funnel.trapped and not g.shore.climb.active:play()
		g.funnel.draw(self)
	elif page=="phone":return
	elif page=="pets":g.park.pets.draw(self)
	elif page=="shop":gallery()
	elif page=="radio":g.radio.draw(self)
	else:
		draw_rect(Rect2(Vector2.ZERO,size),Color("031224a0"))
		if page=="map":g.atlas.draw(self)
		elif page=="shortcuts":radar(true)
		else:dialog()
	if g.msg_time>0:
		var y=h-200 if page=="shop" else (h*.5+116 if page=="" else h*.5-345)
		if g.cabin.active and page=="":y=109.
		rect(w*.5-260,y,520,55,INK)
		label(w*.5-260,y+35,g.message,20,MINT,520)
func dialog():
	var x=size.x*.5-375
	var y=size.y*.5-277
	rect(x,y,750,554,Color("0a1d32fb"),28,Color("526b7e"))
	x+=30
	y+=23
	label(x,y+30,"SCM  /  CITY",26,MINT)
	button("",x+550,y-3,140,51,"Закрыть",Color("273a4e"),ICE,18)
	y+=74
	match page:
		"start_yacht":g.anchorage.draw(self,x,y)
		"climate":g.weather.draw(self,x,y)
		"settings":g.controls.menu(self,x,y)
		"credits":g.depot.credits.draw(self,x,y)
		"resume":
			button("",x,y+133,690,74,"Продолжить",MINT,INK)
			button("audio",x,y+234,690,74,"Включить звук" if g.muted else "Выключить звук")
		"fishing":angler_shop(x,y)
		"dive":
			label(x,y+24,"Погружение   /   запас воздуха %d с"%g.blue.sea.limit(),23,MINT)
			label(x,y+74,"У берега мелко. Отойди на 50 м от дороги.",18)
			for i in 3:
				button("dive"+str(i),x,y+100+i*86,690,74,g.blue.sea.NAMES[i]+"    •    +%d E"%g.blue.sea.BONUS[i],Color("23475f"),ICE,23)
			label(x,y+380,"Стрелка укажет цель. Всплывай за воздухом.",18)


		"gesture":
			label(x,y+24,"Жесты и танцы",25)
			label(x,y+65,"Подойди к прохожему на 5 м или выйди на пляжную площадку.",18,SOFT)
			for i in 6:
				button("emote"+str(i),x+(i%3)*232,y+99+100*floori(i/3.),220,86,g.beach.ACTIONS[i],Color("24435b"),MINT if i>=3 else ICE)
			button("beach",x,y+331,690,68,"На пляж • остров",WARM,INK)
		"homes":
			label(x,y+26,"Недвижимость   /   %d E"%g.cash,22,WARM)
			button("return",x+497,y-11,192,50,"Домой",MINT,INK)
			var offset=[0,6,11,16,22][homes_tab]
			button("district",x,y+47,690,51,["Приморский и Лазурный    /    К виллам на Высотах  ›","Высоты   •   01 – 05    /    Следующие виллы  ›","Высоты   •   06 – 10    /    К шале на перевале  ›","Северный перевал    /    К мысу  ›","Западный мыс   /   К побережью  ›"][homes_tab],Color("364152"),WARM,19)
			for i in range(offset,offset+(6 if homes_tab in [0,3,4] else 5)):
				var sy=y+109+(i-offset)*54
				button("house"+str(i),x,sy,690,50,"",Color("19364f"))
				label(x+15,sy+36,g.HOMES[i],20)
				label(x+283,sy+36,"Приморский" if i<2 else ("Лазурный" if i<6 else ("Вилла %02d"%(i-5) if i<16 else "Западный мыс" if i>=22 else "%d м"%g.ridge.north.HEIGHTS[i-16])),17,SOFT)
				var val="Мой дом" if i==g.residence else ("Куплено" if i in g.properties else ("50 000 000 E" if i>=6 and i<16 else "%d E"%g.VALUES[i]))
				label(x+418,sy+36,val,17,MINT if i in g.properties else WARM)
				label(x+572,sy+36,"Маршрут  ›",17)
		"stores":
			label(x,y+24,"Магазины   /   быстрый переход",24)
			for i in 6:
				var sy=y+48+i*65
				button("store"+str(i),x,sy,690,59,"",Color("1a344c"))
				label(x+22,sy+41,g.STORES[i],22,MINT)
				label(x+310,sy+40,["City Motors","Причал 01","Студия Coast","Арсенал","Лавка туриста","Рыболов • пирс 01"][i],18,SOFT)
				label(x+561,sy+40,"%d м   ›"%g.pos.distance_to(g.DOORS[i]),18,ICE,115)
		"guns","gear":
			var t=int(page=="gear")
			label(x,y+22,g.STORES[3+t]+"   /   %d E"%g.cash,24,WARM)
			for i in 3:
				var sy=y+45+i*109
				rect(x,sy,690,96,Color("193046"))
				label(x+17,sy+38,g.GEAR[t][i],22)
				label(x+17,sy+69,g.EFFECT[t][i],17,SOFT)
				var caption=("Купить  " if confirm==i else "")+"%d E"%g.PRICES[t][i]
				if not t and i in g.guns:caption="Выбрано" if i==g.weapon else "Выбрать"
				button("buy"+str(i),x+459,sy+15,216,66,caption,MINT,INK)
			label(x,y+411,"Здоровье  %d    /    Броня  %d    /    Канистры  %d из 3"%[g.hp,g.armor,g.cans],18)
		"menu":
			if g.on_wheel:
				label(x,y+47,"Колесо обозрения • Пауза",26)
				button("",x,y+121,690,68,"Продолжить",MINT,INK)
				button("leave",x,y+210,690,68,"На пирс")
				return
			if g.depot.available and g.v<0 and not g.inside and g.house<0 and not g.shore.swimming and not g.on_wheel and not g.online:
				button("depot",x,y-7,337,66,"Спецтранспорт",Color("295268"),MINT)
			else:label(x,y+27,"Одиночная игра",28)
			button("homes",x+353,y-7,337,66,"Жильё   /   %d из 28"%g.properties.size(),Color("295268"),MINT)
			button("jobs",x,y+100,337,68,"Задания",MINT,INK,23)
			button("climate",x+353,y+100,337,68,"Море и погода",Color("233c54"))
			button("map",x,y+182,337,64,"Карта",Color("233c54"))
			button("stores",x+353,y+182,337,64,"Магазины",Color("233c54"))
			button("help",x,y+262,337,64,"Как играть",Color("233c54"))
			button("settings",x+353,y+262,337,64,"Настройки",Color("295268"),MINT)
			button("backup",x,y+355,337,62,"Перенос прогресса",Color("314d62"))
			label(x+353,y+395,"%02d:%02d   ·   %s"%[int(g.weather.hour),int(g.weather.hour*60)%60,g.weather.NAMES[g.weather.current]],21,MINT,337)
		"backup":
			label(x,y+29,"Перенос прогресса",26)
			label(x,y+71,"Код хранит деньги, транспорт, рекорды и точки заездов.",19,SOFT)
			label(x,y+103,"Скопируй его в заметки до удаления игры.",19,SOFT)
			button("copy",x,y+130,335,66,"Скопировать код",MINT,INK)
			button("paste",x+355,y+130,335,66,"Прочитать из буфера",Color("305169"))
			if not pending.is_empty():
				label(x,y+236,"В копии    %d E     ·     Транспорт    %d из %d"%[pending[0],pending[1].size(),(g.CARS.size()+g.BOATS.size())],20,WARM)
				label(x,y+269,"Текущий профиль заменится. Задание придётся начать заново.",18,ICE)
				button("restore",x,y+291,690,59,"Заменить профиль",Color("9d4146"))
			button("menu",x,y+367,690,58,"Назад",Color("31536a"))
		"jobs":
			label(x,y+20,"Задания",26)
			label(x+365,y+18,"Сбито дронов   %d"%g.kills,19,SOFT)
			for i in 3:
				var yy=y+40+100*i
				rect(x,yy,690,88,Color("19364f"))
				label(x+17,yy+36,g.JOBS[i],23)
				label(x+325,yy+36,"+ %d E"%g.PAY[i],19,WARM)
				var desc=["Доставь посылку через весь город","Сбей четыре отмеченных дрона","Найди три контейнера в море"][i]
				if g.records[i]>0:desc="Пройдено %d   ·   Рекорд %.1f с"%[g.completed[i],g.records[i]]
				if i==g.job:desc=g.TASKS[i][g.stage]
				label(x+17,yy+66,desc,17,SOFT)
				var word="Продолжить" if g.job==i else ("Сменить?" if confirm==i else "Начать")
				button("job"+str(i),x+475,yy+12,199,64,word,MINT if g.job==i else Color("305169"),INK if g.job==i else ICE)
			if g.mission():button("cancel",x,y+351,333,63,"Снять задание",Color("8b383b"))
			button("menu",x+355,y+351,335,63,"Меню",Color("31536a"))
		"help":
			for i in 8:
				label(x,y+25+i*45,["Веди джойстик до края, чтобы бежать. Свайпом меняй обзор.","Нажми на оружие слева, затем зажми кнопку огня.","За сбитый дрон получишь 700 E. Держи дистанцию.","Жёлтые метки ведут по маршруту. За круг получишь 4500 E.","Джойстик вверх — газ, вниз — задний ход. Тормоз справа.","Выбирай товар в магазине. Покупку подтверди вторым тапом.","Подойди к морю. Для высадки вернись к набережной.","Одиночная игра сохраняется на телефоне каждые 3 секунды."][i],18,ICE)
			button("menu",x,y+367,264,58,"Назад",MINT,INK)
			button("orientation",x+279,y+367,411,58,"Экран • авто" if g.free_rotation else "Экран • горизонтально",INK,MINT)

func gallery():
	if g.portrait.editing:
		g.portrait.ui(self)
		return
	var w=size.x
	var h=size.y
	var t=g.gallery_tab
	var k=g.selection
	var wear=t==2
	var item=g.part_id*4+k if wear else g.LISTS[t][k]
	var title=g.GEAR[0][k] if t==3 else g.NAMES[g.part_id][k] if wear else g.TITLES[item]
	var owned=k in g.guns if t==3 else item in g.closet if wear else item in g.own
	var cost=g.PRICES[0][k] if t==3 else g.PRICE[g.part_id][k] if wear else g.COST[item]
	var equipped=g.weapon==k if t==3 else g.outfit[g.part_id]==k if wear else g.v==item
	var word=("Надето" if wear else "Выбрано") if equipped else ("Надеть" if wear else "Выбрать")
	if not owned:word=("Купить за " if confirm==item else "")+"%d E"%cost
	rect(0,0,w,100,Color("081522cd"),0)
	label(36,61,"SCM  /  CITY",23,MINT)
	label(w*.5-200,61,g.STORES[t].to_upper(),23,ICE,400)
	label(w-295,60,"%d E"%g.cash,22,WARM,140)
	button("",w-138,21,111,56,"Закрыть",INK,ICE,17)
	if t==0:g.finish.ui(self,g,item)
	if t==3:
		var mag=g.ammo[k]
		var total=mag[0]+mag[1]
		var count=mini(g.Arsenal.PACK[k],g.Arsenal.LIMIT[k]-total)
		var price=ceili(float(g.Arsenal.PRICE[k]*count)/g.Arsenal.PACK[k])
		rect(w-337,117,302,132,Color("081522ed"),18)
		label(w-318,149,g.Arsenal.CAPTION[k]+"   /   "+g.Arsenal.IDS[k],19,MINT)
		label(w-318,176,"В магазине %d   ·   Запас %d"%[mag[0],mag[1]] if owned else "В комплекте %d патронов"%(g.Arsenal.SIZE[k]+g.Arsenal.PACK[k]),17,ICE)
		if owned and count>0:
			button("pack",w-325,187,278,51,("Купить %d шт.  ·  %d E" if confirm==40+k else "+%d патронов  ·  %d E")%[count,price],WARM if confirm==40+k else MINT,INK,18)
		else:label(w-318,221,"Боезапас полный" if owned else "Пачка %d шт.  ·  %d E"%[count,price],18,WARM)
	if wear:
		button("fitting",w-271,253,233,54,["Поза   /   Стоя","Поза   /   Шаг","Поза   /   Бег"][g.fitting_motion]+"    ›",INK,ICE,18)
		button("detail",w-271,h-217,233,54,"Во весь рост" if g.fit_detail else "Рассмотреть",INK,ICE,18)
		button("portrait",w-271,183,233,59,"Внешность",MINT,INK,20)
		button("hero",w-271,117,233,54,"Герой    "+g.HEROES[g.avatar]+"    ›",INK,MINT,18)
		for i in 4:
			button("slot"+str(i),37,h*.5-152+i*74,206,62,g.CLOTHES[i],MINT if g.part_id==i else INK,INK if g.part_id==i else ICE)
	button("prev",265 if wear else 50,h*.5-34,74,74,"‹",INK,ICE,41)
	button("next",w-124,h*.5-34,74,74,"›",INK,ICE,41)
	rect(0,h-133,w,133,Color("081522f5"),0)
	if wear and g.avatar==8 and g.part_id==0:title=["Куртка «Коралл»","Куртка «Кобальт»","Белая куртка","Куртка «Графит»"][k]
	label(39,h-77,title,30)
	var sub=g.EFFECT[0][k] if t==3 else g.CLOTHES[g.part_id] if wear else ["Городское купе","Внедорожник","Спорткупе","Прогулочная лодка","Скоростной катер","Моторная яхта","","","Гоночный катер","Экспедиционный RIB","","Гидроцикл • 2 места","Круизный катер","Яхта с флайбриджем"][item]+"    /    %d км/ч"%int(g.SPEED[item]*3.6)
	label(40,h-39,sub,18,SOFT)
	if wear:
		for i in 4:
			var p=Vector2(w*.5-108+i*72,h-67)
			buttons["swatch"+str(i)]=Rect2(p-Vector2(32,32),Vector2(64,64))
			draw_circle(p,22.,Color(g.art.FABRICS[g.part_id][i]))
			ring(p,28.,MINT if i==k else SOFT,3. if i==k else 1.)
	else:
		var count=g.LISTS[t].size()
		var start=clampi(k-1,0,count-3)
		for j in 3:
			var i=start+j
			var txt=["P9","R4","M6"][i] if t==3 else g.TITLES[g.LISTS[t][i]]
			button("pick"+str(i),w*.5-228+j*154,h-95,145,59,txt,Color("325570") if k==i else INK,MINT if k==i else ICE,18)
		label(w*.5-85,138,"%d  /  %d"%[k+1,count],20,ICE,170)
	button("choose",w-321,h-101,278,70,word,WARM if not owned else MINT,INK,23)

func angler_shop(x,y):
	var m=g.blue
	var e=g.kit
	label(x,y+23,"РЫБОЛОВ     /     %d E"%g.cash,22,MINT)
	for i in 3:
		button("gear"+str(i),x+i*233,y+45,220,53,["Удочки","Наживка","Дайвинг"][i],MINT if m.shop_tab==i else INK,INK if m.shop_tab==i else ICE)
	for j in (2 if m.shop_tab==2 else 3):
		var i=m.shop_tab*3+j
		var sy=y+114+j*94
		rect(x,sy,690,85,Color("19364f"))
		label(x+17,sy+32,m.ITEMS[i],21)
		var title=("Купить  " if confirm==i else "")+"%d E"%m.COST[i]
		var desc=m.DESC[i]
		if i<3 and e[0]&(1<<i):title="Выбрано" if e[1]==i else "Взять"
		elif i>=6 and e[i]:title="Куплено"
		elif i>=3 and i<6:desc+="   /   %d шт."%e[i]
		label(x+17,sy+65,desc,17,SOFT)
		button("tackle"+str(i),x+475,sy+11,197,64,title,MINT,INK,18)
	label(x,y+431,"Улов %d   /   Погружения с наградой %d"%( [e[8],e[9]] ),18,SOFT)
func fishing():
	var w=size.x
	var h=size.y
	var e=g.kit
	var m=g.blue
	rect(28,26,408,119,INK)
	label(48,64,"НА БОРТУ    /    "+g.TITLES[g.v],20,MINT)
	label(48,98,(m.ITEMS[e[1]] if e[0] else "Нужна удочка")+"    •    %d E"%g.cash,19)
	label(48,126,"Улов %d  /  до глубоководья %d м"%[e[8],ceili(maxf(0,50.-g.pos.y))],17,SOFT)
	button("radio",w-457,26,209,62,"Радио",INK,MINT)
	button("seat",w-234,26,206,62,"За штурвал",MINT,INK)
	if m.phase==0:
		button("dive",w-259,h-188,230,68,"Нырнуть")
		button("fishing",29,h-188,236,68,"Рыболовный")
		button("bait",29,h-103,236,69,["Червь","Креветка","Блесна"][e[2]]+"  ×%d   ›"%e[3+e[2]],INK,WARM)
	if m.phase==3:
		rect(w/2-224,h-131,448,106,INK)
		label(w/2-209,h-100,"Натяжение • отпускай в красной зоне",18)
		rect(w/2-205,h-83,410,14,Color("38475b"),5)
		rect(w/2-205,h-83,410*m.tension,14,RED if m.tension>.72 else WARM,5)
		rect(w/2-205,h-56,410*m.pull,12,MINT,5)
		button("fire",w-259,h-136,230,108,"Крутить",WARM,INK)
		button("releasefish",29,h-103,236,69,"Отпустить")
	else:
		button("cast",w-259,h-103,230,70,["Забросить","Смотать","Подсечь!"][m.phase],WARM if m.phase==2 else MINT,INK)
		if m.phase:
			rect(w*.5-160,h-104,320,71,INK)
			label(w*.5-160,h-60,"Клюёт!  Подсечь" if m.phase==2 else "Ждём поклёвку…",21,WARM if m.phase==2 else ICE,320)
func underwater():
	var d=g.blue.sea
	var w=size.x
	var h=size.y
	var p=size*.5
	var goal=d.goal()
	var dist=goal.distance_to(d.at)
	rect(26,22,384,146,INK)
	label(46,57,d.NAMES[d.quest]+"  •  %d/3"%d.step,21,MINT)
	label(46,89,"Глубина %.1f м   /   Воздух %d с"%[-d.at.y,ceili(d.breath)],19)
	rect(46,102,340*d.breath/d.limit(),9,RED if d.breath<10 else MINT,4)
	label(46,145,"Здоровье %d    /    Судно %d м"%[g.hp,ceili(d.at.length())],18)
	rect(w*.5-156,22,312,71,INK)
	label(w*.5-139,65,("Находка" if d.step<3 and not d.carrying else "К судну")+"  •  %d м  "%ceili(dist)+("↓" if goal.y<d.at.y-1 else ("↑" if goal.y>d.at.y+1 else "")),19,WARM)
	var dir=goal-d.at
	var az=atan2(dir.x,-dir.z)-g.yaw
	var center=Vector2(w*.5+116,58)
	draw_colored_polygon(PackedVector2Array([center+g.forward(az)*17,center+g.forward(az+2.52)*13,center+g.forward(az-2.52)*13]),WARM)
	if d.step<3 and not d.carrying and not g.cam.is_position_behind(d.root.position+goal):
		ring(g.cam.unproject_position(d.root.position+goal),18,WARM,3)
	button("climb",w-235,23,206,66,"На борт",MINT if d.at.length()<6.7 and d.at.y> -1.35 else INK,INK if d.at.length()<6.7 and d.at.y> -1.35 else ICE)
	draw_circle(joystick(),90,INK)
	ring(joystick(),86,SOFT)
	draw_circle(joystick()+joy*60,33,MINT)
	button("up",w-170,h-220,140,83,"Вверх")
	button("down",w-170,h-122,140,83,"Вниз")
	ring(p,14,RED if d.target>=0 else ICE)
	draw_circle(p,3,ICE)
	button("dcam",w-182,104,153,62,"Камера")
	if g.kit[7] and not d.carrying:button("harpoon",w-373,h-151,187,110,"Гарпун",WARM,INK)
	if d.target>=0:
		var f=d.creatures[d.target]
		label(p.x-110,p.y-48,g.blue.FISH[f.kind],20,ICE,220)
	if d.carrying and d.alongside() and not d.transfer:button("deliver",p.x-145,h-119,290,86,"Передать в катер",WARM,INK)
	elif d.step<3 and not d.carrying and dist<2.6:button("collect",p.x-112,h-119,224,86,"Взять ящик" if d.quest==2 else "Поднять",MINT,INK)
	if d.step==3 and d.quest==2:label(p.x-160,139,"Миссия выполнена",23,MINT,320)
	if d.hurt>1.04:draw_rect(Rect2(Vector2.ZERO,size),Color("ef243790"),false,35)

func nightclub():
	var w=size.x
	var h=size.y
	var c=g.club
	if c.blackout>0.:
		draw_rect(Rect2(Vector2.ZERO,size),Color(0,0,0,clampf((3.45-c.blackout)*.76,0,1)))
		if c.blackout<1.8:label(w/2-200,h/2,"Следующее утро",30,ICE,400)
		return
	rect(28,26,312,87,INK)
	label(48,63,"P U L S E    /    "+str(g.cash)+" E",22,MINT)
	label(48,93,"Танцпол" if c.chair<0 else "Столик №%d"%(c.chair+1),17,ICE)
	button("outside",w-209,26,179,64,"Выйти")
	button("audio",w-366,26,142,64,"Звук вкл." if g.muted else "Звук выкл.")
	if c.chair<0:
		draw_circle(joystick(),90,INK)
		ring(joystick(),86,SOFT)
		draw_circle(joystick()+joy*60,33,MINT)
		for j in 3:
			button("move"+str(j),w/2-234+j*158,h-112,147,72,c.MOVES[j],MINT if c.style==j else INK,INK if c.style==j else ICE)
		button("sit",w-249,h-112,219,72,"За столик",Color("963587"))
	else:
		button("sit",w-249,h-112,219,72,"Встать",MINT,INK)
		button("cocktail",w/2-236,h-112,255,72,"Коктейль  •  60 E",Color("963587"))
		button("water",w/2+35,h-112,171,72,"Вода")
