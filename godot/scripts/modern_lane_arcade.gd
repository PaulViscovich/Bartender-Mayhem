class_name ModernLaneArcade
extends RetroArcade
signal venue_changed(index:int)
signal campaign_complete(score:int)
var last_venue:int=-1
func create_board()->RetroBoard:return ModernLaneBoard.new()
func _ready():
	game=ModernLaneState.new()
	super._ready()
	header.add_theme_stylebox_override("panel",style(Color("#111e2a"),Color("#344d60")))
	footer.add_theme_stylebox_override("panel",style(Color("#111e2a"),Color("#344d60")))
func start_modern(mode:String,venue:int,best:int,requires_fill:bool,high:bool):
	var state:ModernLaneState=game
	state.configure_run(mode,venue,requires_fill)
	last_venue=venue
	var modern_board:ModernLaneBoard=board
	modern_board.set_quality(high)
	modern_board.activate_venue(venue)
	modern_board.room.reset_visual_actors()
	start_run(best)
	modern_board.set_running(true)
	modern_board.sync_scene(0.)
func end_run():
	super.end_run()
	if is_instance_valid(board):
		var modern_board:ModernLaneBoard=board
		modern_board.set_running(false)
		modern_board.discard_staged()
func set_quality(value:bool):
	if is_instance_valid(board):
		var modern_board:ModernLaneBoard=board
		modern_board.set_quality(value)
func hud_context()->String:return (game as ModernLaneState).mode
func hud_title()->String:return "SHELL GAME" if game.in_shell_bonus() else ("CUP BONUS" if game.in_cup_bonus() else ShiftState.VENUES[(game as ModernLaneState).venue].name)
func hud_wave()->String:
	if game.in_shell_bonus():return "FIVE CUPS"
	if game.in_cup_bonus():return bonus_count_label()
	var state:ModernLaneState=game
	return "WAVE "+str(state.wave) if state.mode=="practice" else "LV %d • R%d/%d"%[state.wave,state.round_in_venue(),state.ROUNDS_PER_VENUE]
func hud_lives()->String:return "PRACTICE ∞" if (game as ModernLaneState).mode=="practice" else "LIVES "+str(game.lives())
func hud_best()->String:return "STREAK ×"+str(maxi(1,game.streak))
func suspension_changed():
	if is_instance_valid(board):
		(board as ModernLaneBoard).set_render_suspended(suspended or game.in_shell_bonus())
func layout_in(area:Rect2,whole:Vector2):
	super.layout_in(area,whole)
	if is_instance_valid(board):
		var modern_board:ModernLaneBoard=board
		modern_board.frame_scene()
	refresh()
	fit_title()
func consume_events():
	var modern_board:ModernLaneBoard=board
	var state:ModernLaneState=game
	var lost:bool=false
	var complete:bool=false
	for e in game.events:
		match e.type:
			"pour":
				cue_requested.emit("pour")
				modern_board.room.serve_anim=.26
			"service":cue_requested.emit("service")
			"catch","wave":cue_requested.emit("catch")
			"fail":cue_requested.emit("fail")
			"lost":lost=true
			"complete":complete=true
			"venue":
				if state.venue!=last_venue:
					last_venue=state.venue;venue_changed.emit(last_venue)
	game.events.clear()
	if lost or complete:
		suspended=true;cancel_controls()
		if complete:campaign_complete.emit(game.score)
		else:game_ended.emit(game.score)
func _process(delta:float):
	if not active or suspended or simulate:return
	game.tick(delta);consume_events();refresh(false)
	var modern_board:ModernLaneBoard=board
	var suspend_render:bool=suspended or game.in_shell_bonus()
	if modern_board.render_suspended!=suspend_render:modern_board.set_render_suspended(suspend_render)
	if not game.in_shell_bonus():modern_board.sync_scene(delta)
