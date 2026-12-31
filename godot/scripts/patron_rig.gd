class_name PatronRig
extends Node3D

# A lightweight, texture-preserving cutout rig. The deforming geometry uses the
# existing patron illustrations, so the art and venue lighting remain coherent.
const MOTION=preload("res://scripts/patron_motion.gdshader")
# Per-costume rig heights are normalized to the original alpha-cut artwork.
const JOINTS=[
	Vector4(.235,.400,.559,.520), Vector4(.208,.395,.556,.510),
	Vector4(.202,.381,.562,.505), Vector4(.202,.391,.570,.500),
	Vector4(.194,.374,.532,.485), Vector4(.213,.389,.559,.507),
	Vector4(.198,.378,.537,.505), Vector4(.199,.373,.529,.500),
	Vector4(.197,.390,.567,.510), Vector4(.190,.383,.562,.502),
	Vector4(.194,.385,.553,.504), Vector4(.191,.381,.546,.510),
	Vector4(.198,.393,.568,.515), Vector4(.194,.379,.560,.505),
	Vector4(.201,.388,.567,.500), Vector4(.210,.395,.566,.710),
]
static var shared_mesh:ArrayMesh
var texture:Texture2D
var figure_size:Vector2
var joints:Vector4
var materials:Array[ShaderMaterial]=[]
var elapsed:float=0.0
var phase:float=0.0
var walk:float=0.0
var sway:float=0.0
var breath:float=0.0
var head_tilt:float=0.0
var head_nod:float=0.0
var left_pose:Vector3=Vector3.ZERO
var right_pose:Vector3=Vector3.ZERO
var mood:String="idle"
var pose_target:String="idle"
var seed_offset:float=0.0

static func make_mesh()->ArrayMesh:
	if shared_mesh!=null:return shared_mesh
	# UV subdivisions support a smooth two-joint bend without changing the art.
	const NX=24
	const NY=48
	var verts=PackedVector3Array()
	var uv=PackedVector2Array()
	var indices=PackedInt32Array()
	for y in range(NY+1):
		for x in range(NX+1):
			var u=Vector2(float(x)/NX,float(y)/NY)
			uv.append(u);verts.append(Vector3(u.x-.5,1.-u.y,0))
	for y in range(NY):
		for x in range(NX):
			var a:int=y*(NX+1)+x
			var b:int=a+NX+1
			indices.append_array(PackedInt32Array([a,b,a+1,a+1,b,b+1]))
	var arrays=[]
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX]=verts
	arrays[Mesh.ARRAY_TEX_UV]=uv
	arrays[Mesh.ARRAY_INDEX]=indices
	shared_mesh=ArrayMesh.new()
	shared_mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	return shared_mesh

func setup(art:Texture2D,height:float,theme:int,variant:int,actor_id:int):
	texture=art
	figure_size=Vector2(height*float(texture.get_width())/texture.get_height(),height)
	joints=JOINTS[theme*2+variant]
	seed_offset=fmod(float(actor_id)*1.618,TAU)
	phase=seed_offset
	var tint:Color=Color("#d8e4fa") if theme in [5,6] else Color("#f4e6d7")
	for layer in [0,-1,1]:
		var mesh_node=MeshInstance3D.new()
		mesh_node.name="Body" if layer==0 else ("LeftArm" if layer<0 else "RightArm")
		mesh_node.mesh=make_mesh()
		mesh_node.custom_aabb=AABB(Vector3(-1.5,-.25,-1.),Vector3(3.,3.55,2.))
		mesh_node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var mat=ShaderMaterial.new();mat.shader=MOTION
		mat.set_shader_parameter("artwork",texture)
		mat.set_shader_parameter("tint",tint)
		mat.set_shader_parameter("figure_size",figure_size)
		mat.set_shader_parameter("joints",joints)
		mat.set_shader_parameter("part",layer)
		mesh_node.material_override=mat
		materials.append(mat)
		add_child(mesh_node)
	apply_pose()

func animate(dt:float,moving:bool,patience:float=1.,action:String="",progress:float=0.):
	elapsed+=dt
	phase=fmod(phase+dt*TAU*1.9,TAU)
	var blend:float=1.0-exp(-dt*13.0) if dt>0. else 1.0
	walk=lerpf(walk,1.0 if moving else 0.0,blend)
	var gait:float=sin(phase)
	var next_left=Vector3(-.03,.06,-gait*.34*walk)
	var next_right=Vector3(.03,-.06,gait*.34*walk)
	var next_sway:float=cos(phase)*.018*walk+sin(elapsed*1.5+seed_offset)*.017*(1.-walk)
	var next_breath:float=.012*sin(elapsed*2.1+seed_offset)+.021*(1.-cos(phase*2.))*walk
	var next_head:float=sin(elapsed*1.35+seed_offset)*.045*(1.-walk)
	var next_nod:float=.005
	pose_target="walk" if moving else "idle"
	if not moving and patience<.48 and action=="":
		var wave:float=pow(maxf(0.,sin(elapsed*2.4+seed_offset)),2.)*(1.-patience/.60)
		next_right=Vector3(.13*wave,1.28*wave,.07)
		next_head=-.09*wave
		pose_target="impatient"
	match action:
		"wrong","miss":
			var react:float=sin(PI*clampf(progress,0.,1.))
			next_left=Vector3(-.25*react,-.75*react,-.08*react)
			next_right=Vector3(.30*react,1.12*react,.05)
			next_head=sin(progress*TAU*2.0)*.15*react
			next_sway-=.035*react
			pose_target="frustrated"
		"serve":
			# Lift the drink to mouth level, hold for a sip, then lower it.
			var lift:float=smoothstep(.03,.56,progress)*(1.-smoothstep(.94,1.25,progress))
			var receive:float=smoothstep(0.,.28,progress)
			next_right=Vector3(-.45*lift,-2.43*lift,-.12*receive*(1.-lift))
			next_left=Vector3(-.04,.1,0.)
			next_head=-.055*lift
			next_nod=.055*lift
			pose_target="sip" if progress>=.52 and progress<1.05 else "receive"
	left_pose=left_pose.lerp(next_left,blend)
	right_pose=right_pose.lerp(next_right,blend)
	sway=lerpf(sway,next_sway,blend)
	breath=lerpf(breath,next_breath,blend)
	head_tilt=lerpf(head_tilt,next_head,blend)
	head_nod=lerpf(head_nod,next_nod,blend)
	mood=pose_target
	apply_pose()

func apply_pose():
	for mat in materials:
		mat.set_shader_parameter("phase",phase)
		mat.set_shader_parameter("walk",walk)
		mat.set_shader_parameter("sway",sway)
		mat.set_shader_parameter("breath",breath)
		mat.set_shader_parameter("head_tilt",head_tilt)
		mat.set_shader_parameter("head_nod",head_nod)
	materials[1].set_shader_parameter("arm_pose",left_pose)
	materials[2].set_shader_parameter("arm_pose",right_pose)

func art_point(u:Vector2)->Vector2:
	return Vector2((u.x-.5)*figure_size.x,(1.-u.y)*figure_size.y)

# Identical joint math to the shader, so the real 3D glass follows the hand.
func hand_position(side:int=1)->Vector3:
	var pose:Vector3=right_pose if side>0 else left_pose
	var p:Vector2=art_point(Vector2(.5+float(side)*.408,joints.z))
	var elbow:Vector2=art_point(Vector2(.5+float(side)*.385,joints.y))
	var shoulder:Vector2=art_point(Vector2(.5+float(side)*.31,joints.x))
	p=elbow+(p-elbow).rotated(pose.y)
	p=shoulder+(p-shoulder).rotated(pose.x)
	var local_y:float=p.y-shoulder.y
	p.y=shoulder.y+local_y*cos(pose.z)
	var z:float=-local_y*sin(pose.z)+.105
	var weight:float=smoothstep(.04,.73,p.y/figure_size.y)
	return Vector3(p.x+sway*weight,p.y+breath*weight,z)
