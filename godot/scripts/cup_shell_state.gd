class_name CupShellState
extends RefCounted
## Five-cup visual tracking challenge. No wager or life penalty.
enum Phase { REVEAL, SHUFFLE, PICK, RESULT, DONE }
const CUP_COUNT:=5
const SWAP_COUNT:=7
const REVEAL_SECONDS:=2.1
const SWAP_SECONDS:=.68
const RESULT_SECONDS:=2.3
const CORRECT_POINTS:=1000
var rng:=RandomNumberGenerator.new()
var slots:Array[int]=[]
var target_id:int=0
var elapsed:float=0.
var phase:Phase=Phase.DONE
var swaps_finished:int=0
var swap_a:int=-1
var swap_b:int=-1
var selected_slot:int=-1
var correct:bool=false
func start(seed_value:int):
	rng.seed=seed_value
	slots.assign(range(CUP_COUNT))
	target_id=rng.randi_range(0,CUP_COUNT-1)
	elapsed=0.;phase=Phase.REVEAL;swaps_finished=0
	swap_a=-1;swap_b=-1;selected_slot=-1;correct=false
func target_slot()->int:return slots.find(target_id)
func plan_swap():
	var previous_a:int=swap_a
	var previous_b:int=swap_b
	if swaps_finished==0:
		swap_a=target_slot()
		swap_b=swap_a+1 if swap_a<CUP_COUNT-1 else swap_a-1
	else:
		var left:int=rng.randi_range(0,CUP_COUNT-2)
		if mini(previous_a,previous_b)==left:left=posmod(left+1,CUP_COUNT-1)
		swap_a=left;swap_b=left+1
	elapsed=0.
func tick(dt:float):
	elapsed+=dt
	match phase:
		Phase.REVEAL:
			if elapsed>=REVEAL_SECONDS:
				phase=Phase.SHUFFLE;plan_swap()
		Phase.SHUFFLE:
			if elapsed>=SWAP_SECONDS:
				var cup:int=slots[swap_a]
				slots[swap_a]=slots[swap_b];slots[swap_b]=cup
				swaps_finished+=1
				if swaps_finished>=SWAP_COUNT:phase=Phase.PICK;elapsed=0.
				else:plan_swap()
		Phase.RESULT:
			if elapsed>=RESULT_SECONDS:phase=Phase.DONE
func choose(slot:int)->bool:
	if phase!=Phase.PICK or slot<0 or slot>=CUP_COUNT:return false
	selected_slot=slot;correct=slots[slot]==target_id
	phase=Phase.RESULT;elapsed=0.
	return true
func position_for_slot(slot:int)->Vector2:
	if phase!=Phase.SHUFFLE or (slot!=swap_a and slot!=swap_b):return Vector2(slot,0.)
	var progress:float=clampf(elapsed/SWAP_SECONDS,0.,1.)
	var dest:int=swap_b if slot==swap_a else swap_a
	return Vector2(lerpf(float(slot),float(dest),smoothstep(0.,1.,progress)),sin(progress*PI)*(-1. if slot==swap_a else 1.))
func caption()->String:
	match phase:
		Phase.REVEAL:return "WATCH THE GOLD TOKEN"
		Phase.SHUFFLE:return "FOLLOW THE CUP"
		Phase.PICK:return "TAP THE CUP HIDING THE TOKEN"
		Phase.RESULT:return "FOUND IT! +%d POINTS"%CORRECT_POINTS if correct else "NOT QUITE • NO LIFE LOST"
	return ""
