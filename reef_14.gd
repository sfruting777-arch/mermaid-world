extends "res://reef_13.gd"

# Surface-only experiment: continuous, non-periodic gradient noise.
func build_surface() -> void:
	var mat := shader_material("""shader_type spatial;
render_mode unshaded,cull_disabled;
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
 ALBEDO=mix(col,vec3(0.045,0.43,0.56),haze*0.74);
}
""")
	var plane := PlaneMesh.new()
	plane.size=Vector2(130,130)
	plane.subdivide_width=100
	plane.subdivide_depth=100
	var n := mesh_at(plane,Vector3(0,17.5,0),mat)
	n.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
