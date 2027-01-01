extends RefCounted

# Left hand in millimetres, relative to the glass.
const SKIN=["bc8060","e4ae92","b67a5e","ebb49b","e7ac87","825037","cb9679","a97053","e9b89d"]
static func curve(a,rows,color):
	var prev=[]
	for row in rows:
		var ring=[]
		for j in 17:
			var t=TAU*j/16.
			var n=Vector3(cos(t),0,sin(t))
			var v=(Vector3(row[0],row[1],row[2])+Vector3(n.x*row[3],0,n.z*row[4]))*.001
			ring.append([v,n])
			if prev and j:
				a.mesh.set_color(color)
				for k in [prev[j-1],prev[j],ring[j],prev[j-1],ring[j],ring[j-1]]:
					a.mesh.set_normal(k[1])
					a.mesh.add_vertex(k[0])
		prev=ring
static func build(g,device):
	var a=g.art
	var tone=Color(SKIN[g.avatar])
	var nail=tone.lerp(Color("ffddd0"),.4)
	curve(a,[[-149,-210,12,52,36],[-106,-154,3,44,31],[-76,-113,-14,34,26],[-57,-89,-24,31,22],[-44,-74,-30,34,19],[-36,-60,-32,38,20],[-23,-39,-34,46,22],[-17,-19,-31,49,20],[-13,3,-30,44,17],[-12,14,-28,37,14],[-16,22,-29,24,7],[-17,24,-29,4,3]],tone)
	curve(a,[[-58,-88,-21,23,17],[-58,-68,-13,19,17],[-58,-48,-5,15,16],[-60,-31,0,13,14],[-60,-15,4,11,12],[-59,-6,7,10,10],[-58,-1,8,10,10],[-56,6,9,10,9],[-55,13,9,9,8],[-54,17,9,7,7],[-54,20,9,2,2]],tone)
	a.blob(Vector3(-.055,.009,.017),Vector3(.0066,.008,.0016),nail,18)
	for i in 4:
		var y=.016-i*.021
		var reach=[.054,.056,.055,.052][i]
		var r=.0098-.00049*i
		var first=Vector3(.019,y-.004,-.029)
		var knuckle=Vector3(reach,y,-.014)
		a.link(first,knuckle,r,tone,12)
		a.blob(knuckle,Vector3.ONE*r,tone,14)
		a.link(knuckle,Vector3(reach,y,.001),r*.94,tone,14)
		a.blob(Vector3(reach,y,.001),Vector3(r*.96,r*.95,r*1.1),tone,16)
		a.blob(Vector3(reach+.002,y,.010),Vector3(.0051,.0055,.0013),nail,14)
	var hand=a.part(device)
	hand.name="CloseGrip"
	var mat=ShaderMaterial.new()
	mat.shader=Shader.new()
	mat.shader.code="""shader_type spatial;
render_mode unshaded,cull_disabled;
void fragment(){
	vec3 n=normalize(NORMAL);
	float key=dot(n,normalize(vec3(-.6,.7,.56)));
	float sheen=pow(max(0.,dot(n,normalize(vec3(-.42,.51,.745)))),13.);
	float wrap=smoothstep(-.86,.94,key);
	ALBEDO=COLOR.rgb*mix(vec3(.56,.44,.42),vec3(1.09,1.08,1.04),wrap)+.075*sheen;
}"""
	hand.material_override=mat
	hand.cast_shadow=0
	return hand
