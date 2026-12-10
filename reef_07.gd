extends "res://reef_06.gd"

var reef_stone: ShaderMaterial
var coral_batch: MultiMeshInstance3D

func _ready() -> void:
	super._ready()
	for child in get_children():
		if child is DirectionalLight3D:
			child.light_energy=0.94
		elif child is WorldEnvironment:
			child.environment.ambient_light_energy=0.52
	rng.seed=7707
	build_archway(Vector3(0,0,-13),3.5,1.35,0.0)
	build_archway(Vector3(0,0,-29),4.2,1.55,0.12)
	build_coral_gardens()

func build_cliffs() -> void:
	reef_stone=shader_material("""shader_type spatial;
varying vec3 local_p;
varying vec3 world_p;
void vertex(){
 local_p=VERTEX;
 float v=sin(VERTEX.x*17.0+VERTEX.y*8.0)*cos(VERTEX.z*13.0);
 VERTEX*=1.0+0.11*v+0.09*sin(VERTEX.y*7.0+VERTEX.z*4.0);
 world_p=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz;
}
float hash(vec3 p){return fract(sin(dot(p,vec3(127.1,311.7,74.7)))*43758.5453);}
float noise3(vec3 p){
 vec3 i=floor(p); vec3 f=fract(p); f=f*f*(3.0-2.0*f);
 return mix(mix(mix(hash(i),hash(i+vec3(1,0,0)),f.x),mix(hash(i+vec3(0,1,0)),hash(i+vec3(1,1,0)),f.x),f.y),mix(mix(hash(i+vec3(0,0,1)),hash(i+vec3(1,0,1)),f.x),mix(hash(i+vec3(0,1,1)),hash(i+vec3(1,1,1)),f.x),f.y),f.z);
}
void fragment(){
 vec3 p=world_p;
 float n=noise3(p*2.2)*0.65+noise3(p*9.0)*0.35;
 float layer=sin(p.y*6.0+noise3(p*1.2)*5.0);
 float cracks=pow(1.0-abs(sin(p.y*3.5+noise3(p*2.0)*5.0)),18.0);
 vec3 c=mix(vec3(0.16,0.23,0.24),vec3(0.57,0.49,0.36),n);
 c*=0.87+layer*0.09-cracks*0.22;
 float algae=smoothstep(0.52,0.76,noise3(p*0.9));
 c=mix(c,vec3(0.10,0.29,0.23),algae*0.55);
 float ca=pow(1.0-abs(sin(p.x*2.0+sin(p.z*2.4+TIME*0.4)*1.2)),15.0);
 ALBEDO=c;
 EMISSION=vec3(0.38,0.66,0.56)*ca*0.16;
 ROUGHNESS=0.91;
}""")
	var stone := SphereMesh.new()
	stone.radial_segments=28
	stone.rings=18
	for side in [-1,1]:
		for i in range(9):
			var x := float(side)*rng.randf_range(10.0,18.0)
			var z := -float(i)*4.3
			var n := mesh_at(stone,Vector3(x,1.5,z),reef_stone)
			n.scale=Vector3(rng.randf_range(4,8),rng.randf_range(4,9),rng.randf_range(5,9))
			n.rotation.y=rng.randf_range(0,TAU)
	# Upgrade the existing small rocks too.
	for child in get_children():
		if child is MeshInstance3D and child.mesh is SphereMesh and child.position.y<0.5:
			child.material_override=reef_stone

func build_archway(center: Vector3, radius: float, thickness: float, turn: float) -> void:
	var stone := SphereMesh.new()
	stone.radial_segments=24
	stone.rings=16
	for i in range(13):
		var a := float(i)*PI/12.0
		var p := Vector3(cos(a)*radius,sin(a)*radius+0.65,0).rotated(Vector3.UP,turn)
		var n := mesh_at(stone,center+p,reef_stone)
		n.scale=Vector3(thickness*1.75,thickness*1.8,thickness*2.0)
		n.rotation=Vector3(rng.randf_range(-0.2,0.2),turn+rng.randf_range(-0.3,0.3),a)
	# Rock shoulders form a short tunnel behind the second arch.
	if center.z < -20.0:
		for side in [-1,1]:
			for j in range(3):
				var n := mesh_at(stone,center+Vector3(float(side)*4.1,2.3,-float(j)*2.4),reef_stone)
				n.scale=Vector3(3.3,5.5,3.5)
		for j in range(3):
			var n := mesh_at(stone,center+Vector3(0,5.0,-float(j)*2.4),reef_stone)
			n.scale=Vector3(7.6,2.4,3.5)

func build_coral_gardens() -> void:
	var twig := CylinderMesh.new()
	twig.top_radius=0.62
	twig.bottom_radius=1.0
	twig.height=1.0
	twig.radial_segments=7
	twig.rings=1
	var transforms: Array[Transform3D]=[]
	var colors: Array[Color]=[]
	var palette: Array[Color]=[Color(0.93,0.31,0.27),Color(0.97,0.58,0.31),Color(0.56,0.24,0.70),Color(0.21,0.67,0.60)]
	for i in range(36):
		var side := -1.0 if i%2==0 else 1.0
		var p := Vector3(side*rng.randf_range(3.9,8.5),0.12,rng.randf_range(-35,6))
		var c := palette[i%4]
		var h := rng.randf_range(0.65,1.55)
		for j in range(6):
			var angle := float(j)*TAU/6.0+rng.randf_range(-0.2,0.2)
			var middle := p+Vector3(cos(angle)*h*0.25,h*0.52,sin(angle)*h*0.25)
			var tip := p+Vector3(cos(angle)*h*0.62,h*rng.randf_range(0.85,1.3),sin(angle)*h*0.62)
			coral_segment(transforms,colors,p,middle,h*0.12,c.darkened(0.18))
			coral_segment(transforms,colors,middle,tip,h*0.075,c)
			for k in range(2):
				var angle2 := angle+float(k*2-1)*0.85
				var end := middle.lerp(tip,0.5)+Vector3(cos(angle2)*h*0.34,h*0.40,sin(angle2)*h*0.34)
				coral_segment(transforms,colors,middle.lerp(tip,0.3),end,h*0.046,c.lightened(0.13))
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo=true
	mat.roughness=0.72
	twig.material=mat
	var mm := MultiMesh.new()
	mm.transform_format=MultiMesh.TRANSFORM_3D
	mm.use_colors=true
	mm.mesh=twig
	mm.instance_count=transforms.size()
	for i in range(transforms.size()):
		mm.set_instance_transform(i,transforms[i])
		mm.set_instance_color(i,colors[i])
	coral_batch=MultiMeshInstance3D.new()
	coral_batch.multimesh=mm
	add_child(coral_batch)

func coral_segment(ts: Array[Transform3D], cs: Array[Color], a: Vector3,b: Vector3,rad: float,c: Color) -> void:
	var d := b-a
	var basis := Basis(Quaternion(Vector3.UP,d.normalized())).scaled_local(Vector3(rad,d.length(),rad))
	ts.append(Transform3D(basis,(a+b)*0.5))
	cs.append(c)

func reef_route(t: float,group: int) -> Vector3:
	var g := float(group)
	return Vector3(4.7*sin(t)+1.6*sin(t*1.7+g),2.5+g*1.15+0.65*sin(t*1.3+g),-12.0+8.0*cos(t*0.73)+2.2*sin(t*1.2+g))

func _process(delta: float) -> void:
	super._process(delta)
	for i in range(fish.size()):
		var group := i%3
		var t := elapsed*(0.24+float(group)*0.025)+float(group)*2.1-float(i/3)*0.15
		var p := reef_route(t,group)
		var direction := (reef_route(t+0.025,group)-p).normalized()
		var f := fish[i]
		f.position=p+Vector3(sin(float(i)*5.1)*0.65,sin(float(i)*3.2)*0.35,cos(float(i)*4.7)*0.55)
		f.rotation.y=atan2(-direction.z,direction.x)
		f.rotation.z=asin(clampf(direction.y,-0.5,0.5))
		if i<swim_fins.size():
			swim_fins[i].rotation.y=sin(elapsed*(8.0+float(group))+float(i)*0.82)*0.48
