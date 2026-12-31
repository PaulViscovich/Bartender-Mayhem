extends Control

const INK=Color("#eef7fb")
const MUTED=Color("#a1b7c7")
const CYAN=Color("#55f0d3")
const AMBER=Color("#ffca79")
const BG=Color("#08111b")
const PANEL=Color("#111e2a")
const BORDER=Color("#344d60")
var shift=ShiftState.new()
var world:SubViewportContainer
var view:SubViewport
var lounge:LoungeScene
var game_hud:Control
var menu:Control
var overlay:Control
var modal_box:Panel
var modal_content:VBoxContainer
var menu_image:TextureRect
var menu_panel:ColorRect
var menu_brand:Label
var menu_title:Label
var menu_sub:Label
var menu_pitch:Label
var menu_best:Label
var menu_actions:Array[Button]=[]
var menu_help:Button
var menu_settings:Button
var header:Panel
var footer:Panel
var venue_caption:Label
var venue_value:Label
var score_caption:Label
var score_value:Label
var time_caption:Label
var time_value:Label
var misses_caption:Label
var misses_value:Label
var combo_caption:Label
var combo_value:Label
var pause_button:Button
var station_buttons:Array[Button]=[]
var station_pointers:Array[ProgressBar]=[]
var drink_buttons:Array[Button]=[]
var drink_bubbles:Array[Panel]=[]
var bubble_texts:Array[Label]=[]
var bubble_meters:Array[ProgressBar]=[]
var status:Label
var toast:Label
var toast_time:float=0.0
var instruction:Label
var overlay_kind:String=""
var saved_best:int=0
var effects_volume:float=.8
var high_detail:bool=true
var players:Dictionary={}
var audio_samples:Dictionary={}
var safe_refresh:float=0.0
var last_safe:Vector4=Vector4.ZERO
var previous_size:Vector2=Vector2.ZERO
var preview_path:String=""
var preview_mode:bool=false
var last_back:int=0
var bg_rect:ColorRect
func _ready():
	_load_save()
	bg_rect=ColorRect.new();bg_rect.color=BG;bg_rect.mouse_filter=Control.MOUSE_FILTER_IGNORE;add_child(bg_rect)
	world=SubViewportContainer.new();world.stretch=true;world.mouse_filter=Control.MOUSE_FILTER_IGNORE;add_child(world)
	view=SubViewport.new();view.own_world_3d=true;view.render_target_update_mode=SubViewport.UPDATE_ALWAYS;view.msaa_3d=Viewport.MSAA_2X if high_detail else Viewport.MSAA_DISABLED
	world.add_child(view)
	lounge=LoungeScene.new();view.add_child(lounge)
	lounge.set_quality(high_detail)
	build_hud()
	build_menu()
	build_overlay()
	setup_sound()
	resized.connect(layout)
	get_window().size_changed.connect(layout)
	show_menu()
	layout()
	var args=OS.get_cmdline_user_args()
	for a in args:
		if a.begins_with("--preview="):preview_path=a.trim_prefix("--preview=")
	if "--smoke-test" in args:
		run_smoke_test();return
	if preview_path!="":
		preview_mode=true
		if not "--menu-preview" in args:
			var venue:int=0
			for a in args:
				if a.begins_with("--venue="):venue=clampi(int(a.trim_prefix("--venue=")),0,2)
			start_game("career",venue)
			for i in range(14):shift.tick(.2)
			lounge.sync(shift,0.0)
			refresh()
			preview_mode=true
		await get_tree().process_frame
		await get_tree().process_frame
		await RenderingServer.frame_post_draw
		var img=get_viewport().get_texture().get_image()
		img.save_png(preview_path)
		get_tree().quit()
func style(color:Color,edge:Color=BORDER,radius:int=10)->StyleBoxFlat:
	var b=StyleBoxFlat.new()
	b.bg_color=color;b.border_color=edge;b.set_border_width_all(1);b.set_corner_radius_all(radius);b.set_content_margin_all(8)
	return b
func text_label(value:String,font:int=24,c:Color=INK,align:int=HORIZONTAL_ALIGNMENT_LEFT)->Label:
	var l=Label.new();l.text=value;l.add_theme_font_size_override("font_size",font);l.add_theme_color_override("font_color",c);l.horizontal_alignment=align;l.vertical_alignment=VERTICAL_ALIGNMENT_CENTER;l.mouse_filter=Control.MOUSE_FILTER_IGNORE
	return l
func button(text:String,callback:Callable,main:bool=false)->Button:
	var b=Button.new();b.text=text;b.focus_mode=Control.FOCUS_NONE
	b.add_theme_font_size_override("font_size",24)
	b.add_theme_color_override("font_color",BG if main else INK)
	b.add_theme_color_override("font_pressed_color",BG if main else CYAN)
	b.add_theme_color_override("font_hover_color",BG if main else CYAN)
	b.add_theme_stylebox_override("normal",style(CYAN if main else PANEL,CYAN if main else BORDER))
	b.add_theme_stylebox_override("hover",style(CYAN.lightened(.14) if main else Color("#22384a"),CYAN))
	b.add_theme_stylebox_override("pressed",style(CYAN.darkened(.15) if main else Color("#2a4750"),CYAN))
	b.pressed.connect(callback)
	return b
func place(c:Control,x:float,y:float,w:float,h:float):
	c.position=Vector2(x,y);c.size=Vector2(maxf(1,w),maxf(1,h))
func font(c:Control,n:float):
	c.add_theme_font_size_override("font_size",maxi(11,roundi(n)))
func build_hud():
	game_hud=Control.new();game_hud.mouse_filter=Control.MOUSE_FILTER_IGNORE;add_child(game_hud)
	header=Panel.new();header.add_theme_stylebox_override("panel",style(Color("#101b27"),Color("#284657"),0));game_hud.add_child(header)
	venue_caption=text_label("CAREER",13,MUTED);header.add_child(venue_caption)
	venue_value=text_label("",23);header.add_child(venue_value)
	score_caption=text_label("SCORE",13,MUTED,HORIZONTAL_ALIGNMENT_CENTER);header.add_child(score_caption)
	score_value=text_label("000000",28,INK,HORIZONTAL_ALIGNMENT_CENTER);header.add_child(score_value)
	time_caption=text_label("SHIFT",13,MUTED,HORIZONTAL_ALIGNMENT_CENTER);header.add_child(time_caption)
	time_value=text_label("01:15",28,AMBER,HORIZONTAL_ALIGNMENT_CENTER);header.add_child(time_value)
	misses_caption=text_label("MISSES",13,MUTED,HORIZONTAL_ALIGNMENT_CENTER);header.add_child(misses_caption)
	misses_value=text_label("○ ○ ○",22,AMBER,HORIZONTAL_ALIGNMENT_CENTER);header.add_child(misses_value)
	combo_caption=text_label("COMBO",13,MUTED,HORIZONTAL_ALIGNMENT_CENTER);header.add_child(combo_caption)
	combo_value=text_label("×1",27,CYAN,HORIZONTAL_ALIGNMENT_CENTER);header.add_child(combo_value)
	pause_button=button("Ⅱ",pause_shift);header.add_child(pause_button)
	footer=Panel.new();footer.add_theme_stylebox_override("panel",style(Color("#0b1520"),Color("#264653"),0));game_hud.add_child(footer)
	instruction=text_label("CHOOSE STATION  ·  MATCH THE ORDER",14,MUTED);footer.add_child(instruction)
	for i in range(3):
		var b=button("STATION "+str(i+1),select_lane.bind(i))
		b.alignment=HORIZONTAL_ALIGNMENT_CENTER
		footer.add_child(b);station_buttons.append(b)
		var meter=ProgressBar.new()
		meter.max_value=1;meter.show_percentage=false;meter.mouse_filter=Control.MOUSE_FILTER_IGNORE
		meter.add_theme_stylebox_override("background",style(Color("#273747"),Color.TRANSPARENT,3))
		meter.add_theme_stylebox_override("fill",style(CYAN,Color.TRANSPARENT,3))
		footer.add_child(meter);station_pointers.append(meter)
		var tag=Panel.new();tag.mouse_filter=Control.MOUSE_FILTER_IGNORE;tag.add_theme_stylebox_override("panel",style(Color("#07131ee9"),BORDER,10));game_hud.add_child(tag)
		var txt=text_label("",18,INK,HORIZONTAL_ALIGNMENT_CENTER);tag.add_child(txt)
		var p=ProgressBar.new();p.max_value=1;p.show_percentage=false;p.mouse_filter=Control.MOUSE_FILTER_IGNORE;p.add_theme_stylebox_override("background",style(Color("#314458"),Color.TRANSPARENT,2));p.add_theme_stylebox_override("fill",style(CYAN,Color.TRANSPARENT,2));tag.add_child(p)
		drink_bubbles.append(tag);bubble_texts.append(txt);bubble_meters.append(p)
	for i in range(4):
		var d:Dictionary=ShiftState.DRINKS[i]
		var b=button(str(d.name)+"\n"+str(d.note),serve_drink.bind(i))
		b.add_theme_color_override("font_color",d.color)
		b.add_theme_color_override("font_hover_color",d.color.lightened(.25))
		b.add_theme_color_override("font_pressed_color",d.color)
		b.add_theme_stylebox_override("normal",style(Color("#192936"),d.color.darkened(.45),12))
		b.add_theme_stylebox_override("hover",style(Color("#2b3d49"),d.color,12))
		b.add_theme_stylebox_override("pressed",style(Color("#354e51"),d.color,12))
		footer.add_child(b);drink_buttons.append(b)
	status=text_label("Select a station when the customer arrives.",17,INK,HORIZONTAL_ALIGNMENT_CENTER)
	game_hud.add_child(status)
	toast=text_label("",30,AMBER,HORIZONTAL_ALIGNMENT_CENTER)
	toast.add_theme_color_override("font_shadow_color",Color.BLACK)
	toast.add_theme_constant_override("shadow_offset_x",2);toast.add_theme_constant_override("shadow_offset_y",3)
	game_hud.add_child(toast)
func build_menu():
	menu=Control.new();menu.mouse_filter=Control.MOUSE_FILTER_IGNORE;add_child(menu)
	menu_image=TextureRect.new();menu_image.texture=preload("res://assets/title.webp");menu_image.expand_mode=TextureRect.EXPAND_IGNORE_SIZE;menu_image.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_COVERED;menu_image.mouse_filter=Control.MOUSE_FILTER_IGNORE;menu.add_child(menu_image)
	menu_panel=ColorRect.new();menu_panel.color=Color("#061019e9");menu_panel.mouse_filter=Control.MOUSE_FILTER_IGNORE;menu.add_child(menu_panel)
	menu_brand=text_label("PAVSOFTWORKS  /  ARCADE",18,CYAN);menu.add_child(menu_brand)
	menu_title=text_label("LAST CALL!",86,INK);menu_title.add_theme_color_override("font_shadow_color",Color("#000000b0"));menu_title.add_theme_constant_override("shadow_offset_y",5);menu.add_child(menu_title)
	menu_sub=text_label("BARTENDER MAYHEM",29,CYAN);menu.add_child(menu_sub)
	menu_pitch=text_label("Three stations. One bartender.\nZero room for mistakes.",20,INK);menu.add_child(menu_pitch)
	menu_actions.append(button("CAREER  ·  Work the city’s bars",start_game.bind("career",0,false),true))
	menu_actions.append(button("ENDLESS RUSH  ·  High-score challenge",start_game.bind("endless",1,false)))
	menu_actions.append(button("PRACTICE  ·  Learn behind the bar",start_game.bind("practice",0,false)))
	for b in menu_actions:menu.add_child(b)
	menu_help=button("HOW TO PLAY",show_help);menu.add_child(menu_help)
	menu_settings=button("SETTINGS",show_settings);menu.add_child(menu_settings)
	menu_best=text_label("",18,AMBER);menu.add_child(menu_best)
func build_overlay():
	overlay=Control.new();overlay.mouse_filter=Control.MOUSE_FILTER_STOP;add_child(overlay)
	var shade=ColorRect.new();shade.color=Color("#050b14df");shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT);overlay.add_child(shade)
	modal_box=Panel.new();modal_box.add_theme_stylebox_override("panel",style(Color("#162635"),Color("#40757d"),18));overlay.add_child(modal_box)
	modal_content=VBoxContainer.new();modal_content.add_theme_constant_override("separation",12);modal_box.add_child(modal_content)
	overlay.hide()
func safe_insets(sz:Vector2)->Vector4:
	var simulate:bool="--safe-preview" in OS.get_cmdline_user_args() or preview_path!=""
	var mobile:bool=OS.get_name()=="Android" or OS.get_name()=="iOS"
	if not mobile and not simulate:return Vector4.ZERO
	var scale:float=clampf(minf(sz.x,sz.y)/720.0,.8,2.0)
	var portrait:bool=sz.y>sz.x
	var inset=Vector4(0,(64.0 if portrait else 39.0)*scale,0,(26.0 if portrait else 14.0)*scale)
	if mobile:
		var display=Vector2(DisplayServer.screen_get_size())
		var safe=DisplayServer.get_display_safe_area()
		if display.x>0 and display.y>0 and safe.size.x>0 and safe.size.y>0:
			var ratio:Vector2=sz/display
			inset.x=maxf(0,safe.position.x*ratio.x)
			inset.y=maxf(inset.y,safe.position.y*ratio.y)
			inset.z=maxf(0,(display.x-safe.end.x)*ratio.x)
			inset.w=maxf(inset.w,(display.y-safe.end.y)*ratio.y)
	return inset
func layout():
	var sz:Vector2=size
	if sz.x<2 or sz.y<2:return
	previous_size=sz
	last_safe=safe_insets(sz)
	var sl:float=last_safe.x;var st:float=last_safe.y;var sr:float=last_safe.z;var sb:float=last_safe.w
	var w:float=sz.x-sl-sr;var h:float=sz.y-st-sb
	var portrait:bool=h>w
	var u:float=clampf(minf(sz.x,sz.y)/720.0,.75,2.1)
	place(bg_rect,0,0,sz.x,sz.y)
	place(game_hud,0,0,sz.x,sz.y)
	place(menu,0,0,sz.x,sz.y)
	var hh:float=(91.0 if portrait else 72.0)*u
	var fh:float=(180.0 if portrait else 142.0)*u
	var gap:float=7.0*u
	var header_space:float=maxf(50.0,w-16.0*u)
	place(header,sl,st,w,hh)
	var vx:float=(.259 if portrait else .28)*header_space
	var pausew:float=56.0*u
	var statw:float=(header_space-vx-pausew-6.0*u)/(3.0 if portrait else 4.0)
	place(venue_caption,8*u,5*u,vx,21*u);font(venue_caption,12*u)
	place(venue_value,8*u,26*u,vx,hh-28*u);font(venue_value,(19 if portrait else 22)*u)
	var captions=[score_caption,time_caption,misses_caption,combo_caption]
	var values=[score_value,time_value,misses_value,combo_value]
	for i in range(4):
		captions[i].visible=i<3 or not portrait
		values[i].visible=i<3 or not portrait
		if i==3 and portrait:continue
		var x:float=8*u+vx+float(i)*statw
		place(captions[i],x,5*u,statw,22*u);font(captions[i],12*u)
		place(values[i],x,27*u,statw,hh-31*u);font(values[i],(22 if portrait else 27)*u)
	place(pause_button,w-pausew-7*u,(hh-48*u)*.5,pausew,48*u);font(pause_button,26*u)
	var wh:float=maxf(80.0,h-hh-fh)
	place(world,sl,st+hh,w,wh)
	lounge.frame_camera(Vector2(w,wh))
	place(footer,sl,st+hh+wh,w,fh)
	var swidth:float=(w-4.0*gap)/3.0
	var sh:float=(65.0 if portrait else 54.0)*u
	var recipe_y:float=sh+26.0*u
	var rw:float=(w-5.0*gap)/4.0
	for i in range(3):
		var x:float=gap+i*(swidth+gap)
		place(station_buttons[i],x,6*u,swidth,sh)
		font(station_buttons[i],(16.5 if portrait else 20.0)*u)
		place(station_pointers[i],x+9*u,sh+2*u,swidth-18*u,4*u)
	for i in range(4):
		place(drink_buttons[i],gap+i*(rw+gap),recipe_y,rw,fh-recipe_y-8*u)
		font(drink_buttons[i],(15 if portrait else 19)*u)
	place(instruction,gap,sh+8*u,w-2*gap,18*u);font(instruction,12*u)
	place(status,sl,st+hh+wh-29*u,w,26*u);font(status,14.5*u)
	place(toast,sl,st+hh+8*u,w,42*u);font(toast,27*u)
	# Shared menu layout is measured from actual font metrics, not fixed title offsets.
	layout_menu(Rect2(sl,st,w,h),portrait,u)
	layout_modal()
	refresh_bubbles()
func fit_menu_font(c:Control,requested:float,width:float):
	var face:Font=c.get_theme_font("font")
	var n:int=maxi(11,roundi(requested))
	var padding:float=20.0 if c is Button else 2.0
	for line in c.text.split("\n"):
		while n>11 and face.get_string_size(line,HORIZONTAL_ALIGNMENT_LEFT,-1,n).x>width-padding:
			n-=1
	font(c,n)
func menu_row_height(c:Control,minimum:float)->float:
	return maxf(minimum,c.get_combined_minimum_size().y+2.0)
func layout_menu(area:Rect2,portrait:bool,u:float):
	var w:float=area.size.x
	var h:float=area.size.y
	var sl:float=area.position.x
	var st:float=area.position.y
	place(menu_image,sl,st,w,h)
	var mw:float=w if portrait else minf(w*.56,690.0*u)
	var scale:float=minf(u,h/530.0)
	scale=maxf(scale,.4)
	var margin:float=0
	var cw:float=0
	var heights:Array[float]=[]
	var spaces:Array[float]=[]
	var content_h:float=0
	for attempt in range(12):
		margin=minf(24.0*scale,mw*.06)
		cw=mw-2*margin
		fit_menu_font(menu_brand,15*scale,cw)
		fit_menu_font(menu_title,(70 if portrait else 86)*scale,cw)
		fit_menu_font(menu_sub,23*scale,cw)
		fit_menu_font(menu_pitch,17*scale,cw)
		for b in menu_actions:fit_menu_font(b,18*scale,cw)
		var half:float=(cw-10*scale)*.5
		fit_menu_font(menu_help,14*scale,half)
		fit_menu_font(menu_settings,14*scale,half)
		fit_menu_font(menu_best,14*scale,cw)
		heights=[
			menu_row_height(menu_brand,23*scale),
			menu_row_height(menu_title,92*scale if not portrait else 76*scale),
			menu_row_height(menu_sub,30*scale),
			menu_row_height(menu_pitch,48*scale),
			menu_row_height(menu_actions[0],54*scale),
			menu_row_height(menu_actions[1],54*scale),
			menu_row_height(menu_actions[2],54*scale),
			maxf(menu_row_height(menu_help,36*scale),menu_row_height(menu_settings,36*scale)),
			menu_row_height(menu_best,24*scale)
		]
		spaces=[8*scale,3*scale,8*scale,16*scale,6*scale,6*scale,9*scale,8*scale,0]
		content_h=0
		for i in range(heights.size()):content_h+=heights[i]+spaces[i]
		if content_h+2*margin<=h:break
		scale*=.9
	var panel_top:float=st
	if portrait:
		panel_top=st+maxf(0,minf(h*.44,h-content_h-2*margin))
	var panel_h:float=st+h-panel_top
	place(menu_panel,sl,panel_top,mw,panel_h)
	var cx:float=sl+margin
	var cy:float=panel_top+maxf(margin,(panel_h-content_h)*.5)
	var rows:Array[Control]=[menu_brand,menu_title,menu_sub,menu_pitch,menu_actions[0],menu_actions[1],menu_actions[2]]
	for i in range(rows.size()):
		place(rows[i],cx,cy,cw,heights[i])
		cy+=heights[i]+spaces[i]
	var half:float=(cw-10*scale)*.5
	place(menu_help,cx,cy,half,heights[7])
	place(menu_settings,cx+half+10*scale,cy,half,heights[7])
	cy+=heights[7]+spaces[7]
	place(menu_best,cx,cy,cw,heights[8])
func test_menu_layouts():
	# Actual shared controls are checked at narrow, tall, wide and tablet ratios.
	var dimensions:Array[Vector2]=[Vector2(720,1280),Vector2(720,1600),Vector2(900,1200),Vector2(1280,720),Vector2(1498,894),Vector2(1600,720),Vector2(1024,768),Vector2(640,360),Vector2(360,640)]
	for sz in dimensions:
		for simulate_safe in [false,true]:
			var ins:Vector4=Vector4(0,0,0,0)
			if simulate_safe:ins=Vector4(10,54 if sz.y>sz.x else 30,10,25)
			var area:=Rect2(ins.x,ins.y,sz.x-ins.x-ins.z,sz.y-ins.y-ins.w)
			layout_menu(area,area.size.y>area.size.x,clampf(minf(sz.x,sz.y)/720.0,.75,2.1))
			var rows:Array[Control]=[menu_brand,menu_title,menu_sub,menu_pitch,menu_actions[0],menu_actions[1],menu_actions[2],menu_help,menu_best]
			for i in range(rows.size()):
				var c:Control=rows[i]
				assert(c.size.y>=c.get_combined_minimum_size().y,"Menu text height at "+str(sz)+": "+c.text)
				assert(c.size.x+.5>=c.get_combined_minimum_size().x,"Menu text width at "+str(sz)+": "+c.text)
				assert(area.encloses(c.get_rect()),"Menu safe-area bounds at "+str(sz)+": "+c.text)
				if i>0:assert(rows[i-1].get_rect().end.y<=c.position.y+.1,"Menu row overlap at "+str(sz)+": "+c.text)
			assert(area.encloses(menu_settings.get_rect()))
			assert(menu_help.get_rect().end.x<=menu_settings.position.x)
			print("PASS menu layout: ",sz," safe=",simulate_safe)
	layout()
func layout_modal():
	if not is_instance_valid(overlay):return
	var sz:Vector2=size
	place(overlay,0,0,sz.x,sz.y)
	var u:float=clampf(minf(sz.x,sz.y)/720.0,.75,2.0)
	var w:float=minf(sz.x-last_safe.x-last_safe.z-34*u,540*u)
	var h:float=minf(sz.y-last_safe.y-last_safe.w-30*u,modal_content.get_combined_minimum_size().y+40*u)
	h=maxf(h,140*u)
	place(modal_box,last_safe.x+(sz.x-last_safe.x-last_safe.z-w)*.5,last_safe.y+(sz.y-last_safe.y-last_safe.w-h)*.5,w,h)
	place(modal_content,20*u,20*u,w-40*u,h-40*u)
func modal_start(kind:String,headline:String,body:String=""):
	overlay_kind=kind
	for n in modal_content.get_children():modal_content.remove_child(n);n.queue_free()
	var u:float=clampf(minf(size.x,size.y)/720.0,.75,1.8)
	var title=text_label(headline,roundi(30*u),CYAN)
	modal_content.add_child(title)
	if body!="":
		var txt=text_label(body,roundi(17*u),INK)
		txt.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
		txt.custom_minimum_size.x=minf(size.x-70*u,500*u)
		modal_content.add_child(txt)
	overlay.show()
func modal_button(s:String,action:Callable,primary:bool=false):
	var u:float=clampf(minf(size.x,size.y)/720.0,.75,1.8)
	var b=button(s,action,primary);font(b,18*u);b.custom_minimum_size.y=44*u;modal_content.add_child(b)
func show_help():
	modal_start("help","Behind the bar","1. Select one of three stations.\n2. Match the customer’s requested drink.\n3. Serve before the patience bar expires.\nCorrect orders earn points and combo tips. Three missed customers end a regular shift.\nKeyboard: 1–3 to select, Q W E R for drinks.\nPractice has unlimited time and no strikes.")
	modal_button("GOT IT",close_modal,true);layout_modal()
func show_settings():
	modal_start("settings","Audio & graphics","Godot 4.8 • High-resolution real-time 3D\nSound effects")
	var slide=HSlider.new();slide.min_value=0;slide.max_value=1;slide.step=.05;slide.value=effects_volume
	slide.custom_minimum_size.y=34
	slide.value_changed.connect(func(val:float):effects_volume=val;save_settings())
	modal_content.add_child(slide)
	modal_button("GRAPHICS: "+("HIGH RESOLUTION" if high_detail else "PERFORMANCE"),toggle_quality)
	modal_button("DONE",close_modal,true);layout_modal()
func toggle_quality():
	high_detail=not high_detail
	view.msaa_3d=Viewport.MSAA_2X if high_detail else Viewport.MSAA_DISABLED
	world.stretch_shrink=1 if high_detail else 2
	lounge.set_quality(high_detail);save_settings();show_settings()
func close_modal():
	if overlay_kind=="settings" and shift.state=="paused":
		pause_panel();return
	overlay.hide();overlay_kind=""
func pause_shift():
	if shift.state!="playing":return
	shift.state="paused";pause_panel()
func pause_panel():
	modal_start("pause","PAUSED","Take a breath. Your customers can wait.")
	modal_button("RESUME SHIFT",resume_shift,true)
	modal_button("SETTINGS",show_settings)
	modal_button("MAIN MENU",show_menu);layout_modal()
func resume_shift():
	shift.state="playing";overlay.hide();overlay_kind=""
func show_menu():
	shift.state="menu";game_hud.hide();world.hide();view.render_target_update_mode=SubViewport.UPDATE_DISABLED;menu.show();overlay.hide();overlay_kind=""
	menu_best.text="PERSONAL BEST  ·  "+str(saved_best)
func start_game(mode:String,venue:int=0,carry:bool=false):
	shift.start(mode,venue,carry)
	lounge.clear_customers();lounge.set_venue(venue)
	world.show();view.render_target_update_mode=SubViewport.UPDATE_ALWAYS;game_hud.show();menu.hide();overlay.hide();overlay_kind=""
	layout()
	lounge.sync(shift,0)
	status.text="Choose a station, then match the drink."
	flash(ShiftState.VENUES[venue].tag)
	refresh()
func select_lane(lane:int):
	shift.select(lane);play_fx("select");refresh()
func serve_drink(drink:int):
	var result:String=shift.serve(drink)
	if result!="inactive":process_events()
	refresh()
func flash(text:String):
	toast.text=text;toast_time=1.65;toast.show()
func refresh():
	venue_caption.text=shift.mode.to_upper()
	venue_value.text=ShiftState.VENUES[shift.venue].name
	score_value.text="%06d"%shift.score
	var t:int=maxi(0,ceili(shift.remaining if shift.mode=="career" else shift.elapsed))
	time_value.text="%02d:%02d"%[floori(float(t)/60.0),t%60]
	misses_value.text="∞" if shift.mode=="practice" else "● ".repeat(shift.misses)+"○ ".repeat(maxi(0,3-shift.misses))
	combo_value.text="×"+str(maxi(1,shift.combo))
	for lane in range(3):
		var q:Array=shift.queues[lane]
		var b:Button=station_buttons[lane]
		var c:Color=CYAN
		var msg:String="Available"
		var ratio:float=0
		if not q.is_empty():
			var patron:Dictionary=q[0]
			if patron.ready:
				var d:Dictionary=ShiftState.DRINKS[patron.drink]
				msg=d.name;c=d.color;ratio=clampf(float(patron.patience)/float(patron.max),0.0,1.0)
			else:msg="Approaching..."
		b.text="STATION "+str(lane+1)+"\n"+msg
		b.add_theme_color_override("font_color",c if lane==shift.selected or ratio>0 else MUTED)
		b.add_theme_stylebox_override("normal",style(Color("#243e49") if lane==shift.selected else PANEL,CYAN if lane==shift.selected else BORDER,10))
		station_pointers[lane].value=ratio
		station_pointers[lane].add_theme_stylebox_override("fill",style(Color("#ff766c") if ratio<.3 else c,Color.TRANSPARENT,2))
	refresh_bubbles()
func refresh_bubbles():
	if not is_instance_valid(lounge) or not game_hud.visible:return
	var u:float=clampf(minf(size.x,size.y)/720.0,.75,2.1)
	for i in range(3):
		var tag:Panel=drink_bubbles[i]
		var q:Array=shift.queues[i]
		if q.is_empty() or not q[0].ready:
			tag.hide();continue
		var d:Dictionary=ShiftState.DRINKS[q[0].drink]
		var p:Vector2=lounge.order_point(i)
		var vs=Vector2(view.size)
		if vs.x<=0 or vs.y<=0:continue
		p=world.position+p*(world.size/vs)
		var bw:float=112*u;var bh:float=45*u
		var tx:float=clampf(p.x-bw*.5,world.position.x,world.position.x+world.size.x-bw)
		var ty:float=clampf(p.y-bh,world.position.y+8*u,world.position.y+world.size.y-bh)
		place(tag,tx,ty,bw,bh)
		var l:Label=bubble_texts[i];l.text=d.short;l.add_theme_color_override("font_color",d.color);font(l,15*u);place(l,3,1,bw-6,bh-10*u)
		var meter:ProgressBar=bubble_meters[i];meter.value=clampf(float(q[0].patience)/float(q[0].max),0,1);place(meter,8*u,bh-8*u,bw-16*u,4*u);meter.add_theme_stylebox_override("fill",style(d.color if meter.value>.3 else Color("#ff6868"),Color.TRANSPARENT,2))
		tag.show()
func process_events():
	for event in shift.events:
		match event.type:
			"serve":
				lounge.serve_animation(event.lane,event.drink);play_fx("serve")
				flash("+"+str(event.earn)+"  •  "+str(event.combo)+" ORDER STREAK" if event.combo>=3 else "+"+str(event.earn)+"  •  PERFECT ORDER")
				status.text="Keep the orders flowing!"
			"miss":
				play_fx("miss");flash("CUSTOMER LOST!")
			"wrong":
				play_fx("miss");flash("WRONG MIX!")
			"empty":
				play_fx("select");flash("NO ORDER YET")
			"end":
				show_result(event.win)
	shift.events.clear()
func show_result(win:bool):
	if shift.score>saved_best:
		saved_best=shift.score;save_settings()
	var advance:bool=win and shift.mode=="career" and shift.venue<2
	modal_start("result","SHIFT COMPLETE!" if win else "SHIFT OVER","SCORE  "+str(shift.score)+"\nDRINKS SERVED  "+str(shift.served)+"\nBEST COMBO  ×"+str(shift.top_combo)+"\nPERSONAL BEST  "+str(saved_best))
	if advance:modal_button("NEXT VENUE",start_game.bind(shift.mode,shift.venue+1,true),true)
	else:modal_button("PLAY AGAIN",start_game.bind(shift.mode,0,false),true)
	modal_button("MAIN MENU",show_menu);layout_modal()
func _process(delta:float):
	if preview_mode:return
	safe_refresh+=delta
	if safe_refresh>=.6:
		safe_refresh=0
		if safe_insets(size)!=last_safe or size!=previous_size:layout()
	if shift.state=="playing":
		shift.tick(minf(delta,.25))
		process_events()
		lounge.sync(shift,delta)
		refresh()
		if toast_time>0:toast_time-=delta
		else:toast.hide()
func _unhandled_key_input(event:InputEvent):
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode==KEY_ESCAPE:
			if shift.state=="playing":pause_shift()
			elif shift.state=="paused":resume_shift()
			elif overlay.visible:close_modal()
			get_viewport().set_input_as_handled()
		if shift.state=="playing":
			var keys=[KEY_1,KEY_2,KEY_3];var recipes=[KEY_Q,KEY_W,KEY_E,KEY_R]
			if event.keycode in keys:select_lane(keys.find(event.keycode))
			if event.keycode in recipes:serve_drink(recipes.find(event.keycode))
func _notification(what:int):
	if what==NOTIFICATION_APPLICATION_PAUSED and is_instance_valid(overlay) and shift.state=="playing":pause_shift()
	if what==NOTIFICATION_WM_GO_BACK_REQUEST and is_instance_valid(overlay):
		if shift.state=="playing":pause_shift()
		elif shift.state=="paused" or shift.state=="complete" or shift.state=="lost":show_menu()
		elif overlay.visible:close_modal()
		else:
			var t:int=Time.get_ticks_msec()
			if t-last_back<2000:get_tree().quit()
			last_back=t
func _load_save():
	var cfg=ConfigFile.new()
	if cfg.load("user://bartender-mayhem.cfg")==OK:
		saved_best=int(cfg.get_value("stats","best",0))
		effects_volume=float(cfg.get_value("audio","effects",.8))
		high_detail=bool(cfg.get_value("display","high",true))
func save_settings():
	var cfg=ConfigFile.new()
	cfg.set_value("stats","best",saved_best);cfg.set_value("audio","effects",effects_volume);cfg.set_value("display","high",high_detail)
	cfg.save("user://bartender-mayhem.cfg")
func setup_sound():
	for key in ["serve","miss","select"]:
		var p=AudioStreamPlayer.new();p.stream=make_fx(key);add_child(p);players[key]=p
func make_fx(kind:String)->AudioStreamWAV:
	var rate:int=48000
	var duration:float=.22 if kind=="serve" else .11
	var count:int=int(duration*rate)
	var wave=AudioStreamWAV.new();wave.format=AudioStreamWAV.FORMAT_16_BITS;wave.mix_rate=rate;wave.stereo=true
	var data=PackedByteArray();data.resize(count*4)
	var rand=RandomNumberGenerator.new();rand.seed=42
	for i in range(count):
		var t:float=float(i)/float(rate);var noise:float=rand.randf_range(-1.0,1.0);var v:float=0
		if kind=="serve":v=(sin(TAU*1460*t)*.14+sin(TAU*2191*t)*.09+sin(TAU*3770*t)*.05)*exp(-t*24.0)+noise*.08*exp(-t*80)
		elif kind=="miss":v=(sin(TAU*220*t)*.16+noise*.12)*exp(-t*38)
		else:v=sin(TAU*660*t)*.12*exp(-t*55)
		var a:int=roundi(clampf(v,-1,1)*32767)
		data.encode_s16(i*4,a);data.encode_s16(i*4+2,a)
	wave.data=data;return wave
func play_fx(key:String):
	if effects_volume<=0 or not players.has(key):return
	var p:AudioStreamPlayer=players[key];p.volume_db=linear_to_db(maxf(.001,effects_volume));p.play()
func run_smoke_test():
	preview_mode=true
	test_menu_layouts()
	start_game("career")
	for i in range(15):
		shift.tick(.2);lounge.sync(shift,.2);refresh()
	assert(shift.remaining<73.0)
	assert(shift.queues[0][0].ready)
	assert(shift.serve(shift.queues[0][0].drink)=="served")
	assert(shift.score>=100 and shift.served==1)
	process_events()
	pause_shift();assert(shift.state=="paused")
	resume_shift();assert(shift.state=="playing")
	show_settings();close_modal()
	start_game("practice",2)
	assert(shift.venue==2 and shift.mode=="practice")
	assert(safe_insets(Vector2(720,1280)).y>=64 if "--safe-preview" in OS.get_cmdline_user_args() else true)
	show_menu()
	print("PASS: Godot scene, safe areas, customer arrivals, shift, scoring, venue transition, settings, and pause.")
	get_tree().quit()
