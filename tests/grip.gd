extends SceneTree
# Test the two palm markers on each skeleton at the ends of the aiming arc.
var art
func _initialize():call_deferred("run")
func run():
	art=load("res://art.gd").new(root)
	var rig=load("res://rig.gd").new(self)
	var worst=0.
	var poses=0
	for model in 8:
		var actor=art.person(model)
		root.add_child(actor)
		var ap=actor.get_meta("ap")
		var sk=actor.get_meta("sk")
		var gun=actor.get_meta("gun")
		ap.play("Walk")
		for w in 3:
			for state in [0,1,2]:
				for i in 36:
					ap.advance(.033)
					rig.hold(actor,w,state,.033,lerpf(-.72,.59,(i-9)/26.))
					if i<9 or not state:continue
					for j in 2:
						var wrist=sk.global_transform*sk.get_bone_global_pose(sk.find_bone("mixamorig_"+["Right","Left"][j]+"Hand"))
						var target=Vector3(.021,-.054,.004) if j==0 else (Vector3(-.028,-.076,.007) if not w else Vector3(-.017,-.015,-.335 if w==1 else -.306))
						var error=(wrist*Vector3(.073,.024,0)).distance_to(gun.to_global(target))
						worst=maxf(worst,error)
						poses+=1
		actor.free()
	print("GRIP ",poses," maximum error ",worst)
	assert(worst<.001)
	print("GRIP_OK")
	quit()
