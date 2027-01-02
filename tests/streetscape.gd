extends SceneTree

func _initialize():call_deferred("run")

func check_patch(w,h,step):
	var ids=preload("res://ridge_mesh.gd").indices(w,h,step)
	var area=0
	for k in range(0,ids.size(),3):
		var tri=[]
		for j in 3:
			var id=ids[k+j]
			assert(id>=0 and id<w*h)
			tri.append(Vector2(id%w,floori(float(id)/w)))
		var twice=(tri[2]-tri[0]).cross(tri[1]-tri[0])
		assert(twice>0.)
		area+=int(twice)
	assert(area==2*(w-1)*(h-1))
	# Full-resolution edges must coincide even on partial last tiles.
	for x in w:assert(ids.has(x) and ids.has((h-1)*w+x))
	for z in h:assert(ids.has(z*w) and ids.has(z*w+w-1))

func run():
	for step in [1,2,4]:
		for size in [Vector2i(13,9),Vector2i(10,11),Vector2i(17,2),Vector2i(2,7)]:
			check_patch(size.x,size.y,step)
	var g=load("res://main.tscn").instantiate()
	root.add_child(g)
	g.test=true
	g.set_process(false)
	g.home()
	var a=g.art
	var trees=0
	for item in a.spruce.clusters:trees+=item.multimesh.instance_count
	assert(trees==a.spruce.count and trees>100)
	var fronts=a.urban.fronts.instances
	assert(fronts.size()>40)
	var ends=0.
	for q in [0,1,2]:
		g.controls.value[3]=q
		g.controls.apply()
		assert(fronts[0].visibility_range_end>ends)
		ends=fronts[0].visibility_range_end
		assert(fronts[0].cast_shadow==int(q>0))
		assert(a.spruce.clusters[0].cast_shadow==int(q==2))
	g.open_gallery(true)
	g.portrait.start()
	assert(a.fitting_room.is_visible_in_tree())
	var tested=0
	for index in g.portrait.count():
		for cut in g.portrait.HAIR.size():
			for hat in [0,3]:
				var actor=g.portrait.make(index,[cut%4,0,1,hat],[cut%4,cut,2])
				var sk=actor.get_meta("sk")
				assert(sk.has_node("Ballcap")==(hat!=3))
				assert(sk.has_node("Hairstyle")==bool(cut))
				if cut:
					var item=sk.get_node("Hairstyle/Locks")
					assert(item.get_parent().bone_name=="mixamorig_Head")
					assert(item.mesh.get_aabb().size.is_finite())
					assert(item.mesh.get_aabb().size.y>.125 and item.mesh.get_aabb().size.y<.85)
					assert(item.transform.is_finite())
				actor.free()
				tested+=1
	g.portrait.editing=false
	g.browse(0,0)
	assert(not a.fitting_room.is_visible_in_tree())
	g.close_gallery()
	assert(not a.stage_root.visible)
	print("STREETSCAPE_OK ",tested," looks, ",trees," trees, ",fronts.size()," street batches")
	for voice in root.find_children("*","AudioStreamPlayer",true,false):voice.stop()
	g.queue_free()
	await create_timer(.17).timeout
	quit()
