class_name LoungeScene
extends Node3D

const BASE_COUNTER_WIDTH=10.86
var lane_positions:Array[float]=[-3.10,0.0,3.10]
var venue_wall:MeshInstance3D
var venue_decor:Node3D
var wall_art:Texture2D
var patron_art:Dictionary={}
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
var departures:Dictionary={}
var reactions:Dictionary={}
var lane_lights:Array[MeshInstance3D]=[]
var station_mats:Array[StandardMaterial3D]=[]
var key_light:DirectionalLight3D
var fill_light:DirectionalLight3D
var ambient:WorldEnvironment
var theme_index:int=-1
var clock:float=0.0
var accent:Color=Color("#5af2d2")
var quality:bool=true
var initial_venue:int=0
var shadow_mat:ShaderMaterial

func _ready():
	ambient=WorldEnvironment.new()
	var env=Environment.new()
	env.background_mode=Environment.BG_COLOR
	env.background_color=Color("#09101b")
	env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color=Color("#dae6f9")
	env.ambient_light_energy=0.48
	env.tonemap_mode=Environment.TONE_MAPPER_FILMIC
	ambient.environment=env
	add_child(ambient)
	key_light=DirectionalLight3D.new()
	key_light.rotation_degrees=Vector3(-48,-22,0)
	key_light.light_energy=0.95
	key_light.shadow_enabled=true
	key_light.directional_shadow_max_distance=65
	add_child(key_light)
	fill_light=DirectionalLight3D.new()
	fill_light.rotation_degrees=Vector3(-30,155,0)
	fill_light.light_energy=0.34
	fill_light.light_color=Color("#a5c5ff")
	add_child(fill_light)
	camera=Camera3D.new()
	camera.projection=Camera3D.PROJECTION_ORTHOGONAL
	camera.keep_aspect=Camera3D.KEEP_HEIGHT
	camera.current=true
	add_child(camera)
	shadow_mat=ShaderMaterial.new()
	shadow_mat.shader=preload("res://scripts/contact_shadow.gdshader")
	customers=Node3D.new()
	add_child(customers)
	set_venue(initial_venue)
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

# Photoreal-rendered venue architecture, perspective-correct on a world-space plane.
func texture_wall(index:int):
	var quad=MeshInstance3D.new()
	var mesh=QuadMesh.new();mesh.size=Vector2(17.2,8.4)
	quad.mesh=mesh
	wall_art=load("res://assets/realistic/venue_%d.webp"%index)
	var m=ShaderMaterial.new()
	m.shader=preload("res://scripts/venue_surface.gdshader")
	m.set_shader_parameter("art",wall_art)
	m.set_shader_parameter("upper_wall",ShiftState.VENUES[index].wall.darkened(.40))
	quad.material_override=m;quad.position=Vector3(0,4.2,-6.35)
	quad.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	architecture.add_child(quad)
	venue_wall=quad

func build_realistic_details(index:int,v:Dictionary,metal:Material):
	venue_decor=Node3D.new()
	venue_decor.name="PhysicalVenueDetails"
	architecture.add_child(venue_decor)
	var skirting=material(v.wood.darkened(.32),.55,.06)
	mesh_box(venue_decor,Vector3(0,.08,-6.21),Vector3(17.2,.16,.18),skirting)
	mesh_box(venue_decor,Vector3(0,.03,-6.09),Vector3(17.2,.075,.10),metal)
	# Actual dimensional floor-level molding and discreet bounced shelf light.
	for x in [-5.6,0.,5.6]:
		var light=OmniLight3D.new()
		light.position=Vector3(x,2.4,-4.5)
		light.light_color=v.light
		light.light_energy=.34 if index in [5,6] else .25
		light.omni_range=7.5
		venue_decor.add_child(light)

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
	ambient.environment.ambient_light_color=Color("#c6d5df") if index in [5,6] else Color("#e3d9c9")
	var dark=material(Color("#101922"),.77)
	var brass=material(Color("#bb8a42") if index in [0,1,3,7] else Color("#a9bbd8"),.28,.82)
	var black=material(Color("#18212b"),.40,.24)
	var stone=ShaderMaterial.new()
	stone.shader=preload("res://scripts/polished_top.gdshader")
	stone.set_shader_parameter("base_color",Color("#e0daca") if index==2 else (Color("#182631") if index in [0,1,3,7] else Color("#1c2135")))
	var wood=ShaderMaterial.new()
	wood.shader=preload("res://scripts/walnut.gdshader")
	wood.set_shader_parameter("base_color",v.wood.darkened(.23))
	var led=lit(accent,.45)
	texture_wall(index)
	build_realistic_details(index,v,brass)
	# Stone floor, with individual seams, brushed brass tracks and inset mats.
	var floor_m=material(v.floor.darkened(.32),.72,.05)
	var grout=material(v.floor.darkened(.39),.98)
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
		mesh_box(floor_group,Vector3(float(x),.002,-.8),Vector3(.009,.006,13),grout)
	for z in range(-6,6):
		mesh_box(floor_group,Vector3(0,.003,float(z)),Vector3(17,.006,.009),grout)
	# Keep columns near the edges, while the island spans the available view.
	for side in [-1,1]:
		var column=Node3D.new();architecture.add_child(column);column_groups.append(column)
		mesh_box(column,Vector3(0,2.0,-2.1),Vector3(.15,4.0,.26),dark)
		mesh_box(column,Vector3(-side*.10,2.3,-2.04),Vector3(.10,4.5,.18),brass)
		mesh_box(column,Vector3(-side*.15,2.3,-1.91),Vector3(.036,4.3,.08),led)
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
			var bcol:Color=ShiftState.DRINKS[(i+j)%4].color.darkened(.32).lerp(Color("#b39d82"),.18)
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
	camera.size=maxf(5.2,9.6/aspect)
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
		var width:float=framed_width*1.05
		var art_height:float=clampf(camera.size*.47,3.15,5.4)
		var height:float=maxf(art_height,camera.size*1.12)
		venue_wall.mesh.size=Vector2(width,height)
		venue_wall.position.y=height*.5
		var art_aspect:float=float(wall_art.get_width())/wall_art.get_height()
		var uv_scale:=Vector2(width/(art_height*art_aspect),height/art_height)
		venue_wall.material_override.set_shader_parameter("cover_scale",uv_scale)
		venue_wall.material_override.set_shader_parameter("cover_offset",Vector2((1.-uv_scale.x)*.5,1.-uv_scale.y))
	for i in range(column_groups.size()):
		column_groups[i].position.x=(-1.0 if i==0 else 1.0)*framed_width*.49

func lane_x(index:int)->float:
	return lane_positions[index]

func set_quality(high:bool):
	quality=high;key_light.shadow_enabled=high
	for person in actors.values():
		if is_instance_valid(person) and person.has_node("RenderedPatron"):
			person.get_node("RenderedPatron").set_shadow_casting(high)
	for entry in departures.values():
		if is_instance_valid(entry.person) and entry.person.has_node("RenderedPatron"):
			entry.person.get_node("RenderedPatron").set_shadow_casting(high)

func clear_customers():
	for a in actors.values():
		if is_instance_valid(a):a.queue_free()
	actors.clear()
	for entry in departures.values():
		if is_instance_valid(entry.person):entry.person.queue_free()
	departures.clear();reactions.clear()

# True 3D articulated volumetric figures fitted to each venue's photoreal patron artwork.
func make_patron(c:Dictionary)->Node3D:
	var person:=Node3D.new();person.name="Patron3D";customers.add_child(person)
	var shadow:=MeshInstance3D.new()
	shadow.name="ContactShadow"
	var plane:=PlaneMesh.new();plane.size=Vector2(1.08,.80)
	shadow.mesh=plane;shadow.material_override=shadow_mat;shadow.position.y=.038
	shadow.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	person.add_child(shadow)
	var variant:int=(int(c.patron)+int(c.id))%2
	var key:=str(theme_index)+":"+str(variant)
	if not patron_art.has(key):patron_art[key]=load("res://assets/realistic/patron_%d_%d.webp"%[theme_index,variant])
	var figure:=PatronRig.new();figure.name="RenderedPatron"
	var height:float=PatronRig.standard_height(variant)
	figure.position.y=.04
	figure.setup(patron_art[key],height,theme_index,variant,int(c.id))
	figure.set_shadow_casting(quality)
	person.add_child(figure)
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
			var target:float=1.0-float(n)*1.65
			var moving:bool=not c.ready and float(c.pos)<target-.025
			person.position=Vector3(x+(float(n%2)*0.14),0.0,c.pos)
			person.rotation.y=lerpf(person.rotation.y,0.0,1.0-exp(-dt*10.0))
			person.scale=Vector3.ONE
			var figure:PatronRig=person.get_node("RenderedPatron")
			var react:float=float(reactions.get(id,0.0))
			figure.animate(dt,moving,float(c.patience)/maxf(1.,float(c.max)),"wrong" if react>0. else "",1.-react/.75)
			if react>0.:
				react-=dt
				if react<=0.:reactions.erase(id)
				else:reactions[id]=react
		if lane<station_mats.size():
			var color:Color=accent if lane==shift.selected else accent.darkened(.65)
			station_mats[lane].albedo_color=color
			station_mats[lane].emission=color
			station_mats[lane].emission_energy_multiplier=.75 if lane==shift.selected else .24
	for id in actors.keys():
		if not live.has(id):
			if is_instance_valid(actors[id]):actors[id].queue_free()
			actors.erase(id)
	advance_departures(dt)

func begin_departure(id:int,lane:int,kind:String,drink:int=-1):
	if not actors.has(id):return
	var person:Node3D=actors[id]
	actors.erase(id);reactions.erase(id)
	var cup:Node3D=null
	if kind=="served":
		cup=glass(person,ShiftState.DRINKS[drink].color)
		cup.position=Vector3(0.,1.12,3.0-person.position.z)
	var side:float=-1.0 if lane==0 else (1.0 if lane==2 else (-1.0 if id%2==0 else 1.0))
	departures[id]={"person":person,"time":0.0,"lane":lane,"kind":kind,"side":side,"cup":cup,"start_z":person.position.z}

func serve_animation(lane:int,drink:int,id:int):
	begin_departure(id,lane,"served",drink)

func miss_animation(lane:int,id:int):
	begin_departure(id,lane,"missed")

func wrong_animation(id:int):
	if actors.has(id):reactions[id]=.75

func advance_departures(dt:float):
	# Departures animate independently with full 165-180 degree 3D turns so patrons
	# walk naturally back into the room showing their real 3D shoulders & backs.
	for id in departures.keys():
		var entry:Dictionary=departures[id]
		var person:Node3D=entry.person
		if not is_instance_valid(person):
			departures.erase(id);continue
		var t:float=float(entry.time)+dt;entry.time=t
		var served:bool=entry.kind=="served"
		var leave_at:float=1.20 if served else .45
		var travel:float=maxf(0.,t-leave_at)
		var side:float=entry.side
		var sidestep:float=smoothstep(.20,.9,t) if served else smoothstep(.06,.78,t)
		var retreat:float=smoothstep(0.,1.58,travel)
		person.position=Vector3(lane_x(entry.lane)+side*(sidestep*.98+retreat*.40),0.,lerpf(float(entry.start_z),-5.7,retreat))
		# Full 3D turnaround: 168 deg for satisfied walk-out, 180 deg for frustrated storm-off.
		var turn_target:float=PI*0.93 if served else PI
		person.rotation.y=side*turn_target*smoothstep(leave_at-.06,leave_at+.44,t)
		var figure:PatronRig=person.get_node("RenderedPatron")
		if served and t<1.26:figure.animate(dt,false,1.,"serve",t)
		elif not served and t<.73:figure.animate(dt,false,0.,"miss",t/.73)
		else:figure.animate(dt,true)
		if is_instance_valid(entry.cup):
			var cup:Node3D=entry.cup
			var hand:Vector3=figure.position+figure.hand_position(1)+Vector3(0.,-.06,.04)
			var grab:float=smoothstep(0.,.35,t)
			var from:Vector3=Vector3(lane_x(entry.lane)-person.position.x,1.12,3.0-person.position.z)
			cup.position=from.lerp(hand,grab)
			cup.rotation.x=.42*smoothstep(.48,.70,t)*(1.-smoothstep(.92,1.20,t))
			cup.rotation.z=-.25*smoothstep(.48,.70,t)*(1.-smoothstep(.92,1.20,t))
		if travel>=1.60:
			person.queue_free();departures.erase(id)
		else:departures[id]=entry

func order_point(lane:int)->Vector2:
	return camera.unproject_position(Vector3(lane_x(lane),2.72,1.0))

