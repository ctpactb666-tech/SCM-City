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
func _init(flight):
	f=flight
	g=f.g
func begin():
	docked=false
	returning=false
	touchdown=false
	landing=false
	opening=1.
	f.local=Vector3(0,-2.36,11.23)
	f.angle=0.
	heading=PI/2
	elapsed=0.
	camera=0
	plasma=0.
	f.ship.heat(0.)
func board():
	if f.local.z> -2.86:return
	g.hud.panel("")
	f.ship.suit.hide()
	g.player.hide()
	f.phase=f.RETURN if f.airlock else f.CLIMB
	returning=f.airlock
	docked=false
	landing=false
	point=Vector2(f.jet.position.x,f.jet.position.z)
	heading=-f.jet.rotation.y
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
	opening=1.
	camera=0
	prompt="Закрытие трапа"
	f.chart=false
func command(key):
	if key=="view":
		camera=(camera+1)%3
		g.auto_camera=0.
		return
	if key=="mode" and height>3.9:
		forward_mode=not forward_mode
	if key=="walk" and docked and opening>.98:
		f.deck()
		g.hud.panel("")
	if key=="maporbit" and (docked or (returning and f.sky.visible)):
		f.chart=not f.chart
		g.hud.panel("")
	if f.chart:
		if key.begins_with("pick") or key.begins_with("point"):f.target=int(key.right(1))
		if key=="faster":f.fast=not f.fast
		if key=="land" and f.ready() and returning:
			f.chart=false
			landing=true
			f.fast=false
			g.hud.panel("")
			f.stick=Vector2.ZERO
func walk(dt):
	var in_ship=f.phase==f.BAY
	var actor=f.ship.suit if f.airlock or not in_ship else g.player
	actor.show()
	var d=g.forward(g.yaw)*(-f.stick.y)+g.forward(g.yaw+PI/2)*f.stick.x
	var at=f.local+Vector3(d.x,0,d.y)*dt*(3.25 if in_ship else 4.7)
	var turn=atan2(d.x,-d.y) if d.length()>.12 else g.yaw
	var c=g.cam
	if in_ship:
		at.x=clampf(at.x,-.82,.82)
		at.z=clampf(at.z,-3.94,11.45)
		# The bottom edge of the hinged ramp follows the same transform as the feet.
		at.y=-.945-clampf((at.z-8.02)*.71,0.,1.43)
		actor.position=f.jet.to_global(at)
		g.pose(actor,turn-f.jet.rotation.y,d.length()*2.2,false,dt)
		var focus=at+Vector3.UP*1.32
		var v=g.ground(g.forward(g.yaw))
		var eye=focus-v*lerpf(1.54,3.54,smoothstep(8.,10.4,at.z))+Vector3.UP*.43
		eye.x=clampf(eye.x,-1.05,1.05)
		eye.z=clampf(eye.z,-4.32,15.4)
		eye.y=clampf(eye.y,-.32 if eye.z>8 else .35,1.04)
		c.position=f.jet.to_global(eye+g.ground(g.forward(g.yaw+PI/2))*.095)
		c.look_at(f.jet.to_global(focus+v*1.07-Vector3.UP*g.pitch))
	else:
		at.x=clampf(at.x,-20.8,20.8)
		at.z=clampf(at.z,-19.35,20.86)
		var rel=f.jet.to_local(f.ORBIT+at)
		if absf(rel.x)<10.7 and rel.z<10.65 and rel.z> -12.9:at=f.local
		actor.position=f.ORBIT+at+Vector3.UP*.05
		g.pose(actor,turn,d.length()*3.,false,dt)
		var focus=actor.position+Vector3.UP*1.35
		var eye=focus-g.ground(g.forward(g.yaw))*3.8+Vector3.UP*clampf(g.pitch*4.,.04,3.)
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
	if f.phase==f.RETURN and not f.sky.visible:return f.FIELD[f.target]
	return f.PAD
func tick(dt):
	elapsed+=dt
	var in_space=f.phase==f.SPACE or returning and f.sky.visible
	if f.sky.visible:
		f.angle=fposmod(f.angle+dt*f.RATE*(18. if f.fast else 1.),TAU)
		if f.ready():f.fast=false
		f.sky.material_override.set_shader_parameter("angle",f.angle)
		f.sky.material_override.set_shader_parameter("horizon",0. if f.chart else .46)
		f.sky.material_override.set_shader_parameter("look",Vector2(sin(g.yaw)*.13,clampf(g.pitch-.2,-.36,.36)*.38))
	if f.phase in [f.BAY,f.DECK]:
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
	var orbit=f.phase==f.SPACE
	var entering=returning and f.sky.visible
	var landing_ground=returning and not f.sky.visible
	var goal=nav_goal()
	var delta=goal-point
	var range_m=delta.length()
	var safe=range_m<8.3 and planar.length()<3.2 and not forward_mode
	var ceiling=115. if in_space else 1060.
	var power=minf(13. if in_space else 95.,2.8+height*.48)
	if forward_mode:power*=1.56
	if opening>.001:vertical=0.
	var can_land=(orbit or landing_ground) and safe
	var floor_m=0. if can_land or (not orbit and not landing_ground and range_m<9. and not forward_mode) else 5.
	if orbit and (point.y< -8 or absf(point.x)>16.):floor_m=35.
	if entering and landing:floor_m=4.
	if entering and not landing and travel>80.:floor_m=7.
	if not in_space and range_m>29.:
		var altitude_limit=4. if f.metric(point)<.97 and absf(point.y-370)<18 else (14. if point.y>45 else 113.)
		if landing_ground and f.target<2 and absf(delta.x)<16 and range_m<59:altitude_limit=5.
		floor_m=maxf(floor_m,altitude_limit)
	vs=lerpf(vs,vertical*power,1.-exp(-dt*5.))
	height=clampf(height+vs*dt,floor_m,ceiling)
	if height<=floor_m or height>=ceiling:vs=0.
	var command=Vector2.ZERO
	if height>1.8:
		if forward_mode:
			heading+=dt*f.stick.x*(.88 if not in_space else .61)
			var thrust=clampf(-f.stick.y+float(g.hud.fire)-float(g.hud.brake),-.31,1.)
			command=g.forward(heading)*thrust*(32. if in_space else (62. if landing_ground else 123.))
		else:
			command=(g.forward(heading)*(-f.stick.y)+g.forward(heading+PI*.5)*f.stick.x)*(6.6 if range_m<23. else 14.)
	planar=planar.lerp(command,1.-exp(-dt*(2.25 if forward_mode else 5.2)))
	var next=point+planar*dt
	var blocked=false
	if orbit and height<35. and (next.y< -8 or absf(next.x)>16.):blocked=true
	if not in_space and height<112. and next.y<45. and (not landing_ground or absf((goal-next).x)>=16 or (goal-next).length()>=58):blocked=true
	if not in_space and height<14. and f.metric(next)<1. and absf(next.y-370.)>18.:blocked=true
	if blocked:planar=Vector2.ZERO
	else:point=next
	f.speed=planar.length()
	f.altitude=height
	travel+=f.speed*dt
	var effect=0.
	if f.phase==f.CLIMB:
		prompt="Закрытие трапа" if opening>0 else ("Держи «Вверх» для взлёта" if height<4. else "Включи горизонтальный полёт")
		if forward_mode:prompt="Набери 900 м и скорость свыше 100 км/ч"
		if height>550.:
			f.sky.show()
			f.sky.position=f.jet.position
			g.cam.far=clampf(1900.-(height-550.)*10.,256.,1900.)
			g.art.env.fog_density=.00185*(1.-smoothstep(550.,840.,height))
			effect=smoothstep(650.,910.,height)
		elif f.sky.visible:
			f.sky.hide()
			g.cam.far=1900.
			g.art.env.fog_density=.00185
		if height>=900. and forward_mode and f.speed>28.:
			g.cam.far=1900.
			f.space(true)
			point=Vector2(0,148)
			height=42.
			heading=0.
			planar=Vector2.ZERO
			forward_mode=false
			vs=0.
			g.hud.panel("")
			f.stick=Vector2.ZERO
			g.auto_camera=0.
			g.yaw=0.
			return
	elif entering:
		prompt="Подними корабль на 36 м и лети вперёд"
		if height>=36. and forward_mode and (point.length()>80. or travel>135.):
			plasma=move_toward(plasma,1.,dt*.56)
			if not landing:
				f.chart=true
				g.hud.panel("")
				return
		if landing:
			prompt="Снижайтесь до 10 м для входа в атмосферу"
			if height<=10.:
				f.space(false)
				height=317.
				heading=PI*.5 if f.target==2 else 0.
				point=goal_for_return()-g.forward(heading)*421.
				vs=0.
				planar=Vector2.ZERO
				g.yaw=heading
				forward_mode=true
				g.hud.panel("")
				f.stick=Vector2.ZERO
				return
	else:
		if landing_ground:plasma=smoothstep(137.,315.,height)
		prompt="Подойди к метке и включи зависание" if forward_mode else ("Держи «Вниз» до касания" if safe else "Джойстиком совмести корабль с площадкой")
		if height<=.03 and can_land:
			planar=Vector2.ZERO
			vs=0.
			if orbit:
				docked=true
				f.t=0.
				g.hud.panel("")
			else:
				touchdown=true
				f.t=0.
				f.phase=f.BAY
				f.airlock=false
				f.local=Vector3(0,-.945,-3.78)
				g.yaw=PI
				g.pitch=.12
				f.ship.frame(elapsed,0.,1.)
				f.ship.lift(0.)
				f.ship.heat(0.)
				g.hud.panel("")
				return
	f.sky.material_override.set_shader_parameter("transit",effect*.56)
	f.sky.material_override.set_shader_parameter("heat",plasma*.41)
	f.ship.heat(plasma)
	f.jet.position=Vector3(point.x,(f.ORBIT.y if in_space else 0.)+2.42+height,point.y)
	var tilt=clampf(vs*.005,-.43,.88) if forward_mode else 0.
	f.jet.rotation=Vector3(tilt,-heading,-f.stick.x*(.47 if forward_mode else .085)*smoothstep(0.,6.,height))
	f.ship.gear.visible=height<12.
	f.ship.frame(elapsed,clampf(f.speed/43.,.08,1.) if forward_mode else .0,opening)
	f.ship.lift((.39+maxf(0.,vertical)*.52) if height>.08 and not forward_mode else 0.)
	camera_tick(dt)
func goal_for_return():
	return f.FIELD[f.target]
func camera_tick(dt):
	var c=g.cam
	g.auto_camera-=dt
	if g.auto_camera<=0:g.yaw=lerp_angle(g.yaw,heading,1.-exp(-dt*6.))
	var yaw=g.yaw+(.91 if camera==1 else 0.)
	var rel=Vector3(-sin(yaw),0,cos(yaw))
	var look=f.jet.position
	f.ship.glass.visible=camera!=2
	if camera==2:
		c.position=f.jet.to_global(Vector3(-.25,.515,-6.04))
		c.look_at(c.position-f.jet.basis.z*10.-Vector3.UP*1.08)
	else:
		var h=clampf(g.pitch*29.,3.,25.)
		if not forward_mode and height>4. and (f.phase==f.SPACE or returning):h=maxf(19.,h)
		c.position=look+rel*29.+Vector3.UP*h
		c.look_at(look+Vector3.UP*(2. if docked else -minf(6.,height*.15)))
func hud(h):
	var w=h.size.x
	var y=h.size.y
	if f.phase in [f.BAY,f.DECK]:
		stick(h)
		h.rect(22,22,472,70,h.INK)
		h.label(43,66,"МЕРИДИАН   /   Грузовой отсек" if f.phase==f.BAY else "СТАНЦИЯ    /   Орбитальный порт",21,h.MINT)
		if f.phase==f.BAY:
			if f.local.z<=-2.86 and not touchdown:h.button("launch",w-346,y-105,320,78,"В кресло пилота",h.WARM,h.INK)
			elif touchdown:h.label(w-395,y-143,"Посадка выполнена • Иди к выходу",19,h.MINT)
			else:h.label(w-359,y-142,"До кабины   %.1f м"%maxf(0.,f.local.z+3.1),23,h.WARM)
			if f.local.z>=9.8:h.button("backout",w-272,y-100,248,69,"Выйти")
		else:
			var dist=f.local.distance_to(ramp_point())
			if dist<3.6:h.button("reenter",w-298,y-105,272,74,"На трап",h.MINT,h.INK)
			else:h.label(w-317,y-59,"До трапа  %d м"%dist,23)
		return
	h.button("view",w-317,24,141,62,"Камера")
	if docked:
		h.rect(22,22,360,70,h.INK)
		h.label(40,66,"Станция   /   408 км",24,h.MINT)
		if opening>=.98:h.button("walk",25,y-99,242,73,"На палубу",h.MINT,h.INK)
		h.button("maporbit",w-312,y-99,288,73,"Карта Земли")
		return
	h.rect(22,20,367,110,h.INK)
	h.label(39,59,"МЕРИДИАН   /   "+("Тяга" if forward_mode else "Зависание"),21,h.MINT)
	h.label(39,102,"%d м    ·    %d км/ч    ·    %+.1f м/с"%[height,f.speed*3.6,vs],19)
	h.rect(w*.5-241,142,482,46,h.INK)
	h.label(w*.5-238,172,prompt,17,h.WARM,476)
	if f.phase==f.SPACE or returning and not f.sky.visible:
		var delta=nav_goal()-point
		var p=Vector2(w*.5,y-135)
		h.draw_circle(p,83,h.INK)
		h.ring(p,61.,h.SOFT)
		h.ring(p,18.,h.MINT)
		h.draw_line(p-Vector2(9,0),p+Vector2(9,0),h.ICE,2)
		h.draw_line(p-Vector2(0,9),p+Vector2(0,9),h.ICE,2)
		h.draw_circle(p+delta.rotated(-heading).limit_length(28)*2.18,7,h.WARM)
		h.label(p.x-112,p.y+109,"Цель   %.1f м"%delta.length(),18,h.ICE,224)
	stick(h)
	h.button("up",w-162,y-192,137,156,"Вверх",h.MINT,h.INK,22)
	h.button("down",w-312,y-192,136,156,"Вниз")
	if height>=4.:h.button("mode",w-312,y-276,287,68,"Зависание" if forward_mode else "Полёт вперёд",h.INK,h.WARM)
func stick(h):
	h.draw_circle(h.joystick(),90,h.INK)
	h.ring(h.joystick(),86,h.SOFT)
	h.draw_circle(h.joystick()+f.stick*62,33,h.MINT)
