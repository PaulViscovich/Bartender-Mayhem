class_name RetroBoard
extends Control
## Original pixel artwork drawn as colored tiles, plus scalable cabinet scenery.
signal lane_tapped(lane:int)
var game:RetroRushState
var px:float=1.
var logical:=Vector2(480,220)
var lane_top:float=34.
var lane_height:float=60.
var lane_start:Array[float]=[62.,50.,38.,26.] # left customer entrances
var lane_end:Array[float]=[240.,260.,282.,304.] # right-hand serving stations
var rail_rise:Array[float]=[6.,8.,10.,12.]
const PIXEL_FONT={
	"A":[14, 17, 17, 31, 17, 17, 17],
	"B":[30, 17, 17, 30, 17, 17, 30],
	"C":[15, 16, 16, 16, 16, 16, 15],
	"D":[30, 17, 17, 17, 17, 17, 30],
	"E":[31, 16, 16, 30, 16, 16, 31],
	"F":[31, 16, 16, 30, 16, 16, 16],
	"G":[15, 16, 16, 23, 17, 17, 15],
	"H":[17, 17, 17, 31, 17, 17, 17],
	"I":[31, 4, 4, 4, 4, 4, 31],
	"J":[7, 2, 2, 2, 18, 18, 12],
	"K":[17, 18, 20, 24, 20, 18, 17],
	"L":[16, 16, 16, 16, 16, 16, 31],
	"M":[17, 27, 21, 21, 17, 17, 17],
	"N":[17, 25, 21, 19, 17, 17, 17],
	"O":[14, 17, 17, 17, 17, 17, 14],
	"P":[30, 17, 17, 30, 16, 16, 16],
	"Q":[14, 17, 17, 17, 21, 18, 13],
	"R":[30, 17, 17, 30, 20, 18, 17],
	"S":[15, 16, 16, 14, 1, 1, 30],
	"T":[31, 4, 4, 4, 4, 4, 4],
	"U":[17, 17, 17, 17, 17, 17, 14],
	"V":[17, 17, 17, 17, 17, 10, 4],
	"W":[17, 17, 17, 21, 21, 21, 10],
	"X":[17, 17, 10, 4, 10, 17, 17],
	"Y":[17, 17, 10, 4, 4, 4, 4],
	"Z":[31, 1, 2, 4, 8, 16, 31],
	"0":[14, 19, 21, 21, 25, 17, 14],
	"1":[4, 12, 4, 4, 4, 4, 14],
	"2":[14, 17, 1, 2, 4, 8, 31],
	"3":[30, 1, 1, 14, 1, 1, 30],
	"4":[2, 6, 10, 18, 31, 2, 2],
	"5":[31, 16, 16, 30, 1, 1, 30],
	"6":[14, 16, 16, 30, 17, 17, 14],
	"7":[31, 1, 2, 4, 8, 8, 8],
	"8":[14, 17, 17, 14, 17, 17, 14],
	"9":[14, 17, 17, 15, 1, 1, 14],
	"+":[0, 4, 4, 31, 4, 4, 0],
	"-":[0, 0, 0, 31, 0, 0, 0],
	"—":[0, 0, 0, 31, 0, 0, 0],
	"•":[0, 0, 4, 14, 4, 0, 0],
	"!":[4, 4, 4, 4, 4, 0, 4],
	":":[0, 4, 4, 0, 4, 4, 0],
	"/":[1, 1, 2, 4, 8, 16, 16]
}
const CHARACTER_ATLAS=preload("res://assets/retro_characters.png")
const INK=Color("#fff0c6")
const CYAN=Color("#57dfb7")
const GOLD=Color("#ffbd53")
const BG=Color("#11152a")
const ROOMS=[
	{"name":"COYOTE JUNCTION","wall":Color("#483342"),"bar":Color("#9b5144"),"trim":Color("#ffce83"),"tile":Color("#63454e"),"floor":Color("#302537")},
	{"name":"HALFTIME SOCIAL","wall":Color("#27484a"),"bar":Color("#407e77"),"trim":Color("#aef1a4"),"tile":Color("#38545d"),"floor":Color("#1c3037")},
	{"name":"AMP YARD","wall":Color("#3d2745"),"bar":Color("#77518d"),"trim":Color("#ff83a6"),"tile":Color("#523556"),"floor":Color("#271d32")},
	{"name":"LUNAR DEPOT","wall":Color("#233b5c"),"bar":Color("#465e9e"),"trim":Color("#87dbed"),"tile":Color("#2d4668"),"floor":Color("#19263e")}
]
func _ready():
	mouse_filter=Control.MOUSE_FILTER_STOP
	texture_filter=CanvasItem.TEXTURE_FILTER_NEAREST
func prepare_geometry():
	px=maxf(.1,minf(size.x/320.,size.y/218.))
	logical=size/px
	lane_top=30.
	lane_height=maxf(30.,(logical.y-lane_top-20.)/RetroRushState.LANES)
	# Four banks recede toward the top of the room, with individual
	# oblique counter tops. Keep the normalized simulation unchanged:
	# x=0 is the right-hand tap, x=1 the left-hand entrance.
	var margin:float=maxf(18.,7.*sprite_unit()+7.)
	for lane in range(RetroRushState.LANES):
		var depth:float=float(RetroRushState.LANES-1-lane)
		lane_start[lane]=margin+depth*logical.x*.048
		lane_end[lane]=logical.x-margin-depth*logical.x*.065
		rail_rise[lane]=minf(lane_height*.18,logical.x*(.025+.008*lane))
func _gui_input(event:InputEvent):
	var hit:bool=(event is InputEventMouseButton and event.pressed and event.button_index==MOUSE_BUTTON_LEFT) or (event is InputEventScreenTouch and event.pressed)
	if hit:
		prepare_geometry()
		var lane:int=floori((event.position.y/px-lane_top)/lane_height)
		if lane>=0 and lane<RetroRushState.LANES:
			lane_tapped.emit(lane);accept_event()
func rect(x:float,y:float,w:float,h:float,c:Color):
	draw_rect(Rect2(roundf(x),roundf(y),maxf(1.,roundf(x+w)-roundf(x)),maxf(1.,roundf(y+h)-roundf(y))),c)
func txt(value:String,x:float,y:float,s:int,c:Color):
	var dot:float=maxf(1.,roundf(float(s)/7.))
	for i in range(value.length()):
		var key:String=value[i].to_upper()
		if not PIXEL_FONT.has(key):continue
		var rows:Array=PIXEL_FONT[key]
		for row in range(7):
			for col in range(5):
				if int(rows[row]) & (1<<(4-col)):
					rect(x+i*6.*dot+col*dot,y-(7-row)*dot,dot,dot,c)
func center(value:String,y:float,s:int,c:Color):
	var dot:float=maxf(1.,roundf(float(s)/7.))
	var w:float=value.length()*6.*dot-dot
	txt(value,(logical.x-w)*.5,y,s,c)
func x_at(lane:int,position:float)->float:
	return lerpf(lane_end[lane]-5.,lane_start[lane]+5.,position)
func rail_y(lane:int,position:float=.5)->float:
	return lane_top+lane*lane_height+lane_height*.72+lerpf(-rail_rise[lane]*.5,rail_rise[lane]*.5,position)
func rail_point(lane:int,position:float)->Vector2:
	return Vector2(x_at(lane,position),rail_y(lane,position))
func sprite_unit()->float:
	return clampf(lane_height/28.,1.0,3.25 if logical.y>logical.x else 2.1)
func poly(points:Array[Vector2],color:Color):
	draw_colored_polygon(PackedVector2Array(points),color)
func character(row:int,pose:int,position:Vector2,unit:float,mirror:bool=false):
	var w:float=14.*unit
	var h:float=17.5*unit
	var dest:=Rect2(position.x,position.y,w,h)
	if mirror:dest=Rect2(position.x+w,position.y,-w,h)
	draw_texture_rect_region(CHARACTER_ATLAS,dest,Rect2(pose*32,row*40,32,40))
func patron(g:Dictionary,leaving:bool=false):
	var unit:float=sprite_unit()*(.88+.06*g.lane)
	var pos:Vector2=rail_point(g.lane,clampf(g.x,-.025,1.045))
	var x:float=pos.x-7.*unit
	var phase:String=str(g.get("phase","walk"))
	var y:float=pos.y-17.5*unit-3.+(sin(game.clock*10.+float(g.id))*.8 if phase=="walk" else 0.)
	var pose:int=2 if phase=="drink" else (3 if phase=="push" else posmod(int(game.clock*8.+g.id),2))
	character(game.room_index()*4+g.kind,pose,Vector2(x,y),unit,leaving or phase=="push")
	if phase=="drink":
		var width:float=12.*unit
		rect(pos.x-width*.5,y-3.,width,2.,Color("#302435"))
		rect(pos.x-width*.5,y-3.,width*clampf(float(g.drink_left)/1.2,0.,1.),2.,GOLD)
func bartender(lane:int):
	var unit:float=sprite_unit()*(.88+.06*lane)
	var pos:Vector2=rail_point(lane,game.player_pos)
	var x:float=minf(logical.x-14.*unit-3.,pos.x-7.*unit if game.player_pos>.05 else pos.x-2.*unit)
	var y:float=pos.y-17.5*unit-3.
	var pose:int=3 if game.pouring else (posmod(int(game.clock*11.),2) if game.walk_dir!=0 else 0)
	character(16,pose,Vector2(x,y),unit,game.walk_dir<0)
	if game.pouring:
		var tap:Vector2=rail_point(lane,.055)
		rect(tap.x-6.,tap.y-14.,12.,4.,Color("#1d293a"))
		if game.fill>0.:rect(tap.x-5.,tap.y-13.,10.*game.fill,2.,CYAN if game.fill>=.999 else GOLD)
func glass(lane:int,pos:float,empty:bool,tip:bool=false):
	var point:Vector2=rail_point(lane,clampf(pos,-.025,1.045))
	var x:float=point.x-3.
	var y:float=point.y-8.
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
	for i in [0,4]:
		var x:float=10.+float(i)*(logical.x-20.)/4.
		rect(x-5,2,10,2,room.trim.darkened(.38))
		rect(x-3,4,6,3,room.trim)
		rect(x-1,7,2,2,INK)
	center(room.name,21,13,room.trim)
	rect(0,26,logical.x,2,room.trim)
	# Original downstage trapezoid, side walls and oblique wood/metal counters.
	var back_y:float=lane_top
	var front_y:float=logical.y-15.
	poly([Vector2(lane_start[0]-12.,back_y),Vector2(lane_end[0]+12.,back_y),Vector2(logical.x,front_y),Vector2(0.,front_y)],room.floor)
	poly([Vector2(0.,back_y),Vector2(lane_start[0]-12.,back_y),Vector2(0.,front_y)],room.wall.darkened(.26))
	poly([Vector2(lane_end[0]+12.,back_y),Vector2(logical.x,back_y),Vector2(logical.x,front_y)],room.wall)
	for lane in range(RetroRushState.LANES):
		var top:float=lane_top+lane_height*lane
		var start:float=lane_start[lane]
		var end:float=lane_end[lane]
		var left:=Vector2(start,rail_y(lane,1.))
		var right:=Vector2(end,rail_y(lane,0.))
		var depth:float=5.+lane*1.15
		var face:float=5.+lane*1.15
		var active:bool=lane==game.selected
		var imminent:bool=false
		for cup in game.returns:
			if cup.lane==lane and cup.x<.28:imminent=true
		# Pixel cabinet masonry, tiled floor seams, recessed entrance and
		# hand-drawn trim: the same oblique rail geometry across all themes.
		var floor_left:Vector2=left+Vector2(-9.,face+6.)
		var floor_right:Vector2=right+Vector2(9.,face+6.)
		draw_line(floor_left,floor_right,room.tile.darkened(.18),1.,false)
		for j in range(12):
			var t:float=float(j)/11.
			var fp:Vector2=floor_left.lerp(floor_right,t)
			draw_line(fp,fp+Vector2(-4.+8.*t,5.),room.tile.darkened(.18),1.,false)
		# Original entrance arch: a short pocket rather than a replica door.
		var entrance_y:float=left.y-14.
		rect(start-10.,entrance_y,12.,14.,room.wall.darkened(.48))
		rect(start-11.,entrance_y-2.,14.,2.,room.trim.darkened(.25))
		rect(start-11.,entrance_y,2.,14.,room.trim.darkened(.41))
		rect(start+1.,entrance_y,2.,14.,room.trim.darkened(.25))
		rect(start-8.,entrance_y+2.,8.,1.,room.trim.darkened(.5))
		for j in range(4):
			var t:float=float(j+.5)/4.
			var x:float=lerpf(start+10.,end-10.,t)
			var y:float=top+5.
			var w:float=minf(25.,(end-start)*.16)
			var h:float=minf(15.,lane_height*.24)
			match game.room_index():
				0:
					rect(x-w*.5,y,w,h,room.wall.darkened(.24))
					for k in range(3):
						rect(x-w*.37+k*w*.24,y+2,w*.13,h-4,room.bar.darkened(.3))
				1:
					rect(x-w*.5,y,w,h,Color("#152a34"))
					rect(x-w*.35,y+2,w*.7,2,room.trim)
					rect(x-w*.22,y+h-4,w*.44,2,room.trim.darkened(.3))
				2:
					rect(x-w*.35,y,w*.7,h,Color("#1f1d2e"))
					draw_circle(Vector2(x,y+h*.5),maxf(2.,h*.28),room.bar)
					rect(x-1.,y+h*.5-1.,2.,2.,room.trim)
				3:
					rect(x-w*.5,y,w,h,Color("#152234"))
					rect(x-w*.42,y+2,w*.84,1,room.trim)
					for k in range(3):
						rect(x-w*.3+k*w*.28,y+h*.55,2.,2.,room.trim)
		# Bar top, beveled front and side face. Every drink and actor uses
		# exactly the same continuous rail projection, including collision visuals.
		var back:=Vector2(5.,-depth)
		var down:=Vector2(0.,face)
		poly([left+Vector2(-3.,2.),right+Vector2(5.,2.),right+down+Vector2(6.,3.),left+down+Vector2(-3.,3.)],Color("#100e1c"))
		poly([left,right,right+back,left+back],room.bar.lightened(.17))
		poly([left,right,right+down,left+down],room.bar.darkened(.22))
		poly([right,right+back,right+back+down,right+down],room.bar.darkened(.40))
		draw_line(left+back*.68,right+back*.68,room.bar.lightened(.36),1.,false)
		draw_line(left+Vector2(0.,1.),right+Vector2(0.,1.),room.trim.darkened(.21),2.,false)
		draw_line(left,right,room.trim.lightened(.12),1.,false)
		draw_line(left+down,right+down,room.bar.darkened(.55),1.,false)
		for j in range(10):
			var pt:Vector2=left.lerp(right,(j+.5)/10.)
			draw_line(pt+Vector2(0.,3.),pt+Vector2(0.,face-1.),room.bar.lightened(.05),2.,false)
			draw_line(pt+Vector2(2.,3.),pt+Vector2(2.,face-1.),room.bar.darkened(.4),1.,false)
			rect(pt.x-1.,pt.y+2.,2.,1.,room.trim.darkened(.30))
		# Right-hand tap, approach marker and high-contrast catch window.
		var catch_pos:Vector2=rail_point(lane,.075)
		rect(right.x-2.,right.y-15.,4.,12.,room.trim.darkened(.25))
		rect(right.x-7.,right.y-15.,8.,3.,room.trim)
		rect(right.x-7.,right.y-12.,2.,4.,room.trim)
		var marker:Color=CYAN if active else room.trim.darkened(.55)
		if imminent:marker=CYAN if active else (GOLD if int(game.clock*7.)%2==0 else room.trim.darkened(.5))
		draw_line(catch_pos+Vector2(-6.,-2.),catch_pos+Vector2(6.,-2.),marker,3.,false)
		draw_line(right+Vector2(7.,-4.),right+Vector2(7.,face+2.),marker,3.,false)
		txt(str(lane+1),4,top+12,7,marker)
		if active:
			rect(logical.x-4,top+2,3,lane_height-4,CYAN)
			rect(logical.x-11,top+2,9,2,CYAN)
			rect(logical.x-11,top+lane_height-4,9,2,CYAN)
	rect(0,logical.y-15,logical.x,15,Color("#16182b"))
	rect(0,logical.y-15,logical.x,1,room.trim.darkened(.4))
func _draw():
	if game==null:return
	prepare_geometry()
	draw_set_transform(Vector2.ZERO,0.,Vector2(px,px))
	var room:Dictionary=ROOMS[game.room_index()]
	scenery(room)
	for g in game.departing:patron(g,true)
	for g in game.guests:patron(g)
	for cup in game.cups:glass(cup.lane,cup.x,false)
	for cup in game.returns:glass(cup.lane,cup.x,true,cup.tip)
	for tip in game.tips:
		var pt:Vector2=rail_point(tip.lane,tip.x)
		rect(pt.x-3.,pt.y-5.,6.,4.,Color("#a2622c"))
		rect(pt.x-2.,pt.y-6.,4.,4.,GOLD)
		rect(pt.x-1.,pt.y-5.,2.,2.,INK)
	bartender(game.selected)
	var message:String=game.message if game.message_time>0 else ("TIP EXPRESS  •  CATCH ONLY" if game.state=="bonus" else ("HOLD SERVE  •  RELEASE WHEN FULL" if game.fill_required else "TAP SERVE  •  CATCH EMPTY GLASSES"))
	center(message,logical.y-4.,7,GOLD if game.message_time>0 else INK)
	if game.state=="between":
		rect(logical.x*.15,logical.y*.38,logical.x*.70,34,Color("#101621"))
		rect(logical.x*.15,logical.y*.38,logical.x*.70,2,CYAN)
		center("STAGE COMPLETE",logical.y*.38+22.,14,CYAN)
