extends "res://reef_17.gd"

var beach_rng := RandomNumberGenerator.new()
var crabs18: Array[Node3D] = []
var crab_homes18: Array[Vector3] = []
var crab_radii18: Array[float] = []
var crab_legs18: Array[Array] = []
var crab_claws18: Array[Array] = []
var crab_clock18 := 0.0

func _ready() -> void:
	super._ready()
	beach_rng.seed=18371
	upgrade_sand18()
	scatter_shells18()
	spawn_crabs18()

func upgrade_sand18() -> void:
	sand.shader.code="""shader_type spatial;
uniform float night_mix = 0.0;
varying vec3 wp;
float hash18(vec2 p){
 return fract(sin(dot(p,vec2(127.1,311.7)))*43758.5453);
}
float noise18(vec2 p){
 vec2 i=floor(p), f=fract(p);
 vec2 u=f*f*(3.0-2.0*f);
 return mix(mix(hash18(i),hash18(i+vec2(1,0)),u.x),mix(hash18(i+vec2(0,1)),hash18(i+vec2(1,1)),u.x*0.0+u.y);
}
vec2 hash_grad(vec2 p){
 vec2 h=fract(vec2(dot(p,vec2(127.1,311.7)),dot(p,vec2(269.5,183.3)))*0.1031);
 h=fract(h*vec2(437.585,213.927));
 float a=h.x*6.2831853;
 return vec2(cos(a),sin(a));
}
vec3 wave_noise(vec2 p){
 vec2 i=floor(p), f=fract(p);
 vec2 u=f*f*f*(f*(f*6.0-15.0)+10.0);
 vec2 du=30.0*f*f*(f-1.0)*(f-1.0);
 vec2 ga=hash_grad(i), gb=hash_grad(i+vec2(1,0)), gc=hash_grad(i+vec2(0,1)), gd=hash_grad(i+vec2(1,1));
 float a=dot(ga,f), b=dot(gb,f-vec2(1,0)), c=dot(gc,f-vec2(0,1)), d=dot(gd,f-vec2(1,1));
 vec2 grad=mix(mix(ga,gb,u.x),mix(gc,gd,u.x),u.y);
 grad+=vec2(du.x*mix(b-a,d-c,u.y),du.y*mix(c-a,d-b,u.x));
 return vec3(mix(mix(a,b,u.x),mix(c,d,u.x),u.y),grad);
}
void vertex(){
 VERTEX.y+=0.20*sin(VERTEX.x*0.46)*cos(VERTEX.z*0.37)+0.10*sin(VERTEX.z*0.95+VERTEX.x*0.3);
 wp=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz;
}
void fragment(){
 vec2 p=wp.xz;
 float footprint=max(length(dFdx(p)),length(dFdy(p)));
 float patch=noise18(p*0.38)*0.70+noise18(p*1.25)*0.30;
 float warp=noise18(p*0.62)*4.8+noise18(p*1.8)*0.9;
 float rip=sin(dot(p,vec2(2.2,5.7))+warp);
 float ridge=pow(0.5+0.5*rip,2.3);
 float bandfade=1.0-smoothstep(0.08,0.48,footprint);
 float grainfade=1.0-smoothstep(0.006,0.055,footprint);
 float grain=hash18(floor(p*83.0))-0.5;
 float fleck=step(0.975,hash18(floor(p*31.0)))*grainfade;
 vec3 col=mix(vec3(0.43,0.31,0.18),vec3(0.84,0.67,0.41),0.38+0.55*patch);
 col*=0.93+0.14*ridge*bandfade+grain*0.13*grainfade-fleck*0.21;
 // Same noise and drift as the surface, sampled along the sun direction.
 // Broad refracted light pools rather than the old bright white grid.
 vec2 q=p+mix(vec2(-0.35,-0.32)/0.88,vec2(0.45,-0.70)/0.55,night_mix)*(17.5-wp.y);
 vec3 swell=wave_noise(q*0.42+vec2(TIME*0.13,TIME*0.07));
 vec3 chop=wave_noise(q*1.17+vec2(-TIME*0.27,TIME*0.19)+vec2(19.1,7.3));
 float light_pool=smoothstep(0.18,0.83,0.5+swell.x*0.64+chop.x*0.30);
 ALBEDO=col*(0.89+light_pool*0.18);
 EMISSION=mix(vec3(0.25,0.29,0.17)*0.13,vec3(0.05,0.12,0.24)*0.035,night_mix)*light_pool;
 ROUGHNESS=0.94;
}
"""

func shell_point18(u: float,v: float) -> Vector3:
	var a := (u-0.5)*2.6
	var r := 0.12+0.88*v
	var rib := 0.5+0.5*cos(u*TAU*11.0)
	return Vector3(sin(a)*r*0.55,0.025+sin(v*PI)*0.20+rib*0.035*v,cos(a)*r*0.73-0.33)

func shell_mesh18() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in range(28):
		for j in range(8):
			var u := float(i)/28.0
			var uu := float(i+1)/28.0
			var v := float(j)/8.0
			var vv := float(j+1)/8.0
			var a := shell_point18(u,v)
			var b := shell_point18(uu,v)
			var c := shell_point18(uu,vv)
			var d := shell_point18(u,vv)
			var tint := Color(0.86,0.76,0.65).lerp(Color(1.0,0.96,0.89),v)
			fauna_tri(st,a,c,b,tint)
			fauna_tri(st,a,d,c,tint)
	st.generate_normals()
	return st.commit()

func scatter_shells18() -> void:
	var mesh := shell_mesh18()
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo=true
	mat.cull_mode=BaseMaterial3D.CULL_DISABLED
	mat.roughness=0.46
	mesh.surface_set_material(0,mat)
	var positions: Array[Vector3] = []
	for attempt in range(1800):
		var p := Vector3(beach_rng.randf_range(-28,28),0,beach_rng.randf_range(-39,14))
		if clear_sand(p):
			positions.append(p)
		if positions.size()>=230:
			break
	var mm := MultiMesh.new()
	mm.transform_format=MultiMesh.TRANSFORM_3D
	mm.use_colors=true
	mm.mesh=mesh
	mm.instance_count=positions.size()
	for i in range(positions.size()):
		var p := positions[i]
		p.y=seabed_height(p.x,p.z)+0.015
		var s := beach_rng.randf_range(0.09,0.26)
		var basis := Basis(Vector3.UP,beach_rng.randf_range(0,TAU)).scaled(Vector3.ONE*s)
		mm.set_instance_transform(i,Transform3D(basis,p))
		mm.set_instance_color(i,[Color(1,0.94,0.80),Color(1,0.72,0.63),Color(0.90,0.80,0.66),Color(0.82,0.86,0.90)][i%4])
	var batch := MultiMeshInstance3D.new()
	batch.name="ScallopShells"
	batch.multimesh=mm
	batch.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(batch)

func crab_oval18(parent: Node3D, mesh: SphereMesh, mat: Material, p: Vector3, s: Vector3) -> MeshInstance3D:
	var n := mesh_at(mesh,p,mat,parent)
	n.scale=s
	return n

func spawn_crabs18() -> void:
	var oval := SphereMesh.new()
	oval.radial_segments=12
	oval.rings=8
	var dark := material(Color(0.055,0.024,0.018))
	for attempt in range(1600):
		if crabs18.size()>=12:
			break
		var home := Vector3(beach_rng.randf_range(-18,18),0,beach_rng.randf_range(-32,11))
		var radius := beach_rng.randf_range(0.75,1.6)
		var safe := clear_sand(home)
		for k in range(12):
			var a := TAU*float(k)/12.0
			if not clear_sand(home+Vector3(cos(a)*radius,0,sin(a)*radius)):
				safe=false
				break
		if not safe:
			continue
		for other in crab_homes18:
			if other.distance_to(home)<2.5:
				safe=false
		if not safe:
			continue
		var root := Node3D.new()
		root.name="SandCrab"+str(crabs18.size())
		add_child(root)
		root.position=home
		var scale_crab := beach_rng.randf_range(0.74,1.12)
		root.scale=Vector3.ONE*scale_crab
		var body_color := Color(0.59,0.16,0.075).lerp(Color(0.83,0.40,0.15),beach_rng.randf())
		crabs18.append(root)
		crab_homes18.append(home)
		crab_radii18.append(radius)
		if install_crab_model(root):
			crab_legs18.append([])
			crab_claws18.append([])
			continue
		var body_mat := material(body_color)
		var leg_mat := material(Color(0.54,0.22,0.11))
		var underside := material(Color(0.84,0.48,0.26))
		crab_oval18(root,oval,underside,Vector3(0,0.15,0),Vector3(0.42,0.14,0.30))
		crab_oval18(root,oval,body_mat,Vector3(0,0.22,0),Vector3(0.54,0.26,0.38))
		var legs: Array[Node3D] = []
		var claws: Array[Node3D] = []
		for side in [-1,1]:
			var sign_x := float(side)
			for k in range(4):
				var pivot := Node3D.new()
				root.add_child(pivot)
				pivot.position=Vector3(sign_x*0.19,0.16,0.13-float(k)*0.095)
				var upper := crab_oval18(pivot,oval,leg_mat,Vector3(sign_x*0.095,0.015,0),Vector3(0.22,0.07,0.065))
				upper.rotation.z=sign_x*0.18
				var lower := crab_oval18(pivot,oval,body_mat,Vector3(sign_x*0.22,-0.065,0),Vector3(0.065,0.23,0.06))
				lower.rotation.z=sign_x*0.53
				legs.append(pivot)
			var arm := Node3D.new()
			root.add_child(arm)
			arm.position=Vector3(sign_x*0.16,0.21,-0.15)
			crab_oval18(arm,oval,leg_mat,Vector3(sign_x*0.09,0,-0.10),Vector3(0.18,0.10,0.22))
			crab_oval18(arm,oval,body_mat,Vector3(sign_x*0.17,0.02,-0.22),Vector3(0.19,0.14,0.17))
			for jaw in [-1,1]:
				var finger := crab_oval18(arm,oval,body_mat,Vector3(sign_x*0.17+float(jaw)*0.055,0.025,-0.32),Vector3(0.075,0.09,0.17))
				finger.rotation.y=float(jaw)*0.32
			claws.append(arm)
			crab_oval18(root,oval,body_mat,Vector3(sign_x*0.095,0.34,-0.135),Vector3(0.045,0.13,0.045))
			crab_oval18(root,oval,dark,Vector3(sign_x*0.095,0.40,-0.15),Vector3(0.063,0.063,0.063))
		crab_legs18.append(legs)
		crab_claws18.append(claws)

func install_crab_model(_root: Node3D) -> bool:
	return false

func _process(delta: float) -> void:
	super._process(delta)
	sand.set_shader_parameter("night_mix",night17)
	crab_clock18+=delta
	for i in range(crabs18.size()):
		var root := crabs18[i]
		var t := crab_clock18*(0.30+float(i%3)*0.045)+float(i)*2.1
		var a := t+0.40*sin(t*1.7)
		var radius := crab_radii18[i]
		var p := crab_homes18[i]+Vector3(cos(a)*radius,0,sin(a)*radius*0.75)
		p.y=seabed_height(p.x,p.z)+0.025
		root.position=p
		var direction := Vector3(-sin(a),0,cos(a)*0.75)
		root.rotation.y=atan2(-direction.z,direction.x)
		var legs: Array=crab_legs18[i]
		for j in range(legs.size()):
			var leg: Node3D=legs[j]
			var side := -1.0 if j<4 else 1.0
			var phase := crab_clock18*8.5+float(j)*PI*0.75+float(i)
			leg.rotation.y=sin(phase)*0.28*side
			leg.rotation.z=maxf(0.0,sin(phase))*0.23*side
		for j in range(crab_claws18[i].size()):
			var claw: Node3D=crab_claws18[i][j]
			claw.rotation.y=sin(crab_clock18*2.1+float(i+j))*0.20
