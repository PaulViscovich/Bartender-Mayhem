class_name RetroArcade
extends Control
signal pause_requested
signal mute_requested
signal lane_changed
signal game_ended(score:int)
signal cue_requested(cue:String)
var game:=RetroRushState.new()
var board:RetroBoard
var header:Panel
var footer:Panel
var title_label:Label
var score_label:Label
var wave_label:Label
var life_label:Label
var mute_button:Button
var pause_button:Button
var up_button:Button
var down_button:Button
var pour_button:Button
var left_button:Button
var right_button:Button
var lane_group:Panel
var serve_group:Panel
var touch_actions:Dictionary={}
var suppress_touch_mouse:bool=false
var pour_fill:ColorRect
var best_label:Label
var suspended:bool=false
var high_score:int=0
var active:bool=false
var muted:bool=false
var simulate:bool=false
const INK=Color("#fff0cf")
const AQUA=Color("#55e0bd")
const GOLD=Color("#ffcb73")
const NAVY=Color("#151b2d")
func style(bg:Color,edge:Color)->StyleBoxFlat:
	var sb:=StyleBoxFlat.new()
	sb.bg_color=bg;sb.border_color=edge;sb.set_border_width_all(2);sb.set_corner_radius_all(5);sb.set_content_margin_all(4)
	return sb
func new_label(value:String,c:Color)->Label:
	var l:=Label.new()
	l.text=value;l.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER;l.vertical_alignment=VERTICAL_ALIGNMENT_CENTER;l.add_theme_color_override("font_color",c);l.mouse_filter=Control.MOUSE_FILTER_IGNORE
	return l
func new_button(value:String,action:Callable,primary:bool=false,warm:bool=false)->Button:
	var b:=Button.new()
	b.text=value;b.focus_mode=Control.FOCUS_NONE
	var norm_bg:Color=Color("#1c4440") if primary else (Color("#2c2838") if warm else Color("#212b46"))
	var norm_edge:Color=AQUA if primary else (Color("#786544") if warm else Color("#3f5478"))
	var hover_bg:Color=Color("#255b55") if primary else (Color("#3d3544") if warm else Color("#2d3e60"))
	var press_bg:Color=Color("#27685f") if primary else (Color("#4a3a25") if warm else Color("#1d3851"))
	b.add_theme_stylebox_override("normal",style(norm_bg,norm_edge))
	b.add_theme_stylebox_override("hover",style(hover_bg,GOLD if warm else AQUA))
	b.add_theme_stylebox_override("pressed",style(press_bg,GOLD if warm else AQUA))
	b.add_theme_stylebox_override("hover_pressed",style(press_bg,GOLD if warm else AQUA))
	b.add_theme_color_override("font_color",INK)
	b.add_theme_color_override("font_hover_color",GOLD if warm else AQUA)
	b.add_theme_color_override("font_pressed_color",INK)
	b.pressed.connect(action)
	return b
# Real texture arrows, not font glyphs. Some Android WebViews substitute
# missing Unicode symbols with hex-boxes; the icon uses only image pixels.
func direction_button(direction:Vector2i,action:Callable,warm:bool=false)->Button:
	var b:=new_button("",action,false,warm)
	var image:=Image.create_empty(64,64,false,Image.FORMAT_RGBA8)
	image.fill(Color(1.,1.,1.,0.))
	for y in range(64):
		for x in range(64):
			var p:=Vector2(float(x)-31.5,float(y)-31.5)
			var forward:float=p.dot(Vector2(direction))
			var sideways:float=absf(p.dot(Vector2(-direction.y,direction.x)))
			var edge:float=minf(24.-forward, minf(forward+24.,(24.-forward)*.55-sideways))
			var a:float=clampf(edge+.5,0.,1.)
			if a>0.:image.set_pixel(x,y,Color(1.,1.,1.,a))
	b.icon=ImageTexture.create_from_image(image)
	b.expand_icon=true
	b.icon_alignment=HORIZONTAL_ALIGNMENT_CENTER
	b.vertical_icon_alignment=VERTICAL_ALIGNMENT_CENTER
	b.add_theme_color_override("icon_normal_color",INK)
	b.add_theme_color_override("icon_hover_color",GOLD if warm else AQUA)
	b.add_theme_color_override("icon_pressed_color",INK)
	b.add_theme_color_override("icon_hover_pressed_color",INK)
	return b
func create_board()->RetroBoard:return RetroBoard.new()
func _ready():
	var bg:=ColorRect.new();bg.color=Color("#0a0f20");bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT);bg.mouse_filter=Control.MOUSE_FILTER_IGNORE;add_child(bg)
	header=Panel.new();header.add_theme_stylebox_override("panel",style(NAVY,Color("#37546b")));add_child(header)
	footer=Panel.new();footer.add_theme_stylebox_override("panel",style(NAVY,Color("#37546b")));add_child(footer)
	title_label=new_label("OG ARCADE",AQUA);header.add_child(title_label)
	score_label=new_label("SCORE  000000",INK);header.add_child(score_label)
	wave_label=new_label("WAVE  1",GOLD);header.add_child(wave_label)
	life_label=new_label("LIVES  4",GOLD);header.add_child(life_label)
	best_label=new_label("BEST  000000",Color("#aebccb"));header.add_child(best_label)
	mute_button=new_button("MUTE",func():mute_requested.emit());header.add_child(mute_button)
	pause_button=new_button("II",func():pause_requested.emit());header.add_child(pause_button)
	board=create_board();board.game=game;add_child(board)
	board.lane_tapped.connect(select)
	lane_group=Panel.new();lane_group.mouse_filter=Control.MOUSE_FILTER_IGNORE;lane_group.add_theme_stylebox_override("panel",style(Color("#171f35"),Color("#2e3e5c")));footer.add_child(lane_group)
	serve_group=Panel.new();serve_group.mouse_filter=Control.MOUSE_FILTER_IGNORE;serve_group.add_theme_stylebox_override("panel",style(Color("#142d30"),Color("#375e58")));footer.add_child(serve_group)
	up_button=direction_button(Vector2i(0,-1),func():move(-1));footer.add_child(up_button)
	down_button=direction_button(Vector2i(0,1),func():move(1));footer.add_child(down_button)
	left_button=direction_button(Vector2i(-1,0),func():pass,true);footer.add_child(left_button)
	right_button=direction_button(Vector2i(1,0),func():pass,true);footer.add_child(right_button)
	up_button.tooltip_text="Previous counter";down_button.tooltip_text="Next counter"
	left_button.tooltip_text="Move left";right_button.tooltip_text="Move right"
	left_button.button_down.connect(func():walk(1));left_button.button_up.connect(func():stop_walk(1))
	right_button.button_down.connect(func():walk(-1));right_button.button_up.connect(func():stop_walk(-1))
	pour_button=new_button("SERVE",instant_serve_pressed,true);pour_button.clip_contents=true;footer.add_child(pour_button)
	pour_fill=ColorRect.new();pour_fill.mouse_filter=Control.MOUSE_FILTER_IGNORE;pour_fill.color=GOLD;pour_fill.visible=false;pour_button.add_child(pour_fill)
	# Preserve the v0.4.10 one-tap action and Hold-to-Fill down/up path.
	pour_button.button_down.connect(hold_pour_start)
	pour_button.button_up.connect(hold_pour_release)
	hide()
func at(c:Control,r:Rect2):
	c.position=r.position;c.size=r.size
func fit(c:Control,n:float,width:float):
	var face:Font=c.get_theme_font("font")
	var sz:int=maxi(10,roundi(n))
	while sz>10 and face.get_string_size(c.text,HORIZONTAL_ALIGNMENT_LEFT,-1,sz).x>width-12.:sz-=1
	c.add_theme_font_size_override("font_size",sz)
func layout_in(area:Rect2,whole:Vector2):
	size=whole
	var w:float=area.size.x
	var h:float=area.size.y
	var portrait:bool=h>w
	var u:float=clampf(minf(w,h)/640.,.55,1.75)
	var pad:float=maxf(5.,8.*u)
	# Same measured HUD / two-thumb deck in both arcade modes. Portrait
	# has two legible stat rows and tall paired directional touch targets.
	var hh:float=maxf(64. if portrait else 48.,(96. if portrait else 63.)*u)
	var fh:float=maxf(130. if portrait else 92.,(184. if portrait else 122.)*u)
	hh=minf(hh,h*.22);fh=minf(fh,h*(.28 if portrait else .32))
	board.portrait_layout=portrait
	at(header,Rect2(area.position,Vector2(w,hh)))
	at(footer,Rect2(area.position+Vector2(0,h-fh),Vector2(w,fh)))
	at(board,Rect2(area.position+Vector2(0,hh),Vector2(w,maxf(1.,h-hh-fh))))
	var bw:float=maxf(38.,59.*u)
	var pause_x:float=w-pad-bw
	var mute_x:float=pause_x-bw-pad
	fit(pause_button,23*u,bw);at(pause_button,Rect2(pause_x,pad,bw,hh-2*pad))
	fit(mute_button,(20. if portrait else 15.)*u,bw);at(mute_button,Rect2(mute_x,pad,bw,hh-2*pad))
	var available:float=mute_x-2*pad
	if portrait:
		var half:float=available*.5
		var row:float=hh*.5
		for item in [[title_label,0.,0.],[score_label,half,0.],[wave_label,0.,row],[life_label,half,row]]:
			var l:Label=item[0];fit(l,22.*u,half);at(l,Rect2(pad+item[1],item[2],half,row))
		best_label.hide()
	else:
		var col:float=available/5.
		for i in range(5):
			var l:Label=[title_label,score_label,wave_label,life_label,best_label][i]
			l.show();fit(l,19.*u,col);at(l,Rect2(pad+i*col,0,col,hh))
	# Two-thumb deck: all movement stays near the left edge, with one
	# large action on the right. Up/down share a column; horizontal
	# arrows flank it, making direction obvious without wordy labels.
	var gap:float=maxf(5.,7.*u)
	var bh:float=fh-2*pad
	var available_w:float=w-2*pad
	var group_gap:float=maxf(gap*2.,available_w*.035)
	var movement_w:float=available_w*.60 if portrait else minf(available_w*.45,bh*3.65)
	var serve_w:float=available_w-movement_w-group_gap if portrait else minf(available_w*.34,bh*3.2)
	var serve_x:float=w-pad-serve_w
	var arrow_w:float=(movement_w-2*gap)/3.
	var arrow_h:float=(bh-gap)*.5
	var center_x:float=pad+arrow_w+gap
	var inset:float=minf(3.,pad*.5)
	at(lane_group,Rect2(pad-inset,pad-inset,movement_w+2*inset,bh+2*inset))
	at(serve_group,Rect2(serve_x-inset,pad-inset,serve_w+2*inset,bh+2*inset))
	for b in [up_button,down_button,left_button,right_button]:
		b.add_theme_constant_override("icon_max_width", maxi(16,roundi(minf(arrow_h*.70,arrow_w*.70))))
	at(left_button,Rect2(pad,pad,arrow_w,bh))
	at(up_button,Rect2(center_x,pad,arrow_w,arrow_h))
	at(down_button,Rect2(center_x,pad+arrow_h+gap,arrow_w,arrow_h))
	at(right_button,Rect2(center_x+arrow_w+gap,pad,arrow_w,bh))
	# Fit the long ready label once to avoid clipping while holding.
	pour_button.text="RELEASE"
	fit(pour_button,minf(34.*u+4.,bh*.38),serve_w)
	at(pour_button,Rect2(serve_x,pad,serve_w,bh))
	refresh_serve_label()
	update_pour_fill()
	board.queue_redraw()
func start_run(best:int):
	clear_touch_controls();game.reset();high_score=best;active=true;suspended=false;show();refresh()
func end_run():
	clear_touch_controls();active=false;suspended=false;game.cancel_controls();hide()
func select(lane:int):
	if suspended or not active:return
	game.select_lane(lane);board.queue_redraw()
func move(delta:int):
	if suspended or not active:return
	game.move_lane(delta);board.queue_redraw()
func walk(direction:int):
	if suspended or not active:return
	game.set_walk(direction)
func stop_walk(direction:int):
	if game.walk_dir==direction:game.set_walk(0)
func instant_serve_pressed():
	if not game.fill_required:pour_start()
func hold_pour_start():
	if game.fill_required:pour_start()
func hold_pour_release():
	if game.fill_required:pour_release()
func pour_start():
	if suspended or not active:return
	game.begin_pour();consume_events();refresh()
func pour_release():
	if suspended or not active:return
	game.release_pour();consume_events();refresh()
func clear_touch_controls():
	for button in touch_actions.values():
		if is_instance_valid(button):button.set_pressed_no_signal(false)
	touch_actions.clear()
func cancel_controls():
	clear_touch_controls();game.cancel_controls();refresh()
func touch_button_at(pos:Vector2)->Button:
	for button in [up_button,down_button,left_button,right_button,pour_button]:
		if button.get_global_rect().has_point(pos):return button
	return null
func _input(event:InputEvent):
	# Keep regular mouse/keyboard behavior, but own gameplay touches by
	# finger ID rather than relying on the single emulated mouse.
	if event is InputEventMouseButton and event.device==InputEvent.DEVICE_ID_EMULATION and event.button_index==MOUSE_BUTTON_LEFT:
		if event.pressed:
			suppress_touch_mouse=active and not suspended and visible and footer.get_global_rect().has_point(event.position)
		if suppress_touch_mouse:
			get_viewport().set_input_as_handled()
			if not event.pressed:suppress_touch_mouse=false
		return
	if not active or suspended or not visible:return
	if event is InputEventScreenTouch:
		if event.pressed and not event.canceled:
			var button:Button=touch_button_at(event.position)
			if button==null:return
			get_viewport().set_input_as_handled()
			if touch_actions.has(event.index) or touch_actions.values().has(button):return
			touch_actions[event.index]=button
			button.set_pressed_no_signal(true)
			if button==up_button:move(-1)
			elif button==down_button:move(1)
			elif button==left_button:walk(1)
			elif button==right_button:walk(-1)
			else:pour_start()
		elif touch_actions.has(event.index):
			get_viewport().set_input_as_handled()
			var button:Button=touch_actions[event.index]
			touch_actions.erase(event.index)
			button.set_pressed_no_signal(false)
			if button==left_button:stop_walk(1)
			elif button==right_button:stop_walk(-1)
			elif button==pour_button and game.fill_required:
				if event.canceled:game.cancel_controls();refresh()
				else:pour_release()
	elif event is InputEventScreenDrag and touch_actions.has(event.index):
		get_viewport().set_input_as_handled()

func set_muted(value:bool):
	muted=value
	if is_instance_valid(mute_button):mute_button.text="ON" if value else "MUTE"
func consume_events():
	var lost:bool=false
	for e in game.events:
		match e.type:
			"pour":cue_requested.emit("retro_pour")
			"service","catch","wave":cue_requested.emit("retro_catch")
			"fail":cue_requested.emit("retro_fail")
			"lost":lost=true
	game.events.clear()
	if lost:
		suspended=true;game_ended.emit(game.score)
func update_pour_fill():
	if not is_instance_valid(pour_fill):return
	var active_fill:bool=game.fill_required and game.pouring
	pour_fill.visible=active_fill
	if active_fill:
		var ready:bool=game.fill>=.999
		# Keep progress below the button text, not over it.
		var inset:float=5.
		var meter_h:float=clampf(pour_button.size.y*.095,3.,7.)
		pour_fill.position=Vector2(inset,pour_button.size.y-meter_h-inset)
		pour_fill.size=Vector2(maxf(0.,pour_button.size.x-2*inset)*clampf(game.fill,0.,1.),meter_h)
		pour_fill.color=AQUA if ready else GOLD
	var sb:StyleBoxFlat=pour_button.get_theme_stylebox("normal")
	if sb:
		sb.border_color=AQUA if (not active_fill or game.fill>=.999) else GOLD
func refresh_serve_label():
	pour_button.text="RELEASE" if game.fill_required and game.pouring and game.fill>=.999 else ("FILLING" if game.fill_required and game.pouring else "SERVE")
func refresh():
	score_label.text="SCORE  %06d"%game.score
	life_label.text="LIVES  "+str(game.lives())
	pour_button.action_mode=BaseButton.ACTION_MODE_BUTTON_RELEASE if game.fill_required else BaseButton.ACTION_MODE_BUTTON_PRESS
	refresh_serve_label()
	wave_label.text="BONUS" if game.state in ["bonus","bonus_clear"] else "STAGE  "+str(game.wave)
	best_label.text="BEST  %06d"%maxi(high_score,game.score)
	update_pour_fill()
	board.queue_redraw()
func _process(delta:float):
	if not active or suspended or simulate:return
	game.tick(delta);consume_events();refresh()
func key_event(event:InputEventKey)->bool:
	if not active or suspended:return false
	if event.keycode in [KEY_LEFT,KEY_A,KEY_RIGHT,KEY_D]:
		var dir:int=1 if event.keycode in [KEY_LEFT,KEY_A] else -1
		if event.pressed:walk(dir)
		else:stop_walk(dir)
		return true
	if event.keycode in [KEY_SPACE,KEY_ENTER]:
		if not event.echo:
			if event.pressed:pour_start()
			else:pour_release()
		return true
	if not event.pressed or event.echo:return false
	match event.keycode:
		KEY_UP,KEY_W:move(-1)
		KEY_DOWN,KEY_S:move(1)
		KEY_1:select(0)
		KEY_2:select(1)
		KEY_3:select(2)
		KEY_4:select(3)
		_:return false
	return true
