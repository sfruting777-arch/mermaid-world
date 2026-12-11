extends "res://reef_22.gd"

const CRAB_MODEL := "res://reef_23_crab.glb"

var crab_mesh: Mesh
var crab_texture_material: ShaderMaterial
var crab_floor_offset := 0.0

func spawn_crabs18() -> void:
	load_crab_model()
	super.spawn_crabs18()

func load_crab_model() -> void:
	if not FileAccess.file_exists(CRAB_MODEL):
		push_warning("Reef 23: missing reef_23_crab.glb.")
		return
	var gltf := GLTFDocument.new()
	var state := GLTFState.new()
	var result := gltf.append_from_buffer(FileAccess.get_file_as_bytes(CRAB_MODEL), "", state)
	if result != OK:
		push_warning("Reef 23: GLB import failed: " + str(result))
		return
	var model := gltf.generate_scene(state)
	if model == null:
		return
	var source := find_fish20_mesh(model)
	if source != null:
		var original := source.get_active_material(0) as StandardMaterial3D
		if original != null and original.albedo_texture != null and original.normal_texture != null:
			crab_mesh = source.mesh
			crab_floor_offset = -crab_mesh.get_aabb().position.y
			crab_texture_material = make_crab_material(original.albedo_texture, original.normal_texture)
	model.free()
	if crab_texture_material == null:
		push_warning("Reef 23: expected a textured crab mesh with a normal map.")

func make_crab_material(albedo: Texture2D, normals: Texture2D) -> ShaderMaterial:
	var surface := Shader.new()
	surface.code = """shader_type spatial;
render_mode cull_disabled;
uniform sampler2D shell_color : source_color, filter_linear_mipmap, repeat_disable;
uniform sampler2D shell_detail : hint_normal, filter_linear_mipmap, repeat_disable;
uniform float crab_phase = 0.0;

void vertex() {
 // The claws point along +Z; weight the gait toward the tips of the side legs.
 float side = sign(VERTEX.x);
 float claw = smoothstep(0.09, 0.24, VERTEX.z);
 float foot = smoothstep(0.19, 0.44, abs(VERTEX.x)) * (1.0 - claw);
 float step_wave = sin(TIME * 9.0 + VERTEX.z * 46.0 + side * 1.4 + crab_phase);
 VERTEX.x += foot * step_wave * 0.026 * side;
 VERTEX.y += foot * max(step_wave, 0.0) * 0.033;
 VERTEX.z += foot * step_wave * 0.012;
 float claw_wave = sin(TIME * 2.5 + crab_phase + side * 1.2);
 VERTEX.x += claw * claw_wave * 0.012 * side;
 VERTEX.y += claw * claw_wave * 0.018;
}

void fragment() {
 ALBEDO = texture(shell_color, UV).rgb;
 NORMAL_MAP = texture(shell_detail, UV).rgb;
 NORMAL_MAP_DEPTH = 0.58;
 ROUGHNESS = 0.73;
 SPECULAR = 0.25;
}
"""
	var material := ShaderMaterial.new()
	material.shader = surface
	material.set_shader_parameter("shell_color", albedo)
	material.set_shader_parameter("shell_detail", normals)
	return material

func install_crab_model(root: Node3D) -> bool:
	if crab_mesh == null or crab_texture_material == null:
		return false
	var model := MeshInstance3D.new()
	model.name = "MeshyCrab"
	model.mesh = crab_mesh
	model.position.y = crab_floor_offset
	model.extra_cull_margin = 0.06
	var finish := crab_texture_material.duplicate() as ShaderMaterial
	finish.set_shader_parameter("crab_phase", float(crabs18.size()) * 1.73)
	model.material_override = finish
	root.add_child(model)
	return true
