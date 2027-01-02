extends RefCounted

# Amplitude (m), cloud cover and precipitation. One phase for hulls and shader.
const NAMES=["Штиль","Бриз","Дождь","Гроза","Шторм"]
const STATES=[Vector3(.007,.03,0),Vector3(.18,.13,0),Vector3(.34,.66,.55),Vector3(.59,.87,.82),Vector3(1.,1.,1.)]
# Fair spells can last well into the next day. Storms dissipate into rain or breeze.
const NEXT=[[1,1,1,2,3,4],[0,0,2,2,3,4],[0,1,1,3,4],[2,2,1,4],[2,1,1]]
const HOURS=[Vector2(7,28),Vector2(4,23),Vector2(2,12),Vector2(1,7),Vector2(6,19)]
const CYCLE=1200.
const TIDAL_PERIOD=420.
var g
var clock=0.
var hour=10.
var day=1
var current=1
var weather=STATES[1]
var remaining=8.
var tide=0.
var volume=80
var flashes=true
var flash=0.
var next_bolt=7.
var thunder=-1.
var strike_range=0.
var breathing=0.
var dusk_mix=0.
var dark_mix=0.
var rng=RandomNumberGenerator.new()
var rain
var moorings=[]

func _init(game):
	g=game
	rng.randomize()
	var s=g.settings
	volume=clampi(s.get_value("sea","volume",80),0,100)
	flashes=s.get_value("sea","flashes",true)
	remaining=rng.randf_range(5.,16.)
	weather=STATES[current]
	for id in ["deep","surf","swell","rain","thunder","breath","birds"]:
		var v=AudioStreamPlayer.new()
		v.stream=load("res://audio/"+id+".ogg")
		v.stream.loop=id not in ["thunder","breath"]
		v.volume_db=-80.
		g.add_child(v)
		g.fx.loops[id]=v
	rain=MeshInstance3D.new()
	rain.mesh=QuadMesh.new()
	rain.mesh.size=Vector2(2,2)
	rain.extra_cull_margin=16384
	rain.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	rain.material_override=ShaderMaterial.new()
	rain.material_override.shader=preload("res://squall.gdshader")
	rain.material_override.render_priority=98
	g.cam.add_child(rain)
	rain.hide()
	light_clock(0.)
	dark_mix=float(g.night)
	dusk_mix=float(g.evening)
	sea_state()
	for i in g.ships.size():preload("res://shipping.gd").travel(g,self,i,0.)
func store(cfg):
	g.funnel.store(cfg)
	for k in ["day","hour","clock","current","weather","remaining"]:
		cfg.set_value("sky",k,get(k))
func restore(cfg):
	if cfg.has_section("sky"):
		g.funnel.eye=cfg.get_value("sky","eye",Vector2.ZERO)
		day=maxi(1,cfg.get_value("sky","day",1))
		hour=fposmod(cfg.get_value("sky","hour",10.),24.)
		clock=maxf(0.,cfg.get_value("sky","clock",0.))
		current=clampi(cfg.get_value("sky","current",1),0,4)
		remaining=clampf(cfg.get_value("sky","remaining",8.),.001,28.)
		weather=cfg.get_value("sky","weather",STATES[current])
	light_clock(0.)
	sea_state()
func command(k):
	if k=="climate":
		g.hud.panel(k)
		return
	if k=="bolts":flashes=not flashes
	elif k in ["sea+","sea-"]:volume=clampi(volume+(10 if k=="sea+" else -10),0,100)
	else:return
	for key in ["volume","flashes"]:g.settings.set_value("sea",key,get(key))
	g.settings.save("user://options.cfg")
func draw(h,x,y):
	h.label(x,y+21,"Погода в городе",24)
	h.label(x,y+98,"День %d    ·    %02d:%02d    ·    %s"%[day,int(hour),int(hour*60)%60,NAMES[current]],28,h.MINT)
	h.label(x,y+164,"Рассвет в 06:00    ·    "+("Прилив" if cos(clock*TAU/TIDAL_PERIOD)>0 else "Отлив"),20)
	h.label(x,y+277,"Звуки моря и погоды",20)
	h.button("sea-",x+338,y+240,94,58,"−")
	h.label(x+434,y+277,str(volume)+"%",21,h.MINT,151)
	h.button("sea+",x+593,y+240,94,58,"+")
	h.button("bolts",x,y+354,330,56,"Вспышки  ·  "+("Вкл" if flashes else "Выкл"))
	h.button("menu",x+350,y+354,336,56,"Назад")
func update_sky():
	var night=hour<5.4 or hour>=20.
	var dusk=not night and (hour<7.2 or hour>17.4)
	if night!=g.night or dusk!=g.evening:
		g.night=night
		g.evening=dusk
		g.evening_light()
	dark_mix=1.-smoothstep(5.,6.65,hour)*(1.-smoothstep(18.25,20.65,hour))
	dusk_mix=maxf(1.-smoothstep(.0,1.52,absf(hour-6.)),1.-smoothstep(.0,1.72,absf(hour-18.7)))
func light_clock(dt):
	var hours=dt*24./CYCLE
	clock+=dt
	day+=floori((hour+hours)/24.)
	hour=fposmod(hour+hours,24.)
	while hours>0.:
		var step=minf(remaining,hours)
		weather=weather.move_toward(STATES[current],step*1.35)
		hours-=step
		remaining-=step
		if remaining<=0.:
			var choices=NEXT[current]
			current=choices[rng.randi_range(0,choices.size()-1)]
			if g.funnel:g.funnel.eye=Vector2.ZERO
			remaining=rng.randf_range(HOURS[current].x,HOURS[current].y)
			next_bolt=rng.randf_range(2.,11.)
	if not g.blue.sea.water:update_sky()
func rest():
	var until_morning=8.-hour
	if until_morning<=0.:until_morning+=24.
	light_clock(until_morning*CYCLE/24.)
	sea_state()
func wave(p):
	var z=p.y
	var h=.6*sin(.43*z+clock*1.58+sin(.18*p.x))+.27*sin(.32*p.x+.17*z-clock*1.23)+.4*sin(.146*z-.083*p.x+clock*.95)
	return tide+weather.x*h*smoothstep(19.,34.,z)*(.42+.58*smoothstep(34.,145.,z))
func rock(node,p,angle,scale=1.):
	var f=g.forward(angle)
	var side=Vector2(-f.y,f.x)
	node.rotation.x+=scale*clampf((wave(p+f*2.)-wave(p-f*2.))*.25,-.16,.16)
	node.rotation.z+=scale*clampf((wave(p+side)-wave(p-side))*.5,-.21,.21)
func sea_state():
	tide=.16*sin(clock*TAU/TIDAL_PERIOD)
	if g.cape and g.weather:g.cape.tick()
	var mat=g.sea.material_override
	mat.set_shader_parameter("elapsed",clock)
	mat.set_shader_parameter("amplitude",weather.x)
	mat.set_shader_parameter("level",tide)
	mat.set_shader_parameter("overcast",weather.y)
	mat.set_shader_parameter("rainfall",weather.z)
	for hull in moorings:
		var p=Vector2(hull.position.x,hull.position.z)
		hull.position.y=-.36+wave(p)
		hull.rotation.x=0.
		hull.rotation.z=0.
		rock(hull,p,-hull.rotation.y)
func soundscape(dt,under):
	var fx=g.fx
	var p=g.pos
	var shore=absf(g.shore.distance(p))
	if p.y<200 and not g.on_land(p.x) and not g.Cape.local(p):shore=100.
	var beach=1.-smoothstep(3.,48.,shore)
	var wet=1. if g.shore.swimming or g.is_boat(g.v) or g.depot.active and g.depot.water else .0
	var gain=volume*.01*(.36 if g.radio.duck else 1.)
	var wind=weather.x if weather.x>.009 else 0.
	var surface=0. if under else gain
	var moving=smoothstep(.35,20.,absf(g.speed))*wet
	var runup=.84+.16*sin(1.62*clock+.31*p.x)
	fx.mix("surf",surface*beach*smoothstep(.02,.17,wind)*(.44+.25*wind)*runup*(.83 if g.night else 1.),.92+wind*.14)
	fx.mix("swell",surface*(wet*(.65*wind+.15*smoothstep(.02,.14,wind))+.19*beach*wind+.39*moving),.86+moving*.32)
	var green=g.park and g.park.index(p)>=0
	fx.coastal_birds(dt,surface*beach*(1.-smoothstep(.05,.46,weather.z)))
	var birds=.0 if g.night or p.y>7 or wet>0. else (.24 if green else .105)
	fx.mix("birds",surface*birds*(1.-smoothstep(.0,.38,weather.z))*(1.-smoothstep(3.,16.,absf(g.speed))))
	var near=g.funnel.proximity
	var gust=.76+.13*sin(.96*clock)+.11*sin(2.42*clock)
	var gale=smoothstep(.22,.96,wind)
	fx.mix("gale",surface*(.25*gale+.64*near)*gust,.76+.34*near+.07*sin(1.7*clock))
	fx.mix("rain",surface*weather.z*(.44+.18*near),.95+.13*near)
	fx.mix("deep",gain*.63 if under else 0.,.9)
	var scuba=g.blue.sea.active and g.kit[6]>0
	breathing-=dt
	for key in ["breath","thunder"]:
		var v=fx.loops[key]
		var level=gain*(.43 if key=="breath" and under and scuba else lerpf(.86,.43,smoothstep(80.,600.,strike_range)) if key=="thunder" and not under else .0)
		if level<=0.:
			v.stop()
			continue
		v.volume_db=linear_to_db(level)
		if key=="breath" and breathing<=0.:
			v.pitch_scale=rng.randf_range(.96,1.08)
			v.play()
			breathing=8./v.pitch_scale+rng.randf_range(.05,.75)
		if key=="thunder" and thunder>=0. and thunder<=dt:
			fx.hit("crack",gain*(1.-smoothstep(45.,395.,strike_range))*.62,rng.randf_range(.78,1.08),"Master")
			v.pitch_scale=rng.randf_range(.81,1.08)
			v.play()
	if not under:breathing=0.
	if thunder>=0.:thunder=-1. if thunder<=dt else thunder-dt
var damp=0.
func lighting(dt):
	var rain_target=smoothstep(.04,.63,weather.z)
	damp=move_toward(damp,rain_target,dt*(.24 if rain_target>damp else .018))
	g.ridge.lighting(dusk_mix,dark_mix)
	var mat=g.flight.world.snow
	mat.set_shader_parameter("damp",damp)
	mat.set_shader_parameter("showers",Vector2(weather.z,clock))
	mat.set_shader_parameter("darkness",dark_mix)
	var glow=1. if g.hud.brake else .37
	mat.set_shader_parameter("road_car",Vector4(g.pos.x,g.pos.y,g.facing,glow if g.v in g.CARS else 0.))
	var env=g.art.env
	var sky=env.sky.sky_material
	var sun=g.art.sun
	var gray=weather.y
	g.art.orchard.material.set_shader_parameter("gust",weather.x)
	g.art.spruce.material.set_shader_parameter("gust",weather.x)
	g.art.grove.wind(g.flight.world.season,weather.x)
	var shade=Color("8293a4").lerp(Color("202d49"),dark_mix).darkened(weather.z*.30)
	var flare=flash if flashes else 0.
	var top=Color("318dce").lerp(Color("392a76"),dusk_mix).lerp(Color("070d20"),dark_mix)
	var horizon=Color("ffebc8").lerp(Color("ff9343"),dusk_mix).lerp(Color("3a4267"),dark_mix)
	sky.set_shader_parameter("sky_top_color",top.lerp(shade.darkened(.48),gray))
	sky.set_shader_parameter("sky_horizon_color",horizon.lerp(shade,gray).lightened(.28*flare))
	sky.set_shader_parameter("ground_horizon_color",Color("85b6cb").lerp(Color("272c4b"),dark_mix).lerp(shade,gray))
	env.fog_light_color=Color("82bcdc").lerp(Color("ed9076"),dusk_mix).lerp(Color("111934"),dark_mix).lerp(shade,gray)
	env.ambient_light_color=Color("d4e4ff").lerp(Color("abb2ef"),dusk_mix).lerp(Color("8aa2d5"),dark_mix)
	env.ambient_light_energy=lerpf(lerpf(.39,.28,dusk_mix),.21,dark_mix)
	env.fog_density=(.00052 if g.depot.active and g.depot.index>=7 else .00105)+.0023*weather.z
	sun.light_energy=lerpf(.55,.19,dark_mix)*(1.-gray*.74)+flare*.62
	sun.light_color=Color("fff1d9").lerp(Color("ff9765"),dusk_mix).lerp(Color("abc7ff"),dark_mix)
	# At 06:00 the sun crosses the eastern horizon. The night light follows a lower arc.
	var arc=sin((hour-6.)*PI/12.)
	sun.rotation_degrees=Vector3(-maxf(2.,arc*63. if arc>=0. else -arc*32.),(hour-12.)*15.,0.)
	var solar=sun.basis.z.normalized()
	sky.set_shader_parameter("solar",solar)
	var sky_state=Vector4(gray,dusk_mix,dark_mix,clock)
	sky.set_shader_parameter("state",sky_state)
	g.art.enamel.set_shader_parameter("solar",solar)
	g.art.enamel.set_shader_parameter("climate",sky_state)
	for coat in g.art.paint_coats:
		coat.set_shader_parameter("solar",solar)
		coat.set_shader_parameter("climate",Vector3(gray,dusk_mix,dark_mix))
	g.sea.material_override.set_shader_parameter("solar",solar)
	g.sea.material_override.set_shader_parameter("dusk_mix",dusk_mix)
	g.sea.material_override.set_shader_parameter("dark_mix",dark_mix)
	rain.visible=weather.z>.015
	if rain.visible:
		rain.material_override.set_shader_parameter("amount",weather.z)
		rain.material_override.set_shader_parameter("elapsed",clock)
		rain.material_override.set_shader_parameter("bolt",flare)
func tick(dt):
	if g.hud.page in ["","phone"] and not (g.flight.phase or g.depot.active and g.depot.suspended):
		light_clock(dt)
	var active=g.hud.page=="" and not g.flight.phase and not g.club.active and not g.inside and g.house<0 and g.intake<0 and not (g.depot.active and g.depot.suspended)
	if not active:
		g.funnel.tick(dt,false)
		if g.hud.page=="phone":
			sea_state()
			lighting(dt)
		rain.hide()
		for k in ["thunder","breath"]:g.fx.loops[k].stop()
		return
	var under=g.blue.sea.water
	flash=maxf(0.,flash-dt*3.)
	if weather.z>.69 and current>=3:
		next_bolt-=dt
		if next_bolt<=0.:
			flash=1.
			strike_range=g.funnel.strike()
			thunder=maxf(.1,strike_range/343.)
			next_bolt=rng.randf_range(4.8,11.)*(1.-.4*g.funnel.proximity) if current==4 else rng.randf_range(9.,24.)
	g.funnel.tick(dt,not under)
	sea_state()
	soundscape(dt,under)
	if not under:lighting(dt)
	else:rain.hide()
	for i in g.ships.size():preload("res://shipping.gd").travel(g,self,i,dt)
