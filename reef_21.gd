extends "res://reef_20.gd"

const WATERLINE := 17.5
const SHIP_POSITION := Vector3(13.0, WATERLINE, -87.0)

var distant_ship: Node3D
var hull_material: ShaderMaterial
var deck_material: ShaderMaterial
var trim_material: ShaderMaterial
var glass_material: ShaderMaterial
var cabin_lights: ShaderMaterial
var mast_light: ShaderMaterial
var last_night_mix := -1.0

func _ready() -> void:
	super._ready()
	build_distant_ship()
	update_night_lights()

func build_distant_ship() -> void:
	distant_ship = Node3D.new()
	distant_ship.name = "DistantPassengerShip"
	distant_ship.position = SHIP_POSITION
	distant_ship.visible = false
	add_child(distant_ship)

	var finish := Shader.new()
	finish.code = """shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled;
uniform vec3 day_color : source_color;
uniform vec3 night_color : source_color;
uniform float night_mix = 0.0;
uniform float night_emission = 0.0;
void fragment() {
 ALBEDO = mix(day_color, night_color, night_mix);
 EMISSION = night_color * night_emission * night_mix;
}
"""
	hull_material = ship_finish(finish, Color("#243f53"), Color("#172638"))
	deck_material = ship_finish(finish, Color("#bcc9cf"), Color("#314459"))
	trim_material = ship_finish(finish, Color("#476377"), Color("#23354a"))
	glass_material = ship_finish(finish, Color("#335a71"), Color("#7d755e"))
	cabin_lights = ship_finish(finish, Color("#6a8590"), Color("#ffe2a1"), 0.12)
	mast_light = ship_finish(finish, Color("#dde6e8"), Color("#fff4d5"), 0.32)

	var hull := SurfaceTool.new()
	hull.begin(Mesh.PRIMITIVE_TRIANGLES)
	# Each section gives its lengthwise position, half-width, and deck height.
	var sections := [
		Vector3(-12.0, 0.65, 1.42), Vector3(-10.1, 2.05, 1.45),
		Vector3(6.9, 2.15, 1.58), Vector3(10.6, 1.43, 1.84),
		Vector3(13.0, 0.05, 2.25),
	]
	for i in range(sections.size() - 1):
		var a: Vector3 = sections[i]
		var b: Vector3 = sections[i + 1]
		for side in [-1.0, 1.0]:
			var upper_a := Vector3(a.x, a.z, a.y * side)
			var upper_b := Vector3(b.x, b.z, b.y * side)
			var lower_a := Vector3(a.x, -0.45, a.y * side * 0.67)
			var lower_b := Vector3(b.x, -0.45, b.y * side * 0.67)
			for point in [upper_a, lower_a, lower_b, upper_a, lower_b, upper_b,
					upper_a, upper_b, Vector3(b.x, b.z, 0), upper_a, Vector3(b.x, b.z, 0), Vector3(a.x, a.z, 0)]:
				hull.add_vertex(point)
	var stern: Vector3 = sections[0]
	for point in [Vector3(stern.x, stern.z, stern.y), Vector3(stern.x, stern.z, -stern.y),
			Vector3(stern.x, -0.45, -stern.y * 0.67), Vector3(stern.x, stern.z, stern.y),
			Vector3(stern.x, -0.45, -stern.y * 0.67), Vector3(stern.x, -0.45, stern.y * 0.67)]:
		hull.add_vertex(point)
	add_ship_mesh(hull.commit(), Vector3.ZERO, hull_material)

	ship_box(Vector3(0.0, 1.59, 0), Vector3(21.0, 0.18, 4.05), deck_material)
	ship_box(Vector3(-0.55, 2.35, 0), Vector3(18.2, 1.43, 3.60), deck_material)
	ship_box(Vector3(-0.45, 3.13, 0), Vector3(19.0, 0.13, 3.94), trim_material)
	ship_box(Vector3(0.55, 3.70, 0), Vector3(14.7, 1.03, 3.04), deck_material)
	ship_box(Vector3(0.65, 4.26, 0), Vector3(15.3, 0.14, 3.30), trim_material)
	ship_box(Vector3(5.25, 4.64, 0), Vector3(4.9, 0.66, 3.22), deck_material)
	ship_box(Vector3(5.53, 4.76, 0), Vector3(4.52, 0.24, 3.29), glass_material)
	ship_box(Vector3(5.25, 5.02, 0), Vector3(5.1, 0.14, 3.38), deck_material)
	ship_box(Vector3(-3.4, 4.98, 0), Vector3(1.50, 1.43, 1.30), trim_material)
	ship_box(Vector3(-3.4, 5.68, 0), Vector3(1.62, 0.24, 1.45), hull_material)
	ship_box(Vector3(5.8, 5.86, 0), Vector3(0.16, 1.65, 0.16), deck_material)
	ship_box(Vector3(5.8, 6.39, 0), Vector3(0.13, 0.12, 1.08), deck_material)
	ship_box(Vector3(5.8, 6.75, 0), Vector3(0.22, 0.24, 0.22), mast_light)

	for side in [-1.0, 1.0]:
		for x in [-5.6, -2.8]:
			var lifeboat := CapsuleMesh.new()
			lifeboat.radius = 0.24
			lifeboat.height = 2.25
			lifeboat.radial_segments = 8
			lifeboat.rings = 3
			var boat := add_ship_mesh(lifeboat, Vector3(x, 3.22, side * 1.83), trim_material)
			boat.rotation.z = PI * 0.5
		add_window_row(-8.7, 2.50, side * 1.82, 17, 1.0, Vector3(0.52, 0.37, 0.06))
		add_window_row(-6.1, 3.77, side * 1.53, 12, 1.05, Vector3(0.63, 0.36, 0.06))
		add_window_row(3.85, 4.77, side * 1.66, 4, 1.03, Vector3(0.70, 0.23, 0.06))
	ship_box(Vector3(10.95, 1.95, 0), Vector3(0.23, 0.24, 0.23), mast_light)

func ship_finish(shader: Shader, day_color: Color, night_color: Color, emission := 0.0) -> ShaderMaterial:
	var material := ShaderMaterial.new()
	material.shader = shader
	material.set_shader_parameter("day_color", day_color)
	material.set_shader_parameter("night_color", night_color)
	material.set_shader_parameter("night_emission", emission)
	return material

func add_ship_mesh(mesh: Mesh, location: Vector3, material: Material) -> MeshInstance3D:
	var part := MeshInstance3D.new()
	part.mesh = mesh
	part.position = location
	part.material_override = material
	part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	distant_ship.add_child(part)
	return part

func ship_box(location: Vector3, size: Vector3, material: Material) -> void:
	var box := BoxMesh.new()
	box.size = size
	add_ship_mesh(box, location, material)

func add_window_row(start: float, height: float, side: float, count: int, spacing: float, size: Vector3) -> void:
	var box := BoxMesh.new()
	box.size = size
	var windows := MultiMesh.new()
	windows.transform_format = MultiMesh.TRANSFORM_3D
	windows.mesh = box
	windows.instance_count = count
	for i in range(count):
		windows.set_instance_transform(i, Transform3D(Basis.IDENTITY, Vector3(start + i * spacing, height, side)))
	var row := MultiMeshInstance3D.new()
	row.multimesh = windows
	row.material_override = cabin_lights
	row.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	distant_ship.add_child(row)

func update_night_lights() -> void:
	if night17 != last_night_mix:
		for material in fish20_mats:
			material.set_shader_parameter("night_glow", night17)
		for material in [hull_material, deck_material, trim_material, glass_material, cabin_lights, mast_light]:
			material.set_shader_parameter("night_mix", night17)
		last_night_mix = night17

	distant_ship.visible = camera.position.y > WATERLINE
	if distant_ship.visible:
		distant_ship.position = SHIP_POSITION + Vector3(2.0 * sin(fish20_clock * 0.075), 0.08 * sin(fish20_clock * 0.90), 0)
		distant_ship.rotation.z = 0.008 * sin(fish20_clock * 0.68)
	if surface17_material != null:
		surface17_material.set_shader_parameter("ship_lights", night17 if distant_ship.visible else 0.0)
		surface17_material.set_shader_parameter("ship_waterline", Vector2(distant_ship.position.x, distant_ship.position.z))

func _process(delta: float) -> void:
	super._process(delta)
	update_night_lights()
