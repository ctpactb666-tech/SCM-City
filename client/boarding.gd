extends RefCounted

# Boarding points are in hull space (+Z aft). Ride the actual pitch and roll.
const SWIM=preload("res://swim.gd")
var active=false
var path=[]
var edge=Vector3.ZERO
var time=0.
var duration=0.
var ladder=false
var platform=false
var side=1.
var seated=false
var start_y=0.
var beat=-1
static func lip(k,h):
	if k==11:return Vector3(0,.39,1.66)
	return Vector3(0,h[2]*.93-.375,h[0]*.485+1.045)
static func fit(a,boat,k):
	if k not in [5,13,4,8,12]:return
	var p=lip(k,a.HULL[k])
	var metal=Color("cad6de")
	var rubber=Color("172437")
	for i in 9:
		a.box(p+Vector3(0,.013,-.038-.069*i),Vector3(1.05,.026,.064),Color("ab764a"))
	for s in [-1,1]:
		var start=p+Vector3(s*.31,0,.03)
		var prev=start-Vector3.UP*(2.14 if k in [5,13] else .03)
		var top=.79 if k in [5,13] else .34
		for i in 15:
			var u=PI*i/14.
			var point=start+Vector3(0,top-.175+.175*sin(u),.175*(cos(u)-1.))
			a.link(prev,point,.027,metal,12)
			prev=point
		a.link(prev,start-Vector3.BACK*.35,.027,metal,12)
	if k in [5,13]:
		for i in 7:
			var at=p+Vector3(0,-.294*(i+1),.03)
			a.box(at,Vector3(.644,.046,.128),metal)
			for j in 3:a.box(at+Vector3(0,.025,.041*(j-1)),Vector3(.543,.012,.022),rubber)
	a.part(boat).name="SternLadder" if k in [5,13] else "BoardingPlatform"
func cancel():
	active=false
	path.clear()
func begin(g,passenger=false):
	var sh=g.shore
	var k=sh.anchor
	var h=g.art.HULL[k]
	edge=lip(k,h)
	ladder=k in [5,13]
	platform=k in [4,8,12]
	seated=passenger
	duration=3.45 if ladder else (2.24 if platform else 1.86)
	time=0.
	beat=-1
	active=true
	g.speed=0.
	g.hud.panel("")
	sh.depth=0.
	sh.submerge(false)
	var pos=(g.pos-sh.at).rotated(sh.heading)
	side=-1. if pos.x<0 else 1.
	var x=side*(h[1]+.68)
	var back=edge.z+.72
	path.clear()
	if pos.y<back-.25:
		if absf(pos.x)<absf(x) and pos.y< -h[0]*.48:path.append(Vector2(x,-h[0]*.5-.64))
		path.append(Vector2(x,back))
	path.append(Vector2(0,edge.z+.46))
func tick(g,dt):
	var sh=g.shore
	var body=g.fleet[sh.anchor]
	if not path.is_empty():
		var aim=sh.at+path[0].rotated(-sh.heading)
		var diff=aim-g.pos
		g.pos=g.pos.move_toward(aim,dt*2.9)
		g.facing=lerp_angle(g.facing,atan2(diff.x,-diff.y),1.-exp(-dt*9.))
		sh.phase=fposmod(sh.phase+dt*.76,1.)
		sh.power=lerpf(sh.power,smoothstep(.04,1.32,diff.length()) if path.size()==1 else 1.,1.-exp(-dt*6.))
		if diff.length()<.09:
			path.pop_front()
			if path.is_empty():
				start_y=body.to_local(g.player.position).y
				g.fx.hit("splash",.31,.87,"Marine")
		return
	time+=dt
	var u=minf(1.,time/duration)
	g.facing=lerp_angle(g.facing,sh.heading,1.-exp(-dt*13.))
	sh.power=0.
	var step=floori(clampf(u*6.-.4,0.,4.)) if ladder else int(u>.57)
	if step!=beat:
		beat=step
		g.fx.hit("deck",.17 if ladder else .23,1.13 if step%2 else .91,"Marine")
	if u>=1.:
		active=false
		sh.helm()
		if seated:g.blue.swap()
func aim_limb(sk,space,which,names,target,pole,digits,weight):
	var a=sk.get_bone_global_pose(sk.find_bone("mixamorig_"+which+names[0])).origin
	var b=sk.get_bone_global_pose(sk.find_bone("mixamorig_"+which+names[1])).origin
	var c=sk.get_bone_global_pose(sk.find_bone("mixamorig_"+which+names[2])).origin
	var offset=(target-space*a)/((b.distance_to(a)+c.distance_to(b))*space.basis.x.length())
	SWIM.reach(sk,space,which,names,offset,pole,digits,weight)
func pose(g):
	var p=g.player
	var b=g.fleet[g.shore.anchor]
	var u=clampf(time/duration,0.,1.)
	var up=smoothstep(.04,.9,u)
	var over=smoothstep(.61,.97,u)
	var tuck=sin(PI*smoothstep(.12,.95,u))
	var y=lerpf(start_y,edge.y+.035,up)
	var z=lerpf(.43,-.38,over)
	if ladder:
		y+=.037*sin(PI*10.*u)*tuck
	else:
		# Brace outside the transom until the shoulders have cleared the lip.
		y+=.12*tuck
		z+=.22*tuck-.16*smoothstep(.57,.84,u)*tuck
	p.rotation.x=-.14*(1.-up)-(.2 if ladder else .57)*tuck
	p.position=b.to_global(Vector3(0,y,edge.z+z))
	g.pos=Vector2(p.position.x,p.position.z)
	var sk=p.get_meta("sk")
	var space=p.global_transform.affine_inverse()*sk.global_transform
	var weight=smoothstep(.0,.13,u)*(1.-smoothstep(.77,1.,u))
	for which in ["Left","Right"]:
		var s=-1. if which=="Left" else 1.
		var step=u*2.5+(.5 if s>0 else 0.)
		var swing=sin(TAU*step)
		var hand_y=clampf(y+1.42+.2*swing,edge.y-1.6,edge.y+.71) if ladder else edge.y+(.27 if platform else .08)
		var hand=edge+Vector3(.30*s,hand_y-edge.y,-.04-.23*over)
		var wrist=p.to_local(b.to_global(hand))
		aim_limb(sk,space,which,["Arm","ForeArm","Hand","HandMiddle1"],wrist,Vector3(s,-.56,.54),Vector3(-s,-.45,-1),weight)
		var foot=edge+Vector3(.156*s,0.,.133-.45*over)
		if ladder:
			var lower=y-edge.y+.11
			var rung=lower/.294
			var phase=fposmod(rung*.5+(.5 if s>0 else 0.),1.)
			var planted=rung+2.*(smoothstep(.48,.98,phase)-phase)+.44
			foot.y=edge.y+minf(.109,planted*.294+.11)
			foot.z+=.14*maxf(.0,-swing)
		else:
			var knee=smoothstep(.27,.63,u) if s>0 else smoothstep(.56,.91,u)
			foot.y=lerpf(y+.03,edge.y+.176,knee)
			foot.z+=.44*(1.-knee)-.17*knee
		aim_limb(sk,space,which,["UpLeg","Leg","Foot","ToeBase"],p.to_local(b.to_global(foot)),Vector3(.42*s,.1,-1.),Vector3(0,-.34,-1),weight)
func camera(g,dt):
	var b=g.fleet[g.shore.anchor]
	var look=g.player.position+Vector3.UP*1.04
	if not path.is_empty():look.y=maxf(look.y,.05)
	var offset=Vector3(side*2.46,1.24,2.52)
	var goal=look+Basis(Vector3.UP,-g.shore.heading)*offset
	goal.y=maxf(goal.y,1.22)
	g.cam.position=g.cam.position.lerp(goal,1.-exp(-dt*5.8))
	g.cam.look_at(look.lerp(b.to_global(edge),.13))
