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
func new_button(value:String,action:Callable,primary:bool=false)->Button:
	var b:=Button.new()
	b.text=value;b.focus_mode=Control.FOCUS_NONE
	b.add_theme_stylebox_override("normal",style(AQUA if primary else Color("#24304a"),AQUA if primary else Color("#49728a")))
	b.add_theme_stylebox_override("hover",style(Color("#a1f4d8") if primary else Color("#365273"),AQUA))
	b.add_theme_stylebox_override("pressed",style(Color("#299d88") if primary else Color("#1d3851"),AQUA))
	b.add_theme_color_override("font_color",Color("#122929") if primary else INK)
	b.add_theme_color_override("font_hover_color",Color("#122929") if primary else AQUA)
	b.add_theme_color_override("font_pressed_color",Color("#122929") if primary else INK)
	b.pressed.connect(action)
	return b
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
	board=RetroBoard.new();board.game=game;add_child(board)
	board.lane_tapped.connect(select)
	up_button=new_button("▲  UP",func():move(-1));footer.add_child(up_button)
	down_button=new_button("▼  DOWN",func():move(1));footer.add_child(down_button)
	pour_button=new_button("POUR  /  SERVE",pour,true);footer.add_child(pour_button)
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
	var hh:float=maxf(48.,(86. if portrait else 63.)*u)
	var fh:float=maxf(58.,(94. if portrait else 78.)*u)
	hh=minf(hh,h*.22);fh=minf(fh,h*.24)
	at(header,Rect2(area.position,Vector2(w,hh)))
	at(footer,Rect2(area.position+Vector2(0,h-fh),Vector2(w,fh)))
	at(board,Rect2(area.position+Vector2(0,hh),Vector2(w,maxf(1.,h-hh-fh))))
	var bw:float=maxf(38.,59.*u)
	var pause_x:float=w-pad-bw
	var mute_x:float=pause_x-bw-pad
	fit(pause_button,23*u,bw);at(pause_button,Rect2(pause_x,pad,bw,hh-2*pad))
	fit(mute_button,15*u,bw);at(mute_button,Rect2(mute_x,pad,bw,hh-2*pad))
	var available:float=mute_x-2*pad
	if portrait:
		var half:float=available*.5
		var row:float=hh*.5
		for item in [[title_label,0.,0.],[score_label,half,0.],[wave_label,0.,row],[life_label,half,row]]:
			var l:Label=item[0];fit(l,15.*u,half);at(l,Rect2(pad+item[1],item[2],half,row))
		best_label.hide()
	else:
		var col:float=available/5.
		for i in range(5):
			var l:Label=[title_label,score_label,wave_label,life_label,best_label][i]
			l.show();fit(l,19.*u,col);at(l,Rect2(pad+i*col,0,col,hh))
	var usable:float=w-4*pad
	var cw:float=usable*.23
	var pw:float=usable-2*cw
	for item in [[up_button,pad,cw],[down_button,2*pad+cw,cw],[pour_button,3*pad+2*cw,pw]]:
		var b:Button=item[0];fit(b,22*u,item[2]);at(b,Rect2(item[1],pad,item[2],fh-2*pad))
	board.queue_redraw()
func start_run(best:int):
	game.reset();high_score=best;active=true;suspended=false;show();refresh()
func end_run():
	active=false;suspended=false;hide()
func select(lane:int):
	if suspended or not active:return
	game.select_lane(lane);board.queue_redraw()
func move(delta:int):
	if suspended or not active:return
	game.move_lane(delta);board.queue_redraw()
func pour():
	if suspended or not active:return
	game.launch();consume_events();board.queue_redraw()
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
func refresh():
	score_label.text="SCORE  %06d"%game.score
	life_label.text="LIVES  "+str(maxi(0,RetroRushState.MAX_STRIKES-game.strikes))
	wave_label.text="BONUS" if game.state in ["bonus","bonus_clear"] else "STAGE  "+str(game.wave)
	best_label.text="BEST  %06d"%maxi(high_score,game.score)
	board.queue_redraw()
func _process(delta:float):
	if not active or suspended or simulate:return
	game.tick(delta);consume_events();refresh()
func key_event(event:InputEventKey)->bool:
	if not active or suspended or not event.pressed or event.echo:return false
	match event.keycode:
		KEY_UP,KEY_W:move(-1)
		KEY_DOWN,KEY_S:move(1)
		KEY_SPACE,KEY_ENTER:pour()
		KEY_1:select(0)
		KEY_2:select(1)
		KEY_3:select(2)
		_:return false
	return true
