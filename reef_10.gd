extends "res://reef_09.gd"

# Reef 10 keeps the established reef, fish, camera, and controls intact while
# replacing only the water and underwater-light presentation.
var tropical_sun: DirectionalLight3D
var plankton: MultiMeshInstance3D
var plankton_seeds: Array[Vector3] = []
var tropical_time := 0.0

func _ready() -> void:
	super._ready()
	for child in get_children():
		if child is WorldEnvironment:
			var env: Environment = child.environment
			env.background_color = Color(0.025, 0.38, 0.52)
			env.ambient_light_color = Color(0.66, 0.9, 0.94)
			env.ambient_light_energy = 0.62
			env.fog_light_color = Color(0.06, 0.55, 0.66)
			env.fog_density = 0.021
		elif child is DirectionalLight3D:
			tropical_sun = child
			tropical_sun.light_color = Color(1.0, 0.96, 0.84)
			tropical_sun.light_energy = 1.02
	# Reef 09 bubbles are retained but reduced to a more natural scale.
	for i in range(bubble_sizes.size()):
		bubble_sizes[i] *= 0.72
	upgrade_bubbles()
	upgrade_caustics()
	replace_light_shafts()
	build_plankton()

func build_surface() -> void:
	var mat := shader_material("""shader_type spatial;
render_mode unshaded,cull_disabled;
varying vec3 world_position;

float hash21(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453123);
}
float value_noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash21(i), hash21(i + vec2(1.0, 0.0)), f.x), mix(hash21(i + vec2(0.0, 1.0)), hash21(i + vec2(1.0, 1.0)), f.x), f.y);
}
float ripples(vec2 p) {
	vec2 warp = vec2(value_noise(p * 0.17 + TIME * 0.025), value_noise(p.yx * 0.21 - TIME * 0.021)) - 0.5;
	p += warp * 1.7;
	float broad = 0.105 * sin(dot(p, vec2(0.91, 0.42)) * 0.72 - TIME * 0.62);
	broad += 0.071 * sin(dot(p, vec2(-0.31, 0.95)) * 1.43 - TIME * 0.93);
	broad += 0.043 * sin(dot(p, vec2(0.63, -0.78)) * 2.37 - TIME * 1.37);
	float fine = 0.019 * sin(dot(p, vec2(0.82, 0.57)) * 6.4 - TIME * 2.1);
	fine += 0.014 * sin(dot(p, vec2(-0.48, 0.88)) * 9.7 - TIME * 2.7);
	return broad + fine;
}
vec3 bahamas_sky(vec3 d) {
	float horizon = clamp(d.y * 0.5 + 0.5, 0.0, 1.0);
	vec3 sky = mix(vec3(0.43, 0.76, 0.85), vec3(0.91, 0.98, 0.96), pow(horizon, 0.62));
	vec3 sun_direction = normalize(vec3(-0.34, 0.86, -0.38));
	float sun = max(dot(d, sun_direction), 0.0);
	return sky + vec3(0.72, 0.58, 0.32) * pow(sun, 24.0) + vec3(1.0, 0.98, 0.88) * pow(sun, 150.0);
}
void vertex() {
	VERTEX.y += ripples(VERTEX.xz);
	world_position = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}
void fragment() {
	vec2 p = world_position.xz;
	float eps = 0.18;
	float h_l = ripples(p - vec2(eps, 0.0));
	float h_r = ripples(p + vec2(eps, 0.0));
	float h_d = ripples(p - vec2(0.0, eps));
	float h_u = ripples(p + vec2(0.0, eps));
	vec3 normal = normalize(vec3(h_l - h_r, 2.0 * eps, h_d - h_u));
	vec3 to_eye = normalize(CAMERA_POSITION_WORLD - world_position);
	if (dot(normal, to_eye) < 0.0) { normal = -normal; }
	float cos_theta = clamp(dot(normal, to_eye), 0.0, 1.0);
	vec3 reflected = reflect(-to_eye, normal);
	vec3 transmitted = refract(-to_eye, normal, 1.333);
	float fresnel = 0.0204 + 0.9796 * pow(1.0 - cos_theta, 5.0);
	float distance_to_surface = length(CAMERA_POSITION_WORLD - world_position);
	float deep_water = smoothstep(9.0, 48.0, distance_to_surface);
	vec3 clear_water = mix(vec3(0.16, 0.73, 0.76), vec3(0.018, 0.31, 0.47), deep_water);
	vec3 refracted_color = mix(bahamas_sky(normalize(transmitted + vec3(0.0, 0.0001, 0.0))), clear_water, 0.42 + deep_water * 0.38);
	vec3 reflected_color = bahamas_sky(reflected);
	vec3 color = mix(refracted_color, reflected_color, fresnel);
	vec3 sun_direction = normalize(vec3(-0.34, -0.86, -0.38));
	float silver = pow(max(dot(reflected, sun_direction), 0.0), 52.0);
	float sparkle = pow(max(dot(reflected, sun_direction), 0.0), 145.0);
	float micro = value_noise(p * 8.5 + TIME * 0.15);
	color += vec3(0.56, 0.69, 0.7) * silver * (0.12 + micro * 0.14);
	color += vec3(0.9, 0.97, 0.96) * sparkle * 0.24;
	ALBEDO = color;
}""")
	var plane := PlaneMesh.new()
	plane.size = Vector2(130, 130)
	plane.subdivide_width = 84
	plane.subdivide_depth = 84
	var surface := mesh_at(plane, Vector3(0, 17.5, 0), mat)
	surface.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func upgrade_bubbles() -> void:
	if bubble_batch == null or bubble_batch.multimesh == null:
		return
	bubble_batch.multimesh.mesh.material = shader_material("""shader_type spatial;
render_mode unshaded,blend_mix,depth_draw_never,cull_back;
void fragment() {
	float rim = pow(1.0 - clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0), 2.1);
	float highlight = pow(max(dot(normalize(NORMAL), normalize(vec3(-0.3, 0.82, 0.46))), 0.0), 26.0);
	ALBEDO = mix(vec3(0.18, 0.62, 0.72), vec3(0.94, 1.0, 0.98), clamp(rim + highlight, 0.0, 1.0));
	ALPHA = rim * 0.38 + highlight * 0.24;
}""")

func upgrade_caustics() -> void:
	if sand != null:
		sand.shader.code = """shader_type spatial;
varying vec3 wp;
float hash21(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float caustic(vec2 p) {
	p += vec2(sin(p.y * 1.37 + TIME * 0.43), cos(p.x * 1.19 - TIME * 0.31)) * 0.43;
	vec2 cell = abs(fract(p) - 0.5);
	float web = 1.0 - smoothstep(0.055, 0.19, min(cell.x, cell.y));
	return web * web;
}
void vertex() {
	VERTEX.y += 0.20 * sin(VERTEX.x * 0.46) * cos(VERTEX.z * 0.37) + 0.10 * sin(VERTEX.z * 0.95 + VERTEX.x * 0.3);
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}
void fragment() {
	vec2 p = wp.xz;
	float grain = hash21(floor(p * 78.0));
	float dune = sin(p.x * 0.43 + sin(p.y * 0.31)) * cos(p.y * 0.58);
	float light = caustic(p * 0.72) * 0.58 + caustic(p * 1.21 + vec2(0.31, 0.72)) * 0.42;
	vec3 sand_color = mix(vec3(0.49, 0.42, 0.28), vec3(0.93, 0.84, 0.61), 0.59 + dune * 0.12 + grain * 0.06);
	ALBEDO = sand_color;
	EMISSION = vec3(0.50, 0.87, 0.78) * light * 0.48;
	ROUGHNESS = 0.93;
}"""
	if reef_stone != null:
		reef_stone.shader.code = """shader_type spatial;
varying vec3 local_p;
varying vec3 wp;
void vertex() {
	local_p = VERTEX;
	float shape = sin(VERTEX.x * 17.0 + VERTEX.y * 8.0) * cos(VERTEX.z * 13.0);
	VERTEX *= 1.0 + 0.11 * shape + 0.09 * sin(VERTEX.y * 7.0 + VERTEX.z * 4.0);
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}
float caustic(vec2 p) {
	p += vec2(sin(p.y * 1.37 + TIME * 0.43), cos(p.x * 1.19 - TIME * 0.31)) * 0.43;
	vec2 c = abs(fract(p) - 0.5);
	return pow(1.0 - smoothstep(0.06, 0.2, min(c.x, c.y)), 2.0);
}
void fragment() {
	float grain = sin(local_p.x * 13.0) * sin(local_p.z * 12.0 + local_p.y * 9.0);
	vec3 rock = mix(vec3(0.11, 0.20, 0.23), vec3(0.46, 0.42, 0.31), 0.5 + grain * 0.24);
	float algae = smoothstep(0.25, 0.75, sin(wp.y * 1.9 + wp.x * 0.4));
	rock = mix(rock, vec3(0.08, 0.28, 0.23), algae * 0.22);
	ALBEDO = rock;
	EMISSION = vec3(0.38, 0.78, 0.69) * caustic(wp.xz * 0.72) * 0.22;
	ROUGHNESS = 0.91;
}"""
	if coral_batch != null and coral_batch.multimesh != null:
		coral_batch.multimesh.mesh.material = shader_material("""shader_type spatial;
varying vec3 wp;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
float caustic(vec2 p) {
	p += vec2(sin(p.y * 1.37 + TIME * 0.43), cos(p.x * 1.19 - TIME * 0.31)) * 0.43;
	vec2 c = abs(fract(p) - 0.5);
	return pow(1.0 - smoothstep(0.06, 0.2, min(c.x, c.y)), 2.0);
}
void fragment() {
	ALBEDO = COLOR.rgb;
	EMISSION = vec3(0.42, 0.82, 0.73) * caustic(wp.xz * 0.72) * 0.2;
	ROUGHNESS = 0.72;
}""")

func replace_light_shafts() -> void:
	# The old straight bands are an effect-only layer, so replace them with a few
	# wider, softly broken shafts rather than adding expensive volumetric passes.
	for child in get_children():
		if child is MeshInstance3D and child.mesh is PlaneMesh and child.position.y > 6.0 and child.position.y < 12.0:
			child.queue_free()
	var ray_material := shader_material("""shader_type spatial;
render_mode unshaded,cull_disabled,blend_add,depth_draw_never,shadows_disabled;
void fragment() {
	float edge = pow(sin(UV.x * 3.14159), 2.4);
	float breakup = 0.48 + 0.30 * sin(UV.y * 13.0 + TIME * 0.52) + 0.18 * sin(UV.x * 19.0 - UV.y * 7.0 + TIME * 0.71);
	float fade = smoothstep(0.0, 0.13, UV.y) * (1.0 - smoothstep(0.2, 1.0, UV.y));
	ALBEDO = vec3(0.36, 0.75, 0.81);
	ALPHA = edge * max(breakup, 0.0) * fade * 0.075;
}""")
	var ray := PlaneMesh.new()
	ray.orientation = PlaneMesh.FACE_Z
	ray.size = Vector2(2.6, 17.5)
	for i in range(5):
		var shaft := mesh_at(ray, Vector3(-6.8 + float(i) * 3.35, 8.2, -5.5 - float(i) * 3.2), ray_material)
		shaft.rotation_degrees = Vector3(14.0, float(i % 2) * 90.0, -14.0 + float(i) * 2.0)
		shaft.scale.x = 0.8 + float(i % 3) * 0.2
		shaft.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func build_plankton() -> void:
	var mote := SphereMesh.new()
	mote.radius = 0.018
	mote.height = 0.036
	mote.radial_segments = 6
	mote.rings = 4
	mote.material = shader_material("""shader_type spatial;
render_mode unshaded,blend_mix,depth_draw_never,cull_disabled;
void fragment() { ALBEDO = vec3(0.75, 0.94, 0.92); ALPHA = 0.18; }
""")
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = mote
	mm.instance_count = 72
	for i in range(mm.instance_count):
		var p := Vector3(rng.randf_range(-18.0, 18.0), rng.randf_range(0.8, 14.5), rng.randf_range(-28.0, 9.0))
		plankton_seeds.append(p)
		mm.set_instance_transform(i, Transform3D(Basis.IDENTITY, p))
	plankton = MultiMeshInstance3D.new()
	plankton.multimesh = mm
	plankton.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	plankton.custom_aabb = AABB(Vector3(-35, -2, -45), Vector3(70, 25, 70))
	add_child(plankton)

func _process(delta: float) -> void:
	super._process(delta)
	tropical_time += delta
	if tropical_sun != null:
		tropical_sun.light_energy = 0.98 + sin(tropical_time * 0.47) * 0.035 + sin(tropical_time * 1.13) * 0.018
	if plankton != null and plankton.multimesh != null:
		for i in range(plankton_seeds.size()):
			var seed := plankton_seeds[i]
			var drift := Vector3(sin(tropical_time * 0.22 + float(i) * 1.7) * 0.34, sin(tropical_time * 0.31 + float(i)) * 0.22, cos(tropical_time * 0.19 + float(i) * 0.61) * 0.28)
			plankton.multimesh.set_instance_transform(i, Transform3D(Basis.IDENTITY, seed + drift))
