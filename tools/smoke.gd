extends SceneTree

var game
var view: SubViewport
var failures := 0

func _initialize():
	call_deferred("run")

func check(ok: bool, context: String):
	if not ok:
		failures += 1
		push_error(context)

func key(code: Key):
	for down in [true, false]:
		var event := InputEventKey.new()
		event.keycode = code
		event.pressed = down
		view.push_input(event, true)

func click(at: Vector2):
	for down in [true, false]:
		var event := InputEventMouseButton.new()
		event.button_index = MOUSE_BUTTON_LEFT
		event.position = at
		event.global_position = at
		event.pressed = down
		view.push_input(event, true)

func run():
	view = SubViewport.new()
	view.size = Vector2i(1040, 670)
	root.add_child(view)
	game = load("res://main.tscn").instantiate()
	view.add_child(game)
	game.set_process(false)
	await process_frame

	click(game.POS[1])
	game._process(30.0)
	check(game.selected_site == 1 and game.elapsed == 0 and game.credits == 2 and game.trade_due == 0
		and game.supply == 0 and game.town_stance == "Neutral", "Paused inspection must not commit a trade or advance time")
	key(KEY_SPACE)
	click(game.POS[1])
	game._process(6.0)
	check(game.selected_site == 1 and game.credits == 3 and game.trade_due == 0
		and game.elapsed == 6 and game.town_owner == "Reed Guild", "Running inspection must survive an income tick without a transaction")
	click(game.BUTTON.get_center())
	check(game.credits == 1 and game.trade_due == 18, "Explicit trade should charge exactly once")
	key(KEY_ENTER)
	check(game.trade_due == 18 and game.credits == 1 and game.last_is_refusal, "Repeat trade must show a current refusal and not charge")
	game._process(11.0)
	check(game.supply == 0 and game.trade_due == 18, "Trade must not arrive early")
	game._process(1.0)
	check(game.supply == 3 and game.trade_due == 0 and game.selected_site == 1, "One trade shipment arrived; inspection was retained")
	for i in 3:
		key(KEY_ENTER)
		game._process(12.0)
	check(game.supply == 12 and game.result == "WINTER STORES SECURED"
		and game.town_owner == "Reed Guild" and game.town_stance == "Neutral"
		and game.kiln_owner == "Iron League" and game.kiln_stance == "Neutral", "Trade wins without changing owners or neutral stances")
	var end_at: int = game.elapsed
	game._process(600.0)
	check(game.elapsed == end_at and game.supply == 12, "Win must freeze clock and resources")

	click(game.RESTART_BOX.get_center())
	check(game.elapsed == 0 and game.paused and game.supply == 0 and game.selected_site == 0 and game.credits == 2, "Restart resets clock, inspection, and stock")
	click(game.POS[2])
	click(game.BUTTON.get_center())
	check(game.capture_due == 0 and game.production_due == 0 and game.credits == 2
		and game.kiln_stance == "Neutral" and game.last_is_refusal, "Guarded kiln rejects capture without commitment")
	click(game.EXTRA.get_center())
	check(game.patrol_due == 6 and game.kiln_stance == "Neutral", "Patrol dispatch is not provocation")
	key(KEY_SPACE)
	game._process(6.0)
	check(game.selected_site == 2 and game.patrol_at_ford and game.credits == 3, "Running inspection refreshes for patrol arrival and income")
	key(KEY_ENTER)
	check(game.capture_due == 0 and game.last_is_refusal and game.kiln_stance == "Neutral", "Funds are revalidated after the ford is held")
	game._process(12.0)
	check(game.selected_site == 2 and game.credits == 5 and game.supply == 0, "No production before capture; site still selected")
	key(KEY_ENTER)
	check(game.capture_due == 31 and game.credits == 0 and game.kiln_stance == "Hostile"
		and game.kiln_owner == "Iron League" and game.production_due == 0, "One accepted capture provokes but does not immediately transfer")
	click(game.BUTTON.get_center())
	check(game.capture_due == 31 and game.credits == 0 and game.last_is_refusal, "Repeat capture cannot duplicate charge or timer")
	game._process(12.0)
	check(game.kiln_owner == "Iron League" and game.supply == 0, "No early capture")
	game._process(1.0)
	check(game.kiln_owner == "Low Quay" and game.production_due == 38 and game.supply == 0, "Capture schedules the first batch once")
	game._process(6.0)
	check(game.supply == 0, "No early production")
	game._process(1.0)
	check(game.supply == 3 and game.production_due == 45, "Exactly one production batch")
	game._process(21.0)
	check(game.supply == 12 and game.result == "WINTER STORES SECURED" and game.town_stance == "Neutral", "Capture wins, leaving the unrelated town neutral")

	key(KEY_R)
	check(game.kiln_stance == "Neutral" and game.kiln_owner == "Iron League" and game.patrol_due == 0
		and not game.patrol_at_ford and game.capture_due == 0 and game.production_due == 0 and game.trade_due == 0, "Restart resets troops, faction state and timers")
	key(KEY_4)
	key(KEY_ENTER)
	check(game.last_is_refusal and game.credits == 2, "Salt Watch has no order")
	key(KEY_SPACE)
	game._process(90.0)
	check(game.result == "THE TIDE HAS TURNED" and game.elapsed == 90, "Unmet deadline produces a loss")
	game._process(30.0)
	check(game.elapsed == 90, "Loss freezes the clock")
	key(KEY_R)
	check(game.result.is_empty() and game.paused and game.elapsed == 0, "Restart after loss")
	view.queue_free()
	await process_frame
	if failures == 0: print("SOUNDING REACH SMOKE PASSED: trade and capture, running inspection, rejections, exact timers, win/loss, restart")
	quit(1 if failures else 0)
