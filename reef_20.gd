extends "res://reef_19.gd"

const FISH20_FILE = "res://Meshy_AI_tropical_fish_20250519_texture.glb"
var fish20_nodes: Array[Node3D] = []
var fish20_mats: Array[ShaderMaterial] = []
var fish20_clock := 0.0

func _ready() -> void:
	super._ready()
	var doc := GLTFDocument.new()
	var state := GLTFState.new()
	if not FileAccess.file_exists(FISH20_FILE):
		push_warning("Reef 20: missing fish GLB; upload it to the repository root.")
		return
	var err := doc.append_from_buffer(FileAccess.get_file_as_bytes(FISH20_FILE),"",state)
	if err != OK:
		push_warning("Reef 20: GLB import failed: "+str(err))
		return
	var model := doc.generate_scene(state)
	if model == null:
		return
	var source := find_fish20_mesh(model)
	if source == null:
		model.free()
		return
	var shared_mesh: Mesh = source.mesh
	var original := source.get_active_material(0) as StandardMaterial3D
	if original == null or original.albedo_texture == null:
		model.free()
		push_warning("Reef 20: fish texture missing.")
		return
	var texture20: Texture2D = original.albedo_texture
	var shader20 := Shader.new()
	shader20.code="""shader_type spatial;
render_mode cull_disabled;
uniform sampler2D skin : source_color, filter_linear_mipmap, repeat_disable;
uniform float phase = 0.0;
uniform float night_glow = 0.0;
void vertex(){
 // Fish nose points along +Z, tail along -Z.
 float w=smoothstep(0.35,1.85,1.0-VERTEX.z);
 float t=TIME*5.4+phase-VERTEX.z*3.4;
 VERTEX.x+=0.17*w*w*sin(t);
 float slope=-0.17*w*w*3.4*cos(t);
 NORMAL=normalize(vec3(NORMAL.x,NORMAL.y,NORMAL.z-slope*NORMAL.x));
}
void fragment(){
 ALBEDO=texture(skin,UV).rgb;
 float markings=smoothstep(0.14,0.68,max(ALBEDO.r,max(ALBEDO.g,ALBEDO.b)));
 EMISSION=ALBEDO*night_glow*mix(0.08,0.35,markings);
 ROUGHNESS=0.76;
 SPECULAR=0.24;
}
"""
	for i in range(5):
		var root := Node3D.new()
		root.name="TropicalFish"+str(i+1)
		add_child(root)
		var instance := MeshInstance3D.new()
		instance.mesh=shared_mesh
		root.add_child(instance)
		var m := ShaderMaterial.new()
		m.shader=shader20
		m.set_shader_parameter("skin",texture20)
		m.set_shader_parameter("phase",float(i)*1.7)
		instance.material_override=m
		instance.scale=Vector3.ONE*(0.32+float(i%3)*0.035)
		instance.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		fish20_nodes.append(root)
		fish20_mats.append(m)
	model.free()
	update_fish20()

func find_fish20_mesh(n: Node) -> MeshInstance3D:
	if n is MeshInstance3D:
		return n as MeshInstance3D
	for child in n.get_children():
		var found := find_fish20_mesh(child)
		if found != null:
			return found
	return null

func route20(t: float,i: int) -> Vector3:
	var phase := t+float(i)*0.20
	return Vector3(sin(phase)*5.0+float(i%2)*0.65,4.5+sin(phase*1.5)*0.6+float(i%3)*0.32,-5.0+cos(phase)*3.7-float(i%2)*0.35)

func update_fish20() -> void:
	for i in range(fish20_nodes.size()):
		var t := fish20_clock*0.27
		var p := route20(t,i)
		var d := (route20(t+0.025,i)-p).normalized()
		var actor := fish20_nodes[i]
		actor.position=p
		actor.rotation.y=atan2(d.x,d.z)
		actor.rotation.x=-asin(clampf(d.y,-0.6,0.6))
		actor.rotation.z=sin(fish20_clock*2.7+float(i))*0.045

func _process(delta: float) -> void:
	super._process(delta)
	fish20_clock+=delta
	update_fish20()
