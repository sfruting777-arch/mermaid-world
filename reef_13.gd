extends "res://reef_12.gd"

# Restore the proven Reef 12 shark mesh. The mouth is a shallow painted
# lip/teeth detail on the intact surface, not a hole or detached jaw.
func _ready() -> void:
	super._ready()
	var skin := shader_material("""shader_type spatial;
render_mode cull_disabled;
varying vec3 lp;
void vertex(){
 lp=VERTEX;
 float w=smoothstep(0.38,1.8,-VERTEX.x);
 VERTEX.z+=sin(TIME*2.3+VERTEX.x*2.2)*w*0.26;
}
void fragment(){
 vec3 c=COLOR.rgb;
 float back=smoothstep(-0.12,0.25,lp.y);
 c=mix(c,vec3(0.12,0.22,0.27),back*0.48);
 float tip=smoothstep(0.64,0.90,lp.y)*smoothstep(-0.45,-0.10,lp.x);
 tip=max(tip,smoothstep(0.80,1.04,abs(lp.z)));
 c=mix(c,vec3(0.08,0.13,0.15),tip*0.8);
 // Wrap a narrow crescent around the lower snout of the original mesh.
 float center_y=mix(-0.01,-0.055,clamp((lp.x-0.85)/0.49,0.0,1.0));
 float angle=atan(abs(lp.z),max(0.0001,center_y-lp.y));
 float u=clamp(angle/1.42,0.0,1.0);
 float lip_x=1.22-0.37*u*u;
 float width=0.034*(1.0-smoothstep(1.15,1.42,angle));
 float d=lp.x-lip_x;
 float region=smoothstep(0.76,0.84,lp.x)*(1.0-smoothstep(1.31,1.36,lp.x))*(1.0-smoothstep(1.23,1.42,angle))*step(lp.y,center_y+0.012);
 float mouth=(1.0-smoothstep(max(0.0,width-0.006),width+0.006,abs(d)))*region;
 c=mix(c,vec3(0.045,0.023,0.028),mouth*0.94);
 // Tiny ivory triangles on the forward lip; never protrude from the mesh.
 float teeth=1.0-abs(fract(angle*7.0)-0.5)*2.0;
 float tooth_depth=0.014*teeth;
 float tooth=(1.0-smoothstep(tooth_depth,tooth_depth+0.003,width-d))*step(d,width)*step(0.0,d)*mouth;
 c=mix(c,vec3(0.88,0.86,0.72),tooth*0.87);
 ALBEDO=c;
 ROUGHNESS=0.48;
 SPECULAR=0.32;
}""")
	for child in reef_shark.get_children():
		if child is MeshInstance3D and child.material_override == shark_skin:
			child.material_override=skin
	shark_skin=skin
	reef_shark.scale=Vector3.ONE*1.10
