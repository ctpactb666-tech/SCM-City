extends RefCounted

# Targets in the swimmer's frame. +Y points past the head, -Z into the water.
# Each chain uses the lengths of this avatar's upper and lower limb.
static func reach(sk,space,side,names,offset,bend,digits,mix):
	var i=sk.find_bone("mixamorig_"+side+names[0])
	var j=sk.find_bone("mixamorig_"+side+names[1])
	var k=sk.find_bone("mixamorig_"+side+names[2])
	var tip=sk.find_bone("mixamorig_"+side+names[3])
	var inv=space.basis.inverse()
	var base=sk.get_bone_global_pose(i).origin
	var mid=sk.get_bone_global_pose(j).origin
	var end=sk.get_bone_global_pose(k).origin
	var l1=mid.distance_to(base)
	var l2=end.distance_to(mid)
	var dir=(inv*offset).normalized()
	var length=clampf(offset.length()*(l1+l2),absf(l1-l2)+.001,l1+l2-.001)
	var dist=(l1*l1-l2*l2+length*length)/(2.*length)
	var elbow=dir*dist+(inv*bend).slide(dir).normalized()*sqrt(maxf(.0,l1*l1-dist*dist))
	align(sk,i,j,elbow,mix)
	align(sk,j,k,dir*length-elbow,mix)
	if tip>=0:align(sk,k,tip,inv*digits,mix)
static func align(sk,id,child,target,mix):
	var bone=sk.get_bone_global_pose(id)
	var axis=sk.get_bone_global_pose(child).origin-bone.origin
	if target.length_squared()<.000001:return
	var rot=Quaternion(axis.normalized(),target.normalized())
	# Change only the local rotation. Repeated global pose decomposition can
	# accumulate shear in wrists and ankles on skinned mobile avatars.
	var parent=sk.get_bone_global_pose(sk.get_bone_parent(id)).basis.orthonormalized()
	var delta=parent.inverse()*Basis(Quaternion.IDENTITY.slerp(rot,mix))*parent
	sk.set_bone_pose_rotation(id,(delta.get_rotation_quaternion()*sk.get_bone_pose_rotation(id)).normalized())
static func curve(keys,u):
	for j in range(1,keys.size()):
		if u<=keys[j].x:
			var a=keys[j-1]
			var b=keys[j]
			return Vector3(a.y,a.z,a.w).lerp(Vector3(b.y,b.z,b.w),smoothstep(a.x,b.x,u))
	return Vector3.ZERO
# Normalised reach from the shoulder. Pull, breathe, recover, kick and glide.
const HAND=[Vector4(0,-.17,.98,-.056),Vector4(.17,.61,.73,-.17),Vector4(.32,.68,.21,-.51),Vector4(.46,-.20,-.13,-.52),Vector4(.56,-.27,.28,-.38),Vector4(.74,-.17,.98,-.056),Vector4(1.,-.17,.98,-.056)]
const ANKLE=[Vector4(0,-.05,-.998,0),Vector4(.25,-.04,-.992,.0),Vector4(.51,.29,-.39,.38),Vector4(.62,.54,-.58,.22),Vector4(.76,.46,-.88,-.02),Vector4(.9,-.05,-.998,0),Vector4(1.,-.05,-.998,0)]
static func arms(sk,space,side,s,phase,power,weight):
	var hand=curve(HAND,phase)
	var paddle=Vector3(.34+.23*sin(TAU*phase),-.3+.11*cos(TAU*phase),-.54)
	hand=paddle.lerp(hand,power)
	hand.x*=s
	var pull=smoothstep(.15,.32,phase)*(1.-smoothstep(.37,.54,phase))
	var fingers=Vector3(-s*(.14+.6*pull),.97-pull*.69,-.12-pull*.67)
	reach(sk,space,side,["Arm","ForeArm","Hand","HandMiddle1"],hand,Vector3(s,.05,.22),fingers,weight)
static func stroke(sk,space,phase,power,weight):
	for side in ["Left","Right"]:
		var s=-1. if side=="Left" else 1.
		arms(sk,space,side,s,phase,power,weight)
		var leg=curve(ANKLE,phase)
		var cycle=TAU*phase+s*PI*.5
		leg=Vector3(.19+.15*cos(cycle),-.8+.13*sin(cycle),-.19+.19*cos(cycle)).lerp(leg,power)
		leg.x*=s
		var flex=smoothstep(.3,.53,phase)*(1.-smoothstep(.64,.83,phase))
		reach(sk,space,side,["UpLeg","Leg","Foot","ToeBase"],leg,Vector3(s*.23,-.26,-1.),Vector3(s*flex*.66,-1.+.62*flex,-.1-flex*.7),weight)
