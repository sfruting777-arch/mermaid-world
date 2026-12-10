extends "res://reef_09.gd"

var plankton: MultiMeshInstance3D
var plankton_seeds: Array[Vector3] = []
var tropical_time := 0.0

func _ready() -> void:
	super._ready()
	for i in range(bubble_sizes.size()):
		bubble_sizes[i] *= 0.78
	upgrade_bubbles()
	build_plankton()

func build_surface() -> void:
	var mat := shader_material("""shader_type spatial;
render_mode unshaded,cull_disabled;
varying vec3 wp;
float phase(vec2 p,vec2 d,float k,float s){
 return dot(p,d)*k-TIME*s;
}
float water_height(vec2 p){
 return 0.13*sin(phase(p,vec2(0.92,0.39),0.95,0.95))
 +0.075*sin(phase(p,vec2(-0.35,0.94),1.8,1.35))
 +0.025*sin(phase(p,vec2(0.71,-0.71),3.6,2.0));
}
vec3 sky(vec3 d){
 float h=clamp(d.y,0.0,1.0);
 vec3 base=mix(vec3(0.78,0.92,0.96),vec3(0.23,0.56,0.84),pow(h,0.55));
 vec3 sun=normalize(vec3(-0.35,0.88,-0.32));
 float s=max(dot(d,sun),0.0);
 return base+vec3(0.48,0.43,0.30)*pow(s,22.0)+vec3(1.0,0.97,0.84)*pow(s,180.0);
}
void vertex(){
 VERTEX.y+=water_height(VERTEX.xz);
 wp=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz;
}
void fragment(){
 vec2 p=wp.xz;
 float dist=length(wp-CAMERA_POSITION_WORLD);
 float detail=1.0-smoothstep(8.0,48.0,dist);
 vec2 slope=0.1235*cos(phase(p,vec2(0.92,0.39),0.95,0.95))*vec2(0.92,0.39)
 +0.135*cos(phase(p,vec2(-0.35,0.94),1.8,1.35))*vec2(-0.35,0.94)
 +0.09*cos(phase(p,vec2(0.71,-0.71),3.6,2.0))*vec2(0.71,-0.71);
 float warp=sin(p.x*0.71+p.y*0.51+TIME*0.42)*0.55 + sin(p.x*0.29-p.y*0.81-TIME*0.31)*0.43;
 float fade_micro=1.0-smoothstep(0.12,0.48,max(length(dFdx(p)),length(dFdy(p))));
 detail*=fade_micro;
 slope+=detail*(0.035*cos(phase(p,vec2(0.8,0.6),7.3,2.6)+warp)*vec2(0.8,0.6)
 +0.027*cos(phase(p,vec2(-0.6,0.8),11.1,3.4)-warp)*vec2(-0.6,0.8)
 +0.016*cos(phase(p,vec2(0.24,0.97),17.2,4.1)+warp)*vec2(0.24,0.97));
 vec3 n=normalize(vec3(slope.x,-1.0,slope.y));
 vec3 ray=normalize(wp-CAMERA_POSITION_WORLD);
 float ct=clamp(dot(-ray,n),0.0,1.0);
 float eta=1.333;
 float critical=1.0-eta*eta*(1.0-ct*ct);
 // Keep a softened Snell boundary to avoid hard artificial patches.
 vec3 transmitted=refract(ray,n,eta);
 if(critical<=0.0){transmitted=vec3(0.0,1.0,0.0);}
 vec3 reflected=reflect(ray,n);
 float fresnel=0.0204+0.9796*pow(1.0-ct,5.0);
 fresnel=mix(1.0,fresnel,smoothstep(0.0,0.24,critical));
 float depth=clamp(-reflected.y,0.0,1.0);
 vec3 mirror=mix(vec3(0.025,0.25,0.40),vec3(0.32,0.69,0.74),pow(depth,0.7));
 vec3 above=sky(normalize(transmitted+vec3(0.0,0.0001,0.0)));
 above=mix(vec3(0.16,0.57,0.68),above,0.78);
 vec3 col=mix(above,mirror,fresnel);
 float silver=pow(max(dot(reflected,normalize(vec3(-0.36,-0.86,-0.36))),0.0),28.0);
 float fine_glint=pow(max(dot(reflected,normalize(vec3(-0.36,-0.86,-0.36))),0.0),65.0);
 col+=vec3(0.55,0.68,0.71)*silver*0.15+vec3(0.78,0.87,0.88)*fine_glint*0.09;
 float haze=1.0-exp(-dist*0.022);
 ALBEDO=mix(col,vec3(0.035,0.43,0.57),haze*0.78);
}""")
	var plane := PlaneMesh.new()
	plane.size=Vector2(130,130)
	plane.subdivide_width=100
	plane.subdivide_depth=100
	var n := mesh_at(plane,Vector3(0,17.5,0),mat)
	n.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func upgrade_bubbles() -> void:
	if bubble_batch == null or bubble_batch.multimesh == null:
		return
	bubble_batch.multimesh.mesh.material = shader_material("""shader_type spatial;
render_mode unshaded,blend_mix,depth_draw_never,cull_back;
void fragment() {
	float rim = pow(1.0 - clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0), 2.1);
	float highlight = pow(max(dot(normalize(NORMAL), normalize(vec3(-0.3, 0.82, 0.46))), 0.0), 26.0);
	ALBEDO = mix(vec3(0.18, 0.62, 0.72), vec3(0.94, 1.0, 0.98), clamp(rim + highlight, 0.0, 1.0));
	ALPHA = rim * 0.38 + highlight * 0.24;
}""")


func build_plankton() -> void:
	var mote := SphereMesh.new()
	mote.radius = 0.018
	mote.height = 0.036
	mote.radial_segments = 6
	mote.rings = 4
	mote.material = shader_material("""shader_type spatial;
render_mode unshaded,blend_mix,depth_draw_never,cull_disabled;
void fragment() { ALBEDO = vec3(0.75, 0.94, 0.92); ALPHA = 0.18; }
""")
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = mote
	mm.instance_count = 72
	for i in range(mm.instance_count):
		var p := Vector3(rng.randf_range(-18.0, 18.0), rng.randf_range(0.8, 14.5), rng.randf_range(-28.0, 9.0))
		plankton_seeds.append(p)
		mm.set_instance_transform(i, Transform3D(Basis.IDENTITY, p))
	plankton = MultiMeshInstance3D.new()
	plankton.multimesh = mm
	plankton.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	plankton.custom_aabb = AABB(Vector3(-35, -2, -45), Vector3(70, 25, 70))
	add_child(plankton)


func _process(delta: float) -> void:
	super._process(delta)
	tropical_time += delta
	if plankton != null and plankton.multimesh != null:
		for i in range(plankton_seeds.size()):
			var seed := plankton_seeds[i]
			var drift := Vector3(sin(tropical_time * 0.22 + float(i) * 1.7) * 0.34, sin(tropical_time * 0.31 + float(i)) * 0.22, cos(tropical_time * 0.19 + float(i) * 0.61) * 0.28)
			plankton.multimesh.set_instance_transform(i, Transform3D(Basis.IDENTITY, seed + drift))
