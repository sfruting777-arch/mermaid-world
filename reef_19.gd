extends "res://reef_18.gd"

# Keep the exact original ground height so shells, crabs and stars stay grounded.
# Add scale-dependent relief through the shading normal rather than moving the floor.
func upgrade_sand18() -> void:
	sand.shader.code="""shader_type spatial;
render_mode diffuse_burley,specular_disabled;
uniform float night_mix = 0.0;
varying vec3 wp;
float h19(vec2 p){
 vec3 q=fract(vec3(p.xyx)*0.1031);
 q+=dot(q,q.yzx+33.33);
 return fract((q.x+q.y)*q.z);
}
float n19(vec2 p){
 vec2 i=floor(p),f=fract(p);
 vec2 u=f*f*(3.0-2.0*f);
 return mix(mix(h19(i),h19(i+vec2(1,0)),u.x),mix(h19(i+vec2(0,1)),h19(i+vec2(1,1)),u.x),u.y);
}
vec2 grad19(vec2 p){
 vec2 h=fract(vec2(dot(p,vec2(127.1,311.7)),dot(p,vec2(269.5,183.3)))*0.1031);
 h=fract(h*vec2(437.585,213.927));
 float a=h.x*6.2831853;
 return vec2(cos(a),sin(a));
}
float swell19(vec2 p){
 vec2 i=floor(p),f=fract(p);
 vec2 u=f*f*f*(f*(f*6.0-15.0)+10.0);
 return mix(mix(dot(grad19(i),f),dot(grad19(i+vec2(1,0)),f-vec2(1,0)),u.x),mix(dot(grad19(i+vec2(0,1)),f-vec2(0,1)),dot(grad19(i+vec2(1,1)),f-vec2(1,1)),u.x),u.y);
}
float ripple19(vec2 p){
 float a=dot(p,vec2(2.6,7.8))+n19(p*0.42)*5.2+0.65*sin(p.x*1.4+p.y*0.5);
 float b=dot(p,vec2(-3.7,6.5))+n19(p*0.36+12.0)*4.0;
 float blend=smoothstep(0.30,0.72,n19(p*0.29+7.0));
 return mix(sin(a),sin(b),blend);
}
float relief19(vec2 p,float medium,float fine){
 float r=ripple19(p);
 return 0.048*r+0.010*n19(p*13.0)*medium+0.003*n19(p*47.0)*fine;
}
void vertex(){
 vec2 p=VERTEX.xz;
 VERTEX.y+=0.20*sin(p.x*0.46)*cos(p.y*0.37)+0.10*sin(p.y*0.95+p.x*0.3);
 wp=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz;
}
void fragment(){
 vec2 p=wp.xz;
 float fp=max(length(dFdx(p)),length(dFdy(p)));
 float med=1.0-smoothstep(0.035,0.13,fp);
 float fine=1.0-smoothstep(0.008,0.035,fp);
 float ripplefade=1.0-smoothstep(0.12,0.55,fp);
 float r=ripple19(p)*ripplefade;
 float patch=n19(p*0.38)*0.65+n19(p*1.7)*0.35;
 float coarse=n19(p*8.5)-0.5;
 float grain=n19(p*32.0)-0.5;
 float micro=h19(floor(p*85.0))-0.5;
 float flecks=step(0.91,h19(floor(p*16.0)))*med;
 vec3 base=mix(vec3(0.30,0.19,0.085),vec3(0.66,0.48,0.25),patch);
 base*=0.85+0.30*(r*0.5+0.5)+coarse*0.34+grain*0.26*med+micro*0.23*fine;
 base=mix(base,vec3(0.22,0.13,0.07),flecks*0.38);
 float e=0.018;
 float dx=(relief19(p+vec2(e,0),med,fine)-relief19(p-vec2(e,0),med,fine))/(2.0*e);
 float dz=(relief19(p+vec2(0,e),med,fine)-relief19(p-vec2(0,e),med,fine))/(2.0*e);
 float terrain_x=0.092*cos(p.x*0.46)*cos(p.y*0.37)+0.03*cos(p.y*0.95+p.x*0.3);
 float terrain_z=-0.074*sin(p.x*0.46)*sin(p.y*0.37)+0.095*cos(p.y*0.95+p.x*0.3);
 vec3 wn=normalize(vec3(-terrain_x-dx*ripplefade,1.0,-terrain_z-dz*ripplefade));
 NORMAL=normalize((VIEW_MATRIX*vec4(wn,0.0)).xyz);
 vec2 q=p+mix(vec2(-0.35,-0.32)/0.88,vec2(0.45,-0.70)/0.55,night_mix)*(17.5-wp.y);
 float pool=smoothstep(0.15,0.85,0.5+swell19(q*0.42+vec2(TIME*0.13,TIME*0.07))*0.65+swell19(q*1.17+vec2(-TIME*0.27,TIME*0.19)+vec2(19.1,7.3))*0.24);
 ALBEDO=base*(0.94+pool*0.12);
 EMISSION=mix(vec3(0.026,0.024,0.012),vec3(0.002,0.005,0.011),night_mix)*pool;
 ROUGHNESS=1.0;
}
"""
