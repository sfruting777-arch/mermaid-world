extends "res://reef_04.gd"

var dust: MultiMeshInstance3D
var dust_origins: Array[Vector3] = []
var tails: Array[Node3D] = []

func _ready() -> void:
	super._ready()
	var env: Environment
	var sun: DirectionalLight3D
	for child in get_children():
		if child is WorldEnvironment:
			env = child.environment
		elif child is DirectionalLight3D:
			sun = child
	if env != null:
		env.background_color = Color(0.025,0.24,0.38)
		env.ambient_light_color = Color(0.44,0.68,0.83)
		env.ambient_light_energy = 0.55
		env.fog_light_color = Color(0.035,0.31,0.45)
		env.fog_density = 0.055
	if sun != null:
		sun.light_color = Color(1.0,0.93,0.79)
		sun.light_energy = 0.88
	# Replace the material, not the tested terrain geometry.
	sand.shader.code = """shader_type spatial;
varying vec3 wp;
void vertex(){
 VERTEX.y += 0.20*sin(VERTEX.x*0.46)*cos(VERTEX.z*0.37)+0.10*sin(VERTEX.z*0.95+VERTEX.x*0.3);
 wp=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz;
}
float caustic(vec2 p){
 vec2 q=p+0.45*vec2(sin(p.y*1.7+TIME*0.37),cos(p.x*1.4-TIME*0.28));
 vec2 g=abs(sin(q+vec2(sin(q.y*2.0),cos(q.x*1.6))*0.44));
 return pow(1.0-min(g.x,g.y),12.0);
}
void fragment(){
 vec2 p=wp.xz;
 float ripple=sin(p.y*9.0+sin(p.x*1.8)*2.2+sin(p.y*0.6)*1.4);
 float grain=fract(sin(dot(floor(p*65.0),vec2(12.9898,78.233)))*43758.5453);
 float patches=sin(p.x*0.8+sin(p.y*0.5))*cos(p.y*0.65);
 float light=caustic(p*2.0)*0.65+caustic(p*3.1+vec2(2.0,1.0))*0.35;
 ALBEDO=mix(vec3(0.32,0.31,0.24),vec3(0.72,0.61,0.43),0.65+ripple*0.075+patches*0.12+grain*0.07);
 EMISSION=vec3(0.48,0.83,0.78)*light*0.44;
 ROUGHNESS=0.94;
}"""
	plant.shader.code = """shader_type spatial;
render_mode cull_disabled;
void vertex(){
 float h=clamp(VERTEX.y/2.6,0.0,1.0);
 VERTEX.x *= sin(h*3.14159)*0.85+0.12;
 VERTEX.x += sin(TIME*1.35+VERTEX.y*1.8+MODEL_MATRIX[3].x)*h*h*0.8;
 VERTEX.z += cos(TIME*0.8+VERTEX.y)*h*h*0.25;
}
void fragment(){
 ALBEDO=mix(vec3(0.025,0.17,0.12),vec3(0.16,0.45,0.23),UV.y);
 ROUGHNESS=0.8;
}"""
	rng.seed=5192
	build_cliffs()
	build_surface()
	build_light_shafts()
	build_dust()
	for f in fish:
		if f.get_child_count()>1:
			tails.append(f.get_child(1) as Node3D)

func build_cliffs() -> void:
	var stone := SphereMesh.new()
	stone.radial_segments=24
	stone.rings=15
	var mat := shader_material("""shader_type spatial;
varying vec3 p;
void vertex(){
 p=VERTEX;
 VERTEX *= 1.0+0.14*sin(VERTEX.x*13.0+VERTEX.y*7.0)*cos(VERTEX.z*9.0)+0.08*cos(VERTEX.y*19.0);
}
void fragment(){
 float layers=sin(p.y*22.0+sin(p.x*11.0+p.z*8.0)*1.8);
 float moss=smoothstep(0.15,0.65,p.y+sin(p.x*12.0)*0.2);
 ALBEDO=mix(vec3(0.16,0.21,0.25),vec3(0.39,0.35,0.28),0.5+layers*0.18);
 ALBEDO=mix(ALBEDO,vec3(0.10,0.28,0.25),moss*0.4);
 ROUGHNESS=0.95;
}""")
	for side in [-1,1]:
		for i in range(8):
			var x := float(side)*rng.randf_range(9.5,19.0)
			var z := -float(i)*4.5-1.0
			var n := mesh_at(stone,Vector3(x,1.8,z),mat)
			n.scale=Vector3(rng.randf_range(5,9),rng.randf_range(5,12),rng.randf_range(5,10))
			n.rotation.y=rng.randf_range(0,TAU)
	var coral_mesh := SphereMesh.new()
	coral_mesh.radial_segments=12
	coral_mesh.rings=8
	var palette := [material(Color(0.92,0.34,0.30)),material(Color(0.58,0.23,0.63)),material(Color(0.94,0.58,0.30))]
	for i in range(22):
		var side := -1.0 if i%2==0 else 1.0
		var p := Vector3(side*rng.randf_range(4.5,10.0),0.2,rng.randf_range(-25,5))
		var cm: Material=palette[i%3]
		for j in range(5):
			var n := mesh_at(coral_mesh,p+Vector3(rng.randf_range(-0.65,0.65),rng.randf_range(0.15,0.55),rng.randf_range(-0.65,0.65)),cm)
			n.scale=Vector3(0.8,rng.randf_range(0.7,1.6),0.65)

func build_surface() -> void:
	var m := shader_material("""shader_type spatial;
render_mode unshaded,cull_disabled;
varying vec3 wp;
void vertex(){
 VERTEX.y+=0.22*sin(VERTEX.x*0.7+TIME*0.7)+0.17*cos(VERTEX.z*0.9-TIME*0.5);
 wp=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz;
}
void fragment(){
 vec2 p=wp.xz;
 float wave=sin(p.x*1.8+sin(p.y*1.2+TIME*0.6)*1.5+TIME*0.7);
 float wave2=cos(p.y*2.1+sin(p.x*1.3-TIME*0.4)*1.6);
 float rim=pow(1.0-abs(wave+wave2)*0.5,9.0);
 float pool=exp(-length((p-vec2(-7.0,-9.0))*0.095));
 ALBEDO=mix(vec3(0.025,0.24,0.38),vec3(0.21,0.72,0.79),0.25+pool*0.42+wave*0.08);
 ALBEDO+=vec3(0.37,0.60,0.58)*rim*0.5;
}""")
	var plane := PlaneMesh.new()
	plane.size=Vector2(130,130)
	plane.subdivide_width=64
	plane.subdivide_depth=64
	var n := mesh_at(plane,Vector3(0,17.5,0),m)
	n.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func build_light_shafts() -> void:
	var mat := shader_material("""shader_type spatial;
render_mode unshaded,cull_disabled,blend_add,depth_draw_never,shadows_disabled;
void fragment(){
 float edge=pow(max(0.0,sin(UV.x*3.14159)),3.0);
 float fade=smoothstep(0.0,0.12,UV.y)*(1.0-smoothstep(0.12,1.0,UV.y));
 float shimmer=0.82+0.18*sin(TIME*0.55+UV.y*9.0);
 ALBEDO=vec3(0.38,0.72,0.84);
 ALPHA=edge*fade*shimmer*0.095;
}""")
	var plane := PlaneMesh.new()
	plane.orientation=PlaneMesh.FACE_Z
	plane.size=Vector2(1.0,19.0)
	for i in range(7):
		var p := Vector3(-7.0+float(i)*2.5,8.0,-6.0-float(i)*2.4)
		for j in range(2):
			var n := mesh_at(plane,p,mat)
			n.scale.x=1.8+float(i%3)*0.8
			n.rotation_degrees=Vector3(13.0,float(j)*90.0,-17.0)
			n.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func build_dust() -> void:
	var tiny := SphereMesh.new()
	tiny.radius=0.025
	tiny.height=0.05
	tiny.radial_segments=6
	tiny.rings=4
	var m := StandardMaterial3D.new()
	m.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color=Color(0.46,0.69,0.73)
	tiny.material=m
	var mm := MultiMesh.new()
	mm.transform_format=MultiMesh.TRANSFORM_3D
	mm.mesh=tiny
	mm.instance_count=120
	for i in range(mm.instance_count):
		var p := Vector3(rng.randf_range(-22,22),rng.randf_range(0.6,16),rng.randf_range(-33,13))
		dust_origins.append(p)
		mm.set_instance_transform(i,Transform3D(Basis.IDENTITY,p))
	dust=MultiMeshInstance3D.new()
	dust.multimesh=mm
	dust.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(dust)

func _process(delta: float) -> void:
	super._process(delta)
	for i in range(tails.size()):
		tails[i].rotation.y=sin(elapsed*7.0+float(i)*0.8)*0.55
	if dust != null:
		for i in range(dust_origins.size()):
			var p := dust_origins[i]+Vector3(sin(elapsed*0.22+i)*0.45,sin(elapsed*0.17+i*2.0)*0.3,cos(elapsed*0.19+i)*0.4)
			dust.multimesh.set_instance_transform(i,Transform3D(Basis.IDENTITY,p))
