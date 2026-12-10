extends "res://reef_14.gd"

const DOG_URL = "https://raw.githubusercontent.com/sfruting777-arch/busya-pryanik-/main/Pryanik_2_rig_walk_UPLOAD.glb"
const DOG_CACHE = "user://pryanik_swim_v1.glb"
var dog_actor: Node3D
var dog_skeleton: Skeleton3D
var dog_bones: Dictionary = {}
var dog_rest: Dictionary = {}
var dog_time := 0.0
var dog_home := Vector3.ZERO
var dog_velocity := Vector3.ZERO
var dog_status: Label
var dog_request: HTTPRequest

func _ready() -> void:
	super._ready()
	var layer := CanvasLayer.new()
	layer.layer=10
	add_child(layer)
	dog_status=Label.new()
	layer.add_child(dog_status)
	dog_status.position=Vector2(24,62)
	dog_status.add_theme_font_size_override("font_size",16)
	dog_status.text="PRYANIK / Loading swimmer..."
	dog_status.mouse_filter=Control.MOUSE_FILTER_IGNORE
	if FileAccess.file_exists(DOG_CACHE):
		if install_swimmer(FileAccess.get_file_as_bytes(DOG_CACHE)):
			return
	dog_request=HTTPRequest.new()
	add_child(dog_request)
	dog_request.timeout=90.0
	dog_request.request_completed.connect(dog_downloaded)
	var error := dog_request.request(DOG_URL)
	if error != OK:
		dog_status.text="PRYANIK / Download could not start"

func dog_downloaded(result: int, response_code: int, _headers: PackedStringArray, body: PackedByteArray) -> void:
	if result!=HTTPRequest.RESULT_SUCCESS or response_code!=200:
		dog_status.text="PRYANIK / Download failed: "+str(result)+" / "+str(response_code)
		return
	if install_swimmer(body):
		var file := FileAccess.open(DOG_CACHE,FileAccess.WRITE)
		if file != null:
			file.store_buffer(body)
			file.close()

func scan_dog(node: Node) -> void:
	if node is Skeleton3D:
		dog_skeleton=node
	if node is AnimationPlayer:
		node.stop()
		node.active=false
	for child in node.get_children():
		scan_dog(child)

func dog_bounds(node: Node3D) -> AABB:
	var bounds := AABB()
	var found := false
	var queue: Array[Node]=[node]
	while not queue.is_empty():
		var item: Node=queue.pop_back()
		if item is MeshInstance3D and item.mesh != null:
			var b: AABB=node.global_transform.affine_inverse()*item.global_transform*item.get_aabb()
			bounds=b if not found else bounds.merge(b)
			found=true
		for child in item.get_children():
			queue.append(child)
	return bounds

func install_swimmer(bytes: PackedByteArray) -> bool:
	var doc := GLTFDocument.new()
	var state := GLTFState.new()
	var error := doc.append_from_buffer(bytes,"",state)
	if error != OK:
		dog_status.text="PRYANIK / GLB import error "+str(error)
		return false
	var model := doc.generate_scene(state)
	if not model is Node3D:
		if model != null:
			model.queue_free()
		dog_status.text="PRYANIK / Invalid model"
		return false
	dog_actor=Node3D.new()
	add_child(dog_actor)
	var holder := Node3D.new()
	dog_actor.add_child(holder)
	holder.add_child(model)
	scan_dog(model)
	var b := dog_bounds(holder)
	var longest := maxf(b.size.x,maxf(b.size.y,b.size.z))
	if longest>0.001:
		var factor := 1.35/longest
		holder.scale=Vector3.ONE*factor
		model.position-=b.get_center()
	# Original model faces +Z, based on its head/eye coordinates.
	holder.rotation.y=PI
	if dog_skeleton != null:
		for i in range(dog_skeleton.get_bone_count()):
			var bone_name := dog_skeleton.get_bone_name(i)
			dog_bones[bone_name]=i
			dog_rest[bone_name]=dog_skeleton.get_bone_pose_rotation(i)
	dog_home=camera.position-camera.global_transform.basis.z*5.0
	dog_home.y=clampf(dog_home.y,3.5,10.0)
	dog_actor.position=dog_home
	dog_velocity=Vector3(1.0,0.0,0.0)
	dog_status.text="PRYANIK / Free swimmer"
	return true

func dog_rotate_bone(bone_name: String, axis: Vector3, angle: float) -> void:
	if dog_skeleton==null or not dog_bones.has(bone_name):
		return
	var rest: Quaternion=dog_rest[bone_name]
	dog_skeleton.set_bone_pose_rotation(int(dog_bones[bone_name]),rest*Quaternion(axis,angle))

func _process(delta: float) -> void:
	super._process(delta)
	if not is_instance_valid(dog_actor):
		return
	dog_time+=delta
	# Independent world-space patrol. Camera is used only for initial spawn.
	var a := dog_time*0.23
	var target := dog_home+Vector3(sin(a)*5.5,sin(a*1.4)*1.2,sin(a*0.83)*4.0)
	target.y=clampf(target.y,2.4,13.0)
	var offset := target-dog_actor.position
	var desired_velocity := offset.limit_length(1.45)
	dog_velocity=dog_velocity.lerp(desired_velocity,1.0-exp(-2.0*delta))
	dog_actor.position+=dog_velocity*delta
	var direction := dog_velocity.normalized()
	if dog_velocity.length_squared()>0.0025:
		var desired_yaw := atan2(-direction.x,-direction.z)
		dog_actor.rotation.y=lerp_angle(dog_actor.rotation.y,desired_yaw,1.0-exp(-2.8*delta))
		dog_actor.rotation.x=lerpf(dog_actor.rotation.x,asin(clampf(direction.y,-0.65,0.65))*0.55,1.0-exp(-3.0*delta))
	dog_actor.rotation.z=sin(dog_time*3.0)*0.045
	var t := dog_time*6.5
	for prefix in ["front_left","front_right","hind_left","hind_right"]:
		var phase := 0.0 if prefix=="front_left" or prefix=="hind_right" else PI
		var swing := sin(t+phase)
		dog_rotate_bone(prefix+"_upper",Vector3.RIGHT,swing*0.34)
		dog_rotate_bone(prefix+"_lower",Vector3.RIGHT,0.12+maxf(0.0,sin(t+phase+0.6))*0.35)
	dog_rotate_bone("tail_base",Vector3.UP,sin(t*0.8)*0.26)
	dog_rotate_bone("head_neck",Vector3.RIGHT,-0.08+sin(t*0.45)*0.045)
