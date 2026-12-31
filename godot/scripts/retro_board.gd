class_name RetroBoard
extends Control
## Original pixel artwork drawn as colored tiles, plus scalable cabinet scenery.
signal lane_tapped(lane:int)
var game:RetroRushState
var px:float=1.
var logical:=Vector2(480,220)
var lane_top:float=34.
var lane_height:float=60.
var lane_start:Array[float]=[34.,46.,34.]
var lane_end:float=450.
var font_face:Font
const INK=Color("#fff0c6")
const CYAN=Color("#57dfb7")
const GOLD=Color("#ffbd53")
const BG=Color("#11152a")
const GUEST=[
	"....hhhhhh....",
	"...hhhhhhhh...",
	"...hssssshh...",
	"...sssssesh...",
	"...sssssshs...",
	"....ssssss....",
	"...cccccccc...",
	"..cccccctccc..",
	"..cccccctccc..",
	".scccccccccs..",
	".scccccccccs..",
	"..ccccccccc...",
	"...ppppppp....",
	"...ppp.ppp....",
	"...ppp.ppp....",
	"...ppp.ppp....",
	"..kkkk.kkkk..."
]
const SERVER=[
	"....hhhhhh....",
	"...hhhhhhhh...",
	"...hssssssh...",
	"...shsssse....",
	"...sssssss....",
	"....sssss.....",
	"...wwwwwww....",
	"..wwwwawww....",
	"..wwwbaaawws..",
	".swwwaaaawss..",
	".swwaaaaaw....",
	"..wwaaaaaw....",
	"...ppppppp....",
	"...ppp.ppp....",
	"...ppp.ppp....",
	"...ppp.ppp....",
	"..kkkk.kkkk..."
]
const HAIR=[Color("#422d2a"),Color("#191c27"),Color("#dfad55"),Color("#873a50")]
const SKIN=[Color("#e4a978"),Color("#a46c4c"),Color("#efc6a2"),Color("#c58d5e")]
const SHIRT=[Color("#ef625e"),Color("#65bcdf"),Color("#ddb755"),Color("#8bc282")]
const ROOMS=[
	{"name":"MIDNIGHT STATION","wall":Color("#322640"),"bar":Color("#99494a"),"trim":Color("#ffb866"),"tile":Color("#35283f")},
	{"name":"ROOFTOP RELAY","wall":Color("#21374e"),"bar":Color("#376e78"),"trim":Color("#80e8ba"),"tile":Color("#202f44")},
	{"name":"LUNAR DEPOT","wall":Color("#353257"),"bar":Color("#6c559b"),"trim":Color("#ff8fbc"),"tile":Color("#28263e")}
]
func _ready():
	mouse_filter=Control.MOUSE_FILTER_STOP
	font_face=ThemeDB.fallback_font
func prepare_geometry():
	px=maxf(.1,minf(size.x/320.,size.y/184.))
	logical=size/px
	lane_top=30.
	lane_height=maxf(36.,(logical.y-lane_top-17.)/3.)
	lane_start=[32.,42.,32.]
	lane_end=logical.x-22.
func _gui_input(event:InputEvent):
	var hit:bool=(event is InputEventMouseButton and event.pressed and event.button_index==MOUSE_BUTTON_LEFT) or (event is InputEventScreenTouch and event.pressed)
	if hit:
		prepare_geometry()
		var lane:int=floori((event.position.y/px-lane_top)/lane_height)
		if lane>=0 and lane<3:
			lane_tapped.emit(lane);accept_event()
func rect(x:float,y:float,w:float,h:float,c:Color):
	draw_rect(Rect2(roundf(x),roundf(y),maxf(1.,roundf(x+w)-roundf(x)),maxf(1.,roundf(y+h)-roundf(y))),c)
func txt(value:String,x:float,y:float,s:int,c:Color):
	draw_string(font_face,Vector2(roundf(x),roundf(y)),value,HORIZONTAL_ALIGNMENT_LEFT,-1,s,c)
func center(value:String,y:float,s:int,c:Color):
	var w:float=font_face.get_string_size(value,HORIZONTAL_ALIGNMENT_LEFT,-1,s).x
	txt(value,(logical.x-w)*.5,y,s,c)
func sprite(pattern:Array,x:float,y:float,unit:float,palette:Dictionary):
	for row in range(pattern.size()):
		var line:String=pattern[row]
		for col in range(line.length()):
			var k:String=line[col]
			if palette.has(k):
				rect(x+col*unit,y+row*unit,unit,unit,palette[k])
func x_at(lane:int,position:float)->float:
	return lerpf(lane_start[lane]+4.,lane_end-6.,position)
func rail_y(lane:int)->float:
	return lane_top+float(lane)*lane_height+lane_height*.70
func sprite_unit()->float:
	return clampf(lane_height/28.,1.0,2.1)
func patron(g:Dictionary,leaving:bool=false):
	var unit:float=sprite_unit()
	var x:float=x_at(g.lane,g.x)-7.*unit
	var y:float=rail_y(g.lane)-16.*unit-3.+sin(game.clock*9.+float(g.id))*1.2
	var kind:int=g.kind
	var palette={"h":HAIR[kind],"s":SKIN[kind],"e":Color("#322633"),"c":SHIRT[kind],"t":SHIRT[kind].lightened(.32),"p":Color("#283341"),"k":Color("#101924")}
	if leaving:
		palette["c"]=SHIRT[kind].darkened(.26)
		rect(x+4.,y-4.,8.,2.,GOLD)
	sprite(GUEST,x,y,unit,palette)
func bartender(lane:int):
	var unit:float=sprite_unit()
	var x:float=lane_start[lane]-21.
	var y:float=rail_y(lane)-16.*unit-3.
	var palette={"h":Color("#693d36"),"s":Color("#e5a87e"),"e":Color("#17202b"),"w":Color("#fff2d1"),"a":Color("#1e8787"),"b":Color("#1a3b52"),"p":Color("#2d3546"),"k":Color("#141829")}
	sprite(SERVER,x,y,unit,palette)
func glass(lane:int,pos:float,empty:bool,tip:bool=false):
	var x:float=x_at(lane,pos)-3.
	var y:float=rail_y(lane)-8.
	rect(x-1,y,7,9,Color("#142333"))
	rect(x,y,5,7,Color("#9fe6df") if empty else Color("#f5b550"))
	rect(x+1,y+1,3,5,BG if empty else Color("#e5863d"))
	rect(x+5,y+1,2,4,Color("#defde7"))
	rect(x-1,y-1,8,2,Color("#e8f7df"))
	if tip:
		rect(x+1,y-5,3,3,GOLD);rect(x+2,y-6,1,5,GOLD)
func scenery(room:Dictionary):
	rect(0,0,logical.x,logical.y,BG)
	rect(1,1,logical.x-2,25,room.wall)
	for i in range(5):
		var x:float=10.+float(i)*(logical.x-20.)/4.
		rect(x-5,2,10,2,room.trim.darkened(.38))
		rect(x-3,4,6,3,room.trim)
		rect(x-1,7,2,2,INK)
	center(room.name,18,11,room.trim)
	rect(0,26,logical.x,2,room.trim)
	for lane in range(3):
		var top:float=lane_top+lane_height*lane
		var y:float=rail_y(lane)
		var start:float=lane_start[lane]
		var end:float=lane_end
		var active:bool=lane==game.selected
		var imminent:bool=false
		for cup in game.returns:
			if cup.lane==lane and cup.x<.28:imminent=true
		# The staggered cantilever counters, terminal lights and checker trim
		# form a distinct late-night transit-bar arcade cabinet.
		rect(0,top,logical.x,lane_height-2,room.wall.darkened(.13))
		for col in range(int(logical.x/14.)+1):
			rect(col*14.,top+1,13,2,room.tile)
			if col%2==0:rect(col*14.,y+14,13,2,room.tile.lightened(.1))
		rect(start-3,y-2,end-start+6,18,Color("#100c18"))
		rect(start,y,end-start,13,room.bar)
		rect(start,y,end-start,3,room.trim)
		rect(start+1,y+11,end-start-2,2,room.bar.darkened(.4))
		for j in range(9):
			var tx:float=start+float(j)*(end-start)/9.
			rect(tx+1,y+5,2,4,room.bar.lightened(.16))
		rect(start-4,y-5,5,21,CYAN if active else room.trim.darkened(.5))
		rect(start+2,y-11,18,9,Color("#2d564d") if active else Color("#25283b"))
		rect(start+3,y-10,16,1,CYAN if active else room.trim.darkened(.4))
		if imminent:
			var warning:Color=CYAN if active else (GOLD if int(game.clock*7.)%2==0 else room.trim.darkened(.4))
			rect(start+2,y-12,18,2,warning)
			rect(start+2,y-2,18,2,warning)
		txt(str(lane+1),4,top+11,10,CYAN if active else room.trim)
		for k in range(3):
			rect(end-7+k*3,y-14,2,5,room.trim.lightened(.18))
		if active:
			rect(1,top+1,2,lane_height-4,CYAN)
			rect(1,top+1,8,2,CYAN);rect(1,top+lane_height-5,8,2,CYAN)
	# Message rail, not a separate web-style text overlay.
	rect(0,logical.y-15,logical.x,15,Color("#16182b"))
	rect(0,logical.y-15,logical.x,1,room.trim.darkened(.4))
func _draw():
	if game==null:return
	prepare_geometry()
	draw_set_transform(Vector2.ZERO,0.,Vector2(px,px))
	var room:Dictionary=ROOMS[(game.wave-1)%ROOMS.size()]
	scenery(room)
	for g in game.departing:patron(g,true)
	for g in game.guests:patron(g)
	for cup in game.cups:glass(cup.lane,cup.x,false)
	for cup in game.returns:glass(cup.lane,cup.x,true,cup.tip)
	bartender(game.selected)
	var message:String=game.message if game.message_time>0 else "SLIDE DRINKS  •  CATCH EMPTIES"
	center(message,logical.y-4.,9,GOLD if game.message_time>0 else INK)
	if game.state=="between":
		rect(logical.x*.15,logical.y*.38,logical.x*.70,34,Color("#101621"))
		rect(logical.x*.15,logical.y*.38,logical.x*.70,2,CYAN)
		center("WAVE COMPLETE",logical.y*.38+22.,14,CYAN)
