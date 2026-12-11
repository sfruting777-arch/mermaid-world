extends "res://reef_21.gd"

const LINER_MODEL := "res://reef_22_liner.glb"
const LINER_CENTER := Vector3(10.5, WATERLINE, -96.0)
const LINER_HEADING := -0.49
const NIGHT_FINISHES := {
	"Keel": Color("#171c27"),
	"BootStripe": Color("#553642"),
	"MidnightHull": Color("#344a61"),
	"HullTrim": Color("#8796a5"),
	"DeckTeak": Color("#5d504b"),
	"Ivory": Color("#8799aa"),
	"ShellEdge": Color("#9dabb8"),
	"Glass": Color("#30445b"),
	"Rail": Color("#8599a9"),
	"TenderWhite": Color("#8793a1"),
	"TenderTop": Color("#9a674f"),
	"Funnel": Color("#8999a7"),
	"FunnelCap": Color("#374a5e"),
	"Mast": Color("#a3b0bd"),
	"PortholeLit": Color("#ffc486"),
	"CabinGold": Color("#ffdaa0"),
	"CabinAmber": Color("#eda65f"),
	"NavigationGreen": Color("#7bdfaa"),
	"NavigationRed": Color("#f37561"),
	"MastLight": Color("#fff0cf"),
}
const NIGHT_EMISSION := {
	"PortholeLit": 0.66,
	"CabinGold": 1.0,
	"CabinAmber": 0.81,
	"NavigationGreen": 1.08,
	"NavigationRed": 1.08,
	"MastLight": 1.24,
}

var liner_finishes: Dictionary = {}

func build_distant_ship() -> void:
	var gltf := GLTFDocument.new()
	var state := GLTFState.new()
	if not FileAccess.file_exists(LINER_MODEL):
		push_warning("Reef 22: missing liner GLB; using Reef 21 ship.")
		super.build_distant_ship()
		return
	if gltf.append_from_buffer(FileAccess.get_file_as_bytes(LINER_MODEL), "", state) != OK:
		push_warning("Reef 22: could not load liner GLB; using Reef 21 ship.")
		super.build_distant_ship()
		return
	distant_ship = gltf.generate_scene(state)
	if distant_ship == null:
		super.build_distant_ship()
		return
	distant_ship.name = "DistantPassengerLiner"
	distant_ship.position = LINER_CENTER
	distant_ship.rotation.y = LINER_HEADING
	distant_ship.visible = false
	add_child(distant_ship)

	var finish := Shader.new()
	finish.code = """shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled;
uniform vec3 day_color : source_color;
uniform vec3 night_color : source_color;
uniform float night_mix = 0.0;
uniform float bulb = 0.0;
uniform float glass = 0.0;
varying vec3 world_position;
varying vec3 world_normal;

void vertex() {
 world_position = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
 world_normal = normalize(MODEL_NORMAL_MATRIX * NORMAL);
}

void fragment() {
 vec3 normal = normalize(world_normal);
 if (!FRONT_FACING) {
  normal = -normal;
 }
 vec3 sun = normalize(vec3(-0.35, 0.88, -0.32));
 vec3 moon = normalize(vec3(0.45, 0.55, -0.70));
 vec3 sky_fill = normalize(vec3(0.35, 0.75, 0.55));
 vec3 toward_camera = normalize(CAMERA_POSITION_WORLD - world_position);
 float facing = max(dot(normal, toward_camera), 0.0);
 float rim = pow(1.0 - facing, 2.5);
 float sun_fill = 0.55 + 0.44 * max(dot(normal, sun), 0.0);
 float moon_fill = 0.56 + 0.24 * max(dot(normal, moon), 0.0)
                         + 0.14 * max(dot(normal, sky_fill), 0.0);
 float above_water = smoothstep(17.46, 18.05, world_position.y);
 float sun_glint = pow(max(dot(normal, normalize(sun + toward_camera)), 0.0), 20.0);
 vec3 day_shade = day_color * sun_fill + glass * sun_glint * vec3(0.15, 0.22, 0.29);
 vec3 night_shade = night_color * moon_fill + rim * vec3(0.014, 0.023, 0.038);
 vec3 hull = mix(day_shade, night_shade, night_mix) * mix(0.67, 1.0, above_water);
 ALBEDO = mix(hull, night_color * 0.52, step(0.1, bulb) * night_mix);
 EMISSION = night_color * bulb * night_mix;
}
"""
	for node in distant_ship.find_children("*", "MeshInstance3D", true, false):
		var part := node as MeshInstance3D
		part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		for index in range(part.mesh.get_surface_count()):
			var original := part.get_active_material(index) as StandardMaterial3D
			if original == null:
				continue
			var label := original.resource_name
			var material: ShaderMaterial = liner_finishes.get(label)
			if material == null:
				material = ShaderMaterial.new()
				material.shader = finish
				material.set_shader_parameter("day_color", original.albedo_color)
				material.set_shader_parameter("night_color", NIGHT_FINISHES.get(label, original.albedo_color))
				material.set_shader_parameter("bulb", NIGHT_EMISSION.get(label, 0.0))
				material.set_shader_parameter("glass", 1.0 if label == "Glass" else 0.0)
				liner_finishes[label] = material
			part.set_surface_override_material(index, material)

func update_night_lights() -> void:
	if liner_finishes.is_empty():
		super.update_night_lights()
		return
	if night17 != last_night_mix:
		for material in fish20_mats:
			material.set_shader_parameter("night_glow", night17)
		for material in liner_finishes.values():
			material.set_shader_parameter("night_mix", night17)
		last_night_mix = night17

	var afloat := camera.position.y > WATERLINE
	distant_ship.visible = afloat
	if afloat:
		var drift := 2.15 * sin(fish20_clock * 0.065)
		distant_ship.position = LINER_CENTER + Vector3(drift, 0.045 * sin(fish20_clock * 0.8), drift * 0.43)
		distant_ship.rotation.x = 0.013 * sin(fish20_clock * 0.68)
		distant_ship.rotation.z = 0.005 * sin(fish20_clock * 0.54)
	if surface17_material != null:
		surface17_material.set_shader_parameter("liner_afloat", afloat)
		surface17_material.set_shader_parameter("ship_waterline", Vector2(distant_ship.position.x, distant_ship.position.z))
