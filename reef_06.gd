extends "res://reef_05.gd"

var swim_fins: Array[Node3D] = []
var lagoon_palette: Array[Material] = []

func _ready() -> void:
	super._ready()
	for child in get_children():
		if child is WorldEnvironment:
			var e: Environment = child.environment
			e.background_color=Color(0.025,0.40,0.53)
			e.fog_light_color=Color(0.045,0.58,0.65)
			e.fog_density=0.026
			e.ambient_light_color=Color(0.72,0.91,1.0)
			e.ambient_light_energy=0.68
		elif child is DirectionalLight3D:
			child.light_color=Color(1.0,0.97,0.86)
			child.light_energy=1.12
	sand.shader.code="""shader_type spatial;
varying vec3 wp;
void vertex(){
 VERTEX.y+=0.20*sin(VERTEX.x*0.46)*cos(VERTEX.z*0.37)+0.10*sin(VERTEX.z*0.95+VERTEX.x*0.3);
 wp=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz;
}
float cell(vec2 p){
 vec2 q=p+vec2(sin(p.y*1.8+TIME*0.48),cos(p.x*1.5-TIME*0.39))*0.53;
 float a=abs(sin(q.x+sin(q.y*1.3)*0.7));
 float b=abs(sin(q.y+cos(q.x*1.2)*0.65));
 return pow(1.0-min(a,b),17.0);
}
void fragment(){
 vec2 p=wp.xz;
 float r=sin(p.y*9.0+sin(p.x*1.3)*2.0+sin(p.y*0.45)*1.6);
 float grain=fract(sin(dot(floor(p*52.0),vec2(12.9898,78.233)))*43758.5453);
 float patch=sin(p.x*0.49)*cos(p.y*0.55);
 float ca=cell(p*2.1)*0.72+cell(p*3.4+vec2(1.7,2.4))*0.28;
 ALBEDO=mix(vec3(0.43,0.39,0.29),vec3(0.87,0.79,0.59),0.67+r*0.08+patch*0.10+grain*0.05);
 EMISSION=vec3(0.60,0.87,0.77)*ca*0.65;
 ROUGHNESS=0.93;
}"""
	rebuild_fish()

func build_surface() -> void:
	var mat := shader_material("""shader_type spatial;
render_mode unshaded,cull_disabled;
varying vec3 wp;
void vertex(){
 VERTEX.y+=0.23*sin(VERTEX.x*0.65+TIME*0.8)+0.16*cos(VERTEX.z*0.83-TIME*0.57);
 wp=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz;
}
void fragment(){
 vec2 p=wp.xz;
 float a=sin(p.x*1.6+sin(p.y*1.1+TIME*0.55)*1.4+TIME*0.62);
 float b=cos(p.y*1.9+sin(p.x*1.3-TIME*0.38)*1.5);
 float crest=pow(max(0.0,1.0-abs(a+b)*0.5),12.0);
 float pool=exp(-length((p-vec2(-7.0,-9.0))*0.065));
 vec3 n=normalize(vec3(0.22*cos(p.x*0.65+TIME*0.8),1.0,-0.20*sin(p.y*0.83-TIME*0.57)));
 vec3 eye=normalize(CAMERA_POSITION_WORLD-wp);
 float grazing=pow(1.0-clamp(abs(dot(n,eye)),0.0,1.0),3.0);
 float glitter=pow(max(0.0,0.5+0.5*a*b),18.0)*pool;
 ALBEDO=mix(vec3(0.06,0.46,0.59),vec3(0.42,0.89,0.91),0.30+pool*0.38);
 ALBEDO=mix(ALBEDO,vec3(0.055,0.33,0.45),grazing*0.55);
 ALBEDO+=vec3(0.40,0.65,0.60)*crest*0.48+vec3(0.75,0.72,0.48)*glitter*0.55;
}""")
	var plane := PlaneMesh.new()
	plane.size=Vector2(130,130)
	plane.subdivide_width=80
	plane.subdivide_depth=80
	var n := mesh_at(plane,Vector3(0,17.5,0),mat)
	n.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func fish_skin(kind: int) -> ShaderMaterial:
	var m := shader_material("""shader_type spatial;
varying vec3 p;
uniform int kind=0;
void vertex(){p=VERTEX;}
void fragment(){
 float back=smoothstep(-0.25,0.45,p.y);
 float stripe=smoothstep(0.35,0.65,sin(p.x*24.0+p.y*2.0));
 float scales=pow(max(0.0,sin(p.x*95.0+sin(p.y*80.0)*0.8)*cos(p.y*85.0)),4.0);
 vec3 c=vec3(0.75,0.81,0.79);
 if(kind==0){
  c=mix(vec3(0.86,0.88,0.80),vec3(0.13,0.38,0.50),back);
  c=mix(c,vec3(0.10,0.32,0.38),stripe*0.23);
 }else if(kind==1){
  c=mix(vec3(0.95,0.75,0.22),vec3(0.05,0.27,0.73),back);
  c=mix(c,vec3(0.03,0.12,0.30),stripe*0.48);
 }else{
  c=vec3(0.93,0.32,0.07);
  float band=max(1.0-smoothstep(0.075,0.115,abs(p.x-0.18)),1.0-smoothstep(0.065,0.105,abs(p.x+0.22)));
  c=mix(c,vec3(0.96,0.93,0.78),band);
 }
 ALBEDO=c+scales*0.065;
 ROUGHNESS=0.35;
 METALLIC=0.10;
}""")
	m.set_shader_parameter("kind",kind)
	return m

func fin_mesh(points: PackedVector3Array) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in range(1,points.size()-1):
		st.add_vertex(points[0])
		st.add_vertex(points[i])
		st.add_vertex(points[i+1])
	st.generate_normals()
	return st.commit()

func rebuild_fish() -> void:
	tails.clear()
	var skin: Array[Material]=[fish_skin(0),fish_skin(1),fish_skin(2)]
	var fin_colors: Array[Color]=[Color(0.27,0.48,0.54),Color(0.13,0.39,0.82),Color(0.92,0.35,0.10)]
	var fins: Array[Material]=[]
	for c in fin_colors:
		var m := material(c)
		m.cull_mode=BaseMaterial3D.CULL_DISABLED
		fins.append(m)
	var body_mesh := SphereMesh.new()
	body_mesh.radial_segments=24
	body_mesh.rings=14
	var eye_mesh := SphereMesh.new()
	eye_mesh.radial_segments=10
	eye_mesh.rings=6
	var dark := material(Color(0.014,0.025,0.035))
	var iris := material(Color(0.72,0.63,0.33))
	var tail_mesh := fin_mesh(PackedVector3Array([Vector3.ZERO,Vector3(-0.35,0.23,0),Vector3(-0.26,0,0),Vector3(-0.35,-0.23,0)]))
	var dorsal := fin_mesh(PackedVector3Array([Vector3(-0.30,0.10,0),Vector3(-0.15,0.32,0),Vector3(0.16,0.13,0)]))
	var pelvic := fin_mesh(PackedVector3Array([Vector3(-0.20,-0.11,0),Vector3(-0.29,-0.24,0),Vector3(0.05,-0.12,0)]))
	var pec := fin_mesh(PackedVector3Array([Vector3(0.10,0,0),Vector3(-0.20,-0.13,0.18),Vector3(-0.10,0.04,0.08)]))
	for i in range(fish.size()):
		var f := fish[i]
		for child in f.get_children():
			f.remove_child(child)
			child.queue_free()
		var k := i%3
		var body := mesh_at(body_mesh,Vector3.ZERO,skin[k],f)
		body.scale=Vector3(0.92,0.39 if k!=1 else 0.52,0.23)
		var pivot := Node3D.new()
		f.add_child(pivot)
		pivot.position=Vector3(-0.40,0,0)
		mesh_at(tail_mesh,Vector3.ZERO,fins[k],pivot)
		swim_fins.append(pivot)
		mesh_at(dorsal,Vector3.ZERO,fins[k],f)
		mesh_at(pelvic,Vector3.ZERO,fins[k],f)
		for side in [-1,1]:
			var s := float(side)
			var e := mesh_at(eye_mesh,Vector3(0.27,0.055,s*0.089),iris,f)
			e.scale=Vector3(0.10,0.10,0.07)
			var pupil := mesh_at(eye_mesh,Vector3(0.28,0.055,s*0.118),dark,f)
			pupil.scale=Vector3(0.057,0.057,0.035)
			var fin := mesh_at(pec,Vector3(0.02,-0.035,s*0.10),fins[k],f)
			fin.scale.z=s
		f.scale=Vector3.ONE*(0.75+float(i%5)*0.16)

func _process(delta: float) -> void:
	super._process(delta)
	for i in range(fish.size()):
		var t := elapsed*0.32+float(i/3)*0.22
		var group := i%3
		var phase := float(group)*2.094
		var f := fish[i]
		var x := sin(t+phase)* (5.0+float(group)*1.6)
		var z := cos(t+phase)* (4.0+float(group)*0.9)-10.0
		f.position=Vector3(x+sin(float(i)*3.7)*0.8,2.0+float(group)*1.0+sin(t*1.7+i)*0.35,z)
		f.rotation.y=atan2(sin(t+phase)*(4.0+float(group)*0.9),cos(t+phase)*(5.0+float(group)*1.6))
		if i<swim_fins.size():
			swim_fins[i].rotation.y=sin(elapsed*9.0+float(i)*0.82)*0.65
