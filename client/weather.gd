extends RefCounted

# Amplitude (m), cloud cover and precipitation. One phase for hulls and shader.
const NAMES=["Штиль","Бриз","Дождь","Гроза","Шторм"]
const STATES=[Vector3(.007,.03,0),Vector3(.18,.13,0),Vector3(.34,.66,.55),Vector3(.59,.87,.82),Vector3(1.,1.,1.)]
const NEXT=[[1],[0,2,2],[1,3],[2,4],[3,2]]
const CYCLE=1200.
const TIDAL_PERIOD=420.
var g
var clock=0.
var hour=10.
var mode=-1
var light=-1
var current=1
var weather=STATES[1]
var changing=95.
var tide=0.
var volume=80
var flashes=true
var flash=0.
var next_bolt=7.
var thunder=-1.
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
	mode=clampi(s.get_value("sea","mode",-1),-1,4)
	light=clampi(s.get_value("sea","light",2 if g.night else 1 if g.evening else -1),-1,2)
	volume=clampi(s.get_value("sea","volume",80),0,100)
	flashes=s.get_value("sea","flashes",true)
	current=mode if mode>=0 else 1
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
func command(k):
	if k=="climate":
		g.hud.panel(k)
		return
	if k.begins_with("front"):
		mode=int(k.trim_prefix("front"))
		current=mode if mode>=0 else 1
		changing=93.
		next_bolt=4.
		thunder=-1.
	elif k.begins_with("solar"):
		light=int(k.trim_prefix("solar"))
		light_clock(0.)
	elif k=="bolts":flashes=not flashes
	else:volume=clampi(volume+(10 if k=="sea+" else -10),0,100)
	for key in ["mode","light","volume","flashes"]:g.settings.set_value("sea",key,get(key))
	g.settings.save("user://options.cfg")
func draw(h,x,y):
	h.label(x,y+21,"Море и погода",24)
	h.label(x+263,y+21,"%02d:%02d    ·    %s    ·    %s"%[int(hour),int(hour*60)%60,NAMES[current],"Прилив" if cos(clock*TAU/TIDAL_PERIOD)>0 else "Отлив"],18,h.MINT,433)
	for i in 6:
		h.button("front"+str(i-1),x+i%3*232,y+46+int(i/3)*63,224,55,"Авто" if i==0 else NAMES[i-1],h.MINT if mode==i-1 else Color("203852"),h.INK if mode==i-1 else h.ICE)
	h.label(x,y+199,"Время суток",19)
	for i in 4:
		h.button("solar"+str(i-1),x+174*i,y+214,166,55,["Авто","День","Закат","Ночь"][i],h.MINT if light==i-1 else Color("203852"),h.INK if light==i-1 else h.ICE)
	h.label(x,y+315,"Звуки моря и погоды",20)
	h.button("sea-",x+338,y+280,94,52,"−")
	h.label(x+434,y+315,str(volume)+"%",21,h.MINT,151)
	h.button("sea+",x+593,y+280,94,52,"+")
	h.button("bolts",x,y+354,330,56,"Вспышки  ·  "+("Вкл" if flashes else "Выкл"))
	h.button("menu",x+350,y+354,336,56,"Назад")
func light_clock(dt):
	hour=fposmod(hour+24.*dt/CYCLE,24.) if light<0 else [13.,18.5,23.][light]
	var night=hour<5.4 or hour>=20.
	var dusk=not night and (hour<7.2 or hour>17.4)
	if night!=g.night or dusk!=g.evening:
		g.night=night
		g.evening=dusk
		g.evening_light()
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
	if p.y<200 and not g.on_land(p.x):shore=100.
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
	var birds=.0 if g.night or p.y>7 or wet>0. else (.24 if green else .105)
	fx.mix("birds",surface*birds*(1.-smoothstep(.0,.38,weather.z))*(1.-smoothstep(3.,16.,absf(g.speed))))
	fx.mix("rain",surface*weather.z*.52,.97)
	fx.mix("deep",gain*.63 if under else 0.,.9)
	var scuba=g.blue.sea.active and g.kit[6]>0
	breathing-=dt
	for key in ["breath","thunder"]:
		var v=fx.loops[key]
		var level=gain*(.43 if key=="breath" and under and scuba else .76 if key=="thunder" and not under else .0)
		if level<=0.:
			v.stop()
			continue
		v.volume_db=linear_to_db(level)
		if key=="breath" and breathing<=0.:
			v.pitch_scale=rng.randf_range(.96,1.08)
			v.play()
			breathing=8./v.pitch_scale+rng.randf_range(.05,.75)
		if key=="thunder" and thunder>=0. and thunder<=dt:
			v.pitch_scale=rng.randf_range(.81,1.08)
			v.play()
	if not under:breathing=0.
	if thunder>=0.:thunder-=dt
func lighting(dt):
	var env=g.art.env
	var sky=env.sky.sky_material
	var sun=g.art.sun
	var gray=weather.y
	var night=g.night
	var dusk=g.evening
	var fade=dt*(.04 if light<0 else .7)
	dark_mix=move_toward(dark_mix,float(night),fade)
	dusk_mix=move_toward(dusk_mix,float(dusk),fade)
	var shade=Color("8293a4").lerp(Color("202d49"),dark_mix)
	var flare=flash if flashes else 0.
	var top=Color("318dce").lerp(Color("392a76"),dusk_mix).lerp(Color("070d20"),dark_mix)
	var horizon=Color("ffebc8").lerp(Color("ff9343"),dusk_mix).lerp(Color("3a4267"),dark_mix)
	sky.sky_top_color=top.lerp(shade.darkened(.48),gray)
	sky.sky_horizon_color=horizon.lerp(shade,gray).lightened(.28*flare)
	sky.ground_horizon_color=Color("85b6cb").lerp(Color("272c4b"),dark_mix).lerp(shade,gray)
	env.fog_light_color=Color("82bcdc").lerp(Color("ed9076"),dusk_mix).lerp(Color("111934"),dark_mix).lerp(shade,gray)
	env.ambient_light_color=Color("d4e4ff").lerp(Color("abb2ef"),dusk_mix).lerp(Color("8aa2d5"),dark_mix)
	env.ambient_light_energy=lerpf(lerpf(.39,.28,dusk_mix),.21,dark_mix)
	env.fog_density=(.00052 if g.depot.active and g.depot.index>=7 else .00185)+.005*weather.z
	sun.light_energy=lerpf(.55,.19,dark_mix)*(1.-gray*.74)+flare*.62
	sun.light_color=Color("fff1d9").lerp(Color("ff9765"),dusk_mix).lerp(Color("abc7ff"),dark_mix)
	if light<0:sun.rotation_degrees=Vector3(-maxf(8.,sin((hour-6.)*PI/12.)*58.),(hour-12.)*13.,0.)
	else:sun.rotation_degrees=Vector3(-39,-42,0).lerp(Vector3(-19,-76,0),dusk_mix)
	g.sea.material_override.set_shader_parameter("dusk_mix",dusk_mix)
	g.sea.material_override.set_shader_parameter("dark_mix",dark_mix)
	rain.visible=weather.z>.015
	if rain.visible:
		rain.material_override.set_shader_parameter("amount",weather.z)
		rain.material_override.set_shader_parameter("elapsed",clock)
		rain.material_override.set_shader_parameter("bolt",flare)
func tick(dt):
	var active=g.hud.page=="" and not g.flight.phase and not g.club.active and not g.inside and g.house<0 and g.intake<0 and not (g.depot.active and g.depot.suspended)
	if not active:
		rain.hide()
		for k in ["thunder","breath"]:g.fx.loops[k].stop()
		return
	var under=g.blue.sea.water
	clock+=dt
	if not under:light_clock(dt)
	changing-=dt
	if changing<=0. and mode<0:
		var options=NEXT[current]
		current=options[rng.randi_range(0,options.size()-1)]
		changing=rng.randf_range(70.,146.)
	weather=weather.move_toward(STATES[current],dt*(.053 if mode<0 else .44))
	flash=maxf(0.,flash-dt*3.)
	if weather.z>.69 and current>=3:
		next_bolt-=dt
		if next_bolt<=0.:
			flash=1.
			thunder=rng.randf_range(.73,3.8)
			next_bolt=rng.randf_range(13.,31.)
	sea_state()
	soundscape(dt,under)
	if not under:lighting(dt)
	else:rain.hide()
	for i in g.ships.size():preload("res://shipping.gd").travel(g,self,i,dt)
