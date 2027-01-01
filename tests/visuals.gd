extends SceneTree
# Run with Godot --headless for wiring and quality checks. A rendered smoke
# test on GL is required separately because the headless driver skips GLSL.
func _initialize():call_deferred("run")
func run():
	var g=load("res://main.tscn").instantiate()
	root.add_child(g)
	g.test=true
	g.set_process(false)
	var a=g.art
	var w=g.weather
	var q=g.controls
	var sky=a.env.sky.sky_material
	assert(a.orchard.instances.size()>50)
	assert(a.detail.get_width()==512 and a.orchard.atlas.has_mipmaps())
	assert(g.ridge.screens.size()==16)
	for id in [3,4,5,8,9,12,13]:
		assert(g.fleet[id].get_node("Hull").material_override==a.enamel)
	var field=a.detail
	for mat in [sky,a.enamel,g.sea.material_override,g.ridge.finish,g.ridge.glass,g.ridge.water,g.cape.surface]:
		assert(mat.get_shader_parameter("field")==field)
	for profile in [0,2,1]:
		q.value[3]=profile
		q.apply()
		assert(a.sun.shadow_enabled==(profile>0))
		assert(sky.get_shader_parameter("reduced")==(profile==0))
		assert(a.orchard.material.get_shader_parameter("wind")==(profile>0))
		assert((g.get_viewport().msaa_3d==Viewport.MSAA_2X)==(profile==2))
		for tree in a.orchard.instances:
			assert(tree.mesh and tree.mesh.get_surface_count()==1)
			assert(tree.cast_shadow==int(profile==2))
		for t in [5.,10.,18.5,23.]:
			w.hour=t
			w.update_sky()
			for state in w.STATES:
				w.weather=state
				w.sea_state()
				w.lighting(.016)
				var solar=sky.get_shader_parameter("solar")
				assert(solar.is_equal_approx(g.sea.material_override.get_shader_parameter("solar")))
				assert(solar.is_equal_approx(a.enamel.get_shader_parameter("solar")))
				assert(is_equal_approx(g.cape.surface.get_shader_parameter("tide"),w.tide))
				assert(is_equal_approx(a.orchard.material.get_shader_parameter("gust"),state.x))
		assert(g.ridge.finish.get_shader_parameter("lamps")>.99)
	print("VISUALS_OK ",a.orchard.instances.size()," batches")
	g.queue_free()
	await process_frame
	quit()
