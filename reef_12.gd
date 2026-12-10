extends "res://reef_11.gd"

var fauna_clock := 0.0
var sea_stars: Array[Node3D] = []
var star_homes: Array[Vector3] = []
var star_phases: Array[float] = []
var big_swimmers: Array[Node3D] = []
var swimmer_mats: Array[ShaderMaterial] = []
var reef_shark: Node3D
var shark_skin: ShaderMaterial
var rock_obstacles: Array[MeshInstance3D] = []

func _ready() -> void:
	super._ready()
	for child in get_children():
		if child is MeshInstance3D and child.mesh is SphereMesh and child.scale.x > 0.5:
			rock_obstacles.append(child)
	create_sea_stars()
	create_big_swimmers()

func seabed_height(x: float, z: float) -> float:
	return 0.20*sin(x*0.46)*cos(z*0.37)+0.10*sin(z*0.95+x*0.3)

func clear_sand(p: Vector3) -> bool:
	for rock in rock_obstacles:
		if rock.position.y-rock.scale.y*0.7 > 0.6:
			continue
		var d := Vector2(p.x-rock.position.x,p.z-rock.position.z)
		if d.length() < maxf(rock.scale.x,rock.scale.z)*0.7+1.15:
			return false
	return true

func star_point(a: float, radial: float) -> Vector3:
	var arm := pow(0.5+0.5*cos(a*5.0),1.35)
	var radius := lerpf(0.19,0.54,arm)*radial
	var y := 0.035+0.095*(1.0-radial*radial)
	return Vector3(cos(a)*radius,y,sin(a)*radius)

func fauna_vertex(st: SurfaceTool,p: Vector3,c: Color) -> void:
	st.set_color(c)
	st.add_vertex(p)

func fauna_tri(st: SurfaceTool,a: Vector3,b: Vector3,c: Vector3,tint: Color) -> void:
	fauna_vertex(st,a,tint)
	fauna_vertex(st,b,tint)
	fauna_vertex(st,c,tint)

func make_star_mesh() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var tint := Color(1,1,1)
	for i in range(80):
		var a := TAU*float(i)/80.0
		var b := TAU*float(i+1)/80.0
		fauna_tri(st,Vector3(0,0.13,0),star_point(b,0.33),star_point(a,0.33),tint)
		for j in range(1,3):
			var inner := float(j)/3.0
			var outer := float(j+1)/3.0
			var p := star_point(a,inner)
			var q := star_point(b,inner)
			var u := star_point(a,outer)
			var v := star_point(b,outer)
			fauna_tri(st,p,v,u,tint)
			fauna_tri(st,p,q,v,tint)
		var e := star_point(a,1.0)
		var f := star_point(b,1.0)
		var g := Vector3(e.x,0.0,e.z)
		var h := Vector3(f.x,0.0,f.z)
		fauna_tri(st,e,h,f,tint)
		fauna_tri(st,e,g,h,tint)
	st.generate_normals()
	return st.commit()

func star_material(tint: Color) -> ShaderMaterial:
	var m := shader_material("""shader_type spatial;
render_mode cull_disabled;
uniform vec4 star_tint : source_color;
varying vec3 lp;
void vertex(){
 lp=VERTEX;
 float a=atan(VERTEX.z,VERTEX.x);
 float r=length(VERTEX.xz);
 VERTEX.y+=sin(TIME*0.65+a*5.0)*r*r*0.045;
}
void fragment(){
 vec2 p=lp.xz*70.0;
 float grain=fract(sin(dot(floor(p),vec2(127.1,311.7)))*43758.5453);
 float bead=1.0-smoothstep(0.12,0.36,length(fract(p)-0.5));
 float ridge=pow(abs(cos(atan(lp.z,lp.x)*5.0)),12.0);
 ALBEDO=star_tint.rgb*(0.77+grain*0.20+bead*0.25+ridge*0.14);
 ROUGHNESS=0.86;
}""")
	m.set_shader_parameter("star_tint",tint)
	return m

func create_sea_stars() -> void:
	var mesh := make_star_mesh()
	var colors: Array[Color]=[Color(0.91,0.34,0.13),Color(0.72,0.16,0.12),Color(0.89,0.60,0.23)]
	var mats: Array[ShaderMaterial]=[]
	for c in colors:
		mats.append(star_material(c))
	var local_rng := RandomNumberGenerator.new()
	local_rng.seed=12012
	for attempt in range(220):
		if sea_stars.size() >= 12:
			break
		var p := Vector3(local_rng.randf_range(-10,10),0,local_rng.randf_range(-28,8))
		if sea_stars.size()<4:
			p=Vector3(local_rng.randf_range(-3,3),0,local_rng.randf_range(0,9))
		if not clear_sand(p):
			continue
		var separated := true
		for home in star_homes:
			if home.distance_to(p)<1.5:
				separated=false
		if not separated:
			continue
		var n := mesh_at(mesh,p,mats[sea_stars.size()%3])
		n.scale=Vector3.ONE*local_rng.randf_range(0.55,0.92)
		n.rotation.y=local_rng.randf_range(0,TAU)
		sea_stars.append(n)
		star_homes.append(p)
		star_phases.append(local_rng.randf_range(0,TAU))

func body_ring(row: Vector4,a: float) -> Vector3:
	return Vector3(row.x,row.w+cos(a)*row.y,sin(a)*row.z)

func fish_tint(p: Vector3,shark: bool) -> Color:
	var blend := smoothstep(-0.20,0.20,p.y)
	if shark:
		return Color(0.81,0.86,0.81).lerp(Color(0.25,0.36,0.39),blend)
	return Color(0.83,0.89,0.82).lerp(Color(0.19,0.49,0.56),blend)

func swimmer_vertex(st: SurfaceTool,p: Vector3,shark: bool) -> void:
	fauna_vertex(st,p,fish_tint(p,shark))

func solid_fin(st: SurfaceTool,points: PackedVector3Array,thickness: Vector3,tint: Color) -> void:
	var center := Vector3.ZERO
	for p in points:
		center+=p
	center/=float(points.size())
	for i in range(points.size()):
		var j := (i+1)%points.size()
		fauna_tri(st,center+thickness,points[i],points[j],tint)
		fauna_tri(st,center-thickness,points[j],points[i],tint)

func make_swimmer_mesh(shark: bool) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rings: Array[Vector4]=[
		Vector4(-1.43,0.035,0.04,0),Vector4(-1.20,0.09,0.075,0),
		Vector4(-0.85,0.17,0.13,0),Vector4(-0.40,0.29,0.24,0),
		Vector4(0.05,0.34,0.29,0),Vector4(0.48,0.30,0.26,0),
		Vector4(0.85,0.22,0.21,-0.01),Vector4(1.12,0.13,0.14,-0.035),
		Vector4(1.34,0.035,0.045,-0.055),Vector4(1.39,0.008,0.009,-0.06)]
	if not shark:
		rings=[Vector4(-1.05,0.025,0.025,0),Vector4(-0.85,0.09,0.055,0),Vector4(-0.50,0.25,0.13,0),Vector4(0,0.40,0.19,0),Vector4(0.45,0.34,0.16,0),Vector4(0.75,0.19,0.10,0),Vector4(0.95,0.015,0.012,0)]
	for i in range(rings.size()-1):
		for j in range(24):
			var a := TAU*float(j)/24.0
			var b := TAU*float(j+1)/24.0
			var p := body_ring(rings[i],a)
			var q := body_ring(rings[i+1],a)
			var u := body_ring(rings[i],b)
			var v := body_ring(rings[i+1],b)
			for pt in [p,q,v,p,v,u]:
				swimmer_vertex(st,pt,shark)
	var fin_color := Color(0.27,0.39,0.43) if shark else Color(0.27,0.57,0.59)
	if shark:
		solid_fin(st,PackedVector3Array([Vector3(0.40,0.23,0),Vector3(0.06,0.84,0),Vector3(-0.13,0.94,0),Vector3(-0.24,0.48,0),Vector3(-0.57,0.24,0)]),Vector3(0,0,0.045),fin_color)
		solid_fin(st,PackedVector3Array([Vector3(-0.85,0.12,0),Vector3(-1.04,0.40,0),Vector3(-1.20,0.12,0)]),Vector3(0,0,0.025),fin_color)
		solid_fin(st,PackedVector3Array([Vector3(-1.36,0,0),Vector3(-1.70,0.46,0),Vector3(-2.03,0.78,0),Vector3(-1.80,0.14,0),Vector3(-1.69,-0.06,0),Vector3(-1.98,-0.57,0),Vector3(-1.56,-0.20,0)]),Vector3(0,0,0.045),fin_color)
		for side in [-1,1]:
			var s := float(side)
			solid_fin(st,PackedVector3Array([Vector3(0.64,-0.13,s*0.19),Vector3(0.18,-0.24,s*0.72),Vector3(-0.43,-0.33,s*1.04),Vector3(-0.19,-0.15,s*0.24)]),Vector3(0,0.035,0),fin_color)
			solid_fin(st,PackedVector3Array([Vector3(-0.53,-0.12,s*0.10),Vector3(-0.88,-0.25,s*0.43),Vector3(-1.02,-0.11,s*0.09)]),Vector3(0,0.025,0),fin_color)
	else:
		solid_fin(st,PackedVector3Array([Vector3(0.48,0.25,0),Vector3(0.12,0.60,0),Vector3(-0.52,0.43,0),Vector3(-0.83,0.12,0)]),Vector3(0,0,0.025),fin_color)
		solid_fin(st,PackedVector3Array([Vector3(-1.0,0,0),Vector3(-1.46,0.44,0),Vector3(-1.30,0,0),Vector3(-1.46,-0.44,0)]),Vector3(0,0,0.035),fin_color)
		for side in [-1,1]:
			var s := float(side)
			solid_fin(st,PackedVector3Array([Vector3(0.35,-0.08,s*0.14),Vector3(-0.20,-0.31,s*0.44),Vector3(-0.05,-0.04,s*0.16)]),Vector3(0,0.02,0),fin_color)
	st.generate_normals()
	return st.commit()

func swimmer_material(shark: bool,phase: float) -> ShaderMaterial:
	var m := shader_material("""shader_type spatial;
render_mode cull_disabled;
uniform float swim_phase=0.0;
uniform float swim_speed=2.4;
uniform float swim_amp=0.19;
uniform bool shark_kind=false;
varying vec3 lp;
void vertex(){
 lp=VERTEX;
 float w=smoothstep(0.38,1.8,-VERTEX.x);
 VERTEX.z+=sin(TIME*swim_speed+VERTEX.x*2.2+swim_phase)*w*swim_amp;
}
void fragment(){
 vec3 c=COLOR.rgb;
 if(!shark_kind){
  float spots=pow(max(0.0,sin(lp.x*38.0+sin(lp.y*44.0))*cos(lp.y*40.0)),5.0);
  c+=vec3(0.10,0.13,0.12)*spots;
  float stripe=1.0-smoothstep(0.03,0.09,abs(lp.y+0.035));
  c=mix(c,vec3(0.76,0.76,0.34),stripe*0.65);
 }else{
  float tip=smoothstep(0.64,0.90,lp.y)*smoothstep(-0.45,-0.10,lp.x);
  tip=max(tip,smoothstep(0.80,1.04,abs(lp.z)));
  c=mix(c,vec3(0.08,0.13,0.15),tip*0.8);
 }
 ALBEDO=c;
 ROUGHNESS=0.48;
}""")
	m.set_shader_parameter("shark_kind",shark)
	m.set_shader_parameter("swim_phase",phase)
	m.set_shader_parameter("swim_speed",2.3 if shark else 4.0)
	m.set_shader_parameter("swim_amp",0.26 if shark else 0.18)
	return m

func swimmer_details(root: Node3D,shark: bool) -> void:
	var eye := SphereMesh.new()
	eye.radial_segments=10
	eye.rings=6
	var black := material(Color(0.015,0.025,0.028))
	var rim := material(Color(0.42,0.52,0.49))
	for side in [-1,1]:
		var s := float(side)
		var pos := Vector3(0.99,0.035,s*0.158) if shark else Vector3(0.63,0.085,s*0.127)
		var e := mesh_at(eye,pos,rim,root)
		e.scale=Vector3(0.10,0.10,0.065)
		var pupil := mesh_at(eye,pos+Vector3(0.008,0,s*0.027),black,root)
		pupil.scale=Vector3(0.063,0.063,0.038)
		if shark:
			for j in range(5):
				var x := 0.56-float(j)*0.085
				var g := mesh_at(eye,Vector3(x,-0.025,s*(0.252+float(j)*0.006)),black,root)
				g.scale=Vector3(0.015,0.17,0.018)
				g.rotation.z=-0.23

func create_big_swimmers() -> void:
	var mesh := make_swimmer_mesh(false)
	for i in range(3):
		var root := Node3D.new()
		add_child(root)
		var m := swimmer_material(false,float(i)*1.8)
		mesh_at(mesh,Vector3.ZERO,m,root)
		swimmer_details(root,false)
		root.scale=Vector3.ONE*(0.62+float(i)*0.13)
		big_swimmers.append(root)
		swimmer_mats.append(m)
	reef_shark=Node3D.new()
	add_child(reef_shark)
	shark_skin=swimmer_material(true,0.0)
	mesh_at(make_swimmer_mesh(true),Vector3.ZERO,shark_skin,reef_shark)
	swimmer_details(reef_shark,true)
	reef_shark.visible=false

func large_route(t: float,i: int) -> Vector3:
	var f := float(i)
	return Vector3(sin(t)*7.5,7.9+f*0.8+sin(t*1.3+f)*0.45,-5.0+cos(t)*9.0)

func shark_route(u: float,reverse: float) -> Vector3:
	return Vector3(lerpf(-47.0,47.0,u)*reverse,10.3+sin(u*PI)*0.9,-6.5+sin(u*TAU)*4.5)

func point_swimmer(n: Node3D,p: Vector3,d: Vector3) -> void:
	n.position=p
	n.rotation.y=atan2(-d.z,d.x)
	n.rotation.z=asin(clampf(d.y,-0.45,0.45))

func _process(delta: float) -> void:
	super._process(delta)
	fauna_clock+=delta
	for i in range(sea_stars.size()):
		var home := star_homes[i]
		var t := fauna_clock*0.035+star_phases[i]
		var p := home+Vector3(cos(t)*0.36,0,sin(t)*0.36)
		p.y=seabed_height(p.x,p.z)+0.025
		sea_stars[i].position=p
		sea_stars[i].rotation.y+=delta*0.012
	for i in range(big_swimmers.size()):
		var t := fauna_clock*(0.13+float(i)*0.012)+float(i)*2.0
		var p := large_route(t,i)
		var d := (large_route(t+0.01,i)-p).normalized()
		point_swimmer(big_swimmers[i],p,d)
	if reef_shark == null:
		return
	var clock := maxf(0.0,fauna_clock-4.0)
	var cycle := fposmod(clock,82.0)
	reef_shark.visible=fauna_clock>=4.0 and cycle<47.0
	if reef_shark.visible:
		var reverse := 1.0 if int(clock/82.0)%2==0 else -1.0
		var u := cycle/47.0
		var p := shark_route(u,reverse)
		var d := (shark_route(u+0.001,reverse)-p).normalized()
		point_swimmer(reef_shark,p,d)
