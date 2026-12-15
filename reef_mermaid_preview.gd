extends "res://reef_23.gd"

const CHARACTER_SCALE := 2.65
const HAIR_MOON_MASK = preload("res://mermaid-test/hair_moon_mask.png")
const FOLLOW := 0
const ORBIT := 1
const FACE := 2

var swimmer: Node3D
var pose_pivot: Node3D
var swim_clip: AnimationPlayer
var mermaid_rig: Skeleton3D
var head_bone := -1
var moon_materials: Array[StandardMaterial3D] = []
var follow_camera: Camera3D
var orbit_button: Button
var face_button: Button
var mode_hint: Label
var view_mode := FOLLOW
var view_mix := 0.0
var face_mix := 0.0
var orbit_yaw := 1.15
var orbit_pitch := 0.12
var shown_yaw := 0.0
var shown_pitch := 0.0
var pace := 0.0
var stroke_clock := 0.0
var body_heading := 0.0
var body_elevation := 0.0
var has_position_sample := false
var previous_swim_position := Vector3.ZERO
var swim_motion := Vector3.ZERO
var surface_blend := 0.0

func _ready() -> void:
	super._ready()
	if not load_mermaid_for_preview():
		push_error("Reef Mermaid: could not load Swim_loop")
		return
	camera.position = Vector3(0.0, 5.2, 4.0)
	follow_camera = Camera3D.new()
	follow_camera.near = 0.10
	add_child(follow_camera)
	follow_camera.make_current()
	if dog_status != null:
		dog_status.hide()
	var layer := CanvasLayer.new()
	layer.layer = 13
	add_child(layer)
	var controls := Control.new()
	layer.add_child(controls)
	controls.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	controls.mouse_filter = Control.MOUSE_FILTER_IGNORE
	mode_hint = Label.new()
	mode_hint.position = Vector2(24, 57)
	mode_hint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	mode_hint.add_theme_font_size_override("font_size", 14)
	mode_hint.add_theme_color_override("font_color", Color("#b8eef4"))
	controls.add_child(mode_hint)
	orbit_button = make_inspect_button(controls, 145.0)
	face_button = make_inspect_button(controls, 194.0)
	set_view_mode(FOLLOW)
	body_heading = yaw
	update_mermaid_view(0.0)

func make_inspect_button(controls: Control, offset: float) -> Button:
	var button := Button.new()
	controls.add_child(button)
	button.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	button.offset_left = -160
	button.offset_right = -16
	button.offset_top = offset
	button.offset_bottom = offset + 42.0
	button.focus_mode = Control.FOCUS_NONE
	button.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return button

func load_mermaid_for_preview() -> bool:
	var bytes := PackedByteArray()
	for part in range(33):
		var path := "res://mermaid-test/swim-%02d" % part
		if not FileAccess.file_exists(path):
			return false
		bytes.append_array(FileAccess.get_file_as_bytes(path))
	var doc := GLTFDocument.new()
	var state := GLTFState.new()
	if doc.append_from_buffer(bytes, "", state) != OK:
		return false
	var model := doc.generate_scene(state)
	if model == null:
		return false
	for found in model.find_children("*", "AnimationPlayer", true, false):
		var player := found as AnimationPlayer
		for clip in player.get_animation_list():
			if String(clip).contains("Swim"):
				swim_clip = player
				player.get_animation(clip).loop_mode = Animation.LOOP_LINEAR
				player.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
				player.play(clip)
				break
		if swim_clip != null:
			break
	if swim_clip == null:
		model.free()
		return false
	swimmer = Node3D.new()
	swimmer.name = "PlayableMermaid"
	add_child(swimmer)
	pose_pivot = Node3D.new()
	swimmer.add_child(pose_pivot)
	model.name = "RiggedMermaid"
	model.scale = Vector3.ONE * CHARACTER_SCALE
	pose_pivot.add_child(model)
	for found in model.find_children("*", "Skeleton3D", true, false):
		mermaid_rig = found as Skeleton3D
		break
	if mermaid_rig != null:
		head_bone = mermaid_rig.find_bone("Head")
		bake_small_arm_strokes(swim_clip.get_animation(swim_clip.current_animation))
		swim_clip.clear_caches()
	for found in model.find_children("*", "MeshInstance3D", true, false):
		var mesh := found as MeshInstance3D
		if mesh.mesh == null:
			continue
		for index in range(mesh.mesh.get_surface_count()):
			var original := mesh.get_active_material(index) as StandardMaterial3D
			if original == null:
				continue
			var material := original.duplicate() as StandardMaterial3D
			material.emission_enabled = true
			material.emission_operator = BaseMaterial3D.EMISSION_OP_MULTIPLY
			material.emission_texture = HAIR_MOON_MASK
			material.emission = Color("#9ebeff")
			material.emission_energy_multiplier = 0.0
			mesh.set_surface_override_material(index, material)
			moon_materials.append(material)
	return true

func _input(event: InputEvent) -> void:
	if orbit_button != null:
		if event is InputEventScreenTouch and event.pressed and not event.canceled:
			if handle_view_button(event.position):
				get_viewport().set_input_as_handled()
				return
		if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed and not OS.has_feature("mobile"):
			if handle_view_button(event.position):
				get_viewport().set_input_as_handled()
				return
		if event is InputEventKey and event.pressed and not event.echo:
			if event.keycode == KEY_V or event.keycode == KEY_F:
				var next := ORBIT if event.keycode == KEY_V else FACE
				set_view_mode(FOLLOW if view_mode == next else next)
				get_viewport().set_input_as_handled()
				return
	super._input(event)

func handle_view_button(point: Vector2) -> bool:
	if orbit_button.get_global_rect().has_point(point):
		set_view_mode(FOLLOW if view_mode == ORBIT else ORBIT)
		return true
	if face_button.get_global_rect().has_point(point):
		set_view_mode(FOLLOW if view_mode == FACE else FACE)
		return true
	return false

func set_view_mode(next: int) -> void:
	view_mode = next
	if next != FOLLOW:
		release_stick()
	if next == ORBIT:
		orbit_yaw = 1.15
		orbit_pitch = 0.12
	elif next == FACE:
		orbit_yaw = PI
		orbit_pitch = 0.0
	orbit_button.text = "СЗАДИ" if view_mode == ORBIT else "ОБЗОР 360°"
	face_button.text = "СЗАДИ" if view_mode == FACE else "ЛИЦО"
	mode_hint.text = "V4 · Наклони взгляд и плыви вперёд" if view_mode == FOLLOW else "Проведи пальцем, чтобы обойти русалку"

func update_stick(point: Vector2) -> void:
	super.update_stick(point)
	var amount := hud.stick.length()
	hud.stick = hud.stick.normalized() * clampf((amount - 0.12) / 0.88, 0.0, 1.0)

func drag(id: int, point: Vector2) -> void:
	if view_mode == FOLLOW or roles.get(id) != "look":
		var old_pitch := pitch
		super.drag(id, point)
		if roles.get(id) == "look":
			# Keep the depth response predictable, without near-vertical steering.
			pitch = clampf(old_pitch + (pitch - old_pitch) * 0.85, -0.94, 0.94)
		return
	var old: Vector2 = fingers.get(id, point)
	for other in fingers:
		if other != id and roles.get(other) == "look":
			super.drag(id, point)
			return
	fingers[id] = point
	var motion := point - old
	orbit_yaw = wrapf(orbit_yaw - motion.x * 0.008, -PI, PI)
	orbit_pitch = clampf(orbit_pitch + motion.y * 0.005, -0.66, 0.78)

func _process(delta: float) -> void:
	super._process(delta)
	if swimmer != null:
		update_mermaid_view(delta)

func bake_small_arm_strokes(clip: Animation) -> void:
	# The imported arm tracks are flat. Author bounded absolute keyframes
	# from their original values once; never stack per-frame bone offsets.
	var root := swim_clip.get_node_or_null(swim_clip.root_node)
	if root == null:
		return
	var rig_path := String(root.get_path_to(mermaid_rig))
	for bone_name in ["UpperArm_L", "Forearm_L", "Hand_L", "UpperArm_R", "Forearm_R", "Hand_R"]:
		var bone := mermaid_rig.find_bone(bone_name)
		if bone < 0:
			continue
		var path := NodePath(rig_path + ":" + bone_name)
		var track := clip.find_track(path, Animation.TYPE_ROTATION_3D)
		var original := mermaid_rig.get_bone_pose_rotation(bone)
		if track < 0:
			track = clip.add_track(Animation.TYPE_ROTATION_3D)
			clip.track_set_path(track, path)
		elif clip.track_get_key_count(track) > 0:
			original = clip.track_get_key_value(track, 0)
		var amplitude := deg_to_rad(3.0)
		var phase_offset := PI if bone_name.ends_with("_R") else 0.0
		if bone_name.begins_with("UpperArm_"):
			amplitude = deg_to_rad(5.0)
		elif bone_name.begins_with("Forearm_"):
			amplitude = deg_to_rad(7.0)
			phase_offset -= 0.6
		else:
			phase_offset -= 0.9
		var rest_basis := mermaid_rig.get_bone_global_rest(bone).basis.orthonormalized()
		var axis := (rest_basis.inverse() * Vector3.RIGHT).normalized()
		var count := clip.track_get_key_count(track)
		for key in range(count - 1, -1, -1):
			clip.track_remove_key(track, key)
		for sample in range(25):
			var fraction := float(sample) / 24.0
			var angle := sin(TAU * fraction + phase_offset) * amplitude
			var pose := (original * Quaternion(axis, angle)).normalized()
			clip.rotation_track_insert_key(track, clip.length * fraction, pose)

func update_mermaid_view(delta: float) -> void:
	var frame_blend := 1.0 - exp(-6.0 * delta)
	var surface_amount := smoothstep(17.0, 18.12, camera.position.y)
	surface_blend = lerpf(surface_blend, surface_amount, frame_blend)
	var motion := Vector3.ZERO
	if delta > 0.0 and has_position_sample:
		motion = ((camera.position - previous_swim_position) / delta).limit_length(4.8)
	previous_swim_position = camera.position
	has_position_sample = true
	swim_motion = swim_motion.lerp(motion, frame_blend)
	var speed := clampf(swim_motion.length() / 4.5, 0.0, 1.0)
	var planar := Vector2(swim_motion.x, swim_motion.z)
	if planar.length() > 0.22:
		body_heading = lerp_angle(body_heading, atan2(-planar.x, -planar.y), 1.0 - exp(-9.0 * delta))
	var desired_elevation := 0.0
	if swim_motion.length() > 0.16:
		desired_elevation = clampf(atan2(swim_motion.y, planar.length()), -1.31, 1.12)
	body_elevation = lerpf(body_elevation, desired_elevation, 1.0 - exp(-8.0 * delta))
	pace = lerpf(pace, speed, frame_blend)
	stroke_clock += delta
	view_mix = lerpf(view_mix, 0.0 if view_mode == FOLLOW else 1.0, frame_blend)
	face_mix = lerpf(face_mix, 1.0 if view_mode == FACE else 0.0, frame_blend)
	shown_yaw = lerp_angle(shown_yaw, orbit_yaw if view_mode != FOLLOW else 0.0, frame_blend)
	shown_pitch = lerpf(shown_pitch, orbit_pitch if view_mode != FOLLOW else 0.0, frame_blend)

	var underwater_center := clampf(camera.position.y - 0.37, 1.15, 16.93)
	swimmer.position = Vector3(camera.position.x, lerpf(underwater_center, 17.23, surface_blend), camera.position.z)
	# The model's head axis is local +Y. Rotate that axis into the swim
	# direction first, then ease toward the upright pose at the surface.
	var diving := smoothstep(0.15, 0.90, -swim_motion.y)
	var upright := surface_blend * (1.0 - diving)
	var elevation := lerpf(body_elevation + lerpf(0.16, 0.0, pace), 1.36, upright)
	swimmer.basis = Basis(Vector3.UP, body_heading) * Basis(Vector3.RIGHT, elevation)
	pose_pivot.basis = Basis(Vector3.UP, PI) * Basis(Vector3.RIGHT, PI * 0.5)
	swim_clip.speed_scale = lerpf(0.50, 1.15, pace)
	swim_clip.advance(delta)
	for material in moon_materials:
		material.emission_energy_multiplier = night17 * surface_blend * (0.30 + 0.025 * sin(stroke_clock * 1.3))

	var heading := Basis(Vector3.UP, lerp_angle(yaw, body_heading, view_mix))
	var follow := Vector3(0.55, 0.95 - sin(pitch) * 1.45, 3.85)
	var globe := Basis(Vector3.UP, shown_yaw) * Vector3(0, 3.49 * sin(shown_pitch) + 0.25, 3.49 * cos(shown_pitch))
	var center := swimmer.position
	var target := center + heading * Vector3(0, 0.10 + sin(pitch) * 0.92, -0.68)
	target = target.lerp(center + Vector3.UP * 0.08, view_mix)
	var offset := heading * follow.lerp(globe, view_mix)
	offset.y += surface_blend * 0.48
	var view_pos := center + offset
	var head := center + pose_pivot.global_basis.y.normalized() * 1.03
	if mermaid_rig != null and head_bone >= 0:
		head = mermaid_rig.to_global(mermaid_rig.get_bone_global_pose(head_bone).origin)
		head += pose_pivot.global_basis.y.normalized() * 0.13
	# Face inspection moves a little in front of and below the head while diving.
	var face_angle := Basis(Vector3.UP, shown_yaw)
	var face_offset := heading * (face_angle * Vector3(0, lerpf(-0.43, 0.10, surface_blend) + shown_pitch * 0.58, 1.58))
	view_pos = view_pos.lerp(head + face_offset, face_mix)
	target = target.lerp(head, face_mix)
	view_pos.y = maxf(view_pos.y, 0.56)
	if surface_blend > 0.80:
		view_pos.y = maxf(view_pos.y, 17.68)
	follow_camera.position = view_pos
	follow_camera.look_at(target)
	follow_camera.fov = lerpf(clampf(camera.fov - 7.0, 43.0, 76.0), 43.0, face_mix)
