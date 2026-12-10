extends "res://reef_07.gd"

func build_surface() -> void:
	var mat := shader_material("""shader_type spatial;
render_mode unshaded,cull_disabled;
varying vec3 wp;
float wave(vec2 p, vec2 d, float k, float speed){
 return sin(dot(p,d)*k-TIME*speed);
}
float height_at(vec2 p){
 return 0.16*wave(p,vec2(0.92,0.39),0.95,0.95)
 +0.09*wave(p,vec2(-0.35,0.94),1.8,1.35)
 +0.035*wave(p,vec2(0.71,-0.71),3.6,2.0);
}
vec3 sky_color(vec3 d){
 float h=clamp(d.y,0.0,1.0);
 vec3 sky=mix(vec3(0.72,0.88,0.91),vec3(0.16,0.49,0.78),pow(h,0.65));
 vec3 sun=normalize(vec3(-0.35,0.88,-0.32));
 float glow=pow(max(dot(d,sun),0.0),18.0);
 float disc=smoothstep(0.997,0.9995,dot(d,sun));
 return sky+vec3(0.42,0.32,0.18)*glow+vec3(1.0,0.91,0.68)*disc*0.8;
}
void vertex(){
 VERTEX.y+=height_at(VERTEX.xz);
 wp=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz;
}
void fragment(){
 vec2 p=wp.xz;
 float a=dot(p,vec2(0.92,0.39))*0.95-TIME*0.95;
 float b=dot(p,vec2(-0.35,0.94))*1.8-TIME*1.35;
 float c=dot(p,vec2(0.71,-0.71))*3.6-TIME*2.0;
 vec2 slope=0.152*cos(a)*vec2(0.92,0.39)
 +0.162*cos(b)*vec2(-0.35,0.94)
 +0.126*cos(c)*vec2(0.71,-0.71);
 float dist=length(CAMERA_POSITION_WORLD-wp);
 float detail=1.0-smoothstep(12.0,65.0,dist);
 slope+=detail*0.046*cos(dot(p,vec2(0.8,0.6))*8.0-TIME*2.5)*vec2(0.8,0.6);
 vec3 n=normalize(vec3(slope.x,-1.0,slope.y));
 vec3 ray=normalize(wp-CAMERA_POSITION_WORLD);
 float ct=clamp(dot(-ray,n),0.0,1.0);
 // Water-to-air transmission: Snell window and total internal reflection.
 float eta=1.333;
 float critical=1.0-eta*eta*(1.0-ct*ct);
 vec3 transmitted=refract(ray,n,eta);
 vec3 reflected=reflect(ray,n);
 float fresnel=0.0204+0.9796*pow(1.0-ct,5.0);
 fresnel=mix(1.0,fresnel,smoothstep(0.0,0.09,critical));
 float reflected_depth=clamp(-reflected.y,0.0,1.0);
 float bands=0.5+0.5*sin(dot(p,vec2(0.45,0.89))*1.35+sin(a)*1.1+TIME*0.55);
 vec3 mirror=mix(vec3(0.035,0.35,0.46),vec3(0.20,0.64,0.67),reflected_depth*0.55+bands*0.17);
 vec3 above=sky_color(normalize(transmitted+vec3(0.0,0.0001,0.0)));
 above=mix(vec3(0.16,0.60,0.69),above,0.72);
 vec3 col=mix(above,mirror,fresnel);
 float sheen=pow(max(dot(normalize(vec3(-0.35,-0.88,-0.32)),reflected),0.0),45.0);
 col+=vec3(0.24,0.27,0.19)*sheen*0.35;
 float haze=1.0-exp(-dist*0.018);
 ALBEDO=mix(col,vec3(0.045,0.48,0.57),haze*0.72);
}""")
	var plane := PlaneMesh.new()
	plane.size=Vector2(130,130)
	plane.subdivide_width=100
	plane.subdivide_depth=100
	var n := mesh_at(plane,Vector3(0,17.5,0),mat)
	n.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
