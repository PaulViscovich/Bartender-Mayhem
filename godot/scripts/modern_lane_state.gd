class_name ModernLaneState
extends RetroRushState
## Shared sliding-glass physics with an endless original eight-venue level circuit.
## The old retro room sequence and its difficulty/options remain separate.
# Modern-only tuning stays separate from the shared four-lane rules.
const ROUNDS_PER_VENUE:=3
const RAMP_RATE_PER_LEVEL:=.045
const OPENING_GUEST_SPEED:=.032
const GUEST_SPEED_INCREASE:=.112
const OPENING_SPAWN_SECONDS:=4.40
const SPAWN_INTERVAL_REDUCTION_SECONDS:=3.30
const OPENING_RETURN_SPEED:=.145
const RETURN_SPEED_INCREASE:=.32
const OPENING_CATCH_WINDOW:=.13
const PRACTICE_GUEST_SPEED_SCALE:=.66
const PRACTICE_EXTRA_SPAWN_SECONDS:=1.05
const PRACTICE_RETURN_SPEED_SCALE:=.78
const ENDLESS_GUEST_SPEED_SCALE:=1.10
const ENDLESS_SPAWN_INTERVAL_SCALE:=.90
const ENDLESS_RETURN_SPEED_SCALE:=1.06
const OPENING_TOTAL_GUESTS:=6
const MAX_EXTRA_GUESTS:=26
const GUEST_INCREASE_PER_LEVEL:=1.25
const OPENING_ACTIVE_GUESTS:=2
const LEVELS_PER_EXTRA_ACTIVE_GUEST:=2.0
const INITIAL_POSITION:=.84
const INITIAL_SPACING:=.04
const MAX_INITIAL_POSITION:=.96
const OPENING_NOTICE_SECONDS:=3.5
const LEVEL_NOTICE_SECONDS:=2.8
var mode:String="career"
var venue:int=0
var first_venue:int=0
var venues_cleared:int=0
func configure_run(game_mode:String,index:int,requires_fill:bool):
	mode=game_mode;venue=clampi(index,0,ShiftState.VENUES.size()-1)
	first_venue=venue;venues_cleared=0
	configure_options(DEFAULT_DIFFICULTY,requires_fill)
func room_index()->int:return venue
func round_in_venue()->int:return posmod(wave-1,ROUNDS_PER_VENUE)+1
func next_venue_index()->int:return posmod(venue+1,ShiftState.VENUES.size())
func next_room_index()->int:
	return next_venue_index() if mode!="practice" and round_in_venue()==ROUNDS_PER_VENUE else venue
func instant_tap_assist()->bool:return not fill_required
# Start with time to learn the four lanes and empty-glass catch.
# Later levels still increase pressure smoothly, even on subsequent circuits.
func loop_index()->int:return floori(float(wave-1)/(ShiftState.VENUES.size()*ROUNDS_PER_VENUE))
func difficulty_ramp()->float:return 1.-exp(-RAMP_RATE_PER_LEVEL*float(maxi(0,wave-1)))
func stage_speed()->float:
	return (OPENING_GUEST_SPEED+GUEST_SPEED_INCREASE*difficulty_ramp())*(PRACTICE_GUEST_SPEED_SCALE if mode=="practice" else (ENDLESS_GUEST_SPEED_SCALE if mode=="endless" else 1.))
func stage_interval()->float:
	return (OPENING_SPAWN_SECONDS-SPAWN_INTERVAL_REDUCTION_SECONDS*difficulty_ramp())*(ENDLESS_SPAWN_INTERVAL_SCALE if mode=="endless" else 1.)+(PRACTICE_EXTRA_SPAWN_SECONDS if mode=="practice" else 0.)
func return_speed()->float:
	return (OPENING_RETURN_SPEED+RETURN_SPEED_INCREASE*difficulty_ramp())*(PRACTICE_RETURN_SPEED_SCALE if mode=="practice" else (ENDLESS_RETURN_SPEED_SCALE if mode=="endless" else 1.))
func catch_window()->float:
	return lerpf(OPENING_CATCH_WINDOW,CATCH_AT,difficulty_ramp())
func reset():
	venue=first_venue;venues_cleared=0
	super.reset()
func start_wave(initial:bool=false):
	guests.clear();cups.clear();returns.clear();departing.clear();tips.clear()
	cancel_controls();player_pos=0.;prev_player_pos=0.;relax_time=0.
	to_spawn=OPENING_TOTAL_GUESTS+mini(MAX_EXTRA_GUESTS,floori(float(wave-1)*GUEST_INCREASE_PER_LEVEL));spawn_timer=stage_interval()
	cooldown=0.;state="playing";wave_wait=0.
	# Two widely spaced guests on level 1, growing to four by level 5.
	var initial_count:int=mini(LANES,OPENING_ACTIVE_GUESTS+floori(float(wave-1)/LEVELS_PER_EXTRA_ACTIVE_GUEST))
	var lane_order:Array[int]=[selected,posmod(selected+2,LANES),posmod(selected+1,LANES),posmod(selected-1,LANES)]
	for i in range(initial_count):
		spawn_guest(lane_order[i],minf(MAX_INITIAL_POSITION,INITIAL_POSITION+INITIAL_SPACING*float(i)))
	to_spawn-=initial_count
	if initial:
		say("TAP SERVE • CATCH EMPTY GLASSES" if not fill_required else "HOLD SERVE • RELEASE WHEN FULL",OPENING_NOTICE_SECONDS)
	else:
		say("WAVE "+str(wave) if mode=="practice" else "ROUND %d/%d • %s"%[round_in_venue(),ROUNDS_PER_VENUE,ShiftState.VENUES[venue].name],LEVEL_NOTICE_SECONDS)
	if not initial:events.append({"type":"venue","index":venue})
func advance_wave():
	if next_room_index()!=venue:
		venues_cleared+=1
		venue=next_venue_index()
	wave+=1;start_wave()
func fail(reason:String):
	if mode=="practice":
		streak=0;say(reason);events.append({"type":"fail","reason":reason});return
	super.fail(reason)
