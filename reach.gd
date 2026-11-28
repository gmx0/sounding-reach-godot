extends Node2D
## A single front with two ways to provision it.

const BG := Color("#101d24")
const PANEL := Color("#192c32")
const WATER := Color("#203b45")
const INK := Color("#f6ecd2")
const MUTED := Color("#b5c8c3")
const TEAL := Color("#8cdec2")
const AMBER := Color("#ffcf86")
const RUST := Color("#ff9a89")
const RULE := Color("#476367")
const POS := [Vector2(154, 384), Vector2(215, 222), Vector2(490, 261), Vector2(535, 458)]
const NAMES := ["LOW QUAY", "REED TOWN", "IRON KILN", "SALT WATCH"]
const BUTTON := Rect2(682, 435, 310, 45)
const EXTRA := Rect2(682, 490, 310, 40)
const PAUSE_BOX := Rect2(852, 39, 143, 35)
const RESTART_BOX := Rect2(898, 611, 100, 30)
const GOAL := 12
const LIMIT := 90
const TRADE_TIME := 12
const CAPTURE_TIME := 13
const PRODUCTION_TIME := 7
const PATROL_TIME := 6

var selected_site := 0
var elapsed := 0
var accumulator := 0.0
var paused := true
var credits := 2
var supply := 0
var trade_due := 0
var capture_due := 0
var production_due := 0
var patrol_due := 0
var patrol_at_ford := false
var kiln_stance := "Neutral"
var kiln_owner := "Iron League"
var town_stance := "Neutral"
var town_owner := "Reed Guild"
var result := ""
var last_event := "Two routes. One winter shipment. Inspect a site before ordering."
var last_is_refusal := false

func _process(delta: float):
	if paused or not result.is_empty(): return
	accumulator += delta
	while accumulator >= 1.0 and result.is_empty():
		accumulator -= 1.0
		tick()
	queue_redraw()

func tick():
	elapsed += 1
	if elapsed % 6 == 0: credits += 1
	if patrol_due > 0 and elapsed >= patrol_due:
		patrol_at_ford = true
		patrol_due = 0
		log_event("The patrol holds the ford. The Iron League remains neutral.")
	if trade_due > 0 and elapsed >= trade_due:
		trade_due = 0
		supply += 3
		log_event("Reed Town delivered 3 crates. The guild remains neutral.")
	if capture_due > 0 and elapsed >= capture_due:
		capture_due = 0
		kiln_owner = "Low Quay"
		production_due = elapsed + PRODUCTION_TIME
		log_event("Iron Kiln captured. First production batch in 7 seconds.")
	if production_due > 0 and elapsed >= production_due:
		production_due = elapsed + PRODUCTION_TIME
		supply += 3
		log_event("Iron Kiln produced 3 crates.")
	if supply >= GOAL:
		result = "WINTER STORES SECURED"
		log_event("12 crates secured. " + ("Both neighbors remain neutral." if kiln_stance == "Neutral" else "The Iron League remains hostile."))
	elif elapsed >= LIMIT:
		result = "THE TIDE HAS TURNED"
		log_event("The winter barge departed with %d of 12 crates." % supply, true)

func log_event(line: String, refusal := false):
	last_event = line
	last_is_refusal = refusal

func trade_reason() -> String:
	if trade_due > 0: return "A trade shipment is already in transit."
	if credits < 2: return "Trade requires 2 credits."
	return ""

func capture_reason() -> String:
	if kiln_owner == "Low Quay": return "The kiln is already under your control."
	if capture_due > 0: return "The capture operation is already under way."
	if not patrol_at_ford: return "The guard holds the kiln. Get your patrol to the ford first."
	if credits < 5: return "Capture requires 5 credits."
	return ""

func confirm_order():
	if not result.is_empty(): return
	var reason := ""
	match selected_site:
		0:
			paused = not paused
		1:
			reason = trade_reason()
			if reason.is_empty():
				credits -= 2
				trade_due = elapsed + TRADE_TIME
				log_event("Trade ordered: 2 credits paid. Three crates due in 12 seconds.")
		2:
			reason = capture_reason()
			if reason.is_empty():
				credits -= 5
				kiln_stance = "Hostile"
				capture_due = elapsed + CAPTURE_TIME
				log_event("Capture ordered: 5 credits paid. The Iron League is hostile.")
		3:
			reason = "Salt Watch stays neutral and offers no orders."
	if not reason.is_empty(): log_event(reason, true)

func dispatch_patrol():
	if selected_site != 2 or not result.is_empty(): return
	if patrol_at_ford or patrol_due > 0:
		log_event("Patrol is already at or heading to the ford.", true)
		return
	patrol_due = elapsed + PATROL_TIME
	log_event("Patrol dispatched. It reaches the ford in 6 seconds without provoking anyone.")

func restart():
	selected_site = 0
	elapsed = 0
	accumulator = 0.0
	paused = true
	credits = 2
	supply = 0
	trade_due = 0
	capture_due = 0
	production_due = 0
	patrol_due = 0
	patrol_at_ford = false
	kiln_stance = "Neutral"
	kiln_owner = "Iron League"
	town_stance = "Neutral"
	town_owner = "Reed Guild"
	result = ""
	log_event("Two routes. One winter shipment. Inspect a site before ordering.")

func _unhandled_input(event: InputEvent):
	if event is InputEventKey and event.pressed and not event.echo:
		match event.keycode:
			KEY_1, KEY_2, KEY_3, KEY_4: selected_site = event.keycode - KEY_1
			KEY_SPACE:
				if result.is_empty(): paused = not paused
			KEY_ENTER, KEY_KP_ENTER: confirm_order()
			KEY_P: dispatch_patrol()
			KEY_R: restart()
			_: return
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		if PAUSE_BOX.has_point(event.position):
			if result.is_empty(): paused = not paused
		elif RESTART_BOX.has_point(event.position): restart()
		elif BUTTON.has_point(event.position): confirm_order()
		elif EXTRA.has_point(event.position): dispatch_patrol()
		else:
			for i in POS.size():
				if Rect2(POS[i] - Vector2(46, 39), Vector2(130, 77)).has_point(event.position):
					selected_site = i
					break
	else: return
	queue_redraw()

func label(at: Vector2, value: String, size_px: int, color := INK):
	draw_string(ThemeDB.fallback_font, at, value, HORIZONTAL_ALIGNMENT_LEFT, -1, size_px, color)

func box(rect: Rect2, title: String, color: Color, enabled := true):
	draw_rect(rect, Color("#29434a") if enabled else Color("#233338"))
	draw_rect(rect, color if enabled else RULE, false, 1)
	label(rect.position + Vector2(12, rect.size.y * 0.5 + 5), title, 16, color if enabled else MUTED)

func road(points: PackedVector2Array, color: Color, weight: float):
	draw_polyline(points, color, weight, true)

func terrain():
	var land := PackedVector2Array([Vector2(48,230),Vector2(102,160),Vector2(239,154),Vector2(297,178),Vector2(350,177),Vector2(388,157),Vector2(531,153),Vector2(620,203),Vector2(628,289),Vector2(600,350),Vector2(620,429),Vector2(588,505),Vector2(509,548),Vector2(413,532),Vector2(303,543),Vector2(230,521),Vector2(178,522),Vector2(92,502),Vector2(48,449)])
	draw_colored_polygon(land, Color("#3d584f"))
	land.append(land[0])
	road(land, Color("#678473"), 2)
	for i in range(6):
		var y := 185.0 + i * 61.0
		road(PackedVector2Array([Vector2(54,y),Vector2(133,y-14),Vector2(211,y-4),Vector2(284,y+17)]), Color("#4b6a5a"), 1)
		road(PackedVector2Array([Vector2(396,y+19),Vector2(471,y+10),Vector2(537,y-8),Vector2(609,y+8)]), Color("#4b6a5a"), 1)
	road(PackedVector2Array([Vector2(326,155),Vector2(309,234),Vector2(322,295),Vector2(363,368),Vector2(350,443),Vector2(305,552)]), Color("#76a3a6"), 34)
	road(PackedVector2Array([Vector2(326,155),Vector2(309,234),Vector2(322,295),Vector2(363,368),Vector2(350,443),Vector2(305,552)]), WATER, 29)
	road(PackedVector2Array([POS[0],Vector2(205,348),Vector2(308,335),Vector2(356,332),Vector2(423,308),POS[2]]), Color("#aa9d78"), 3)
	road(PackedVector2Array([POS[0],Vector2(170,293),POS[1]]), Color("#8eae93"), 2)
	road(PackedVector2Array([POS[2],Vector2(574,338),POS[3]]), Color("#8eae93"), 2)
	label(Vector2(316,391), "FORD", 12, INK)
	if patrol_due > 0 or patrol_at_ford:
		var progress := 1.0 if patrol_at_ford else 1.0 - float(patrol_due-elapsed) / PATROL_TIME
		var squad: Vector2 = POS[0].lerp(Vector2(348,334), progress)
		draw_circle(squad, 7, TEAL)
		draw_arc(squad, 11, 0, TAU, 20, TEAL, 1, true)
	if trade_due > 0:
		var ferry: Vector2 = POS[1].lerp(POS[0], 1.0 - float(trade_due-elapsed)/TRADE_TIME)
		draw_rect(Rect2(ferry - Vector2(4, 4), Vector2(8,8)), AMBER)

func map_site(i: int, stance: String, color: Color):
	var at: Vector2 = POS[i]
	if selected_site == i: draw_arc(at, 26, 0, TAU, 32, INK, 2, true)
	draw_circle(at, 18, BG)
	draw_arc(at, 18, 0, TAU, 28, color, 2, true)
	label(at + Vector2(-5, 6), str(i+1), 16, color)
	draw_rect(Rect2(at + Vector2(23,-18), Vector2(105,37)), Color("#14272c"))
	label(at + Vector2(29,-2), NAMES[i], 13, INK)
	label(at + Vector2(29,14), stance, 12, color)

func _draw():
	draw_rect(Rect2(0,0,1040,670), BG)
	label(Vector2(38,34), "FIELD OFFICE   /   WINTER SUPPLY SURVEY  01", 14, TEAL)
	label(Vector2(36,79), "SOUNDING REACH", 42)
	label(Vector2(38,112), "Provision the winter barge before the tide turns.", 18, MUTED)
	label(Vector2(679,55), "%02d s left" % (LIMIT-elapsed), 22, AMBER)
	label(Vector2(679,82), "%02d credits   /   %02d of 12 crates" % [credits, supply], 17, INK)
	box(PAUSE_BOX, "Run  [Space]" if paused else "Pause  [Space]", TEAL, result.is_empty())
	draw_rect(Rect2(38,137,614,432), WATER)
	terrain()
	map_site(0, "YOUR BASE", TEAL)
	map_site(1, town_stance.to_upper(), AMBER)
	map_site(2, "CONTROLLED" if kiln_owner == "Low Quay" else kiln_stance.to_upper(), TEAL if kiln_owner == "Low Quay" else (RUST if kiln_stance == "Hostile" else AMBER))
	map_site(3, "NEUTRAL", AMBER)
	draw_rect(Rect2(38,137,614,432), RULE, false)
	draw_rect(Rect2(668,137,339,432), PANEL)
	label(Vector2(683,170), "SITE %02d   /   INSPECTION" % (selected_site+1), 14, TEAL)
	label(Vector2(683,209), NAMES[selected_site], 30)
	match selected_site:
		0:
			label(Vector2(683,244), "Owner: Low Quay", 17)
			label(Vector2(683,280), "+1 credit every 6 seconds.", 17, MUTED)
			label(Vector2(683,307), "Start with 2 credits and no supplies.", 16, MUTED)
			label(Vector2(683,352), "Trade at Reed Town, or capture the", 16)
			label(Vector2(683,378), "guarded Iron Kiln. Either can win.", 16)
			box(BUTTON, "Run clock  [Enter]" if paused else "Pause clock  [Enter]", TEAL, result.is_empty())
		1:
			label(Vector2(683,244), "Owner: Reed Guild  /  Neutral", 17)
			label(Vector2(683,280), "2 credits → 3 crates in 12 seconds.", 17, MUTED)
			label(Vector2(683,307), "Repeat after delivery. No provocation.", 16, MUTED)
			label(Vector2(683,358), "%d s until shipment" % maxi(0,trade_due-elapsed) if trade_due > 0 else "Ready for a contract" if trade_reason().is_empty() else trade_reason(), 16, AMBER)
			box(BUTTON, "Trade  [Enter]", AMBER, trade_reason().is_empty() and result.is_empty())
		2:
			label(Vector2(683,244), "Owner: " + kiln_owner + "  /  " + kiln_stance, 17)
			label(Vector2(683,278), "Patrol must hold the ford first.", 17, MUTED)
			label(Vector2(683,304), "5 credits → capture in 13 seconds.", 16, MUTED)
			label(Vector2(683,330), "Provokes the League on commitment.", 16, RUST)
			label(Vector2(683,356), "After capture: 3 crates every 7 s.", 16, MUTED)
			var status := "Ford held." if patrol_at_ford else ("Patrol arrives in %d s." % (patrol_due-elapsed) if patrol_due > 0 else "The ford is unheld.")
			if capture_due > 0: status = "Capture resolves in %d s." % (capture_due-elapsed)
			if production_due > 0: status = "Next batch in %d s." % (production_due-elapsed)
			label(Vector2(683,401), status, 17, AMBER)
			box(BUTTON, "Capture  [Enter]", RUST, capture_reason().is_empty() and result.is_empty())
			box(EXTRA, "Dispatch patrol  [P]", TEAL, not patrol_at_ford and patrol_due == 0 and result.is_empty())
		3:
			label(Vector2(683,244), "Owner: Watchkeepers  /  Neutral", 17)
			label(Vector2(683,280), "The watch minds its own business.", 16, MUTED)
			label(Vector2(683,307), "No trade or orders available.", 16, MUTED)
	label(Vector2(38,598), last_event, 17, RUST if last_is_refusal else AMBER)
	label(Vector2(38,630), "Click sites or 1–4 to inspect  ·  Enter orders  ·  Space runs/pauses  ·  R restarts", 15, MUTED)
	box(RESTART_BOX, "Restart  [R]", TEAL)
	if not result.is_empty():
		draw_rect(Rect2(97, 282, 495, 82), BG)
		draw_rect(Rect2(97, 282, 495, 82), AMBER, false, 2)
		label(Vector2(121, 332), result, 29, AMBER)
