extends SceneTree
## Repeatable CPU-only benchmark of the production simulation, HUD and rigs.
## A headless run measures GDScript/scene update cost; NOT actual GPU FPS.
const ITERATIONS := 900
const SAMPLES := 5
const WARMUP_ITERATIONS := 90
const DT := 1.0 / 60.0
const SEED := 678123
const GUESTS_PER_LANE := 2
const TEST_POSITION := 0.45
var trace_failed:bool=false
const EXPECTED_TRACE_SHA256 := {
	"og-0": "e1584654ed019a6ebc999140cd36e0d994020be882efca00b7f2250c1cf212eb",
	"og-1": "43c7cacb73256f28b6cffab6da87b137c3d8e541b57404362353c7c806c9af6d",
	"og-2": "8ffa82e20bc11da38ddeb521e6eb31f5d09ef51871edec2f6b5f8648a39b1d9f",
	"og-3": "c4657d75f28dac049344ba9f4a3e5c5c45db1956f29fc784cc0eeb039b911558",
	"og-4": "69a2e7851d71b4e66a2236b165318f036eb85e76bf7df555295ebb1d631d10af",
	"career": "a421e35b2fbeab2f62594b53293bdf91fb26dc9665f099c6fe93853623c9d50f",
	"endless": "2e26a616463b09a84011ce9fbee5a47ae1b97acf6cae30fa482ecbc08c90b8ea",
	"practice": "0f5de39a8398d1ae8515accb03871b561014cf474686fe430128af351a4a59a3",
}

func _initialize():
	call_deferred("run")

func run():
	var scene = load("res://main.tscn").instantiate()
	root.add_child(scene)
	scene.preview_mode = true
	scene.set_process(false)
	scene.start_modern("practice", 0)
	var arcade:ModernLaneArcade = scene.modern
	arcade.set_process(false)
	arcade.simulate = true
	var state:ModernLaneState = arcade.game
	var board:ModernLaneBoard = arcade.board
	state.rng.seed = SEED
	state.guests.clear()
	state.to_spawn = 0
	for lane in range(RetroRushState.LANES):
		for guest in range(GUESTS_PER_LANE):
			state.spawn_guest(lane, TEST_POSITION + guest * 0.30)
	state.guests[0].phase = "drink"
	state.guests[0].drink_left = 0.5
	state.cups = [{"lane":1,"x":0.50}]
	state.returns = [{"lane":2,"x":0.40,"tip":false}]
	state.tips = [{"lane":3,"x":0.30,"ttl":5.0}]
	board.sync_scene(0.0)
	for i in range(WARMUP_ITERATIONS):
		arcade.refresh()
		board.sync_scene(DT)
	var hud:Array[float] = []
	var visual:Array[float] = []
	for sample in range(SAMPLES):
		var began := Time.get_ticks_usec()
		for i in range(ITERATIONS):
			arcade.refresh()
		hud.append(float(Time.get_ticks_usec() - began) / ITERATIONS)
		began = Time.get_ticks_usec()
		for i in range(ITERATIONS):
			# Move all but the sipping patron a small amount, keeping the
			# same geometry and actor counts across every sample.
			for j in range(1,state.guests.size()):
				state.guests[j].x += sin(float(i) * 0.08) * 0.001
			board.sync_scene(DT)
		visual.append(float(Time.get_ticks_usec() - began) / ITERATIONS)
	hud.sort()
	visual.sort()
	print("PERF CPU us/update median: modern HUD ",hud[SAMPLES / 2],", 8-patron scene sync ",visual[SAMPLES / 2])
	print("PERF HUD samples ",hud,"; scene sync samples ",visual)
	# Deterministic trace across all difficulties and modern game modes.
	# Signatures include actor positions/events/RNG so refactors can be
	# compared to the previous release rather than just checking scores.
	for difficulty in range(RetroRushState.DIFFICULTIES.size()):
		var retro := RetroRushState.new()
		retro.configure_options(difficulty, false)
		trace(retro,"og-" + str(difficulty))
	for mode in ["career","endless","practice"]:
		var modern := ModernLaneState.new()
		modern.configure_run(mode,0,false)
		trace(modern,mode)
	scene.queue_free()
	await process_frame
	quit(1 if trace_failed else 0)

func trace(state:RetroRushState,label:String):
	state.rng.seed = SEED
	state.reset()
	var digest := HashingContext.new()
	digest.start(HashingContext.HASH_SHA256)
	const TRACE_FRAMES := 2400
	const MOVE_FRAMES := 41
	const SERVE_FRAMES := 53
	const DT_TRACE := 0.05
	for frame in range(TRACE_FRAMES):
		if state.state == "lost":
			state.reset()
		if frame % MOVE_FRAMES == 0:
			state.move_lane(1)
		if frame % SERVE_FRAMES == 0:
			state.begin_pour()
		state.tick(DT_TRACE)
		var snapshot = [state.wave,state.state,state.score,state.streak,state.strikes,state.selected,state.to_spawn,state.rng.state,state.guests,state.cups,state.returns,state.departing,state.tips,state.events]
		digest.update(JSON.stringify(snapshot).to_utf8_buffer())
		state.events.clear()
	var value:=digest.finish().hex_encode()
	print("TRACE ",label," ",value)
	if value!=EXPECTED_TRACE_SHA256[label]:
		push_error("RULE TRACE CHANGED: "+label)
		trace_failed=true
