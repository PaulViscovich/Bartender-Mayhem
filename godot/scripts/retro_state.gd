class_name RetroRushState
extends RefCounted
## An independent arcade ruleset: serve the leftward-sliding drinks, then return
## glasses through a collection window. All timing, waves and scoring are original.
const LANES=3
const MAX_STRIKES=4
const CATCH_AT=.075
const LAUNCH_AT=.055
const STAGES_PER_LOOP=13
# Original stage rhythm: crowd sizes, speed modifiers, spawn rhythm and
# preferred lanes. Four rooms use 3/3/3/4 stages, not replica maps.
const STAGES=[
	[0,8,1.00,1.65,0], [0,10,1.08,1.46,2], [0,12,1.13,1.35,1],
	[1,10,1.10,1.44,1], [1,13,1.16,1.26,0], [1,14,1.22,1.18,2],
	[2,12,1.18,1.30,2], [2,15,1.26,1.15,1], [2,17,1.32,1.02,0],
	[3,14,1.25,1.15,0], [3,16,1.33,1.03,2], [3,18,1.40,.92,1], [3,20,1.46,.85,2]
]
var rng=RandomNumberGenerator.new()
var guests:Array[Dictionary]=[]
var cups:Array[Dictionary]=[]
var returns:Array[Dictionary]=[]
var departing:Array[Dictionary]=[]
var events:Array[Dictionary]=[]
var selected:int=1
var score:int=0
var streak:int=0
var served:int=0
var caught:int=0
var strikes:int=0
var wave:int=1
var to_spawn:int=0
var spawn_timer:float=0
var cooldown:float=0
var clock:float=0
var wave_wait:float=0
var state:String="ready"
var message:String="Select a lane and pour!"
var message_time:float=0
var serial:int=0
var bonus_left:int=0
var bonus_timer:float=0.
var bonus_caught:int=0
func stage_index()->int:return posmod(wave-1,STAGES_PER_LOOP)
func loop_index()->int:return floori(float(wave-1)/STAGES_PER_LOOP)
func room_index()->int:return STAGES[stage_index()][0]
func next_room_index()->int:return STAGES[posmod(wave,STAGES_PER_LOOP)][0]
func stage_speed()->float:return minf(.17,.065*float(STAGES[stage_index()][2])+loop_index()*.016)
func stage_interval()->float:return maxf(.55,float(STAGES[stage_index()][3])-loop_index()*.12)
func advance_wave():
	wave+=1;start_wave()
func start_bonus():
	state="bonus";bonus_left=6;bonus_timer=.4;bonus_caught=0
	say("TIP EXPRESS • CATCH SIX!",2.5)
func tick_bonus(dt:float):
	bonus_timer-=dt
	if bonus_left>0 and bonus_timer<=0.:
		var lane:int=posmod(STAGES[stage_index()][4]+bonus_left*2,LANES)
		returns.append({"lane":lane,"x":.82,"tip":true})
		bonus_left-=1;bonus_timer=.74
	for i in range(returns.size()-1,-1,-1):
		var glass:Dictionary=returns[i]
		glass.x-=dt*.52
		if glass.x<=CATCH_AT and selected==glass.lane:
			returns.remove_at(i);bonus_caught+=1;score+=180
			say("+180 EXPRESS TIP");events.append({"type":"catch"})
		elif glass.x<-.038:returns.remove_at(i)
	if bonus_left==0 and returns.is_empty():
		if bonus_caught==6:score+=480
		state="bonus_clear";wave_wait=2.
		say("EXPRESS "+str(bonus_caught)+"/6  •  NEXT ROOM",2.)
		events.append({"type":"wave"})
func reset():
	score=0;streak=0;served=0;caught=0;strikes=0;wave=1;selected=1;clock=0;serial=0
	events.clear();start_wave(true)
func start_wave(initial:bool=false):
	guests.clear();cups.clear();returns.clear();departing.clear()
	to_spawn=int(STAGES[stage_index()][1])+mini(12,loop_index()*2)
	spawn_timer=1.7
	cooldown=0;state="playing";wave_wait=0
	for lane in range(LANES):
		spawn_guest(lane,.68+float(posmod(lane+int(STAGES[stage_index()][4]),LANES))*.09)
	to_spawn-=LANES
	say("SELECT LANE • POUR • STAY TO CATCH" if initial else "WAVE "+str(wave)+" — RUSH!",4.)
func say(value:String,seconds:float=1.35):
	message=value;message_time=seconds
func spawn_guest(lane:int,x:float=.98):
	serial+=1
	guests.append({"lane":clampi(lane,0,LANES-1),"x":x,"kind":rng.randi_range(0,3),"id":serial})
func select_lane(lane:int):
	if state in ["playing","between","bonus","bonus_clear"]:selected=clampi(lane,0,LANES-1)
func move_lane(delta:int):
	if state in ["playing","between","bonus","bonus_clear"]:selected=posmod(selected+delta,LANES)
func launch()->bool:
	if state!="playing" or cooldown>0:return false
	cups.append({"lane":selected,"x":LAUNCH_AT})
	cooldown=.34
	events.append({"type":"pour"});return true
func fail(reason:String):
	if state!="playing":return
	strikes+=1;streak=0;say(reason)
	events.append({"type":"fail","reason":reason})
	if strikes>=MAX_STRIKES:
		state="lost";events.append({"type":"lost"})
func serve_guest(index:int):
	var guest:Dictionary=guests.pop_at(index)
	served+=1;streak+=1
	var gain:int=90+room_index()*15+mini(150,streak*10)
	score+=gain
	departing.append({"lane":guest.lane,"x":guest.x,"kind":guest.kind,"wait":.55,"sent":false,"id":guest.id})
	say("+"+str(gain)+" SERVED")
	events.append({"type":"service"})
func collect_glass(i:int):
	var glass:Dictionary=returns.pop_at(i)
	caught+=1;streak+=1
	var gain:int=35+10*mini(streak,8)+(75 if glass.tip else 0)
	score+=gain
	say("+"+str(gain)+(" TIP CATCH!" if glass.tip else " EMPTY CAUGHT!"))
	events.append({"type":"catch"})
func tick(dt:float):
	dt=clampf(dt,0.,.25)
	if state=="lost" or state=="ready":return
	clock+=dt
	if message_time>0:message_time=maxf(0,message_time-dt)
	if state=="bonus":
		tick_bonus(dt);return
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
	cooldown=maxf(0.,cooldown-dt)
	spawn_timer-=dt
	if to_spawn>0 and spawn_timer<=0:
		var candidates:Array[int]=[]
		for lane in range(LANES):
			var count:int=0
			var farthest:float=0.
			for g in guests:
				if g.lane==lane:
					count+=1;farthest=maxf(farthest,g.x)
			if count<3 and farthest<.79:candidates.append(lane)
		if not candidates.is_empty():
			var favored:int=posmod(int(STAGES[stage_index()][4])+serial,LANES)
			spawn_guest(favored if favored in candidates and rng.randf()<.65 else candidates[rng.randi_range(0,candidates.size()-1)])
			to_spawn-=1
			spawn_timer=stage_interval()+rng.randf_range(.05,.3)
		else:spawn_timer=.30
	var speed:float=stage_speed()
	for i in range(guests.size()-1,-1,-1):
		var guest:Dictionary=guests[i]
		guest.x-=dt*speed*(1.+float(guest.kind)*.065)
		if guest.x<.095:
			guests.remove_at(i);fail("CUSTOMER REACHED THE TAP!")
		if state=="lost":return
	for i in range(cups.size()-1,-1,-1):
		var cup:Dictionary=cups[i]
		var prev:float=cup.x
		cup.x+=dt*.84
		var hit:int=-1
		var nearest:float=2.
		for j in range(guests.size()):
			var g:Dictionary=guests[j]
			if g.lane==cup.lane and g.x>=prev-.04 and g.x<=cup.x+.045 and g.x<nearest:
				hit=j;nearest=g.x
		if hit>=0:
			cups.remove_at(i);serve_guest(hit)
		elif cup.x>=1.04:
			cups.remove_at(i);fail("DRINK SPILLED!")
		if state=="lost":return
	for i in range(departing.size()-1,-1,-1):
		var g:Dictionary=departing[i]
		g.wait-=dt
		g.x+=dt*.24
		if not g.sent and g.wait<=0:
			g.sent=true
			returns.append({"lane":g.lane,"x":minf(g.x,.98),"tip":g.id%5==0})
		if g.sent and g.x>1.12:departing.remove_at(i)
	for i in range(returns.size()-1,-1,-1):
		var glass:Dictionary=returns[i]
		glass.x-=dt*minf(.54,.30+float(wave-1)*.022)
		if glass.x<=CATCH_AT and selected==glass.lane:
			collect_glass(i)
		elif glass.x<-.038:
			returns.remove_at(i);fail("EMPTY GLASS BROKE!")
		if state=="lost":return
	if to_spawn==0 and guests.is_empty() and cups.is_empty() and returns.is_empty() and departing.is_empty():
		score+=125*wave
		state="between";wave_wait=2.0
		say("WAVE CLEAR  +"+str(125*wave),2.0);events.append({"type":"wave"})
