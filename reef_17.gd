extends "res://reef_16.gd"

var surface17_material: ShaderMaterial
var sky17_material: ShaderMaterial
var env17: Environment
var sun17: DirectionalLight3D
var sky17: Sky
var night17 := 0.0
var night17_target := 0.0
var day17_color: Color
var day17_fog: Color
var day17_ambient: Color
var day17_energy: float
var day17_sun_energy: float
var day17_sun_color: Color
var day17_sun_rotation: Vector3
var mode17_button: Button
var depth17_button: Button
var depth17_label: Label
var depth17_target := -1.0
var ui17_fingers: Dictionary = {}

func _ready() -> void:
	super._ready()
	for child in get_children():
		if child is WorldEnvironment:
			env17=child.environment
		elif child is DirectionalLight3D:
			sun17=child
	if env17 != null:
		day17_color=env17.background_color
		day17_fog=env17.fog_light_color
		day17_ambient=env17.ambient_light_color
		day17_energy=env17.ambient_light_energy
		build_sky17()
	if sun17 != null:
		day17_sun_energy=sun17.light_energy
		day17_sun_color=sun17.light_color
		day17_sun_rotation=sun17.rotation_degrees
	var layer := CanvasLayer.new()
	layer.layer=12
	add_child(layer)
	var panel := VBoxContainer.new()
	layer.add_child(panel)
	panel.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	panel.offset_left=-160
	panel.offset_right=-16
	panel.offset_top=18
	panel.add_theme_constant_override("separation",8)
	panel.mouse_filter=Control.MOUSE_FILTER_IGNORE
	mode17_button=Button.new()
	mode17_button.text="NIGHT"
	depth17_button=Button.new()
	depth17_button.text="SURFACE"
	for b in [mode17_button,depth17_button]:
		b.custom_minimum_size=Vector2(144,42)
		b.mouse_filter=Control.MOUSE_FILTER_IGNORE
		b.add_theme_font_size_override("font_size",16)
		panel.add_child(b)
	depth17_label=Label.new()
	depth17_label.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	depth17_label.mouse_filter=Control.MOUSE_FILTER_IGNORE
	panel.add_child(depth17_label)

func build_sky17() -> void:
	var shader := Shader.new()
	shader.code="""shader_type sky;
uniform float night_mix = 0.0;
float hash17(vec2 p){return fract(sin(dot(p,vec2(127.1,311.7)))*43758.5453);}
void sky(){
 vec3 d=normalize(EYEDIR);
 float h=clamp(d.y,0.0,1.0);
 vec3 day=mix(vec3(0.60,0.76,0.84),vec3(0.12,0.43,0.78),pow(h,0.6));
 vec3 sun_dir=normalize(vec3(-0.35,0.88,-0.32));
 float sd=length(d-sun_dir);
 day+=vec3(0.95,0.60,0.25)*exp(-sd*sd*16.0)*0.32;
 day+=vec3(1.0,0.92,0.70)*(1.0-smoothstep(0.025,0.032,sd))*1.5;
 vec3 night=mix(vec3(0.045,0.085,0.16),vec3(0.005,0.012,0.045),pow(h,0.55));
 vec2 uv=vec2(atan(d.z,d.x)/6.2831853+0.5,asin(clamp(d.y,-1.0,1.0))/3.14159265+0.5);
 vec2 grid=uv*vec2(260.0,130.0);
 vec2 cell=floor(grid);
 float seed=hash17(cell);
 vec2 center=vec2(0.2+0.6*hash17(cell+13.4),0.2+0.6*hash17(cell+47.2));
 float star=(1.0-smoothstep(0.045,0.16,length(fract(grid)-center)))*step(0.91,seed);
 night+=vec3(0.72,0.83,1.0)*star*(0.35+0.65*hash17(cell+81.0))*smoothstep(0.015,0.18,h);
 vec3 moon_dir=normalize(vec3(0.45,0.55,-0.70));
 float md=length(d-moon_dir);
 float disk=1.0-smoothstep(0.033,0.036,md);
 float maria=0.85+0.10*sin(d.x*210.0)*sin(d.z*170.0)+0.05*sin(d.y*320.0);
 night+=vec3(0.58,0.70,0.94)*exp(-md*md*135.0)*0.23;
 night=mix(night,vec3(0.82,0.88,1.0)*maria,disk);
 COLOR=mix(day,night,night_mix);
}
"""
	sky17_material=ShaderMaterial.new()
	sky17_material.shader=shader
	sky17=Sky.new()
	sky17.sky_material=sky17_material
	sky17.process_mode=Sky.PROCESS_MODE_REALTIME
	sky17.radiance_size=Sky.RADIANCE_SIZE_64
	env17.sky=sky17

func _input(event: InputEvent) -> void:
	if mode17_button != null:
		if event is InputEventScreenTouch:
			if event.pressed and handle17_press(event.position):
				ui17_fingers[event.index]=true
				get_viewport().set_input_as_handled()
				return
			if ui17_fingers.has(event.index):
				ui17_fingers.erase(event.index)
				get_viewport().set_input_as_handled()
				return
		elif event is InputEventScreenDrag and ui17_fingers.has(event.index):
			get_viewport().set_input_as_handled()
			return
		elif event is InputEventMouseButton and not OS.has_feature("mobile"):
			if event.button_index==MOUSE_BUTTON_LEFT:
				if event.pressed and handle17_press(event.position):
					ui17_fingers[999]=true
					get_viewport().set_input_as_handled()
					return
				if ui17_fingers.has(999):
					ui17_fingers.erase(999)
					get_viewport().set_input_as_handled()
					return
		elif event is InputEventMouseMotion and ui17_fingers.has(999):
			return
	super._input(event)

func handle17_press(p: Vector2) -> bool:
	if mode17_button.get_global_rect().has_point(p):
		night17_target=1.0-night17_target
		mode17_button.text="DAY" if night17_target>0.5 else "NIGHT"
		return true
	if depth17_button.get_global_rect().has_point(p):
		if depth17_target>17.5 or (depth17_target<0.0 and camera.position.y>17.5):
			depth17_target=13.0
		else:
			depth17_target=19.0
		release_stick()
		velocity=Vector3.ZERO
		return true
	return false

func _process(delta: float) -> void:
	var old_y := camera.position.y
	# The inherited controller caps Y at 15; preserve its horizontal
	# movement and restore the unrestricted vertical integration here.
	if old_y>14.7:
		joy_blocked_time=0.0
	super._process(delta)
	var next_y := clampf(old_y+velocity.y*delta,0.9,20.5)
	if depth17_target>=0.0:
		if hud.stick.length()>0.15:
			depth17_target=-1.0
		else:
			next_y=move_toward(old_y,depth17_target,3.7*delta)
			if absf(next_y-depth17_target)<0.025:
				depth17_target=-1.0
	camera.position.y=next_y
	var air := smoothstep(17.25,17.85,next_y)
	night17=move_toward(night17,night17_target,delta/3.0)
	if surface17_material != null:
		surface17_material.set_shader_parameter("night_mix",night17)
	if sky17_material != null:
		sky17_material.set_shader_parameter("night_mix",night17)
	if env17 != null:
		env17.background_mode=Environment.BG_SKY if next_y>17.5 else Environment.BG_COLOR
		env17.background_color=day17_color.lerp(Color(0.008,0.035,0.085),night17)
		env17.fog_light_color=day17_fog.lerp(Color(0.015,0.06,0.13),night17)
		env17.fog_density=lerpf(0.026,0.0,air)
		env17.fog_enabled=air<0.99
		env17.ambient_light_color=day17_ambient.lerp(Color(0.24,0.40,0.73),night17)
		env17.ambient_light_energy=lerpf(day17_energy,0.25,night17)
	if sun17 != null:
		sun17.light_energy=lerpf(day17_sun_energy,0.23,night17)
		sun17.light_color=day17_sun_color.lerp(Color(0.47,0.65,1.0),night17)
		sun17.rotation_degrees=day17_sun_rotation.lerp(Vector3(-33,145,0),night17)
	if depth17_button != null:
		depth17_button.text="DIVE" if next_y>17.5 or depth17_target>17.5 else "SURFACE"
		depth17_label.text="ABOVE WATER" if next_y>17.5 else "%.1f m deep" % (17.5-next_y)
	if bubble_batch != null:
		bubble_batch.visible=next_y<17.6

func build_surface() -> void:
	var mat := shader_material("""shader_type spatial;
render_mode unshaded,cull_disabled;
uniform float night_mix = 0.0;
uniform float ship_lights = 0.0;
uniform vec2 ship_waterline = vec2(0.0);
uniform bool liner_afloat = false;
varying vec3 wp;

vec2 hash_grad(vec2 p){
 vec2 h=fract(vec2(dot(p,vec2(127.1,311.7)),dot(p,vec2(269.5,183.3)))*0.1031);
 h=fract(h*vec2(437.585,213.927));
 float a=h.x*6.2831853;
 return vec2(cos(a),sin(a));
}
// Analytic derivatives of smooth gradient noise; no repeating sine bands.
vec3 wave_noise(vec2 p){
 vec2 i=floor(p), f=fract(p);
 vec2 u=f*f*f*(f*(f*6.0-15.0)+10.0);
 vec2 du=30.0*f*f*(f-1.0)*(f-1.0);
 vec2 ga=hash_grad(i);
 vec2 gb=hash_grad(i+vec2(1.0,0.0));
 vec2 gc=hash_grad(i+vec2(0.0,1.0));
 vec2 gd=hash_grad(i+vec2(1.0,1.0));
 float a=dot(ga,f);
 float b=dot(gb,f-vec2(1.0,0.0));
 float c=dot(gc,f-vec2(0.0,1.0));
 float d=dot(gd,f-vec2(1.0,1.0));
 float val=mix(mix(a,b,u.x),mix(c,d,u.x),u.y);
 vec2 grad=mix(mix(ga,gb,u.x),mix(gc,gd,u.x),u.y);
 grad+=vec2(du.x*mix(b-a,d-c,u.y),du.y*mix(c-a,d-b,u.x));
 return vec3(val,grad);
}
void vertex(){
 vec2 p=VERTEX.xz;
 VERTEX.y+=0.16*wave_noise(p*0.42+vec2(TIME*0.13,TIME*0.07)).x;
 wp=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz;
}
void fragment(){
 vec2 p=wp.xz;
 float dist=length(wp-CAMERA_POSITION_WORLD);
 float footprint=max(length(dFdx(p)),length(dFdy(p)));
 vec3 swell=wave_noise(p*0.42+vec2(TIME*0.13,TIME*0.07));
 vec3 chop=wave_noise(p*1.17+vec2(-TIME*0.27,TIME*0.19)+vec2(19.1,7.3));
 vec3 ripple=wave_noise(p*3.2+vec2(TIME*0.42,-TIME*0.31)+vec2(3.7,27.0));
 float f1=1.0-smoothstep(0.12,0.65,footprint);
 float f2=(1.0-smoothstep(0.035,0.23,footprint))*(1.0-smoothstep(8.0,38.0,dist));
 vec2 slope=swell.yz*0.067+chop.yz*0.055*f1+ripple.yz*0.024*f2;
 vec3 n=normalize(vec3(slope.x,-1.0,slope.y));
 vec3 ray=normalize(wp-CAMERA_POSITION_WORLD);
 float ct=clamp(dot(-ray,n),0.0,1.0);
 float eta=1.333;
 float critical=1.0-eta*eta*(1.0-ct*ct);
 // Continuous extension of refraction across the critical angle.
 vec3 tangent=eta*(ray+ct*n);
 vec3 transmitted=normalize(tangent-sqrt(max(critical,0.00001))*n);
 vec3 reflected=reflect(ray,n);
 // Deliberately soften the optical transition rather than drawing a hard ring.
 float transmission=smoothstep(-0.16,0.28,critical);
 float fresnel=0.0204+0.9796*pow(1.0-ct,5.0);
 float sky_weight=transmission*(1.0-fresnel);
 vec3 sun_dir=normalize(vec3(-0.35,0.88,-0.32));
 float sun_angle=clamp(dot(transmitted,sun_dir),0.0,1.0);
 vec3 sky_col=mix(vec3(0.41,0.72,0.81),vec3(0.20,0.54,0.76),sqrt(clamp(transmitted.y,0.0,1.0)));
 // Broad sun glow, no hard-edged disc or high-frequency glitter.
 sky_col+=vec3(0.29,0.33,0.30)*pow(sun_angle,12.0);
 sky_col+=vec3(0.47,0.49,0.40)*pow(sun_angle,55.0);
 float down=clamp(-reflected.y,0.0,1.0);
 vec3 mirror=mix(vec3(0.065,0.36,0.48),vec3(0.23,0.59,0.64),down);
 mirror+=vec3(0.035,0.045,0.040)*swell.x;
 vec3 col=mix(mirror,sky_col,sky_weight);
 float haze=1.0-exp(-dist*0.023);
 vec3 underwater=mix(col,vec3(0.045,0.43,0.56),haze*0.74);
 underwater=mix(underwater,underwater*vec3(0.12,0.24,0.43),night_mix);
 if(CAMERA_POSITION_WORLD.y>wp.y){
  vec3 up_n=normalize(vec3(-slope.x,1.0,-slope.y));
  vec3 r=reflect(ray,up_n);
  float facing=clamp(dot(-ray,up_n),0.0,1.0);
  float fr=0.025+0.975*pow(1.0-facing,5.0);
  vec3 light_dir=normalize(mix(vec3(-0.35,0.88,-0.32),vec3(0.45,0.55,-0.70),night_mix));
  float glint=max(dot(r,light_dir),0.0);
  vec3 sea=mix(vec3(0.025,0.36,0.45),vec3(0.012,0.045,0.10),night_mix);
  vec3 reflected_sky=mix(vec3(0.42,0.69,0.83),vec3(0.025,0.065,0.14),night_mix);
  vec3 sparkle=mix(vec3(0.94,0.79,0.52),vec3(0.50,0.67,0.92),night_mix);
  col=mix(sea,reflected_sky,fr)+sparkle*(pow(glint,75.0)*0.8+pow(glint,12.0)*0.10);
  col=mix(col,mix(vec3(0.60,0.76,0.84),vec3(0.045,0.085,0.16),night_mix),smoothstep(65.0,115.0,dist));
  if(ship_lights>0.0){
   vec2 offset=p-ship_waterline;
   float forward=offset.y-1.0;
   float reflection=(1.0-smoothstep(6.0,12.0,abs(offset.x+chop.x*2.8)))
    *smoothstep(-1.5,0.5,forward)*(1.0-smoothstep(2.0,15.0,forward));
   float broken_glint=smoothstep(0.17,0.54,swell.x*0.48+chop.x+ripple.x*0.33+0.25);
   col+=vec3(0.23,0.11,0.029)*reflection*broken_glint*ship_lights;
  }
  if(liner_afloat){
   vec2 offset=p-ship_waterline;
   vec2 along=vec2(0.882,0.471);
   vec2 across=vec2(-along.y,along.x);
   float lengthwise=dot(offset,along);
   float side=dot(offset,across);
   float front=offset.y-lengthwise*along.y;
   float range=1.0-smoothstep(8.5,14.5,abs(lengthwise+chop.x*1.8));
   float streak=clamp((swell.x*0.54+chop.x+ripple.x*0.2+0.18)*1.9,0.0,1.0);
   float reflected=range*smoothstep(1.7,3.3,front)*(1.0-smoothstep(3.4,13.4,front));
   col+=vec3(0.39,0.22,0.075)*reflected*streak*night_mix;
   float wake_width=3.0+clamp(-lengthwise-3.0,0.0,24.0)*0.11;
   float wake_edge=1.0-smoothstep(0.17,1.48,abs(abs(side)-wake_width-chop.x*0.45));
   float foam=wake_edge*smoothstep(-29.0,-12.0,lengthwise)*(1.0-smoothstep(7.0,13.8,lengthwise));
   col+=mix(vec3(0.12,0.17,0.17),vec3(0.028,0.049,0.074),night_mix)*foam*(0.25+0.75*streak);
  }
  ALBEDO=col;
 }else{
  ALBEDO=underwater;
 }
}
""")
	var plane := PlaneMesh.new()
	plane.size=Vector2(240,240)
	plane.subdivide_width=160
	plane.subdivide_depth=160
	surface17_material=mat
	var n := mesh_at(plane,Vector3(0,17.5,0),mat)
	n.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
