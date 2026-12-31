class_name LoungeScene
extends Node3D

const BASE_COUNTER_WIDTH=10.86
var lane_positions:Array[float]=[-3.10,0.0,3.10]
var venue_wall:MeshInstance3D
var venue_decor:VenueDecor
var floor_group:Node3D
var counter_group:Node3D
var station_groups:Array[Node3D]=[]
var column_groups:Array[Node3D]=[]
var frame_size:Vector2=Vector2(1280,500)
var framed_width:float=11.7
var camera:Camera3D
var architecture:Node3D
var customers:Node3D
var actors:Dictionary={}
var lane_lights:Array[MeshInstance3D]=[]
var station_mats:Array[StandardMaterial3D]=[]
var key_light:DirectionalLight3D
var fill_light:DirectionalLight3D
var ambient:WorldEnvironment
var theme_index:int=-1
var clock:float=0.0
var accent:Color=Color("#5af2d2")
var quality:bool=true
var shadow_mat:StandardMaterial3D
var actor_mats:Dictionary={}
var actor_meshes:Dictionary={}
func _ready():
	ambient=WorldEnvironment.new()
	var env=Environment.new()
	env.background_mode=Environment.BG_COLOR
	env.background_color=Color("#09101b")
	env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color=Color("#dae6f9")
	env.ambient_light_energy=0.64
	env.tonemap_mode=Environment.TONE_MAPPER_FILMIC
	ambient.environment=env
	add_child(ambient)
	key_light=DirectionalLight3D.new()
	key_light.rotation_degrees=Vector3(-48,-22,0)
	key_light.light_energy=1.25
	key_light.shadow_enabled=true
	key_light.directional_shadow_max_distance=65
	add_child(key_light)
	fill_light=DirectionalLight3D.new()
	fill_light.rotation_degrees=Vector3(-30,155,0)
	fill_light.light_energy=0.45
	fill_light.light_color=Color("#a5c5ff")
	add_child(fill_light)
	camera=Camera3D.new()
	camera.projection=Camera3D.PROJECTION_ORTHOGONAL
	camera.keep_aspect=Camera3D.KEEP_HEIGHT
	camera.current=true
	add_child(camera)
	shadow_mat=material(Color(0.015,0.02,0.031,0.38),0.99,0.0)
	shadow_mat.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	customers=Node3D.new()
	add_child(customers)
	set_venue(0)
	frame_camera(Vector2(1280,500))
func material(c:Color,rough:float=0.6,metal:float=0.0)->StandardMaterial3D:
	var m=StandardMaterial3D.new()
	m.albedo_color=c;m.roughness=rough;m.metallic=metal
	m.texture_filter=BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	return m
func lit(c:Color,energy:float=0.8)->StandardMaterial3D:
	var m=material(c,0.45)
	m.emission_enabled=true;m.emission=c;m.emission_energy_multiplier=energy
	return m
func mesh_box(parent:Node3D,at:Vector3,dimensions:Vector3,mat:Material)->MeshInstance3D:
	var obj=MeshInstance3D.new()
	var mesh=BoxMesh.new();mesh.size=dimensions
	obj.mesh=mesh;obj.material_override=mat;obj.position=at
	parent.add_child(obj);return obj
func cylinder(parent:Node3D,at:Vector3,rad_top:float,rad_bottom:float,height:float,mat:Material,sides:int=32)->MeshInstance3D:
	var obj=MeshInstance3D.new()
	var m=CylinderMesh.new()
	m.top_radius=rad_top;m.bottom_radius=rad_bottom;m.height=height;m.radial_segments=sides
	obj.mesh=m;obj.material_override=mat;obj.position=at
	parent.add_child(obj);return obj
func ball(parent:Node3D,at:Vector3,dimensions:Vector3,mat:Material)->MeshInstance3D:
	var obj=MeshInstance3D.new()
	var mesh=SphereMesh.new();mesh.radius=0.5;mesh.height=1.0;mesh.radial_segments=24;mesh.rings=12
	obj.mesh=mesh;obj.scale=dimensions;obj.material_override=mat;obj.position=at
	parent.add_child(obj);return obj
func texture_wall(index:int):
	var quad=MeshInstance3D.new()
	var mesh=QuadMesh.new();mesh.size=Vector2(17.2,9.675)
	quad.mesh=mesh
	var m=material(Color.WHITE)
	m.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	m.cull_mode=BaseMaterial3D.CULL_DISABLED
	m.albedo_color=ShiftState.VENUES[index].wall.darkened(.36)
	quad.material_override=m;quad.position=Vector3(0,3.8,-6.7)
	quad.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	architecture.add_child(quad)
	venue_wall=quad
func set_venue(index:int):
	if theme_index==index:return
	theme_index=index
	if is_instance_valid(architecture):
		remove_child(architecture);architecture.queue_free()
	architecture=Node3D.new()
	add_child(architecture)
	station_groups.clear();column_groups.clear()
	var v:Dictionary=ShiftState.VENUES[index]
	accent=v.accent
	key_light.light_color=v.light
	ambient.environment.ambient_light_color=Color("#b3d0db") if index==0 else Color("#c1c1f3")
	var dark=material(Color("#101922"),.77)
	var brass=material(Color("#bb8a42") if index in [0,1,3,7] else Color("#a9bbd8"),.28,.82)
	var black=material(Color("#18212b"),.40,.24)
	var stone=ShaderMaterial.new()
	stone.shader=preload("res://scripts/polished_top.gdshader")
	stone.set_shader_parameter("base_color",Color("#e0daca") if index==2 else (Color("#182631") if index in [0,1,3,7] else Color("#1c2135")))
	var wood=ShaderMaterial.new()
	wood.shader=preload("res://scripts/walnut.gdshader")
	wood.set_shader_parameter("base_color",v.wood)
	var led=lit(accent,1.6)
	texture_wall(index)
	venue_decor=VenueDecor.new();architecture.add_child(venue_decor);venue_decor.build(index,v)
	# Stone floor, with individual seams, brushed brass tracks and inset mats.
	var floor_m=material(v.floor,.64,.10)
	floor_group=Node3D.new();architecture.add_child(floor_group)
	mesh_box(floor_group,Vector3(0,-.14,-.80),Vector3(17,.25,13),floor_m)
	if index==2:
		var tiles:=MultiMesh.new()
		tiles.transform_format=MultiMesh.TRANSFORM_3D
		var tile_mesh:=BoxMesh.new();tile_mesh.size=Vector3(.97,.022,.97);tile_mesh.material=material(Color("#e3e1d9"),.63,.05)
		tiles.mesh=tile_mesh;tiles.instance_count=102
		var n:int=0
		for x in range(-8,9):
			for z in range(-6,6):
				if (x+z)%2==0:
					tiles.set_instance_transform(n,Transform3D(Basis.IDENTITY,Vector3(x,.008,z)));n+=1
		var tile_instance:=MultiMeshInstance3D.new();tile_instance.multimesh=tiles;floor_group.add_child(tile_instance)
	for x in range(-8,9):
		mesh_box(floor_group,Vector3(float(x),.002,-.8),Vector3(.012,.01,13),dark)
	for z in range(-6,6):
		mesh_box(floor_group,Vector3(0,.003,float(z)),Vector3(17,.01,.012),dark)
	# Keep columns near the edges, while the island spans the available view.
	for side in [-1,1]:
		var column=Node3D.new();architecture.add_child(column);column_groups.append(column)
		mesh_box(column,Vector3(0,2.0,-2.1),Vector3(.25,4.0,6.1),dark)
		mesh_box(column,Vector3(-side*.13,2.3,-4.9),Vector3(.10,4.5,.18),brass)
		mesh_box(column,Vector3(-side*.20,2.3,-4.82),Vector3(.036,4.3,.08),led)
	counter_group=Node3D.new();architecture.add_child(counter_group)
	mesh_box(counter_group,Vector3(0,.49,2.65),Vector3(10.55,.94,1.38),wood)
	if index in [0,1,3,7]:
		for i in range(32):
			mesh_box(counter_group,Vector3(-5.10+float(i)*.329,.49,3.36),Vector3(.19,.83,.035),wood)
	elif index==2:
		for i in range(3):mesh_box(counter_group,Vector3(0,.28+i*.22,3.37),Vector3(10.5,.058,.07),brass)
	else:
		for i in range(9):
			mesh_box(counter_group,Vector3(-4.76+float(i)*1.19,.49,3.36),Vector3(1.03,.60,.05),black)
			mesh_box(counter_group,Vector3(-4.76+float(i)*1.19,.49,3.40),Vector3(.78,.038,.05),led)
	mesh_box(counter_group,Vector3(0,.105,3.39),Vector3(10.68,.11,.065),brass)
	mesh_box(counter_group,Vector3(0,.85,3.39),Vector3(10.68,.050,.07),led)
	mesh_box(counter_group,Vector3(0,1.001,2.65),Vector3(10.86,.14,1.62),stone)
	mesh_box(counter_group,Vector3(0,1.04,3.48),Vector3(10.86,.036,.055),brass)
	mesh_box(counter_group,Vector3(0,.19,3.64),Vector3(10.45,.06,.09),brass)
	lane_lights.clear();station_mats.clear()
	for i in range(3):
		var station=Node3D.new();architecture.add_child(station);station_groups.append(station)
		var x:float=0.0
		mesh_box(station,Vector3(x,.017,-1.15),Vector3(2.48,.035,5.2),material(v.floor.darkened(.28),.9))
		for edge in [-1,1]:
			var ex:float=x+edge*1.23
			mesh_box(station,Vector3(ex,.047,-1.15),Vector3(.033,.025,5.2),led)
			for z in [-3.6,-.6]:
				cylinder(station,Vector3(ex,.46,z),.038,.038,.92,brass,16)
				ball(station,Vector3(ex,.94,z),Vector3(.105,.105,.105),brass)
			mesh_box(station,Vector3(ex,.78,-2.1),Vector3(.044,.04,3.0),brass)
		mesh_box(station,Vector3(x,1.09,2.48),Vector3(2.62,.035,1.10),black)
		var sm=lit(accent.darkened(.55),.4)
		var stripe=mesh_box(station,Vector3(x,1.11,3.016),Vector3(2.57,.025,.046),sm)
		lane_lights.append(stripe);station_mats.append(sm)
		# Real cocktail equipment: chrome shaker, jigger, glassware, garnish trays.
		cylinder(station,Vector3(x-1.05,1.26,2.95),.105,.135,.31,brass)
		cylinder(station,Vector3(x-1.05,1.45,2.95),.082,.104,.075,brass)
		cylinder(station,Vector3(x-1.05,1.51,2.95),.055,.07,.045,brass)
		cylinder(station,Vector3(x+.98,1.16,2.94),.115,.065,.15,brass)
		cylinder(station,Vector3(x+.98,1.07,2.94),.065,.105,.10,brass)
		for j in range(3):
			var bcol:Color=ShiftState.DRINKS[(i+j)%4].color.darkened(.18)
			bottle(station,Vector3(x-.86+float(j)*.30,1.1,1.98),bcol,brass)
		for j in range(2):
			var g=glass(station,ShiftState.DRINKS[(i+j)%4].color)
			g.position=Vector3(x+.72+float(j)*.28,1.1,2.09)
		# Station plate facing patrons: a crisp brass-edged numeral in 3D.
		var mark=Label3D.new()
		mark.text=str(i+1);mark.font_size=90;mark.pixel_size=.006;mark.modulate=Color("#c5d8da")
		mark.outline_size=6;mark.position=Vector3(x,.54,3.38)
		station.add_child(mark)
	frame_camera(frame_size)
func bottle(parent:Node3D,at:Vector3,col:Color,metal:Material):
	var glass_mat=material(col,.24,.12)
	cylinder(parent,at+Vector3(0,.14,0),.095,.095,.28,glass_mat)
	cylinder(parent,at+Vector3(0,.3,0),.046,.091,.075,glass_mat)
	cylinder(parent,at+Vector3(0,.36,0),.043,.043,.06,glass_mat)
	cylinder(parent,at+Vector3(0,.405,0),.047,.047,.04,metal)
	mesh_box(parent,at+Vector3(0,.14,.096),Vector3(.14,.13,.009),material(Color("#eee1c4"),.72))
func glass(parent:Node3D,col:Color)->Node3D:
	var holder=Node3D.new();parent.add_child(holder)
	var rim=material(Color("#d9efff"),.15,.4)
	var liquid=material(col,.26,.07)
	var translucent=material(Color(.65,.89,.99,.31),.12,.0)
	translucent.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	cylinder(holder,Vector3(0,.12,0),.105,.084,.24,translucent)
	cylinder(holder,Vector3(0,.10,0),.092,.073,.176,liquid)
	cylinder(holder,Vector3(0,.242,0),.107,.107,.016,rim)
	cylinder(holder,Vector3(0,.014,0),.086,.086,.025,rim)
	ball(holder,Vector3(.087,.243,0),Vector3(.085,.085,.085),material(col.lightened(.22),.57))
	return holder
func frame_camera(s:Vector2):
	if s.x<1 or s.y<1:return
	frame_size=s
	var aspect:float=s.x/s.y
	# Match the island to the entire camera width, rather than zooming out to
	# expose the edges of a fixed scenery model. Keep people and equipment
	# undistorted: only the counter, floor and position of each station adapt.
	camera.size=maxf(6.1,11.7/aspect)
	framed_width=camera.size*aspect
	var target=Vector3(0,1.76,0.0)
	var pitch:float=deg_to_rad(28.0 if aspect<1.1 else 17.5)
	camera.position=target+Vector3(0,sin(pitch),cos(pitch))*30.0
	camera.look_at(target)
	for i in range(3):
		lane_positions[i]=(float(i)-1.0)*framed_width/3.0
		if i<station_groups.size():station_groups[i].position.x=lane_positions[i]
	if is_instance_valid(counter_group):
		counter_group.scale.x=framed_width*.965/BASE_COUNTER_WIDTH
	if is_instance_valid(floor_group):
		floor_group.scale.x=maxf(1.0,framed_width*1.12/17.0)
		floor_group.scale.z=maxf(1.25,camera.size/5.7*1.25)
	if is_instance_valid(venue_decor):
		venue_decor.scale.x=maxf(.73,framed_width*1.04/17.0)
	if is_instance_valid(venue_wall):
		var cover:float=maxf(1.0,maxf(framed_width*1.08/17.2,camera.size*1.28/9.675))
		venue_wall.scale=Vector3(cover,cover,1.0)
	for i in range(column_groups.size()):
		column_groups[i].position.x=(-1.0 if i==0 else 1.0)*framed_width*.49
func lane_x(index:int)->float:
	return lane_positions[index]
func set_quality(high:bool):
	quality=high;key_light.shadow_enabled=high
func clear_customers():
	for a in actors.values():
		if is_instance_valid(a):a.queue_free()
	actors.clear()
# Original dressed, volumetric patrons share the venue lighting and cast shadows.
# Reuse primitive meshes and material resources across all animated characters.
func actor_mat(color:Color,rough:float=.74,metal:float=0.)->StandardMaterial3D:
	var k:String=str(color)+":"+str(rough)+":"+str(metal)
	if not actor_mats.has(k):actor_mats[k]=material(color,rough,metal)
	return actor_mats[k]
func actor_shape(parent:Node3D,kind:String,pos:Vector3,dim:Vector3,mat:Material,rot:Vector3=Vector3.ZERO)->MeshInstance3D:
	if not actor_meshes.has(kind):
		var mesh:PrimitiveMesh
		match kind:
			"ball":
				var m:=SphereMesh.new();m.radius=.5;m.height=1.;m.radial_segments=16;m.rings=8;mesh=m
			"capsule":
				var m:=CapsuleMesh.new();m.radius=.34;m.height=1.;m.radial_segments=16;m.rings=6;mesh=m
			"taper":
				var m:=CylinderMesh.new();m.top_radius=.44;m.bottom_radius=.5;m.height=1.;m.radial_segments=14;mesh=m
			_:
				var m:=BoxMesh.new();m.size=Vector3.ONE;mesh=m
		actor_meshes[kind]=mesh
	var item:=MeshInstance3D.new()
	item.mesh=actor_meshes[kind];item.material_override=mat
	item.position=pos;item.scale=dim;item.rotation=rot
	parent.add_child(item);return item
func pivot(parent:Node3D,label:String,pos:Vector3)->Node3D:
	var item:=Node3D.new();item.name=label;item.position=pos;parent.add_child(item);return item
func make_patron(c:Dictionary)->Node3D:
	var person:=Node3D.new();person.name="Patron3D";customers.add_child(person)
	var shadow=cylinder(person,Vector3(0,.017,0),.38,.38,.014,shadow_mat,24)
	shadow.scale.z=.72;shadow.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var type:int=int(c.patron)
	var skin_color:Color=[Color("#d3a182"),Color("#83563c"),Color("#e1b99a"),Color("#ad7a57")][type]
	var skin:=actor_mat(skin_color,.70)
	var skin_dark:=actor_mat(skin_color.darkened(.18),.76)
	var hair:=actor_mat([Color("#36241e"),Color("#211c1c"),Color("#8a6240"),Color("#55312a")][type],.82)
	var outer_color:Color
	match theme_index:
		0:outer_color=[Color("#6e4632"),Color("#36474a"),Color("#9b7754"),Color("#804942")][type]
		1:outer_color=[Color("#405f54"),Color("#4a3c35"),Color("#7e6754"),Color("#5c4f65")][type]
		2:outer_color=[Color("#3b6e74"),Color("#813841"),Color("#d0ae7b"),Color("#455766")][type]
		3:outer_color=[Color("#358078"),Color("#a85d4b"),Color("#d2ad68"),Color("#5c7ca0")][type]
		4:outer_color=[Color("#252c34"),Color("#41484b"),Color("#6a5140"),Color("#563d47")][type]
		5:outer_color=[Color("#56528b"),Color("#303d59"),Color("#ad5989"),Color("#43768a")][type]
		6:outer_color=[Color("#52677d"),Color("#355565"),Color("#746a91"),Color("#77969c")][type]
		_:outer_color=[Color("#426283"),Color("#564a3e"),Color("#a67557"),Color("#467361")][type]
	var cloth:=actor_mat(outer_color,.78)
	var folds:=actor_mat(outer_color.darkened(.19),.86)
	var seam:=actor_mat(outer_color.lightened(.12),.79)
	var under:=actor_mat([Color("#e6d5b8"),Color("#bac1c2"),Color("#d3d6ce"),Color("#b7a89c")][type],.82)
	var pants:=actor_mat([Color("#303a41"),Color("#36332f"),Color("#4d5052"),Color("#2c3a4b")][type],.9)
	var shoe:=actor_mat(Color("#22262a"),.59)
	var eye:=actor_mat(Color("#272328"),.65)
	var white:=actor_mat(Color("#e1dacf"),.6)
	var trim:=actor_mat(Color("#b2a289"),.38,.5)
	var body:=pivot(person,"Body",Vector3.ZERO)
	var broad:float=[1.07,1.13,.91,.97][type]
	# Layered jacket/torso with anatomical silhouette, rounded shoulders and neck.
	actor_shape(body,"ball",Vector3(0,1.05,0),Vector3(.55*broad,.41,.36),pants)
	actor_shape(body,"ball",Vector3(0,1.38,0),Vector3(.66*broad,.79,.37),cloth)
	actor_shape(body,"ball",Vector3(0,1.61,.004),Vector3(.74*broad,.38,.37),cloth)
	actor_shape(body,"ball",Vector3(0,1.42,.178),Vector3(.32*broad,.58,.065),under)
	for side in [-1.,1.]:
		actor_shape(body,"taper",Vector3(side*.16*broad,1.51,.18),Vector3(.19,.44,.06),folds,Vector3(0,0,-side*.29))
		actor_shape(body,"ball",Vector3(side*.24*broad,1.24,.15),Vector3(.17,.15,.06),seam)
	actor_shape(body,"taper",Vector3(0,1.806,0),Vector3(.20,.20,.19),skin)
	actor_shape(body,"ball",Vector3(0,1.09,.184),Vector3(.48,.065,.06),shoe)
	actor_shape(body,"box",Vector3(0,1.09,.221),Vector3(.092,.050,.018),trim)
	for button_y in [1.24,1.39,1.54]:
		actor_shape(body,"ball",Vector3(.04,button_y,.219),Vector3(.031,.031,.022),trim)
	# The head is modeled, not a billboard: face, cheek/jaw, ears, hair, eyes.
	var head:=pivot(body,"Head",Vector3(0,1.88,0))
	actor_shape(head,"ball",Vector3(0,.19,0),Vector3(.375,.485,.365),skin)
	actor_shape(head,"ball",Vector3(0,.085,.025),Vector3(.31,.215,.315),skin)
	for side in [-1.,1.]:
		actor_shape(head,"ball",Vector3(side*.177,.16,.006),Vector3(.08,.13,.11),skin_dark)
		actor_shape(head,"ball",Vector3(side*.074,.221,.168),Vector3(.079,.047,.025),white)
		actor_shape(head,"ball",Vector3(side*.071,.22,.180),Vector3(.030,.031,.019),eye)
		actor_shape(head,"ball",Vector3(side*.074,.259,.163),Vector3(.092,.023,.027),hair,Vector3(0,0,side*.11))
	actor_shape(head,"ball",Vector3(0,.159,.18),Vector3(.065,.10,.094),skin)
	actor_shape(head,"ball",Vector3(0,.093,.173),Vector3(.103,.018,.030),skin_dark)
	actor_shape(head,"ball",Vector3(0,.35,-.017),Vector3(.398,.232,.371),hair)
	actor_shape(head,"ball",Vector3(-.104,.30,.015),Vector3(.201,.22,.357),hair,Vector3(0,0,-.38))
	if type in [2,3]:
		actor_shape(head,"ball",Vector3(.129,.15,-.075),Vector3(.135,.38,.26),hair)
		actor_shape(head,"ball",Vector3(-.126,.13,-.075),Vector3(.135,.40,.28),hair)
	elif type==1:
		actor_shape(head,"ball",Vector3(0,.075,-.02),Vector3(.325,.16,.31),hair)
	# Venue-specific accessories harmonize with the architecture and lighting.
	if theme_index==0 and type in [0,2]:
		actor_shape(head,"ball",Vector3(0,.416,0),Vector3(.68,.066,.52),folds)
		actor_shape(head,"taper",Vector3(0,.49,0),Vector3(.41,.18,.35),cloth)
		actor_shape(head,"ball",Vector3(0,.433,0),Vector3(.43,.032,.37),shoe)
	elif theme_index==6:
		actor_shape(head,"ball",Vector3(0,.247,.176),Vector3(.32,.13,.075),actor_mat(Color("#355d69"),.21,.28))
		actor_shape(head,"ball",Vector3(0,.26,.213),Vector3(.25,.022,.012),actor_mat(accent,.33,.3))
	elif theme_index==7:
		actor_shape(head,"taper",Vector3(0,.415,0),Vector3(.44,.12,.36),folds)
		actor_shape(head,"ball",Vector3(0,.36,.025),Vector3(.54,.052,.42),cloth)
	# Articulated limbs have separate pivots; walk motion is handled in sync().
	for side in [-1.,1.]:
		var tag:String="L" if side<0. else "R"
		var leg:=pivot(body,"Leg"+tag,Vector3(side*.15*broad,1.02,0))
		actor_shape(leg,"capsule",Vector3(0,-.23,0),Vector3(.25,.60,.27),pants)
		actor_shape(leg,"capsule",Vector3(0,-.65,0),Vector3(.21,.57,.22),pants)
		actor_shape(leg,"ball",Vector3(0,-.90,.062),Vector3(.245,.17,.36),shoe)
		actor_shape(leg,"ball",Vector3(0,-.954,.063),Vector3(.25,.06,.37),folds)
		var arm:=pivot(body,"Arm"+tag,Vector3(side*.35*broad,1.62,0))
		arm.rotation.z=side*.11
		actor_shape(arm,"capsule",Vector3(0,-.16,0),Vector3(.25,.47,.25),cloth)
		var fore:=pivot(arm,"Forearm",Vector3(0,-.34,0))
		actor_shape(fore,"capsule",Vector3(0,-.16,.014),Vector3(.19,.43,.20),cloth)
		actor_shape(fore,"ball",Vector3(0,-.34,.016),Vector3(.145,.20,.14),skin)
		actor_shape(fore,"ball",Vector3(side*.06,-.31,.035),Vector3(.07,.10,.075),skin_dark)
	return person
func sync(shift:ShiftState,dt:float):
	clock+=dt
	var live:Dictionary={}
	for lane in range(3):
		var x:float=lane_x(lane)
		for n in range(shift.queues[lane].size()):
			var c:Dictionary=shift.queues[lane][n]
			var id:int=c.id
			live[id]=true
			if not actors.has(id):actors[id]=make_patron(c)
			var person:Node3D=actors[id]
			var moving:bool=not c.ready and float(c.pos)<1.0-float(n)*1.65-.03
			var stride:float=sin(clock*10.5+float(id)) if moving else 0.
			person.position=Vector3(x+(float(n%2)*0.14),absf(stride)*.024,c.pos)
			person.scale=Vector3.ONE
			var body:Node3D=person.get_node("Body")
			body.rotation.y=sin(clock*.9+id)*.06 if c.ready else 0.
			body.get_node("LegL").rotation.x=stride*.29
			body.get_node("LegR").rotation.x=-stride*.29
			body.get_node("ArmL").rotation.x=-stride*.22-.05
			body.get_node("ArmR").rotation.x=stride*.22-.05
			body.get_node("Head").rotation.y=sin(clock*1.2+id)*.09
			body.get_node("ArmR/Forearm").rotation.x=-.11 if moving else -.28+sin(clock*2.1+id)*.09
		if lane<station_mats.size():
			var color:Color=accent if lane==shift.selected else accent.darkened(.65)
			station_mats[lane].albedo_color=color
			station_mats[lane].emission=color
			station_mats[lane].emission_energy_multiplier=1.5 if lane==shift.selected else .35
	for id in actors.keys():
		if not live.has(id):
			if is_instance_valid(actors[id]):actors[id].queue_free()
			actors.erase(id)
func serve_animation(lane:int,drink:int):
	var cup=glass(self,ShiftState.DRINKS[drink].color)
	cup.position=Vector3(lane_x(lane),1.12,3.0)
	var tween=create_tween()
	tween.tween_property(cup,"position",Vector3(lane_x(lane),1.15,1.55),.38).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.tween_interval(.20)
	tween.tween_callback(cup.queue_free)
func order_point(lane:int)->Vector2:
	return camera.unproject_position(Vector3(lane_x(lane),2.72,1.0))
