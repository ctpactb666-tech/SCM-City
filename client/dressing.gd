extends Node3D
# The studio lights stay local to the fitting room. They cannot follow the
# actor into the city or alter the time-of-day settings of the environment.
func build(a):
	name="FittingRoom"
	a.stage_root.add_child(self)
	var white=Color.WHITE
	for k in 34:
		var x=(k-17)*.48
		var l=Vector3(x,.0,-3.173+.037*x*x)
		var r=Vector3(x+.48,.0,-3.173+.037*(x+.48)*(x+.48))
		a.quad(l,r,r+Vector3.UP*7.,l+Vector3.UP*7.,white,Vector3.BACK)
	var screen=a.part(self)
	screen.cast_shadow=0
	var mat=ShaderMaterial.new()
	mat.shader=preload("res://dressing.gdshader")
	screen.material_override=mat
	lamp(Vector3(-1.36,2.77,2.56),Color("fff1e0"),.64)
	lamp(Vector3(.99,1.98,-1.85),Color("ffdda4"),.49)
	hide()
func lamp(pos,tint,power):
	var key=OmniLight3D.new()
	key.position=pos
	key.light_color=tint
	key.light_energy=power
	key.omni_range=5.1
	key.light_specular=.48
	add_child(key)
