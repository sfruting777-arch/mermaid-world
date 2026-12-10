extends Node3D

var rng := RandomNumberGenerator.new()
var fish: Array[Node3D] = []
var camera: Camera3D
var elapsed := 0.0
var sand: ShaderMaterial
var plant: ShaderMaterial

func material(c: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = 0.78
	return m

func shader_material(source: String) -> ShaderMaterial:
	var s := Shader.new()
	s.code = source
	var m := ShaderMaterial.new()
	m.shader = s
	return m

func mesh_at(mesh: Mesh, pos: Vector3, mat: Material, parent: Node3D = null) -> MeshInstance3D:
	var n := MeshInstance3D.new()
	n.mesh = mesh
	n.material_override = mat
	if parent == null:
		parent = self
	parent.add_child(n)
	n.position = pos
	return n

func _ready() -> void:
	rng.seed = 7021
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.025, 0.25, 0.34)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.53, 0.88, 0.92)
	env.ambient_light_energy = 0.65
	env.fog_enabled = true
	env.fog_light_color = Color(0.045, 0.38, 0.46)
	env.fog_density = 0.042
	var world := WorldEnvironment.new()
	world.environment = env
	add_child(world)
	var sun := DirectionalLight3D.new()
	add_child(sun)
	sun.rotation_degrees = Vector3(-58, -35, 0)
	sun.light_color = Color(0.83, 0.98, 0.91)
	sun.light_energy = 1.15
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 45.0
	sand = shader_material("""shader_type spatial;
varying vec3 wp;
void vertex(){
 VERTEX.y += 0.20*sin(VERTEX.x*0.46)*cos(VERTEX.z*0.37)+0.10*sin(VERTEX.z*0.95+VERTEX.x*0.3);
 wp=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz;
}
void fragment(){
 vec2 p=wp.xz;
 float ripple=sin(p.y*12.0+sin(p.x*2.3)*1.6);
 float grain=fract(sin(dot(floor(p*95.0),vec2(12.9898,78.233)))*43758.5453);
 vec2 q=p*1.5;
 float a=sin(q.x+sin(q.y*1.2+TIME*0.55)*1.4+TIME*0.3);
 float b=sin(q.y*1.3+sin(q.x*1.4-TIME*0.4)*1.7);
 float c=pow(1.0-smoothstep(0.0,0.23,abs(a+b)),2.0);
 ALBEDO=mix(vec3(0.38,0.44,0.36),vec3(0.83,0.74,0.49),0.63+ripple*0.12+grain*0.12);
 EMISSION=vec3(0.37,0.68,0.61)*c*0.42;
 ROUGHNESS=0.94;
}""")
	var floor_mesh := PlaneMesh.new()
	floor_mesh.size = Vector2(130,130)
	floor_mesh.subdivide_width = 160
	floor_mesh.subdivide_depth = 160
	mesh_at(floor_mesh,Vector3.ZERO,sand)
	plant = shader_material("""shader_type spatial;
render_mode cull_disabled;
uniform vec4 tint : source_color = vec4(0.05,0.46,0.29,1.0);
void vertex(){ VERTEX.x += sin(TIME*1.4+VERTEX.y*1.7+MODEL_MATRIX[3].x)*VERTEX.y*0.18; }
void fragment(){ ALBEDO=tint.rgb*(0.65+UV.y*0.45); ROUGHNESS=0.76; }""")
	var rock_mat := shader_material("""shader_type spatial;
varying vec3 p;
void vertex(){p=VERTEX; VERTEX *= 1.0+0.09*sin(VERTEX.x*8.0+VERTEX.y*6.0)*cos(VERTEX.z*7.0);}
void fragment(){float v=sin(p.x*13.0)*sin(p.z*12.0+p.y*9.0); ALBEDO=mix(vec3(0.16,0.23,0.23),vec3(0.44,0.40,0.32),0.5+0.35*v); ROUGHNESS=0.92;}""")
	var rock := SphereMesh.new()
	rock.radial_segments = 18
	rock.rings = 12
	for i in range(48):
		var x := rng.randf_range(-22,22)
		if absf(x)<2.5: x += 5.0
		var z := rng.randf_range(-32,6)
		var n := mesh_at(rock,Vector3(x,0.25,z),rock_mat)
		var s := rng.randf_range(0.6,3.7)
		n.scale=Vector3(s,rng.randf_range(0.5,1.1)*s,s*rng.randf_range(0.7,1.3))
		n.rotation.y=rng.randf_range(0,TAU)
	var blade := PlaneMesh.new()
	blade.size = Vector2(0.32,2.6)
	blade.orientation = PlaneMesh.FACE_Z
	blade.subdivide_depth = 12
	blade.center_offset = Vector3(0,1.3,0)
	for i in range(54):
		var p := Vector3(rng.randf_range(-19,19),0,rng.randf_range(-30,5))
		if absf(p.x)<2.5: continue
		for j in range(4):
			var n := mesh_at(blade,p+Vector3(rng.randf_range(-0.35,0.35),0,rng.randf_range(-0.35,0.35)),plant)
			n.rotation.y=rng.randf_range(0,TAU)
			n.scale=Vector3(rng.randf_range(0.6,1.3),rng.randf_range(0.45,1.4),1)
	var colors := [Color(0.91,0.27,0.28),Color(0.75,0.24,0.53),Color(0.95,0.56,0.20)]
	for i in range(24):
		var p := Vector3(rng.randf_range(-15,15),0.1,rng.randf_range(-24,3))
		if absf(p.x)<2.0: continue
		var m := material(colors[i%3])
		for j in range(5):
			var end := p+Vector3(rng.randf_range(-0.8,0.8),rng.randf_range(0.5,1.6),rng.randf_range(-0.7,0.7))
			branch(p,end,0.10,m)
			for k in range(2):
				branch(end.lerp(p,0.35),end+Vector3(rng.randf_range(-0.4,0.4),0.38,rng.randf_range(-0.4,0.4)),0.055,m)
	var body := SphereMesh.new()
	body.radial_segments=12
	body.rings=8
	var gold := material(Color(0.95,0.72,0.20))
	for i in range(22):
		var f := Node3D.new()
		add_child(f)
		var b := mesh_at(body,Vector3.ZERO,gold,f)
		b.scale=Vector3(0.65,0.28,0.18)
		var tail := mesh_at(body,Vector3(-0.38,0,0),gold,f)
		tail.scale=Vector3(0.12,0.34,0.05)
		fish.append(f)
	camera=Camera3D.new()
	add_child(camera)
	camera.position=Vector3(0,3.2,10)
	camera.look_at(Vector3(0,1.5,-10))
	camera.fov=72
	camera.current=true
	var layer := CanvasLayer.new()
	add_child(layer)
	var label := Label.new()
	layer.add_child(label)
	label.position=Vector2(20,16)
	label.text="MERMAID WORLD  /  REEF 03"
	label.add_theme_font_size_override("font_size",22)
	label.modulate=Color(0.8,0.95,0.95,0.9)

func branch(a: Vector3,b: Vector3,r: float,m: Material) -> void:
	var cylinder := CylinderMesh.new()
	cylinder.top_radius=r*0.48
	cylinder.bottom_radius=r
	cylinder.height=a.distance_to(b)
	cylinder.radial_segments=7
	var n := mesh_at(cylinder,(a+b)*0.5,m)
	n.quaternion=Quaternion(Vector3.UP,(b-a).normalized())

func _process(delta: float) -> void:
	elapsed+=delta
	for i in range(fish.size()):
		var t := elapsed*0.38+float(i)*0.27
		var f := fish[i]
		f.position=Vector3(sin(t)*7.5+sin(float(i)*3.1)*1.4,2.6+sin(t*1.7+i)*0.7,-9.0+cos(t)*5.0)
		f.rotation.y=atan2(sin(t)*5.0,cos(t)*7.5)
	camera.position.x=sin(elapsed*0.15)*1.3
	camera.look_at(Vector3(0,1.6,-10))
