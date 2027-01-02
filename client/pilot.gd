extends RefCounted
# Ground flight is compressed vertically. Docking and the final approach use metres.
var f
var g
var docked=false
var returning=false
var forward_mode=false
var height=0.
var vs=0.
var planar=Vector2.ZERO
var point=Vector2.ZERO
var travel=0.
var opening=1.
var camera=0
var prompt=""
var heading=0.
var plasma=0.
var touchdown=false
var landing=false
var view_angle=0.
var elapsed=0.
var bank=0.
var nose=0.
var blend=0.
var approach_time=0.
var descending=false
var cruise=false
var precision=false
var boom=7.
var shoulder=0.
var sky_axis=0.
var base_light=0.
var base_color=Color.WHITE
var brake_range=0.
var datum=0.
var roll_input=0.
func _init(flight):
	f=flight
	g=f.g
	recorder=preload("res://recorder.gd").new(self)
func begin():
	reset_bay()
	f.ship.bridge.update(2.,false,false)
	docked=false
	returning=false
	touchdown=false
	landing=false
	opening=1.
	f.local=Vector3(0,-2.36,11.23)
	f.angle=0.
	heading=PI/2
	elapsed=0.
	bank=0.
	nose=0.
	blend=0.
	approach_time=0.
	base_light=g.art.sun.light_energy
	base_color=g.art.sun.light_color
	sky_axis=-f.jet.rotation.y
	f.sky.material_override.set_shader_parameter("axis",sky_axis)
	f.sky.material_override.set_shader_parameter("opacity",0.)
	camera=0
	plasma=0.
	f.ship.heat(0.)
func board():
	if f.local.z> -4.98:return
	g.hud.panel("")
	f.ship.suit.hide()
	g.player.hide()
	f.phase=f.RETURN if f.airlock else f.CLIMB
	returning=f.airlock
	docked=false
	landing=false
	point=Vector2(f.jet.position.x,f.jet.position.z)
	if returning:point-=Vector2(f.ORBIT.x,f.ORBIT.z)
	descending=false
	cruise=false
	precision=false
	boom=7.
	shoulder=0.
	heading=-f.jet.rotation.y
	datum=0. if returning else f.jet.position.y-2.42
	roll_input=0.
	f.t=0.
	f.stick=Vector2.ZERO
	f.speed=0.
	g.pitch=.24
	g.yaw=heading
	g.auto_camera=0.
	forward_mode=false
	height=0.
	vs=0.
	planar=Vector2.ZERO
	travel=0.
	camera=2 if sealed else 0
	sealed=true
	prompt="Закрытие трапа"
	g.fx.hit("servo",.47,1.,"Flight")
	f.chart=false
func open_orbit():
	return (f.phase==f.SPACE or returning and not descending) and not docked and not landing and height>=12. and not f.chart
func command(key):
	if aboard:
		inside_action(key)
		return
	if f.lunar.active:
		f.lunar.command(key)
		return
	if key=="stand" and open_orbit():
		stand()
		return
	if key=="orbitflight" and open_orbit():
		f.lunar.start()
		return
	if key=="helm":
		camera=0 if camera==2 else 2
		g.auto_camera=0.
		g.yaw=heading
		g.pitch=.24
		return
	if key=="view":
		camera=(camera+1)%4
		g.auto_camera=0.
		return
	if key=="assist":
		if forward_mode:cruise=not cruise
		else:precision=not precision
	if key=="mode" and height>3.9:
		cruise=false
		precision=false
		forward_mode=not forward_mode
		g.fx.hit("gear",.33,.81,"Flight")
	if key=="walk" and docked and opening>.98:
		f.deck()
		g.hud.panel("")
	if key=="maporbit" and (docked or return_window()):
		f.chart=not f.chart
		g.hud.panel("")
	if f.chart:
		if key.begins_with("pick") or key.begins_with("point"):f.target=int(key.right(1))
		if key=="faster":f.fast=not f.fast
		if key=="land" and f.ready() and returning:
			f.chart=false
			landing=true
			cruise=false
			f.fast=false
			g.hud.panel("")
			f.stick=Vector2.ZERO
func return_window():
	return returning and not descending and not landing and height>=36. and (point.length()>80. or travel>135.)
func walk(dt):
	var in_ship=f.phase==f.BAY
	var actor=f.ship.suit if f.airlock or not in_ship else g.player
	actor.show()
	var d=g.forward(g.yaw)*(-f.stick.y)+g.forward(g.yaw+PI/2)*f.stick.x
	var at=f.local+Vector3(d.x,0,d.y)*dt*(3.25 if in_ship else 4.7)
	var turn=atan2(d.x,-d.y) if d.length()>.12 else g.yaw
	var c=g.cam
	if in_ship:
		walk_bay(dt,actor)
		return
	else:
		if recorder.channel>=0:
			actor.hide()
			recorder.view()
			return
		c.fov=64.
		var tile=at.rotated(Vector3.UP,f.bearing)
		var prev=f.local.rotated(Vector3.UP,f.bearing)
		f.ship.bridge.cycle(dt,elapsed,absf(tile.x-21.54)<3.19 and absf(tile.z)<1.76)
		if absf(tile.x-21.54)<.548 and (absf(tile.z)>.84 or f.ship.bridge.stroke<.77):tile.x=prev.x
		if tile.x<21.5:talk=false
		if tile.x>23.34 and tile.x<30.39:tile.z=maxf(tile.z,-2.77)
		if tile.x>24.94 and tile.x<28.16:tile.z=minf(tile.z,2.4)
		# The observation passage has one open end. Sliding along its wall
		# must not snap the astronaut back onto the runway.
		if tile.x>20.8 and absf(tile.z)>3.72 and f.local.rotated(Vector3.UP,f.bearing).x>20.8:
			tile.z=clampf(tile.z,-3.72,3.72)
		tile.x=clampf(tile.x,-20.8,31.48 if absf(tile.z)<=3.721 else 20.8)
		tile.z=clampf(tile.z,-19.35,20.86)
		at=tile.rotated(Vector3.UP,-f.bearing)
		var rel=f.jet.to_local(f.ORBIT+at)
		if absf(rel.x)<10.7 and rel.z<10.65 and rel.z> -12.9:at=f.local
		actor.position=f.ORBIT+at+Vector3.UP*.05
		g.pose(actor,turn,d.length()*3.,false,dt)
		var focus=actor.position+Vector3.UP*1.35
		var eye=focus-g.ground(g.forward(g.yaw))*3.8+Vector3.UP*clampf(g.pitch*4.,.04,3.)
		if tile.x>20.8:
			var local_eye=f.ship.port.to_local(eye)
			local_eye.x=minf(local_eye.x,32.27)
			local_eye.y=minf(local_eye.y,3.69)
			local_eye.z=clampf(local_eye.z,-4.,4.)
			eye=f.ship.port.to_global(local_eye)
		var probe=f.jet.to_local(eye)
		if absf(probe.x)<10.25 and probe.z<9.5 and probe.z> -12.:
			eye=focus.lerp(eye,.49)+Vector3.UP*.47
		c.position=eye
		c.look_at(focus)
	f.local=at
func ramp_point():
	return f.jet.to_global(Vector3(0,-2.42,11.15))-f.ORBIT
func nav_goal():
	if f.phase==f.SPACE:return Vector2.ZERO
	if f.phase==f.RETURN and descending:return f.FIELD[f.target]
	return f.hangar
func tick(dt):
	elapsed+=dt
	if f.lunar.active:
		f.lunar.tick(dt)
		return
	if not aboard and f.phase!=f.BAY:f.ship.bridge.update(dt,false,true)
	var in_space=f.phase==f.SPACE or returning and not descending
	if f.sky.visible:
		f.angle=fposmod(f.angle+dt*f.RATE*(18. if f.fast else 1.),TAU)
		if f.ready():f.fast=false
		f.sky.material_override.set_shader_parameter("angle",f.angle)
		f.sky.material_override.set_shader_parameter("horizon",0. if f.chart else .46)
		f.sky.material_override.set_shader_parameter("phase_time",elapsed)
	if aboard:
		f.ship.frame(elapsed,0.,0.)
		walk_bay(dt,f.ship.suit)
		return
	if f.phase in [f.BAY,f.DECK]:
		if f.phase==f.DECK:f.ship.bridge.update(dt,false,false)
		opening=move_toward(opening,0. if sealed and f.phase==f.BAY else 1.,dt*.65)
		f.ship.frame(elapsed,0.,opening)
		f.ship.glass.show()
		walk(dt)
		return
	if f.chart:
		f.ship.glass.show()
		g.cam.position=f.ORBIT+Vector3.UP*240.
		g.cam.rotation=Vector3.ZERO
		return
	if docked:
		opening=move_toward(opening,1.,dt*.65)
		f.ship.frame(elapsed,0.,opening)
		f.ship.lift(0.)
		camera_tick(dt)
		return
	opening=move_toward(opening,0.,dt*.63)
	var buttons=g.hud.bindings.values()
	var vertical=float("up" in buttons or Input.is_key_pressed(KEY_E))-float("down" in buttons or Input.is_key_pressed(KEY_Q))
	var braking="stopjet" in buttons or Input.is_key_pressed(KEY_SPACE)
	if braking or f.stick.y>.16:cruise=false
	if braking:vertical=0.
	var orbit=f.phase==f.SPACE
	var entering=returning and not descending
	var landing_ground=returning and descending
	var goal=nav_goal()
	var delta=goal-point
	var range_m=delta.length()
	var safe=range_m<8.3 and planar.length()<3.2 and not forward_mode
	var ceiling=115. if in_space else 1060.
	var power=minf(13. if in_space else 95.,2.8+height*.48)
	if forward_mode:power*=1.56
	if f.phase==f.CLIMB:
		power=lerpf(power,minf(20.,power),smoothstep(733.,917.,height))
	if precision:power=minf(power,2.4)
	if opening>.001:vertical=0.
	# Dampen the last few metres of descent. Altitude remains under pilot control.
	if vertical<0. and height<18.:power=minf(power,1.28+height*.56)
	var can_land=(orbit or landing_ground) and safe
	var floor_m=0. if can_land or (not orbit and not landing_ground and range_m<9. and not forward_mode) else 5.
	if in_space and outside_deck(point):floor_m=35.
	if entering and landing:floor_m=4.
	if entering and not landing and travel>80.:floor_m=maxf(7.,floor_m)
	if not in_space and range_m>29.:
		var altitude_limit=4. if f.metric(point)<.97 and absf(point.y-370)<18 else (14. if point.y>45 else 113.)
		if (landing_ground and f.target<2 or f.phase==f.CLIMB and datum<1.) and absf(delta.x)<16 and range_m<59:altitude_limit=5.
		if point.y< -766. and point.x<906.:
			altitude_limit=maxf(altitude_limit,g.ridge.level(point)-datum+21.)
			if datum>200. and range_m<37.:altitude_limit=5.
		floor_m=maxf(floor_m,altitude_limit)
	vs=lerpf(vs,vertical*power,1.-exp(-dt*5.))
	height=clampf(height+vs*dt,floor_m,ceiling)
	if height<=floor_m or height>=ceiling:vs=0.
	var command=Vector2.ZERO
	roll_input=lerpf(roll_input,f.stick.x,1.-exp(-dt*5.8))
	if height>1.8 and opening<=.001:
		if forward_mode:
			heading+=dt*roll_input*(.88 if not in_space else .61)
			var thrust=clampf((1. if cruise else -f.stick.y)+float(g.hud.fire)-float(g.hud.brake),-.31,1.)
			command=g.forward(heading)*thrust*((32. if returning else 48.) if in_space else (62. if landing_ground else 123.))
		else:
			command=(g.forward(heading)*(-f.stick.y)+g.forward(heading+PI*.5)*f.stick.x)*(2.15 if precision else (6.6 if range_m<23. else 14.))
	if braking:command=Vector2.ZERO
	planar=planar.lerp(command,1.-exp(-dt*(9.6 if braking else (2.25 if forward_mode else 5.2))))
	var next=point+planar*dt
	var blocked=false
	if in_space and height<35. and outside_deck(next) and not (entering and landing):blocked=true
	if not in_space and next.y<45.:
		var near_field=absf((goal-next).x)<16 and (goal-next).length()<56
		if height<113. and not near_field:blocked=true
		if next.y< -766. and next.x<904. and not near_field:
			if height+datum<g.ridge.level(next)+20.:blocked=true
	if not in_space and height<14. and f.metric(next)<1. and absf(next.y-370.)>18.:blocked=true
	if blocked:planar=Vector2.ZERO
	else:point=next
	f.speed=planar.length()
	brake_range=f.speed/(2.25 if forward_mode else 5.2)
	f.altitude=height
	travel+=f.speed*dt
	if f.phase==f.CLIMB:
		prompt="Закрытие трапа" if opening>0 else ("Держи «Вверх» для взлёта" if height<4. else "Включи горизонтальный полёт")
		if forward_mode:prompt="Вверх + ход • набери 900 м и 101 км/ч"
		if height>=900. and forward_mode and f.speed>28.:
			# Define the deck in front of this exact world pose. Only the coordinate
			# origin changes: velocity, attitude, player inputs and camera stay live.
			f.bearing=heading
			var lead=g.forward(heading)*694.
			f.ORBIT=Vector3(point.x+lead.x,datum+height-46.,point.y+lead.y)
			point=-lead
			height=46.
			datum=0.
			f.space(true)
			in_space=true
			approach_time=0.
			port_visibility()
			prompt="Станция впереди  •  отпусти «Вверх»"
	elif entering:
		prompt="Подними корабль на 36 м и лети вперёд"
		if return_window():
			prompt="Выбери место спуска на карте Земли"
		if landing:
			prompt="Снижайтесь до 10 м для входа в атмосферу"
			if height<=10.:blend=minf(1.,blend+dt*.84)
			else:blend=maxf(0.,blend-dt)
			if blend>=1.:
				# The Earth map chooses a local descent corridor. Rotate the moving
				# reference frame with it, including sky, view and horizontal drift.
				blend=0.
				descending=true
				in_space=false
				f.body.station.hide()
				f.ship.port.hide()
				datum=g.ridge.north.APRON if f.target==3 else 0.
				height=900.
				var turn=(PI*.5 if f.target==2 else 0.)-heading
				heading+=turn
				g.yaw+=turn
				sky_axis+=turn
				planar=planar.rotated(turn)
				point=goal_for_return()-g.forward(heading)*602.
				forward_mode=true
				precision=false
	else:
		if landing_ground:plasma=smoothstep(145.,465.,height)*(1.-smoothstep(695.,907.,height))*(.61+.39*clampf((f.speed+absf(vs))/56.,0.,1.))
		prompt="Подойди к метке и включи зависание" if forward_mode else ("Держи «Вниз» до касания" if safe else "Джойстиком совмести корабль с площадкой")
		if orbit:
			approach_time+=dt
			port_visibility()
			if forward_mode:prompt="Тормози и включи зависание" if range_m<70. else "Станция • держи ромб по центру"
		if height<=.03 and can_land:
			g.fx.hit("rubber",.66,.81,"Flight")
			g.fx.hit("servo",.44,1.,"Flight")
			planar=Vector2.ZERO
			vs=0.
			if orbit:
				docked=true
				f.t=0.
				g.hud.panel("")
			else:
				touchdown=true
				sealed=false
				f.t=0.
				f.phase=f.BAY
				f.airlock=false
				f.local=Vector3(0,-.945,-3.78)
				g.yaw=PI
				g.pitch=.12
				opening=0.
				f.jet.position=Vector3(point.x,datum+2.42,point.y)
				f.jet.rotation=Vector3(0,-heading,0)
				f.ship.ground()
				f.ship.frame(elapsed,0.,opening)
				f.ship.heat(0.)
				g.hud.panel("")
				return
	if blocked:prompt="Набери высоту для прохода над рельефом"
	if not in_space:atmosphere()
	elif f.phase==f.SPACE:g.cam.far=850.
	elif entering:
		g.cam.far=850.
		# Fade only the port when it is behind the re-entry corridor.
		if landing:
			var visibility=maxf(.002,smoothstep(10.,31.,height))
			f.ship.port.scale=Vector3.ONE*visibility
			f.body.station.scale=Vector3.ONE*visibility
	f.sky.material_override.set_shader_parameter("heat",plasma*.41)
	f.ship.heat(plasma)
	f.jet.position=Vector3(point.x,height+2.42,point.y)+(f.ORBIT if in_space else Vector3.UP*datum)
	if f.sky.visible:f.sky.position=f.jet.position
	var tilt=clampf(vs*.005,-.43,.88) if forward_mode else 0.
	var flying=smoothstep(.04,4.,height)
	var target_bank=-roll_input*(.47 if forward_mode else .085)*flying
	bank=lerpf(bank,target_bank,1.-exp(-dt*5.6))*flying
	nose=lerpf(nose,tilt if forward_mode else f.stick.y*.074,1.-exp(-dt*5.))*flying
	f.jet.rotation=Vector3(nose,-heading,bank)
	var thrust=clampf(f.speed/65.+absf(vs)*.003,.075,1.) if forward_mode else .0
	f.ship.frame(elapsed,thrust,opening)
	var lift=(.39+maxf(0.,vertical)*.52) if height>.08 and not forward_mode else 0.
	f.ship.actuate(dt,height,bank,nose,lift,f.stick.x)
	camera_tick(dt)
func outside_deck(p):
	var tile=p.rotated(-f.bearing)
	return tile.y< -8. or absf(tile.x)>16.
func port_visibility():
	var scale_factor=maxf(.002,smoothstep(.0,1.75,approach_time))
	f.ship.port.scale=Vector3.ONE*scale_factor
	f.body.station.scale=Vector3.ONE*scale_factor
func atmosphere():
	var air=1.-smoothstep(410.,900.,height)
	var high=smoothstep(192.,371.,height)
	var layer=smoothstep(275.,444.,height)*(1.-smoothstep(465.,694.,height))
	f.sky.visible=high>0.
	g.cam.cull_mask=f.SPACE_LAYER if height>593. else f.surface_mask
	var mat=f.sky.material_override
	mat.set_shader_parameter("opacity",high)
	mat.set_shader_parameter("transit",air)
	mat.set_shader_parameter("axis",sky_axis)
	mat.set_shader_parameter("overcast",layer)
	mat.set_shader_parameter("path",point*.001)
	mat.set_shader_parameter("phase_time",elapsed)
	mat.set_shader_parameter("horizon",.46)
	g.art.sun.light_energy=lerpf(1.1,base_light,air)
	g.art.sun.light_color=Color("f6f7ff").lerp(base_color,air)
	g.cam.far=lerpf(1900.,339.,smoothstep(365.,582.,height))+511.*smoothstep(621.,900.,height)
	g.art.env.fog_density=.00185*air+.0058*layer
func goal_for_return():
	return f.FIELD[f.target]
func camera_tick(dt):
	var c=g.cam
	c.fov=64.
	g.auto_camera-=dt
	if g.auto_camera<=0:g.yaw=lerp_angle(g.yaw,heading,1.-exp(-dt*6.))
	var yaw=g.yaw+(.91 if camera==1 else 0.)
	var rel=Vector3(-sin(yaw),0,cos(yaw))
	var look=f.jet.position
	f.ship.glass.visible=camera!=2
	if camera==3:
		c.position=look+Vector3.UP*minf(125.,38.+height*.7)
		c.look_at(look,-rel)
	elif camera==2:
		flightdeck(dt)
	else:
		var h=clampf(g.pitch*29.,3.,25.)
		if not forward_mode and height>4. and (f.phase==f.SPACE or returning):h=maxf(19.,h)
		var trail=clampf(f.speed*.051,0.,5.)
		boom=lerpf(boom,h,1.-exp(-dt*3.4))
		var free_side=0.
		if camera==0 and forward_mode:
			if f.phase==f.CLIMB:free_side=smoothstep(385.,771.,height)
			if f.phase==f.SPACE:free_side=smoothstep(17.,110.,point.length())
			if returning and descending:free_side=smoothstep(42.,192.,height)*(1.-smoothstep(600.,900.,height))
		shoulder=lerpf(shoulder,free_side,1.-exp(-dt*2.7))
		var offset=Vector3.UP.cross(rel)*shoulder*15.
		c.position=look+rel*(29.+trail)+Vector3.UP*boom+offset
		c.look_at(look+offset*.47+Vector3.UP*(2. if docked else lerpf(-minf(6.,height*.15),4.,shoulder)))
func hud(h):
	var w=h.size.x
	var y=h.size.y
	if aboard or f.phase==f.BAY:
		bay_hud(h)
		return
	if f.phase==f.DECK:
		station_hud(h)
		return
	if f.lunar.active:
		f.lunar.hud(h)
		return
	if camera==2:console(h,f.speed,height,vs)
	h.button("helm",w-477,24,144,62,"Снаружи" if camera==2 else "Кабина",h.INK,h.MINT)
	if open_orbit():
		h.button("orbitflight",22,226,220,62,"Орбита • Луна",h.WARM,h.INK,20)
		h.button("stand",22,301,220,62,"Встать",h.INK,h.ICE,20)
	if not docked:instruments(h)
	h.button("view",w-317,24,141,62,"Камера")
	if docked:
		h.rect(22,22,360,70,h.INK)
		h.label(40,66,"Станция   /   408 км",24,h.MINT)
		if opening>=.98:h.button("walk",25,y-99,242,73,"На палубу",h.MINT,h.INK)
		h.button("maporbit",w-312,y-99,288,73,"Карта Земли")
		return
	h.rect(22,20,367,110,h.INK)
	h.label(39,59,"МЕРИДИАН   /   "+("Тяга" if forward_mode else "Зависание"),21,h.MINT)
	var gauge=("Порт +%d м"%height) if f.phase==f.SPACE or returning and not descending else ("%d м"%height)
	h.label(39,102,"%s  ·  %d км/ч  ·  %+.1f м/с"%[gauge,f.speed*3.6,vs],18)
	h.rect(w*.5-241,142,482,46,h.INK)
	h.label(w*.5-238,172,prompt,17,h.WARM,476)
	if f.phase==f.SPACE or returning and descending:
		var delta=nav_goal()-point
		var p=Vector2(w*.5,y-215 if camera==2 else y-135)
		h.draw_circle(p,83,h.INK)
		h.ring(p,61.,h.SOFT)
		h.ring(p,18.,h.MINT)
		h.draw_line(p-Vector2(9,0),p+Vector2(9,0),h.ICE,2)
		h.draw_line(p-Vector2(0,9),p+Vector2(0,9),h.ICE,2)
		h.draw_circle(p+delta.rotated(-heading).limit_length(28)*2.18,7,h.WARM)
		h.label(p.x-136,p.y+102,"Цель   %.1f м"%delta.length(),18,h.ICE,272)
		var drift=planar.rotated(-heading).limit_length(28)
		h.draw_line(p,p+drift*2.18,h.MINT,2.5)
		if delta.length()<8.3 and not forward_mode and planar.length()<3.2 and height<25.:h.ring(p,22,h.MINT,3.)
	stick(h)
	h.button("up",w-162,y-192,137,156,"Вверх",h.MINT,h.INK,22)
	h.button("down",w-312,y-192,136,156,"Вниз")
	if return_window():h.button("maporbit",w-312,y-434,287,64,"Карта Земли",h.WARM,h.INK)
	h.button("stopjet",w-312,y-354,136,64,"Тормоз",Color("903d37e3"),h.ICE)
	var assist=("Снять ход" if cruise else "Дать ход") if forward_mode else ("Обычно" if precision else "Точно")
	h.button("assist",w-162,y-354,137,64,assist,h.MINT if cruise or precision else h.INK,h.INK if cruise or precision else h.ICE,19)
	if height>=4.:h.button("mode",w-312,y-276,287,68,"Зависание" if forward_mode else "Полёт вперёд",h.INK,h.WARM)
func stick(h):
	h.draw_circle(h.joystick(),90,h.INK)
	h.ring(h.joystick(),86,h.SOFT)
	h.draw_circle(h.joystick()+f.stick*62,33,h.MINT)

func instruments(h):
	var w=h.size.x
	var y=h.size.y
	var center=h.size*.5
	var ink=Color("0b1928df")
	var cyan=Color("77ebff")
	if (f.phase==f.SPACE or returning and descending) and point.distance_to(nav_goal())>14.:
		var aim=f.ORBIT if f.phase==f.SPACE else Vector3(nav_goal().x,datum,nav_goal().y)
		var pin=g.cam.unproject_position(aim)
		var rel=pin-center
		if g.cam.is_position_behind(aim):rel=Vector2(signf(-rel.x)*w,y)
		rel/=maxf(1.,maxf(absf(rel.x)/(.43*w),absf(rel.y)/(.31*y)))
		pin=center+rel
		var diamond=PackedVector2Array()
		for i in 5:diamond.append(pin+Vector2.UP.rotated(i*PI*.5)*16.)
		h.draw_polyline(diamond,ink,7.,true)
		h.draw_polyline(diamond,h.WARM,3.,true)
		if rel.length()>w*.39 or absf(rel.y)>y*.29:
			var dir=rel.normalized()
			h.draw_line(pin+dir*16,pin+dir*31,h.WARM,4.)
	if camera==2:
		var dir=Vector2.RIGHT.rotated(-bank)
		var offset=dir.orthogonal()
		for j in range(-2,3):
			var p=center+offset*(j*36.+nose*180.)
			for s in [-1,1]:
				h.draw_line(p+dir*s*21.,p+dir*s*(112. if j==0 else 57.),cyan,2.)
				if j==0:h.draw_line(p+dir*s*112.,p+dir*s*112.-offset*8.,cyan,2.)
		h.ring(center,9,h.MINT,2)
		for s in [-1,1]:h.draw_line(center+Vector2(s*9,0),center+Vector2(s*33,0),h.MINT,2.)
		h.rect(w*.5-89,78,178,41,ink)
		h.label(w*.5-89,105,"Курс   %03d°"%posmod(roundi(rad_to_deg(heading)),360),18,cyan,178)
	var gear="Выпущены" if f.ship.leg>.995 else ("Убраны" if f.ship.leg<.005 else "В движении")
	h.rect(22,139,220,74,ink)
	h.label(34,166,"Шасси   "+gear,16,cyan)
	var heat_level=roundi(plasma*100.)
	h.label(34,195,"Нагрев   "+str(heat_level)+" %" if returning else "Тяга   %d %%"%roundi(maxf(f.ship.thrust,f.ship.hover)*100.),16,h.WARM if heat_level>68 else h.ICE)
	if f.phase==f.SPACE or returning and descending:
		var gap=point.distance_to(nav_goal())
		if gap<100.:
			var good=gap<8.3 and planar.length()<3.2 and not forward_mode
			var state="Можно снижаться" if good else ("Погаси скорость" if gap<=brake_range+8.3 else "До цели  %.0f м"%gap)
			h.rect(w*.5-118,y-(346 if camera==2 else 270),236,36,ink)
			h.label(w*.5-118,y-(322 if camera==2 else 246),state,17,h.MINT if good else h.WARM,236)

var sealed=false
var aboard=false
var recorder
var talk=false
var cabin_camera=0
func reset_bay():
	sealed=false
	aboard=false
	talk=false
	recorder.close()
	g.cam.fov=64.
	f.ship.suit.rotation=Vector3.ZERO
func inside_action(key):
	if recorder.command(key):return true
	if key=="intercom":
		talk=not talk
		return true
	if key=="hatch" and f.local.z<7.6 and (not aboard or f.lunar.active and f.lunar.landed):
		sealed=not sealed
		g.fx.hit("servo",.57,1.,"Flight")
		return true
	if key=="launch" and aboard and f.local.z< -4.98:
		aboard=false
		f.ship.suit.hide()
		camera=cabin_camera
		g.hud.panel("")
		f.stick=Vector2.ZERO
		g.yaw=heading
		g.pitch=.24
		g.auto_camera=0.
		sealed=true
		return true
	if key=="backout" and aboard and f.lunar.active and f.lunar.landed and f.local.z>=9.8:
		f.lunar.eva()
		return true
	return false
func stand(on_ground=false):
	aboard=true
	cabin_camera=camera
	f.local=Vector3(0,-.945,-5.64)
	g.yaw=PI
	g.pitch=.11
	sealed=not on_ground
	f.stick=Vector2.ZERO
	g.hud.panel("")
	planar=Vector2.ZERO
	cruise=false
	vs=0.
func flightdeck(dt):
	var c=g.cam
	f.ship.glass.visible=false
	c.fov=79.
	var yaw=clampf(wrapf(g.yaw-heading,-PI,PI),-1.08,1.08) if g.auto_camera>0. else 0.
	var tilt=clampf(g.pitch-.19,-.55,.65) if g.auto_camera>0. else .196
	var gaze=g.ground(g.forward(yaw))*cos(tilt)-Vector3.UP*sin(tilt)
	c.position=f.jet.to_global(f.ship.bridge.EYE)
	c.look_at(c.position+f.jet.basis*gaze,f.jet.basis.y)
func walk_bay(dt,actor):
	var d=g.forward(g.yaw)*(-f.stick.y)+g.forward(g.yaw+PI/2)*f.stick.x
	var at=f.local+Vector3(d.x,0,d.y)*dt*3.25
	var turn=atan2(d.x,-d.y) if d.length()>.12 else g.yaw
	var c=g.cam
	if recorder.channel>=0:
		actor.hide()
		recorder.view()
		return
	f.ship.bridge.update(dt,at.z< -2.41,aboard)
	var width=lerpf(.177,.813,smoothstep(-5.32,-4.18,at.z))
	at.x=clampf(at.x,-width,width)
	at.z=clampf(at.z,-6.02 if f.ship.bridge.opening>.8 else -4.49,11.45 if opening>.98 else 7.59)
	at.y=-.945-clampf((at.z-8.02)*.71,0.,1.43)
	f.local=at
	var v=g.ground(g.forward(g.yaw))
	var first=at.z< -2.74 or aboard
	actor.visible=not first
	f.ship.glass.visible=not first
	if first:
		c.position=f.jet.to_global(at+Vector3.UP*1.592)
		c.look_at(c.position+f.jet.basis*(v*cos(g.pitch)-Vector3.UP*sin(g.pitch)),f.jet.basis.y)
		c.fov=79.
		return
	c.fov=64.
	actor.position=f.jet.to_global(at)
	g.pose(actor,turn-f.jet.rotation.y,d.length()*2.2,false,dt)
	var focus=at+Vector3.UP*1.32
	var eye=focus-v*lerpf(1.54,3.54,smoothstep(8.,10.4,at.z))+Vector3.UP*.43
	eye.x=clampf(eye.x,-1.05,1.05)
	eye.z=clampf(eye.z,-4.32,15.4)
	eye.y=clampf(eye.y,-.32 if eye.z>8 else .35,1.04)
	c.position=f.jet.to_global(eye+g.ground(g.forward(g.yaw+PI/2))*.095)
	c.look_at(f.jet.to_global(focus+v*1.07-Vector3.UP*g.pitch))
func bay_hud(h):
	if recorder.channel>=0:
		recorder.hud(h)
		return
	var w=h.size.x
	var y=h.size.y
	stick(h)
	h.rect(22,22,392,70,h.INK)
	var place="Кабина" if f.local.z< -4.6 else "Грузовой отсек"
	h.label(43,66,"МЕРИДИАН   /   "+place,21,h.MINT)
	var landed=aboard and f.lunar.active and f.lunar.landed
	if f.local.z<7.6 and (not aboard or landed) and not touchdown:
		h.button("hatch",w-408,24,226,62,"Открыть трап" if sealed else "Закрыть трап",h.INK,h.ICE,19)
	if f.local.z< -4.98 and not touchdown:
		h.button("launch",w-307,y-103,282,76,"За штурвал",h.WARM,h.INK)
	elif f.local.z>=9.8:
		h.button("backout",w-307,y-103,282,76,("Выйти • "+f.lunar.names[f.lunar.body]) if landed else "Выйти",h.MINT,h.INK)
	elif aboard and f.local.z> -3.4:
		h.button("feeds",w-289,y-103,264,76,"Камеры • Альбом",h.MINT,h.INK)
	var hint="К креслу  ·  %.1f м"%maxf(0.,f.local.z+5.25)
	if aboard and f.local.z< -3.4:hint="Бортовые камеры в грузовом отсеке"
	if (landed or touchdown or f.airlock) and not sealed:hint="По трапу к выходу" if opening>.98 else "Открывается трап…"
	elif not aboard and sealed and opening>0.:hint="Закрытие трапа"
	elif aboard and not landed and f.local.z>=-3.4:hint="Курс удерживается  ·  Кабина в носу"
	if f.local.z< -4.98 and not touchdown:hint="Осмотритесь движением пальца"
	h.rect(w*.5-208,y-92,416,58,h.INK)
	h.label(w*.5-208,y-55,hint,18,h.ICE,416)
func station_hud(h):
	var w=h.size.x
	var y=h.size.y
	if recorder.channel>=0:
		recorder.hud(h)
		return
	stick(h)
	var tile=f.local.rotated(Vector3.UP,f.bearing)
	var inside=tile.x>21.55
	var gate=Vector3(21.54,0,0).rotated(Vector3.UP,-f.bearing)
	var dist=f.local.distance_to(ramp_point())
	h.rect(22,22,436,70,h.INK)
	h.label(43,66,"SAT ONE   /   "+("Жилой модуль" if inside else "Орбитальный порт"),21,h.MINT)
	if not inside:
		var pin=g.cam.unproject_position(f.ORBIT+gate+Vector3.UP*2.85)
		if not g.cam.is_position_behind(f.ORBIT+gate):
			h.rect(pin.x-104,pin.y-39,208,42,h.INK)
			h.label(pin.x-104,pin.y-10,"ШЛЮЗ    %d м"%f.local.distance_to(gate),18,h.MINT,208)
		h.rect(w*.5-201,y-85,402,53,h.INK)
		h.label(w*.5-201,y-51,"Шлюз у голубых полос   ·   %d м"%f.local.distance_to(gate),18,h.ICE,402)
		if dist<3.6:h.button("reenter",w-298,y-105,272,74,"На трап",h.MINT,h.INK)
		else:h.label(w-275,y-56,"До трапа  %d м"%dist,22)
	else:
		h.button("feeds",w-310,y-101,286,71,"Камеры корабля")
		h.button("intercom",w-310,y-189,286,71,"Закрыть связь" if talk else "Экипаж",h.MINT,h.INK)
		if talk:
			h.rect(w*.5-242,119,484,121,h.INK)
			h.label(w*.5-218,155,"Лера    /    Бортинженер",20,h.MINT)
			h.label(w*.5-218,190,"Чтобы выйти к Луне, вернись за штурвал.",18)
			h.label(w*.5-218,218,"Подними корабль на 12 м и выбери «Орбита».",18)
func console(h,speed,alt,climb):
	var w=h.size.x
	var y=h.size.y
	var x=w/2.
	h.rect(x-229,y-108,458,90,Color("07141cf0"),11,Color("356476"))
	var data=[["СКОРОСТЬ","%.0f"%speed],["ВЫСОТА","%.1f"%alt],["ВЕРТИКАЛЬ","%+.1f"%climb]]
	for i in 3:
		var xx=x-222+i*148.
		h.label(xx,y-79,data[i][0],14,h.SOFT,148)
		h.label(xx,y-43,data[i][1]+" "+("м" if i==1 else "м/с"),21,h.MINT if i==0 else h.ICE,148)
		if i<2:h.draw_line(Vector2(xx+147,y-96),Vector2(xx+147,y-38),Color("395877"),1.)
	for j in 35:
		h.draw_rect(Rect2(x-219+12.56*j,y-31,9.3,4.),h.MINT if j<maxf(f.ship.thrust,f.ship.hover)*35 else Color("27394b"))

