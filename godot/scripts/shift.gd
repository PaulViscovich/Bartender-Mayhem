class_name ShiftState
extends RefCounted

const DRINKS = [
	{"name":"Citrus Fizz","short":"CITRUS","note":"Lemon & soda","color":Color("#ffcf58")},
	{"name":"Berry Rush","short":"BERRY","note":"Wild berries","color":Color("#fb579a")},
	{"name":"Blue Wave","short":"BLUE","note":"Blue citrus","color":Color("#52d8ff")},
	{"name":"Mint Spark","short":"MINT","note":"Fresh mint","color":Color("#50eca6")}
]
const VENUES = [
	{"name":"Wild West Saloon","tag":"HONKY-TONK","music":"Fast honky-tonk piano","track":"saloon","description":"Prairie timber & brass","duration":75.0,"spawn":2.65,"patience":12.0,"accent":Color("#eab56c"),"light":Color("#ffe0ab"),"wall":Color("#42291a"),"wood":Color("#784a2c"),"floor":Color("#4a3020")},
	{"name":"Irish Pub","tag":"CELTIC ROCK","music":"Upbeat Celtic rock","track":"irish","description":"Oak, emerald tile & old brass","duration":77.0,"spawn":2.45,"patience":11.6,"accent":Color("#77daa9"),"light":Color("#ffe8ba"),"wall":Color("#173b30"),"wood":Color("#503025"),"floor":Color("#234134")},
	{"name":"1950s Diner","tag":"ROCKABILLY","music":"Rockabilly","track":"diner","description":"Chrome, cherry red & checkerboard","duration":79.0,"spawn":2.3,"patience":11.2,"accent":Color("#ff7886"),"light":Color("#fff4e0"),"wall":Color("#8dc7c6"),"wood":Color("#c53849"),"floor":Color("#c1d6d0")},
	{"name":"Beach Tiki Bar","tag":"SURF ROCK","music":"Tropical surf rock","track":"tiki","description":"Bamboo, palms & tropical d\u00e9cor","duration":81.0,"spawn":2.15,"patience":10.8,"accent":Color("#ffd571"),"light":Color("#ffe9bd"),"wall":Color("#255f61"),"wood":Color("#a87336"),"floor":Color("#805c34")},
	{"name":"Biker Bar","tag":"HARD ROCK","music":"Hard rock","track":"biker","description":"Brick, steel & vintage garage","duration":83.0,"spawn":2.0,"patience":10.4,"accent":Color("#ff8952"),"light":Color("#ffca99"),"wall":Color("#3a2725"),"wood":Color("#34383c"),"floor":Color("#373338")},
	{"name":"Neon Nightclub","tag":"EDM","music":"High-energy EDM","track":"neon","description":"LED strips, glass & dark steel","duration":85.0,"spawn":1.85,"patience":10.0,"accent":Color("#ee79fb"),"light":Color("#c5b8ff"),"wall":Color("#211638"),"wood":Color("#272238"),"floor":Color("#24253e")},
	{"name":"Space Cantina","tag":"SYNTHWAVE","music":"Futuristic synthwave","track":"space","description":"Metal bulkheads & star windows","duration":87.0,"spawn":1.7,"patience":9.5,"accent":Color("#68e7ff"),"light":Color("#afddff"),"wall":Color("#192b45"),"wood":Color("#384a60"),"floor":Color("#243f52")},
	{"name":"Oktoberfest","tag":"BAVARIAN PARTY","music":"Fast Bavarian party music","track":"oktober","description":"Festhall timber, pennants & barrels","duration":90.0,"spawn":1.5,"patience":9.0,"accent":Color("#ffca75"),"light":Color("#fff0c1"),"wall":Color("#385477"),"wood":Color("#8a5432"),"floor":Color("#634a38")},
]
# Legacy order-assignment simulation (regression-only).
const STATION_COUNT:=3
const MAX_QUEUE_SIZE:=3
const MAX_MISSES:=3
const FIRST_SPAWN_SECONDS:=1.5
const PRACTICE_PATIENCE_SECONDS:=999.0
const PATIENCE_DECAY_CAP_SECONDS:=2.0
const PATIENCE_DECAY_SCALE:=100.0
const INITIAL_POSITION:=-4.5
const ENTRY_SPACING:=.5
const QUEUE_FRONT_POSITION:=1.0
const QUEUE_SPACING:=1.65
const PRACTICE_WALK_SPEED:=2.6
const CAREER_WALK_SPEED:=3.15
const QUEUE_READY_TOLERANCE:=.01
const WRONG_ORDER_PENALTY_SECONDS:=2.4
const BASE_ORDER_POINTS:=100
const PATIENCE_BONUS_POINTS:=40.0
const MAX_COMBO_BONUS_LEVELS:=10
const COMBO_POINTS:=20
const MIN_SPAWN_INTERVAL_SECONDS:=.75
const SPAWN_INTERVAL_DECAY_CAP_SECONDS:=.85
const SPAWN_INTERVAL_DECAY_SCALE:=95.0
const PRACTICE_SPAWN_EXTRA_SECONDS:=1.1
const PATRON_VARIANTS:=4
var rng=RandomNumberGenerator.new()
var mode:String="career"
var venue:int=0
var score:int=0
var combo:int=0
var top_combo:int=0
var served:int=0
var misses:int=0
var elapsed:float=0.0
var remaining:float=VENUES[0].duration
var spawn_clock:float=FIRST_SPAWN_SECONDS
var selected:int=0
var queues:Array=[[],[],[]]
var next_id:int=1
var state:String="menu"
var events:Array[Dictionary]=[]
func start(game_mode:String, index:int=0, carry:bool=false):
	mode=game_mode
	venue=clampi(index,0,VENUES.size()-1)
	state="playing"
	if not carry:
		score=0;combo=0;top_combo=0;served=0
	elapsed=0;misses=0;remaining=float(VENUES[venue].duration);selected=0
	spawn_clock=FIRST_SPAWN_SECONDS
	queues=[[],[],[]]
	events.clear()
	for lane in range(STATION_COUNT):
		spawn(lane)
func spawn(lane:int):
	if queues[lane].size()>=MAX_QUEUE_SIZE:return
	var patience:float=PRACTICE_PATIENCE_SECONDS if mode=="practice" else float(VENUES[venue].patience)-minf(PATIENCE_DECAY_CAP_SECONDS,elapsed/PATIENCE_DECAY_SCALE)
	var n:int=queues[lane].size()
	queues[lane].append({"id":next_id,"drink":rng.randi_range(0,DRINKS.size()-1),"patron":rng.randi_range(0,PATRON_VARIANTS-1),"pos":INITIAL_POSITION-float(n)*ENTRY_SPACING,"ready":false,"patience":patience,"max":patience})
	next_id+=1
func select(lane:int):
	if state=="playing":selected=clampi(lane,0,STATION_COUNT-1)
func serve(drink:int)->String:
	if state!="playing":return "inactive"
	var q:Array=queues[selected]
	if q.is_empty() or not q[0].ready:
		events.append({"type":"empty","lane":selected});return "empty"
	var customer:Dictionary=q[0]
	if customer.drink!=drink:
		combo=0
		if mode!="practice":customer.patience-=WRONG_ORDER_PENALTY_SECONDS
		events.append({"type":"wrong","lane":selected,"id":customer.id});return "wrong"
	combo+=1;top_combo=maxi(top_combo,combo);served+=1
	var earn:int=BASE_ORDER_POINTS+roundi(clampf(float(customer.patience)/float(customer.max),0.0,1.0)*PATIENCE_BONUS_POINTS)+mini(combo-1,MAX_COMBO_BONUS_LEVELS)*COMBO_POINTS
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
		for lane in range(STATION_COUNT):
			if queues[lane].size()<MAX_QUEUE_SIZE:available.append(lane)
		if not available.is_empty():
			spawn(available[rng.randi_range(0,available.size()-1)])
		spawn_clock=maxf(MIN_SPAWN_INTERVAL_SECONDS,float(VENUES[venue].spawn)-minf(SPAWN_INTERVAL_DECAY_CAP_SECONDS,elapsed/SPAWN_INTERVAL_DECAY_SCALE)+(PRACTICE_SPAWN_EXTRA_SECONDS if mode=="practice" else 0.0))
	for lane in range(STATION_COUNT):
		var q:Array=queues[lane]
		for n in range(q.size()):
			var c:Dictionary=q[n]
			var target:float=QUEUE_FRONT_POSITION-float(n)*QUEUE_SPACING
			c.pos=minf(target,float(c.pos)+dt*(PRACTICE_WALK_SPEED if mode=="practice" else CAREER_WALK_SPEED))
			if n==0 and c.pos>=target-QUEUE_READY_TOLERANCE:
				c.ready=true;c.patience-=dt
		if not q.is_empty() and q[0].ready and q[0].patience<=0:
			var lost:Dictionary=q.pop_front()
			if mode!="practice":
				misses+=1;combo=0
				events.append({"type":"miss","lane":lane,"id":lost.id})
	if misses>=MAX_MISSES:
		state="lost";events.append({"type":"end","win":false})
	elif mode=="career" and remaining<=0:
		state="complete";events.append({"type":"end","win":true})
