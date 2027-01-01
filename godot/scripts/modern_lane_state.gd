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
# Difficulty is tied to the total level, never to the venue number.
# The curve keeps ramping through later circuits without unplayable speeds.
func loop_index()->int:return floori(float(wave-1)/ShiftState.VENUES.size())
func difficulty_ramp()->float:return 1.-exp(-.075*float(maxi(0,wave-1)))
func stage_speed()->float:
	return (.063+.112*difficulty_ramp())*(.66 if mode=="practice" else (1.10 if mode=="endless" else 1.))
func stage_interval()->float:
	return (2.25-1.42*difficulty_ramp())*(.92 if mode=="endless" else 1.)+(1.05 if mode=="practice" else 0.)
func return_speed()->float:
	return (.28+.34*difficulty_ramp())*(.78 if mode=="practice" else (1.06 if mode=="endless" else 1.))
func reset():
	venue=first_venue;venues_cleared=0
	super.reset()
func start_wave(initial:bool=false):
	guests.clear();cups.clear();returns.clear();departing.clear();tips.clear()
	cancel_controls();player_pos=0.;prev_player_pos=0.;relax_time=0.
	to_spawn=8+mini(24,floori(float(wave-1)*1.3));spawn_timer=stage_interval()
	cooldown=0.;state="playing";wave_wait=0.
	for lane in range(LANES):
		spawn_guest(lane,.60+float(posmod(lane+wave-1,LANES))*.085)
	to_spawn-=LANES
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
