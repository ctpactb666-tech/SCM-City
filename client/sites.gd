extends RefCounted

# Surface queries are shared by walkers, boats, flight clearance and navigation.
const AIRFIELD=Rect2(-352,-944,176,168)
const BRIDGE=Rect2(615,433,10,95)
const MAIN=Rect2(587,528,66,54)
const LINK=Rect2(653,551,31,8)
const EAST=Rect2(684,533,42,45)
const DECKS=[BRIDGE,MAIN,LINK,EAST]
const TOP=4.
var g
var a
var walls=[]
var root=Node3D.new()

func _init(game):
	g=game
	a=g.art
	root.name="CoastalInfrastructure"
	g.add_child(root)
	preload("res://gateway.gd").build(self)
	preload("res://garrison.gd").build(self)

static func deck(p):
	if p.y<433. or p.y>=582.:return false
	for rect in DECKS:
		if rect.has_point(p):return true
	return false

static func height(p):
	return TOP*clampf((p.y-433.)/31.,0.,1.)

static func naval(p):
	return p.x>385. and p.x<815. and p.y>265. and p.y<584.

static func region(p):
	return AIRFIELD.has_point(p) or naval(p)

# Record each solid along with its geometry. A separate height is used by aircraft.
func block(x,z,w,d,y):
	walls.append(Rect2(x-w*.5,z-d*.5,w,d))
	g.airspace.add(Vector2(x,z),Vector2(w,d),0.,y)

func clear(p,r):
	if not region(p):return true
	for wall in walls:
		if wall.grow(r).has_point(p):return false
	return true

static func water_clear(p,r):
	if not naval(p) or p.y<428.:return true
	for area in DECKS:
		if area.grow(r).has_point(p):return false
	return true

static func on_walk(p,r):
	if not deck(p):return false
	for v in [Vector2.LEFT,Vector2.RIGHT,Vector2.UP,Vector2.DOWN]:
		if not deck(p+v*r) and p.y>436.:return false
	return true

func plant(id,x,z,h):
	if a.grove.available:a.grove.put(id,Vector3(x,0,z),h,sin(z*.15+x)*PI)
	elif id.begins_with("palm"):a.palm(Vector3(x,0,z),h)
	else:a.orchard.bush(Vector3(x,0,z),h*.35,Color("3c6b47"),true)

