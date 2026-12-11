extends Node3D

func _ready():
 var bytes = PackedByteArray()
 for i in range(33):
  bytes.append_array(FileAccess.get_file_as_bytes("res://mermaid-test/swim-%02d" % i))
 var document = GLTFDocument.new()
 var state = GLTFState.new()
 if document.append_from_buffer(bytes, "", state) != OK:
  push_error("Unable to load mermaid")
  return
 var model = document.generate_scene(state)
 model.name = "Mermaid"
 add_child(model)
 var player = model.find_children("*", "AnimationPlayer", true, false)[0]
 var clip = player.get_animation_list()[0]
 player.get_animation(clip).loop_mode = Animation.LOOP_LINEAR
 player.play(clip)
 model.rotation_degrees.y = 35
 for angles in [Vector3(-25,35,0), Vector3(-10,-55,0)]:
  var light = DirectionalLight3D.new()
  light.rotation_degrees = angles
  light.light_energy = 1.0 if angles.y > 0 else 0.6
  add_child(light)
 var env = Environment.new()
 env.background_mode = Environment.BG_COLOR
 env.background_color = Color(0.055,0.13,0.17)
 env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
 env.ambient_light_color = Color.WHITE
 env.ambient_light_energy = 0.6
 var world = WorldEnvironment.new()
 world.environment = env
 add_child(world)
 print("Swimming: ",player.current_animation)

func _unhandled_input(event):
 if event is InputEventScreenDrag:
  $Mermaid.rotate_y(event.relative.x * 0.009)
