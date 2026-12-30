extends RefCounted

# Measured fundamentals of the six source loops. Match harmonics in the overlap.
const BASE=[43.,60.,65.,70.,73.,76.]
# Idle, full-load pitch, speed at the first upshift, number of gears, EQ.
const TUNE={20:[36.,122.,.20,6,1],21:[68.,205.,.192,6,2],22:[33.,93.,.23,5,1],24:[29.,81.,.144,9,1],25:[34.,88.,.29,4,1],0:[46.,126.,.245,5,0],1:[38.,110.,.22,5,1],2:[53.,159.,.19,6,2],7:[35.,97.,.24,5,1],10:[58.,184.,.18,7,2]}
var g
var layers=[]
var gear=0
var rpm=0.
var shift=0.
var demand=0.
var running=false
func _init(game):
	g=game
	for j in 3:
		var name="Drive"+str(j)
		if AudioServer.get_bus_index(name)>=0:continue
		AudioServer.add_bus()
		var idx=AudioServer.bus_count-1
		AudioServer.set_bus_name(idx,name)
		var eq=AudioEffectEQ6.new()
		for i in 6:eq.set_band_gain_db(i,[[1,1,0,0,-1,-2],[3,2,1,-2,-5,-7],[-2,-1,1,2,2,1]][j][i])
		AudioServer.add_bus_effect(idx,eq)
	for i in 7:
		var voice=AudioStreamPlayer.new()
		var wav=load("res://models/rpm%d.wav"%i)
		wav.loop_mode=AudioStreamWAV.LOOP_FORWARD
		wav.loop_end=roundi(wav.get_length()*wav.mix_rate)
		voice.stream=wav
		g.add_child(voice)
		layers.append(voice)
func stop():
	if not running:return
	for voice in layers:voice.stop()
	running=false
	rpm=0.
	gear=0
	shift=0.
	demand=0.
func tick(k,dt):
	if k<20 and not g.online and g.tanks[k]<=0.:
		stop()
		return
	running=true
	var ratio=clampf(absf(g.speed)/(g.SPEED[k] if k<20 else g.depot.LIMIT[k-20]),0.,1.)
	var gas=-1. if g.hud.brake else (1. if g.hud.fire else -g.hud.input_axis().y)
	demand=lerpf(demand,absf(gas) if gas*g.speed>=0 else 0.,1.-exp(-dt*12.))
	var gain=.22 if g.radio.duck else .80
	if k in [6,23]:
		mix_layer(6,.65+ratio*1.35,gain*(.045+.56*ratio+.33*demand),0)
		return
	var spec=TUNE[k]
	var step=(1.-spec[2])/(spec[3]-1.)
	var old=gear
	if g.speed<0:gear=0
	elif ratio>spec[2]+step*gear and gear<spec[3]-1:gear+=1
	elif gear>0 and ratio<spec[2]+step*(gear-1)-.059:gear-=1
	if old!=gear:
		shift=.115
		g.fx.hit("gear",gain*.31,.93+.027*gear,"Drive0")
	shift=maxf(0.,shift-dt)
	var top=.33 if g.speed<0 else spec[2]+step*gear
	var rev=clampf(ratio/top,0.,1.)
	var target=rev*(.81+.19*demand)+.085*demand*(1.-rev)
	rpm=lerpf(rpm,target,1.-exp(-dt*(18. if shift>0. else 10.)))
	var tone=lerpf(spec[0],spec[1],rpm)
	var blend=rpm*5.
	var level=gain*(.38+.28*rpm+.32*demand)*(1.-shift*4.8)
	for i in 6:
		var weight=cos(minf(1.,absf(blend-i))*PI*.5)
		mix_layer(i,tone/BASE[i],level*weight,spec[4])
func mix_layer(i,pitch,level,bus):
	var voice=layers[i]
	if level<.0005:
		if voice.playing:voice.stop()
		return
	voice.pitch_scale=pitch
	voice.volume_db=linear_to_db(level)
	if not voice.playing:
		voice.bus="Drive"+str(bus)
		voice.play()
