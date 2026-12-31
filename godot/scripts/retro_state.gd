class_name RetroRushState
extends RefCounted
## An independent arcade ruleset: serve the rightward-running rush, then return
## glasses through a collection window. All timing, waves and scoring are original.
const LANES=3
const MAX_STRIKES=4
const CATCH_AT=.075
const LAUNCH_AT=.055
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
func reset():
	score=0;streak=0;served=0;caught=0;strikes=0;wave=1;selected=1;clock=0;serial=0
	events.clear();start_wave(true)
func start_wave(initial:bool=false):
	guests.clear();cups.clear();returns.clear();departing.clear()
	to_spawn=5+wave*3
	spawn_timer=1.7
	cooldown=0;state="playing";wave_wait=0
	for lane in range(LANES):
		spawn_guest(lane,.70+float(lane)*.08)
	to_spawn-=LANES
	say("SELECT LANE • POUR • STAY TO CATCH" if initial else "WAVE "+str(wave)+" — RUSH!",4.)
func say(value:String,seconds:float=1.35):
	message=value;message_time=seconds
func spawn_guest(lane:int,x:float=.98):
	serial+=1
	guests.append({"lane":clampi(lane,0,LANES-1),"x":x,"kind":rng.randi_range(0,3),"id":serial})
func select_lane(lane:int):
	if state=="playing" or state=="between":selected=clampi(lane,0,LANES-1)
func move_lane(delta:int):
	if state=="playing" or state=="between":selected=posmod(selected+delta,LANES)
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
	var gain:int=90+mini(150,streak*10)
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
	if state=="between":
		wave_wait-=dt
		if wave_wait<=0:
			wave+=1;start_wave()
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
			spawn_guest(candidates[rng.randi_range(0,candidates.size()-1)])
			to_spawn-=1
			spawn_timer=maxf(.68,1.65-float(wave-1)*.13)+rng.randf_range(.05,.3)
		else:spawn_timer=.30
	var speed:float=minf(.17,.065+float(wave-1)*.009)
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
