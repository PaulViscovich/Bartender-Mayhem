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
const STAGES_PER_LOOP=13
# Original stage rhythm and room sequence, not maps from an existing game.
const STAGES=[
	[0,8,1.00,1.80,0], [0,10,1.08,1.60,2], [0,12,1.13,1.45,1],
	[1,10,1.10,1.55,1], [1,13,1.16,1.36,3], [1,14,1.22,1.27,2],
	[2,12,1.18,1.40,2], [2,15,1.26,1.22,1], [2,17,1.32,1.10,0],
	[3,14,1.25,1.25,3], [3,16,1.33,1.10,2], [3,18,1.40,1.00,1], [3,20,1.46,.92,2]
]
var rng=RandomNumberGenerator.new()
var guests:Array[Dictionary]=[]
var cups:Array[Dictionary]=[]
var returns:Array[Dictionary]=[]
var departing:Array[Dictionary]=[]
var tips:Array[Dictionary]=[]
var events:Array[Dictionary]=[]
var selected:int=1
var difficulty:int=2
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
var next_extra:int=12000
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
func stage_index()->int:return posmod(wave-1,STAGES_PER_LOOP)
func loop_index()->int:return floori(float(wave-1)/STAGES_PER_LOOP)
func room_index()->int:return STAGES[stage_index()][0]
func next_room_index()->int:return STAGES[posmod(wave,STAGES_PER_LOOP)][0]
func speed_scale()->float:return float(SPEEDS[difficulty])
func catch_window()->float:return CATCH_AT*clampf(1./sqrt(speed_scale()),.80,1.38)
func return_speed()->float:return minf(.50,.30+float(wave-1)*.016)*speed_scale()
func stage_speed()->float:return minf(.155,.052*float(STAGES[stage_index()][2])+loop_index()*.014)*speed_scale()
func stage_interval()->float:return maxf(.64,float(STAGES[stage_index()][3])-loop_index()*.10)/speed_scale()
func configure_options(level:int,requires_fill:bool):
	difficulty=clampi(level,0,DIFFICULTIES.size()-1)
	fill_required=requires_fill
	cancel_controls()
	if state=="playing":say("HOLD SERVE • RELEASE WHEN FULL" if fill_required else "TAP SERVE • CATCH EMPTY GLASSES",2.)
func lives()->int:return maxi(0,MAX_STRIKES+bonus_lives-strikes)
func award(points:int):
	score+=points
	while score>=next_extra:
		next_extra+=24000
		if lives()<6:
			bonus_lives+=1
			say("EXTRA LIFE!",2.)
			events.append({"type":"catch"})
func advance_wave():
	wave+=1;start_wave()
func start_bonus():
	cancel_controls();player_pos=0.;prev_player_pos=0.
	state="bonus";bonus_left=6;bonus_timer=.4;bonus_caught=0
	say("TIP EXPRESS • CATCH SIX!",2.5)
func can_catch(glass:Dictionary,old_x:float)->bool:
	if selected!=glass.lane:return false
	var before:float=old_x-prev_player_pos
	var after:float=float(glass.x)-player_pos
	var window:float=catch_window()
	return minf(before,after)<=window and maxf(before,after)>=-window
func tick_bonus(dt:float):
	bonus_timer-=dt
	if bonus_left>0 and bonus_timer<=0.:
		var lane:int=posmod(int(STAGES[stage_index()][4])+bonus_left*3,LANES)
		returns.append({"lane":lane,"x":.82,"tip":true})
		bonus_left-=1;bonus_timer=.83/speed_scale()
	for i in range(returns.size()-1,-1,-1):
		var glass:Dictionary=returns[i]
		var old:float=glass.x
		glass.x-=dt*.52*speed_scale()
		if can_catch(glass,old):
			returns.remove_at(i);bonus_caught+=1;award(180)
			say("+180 EXPRESS TIP");events.append({"type":"catch"})
		elif glass.x<-.038:returns.remove_at(i)
	if bonus_left==0 and returns.is_empty():
		if bonus_caught==6:award(480)
		state="bonus_clear";wave_wait=2.;cancel_controls()
		say("EXPRESS "+str(bonus_caught)+"/6  •  NEXT ROOM",2.)
		events.append({"type":"wave"})
func reset():
	score=0;streak=0;served=0;cleared=0;caught=0;strikes=0;bonus_lives=0;next_extra=12000
	wave=1;selected=1;clock=0;serial=0
	events.clear();start_wave(true)
func start_wave(initial:bool=false):
	guests.clear();cups.clear();returns.clear();departing.clear();tips.clear()
	cancel_controls();player_pos=0.;prev_player_pos=0.;relax_time=0.
	to_spawn=int(STAGES[stage_index()][1])+mini(12,loop_index()*2)
	spawn_timer=1.8
	cooldown=0;state="playing";wave_wait=0
	for lane in range(LANES):
		spawn_guest(lane,.68+float(posmod(lane+int(STAGES[stage_index()][4]),LANES))*.07)
	to_spawn-=LANES
	say(("HOLD SERVE • RELEASE WHEN FULL" if fill_required else "TAP SERVE • CATCH EMPTY GLASSES") if initial else "STAGE "+str(wave)+" — RUSH!",4.)
func say(value:String,seconds:float=1.35):
	message=value;message_time=seconds
func spawn_guest(lane:int,x:float=.98):
	serial+=1
	guests.append({"lane":clampi(lane,0,LANES-1),"x":x,"kind":rng.randi_range(0,3),"id":serial,"phase":"walk","target":x,"drink_left":0.,"hits":0})
func select_lane(lane:int):
	if state not in ["playing","between","bonus","bonus_clear"]:return
	selected=clampi(lane,0,LANES-1);cancel_controls();player_pos=0.;prev_player_pos=0.
func move_lane(delta:int):
	select_lane(posmod(selected+delta,LANES))
func cancel_controls():
	pouring=false;fill=0.;walk_dir=0
func set_walk(direction:int):
	if state not in ["playing","bonus"]:return
	walk_dir=clampi(direction,-1,1)
	if walk_dir!=0:pouring=false;fill=0.
func instant_tap_assist()->bool:
	return not fill_required and difficulty<=1
func begin_pour()->bool:
	if state!="playing" or pouring:return false
	if cooldown>0:
		say("READY IN A MOMENT",.25);return false
	if player_pos>.025 or walk_dir!=0:
		if instant_tap_assist():
			# Relaxed/Easy no-fill is one deliberate tap even after an
			# early catch. Stop walking and serve from the actual tap.
			cancel_controls();player_pos=0.;prev_player_pos=0.
		else:
			say("RETURN TO THE TAP");return false
	if not fill_required:return launch_full_drink()
	pouring=true;fill=0.;return false
func release_pour()->bool:
	if not pouring:return false
	var ready:bool=fill>=.999
	pouring=false;fill=0.
	if not ready:
		say("HOLD UNTIL FULL");return false
	return launch_full_drink()
func launch_full_drink()->bool:
	if state!="playing" or player_pos>.025 or walk_dir!=0 or cooldown>0:return false
	cups.append({"lane":selected,"x":LAUNCH_AT})
	cooldown=.12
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
	var push:float=.43-float(guest.kind)*.018
	guest.target=minf(1.06,float(guest.x)+push)
	guest.phase="push"
	award(45+mini(55,streak*5))
	say("PUSHBACK!")
	events.append({"type":"service"})
func clear_guest(index:int):
	var guest:Dictionary=guests.pop_at(index)
	cleared+=1
	var gain:int=85+room_index()*25+mini(125,streak*7)
	award(gain)
	departing.append({"lane":guest.lane,"x":guest.x,"kind":guest.kind,"id":guest.id})
	say("+"+str(gain)+" CLEARED!")
	events.append({"type":"service"})
func collect_glass(i:int):
	var glass:Dictionary=returns.pop_at(i)
	caught+=1;streak+=1
	var gain:int=35+10*mini(streak,8)+(75 if glass.tip else 0)
	award(gain)
	say("+"+str(gain)+(" TIP CATCH!" if glass.tip else " EMPTY CAUGHT!"))
	events.append({"type":"catch"})
func update_walk(dt:float):
	prev_player_pos=player_pos
	player_pos=clampf(player_pos+walk_dir*WALK_SPEED*dt,0.,.84)
	if pouring:fill=minf(1.,fill+dt/FILL_SECONDS)
func tick(dt:float):
	dt=clampf(dt,0.,.25)
	if state=="lost" or state=="ready":return
	clock+=dt
	if message_time>0:message_time=maxf(0,message_time-dt)
	if state=="bonus":
		update_walk(dt);tick_bonus(dt);return
	if state=="bonus_clear":
		wave_wait-=dt
		if wave_wait<=0:advance_wave()
		return
	if state=="between":
		wave_wait-=dt
		if wave_wait<=0:
			if room_index()!=next_room_index():start_bonus()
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
			if count<3 and farthest<.79:candidates.append(lane)
		if not candidates.is_empty():
			var favored:int=posmod(int(STAGES[stage_index()][4])+serial,LANES)
			spawn_guest(favored if favored in candidates and rng.randf()<.65 else candidates[rng.randi_range(0,candidates.size()-1)])
			to_spawn-=1
			spawn_timer=stage_interval()+rng.randf_range(.05,.3)
		else:spawn_timer=.30
	var speed:float=stage_speed()*(.36 if relax_time>0. else 1.)
	for i in range(guests.size()-1,-1,-1):
		var guest:Dictionary=guests[i]
		match guest.phase:
			"push":
				guest.x=move_toward(guest.x,guest.target,dt*1.32)
				if is_equal_approx(guest.x,guest.target):
					if guest.x>=1.02:clear_guest(i)
					else:
						guest.phase="drink";guest.drink_left=.75+float(guest.kind)*.14
			"drink":
				guest.drink_left-=dt
				if guest.drink_left<=0.:
					guest.phase="walk"
					returns.append({"lane":guest.lane,"x":guest.x,"tip":false})
					if (guest.id+guest.hits)%4==0:
						tips.append({"lane":guest.lane,"x":clampf(float(guest.x)-.09,.18,.80),"ttl":5.})
			_:
				var limit:float=0.
				for other in guests:
					if other.id!=guest.id and other.lane==guest.lane and other.x<guest.x:
						limit=maxf(limit,minf(guest.x,float(other.x)+.105))
				guest.x=maxf(limit,guest.x-dt*speed*(1.+float(guest.kind)*.065))
				if guest.x<.095:
					guests.remove_at(i);fail("CUSTOMER REACHED THE TAP!")
		if state=="lost":return
	for i in range(cups.size()-1,-1,-1):
		var cup:Dictionary=cups[i]
		var prev:float=cup.x
		cup.x+=dt*.94
		var hit:int=-1
		var nearest:float=2.
		for j in range(guests.size()):
			var g:Dictionary=guests[j]
			if g.phase=="walk" and g.lane==cup.lane and g.x>=prev-.04 and g.x<=cup.x+.045 and g.x<nearest:
				hit=j;nearest=g.x
		if hit>=0:
			cups.remove_at(i);serve_guest(hit)
		elif cup.x>=1.04:
			cups.remove_at(i);fail("DRINK SPILLED!")
		if state=="lost":return
	for i in range(departing.size()-1,-1,-1):
		departing[i].x+=dt*.24
		if departing[i].x>1.14:departing.remove_at(i)
	for i in range(returns.size()-1,-1,-1):
		var glass:Dictionary=returns[i]
		var old:float=glass.x
		glass.x-=dt*return_speed()
		if can_catch(glass,old):
			collect_glass(i)
		elif glass.x<-.038:
			returns.remove_at(i);fail("EMPTY GLASS BROKE!")
		if state=="lost":return
	for i in range(tips.size()-1,-1,-1):
		var tip:Dictionary=tips[i]
		tip.ttl-=dt
		if tip.lane==selected and tip.x>=minf(prev_player_pos,player_pos)-.055 and tip.x<=maxf(prev_player_pos,player_pos)+.055:
			tips.remove_at(i);award(240);relax_time=2.4
			say("+240 TIP • CROWD COOLS");events.append({"type":"catch"})
		elif tip.ttl<=0.:tips.remove_at(i)
	if to_spawn==0 and guests.is_empty() and cups.is_empty() and returns.is_empty() and departing.is_empty():
		award(125*wave)
		state="between";wave_wait=2.0;cancel_controls();tips.clear()
		say("STAGE CLEAR  +"+str(125*wave),2.0);events.append({"type":"wave"})
