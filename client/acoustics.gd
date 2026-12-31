extends RefCounted
# One voice per continuous source and a bounded pool for overlapping transients.
var g
var loops={}
var clips={}
var targets={}
var voices=[]
var next=0
var left=false
var step=0.
var previous_air=false
var last_foot=-1
var contact=false
var call_delay=1.
func coastal_birds(dt,gain):
	if gain<.02 or g.inside or g.flight.phase or g.night:return
	call_delay-=dt
	if call_delay<=0.:
		hit("gull",.33*gain,randf_range(.8,1.12),"Marine")
		call_delay=randf_range(6.,15.)

func footfall(ap,moving):
	contact=false
	if not moving or g.jump>.001 or g.on_wheel or g.intake>=0 or g.shore.afloat() or g.shore.climb.active or g.park.work>0 or g.club.active:
		last_foot=-1
		return
	var foot=int(ap.current_animation_position/ap.current_animation_length*2.)%2
	if last_foot==foot:return
	contact=last_foot!=-1
	last_foot=foot
	if not contact or g.shore.swimming:return
	var sand=not g.inside and g.pos.y>9. and g.pos.y<27.
	var sound="sand" if sand else ("step1" if foot==0 else "step2")
	var effort=smoothstep(2.4,6.8,g.speed)
	hit(sound,lerpf(.052,.085,effort)*randf_range(.89,1.06),randf_range(.94,1.04)+effort*.05)

func _init(game):
	g=game
	for i in ["gull","lap","surge"]:clips[i]=preload("res://coastal_audio.gd").get_clip(i)
	for id in ["step1","step2","lock"]:clips[id]=load("res://audio/"+id+".ogg")
	for id in ["road","skid","wash","rotor","wind","thrust","pump","heat","cabin","gale"]:
		var voice=AudioStreamPlayer.new()
		var wav=load("res://models/fx_%s.wav"%id)
		wav.loop_mode=AudioStreamWAV.LOOP_FORWARD
		wav.loop_end=roundi(wav.get_length()*wav.mix_rate)
		voice.stream=wav
		voice.bus="Drive0" if id in ["road","skid"] else ("Marine" if id=="wash" else "Master" if id=="gale" else "Flight")
		voice.volume_db=-72.
		g.add_child(voice)
		loops[id]=voice
	for i in 8:
		var v=AudioStreamPlayer.new()
		g.add_child(v)
		voices.append(v)
func hit(id,volume=.55,pitch=1.,bus="Foley"):
	if not clips.has(id):clips[id]=load("res://models/fx_%s.wav"%id)
	var v=voices[next]
	next=(next+1)%voices.size()
	v.stream=clips[id]
	v.bus=bus
	v.pitch_scale=pitch
	v.volume_db=linear_to_db(volume)
	v.play()
func mix(id,amount,pitch=1.):
	targets[id]=maxf(amount,0.)
	loops[id].pitch_scale=clampf(pitch,.45,2.1)
func steps(dt,speed,surface):
	if speed<.23:
		step=0.
		return
	step-=dt
	if step<=0.:
		left=not left
		var fast=smoothstep(2.6,8.,speed)
		if surface=="step":surface="step1" if left else "step2"
		hit(surface,.055+fast*.03,randf_range(.93,1.05)+fast*.07)
		step=lerpf(.405,.213,fast)
func update(dt):
	var f=g.flight
	var p=f.pilot
	var d=g.depot
	var rate=absf(g.speed)
	if f.phase:
		g.powertrain.stop()
		if g.engine.playing:g.engine.stop()
		if f.suspended:return
		if f.phase in [f.BAY,f.DECK]:
			steps(dt,f.stick.length()*3.25,"deck" if f.phase==f.DECK or f.local.z<10.1 else "step")
			mix("cabin",.12)
		elif f.phase in [f.CLIMB,f.SPACE,f.RETURN]:
			var space=f.phase==f.SPACE or p.returning and f.sky.visible
			var thrust=clampf(absf(p.vs)*.028+p.planar.length()*.011,0.,1.)
			var internal=p.camera==2 or f.chart
			var active=0. if p.docked or p.opening>.001 else 1.
			mix("thrust",active*(.125+.59*thrust)*(.38 if internal or space else 1.),.66+.48*thrust)
			mix("pump",active*(.065+.18*thrust),.8+.53*thrust)
			mix("cabin",.13 if internal else .055)
			if not space:
				mix("wind",thrust*.25,.82+.35*thrust)
				mix("heat",p.plasma*.49)
		else:
			mix("wind",.1+minf(.36,absf(f.fall_speed)*.009))
			if f.phase==f.FLY:mix("rotor",.34,1.39)
		return
	if d.active and d.suspended or g.hud.page!="" and not g.online or g.club.active:return
	var factor=.3 if g.radio.duck else 1.
	if d.active and d.index==9:
		mix("rotor",.57,.96+rate*.002)
		mix("wind",.003*rate)
	elif (d.active and d.water) or (not d.active and g.is_boat(g.v)):
		if not g.blue.sea.water:mix("wash",minf(.14,rate*.005)*factor*g.weather.volume*.01,.76+minf(.48,rate*.017))
	elif d.active or g.v in g.CARS:
		var grip=clampf((rate-5.)/23.,0.,1.)
		var skid=maxf(absf(g.rudder)*grip,float(g.hud.brake and g.speed>8.)*.93)
		var surf=smoothstep(22.,25.,g.pos.y) if g.pos.y<30. else 0.
		skid=maxf(skid,absf(g.slip)*1.95)
		mix("wash",surf*minf(.34,rate*.062)*factor,.96+grip*.3)
		mix("road",(1.-surf)*minf(.43,rate*.009)*factor,.61+.83*grip)
		mix("skid",smoothstep(.59,.98,skid)*.32*factor,.86+.22*grip)
		mix("wind",smoothstep(20.,51.,rate)*.11*factor)
	elif not g.inside and g.intake<0 and not g.on_wheel:
		if previous_air and g.jump<=.001:hit("rubber",.13)
		previous_air=g.jump>.001
func tick(dt):
	targets.clear()
	g.weather.tick(dt)
	update(dt)
	for key in loops:
		if key in ["thunder","breath"]:continue
		var v=loops[key]
		var vol=lerpf(db_to_linear(v.volume_db),targets.get(key,0.),1.-exp(-dt*12.))
		v.volume_db=linear_to_db(maxf(.0001,vol))
		if vol<.00075:
			if v.playing:v.stop()
		elif not v.playing:v.play()
