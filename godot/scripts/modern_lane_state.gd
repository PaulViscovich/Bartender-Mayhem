class_name ModernLaneState
extends RetroRushState
## Shared sliding-glass physics with an original eight-venue career.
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
func stage_speed()->float:
	return minf(.18,.063+venue*.0035+float(wave-1)*.008)*(.66 if mode=="practice" else 1.)
func stage_interval()->float:
	return maxf(.76,2.25-venue*.09-float(wave-1)*.13)+(1.05 if mode=="practice" else 0.)
func return_speed()->float:
	return minf(.66,.28+venue*.009+float(wave-1)*.027)*(.78 if mode=="practice" else 1.)
func start_wave(initial:bool=false):
	guests.clear();cups.clear();returns.clear();departing.clear();tips.clear()
	cancel_controls();player_pos=0.;prev_player_pos=0.;relax_time=0.
	to_spawn=8+mini(16,venue+2*(wave-1));spawn_timer=stage_interval()
	cooldown=0.;state="playing";wave_wait=0.
	for lane in range(LANES):
		spawn_guest(lane,.60+float(posmod(lane+wave-1,LANES))*.085)
	to_spawn-=LANES
	say("TAP SERVE • CATCH EMPTY GLASSES" if not fill_required else "HOLD SERVE • RELEASE WHEN FULL",3.5)
	if not initial:events.append({"type":"venue","index":venue})
func advance_wave():
	if mode=="career":
		venues_cleared+=1
		if venues_cleared>=ShiftState.VENUES.size():
			state="complete";cancel_controls();events.append({"type":"complete"});return
		venue=posmod(first_venue+venues_cleared,ShiftState.VENUES.size())
	wave+=1;start_wave()
func fail(reason:String):
	if mode=="practice":
		streak=0;say(reason);events.append({"type":"fail","reason":reason});return
	super.fail(reason)
func tick(dt:float):
	if state=="complete":return
	super.tick(dt)
