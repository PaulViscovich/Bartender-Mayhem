extends Control

const INK=Color("#eef7fb")
const MUTED=Color("#a1b7c7")
const CYAN=Color("#55f0d3")
const AMBER=Color("#ffca79")
const BG=Color("#08111b")
const PANEL=Color("#111e2a")
const BORDER=Color("#344d60")
const TITLE_ART=preload("res://assets/title.webp")
var shift=ShiftState.new()
var world:SubViewportContainer
var view:SubViewport
var lounge:LoungeScene
var game_hud:Control
var menu:Control
var retro:RetroArcade
var modern:ModernLaneArcade
var modern_fill_required:bool=false
var retro_best:int=0
var retro_options:RetroOptionsScreen
var og_difficulty:int=2
var og_fill_required:bool=true
var og_options_in_run:bool=false
var venue_picker:Control
var venue_cards:Array[Button]=[]
var venue_names:Array[Label]=[]
var venue_styles:Array[Label]=[]
var venue_notes:Array[Label]=[]
var venue_stripes:Array[ColorRect]=[]
var picker_title:Label
var picker_sub:Label
var picker_back:Button
var picker_help:Button
var picker_info:Button
var selected_mode:String="career"
var overlay:Control
var modal_box:Panel
var modal_content:VBoxContainer
var menu_image:TextureRect
var menu_portrait_art:AtlasTexture
var menu_panel:ColorRect
var menu_brand:Label
var menu_logo:TextureRect
const BRAND_LOGO=preload("res://assets/pavsoftworks-logo.png")
const HELP_CONTENT=preload("res://scripts/help_content.gd")
const BRAND_MOTTO="Remember “It Ain’t Eazy Being Eazy”™"
var reference_origin:String=""
var reference_scroll:ScrollContainer
var reference_body:VBoxContainer
var help_tabs:Array[Button]=[]
var help_page:int=0
var menu_title:Label
var menu_pitch:Label
var menu_best:Label
var menu_actions:Array[Button]=[]
var menu_help:Button
var menu_info:Button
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
var mute_button:Button
var pause_marks:Array[ColorRect]=[]
var station_buttons:Array[Button]=[]
var station_pointers:Array[ProgressBar]=[]
var station_titles:Array[Label]=[]
var station_orders:Array[Label]=[]
var drink_titles:Array[Label]=[]
var drink_notes:Array[Label]=[]
var hud_scale:float=1.0
var drink_buttons:Array[Button]=[]
var drink_bubbles:Array[Panel]=[]
var bubble_texts:Array[Label]=[]
var bubble_meters:Array[ProgressBar]=[]
var status:Label
var toast:Label
var toast_time:float=0.0
var overlay_kind:String=""
var saved_best:int=0
var effects_volume:float=DEFAULT_EFFECTS_VOLUME
var music_volume:float=DEFAULT_MUSIC_VOLUME
var ambience_volume:float=DEFAULT_AMBIENCE_VOLUME
var muted:bool=false
var music_player:AudioStreamPlayer
var ambience_player:AudioStreamPlayer
var music_key:String=""
var track_streams:Dictionary={}
var venue_fx_streams:Dictionary={}
var high_detail:bool=true
var players:Dictionary={}
var audio_samples:Dictionary={}
var safe_refresh:float=0.0
var last_safe:Vector4=Vector4.ZERO
var previous_size:Vector2=Vector2.ZERO
var preview_path:String=""
var preview_mode:bool=false
# A fresh launch or a canceled/expired confirmation must never count as a first press.
const EXIT_CONFIRM_MS:int=3000
const SAFE_AREA_POLL_SECONDS:=.6
const SAFE_AREA_REFERENCE_PX:=720.0
const SAFE_AREA_MIN_SCALE:=.8
const SAFE_AREA_MAX_SCALE:=2.0
const PORTRAIT_SAFE_TOP_PX:=64.0
const PORTRAIT_SAFE_BOTTOM_PX:=26.0
const LANDSCAPE_SAFE_TOP_PX:=39.0
const LANDSCAPE_SAFE_BOTTOM_PX:=14.0
const SAVE_FILENAME:="bartender-mayhem.cfg"
const SAVE_PATH:="user://"+SAVE_FILENAME
const DEFAULT_MUSIC_VOLUME:=.65
const DEFAULT_EFFECTS_VOLUME:=.8
const DEFAULT_AMBIENCE_VOLUME:=.28
# Ordered preparation pipeline. The warm scene stages only run during downtime.
enum PrepStage { WALL_ART, PATRON_A, PATRON_B, MUSIC, SERVE_EFFECT, AMBIENCE, WARM_SCENE, FINISH_WARM, COMPLETE }
const PREP_INITIAL_DELAY_SECONDS:=.35
const PREP_LOADING_FRAME_SECONDS:=.08
const PREP_PLAY_INTERVAL_SECONDS:=.16
const PREP_INTERMISSION_INTERVAL_SECONDS:=.04
const PREP_MENU_INTERVAL_SECONDS:=.12
const PREP_MENU_RETRY_SECONDS:=.25
const PREP_PLAY_START_SECONDS:=1.0
const LOADING_METER_HEIGHT_PX:=12.0
var exit_deadline:int=0
var exit_notice:Panel
var exit_message:Label
var bg_rect:ColorRect
# A small, frame-budgeted preparation queue. Asset reads happen one at a
# time; the second complete 3D world is built/rendered only during downtime.
var prep_index:int=-1
var prep_step:int=PrepStage.WALL_ART
var prep_delay:float=PREP_INITIAL_DELAY_SECONDS
var pending_start:Dictionary={}
var prep_meter:ProgressBar

func _ready():
	_load_save()
	bg_rect=ColorRect.new();bg_rect.color=BG;bg_rect.mouse_filter=Control.MOUSE_FILTER_IGNORE;add_child(bg_rect)
	world=SubViewportContainer.new();world.stretch=true;world.mouse_filter=Control.MOUSE_FILTER_STOP;world.gui_input.connect(_on_world_input);add_child(world)
	view=SubViewport.new();view.own_world_3d=true;view.render_target_update_mode=SubViewport.UPDATE_ALWAYS;view.msaa_3d=Viewport.MSAA_2X if high_detail else Viewport.MSAA_DISABLED
	world.add_child(view)
	# The retired order-matcher's 3D room is not used by real menus or
	# modern/OG play. Instantiate it only when its regression path is used.
	if "--smoke-test" in OS.get_cmdline_user_args():ensure_legacy_lounge()
	build_hud()
	build_menu()
	build_venue_picker()
	build_modern()
	build_retro()
	build_retro_options()
	build_overlay()
	build_exit_notice()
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
	if "--preparation-test" in args:
		run_preparation_test();return
	if preview_path!="":
		preview_mode=true
		if "--retro-preview" in args:
			start_retro()
			retro.simulate=true
			for a in args:
				if a.begins_with("--og-venue="):
					retro.game.wave=[1,4,7,10][clampi(int(a.trim_prefix("--og-venue=")),0,3)]
					retro.game.start_wave(true)
			if "--shell-preview" in args or "--cup-bonus-preview" in args:
				preview_venue_bonus(retro,"--shell-preview" in args)
			else:
				retro.game.select_lane(1)
				retro.game.begin_pour()
				for _i in range(4):retro.game.tick(.12)
				retro.game.release_pour()
				for _i in range(3):retro.game.tick(.12)
			retro.refresh()
		elif "--og-options-preview" in args:show_og_options()
		elif "--venue-picker-preview" in args:show_venues("practice")
		elif "--settings-preview" in args:show_settings()
		elif "--info-preview" in args:show_info()
		elif "--help-preview" in args:
			show_help()
			if "--og-help" in args:set_help_page(2)
			elif "--modern-help" in args:set_help_page(1)
		elif "--exit-preview" in args:request_menu_exit(Time.get_ticks_msec())
		elif not "--menu-preview" in args:
			var venue:int=0
			for a in args:
				if a.begins_with("--venue="):venue=clampi(int(a.trim_prefix("--venue=")),0,ShiftState.VENUES.size()-1)
			start_modern("career",venue)
			var mstate:ModernLaneState=modern.game
			var mboard:ModernLaneBoard=modern.board
			modern.simulate=true
			if "--shell-preview" in args or "--cup-bonus-preview" in args:
				preview_venue_bonus(modern,"--shell-preview" in args)
			else:
				for i in range(11):
					mstate.tick(.12);mboard.sync_scene(.12)
				if "--row-visibility-preview" in args:
					mstate.guests.clear();mstate.departing.clear()
					mstate.spawn_guest(0,.28);mstate.spawn_guest(0,.72)
					for lane in range(1,4):mstate.spawn_guest(lane,.45+.10*lane)
					mstate.select_lane(1)
					mboard.sync_scene(0.)
				if "--collectibles-preview" in args:
					mstate.cups.append({"lane":1,"x":.36})
					mstate.returns.append({"lane":2,"x":.58,"tip":false})
					mstate.tips.append({"lane":0,"x":.48,"ttl":5.})
					mstate.tips.append({"lane":3,"x":.32,"ttl":5.})
				elif "--patron-sip-preview" in args:
					mstate.guests[1].x=.44;mstate.guests[1].phase="drink";mstate.guests[1].drink_left=.42
				elif "--patron-reaction-preview" in args:
					mstate.guests[1].x=.35;mstate.guests[1].target=.78;mstate.guests[1].phase="push"
				else:
					mstate.cups.append({"lane":1,"x":.36})
					mstate.returns.append({"lane":2,"x":.58,"tip":false})
				for i in range(6):
					if "--patron-walk-preview" in args:mstate.tick(.08)
					mboard.sync_scene(.08)
			modern.refresh()
			preview_mode=true
		await get_tree().process_frame
		await get_tree().process_frame
		await RenderingServer.frame_post_draw
		var img=get_viewport().get_texture().get_image()
		img.save_png(preview_path)
		get_tree().quit()
func preview_venue_bonus(arcade:RetroArcade,shell:bool):
	var r:RetroRushState=arcade.game
	while r.room_index()==r.next_room_index():r.advance_wave()
	r.bonus_round_index=0 if shell else 1
	end_round_for_test(r)
	for i in range(11):r.tick(.2)
	if shell:
		assert(r.in_shell_bonus())
		for i in range(23):r.tick(.1)
		arcade.refresh()
		return
	assert(r.state=="bonus")
	for i in range(25):
		if not r.returns.is_empty():r.select_lane(r.returns[0].lane)
		r.tick(.1)
	arcade.refresh()
	if arcade is ModernLaneArcade:(arcade.board as ModernLaneBoard).sync_scene(0.)
func ensure_legacy_lounge():
	if is_instance_valid(lounge):return
	lounge=LoungeScene.new();view.add_child(lounge)
	lounge.set_quality(high_detail)
func style(color:Color,edge:Color=BORDER,radius:int=10)->StyleBoxFlat:
	var b=StyleBoxFlat.new()
	b.bg_color=color;b.border_color=edge;b.set_border_width_all(1);b.set_corner_radius_all(radius);b.set_content_margin_all(8)
	return b
func meter_style(color:Color,radius:int=4)->StyleBoxFlat:
	var b=StyleBoxFlat.new();b.bg_color=color;b.set_corner_radius_all(radius);b.set_content_margin_all(0)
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
	pause_button=button("",pause_shift);pause_button.tooltip_text="Pause";header.add_child(pause_button)
	mute_button=button("MUTE",toggle_mute);header.add_child(mute_button);update_mute_button()
	for i in range(2):
		var mark=ColorRect.new();mark.color=INK;mark.mouse_filter=Control.MOUSE_FILTER_IGNORE
		pause_button.add_child(mark);pause_marks.append(mark)
	footer=Panel.new();footer.add_theme_stylebox_override("panel",style(Color("#0b1520"),Color("#264653"),0));game_hud.add_child(footer)
	for i in range(3):
		# Child labels and a dedicated bottom meter remain inside the full
		# clickable station card. Nothing is drawn over the order lettering.
		var b=button("",select_lane.bind(i))
		footer.add_child(b);station_buttons.append(b)
		var title=text_label("STATION "+str(i+1),17,INK,HORIZONTAL_ALIGNMENT_CENTER)
		b.add_child(title);station_titles.append(title)
		var order=text_label("Approaching...",20,MUTED,HORIZONTAL_ALIGNMENT_CENTER)
		b.add_child(order);station_orders.append(order)
		var meter=ProgressBar.new()
		meter.max_value=1;meter.show_percentage=false;meter.mouse_filter=Control.MOUSE_FILTER_IGNORE
		meter.add_theme_stylebox_override("background",meter_style(Color("#273747")))
		meter.add_theme_stylebox_override("fill",meter_style(CYAN))
		b.add_child(meter);station_pointers.append(meter)
		var tag=Panel.new();tag.mouse_filter=Control.MOUSE_FILTER_STOP;tag.gui_input.connect(_on_bubble_input.bind(i));tag.add_theme_stylebox_override("panel",style(Color("#07131ef5"),BORDER,10));game_hud.add_child(tag)
		var txt=text_label("",18,INK,HORIZONTAL_ALIGNMENT_CENTER);tag.add_child(txt)
		var p=ProgressBar.new();p.max_value=1;p.show_percentage=false;p.mouse_filter=Control.MOUSE_FILTER_IGNORE;p.add_theme_stylebox_override("background",meter_style(Color("#314458"),3));p.add_theme_stylebox_override("fill",meter_style(CYAN,3));tag.add_child(p)
		drink_bubbles.append(tag);bubble_texts.append(txt);bubble_meters.append(p)
	for i in range(4):
		var d:Dictionary=ShiftState.DRINKS[i]
		var b=button("",serve_drink.bind(i))
		b.add_theme_stylebox_override("normal",style(Color("#192936"),d.color.darkened(.45),12))
		b.add_theme_stylebox_override("hover",style(Color("#2b3d49"),d.color,12))
		b.add_theme_stylebox_override("pressed",style(Color("#354e51"),d.color,12))
		footer.add_child(b);drink_buttons.append(b)
		var title=text_label(str(d.name),21,d.color,HORIZONTAL_ALIGNMENT_CENTER)
		var note=text_label(str(d.note),16,MUTED,HORIZONTAL_ALIGNMENT_CENTER)
		b.add_child(title);b.add_child(note);drink_titles.append(title);drink_notes.append(note)
	status=text_label("Select a station when the customer arrives.",17,INK,HORIZONTAL_ALIGNMENT_CENTER)
	status.add_theme_color_override("font_shadow_color",Color.BLACK)
	status.add_theme_constant_override("shadow_offset_x",1);status.add_theme_constant_override("shadow_offset_y",2)
	game_hud.add_child(status)
	toast=text_label("",30,AMBER,HORIZONTAL_ALIGNMENT_CENTER)
	toast.add_theme_color_override("font_shadow_color",Color.BLACK)
	toast.add_theme_constant_override("shadow_offset_x",2);toast.add_theme_constant_override("shadow_offset_y",3)
	game_hud.add_child(toast)
func build_menu():
	menu=Control.new();menu.mouse_filter=Control.MOUSE_FILTER_IGNORE;add_child(menu)
	menu_portrait_art=AtlasTexture.new();menu_portrait_art.atlas=TITLE_ART;menu_portrait_art.filter_clip=true
	menu_image=TextureRect.new();menu_image.texture=TITLE_ART;menu_image.expand_mode=TextureRect.EXPAND_IGNORE_SIZE;menu_image.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_COVERED;menu_image.mouse_filter=Control.MOUSE_FILTER_IGNORE;menu.add_child(menu_image)
	menu_panel=ColorRect.new();menu_panel.color=Color("#061019e9");menu_panel.mouse_filter=Control.MOUSE_FILTER_IGNORE;menu.add_child(menu_panel)
	menu_brand=text_label("PAVSOFTWORKS  /  ARCADE",18,CYAN);menu.add_child(menu_brand)
	menu_logo=TextureRect.new();menu_logo.texture=BRAND_LOGO;menu_logo.expand_mode=TextureRect.EXPAND_IGNORE_SIZE;menu_logo.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED;menu_logo.mouse_filter=Control.MOUSE_FILTER_IGNORE;menu.add_child(menu_logo)
	menu_title=text_label("LAST CALL",86,INK);menu_title.add_theme_color_override("font_shadow_color",Color("#000000b0"));menu_title.add_theme_constant_override("shadow_offset_y",5);menu.add_child(menu_title)
	menu_pitch=text_label("Four counters. One bartender.\nZero room for mistakes.",20,INK);menu.add_child(menu_pitch)
	menu_actions.append(button("LEVEL RUSH",show_venues.bind("career"),true))
	menu_actions.append(button("ENDLESS RUSH",show_venues.bind("endless")))
	menu_actions.append(button("PRACTICE",show_venues.bind("practice")))
	var og=button("OG ARCADE",show_og_options)
	og.add_theme_stylebox_override("normal",style(Color("#261d32"),AMBER.darkened(.25)))
	og.add_theme_stylebox_override("hover",style(Color("#3f2947"),AMBER))
	og.add_theme_color_override("font_color",AMBER)
	menu_actions.append(og)
	for b in menu_actions:menu.add_child(b)
	menu_help=button("HOW TO PLAY",show_help);menu.add_child(menu_help)
	menu_info=button("INFO",show_info);menu.add_child(menu_info)
	menu_settings=button("SETTINGS",show_settings);menu.add_child(menu_settings)
	menu_best=text_label("",18,AMBER);menu.add_child(menu_best)
func build_venue_picker():
	venue_picker=Control.new();add_child(venue_picker)
	var bg=ColorRect.new();bg.color=BG;bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT);bg.mouse_filter=Control.MOUSE_FILTER_IGNORE;venue_picker.add_child(bg)
	picker_title=text_label("CHOOSE A VENUE",37,CYAN);venue_picker.add_child(picker_title)
	picker_sub=text_label("Choose your shift",19,MUTED);venue_picker.add_child(picker_sub)
	picker_back=button("BACK",show_menu);venue_picker.add_child(picker_back)
	picker_help=button("HELP",show_help);venue_picker.add_child(picker_help)
	picker_info=button("INFO",show_info);venue_picker.add_child(picker_info)
	for i in range(ShiftState.VENUES.size()):
		var v:Dictionary=ShiftState.VENUES[i]
		var card:Button=button("",choose_venue.bind(i))
		card.add_theme_stylebox_override("normal",style(v.wall.darkened(.46),v.accent.darkened(.22),15))
		card.add_theme_stylebox_override("hover",style(v.wall.lightened(.1),v.accent,15))
		venue_picker.add_child(card);venue_cards.append(card)
		var stripe=ColorRect.new();stripe.color=v.accent;stripe.mouse_filter=Control.MOUSE_FILTER_IGNORE;card.add_child(stripe);venue_stripes.append(stripe)
		var nam=text_label(v.name,25,INK);card.add_child(nam);venue_names.append(nam)
		var music=text_label(v.music,17,v.accent);card.add_child(music);venue_styles.append(music)
		var desc=text_label(v.description,16,MUTED);card.add_child(desc);venue_notes.append(desc)
	venue_picker.hide()
func show_venues(mode:String):
	clear_exit_confirmation()
	selected_mode=mode
	if mode!="practice":
		request_modern(mode,0);return
	picker_sub.text="PRACTICE  •  Select any venue"
	menu.hide();overlay.hide();venue_picker.show();layout()
	play_music("menu")
func choose_venue(index:int):
	request_modern(selected_mode,index)
func layout_picker(area:Rect2,portrait:bool,u:float):
	place(venue_picker,0,0,size.x,size.y)
	var pad:float=maxf(8,18*u)
	var gap:float=maxf(5,12*u)
	var head:float=minf(82*u,area.size.y*.16)
	var backw:float=minf(115*u,area.size.x*.23)
	var x:float=area.position.x+pad
	var y:float=area.position.y+pad
	var w:float=area.size.x-2*pad
	fit_menu_font(picker_title,34*u,w-backw-gap);place(picker_title,x,y,w-backw-gap,head*.60)
	fit_menu_font(picker_sub,17*u,w-backw-gap);place(picker_sub,x,y+head*.60,w-backw-gap,head*.40)
	font(picker_back,19*u);place(picker_back,x+w-backw,y,backw,head*.90)
	var cols:int=2 if portrait else 4
	var rows:int=4 if portrait else 2
	var cw:float=(w-(cols-1)*gap)/cols
	var foot:float=maxf(30.,42*u)
	var fw:float=(w-gap)*.5
	var fy:float=area.end.y-pad-foot
	place(picker_help,x,fy,fw,foot);place(picker_info,x+fw+gap,fy,fw,foot)
	for b in [picker_help,picker_info]:fit_menu_font(b,18*u,fw)
	var ch:float=(area.size.y-2*pad-head-2*gap-foot-(rows-1)*gap)/rows
	for i in range(venue_cards.size()):
		var card:Button=venue_cards[i]
		place(card,x+(i%cols)*(cw+gap),y+head+gap+floori(float(i)/cols)*(ch+gap),cw,ch)
		var inset:float=maxf(7,12*u)
		place(venue_stripes[i],inset,inset,cw-2*inset,maxf(3,5*u))
		var top:float=inset+maxf(3,5*u)+maxf(3,6*u)
		var spare:float=ch-top-inset
		var nam:Label=venue_names[i]
		var music:Label=venue_styles[i]
		var desc:Label=venue_notes[i]
		fit_menu_font(nam,24*u,cw-2*inset);fit_menu_font(music,17*u,cw-2*inset)
		fit_menu_font(desc,14*u,cw-2*inset)
		var nh:float=maxf(nam.get_combined_minimum_size().y,minf(spare*.36,34*u))
		var mh:float=maxf(music.get_combined_minimum_size().y,minf(spare*.31,27*u))
		place(nam,inset,top,cw-2*inset,nh);place(music,inset,top+nh,cw-2*inset,mh)
		desc.visible=spare-nh-mh>=desc.get_combined_minimum_size().y
		if desc.visible:place(desc,inset,top+nh+mh,cw-2*inset,spare-nh-mh)
func build_modern():
	modern=ModernLaneArcade.new();add_child(modern)
	modern.pause_requested.connect(pause_modern)
	modern.mute_requested.connect(toggle_mute)
	modern.game_ended.connect(func(_points:int):show_modern_result(false))
	modern.campaign_complete.connect(func(_points:int):show_modern_result(true))
	modern.cue_requested.connect(play_modern_fx)
	modern.venue_changed.connect(modern_venue_changed)
	modern.set_muted(muted)
	modern.set_quality(high_detail)

func reset_preparation(index:int):
	var board:ModernLaneBoard=modern.board
	board.discard_staged()
	prep_index=index;prep_step=PrepStage.WALL_ART;prep_delay=0.

func request_modern(mode:String,index:int=0):
	# Smoke tests exercise synchronous simulation transitions. The real
	# entry points wait for the visible menu/loading frame and warm scene.
	if preview_mode:
		start_modern(mode,index);return
	if not pending_start.is_empty():return
	var board:ModernLaneBoard=modern.board
	var track:String=ShiftState.VENUES[index].track
	if board.scene_prepared(index) and track_streams.has(track) and track_streams.has("fx_"+track) and track_streams.has("ambience"):
		start_modern(mode,index);return
	# End any previous finished run so it cannot score while loading.
	modern.end_run()
	pending_start={"mode":mode,"index":index}
	if prep_index!=index:reset_preparation(index)
	elif prep_step>=PrepStage.WARM_SCENE:prep_step=PrepStage.WARM_SCENE
	# Give the browser/phone time to present the overlay BEFORE work.
	prep_delay=PREP_LOADING_FRAME_SECONDS
	modal_start("loading","OPENING THE BAR",ShiftState.VENUES[index].name+" • Preparing graphics and sound")
	prep_meter=ProgressBar.new()
	prep_meter.min_value=0;prep_meter.max_value=PrepStage.COMPLETE;prep_meter.value=prep_step
	prep_meter.show_percentage=false;prep_meter.custom_minimum_size.y=LOADING_METER_HEIGHT_PX
	modal_content.add_child(prep_meter)
	layout_modal()

func prepare_step(index:int,allow_scene:bool):
	var board:ModernLaneBoard=modern.board
	if prep_index!=index:reset_preparation(index)
	if prep_step>=PrepStage.COMPLETE:return
	if prep_step>=PrepStage.WARM_SCENE and not allow_scene:return
	match prep_step:
		PrepStage.WALL_ART,PrepStage.PATRON_A,PrepStage.PATRON_B:board.preload_art(index,prep_step)
		PrepStage.MUSIC:get_track(ShiftState.VENUES[index].track)
		PrepStage.SERVE_EFFECT:get_track("fx_"+ShiftState.VENUES[index].track,false)
		PrepStage.AMBIENCE:get_track("ambience")
		PrepStage.WARM_SCENE:board.begin_scene_warm(index)
		PrepStage.FINISH_WARM:board.finish_scene_warm(index)
	prep_step+=1
	if is_instance_valid(prep_meter) and overlay_kind=="loading":prep_meter.value=prep_step

func tick_preparation(delta:float):
	var board:ModernLaneBoard=modern.board
	if not pending_start.is_empty():
		if overlay_kind!="loading":
			pending_start.clear();reset_preparation(-1);return
		prep_delay-=delta
		if prep_delay>0:return
		var index:int=pending_start.index
		prepare_step(index,true)
		# Always leave at least one process/render cycle between steps.
		prep_delay=0.
		if prep_step>=PrepStage.COMPLETE:
			var mode:String=pending_start.mode
			pending_start.clear()
			start_modern(mode,index)
		return
	if modern.active and not modern.suspended:
		var state:ModernLaneState=modern.game
		if state.mode=="practice" or state.state not in ["playing","between","bonus","bonus_clear","shell"]:return
		if state.clock<PREP_PLAY_START_SECONDS:return
		var next:int=state.next_venue_index()
		if prep_index!=next:reset_preparation(next)
		prep_delay-=delta
		if prep_delay>0:return
		# While playing, only load one asset at a time. The room and
		# warm draw run in the existing two-second level-clear break.
		var stage_next_room:bool=state.venue_bonus_next() or state.in_cup_bonus() or state.in_shell_bonus()
		prepare_step(next,stage_next_room)
		prep_delay=PREP_INTERMISSION_INTERVAL_SECONDS if stage_next_room else PREP_PLAY_INTERVAL_SECONDS
	elif shift.state=="menu" and menu.visible and not overlay.visible:
		if prep_index!=0 or (prep_step>=PrepStage.COMPLETE and not board.scene_prepared(0)):
			reset_preparation(0);prep_delay=PREP_PLAY_INTERVAL_SECONDS
		prep_delay-=delta
		if prep_delay>0:return
		prepare_step(0,true)
		prep_delay=PREP_MENU_INTERVAL_SECONDS

func start_modern(mode:String,index:int=0):
	clear_exit_confirmation()
	if is_instance_valid(retro):retro.end_run()
	shift.state="modern"
	world.hide();view.render_target_update_mode=SubViewport.UPDATE_DISABLED;game_hud.hide()
	menu.hide();venue_picker.hide();overlay.hide();overlay_kind=""
	modern.simulate=preview_mode
	modern.start_modern(mode,index,saved_best,modern_fill_required,high_detail)
	modern.set_muted(muted)
	modern_venue_changed(index)
	start_ambience()
	# Menu layout already sized the hidden modern board. Avoid recomputing
	# every menu/picker/legacy/OG font metric at the point of the click.
	if size!=previous_size or safe_insets(size)!=last_safe:layout()
func modern_venue_changed(index:int):
	play_music(ShiftState.VENUES[index].track)
func pause_modern():
	if not modern.active or modern.suspended:return
	modern.suspended=true;modern.cancel_controls()
	if is_instance_valid(ambience_player):ambience_player.stream_paused=true
	modern_pause_panel()
func modern_pause_panel():
	modal_start("modern_pause","SHIFT PAUSED","Move between counters and catch the returning glasses.")
	modal_button("RESUME SHIFT",resume_modern,true)
	modal_button("SERVING: "+("HOLD TO FILL" if modern_fill_required else "INSTANT SERVE"),toggle_modern_fill)
	modal_button("AUDIO & GRAPHICS",show_settings)
	modal_button("MAIN MENU",show_menu);modal_reference_actions();layout_modal()
func resume_modern():
	if not modern.active or modern.game.state in ["lost","complete"]:return
	modern.suspended=false;overlay.hide();overlay_kind=""
	if is_instance_valid(ambience_player):ambience_player.stream_paused=false
func toggle_modern_fill():
	modern_fill_required=not modern_fill_required
	modern.game.configure_options(RetroRushState.DEFAULT_DIFFICULTY,modern_fill_required);modern.refresh();save_settings();modern_pause_panel()
func show_modern_result(_win:bool):
	var run:ModernLaneState=modern.game
	saved_best=maxi(saved_best,run.score);save_settings();stop_ambience()
	var headline:String="SHIFT OVER"
	modal_start("modern_result",headline,"LEVEL  "+str(run.wave)+"  •  CIRCUIT  "+str(run.loop_index()+1)+"\nSCORE  "+str(run.score)+"\nBEST  "+str(saved_best)+"\nDRINKS  "+str(run.served)+"   •   GLASSES CAUGHT  "+str(run.caught))
	modal_button("PLAY AGAIN",request_modern.bind(run.mode,run.first_venue),true)
	modal_button("MAIN MENU",show_menu);modal_reference_actions();layout_modal()
func play_modern_fx(key:String):
	if muted or effects_volume<=0:return
	var run:ModernLaneState=modern.game
	if key in ["pour","service"]:
		var p:AudioStreamPlayer=players["serve"]
		var stream:AudioStream=get_track("fx_"+ShiftState.VENUES[run.venue].track,false)
		p.stream=stream if stream!=null else make_fx("serve")
		if key=="pour":p.play()
	elif key=="catch":play_retro_fx("retro_catch")
	elif key=="fail":play_fx("miss")
func build_retro():
	retro=RetroArcade.new()
	add_child(retro)
	retro.pause_requested.connect(pause_retro)
	retro.mute_requested.connect(toggle_mute)
	retro.game_ended.connect(show_retro_result)
	retro.cue_requested.connect(play_retro_fx)
	retro.set_muted(muted)
func build_retro_options():
	retro_options=RetroOptionsScreen.new();add_child(retro_options)
	retro_options.changed.connect(apply_og_options)
	retro_options.play_requested.connect(confirm_og_options)
	retro_options.back_requested.connect(back_og_options)
	retro_options.help_requested.connect(show_help)
	retro_options.info_requested.connect(show_info)
func show_og_options():
	clear_exit_confirmation()
	og_options_in_run=retro.active and retro.game.state!="lost"
	if og_options_in_run:
		retro.suspended=true;retro.cancel_controls()
	menu.hide();overlay.hide();overlay_kind=""
	retro_options.show_page(og_difficulty,og_fill_required,og_options_in_run)
	layout()
func apply_og_options(difficulty:int,fill_required:bool):
	og_difficulty=clampi(difficulty,0,RetroRushState.DIFFICULTIES.size()-1)
	og_fill_required=fill_required
	if is_instance_valid(retro):
		retro.game.configure_options(og_difficulty,og_fill_required);retro.refresh()
	save_settings()
func confirm_og_options():
	retro_options.hide()
	if og_options_in_run:resume_retro()
	else:start_retro()
func back_og_options():
	retro_options.hide()
	if og_options_in_run:retro_pause_panel()
	else:show_menu()
func start_retro():
	clear_exit_confirmation()
	pending_start.clear()
	if is_instance_valid(modern):modern.end_run();reset_preparation(-1)
	retro_options.hide()
	shift.state="retro"
	world.hide();view.render_target_update_mode=SubViewport.UPDATE_DISABLED
	game_hud.hide();menu.hide();venue_picker.hide();overlay.hide();overlay_kind=""
	stop_ambience()
	play_music("retro")
	retro.simulate=preview_mode
	retro.game.configure_options(og_difficulty,og_fill_required)
	retro.start_run(retro_best)
	retro.set_muted(muted)
	layout()
func pause_retro():
	if not retro.active or retro.game.state=="lost":return
	retro.suspended=true
	retro.cancel_controls()
	retro_pause_panel()
func retro_pause_panel():
	modal_start("retro_pause","OG ARCADE PAUSED","Hold SERVE until full, then release." if og_fill_required else "Tap Serve to send a full drink.")
	modal_button("RESUME",resume_retro,true)
	modal_button("OG OPTIONS",show_og_options)
	modal_button("AUDIO & GRAPHICS",show_settings)
	modal_button("MAIN MENU",show_menu);modal_reference_actions();layout_modal()
func resume_retro():
	if not retro.active or retro.game.state=="lost":return
	retro.suspended=false;overlay.hide();overlay_kind=""
func show_retro_result(points:int):
	retro_best=maxi(retro_best,points)
	save_settings()
	modal_start("retro_result","SHIFT OVER","SCORE  "+str(points)+"\nBEST  "+str(retro_best)+"\nWAVES REACHED  "+str(retro.game.wave)+"\nDRINKS SERVED  "+str(retro.game.served)+"  •  EMPTIES CAUGHT  "+str(retro.game.caught))
	modal_button("PLAY AGAIN",start_retro,true)
	modal_button("MAIN MENU",show_menu);modal_reference_actions();layout_modal()
func play_retro_fx(key:String):
	if muted or effects_volume<=0:return
	if players.has(key):
		var p:AudioStreamPlayer=players[key]
		p.play()
func build_overlay():
	overlay=Control.new();overlay.mouse_filter=Control.MOUSE_FILTER_STOP;add_child(overlay)
	var shade=ColorRect.new();shade.color=Color("#050b14df");shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT);overlay.add_child(shade)
	modal_box=Panel.new();modal_box.add_theme_stylebox_override("panel",style(Color("#162635"),Color("#40757d"),18));overlay.add_child(modal_box)
	modal_content=VBoxContainer.new();modal_content.add_theme_constant_override("separation",7);modal_box.add_child(modal_content)
	overlay.hide()
func build_exit_notice():
	exit_notice=Panel.new()
	exit_notice.mouse_filter=Control.MOUSE_FILTER_IGNORE
	exit_notice.z_index=100
	var box=style(Color("#111d29"),AMBER,12)
	box.set_border_width_all(2)
	box.shadow_color=Color("#000000a0");box.shadow_size=6
	exit_notice.add_theme_stylebox_override("panel",box)
	add_child(exit_notice)
	exit_message=text_label("Press Back again to exit Last Call\nWithin 3 seconds",24,INK,HORIZONTAL_ALIGNMENT_CENTER)
	exit_notice.add_child(exit_message)
	exit_notice.hide()

func layout_exit_notice(area:Rect2,u:float):
	if not is_instance_valid(exit_notice):return
	var margin:float=12*u
	var w:float=maxf(1,minf(area.size.x-2*margin,560*u))
	fit_hud_font(exit_message,25*u,w-20*u,["Press Back again to exit Last Call","Within 3 seconds"])
	var h:float=maxf(67*u,exit_message.get_combined_minimum_size().y+18*u)
	place(exit_notice,area.position.x+(area.size.x-w)*.5,area.end.y-h-margin,w,h)
	place(exit_message,10*u,8*u,w-20*u,h-16*u)

func clear_exit_confirmation():
	exit_deadline=0
	if is_instance_valid(exit_notice):exit_notice.hide()

func expire_exit_confirmation(now:int):
	if exit_deadline>0 and (now>=exit_deadline or not menu.visible or overlay.visible or venue_picker.visible):
		clear_exit_confirmation()

func request_menu_exit(now:int)->bool:
	# Only two consecutive presses on the actual home screen can exit.
	if not is_instance_valid(exit_notice) or not menu.visible or overlay.visible or venue_picker.visible:
		clear_exit_confirmation()
		return false
	if exit_deadline>0 and now<exit_deadline:
		clear_exit_confirmation()
		return true
	exit_deadline=now+EXIT_CONFIRM_MS
	exit_notice.show()
	return false

func _input(event:InputEvent):
	# Tapping a menu action (or anywhere else) cancels the pending exit.
	if exit_deadline>0 and _is_tap_press(event):clear_exit_confirmation()

func safe_insets(sz:Vector2)->Vector4:
	var simulate:bool="--safe-preview" in OS.get_cmdline_user_args() or preview_path!=""
	var mobile:bool=OS.get_name()=="Android" or OS.get_name()=="iOS"
	if not mobile and not simulate:return Vector4.ZERO
	var scale:float=clampf(minf(sz.x,sz.y)/SAFE_AREA_REFERENCE_PX,SAFE_AREA_MIN_SCALE,SAFE_AREA_MAX_SCALE)
	var portrait:bool=sz.y>sz.x
	var inset=Vector4(0,(PORTRAIT_SAFE_TOP_PX if portrait else LANDSCAPE_SAFE_TOP_PX)*scale,0,(PORTRAIT_SAFE_BOTTOM_PX if portrait else LANDSCAPE_SAFE_BOTTOM_PX)*scale)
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
	layout_hud(Rect2(sl,st,w,h),portrait,u)
	# Shared menu layout is measured from actual font metrics, not fixed title offsets.
	layout_menu(Rect2(sl,st,w,h),portrait,u)
	layout_picker(Rect2(sl,st,w,h),portrait,u)
	if is_instance_valid(retro):retro.layout_in(Rect2(sl,st,w,h),sz)
	if is_instance_valid(modern):modern.layout_in(Rect2(sl,st,w,h),sz)
	if is_instance_valid(retro_options):retro_options.layout_in(Rect2(sl,st,w,h),sz)
	layout_modal()
	layout_exit_notice(Rect2(sl,st,w,h),u)
	refresh_bubbles()
func fit_hud_font(c:Control,requested:float,width:float,samples:Array=[]):
	var face:Font=c.get_theme_font("font")
	var n:int=maxi(11,roundi(requested))
	var strings:Array=samples if not samples.is_empty() else [c.text]
	for value in strings:
		while n>11 and face.get_string_size(str(value),HORIZONTAL_ALIGNMENT_LEFT,-1,n).x>width-2.0:
			n-=1
	font(c,n)
func hud_label_height(c:Label,desired:float)->float:
	return maxf(desired,c.get_theme_font("font").get_height(c.get_theme_font_size("font_size"))+2.0)
func layout_hud(area:Rect2,portrait:bool,u:float):
	var w:float=area.size.x
	var h:float=area.size.y
	var sl:float=area.position.x
	var st:float=area.position.y
	var q:float=maxf(.4,minf(u,h/575.0))
	hud_scale=q
	var gap:float=maxf(6,10*q)
	var pad:float=maxf(6,9*q)
	var sw:float=(w-2*gap-2*pad)/3.0
	var drink_cols:int=2 if portrait else 4
	var drink_rows:int=4/drink_cols
	var rw:float=(w-float(drink_cols-1)*gap-2*pad)/float(drink_cols)
	var station_title_h:float=0
	var station_order_h:float=0
	var drink_title_h:float=0
	var drink_note_h:float=0
	var order_samples:Array=["Approaching...","Available","Citrus Fizz","Berry Rush","Blue Wave","Mint Spark"]
	for i in range(3):
		fit_hud_font(station_titles[i],17*q,sw-2*pad)
		fit_hud_font(station_orders[i],22*q,sw-2*pad,order_samples)
		station_title_h=maxf(station_title_h,hud_label_height(station_titles[i],23*q))
		station_order_h=maxf(station_order_h,hud_label_height(station_orders[i],27*q))
	for i in range(4):
		fit_hud_font(drink_titles[i],22*q,rw-2*pad)
		fit_hud_font(drink_notes[i],16*q,rw-2*pad,[str(ShiftState.DRINKS[i].note),"TAP TO SERVE"])
		drink_title_h=maxf(drink_title_h,hud_label_height(drink_titles[i],27*q))
		drink_note_h=maxf(drink_note_h,hud_label_height(drink_notes[i],22*q))
	var meter_h:float=maxf(5,8*q)
	var line_gap:float=maxf(2,3*q)
	var meter_gap:float=maxf(5,7*q)
	var sh:float=maxf(94*q,2*pad+station_title_h+line_gap+station_order_h+meter_gap+meter_h)
	var dh:float=maxf(80*q,2*pad+drink_title_h+line_gap+drink_note_h)
	var fh:float=2*pad+sh+float(drink_rows)*dh+float(drink_rows)*gap
	var hh:float=maxf(49,68*q)
	place(header,sl,st,w,hh)
	var pausew:float=maxf(34,52*q)
	var mutew:float=maxf(39,64*q)
	var header_space:float=maxf(50,w-2*pad)
	var vx:float=(.265 if portrait else .27)*header_space
	var statw:float=(header_space-vx-pausew-mutew-2*gap)/(3.0 if portrait else 4.0)
	venue_caption.clip_text=true;venue_value.clip_text=true
	fit_hud_font(venue_caption,12*q,vx,["CAREER","ENDLESS","PRACTICE"])
	fit_hud_font(venue_value,(19 if portrait else 22)*q,vx,ShiftState.VENUES.map(func(v):return v.name))
	var caption_h:float=maxf(18*q,hud_label_height(venue_caption,18*q))
	place(venue_caption,pad,3*q,vx,caption_h)
	place(venue_value,pad,caption_h+5*q,vx,hh-caption_h-7*q)
	var captions=[score_caption,time_caption,misses_caption,combo_caption]
	var values=[score_value,time_value,misses_value,combo_value]
	var examples=[["000000","999999"],["00:00","99:59"],["○ ○ ○","● ● ●"],["×100"]]
	for i in range(4):
		captions[i].visible=i<3 or not portrait
		values[i].visible=i<3 or not portrait
		if i==3 and portrait:continue
		var x:float=pad+vx+float(i)*statw
		fit_hud_font(captions[i],12*q,statw)
		fit_hud_font(values[i],(23 if portrait else 27)*q,statw,examples[i])
		place(captions[i],x,3*q,statw,caption_h)
		place(values[i],x,caption_h+5*q,statw,hh-caption_h-7*q)
	var pauseh:float=minf(hh-8*q,maxf(37,50*q))
	place(pause_button,w-pausew-pad,(hh-pauseh)*.5,pausew,pauseh)
	font(mute_button,maxf(11,15*q));place(mute_button,w-pausew-pad-gap-mutew,(hh-pauseh)*.5,mutew,pauseh)
	var mark_w:float=maxf(3,4*q);var mark_h:float=maxf(12,21*q);var mark_gap:float=maxf(3,4*q)
	for i in range(2):
		place(pause_marks[i],(pausew-2*mark_w-mark_gap)*.5+i*(mark_w+mark_gap),(pauseh-mark_h)*.5,mark_w,mark_h)
	var wh:float=maxf(1.0,h-hh-fh)
	place(world,sl,st+hh,w,wh)
	if is_instance_valid(lounge):lounge.frame_camera(Vector2(w,wh))
	place(footer,sl,st+hh+wh,w,fh)
	for i in range(3):
		var b:Button=station_buttons[i]
		place(b,pad+i*(sw+gap),pad,sw,sh)
		var top:float=pad+maxf(0,(sh-2*pad-station_title_h-line_gap-station_order_h-meter_gap-meter_h)*.5)
		place(station_titles[i],pad,top,sw-2*pad,station_title_h)
		place(station_orders[i],pad,top+station_title_h+line_gap,sw-2*pad,station_order_h)
		place(station_pointers[i],pad,sh-pad-meter_h,sw-2*pad,meter_h)
	for i in range(4):
		var b:Button=drink_buttons[i]
		var col:int=i%drink_cols;var row:int=i/drink_cols
		place(b,pad+col*(rw+gap),pad+sh+gap+row*(dh+gap),rw,dh)
		var top:float=(dh-drink_title_h-line_gap-drink_note_h)*.5
		place(drink_titles[i],pad,top,rw-2*pad,drink_title_h)
		place(drink_notes[i],pad,top+drink_title_h+line_gap,rw-2*pad,drink_note_h)
	fit_hud_font(status,14.5*q,w-2*pad)
	var status_h:float=hud_label_height(status,24*q)
	place(status,sl+pad,st+hh+wh-status_h-3*q,w-2*pad,status_h)
	font(toast,27*q);place(toast,sl,st+hh+4*q,w,42*q)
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
	var mw:float=w if portrait else minf(w*.56,690.0*u)
	var scale:float=minf(u,h/580.0)
	scale=maxf(scale,.4)
	var margin:float=0
	var cw:float=0
	var heights:Array[float]=[]
	var spaces:Array[float]=[]
	var content_h:float=0
	for attempt in range(12):
		margin=minf(24.0*scale,mw*.06)
		cw=mw-2*margin
		fit_menu_font(menu_brand,15*scale,cw-32*scale)
		fit_menu_font(menu_title,(70 if portrait else 86)*scale,cw)
		fit_menu_font(menu_pitch,17*scale,cw)
		for b in menu_actions:fit_menu_font(b,18*scale,cw)
		var third:float=(cw-20*scale)/3.0
		for b in [menu_help,menu_info,menu_settings]:fit_menu_font(b,14*scale,third)
		fit_menu_font(menu_best,14*scale,cw)
		heights=[
			menu_row_height(menu_brand,23*scale),
			menu_row_height(menu_title,92*scale if not portrait else 76*scale),
			menu_row_height(menu_pitch,48*scale),
			menu_row_height(menu_actions[0],54*scale),
			menu_row_height(menu_actions[1],54*scale),
			menu_row_height(menu_actions[2],54*scale),
			menu_row_height(menu_actions[3],54*scale),
			maxf(menu_row_height(menu_help,36*scale),maxf(menu_row_height(menu_info,36*scale),menu_row_height(menu_settings,36*scale))),
			menu_row_height(menu_best,24*scale)
		]
		spaces=[8*scale,10*scale,16*scale,6*scale,6*scale,6*scale,9*scale,8*scale,0]
		content_h=0
		for i in range(heights.size()):content_h+=heights[i]+spaces[i]
		if content_h+2*margin<=h:break
		scale*=.9
	var panel_top:float=st
	if portrait:
		panel_top=st+maxf(0,minf(h*.44,h-content_h-2*margin))
	# Portrait art is independent of the full-screen menu background. Crop only
	# the unoccupied left side of the original composition to frame the person,
	# shaker and cocktails; preserve the complete vertical image and its aspect.
	if portrait:
		var hero_h:float=panel_top-st
		var art_size:Vector2=TITLE_ART.get_size()
		var crop_w:float=clampf(art_size.y*w/maxf(hero_h,1.0),art_size.x*.60,art_size.x)
		menu_portrait_art.region=Rect2(art_size.x-crop_w,0,crop_w,art_size.y)
		menu_image.texture=menu_portrait_art
		menu_image.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		place(menu_image,sl,st,w,hero_h)
		menu_image.visible=hero_h>=1
	else:
		menu_image.texture=TITLE_ART
		menu_image.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_COVERED
		place(menu_image,sl,st,w,h)
		menu_image.show()
	var panel_h:float=st+h-panel_top
	place(menu_panel,sl,panel_top,mw,panel_h)
	var cx:float=sl+margin
	var cy:float=panel_top+maxf(margin,(panel_h-content_h)*.5)
	var rows:Array[Control]=[menu_brand,menu_title,menu_pitch,menu_actions[0],menu_actions[1],menu_actions[2],menu_actions[3]]
	for i in range(rows.size()):
		if i==0:
			var logo_size:float=minf(heights[i],25*scale)
			place(menu_logo,cx,cy+(heights[i]-logo_size)*.5,logo_size,logo_size)
			place(rows[i],cx+logo_size+7*scale,cy,cw-logo_size-7*scale,heights[i])
		else:place(rows[i],cx,cy,cw,heights[i])
		cy+=heights[i]+spaces[i]
	var third:float=(cw-20*scale)/3.0
	for i in range(3):
		place([menu_help,menu_info,menu_settings][i],cx+i*(third+10*scale),cy,third,heights[7])
	cy+=heights[7]+spaces[7]
	place(menu_best,cx,cy,cw,heights[8])
func test_menu_layouts():
	# Actual shared controls are checked at narrow, tall, wide and tablet ratios.
	var dimensions:Array[Vector2]=[Vector2(720,1280),Vector2(720,1600),Vector2(709,1266),Vector2(1080,1920),Vector2(900,1200),Vector2(1280,720),Vector2(1498,894),Vector2(1600,720),Vector2(1024,768),Vector2(640,360),Vector2(360,640)]
	for sz in dimensions:
		for simulate_safe in [false,true]:
			var ins:Vector4=Vector4(0,0,0,0)
			if simulate_safe:ins=Vector4(10,54 if sz.y>sz.x else 30,10,25)
			var area:=Rect2(ins.x,ins.y,sz.x-ins.x-ins.z,sz.y-ins.y-ins.w)
			layout_menu(area,area.size.y>area.size.x,clampf(minf(sz.x,sz.y)/720.0,.75,2.1))
			var rows:Array[Control]=[menu_brand,menu_title,menu_pitch,menu_actions[0],menu_actions[1],menu_actions[2],menu_actions[3],menu_help,menu_best]
			for i in range(rows.size()):
				var c:Control=rows[i]
				assert(c.size.y>=c.get_combined_minimum_size().y,"Menu text height at "+str(sz)+": "+c.text)
				assert(c.size.x+.5>=c.get_combined_minimum_size().x,"Menu text width at "+str(sz)+": "+c.text)
				assert(area.encloses(c.get_rect()),"Menu safe-area bounds at "+str(sz)+": "+c.text)
				if i>0:assert(rows[i-1].get_rect().end.y<=c.position.y+.1,"Menu row overlap at "+str(sz)+": "+c.text)
			assert(area.encloses(menu_image.get_rect()),"Menu art outside safe area")
			if area.size.y>area.size.x:
				assert(menu_image.get_rect().end.y<=menu_panel.position.y+.1,"Portrait hero overlaps menu")
				assert(menu_image.texture==menu_portrait_art and menu_image.stretch_mode==TextureRect.STRETCH_KEEP_ASPECT_CENTERED)
				var region:Rect2=menu_portrait_art.region
				var art_size:Vector2=TITLE_ART.get_size()
				assert(region.position.x<=art_size.x*.4+.01 and is_zero_approx(region.position.y),"Portrait bartender/shaker cropped")
				assert(is_equal_approx(region.end.x,art_size.x) and is_equal_approx(region.size.y,art_size.y),"Portrait artwork must retain subject and vertical detail")
			else:
				assert(menu_image.texture==TITLE_ART and menu_image.stretch_mode==TextureRect.STRETCH_KEEP_ASPECT_COVERED)
			for b in [menu_info,menu_settings]:
				assert(area.encloses(b.get_rect()) and b.size.x+.5>=b.get_combined_minimum_size().x)
			assert(menu_help.get_rect().end.x<=menu_info.position.x and menu_info.get_rect().end.x<=menu_settings.position.x)
			print("PASS menu layout: ",sz," safe=",simulate_safe)
	layout()
func test_hud_layouts():
	var dimensions:Array[Vector2]=[Vector2(720,1280),Vector2(720,1600),Vector2(900,1200),Vector2(1280,720),Vector2(1536,709),Vector2(1920,720),Vector2(1024,768),Vector2(640,360),Vector2(360,640)]
	for sz in dimensions:
		for simulate_safe in [false,true]:
			var ins:Vector4=Vector4(0,0,0,0)
			if simulate_safe:ins=Vector4(10,54 if sz.y>sz.x else 30,10,25)
			var area:=Rect2(ins.x,ins.y,sz.x-ins.x-ins.z,sz.y-ins.y-ins.w)
			layout_hud(area,area.size.y>area.size.x,clampf(minf(sz.x,sz.y)/720.0,.75,2.1))
			assert(area.encloses(header.get_rect()),"Header outside safe bounds")
			assert(area.encloses(world.get_rect()),"World outside safe bounds")
			assert(footer.get_rect().end.y<=area.end.y+.1 and footer.get_rect().position.y>=world.get_rect().end.y-.1,"Footer outside safe bounds")
			assert(absf(world.size.x-area.size.x)<.1,"Playfield must span entire safe width")
			assert(absf(lounge.counter_group.scale.x*LoungeScene.BASE_COUNTER_WIDTH/lounge.framed_width-.965)<.001,"Counter must fill camera")
			assert(lounge.venue_wall.mesh.size.x*lounge.venue_wall.scale.x>=lounge.framed_width,"Backdrop narrower than camera")
			assert(lounge.floor_group.scale.x*17.0>=lounge.framed_width,"Floor narrower than camera")
			var bounds:=Rect2(Vector2.ZERO,footer.size+Vector2(.1,.1))
			for i in range(3):
				var card:Button=station_buttons[i]
				var title:Label=station_titles[i]
				var order:Label=station_orders[i]
				var meter:ProgressBar=station_pointers[i]
				var local:=Rect2(Vector2.ZERO,card.size+Vector2(.1,.1))
				assert(bounds.encloses(card.get_rect()),"Station outside footer: "+str(sz))
				assert(local.encloses(title.get_rect()) and local.encloses(order.get_rect()) and local.encloses(meter.get_rect()),"Station child outside card: "+str(sz))
				assert(title.get_rect().end.y<order.position.y and order.get_rect().end.y<meter.position.y,"Patience bar overlapping order: "+str(sz))
				assert(meter.size.y<=maxf(5,8*hud_scale)+.1,"Meter minimum size inflated")
				assert(card.size.y>=dh_min(hud_scale))
				if i>0:assert(station_buttons[i-1].get_rect().end.x<card.position.x)
			for i in range(4):
				var card:Button=drink_buttons[i]
				var local:=Rect2(Vector2.ZERO,card.size+Vector2(.1,.1))
				assert(bounds.encloses(card.get_rect()),"Drink outside footer: "+str(sz))
				assert(local.encloses(drink_titles[i].get_rect()) and local.encloses(drink_notes[i].get_rect()),"Drink labels outside card: "+str(sz))
				assert(drink_titles[i].get_rect().end.y<drink_notes[i].position.y,"Drink text overlap")
				assert(station_buttons[0].get_rect().end.y<card.position.y,"Rows are overlapping")
				if i>0:
					var prev:Rect2=drink_buttons[i-1].get_rect()
					assert(prev.end.x<card.position.x or prev.end.y<card.position.y,"Drink buttons overlap")
			print("PASS HUD layout: ",sz," safe=",simulate_safe," counter coverage=96.5%")
	layout()
func dh_min(q:float)->float:
	return 75*q
func layout_modal():
	if not is_instance_valid(overlay):return
	var sz:Vector2=size
	place(overlay,0,0,sz.x,sz.y)
	var u:float=clampf(minf(sz.x,sz.y)/720.0,.75,2.0)
	var w:float=minf(sz.x-last_safe.x-last_safe.z-34*u,540*u)
	var h:float=minf(sz.y-last_safe.y-last_safe.w-30*u,modal_content.get_combined_minimum_size().y+40*u)
	if overlay_kind in ["help","info"]:
		w=minf(sz.x-last_safe.x-last_safe.z-20*u,790*u if overlay_kind=="help" else 620*u)
		h=minf(sz.y-last_safe.y-last_safe.w-20*u,850*u if overlay_kind=="help" else 540*u)
	h=maxf(h,140*u)
	place(modal_box,last_safe.x+(sz.x-last_safe.x-last_safe.z-w)*.5,last_safe.y+(sz.y-last_safe.y-last_safe.w-h)*.5,w,h)
	place(modal_content,20*u,20*u,w-40*u,h-40*u)
func modal_start(kind:String,headline:String,body:String=""):
	clear_exit_confirmation()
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
	var u:float=clampf(minf(size.x,size.y)/720.0,.55,1.8)
	var b=button(s,action,primary);font(b,18*u);b.custom_minimum_size.y=38*u;modal_content.add_child(b)
func is_reference_open()->bool:
	return is_instance_valid(overlay) and overlay.visible and overlay_kind in ["help","info"]

func begin_reference(kind:String,title:String):
	if not is_reference_open():reference_origin=overlay_kind if overlay.visible else ""
	modal_start(kind,title)
	# Game title and studio identification are separate. Keep the same logo
	# lockup as the other PAVSoftworks games: mark left, name/motto right.
	var u:float=clampf(minf(size.x,size.y)/720.,.75,1.8)
	var heading=HBoxContainer.new();heading.name="StudioBrand";heading.add_theme_constant_override("separation",roundi(12*u));modal_content.add_child(heading)
	var logo_panel=PanelContainer.new();logo_panel.name="LogoPanel"
	var logo_style=style(BG,BORDER,roundi(10*u));logo_style.set_content_margin_all(roundi(5*u));logo_panel.add_theme_stylebox_override("panel",logo_style)
	logo_panel.size_flags_vertical=Control.SIZE_SHRINK_CENTER
	heading.add_child(logo_panel)
	var logo=TextureRect.new();logo.texture=BRAND_LOGO;logo.expand_mode=TextureRect.EXPAND_IGNORE_SIZE;logo.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	logo.custom_minimum_size=Vector2(76,76)*u if kind=="info" else Vector2(56,56)*u
	logo_panel.add_child(logo)
	var wordmark=VBoxContainer.new();wordmark.name="Wordmark";wordmark.size_flags_horizontal=Control.SIZE_EXPAND_FILL;wordmark.alignment=BoxContainer.ALIGNMENT_CENTER
	wordmark.add_theme_constant_override("separation",roundi(2*u));heading.add_child(wordmark)
	var company=text_label("PAVSoftworks",roundi((28 if kind=="info" else 23)*u),INK)
	company.name="Company";wordmark.add_child(company)
	var motto=text_label(BRAND_MOTTO,roundi((17 if kind=="info" else 15)*u),MUTED)
	motto.name="Motto";motto.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;wordmark.add_child(motto)
	if kind=="info":
		var version:String=str(ProjectSettings.get_setting("application/config/version",""))
		var website=text_label("PAVSoftworks.com  ·  Version "+version,roundi(15*u),CYAN)
		website.name="Version";website.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;wordmark.add_child(website)

func settle_reference_layout(scroller:ScrollContainer):
	# Containers apply wrapped text minimum sizes on a deferred frame.
	# Refit once those sizes settle, including when switching Help/Info.
	await get_tree().process_frame
	if is_reference_open() and is_instance_valid(scroller) and scroller==reference_scroll:
		layout_modal()

func reference_scroller():
	reference_scroll=ScrollContainer.new()
	reference_scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED
	reference_scroll.vertical_scroll_mode=ScrollContainer.SCROLL_MODE_SHOW_ALWAYS
	reference_scroll.size_flags_vertical=Control.SIZE_EXPAND_FILL
	reference_scroll.custom_minimum_size.y=45
	modal_content.add_child(reference_scroll)
	reference_body=VBoxContainer.new();reference_body.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	reference_body.add_theme_constant_override("separation",9)
	reference_scroll.add_child(reference_body)

func reference_section(title:String,body:String):
	var u:float=clampf(minf(size.x,size.y)/720.,.75,1.8)
	var head=text_label(title,roundi(22*u),CYAN);head.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;reference_body.add_child(head)
	var detail=text_label(body,roundi(20*u),INK);detail.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	detail.add_theme_constant_override("line_spacing",roundi(4*u));reference_body.add_child(detail)

func reference_button_row(left:String,left_action:Callable,right:String,right_action:Callable,primary_right:bool=false):
	var u:float=clampf(minf(size.x,size.y)/720.,.65,1.8)
	var row=HBoxContainer.new();row.add_theme_constant_override("separation",roundi(8*u));modal_content.add_child(row)
	for i in range(2):
		var b=button(left if i==0 else right,left_action if i==0 else right_action,primary_right and i==1)
		b.size_flags_horizontal=Control.SIZE_EXPAND_FILL;b.custom_minimum_size.y=40*u;font(b,17*u);row.add_child(b)

func modal_reference_actions():
	reference_button_row("HELP",show_help,"INFO",show_info)

func close_reference():
	var origin:String=reference_origin
	reference_origin=""
	match origin:
		"settings":show_settings()
		"modern_pause":modern_pause_panel()
		"retro_pause":retro_pause_panel()
		"pause":pause_panel()
		"modern_result":show_modern_result(false)
		"retro_result":show_retro_result(retro.game.score)
		"result":show_result(shift.state=="complete")
		_:overlay.hide();overlay_kind=""

func show_info():
	begin_reference("info","LAST CALL")
	reference_scroller()
	reference_section("About the game","Original modern 3D and OG retro bartending arcade for Android and web. Eight modern venues with original artwork, music and sound effects. Built with Godot 4.8.")
	reference_section("Copyright","© 2026–2027 PAVSoftworks. All rights reserved.\nPAVSoftworks.com")
	var website=button("VISIT PAVSOFTWORKS.COM",func():OS.shell_open("https://pavsoftworks.com"));font(website,16);website.custom_minimum_size.y=40;reference_body.add_child(website)
	reference_button_row("HELP",show_help,"DONE",close_reference,true)
	layout_modal()
	settle_reference_layout(reference_scroll)

func show_help():
	begin_reference("help","HOW TO PLAY")
	help_tabs.clear()
	var u:float=clampf(minf(size.x,size.y)/720.,.75,1.8)
	var row=HBoxContainer.new();row.add_theme_constant_override("separation",roundi(6*u));modal_content.add_child(row)
	for i in range(3):
		var b=button(["CONTROLS","LAST CALL","OG ARCADE"][i],set_help_page.bind(i))
		b.size_flags_horizontal=Control.SIZE_EXPAND_FILL;b.custom_minimum_size.y=42*u;font(b,16*u);row.add_child(b);help_tabs.append(b)
	reference_scroller()
	reference_button_row("INFO",show_info,"DONE",close_reference,true)
	set_help_page(2 if retro.active or retro_options.visible else (1 if modern.active or venue_picker.visible else 0))
	layout_modal()
	settle_reference_layout(reference_scroll)

func set_help_page(index:int):
	help_page=clampi(index,0,HELP_CONTENT.PAGES.size()-1)
	for n in reference_body.get_children():reference_body.remove_child(n);n.queue_free()
	for i in range(help_tabs.size()):
		var b:Button=help_tabs[i]
		b.add_theme_stylebox_override("normal",style(CYAN if i==help_page else PANEL,CYAN if i==help_page else BORDER))
		b.add_theme_color_override("font_color",BG if i==help_page else INK)
	for section in HELP_CONTENT.PAGES[help_page]:reference_section(section[0],section[1])
	reference_scroll.scroll_vertical=0

func volume_row(label:String,bus:String,value:float):
	var u:float=clampf(minf(size.x,size.y)/720.0,.75,1.8)
	var row=HBoxContainer.new();row.custom_minimum_size.y=30*u;row.add_theme_constant_override("separation",roundi(9*u));modal_content.add_child(row)
	var title=text_label(label,roundi(17*u),INK);title.custom_minimum_size.x=112*u;row.add_child(title)
	var slide=HSlider.new();slide.min_value=0;slide.max_value=1;slide.step=.05;slide.value=value;slide.size_flags_horizontal=Control.SIZE_EXPAND_FILL;row.add_child(slide)
	var pct=text_label(str(roundi(value*100))+"%",roundi(16*u),CYAN,HORIZONTAL_ALIGNMENT_RIGHT);pct.custom_minimum_size.x=45*u;row.add_child(pct)
	slide.value_changed.connect(func(val:float):
		match bus:
			"Music":music_volume=val
			"Effects":effects_volume=val
			"Ambience":ambience_volume=val
		pct.text=str(roundi(val*100))+"%";apply_audio_mix();save_settings()
	)
func show_settings():
	modal_start("settings","Audio & graphics")
	volume_row("Music","Music",music_volume)
	volume_row("Sound effects","Effects",effects_volume)
	volume_row("Bar ambience","Ambience",ambience_volume)
	modal_button("UNMUTE ALL" if muted else "MUTE ALL",func():toggle_mute();show_settings())
	modal_button("GRAPHICS: "+("HIGH RESOLUTION" if high_detail else "PERFORMANCE"),toggle_quality)
	modal_reference_actions();modal_button("DONE",close_modal,true);layout_modal()
func toggle_quality():
	high_detail=not high_detail
	view.msaa_3d=Viewport.MSAA_2X if high_detail else Viewport.MSAA_DISABLED
	world.stretch_shrink=1 if high_detail else 2
	if is_instance_valid(lounge):lounge.set_quality(high_detail)
	if is_instance_valid(modern):
		modern.set_quality(high_detail);reset_preparation(-1)
	save_settings();show_settings()
func close_modal():
	if is_instance_valid(modern) and modern.active and overlay_kind=="settings":modern_pause_panel();return
	if retro.active and overlay_kind=="settings":
		retro_pause_panel();return
	if overlay_kind=="settings" and shift.state=="paused":
		pause_panel();return
	overlay.hide();overlay_kind=""
func pause_shift():
	if shift.state!="playing":return
	shift.state="paused";pause_panel()
	if is_instance_valid(ambience_player):ambience_player.stream_paused=true
func pause_panel():
	modal_start("pause","PAUSED","Take a breath. Your customers can wait.")
	modal_button("RESUME SHIFT",resume_shift,true)
	modal_button("SETTINGS",show_settings)
	modal_button("MAIN MENU",show_menu);modal_reference_actions();layout_modal()
func resume_shift():
	shift.state="playing";overlay.hide();overlay_kind=""
	if is_instance_valid(ambience_player):ambience_player.stream_paused=false
func show_menu():
	clear_exit_confirmation()
	pending_start.clear()
	if is_instance_valid(modern):
		if modern.active and modern.game.score>saved_best:saved_best=modern.game.score;save_settings()
		modern.end_run()
		reset_preparation(-1);prep_delay=PREP_MENU_RETRY_SECONDS
	if is_instance_valid(retro_options):retro_options.hide()
	if is_instance_valid(retro):
		if retro.active and retro.game.score>retro_best:
			retro_best=retro.game.score;save_settings()
		retro.end_run()
	shift.state="menu";game_hud.hide();world.hide();view.render_target_update_mode=SubViewport.UPDATE_DISABLED;menu.show();venue_picker.hide();overlay.hide();overlay_kind=""
	play_music("menu");stop_ambience()
	menu_best.text="BEST  "+str(saved_best)+"     /     OG  "+str(retro_best)
func start_game(mode:String,venue:int=0,carry:bool=false):
	clear_exit_confirmation()
	ensure_legacy_lounge()
	if is_instance_valid(modern):modern.end_run()
	if is_instance_valid(retro):retro.end_run()
	shift.start(mode,venue,carry)
	venue=shift.venue;venue_picker.hide();play_music(ShiftState.VENUES[venue].track);start_ambience()
	lounge.clear_customers();lounge.set_venue(venue)
	world.show();view.render_target_update_mode=SubViewport.UPDATE_ALWAYS;game_hud.show();menu.hide();overlay.hide();overlay_kind=""
	layout()
	lounge.sync(shift,0)
	status.text="Choose a station, then match the drink."
	flash(ShiftState.VENUES[venue].tag)
	refresh()
func _is_tap_press(event:InputEvent)->bool:
	if event is InputEventMouseButton:return event.pressed and event.button_index==MOUSE_BUTTON_LEFT
	if event is InputEventScreenTouch:return event.pressed
	return false
func _on_world_input(event:InputEvent):
	if not _is_tap_press(event):return
	if not game_hud.visible or overlay.visible or shift.state!="playing":return
	var pos:Vector2=event.position
	var lane:int=clampi(int(floor((pos.x/maxf(1.0,world.size.x))*3.0)),0,2)
	# Use the actual projected station centers; the perspective/camera
	# changes with the viewport rather than always dividing it in thirds.
	var vs:=Vector2(view.size)
	if vs.x>0.:
		var best_distance:float=INF
		for i in range(3):
			var screen_x:float=lounge.order_point(i).x*world.size.x/vs.x
			var distance:float=absf(pos.x-screen_x)
			if distance<best_distance:
				best_distance=distance;lane=i
	if shift.selected!=lane:select_lane(lane)
func _on_bubble_input(event:InputEvent,lane:int):
	if not _is_tap_press(event):return
	if not game_hud.visible or overlay.visible or shift.state!="playing":return
	if shift.selected!=lane:select_lane(lane)
func _auto_focus_urgent_lane():
	var current_q:Array=shift.queues[shift.selected]
	if not current_q.is_empty() and current_q[0].ready:return
	var best_lane:int=-1
	var lowest_ratio:float=2.0
	for lane in range(3):
		var q:Array=shift.queues[lane]
		if q.is_empty() or not q[0].ready:continue
		var r:float=clampf(float(q[0].patience)/float(q[0].max),0.0,1.0)
		if r<lowest_ratio:
			lowest_ratio=r;best_lane=lane
	if best_lane!=-1 and best_lane!=shift.selected:
		shift.select(best_lane)
func select_lane(lane:int):
	shift.select(lane);play_fx("select");refresh()
func serve_drink(drink:int):
	var result:String=shift.serve(drink)
	if result!="inactive":process_events()
	if result=="served" and shift.state=="playing":_auto_focus_urgent_lane()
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
		station_orders[lane].text=msg
		station_orders[lane].add_theme_color_override("font_color",c if ratio>0 else MUTED)
		station_titles[lane].add_theme_color_override("font_color",CYAN if lane==shift.selected else INK)
		var box:StyleBoxFlat=b.get_theme_stylebox("normal")
		box.bg_color=Color("#243e49") if lane==shift.selected else PANEL
		box.border_color=CYAN if lane==shift.selected else BORDER
		station_pointers[lane].value=ratio
		var fill:StyleBoxFlat=station_pointers[lane].get_theme_stylebox("fill")
		fill.bg_color=Color("#ff766c") if ratio<.3 else c
	var wanted:int=-1
	var active_q:Array=shift.queues[shift.selected]
	if not active_q.is_empty() and active_q[0].ready:
		wanted=int(active_q[0].drink)
	for i in range(4):
		var d:Dictionary=ShiftState.DRINKS[i]
		var db:Button=drink_buttons[i]
		var dbox:StyleBoxFlat=db.get_theme_stylebox("normal")
		var matched:bool=(i==wanted)
		dbox.bg_color=d.color.darkened(.68) if matched else Color("#192936")
		dbox.border_color=d.color if matched else d.color.darkened(.45)
		dbox.set_border_width_all(2 if matched else 1)
		drink_notes[i].text="TAP TO SERVE" if matched else str(d.note)
		drink_notes[i].add_theme_color_override("font_color",INK if matched else MUTED)
	refresh_bubbles()
func refresh_bubbles():
	if not is_instance_valid(lounge) or not game_hud.visible:return
	var u:float=hud_scale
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
		var bw:float=minf(maxf(76,138*u),world.size.x*.28)
		var inner:float=maxf(5,8*u)
		var l:Label=bubble_texts[i]
		l.text=d.short;l.add_theme_color_override("font_color",d.color)
		fit_hud_font(l,17*u,bw-2*inner)
		var text_h:float=hud_label_height(l,25*u)
		var meter_h:float=maxf(4,6*u)
		var bh:float=inner+text_h+maxf(3,4*u)+meter_h+inner
		var tx:float=clampf(p.x-bw*.5,world.position.x,world.position.x+world.size.x-bw)
		var ty:float=clampf(p.y-bh,world.position.y+4*u,world.position.y+world.size.y-bh)
		place(tag,tx,ty,bw,bh)
		place(l,inner,inner,bw-2*inner,text_h)
		var meter:ProgressBar=bubble_meters[i]
		meter.value=clampf(float(q[0].patience)/float(q[0].max),0,1)
		place(meter,inner,bh-inner-meter_h,bw-2*inner,meter_h)
		var fill:StyleBoxFlat=meter.get_theme_stylebox("fill")
		fill.bg_color=d.color if meter.value>.3 else Color("#ff6868")
		var tbox:StyleBoxFlat=tag.get_theme_stylebox("panel")
		var is_sel:bool=(i==shift.selected)
		tbox.border_color=d.color if is_sel else BORDER
		tbox.set_border_width_all(2 if is_sel else 1)
		tag.show()
func process_events():
	for event in shift.events:
		match event.type:
			"serve":
				lounge.serve_animation(event.lane,event.drink,event.id);play_fx("serve")
				flash("+"+str(event.earn)+"  •  "+str(event.combo)+" ORDER STREAK" if event.combo>=3 else "+"+str(event.earn)+"  •  PERFECT ORDER")
				status.text="Keep the orders flowing!"
			"miss":
				lounge.miss_animation(event.lane,event.id);play_fx("miss");flash("CUSTOMER LOST!")
			"wrong":
				lounge.wrong_animation(event.id);play_fx("miss");flash("WRONG MIX!")
			"empty":
				play_fx("select");flash("NO ORDER YET")
			"end":
				show_result(event.win)
	shift.events.clear()
func show_result(win:bool):
	stop_ambience()
	if shift.score>saved_best:
		saved_best=shift.score;save_settings()
	var advance:bool=win and shift.mode=="career" and shift.venue<ShiftState.VENUES.size()-1
	modal_start("result","SHIFT COMPLETE!" if win else "SHIFT OVER","SCORE  "+str(shift.score)+"\nDRINKS SERVED  "+str(shift.served)+"\nBEST COMBO  ×"+str(shift.top_combo)+"\nPERSONAL BEST  "+str(saved_best))
	if advance:modal_button("NEXT VENUE",start_game.bind(shift.mode,shift.venue+1,true),true)
	else:modal_button("PLAY AGAIN",start_game.bind(shift.mode,shift.venue,false),true)
	modal_button("MAIN MENU",show_menu);modal_reference_actions();layout_modal()
func _process(delta:float):
	if preview_mode:return
	expire_exit_confirmation(Time.get_ticks_msec())
	tick_preparation(delta)
	safe_refresh+=delta
	if safe_refresh>=SAFE_AREA_POLL_SECONDS:
		safe_refresh=0
		if safe_insets(size)!=last_safe or size!=previous_size:layout()
	if shift.state=="playing":
		shift.tick(minf(delta,RetroRushState.MAX_TICK_SECONDS))
		process_events()
		lounge.sync(shift,delta)
		refresh()
		if toast_time>0:toast_time-=delta
		else:toast.hide()
func _unhandled_key_input(event:InputEvent):
	if is_reference_open():
		if event is InputEventKey and event.pressed and not event.echo:
			if event.keycode==KEY_ESCAPE:close_reference()
			elif event.keycode in [KEY_PAGEUP,KEY_PAGEDOWN]:reference_scroll.scroll_vertical+=roundi(reference_scroll.size.y)*(-1 if event.keycode==KEY_PAGEUP else 1)
			get_viewport().set_input_as_handled()
		return
	if is_instance_valid(modern) and modern.active:
		if event is InputEventKey:
			if event.keycode==KEY_ESCAPE and event.pressed and not event.echo:
				if overlay_kind=="settings":modern_pause_panel()
				elif overlay_kind=="modern_result":show_menu()
				elif modern.suspended:resume_modern()
				else:pause_modern()
				get_viewport().set_input_as_handled()
			elif modern.key_event(event):get_viewport().set_input_as_handled()
		return
	if is_instance_valid(retro_options) and retro_options.visible:
		if event is InputEventKey and event.pressed and not event.echo and event.keycode==KEY_ESCAPE:back_og_options()
		get_viewport().set_input_as_handled()
		return
	if event is InputEventKey and not event.pressed and is_instance_valid(retro) and retro.active:
		if retro.key_event(event):get_viewport().set_input_as_handled()
		return
	if event is InputEventKey and event.pressed and not event.echo:
		if is_instance_valid(retro) and retro.active:
			if event.keycode==KEY_ESCAPE:
				if overlay_kind=="settings":retro_pause_panel()
				elif overlay_kind=="retro_result":show_menu()
				elif retro.suspended:resume_retro()
				else:pause_retro()
				get_viewport().set_input_as_handled()
			elif retro.key_event(event):get_viewport().set_input_as_handled()
			return
		if event.keycode==KEY_ESCAPE:
			if shift.state=="playing":pause_shift()
			elif overlay.visible:close_modal() if overlay_kind!="pause" else resume_shift()
			elif shift.state=="paused":resume_shift()
			elif venue_picker.visible:show_menu()
			get_viewport().set_input_as_handled()
		if shift.state=="playing":
			var keys=[KEY_1,KEY_2,KEY_3];var recipes=[KEY_Q,KEY_W,KEY_E,KEY_R]
			if event.keycode in keys:select_lane(keys.find(event.keycode))
			if event.keycode in recipes:serve_drink(recipes.find(event.keycode))
func _notification(what:int):
	if what==NOTIFICATION_APPLICATION_PAUSED or what==NOTIFICATION_APPLICATION_FOCUS_OUT:
		clear_exit_confirmation()
	if what==NOTIFICATION_WM_GO_BACK_REQUEST and is_reference_open():
		close_reference();return
	if is_instance_valid(modern) and modern.active:
		if what==NOTIFICATION_APPLICATION_PAUSED and not modern.suspended:pause_modern()
		if what==NOTIFICATION_WM_GO_BACK_REQUEST:
			if overlay_kind=="settings":modern_pause_panel()
			elif overlay_kind=="modern_result":show_menu()
			elif modern.suspended:resume_modern()
			else:pause_modern()
		return
	if is_instance_valid(retro_options) and retro_options.visible:
		if what==NOTIFICATION_WM_GO_BACK_REQUEST:back_og_options()
		return
	if is_instance_valid(retro) and retro.active:
		if what==NOTIFICATION_APPLICATION_PAUSED and not retro.suspended:pause_retro()
		if what==NOTIFICATION_WM_GO_BACK_REQUEST:
			if overlay_kind=="settings":retro_pause_panel()
			elif retro.game.state=="lost":show_menu()
			elif retro.suspended:resume_retro()
			else:pause_retro()
		return
	if what==NOTIFICATION_APPLICATION_PAUSED and is_instance_valid(overlay) and shift.state=="playing":pause_shift()
	if what==NOTIFICATION_WM_GO_BACK_REQUEST and is_instance_valid(overlay):
		if shift.state=="playing":pause_shift()
		elif shift.state=="paused" or shift.state=="complete" or shift.state=="lost":show_menu()
		elif overlay.visible:close_modal()
		elif venue_picker.visible:show_menu()
		elif menu.visible and request_menu_exit(Time.get_ticks_msec()):
			get_tree().quit()
func _load_save():
	var cfg=ConfigFile.new()
	# Keep the existing filename, app package, and browser origin. On native
	# desktop Godot derives the user data directory from the project name,
	# so copy an older save only if the new location has no save yet.
	var loaded:Error=cfg.load(SAVE_PATH)
	if loaded==ERR_FILE_NOT_FOUND and OS.get_name() in ["Linux","Windows","macOS"]:
		var old_path:String=OS.get_user_data_dir().get_base_dir().path_join("Last Call- Bartender Mayhem").path_join(SAVE_FILENAME)
		if FileAccess.file_exists(old_path):
			loaded=cfg.load(old_path)
			if loaded==OK:cfg.save(SAVE_PATH)
	if loaded==OK:
		saved_best=int(cfg.get_value("stats","best",0))
		retro_best=int(cfg.get_value("stats","retro_best",0))
		read_og_settings(cfg)
		modern_fill_required=bool(cfg.get_value("modern","require_fill",false))
		effects_volume=float(cfg.get_value("audio","effects",DEFAULT_EFFECTS_VOLUME))
		music_volume=float(cfg.get_value("audio","music",DEFAULT_MUSIC_VOLUME))
		ambience_volume=float(cfg.get_value("audio","ambience",DEFAULT_AMBIENCE_VOLUME))
		muted=bool(cfg.get_value("audio","muted",false))
		high_detail=bool(cfg.get_value("display","high",true))
func read_og_settings(cfg:ConfigFile):
	og_difficulty=clampi(int(cfg.get_value("og","difficulty",2)),0,RetroRushState.DIFFICULTIES.size()-1)
	og_fill_required=bool(cfg.get_value("og","require_fill",true))
func make_settings_config()->ConfigFile:
	var cfg=ConfigFile.new()
	cfg.set_value("og","difficulty",og_difficulty)
	cfg.set_value("og","require_fill",og_fill_required)
	cfg.set_value("modern","require_fill",modern_fill_required)
	cfg.set_value("stats","best",saved_best);cfg.set_value("stats","retro_best",retro_best);cfg.set_value("audio","effects",effects_volume);cfg.set_value("display","high",high_detail)
	cfg.set_value("audio","music",music_volume);cfg.set_value("audio","ambience",ambience_volume);cfg.set_value("audio","muted",muted)
	return cfg
func save_settings():
	if preview_mode or "--preparation-test" in OS.get_cmdline_user_args():return
	make_settings_config().save(SAVE_PATH)
func setup_sound():
	var limiter:=AudioEffectLimiter.new()
	limiter.ceiling_db=-1.0
	AudioServer.add_bus_effect(0,limiter)
	for name in ["Music","Effects","Ambience"]:
		if AudioServer.get_bus_index(name)<0:
			AudioServer.add_bus();AudioServer.set_bus_name(AudioServer.bus_count-1,name)
	music_player=AudioStreamPlayer.new();music_player.bus="Music";add_child(music_player)
	ambience_player=AudioStreamPlayer.new();ambience_player.bus="Ambience";add_child(ambience_player)
	for key in ["serve","miss","select"]:
		var p=AudioStreamPlayer.new();p.stream=make_fx(key);p.bus="Effects";add_child(p);players[key]=p
	for key in ["retro_pour","retro_catch","retro_fail"]:
		var p=AudioStreamPlayer.new();p.stream=get_track(key,false);p.bus="Effects";p.volume_db=12.0 if key=="retro_pour" else 0.;add_child(p)
		if p.stream==null:p.stream=make_fx("miss" if key=="retro_fail" else ("serve" if key=="retro_catch" else "select"))
		players[key]=p
	apply_audio_mix()
func apply_audio_mix():
	for entry in [["Music",music_volume],["Effects",effects_volume],["Ambience",ambience_volume]]:
		var i:int=AudioServer.get_bus_index(entry[0])
		if i>=0:
			AudioServer.set_bus_volume_db(i,linear_to_db(maxf(.0001,float(entry[1]))))
			AudioServer.set_bus_mute(i,muted or float(entry[1])<=0)
func update_mute_button():
	if is_instance_valid(mute_button):
		mute_button.text="ON" if muted else "MUTE"
		mute_button.tooltip_text="Restore sound" if muted else "Mute all audio"
	if is_instance_valid(retro):retro.set_muted(muted)
	if is_instance_valid(modern):modern.set_muted(muted)
func toggle_mute():
	muted=not muted;apply_audio_mix();update_mute_button();save_settings()
func get_track(key:String,loop:bool=true)->AudioStream:
	if track_streams.has(key):return track_streams[key]
	var path:String="res://assets/audio/"+key+".ogg"
	if not ResourceLoader.exists(path):return null
	var stream:AudioStream=load(path)
	if stream is AudioStreamOggVorbis:stream.loop=loop
	track_streams[key]=stream
	return stream
func play_music(key:String):
	if not is_instance_valid(music_player):return
	if music_key==key and music_player.playing:return
	var stream:AudioStream=get_track(key)
	music_key=key;music_player.stop()
	if stream!=null:
		music_player.stream=stream;music_player.volume_db=-3;music_player.play()
func start_ambience():
	var stream:AudioStream=get_track("ambience")
	if stream==null:return
	ambience_player.stream=stream;ambience_player.stream_paused=false;ambience_player.volume_db=10;ambience_player.play()
func stop_ambience():
	if is_instance_valid(ambience_player):ambience_player.stop()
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
	if muted or effects_volume<=0 or not players.has(key):return
	var p:AudioStreamPlayer=players[key]
	if key=="serve":
		var stream:AudioStream=get_track("fx_"+ShiftState.VENUES[shift.venue].track,false)
		p.stream=stream if stream!=null else make_fx("serve")
	p.play()
func run_preparation_test():
	# Separate from deterministic rule smoke: test the real asynchronous UI
	# path, actual frame boundaries, audio warm-up, scene staging and swap.
	var b:ModernLaneBoard=modern.board
	var r:ModernLaneState=modern.game
	assert(not is_instance_valid(lounge),"No unused legacy 3D world before menu")
	var fallback_before:int=PatronRig.runtime_builds
	if "--require-baked-rigs" in OS.get_cmdline_user_args():
		assert(fallback_before==0,"Bartender must load baked rig at startup")
	# Click before menu warm-up can finish: show real loading indicator,
	# not a frozen menu, and no active shift during preparation.
	var started:int=Time.get_ticks_msec()
	menu_actions[0].pressed.emit()
	assert(overlay_kind=="loading" and prep_meter.visible and not modern.active)
	assert(r.clock==0. and r.score==0)
	var deadline:int=started+20000
	while not modern.active and Time.get_ticks_msec()<deadline:
		await get_tree().process_frame
	assert(modern.active and r.venue==0 and r.wave==1 and r.guests.size()==2 and r.strikes==0)
	assert(not overlay.visible and pending_start.is_empty() and b.room.actors.size()==2)
	assert(b.room.actors.has(r.guests[0].id) and b.room.actors.has(r.guests[1].id))
	print("PREP PROFILE: immediate click to active (includes intentional visible loading frames) ",Time.get_ticks_msec()-started," ms")
	assert(music_key==ShiftState.VENUES[0].track and ambience_player.stream!=null)
	# The same prepared scene can launch again without waiting.
	show_menu()
	var before:int=Time.get_ticks_usec()
	menu_actions[1].pressed.emit()
	assert(modern.active and r.mode=="endless" and not overlay.visible)
	print("PREP PROFILE: warmed menu click synchronous ",(Time.get_ticks_usec()-before)/1000.," ms")
	# Let the normal scheduler preload the next art/rig/audio while playing.
	r.clock=1.1
	deadline=Time.get_ticks_msec()+15000
	while (prep_index!=1 or prep_step<PrepStage.WARM_SCENE) and Time.get_ticks_msec()<deadline:
		await get_tree().process_frame
	assert(prep_index==1 and prep_step==PrepStage.WARM_SCENE and not is_instance_valid(b.staged_room))
	assert(track_streams.has("irish") and music_key=="saloon","Preloading must not change audible music")
	# Exercise the final-round clearance and actual shell-game transition.
	for round_number in range(2,ModernLaneState.ROUNDS_PER_VENUE+1):
		r.advance_wave()
		assert(r.wave==round_number and r.venue==0 and b.room.theme_index==0)
	# The next room renders in an isolated viewport before the live swap.
	r.guests.clear();r.cups.clear();r.returns.clear();r.departing.clear();r.tips.clear();r.to_spawn=0
	r.score=2468;r.strikes=1
	r.tick(.01)
	assert(r.state=="between")
	var cleared_score:int=r.score # normal level-clear bonus has already been awarded
	deadline=Time.get_ticks_msec()+15000
	while not b.staged_ready and r.venue==0 and Time.get_ticks_msec()<deadline:
		await get_tree().process_frame
	assert(b.staged_ready and is_instance_valid(b.staged_room) and b.staged_room.theme_index==1)
	var prepared:ModernLaneRoom=b.staged_room
	assert(b.room.theme_index==0 and r.venue==0 and r.score==cleared_score and r.strikes==1)
	deadline=Time.get_ticks_msec()+15000
	while r.venue==0 and Time.get_ticks_msec()<deadline:
		if r.in_shell_bonus() and r.shell_game.phase==CupShellState.Phase.PICK:modern.choose_shell_cup(r.shell_game.target_slot())
		await get_tree().process_frame
	assert(r.venue==1 and r.wave==ModernLaneState.ROUNDS_PER_VENUE+1 and b.room==prepared and not is_instance_valid(b.staged_view))
	assert(r.score==cleared_score+CupShellState.CORRECT_POINTS and r.strikes==1 and music_key=="irish")
	assert(b.room.get_parent()==b.scene_view and b.room.camera.is_current())
	show_menu()
	# Cold practice selection, cancellation, then return to Level Rush.
	# Back from a loading dialog may not start a stale selection later.
	menu_actions[2].pressed.emit();venue_cards[2].pressed.emit()
	assert(overlay_kind=="loading" and not pending_start.is_empty())
	close_modal();await get_tree().process_frame;await get_tree().process_frame
	assert(pending_start.is_empty() and not modern.active)
	show_menu()
	if "--require-baked-rigs" in OS.get_cmdline_user_args():
		for i in range(8):
			for v in range(2):
				assert(ResourceLoader.exists(PatronRig.baked_path(i,v,PatronRig.standard_height(v))))
				var tex:=PatronRig.warm_variant(i,v)
				var data:Dictionary=PatronRig._get_or_build_rig(tex,PatronRig.standard_height(v),i,v)
				assert(data.skin.get_bind_count()==11 and data.mesh.surface_get_array_len(0)>5000 and data.mesh.get_aabb().size.z>.10)
		assert(PatronRig.baked_loads==17 and PatronRig.runtime_builds==0,"All 17 shipped rigs are baked")
	assert(PatronRig.runtime_builds==fallback_before or not "--require-baked-rigs" in OS.get_cmdline_user_args())
	print("PASS: baked rigs, loading feedback, real menu start, warmed restart, next-venue data preload, isolated prepared room swap, unchanged score/lives/audio, loading cancellation.")
	preview_mode=true
	music_player.stop();music_player.stream=null
	ambience_player.stop();ambience_player.stream=null
	for p in players.values():p.stop();p.stream=null
	track_streams.clear()
	await get_tree().create_timer(.3).timeout
	get_tree().quit()

func test_exit_confirmation():
	show_menu()
	# The very first press, even in the first millisecond, cannot exit.
	assert(not request_menu_exit(1) and exit_notice.visible)
	assert(exit_deadline==3001)
	assert(request_menu_exit(3000) and not exit_notice.visible and exit_deadline==0)
	assert(not request_menu_exit(10000))
	expire_exit_confirmation(13000)
	assert(exit_deadline==0 and not exit_notice.visible)
	assert(not request_menu_exit(13000))
	# Exactly at the deadline a new confirmation starts instead of quitting.
	assert(not request_menu_exit(16000) and exit_notice.visible)
	show_settings()
	assert(exit_deadline==0 and not exit_notice.visible)
	assert(not request_menu_exit(16001) and not exit_notice.visible)
	close_modal()
	assert(not request_menu_exit(16002))
	show_og_options()
	assert(exit_deadline==0 and not exit_notice.visible)
	back_og_options()
	assert(not request_menu_exit(16003))
	var touch=InputEventScreenTouch.new();touch.pressed=true
	_input(touch)
	assert(exit_deadline==0 and not exit_notice.visible)
	# Exercise the native back notification itself without exiting the test.
	_notification(NOTIFICATION_WM_GO_BACK_REQUEST)
	assert(exit_deadline>0 and exit_notice.visible)
	_notification(NOTIFICATION_APPLICATION_PAUSED)
	assert(exit_deadline==0 and not exit_notice.visible)
	for sz in [Vector2(360,640),Vector2(720,1600),Vector2(640,360),Vector2(1536,709)]:
		var area:=Rect2(10,30,sz.x-20,sz.y-55)
		layout_exit_notice(area,clampf(minf(sz.x,sz.y)/720.,.75,2.1))
		assert(area.encloses(exit_notice.get_rect()),"Exit confirmation outside safe area")
		assert(Rect2(Vector2.ZERO,exit_notice.size).encloses(exit_message.get_rect()),"Exit label outside panel")
	layout()
	print("PASS: Android double-back confirmation, fresh launch, timeout, cancellation, menu navigation and safe-area layout.")

func run_smoke_test():
	preview_mode=true
	assert(RetroRushState.STAGES_PER_LOOP==RetroRushState.STAGES.size(),"Stage table count drift")
	assert(retro.up_button.icon==modern.up_button.icon,"Direction graphics should reuse one texture")

	test_exit_confirmation()
	assert(ProjectSettings.get_setting("application/config/name")=="Last Call" and menu_title.text=="LAST CALL")
	menu_info.pressed.emit()
	assert(overlay.visible and overlay_kind=="info")
	assert(BRAND_LOGO.get_width()==256 and "Eazy Being Eazy" in BRAND_MOTTO)
	var brand:HBoxContainer=modal_content.get_node("StudioBrand")
	assert(brand.get_child(0).get_child(0).texture==BRAND_LOGO)
	assert(brand.get_node("Wordmark/Company").text=="PAVSoftworks")
	assert(brand.get_node("Wordmark/Motto").text==BRAND_MOTTO)
	assert(str(ProjectSettings.get_setting("application/config/version")) in brand.get_node("Wordmark/Version").text)
	_notification(NOTIFICATION_WM_GO_BACK_REQUEST)
	assert(not overlay.visible and exit_deadline==0 and menu.visible)
	menu_help.pressed.emit()
	assert(overlay_kind=="help" and help_tabs.size()==3)
	assert(modal_content.get_node("StudioBrand/Wordmark/Company").text=="PAVSoftworks")
	assert(modal_content.get_node("StudioBrand/Wordmark/Motto").text==BRAND_MOTTO)
	for i in range(3):
		help_tabs[i].pressed.emit()
		assert(help_page==i and reference_body.get_child_count()==2*HELP_CONTENT.PAGES[i].size())
	show_info()
	assert(reference_origin=="")
	_notification(NOTIFICATION_WM_GO_BACK_REQUEST)
	assert(menu.visible and not overlay.visible)
	show_venues("practice")
	picker_help.pressed.emit();assert(help_page==1)
	_notification(NOTIFICATION_WM_GO_BACK_REQUEST)
	assert(venue_picker.visible and not overlay.visible)
	picker_info.pressed.emit();close_reference()
	assert(venue_picker.visible and not overlay.visible)
	show_menu()
	show_og_options()
	retro_options.help.pressed.emit();assert(help_page==2 and retro_options.visible)
	_notification(NOTIFICATION_WM_GO_BACK_REQUEST)
	assert(retro_options.visible and not overlay.visible)
	retro_options.info.pressed.emit();close_reference()
	assert(retro_options.visible)
	back_og_options()
	show_settings();show_help()
	close_reference();assert(overlay_kind=="settings" and overlay.visible)
	close_modal()
	print("PASS: Last Call branding, company logo and motto, complete tabbed help and cross-page Info navigation.")
	test_menu_layouts()
	test_hud_layouts()
	start_game("career")
	var walking_id:int=shift.queues[0][0].id
	var walking_rig:PatronRig=lounge.actors[walking_id].get_node("RenderedPatron")
	var before_phase:float=walking_rig.phase
	for i in range(4):
		shift.tick(.1);lounge.sync(shift,.1)
	assert(walking_rig.walk>.8 and walking_rig.mood=="walk" and walking_rig.phase!=before_phase)
	assert(walking_rig.skeleton.get_bone_count()==11)
	assert(walking_rig.mesh_nodes.size()==1 and walking_rig.mesh_nodes[0].skin!=null)
	assert(walking_rig.mesh_nodes[0].mesh.get_aabb().size.z>.10)
	for i in range(15):
		shift.tick(.2);lounge.sync(shift,.2);refresh()
	assert(shift.remaining<73.0)
	assert(shift.queues[0][0].ready)
	assert(lounge.actors.size()>=3)
	for person in lounge.actors.values():
		assert(person.has_node("RenderedPatron") and person.has_node("ContactShadow"))
		assert(person.get_node("RenderedPatron").texture.get_height()>250)
		assert(person.get_node("RenderedPatron").texture.resource_path.begins_with("res://assets/realistic/"))
	# Confirm real interactive card signals, including the newly separated text.
	for i in range(3):
		if not drink_bubbles[i].visible:continue
		assert(bubble_texts[i].get_rect().end.y<bubble_meters[i].position.y,"World order tag meter overlaps text")
		assert(Rect2(Vector2.ZERO,drink_bubbles[i].size+Vector2(.1,.1)).encloses(bubble_meters[i].get_rect()))
	# Synchronize input to the actual projected bar and order bubbles.
	for lane in range(3):
		var pos:Vector2=world.get_global_rect().position+Vector2(lounge.order_point(lane).x*world.size.x/maxf(1.,float(view.size.x)),world.size.y*.78)
		viewport_pointer(pos,true,false);viewport_pointer(pos,false,false)
		assert(shift.selected==lane,"Modern playfield click selects projected station "+str(lane))
		if drink_bubbles[lane].visible:
			var other:int=posmod(lane+1,3)
			shift.select(other);refresh()
			var center:Vector2=drink_bubbles[lane].get_global_rect().get_center()
			viewport_pointer(center,true,true);viewport_pointer(center,false,true)
			assert(shift.selected==lane,"Modern order bubble touch selects station "+str(lane))
	station_buttons[0].pressed.emit()
	assert(shift.selected==0)
	var ordered:int=shift.queues[0][0].drink
	assert(drink_notes[ordered].text=="TAP TO SERVE","Selected drink should highlight")
	var served_id:int=shift.queues[0][0].id
	var rig:PatronRig=lounge.actors[served_id].get_node("RenderedPatron")
	assert(rig.mood=="idle" or rig.mood=="impatient")
	drink_buttons[(ordered+1)%4].pressed.emit()
	assert(lounge.reactions.has(served_id))
	for i in range(6):lounge.sync(shift,.05)
	assert(rig.mood=="frustrated" and absf(rig.right_pose.y)>.2)
	var expected_lane:int=0
	if shift.queues[0].size()<2 or not shift.queues[0][1].ready:
		var lowest_ratio:float=2.0
		for lane in [1,2]:
			if not shift.queues[lane].is_empty() and shift.queues[lane][0].ready:
				var ratio:float=float(shift.queues[lane][0].patience)/float(shift.queues[lane][0].max)
				if ratio<lowest_ratio:
					lowest_ratio=ratio;expected_lane=lane
	drink_buttons[ordered].pressed.emit()
	assert(shift.score>=100 and shift.served==1)
	assert(shift.selected==expected_lane,"After serve, focus most urgent ready station")
	print("PASS: modern projected tap and bubble input, drink highlight and urgent order focus.")
	assert(lounge.departures.has(served_id) and not lounge.actors.has(served_id))
	var hand_at_rest:Vector3=rig.hand_position()
	for i in range(15):lounge.sync(shift,.05)
	assert(rig.mood=="sip" and rig.right_pose.y < -1.5)
	assert(rig.hand_position().y>hand_at_rest.y+.25)
	var cup:Node3D=lounge.departures[served_id].cup
	assert(is_instance_valid(cup) and cup.position.distance_to(rig.position+rig.hand_position())<.20)
	pause_shift();assert(shift.state=="paused")
	var paused_time:float=lounge.departures[served_id].time
	_process(.2)
	assert(is_equal_approx(lounge.departures[served_id].time,paused_time))
	resume_shift();assert(shift.state=="playing")
	for i in range(22):lounge.sync(shift,.05)
	assert(absf(lounge.departures[served_id].person.rotation.y)>2.4,"Served patron turns to leave")
	for i in range(23):lounge.sync(shift,.05)
	assert(not lounge.departures.has(served_id))
	# Missed customers react and leave instead of vanishing, without altering strikes.
	var lost_id:int=shift.queues[1][0].id
	shift.queues[1][0].patience=.001
	shift.tick(.01);process_events();lounge.sync(shift,.10)
	assert(shift.misses==1 and lounge.departures.has(lost_id))
	for i in range(28):lounge.sync(shift,.10)
	assert(not lounge.departures.has(lost_id))
	print("PASS: rigged walking, idle, wrong-order gesture, hand-tracked sip, departure, and pause animation lifecycle.")
	show_settings();close_modal()
	show_menu()
	for i in range(ShiftState.VENUES.size()):
		menu_actions[2].pressed.emit()
		assert(venue_picker.visible)
		venue_cards[i].pressed.emit()
		assert(modern.active and modern.game.venue==i and modern.game.mode=="practice")
		var mboard:ModernLaneBoard=modern.board
		assert(mboard.room.rails.size()==4 and mboard.room.wall_art.resource_path.ends_with("venue_%d.webp"%i))
		assert(mboard.room.backbar.index==i and mboard.room.side_lounges.size()==2 and mboard.room.side_lounges[0].index==i)
		# Modern collectibles use a fixed, shape-distinct, contrasted
		# palette in all eight venue lighting conditions.
		var sample:ModernLaneState=modern.game
		sample.cups.append({"lane":0,"x":.42})
		sample.returns.append({"lane":1,"x":.44,"tip":false})
		sample.tips.append({"lane":2,"x":.46,"ttl":5.})
		mboard.sync_scene(0.)
		var full:Node3D=mboard.room.pool_full[0]
		var empty:Node3D=mboard.room.pool_empty[0]
		var cash:Node3D=mboard.room.pool_tip[0]
		assert(full.visible and empty.visible and cash.visible and full.has_node("Foam") and empty.has_node("EmptyBase") and not empty.has_node("Foam"))
		assert(full.get_node("ColorLip").material_override.albedo_color==mboard.room.FULL_COLOR)
		assert(empty.get_node("ColorLip").material_override.albedo_color==mboard.room.EMPTY_COLOR)
		assert(cash.get_node("CashFace").material_override.albedo_color==mboard.room.CASH_COLOR and cash.get_node("CashMark").text=="$")
		assert(full.get_node("ContrastLip").material_override.albedo_color==mboard.room.CONTRAST_EDGE)
		assert(empty.get_node("ContrastBase").material_override.albedo_color==mboard.room.CONTRAST_EDGE)
		assert(full.position.is_equal_approx(mboard.room.rail_point(0,.42)) and empty.position.is_equal_approx(mboard.room.rail_point(1,.44)) and cash.position.is_equal_approx(mboard.room.rail_point(2,.46)))
		assert(is_equal_approx(full.scale.x,mboard.room.ACTIVE_GLASS_SCALE) and cash.get_node("CashOutline").mesh.size.z<mboard.room.COUNTER_DEPTH)
		sample.cups.clear();sample.returns.clear();sample.tips.clear();mboard.sync_scene(0.)
		assert(not full.visible and not empty.visible and not cash.visible)
		if i==2:
			var top_face:MeshInstance3D=mboard.room.rails[0].get_child(2)
			assert(top_face.material_override.get_shader_parameter("base_color")==Color("#344b52"))
		start_game("practice",i)
		assert(shift.venue==i and shift.mode=="practice")
		assert(lounge.wall_art.resource_path.ends_with("venue_%d.webp"%i))
		assert(lounge.venue_decor.get_child_count()>=5 and lounge.counter_group.get_child_count()>=9)
		for variant in range(2):
			var path:String="res://assets/realistic/patron_%d_%d.webp"%[i,variant]
			assert(ResourceLoader.exists(path))
			var test_rig:=PatronRig.new()
			test_rig.setup(load(path),2.4,i,variant,123)
			test_rig.animate(.05,true)
			assert(test_rig.materials.size()==3 and test_rig.hand_position().is_finite())
			test_rig.free()
		assert(music_key==ShiftState.VENUES[i].track)
		assert(music_player.stream!=null and music_player.stream.loop)
		var fx:AudioStream=get_track("fx_"+ShiftState.VENUES[i].track,false)
		assert(fx!=null and not fx.loop)
		assert(ambience_player.stream!=null and ambience_player.stream.loop)
		await get_tree().process_frame
		show_menu()
	var before:bool=muted
	toggle_mute();assert(muted!=before)
	for bus in ["Music","Effects","Ambience"]:
		assert(AudioServer.is_bus_mute(AudioServer.get_bus_index(bus))==muted)
	toggle_mute()
	for sz in [Vector2(360,640),Vector2(390,844),Vector2(412,915),Vector2(720,1280),Vector2(720,1600),Vector2(640,360),Vector2(1536,709)]:
		var area:=Rect2(10,30,sz.x-20,sz.y-55)
		layout_picker(area,sz.y>sz.x,clampf(minf(sz.x,sz.y)/720.,.75,2.1))
		for card in venue_cards:assert(area.encloses(card.get_rect()),"Venue card outside safe area: "+str(sz))
	layout()
	music_player.stop();ambience_player.stop()
	await get_tree().process_frame
	print("PASS: eight live venue cards, matched realistic venue art and 3D foreground, soundtrack selection, audio mute.")
	test_modern_lanes()
	test_retro()
	show_menu();start_modern("career",0);pause_modern()
	var paused_clock:float=modern.game.clock
	show_help();assert(modern.suspended and reference_origin=="modern_pause")
	show_info();_notification(NOTIFICATION_WM_GO_BACK_REQUEST)
	assert(modern.suspended and overlay_kind=="modern_pause" and modern.game.clock==paused_clock)
	show_menu();start_retro();pause_retro()
	show_help();assert(help_page==2 and retro.suspended)
	_notification(NOTIFICATION_WM_GO_BACK_REQUEST)
	assert(retro.suspended and overlay_kind=="retro_pause")
	show_menu()
	print("PASS: Help/Info return to paused runs without resuming or restarting.")

	assert(safe_insets(Vector2(720,1280)).y>=64 if "--safe-preview" in OS.get_cmdline_user_args() else true)
	show_menu()
	print("PASS: Godot scene, safe areas, customer arrivals, station/drink button signals, order meters, scoring, venue transition, settings, and pause.")
	music_player.stop();music_player.stream=null
	ambience_player.stop();ambience_player.stream=null
	for p in players.values():p.stop();p.stream=null
	track_streams.clear()
	await get_tree().create_timer(.3).timeout
	get_tree().quit()

func test_modern_pacing():
	# The actual state machine must give a new player time to react,
	# not just report lower numbers in the HUD.
	var run:=ModernLaneState.new()
	run.rng.seed=7
	run.configure_run("career",0,false);run.reset()
	assert(run.guests.size()==2 and run.to_spawn==4)
	assert(run.stage_speed()<=.033 and run.stage_interval()>=4.3 and run.return_speed()<=.15 and run.catch_window()>=.125)
	for i in range(50):run.tick(.2)
	assert(run.strikes==0 and run.guests.size()<=4,"Ten seconds to learn the opening lanes")
	# Slow deliberate player: one decision every 1.5 s, not a frame-perfect
	# bot. Prioritize incoming empties, then the nearest eligible guest.
	# This verifies three early stages with no need to spam serve.
	for initial_seed in [7,93,305]:
		run.rng.seed=initial_seed
		run.reset()
		var decision:float=0.
		for i in range(2400):
			if run.wave>=4 or run.state=="lost":break
			if run.in_shell_bonus() and run.shell_game.phase==CupShellState.Phase.PICK:run.choose_shell_cup(run.shell_game.target_slot())
			if run.state=="playing" and decision<=.0001:
				var next_return:Dictionary={}
				for glass in run.returns:
					if next_return.is_empty() or glass.x<next_return.x:next_return=glass
				if not next_return.is_empty() and next_return.x<.32:
					run.select_lane(next_return.lane)
				else:
					var target:Dictionary={}
					for g in run.guests:
						if g.phase!="walk":continue
						var in_flight:bool=false
						for cup in run.cups:
							if cup.lane==g.lane:in_flight=true
						if not in_flight and (target.is_empty() or g.x<target.x):target=g
					if not target.is_empty():
						run.select_lane(target.lane);run.begin_pour()
					elif not next_return.is_empty():run.select_lane(next_return.lane)
				decision=1.5
			run.tick(.10);decision=maxf(0.,decision-.10)
		assert(run.wave>=4 and run.strikes<=1,"Early levels playable with deliberate inputs: seed "+str(initial_seed)+" level "+str(run.wave)+" strikes "+str(run.strikes))
	print("PASS: modern gentle opening, slower arrivals and empties, forgiving catch, three early levels at deliberate decision speed.")

func test_modern_lanes():
	test_modern_pacing()
	show_menu();modern_fill_required=false;menu_actions[0].pressed.emit()
	var r:ModernLaneState=modern.game
	assert(modern.active and not venue_picker.visible and r.venue==0 and r.wave==1)
	var b:ModernLaneBoard=modern.board
	assert(r.guests.size()==2 and b.room.rails.size()==4 and is_instance_valid(b.room.bartender_rig))
	for sz in [Vector2(360,640),Vector2(390,844),Vector2(412,915),Vector2(720,1280),Vector2(720,1600),Vector2(640,360),Vector2(1280,720),Vector2(1536,709),Vector2(1920,720)]:
		var area:=Rect2(8,30,sz.x-16,sz.y-50)
		modern.layout_in(area,sz)
		assert(area.encloses(modern.board.get_rect()) and area.encloses(modern.footer.get_rect()))
		for lane in range(4):
			var pt:Vector2=b.screen_point(lane,.5)
			assert(b.closest_lane(pt)==lane,"Projected lane hit")
			var room:ModernLaneRoom=b.room
			var center:Vector3=room.rail_point(lane,.5)
			assert(room.bar_width<=room.MAX_RAIL_LENGTH+.001 and room.bar_width>=room.MIN_RAIL_LENGTH-.001,"Compact counter length")
			var aspect:float=b.size.x/b.size.y
			var old_size:float=12.9 if aspect<1. else 13.6+maxf(0.,aspect-2.)*.50
			var prior_width:float=maxf(4.35,old_size*aspect*.87-(1.60 if aspect<1. else 2.35)-absf(sin(room.camera_yaw))*9.)
			if b.portrait_layout:
				var fraction:float=absf(b.screen_point(lane,0.).x-b.screen_point(lane,1.).x)/b.size.x
				assert(fraction>.72 and fraction<.77,"Portrait full width rail "+str(sz)+" "+str(fraction))
				assert(absf(pt.y/b.size.y-(room.PHONE_FIRST_RAIL_CENTER+lane*room.PHONE_RAIL_STEP))<.025,"Portrait consistent lane rows "+str(sz)+" "+str(pt/b.size))
				assert(is_equal_approx(room.camera.size*aspect,room.PHONE_SPAN))
				for x in [0.,.5,1.]:
					var top:Vector3=room.guest_point(0,x)+Vector3(0.,PatronRig.standard_height(0)*room.render_actor_scale()+.08,-.35)
					var cabinet:=Vector3(top.x,0.,room.backbar.position.z+room.BACKBAR_FRONT_Z)
					var top_y:float=room.camera.unproject_position(top).y
					var cabinet_y:float=room.camera.unproject_position(cabinet).y
					assert((top_y-cabinet_y)/float(b.scene_view.size.y)>.020,"Clear floor behind rear-row patron "+str(sz)+" clearance "+str((top_y-cabinet_y)/float(b.scene_view.size.y)))
				assert(room.render_actor_scale()>room.ACTOR_SCALE)
				assert(room.floor_surface.get_shader_parameter("readability")>.8)
			else:
				assert(room.camera.size<old_size and room.ACTOR_SCALE>1.,"Larger graphics and closer framing")
				assert(room.bar_width<prior_width,"Counter shorter than v0.5.3")
			assert(is_instance_valid(room.backbar) and room.backbar.prop_count>200,"Modeled shelves and bottles")
			for wing in room.side_lounges:
				assert(wing.prop_count>10)
				if wing.visible:assert(absf(wing.position.x)-wing.WING_HALF_WIDTH>=room.service_aisle_x()+room.DECOR_GAP-.001,"Furniture outside serving aisles")
			var guest:Vector3=room.guest_point(lane,.5)
			var server:Vector3=room.bartender_point(lane,.5)
			assert(is_equal_approx(room.rails[lane].scale.z*room.BUILD_DEPTH,room.COUNTER_DEPTH),"Slender counter depth")
			assert(guest.z<center.z-room.COUNTER_DEPTH*.5-.30 and server.z>center.z+room.COUNTER_DEPTH*.5+.30,"Patron and bartender on opposite sides")
			assert(room.lane_spacing-room.GUEST_OFFSET-room.BARTENDER_OFFSET>1.,"Shared aisle clearance")
			var clip:=Rect2(Vector2.ZERO,b.size).grow(3.)
			for x in [0.,1.]:
				assert(clip.has_point(b.screen_point(lane,x)),"Modern rail clipped: "+str(sz)+" lane "+str(lane)+" x "+str(x)+" p "+str(b.screen_point(lane,x))+" board "+str(b.size))
				# Character bounds, not just the countertop, must stay in
				# view even on ultrawide phones. Check both guest and player.
				for base in [b.room.guest_point(lane,x),b.room.bartender_point(lane,x),Vector3(room.service_aisle_x(),0.,server.z)]:
					var top_y:float=PatronRig.standard_height(0)*room.render_actor_scale()+.08 if b.portrait_layout else 2.55
					for corner in [Vector3(-.37,0.,-.28),Vector3(.37,0.,.28),Vector3(-.37,top_y,-.35),Vector3(.37,top_y,.35)]:
						var projected:Vector2=b.room.camera.unproject_position(base+corner)*b.size/Vector2(b.scene_view.size)
						assert(clip.has_point(projected),"Modern character clipped "+str(sz)+" lane "+str(lane)+" base "+str(base)+" projected "+str(projected))
		assert(modern.pour_button.position.x>modern.footer.size.x*.5)
	layout()
	for lane in range(4):
		var pos:Vector2=b.get_global_rect().position+b.screen_point(lane,.50)
		viewport_pointer(pos,true,true);viewport_pointer(pos,false,true)
		assert(r.selected==lane,"Actual modern lane touch "+str(lane))
	r.guests.clear();r.cups.clear();r.returns.clear();r.departing.clear();r.tips.clear();r.to_spawn=0
	r.spawn_guest(1,.34);r.select_lane(1);b.sync_scene(0.)
	var g_id:int=r.guests[0].id
	assert(b.room.actors.has(g_id))
	var actor:Node3D=b.room.actors[g_id]
	# Rotation during a paused shift must update the visible world and
	# keep the exact normalized gameplay state.
	pause_modern()
	var snapshot_score:int=r.score
	var snapshot_pos:float=r.guests[0].x
	var phone:=Vector2(390,844)
	modern.layout_in(Rect2(8,30,phone.x-16,phone.y-50),phone)
	assert(b.room.portrait_layout and actor.position.distance_to(b.room.guest_point(1,snapshot_pos))<.01,"Paused portrait actor follows resized rail")
	assert(b.room.bartender.position.distance_to(b.room.bartender_point(r.selected,r.player_pos))<.01,"Paused portrait bartender follows resized rail")
	assert(r.selected==1 and r.score==snapshot_score and r.guests[0].x==snapshot_pos and modern.suspended)
	var wide:=Vector2(1280,720)
	modern.layout_in(Rect2(8,30,wide.x-16,wide.y-50),wide)
	assert(not b.room.portrait_layout and actor.position.distance_to(b.room.guest_point(1,snapshot_pos))<.01,"Landscape rotation restores world")
	resume_modern();layout()
	assert(actor.position.z<b.room.lane_z(1)-b.room.COUNTER_DEPTH*.5)
	var prior:Vector3=actor.position
	r.guests[0].x-=.025;b.sync_scene(.1)
	assert(actor.transform.basis.z.normalized().dot((actor.position-prior).normalized())>.99,"Guest faces forward when approaching")
	prior=actor.position
	r.guests[0].phase="push";r.guests[0].x+=.025;b.sync_scene(.1)
	assert(actor.transform.basis.z.normalized().dot((actor.position-prior).normalized())>.99,"Guest faces departure direction")
	var reusable_glass:Node3D=b.room.held[g_id]
	r.guests[0].phase="walk";b.sync_scene(0.)
	assert(not reusable_glass.visible)
	r.guests[0].phase="push";b.sync_scene(0.)
	assert(b.room.held[g_id]==reusable_glass and reusable_glass.visible,"Reuse held glass across repeated service")

	var existing:Dictionary=r.guests.pop_front()
	r.departing.append({"id":g_id,"lane":1,"x":existing.x,"kind":existing.kind})
	prior=actor.position;r.departing[0].x+=.025;b.sync_scene(.1)
	assert(actor.transform.basis.z.normalized().dot((actor.position-prior).normalized())>.99,"Departing guest faces exit")
	r.departing.clear();existing.phase="walk";r.guests.append(existing);b.sync_scene(0.)
	var bartender:Node3D=b.room.bartender
	# Start mid-counter; a lane change must route around the rightmost
	# end, never through a countertop. Check the actual animated path.
	r.player_pos=.5;b.sync_scene(0.)
	r.select_lane(3)
	var crossed:bool=false
	for step in range(90):
		prior=bartender.position;b.sync_scene(.016)
		var travel:Vector3=bartender.position-prior
		if travel.length()>.006:
			assert(bartender.transform.basis.z.normalized().dot(travel.normalized())>.99,"Bartender faces movement")
		if absf(travel.z)>.020:
			crossed=true
			assert(bartender.position.x>=b.room.service_aisle_x()-.015,"No movement through counters")
	assert(crossed and bartender.position.distance_to(b.room.bartender_point(3,0.))<.01,"Right-side aisle path reaches selected bar")
	assert(bartender.position.z>b.room.lane_z(3)+b.room.COUNTER_DEPTH*.5)
	r.select_lane(1);b.sync_scene(0.)
	prior=bartender.position;r.player_pos=.12;b.sync_scene(.1)
	assert(bartender.transform.basis.z.normalized().dot((bartender.position-prior).normalized())>.99,"Bartender faces counter travel")
	r.player_pos=0.;b.sync_scene(0.)
	retro_pointer(modern.pour_button,true,true);retro_pointer(modern.pour_button,false,true)
	assert(r.cups.size()==1)
	for i in range(5):r.tick(.1);b.sync_scene(.1)
	assert(r.served==1 and r.score>0)
	for i in range(15):r.tick(.1);b.sync_scene(.1)
	assert(r.returns.size()==1 and b.room.pool_empty.size()>=1)
	r.returns[0].x=.11;r.select_lane(1);r.tick(.15);b.sync_scene(.15)
	assert(r.caught==1)
	# Cash remains a normal tip at the exact same normalized coordinate;
	# verify collection, score, crowd cooldown and visual pooling.
	r.tips.clear();r.tips.append({"lane":1,"x":.25,"ttl":5.});b.sync_scene(0.)
	assert(b.room.pool_tip.size()>0 and b.room.pool_tip[0].visible)
	var tip_score:int=r.score
	r.select_lane(1);r.player_pos=.25;r.tick(.05);b.sync_scene(.05)
	assert(r.tips.is_empty() and r.score==tip_score+240 and r.relax_time>0. and not b.room.pool_tip[0].visible,"Cash collection: remaining "+str(r.tips.size())+" scored "+str(r.score-tip_score)+" cooldown "+str(r.relax_time)+" state "+r.state)
	pause_modern();assert(modern.suspended)
	assert(b.render_suspended and b.scene_view.render_target_update_mode==SubViewport.UPDATE_ONCE,"Pause must stop continuous 3D rendering")
	resume_modern();assert(not modern.suspended)
	assert(not b.render_suspended and b.scene_view.render_target_update_mode==SubViewport.UPDATE_ALWAYS,"Resume must restore rendering")
	r.guests.clear();r.cups.clear();r.returns.clear();r.departing.clear();r.to_spawn=0
	r.tick(.1)
	assert(r.state=="between")
	for i in range(12):r.tick(.2)
	modern.consume_events();b.sync_scene(.05)
	assert(r.venue==0 and r.wave==2 and b.room.theme_index==0 and music_key=="saloon")
	end_round_for_test(r)
	for i in range(12):r.tick(.2)
	modern.consume_events();b.sync_scene(.05)
	assert(r.venue==0 and r.wave==3 and r.round_in_venue()==ModernLaneState.ROUNDS_PER_VENUE)
	end_round_for_test(r)
	assert(r.venue_bonus_next() and r.next_bonus_is_shell())
	assert_shell_bonus_transition(modern,r,1,true)
	for i in range(2):r.advance_wave()
	assert(r.venue==1 and r.wave==6 and not r.next_bonus_is_shell())
	end_round_for_test(r)
	for i in range(11):r.tick(.2)
	modern.refresh();b.sync_scene(0.)
	assert(r.state=="bonus" and r.venue==1 and modern.pour_button.disabled)
	assert(modern.title_label.text=="CUP BONUS" and modern.wave_label.text=="CUPS 0/6")
	var cleared_points:int=r.score
	var strikes_before:int=r.strikes
	for i in range(160):
		if not r.returns.is_empty():r.select_lane(r.returns[0].lane)
		r.tick(.1)
		if r.state=="bonus_clear":break
	assert(r.state=="bonus_clear" and r.bonus_caught==RetroRushState.BONUS_GLASS_COUNT)
	assert(r.score==cleared_points+RetroRushState.BONUS_GLASS_COUNT*RetroRushState.BONUS_GLASS_POINTS+RetroRushState.BONUS_PERFECT_POINTS)
	assert(r.strikes==strikes_before)
	for i in range(12):r.tick(.2)
	modern.consume_events();b.sync_scene(.05);modern.refresh()
	assert(r.venue==2 and r.wave==7 and b.room.theme_index==2 and music_key=="diner" and not modern.pour_button.disabled)
	var score_before:int=r.score
	var lives_before:int=r.lives()
	var circuit_levels:int=ShiftState.VENUES.size()*ModernLaneState.ROUNDS_PER_VENUE
	for level in range(8,circuit_levels*2+2):
		var old_speed:float=r.stage_speed()
		var old_return:float=r.return_speed()
		var old_interval:float=r.stage_interval()
		r.advance_wave();modern.consume_events();b.sync_scene(.05)
		assert(r.state=="playing" and r.venue==floori(float(level-1)/ModernLaneState.ROUNDS_PER_VENUE)%ShiftState.VENUES.size() and r.wave==level)
		assert(r.stage_speed()>old_speed and r.return_speed()>old_return and r.stage_interval()<old_interval)
		assert(music_key==ShiftState.VENUES[r.venue].track and b.room.theme_index==r.venue)
		assert(r.score==score_before and r.lives()==lives_before)
	# Restart returns to the first venue, even after multiple circuits.
	r.reset();assert(r.venue==0 and r.wave==1 and r.venues_cleared==0)
	start_modern("practice",5);r.fail("test");assert(r.strikes==0 and r.state=="playing")
	r.advance_wave();assert(r.venue==5 and r.wave==2)
	show_menu();menu_actions[1].pressed.emit()
	assert(r.mode=="endless" and r.venue==0 and r.wave==1 and not venue_picker.visible)
	r.advance_wave();assert(r.venue==0 and r.wave==2)
	r.advance_wave();assert(r.venue==0 and r.wave==3)
	end_round_for_test(r)
	assert_shell_bonus_transition(modern,r,1,false)
	for i in range(2):r.advance_wave()
	end_round_for_test(r)
	for i in range(11):r.tick(.2)
	assert(r.state=="bonus")
	assert_cup_bonus_misses_are_safe(r)
	assert(r.wave==7 and r.venue==2)
	show_menu()
	print("PASS: modern slender counters, opposite-side patrons, unobstructed bartender lane changes, real tap launches, customer pushback, return catch, pause, two complete 24-level circuits, alternating shell and cup bonuses, direction-correct gait, practice and endless.")
func end_round_for_test(r:RetroRushState):
	r.guests.clear();r.cups.clear();r.returns.clear();r.departing.clear();r.tips.clear();r.to_spawn=0
	r.tick(.05)
	assert(r.state=="between")
func assert_shell_bonus_transition(arcade:RetroArcade,r:RetroRushState,next_room:int,correct:bool):
	var wave_before:int=r.wave
	var strikes_before:int=r.strikes
	var score_before:int=r.score
	for i in range(11):r.tick(.2)
	assert(r.in_shell_bonus() and r.shell_game.phase==CupShellState.Phase.REVEAL)
	arcade.refresh()
	assert(arcade.shell_board.visible and not arcade.board.visible and arcade.title_label.text=="SHELL GAME")
	assert(not r.choose_shell_cup(0),"Cannot pick before shuffling completes")
	var token_before:int=r.shell_game.target_id
	for i in range(100):
		r.tick(.1)
		if r.shell_game.phase==CupShellState.Phase.PICK:break
	assert(r.shell_game.phase==CupShellState.Phase.PICK and r.shell_game.swaps_finished==CupShellState.SWAP_COUNT)
	assert(r.shell_game.target_id==token_before and r.shell_game.slots.size()==CupShellState.CUP_COUNT)
	var unique:Dictionary={}
	for id in r.shell_game.slots:unique[id]=true
	assert(unique.size()==CupShellState.CUP_COUNT)
	var chosen:int=r.shell_game.target_slot() if correct else posmod(r.shell_game.target_slot()+1,CupShellState.CUP_COUNT)
	arcade.refresh()
	var pos:Vector2=arcade.shell_board.get_global_rect().position+arcade.shell_board.slot_hit(chosen).get_center()
	viewport_pointer(pos,true,true);viewport_pointer(pos,false,true)
	assert(r.shell_game.phase==CupShellState.Phase.RESULT and r.shell_game.correct==correct,"Actual shell cup touch must resolve selection")
	assert(not r.choose_shell_cup(chosen),"Result cannot be scored twice")
	assert(r.score==score_before+(CupShellState.CORRECT_POINTS if correct else 0) and r.strikes==strikes_before)
	for i in range(14):r.tick(.2)
	arcade.consume_events();arcade.refresh()
	if arcade is ModernLaneArcade:(arcade.board as ModernLaneBoard).sync_scene(0.)
	assert(r.wave==wave_before+1 and r.room_index()==next_room and r.strikes==strikes_before and not arcade.shell_board.visible)
func assert_cup_bonus_misses_are_safe(r:RetroRushState):
	var strikes_before:int=r.strikes
	var score_before:int=r.score
	var wave_before:int=r.wave
	for i in range(160):
		for lane in range(RetroRushState.LANES):
			if not r.returns.any(func(glass):return glass.lane==lane):
				r.select_lane(lane);break
		r.tick(.1)
		if r.wave>wave_before:break
	assert(r.wave==wave_before+1 and r.strikes==strikes_before and r.bonus_caught==0 and r.score==score_before)
func retro_pointer(button:Button,down:bool,touch:bool):
	viewport_pointer(button.get_global_rect().get_center(),down,touch)
func viewport_pointer(pos:Vector2,down:bool,touch:bool,index:int=0):
	# Exercise viewport GUI routing, not just direct signal emission.
	if touch:
		var event:=InputEventScreenTouch.new()
		event.position=pos;event.index=index;event.pressed=down
		get_viewport().push_input(event,true)
	else:
		var event:=InputEventMouseButton.new()
		event.position=pos;event.global_position=pos;event.button_index=MOUSE_BUTTON_LEFT;event.pressed=down
		event.button_mask=MOUSE_BUTTON_MASK_LEFT if down else 0
		get_viewport().push_input(event,true)

func test_retro():
	show_menu()
	menu_actions[3].pressed.emit()
	assert(retro_options.visible and not retro.active,"OG setup opens before play")
	# Both dimensions are exercised, including safe-area constraints and actual controls.
	for sz in [Vector2(360,640),Vector2(390,844),Vector2(412,915),Vector2(720,1280),Vector2(720,1600),Vector2(640,360),Vector2(1280,720),Vector2(1536,709)]:
		var area:=Rect2(8,30,sz.x-16,sz.y-50)
		retro_options.layout_in(area,sz)
		assert(area.encloses(retro_options.card.get_rect()))
		var bounds:=Rect2(Vector2.ZERO,retro_options.card.size)
		for node in retro_options.card.get_children():
			assert(bounds.grow(.1).encloses(node.get_rect()),"OG option out of card: "+str(sz)+" "+str(node.get_rect())+" "+str(bounds))
	layout()
	retro_options.set_level(1)
	retro_pointer(retro_options.instant,true,true)
	retro_pointer(retro_options.instant,false,true)
	assert(og_difficulty==1 and not og_fill_required)
	var config:=make_settings_config()
	var saved_config:=ConfigFile.new()
	assert(saved_config.parse(config.encode_to_text())==OK)
	og_difficulty=4;og_fill_required=true
	read_og_settings(saved_config)
	assert(og_difficulty==1 and not og_fill_required,"OG preferences round trip")
	retro_pointer(retro_options.play,true,false)
	retro_pointer(retro_options.play,false,false)
	assert(retro.active and retro.visible and shift.state=="retro" and not retro_options.visible)
	assert(not retro.game.fill_required and retro.game.difficulty==1)
	var instant_state:RetroRushState=retro.game
	var slow_speed:float=instant_state.stage_speed()
	var slow_return:float=instant_state.return_speed()
	var slow_interval:float=instant_state.stage_interval()
	retro_pointer(retro.pour_button,true,true)
	assert(instant_state.cups.size()==1 and not instant_state.pouring,"Easy Instant Serve: real touch launches one")
	retro_pointer(retro.pour_button,false,true)
	assert(instant_state.cups.size()==1,"Touch release must not launch twice")
	for i in range(15):instant_state.tick(.1)
	assert(instant_state.served==1 and instant_state.score>0,"Easy Instant Serve: drink reached a customer")
	# Walk away and simulate a stuck walk input. A single real pointer
	# press in Easy/no-fill mode must return to the tap and serve once.
	instant_state.set_walk(1);instant_state.tick(.15)
	assert(instant_state.player_pos>.025 and instant_state.walk_dir==1)
	retro_pointer(retro.pour_button,true,false)
	assert(instant_state.cups.size()==1 and instant_state.player_pos==0. and instant_state.walk_dir==0,"Easy Instant Serve: return and launch")
	retro_pointer(retro.pour_button,false,false)
	assert(instant_state.cups.size()==1,"Mouse release must not launch twice")
	# Verify the launched cup actually reaches a waiting guest.
	instant_state.spawn_guest(instant_state.selected,.40)
	for i in range(12):instant_state.tick(.1)
	assert(instant_state.served>=2 and instant_state.score>0,"Easy Instant Serve: second drink reached a customer")
	print("PASS: Easy/no-fill real touch, mouse, single launch, automatic tap return and customer service.")
	pause_retro();show_og_options()
	assert(retro_options.visible and retro.suspended and og_options_in_run)
	retro_options.set_level(4)
	assert(instant_state.stage_speed()>slow_speed and instant_state.return_speed()>slow_return and instant_state.stage_interval()<slow_interval)
	retro_options.back.pressed.emit();assert(overlay_kind=="retro_pause" and retro.suspended)
	show_og_options();retro_options.set_level(2);retro_options.hold.pressed.emit();retro_options.play.pressed.emit()
	assert(not retro.suspended and not retro_options.visible and instant_state.fill_required and instant_state.difficulty==2)
	# Start a clean classic-timing session for existing regression coverage.
	start_retro()
	assert(retro.active and retro.visible and shift.state=="retro")
	assert(music_key=="retro" and music_player.stream!=null and music_player.stream.loop)
	var r:RetroRushState=retro.game
	var layouts:Array[Vector2]=[Vector2(360,640),Vector2(390,844),Vector2(412,915),Vector2(720,1280),Vector2(720,1600),Vector2(640,360),Vector2(1280,720),Vector2(1536,709),Vector2(1920,720),Vector2(1024,768)]
	for sz in layouts:
		var area=Rect2(8,30,sz.x-16,sz.y-50)
		retro.layout_in(area,sz)
		# Call the actual draw geometry path even in headless CI. Previously
		# a runtime typed-array assignment prevented the lane end from resetting.
		retro.board.prepare_geometry()
		for lane in range(RetroRushState.LANES):
			var board:RetroBoard=retro.board
			var left:Vector2=board.rail_point(lane,.98)
			var right:Vector2=board.rail_point(lane,.055)
			var sprite_pad:float=7.*board.sprite_unit()
			assert(left.x-sprite_pad>=0. and right.x+sprite_pad<=board.logical.x,"OG projected actors clipped: "+str(sz))
			assert(board.lane_end[lane]<board.logical.x,"OG rail clipped: "+str(sz))
			assert(left.x<right.x and left.y>right.y,"OG right-hand tap and angled rail")
			if board.portrait_layout:
				var fraction:float=(board.lane_end[lane]-board.lane_start[lane])/board.logical.x
				assert(fraction>=.70 and fraction<=.88,"OG full width portrait rail "+str(sz)+" "+str(fraction))
				assert(absf(board.rail_y(lane,.5)/board.logical.y-(RetroBoard.PHONE_FIRST_CENTER+lane*RetroBoard.PHONE_LANE_STEP))<.065,"OG consistent rows "+str(sz)+" "+str(board.rail_y(lane,.5)/board.logical.y))
				assert(retro.up_button.size.y>=42. and retro.pour_button.size.x>=88.,"Large portrait touch targets")
			else:
				var width:float=board.lane_end[lane]-board.lane_start[lane]
				assert(width<=board.logical.y*board.WIDE_RAIL_HEIGHT_RATIO+.01,"Landscape rail has a fixed visual length cap")
				assert(width/board.logical.x<=board.WIDE_RAIL_MAX_FRACTION+.001,"Landscape rail does not stretch edge to edge")
				assert(absf((board.lane_start[lane]+board.lane_end[lane])*.5-board.logical.x*.5)<.01,"Centered arcade rail")
				assert(width/(board.lane_end[3]-board.lane_start[3])>=.918,"Gentle landscape taper")
				assert(board.closest_lane(board.rail_point(lane,.15)*board.px)==lane and board.closest_lane(board.rail_point(lane,.85)*board.px)==lane,"Both compact rail ends select the same lane")
			assert(board.rail_point(lane,.5).is_equal_approx(board.rail_point(lane,0.).lerp(board.rail_point(lane,1.),.5)))
			var board_clip:=Rect2(Vector2.ZERO,board.logical-Vector2(0.,15.))
			for x in [0.,.5,1.]:
				var guest_rect:Rect2=board.guest_bounds(lane,x)
				var player_rect:Rect2=board.bartender_bounds(lane,x)
				assert(board_clip.encloses(guest_rect) and board_clip.encloses(player_rect),"OG layered actor clipped "+str(sz)+" lane "+str(lane)+" at "+str(x)+" guest "+str(guest_rect)+" bartender "+str(player_rect))
				var edge:float=board.rail_y(lane,x)
				assert(guest_rect.end.y>edge-board.counter_depth(lane) and guest_rect.end.y<edge+board.counter_face(lane),"Patron feet occluded behind solid counter")
				assert(player_rect.end.y>edge+board.counter_face(lane),"Bartender feet on near aisle")
			var touch:=InputEventScreenTouch.new()
			touch.pressed=true;touch.position=board.rail_point(lane,.5)*board.px
			board._gui_input(touch)
			assert(retro.game.selected==lane,"OG tap hit tracks angled rail")
		for c in [retro.header,retro.footer,retro.board]:
			assert(area.encloses(c.get_rect()),"OG bounds at "+str(sz))
		var bounds=Rect2(Vector2.ZERO,retro.footer.size)
		for c in [retro.up_button,retro.down_button,retro.left_button,retro.right_button,retro.pour_button,retro.lane_group,retro.serve_group]:
			assert(bounds.grow(.1).encloses(c.get_rect()),"OG button bounds "+str(sz)+" control="+str(c.name)+" bounds="+str(bounds)+" rect="+str(c.get_rect()))
		# Direction pad must be clustered at the lower left and the right
		# thumb action must be isolated. Test both portrait and landscape.
		assert(retro.up_button.position.x==retro.down_button.position.x)
		assert(retro.up_button.position.y<retro.down_button.position.y)
		assert(retro.left_button.position.x<retro.up_button.position.x and retro.right_button.position.x>retro.up_button.position.x)
		assert(retro.lane_group.get_rect().end.x<retro.serve_group.position.x)
		assert(retro.pour_button.position.x>retro.footer.size.x*.5 and retro.pour_button.size.y>=retro.up_button.size.y*1.8)
		for arrow in [retro.up_button,retro.down_button,retro.left_button,retro.right_button]:
			assert(arrow.text=="" and arrow.icon!=null and arrow.icon.get_size()==Vector2(64,64),"Font-independent direction icon")
			assert(arrow.get_theme_constant("icon_max_width")>=16)
		assert(retro.pour_button.text=="SERVE")
	layout()
	# Two independent fingers: the lane key can remain held while a
	# second finger starts and releases a full serving on that lane.
	var lane_pos:Vector2=retro.up_button.get_global_rect().get_center()
	var serve_pos:Vector2=retro.pour_button.get_global_rect().get_center()
	retro.select(1)
	viewport_pointer(lane_pos,true,true,0)
	assert(r.selected==0)
	viewport_pointer(serve_pos,true,true,1)
	assert(r.pouring and retro.touch_actions.size()==2)
	viewport_pointer(lane_pos,false,true,0)
	assert(r.pouring and retro.touch_actions.size()==1)
	for i in range(4):r.tick(.11)
	retro.refresh();assert(retro.pour_button.text=="RELEASE")
	viewport_pointer(serve_pos,false,true,1)
	assert(r.cups.size()==1 and not r.pouring and retro.touch_actions.is_empty())
	# No double-fire from a mobile emulated mouse event; ordinary mouse
	# still works. Pressing a movement arrow then pausing clears its hold.
	var emulated:=InputEventMouseButton.new()
	emulated.device=InputEvent.DEVICE_ID_EMULATION;emulated.position=serve_pos;emulated.global_position=serve_pos;emulated.button_index=MOUSE_BUTTON_LEFT
	emulated.pressed=true;get_viewport().push_input(emulated,true)
	assert(not r.pouring)
	emulated.pressed=false;get_viewport().push_input(emulated,true)
	var walk_pos:Vector2=retro.left_button.get_global_rect().get_center()
	viewport_pointer(walk_pos,true,true,0);assert(r.walk_dir==1)
	pause_retro();assert(r.walk_dir==0 and retro.touch_actions.is_empty())
	viewport_pointer(walk_pos,false,true,0)
	resume_retro()
	print("PASS: split two-thumb layout, direction-only controls, independent simultaneous touches and pause cleanup.")
	r.guests.clear();r.cups.clear();r.returns.clear();r.departing.clear();r.tips.clear()
	r.spawn_guest(0,.30);r.spawn_timer=99;r.to_spawn=8;r.cooldown=0.
	retro.select(0)
	retro.up_button.pressed.emit();assert(r.selected==3)
	retro.down_button.pressed.emit();assert(r.selected==0)
	# Partial pour cannot launch, using actual viewport touch events.
	retro_pointer(retro.pour_button,true,true)
	r.tick(.1);retro.refresh()
	assert(retro.pour_fill.visible and retro.pour_fill.size.x>0. and retro.pour_fill.size.x<retro.pour_button.size.x)
	assert(retro.pour_fill.position.y>retro.pour_button.size.y*.7,"Fill cannot cover label")
	retro_pointer(retro.pour_button,false,true);assert(r.cups.is_empty())
	assert(not retro.pour_fill.visible)
	# Actual hold and release, pushback, drinking, empty return.
	retro_pointer(retro.pour_button,true,true)
	for i in range(4):r.tick(.11)
	assert(r.fill>=RetroRushState.FILL_READY)
	retro.refresh()
	assert(retro.pour_fill.visible and retro.pour_fill.color==RetroArcade.AQUA)
	retro_pointer(retro.pour_button,false,true);assert(r.cups.size()==1)
	assert(not retro.pour_fill.visible)
	for i in range(7):r.tick(.12)
	assert(r.served==1 and r.score>0 and r.cups.is_empty() and r.guests.size()==1)
	assert(r.guests[0].x>.30 and r.guests[0].phase=="drink")
	for i in range(10):r.tick(.12)
	assert(r.returns.size()==1 and r.guests[0].phase=="walk")
	# Walk away from tap for an early catch; return prevents pouring away from tap.
	retro.left_button.button_down.emit()
	for i in range(5):r.tick(.10)
	retro.left_button.button_up.emit()
	assert(r.player_pos>.25 and r.walk_dir==0)
	retro.pour_button.button_down.emit();assert(not r.pouring)
	for i in range(12):r.tick(.10)
	assert(r.caught==1 and r.strikes==0)
	r.tips.append({"lane":0,"x":r.player_pos,"ttl":4.})
	r.tick(.05);assert(r.relax_time>0. and r.tips.is_empty())
	# Snap to tap and clear a customer already near the entrance.
	retro.select(1);assert(r.player_pos==0.)
	r.guests.clear();r.returns.clear();r.cups.clear()
	r.spawn_guest(1,.90)
	retro.pour_button.button_down.emit()
	for i in range(4):r.tick(.11)
	retro.pour_button.button_up.emit()
	for i in range(14):r.tick(.12)
	assert(r.cleared==1 and r.guests.is_empty())
	var awarded:int=r.score
	retro.select(2);r.returns.append({"lane":1,"x":.02,"tip":false})
	for i in range(4):r.tick(.15)
	assert(r.strikes==1 and r.score==awarded)
	# All three independent failure conditions.
	r.spawn_guest(0,.09);r.tick(.1);assert(r.strikes==2)
	r.cups.append({"lane":3,"x":1.02});r.tick(.1);assert(r.strikes==3)
	var previous_lives:int=r.lives()
	r.award(12000);assert(r.lives()==previous_lives+1)
	r.guests.clear();r.returns.clear();r.departing.clear();r.cups.clear();r.to_spawn=0
	r.tick(.05);assert(r.state=="between")
	for i in range(11):r.tick(.2)
	assert(r.wave==2 and r.state=="playing")
	# Four distinct original rooms and a 13-stage cycle; bonus never costs lives.
	r.wave=3;r.start_wave()
	assert(r.room_index()==0 and r.next_room_index()==1)
	end_round_for_test(r)
	assert_shell_bonus_transition(retro,r,1,true)
	assert(r.wave==4 and r.room_index()==1)
	r.wave=6;r.start_wave()
	assert(r.room_index()==1 and r.next_room_index()==2)
	r.guests.clear();r.cups.clear();r.returns.clear();r.departing.clear();r.to_spawn=0
	r.tick(.05)
	for i in range(11):r.tick(.2)
	assert(r.state=="bonus")
	retro.refresh()
	assert(retro.title_label.text=="CUP BONUS" and retro.wave_label.text=="CUPS 0/6" and retro.pour_button.disabled)
	var lives_before:int=r.strikes
	var bonus_start_score:int=r.score
	for i in range(100):
		if not r.returns.is_empty():r.select_lane(r.returns[0].lane)
		r.tick(.10)
		if r.wave==7:break
	assert(r.wave==7 and r.room_index()==2 and r.strikes==lives_before and r.bonus_caught==RetroRushState.BONUS_GLASS_COUNT)
	assert(r.score==bonus_start_score+RetroRushState.BONUS_GLASS_COUNT*RetroRushState.BONUS_GLASS_POINTS+RetroRushState.BONUS_PERFECT_POINTS)
	retro.refresh();assert(not retro.pour_button.disabled)
	r.wave=13
	r.bonus_round_index=3 # The previous third-room shell bonus was skipped in this fixture.
	var old_speed:float=r.stage_speed()
	assert(r.room_index()==3 and r.next_room_index()==0)
	r.start_wave()
	end_round_for_test(r)
	for i in range(11):r.tick(.2)
	assert(r.state=="bonus")
	assert_cup_bonus_misses_are_safe(r)
	assert(r.wave==14 and r.room_index()==0 and r.stage_index()==0 and r.loop_index()==1 and r.stage_speed()>.052 and old_speed>.065)
	retro.pause_button.pressed.emit();assert(retro.suspended and overlay_kind=="retro_pause")
	show_settings();close_modal();assert(overlay_kind=="retro_pause")
	resume_retro();assert(not retro.suspended)
	var before:bool=muted
	retro.mute_button.pressed.emit();assert(muted!=before)
	retro.mute_button.pressed.emit();assert(muted==before)
	for i in range(r.lives()):r.fail("test")
	retro.consume_events();assert(r.state=="lost" and overlay_kind=="retro_result")
	show_menu();assert(not retro.visible and menu.visible and shift.state=="menu")
	start_game("practice",0);assert(not retro.active and shift.state=="playing")
	show_menu()
	print("PASS: OG menu, four counters, hold/release, pushback and drinking, early catch, tip cooldown, all failure conditions, extra life, stages, shell and cup bonuses, pause, mute, result, and return to modern mode.")
