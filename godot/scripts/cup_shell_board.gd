class_name CupShellBoard
extends Control
## Separate bonus table. Original illustrated bartender and unbranded red cups.
signal cup_chosen(slot:int)
var game:CupShellState
var retro_look:bool=false
var backdrop:Texture2D
var backdrop_venue:int=-1
var last_phase:int=-1
const INK:=Color("#fff3da")
const GOLD:=Color("#ffca63")
const DARK:=Color("#111720")
const SKIN:=Color("#d89766")
const SKIN_LIGHT:=Color("#f6ba87")
const CUP_RED:=Color("#df3037")
const CUP_DARK:=Color("#861c2a")
const CUP_RIM:=Color("#f9e6df")
const TABLE_WIDTH_RATIO:=.93
const TABLE_MAX_ASPECT:=2.65
const CUP_WIDTH_RATIO:=.68
const CUP_HEIGHT_RATIO:=1.22
const CUP_HEIGHT_LIMIT:=.25
const SLOT_BASE_Y:=.70
const ARC_HEIGHT_RATIO:=.50
const LIFT_HEIGHT_RATIO:=.50
const LIFT_TRANSITION_SECONDS:=.22
func _ready():
	mouse_filter=Control.MOUSE_FILTER_STOP
	clip_contents=true
	resized.connect(queue_redraw)
	hide()
func configure(venue:int,is_retro:bool):
	retro_look=is_retro
	if not retro_look and backdrop_venue!=venue:
		backdrop=load("res://assets/realistic/venue_%d.webp"%venue)
		backdrop_venue=venue
	last_phase=-1
	queue_redraw()
func refresh_frame():
	if last_phase!=game.phase or game.phase in [CupShellState.Phase.REVEAL,CupShellState.Phase.SHUFFLE,CupShellState.Phase.RESULT]:
		last_phase=game.phase
		queue_redraw()
func spacing()->float:return minf(size.x*TABLE_WIDTH_RATIO,size.y*TABLE_MAX_ASPECT)/CupShellState.CUP_COUNT
func cup_size()->Vector2:
	var w:float=spacing()*CUP_WIDTH_RATIO
	return Vector2(w,minf(w*CUP_HEIGHT_RATIO,size.y*CUP_HEIGHT_LIMIT))
func slot_home(slot:float)->Vector2:
	return Vector2(size.x*.5+(slot-(CupShellState.CUP_COUNT-1)*.5)*spacing(),size.y*SLOT_BASE_Y)
func cup_center(slot:int)->Vector2:
	var p:Vector2=game.position_for_slot(slot)
	return slot_home(p.x)+Vector2(0,p.y*cup_size().y*ARC_HEIGHT_RATIO)
func slot_hit(slot:int)->Rect2:
	var c:Vector2=slot_home(slot)
	var h:float=cup_size().y
	return Rect2(c-Vector2(spacing()*.5,h*1.45),Vector2(spacing(),h*1.95))
func _gui_input(event:InputEvent):
	if game==null or game.phase!=CupShellState.Phase.PICK:return
	var pressed:bool=(event is InputEventScreenTouch and event.pressed) or (event is InputEventMouseButton and event.pressed and event.button_index==MOUSE_BUTTON_LEFT and event.device!=InputEvent.DEVICE_ID_EMULATION)
	if not pressed:return
	for i in range(CupShellState.CUP_COUNT):
		if slot_hit(i).has_point(event.position):
			cup_chosen.emit(i);accept_event();return
func ellipse(center:Vector2,radii:Vector2,color:Color):
	var points:=PackedVector2Array()
	for i in range(24):
		var a:float=TAU*i/24.
		points.append(center+Vector2(cos(a)*radii.x,sin(a)*radii.y))
	draw_colored_polygon(points,color)
func quad(a:Vector2,b:Vector2,c:Vector2,d:Vector2,color:Color):
	draw_colored_polygon(PackedVector2Array([a,b,c,d]),color)
func center_text(value:String,y:float,n:float,color:Color=INK):
	var f:Font=get_theme_default_font()
	var fs:int=maxi(12,roundi(n))
	while fs>12 and f.get_string_size(value,HORIZONTAL_ALIGNMENT_LEFT,-1,fs).x>size.x*.94:fs-=1
	draw_string(f,Vector2(0,y),value,HORIZONTAL_ALIGNMENT_CENTER,size.x,fs,color)
func draw_bartender():
	var h:float=minf(size.y*.105,size.x*.080)
	var head:=Vector2(size.x*.5,size.y*.27)
	var shoulder_y:float=head.y+h*1.42
	var waist_y:float=size.y*.56
	var left_shoulder:=Vector2(head.x-h*2.05,shoulder_y)
	var right_shoulder:=Vector2(head.x+h*2.05,shoulder_y)
	quad(left_shoulder,right_shoulder,Vector2(head.x+h*1.32,waist_y),Vector2(head.x-h*1.32,waist_y),Color("#e9e2d6"))
	quad(Vector2(head.x-h*.56,shoulder_y-h*.12),Vector2(head.x+h*.56,shoulder_y-h*.12),Vector2(head.x+h*1.20,waist_y),Vector2(head.x-h*1.20,waist_y),Color("#24313b"))
	quad(Vector2(head.x-h*.48,shoulder_y),Vector2(head.x+h*.48,shoulder_y),Vector2(head.x,shoulder_y+h*.65),Vector2(head.x-h*.10,shoulder_y+h*.43),Color("#fff3e5"))
	draw_circle(Vector2(head.x,shoulder_y+h*.34),h*.13,Color("#9f2834"))
	ellipse(head+Vector2(-h*.74,0),Vector2(h*.20,h*.29),SKIN)
	ellipse(head+Vector2(h*.74,0),Vector2(h*.20,h*.29),SKIN)
	ellipse(head,Vector2(h*.78,h),SKIN_LIGHT)
	ellipse(head+Vector2(0,-h*.72),Vector2(h*.84,h*.36),Color("#31282b"))
	draw_arc(head+Vector2(0,h*.18),h*.29,.12,PI-.12,14,Color("#783f32"),maxf(2,h*.065),not retro_look)
	for sign_value in [-1.,1.]:
		draw_circle(head+Vector2(sign_value*h*.28,-h*.10),h*.078,DARK)
		draw_line(head+Vector2(sign_value*h*.43,-h*.27),head+Vector2(sign_value*h*.17,-h*.29),Color("#4c342a"),maxf(2,h*.07),not retro_look)
	# Both hands follow the two moving cups visibly during each exchange.
	var arms:Array[Vector2]=[slot_home(1.),slot_home(3.)]
	if game.phase==CupShellState.Phase.SHUFFLE:arms=[cup_center(game.swap_a),cup_center(game.swap_b)]
	for i in range(2):
		var shoulder:Vector2=left_shoulder if i==0 else right_shoulder
		var hand:Vector2=arms[i]-Vector2(0,cup_size().y*.90)
		var elbow:Vector2=Vector2(lerpf(shoulder.x,hand.x,.56),lerpf(shoulder.y,hand.y,.56)-h*.20)
		var sleeve:float=h*.55
		draw_line(shoulder,elbow,Color("#f1e7d6"),sleeve,not retro_look)
		draw_circle(elbow,sleeve*.5,Color("#e4d8c9"))
		draw_line(elbow,hand,SKIN,maxf(4,h*.43),not retro_look)
		ellipse(hand,Vector2(h*.23,h*.18),SKIN_LIGHT)
func draw_cup(slot:int):
	var home:Vector2=cup_center(slot)
	var d:Vector2=cup_size()
	var reveal:bool=game.phase==CupShellState.Phase.REVEAL and slot==game.target_slot()
	var result:bool=game.phase==CupShellState.Phase.RESULT and (slot==game.target_slot() or slot==game.selected_slot)
	ellipse(home+Vector2(0,d.y*.055),Vector2(d.x*.61,d.y*.12),Color(0.,0.,0.,.28))
	if reveal or result:
		var lift:float=smoothstep(0.,1.,clampf(game.elapsed/LIFT_TRANSITION_SECONDS,0.,1.))
		if reveal:lift=minf(lift,smoothstep(0.,1.,clampf((CupShellState.REVEAL_SECONDS-game.elapsed)/LIFT_TRANSITION_SECONDS,0.,1.)))
		if slot==game.target_slot() and lift>.30:
			ellipse(home,Vector2(d.x*.26,d.y*.10),Color("#89521c"))
			ellipse(home-Vector2(0,d.y*.025),Vector2(d.x*.23,d.y*.085),GOLD)
			draw_line(home+Vector2(-d.x*.10,-d.y*.027),home+Vector2(d.x*.10,-d.y*.027),Color("#fff3ae"),maxf(1.,d.y*.035),not retro_look)
		home-=Vector2(0,d.y*LIFT_HEIGHT_RATIO*lift)
	var top:Vector2=home-Vector2(0,d.y)
	var half:float=d.x*.5
	var narrow:float=half*.69
	quad(top+Vector2(-narrow,0),top+Vector2(narrow,0),home+Vector2(half,0),home-Vector2(half,0),CUP_DARK)
	quad(top+Vector2(-narrow*.91,0),top+Vector2(narrow*.77,0),home+Vector2(half*.79,0),home-Vector2(half*.91,0),CUP_RED)
	quad(top+Vector2(-narrow*.62,d.y*.08),top+Vector2(-narrow*.30,d.y*.08),home+Vector2(-half*.28,-d.y*.10),home+Vector2(-half*.57,-d.y*.10),Color("#f25c5b"))
	for band in [.56,.69,.82]:
		var width:float=lerpf(narrow,half,band)
		draw_line(Vector2(top.x-width*.86,top.y+d.y*band),Vector2(top.x+width*.74,top.y+d.y*band),Color("#ae222e"),maxf(1.,d.y*.027),not retro_look)
	ellipse(top,Vector2(narrow,d.y*.075),Color("#f77973"))
	ellipse(top,Vector2(narrow*.78,d.y*.052),Color("#c52e39"))
	ellipse(home,Vector2(half,d.y*.068),CUP_RIM)
	ellipse(home-Vector2(0,d.y*.017),Vector2(half*.88,d.y*.036),CUP_DARK)
func _draw():
	if not is_instance_valid(game) or size.x<=1. or size.y<=1.:return
	draw_rect(Rect2(Vector2.ZERO,size),Color("#15222f"))
	if not retro_look and backdrop!=null:
		draw_texture_rect(backdrop,Rect2(Vector2.ZERO,size),false,Color(.58,.58,.58))
	else:
		for i in range(3):
			var y:float=size.y*(.13+.11*i)
			draw_rect(Rect2(0,y,size.x,size.y*.014),Color("#4b637c"))
			for bottle in range(12):
				var x:float=size.x*(bottle+.5)/12.
				draw_rect(Rect2(x-size.x*.015,y-size.y*.058,size.x*.030,size.y*.058),Color("#344e68"))
	draw_rect(Rect2(Vector2.ZERO,size),Color(0.04,0.06,0.10,.42))
	var table_top:float=size.y*.51
	var table_base:float=size.y*.80
	draw_bartender()
	draw_rect(Rect2(0,table_top,size.x,table_base-table_top),Color("#614126"))
	draw_rect(Rect2(0,table_top,size.x,size.y*.018),Color("#be8a53"))
	draw_rect(Rect2(0,table_base,size.x,size.y-table_base),Color("#2b1d19"))
	draw_rect(Rect2(0,table_base,size.x,size.y*.017),Color("#a86b3c"))
	if game.phase==CupShellState.Phase.SHUFFLE:
		for slot in [game.swap_a,game.swap_b]:
			var hand:Vector2=cup_center(slot)-Vector2(0,cup_size().y*.91)
			ellipse(hand,Vector2(cup_size().x*.18,cup_size().y*.08),SKIN_LIGHT)
	var order:Array[int]=[]
	order.assign(range(CupShellState.CUP_COUNT))
	order.sort_custom(func(a,b):return cup_center(a).y<cup_center(b).y)
	for slot in order:draw_cup(slot)
	if game.phase==CupShellState.Phase.PICK or game.phase==CupShellState.Phase.RESULT:
		for slot in range(CupShellState.CUP_COUNT):
			var home:Vector2=slot_home(slot)
			var selected:bool=game.phase==CupShellState.Phase.RESULT and slot==game.target_slot()
			draw_circle(home+Vector2(0,size.y*.073),minf(spacing()*.18,size.y*.035),GOLD if selected else Color("#364657"))
			var f:Font=get_theme_default_font()
			var fs:int=maxi(11,roundi(minf(spacing()*.25,size.y*.044)))
			draw_string(f,Vector2(home.x-spacing()*.5,home.y+size.y*.073+fs*.35),str(slot+1),HORIZONTAL_ALIGNMENT_CENTER,spacing(),fs,DARK if selected else INK)
	var caption_size:float=clampf(minf(size.x,size.y)*.056,14.,34.)
	draw_rect(Rect2(0,0,size.x,size.y*.12),Color("#111e2a"))
	center_text(game.caption(),size.y*.08,caption_size,GOLD)
	center_text("FIND THE HIDDEN GOLD TOKEN • NO LIFE LOST",size.y*.91,caption_size*.72,INK)
