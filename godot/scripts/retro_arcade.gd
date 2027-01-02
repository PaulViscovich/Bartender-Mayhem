class_name RetroArcade
extends Control
signal pause_requested
signal mute_requested
signal lane_changed
signal game_ended(score:int)
signal cue_requested(cue:String)
var game:=RetroRushState.new()
var board:RetroBoard
var shell_board:CupShellBoard
var shell_footer:Label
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
var suspended:bool=false:
	set(value):
		if suspended==value:return
		suspended=value
		suspension_changed()
var hud_signature:Array=[]
static var direction_textures:Dictionary={}
const ARROW_TEXTURE_SIZE:=64
const ARROW_HALF_EXTENT:=24.0
const ARROW_SIDE_SLOPE:=.55
const FILL_METER_INSET:=5.0
const FILL_METER_HEIGHT_RATIO:=.095
const FILL_METER_MIN_HEIGHT:=3.0
const FILL_METER_MAX_HEIGHT:=7.0
const FONT_MIN_SIZE:=10
const FONT_HORIZONTAL_INSET:=12.0
# Shared adaptive control-deck design tokens in logical pixels / ratios.
const UI_REFERENCE_PX:=640.0
const UI_MIN_SCALE:=.55
const UI_MAX_SCALE:=1.75
const UI_MIN_PADDING_PX:=5.0
const UI_PADDING_PX:=8.0
const HEADER_MIN_PORTRAIT_PX:=64.0
const HEADER_MIN_LANDSCAPE_PX:=48.0
const HEADER_PORTRAIT_PX:=96.0
const HEADER_LANDSCAPE_PX:=63.0
const FOOTER_MIN_PORTRAIT_PX:=130.0
const FOOTER_MIN_LANDSCAPE_PX:=92.0
const FOOTER_PORTRAIT_PX:=184.0
const FOOTER_LANDSCAPE_PX:=122.0
const HEADER_MAX_HEIGHT_RATIO:=.22
const FOOTER_MAX_PORTRAIT_RATIO:=.28
const FOOTER_MAX_LANDSCAPE_RATIO:=.32
const HUD_BUTTON_MIN_PX:=38.0
const HUD_BUTTON_PX:=59.0
const HUD_COLUMNS_LANDSCAPE:=5
const CONTROL_MIN_GAP_PX:=5.0
const CONTROL_GAP_PX:=7.0
const THUMB_GAP_RATIO:=.035
const MOVE_PORTRAIT_WIDTH_RATIO:=.60
const MOVE_LANDSCAPE_WIDTH_RATIO:=.45
const MOVE_LANDSCAPE_HEIGHT_RATIO:=3.65
const SERVE_LANDSCAPE_WIDTH_RATIO:=.34
const SERVE_LANDSCAPE_HEIGHT_RATIO:=3.2
const DIRECTION_COLUMNS:=3
const ICON_FILL_RATIO:=.70
const ICON_MIN_PX:=16
const THUMB_PANEL_MAX_INSET_PX:=3.0
const SERVE_TEXT_HEIGHT_RATIO:=.38
const SERVE_TEXT_SIZE_PX:=34.0
const SERVE_TEXT_EXTRA_PX:=4.0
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
static func direction_texture(direction:Vector2i)->ImageTexture:
	if direction_textures.has(direction):return direction_textures[direction]
	var image:=Image.create_empty(ARROW_TEXTURE_SIZE,ARROW_TEXTURE_SIZE,false,Image.FORMAT_RGBA8)
	image.fill(Color(1.,1.,1.,0.))
	var center:float=(ARROW_TEXTURE_SIZE-1)*.5
	for y in range(ARROW_TEXTURE_SIZE):
		for x in range(ARROW_TEXTURE_SIZE):
			var p:=Vector2(float(x)-center,float(y)-center)
			var forward:float=p.dot(Vector2(direction))
			var sideways:float=absf(p.dot(Vector2(-direction.y,direction.x)))
			var edge:float=minf(ARROW_HALF_EXTENT-forward, minf(forward+ARROW_HALF_EXTENT,(ARROW_HALF_EXTENT-forward)*ARROW_SIDE_SLOPE-sideways))
			var a:float=clampf(edge+.5,0.,1.)
			if a>0.:image.set_pixel(x,y,Color(1.,1.,1.,a))
	var texture:=ImageTexture.create_from_image(image)
	direction_textures[direction]=texture
	return texture
func direction_button(direction:Vector2i,action:Callable,warm:bool=false)->Button:
	var b:=new_button("",action,false,warm)
	b.icon=direction_texture(direction)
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
	shell_board=CupShellBoard.new();shell_board.game=game.shell_game
	add_child(shell_board);shell_board.cup_chosen.connect(choose_shell_cup)
	shell_footer=new_label("WATCH • FOLLOW • PICK",GOLD);footer.add_child(shell_footer);shell_footer.hide()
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
	var sz:int=maxi(FONT_MIN_SIZE,roundi(n))
	while sz>FONT_MIN_SIZE and face.get_string_size(c.text,HORIZONTAL_ALIGNMENT_LEFT,-1,sz).x>width-FONT_HORIZONTAL_INSET:sz-=1
	if c.get_theme_font_size("font_size")!=sz:c.add_theme_font_size_override("font_size",sz)
func layout_in(area:Rect2,whole:Vector2):
	size=whole
	var w:float=area.size.x
	var h:float=area.size.y
	var portrait:bool=h>w
	var u:float=clampf(minf(w,h)/UI_REFERENCE_PX,UI_MIN_SCALE,UI_MAX_SCALE)
	var pad:float=maxf(UI_MIN_PADDING_PX,UI_PADDING_PX*u)
	# Same measured HUD / two-thumb deck in both arcade modes. Portrait
	# has two legible stat rows and tall paired directional touch targets.
	var hh:float=maxf(HEADER_MIN_PORTRAIT_PX if portrait else HEADER_MIN_LANDSCAPE_PX,(HEADER_PORTRAIT_PX if portrait else HEADER_LANDSCAPE_PX)*u)
	var fh:float=maxf(FOOTER_MIN_PORTRAIT_PX if portrait else FOOTER_MIN_LANDSCAPE_PX,(FOOTER_PORTRAIT_PX if portrait else FOOTER_LANDSCAPE_PX)*u)
	hh=minf(hh,h*HEADER_MAX_HEIGHT_RATIO);fh=minf(fh,h*(FOOTER_MAX_PORTRAIT_RATIO if portrait else FOOTER_MAX_LANDSCAPE_RATIO))
	board.portrait_layout=portrait
	at(header,Rect2(area.position,Vector2(w,hh)))
	at(footer,Rect2(area.position+Vector2(0,h-fh),Vector2(w,fh)))
	at(board,Rect2(area.position+Vector2(0,hh),Vector2(w,maxf(1.,h-hh-fh))))
	at(shell_board,board.get_rect())
	at(shell_footer,Rect2(0,0,w,fh))
	fit(shell_footer,27.*u,w)
	var bw:float=maxf(HUD_BUTTON_MIN_PX,HUD_BUTTON_PX*u)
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
		var col:float=available/HUD_COLUMNS_LANDSCAPE
		for i in range(HUD_COLUMNS_LANDSCAPE):
			var l:Label=[title_label,score_label,wave_label,life_label,best_label][i]
			l.show();fit(l,19.*u,col);at(l,Rect2(pad+i*col,0,col,hh))
	# Two-thumb deck: all movement stays near the left edge, with one
	# large action on the right. Up/down share a column; horizontal
	# arrows flank it, making direction obvious without wordy labels.
	var gap:float=maxf(CONTROL_MIN_GAP_PX,CONTROL_GAP_PX*u)
	var bh:float=fh-2*pad
	var available_w:float=w-2*pad
	var group_gap:float=maxf(gap*2.,available_w*THUMB_GAP_RATIO)
	var movement_w:float=available_w*MOVE_PORTRAIT_WIDTH_RATIO if portrait else minf(available_w*MOVE_LANDSCAPE_WIDTH_RATIO,bh*MOVE_LANDSCAPE_HEIGHT_RATIO)
	var serve_w:float=available_w-movement_w-group_gap if portrait else minf(available_w*SERVE_LANDSCAPE_WIDTH_RATIO,bh*SERVE_LANDSCAPE_HEIGHT_RATIO)
	var serve_x:float=w-pad-serve_w
	var arrow_w:float=(movement_w-(DIRECTION_COLUMNS-1)*gap)/DIRECTION_COLUMNS
	var arrow_h:float=(bh-gap)*.5
	var center_x:float=pad+arrow_w+gap
	var inset:float=minf(THUMB_PANEL_MAX_INSET_PX,pad*.5)
	at(lane_group,Rect2(pad-inset,pad-inset,movement_w+2*inset,bh+2*inset))
	at(serve_group,Rect2(serve_x-inset,pad-inset,serve_w+2*inset,bh+2*inset))
	for b in [up_button,down_button,left_button,right_button]:
		b.add_theme_constant_override("icon_max_width", maxi(ICON_MIN_PX,roundi(minf(arrow_h*ICON_FILL_RATIO,arrow_w*ICON_FILL_RATIO))))
	at(left_button,Rect2(pad,pad,arrow_w,bh))
	at(up_button,Rect2(center_x,pad,arrow_w,arrow_h))
	at(down_button,Rect2(center_x,pad+arrow_h+gap,arrow_w,arrow_h))
	at(right_button,Rect2(center_x+arrow_w+gap,pad,arrow_w,bh))
	# Fit the long ready label once to avoid clipping while holding.
	pour_button.text="NO SERVE"
	fit(pour_button,minf(SERVE_TEXT_SIZE_PX*u+SERVE_TEXT_EXTRA_PX,bh*SERVE_TEXT_HEIGHT_RATIO),serve_w)
	at(pour_button,Rect2(serve_x,pad,serve_w,bh))
	refresh_serve_label()
	update_pour_fill()
	board.request_frame()
func suspension_changed():
	pass
func start_run(best:int):
	clear_touch_controls();game.reset();high_score=best;active=true;suspended=false;show();refresh()
func end_run():
	clear_touch_controls();active=false;suspended=false;game.cancel_controls();hide()
func select(lane:int):
	if suspended or not active:return
	game.select_lane(lane);board.request_frame()
func move(delta:int):
	if suspended or not active:return
	game.move_lane(delta);board.request_frame()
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
func choose_shell_cup(slot:int):
	if suspended or not active:return
	if game.choose_shell_cup(slot):
		consume_events();refresh()
func refresh_shell_board():
	var showing:bool=game.in_shell_bonus()
	if shell_board.visible!=showing:
		shell_board.visible=showing;board.visible=not showing
		shell_footer.visible=showing
		for c in [lane_group,serve_group,up_button,down_button,left_button,right_button,pour_button]:c.visible=not showing
		clear_touch_controls()
		if showing:shell_board.configure(game.room_index(),not (game is ModernLaneState))
	if showing:shell_board.refresh_frame()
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
		if button.visible and not button.disabled and button.get_global_rect().has_point(pos):return button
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
	if not active_fill and not pour_fill.visible:return
	pour_fill.visible=active_fill
	var ready:bool=game.fill>=RetroRushState.FILL_READY
	if active_fill:
		# Keep progress below the button text, not over it.
		var meter_h:float=clampf(pour_button.size.y*FILL_METER_HEIGHT_RATIO,FILL_METER_MIN_HEIGHT,FILL_METER_MAX_HEIGHT)
		pour_fill.position=Vector2(FILL_METER_INSET,pour_button.size.y-meter_h-FILL_METER_INSET)
		pour_fill.size=Vector2(maxf(0.,pour_button.size.x-2*FILL_METER_INSET)*clampf(game.fill,0.,1.),meter_h)
		var fill_color:Color=AQUA if ready else GOLD
		if pour_fill.color!=fill_color:pour_fill.color=fill_color
	var sb:StyleBoxFlat=pour_button.get_theme_stylebox("normal")
	var edge:Color=AQUA if not active_fill or ready else GOLD
	if sb and sb.border_color!=edge:sb.border_color=edge

func refresh_serve_label():
	var bonus:bool=game.in_cup_bonus() or game.in_shell_bonus()
	var text:String="NO SERVE" if bonus else ("RELEASE" if game.fill_required and game.pouring and game.fill>=RetroRushState.FILL_READY else ("FILLING" if game.fill_required and game.pouring else "SERVE"))
	if pour_button.disabled!=bonus:pour_button.disabled=bonus
	if pour_button.text!=text:pour_button.text=text

# The shared HUD is event/dirty driven; the derived modern controller
# supplies its own labels directly rather than overwriting retro strings.
func hud_context()->String:return ""
func hud_title()->String:return "SHELL GAME" if game.in_shell_bonus() else ("CUP BONUS" if game.in_cup_bonus() else "OG ARCADE")
func bonus_count_label()->String:return "CUPS %d/%d"%[game.bonus_caught,RetroRushState.BONUS_GLASS_COUNT]
func hud_wave()->String:return "FIVE CUPS" if game.in_shell_bonus() else (bonus_count_label() if game.in_cup_bonus() else "STAGE  "+str(game.wave))
func hud_lives()->String:return "LIVES  "+str(game.lives())
func hud_best()->String:return "BEST  %06d"%maxi(high_score,game.score)
func fit_title():
	fit(title_label,maxf(12.,title_label.size.y*(.52 if board.portrait_layout else .37)),title_label.size.x)

func refresh(update_board:bool=true):
	var signature:Array=[game.score,game.lives(),game.wave,game.state,game.room_index(),game.streak,high_score,hud_context(),game.fill_required,game.bonus_caught if game.in_cup_bonus() else -1]
	if signature!=hud_signature:
		hud_signature=signature
		var title:String=hud_title()
		if title_label.text!=title:
			title_label.text=title;fit_title()
		score_label.text="SCORE  %06d"%game.score
		life_label.text=hud_lives()
		var wave_text:String=hud_wave()
		if wave_label.text!=wave_text:
			wave_label.text=wave_text
			fit(wave_label,maxf(12.,wave_label.size.y*(.52 if board.portrait_layout else .37)),wave_label.size.x)
		best_label.text=hud_best()
		pour_button.action_mode=BaseButton.ACTION_MODE_BUTTON_RELEASE if game.fill_required else BaseButton.ACTION_MODE_BUTTON_PRESS
	refresh_shell_board()
	refresh_serve_label()
	update_pour_fill()
	if update_board and not game.in_shell_bonus():board.request_frame()

func _process(delta:float):
	if not active or suspended or simulate:return
	game.tick(delta);consume_events();refresh()
func key_event(event:InputEventKey)->bool:
	if not active or suspended:return false
	if game.in_shell_bonus():
		if event.pressed and not event.echo and event.keycode>=KEY_1 and event.keycode<=KEY_5:choose_shell_cup(event.keycode-KEY_1)
		return true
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
