class_name ModernLaneBoard
extends RetroBoard
## Actual Godot 3D viewport with direct projected-rail touch targets.
var container:SubViewportContainer
var scene_view:SubViewport
var room:ModernLaneRoom
var notice:Label
var quality:bool=true
var running:bool=false
var lane_badges:Array[Label]=[]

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
		badge.add_theme_color_override("font_color",Color("#dceaf0"))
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
	room.frame_camera(size)
	refresh_labels()
func set_running(value:bool):
	running=value
	scene_view.render_target_update_mode=SubViewport.UPDATE_ALWAYS if running else SubViewport.UPDATE_DISABLED
	if value:frame_scene()
func set_quality(value:bool):
	quality=value
	container.stretch_shrink=1 if value else 2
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
func refresh_labels():
	if not is_instance_valid(notice) or not is_instance_valid(room) or not is_instance_valid(game):return
	var scale_factor:float=clampf(minf(size.x,size.y)/640.,.57,1.7)
	notice.text=game.message if game.message_time>0. else ("HOLD SERVE • RELEASE WHEN FULL" if game.fill_required else "CATCH THE RETURNING GLASSES")
	notice.add_theme_font_size_override("font_size",maxi(12,roundi(20.*scale_factor)))
	notice.position=Vector2(0,maxf(0.,size.y-28.*scale_factor));notice.size=Vector2(size.x,28.*scale_factor)
	for lane in range(lane_badges.size()):
		var l:Label=lane_badges[lane];var p:Vector2=screen_point(lane,1.)
		l.add_theme_font_size_override("font_size",maxi(13,roundi(22.*scale_factor)))
		l.add_theme_color_override("font_color",Color("#58f1d3") if lane==game.selected else Color("#dceaf0"))
		l.position=Vector2(clampf(p.x-36.*scale_factor,0.,size.x-25.*scale_factor),clampf(p.y-11.*scale_factor,0.,size.y-27.*scale_factor))
		l.size=Vector2(25.,25.)*scale_factor
func sync_scene(dt:float):
	room.sync_lanes(game,dt)
	refresh_labels()
