class_name RetroOptionsScreen
extends Control
## Separate, responsive OG setup; settings are applied by the root game.
signal changed(level:int,fill_required:bool)
signal play_requested
signal back_requested
signal help_requested
signal info_requested
const INK=Color("#fff0cf")
const GOLD=Color("#ffca79")
const CYAN=Color("#55e0bd")
const BG=Color("#111525")
const PANEL=Color("#202238")
const EDGE=Color("#3d5369")
var level:int=2
var fill_required:bool=true
var backdrop:ColorRect
var card:Panel
var heading:Label
var diff_title:Label
var diff_value:Label
var diff_desc:Label
var less:Button
var more:Button
var fill_title:Label
var hold:Button
var instant:Button
var fill_desc:Label
var play:Button
var back:Button
var help:Button
var info:Button
func skin(c:Color,edge:Color,radius:int=10)->StyleBoxFlat:
	var b:=StyleBoxFlat.new();b.bg_color=c;b.border_color=edge;b.set_border_width_all(2);b.set_corner_radius_all(radius);b.set_content_margin_all(4);return b
func label(value:String,col:Color,centered:bool=false)->Label:
	var l:=Label.new();l.text=value;l.add_theme_color_override("font_color",col)
	l.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
	l.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER if centered else HORIZONTAL_ALIGNMENT_LEFT
	l.mouse_filter=Control.MOUSE_FILTER_IGNORE
	return l
func action(value:String,callback:Callable,primary:bool=false)->Button:
	var b:=Button.new();b.text=value;b.focus_mode=Control.FOCUS_NONE;b.pressed.connect(callback)
	b.add_theme_stylebox_override("normal",skin(CYAN if primary else PANEL,CYAN if primary else EDGE))
	b.add_theme_stylebox_override("hover",skin(CYAN.lightened(.1) if primary else Color("#314151"),CYAN))
	b.add_theme_stylebox_override("pressed",skin(CYAN.darkened(.12),CYAN))
	b.add_theme_stylebox_override("disabled",skin(Color("#141a29"),Color("#293648")))
	b.add_theme_color_override("font_color",BG if primary else INK)
	b.add_theme_color_override("font_hover_color",BG if primary else CYAN)
	b.add_theme_color_override("font_pressed_color",BG)
	b.add_theme_color_override("font_disabled_color",Color("#64778a"))
	return b
func _ready():
	mouse_filter=Control.MOUSE_FILTER_STOP
	backdrop=ColorRect.new();backdrop.color=BG;backdrop.mouse_filter=Control.MOUSE_FILTER_IGNORE;add_child(backdrop)
	card=Panel.new();card.add_theme_stylebox_override("panel",skin(Color("#171e2d"),Color("#6e735f"),15));add_child(card)
	heading=label("OG ARCADE OPTIONS",GOLD);card.add_child(heading)
	diff_title=label("DIFFICULTY",INK);card.add_child(diff_title)
	diff_value=label("NORMAL",CYAN,true);card.add_child(diff_value)
	diff_desc=label("",Color("#c4ccd4"),true);card.add_child(diff_desc)
	less=action("−",func():set_level(level-1));card.add_child(less)
	more=action("+",func():set_level(level+1));card.add_child(more)
	fill_title=label("SERVING STYLE",INK);card.add_child(fill_title)
	hold=action("HOLD TO FILL",func():set_fill(true));card.add_child(hold)
	instant=action("INSTANT SERVE",func():set_fill(false));card.add_child(instant)
	fill_desc=label("",Color("#c4ccd4"),true);card.add_child(fill_desc)
	back=action("BACK",func():back_requested.emit());card.add_child(back)
	help=action("HELP",func():help_requested.emit());card.add_child(help)
	info=action("INFO",func():info_requested.emit());card.add_child(info)
	play=action("PLAY OG",func():play_requested.emit(),true);card.add_child(play)
	hide()
func set_choice(b:Button,selected:bool):
	b.add_theme_stylebox_override("normal",skin(Color("#27514d") if selected else PANEL,CYAN if selected else EDGE))
	b.add_theme_color_override("font_color",CYAN if selected else INK)
func show_page(difficulty:int,requires_fill:bool,in_run:bool):
	level=clampi(difficulty,0,RetroRushState.DIFFICULTIES.size()-1);fill_required=requires_fill
	play.text="RESUME OG" if in_run else "PLAY OG"
	refresh()
	show()
func set_level(value:int):
	level=clampi(value,0,RetroRushState.DIFFICULTIES.size()-1);refresh();changed.emit(level,fill_required)
func set_fill(value:bool):
	fill_required=value;refresh();changed.emit(level,fill_required)
func refresh():
	diff_value.text=RetroRushState.DIFFICULTIES[level]
	var percent:int=roundi(float(RetroRushState.SPEEDS[level])*100.)
	diff_desc.text=str(percent)+"% rush speed • adjusts crowds and returns"
	less.disabled=level==0;more.disabled=level==RetroRushState.DIFFICULTIES.size()-1
	set_choice(hold,fill_required);set_choice(instant,not fill_required)
	fill_desc.text="Hold until full, then release." if fill_required else ("One tap returns to the tap and serves." if level<=1 else "One tap at the tap sends a drink.")
func place(c:Control,r:Rect2):
	c.position=r.position;c.size=r.size
func font_fit(c:Control,nominal:float,width:float):
	var face:Font=c.get_theme_font("font")
	var fs:int=maxi(11,roundi(nominal))
	while fs>11 and face.get_string_size(c.text,HORIZONTAL_ALIGNMENT_LEFT,-1,fs).x>width-10.:fs-=1
	c.add_theme_font_size_override("font_size",fs)
func layout_in(area:Rect2,whole:Vector2):
	size=whole;place(backdrop,Rect2(Vector2.ZERO,whole))
	var u:float=clampf(minf(area.size.x,area.size.y)/640.,.63,1.7)
	var pad:float=maxf(8.,18.*u)
	var wi:float=minf(area.size.x-2*pad,650.*u)
	var he:float=minf(area.size.y-2*pad,440.*u)
	# All options remain reachable in short landscape windows.
	var s:float=minf(u,he/440.)
	var inset:float=maxf(10.,24.*s)
	var cw:float=wi-2*inset
	place(card,Rect2(area.get_center()-Vector2(wi,he)*.5,Vector2(wi,he)))
	var y:float=inset
	var gap:float=8.*s
	var row:float=52.*s
	font_fit(heading,34*s,cw);place(heading,Rect2(inset,y,cw,42*s));y+=42*s+gap
	font_fit(diff_title,19*s,cw);place(diff_title,Rect2(inset,y,cw,24*s));y+=24*s+gap*.5
	var arrow:float=maxf(38.,row)
	font_fit(less,30*s,arrow);place(less,Rect2(inset,y,arrow,row))
	font_fit(more,30*s,arrow);place(more,Rect2(inset+cw-arrow,y,arrow,row))
	font_fit(diff_value,28*s,cw-2*arrow-2*gap);place(diff_value,Rect2(inset+arrow+gap,y,cw-2*arrow-2*gap,row));y+=row+gap*.5
	font_fit(diff_desc,17*s,cw);place(diff_desc,Rect2(inset,y,cw,26*s));y+=26*s+gap
	font_fit(fill_title,19*s,cw);place(fill_title,Rect2(inset,y,cw,24*s));y+=24*s+gap*.5
	var half:float=(cw-gap)*.5
	font_fit(hold,20*s,half);place(hold,Rect2(inset,y,half,row))
	font_fit(instant,20*s,half);place(instant,Rect2(inset+half+gap,y,half,row));y+=row+gap*.5
	font_fit(fill_desc,17*s,cw);place(fill_desc,Rect2(inset,y,cw,26*s));y+=26*s+gap*2
	var bw:float=(cw-3*gap)*.20
	var pw:float=cw-3*bw-3*gap
	var bottom_row:float=maxf(36.,he-inset-y)
	for i in range(3):
		var b:Button=[back,help,info][i]
		font_fit(b,18*s,bw);place(b,Rect2(inset+i*(bw+gap),y,bw,bottom_row))
	font_fit(play,20*s,pw);place(play,Rect2(inset+3*(bw+gap),y,pw,bottom_row))
