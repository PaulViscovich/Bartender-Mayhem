class_name ModernLaneState
extends RetroRushState
## Shared sliding-glass physics with an endless original eight-venue level circuit.
## The old retro room sequence and its difficulty/options remain separate.
var mode:String="career"
var venue:int=0
var first_venue:int=0
var venues_cleared:int=0
func configure_run(game_mode:String,index:int,requires_fill:bool):
	mode=game_mode;venue=clampi(index,0,ShiftState.VENUES.size()-1)
	first_venue=venue;venues_cleared=0
	configure_options(2,requires_fill)
func room_index()->int:return venue
func next_room_index()->int:return venue # Modern mode has its own venue transitions, no retro bonus layout.
func instant_tap_assist()->bool:return not fill_required
# Start with time to learn the four lanes and empty-glass catch.
# Later levels still increase pressure smoothly, even on subsequent circuits.
func loop_index()->int:return floori(float(wave-1)/ShiftState.VENUES.size())
func difficulty_ramp()->float:return 1.-exp(-.045*float(maxi(0,wave-1)))
func stage_speed()->float:
	return (.032+.112*difficulty_ramp())*(.66 if mode=="practice" else (1.10 if mode=="endless" else 1.))
func stage_interval()->float:
	return (4.40-3.30*difficulty_ramp())*(.90 if mode=="endless" else 1.)+(1.05 if mode=="practice" else 0.)
func return_speed()->float:
	return (.145+.32*difficulty_ramp())*(.78 if mode=="practice" else (1.06 if mode=="endless" else 1.))
func catch_window()->float:
	return lerpf(.13,CATCH_AT,difficulty_ramp())
func reset():
	venue=first_venue;venues_cleared=0
	super.reset()
func start_wave(initial:bool=false):
	guests.clear();cups.clear();returns.clear();departing.clear();tips.clear()
	cancel_controls();player_pos=0.;prev_player_pos=0.;relax_time=0.
	to_spawn=6+mini(26,floori(float(wave-1)*1.25));spawn_timer=stage_interval()
	cooldown=0.;state="playing";wave_wait=0.
	# Two widely spaced guests on level 1, growing to four by level 5.
	var initial_count:int=mini(LANES,2+floori(float(wave-1)/2.))
	var lane_order:Array[int]=[selected,posmod(selected+2,LANES),posmod(selected+1,LANES),posmod(selected-1,LANES)]
	for i in range(initial_count):
		spawn_guest(lane_order[i],minf(.96,.84+.04*float(i)))
	to_spawn-=initial_count
	if initial:
		say("TAP SERVE • CATCH EMPTY GLASSES" if not fill_required else "HOLD SERVE • RELEASE WHEN FULL",3.5)
	else:
		say(("WAVE " if mode=="practice" else "LEVEL ")+str(wave)+" • "+ShiftState.VENUES[venue].name,2.8)
	if not initial:events.append({"type":"venue","index":venue})
func advance_wave():
	if mode!="practice":
		venues_cleared+=1
		venue=posmod(first_venue+venues_cleared,ShiftState.VENUES.size())
	wave+=1;start_wave()
func fail(reason:String):
	if mode=="practice":
		streak=0;say(reason);events.append({"type":"fail","reason":reason});return
	super.fail(reason)
