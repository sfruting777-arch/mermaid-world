extends "res://reef_08.gd"

var bubble_batch: MultiMeshInstance3D
var bubble_seeds: Array[Vector3] = []
var bubble_sizes: Array[float] = []
var bubble_clock := 0.0
var bubble_anchor := Vector3.ZERO

func _ready() -> void:
	super._ready()
	bubble_anchor=camera.position
	var mesh := SphereMesh.new()
	mesh.radius=0.5
	mesh.height=1.0
	mesh.radial_segments=12
	mesh.rings=8
	mesh.material=shader_material("""shader_type spatial;
render_mode unshaded,blend_mix,depth_draw_never,cull_back;
void fragment(){
 float rim=pow(1.0-clamp(dot(normalize(NORMAL),normalize(VIEW)),0.0,1.0),2.4);
 float shine=pow(max(dot(normalize(NORMAL),normalize(vec3(-0.4,0.8,0.5))),0.0),18.0);
 ALBEDO=mix(vec3(0.32,0.72,0.80),vec3(0.94,0.99,1.0),clamp(rim+shine,0.0,1.0));
 ALPHA=0.04+rim*0.54+shine*0.27;
}""")
	var mm := MultiMesh.new()
	mm.transform_format=MultiMesh.TRANSFORM_3D
	mm.mesh=mesh
	mm.instance_count=36
	for i in range(mm.instance_count):
		bubble_seeds.append(Vector3(rng.randf_range(-1.8,1.8),rng.randf_range(0.0,1.0),rng.randf_range(-1.8,1.8)))
		bubble_sizes.append(rng.randf_range(0.035,0.105))
		mm.set_instance_transform(i,Transform3D(Basis.IDENTITY.scaled(Vector3.ONE*0.001),Vector3(0,-5,0)))
	bubble_batch=MultiMeshInstance3D.new()
	bubble_batch.multimesh=mm
	bubble_batch.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	bubble_batch.custom_aabb=AABB(Vector3(-34,-6,-45),Vector3(68,28,68))
	add_child(bubble_batch)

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
 float warp=sin(p.x*0.71+p.y*0.51+TIME*0.42)*0.75;
 slope+=detail*(0.054*cos(phase(p,vec2(0.8,0.6),7.3,2.6)+warp)*vec2(0.8,0.6)
 +0.043*cos(phase(p,vec2(-0.6,0.8),11.1,3.4)-warp)*vec2(-0.6,0.8)
 +0.025*cos(phase(p,vec2(0.24,0.97),17.2,4.1)+warp)*vec2(0.24,0.97));
 vec3 n=normalize(vec3(slope.x,-1.0,slope.y));
 vec3 ray=normalize(wp-CAMERA_POSITION_WORLD);
 float ct=clamp(dot(-ray,n),0.0,1.0);
 float eta=1.333;
 float critical=1.0-eta*eta*(1.0-ct*ct);
 // Keep a softened Snell boundary to avoid hard artificial patches.
 vec3 transmitted=refract(ray,n,eta);
 vec3 reflected=reflect(ray,n);
 float fresnel=0.0204+0.9796*pow(1.0-ct,5.0);
 fresnel=mix(1.0,fresnel,smoothstep(-0.04,0.22,critical));
 float depth=clamp(-reflected.y,0.0,1.0);
 vec3 mirror=mix(vec3(0.025,0.25,0.40),vec3(0.32,0.69,0.74),pow(depth,0.7));
 vec3 above=sky(normalize(transmitted+vec3(0.0,0.0001,0.0)));
 above=mix(vec3(0.16,0.57,0.68),above,0.78);
 vec3 col=mix(above,mirror,fresnel);
 float silver=pow(max(dot(reflected,normalize(vec3(-0.36,-0.86,-0.36))),0.0),38.0);
 float fine_glint=pow(max(dot(reflected,normalize(vec3(-0.36,-0.86,-0.36))),0.0),110.0);
 col+=vec3(0.55,0.68,0.71)*silver*0.22+vec3(0.78,0.87,0.88)*fine_glint*0.18;
 float haze=1.0-exp(-dist*0.022);
 ALBEDO=mix(col,vec3(0.035,0.43,0.57),haze*0.78);
}""")
	var plane := PlaneMesh.new()
	plane.size=Vector2(130,130)
	plane.subdivide_width=100
	plane.subdivide_depth=100
	var n := mesh_at(plane,Vector3(0,17.5,0),mat)
	n.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func _process(delta: float) -> void:
	super._process(delta)
	if bubble_batch == null:
		return
	bubble_clock+=delta
	bubble_anchor=bubble_anchor.lerp(camera.position,1.0-exp(-delta*0.8))
	var mm := bubble_batch.multimesh
	for i in range(bubble_seeds.size()):
		var seed := bubble_seeds[i]
		var age := fposmod(bubble_clock*(0.18+float(i%5)*0.022)+seed.y,1.0)
		var p := bubble_anchor+Vector3(seed.x+sin(age*5.0+float(i))*0.25,-1.0+age*5.0,seed.z+cos(age*4.0+float(i))*0.2)
		var fade := minf(smoothstep(0.0,0.12,age),1.0-smoothstep(0.80,1.0,age))
		if p.y>17.1 or p.y<0.6:
			fade=0.0
		var size_now := maxf(0.001,bubble_sizes[i]*fade)
		mm.set_instance_transform(i,Transform3D(Basis.IDENTITY.scaled(Vector3(size_now,size_now*1.08,size_now)),p))
