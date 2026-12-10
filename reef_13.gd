extends "res://reef_12.gd"

# Separate visual upgrade. All inherited controls and other animals remain intact.
var jaws: Node3D

func _ready() -> void:
	super._ready()
	for child in reef_shark.get_children():
		reef_shark.remove_child(child)
		child.queue_free()
	build_predator()

func predator_profile(x: float) -> Vector3:
	var rows: Array[Vector4]=[
		Vector4(-1.48,0.045,0.045,0),Vector4(-1.25,0.08,0.075,0),
		Vector4(-0.95,0.16,0.13,0),Vector4(-0.55,0.29,0.23,0),
		Vector4(-0.05,0.39,0.34,0),Vector4(0.40,0.39,0.35,0),
		Vector4(0.70,0.33,0.31,-0.015),Vector4(0.96,0.26,0.27,-0.025),
		Vector4(1.18,0.19,0.23,-0.035),Vector4(1.38,0.12,0.17,-0.035),
		Vector4(1.52,0.065,0.085,-0.03),Vector4(1.58,0.005,0.005,-0.025)]
	for i in range(rows.size()-1):
		if x<=rows[i+1].x:
			var a := rows[i]
			var b := rows[i+1]
			var t := clampf((x-a.x)/(b.x-a.x),0,1)
			var prev := rows[maxi(0,i-1)]
			var next := rows[mini(rows.size()-1,i+2)]
			var v := Vector3(a.y,a.z,a.w).cubic_interpolate(Vector3(b.y,b.z,b.w),Vector3(prev.y,prev.z,prev.w),Vector3(next.y,next.z,next.w),t)
			return Vector3(maxf(0.005,v.x),maxf(0.005,v.y),v.z)
	return Vector3(0.005,0.005,-0.025)

func predator_point(x: float,a: float) -> Vector3:
	var r := predator_profile(x)
	return Vector3(x,r.z+cos(a)*r.x,sin(a)*r.y)

func mouth_cut(x: float) -> float:
	return 0.0 if x<0.77 else 0.94*smoothstep(0.77,1.05,x)*(1.0-smoothstep(1.36,1.54,x))

func predator_body() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var nx := 78
	var na := 48
	for i in range(nx+1):
		var x := lerpf(-1.48,1.58,float(i)/float(nx))
		var cut := mouth_cut(x)
		for j in range(na+1):
			var a := lerpf(-PI+cut,PI-cut,float(j)/float(na))
			var p := predator_point(x,a)
			var blend := smoothstep(-0.19,0.25,p.y)
			var c := Color(0.79,0.83,0.79).lerp(Color(0.14,0.22,0.27),blend)
			st.set_color(c)
			# Analytical radial normal avoids seams between triangles.
			var r := predator_profile(x)
			var before := predator_point(x-0.003,a)
			var after := predator_point(x+0.003,a)
			var angular := Vector3(0,-sin(a)*r.x,cos(a)*r.y)
			var normal := (angular.cross(after-before)).normalized()
			st.set_normal(normal)
			st.add_vertex(p)
	for i in range(nx):
		for j in range(na):
			var k := i*(na+1)+j
			for idx in [k,k+1,k+na+2,k,k+na+2,k+na+1]:
				st.add_index(idx)
	return st.commit()

func predator_skin() -> ShaderMaterial:
	return shader_material("""shader_type spatial;
render_mode cull_disabled;
varying vec3 p;
void vertex(){
 p=VERTEX;
 float w=smoothstep(0.15,1.9,-p.x);
 float a=TIME*2.65+p.x*2.45;
 VERTEX.z+=sin(a)*w*0.29;
 NORMAL=normalize(vec3(NORMAL.x-cos(a)*w*0.71*NORMAL.z,NORMAL.y,NORMAL.z));
}
void fragment(){
 vec3 c=COLOR.rgb;
 float grain=sin(p.x*86.0+sin(p.z*67.0))*sin(p.y*93.0+p.z*54.0);
 c*=1.0+grain*0.025;
 float g=0.0;
 for(int i=0;i<5;i++){
  float cx=0.43+float(i)*0.071;
  float line=abs(p.x-cx+(p.y+0.03)*0.28+pow(p.y+0.04,2.0)*0.38);
  float mask=(1.0-smoothstep(0.004,0.014,line))*smoothstep(-0.18,-0.12,p.y)*(1.0-smoothstep(0.10,0.17,p.y));
  g=max(g,mask*smoothstep(0.17,0.25,abs(p.z)));
 }
 ALBEDO=mix(c,vec3(0.035,0.052,0.06),g*0.84);
 ROUGHNESS=0.39;
 SPECULAR=0.39;
}""")

func jaw_mesh() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rows := 28
	var cols := 24
	for i in range(rows+1):
		var t := float(i)/rows
		var x := lerpf(0.77,1.43,t)
		var r := predator_profile(x)
		var width := r.y*0.77*sin(PI*t*0.92+0.12)+0.025
		var cy := r.z-r.x-0.06-0.15*sin(PI*t)
		for j in range(cols+1):
			var a := TAU*float(j)/cols
			var p := Vector3(x-0.77,cy+cos(a)*0.065,sin(a)*width)
			st.set_color(Color(0.72,0.76,0.72))
			st.set_normal(Vector3(0,cos(a),sin(a)).normalized())
			st.add_vertex(p)
	for i in range(rows):
		for j in range(cols):
			var k := i*(cols+1)+j
			for idx in [k,k+1,k+cols+2,k,k+cols+2,k+cols+1]:
				st.add_index(idx)
	return st.commit()

func shark_tooth(st: SurfaceTool,p: Vector3,up: float,size: float) -> void:
	var a := p+Vector3(-size*0.40,0,-size*0.25)
	var b := p+Vector3(size*0.40,0,-size*0.25)
	var c := p+Vector3(0,0,size*0.40)
	var tip := p+Vector3(-size*0.16,up*size,0)
	var ivory := Color(0.96,0.95,0.81)
	fauna_tri(st,a,b,tip,ivory)
	fauna_tri(st,b,c,tip,ivory)
	fauna_tri(st,c,a,tip,ivory)
	fauna_tri(st,a,c,b,ivory)

func teeth_mesh(lower: bool) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for side in [-1,1]:
		for i in range(11):
			var t := float(i)/10.0
			var x := lerpf(0.91,1.43,t)
			var r := predator_profile(x)
			var a := PI-mouth_cut(x)
			var z := sin(a)*r.y*float(side)
			var y := r.z+cos(a)*r.x
			if lower:
				var jt := (x-0.77)/0.66
				var w := r.y*0.77*sin(PI*jt*0.92+0.12)+0.025
				z=w*0.82*float(side)
				y=r.z-r.x-0.06-0.15*sin(PI*jt)+0.035
				x-=0.77
			shark_tooth(st,Vector3(x,y,z),1.0 if lower else -1.0,0.060+0.025*sin(PI*t))
	st.generate_normals()
	return st.commit()

func predator_fins() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var c := Color(0.18,0.29,0.34)
	solid_fin(st,PackedVector3Array([Vector3(0.42,0.29,0),Vector3(0.15,0.72,0),Vector3(-0.05,0.94,0),Vector3(-0.15,0.96,0),Vector3(-0.27,0.63,0),Vector3(-0.45,0.38,0),Vector3(-0.70,0.25,0)]),Vector3(0,0,0.06),c)
	solid_fin(st,PackedVector3Array([Vector3(-0.89,0.10,0),Vector3(-1.09,0.38,0),Vector3(-1.25,0.15,0),Vector3(-1.37,0.065,0)]),Vector3(0,0,0.035),c)
	solid_fin(st,PackedVector3Array([Vector3(-1.43,0.05,0),Vector3(-1.76,0.56,0),Vector3(-2.13,0.91,0),Vector3(-2.01,0.49,0),Vector3(-1.83,0.10,0),Vector3(-1.93,-0.30,0),Vector3(-2.08,-0.61,0),Vector3(-1.82,-0.47,0),Vector3(-1.49,-0.08,0)]),Vector3(0,0,0.045),c)
	for side in [-1,1]:
		var s := float(side)
		solid_fin(st,PackedVector3Array([Vector3(0.68,-0.12,s*0.22),Vector3(0.31,-0.20,s*0.72),Vector3(-0.28,-0.32,s*1.18),Vector3(-0.43,-0.33,s*1.12),Vector3(-0.27,-0.21,s*0.62),Vector3(-0.16,-0.14,s*0.23)]),Vector3(0,0.045,0),c)
		solid_fin(st,PackedVector3Array([Vector3(-0.50,-0.16,s*0.14),Vector3(-0.92,-0.30,s*0.47),Vector3(-1.08,-0.12,s*0.09)]),Vector3(0,0.025,0),c)
	st.generate_normals()
	return st.commit()

func build_predator() -> void:
	var skin := predator_skin()
	mesh_at(predator_body(),Vector3.ZERO,skin,reef_shark)
	mesh_at(predator_fins(),Vector3.ZERO,skin,reef_shark)
	var sphere := SphereMesh.new()
	sphere.radial_segments=24
	sphere.rings=16
	var dark := material(Color(0.12,0.035,0.047))
	var cavity := mesh_at(sphere,Vector3(1.055,-0.245,0),dark,reef_shark)
	cavity.scale=Vector3(0.47,0.25,0.36)
	jaws=Node3D.new()
	reef_shark.add_child(jaws)
	jaws.position=Vector3(0.77,0,0)
	var jaw_mat := StandardMaterial3D.new()
	jaw_mat.vertex_color_use_as_albedo=true
	jaw_mat.roughness=0.47
	jaw_mat.cull_mode=BaseMaterial3D.CULL_DISABLED
	mesh_at(jaw_mesh(),Vector3.ZERO,jaw_mat,jaws)
	var teeth_mat := StandardMaterial3D.new()
	teeth_mat.vertex_color_use_as_albedo=true
	teeth_mat.cull_mode=BaseMaterial3D.CULL_DISABLED
	teeth_mat.roughness=0.36
	mesh_at(teeth_mesh(false),Vector3.ZERO,teeth_mat,reef_shark)
	mesh_at(teeth_mesh(true),Vector3.ZERO,teeth_mat,jaws)
	var pupil_mat := material(Color(0.008,0.013,0.016))
	pupil_mat.roughness=0.16
	var iris_mat := material(Color(0.38,0.47,0.48))
	for side in [-1,1]:
		var s := float(side)
		var e := mesh_at(sphere,Vector3(1.13,0.025,s*0.232),iris_mat,reef_shark)
		e.scale=Vector3(0.085,0.075,0.055)
		var pupil := mesh_at(sphere,Vector3(1.14,0.025,s*0.255),pupil_mat,reef_shark)
		pupil.scale=Vector3(0.058,0.057,0.037)
	# A slightly larger visitor, still on the existing non-aggressive route.
	reef_shark.scale=Vector3.ONE*1.15

func _process(delta: float) -> void:
	super._process(delta)
	if jaws != null and reef_shark.visible:
		jaws.rotation.z=-0.12-0.075*(0.5+0.5*sin(fauna_clock*1.35))
		reef_shark.rotation.x=sin(fauna_clock*2.65)*0.035
