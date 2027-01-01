extends RefCounted

# Only the preview and the player's fleet can own a paint override.
const STOCK={0:"be1622",1:"c77722",2:"00899c",6:"245d83",7:"b89c6b",10:"cf1b12"}
const COLORS=["","e1e6e9","242735","1f56ac","176552","861c40","e27c16"]
const NAMES=["Заводской","Жемчуг","Графит","Кобальт","Изумруд","Вишня","Янтарь"]
var chosen={}
var preview=0
var elevation=0.
var zoom=false
func shade(k,id):
	return Color(STOCK[k] if id==0 else COLORS[id])
func apply(car,k,id):
	var tint=shade(k,id)
	if k>=6:
		var shell=car.get_node("Shell")
		if not car.has_meta("finish"):shell.material_override=shell.material_override.duplicate()
		shell.material_override.set_shader_parameter("lacquer",tint)
	else:
		if not car.has_meta("finish"):
			var local
			for mesh in car.find_children("*","MeshInstance3D",true,false):
				for j in mesh.mesh.get_surface_count():
					var mat=mesh.mesh.surface_get_material(j)
					if not mat or mat.resource_name!="paint":continue
					if not local:local=mesh.get_surface_override_material(j).duplicate()
					mesh.set_surface_override_material(j,local)
			car.set_meta("coat",local)
		car.get_meta("coat").set_shader_parameter("tint",tint)
	car.set_meta("finish",id)
func record(g):
	var colors=[]
	for k in g.CARS:colors.append(chosen.get(k,0) if k in g.own else 0)
	return colors
func restore(g,cfg):
	chosen.clear()
	var saved=cfg.get_value("city","car_colors",{})
	for k in g.CARS:
		var id=saved.get(k,0) if saved is Dictionary else 0
		if not id is int or id<0 or id>=COLORS.size() or k not in g.own:id=0
		chosen[k]=id
		apply(g.fleet[k],k,id)
func begin(g,k):
	elevation=0.
	zoom=false
	preview=chosen.get(k,0)
	apply(g.model,k,preview)
func commit(g,k):
	if k not in g.own or g.online:return
	chosen[k]=preview
	apply(g.fleet[k],k,preview)
	g.save_game()
func select_color(g,key):
	if g.hud.page!="shop" or g.gallery_tab!=0 or g.online:return
	var k=g.CARS[g.selection]
	if key=="inspect":
		zoom=not zoom
	elif key=="repaint":
		if k not in g.own:return
		commit(g,k)
		g.note("Цвет сохранён  ·  "+NAMES[preview])
	else:
		preview=int(key.right(1))
		if preview<0 or preview>=COLORS.size():preview=0
		apply(g.model,k,preview)
		g.hud.confirm=-1
	g.show_model(0.)
func ui(h,g,k):
	if g.online:return
	var x=h.size.x-299
	h.rect(x,113,267,154,Color("081522ed"),18)
	h.label(x+17,143,"Кузов   /   "+NAMES[preview],18,h.ICE)
	for i in COLORS.size():
		var p=Vector2(x+23+i*36.7,175)
		h.buttons["lacquer"+str(i)]=Rect2(p-Vector2(18,23),Vector2(36,46))
		h.draw_circle(p,12.,shade(k,i))
		h.ring(p,15.,h.MINT if i==preview else h.SOFT,2.4 if i==preview else .8)
	h.button("inspect",x+12,204,115,49,"Общий вид" if zoom else "Ближе",h.INK,h.ICE,16)
	if k in g.own and preview!=chosen.get(k,0):
		h.button("repaint",x+134,204,121,49,"Сохранить",h.MINT,h.INK,17)
	else:
		h.label(x+129,235,"Ваш цвет" if k in g.own else "В цене авто",16,h.SOFT,130)
