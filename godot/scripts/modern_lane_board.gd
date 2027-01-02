class_name ModernLaneBoard
extends RetroBoard
## Actual Godot 3D viewport with direct projected-rail touch targets.
var container:SubViewportContainer
var scene_view:SubViewport
var room:ModernLaneRoom
var notice:Label
var quality:bool=true
var running:bool=false
var render_suspended:bool=false
var label_geometry_dirty:bool=true
var label_geometry_size:=Vector2.ZERO
var label_render_size:=Vector2i.ZERO
var label_geometry_portrait:bool=false
var label_selected:int=-1
const BADGE_NORMAL:=Color("#dceaf0")
const BADGE_ACTIVE:=Color("#58f1d3")
const LABEL_REFERENCE_SIZE:=640.0
const LABEL_MIN_SCALE:=.57
const LABEL_MAX_SCALE:=1.7
const NOTICE_HEIGHT:=28.0
const BADGE_SIZE:=Vector2(25.,25.)
const BADGE_OFFSET:=Vector2(36.,11.)
const BADGE_BOTTOM_MARGIN:=27.0
const WARMUP_RENDER_EDGE:=384
const WARMUP_MIN_ASPECT:=.4
const LOW_QUALITY_SHRINK:=2
var lane_badges:Array[Label]=[]
# One staged scene only, in a small isolated viewport. Keep the live game
# independent of preparation; the second room exists only during intermission.
var staged_view:SubViewport
var staged_room:ModernLaneRoom
var warmed_room:ModernLaneRoom
var warmed_index:int=-1
var staged_ready:bool=false
var retained_art:Dictionary={}
var retained_index:int=-1
var prepared_quality:bool=true


func _ready():
	mouse_filter=Control.MOUSE_FILTER_STOP
	container=SubViewportContainer.new();container.stretch=true
	container.mouse_filter=Control.MOUSE_FILTER_IGNORE
	container.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT);add_child(container)
	scene_view=SubViewport.new();scene_view.own_world_3d=true
	scene_view.render_target_update_mode=SubViewport.UPDATE_DISABLED
	scene_view.msaa_3d=Viewport.MSAA_2X
	container.add_child(scene_view)
	room=ModernLaneRoom.new();scene_view.add_child(room)
	for i in range(RetroRushState.LANES):
		var badge:=Label.new();badge.text=str(i+1);badge.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER;badge.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
		badge.mouse_filter=Control.MOUSE_FILTER_IGNORE
		badge.add_theme_color_override("font_color",BADGE_NORMAL)
		badge.add_theme_color_override("font_outline_color",Color("#101923"))
		badge.add_theme_constant_override("outline_size",5)
		add_child(badge);lane_badges.append(badge)
	notice=Label.new();notice.mouse_filter=Control.MOUSE_FILTER_IGNORE
	notice.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER;notice.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
	notice.add_theme_color_override("font_color",Color("#fff1d4"));notice.add_theme_color_override("font_outline_color",Color("#0c1017"))
	notice.add_theme_constant_override("outline_size",7);add_child(notice)
	resized.connect(frame_scene)
	frame_scene()

func _draw():
	# The modern world is a 3D viewport, not the OG sprite drawing.
	pass
func prepare_geometry():
	frame_scene()
func frame_scene():
	if not is_instance_valid(room) or size.x<2. or size.y<2.:return
	var changed:bool=room.frame_size!=size or room.portrait_layout!=portrait_layout
	room.portrait_layout=portrait_layout
	room.frame_camera(size)
	label_geometry_dirty=true
	# Resizing a live or paused shift repositions all actors and
	# glasses immediately; no simulation tick or change of selected lane.
	if changed and running and game is ModernLaneState and room.theme_index==(game as ModernLaneState).venue:
		room.sync_lanes(game as ModernLaneState,0.)
	# Staged room (if any) must adopt the same portrait/landscape framing.
	if is_instance_valid(staged_room):
		staged_room.portrait_layout=portrait_layout
		staged_room.frame_camera(size)
	refresh_labels()
	if running and render_suspended:scene_view.render_target_update_mode=SubViewport.UPDATE_ONCE
# Hold the texture and baked rig resources until the matching room uses them.
func preload_art(index:int,part:int):
	if retained_index!=index:
		retained_art.clear();retained_index=index
	if part==0:
		retained_art["wall"]=load("res://assets/realistic/venue_%d.webp"%index)
	else:
		retained_art["patron"+str(part-1)]=PatronRig.warm_variant(index,part-1)

func discard_staged():
	if is_instance_valid(warmed_room):
		warmed_room.reset_visual_actors()
	warmed_room=null
	if is_instance_valid(staged_view):
		remove_child(staged_view);staged_view.queue_free()
	staged_view=null;staged_room=null;staged_ready=false
	if not running:scene_view.render_target_update_mode=SubViewport.UPDATE_DISABLED

func begin_scene_warm(index:int):
	discard_staged()
	prepared_quality=quality
	if not running and room.theme_index==index:
		warmed_room=room
		frame_scene()
	else:
		staged_view=SubViewport.new()
		staged_view.own_world_3d=true
		staged_view.render_target_update_mode=SubViewport.UPDATE_DISABLED
		# A small real render warms the same shaders without full-screen
		# second-world fill cost. Match the committed quality/MSAA setting.
		var aspect:float=maxf(WARMUP_MIN_ASPECT,size.x/maxf(1.,size.y))
		staged_view.size=Vector2i(WARMUP_RENDER_EDGE,roundi(WARMUP_RENDER_EDGE/aspect)) if aspect>=1. else Vector2i(roundi(WARMUP_RENDER_EDGE*aspect),WARMUP_RENDER_EDGE)
		staged_view.msaa_3d=scene_view.msaa_3d
		add_child(staged_view)
		staged_room=ModernLaneRoom.new();staged_room.initial_venue=index;staged_room.portrait_layout=portrait_layout
		staged_view.add_child(staged_room)
		staged_room.set_quality(quality)
		staged_room.frame_camera(size)
		warmed_room=staged_room
	warmed_room.warm_render_sample()
	if warmed_room==room:scene_view.render_target_update_mode=SubViewport.UPDATE_ONCE
	else:staged_view.render_target_update_mode=SubViewport.UPDATE_ONCE

func finish_scene_warm(index:int):
	if not is_instance_valid(warmed_room) or warmed_room.theme_index!=index:return
	warmed_room.reset_visual_actors()
	if warmed_room==room:
		scene_view.render_target_update_mode=SubViewport.UPDATE_DISABLED
	else:
		staged_view.render_target_update_mode=SubViewport.UPDATE_DISABLED
		staged_ready=true
	warmed_index=index;warmed_room=null

func scene_prepared(index:int)->bool:
	return warmed_index==index and prepared_quality==quality and ((room.theme_index==index and not is_instance_valid(warmed_room)) or (staged_ready and is_instance_valid(staged_room) and staged_room.theme_index==index))

func activate_venue(index:int):
	if room.theme_index==index:return
	label_geometry_dirty=true
	if staged_ready and is_instance_valid(staged_room) and staged_room.theme_index==index:
		# Move the already-built room, not the simulation or its state.
		var old:=room
		scene_view.remove_child(old);old.queue_free()
		room=staged_room
		room.reparent(scene_view,false)
		room.camera.make_current()
		staged_room=null
		remove_child(staged_view);staged_view.queue_free();staged_view=null
		staged_ready=false
		room.portrait_layout=portrait_layout
		room.frame_camera(size)
		room.set_quality(quality)
	else:
		discard_staged()
		room.set_venue(index)

func set_running(value:bool):
	running=value
	scene_view.render_target_update_mode=(SubViewport.UPDATE_ONCE if render_suspended else SubViewport.UPDATE_ALWAYS) if running else SubViewport.UPDATE_DISABLED
	if value:frame_scene()
func set_render_suspended(value:bool):
	render_suspended=value
	if running:
		# Keep the last complete image visible under pause/result cards.
		# UPDATE_ONCE also presents any final state/quality/resize changes.
		scene_view.render_target_update_mode=SubViewport.UPDATE_ONCE if value else SubViewport.UPDATE_ALWAYS
func set_quality(value:bool):
	if quality!=value:
		warmed_index=-1
		discard_staged()
	quality=value
	container.stretch_shrink=1 if value else LOW_QUALITY_SHRINK
	scene_view.msaa_3d=Viewport.MSAA_2X if value else Viewport.MSAA_DISABLED
	room.set_quality(value)
	frame_scene()
func screen_point(lane:int,x:float)->Vector2:
	var p:Vector2=room.camera.unproject_position(room.rail_point(lane,x))
	var raw:=Vector2(scene_view.size)
	return p*size/Vector2(maxf(1.,raw.x),maxf(1.,raw.y))
func closest_lane(pos:Vector2)->int:
	var best:int=0
	var distance:float=INF
	for lane in range(RetroRushState.LANES):
		var a:Vector2=screen_point(lane,0.)
		var b:Vector2=screen_point(lane,1.)
		var segment:Vector2=b-a
		var t:float=clampf((pos-a).dot(segment)/maxf(1.,segment.length_squared()),0.,1.)
		var d:float=(pos-(a+segment*t)).length_squared()
		if d<distance:distance=d;best=lane
	return best
func _gui_input(event:InputEvent):
	if not running:return
	var pressed:bool=(event is InputEventScreenTouch and event.pressed) or (event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT and event.pressed and event.device!=InputEvent.DEVICE_ID_EMULATION)
	if pressed:
		lane_tapped.emit(closest_lane(event.position));accept_event()
func request_frame():
	refresh_labels()
func refresh_labels():
	if not is_instance_valid(notice) or not is_instance_valid(room) or not is_instance_valid(game):return
	var message:String=game.cup_bonus_caption() if game.in_cup_bonus() else ("ROUND CLEAR • "+game.upcoming_bonus_caption() if game.venue_bonus_next() else (game.message if game.message_time>0. else ("HOLD SERVE • RELEASE WHEN FULL" if game.fill_required else "CATCH THE RETURNING GLASSES")))
	if notice.text!=message:
		notice.text=message
		notice.add_theme_color_override("font_color",Color("#ffcb73") if game.in_cup_bonus() or game.venue_bonus_next() else Color("#fff1d4"))
	# The camera, viewport resolution and lane geometry are static
	# between resizes/venue changes. Project once, not every game tick.
	var needs_geometry:bool=label_geometry_dirty or label_geometry_size!=size or label_render_size!=scene_view.size or label_geometry_portrait!=portrait_layout
	if needs_geometry:
		label_geometry_size=size;label_render_size=scene_view.size;label_geometry_portrait=portrait_layout;label_geometry_dirty=false
		var scale_factor:float=clampf(minf(size.x,size.y)/LABEL_REFERENCE_SIZE,LABEL_MIN_SCALE,LABEL_MAX_SCALE)
		notice.add_theme_font_size_override("font_size",maxi(12,roundi((24. if portrait_layout else 20.)*scale_factor)))
		notice.position=Vector2(0,maxf(0.,size.y-NOTICE_HEIGHT*scale_factor));notice.size=Vector2(size.x,NOTICE_HEIGHT*scale_factor)
		for lane in range(lane_badges.size()):
			var l:Label=lane_badges[lane];var p:Vector2=screen_point(lane,1.)
			l.add_theme_font_size_override("font_size",maxi(13,roundi((26. if portrait_layout else 22.)*scale_factor)))
			l.position=Vector2(clampf(p.x-BADGE_OFFSET.x*scale_factor,0.,size.x-BADGE_SIZE.x*scale_factor),clampf(p.y-BADGE_OFFSET.y*scale_factor,0.,size.y-BADGE_BOTTOM_MARGIN*scale_factor))
			l.size=BADGE_SIZE*scale_factor
	if label_selected!=game.selected:
		if label_selected>=0 and label_selected<lane_badges.size():lane_badges[label_selected].add_theme_color_override("font_color",BADGE_NORMAL)
		lane_badges[game.selected].add_theme_color_override("font_color",BADGE_ACTIVE)
		label_selected=game.selected
func sync_scene(dt:float):
	var state:ModernLaneState=game
	activate_venue(state.venue)
	room.sync_lanes(state,dt)
	refresh_labels()
