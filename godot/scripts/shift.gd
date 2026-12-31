class_name ShiftState
extends RefCounted

const DRINKS = [
	{"name":"Citrus Fizz","short":"CITRUS","note":"Lemon & soda","color":Color("#ffcf58")},
	{"name":"Berry Rush","short":"BERRY","note":"Wild berries","color":Color("#fb579a")},
	{"name":"Blue Wave","short":"BLUE","note":"Blue citrus","color":Color("#52d8ff")},
	{"name":"Mint Spark","short":"MINT","note":"Fresh mint","color":Color("#50eca6")}
]
const VENUES = [
	{"name":"The Copper Room","tag":"OPENING NIGHT","duration":75.0,"spawn":2.65,"patience":12.0,"accent":Color("#5af2d2"),"light":Color("#ffe0a6"),"wall":Color("#321d16"),"wood":Color("#55341f")},
	{"name":"Neon District","tag":"AFTER HOURS","duration":80.0,"spawn":2.05,"patience":10.0,"accent":Color("#ce6bff"),"light":Color("#aecbff"),"wall":Color("#201637"),"wood":Color("#272238")},
	{"name":"Skyline Club","tag":"FINAL RUSH","duration":90.0,"spawn":1.50,"patience":8.0,"accent":Color("#78ccff"),"light":Color("#ffbac9"),"wall":Color("#182a41"),"wood":Color("#3a2633")}
]
var rng=RandomNumberGenerator.new()
var mode:String="career"
var venue:int=0
var score:int=0
var combo:int=0
var top_combo:int=0
var served:int=0
var misses:int=0
var elapsed:float=0.0
var remaining:float=75.0
var spawn_clock:float=1.5
var selected:int=0
var queues:Array=[[],[],[]]
var next_id:int=1
var state:String="menu"
var events:Array[Dictionary]=[]
func start(game_mode:String, index:int=0, carry:bool=false):
	mode=game_mode
	venue=clampi(index,0,2)
	state="playing"
	if not carry:
		score=0;combo=0;top_combo=0;served=0
	elapsed=0;misses=0;remaining=float(VENUES[venue].duration);selected=0
	spawn_clock=1.5
	queues=[[],[],[]]
	events.clear()
	for lane in range(3):
		spawn(lane)
func spawn(lane:int):
	if queues[lane].size()>=3:return
	var patience:float=999.0 if mode=="practice" else float(VENUES[venue].patience)-minf(2.0,elapsed/100.0)
	var n:int=queues[lane].size()
	queues[lane].append({"id":next_id,"drink":rng.randi_range(0,3),"patron":rng.randi_range(0,3),"pos":-4.5-float(n)*0.5,"ready":false,"patience":patience,"max":patience})
	next_id+=1
func select(lane:int):
	if state=="playing":selected=clampi(lane,0,2)
func serve(drink:int)->String:
	if state!="playing":return "inactive"
	var q:Array=queues[selected]
	if q.is_empty() or not q[0].ready:
		events.append({"type":"empty","lane":selected});return "empty"
	var customer:Dictionary=q[0]
	if customer.drink!=drink:
		combo=0
		if mode!="practice":customer.patience-=2.4
		events.append({"type":"wrong","lane":selected});return "wrong"
	combo+=1;top_combo=maxi(top_combo,combo);served+=1
	var earn:int=100+roundi(clampf(float(customer.patience)/float(customer.max),0.0,1.0)*40.0)+mini(combo-1,10)*20
	score+=earn
	q.pop_front()
	events.append({"type":"serve","lane":selected,"drink":drink,"earn":earn,"combo":combo,"id":customer.id})
	return "served"
func tick(dt:float):
	if state!="playing":return
	elapsed+=dt
	if mode=="career":remaining-=dt
	spawn_clock-=dt
	if spawn_clock<=0:
		var available:Array[int]=[]
		for lane in range(3):
			if queues[lane].size()<3:available.append(lane)
		if not available.is_empty():
			spawn(available[rng.randi_range(0,available.size()-1)])
		spawn_clock=maxf(.75,float(VENUES[venue].spawn)-minf(.85,elapsed/95.0)+(1.1 if mode=="practice" else 0.0))
	for lane in range(3):
		var q:Array=queues[lane]
		for n in range(q.size()):
			var c:Dictionary=q[n]
			var target:float=1.0-float(n)*1.65
			c.pos=minf(target,float(c.pos)+dt*(2.6 if mode=="practice" else 3.15))
			if n==0 and c.pos>=target-.01:
				c.ready=true;c.patience-=dt
		if not q.is_empty() and q[0].ready and q[0].patience<=0:
			var lost:Dictionary=q.pop_front()
			if mode!="practice":
				misses+=1;combo=0
				events.append({"type":"miss","lane":lane,"id":lost.id})
	if misses>=3:
		state="lost";events.append({"type":"end","win":false})
	elif mode=="career" and remaining<=0:
		state="complete";events.append({"type":"end","win":true})
