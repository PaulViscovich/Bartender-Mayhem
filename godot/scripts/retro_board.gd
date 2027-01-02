class_name RetroBoard
extends Control
## Original pixel artwork drawn as colored tiles, plus scalable cabinet scenery.
signal lane_tapped(lane:int)
var game:RetroRushState
# Shared phone composition: the center of each playable rail is in
# the same normalized screen row in both arcade and 3D. Portrait
# allocates horizontal width to the serving lanes, not side scenery.
const PHONE_FIRST_CENTER:float=.225
const PHONE_LANE_STEP:float=.205
const PHONE_RAIL_FRACTION:float=.75
# Landscape keeps the same compact physical playfield at wider aspect
# ratios. Extra horizontal pixels belong to room dressing, not travel.
const WIDE_RAIL_HEIGHT_RATIO:float=1.40
const WIDE_RAIL_MAX_FRACTION:float=.76
const WIDE_TAPER_PER_ROW:float=.027
var portrait_layout:bool=false
var px:float=1.
var logical:=Vector2(480,220)
var lane_top:float=34.
var lane_height:float=60.
var lane_start:Array[float]=[62.,50.,38.,26.] # left customer entrances
var lane_end:Array[float]=[240.,260.,282.,304.] # right-hand serving stations
var rail_rise:Array[float]=[6.,8.,10.,12.]
const GLYPH_WIDTH:=5
const GLYPH_HEIGHT:=7
const GLYPH_ADVANCE:=6
const BOARD_REFERENCE_SIZE:=Vector2(320.,218.)
const BOARD_MIN_SCALE:=.1
const MARQUEE_CLEARANCE:=32.0
const MESSAGE_STRIP_HEIGHT:=15.0
const LANE_BOTTOM_MARGIN:=19.0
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
static var glyph_atlas:ImageTexture
static var glyph_regions:Dictionary={}
var scenery_layer:Node2D
var canvas_target:CanvasItem
var geometry_size:=Vector2.ZERO
var geometry_portrait:bool=false
var scenery_room:int=-1
const CHARACTER_ATLAS=preload("res://assets/retro_characters.png")
const INK=Color("#fff0c6")
const CYAN=Color("#57dfb7")
const GOLD=Color("#ffbd53")
const BG=Color("#11152a")
const ROOMS=[
	{"name":"COYOTE JUNCTION","wall":Color("#743647"),"bar":Color("#b65c26"),"trim":Color("#ffd06a"),"tile":Color("#3c7475"),"floor":Color("#285457"),"detail":Color("#f68a59")},
	{"name":"HALFTIME SOCIAL","wall":Color("#193956"),"bar":Color("#267da2"),"trim":Color("#ffdb78"),"tile":Color("#426884"),"floor":Color("#274660"),"detail":Color("#7ef7b4")},
	{"name":"AMP YARD","wall":Color("#4e2466"),"bar":Color("#a63677"),"trim":Color("#ffc85d"),"tile":Color("#563a79"),"floor":Color("#30254c"),"detail":Color("#e675e1")},
	{"name":"LUNAR DEPOT","wall":Color("#172b61"),"bar":Color("#416bb6"),"trim":Color("#8aedeb"),"tile":Color("#354d80"),"floor":Color("#1c3257"),"detail":Color("#ddadff")}
]
func _ready():
	mouse_filter=Control.MOUSE_FILTER_STOP
	texture_filter=CanvasItem.TEXTURE_FILTER_NEAREST
	ensure_glyph_atlas()
	scenery_layer=Node2D.new();scenery_layer.name="StaticScenery";scenery_layer.show_behind_parent=true
	scenery_layer.draw.connect(draw_static_scenery)
	add_child(scenery_layer)
	resized.connect(request_frame)

static func ensure_glyph_atlas():
	if is_instance_valid(glyph_atlas):return
	var image:=Image.create_empty(PIXEL_FONT.size()*GLYPH_WIDTH,GLYPH_HEIGHT,false,Image.FORMAT_RGBA8)
	image.fill(Color(1.,1.,1.,0.))
	var index:int=0
	for key in PIXEL_FONT:
		var offset:int=index*GLYPH_WIDTH
		glyph_regions[key]=Rect2(offset,0,GLYPH_WIDTH,GLYPH_HEIGHT)
		for y in range(GLYPH_HEIGHT):
			for x in range(GLYPH_WIDTH):
				if int(PIXEL_FONT[key][y]) & (1<<(GLYPH_WIDTH-1-x)):image.set_pixel(offset+x,y,Color.WHITE)
		index+=1
	glyph_atlas=ImageTexture.create_from_image(image)

func request_frame():
	prepare_geometry()
	if game!=null and is_instance_valid(scenery_layer) and scenery_room!=game.room_index():
		scenery_room=game.room_index();scenery_layer.queue_redraw()
	queue_redraw()

func prepare_geometry():
	if size==geometry_size and portrait_layout==geometry_portrait:return
	geometry_size=size;geometry_portrait=portrait_layout
	if is_instance_valid(scenery_layer):scenery_layer.queue_redraw()
	px=maxf(BOARD_MIN_SCALE,minf(size.x/BOARD_REFERENCE_SIZE.x,size.y/BOARD_REFERENCE_SIZE.y))
	logical=size/px
	lane_top=MARQUEE_CLEARANCE
	lane_height=maxf(30.,(logical.y-lane_top-LANE_BOTTOM_MARGIN)/RetroRushState.LANES)
	if portrait_layout:
		lane_height=logical.y*PHONE_LANE_STEP
		# Keep the marquee clearance even on the shortest handsets.
		lane_top=maxf(MARQUEE_CLEARANCE,logical.y*PHONE_FIRST_CENTER-lane_height*.64)
		lane_height=minf(lane_height,(logical.y-lane_top-LANE_BOTTOM_MARGIN)/RetroRushState.LANES)
	# Four banks recede toward the top of the room, with individual
	# oblique counter tops. Keep the normalized simulation unchanged:
	# x=0 is the right-hand tap, x=1 the left-hand entrance.
	var margin:float=maxf(22.,8.*sprite_unit()+8.)
	for lane in range(RetroRushState.LANES):
		var depth:float=float(RetroRushState.LANES-1-lane)
		if portrait_layout:
			# Subtle perspective, rather than dramatically shrinking the
			# top lane. Leave enough space around tap and entrance sprites.
			lane_start[lane]=margin+depth*logical.x*.010
			lane_end[lane]=logical.x-margin-depth*logical.x*.013
			rail_rise[lane]=minf(lane_height*.14,logical.x*(.020+.003*lane))
		else:
			var span:float=minf(logical.x*WIDE_RAIL_MAX_FRACTION,logical.y*WIDE_RAIL_HEIGHT_RATIO)
			span=minf(span,logical.x-2.*margin)
			var width:float=span*(1.-depth*WIDE_TAPER_PER_ROW)
			lane_start[lane]=(logical.x-width)*.5
			lane_end[lane]=(logical.x+width)*.5
			rail_rise[lane]=minf(lane_height*.16,width*(.022+.003*lane))
func _gui_input(event:InputEvent):
	var hit:bool=(event is InputEventMouseButton and event.pressed and event.button_index==MOUSE_BUTTON_LEFT) or (event is InputEventScreenTouch and event.pressed)
	if hit:
		prepare_geometry()
		var lane:int=floori((event.position.y/px-lane_top)/lane_height)
		if event.position.y/px>=(29. if portrait_layout else lane_top) and event.position.y/px<logical.y-MESSAGE_STRIP_HEIGHT:
			lane=closest_lane(event.position)
		if lane>=0 and lane<RetroRushState.LANES:
			lane_tapped.emit(lane);accept_event()
func closest_lane(pos:Vector2)->int:
	var closest:int=0
	var best:float=INF
	for lane in range(RetroRushState.LANES):
		var a:Vector2=rail_point(lane,0.)*px
		var b:Vector2=rail_point(lane,1.)*px
		var d:Vector2=b-a
		var along:float=clampf((pos-a).dot(d)/maxf(1.,d.length_squared()),0.,1.)
		var distance:float=(pos-a-d*along).length_squared()
		if distance<best:best=distance;closest=lane
	return closest
func rect(x:float,y:float,w:float,h:float,c:Color):
	canvas_target.draw_rect(Rect2(roundf(x),roundf(y),maxf(1.,roundf(x+w)-roundf(x)),maxf(1.,roundf(y+h)-roundf(y))),c)
func txt(value:String,x:float,y:float,s:int,c:Color):
	var dot:float=maxf(1.,roundf(float(s)/GLYPH_HEIGHT))
	for i in range(value.length()):
		var key:String=value[i].to_upper()
		if not glyph_regions.has(key):continue
		var dest:=Rect2(roundf(x+i*GLYPH_ADVANCE*dot),roundf(y-GLYPH_HEIGHT*dot),GLYPH_WIDTH*dot,GLYPH_HEIGHT*dot)
		canvas_target.draw_texture_rect_region(glyph_atlas,dest,glyph_regions[key],c)
func center(value:String,y:float,s:int,c:Color):
	var dot:float=maxf(1.,roundf(float(s)/GLYPH_HEIGHT))
	var w:float=value.length()*GLYPH_ADVANCE*dot-dot
	txt(value,(logical.x-w)*.5,y,s,c)
func x_at(lane:int,position:float)->float:
	return lerpf(lane_end[lane]-5.,lane_start[lane]+5.,position)
func rail_y(lane:int,position:float=.5)->float:
	return lane_top+lane*lane_height+lane_height*.64+lerpf(-rail_rise[lane]*.5,rail_rise[lane]*.5,position)
func rail_point(lane:int,position:float)->Vector2:
	return Vector2(x_at(lane,position),rail_y(lane,position))
func sprite_unit()->float:
	return clampf(lane_height/(24. if portrait_layout else 22.5),1.0,2.65 if portrait_layout else 2.25)
func counter_depth(lane:int)->float:
	var d:float=maxf(5.,lane_height*(.14+.008*lane))
	return minf(d,12.+.6*lane) if portrait_layout else d
func counter_face(lane:int)->float:
	var d:float=maxf(5.,lane_height*(.17+.008*lane))
	return minf(d,14.+.6*lane) if portrait_layout else d
func actor_unit(lane:int)->float:
	return sprite_unit()*(.88+.06*lane)
func guest_bounds(lane:int,position:float)->Rect2:
	var unit:float=actor_unit(lane)
	var point:Vector2=rail_point(lane,clampf(position,-.025,1.045))
	# Patrons stand behind the counter. The solid top and front will
	# occlude the lower body instead of allowing feet on the countertop.
	var foot:float=point.y+counter_face(lane)*.52
	return Rect2(point.x-7.*unit,foot-17.5*unit,14.*unit,17.5*unit)
func bartender_bounds(lane:int,position:float)->Rect2:
	var unit:float=actor_unit(lane)
	var point:Vector2=rail_point(lane,position)
	var x:float=clampf(point.x-7.*unit if position>.05 else point.x-2.*unit,2.,logical.x-14.*unit-3.)
	var foot:float=point.y+counter_face(lane)+3.
	return Rect2(x,foot-17.5*unit,14.*unit,17.5*unit)
func poly(points:Array[Vector2],color:Color):
	canvas_target.draw_colored_polygon(PackedVector2Array(points),color)
func character(row:int,pose:int,position:Vector2,unit:float,mirror:bool=false):
	var w:float=14.*unit
	var h:float=17.5*unit
	var dest:=Rect2(position.x,position.y,w,h)
	if mirror:dest=Rect2(position.x+w,position.y,-w,h)
	canvas_target.draw_texture_rect_region(CHARACTER_ATLAS,dest,Rect2(pose*32,row*40,32,40))
func patron(g:Dictionary,leaving:bool=false):
	var unit:float=actor_unit(g.lane)
	var bounds:Rect2=guest_bounds(g.lane,g.x)
	var phase:String=str(g.get("phase","walk"))
	var bob:float=sin(game.clock*10.+float(g.id))*.65 if phase=="walk" else 0.
	var pose:int=2 if phase=="drink" else (3 if phase=="push" else posmod(int(game.clock*8.+g.id),2))
	character(game.room_index()*4+g.kind,pose,bounds.position+Vector2(0.,bob),unit,leaving or phase=="push")
	if phase=="drink":
		var meter_y:float=maxf(lane_top+g.lane*lane_height+1.,bounds.position.y-3.)
		var width:float=10.*unit
		rect(bounds.get_center().x-width*.5,meter_y,width,2.,Color("#181c2a"))
		rect(bounds.get_center().x-width*.5,meter_y,width*clampf(float(g.drink_left)/1.2,0.,1.),2.,GOLD)
func bartender(lane:int):
	var unit:float=actor_unit(lane)
	var bounds:Rect2=bartender_bounds(lane,game.player_pos)
	var pose:int=3 if game.pouring else (posmod(int(game.clock*11.),2) if game.walk_dir!=0 else 0)
	# The original bartender atlas faces left; mirror only for a walk
	# toward the right-hand tap. Feet belong on the aisle in front.
	character(16,pose,bounds.position,unit,game.walk_dir<0)
	if game.pouring:
		var tap:Vector2=rail_point(lane,.055)
		rect(tap.x-6.,tap.y-19.,12.,4.,Color("#141b29"))
		if game.fill>0.:rect(tap.x-5.,tap.y-18.,10.*game.fill,2.,CYAN if game.fill>=RetroRushState.FILL_READY else GOLD)
func glass(lane:int,pos:float,empty:bool,tip:bool=false):
	var point:Vector2=rail_point(lane,clampf(pos,-.025,1.045))
	# Large readable pixel mug, with handle and unmistakable foam/empty
	# status. Its bottom stays on the same rail the collision uses.
	var u:float=clampf(sprite_unit()*.72,1.,1.75)
	var x:float=point.x-3.*u
	var y:float=point.y-10.*u
	var edge:=Color("#111522")
	rect(x-u,y,8*u,9*u,edge)
	rect(x+6*u,y+2*u,3*u,5*u,edge)
	rect(x+6*u,y+3*u,2*u,3*u,Color("#c5fbf7"))
	rect(x,y+u,6*u,7*u,Color("#8ad7ec") if empty else Color("#ffc455"))
	rect(x+u,y+2*u,3*u,5*u,Color("#263d58") if empty else Color("#d16b26"))
	rect(x+u,y+2*u,u,5*u,Color("#b3f2fa") if empty else Color("#fff3ac"))
	if empty:
		rect(x-u,y,8*u,u,Color("#d2f6f7"))
	else:
		rect(x-u,y-u,8*u,2*u,Color("#ffefb6"))
		rect(x+u,y-2*u,4*u,u,Color("#fffaf0"))
	if tip:rect(x+2*u,y-4*u,3*u,3*u,GOLD)
func marquee(room:Dictionary):
	# Independent original house sign, with theme-specific pixel emblems.
	var w:float=minf(logical.x-46.,float(room.name.length())*12.+46.)
	var x:float=(logical.x-w)*.5
	rect(x-2,3,w+4,23,Color("#101526"))
	rect(x,4,w,21,room.trim.darkened(.28))
	rect(x+2,6,w-4,17,room.wall.darkened(.52))
	rect(x+4,7,w-8,1,room.detail)
	center(room.name,22,14,room.trim)
	for side in [x-10.,x+w+10.]:
		rect(side-4,5,8,17,room.wall.darkened(.55))
		match game.room_index():
			0: # ochre lantern
				rect(side-2,8,4,9,room.trim)
				rect(side-3,7,6,2,room.detail)
			1: # small LED scoreboard lamp
				for i in range(3):rect(side-2,8+i*4,4,2,room.detail)
			2: # speaker cabinet
				rect(side-3,7,6,6,room.detail.darkened(.30))
				rect(side-2,8,4,4,room.wall)
				rect(side-3,15,6,4,room.detail)
			3: # airlock lights
				rect(side-2,8,4,3,room.trim)
				rect(side-2,14,4,4,room.detail)
func landscape_wing(room:Dictionary,x:float,width:float,top:float,bottom:float):
	if width<43.:return
	var pad:float=9.
	var height:float=bottom-top
	var left:float=x+pad
	var w:float=width-2.*pad
	var wall:Color=room.wall.darkened(.25)
	var edge:Color=room.wall.lightened(.12)
	var trim:Color=room.trim.darkened(.64)
	# Recessed wall bays remain muted, so the action is unmistakable.
	rect(left,top+7.,w,height-14.,room.wall.darkened(.48))
	rect(left+2.,top+9.,w-4.,height-18.,wall)
	rect(left+2.,top+9.,w-4.,2.,trim)
	rect(left+2.,bottom-11.,w-4.,2.,trim)
	var bay_w:float=minf(w-10.,68.)
	var cx:float=left+w*.5
	for j in range(3):
		var by:float=top+15.+float(j)*(height-29.)/3.
		var bh:float=(height-41.)/3.
		var bx:float=cx-bay_w*.5
		rect(bx,by,bay_w,bh,room.wall.darkened(.44))
		rect(bx+2.,by+2.,bay_w-4.,bh-4.,wall)
		rect(bx+2.,by+2.,bay_w-4.,1.,edge)
		match game.room_index():
			0: # quiet woodwork and a small lantern in each bay
				for k in range(3):rect(bx+bay_w*(k+1.)/4.,by+5.,1.,bh-10.,edge.darkened(.22))
				rect(cx-3.,by+bh*.32,6.,bh*.36,trim)
				rect(cx-5.,by+bh*.29,10.,2.,room.wall.darkened(.54))
			1: # recessed sports-room display, no misleading scores
				rect(bx+5.,by+5.,bay_w-10.,bh-10.,room.floor.darkened(.3))
				for k in range(3):rect(bx+9.,by+8.+k*5.,maxf(3.,bay_w-18.),1.,room.detail.darkened(.57))
			2: # side speaker cabinets
				for k in range(2):
					var sy:float=by+bh*(.30+.40*k)
					canvas_target.draw_circle(Vector2(cx,sy),minf(7.,bh*.16),room.wall.darkened(.62),true,-1.,false)
					canvas_target.draw_circle(Vector2(cx,sy),minf(3.,bh*.07),room.detail.darkened(.55),true,-1.,false)
			3: # low-lit airlock controls
				rect(bx+5.,by+5.,bay_w-10.,bh-10.,room.floor.darkened(.35))
				for k in range(3):rect(cx-7.+k*6.,by+bh*.45,3.,4.,room.detail.darkened(.57))
func scenery(room:Dictionary):
	rect(0,0,logical.x,logical.y,room.wall.darkened(.42))
	rect(0,0,logical.x,29,room.wall)
	marquee(room)
	rect(0,28,logical.x,2,room.detail.darkened(.25))
	# A broad original stage apron, deeper front faces and strong color
	# separation echo the clarity of vintage arcade graphics.
	var back_y:float=lane_top-2.
	var front_y:float=logical.y-MESSAGE_STRIP_HEIGHT
	var back_l:float=maxf(0.,lane_start[0]-14.)
	var back_r:float=minf(logical.x,lane_end[0]+14.)
	var front_l:float=0. if portrait_layout else maxf(0.,lane_start[3]-25.)
	var front_r:float=logical.x if portrait_layout else minf(logical.x,lane_end[3]+28.)
	poly([Vector2(back_l,back_y),Vector2(back_r,back_y),Vector2(front_r,front_y),Vector2(front_l,front_y)],room.floor)
	poly([Vector2(0.,back_y),Vector2(back_l,back_y),Vector2(front_l,front_y),Vector2(0.,front_y)],room.wall)
	poly([Vector2(back_r,back_y),Vector2(logical.x,back_y),Vector2(logical.x,front_y),Vector2(front_r,front_y)],room.wall.darkened(.18))
	canvas_target.draw_line(Vector2(back_l,back_y),Vector2(front_l,front_y),room.detail.darkened(.18),2.,false)
	canvas_target.draw_line(Vector2(back_r,back_y),Vector2(front_r,front_y),room.detail.darkened(.18),2.,false)
	if not portrait_layout:
		landscape_wing(room,0.,front_l,back_y,front_y)
		landscape_wing(room,front_r,logical.x-front_r,back_y,front_y)
	# Floor stripes stay subtle so cups and faces always read clearly.
	for lane in range(RetroRushState.LANES):
		var top:float=lane_top+lane_height*lane
		var start:float=lane_start[lane]
		var end:float=lane_end[lane]
		var left:Vector2=Vector2(start,rail_y(lane,1.))
		var right:Vector2=Vector2(end,rail_y(lane,0.))
		var face:float=counter_face(lane)
		var floor_left:Vector2=left+Vector2(-10.,face+7.)
		var floor_right:Vector2=right+Vector2(10.,face+7.)
		canvas_target.draw_line(floor_left,floor_right,room.tile,1.,false)
		for j in range(9):
			var t:float=float(j)/8.
			var pt:Vector2=floor_left.lerp(floor_right,t)
			canvas_target.draw_line(pt,pt+Vector2(-3.+6.*t,4.),room.tile.darkened(.2),1.,false)
		# Original entrance pockets, color-coded portal and tap base.
		var y:float=left.y-counter_depth(lane)-11.
		rect(start-12.,y-2.,13.,15.,Color("#17202e"))
		rect(start-12.,y-3.,13.,2.,room.detail)
		rect(start-12.,y-1.,2.,13.,room.trim.darkened(.18))
		rect(start-2.,y-1.,2.,13.,room.trim.darkened(.35))
		rect(start-8.,y+3.,5.,7.,room.wall.darkened(.35))
		# Decorative lane-side supports vary by venue (no commercial signs).
		var dx:float=minf(logical.x-16.,end+12.)
		var dy:float=top+lane_height*.24
		rect(dx-4.,dy-6.,8.,13.,room.wall.darkened(.55))
		match game.room_index():
			0:
				rect(dx-2.,dy-4.,4.,8.,room.detail)
				rect(dx-3.,dy-5.,6.,2.,room.trim)
			1:
				for j in range(3):rect(dx-2.,dy-3.+j*3.,4.,1.,room.detail)
			2:
				rect(dx-3.,dy-4.,6.,6.,room.detail.darkened(.25))
				rect(dx-1.,dy-2.,2.,2.,room.trim)
				rect(dx-2.,dy+3.,4.,2.,room.detail)
			3:
				rect(dx-2.,dy-3.,4.,3.,room.trim)
				rect(dx-2.,dy+2.,4.,3.,room.detail)
func draw_counter(room:Dictionary,lane:int):
	var top:float=lane_top+lane_height*lane
	var left:=Vector2(lane_start[lane],rail_y(lane,1.))
	var right:=Vector2(lane_end[lane],rail_y(lane,0.))
	var depth:float=counter_depth(lane)
	var face:float=counter_face(lane)
	var active:bool=lane==game.selected
	var imminent:bool=false
	for cup in game.returns:
		if cup.lane==lane and cup.x<.28:imminent=true
	var back:=Vector2(4.,-depth)
	var down:=Vector2(0.,face)
	# Hand-drawn counter top and deep cabinet, layered over patrons.
	# Distinct accent colors and inset panels make each room coherent.
	poly([left+Vector2(-3.,3.),right+Vector2(5.,3.),right+down+Vector2(6.,4.),left+down+Vector2(-3.,4.)],Color("#111525"))
	poly([left,right,right+back,left+back],room.bar.lightened(.18))
	poly([left,right,right+down,left+down],room.bar.darkened(.33))
	poly([right,right+back,right+back+down,right+down],room.bar.darkened(.47))
	canvas_target.draw_line(left+back,right+back,room.bar.lightened(.44),1.,false)
	canvas_target.draw_line(left+back*.30,right+back*.30,room.bar.lightened(.29),1.,false)
	canvas_target.draw_line(left+Vector2(0.,1.),right+Vector2(0.,1.),room.trim.darkened(.18),2.,false)
	canvas_target.draw_line(left+down,right+down,room.detail.darkened(.20),1.,false)
	for j in range(8):
		var a:Vector2=left.lerp(right,float(j+.10)/8.)
		var b:Vector2=left.lerp(right,float(j+.88)/8.)
		var d1:=Vector2(0.,3.)
		var d2:=Vector2(0.,maxf(4.,face-2.))
		poly([a+d1,b+d1,b+d2,a+d2],room.bar.darkened(.43))
		canvas_target.draw_line(a+d1,b+d1,room.bar.darkened(.13),1.,false)
		if game.room_index() in [1,3]:
			canvas_target.draw_line(a+Vector2(1.,face*.56),b+Vector2(-1.,face*.56),room.detail.darkened(.45),1.,false)
	# Service tap with an outlined stem, highlighted spout and a bright
	# catch-zone stripe, readable even at the smallest phone width.
	var catch_pos:Vector2=rail_point(lane,RetroRushState.CATCH_AT)
	rect(right.x-1.,right.y-15.,6.,17.,Color("#151a29"))
	rect(right.x,right.y-14.,3.,14.,room.trim.darkened(.16))
	rect(right.x-7.,right.y-15.,11.,4.,Color("#151a29"))
	rect(right.x-6.,right.y-14.,9.,2.,room.trim)
	rect(right.x-6.,right.y-12.,2.,4.,room.trim)
	rect(right.x,right.y-18.,3.,4.,room.detail)
	var marker:Color=CYAN if active else room.trim.darkened(.53)
	if imminent:marker=CYAN if active else (GOLD if int(game.clock*7.)%2==0 else room.trim.darkened(.5))
	canvas_target.draw_line(catch_pos+Vector2(-6.,-2.),catch_pos+Vector2(6.,-2.),marker,2.,false)
	canvas_target.draw_line(right+Vector2(7.,-4.),right+Vector2(7.,face+2.),marker,2.,false)
	var label_x:float=4. if portrait_layout else maxf(4.,left.x-23.)
	txt(str(lane+1),label_x,top+12,7,marker if portrait_layout or active or imminent else room.trim.darkened(.26))
	if active:
		var bracket_x:float=logical.x-5. if portrait_layout else minf(logical.x-5.,right.x+26.)
		rect(bracket_x,top+2,3,lane_height-4,CYAN)
		rect(bracket_x-8.,top+2,10,2,CYAN)
		rect(bracket_x-8.,top+lane_height-4,10,2,CYAN)
func draw_static_scenery():
	if game==null:return
	prepare_geometry()
	canvas_target=scenery_layer
	canvas_target.draw_set_transform(Vector2.ZERO,0.,Vector2(px,px))
	scenery(ROOMS[game.room_index()])
	canvas_target=null

func _draw():
	if game==null:return
	prepare_geometry()
	canvas_target=self
	canvas_target.draw_set_transform(Vector2.ZERO,0.,Vector2(px,px))
	var room:Dictionary=ROOMS[game.room_index()]
	# Back-to-front compositing: each patron is occluded by their own
	# counter, drinks sit on top, and the bartender is in the near aisle.
	for lane in range(RetroRushState.LANES):
		for g in game.departing:
			if g.lane==lane:patron(g,true)
		for g in game.guests:
			if g.lane==lane:patron(g)
		draw_counter(room,lane)
		for cup in game.cups:
			if cup.lane==lane:glass(lane,cup.x,false)
		for cup in game.returns:
			if cup.lane==lane:glass(lane,cup.x,true,cup.tip)
		for tip in game.tips:
			if tip.lane!=lane:continue
			var pt:Vector2=rail_point(lane,tip.x)
			rect(pt.x-4.,pt.y-6.,8.,5.,Color("#81441e"))
			rect(pt.x-3.,pt.y-7.,6.,5.,GOLD)
			rect(pt.x-2.,pt.y-6.,3.,2.,INK)
		if game.selected==lane:bartender(lane)
	rect(0,logical.y-MESSAGE_STRIP_HEIGHT,logical.x,MESSAGE_STRIP_HEIGHT,Color("#16182b"))
	rect(0,logical.y-MESSAGE_STRIP_HEIGHT,logical.x,1,room.detail.darkened(.2))
	var message:String=game.cup_bonus_caption() if game.in_cup_bonus() else (game.message if game.message_time>0 else ("HOLD SERVE  •  RELEASE WHEN FULL" if game.fill_required else "TAP SERVE  •  CATCH EMPTY GLASSES"))
	center(message,logical.y-4.,7,GOLD if game.in_cup_bonus() or game.message_time>0 else INK)
	if game.state=="between":
		rect(logical.x*.15,logical.y*.38,logical.x*.70,34,Color("#101621"))
		rect(logical.x*.15,logical.y*.38,logical.x*.70,2,CYAN)
		center(game.upcoming_bonus_caption() if game.venue_bonus_next() else "STAGE COMPLETE",logical.y*.38+22.,14,GOLD if game.venue_bonus_next() else CYAN)
	canvas_target=null
