extends "res://reef_03.gd"

class SwimHUD extends Control:
	var stick := Vector2.ZERO
	func _draw() -> void:
		var c := Vector2(94, size.y-94)
		draw_circle(c, 59, Color(0.03,0.17,0.23,0.52))
		draw_arc(c,59,0,TAU,64,Color(0.65,0.95,1,0.75),2,true)
		draw_circle(c+stick*44,23,Color(0.45,0.86,0.91,0.85))
		var font := ThemeDB.fallback_font
		for i in range(2):
			var p := Vector2(size.x-60,size.y-144+i*72)
			draw_circle(p,30,Color(0.03,0.17,0.23,0.68))
			draw_arc(p,30,0,TAU,48,Color(0.65,0.95,1,0.75),2,true)
			var d := -1.0 if i==0 else 1.0
			draw_line(p+Vector2(0,-12*d),p+Vector2(0,12*d),Color.WHITE,3,true)
			draw_line(p+Vector2(-9,3*d),p+Vector2(0,12*d),Color.WHITE,3,true)
			draw_line(p+Vector2(9,3*d),p+Vector2(0,12*d),Color.WHITE,3,true)
		draw_string(font,Vector2(24,46),"SWIM / DRAG TO LOOK / PINCH TO ZOOM",HORIZONTAL_ALIGNMENT_LEFT,-1,15,Color(0.85,0.97,1,0.9))

var hud: SwimHUD
var fingers: Dictionary = {}
var roles: Dictionary = {}
var joy_id := -1
var yaw := 0.0
var pitch := -0.08
var velocity := Vector3.ZERO
var target_fov := 72.0
var ascend := 0.0

func _ready() -> void:
	super._ready()
	var old_layer := get_child(get_child_count()-1)
	if old_layer is CanvasLayer:
		old_layer.queue_free()
	var overlay := CanvasLayer.new()
	add_child(overlay)
	hud = SwimHUD.new()
	overlay.add_child(hud)
	hud.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	hud.mouse_filter = Control.MOUSE_FILTER_IGNORE
	camera.rotation = Vector3(pitch,yaw,0)

func _input(event: InputEvent) -> void:
	if hud == null: return
	if event is InputEventScreenTouch:
		touch(event.index,event.position,event.pressed)
	elif event is InputEventScreenDrag:
		drag(event.index,event.position)
	elif event is InputEventMouseButton and not OS.has_feature("mobile"):
		if event.button_index == MOUSE_BUTTON_LEFT:
			touch(999,event.position,event.pressed)
		elif event.pressed and event.button_index == MOUSE_BUTTON_WHEEL_UP:
			target_fov=clampf(target_fov-5,38,85)
		elif event.pressed and event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			target_fov=clampf(target_fov+5,38,85)
	elif event is InputEventMouseMotion and fingers.has(999):
		drag(999,event.position)

func touch(id: int,p: Vector2,pressed: bool) -> void:
	if not pressed:
		fingers.erase(id)
		roles.erase(id)
		if joy_id==id:
			joy_id=-1
			hud.stick=Vector2.ZERO
		hud.queue_redraw()
		return
	fingers[id]=p
	var s := hud.size
	if joy_id == -1 and p.distance_to(Vector2(94,s.y-94))<90:
		joy_id=id
		roles[id]="stick"
		update_stick(p)
	elif p.distance_to(Vector2(s.x-60,s.y-144))<36:
		roles[id]="up"
	elif p.distance_to(Vector2(s.x-60,s.y-72))<36:
		roles[id]="down"
	else:
		roles[id]="look"

func update_stick(p: Vector2) -> void:
	hud.stick=((p-Vector2(94,hud.size.y-94))/44.0).limit_length(1.0)
	hud.queue_redraw()

func drag(id: int,p: Vector2) -> void:
	if not fingers.has(id): return
	var old: Vector2=fingers[id]
	fingers[id]=p
	if roles.get(id)=="stick":
		update_stick(p)
		return
	if roles.get(id)!="look": return
	for other in fingers.keys():
		if other!=id and roles.get(other)=="look":
			var q: Vector2=fingers[other]
			var before := old.distance_to(q)
			var after := p.distance_to(q)
			if before>5 and after>5:
				target_fov=clampf(target_fov*before/after,38,85)
			return
	var motion := p-old
	yaw-=motion.x*0.004
	pitch=clampf(pitch-motion.y*0.004,-1.25,1.25)

func _process(delta: float) -> void:
	# Preserve reef animation, replacing the automatic camera motion.
	var saved := camera.position
	super._process(delta)
	camera.position=saved
	camera.rotation=Vector3(pitch,yaw,0)
	var move := hud.stick if hud != null else Vector2.ZERO
	move += Input.get_vector("ui_left","ui_right","ui_up","ui_down")
	move=move.limit_length(1)
	ascend=0.0
	for role in roles.values():
		if role=="up": ascend+=1
		if role=="down": ascend-=1
	var desired := (camera.basis.x*move.x+camera.basis.z*move.y)*4.5+Vector3.UP*ascend*3.0
	velocity=velocity.lerp(desired,1.0-exp(-5.0*delta))
	camera.position+=velocity*delta
	camera.position.x=clampf(camera.position.x,-30,30)
	camera.position.z=clampf(camera.position.z,-40,15)
	camera.position.y=clampf(camera.position.y,0.9,15)
	camera.fov=lerpf(camera.fov,target_fov,1.0-exp(-9.0*delta))

func _notification(what: int) -> void:
	if what==NOTIFICATION_APPLICATION_FOCUS_OUT:
		fingers.clear()
		roles.clear()
		joy_id=-1
		if hud != null:
			hud.stick=Vector2.ZERO
			hud.queue_redraw()
