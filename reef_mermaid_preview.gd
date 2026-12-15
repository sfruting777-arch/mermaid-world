extends "res://reef_23.gd"

# Only this scene changes the Reef camera. Original numbered scenes remain untouched.
var swimmer: Node3D
var pose_pivot: Node3D
var swim_clip: AnimationPlayer
var follow_camera: Camera3D
var side_view := false
var side_button: Button
var view_mix := 0.0
var pace := 0.0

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
	var layer := CanvasLayer.new()
	layer.layer = 13
	add_child(layer)
	var controls := Control.new()
	layer.add_child(controls)
	controls.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	controls.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var caption := Label.new()
	caption.text = "REEF 23 / MERMAID PLAYTEST"
	caption.position = Vector2(24, 59)
	caption.mouse_filter = Control.MOUSE_FILTER_IGNORE
	caption.add_theme_font_size_override("font_size", 14)
	caption.add_theme_color_override("font_color", Color("#b8eef4"))
	controls.add_child(caption)
	side_button = Button.new()
	controls.add_child(side_button)
	side_button.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	side_button.offset_left = -160
	side_button.offset_right = -16
	side_button.offset_top = 145
	side_button.offset_bottom = 187
	side_button.text = "SIDE VIEW"
	side_button.focus_mode = Control.FOCUS_NONE
	side_button.mouse_filter = Control.MOUSE_FILTER_IGNORE
	update_mermaid_view(0.0)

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
	model.scale = Vector3.ONE * 1.85
	pose_pivot.add_child(model)
	return true

func _input(event: InputEvent) -> void:
	if side_button != null:
		if event is InputEventScreenTouch and event.pressed and not event.canceled and side_button.get_global_rect().has_point(event.position):
			toggle_side_view()
			get_viewport().set_input_as_handled()
			return
		if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed and not OS.has_feature("mobile") and side_button.get_global_rect().has_point(event.position):
			toggle_side_view()
			get_viewport().set_input_as_handled()
			return
		if event is InputEventKey and event.keycode == KEY_V and event.pressed and not event.echo:
			toggle_side_view()
			get_viewport().set_input_as_handled()
			return
	super._input(event)

func toggle_side_view() -> void:
	side_view = not side_view
	side_button.text = "FOLLOW VIEW" if side_view else "SIDE VIEW"

func _process(delta: float) -> void:
	super._process(delta)
	if swimmer != null:
		update_mermaid_view(delta)

func update_mermaid_view(delta: float) -> void:
	var on_surface := camera.position.y > 17.45
	var speed := clampf(velocity.length() / 4.5, 0.0, 1.0)
	pace = lerpf(pace, speed, 1.0 - exp(-5.0 * delta))
	swim_clip.speed_scale = lerpf(0.48, 1.16, pace)
	swimmer.position = camera.position + Vector3.DOWN * (0.40 if not on_surface else 0.80)
	swimmer.position.y = clampf(swimmer.position.y, 1.05, 17.22)
	var tilt := clampf(pitch, -0.66, 0.66) * lerpf(0.30, 0.90, pace)
	swimmer.basis = Basis.from_euler(Vector3(tilt, yaw, 0))
	# The source rig is standing with +Y toward the head. Roll the entire rig
	# into a forward swimming pose without touching its bone animation.
	pose_pivot.basis = Basis(Vector3.UP, PI) * Basis(Vector3.RIGHT, lerpf(1.23, 1.48, pace))
	view_mix = lerpf(view_mix, 1.0 if side_view else 0.0, 1.0 - exp(-6.0 * delta))
	var horizontal := Basis(Vector3.UP, yaw)
	var orbit := horizontal * (Basis(Vector3.UP, view_mix * 1.30) * Vector3(0.64, 0.90, 2.80))
	if on_surface:
		orbit.y = 2.25
	follow_camera.position = swimmer.position + orbit
	var target := swimmer.position + horizontal * Vector3(0, 0.02, lerpf(-1.48, -0.11, view_mix))
	target.y += tan(pitch) * lerpf(2.10, 0.21, view_mix)
	follow_camera.look_at(target)
	follow_camera.fov = clampf(camera.fov - 8.0, 43.0, 76.0)
