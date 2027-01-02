class_name RetroRushState
extends RefCounted
## Original four-counter arcade rules. x=0 is the tap; x increases toward entrance.
const LANES=4
const MAX_STRIKES=4
const CATCH_AT=.075
const LAUNCH_AT=.055
const FILL_SECONDS=.38
const DIFFICULTIES=["RELAXED","EASY","NORMAL","HARD","EXPERT"]
const SPEEDS=[.50,.75,1.,1.25,1.50]
const WALK_SPEED=.80
# Simulation units: seconds, normalized rail distance (tap=0, entrance=1),
# points, customers, and dimensionless difficulty multipliers.
const TAP_POSITION:=0.0
const DEFAULT_LANE:=1
const DEFAULT_DIFFICULTY:=2
const TAP_TOLERANCE:=.025
const WALK_LIMIT:=.84
const FILL_READY:=.999
const SERVE_COOLDOWN_SECONDS:=.12
const MAX_TICK_SECONDS:=.25
const PREPARE_COOLDOWN_NOTICE_SECONDS:=.25
const DEFAULT_NOTICE_SECONDS:=1.35
const OPTIONS_NOTICE_SECONDS:=2.0
const FIRST_EXTRA_LIFE_POINTS:=12000
const EXTRA_LIFE_INTERVAL_POINTS:=24000
const MAX_LIVES:=6
const EXTRA_LIFE_NOTICE_SECONDS:=2.0
const BONUS_GLASS_COUNT:=6
const BONUS_INITIAL_DELAY_SECONDS:=.4
const BONUS_NOTICE_SECONDS:=2.5
const BONUS_LANE_STRIDE:=3
const BONUS_SPAWN_POSITION:=.82
const BONUS_INTERVAL_SECONDS:=.83
const BONUS_GLASS_SPEED:=.52
const BONUS_GLASS_POINTS:=180
const BONUS_PERFECT_POINTS:=480
const BREAK_POSITION:=-.038
const INTERMISSION_SECONDS:=2.0
const LOOP_GUESTS_STEP:=2
const LOOP_GUESTS_CAP:=12
const INITIAL_SPAWN_DELAY_SECONDS:=1.8
const INITIAL_GUEST_POSITION:=.68
const INITIAL_GUEST_SPACING:=.07
const INITIAL_NOTICE_SECONDS:=4.0
const SPAWN_POSITION:=.98
const GUEST_KIND_COUNT:=4
const MAX_GUESTS_PER_LANE:=3
const SPAWN_CLEAR_POSITION:=.79
const FAVORED_LANE_CHANCE:=.65
const SPAWN_JITTER_MIN_SECONDS:=.05
const SPAWN_JITTER_MAX_SECONDS:=.30
const SPAWN_RETRY_SECONDS:=.30
const EASY_ASSIST_MAX_DIFFICULTY:=1
const PUSH_DISTANCE:=.43
const PUSH_KIND_REDUCTION:=.018
const MAX_PUSH_TARGET:=1.06
const PUSH_SPEED:=1.32
const GUEST_EXIT_POSITION:=1.02
const GUEST_TAP_LIMIT:=.095
const GUEST_MIN_SPACING:=.105
const GUEST_KIND_SPEED_STEP:=.065
const DRINK_SECONDS:=.75
const DRINK_KIND_SECONDS:=.14
const TIP_FREQUENCY:=4
const TIP_OFFSET:=.09
const TIP_MIN_POSITION:=.18
const TIP_MAX_POSITION:=.80
const TIP_LIFETIME_SECONDS:=5.0
const TIP_CATCH_WINDOW:=.055
const TIP_POINTS:=240
const TIP_COOLDOWN_SECONDS:=2.4
const TIP_CROWD_SPEED_SCALE:=.36
const FULL_GLASS_SPEED:=.94
const FULL_GLASS_HIT_BEHIND:=.04
const FULL_GLASS_HIT_AHEAD:=.045
const SPILL_POSITION:=1.04
const DEPARTURE_SPEED:=.24
const DEPARTURE_END_POSITION:=1.14
const SERVICE_BASE_POINTS:=45
const SERVICE_STREAK_CAP_POINTS:=55
const SERVICE_STREAK_POINTS:=5
const CLEAR_BASE_POINTS:=85
const CLEAR_ROOM_POINTS:=25
const CLEAR_STREAK_CAP_POINTS:=125
const CLEAR_STREAK_POINTS:=7
const CATCH_BASE_POINTS:=35
const CATCH_STREAK_POINTS:=10
const CATCH_STREAK_CAP:=8
const CATCH_TIP_POINTS:=75
const STAGE_CLEAR_POINTS:=125
const MIN_CATCH_SCALE:=.80
const MAX_CATCH_SCALE:=1.38
const RETURN_BASE_SPEED:=.30
const RETURN_WAVE_SPEED:=.016
const RETURN_SPEED_CAP:=.50
const GUEST_BASE_SPEED:=.052
const GUEST_LOOP_SPEED:=.014
const GUEST_SPEED_CAP:=.155
const MIN_SPAWN_INTERVAL_SECONDS:=.64
const LOOP_INTERVAL_REDUCTION_SECONDS:=.10
# Row schema for authored OG stage data below.
enum StageField { ROOM, GUEST_COUNT, SPEED_FACTOR, INTERVAL_SECONDS, LANE_PATTERN }
# Original stage rhythm and room sequence, not maps from an existing game.
const STAGES=[
	[0,8,1.00,1.80,0], [0,10,1.08,1.60,2], [0,12,1.13,1.45,1],
	[1,10,1.10,1.55,1], [1,13,1.16,1.36,3], [1,14,1.22,1.27,2],
	[2,12,1.18,1.40,2], [2,15,1.26,1.22,1], [2,17,1.32,1.10,0],
	[3,14,1.25,1.25,3], [3,16,1.33,1.10,2], [3,18,1.40,1.00,1], [3,20,1.46,.92,2]
]
const STAGES_PER_LOOP:=13 # Validated against authored STAGES by the regression test.
var rng=RandomNumberGenerator.new()
var guests:Array[Dictionary]=[]
var cups:Array[Dictionary]=[]
var returns:Array[Dictionary]=[]
var departing:Array[Dictionary]=[]
var tips:Array[Dictionary]=[]
var events:Array[Dictionary]=[]
var selected:int=DEFAULT_LANE
var difficulty:int=DEFAULT_DIFFICULTY
var fill_required:bool=true
var player_pos:float=0.
var prev_player_pos:float=0.
var walk_dir:int=0
var pouring:bool=false
var fill:float=0.
var relax_time:float=0.
var score:int=0
var streak:int=0
var served:int=0
var cleared:int=0
var caught:int=0
var strikes:int=0
var bonus_lives:int=0
var next_extra:int=FIRST_EXTRA_LIFE_POINTS
var wave:int=1
var to_spawn:int=0
var spawn_timer:float=0
var cooldown:float=0
var clock:float=0
var wave_wait:float=0
var state:String="ready"
var message:String="Select a counter and hold pour."
var message_time:float=0
var serial:int=0
var bonus_left:int=0
var bonus_timer:float=0.
var bonus_caught:int=0
var bonus_round_index:int=0
var shell_game:=CupShellState.new()
func stage_index()->int:return posmod(wave-1,STAGES_PER_LOOP)
func loop_index()->int:return floori(float(wave-1)/STAGES_PER_LOOP)
func room_index()->int:return STAGES[stage_index()][StageField.ROOM]
func next_room_index()->int:return STAGES[posmod(wave,STAGES_PER_LOOP)][StageField.ROOM]
func speed_scale()->float:return float(SPEEDS[difficulty])
func catch_window()->float:return CATCH_AT*clampf(1./sqrt(speed_scale()),MIN_CATCH_SCALE,MAX_CATCH_SCALE)
func return_speed()->float:return minf(RETURN_SPEED_CAP,RETURN_BASE_SPEED+float(wave-1)*RETURN_WAVE_SPEED)*speed_scale()
func stage_speed()->float:return minf(GUEST_SPEED_CAP,GUEST_BASE_SPEED*float(STAGES[stage_index()][StageField.SPEED_FACTOR])+loop_index()*GUEST_LOOP_SPEED)*speed_scale()
func stage_interval()->float:return maxf(MIN_SPAWN_INTERVAL_SECONDS,float(STAGES[stage_index()][StageField.INTERVAL_SECONDS])-loop_index()*LOOP_INTERVAL_REDUCTION_SECONDS)/speed_scale()
func configure_options(level:int,requires_fill:bool):
	difficulty=clampi(level,0,DIFFICULTIES.size()-1)
	fill_required=requires_fill
	cancel_controls()
	if state=="playing":say("HOLD SERVE • RELEASE WHEN FULL" if fill_required else "TAP SERVE • CATCH EMPTY GLASSES",OPTIONS_NOTICE_SECONDS)
func lives()->int:return maxi(0,MAX_STRIKES+bonus_lives-strikes)
func award(points:int):
	score+=points
	while score>=next_extra:
		next_extra+=EXTRA_LIFE_INTERVAL_POINTS
		if lives()<MAX_LIVES:
			bonus_lives+=1
			say("EXTRA LIFE!",EXTRA_LIFE_NOTICE_SECONDS)
			events.append({"type":"catch"})
func advance_wave():
	wave+=1;start_wave()
func in_cup_bonus()->bool:return state=="bonus" or state=="bonus_clear"
func venue_bonus_next()->bool:return state=="between" and room_index()!=next_room_index()
func in_shell_bonus()->bool:return state=="shell"
func next_bonus_is_shell()->bool:return bonus_round_index%2==0
func upcoming_bonus_caption()->String:return "SHELL GAME NEXT" if next_bonus_is_shell() else "CUP BONUS NEXT"
func cup_bonus_caption()->String:
	if state=="bonus_clear":
		return "PERFECT! +%d • NEXT ROOM"%BONUS_PERFECT_POINTS if bonus_caught==BONUS_GLASS_COUNT else "CAUGHT %d/%d • NEXT ROOM"%[bonus_caught,BONUS_GLASS_COUNT]
	return "CATCH %d CUPS • NO LIFE LOST"%BONUS_GLASS_COUNT
func start_intervenue_bonus():
	if next_bonus_is_shell():
		cancel_controls();player_pos=TAP_POSITION;prev_player_pos=TAP_POSITION
		state="shell";shell_game.start(rng.state ^ wave)
	else:start_bonus()
	bonus_round_index+=1
func choose_shell_cup(slot:int)->bool:
	if not in_shell_bonus() or not shell_game.choose(slot):return false
	if shell_game.correct:
		award(CupShellState.CORRECT_POINTS);events.append({"type":"catch"})
	return true
func start_bonus():
	cancel_controls();player_pos=TAP_POSITION;prev_player_pos=TAP_POSITION
	state="bonus";bonus_left=BONUS_GLASS_COUNT;bonus_timer=BONUS_INITIAL_DELAY_SECONDS;bonus_caught=0
	say("TIP EXPRESS • CATCH SIX!",BONUS_NOTICE_SECONDS)
func can_catch(glass:Dictionary,old_x:float)->bool:
	if selected!=glass.lane:return false
	var before:float=old_x-prev_player_pos
	var after:float=float(glass.x)-player_pos
	var window:float=catch_window()
	return minf(before,after)<=window and maxf(before,after)>=-window
func tick_bonus(dt:float):
	bonus_timer-=dt
	if bonus_left>0 and bonus_timer<=0.:
		var lane:int=posmod(int(STAGES[stage_index()][StageField.LANE_PATTERN])+bonus_left*BONUS_LANE_STRIDE,LANES)
		returns.append({"lane":lane,"x":BONUS_SPAWN_POSITION,"tip":true})
		bonus_left-=1;bonus_timer=BONUS_INTERVAL_SECONDS/speed_scale()
	for i in range(returns.size()-1,-1,-1):
		var glass:Dictionary=returns[i]
		var old:float=glass.x
		glass.x-=dt*BONUS_GLASS_SPEED*speed_scale()
		if can_catch(glass,old):
			returns.remove_at(i);bonus_caught+=1;award(BONUS_GLASS_POINTS)
			say("+"+str(BONUS_GLASS_POINTS)+" EXPRESS TIP");events.append({"type":"catch"})
		elif glass.x<BREAK_POSITION:returns.remove_at(i)
	if bonus_left==0 and returns.is_empty():
		if bonus_caught==BONUS_GLASS_COUNT:award(BONUS_PERFECT_POINTS)
		state="bonus_clear";wave_wait=INTERMISSION_SECONDS;cancel_controls()
		say("EXPRESS "+str(bonus_caught)+"/"+str(BONUS_GLASS_COUNT)+"  •  NEXT ROOM",INTERMISSION_SECONDS)
		events.append({"type":"wave"})
func reset():
	score=0;streak=0;served=0;cleared=0;caught=0;strikes=0;bonus_lives=0;next_extra=FIRST_EXTRA_LIFE_POINTS
	wave=1;selected=DEFAULT_LANE;clock=0;serial=0;bonus_round_index=0
	events.clear();start_wave(true)
func start_wave(initial:bool=false):
	guests.clear();cups.clear();returns.clear();departing.clear();tips.clear()
	cancel_controls();player_pos=TAP_POSITION;prev_player_pos=TAP_POSITION;relax_time=0.
	to_spawn=int(STAGES[stage_index()][StageField.GUEST_COUNT])+mini(LOOP_GUESTS_CAP,loop_index()*LOOP_GUESTS_STEP)
	spawn_timer=INITIAL_SPAWN_DELAY_SECONDS
	cooldown=0;state="playing";wave_wait=0
	for lane in range(LANES):
		spawn_guest(lane,INITIAL_GUEST_POSITION+float(posmod(lane+int(STAGES[stage_index()][StageField.LANE_PATTERN]),LANES))*INITIAL_GUEST_SPACING)
	to_spawn-=LANES
	say(("HOLD SERVE • RELEASE WHEN FULL" if fill_required else "TAP SERVE • CATCH EMPTY GLASSES") if initial else "STAGE "+str(wave)+" — RUSH!",INITIAL_NOTICE_SECONDS)
func say(value:String,seconds:float=DEFAULT_NOTICE_SECONDS):
	message=value;message_time=seconds
func spawn_guest(lane:int,x:float=SPAWN_POSITION):
	serial+=1
	guests.append({"lane":clampi(lane,0,LANES-1),"x":x,"kind":rng.randi_range(0,GUEST_KIND_COUNT-1),"id":serial,"phase":"walk","target":x,"drink_left":0.,"hits":0})
func select_lane(lane:int):
	if state not in ["playing","between","bonus","bonus_clear"]:return
	selected=clampi(lane,0,LANES-1);cancel_controls();player_pos=TAP_POSITION;prev_player_pos=TAP_POSITION
func move_lane(delta:int):
	select_lane(posmod(selected+delta,LANES))
func cancel_controls():
	pouring=false;fill=0.;walk_dir=0
func set_walk(direction:int):
	if state not in ["playing","bonus"]:return
	walk_dir=clampi(direction,-1,1)
	if walk_dir!=0:pouring=false;fill=0.
func instant_tap_assist()->bool:
	return not fill_required and difficulty<=EASY_ASSIST_MAX_DIFFICULTY
func begin_pour()->bool:
	if state!="playing" or pouring:return false
	if cooldown>0:
		say("READY IN A MOMENT",PREPARE_COOLDOWN_NOTICE_SECONDS);return false
	if player_pos>TAP_TOLERANCE or walk_dir!=0:
		if instant_tap_assist():
			# Relaxed/Easy no-fill is one deliberate tap even after an
			# early catch. Stop walking and serve from the actual tap.
			cancel_controls();player_pos=TAP_POSITION;prev_player_pos=TAP_POSITION
		else:
			say("RETURN TO THE TAP");return false
	if not fill_required:return launch_full_drink()
	pouring=true;fill=0.;return false
func release_pour()->bool:
	if not pouring:return false
	var ready:bool=fill>=FILL_READY
	pouring=false;fill=0.
	if not ready:
		say("HOLD UNTIL FULL");return false
	return launch_full_drink()
func launch_full_drink()->bool:
	if state!="playing" or player_pos>TAP_TOLERANCE or walk_dir!=0 or cooldown>0:return false
	cups.append({"lane":selected,"x":LAUNCH_AT})
	cooldown=SERVE_COOLDOWN_SECONDS
	events.append({"type":"pour"});return true
func fail(reason:String):
	if state!="playing":return
	strikes+=1;streak=0;say(reason)
	events.append({"type":"fail","reason":reason})
	if lives()<=0:
		state="lost";cancel_controls();events.append({"type":"lost"})
func serve_guest(index:int):
	var guest:Dictionary=guests[index]
	served+=1;streak+=1;guest.hits+=1
	# A served guest recoils, but only a fully pushed-out guest is cleared.
	var push:float=PUSH_DISTANCE-float(guest.kind)*PUSH_KIND_REDUCTION
	guest.target=minf(MAX_PUSH_TARGET,float(guest.x)+push)
	guest.phase="push"
	award(SERVICE_BASE_POINTS+mini(SERVICE_STREAK_CAP_POINTS,streak*SERVICE_STREAK_POINTS))
	say("PUSHBACK!")
	events.append({"type":"service"})
func clear_guest(index:int):
	var guest:Dictionary=guests.pop_at(index)
	cleared+=1
	var gain:int=CLEAR_BASE_POINTS+room_index()*CLEAR_ROOM_POINTS+mini(CLEAR_STREAK_CAP_POINTS,streak*CLEAR_STREAK_POINTS)
	award(gain)
	departing.append({"lane":guest.lane,"x":guest.x,"kind":guest.kind,"id":guest.id})
	say("+"+str(gain)+" CLEARED!")
	events.append({"type":"service"})
func collect_glass(i:int):
	var glass:Dictionary=returns.pop_at(i)
	caught+=1;streak+=1
	var gain:int=CATCH_BASE_POINTS+CATCH_STREAK_POINTS*mini(streak,CATCH_STREAK_CAP)+(CATCH_TIP_POINTS if glass.tip else 0)
	award(gain)
	say("+"+str(gain)+(" TIP CATCH!" if glass.tip else " EMPTY CAUGHT!"))
	events.append({"type":"catch"})
static func drink_duration(kind:int)->float:return DRINK_SECONDS+float(kind)*DRINK_KIND_SECONDS
func update_walk(dt:float):
	prev_player_pos=player_pos
	player_pos=clampf(player_pos+walk_dir*WALK_SPEED*dt,TAP_POSITION,WALK_LIMIT)
	if pouring:fill=minf(1.,fill+dt/FILL_SECONDS)
func tick(dt:float):
	dt=clampf(dt,0.,MAX_TICK_SECONDS)
	if state=="lost" or state=="ready":return
	clock+=dt
	if message_time>0:message_time=maxf(0,message_time-dt)
	if in_shell_bonus():
		shell_game.tick(dt)
		if shell_game.phase==CupShellState.Phase.DONE:advance_wave()
		return
	if state=="bonus":
		update_walk(dt);tick_bonus(dt);return
	if state=="bonus_clear":
		wave_wait-=dt
		if wave_wait<=0:advance_wave()
		return
	if state=="between":
		wave_wait-=dt
		if wave_wait<=0:
			if room_index()!=next_room_index():start_intervenue_bonus()
			else:advance_wave()
		return
	update_walk(dt)
	relax_time=maxf(0.,relax_time-dt)
	cooldown=maxf(0.,cooldown-dt)
	spawn_timer-=dt
	if to_spawn>0 and spawn_timer<=0:
		var candidates:Array[int]=[]
		for lane in range(LANES):
			var count:int=0
			var farthest:float=0.
			for g in guests:
				if g.lane==lane:
					count+=1;farthest=maxf(farthest,maxf(g.x,g.target if g.phase=="push" else g.x))
			if count<MAX_GUESTS_PER_LANE and farthest<SPAWN_CLEAR_POSITION:candidates.append(lane)
		if not candidates.is_empty():
			var favored:int=posmod(int(STAGES[stage_index()][StageField.LANE_PATTERN])+serial,LANES)
			spawn_guest(favored if favored in candidates and rng.randf()<FAVORED_LANE_CHANCE else candidates[rng.randi_range(0,candidates.size()-1)])
			to_spawn-=1
			spawn_timer=stage_interval()+rng.randf_range(SPAWN_JITTER_MIN_SECONDS,SPAWN_JITTER_MAX_SECONDS)
		else:spawn_timer=SPAWN_RETRY_SECONDS
	var speed:float=stage_speed()*(TIP_CROWD_SPEED_SCALE if relax_time>0. else 1.)
	for i in range(guests.size()-1,-1,-1):
		var guest:Dictionary=guests[i]
		match guest.phase:
			"push":
				guest.x=move_toward(guest.x,guest.target,dt*PUSH_SPEED)
				if is_equal_approx(guest.x,guest.target):
					if guest.x>=GUEST_EXIT_POSITION:clear_guest(i)
					else:
						guest.phase="drink";guest.drink_left=drink_duration(guest.kind)
			"drink":
				guest.drink_left-=dt
				if guest.drink_left<=0.:
					guest.phase="walk"
					returns.append({"lane":guest.lane,"x":guest.x,"tip":false})
					if (guest.id+guest.hits)%TIP_FREQUENCY==0:
						tips.append({"lane":guest.lane,"x":clampf(float(guest.x)-TIP_OFFSET,TIP_MIN_POSITION,TIP_MAX_POSITION),"ttl":TIP_LIFETIME_SECONDS})
			_:
				var limit:float=0.
				for other in guests:
					if other.id!=guest.id and other.lane==guest.lane and other.x<guest.x:
						limit=maxf(limit,minf(guest.x,float(other.x)+GUEST_MIN_SPACING))
				guest.x=maxf(limit,guest.x-dt*speed*(1.+float(guest.kind)*GUEST_KIND_SPEED_STEP))
				if guest.x<GUEST_TAP_LIMIT:
					guests.remove_at(i);fail("CUSTOMER REACHED THE TAP!")
		if state=="lost":return
	for i in range(cups.size()-1,-1,-1):
		var cup:Dictionary=cups[i]
		var prev:float=cup.x
		cup.x+=dt*FULL_GLASS_SPEED
		var hit:int=-1
		var nearest:float=INF
		for j in range(guests.size()):
			var g:Dictionary=guests[j]
			if g.phase=="walk" and g.lane==cup.lane and g.x>=prev-FULL_GLASS_HIT_BEHIND and g.x<=cup.x+FULL_GLASS_HIT_AHEAD and g.x<nearest:
				hit=j;nearest=g.x
		if hit>=0:
			cups.remove_at(i);serve_guest(hit)
		elif cup.x>=SPILL_POSITION:
			cups.remove_at(i);fail("DRINK SPILLED!")
		if state=="lost":return
	for i in range(departing.size()-1,-1,-1):
		departing[i].x+=dt*DEPARTURE_SPEED
		if departing[i].x>DEPARTURE_END_POSITION:departing.remove_at(i)
	var returning_step:float=dt*return_speed()
	for i in range(returns.size()-1,-1,-1):
		var glass:Dictionary=returns[i]
		var old:float=glass.x
		glass.x-=returning_step
		if can_catch(glass,old):
			collect_glass(i)
		elif glass.x<BREAK_POSITION:
			returns.remove_at(i);fail("EMPTY GLASS BROKE!")
		if state=="lost":return
	for i in range(tips.size()-1,-1,-1):
		var tip:Dictionary=tips[i]
		tip.ttl-=dt
		if tip.lane==selected and tip.x>=minf(prev_player_pos,player_pos)-TIP_CATCH_WINDOW and tip.x<=maxf(prev_player_pos,player_pos)+TIP_CATCH_WINDOW:
			tips.remove_at(i);award(TIP_POINTS);relax_time=TIP_COOLDOWN_SECONDS
			say("+"+str(TIP_POINTS)+" TIP • CROWD COOLS");events.append({"type":"catch"})
		elif tip.ttl<=0.:tips.remove_at(i)
	if to_spawn==0 and guests.is_empty() and cups.is_empty() and returns.is_empty() and departing.is_empty():
		award(STAGE_CLEAR_POINTS*wave)
		state="between";wave_wait=INTERMISSION_SECONDS;cancel_controls();tips.clear()
		say("STAGE CLEAR  +"+str(STAGE_CLEAR_POINTS*wave),INTERMISSION_SECONDS);events.append({"type":"wave"})
