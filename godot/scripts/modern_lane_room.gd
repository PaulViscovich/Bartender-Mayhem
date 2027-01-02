class_name ModernLaneRoom
extends LoungeScene
## Real world-space parallel serving islands. All rail coordinates use the
## normalized simulation; presentation scales to the viewport, never the rules.
const RAIL_BASE:float=11.0
const MAX_RAIL_LENGTH:float=14.0
const MIN_RAIL_LENGTH:float=4.0
const RAIL_LENGTH_SCALE:float=.74
const LANE_GAP:float=3.05
const BAR_HEIGHT:float=1.13
# Real counter depth is perpendicular to its long drink-sliding rail.
const COUNTER_DEPTH:float=.84
const BUILD_DEPTH:float=1.40
const GUEST_OFFSET:float=.87
const BARTENDER_OFFSET:float=.87
const AISLE_CLEARANCE:float=.82
const ACTOR_SCALE:float=1.10
const DECOR_GAP:float=1.20
# Fixed action colors, independent of venue lighting and upholstery.
const FULL_COLOR:Color=Color("#ff9526")
const EMPTY_COLOR:Color=Color("#21c9ff")
const CASH_COLOR:Color=Color("#39e76c")
const CONTRAST_EDGE:Color=Color("#111d2b")
const ACTIVE_GLASS_SCALE:float=1.62
var rails:Array[Node3D]=[]
var taps:Array[Node3D]=[]
var entries:Array[Node3D]=[]
var accents:Array[StandardMaterial3D]=[]
var bartender:Node3D
var bartender_rig:PatronRig
var bar_width:float=RAIL_BASE
var lane_spacing:float=LANE_GAP
var portrait_layout:bool=false
const PHONE_SPAN:float=14.0
# Modern portrait needs room for a real rear wall and for the full
# projected silhouettes behind the first counter. Keep the fourth
# row and rail width in their old places; redistribute the top rows.
const PHONE_FIRST_RAIL_CENTER:float=.305
const PHONE_RAIL_STEP:float=.18
const PHONE_ACTOR_SCALE:float=1.22
const BACKBAR_FRONT_Z:float=-6.15
const PHONE_HEAD_CLEARANCE:float=.027
var pool_full:Array[Node3D]=[]
var pool_empty:Array[Node3D]=[]
var pool_tip:Array[Node3D]=[]
var held:Dictionary={}
var guest_rigs:Dictionary={}
var live_guest_ids:Dictionary={}
var accent_lane:int=-1
enum PropKind { FULL_GLASS, EMPTY_GLASS, CASH_TIP }
const HELD_GLASS_SCALE:=.74
const HELD_GLASS_OFFSET:=Vector3(0,.025,.025)
const PLAYER_GLASS_OFFSET:=Vector3(0,.045,0)
const SIDE_VIEW_DEPTH_SCALE:=1.35
const GUEST_MOTION_EPSILON:=.001
const PLAYER_MOTION_EPSILON:=.006
const ANIMATION_REFERENCE_SPEED:=1.65
const ANIMATION_MIN_PACE:=.35
const ANIMATION_MAX_PACE:=2.15
const SIP_POSE_END:=1.26
const SIP_POSE_SPAN:=1.2
const SIP_POSE_CLAMP:=1.3
const PUSH_POSE_PROGRESS:=.14
const INACTIVE_ACCENT_DARKEN:=.70
const ACTIVE_ACCENT_ENERGY:=1.1
const INACTIVE_ACCENT_ENERGY:=.25
const POUR_POSE_PROGRESS:=.19
const SERVE_POSE_PROGRESS:=.28
const IDLE_BARTENDER_ANGLE:=-PI*.76
var player_glass:Node3D
var pour_liquid:MeshInstance3D
var player_lane:int=-1
var previous_pos:Vector3
var serve_anim:float=0.
var camera_yaw:float=0.
var scene_initialized:bool=false
var floor_surface:ShaderMaterial
var side_wall:Node3D
var roof_decor:Node3D
var backbar:ModernVenueDressing
var side_lounges:Array[ModernVenueDressing]=[]

func render_actor_scale()->float:return PHONE_ACTOR_SCALE if portrait_layout else ACTOR_SCALE
func actor_readability()->float:return 1.0 if portrait_layout else .32
func lane_z(lane:int)->float:return (float(lane)-1.5)*lane_spacing
func rail_x(x:float)->float:return bar_width*(.5-x)
func rail_point(lane:int,x:float)->Vector3:return Vector3(rail_x(x),BAR_HEIGHT+.035,lane_z(lane))
func guest_point(lane:int,x:float)->Vector3:return Vector3(rail_x(x),0.,lane_z(lane)-GUEST_OFFSET)
func bartender_point(lane:int,x:float)->Vector3:return Vector3(rail_x(x)+.30,0.,lane_z(lane)+BARTENDER_OFFSET)
func service_aisle_x()->float:
	# Clear the actual end of the longest scaled countertop plus body radius.
	return bar_width*.5+maxf(AISLE_CLEARANCE,.11*bar_width/RAIL_BASE+.48)
func move_bartender(prior:Vector3,target:Vector3,dt:float)->Vector3:
	# No diagonal shortcuts through solid counters. Move along the near
	# aisle to the right-hand end, cross lanes outside the bar, then
	# move left to the tap/desired spot. Gameplay stays instantaneous.
	var speed:float=maxf(38.,bar_width*6.)
	if absf(prior.z-target.z)>.012:
		var aisle:float=service_aisle_x()
		if absf(prior.x-aisle)>.012:
			return Vector3(move_toward(prior.x,aisle,speed*dt),0.,prior.z)
		return Vector3(aisle,0.,move_toward(prior.z,target.z,speed*dt*maxf(1.,lane_spacing/LANE_GAP)))
	return Vector3(lerpf(prior.x,target.x,1.-exp(-dt*24.)),0.,target.z)
func counter_color(index:int)->Color:
	return [Color("#8a522e"),Color("#4e3020"),Color("#c33749"),Color("#c5a05f"),Color("#353b40"),Color("#252a43"),Color("#536f86"),Color("#9b643a")][index]

func set_venue(index:int):
	if theme_index==index and is_instance_valid(architecture):return
	theme_index=index
	clear_lane_actors()
	if is_instance_valid(architecture):remove_child(architecture);architecture.queue_free()
	architecture=Node3D.new();architecture.name="FourLaneVenue";add_child(architecture)
	rails.clear();taps.clear();entries.clear();accents.clear();accent_lane=-1
	var v:Dictionary=ShiftState.VENUES[index]
	accent=v.accent
	key_light.rotation_degrees=Vector3(-58,-18,0)
	key_light.light_color=v.light;key_light.light_energy=.78
	key_light.directional_shadow_max_distance=45.
	fill_light.light_color=Color("#c5ddf6");fill_light.light_energy=.25
	ambient.environment.background_color=v.wall.darkened(.58)
	ambient.environment.ambient_light_color=Color("#d9e5ed")
	ambient.environment.ambient_light_energy=.44
	var dark:=material(v.wall.darkened(.42),.78)
	var brass:=material(Color("#c49a65") if index in [0,1,3,7] else Color("#c3d0de"),.25,.72)
	var trim:=material(counter_color(index).darkened(.33),.45,.18)
	var wood:=ShaderMaterial.new();wood.shader=preload("res://scripts/walnut.gdshader")
	wood.set_shader_parameter("base_color",counter_color(index).darkened(.22))
	var top:=ShaderMaterial.new();top.shader=preload("res://scripts/polished_top.gdshader")
	top.set_shader_parameter("base_color",Color("#344b52") if index==2 else (Color("#172630") if index in [4,5,6] else counter_color(index).darkened(.45)))
	top.set_shader_parameter("sheen",.23 if index==2 else .45)
	floor_surface=ShaderMaterial.new();floor_surface.shader=preload("res://scripts/modern_floor.gdshader")
	floor_surface.set_shader_parameter("floor_color",v.floor.darkened(.27))
	floor_surface.set_shader_parameter("tile_width",2.8 if index in [0,1,3,7] else 1.1)
	floor_surface.set_shader_parameter("tile_depth",.55 if index in [0,1,3,7] else 1.1)
	floor_surface.set_shader_parameter("checker",1. if index==2 else 0.)
	floor_surface.set_shader_parameter("stone",1. if index in [2,4,5,6] else 0.)
	floor_group=Node3D.new();architecture.add_child(floor_group)
	mesh_box(floor_group,Vector3(0,-.16,0),Vector3(15.,.30,19.2),floor_surface)
	# Original photographic architecture on a true rear wall; modeled
	# plinth, wall frame, shelf lights, entrances and four independent bars.
	texture_wall(index)
	venue_wall.position=Vector3(0,1.71,-7.15)
	venue_wall.mesh.size=Vector2(15.,3.22)
	venue_wall.material_override.set_shader_parameter("cover_scale",Vector2(1.,1.))
	venue_wall.material_override.set_shader_parameter("cover_offset",Vector2.ZERO)
	venue_decor=Node3D.new();architecture.add_child(venue_decor)
	mesh_box(venue_decor,Vector3(0,.14,-6.89),Vector3(15.,.28,.28),trim)
	mesh_box(venue_decor,Vector3(0,3.27,-7.),Vector3(15.,.13,.30),brass)
	roof_decor=Node3D.new();architecture.add_child(roof_decor)
	for x in [-5.,0.,5.]:
		mesh_box(venue_decor,Vector3(x,1.6,-6.86),Vector3(.12,3.2,.24),trim)
		cylinder(roof_decor,Vector3(x,2.65,-6.55),.19,.19,.17,brass,20)
		ball(roof_decor,Vector3(x,2.49,-6.55),Vector3(.26,.19,.26),lit(v.light,.85))
		var lamp:=OmniLight3D.new();lamp.position=Vector3(x,2.35,-6.28);lamp.light_color=v.light;lamp.light_energy=.22;lamp.omni_range=5.;roof_decor.add_child(lamp)
	side_wall=Node3D.new();architecture.add_child(side_wall)
	for side in [-1,1]:
		mesh_box(side_wall,Vector3(side*7.43,.19,0),Vector3(.15,.38,14.1),trim)
		mesh_box(side_wall,Vector3(side*7.43,.40,0),Vector3(.15,.04,14.1),brass)
	# Physically modeled recessed cabinets and furniture, on top of the
	# existing venue artwork. All props are batched and out of the lanes.
	backbar=ModernVenueDressing.new();backbar.build_backbar(index,v);architecture.add_child(backbar)
	side_lounges.clear()
	for side in [-1,1]:
		var wing:=ModernVenueDressing.new();wing.build_wing(index,v,side)
		architecture.add_child(wing);side_lounges.append(wing)
	for lane in range(RetroRushState.LANES):
		var z:float=lane_z(lane)
		var island:=Node3D.new();island.name="ServingIsland%d"%(lane+1);island.position.z=z;island.scale.z=COUNTER_DEPTH/BUILD_DEPTH;architecture.add_child(island);rails.append(island)
		mesh_box(island,Vector3(0,.47,0),Vector3(RAIL_BASE,.94,.98),wood)
		mesh_box(island,Vector3(0,.18,0),Vector3(RAIL_BASE+.05,.18,1.06),dark)
		mesh_box(island,Vector3(0,1.045,0),Vector3(RAIL_BASE+.22,.17,1.40),top)
		mesh_box(island,Vector3(0,1.00,.713),Vector3(RAIL_BASE+.22,.075,.055),brass)
		mesh_box(island,Vector3(0,1.00,-.713),Vector3(RAIL_BASE+.22,.075,.055),brass)
		mesh_box(island,Vector3(0,.15,.53),Vector3(RAIL_BASE,.055,.045),brass)
		var line:=lit(accent.darkened(.52),.45);accents.append(line)
		mesh_box(island,Vector3(0,.83,.521),Vector3(RAIL_BASE,.052,.04),line)
		# Recessed, dimensional panels differentiated by venue.
		for panel in range(9):
			var x:float=-4.85+float(panel)*1.21
			if index in [0,1,3,7]:
				mesh_box(island,Vector3(x,.49,.515),Vector3(1.04,.54,.045),trim)
				mesh_box(island,Vector3(x,.49,.547),Vector3(.89,.41,.018),wood)
			elif index==2:
				mesh_box(island,Vector3(x,.49,.52),Vector3(1.05,.43,.047),brass)
				mesh_box(island,Vector3(x,.49,.55),Vector3(.91,.32,.018),wood)
			else:
				mesh_box(island,Vector3(x,.49,.52),Vector3(1.06,.53,.04),dark)
				mesh_box(island,Vector3(x,.49,.551),Vector3(.75,.035,.035),line)
		# Keep the cup sliding path open; fittings sit beside the right tap.
		var tap:=Node3D.new();tap.position.z=z;architecture.add_child(tap);taps.append(tap)
		mesh_box(tap,Vector3(0,BAR_HEIGHT+.018,.22),Vector3(.70,.038,.30),dark)
		cylinder(tap,Vector3(.20,1.48,.22),.075,.11,.67,brass,24)
		cylinder(tap,Vector3(.05,1.76,.20),.075,.075,.32,brass,24).rotation_degrees.z=90.
		cylinder(tap,Vector3(-.11,1.65,.20),.055,.045,.18,brass,24)
		cylinder(tap,Vector3(.20,1.92,.22),.057,.055,.26,trim,20)
		mesh_box(tap,Vector3(.20,1.995,.22),Vector3(.13,.11,.085),line)
		var entry:=Node3D.new();entry.position.z=z;architecture.add_child(entry);entries.append(entry)
		mesh_box(entry,Vector3(0,.055,-GUEST_OFFSET),Vector3(.68,.10,.78),dark)
		mesh_box(entry,Vector3(0,.55,-GUEST_OFFSET-.42),Vector3(.18,1.1,.18),brass)
		mesh_box(entry,Vector3(0,1.07,-GUEST_OFFSET-.24),Vector3(.17,.09,.42),line)
		var mark:=Label3D.new();mark.text=str(lane+1);mark.font_size=64;mark.pixel_size=.008;mark.modulate=Color("#ffffff");mark.outline_size=10
		mark.position=Vector3(-.15,.54,COUNTER_DEPTH*.5+.045);mark.rotation_degrees.x=-18.;tap.add_child(mark)
	# Bartender uses the same original volumetric rig and distinct vest
	# costume (Oktoberfest variant), plus an illuminated service marker.
	bartender=Node3D.new();bartender.name="Bartender";bartender.scale=Vector3.ONE*ACTOR_SCALE;customers.add_child(bartender)
	var player_shadow:=MeshInstance3D.new();var plane:=PlaneMesh.new();plane.size=Vector2(1.03,.85)
	player_shadow.mesh=plane;player_shadow.material_override=shadow_mat;player_shadow.position.y=.035;bartender.add_child(player_shadow)
	bartender_rig=PatronRig.new();bartender_rig.name="BartenderRig"
	bartender_rig.setup(load("res://assets/realistic/patron_7_0.webp"),2.17,7,0,909)
	bartender_rig.scale.z=1.35
	bartender_rig.set_shadow_casting(quality);bartender.add_child(bartender_rig)
	var marker:=MeshInstance3D.new();var ring:=TorusMesh.new();ring.inner_radius=.48;ring.outer_radius=.57;ring.rings=24;ring.ring_segments=8
	marker.mesh=ring;marker.material_override=lit(Color("#55f0d3"),.95);marker.position.y=.04;bartender.add_child(marker)
	player_glass=new_cup(bartender,false);player_glass.hide()
	player_lane=-1;serve_anim=0.
	scene_initialized=true
	frame_camera(frame_size)

func frame_camera(s:Vector2):
	if s.x<2. or s.y<2. or not is_instance_valid(camera):return
	frame_size=s
	var aspect:float=s.x/s.y
	# Landscape framing stays exactly as before. On portrait preserve
	# a consistent world-space rail length and fill the horizontal
	# screen; expand the gaps between rows rather than crushing the
	# counters as the phone gets taller.
	var pitch:float=deg_to_rad(38.)
	var target:=Vector3(.12,.91,-.10)
	if portrait_layout:
		camera.size=PHONE_SPAN/aspect
		bar_width=PHONE_SPAN*RetroBoard.PHONE_RAIL_FRACTION
		var step:float=PHONE_RAIL_STEP
		# Limit sideways projection drift so entrances and tap-side
		# bodies always stay inside the screen, even at 21:9 aspect.
		lane_spacing=step*camera.size/sin(pitch)
		camera_yaw=-minf(deg_to_rad(5.5),atan2(.38,1.5*lane_spacing))
		lane_spacing/=cos(camera_yaw)
		var center:float=PHONE_FIRST_RAIL_CENTER+1.5*step
		target=Vector3(.10,BAR_HEIGHT+.035+(center-.5)*camera.size/cos(pitch),0.)
	else:
		lane_spacing=LANE_GAP
		camera_yaw=deg_to_rad(-clampf(22./aspect,5.5,11.))
		var previous_camera_size:float=13.6+maxf(0.,aspect-2.)*.50
		camera.size=previous_camera_size*.82
		var available_width:float=previous_camera_size*aspect*.87-2.35-absf(sin(camera_yaw))*9.
		bar_width=clampf(available_width*RAIL_LENGTH_SCALE,MIN_RAIL_LENGTH,MAX_RAIL_LENGTH)
	camera.position=target+Vector3(sin(camera_yaw)*cos(pitch),sin(pitch),cos(camera_yaw)*cos(pitch))*36.
	camera.look_at(target)
	var span:float=camera.size*aspect
	var rear_shift:float=-1.5*(lane_spacing-LANE_GAP)
	if portrait_layout:
		# Project the highest standing customer against the frontmost
		# cabinet foot. Set the physical wall gap from the camera rather
		# than just attaching the shelves to the first rail.
		var head_y:float=PatronRig.standard_height(0)*PHONE_ACTOR_SCALE+.08
		var required:float=(head_y*cos(pitch)+camera.size*PHONE_HEAD_CLEARANCE)/(sin(pitch)*cos(camera_yaw))+.35
		var current_gap:float=guest_point(0,.5).z-(BACKBAR_FRONT_Z+rear_shift)
		rear_shift-=maxf(0.,required-current_gap)
	if is_instance_valid(floor_surface):
		floor_surface.set_shader_parameter("readability",.86 if portrait_layout else 0.)
	if is_instance_valid(bartender):
		bartender.scale=Vector3.ONE*render_actor_scale()
	if is_instance_valid(bartender_rig):bartender_rig.set_playfield_readability(actor_readability())
	var xs:float=bar_width/RAIL_BASE
	for lane in range(rails.size()):
		rails[lane].scale.x=xs
		rails[lane].position.z=lane_z(lane)
		taps[lane].position=Vector3(bar_width*.5-.25,0.,lane_z(lane))
		entries[lane].position=Vector3(-bar_width*.5-.16,0.,lane_z(lane))
	# Carry the whole rear wall and physical shelf detail back with
	# the far rail. Extend the original flooring, not a flat blank gap.
	if is_instance_valid(floor_group):
		floor_group.scale.x=maxf(1.0,span/13.7)
		floor_group.scale.z=maxf(1.,(19.2-2.*rear_shift)/19.2)
	if is_instance_valid(side_wall):
		side_wall.scale.x=maxf(1.,span/15.)
		side_wall.scale.z=maxf(1.,(14.1-2.*rear_shift)/14.1)
	if is_instance_valid(backbar):backbar.position.z=rear_shift
	# Only show the lounge columns if the physical furniture can fit
	# outside the far-end customer exit and the right-hand service aisle.
	for i in range(side_lounges.size()):
		var wing:ModernVenueDressing=side_lounges[i]
		var center:float=service_aisle_x()+DECOR_GAP+wing.WING_HALF_WIDTH
		wing.position.x=center*(-1. if i==0 else 1.)
		wing.visible=not portrait_layout and span*.5>center+wing.WING_HALF_WIDTH+.70
	if is_instance_valid(venue_wall):
		venue_wall.position.z=-7.15+rear_shift
		venue_wall.mesh.size=Vector2(maxf(10.,span*1.12),3.22)
		var wide:float=maxf(1.,span/15.)
		venue_wall.material_override.set_shader_parameter("cover_scale",Vector2(wide,1.))
		venue_wall.material_override.set_shader_parameter("cover_offset",Vector2((1.-wide)*.5,0.))
	if is_instance_valid(venue_decor):
		venue_decor.scale.x=maxf(.7,span/13.4);venue_decor.position.z=rear_shift
	if is_instance_valid(roof_decor):
		roof_decor.scale.x=maxf(.7,span/13.4);roof_decor.position.z=rear_shift

# Draw real production shaders, both patron variants, and the three
# actionable props in a disposable preparation state. Never advance the run.
func warm_render_sample():
	reset_visual_actors()
	var sample:=ModernLaneState.new()
	sample.configure_run("practice",theme_index,false)
	sample.reset()
	sample.guests.clear()
	sample.guests.append({"id":900000,"kind":0,"lane":0,"x":.60,"phase":"walk"})
	sample.guests.append({"id":900001,"kind":0,"lane":2,"x":.47,"phase":"walk"})
	sample.cups.append({"lane":1,"x":.55})
	sample.returns.append({"lane":2,"x":.32,"tip":false})
	sample.tips.append({"lane":3,"x":.42,"ttl":5.})
	sync_lanes(sample,0.)

func reset_visual_actors():
	# The warm-up guests must never share IDs with real guests. Hide
	# before deferred deletion to avoid even a single phantom frame.
	for person in actors.values():
		if is_instance_valid(person):person.hide()
	clear_customers()
	held.clear();guest_rigs.clear();live_guest_ids.clear()
	for pool in [pool_full,pool_empty,pool_tip]:
		for a in pool:
			if is_instance_valid(a):a.hide()
	if is_instance_valid(player_glass):player_glass.hide()
	player_lane=-1;serve_anim=0.

func clear_lane_actors():
	clear_customers()
	held.clear();guest_rigs.clear();live_guest_ids.clear()
	for pool in [pool_full,pool_empty,pool_tip]:
		for a in pool:
			if is_instance_valid(a):a.queue_free()
		pool.clear()
	if is_instance_valid(bartender):bartender.queue_free()
	bartender=null;player_glass=null
func action_color(c:Color)->StandardMaterial3D:
	# Unshaded accent trim retains the same recognizable color in every
	# venue, while glass, liquid and foam remain physically shaded.
	var m:=material(c,.38)
	m.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	return m
func glass_ring(parent:Node3D,y:float,inner:float,outer:float,m:Material)->MeshInstance3D:
	var obj:=MeshInstance3D.new()
	var mesh:=TorusMesh.new();mesh.inner_radius=inner;mesh.outer_radius=outer;mesh.rings=24;mesh.ring_segments=12
	obj.mesh=mesh;obj.position.y=y;obj.material_override=m;parent.add_child(obj)
	return obj
func new_cup(parent:Node3D,empty:bool)->Node3D:
	var cup:=Node3D.new();cup.name="EmptyGlass" if empty else "FullGlass";parent.add_child(cup)
	var dark:=action_color(CONTRAST_EDGE)
	var color:=action_color(EMPTY_COLOR if empty else FULL_COLOR)
	var shell:=material(Color(.44,.82,.97,.22) if empty else Color(.95,.75,.36,.20),.19)
	shell.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	# Dark outer base and lip stand out against high-key stone or chrome.
	cylinder(cup,Vector3(0,.026,0),.143,.143,.052,dark,24).name="ContrastBase"
	cylinder(cup,Vector3(0,.060,0),.133,.133,.045,color,24)
	cylinder(cup,Vector3(0,.20,0),.15,.124,.31,shell,24)
	glass_ring(cup,.351,.104,.174,dark).name="ContrastLip"
	glass_ring(cup,.363,.120,.153,color).name="ColorLip"
	if empty:
		# An unmistakably hollow top and blue bottom, rather than a
		# white/transparent cup that disappears against the tabletop.
		cylinder(cup,Vector3(0,.094,0),.114,.114,.045,color,24).name="EmptyBase"
		# Two thin glass highlight edges define the silhouette from the side.
		for x in [-.125,.125]:
			mesh_box(cup,Vector3(x,.204,.012),Vector3(.027,.21,.027),color)
	else:
		var liquid:=material(FULL_COLOR.darkened(.12),.32,.02)
		cylinder(cup,Vector3(0,.185,0),.135,.115,.247,liquid,24).name="FullLiquid"
		cylinder(cup,Vector3(0,.224,0),.139,.131,.089,color,24).name="FullBand"
		cylinder(cup,Vector3(0,.312,0),.131,.128,.047,material(Color("#fff0c7"),.5),24).name="Foam"
	return cup
func new_cash_tip(parent:Node3D)->Node3D:
	var cash:=Node3D.new();cash.name="CashTip";parent.add_child(cash)
	var dark:=action_color(CONTRAST_EDGE)
	var green:=action_color(CASH_COLOR)
	var deep_green:=action_color(Color("#127d3e"))
	var ivory:=action_color(Color("#e5ffb8"))
	# Rectangular stack replaces the tiny coin, with a black perimeter
	# and a green paper face that cannot be confused with a round glass.
	mesh_box(cash,Vector3(0,.025,0),Vector3(.68,.052,.48),dark).name="CashOutline"
	mesh_box(cash,Vector3(.012,.061,.005),Vector3(.59,.034,.40),deep_green)
	mesh_box(cash,Vector3(0,.086,0),Vector3(.62,.025,.42),green).name="CashFace"
	for k in [-1,1]:
		mesh_box(cash,Vector3(k*.255,.102,0),Vector3(.055,.012,.30),deep_green)
		mesh_box(cash,Vector3(0,.102,k*.174),Vector3(.52,.012,.028),deep_green)
		mesh_box(cash,Vector3(k*.166,.105,0),Vector3(.065,.012,.08),ivory)
	var mark:=Label3D.new();mark.name="CashMark";mark.text="$";mark.font_size=64;mark.pixel_size=.0038
	mark.modulate=Color("#0b4229");mark.outline_size=2;mark.outline_modulate=Color("#e5ffb8")
	mark.position=Vector3(0,.112,0);mark.rotation_degrees.x=-90.;mark.shaded=false;cash.add_child(mark)
	return cash
func update_pool(pool:Array[Node3D],data:Array[Dictionary],kind:int):
	while pool.size()<data.size():
		if kind==PropKind.CASH_TIP:
			pool.append(new_cash_tip(customers))
		else:
			var glass_node:=new_cup(customers,kind==PropKind.EMPTY_GLASS)
			glass_node.scale=Vector3.ONE*ACTIVE_GLASS_SCALE;pool.append(glass_node)
	for i in range(pool.size()):
		var obj:Node3D=pool[i]
		var should_show:bool=i<data.size()
		if obj.visible!=should_show:obj.visible=should_show
		if should_show:
			var item:Dictionary=data[i]
			obj.position=rail_point(item.lane,item.x)
func update_guests(game_state:RetroRushState,dt:float):
	live_guest_ids.clear()
	# No concatenated guests+departing array every frame.
	for g in game_state.guests:update_guest(g,dt)
	for g in game_state.departing:update_guest(g,dt)
	for id in actors.keys():
		if not live_guest_ids.has(id):
			# The held glass belongs to this actor; release it with its parent.
			actors[id].hide();actors[id].queue_free();actors.erase(id)
			held.erase(id);guest_rigs.erase(id)

func update_guest(g:Dictionary,dt:float):
	var id:int=g.id
	live_guest_ids[id]=true
	var fresh:bool=not actors.has(id)
	if fresh:
		var person:=make_patron({"id":id,"patron":g.kind})
		actors[id]=person
		var new_rig:PatronRig=person.get_node("RenderedPatron")
		new_rig.scale.z=SIDE_VIEW_DEPTH_SCALE
		guest_rigs[id]=new_rig
	var person:Node3D=actors[id]
	var scale_target:Vector3=Vector3.ONE*render_actor_scale()
	if person.scale!=scale_target:person.scale=scale_target
	var target:Vector3=guest_point(g.lane,g.x)
	var travel:Vector3=Vector3.ZERO if fresh or dt<=0. else target-person.position
	person.position=target
	var phase:String=g.get("phase","leave")
	var leaving:bool=phase=="leave"
	var distance:float=travel.length()
	var moving:bool=distance>GUEST_MOTION_EPSILON and dt>0.
	# PatronRig's sculpted face and toes are on local +Z.
	var desired:float=-PI/2. if leaving or phase=="push" else PI/2.
	if phase=="drink" and not moving:desired=0.
	elif moving:desired=atan2(travel.x,travel.z)
	person.rotation.y=desired
	var rig:PatronRig=guest_rigs[id]
	rig.set_playfield_readability(actor_readability())
	var pace:float=clampf(distance/maxf(dt,GUEST_MOTION_EPSILON)/ANIMATION_REFERENCE_SPEED,ANIMATION_MIN_PACE,ANIMATION_MAX_PACE)
	var action:String=""
	var progress:float=0.
	if phase=="drink":
		action="serve";progress=clampf(SIP_POSE_END-float(g.drink_left)/RetroRushState.drink_duration(g.kind)*SIP_POSE_SPAN,0.,SIP_POSE_CLAMP)
	elif phase=="push":
		action="serve";progress=PUSH_POSE_PROGRESS
	rig.animate(dt,moving,clampf(float(g.x),0.,1.),action,progress,pace)
	if phase=="drink" or phase=="push":
		if not held.has(id):
			var mug:=new_cup(person,false)
			mug.scale=Vector3.ONE*HELD_GLASS_SCALE;held[id]=mug
		var glass:Node3D=held[id]
		glass.show()
		glass.position=rig.transform*rig.hand_position()+HELD_GLASS_OFFSET
	elif held.has(id):
		# The same patron can be served repeatedly; retain one hidden glass.
		# Its parent still frees it when the patron leaves.
		held[id].hide()

func sync_lanes(game_state:ModernLaneState,dt:float):
	if theme_index!=game_state.venue:set_venue(game_state.venue)
	if not is_instance_valid(bartender):return
	update_guests(game_state,dt)
	update_pool(pool_full,game_state.cups,PropKind.FULL_GLASS)
	update_pool(pool_empty,game_state.returns,PropKind.EMPTY_GLASS)
	update_pool(pool_tip,game_state.tips,PropKind.CASH_TIP)
	if accent_lane!=game_state.selected:
		accent_lane=game_state.selected
		for lane in range(accents.size()):
			var c:Color=accent if lane==accent_lane else accent.darkened(INACTIVE_ACCENT_DARKEN)
			accents[lane].albedo_color=c;accents[lane].emission=c
			accents[lane].emission_energy_multiplier=ACTIVE_ACCENT_ENERGY if lane==accent_lane else INACTIVE_ACCENT_ENERGY
	var target:Vector3=bartender_point(game_state.selected,game_state.player_pos)
	var prior:Vector3=bartender.position
	if player_lane<0 or dt<=0.:bartender.position=target
	else:bartender.position=move_bartender(prior,target,dt)
	var travel:Vector3=Vector3.ZERO if player_lane<0 or dt<=0. else bartender.position-prior
	var distance:float=travel.length()
	var moving:bool=distance>PLAYER_MOTION_EPSILON and dt>0.
	var pouring:bool=game_state.pouring or serve_anim>0.
	# Walk facing travel, then face diagonally across the counter
	# toward the guests when stationary at the serving side.
	if moving:bartender.rotation.y=atan2(travel.x,travel.z)
	else:bartender.rotation.y=IDLE_BARTENDER_ANGLE
	var pace:float=clampf(distance/maxf(dt,GUEST_MOTION_EPSILON)/ANIMATION_REFERENCE_SPEED,ANIMATION_MIN_PACE,ANIMATION_MAX_PACE)
	bartender_rig.animate(dt,moving,1.,"serve" if pouring else "",POUR_POSE_PROGRESS if game_state.pouring else SERVE_POSE_PROGRESS,pace)
	player_glass.visible=pouring
	if pouring:player_glass.position=bartender_rig.transform*bartender_rig.hand_position()+PLAYER_GLASS_OFFSET
	serve_anim=maxf(0.,serve_anim-dt);player_lane=game_state.selected

func set_quality(high:bool):
	quality=high
	if is_instance_valid(key_light):key_light.shadow_enabled=high
	for person in actors.values():
		if is_instance_valid(person):person.get_node("RenderedPatron").set_shadow_casting(high)
	if is_instance_valid(bartender_rig):bartender_rig.set_shadow_casting(high)
