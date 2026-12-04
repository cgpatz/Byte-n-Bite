extends Node2D
## Gameplay root: loads the layout for the current restaurant level, places
## tables and characters, runs the camera, and wires HUD and panels together.

const PAUSE_SCENE := preload("res://scenes/ui/pause_menu/PauseMenu.tscn")
const LevelChallenges := preload("res://systems/challenges/level_challenges.gd")
const LevelGoals := preload("res://systems/goals/level_goals.gd")
const STATION_SCENE := preload("res://scenes/stations/Station.tscn")
const TABLE_SPOT_SCRIPT := preload("res://scenes/game/table_spot.gd")
const CONFIRM_SCRIPT := preload("res://scenes/ui/confirm/confirm_dialog.gd")
var confirm_dialog: Control
## Restaurant level on screen, to tell an upgrade from a load or admin jump.
var _shown_level := 0
const CODE_SETS_SCENE := preload("res://scenes/ui/admin_panel/CodeSetsWindow.tscn")
const STATS_SCENE := preload("res://scenes/ui/stats_panel/StatsPanel.tscn")
const RECIPE_SCENE := preload("res://scenes/ui/recipe_book/RecipeBook.tscn")
const LIBRARY_SCENE := preload("res://scenes/ui/library_panel/LibraryPanel.tscn")
const TUTORIAL_SCENE := preload("res://scenes/ui/tutorial/TutorialWindow.tscn")
const GUIDE_SCRIPT := preload("res://scenes/ui/guide/gameplay_guide.gd")
const Lessons := preload("res://data/help/lessons.gd")
## Extra keys: R = Recipe Book, L = Library, Tab = Stats.
const EXTRA_KEYS := {"recipe_book": KEY_R, "library": KEY_L, "stats": KEY_TAB, "tutorial": KEY_T, "market": KEY_M}

# --- Market (FR-11–FR-14, FR-58–FR-61) ---
const MARKET_SCRIPT := preload("res://scenes/market/market.gd")
const SHOP_SCRIPT := preload("res://scenes/ui/shop/shop_window.gd")
const FRIDGE_SCRIPT := preload("res://scenes/ui/shop/fridge_window.gd")
const CRATE_SCRIPT := preload("res://scenes/market/delivery_crate.gd")
const Market := preload("res://systems/market/market_rules.gd")
## The Market is built far away from the restaurant in the same world, so the
## restaurant (staff, customers) keeps running while the manager shops.
const MARKET_ORIGIN := Vector2(0, -3000)
var market: Node2D
var shop_window: Control
var fridge_window: Control
var crates_root: Node2D
var in_market := false
var _pad_armed := false
var _door_extras: Array = []
var _out_of_stock_said := {}

var stats_panel: Control
var code_sets_window: Control
var recipe_book: Control
var library_panel: Control
var tutorial_window: Control
## Chef Miso's RPG-style gameplay tutorial (new game and every new level).
var guide: CanvasLayer
## Open Chef Miso's lesson when a new C concept unlocks (tests turn this off).
var tutorials_enabled := true
const TABLE_SCENE := preload("res://scenes/restaurant/table/Table.tscn")
const NavGrid := preload("res://systems/navigation/nav_grid.gd")
const Kitchen := preload("res://systems/kitchen/kitchen_rules.gd")
const Progression := preload("res://data/progression/progression.gd")
const STAFF_SCENE := preload("res://scenes/characters/staff/Staff.tscn")
const PixelArt := preload("res://scenes/art/pixel_art.gd")
const Art := preload("res://scenes/ui/common/ui_art.gd")
const BACKGROUND := Color(0.16, 0.12, 0.1)
## Screen margin (px) kept around small restaurants.
const AUTOSAVE_SECONDS := 60.0
const CustomerScript := preload("res://scenes/characters/customer/customer.gd")
## Seconds between new customers = CUSTOMER_SECONDS_PER_STAFF / staff on the
## team, per restaurant level (a little random). Balance pass (Nov 24): one
## Lv 1 staff member serves about 1.3 plates/min at Level 3, 1.1 at Level 4 and
## 0.85 at Level 5 (bigger dishes), so this keeps the kitchen about 85% busy;
## with the usual team (1, 2, 3, 4, 5 staff) a customer comes every
## 22 / 32 / 27 / 25 / 25 s. Staff upgrades then give slack (fewer walk-outs).
const CUSTOMER_SECONDS_PER_STAFF := [22.0, 64.0, 81.0, 100.0, 125.0]


func customer_interval() -> float:
	var lv := clampi(GameState.restaurant_level, 1, 5)
	return CUSTOMER_SECONDS_PER_STAFF[lv - 1] / maxf(1.0, float(_staff_list().size()))
## How long customers wait (seconds) before leaving, per restaurant level.
## Beginners get more time.
const CUSTOMER_PATIENCE := [150.0, 120.0, 90.0, 90.0, 90.0]
## Extra coins the first time each dish is ever served (rewards trying new dishes).
const FIRST_DISH_BONUS := 20
## Tip when a customer's whole order of 2+ plates arrives: per extra plate.
const TIP_PER_EXTRA_PLATE := 5
## Extra patience (seconds) for waiting customers when an ingredient runs out.
const OUT_OF_STOCK_GRACE := 30.0


## What a dish's ingredients cost at the Market (for real profit).
static func dish_cost(dish: String) -> int:
	var n := 0
	if Kitchen.DISHES.has(dish):
		var rec: Dictionary = Kitchen.DISHES[dish].recipe
		for ing in rec:
			n += Market.price(ing) * int(rec[ing])
	return n
## Dishes that can wait on the serving counter for a customer who orders them.
const COUNTER_LIMIT := 6

var restaurant: Restaurant
## Walkable grid for staff pathfinding; rebuilt when the layout or seating changes.
var nav := NavGrid.new()

# Customers and orders (FR-09, FR-10).
## Turn off to stop new customers (tests use this).
var customers_enabled := true
var customers_root: Node2D
## Every chair and stool: {key, pos, facing, cafe, customer}.
var seats: Array = []
## Waiting orders, oldest first: {customer, dish, claimed_by, serving, taken,
## posted, ticket}. taken: a staff member has asked the customer (take_order());
## posted: the ticket is on the serving counter, waiting for a cook
## (post_order() / check_counter()).
var orders: Array = []
## Ticket numbers shown on the counter (1, 2, 3...).
var _next_ticket := 1
var ticket_rail: Node2D
## Dishes served before anyone ordered them, waiting on the counter.
var counter_dishes: Array = []
var _spawn_timer := 3.0
var _looks: Array = []

@onready var restaurant_holder: Node2D = $RestaurantHolder
@onready var tables_root: Node2D = $Tables
@onready var manager: Manager = $Characters/Manager
@onready var staff_root: Node2D = $Characters/Staff
@onready var camera: Camera2D = $Camera2D
@onready var ui: CanvasLayer = $UI
@onready var hud = $UI/HUD
@onready var programming_panel = $UI/ProgrammingPanel
@onready var upgrade_panel = $UI/UpgradePanel
@onready var admin_panel = $UI/AdminPanel



func _ready() -> void:
	add_to_group("game_root")
	RenderingServer.set_default_clear_color(BACKGROUND)
	# Depth: stations, tables and characters are drawn in Y order (lower = in front).
	customers_root = Node2D.new()
	customers_root.name = "Customers"
	$Characters.add_child(customers_root)
	for n in [self, restaurant_holder, tables_root, $Characters, staff_root, customers_root]:
		n.y_sort_enabled = true
	_looks = CustomerScript.available_looks()
	ticket_rail = Node2D.new()
	ticket_rail.name = "TicketRail"
	ticket_rail.set_script(preload("res://scenes/game/ticket_rail.gd"))
	ticket_rail.game = self
	ticket_rail.visible = false  # orders now show on the HUD Order board
	add_child(ticket_rail)
	hud.game = self
	zoom_changed.connect(hud.on_zoom_changed)
	hud._refresh_challenges.call_deferred()  # the quest card names the first staff member
	manager.focus_changed.connect(hud.show_prompt_for)
	manager.interacted.connect(_on_manager_interacted)
	for staff in staff_root.get_children():
		if staff is Staff:
			_hook_staff(staff)
	_add_windows()
	_setup_market()
	guide = CanvasLayer.new()
	guide.set_script(GUIDE_SCRIPT)
	guide.game = self
	add_child(guide)
	programming_panel.closed.connect(_on_panel_closed)
	upgrade_panel.closed.connect(_on_panel_closed)
	admin_panel.closed.connect(_on_panel_closed)
	admin_panel.code_sets_requested.connect(_open_code_sets)
	hud.set_admin_badge(GameState.admin_mode)
	GameState.restaurant_level_changed.connect(_on_level_changed)
	GameState.seating_changed.connect(_spawn_tables)
	GameState.cafe_changed.connect(_on_cafe_changed)
	GameState.plates_changed.connect(_refresh_plate_badges)
	GameState.goal_reached.connect(_on_goal_reached)
	GameState.staff_roster_changed.connect(_on_roster_changed)
	GameState.player_leveled_up.connect(_on_player_leveled_up)
	_sync_staff()
	_shown_level = GameState.restaurant_level
	_load_level()
	manager.set_display_name(GameState.manager_name)
	if not GameState.admin_mode:
		_show_new_lesson.call_deferred()
	# Autosave: every minute, and after upgrades and level-ups (not in Admin Runs).
	var autosave := Timer.new()
	autosave.wait_time = AUTOSAVE_SECONDS
	autosave.autostart = true
	autosave.timeout.connect(_autosave)
	add_child(autosave)
	GameState.restaurant_level_changed.connect(_autosave.unbind(1))
	GameState.player_leveled_up.connect(_autosave.unbind(2))
	GameState.seating_changed.connect(_autosave)


func _autosave() -> void:
	GameState.save_now()


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		GameState.save_now()


# --- Level loading ---------------------------------------------------------------

func _load_level() -> void:
	for c in restaurant_holder.get_children():
		c.queue_free()
	manager.clear_interactions()  # old stations are being freed
	for staff in _staff_list():
		staff.reset_work()
	_clear_customers()
	var data := GameState.level_data()
	restaurant = data.layout_scene.instantiate() as Restaurant
	restaurant_holder.add_child(restaurant)
	if _placeholders_forced_off:
		restaurant.show_greybox = false
	_apply_cafe_lock()
	_spawn_tables()
	in_market = false
	hud.set_in_market(false)
	_place_characters()
	_setup_camera()
	_spawn_crates()
	_decorate_back_door()
	_refresh_plate_badges()


## Level 5 dishwashing: "Clean 8" on the DISH_RACK, "Dirty 3" on the SINK.
var _plate_hint_shown := false


func _refresh_plate_badges() -> void:
	if restaurant == null:
		return
	var on: bool = GameState.plates_on()
	var rack: Station = restaurant.get_station("DISH_RACK")
	var sink: Station = restaurant.get_station("SINK")
	if rack:
		rack.set_badge("Clean plates: %d" % GameState.clean_plates if on else "", GameState.clean_plates == 0)
	if sink:
		sink.set_badge("Dirty: %d" % GameState.dirty_plates if on else "", GameState.dirty_plates >= 6)
	if on and GameState.clean_plates == 0 and not _plate_hint_shown and hud:
		_plate_hint_shown = true
		hud.notify("Out of clean plates!", "Wash dirty plates at the SINK:  go_to(SINK); wash();  (Lessons > Kitchen Functions)")
	elif GameState.clean_plates > 0:
		_plate_hint_shown = false


## The Grand Restaurant's Café door stays shut until the Café is bought.
func _apply_cafe_lock() -> void:
	if GameState.cafe_step < 1:
		return
	# Every Café door opens (Level 5 has one from the salle and one from the patio).
	for door in restaurant.get_node("Walls").get_children():
		if door is Station and door.station_id == "CAFE_DOOR":
			door.get_parent().remove_child(door)
			door.queue_free()
			manager.clear_interactions()


func _on_cafe_changed(step: int) -> void:
	if restaurant == null:
		return
	_apply_cafe_lock()
	_build_nav()
	if step == 1:
		hud.show_toast("The Café is open! Macchiato is on the menu.")
	elif step > 1:
		var names: Array = []
		for d in Kitchen.cafe_step_dishes(step):
			names.append(Kitchen.title_of(d))
		hud.show_toast("New on the Café menu: %s" % " + ".join(names))


func _on_level_changed(level: int) -> void:
	var upgraded := level > _shown_level
	_shown_level = level
	_shift = {}   # a new restaurant starts a new shift receipt
	_load_level()
	hud.show_toast("Welcome to the %s!" % GameState.level_data().display_name)
	# Every restaurant upgrade pops up that level's lesson (its key new C idea).
	_show_new_lesson(upgraded)


## A new level (or a new game): first Chef Miso's gameplay guide shows what's
## new (once per level), then that level's C lesson opens: always after a
## restaurant upgrade (force), otherwise only if the player hasn't seen it yet.
func _show_new_lesson(force := false) -> void:
	var lv: int = GameState.restaurant_level
	if not tutorials_enabled:
		return
	await get_tree().create_timer(0.8).timeout
	if not tutorials_enabled or not is_inside_tree() or GameState.restaurant_level != lv:
		return
	while _modal_open() or (guide and guide.is_running()):
		await get_tree().create_timer(0.3).timeout
	# Guides go in order: an unfinished earlier level's guide comes first.
	if guide:
		for g in range(1, lv + 1):
			if GameState.guides_done.has(g):
				continue
			await guide.run(g)
			if not is_inside_tree() or GameState.restaurant_level != lv:
				return
	if Lessons.for_level(lv).is_empty() or tutorial_window.visible:
		return
	if not force and GameState.tutorials_seen.has(lv):
		return
	while _modal_open():
		await get_tree().create_timer(0.3).timeout
	# One thing at a time: right after Chef Miso's tour the next step is serving
	# customers, so the lesson notice waits for the first dish served (or 2 min).
	if guide and guide.get("_ran_tour_this_session"):
		var served0: int = GameState.total_dishes_served()
		var waited := 0.0
		while is_inside_tree() and GameState.total_dishes_served() == served0 and waited < 120.0:
			await get_tree().create_timer(0.5).timeout
			waited += 0.5
		if not is_inside_tree() or GameState.restaurant_level != lv:
			return
	# Don't pop the Lessons window over the restaurant (customers are arriving):
	# a notice says the lesson is ready; T or the Lessons button opens it.
	if not GameState.tutorials_seen.has(lv):
		GameState.tutorials_seen.append(lv)
	var l0: Dictionary = Lessons.for_level(lv)
	hud.notify("New lesson ready: press T", "Lesson %d%s is in your Lessons window whenever you want it." % [lv, (": " + String(l0.get("title", ""))) if l0.has("title") else ""],
			load("res://assets/ui/windows/tutorial/mentor.png"), Color(0.35, 0.55, 0.85), 8.0)


## Bought tables go into the layout's table slots, in order.
func _spawn_tables() -> void:
	for c in tables_root.get_children():
		c.queue_free()
	var slots := restaurant.get_table_slot_info()
	# Tell the seating system how many chairs each slot's table can hold.
	var caps: Array[int] = []
	for s in slots:
		caps.append(Table.FAMILY_MAX_CHAIRS if s.family else GameState.level_data().max_chairs_per_table)
	GameState.slot_chair_caps = caps
	for i in mini(GameState.tables_owned(), slots.size()):
		var t := TABLE_SCENE.instantiate() as Table
		t.kind = Table.Kind.FAMILY if slots[i].family else Table.Kind.SMALL
		t.ends_first = slots[i].ends_first
		var family: bool = slots[i].family
		t.station_id = "TABLE_%d" % (i + 1)
		t.display_name = ("Family Table %d" if family else "Table %d") % (i + 1)
		t.chairs = GameState.table_chairs[i]
		t.draw_greybox = restaurant.show_greybox and not _placeholders_forced_off
		# A slot can name its own picture (metadata/art), e.g. the umbrella tables on Level 3's deck.
		var art_key: String = slots[i].art if slots[i].art != "" else ("family_table" if family else "table")
		t.auto_art = PixelArt.for_level("decor", art_key, restaurant.level_key())
		t.chair_auto_art = PixelArt.for_level("decor", slots[i].chair if slots[i].chair != "" else "chair", restaurant.level_key())
		t.position = slots[i].pos
		t.table_index = i
		tables_root.add_child(t)
	# The next table you can buy shows as a dashed "+ Table" spot (press E there).
	var n := GameState.tables_owned()
	if n < mini(GameState.table_limit(), slots.size()):
		var spot := STATION_SCENE.instantiate()
		spot.set_script(TABLE_SPOT_SCRIPT)
		spot.size = Table.FAMILY_SIZE if slots[n].family else Table.SMALL_SIZE
		spot.position = slots[n].pos
		tables_root.add_child(spot)
	manager.clear_interactions()
	_build_nav()
	_build_seats()


func _place_characters() -> void:
	# The last level's street edges must go first, or they push the Manager
	# off this level's start spot (Level 1's road lies inside Level 2's room).
	if _room_fence:
		_room_fence.free()
		_room_fence = null
	manager.global_position = _outside_start() if _level_has_outside() else restaurant.get_manager_spawn()
	var i := 0
	for staff in _staff_list():
		_place_staff(staff, i)
		i += 1


## Puts the i-th staff member at their spawn marker, nudged so nobody overlaps.
func _place_staff(staff: Staff, i: int) -> void:
	var base := restaurant.get_staff_spawn(i)
	var taken: Array = []
	for other in _staff_list():
		if other != staff:
			taken.append(other.global_position)
	for off in [Vector2.ZERO, Vector2(56, 0), Vector2(-56, 0), Vector2(0, 56), Vector2(0, -56),
			Vector2(56, 56), Vector2(-56, 56), Vector2(56, -56), Vector2(-56, -56), Vector2(112, 0), Vector2(-112, 0)]:
		var p: Vector2 = base + off
		var cell := nav._to_cell(p)
		if not nav.is_free(cell):
			continue
		var clear := true
		for t in taken:
			if (t as Vector2).distance_to(p) < 40.0:
				clear = false
				break
		if clear:
			staff.global_position = p
			return
	staff.global_position = base


# --- Staff roster (Jane + staff unlocked by restaurant and player levels) ---------

func _staff_list() -> Array:
	var out: Array = []
	for c in staff_root.get_children():
		if c is Staff and not c.is_queued_for_deletion():
			out.append(c)
	return out


func _hook_staff(staff: Staff) -> void:
	staff.world = self
	if not staff.program_requested.is_connected(_open_programming_panel):
		staff.program_requested.connect(_open_programming_panel)


## Adds staff who joined and removes any no longer on the roster (admin level jumps).
func _sync_staff() -> Array:
	var roster := GameState.staff_roster()
	var wanted: Array = roster.map(func(e): return e.name)
	var added: Array = []
	for staff in _staff_list():
		if not staff.staff_name in wanted:
			staff.reset_work()
			staff.queue_free()
	var have: Array = _staff_list().map(func(st): return st.staff_name)
	for e in roster:
		if e.name in have:
			continue
		var staff := STAFF_SCENE.instantiate() as Staff
		staff.name = e.name
		staff.staff_name = e.name
		staff.color = e.color
		staff_root.add_child(staff)
		_hook_staff(staff)
		added.append(staff)
	return added


func _on_roster_changed(joined: Array) -> void:
	var added := _sync_staff()
	if restaurant == null:
		return
	var i := _staff_list().size() - added.size()
	for staff in added:
		_place_staff(staff, i)
		i += 1
	if not joined.is_empty():
		hud.show_toast("New staff: %s joined the team! Press E on them to program." % ", ".join(joined))


func _on_player_leveled_up(level: int, rewards: Array) -> void:
	var text := "Manager Level %d!" % level
	if not rewards.is_empty():
		text += "  " + ",  ".join(rewards)
	hud.show_toast(text)


# --- Staff support (called by Staff while running C programs) --------------------

## Marks every solid station, wall and table as blocked for staff paths.
func _build_nav() -> void:
	var solids: Array = []
	_collect_solids(restaurant, solids)
	for t in tables_root.get_children():
		if t is Station and not t.is_queued_for_deletion():
			solids.append(_station_rect(t))
	nav.build(restaurant.get_bounds(), solids)


func _collect_solids(node: Node, out: Array) -> void:
	for c in node.get_children():
		if c is Station and c.solid:
			out.append(_station_rect(c))
		_collect_solids(c, out)


func _station_rect(s: Station) -> Rect2:
	return Rect2(s.global_position - s.size / 2.0, s.size)


func get_station(station_id: String) -> Station:
	return restaurant.get_station(station_id) if restaurant else null


## Gap (px) between a station's edge and the spot where staff stand to use it.
const WORK_GAP := 24.0
## Side-by-side distance when several staff use the same station.
const WORK_SPACING := 40.0


## The exact spot a staff member stands to use a station: centred just below
## it (in front of it, as seen from above). If below is blocked (a wall or
## another counter), the top, left or right side is used instead. Staff who
## arrive while someone else is working there stand beside them.
## Returns {"ok", "pos", "path"}.
func work_spot(station: Station, staff: Node) -> Dictionary:
	var r := _station_rect(station)
	var c := r.get_center()
	var sides := [
		[Vector2(c.x, r.end.y + WORK_GAP), Vector2(1, 0), Vector2(0, 1)],        # below
		[Vector2(c.x, r.position.y - WORK_GAP), Vector2(1, 0), Vector2(0, -1)],  # above
		[Vector2(r.position.x - WORK_GAP, c.y), Vector2(0, 1), Vector2(-1, 0)],  # left
		[Vector2(r.end.x + WORK_GAP, c.y), Vector2(0, 1), Vector2(1, 0)],        # right
	]
	var others := 0
	for s in _staff_list():
		if s != staff and station.station_id != "" and (s.get("_at_station") == station.station_id or s.get("_going_to") == station.station_id):
			others += 1
	for side in sides:
		var base: Vector2 = side[0]
		var along: Vector2 = side[1]
		var out: Vector2 = side[2]
		# Slots along this side: centre first; a second staff member gets the next slot.
		var order := [0, 1, -1, 2, -2]
		for n in others % order.size():
			order.push_back(order.pop_front())
		var half: float = absf(r.size.dot(along)) / 2.0
		for slot in order:
			var p: Vector2 = base + along * WORK_SPACING * slot
			if absf((p - base).dot(along)) > half + 12.0:
				continue  # keep in front of the station, not past its end
			for push in [0.0, 12.0, 24.0]:
				var q: Vector2 = p + out * push
				if not nav.is_free(nav._to_cell(q)):
					continue
				var res: Dictionary = nav.find_path(staff.global_position, Rect2(q - Vector2(4, 4), Vector2(8, 8)), 18.0)
				if res.ok:
					var pts: PackedVector2Array = res.points
					pts.append(q)
					return {"ok": true, "pos": q, "path": pts}
	return {"ok": false}


func find_path(from: Vector2, station: Station, reach: float) -> Dictionary:
	return nav.find_path(from, _station_rect(station), reach)


func level_display_name() -> String:
	return GameState.level_data().display_name


## serve(): reserves the order this dish belongs to (the staff member then
## carries it to the customer). Empty when nobody has ordered it.
func claim_serving(staff: Staff, dish: String) -> Dictionary:
	var order := _find_order(dish, staff)
	if order.is_empty():
		return {}
	order.serving = staff
	order.claimed_by = staff
	var c = order.customer
	if c != null and is_instance_valid(c):
		c.food_coming = true
	return order


## True while a staff member is making this customer's order (they took it,
## or took its ticket, and haven't served it yet). The customer waits calmly:
## their patience is paused so they don't walk out mid-cooking.
func is_being_made(customer: Node) -> bool:
	for o in orders:
		if o.customer == customer:
			return o.taken and o.claimed_by != null and not o.posted
	return false


## Today's Special (Level 1): a Run makes the dish for the customer who has
## waited longest, so that customer is reserved for this staff member.
func reserve_special_order(staff: Node) -> void:
	if not GameState.special_active():
		return
	for o in orders:
		if o.claimed_by == staff:
			return
	for o in orders:
		if o.taken and o.claimed_by == null and not o.posted:
			o.claimed_by = staff
			return


## A staff program ended or stopped: orders it was making but never served
## go back to waiting (their customers' patience runs again).
func release_claims(staff: Node) -> void:
	for o in orders:
		if o.claimed_by == staff and o.get("serving") == null:
			o.claimed_by = null


## The staff member stopped before handing it over.
func unclaim_serving(order: Dictionary) -> void:
	order.serving = null
	var c = order.get("customer", null)
	if c != null and is_instance_valid(c):
		c.food_coming = false


## Hands the dish over: the customer pays. Returns the coins earned.
func deliver_order(order: Dictionary, staff: Staff) -> int:
	# A bigger order: this plate is paid, the customer waits for the rest.
	if int(order.get("left", 1)) > 1:
		order.left -= 1
		order.serving = null
		# Free again: the next serve() of this dish (by anyone) brings the next
		# plate, and the customer's patience runs until then.
		order.claimed_by = null
		order.last_server = staff
		_refresh_tickets()
		return _deliver(order, staff.staff_name, staff.profit_mult(), _price_variable(staff), staff, false)
	orders.erase(order)
	_refresh_tickets()
	return _deliver(order, staff.staff_name, staff.profit_mult(), _price_variable(staff), staff)


## Level 2+ order sizes: mostly 1, some 2, a few 3.
func _roll_quantity() -> int:
	var r := randf()
	return 1 if r < 0.6 else (2 if r < 0.9 else 3)


## The quantity of the ticket check_counter() just handed out.
var _last_ticket_qty := 1
func last_ticket_quantity() -> int:
	return _last_ticket_qty


## After a Run: a customer this staff member was serving still waits for plates.
func quantity_tip(staff: Node) -> String:
	for o in orders:
		if o.get("last_server") == staff and int(o.get("qty", 1)) > 1 and int(o.left) < int(o.qty):
			var who: String = o.customer.customer_name if o.customer != null and is_instance_valid(o.customer) else "The customer"
			return "%s ordered %s ×%d and still waits for %d more. Use int n = order_quantity(); and if (n >= 2) { ... } to cook every plate." % [who, Kitchen.title_of(o.dish), int(o.qty), int(o.left)]
	return ""


## Variables that mean something in the kitchen: a float/int named price in
## the running program sets what the customer pays (-1 = none, use the menu).
func _price_variable(staff: Staff) -> float:
	for v in staff.variables():
		if String(v.get("name", "")) == "price" and String(v.get("type", "")) in ["float", "double", "int"]:
			var p := float(v.v)
			return p if p > 0.0 else -1.0
	return -1.0


func counter_full() -> bool:
	return counter_dishes.size() >= COUNTER_LIMIT


## A dish nobody ordered yet waits on the serving counter.
func put_on_counter(dish: String) -> void:
	counter_dishes.append(dish)
	hud.show_toast("%s is waiting on the counter: the next customer who orders it gets it." % Kitchen.title_of(dish))


## Path to stand next to a point (a customer's seat).
func path_to_point(from: Vector2, point: Vector2) -> Dictionary:
	return nav.find_path(from, Rect2(point - Vector2(16, 16), Vector2(32, 32)), 30.0)


func _find_order(dish: String, staff: Staff) -> Dictionary:
	for pass_i in 3:
		for o in orders:
			if o.dish != dish:
				continue
			if not o.taken and o.customer != null:
				continue  # the customer hasn't told anyone their order yet
			if o.get("serving") != null and o.serving != staff:
				continue  # someone else is already carrying this one
			if pass_i == 0 and o.claimed_by == staff:
				return o
			if pass_i == 1 and o.claimed_by == null:
				return o
			if pass_i == 2:
				return o
	return {}


## Pays for a delivered order and lets the customer eat. Returns the price.
## mult = the serving staff member's upgrade bonus (1.0 = none); the extra
## coins count as profit too.
## set_price: the program's price variable (-1 = menu price). Up to 25% over
## the menu is fine; more than that and the customer pays the menu price.
const PRICE_LIMIT := 1.25


func _deliver(order: Dictionary, by: String, mult := 1.0, set_price := -1.0, staff: Staff = null, final := true) -> int:
	var dish: String = order.dish
	var base: int = Kitchen.DISHES[dish].price if Kitchen.DISHES.has(dish) else 10
	var charge := float(base)
	if set_price > 0.0:
		var who_c: String = order.customer.customer_name if order.customer != null and is_instance_valid(order.customer) else "The customer"
		if set_price > base * PRICE_LIMIT:
			if staff:
				staff._log("[color=#e8c46a]%s: \"%.2f for %s? Too expensive!\" They paid the menu price, %d. (Up to %d is OK.)[/color]" % [who_c, set_price, Kitchen.title_of(dish), base, floori(base * PRICE_LIMIT)])
		else:
			charge = set_price
			if staff:
				var mood := "a bargain!" if set_price < base else ("a bit pricey, but okay." if set_price > base else "fair price.")
				staff._log("[color=#9fd67a]%s paid %.2f (your [b]price[/b] variable): %s[/color]" % [who_c, set_price, mood])
	var price: int = roundi(charge * mult)
	var first := int(GameState.dishes_served.get(dish, 0)) == 0
	GameState.money += price
	GameState.record_sale(dish, price, dish_cost(dish))
	if first:
		GameState.money += FIRST_DISH_BONUS
	# A whole order of 2+ plates: the customer leaves a small tip.
	var tip := 0
	var qn := int(order.get("qty", 1))
	if final and qn >= 2:
		tip = TIP_PER_EXTRA_PLATE * (qn - 1)
		GameState.money += tip
	_shift_sale(dish, price + tip + (FIRST_DISH_BONUS if first else 0))
	var who := "a customer"
	var c = order.customer
	if c != null and is_instance_valid(c):
		who = c.customer_name
		if final:
			c.receive_dish()
		else:
			c.receive_plate()
	var q := int(order.get("qty", 1))
	var plate_no := "" if q <= 1 else " (plate %d of %d)" % [q if final else q - int(order.get("left", 1)), q]
	var tip_txt := "  (+%d tip for the big order!)" % tip if tip > 0 else ""
	if first:
		hud.show_toast("First %s ever! %s served %s%s  +%d coins (+%d first-dish bonus)%s" % [Kitchen.title_of(dish), by, who, plate_no, price, FIRST_DISH_BONUS, tip_txt])
	else:
		hud.show_toast("%s served %s%s to %s!  +%d coins%s" % [by, Kitchen.title_of(dish), plate_no, who, price, tip_txt])
	# Level 2 challenge "Bulk discount": a whole order of 2+ plates at a lower price.
	if final and q >= 2 and staff != null and set_price > 0.0 and set_price < base:
		staff.run_trace["bulk"] = true
	GameState.add_sale_exp(base)  # a level-up toast may replace the sale toast
	return price


## Adds an order (customer may be null, e.g. in tests). At Restaurant Level 1
## (Today's Special) everyone knows the order, so it counts as taken right away;
## otherwise a staff member has to take it with take_order().
func place_order(customer: Node, dish: String, qty := 1) -> void:
	var order := {"customer": customer, "dish": dish, "claimed_by": null, "serving": null,
		"taken": GameState.special_active(), "posted": false, "ticket": 0, "qty": qty, "left": qty}
	orders.append(order)
	if order.taken:
		_mark_taken(order)
		_hand_over_from_counter(order)


## The customer told someone their order: show it and slow their impatience.
func _mark_taken(order: Dictionary) -> void:
	order.taken = true
	var c = order.customer
	if c != null and is_instance_valid(c):
		c.order_taken = true
		c.queue_redraw()


## A matching dish already waiting on the counter is handed over right away
## (one plate at a time for bigger orders).
func _hand_over_from_counter(order: Dictionary) -> bool:
	while order.dish in counter_dishes:
		counter_dishes.erase(order.dish)
		if int(order.get("left", 1)) > 1:
			order.left -= 1
			_deliver(order, "The counter", 1.0, -1.0, null, false)
			continue
		orders.erase(order)
		_deliver(order, "The counter")
		_refresh_tickets()
		return true
	_refresh_tickets()
	return false


## take_order(), step 1: reserves the customer who has waited longest and whose
## order nobody has taken. Empty when every order is taken. The staff member
## then walks over and calls finish_taking().
func reserve_order_to_take(staff: Node) -> Dictionary:
	for o in orders:
		if not o.taken and o.get("taker") == null:
			o.taker = staff
			return o
	return {}


## take_order(), step 2: the staff member reached the customer and heard the
## order. They are now the one making it (until they post it to the counter).
func finish_taking(order: Dictionary, staff: Node) -> int:
	order.erase("taker")
	_mark_taken(order)
	order.claimed_by = staff
	var id := Kitchen.id_of(order.dish)
	_hand_over_from_counter(order)
	return id


## The staff member stopped before reaching the customer.
func cancel_taking(order: Dictionary) -> void:
	order.erase("taker")


## take_order() with a test order (no customer): taken on the spot.
func take_order_now(staff: Node) -> int:
	var o := reserve_order_to_take(staff)
	if o.is_empty():
		return Kitchen.NOTHING
	return finish_taking(o, staff)


## Kept for old programs: next_order() now means take_order().
func next_order(staff: Node = null) -> int:
	return take_order_now(staff)


## has_order(): true while a customer is waiting for someone to take their order.
func has_order(_staff: Node = null) -> bool:
	for o in orders:
		if not o.taken and o.get("taker") == null:
			return true
	return false


## post_order(DISH): the waiter pins the order they took on the counter as a
## ticket at the back of the queue. Returns the ticket number, or 0 when this
## staff member hasn't taken an order for that dish.
func post_order(staff: Node, dish: String) -> int:
	for o in orders:
		if o.taken and not o.posted and o.claimed_by == staff and (dish == "" or o.dish == dish):
			o.posted = true
			o.claimed_by = null
			o.ticket = _next_ticket
			_next_ticket += 1
			_refresh_tickets()
			return o.ticket
	return 0


## check_counter(): the oldest ticket on the counter (first in, first out).
## The cook takes it off the counter and makes that dish.
func check_counter(staff: Node) -> int:
	var best: Dictionary = {}
	for o in orders:
		if o.posted and o.claimed_by == null and (best.is_empty() or o.ticket < best.ticket):
			best = o
	if best.is_empty():
		return Kitchen.NOTHING
	best.posted = false
	best.claimed_by = staff
	_last_ticket_qty = int(best.get("left", 1))
	_refresh_tickets()
	return Kitchen.id_of(best.dish)


## The dishes on the counter's tickets, oldest first (for orders(list)).
func counter_tickets() -> Array:
	var posted: Array = orders.filter(func(o): return o.posted and o.claimed_by == null)
	posted.sort_custom(func(a, b): return a.ticket < b.ticket)
	return posted.map(func(o): return o.dish)


func _refresh_tickets() -> void:
	if ticket_rail:
		ticket_rail.queue_redraw()


# --- Customers ------------------------------------------------------------------------

## Collects every chair (around bought tables) and counter stool as a seat.
func _build_seats() -> void:
	var taken := {}
	for s in seats:
		if s.customer != null and is_instance_valid(s.customer):
			taken[s.key] = s.customer
	seats = []
	var cafe_rect := Rect2()
	var cafe_room := restaurant.get_node_or_null("Rooms/Cafe") as Control
	if cafe_room:
		cafe_rect = Rect2(cafe_room.global_position, cafe_room.size)
	var i := 0
	for t in tables_root.get_children():
		if not t is Table or t.is_queued_for_deletion():
			continue
		var offsets: Array = t.chair_offsets()
		for c in mini(t.chairs, offsets.size()):
			var off: Vector2 = offsets[c]
			var facing := "right" if off.x < -1 else ("left" if off.x > 1 else ("down" if off.y < 0 else "up"))
			var pos: Vector2 = t.global_position + off
			_add_seat("t%d_%d" % [i, c], pos, facing, cafe_rect.has_point(pos), taken)
		i += 1
	var stools := restaurant.get_node_or_null("Stations/CounterStools")
	if stools:
		for st in stools.get_children():
			if st is Node2D:
				# Stools face the counter: up by default, or metadata/facing (Level 3's side counter).
				var facing := String(st.get_meta("facing", "up"))
				_add_seat("s_" + st.name, st.global_position, facing, cafe_rect.has_point(st.global_position), taken)


func _add_seat(key: String, pos: Vector2, facing: String, cafe: bool, taken: Dictionary) -> void:
	seats.append({"key": key, "pos": pos, "facing": facing, "cafe": cafe, "customer": taken.get(key, null)})


func _free_seats() -> Array:
	var out: Array = []
	for s in seats:
		if s.customer != null and is_instance_valid(s.customer):
			continue
		if s.cafe and GameState.cafe_step < 1:
			continue
		out.append(s)
	return out


## Where customers come in and leave: the entrance gap in the front wall.
func _entrance() -> Vector2:
	var floor_rect := restaurant.get_node_or_null("Floor/EntranceFloor") as ColorRect
	if floor_rect:
		return floor_rect.global_position + floor_rect.size / 2.0
	return restaurant.get_manager_spawn()


## Brings in one customer (random look) to a random free seat. Returns it, or null.
func spawn_customer(dish := "") -> Node:
	if restaurant == null:
		return null
	var free := _free_seats()
	free.shuffle()
	var door := _entrance()
	for seat in free:
		var res: Dictionary = nav.find_path(door, Rect2(seat.pos - Vector2(12, 12), Vector2(24, 24)), 20.0)
		if not res.ok:
			continue
		var c: Node2D = Node2D.new()
		c.set_script(CustomerScript)
		var look: String = _looks.pick_random() if not _looks.is_empty() else "guest"
		c.setup(look, res.points, seat, door)
		c.game = self
		c.patience = CUSTOMER_PATIENCE[clampi(GameState.restaurant_level, 1, 5) - 1]
		c.position = door
		if dish != "":
			c.set_meta("wants", dish)
		seat.customer = c
		c.left_restaurant.connect(_on_customer_left)
		customers_root.add_child(c)
		return c
	return null


## A quest that needs someone to serve (Chef Miso's "Cook and serve a dish")
## lets exactly one patient customer in, ordering that dish.
var _tut_customer_step := -1
func _tutorial_customer() -> void:
	var st: Dictionary = guide.current_step()
	var dish := String(st.get("customer", ""))
	if dish == "" or _tut_customer_step == guide._i:
		return
	var c := spawn_customer(dish)
	if c:
		c.patience = 1.0e9  # never leaves while the player is still learning
		_tut_customer_step = guide._i


## Called by a customer once seated: they order something on the menu.
func customer_seated(c: Node) -> void:
	var dish: String = c.get_meta("wants", "")
	if dish == "":
		var menu: Array = []
		for d in GameState.current_menu():
			if Kitchen.is_cafe(d) == bool(c.seat.cafe):
				menu.append(d)
		if menu.is_empty():
			menu = GameState.current_menu()
		# Level 1: everyone orders Today's Special (no take_order() yet).
		if GameState.special_active() and GameState.todays_special in menu:
			dish = GameState.todays_special
		else:
			dish = menu.pick_random()
	c.dish = dish
	# Level 2+: some customers want more than one plate (order_quantity()).
	var q := 1 if GameState.special_active() or c.has_meta("wants") else _roll_quantity()
	if c.has_meta("qty"):   # Admin: a customer with a chosen order size
		q = int(c.get_meta("qty"))
	c.qty = q
	c.plates_left = q
	c.patience *= 1.0 + 0.45 * (q - 1)   # a bigger order is worth waiting for
	c.queue_redraw()
	place_order(c, dish, q)


## A customer waited too long: their order is cancelled and they walk out.
func customer_gave_up(c: Node) -> void:
	for o in orders.duplicate():
		if o.customer == c:
			orders.erase(o)
	for s in seats:
		if s.customer == c:
			s.customer = null
	_refresh_tickets()
	GameState.customers_lost += 1
	hud.show_toast("%s waited too long for %s and left without eating." % [c.customer_name, Kitchen.title_of(c.dish)])


func _on_customer_left(c: Node) -> void:
	for s in seats:
		if s.customer == c:
			s.customer = null
	for o in orders.duplicate():
		if o.customer == c:
			orders.erase(o)
	_refresh_tickets()


func _clear_customers() -> void:
	if customers_root:
		for c in customers_root.get_children():
			c.queue_free()
	seats = []
	orders = []
	counter_dishes = []
	_next_ticket = 1
	_refresh_tickets()
	_spawn_timer = 3.0


# --- Camera ----------------------------------------------------------------------
# A following camera: it smoothly follows the manager and stops at the
# restaurant's edges. If the restaurant is smaller than the screen on one axis,
# it stays centred on that axis instead.

## Camera zoom. 1.5 keeps pixel art crisp (16 px art × 4 × 1.5 = 6 px per art pixel).
## Restaurant camera: 1 art pixel = 4 world units, so zoom 1.25 shows art at 5x.
## Steps: 1.0 (4x, whole street), 1.25 (5x, default), 1.5 (6x, close).
const FOLLOW_ZOOM := 1.25
const ZOOM_STEPS := [1.0, 1.25, 1.5]
signal zoom_changed(step: int)


func view_zoom() -> float:
	return ZOOM_STEPS[clampi(SettingsManager.zoom_step, 0, ZOOM_STEPS.size() - 1)]


## Changes the zoom step (mouse wheel or the - / + buttons), saved in settings.
func set_zoom_step(step: int) -> void:
	step = clampi(step, 0, ZOOM_STEPS.size() - 1)
	if step == SettingsManager.zoom_step and camera.zoom.x == view_zoom():
		return
	SettingsManager.zoom_step = step
	SettingsManager.save_settings()
	var z: float = view_zoom()
	create_tween().tween_property(camera, "zoom", Vector2(z, z), 0.2)
	zoom_changed.emit(step)
var _cam_outside := false
## How quickly the camera catches up with the manager (higher = snappier).
const FOLLOW_SPEED := 6.0
## Extra space (px) shown past the restaurant's walls.
const EDGE_MARGIN := 48.0

var _cam_bounds := Rect2()


func _setup_camera() -> void:
	_cam_bounds = restaurant.get_bounds().grow(EDGE_MARGIN)
	# Level 1 v2: the street picture around the room is the camera's limit.
	_cam_outside = false
	if restaurant.has_method("outside_rect"):
		var o: Rect2 = restaurant.outside_rect()
		if o.size != Vector2.ZERO:
			_cam_bounds = o
			_cam_outside = true
	_fence_room()
	_setup_street()
	camera.zoom = Vector2(view_zoom(), view_zoom())
	if in_market and market:
		# The square is as big as the screen at 4x: the camera follows the
		# manager at the same zoom steps as the restaurant.
		_cam_bounds = market.bounds()
		camera.zoom = Vector2(view_zoom(), view_zoom())
	camera.global_position = _camera_target()  # jump there on level load


## Levels with an outside picture: the Manager can walk out and explore the
## street. Invisible edges keep him on the picture: the fence and trees at the
## top, the road at the bottom, the locked patio, and the picture's sides.
## (Rects in art px of the 480 x 270 picture; 1 art px = 4 world units.)
## Each level with a street picture: its art, edges, start spot, delivery yard
## and the truck's route. Everything in art px of that picture (x4 = world),
## measured from the picture's top-left corner.
const STREETS := {
	1: {
		"tex": "res://assets/design/l1_v2/outside/L1_outside_%s_480x270.png",
		"solids": [
			Rect2(-16, -16, 512, 70),    # fence + trees along the top
			Rect2(166, 54, 148, 8),      # roof edge above the room
			Rect2(-16, 206, 512, 80),    # the road (stay on the sidewalk)
			Rect2(-16, 0, 16, 270),      # left edge
			Rect2(480, 0, 16, 270),      # right edge
		],
		"patio": Rect2(12, 72, 142, 107), "patio_until": 1,   # locked at Restaurant Lv 1
		"patio_sign": Rect2(37, 141, 94, 16),
		"start": Vector2(150, 600),      # world: beside the entrance
		"park": Vector2(368, 94),        # truck centre when parked
		"crates": Rect2(336, 118, 70, 28),
		"route": [Vector2(-40, 222), Vector2(447, 222), Vector2(447, 94)],
		"exit": Vector2(520, 222),
		"walk_y": 201.0, "lanes": [224.0, 254.0],
	},
	2: {
		"tex": "res://assets/design/l2/outside/L2_outside_%s_576x324.png",
		"solids": [
			Rect2(-16, -16, 486, 34),    # back-alley brick wall
			Rect2(136, 34, 208, 8),      # roof edge above the room
			Rect2(-16, 221, 610, 120),   # the main road (stay on the sidewalk)
			Rect2(-16, 0, 16, 340),      # left edge
			Rect2(470, -16, 122, 237),   # cross street + corner shop
			Rect2(349, 38, 101, 3),      # delivery bay: top edge
			Rect2(349, 41, 3, 35),       # left edge above the STAFF door
			Rect2(349, 100, 3, 28),      # left edge below it
			Rect2(349, 125, 101, 4),     # bottom edge
			Rect2(447, 41, 3, 11),       # right edge above the driveway
			Rect2(447, 93, 3, 35),       # right edge below it
		],
		"start": Vector2(280, 708),
		"park": Vector2(398, 74),
		"crates": Rect2(354, 100, 56, 24),
		"route": [Vector2(-40, 236), Vector2(493, 236), Vector2(493, 74)],
		"exit": Vector2(620, 236),
		"walk_y": 214.0, "lanes": [236.0, 256.0],
	},
	# Level 3: Sunny Bay beach shack. The room sits at art (352, 88), 16x16 tiles.
	3: {
		"tex": "res://assets/design/l3/outside/L3_outside_%s_960x540.png",
		"solids": [
			Rect2(-16, -16, 992, 46),     # coastal road (stay on the sand)
			Rect2(-16, 424, 992, 132),    # the sea
			Rect2(-16, 0, 16, 540),       # left edge
			Rect2(960, 0, 16, 540),       # right edge
			Rect2(8, 44, 194, 64),        # parking lot
			Rect2(10, 122, 204, 36),      # beach huts
			Rect2(758, 48, 76, 56),       # surf rental hut
			Rect2(838, 66, 50, 50),       # surfboards
			Rect2(684, 198, 42, 46),      # beach showers
			Rect2(862, 230, 40, 56),      # lifeguard tower
			Rect2(262, 190, 32, 42),      # ice-cream cart
		],
		"start": Vector2(420, 1068),     # world: on the boardwalk below the deck steps
		"park": Vector2(636, 128),       # on the service path beside the back door
		"route": [Vector2(-40, 24), Vector2(636, 24), Vector2(636, 70)],
		"exit": Vector2(1000, 24),
		"walk_y": 46.0, "lanes": [11.0, 25.0],
	},
	# Level 4: courtyard izakaya on Downtown Avenue. Room at art (200, 44), 22x18 tiles.
	4: {
		"tex": "res://assets/design/l4/outside/L4_outside_%s_768x432.png",
		"solids": [
			Rect2(-16, -16, 800, 54),     # buildings along the top
			Rect2(-16, 350, 800, 100),    # the avenue (stay on the sidewalk)
			Rect2(-16, 0, 16, 432),       # left edge
			Rect2(768, 0, 16, 432),       # right edge
			Rect2(24, 78, 34, 30), Rect2(112, 78, 36, 30),     # food carts
			Rect2(24, 178, 34, 32), Rect2(112, 178, 36, 32),
			Rect2(20, 298, 134, 28),      # menu billboard
			Rect2(698, 138, 64, 26),      # bins on the loading dock
		],
		"start": Vector2(640, 1190),     # world: on the sidewalk below the courtyard gate
		"park": Vector2(610, 80),        # loading dock beside the back door
		"route": [Vector2(-40, 364), Vector2(680, 364), Vector2(680, 80)],
		"exit": Vector2(820, 364),
		"walk_y": 346.0, "lanes": [364.0, 403.0],
	},
	# Level 5: harbour bistro on Pier 5. Room at art (144, 64), 49x14 tiles.
	5: {
		"tex": "res://assets/design/l5/outside/L5_outside_%s_1104x432.png",
		"solids": [
			Rect2(-16, -16, 1136, 62),    # the harbour (sea, mooring posts)
			Rect2(-16, 304, 1136, 140),   # the road (stay on the sidewalk)
			Rect2(-16, 0, 16, 432),       # left edge
			Rect2(1070, 40, 50, 264),     # water beside the pier end
			Rect2(0, 64, 8, 224), Rect2(136, 64, 8, 176),  # delivery yard walls
			Rect2(942, 106, 66, 48),      # fish market stall
			Rect2(1030, 44, 38, 62),      # lighthouse
		],
		"start": Vector2(1600, 930),     # world: on the sidewalk below the salle door
		"park": Vector2(70, 226),        # delivery yard beside the STAFF door
		"route": [Vector2(-40, 323), Vector2(40, 323), Vector2(40, 226)],
		"exit": Vector2(1180, 323),
		"walk_y": 300.0, "lanes": [323.0, 343.0],
	},
}


## This level's street settings ({} when it has none).
func _street() -> Dictionary:
	return STREETS.get(GameState.restaurant_level, {}) if _level_has_outside() else {}
var _room_fence: StaticBody2D
func _fence_room() -> void:
	if _room_fence:
		_room_fence.queue_free()
		_room_fence = null
	if not _cam_outside:
		return
	var origin: Vector2 = _cam_bounds.position
	_room_fence = StaticBody2D.new()
	_room_fence.name = "OutsideEdges"
	_room_fence.collision_layer = 1
	var st := _street()
	var rects: Array = st.get("solids", []).duplicate()
	if st.has("patio") and GameState.restaurant_level <= int(st.get("patio_until", 0)):
		rects.append(st.patio)
	for r: Rect2 in rects:
		var cs := CollisionShape2D.new()
		var rs := RectangleShape2D.new()
		rs.size = r.size * 4.0
		cs.shape = rs
		cs.position = origin + r.get_center() * 4.0
		_room_fence.add_child(cs)
	add_child(_room_fence)


func _level_has_outside() -> bool:
	return restaurant != null and restaurant.has_method("outside_rect") and restaurant.outside_rect().size != Vector2.ZERO


## Where the Manager starts: outside, beside the entrance, on levels with a street.
func _outside_start() -> Vector2:
	return _street().get("start", restaurant.get_manager_spawn())


## Level 1 v2 street: the locked-patio sign text, people and cars, and the
## evening picture once the Level 1 challenge is done.
func _setup_street() -> void:
	if not _cam_outside:
		return
	var o := restaurant.get_node("Art/Outside") as Sprite2D
	var art := restaurant.get_node("Art")
	# Levels 1-2: deliveries land in the yard, so hide the old in-kitchen delivery
	# zone (one place to pick up crates). Levels 3-5 keep their indoor delivery room.
	var recv := get_station("RECEIVING")
	if recv and _street().has("crates"):
		recv.visible = false
		recv.interactable = false
	# The room picture paints its own walls (windows, posters): hide the plain
	# wall placeholders on top of it (they still block, like real walls).
	var room := Rect2(restaurant.global_position, Vector2(restaurant.grid_size * 64))
	for w in restaurant.get_node("Walls").get_children():
		if w is Station and w.station_id == "" and w.auto_art == null and w.art == null \
				and room.encloses(Rect2(w.global_position - w.size / 2.0, w.size)):
			w.draw_greybox = false
			w.queue_redraw()
	var st := _street()
	if st.has("patio_sign") and not art.has_node("PatioSign"):
		var PATIO_SIGN: Rect2 = st.patio_sign
		var sign := VBoxContainer.new()
		sign.name = "PatioSign"
		sign.add_theme_constant_override("separation", -4)
		sign.position = o.position + (PATIO_SIGN.position + Vector2(17, 1)) * 4.0
		sign.size = (PATIO_SIGN.size - Vector2(19, 2)) * 4.0
		sign.alignment = BoxContainer.ALIGNMENT_CENTER
		sign.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var t := Label.new()
		t.text = "Patio seating"
		t.add_theme_font_override("font", Art.bold_font())
		t.add_theme_font_size_override("font_size", 22)
		t.add_theme_color_override("font_color", Color("3a2a1e"))
		t.add_theme_constant_override("outline_size", 0)
		sign.add_child(t)
		var u := Label.new()
		u.text = "Unlocks at Restaurant Lv 2"
		u.add_theme_font_size_override("font_size", 16)
		u.add_theme_color_override("font_color", Color("6b5442"))
		u.add_theme_constant_override("outline_size", 0)
		sign.add_child(u)
		art.add_child(sign)
	if art.has_node("PatioSign"):
		(art.get_node("PatioSign") as Control).visible = GameState.restaurant_level <= int(st.get("patio_until", 0))
	if not restaurant.has_node("StreetLife"):
		var life := Node2D.new()
		life.name = "StreetLife"
		life.set_script(preload("res://scenes/restaurant/street_life.gd"))
		life.area = _cam_bounds
		life.walk_y = float(st.get("walk_y", 201.0))
		life.lanes = st.get("lanes", [224.0, 254.0])
		restaurant.add_child(life)
	_update_evening()
	if not GameState.challenge_completed.is_connected(_on_street_challenge):
		GameState.challenge_completed.connect(_on_street_challenge)


func _on_street_challenge(_lv: int, _id: String) -> void:
	_update_evening()


## Admin: -1 = automatic, 0 = always day, 1 = always evening.
var evening_override := -1


## After every Level Challenge of the level is done, the street turns to evening.
func _update_evening() -> void:
	if not _cam_outside or restaurant == null or not restaurant.has_node("Art/Outside"):
		return
	var o := restaurant.get_node("Art/Outside") as Sprite2D
	var st := _street()
	if not st.has("tex"):
		return
	# Evening once this level's Level Challenge is done.
	var lv: int = GameState.restaurant_level
	var evening: bool = GameState.challenges_left(lv).is_empty()
	if evening_override >= 0:   # Admin: force day (0) or evening (1)
		evening = evening_override == 1
	var path: String = String(st.tex) % ("evening" if evening else "day")
	if o.texture == null or o.texture.resource_path != path:
		o.texture = load(path)
	# The evening art is quite dark: lift it a little so the street stays readable.
	o.self_modulate = Color(1.22, 1.18, 1.12) if evening else Color.WHITE


## Where the camera should be: on the manager, kept inside the restaurant.
func _camera_target() -> Vector2:
	var half := get_viewport_rect().size / camera.zoom / 2.0
	var p := manager.global_position
	# While the code editor is open (editing or running), keep that staff
	# member (and their printf thought bubble) in the free part of the screen
	# beside the editor, so the kitchen never hides under the drawer.
	# (Sideways only, and allowed past the restaurant's edge: small levels
	# can't otherwise scroll out from under the editor.)
	var follow_x := INF
	var ps = programming_panel
	if not in_market and ps and ps.visible and ps.staff:
		var r: Rect2 = ps.window_rect()
		var vs := get_viewport_rect().size
		var left := r.position.x
		var right := vs.x - r.end.x
		if maxf(left, right) > 220.0:
			var want_x: float = left * 0.5 if left >= right else r.end.x + right * 0.5
			follow_x = ps.staff.global_position.x - (want_x - vs.x * 0.5) / camera.zoom.x
	# Up / down too: in the big levels the staff member can be a whole room
	# away from the manager (still kept inside the restaurant's edges).
	if follow_x != INF:
		p.y = ps.staff.global_position.y
	var out := Vector2()
	for axis in 2:
		var lo: float = _cam_bounds.position[axis] + half[axis]
		var hi: float = _cam_bounds.end[axis] - half[axis]
		out[axis] = _cam_bounds.get_center()[axis] if lo > hi else clampf(p[axis], lo, hi)
	if follow_x != INF:
		out.x = follow_x
		if _cam_outside:  # never past the picture's edges
			var lo_x: float = _cam_bounds.position.x + half.x
			var hi_x: float = _cam_bounds.end.x - half.x
			out.x = _cam_bounds.get_center().x if lo_x > hi_x else clampf(follow_x, lo_x, hi_x)
	return out


## Station code names (FRIDGE, GRILL...) float over the kitchen while the
## code editor is open.
var _tags_on := false
var _tags_room: Node


func _update_station_tags() -> void:
	var want: bool = programming_panel.visible
	if want == _tags_on and _tags_room == restaurant:
		return
	_tags_on = want
	_tags_room = restaurant
	var st_root := restaurant.get_node_or_null("Stations")
	if st_root:
		_tag_stations(st_root, want)
		if want:
			_spread_tags.call_deferred(st_root)


## Neighbouring tags (RICE_COOKER next to FRIDGE) mustn't overlap: drop the
## later one just below the earlier.
func _spread_tags(st_root: Node) -> void:
	var tags: Array = []
	var stack: Array = [st_root]
	while not stack.is_empty():
		var n: Node = stack.pop_back()
		for c in n.get_children():
			stack.append(c)
			if c is Station and c._code_tag and c._code_tag.visible:
				tags.append(c._code_tag)
	tags.sort_custom(func(a, b): return a.global_position.x < b.global_position.x)
	for i in tags.size():
		for j in i:
			var ra := Rect2(tags[j].global_position, tags[j].size).grow(2.0)
			var rb := Rect2(tags[i].global_position, tags[i].size)
			if ra.intersects(rb):
				tags[i].position.y += ra.end.y - rb.position.y  # down onto the station, stays on screen


func _tag_stations(node: Node, on: bool) -> void:
	for c in node.get_children():
		if c is Station and c.station_id in Kitchen.STATIONS and c.visible:
			c.show_code_tag(on)
		_tag_stations(c, on)


func _process(delta: float) -> void:
	if restaurant == null:
		return
	var t := 1.0 - exp(-FOLLOW_SPEED * delta)
	camera.global_position = camera.global_position.lerp(_camera_target(), t)
	GameState.tick_market(delta)
	_check_teleport_pad()
	_check_miso_quest(delta)
	_update_station_tags()
	# The "Patio seating" sign sits where Chef Miso's box is: hide it during the tour.
	var psign := restaurant.get_node_or_null("Art/PatioSign") as Control
	if psign:
		var want_sign: bool = GameState.restaurant_level <= int(_street().get("patio_until", 0)) and not (guide and guide.is_running())
		if psign.visible != want_sign:
			psign.visible = want_sign
	# No staff upgrades mid-tutorial (the button returns after it).
	# Staff upgrades live in Stats now (soft UI): the editor header stays short.
	if programming_panel._upgrade:
		programming_panel._upgrade.visible = false
	# No customers walk in while Chef Miso's tour is on (the coding quests that
	# follow it don't hold them back); the first one comes soon after.
	if guide and guide.is_touring():
		_spawn_timer = maxf(_spawn_timer, 2.0)
		_tutorial_customer()
	elif customers_enabled:
		_spawn_timer -= delta
		if _spawn_timer <= 0.0:
			spawn_customer()
			_spawn_timer = customer_interval() * randf_range(0.8, 1.25)


# --- Panels ------------------------------------------------------------------------

## Show/hide every placeholder box (layout, tables). Used by the admin panel
## to preview art; collisions are unaffected.
var _placeholders_forced_off := false


func set_placeholders_visible(on: bool) -> void:
	_placeholders_forced_off = not on
	restaurant.show_greybox = on
	for t in tables_root.get_children():
		if t is Station:
			t.draw_greybox = on


func _on_manager_interacted(target: Node, result: String) -> void:
	if _market_interaction(target):
		return
	if _offer_upgrade(target):
		return
	hud.show_toast(result)


# --- In-world upgrades: walk to the spot, press E, confirm ------------------------
# Upgrade Board (chalkboard): restaurant level · "+ Table" spot: a table ·
# a table: a chair · Café door: open the Café · Café menu board: next recipes.

func _offer_upgrade(target: Node) -> bool:
	var gs = GameState
	if target is Table:
		var i: int = target.table_index
		if i < 0 or i >= gs.table_chairs.size() or gs.table_chairs[i] >= gs.chair_cap(i):
			return false
		_ask("Add a chair", "Give %s another chair so one more customer can sit there (%d / %d chairs)." % [
			target.display_name, gs.table_chairs[i], gs.chair_cap(i)],
			gs.level_data().chair_cost, func(): _bought(gs.buy_chair_at(i), "New chair added!"))
		return true
	if target.get_script() == TABLE_SPOT_SCRIPT:
		_ask("Buy a table", "Put a new table here. It comes with 1 chair (tables: %d / %d)." % [
			gs.tables_owned(), gs.table_limit()],
			gs.next_table_cost(), func(): _bought(gs.buy_table(), "New table bought!"))
		return true
	if not target is Station:
		return false
	if target.opens == "upgrades":
		if gs.restaurant_level >= gs.MAX_RESTAURANT_LEVEL:
			hud.show_toast("The Grand Restaurant is fully upgraded!")
			return true
		var d: RestaurantLevelData = gs.level_data()
		var next: RestaurantLevelData = gs.level_data(gs.restaurant_level + 1)
		var lines: Array = []
		for g in gs.goals_left():
			lines.append("☐ Goal: %s (%d / %d)" % [g.title, gs.goal_progress(g), g.n])
		for g in gs.challenges_left():
			lines.append("☐ Challenge: %s: %s" % [g.title, g.task])
		if not lines.is_empty():
			_ask("Upgrade the restaurant", "Finish this level's goals and challenges first (also listed at the top left):\n" + "\n".join(lines),
				d.upgrade_cost, Callable(), "Upgrade", true)
			return true
		_ask("Upgrade the restaurant", "Move up to Level %d: %s. It teaches %s and brings new dishes. Seating starts again at 1 table." % [
			next.level, next.display_name, next.c_focus],
			d.upgrade_cost, func(): _bought(gs.upgrade_restaurant(), ""), "Upgrade")
		return true
	if target.station_id == "CAFE_DOOR" and gs.cafe_step < 1:
		_ask("Open the Café", "Unlock the Café room: coffee drinks and pastries, starting with Macchiato. Café tables can be bought after.",
			gs.next_cafe_cost(), func(): _bought(gs.buy_cafe_step(), ""), "Unlock")
		return true
	if target.opens == "cafe_menu":
		if gs.cafe_step >= Kitchen.CAFE_STEPS:
			hud.show_toast("The Café menu is complete!")
			return true
		var names: Array = []
		for dd in Kitchen.cafe_step_dishes(gs.cafe_step + 1):
			names.append(Kitchen.title_of(dd))
		_ask("New Café recipes", "Add %s to the Café menu (recipe set %d of %d)." % [
			" + ".join(names), gs.cafe_step + 1, Kitchen.CAFE_STEPS],
			gs.next_cafe_cost(), func(): _bought(gs.buy_cafe_step(), ""))
		return true
	return false


func _ask(title: String, body: String, cost: int, on_yes: Callable, yes_text := "Buy", locked := false) -> void:
	_confirm_dialog().ask(title, body, cost, on_yes, yes_text, locked)


func _confirm_dialog() -> Control:
	if confirm_dialog == null:
		confirm_dialog = Control.new()
		confirm_dialog.set_script(CONFIRM_SCRIPT)
		ui.add_child(confirm_dialog)
		confirm_dialog.closed.connect(_on_panel_closed)
	manager.can_move = false
	hud.show_prompt_for(null)
	return confirm_dialog


# --- Staff upgrades (code editor's Upgrade button or the Stats window's Staff page) ---

## Asks to buy the next level for a staff member. Lv 9 -> 10 also picks a
## role (Chef / Barista / Cashier / Waiter).
func offer_staff_upgrade(staff_name: String) -> void:
	var gs = GameState
	var lv: int = gs.staff_level(staff_name)
	var spec: String = gs.staff_spec(staff_name)
	if lv >= Progression.MAX_STAFF_LEVEL:
		hud.show_toast("%s is already max level (Lv %d %s)." % [staff_name, lv, spec])
		return
	var block: String = gs.staff_upgrade_block(staff_name)
	if block != "":
		hud.show_toast(block)
		return
	var cost: int = 0 if gs.free_staff_upgrades > 0 else gs.staff_upgrade_cost(staff_name)
	var now := "Now (Lv %d): %s" % [lv, Progression.staff_perks_text(lv, spec)]
	if cost == 0:
		now = "FREE upgrade (Manager level reward, %d left).\n%s" % [gs.free_staff_upgrades, now]
	if lv + 1 >= Progression.MAX_STAFF_LEVEL:
		var lines: Array = []
		for sp in Progression.STAFF_SPECIALIZATIONS:
			lines.append("• %s: %s" % [sp, Progression.SPECIALIZATION_INFO[sp]])
		_confirm_dialog().ask_choice("Upgrade %s to Lv 10" % staff_name,
			"%s\nLv 10: %s\n\nPick a role (it can't be changed later):\n%s" % [
				now, Progression.staff_perks_text(lv + 1), "\n".join(lines)],
			cost, Progression.STAFF_SPECIALIZATIONS,
			func(sp: String): _staff_upgraded(gs.upgrade_staff(staff_name, sp), staff_name))
		return
	_ask("Upgrade %s" % staff_name, "%s\nLv %d: %s" % [now, lv + 1, Progression.staff_perks_text(lv + 1, spec)],
		cost, func(): _staff_upgraded(gs.upgrade_staff(staff_name), staff_name), "Upgrade")


func _staff_upgraded(ok: bool, staff_name: String) -> void:
	if not ok:
		return
	var lv: int = GameState.staff_level(staff_name)
	var spec: String = GameState.staff_spec(staff_name)
	hud.show_toast("%s is now Lv %d%s!" % [staff_name, lv, (" " + spec) if spec != "" else ""])


## Off in Admin Run and in the automated tests (they finish a level in one Run).
var one_challenge_per_run := true
## Admin panel: test the one-per-Run rule in an Admin Run too.
var admin_one_per_run := false


## Level challenges: called by a staff member after each printf and serve().
func check_challenges(staff: Node) -> void:
	var lv: int = GameState.restaurant_level
	# The Level Challenge (and Mastery) unlock after Chef Miso's quests.
	if not GameState.miso_done(lv):
		return
	# One challenge per Run, so each one is its own small win (and one big
	# program can't clear the whole level at once). Level Challenges first.
	var before := int(staff.run_trace.get("challenges_before", GameState.challenges_done.size()))
	var met: Array = []
	for id in LevelChallenges.met(lv, staff.run_trace):
		if not GameState.challenge_done(lv, id):
			met.append(["c", id])
	for id in LevelChallenges.met_mastery(lv, staff.run_trace):
		if not GameState.mastery_done(lv, id):
			met.append(["m", id])
	for pair in met:
		if one_challenge_per_run and (not GameState.admin_mode or admin_one_per_run) and GameState.challenges_done.size() > before:
			# Already earned one this Run: say what else this program met.
			if not staff.run_trace.get("told_one_per_run", false):
				staff.run_trace["told_one_per_run"] = true
				var other: Dictionary = LevelChallenges.find(lv, pair[1]) if pair[0] == "c" else LevelChallenges.find_mastery(lv, pair[1])
				staff._log("[color=#e8c46a]This program also does \"%s\": one challenge per Run, so press Run again to earn it.[/color]" % other.get("title", pair[1]))
			return
		if pair[0] == "c":
			if GameState.complete_challenge(lv, pair[1]):
				var g: Dictionary = LevelChallenges.find(lv, pair[1])
				hud.show_toast("Challenge done: %s!  +%d coins  +%d EXP%s" % [g.title, g.coins, g.exp, _all_done_text(lv)])
		elif GameState.complete_mastery(lv, pair[1]):
			var m: Dictionary = LevelChallenges.find_mastery(lv, pair[1])
			hud.show_toast("★ Mastery: %s!  +%d coins  +%d EXP" % [m.title, m.coins, m.exp])


## After a Run that served food but finished no new challenge: what's still
## to do, so a beginner knows why nothing happened ("" when nothing to say).
func challenge_tip(staff: Node) -> String:
	var lv: int = GameState.restaurant_level
	if not GameState.miso_done(lv) or int(staff.run_trace.get("served", 0)) < 1:
		return ""
	if GameState.challenges_done.size() > int(staff.run_trace.get("challenges_before", 0)):
		return ""
	for g in LevelChallenges.for_level(lv):
		if not ("%d:%s" % [lv, g.id]) in GameState.challenges_done:
			return "Level Challenge still to do: %s. %s (Quest Log: G)" % [g.title, g.task]
	return ""


## Level goal reached (a sale counted toward it): toast with the reward.
func _on_goal_reached(level: int, id: String) -> void:
	var g: Dictionary = LevelGoals.find(level, id)
	hud.show_toast("Goal reached: %s!  +%d coins  +%d EXP%s" % [g.title, g.coins, g.exp, _all_done_text(level)])


func _all_done_text(lv: int) -> String:
	if not GameState.goals_left(lv).is_empty() or not GameState.challenges_left(lv).is_empty():
		return ""
	return "  ·  Level %d complete%s" % [lv, ": upgrade at %s!" % upgrade_spot_name() if lv < GameState.MAX_RESTAURANT_LEVEL else "!"]


## What the Upgrade Board looks like at this level (the Small Diner's is a jukebox).
func upgrade_spot_name() -> String:
	match GameState.restaurant_level:
		2: return "the jukebox"
		3: return "the menu board"
		4: return "the stone lantern"
	return "the chalkboard"


func _bought(ok: bool, message: String) -> void:
	if ok and message != "":
		hud.show_toast(message)


func _open_programming_panel(staff: Staff) -> void:
	hud.show_prompt_for(null)
	programming_panel.open(staff)
	programming_panel.move_to_front()


func _open_upgrade_panel() -> void:
	manager.can_move = false
	hud.show_prompt_for(null)
	upgrade_panel.open()


## Admin: ready-to-copy programs (scenes/ui/admin_panel/code_sets_window.gd).
func _open_code_sets() -> void:
	if code_sets_window == null:
		code_sets_window = CODE_SETS_SCENE.instantiate()
		code_sets_window.game = self
		ui.add_child(code_sets_window)
		code_sets_window.closed.connect(_on_panel_closed)
	code_sets_window.open()


func _open_admin_panel() -> void:
	manager.can_move = false
	hud.show_prompt_for(null)
	admin_panel.open()


## Stats, Recipe Book and Library windows, their keys and HUD buttons.
func _add_windows() -> void:
	for action in EXTRA_KEYS:
		if not InputMap.has_action(action):
			InputMap.add_action(action)
			var ev := InputEventKey.new()
			ev.physical_keycode = EXTRA_KEYS[action]
			InputMap.action_add_event(action, ev)
	stats_panel = STATS_SCENE.instantiate()
	recipe_book = RECIPE_SCENE.instantiate()
	library_panel = LIBRARY_SCENE.instantiate()
	tutorial_window = TUTORIAL_SCENE.instantiate()
	for w in [stats_panel, recipe_book, library_panel, tutorial_window]:
		ui.add_child(w)
		w.closed.connect(_on_panel_closed)
	_setup_book()
	hud.window_requested.connect(_open_window)
	hud.bug_quest_requested.connect(start_bug_quest)
	hud.replay_requested.connect(start_replay_quest)
	tutorial_window.practice_requested.connect(enter_practice)
	stats_panel.staff_upgrade_requested.connect(offer_staff_upgrade)
	programming_panel.upgrade_requested.connect(offer_staff_upgrade)


## Lessons, Recipe Book, Library and Stats float: several can be open while the
## manager keeps walking. The key (or HUD button) opens a window, or closes it
## when it's already open.
func _open_window(which: String) -> void:
	if _modal_open():
		return
	if which == "pause":
		ui.add_child(PAUSE_SCENE.instantiate())
		return
	if which == "market":
		if in_market:
			return_from_market()
		else:
			go_to_market()
		return
	if which == "book":
		# The rail's Book button: close the Book if it's open, else open the last page.
		for k in BOOK_PAGES:
			var open_page: Control = _book_window(k)
			if open_page.visible:
				open_page.close()
				return
		which = _book_page
	var w: Control = {"stats": stats_panel, "recipe_book": recipe_book, "library": library_panel, "tutorial": tutorial_window}.get(which)
	if w == null:
		return
	if w.visible:
		w.close()
		return
	if which in BOOK_PAGES:
		_open_book_page(which)
		return
	w.open()


# --- The Book: C Lessons, Recipes and My Library as pages of one window ------------

const BOOK_PAGES := ["tutorial", "recipe_book", "library"]
const BOOK_TITLES := {"tutorial": "C Lessons", "recipe_book": "Recipes", "library": "My Library"}
var _book_page := "tutorial"


func _book_window(key: String) -> Control:
	return {"tutorial": tutorial_window, "recipe_book": recipe_book, "library": library_panel}[key]


## Tabs on each page, and only one page open at a time (whichever way it was
## opened: rail, T / R / L, a link in the editor or a lesson notice).
func _setup_book() -> void:
	var pages := []
	for k in BOOK_PAGES:
		pages.append([k, BOOK_TITLES[k]])
	for k in BOOK_PAGES:
		var w := _book_window(k)
		w.add_book_tabs(pages, k, _open_book_page)
		w.visibility_changed.connect(func():
			if not w.visible:
				return
			_book_page = k
			for k2 in BOOK_PAGES:
				var other := _book_window(k2)
				if k2 != k and other.visible:
					other.hide()  # not close(): the Book stays open
					other._on_close())


## Opens a Book page. If another page is open, the new one takes its place
## (same spot and size), like turning to another tab of the same book.
func _open_book_page(key: String) -> void:
	var w := _book_window(key)
	for k in BOOK_PAGES:
		var other := _book_window(k)
		if k != key and other.visible:
			w.open_at(other)
			return
	if not w.visible:
		w.open()


func _on_panel_closed() -> void:
	manager.can_move = not _modal_open()
	# Closing the editor in the middle of a Fix-the-Bug quest pauses it: the
	# staff member gets their own program back (the quest stays in the Quest Log).
	if not _bug.is_empty():
		_end_bug_quest(("Replay stopped" if _bug.has("replay") else "Bug quest paused") + ": %s's own program is back. Try it again any time from the Quest Log." % _bug.staff.staff_name)


# --- Fix-the-Bug quests (Quest Log, optional) -----------------------------------------

const BugQuests := preload("res://data/help/bug_quests.gd")
## The bug quest being tried: {"id", "level", "staff", "backup" (their own program)}.
var _bug := {}


## Quest Log > Fix it: open the editor for a staff member with the buggy program.
func start_bug_quest(id: String) -> void:
	if GameState.practice_mode:
		hud.show_toast("Leave the Practice kitchen first.")
		return
	var q: Dictionary = BugQuests.find(id)
	if q.is_empty() or _staff_list().is_empty():
		return
	if guide and guide.is_running():
		hud.show_toast("Finish Chef Miso's tutorial first.")
		return
	var pp = programming_panel
	var staff: Staff = pp.staff if pp.visible and pp.staff else _staff_list()[0]
	if not _bug.is_empty():
		_end_bug_quest("")
	var own: String = pp.code_edit.text if pp.visible and pp.staff == staff else staff.program_source
	if staff.is_running():
		staff.stop_program()
	_bug = {"id": id, "level": BugQuests.level_of(id), "staff": staff, "backup": own}
	if id == "b5_wash":
		GameState.dirty_plates = maxi(GameState.dirty_plates, 3)  # something to wash
		GameState.plates_changed.emit()
	if not pp.visible or pp.staff != staff:
		_open_programming_panel(staff)
	pp.code_edit.text = q.broken
	staff.program_source = q.broken
	var plain := func(t: String) -> String: return t.replace("[b]", "").replace("[/b]", "")
	hud.notify("Fix the Bug: %s" % q.title, "%s\n%s Then press Run." % [plain.call(q.story), plain.call(q.task)],
			load("res://assets/ui/windows/tutorial/mentor.png"), Color(0.85, 0.35, 0.3), 12.0)


## Ends the bug quest and gives the staff member their own program back.
func _end_bug_quest(toast: String) -> void:
	if _bug.is_empty():
		return
	var staff: Staff = _bug.staff
	var own: String = _bug.backup
	_bug = {}
	if is_instance_valid(staff):
		staff.program_source = own
		if programming_panel.visible and programming_panel.staff == staff:
			programming_panel.code_edit.text = own
	if toast != "":
		hud.show_toast(toast)


## Slow motion while Chef Miso teaches Level 1: each line waits a moment, so the
## highlighted line and what the staff member does can be followed.
func tutorial_line_delay() -> float:
	if guide and guide.is_running() and GameState.restaurant_level <= 3 and not GameState.short_tour:
		return 0.45
	return 0.0


## Quest Log > Replay: try a finished Chef Miso quest again (practice, no
## reward). Uses the same "borrow the staff member's program" flow as the
## Fix-the-Bug quests: their own program comes back afterwards.
func start_replay_quest(k: int) -> void:
	var lv: int = GameState.restaurant_level
	var quests: Array = MisoQuests.for_level(lv)
	if k < 0 or k >= quests.size() or _staff_list().is_empty():
		return
	if guide and guide.is_running():
		hud.show_toast("Finish Chef Miso's tutorial first.")
		return
	var q: Dictionary = quests[k]
	var pp = programming_panel
	var staff: Staff = pp.staff if pp.visible and pp.staff else _staff_list()[0]
	if not _bug.is_empty():
		_end_bug_quest("")
	var own: String = pp.code_edit.text if pp.visible and pp.staff == staff else staff.program_source
	if staff.is_running():
		staff.stop_program()
	_bug = {"id": "replay:%d" % k, "level": lv, "staff": staff, "backup": own, "replay": k}
	if not pp.visible or pp.staff != staff:
		_open_programming_panel(staff)
	var start: String = String(q.get("starter", "int main() {\n    \n    return 0;\n}\n"))
	pp.code_edit.text = start
	staff.program_source = start
	var plain := func(t: String) -> String:
		var r := RegEx.new()
		r.compile("\\[/?[a-z_]+[^\\]]*\\]")
		return r.sub(t, "", true)
	hud.notify("Replay: %s" % q.topic, "%s\n%s" % [plain.call(String(q.say).replace("{who}", staff.staff_name)), plain.call(String(q.do).replace("{who}", staff.staff_name))],
			load("res://assets/ui/windows/tutorial/mentor.png"), Color(0.95, 0.7, 0.25), 12.0)


func _check_bug_run(staff: Node) -> void:
	if _bug.is_empty() or staff != _bug.staff or _bug.get("done", false):
		return
	if _bug.has("replay"):
		var rq: Dictionary = MisoQuests.for_level(int(_bug.level))[int(_bug.replay)]
		if not bool(staff.run_trace.get("error", false)) and MisoQuests.met(rq.check, _trace_of(staff)):
			hud.notify("Replay done! ✔", "%s   (practice: no coins, nothing changes)" % rq.topic,
					load("res://assets/ui/windows/tutorial/mentor.png"), Color(0.35, 0.65, 0.35), 6.0)
			var who2: String = staff.staff_name
			var rid: String = _bug.id
			_bug["done"] = true
			get_tree().create_timer(2.5).timeout.connect(func():
				if _bug.get("id", "") == rid and _bug.get("done", false):
					_end_bug_quest("%s's own program is back." % who2))
		elif not bool(staff.run_trace.get("error", false)):
			hud.notify("Not quite yet", MisoQuests.why_not(rq.check, _trace_of(staff)), null, Color(0.55, 0.65, 0.9), 8.0)
		return
	var q: Dictionary = BugQuests.find(_bug.id)
	if BugQuests.met(q.check, staff.run_trace):
		var first: bool = GameState.complete_bug(int(_bug.level), String(_bug.id))
		hud.clear_notices("Not fixed yet")
		hud.notify("Bug fixed! ✔", "%s%s" % [q.title, ("   +%d coins · +%d EXP" % [q.coins, q.exp]) if first else "   (already done before)"],
				load("res://assets/ui/windows/tutorial/mentor.png"), Color(0.35, 0.65, 0.35), 6.0)
		Sfx.play("serve", -2.0)
		var who: String = staff.staff_name
		var done_id: String = _bug.id
		_bug["done"] = true
		get_tree().create_timer(2.5).timeout.connect(func():
			if _bug.get("id", "") == done_id and _bug.get("done", false):
				_end_bug_quest("%s's own program is back." % who))
	else:
		hud.notify("Not fixed yet", String(q.hint), null, Color(0.85, 0.55, 0.3), 8.0)


## Pop-ups that need an answer first (they stop the manager and the hotkeys).
func _modal_open() -> bool:
	for w in [upgrade_panel, admin_panel, confirm_dialog, shop_window, fridge_window]:
		if w and w.visible:
			return true
	return false


func _any_panel_open() -> bool:
	if _modal_open():
		return true
	for w in [programming_panel, stats_panel, recipe_book, library_panel, tutorial_window, code_sets_window]:
		if w and w.visible:
			return true
	return false


func _unhandled_input(event: InputEvent) -> void:
	# Mouse wheel over the restaurant (not over a window or the code editor):
	# zoom step in / out.
	if event is InputEventMouseButton and event.pressed and not event.ctrl_pressed \
			and event.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN] \
			and get_viewport().gui_get_hovered_control() == null:
		get_viewport().set_input_as_handled()
		set_zoom_step(SettingsManager.zoom_step + (1 if event.button_index == MOUSE_BUTTON_WHEEL_UP else -1))
		return
	# + / - keys zoom too (the on-screen zoom box is gone).
	if event is InputEventKey and event.pressed and not event.echo and not event.ctrl_pressed \
			and event.keycode in [KEY_EQUAL, KEY_KP_ADD, KEY_MINUS, KEY_KP_SUBTRACT] and not _modal_open():
		get_viewport().set_input_as_handled()
		set_zoom_step(SettingsManager.zoom_step + (1 if event.keycode in [KEY_EQUAL, KEY_KP_ADD] else -1))
		return
	# Clicking the restaurant takes the keyboard back from a code editor.
	if event is InputEventMouseButton and event.pressed:
		get_viewport().gui_release_focus()
	if _modal_open():
		return
	if event.is_action_pressed("pause"):
		get_viewport().set_input_as_handled()
		ui.add_child(PAUSE_SCENE.instantiate())
	elif event.is_action_pressed("recipe_book") or event.is_action_pressed("library") or event.is_action_pressed("stats") or event.is_action_pressed("tutorial") or event.is_action_pressed("market"):
		get_viewport().set_input_as_handled()
		for action in EXTRA_KEYS:
			if event.is_action_pressed(action):
				_open_window(action)
	elif GameState.admin_mode and event.is_action_pressed("admin_panel"):
		get_viewport().set_input_as_handled()
		_open_admin_panel()


# --- Market, deliveries and inventory ---------------------------------------------

func _setup_market() -> void:
	market = Node2D.new()
	market.name = "Market"
	market.set_script(MARKET_SCRIPT)
	market.position = MARKET_ORIGIN
	add_child(market)
	crates_root = Node2D.new()
	crates_root.name = "Crates"
	crates_root.y_sort_enabled = true
	add_child(crates_root)
	shop_window = Control.new()
	shop_window.set_script(SHOP_SCRIPT)
	ui.add_child(shop_window)
	shop_window.closed.connect(_on_panel_closed)
	fridge_window = Control.new()
	fridge_window.set_script(FRIDGE_SCRIPT)
	ui.add_child(fridge_window)
	fridge_window.closed.connect(_on_panel_closed)
	fridge_window.market_requested.connect(go_to_market)
	GameState.delivery_arrived.connect(_on_delivery_arrived)
	GameState.deliveries_changed.connect(_on_deliveries_changed)
	GameState.cafe_changed.connect(func(_s): market.refresh())


## Back door / M: the manager goes to the Market. The restaurant keeps running.
func go_to_market() -> void:
	if in_market or market == null:
		return
	in_market = true
	_pad_armed = false
	manager.clear_interactions()
	manager.global_position = market.arrival_point()
	_setup_camera()
	camera.global_position = _camera_target()
	hud.set_in_market(true)
	hud.show_toast("Night Market: walk to a stall and press E. Step on the pad to go back.")


## Teleport pad / M: back to the restaurant, in front of the back door.
func return_from_market() -> void:
	if not in_market:
		return
	in_market = false
	manager.clear_interactions()
	manager.global_position = back_door_spot()
	_setup_camera()
	camera.global_position = _camera_target()
	hud.set_in_market(false)


## A free spot just inside the back door (where the manager comes back).
func back_door_spot() -> Vector2:
	var door := get_station("BACK_DOOR")
	if door == null:
		return restaurant.get_manager_spawn()
	return nav.cell_center(nav._nearest_free(nav._to_cell(door.global_position)))


func _check_teleport_pad() -> void:
	if not in_market or market == null or _modal_open():
		return
	var d := manager.global_position.distance_to(market.pad_point())
	if d > 110.0:
		_pad_armed = true
	elif _pad_armed and d < 36.0:
		return_from_market()


## Market stalls, the price board, the pad, the back door, crates and the fridge.
func _market_interaction(target: Node) -> bool:
	if target.get_script() == CRATE_SCRIPT:
		var c: Dictionary = GameState.claim_crate(target.crate_index)
		if not c.is_empty():
			hud.show_toast("+%d %s in the kitchen (now %d)." % [c.n, Market.title(c.ing), GameState.stock_of(c.ing)])
			for k in _out_of_stock_said.keys():
				if str(k).ends_with("|" + c.ing):
					_out_of_stock_said.erase(k)
		return true
	if not target is Station:
		return false
	if target.station_id == "BACK_DOOR":
		go_to_market()
		return true
	if target.station_id == "FRIDGE":
		manager.can_move = false
		hud.show_prompt_for(null)
		fridge_window.open()
		return true
	if target.opens.begins_with("shop:"):
		manager.can_move = false
		hud.show_prompt_for(null)
		shop_window.open(target.opens.trim_prefix("shop:"))
		return true
	if target.opens == "price_board":
		_ask("Price Board", price_board_text(), 0, Callable(), "OK")
		return true
	if target.opens == "return":
		return_from_market()
		return true
	return false


## "Rice 10 · Egg 4 ..." for every unlocked ingredient.
func inventory_text() -> String:
	var parts: Array = []
	for ing in Kitchen.INGREDIENTS:
		if Kitchen.available(ing, GameState.restaurant_level, GameState.cafe_step) == "":
			parts.append("%s %d" % [Market.title(ing), GameState.stock_of(ing)])
	var t := "Ingredients in the kitchen:\n" + "  ·  ".join(parts)
	if not GameState.crates.is_empty():
		t += "\n\n%d crate(s) waiting in the delivery area: press E on them to bring them in." % GameState.crates.size()
	t += "\n\nBuy more at the Market (back door or M)."
	return t


func price_board_text() -> String:
	var lines: Array = []
	for key in Market.STALLS:
		var st: Dictionary = Market.STALLS[key]
		if st.get("cafe", false) and GameState.cafe_step < 1:
			lines.append("%s: opens with the Café" % st.title)
			continue
		var parts: Array = []
		for ing in st.items:
			if Kitchen.available(ing, GameState.restaurant_level, GameState.cafe_step) != "":
				continue
			var n := int(GameState.market_stock.get(ing, 0))
			parts.append("%s %d (%s)" % [Market.title(ing), Market.price(ing), "sold out" if n <= 0 else "%d left" % n])
		lines.append("%s: %s" % [st.title, ", ".join(parts) if not parts.is_empty() else "nothing for your level yet"])
	return "Prices in coins, and what each stall has tonight:\n" + "\n".join(lines) + \
		"\n\nStock changes every %d minutes (next in %s). Deliveries take %d s + %d s per item (max %d s); one crate holds %d." % [
		int(Market.RESTOCK_SECONDS / 60), Market.clock(GameState.market_restock_left), int(Market.DELIVERY_BASE),
		int(Market.DELIVERY_PER_ITEM), int(Market.DELIVERY_MAX), Market.CRATE_SIZE]


## Crates in the delivery area (from GameState.crates).
func _spawn_crates() -> void:
	if crates_root == null:
		return
	for c in crates_root.get_children():
		c.queue_free()
	var area := get_station("RECEIVING")
	if area == null:
		return
	var cap := maxi(GameState.crate_capacity(), GameState.crates.size())
	var r := Rect2(area.global_position - area.size / 2.0, area.size)
	# Levels 1-2: crates are dropped in the yard outside the STAFF door.
	if _level_has_outside() and _street().has("crates"):
		r = _yard_crate_rect()
	var cols := clampi(ceili(sqrt(cap * r.size.x / maxf(r.size.y, 1.0))), 1, cap)
	var rows := ceili(cap / float(cols))
	var step := Vector2(r.size.x / cols, r.size.y / rows)
	for i in GameState.crates.size():
		var cr := STATION_SCENE.instantiate()
		cr.set_script(CRATE_SCRIPT)
		cr.setup(i, GameState.crates[i])
		# Each crate keeps its own spot (claiming one doesn't move the others).
		var sl := int(GameState.crates[i].get("slot", i)) % maxi(1, cols * rows)
		cr.position = r.position + Vector2((sl % cols + 0.5) * step.x, (sl / cols + 0.5) * step.y + 8)
		crates_root.add_child(cr)
		# Crates from a truck that is still driving in stay hidden until it unloads.
		if _hide_crates_from >= 0 and i >= _hide_crates_from:
			cr.visible = false
			cr.interactable = false
	manager.clear_interactions()


func _on_deliveries_changed() -> void:
	_spawn_crates()
	hud.refresh_deliveries()


func _on_delivery_arrived(cart: Dictionary) -> void:
	var n := Market.crates_for(cart)
	hud.show_delivery_arrived(n)
	if _hide_crates_from < 0:
		_hide_crates_from = GameState.crates.size() - n
	_drive_truck()


## Index of the first crate still on the truck (-1 = none).
var _hide_crates_from := -1
var _truck: Sprite2D

## The delivery truck drives in through the back door to the delivery area,
## opens up, the crates pop out, and it drives away.
func _drive_truck() -> void:
	Sfx.play("truck", -4.0)
	if _level_has_outside():
		_drive_truck_street()
		return
	var area := get_station("RECEIVING")
	var door := get_station("BACK_DOOR")
	var sheet := PixelArt.find(["res://assets/delivery/delivery_truck_drive_sheet.png"])
	if area == null or sheet == null or _truck != null:
		if _truck == null:
			_unload_crates()
		return
	var from: Vector2 = door.global_position if door else area.global_position + Vector2(-260, 0)
	var to: Vector2 = area.global_position
	if from.distance_to(to) < 40.0:
		from = to + Vector2(-260, 0)
	_truck = Sprite2D.new()
	_truck.texture = sheet
	_truck.hframes = 2
	_truck.scale = Vector2(2, 2)
	_truck.z_index = 4
	_truck.flip_h = to.x < from.x
	_truck.global_position = from
	_truck.modulate.a = 0.0
	add_child(_truck)
	var anim := create_tween().set_loops(10)
	anim.tween_callback(func():
		if is_instance_valid(_truck) and _truck.hframes == 2:
			_truck.frame = 1 - _truck.frame).set_delay(0.12)
	var tw := create_tween()
	tw.tween_property(_truck, "modulate:a", 1.0, 0.25)
	tw.parallel().tween_property(_truck, "global_position", to, 1.2).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	tw.tween_callback(func():
		anim.kill()
		_truck.hframes = 1
		_truck.frame = 0
		_truck.texture = PixelArt.find(["res://assets/delivery/delivery_truck_open.png"]) if PixelArt.find(["res://assets/delivery/delivery_truck_open.png"]) else sheet
		_unload_crates())
	tw.tween_interval(1.1)
	tw.tween_callback(func():
		_truck.texture = sheet
		_truck.hframes = 2
		_truck.flip_h = not _truck.flip_h)
	tw.tween_property(_truck, "global_position", from, 1.0).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	tw.parallel().tween_property(_truck, "modulate:a", 0.0, 1.0)
	tw.tween_callback(func():
		_truck.queue_free()
		_truck = null)


func _art_to_world(p: Vector2) -> Vector2:
	return _cam_bounds.position + p * 4.0


func _yard_crate_rect() -> Rect2:
	var r: Rect2 = _street().get("crates", Rect2())
	return Rect2(_art_to_world(r.position), r.size * 4.0)


## Street delivery: the truck drives along the road, turns up the driveway into
## the yard, parks, opens, drops the crates, and drives away the same way.
func _drive_truck_street() -> void:
	var sheet := PixelArt.find(["res://assets/delivery/delivery_truck_drive_sheet.png"])
	if sheet == null or _truck != null:
		if _truck == null:
			_unload_crates()
		return
	# Drive the route (road -> driveway), turn, park; then back out the same way.
	var st := _street()
	var route: Array = st.get("route", [])
	if route.is_empty():
		_unload_crates()
		return
	var pts: Array = route.map(func(p): return _art_to_world(p))
	var park := _art_to_world(st.park)
	_truck = Sprite2D.new()
	_truck.texture = sheet
	_truck.hframes = 2
	_truck.scale = Vector2(4, 4)
	_truck.z_index = 4
	_truck.flip_h = false
	_truck.global_position = pts[0]
	add_child(_truck)
	var anim := create_tween().set_loops(80)
	anim.tween_callback(func():
		if is_instance_valid(_truck) and _truck.hframes == 2:
			_truck.frame = 1 - _truck.frame).set_delay(0.12)
	var tw := create_tween()
	var at: Vector2 = pts[0]
	for i in range(1, pts.size()):
		tw.tween_property(_truck, "global_position", pts[i], _leg_time(at, pts[i])).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		at = pts[i]
	var to_left: bool = park.x < at.x
	tw.tween_callback(func(): _truck.flip_h = to_left)
	tw.tween_property(_truck, "global_position", park, _leg_time(at, park)).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	tw.tween_callback(func():
		_truck.hframes = 1
		_truck.frame = 0
		var open_tex := PixelArt.find(["res://assets/delivery/delivery_truck_open.png"])
		_truck.texture = open_tex if open_tex else sheet
		_unload_crates())
	tw.tween_interval(1.6)
	tw.tween_callback(func():
		_truck.texture = sheet
		_truck.hframes = 2
		_truck.flip_h = not to_left)
	var back: Array = pts.slice(1)
	back.reverse()
	at = park
	for p in back:
		tw.tween_property(_truck, "global_position", p, _leg_time(at, p)).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		at = p
	var out := _art_to_world(st.exit)
	tw.tween_callback(func(): _truck.flip_h = out.x < at.x)
	tw.tween_property(_truck, "global_position", out, _leg_time(at, out)).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	tw.tween_callback(func():
		anim.kill()
		_truck.queue_free()
		_truck = null)


func _leg_time(a: Vector2, b: Vector2) -> float:
	return clampf(a.distance_to(b) / 750.0, 0.6, 2.6)


## Shows the crates that were on the truck with a little drop-in bounce.
func _unload_crates() -> void:
	var first := _hide_crates_from
	_hide_crates_from = -1
	if first < 0:
		return
	for c in crates_root.get_children():
		if c.is_queued_for_deletion() or c.visible:
			continue
		c.visible = true
		c.interactable = true
		var target: Vector2 = c.position
		c.position = target + Vector2(0, -40)
		c.modulate.a = 0.0
		var tw := c.create_tween()
		tw.tween_interval(0.12 * (c.crate_index - first))
		tw.tween_property(c, "modulate:a", 1.0, 0.1)
		tw.parallel().tween_property(c, "position", target, 0.35).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
	manager.clear_interactions()


## A staff member ran out of an ingredient (one toast per ingredient until restocked).
## A notification card pops up (once per staff member and ingredient until the
## ingredient is restocked or 20 seconds pass).
func note_out_of_stock(ing: String, who := "") -> void:
	var key := "%s|%s" % [who, ing]
	var now := Time.get_ticks_msec()
	if _out_of_stock_said.has(key) and now - int(_out_of_stock_said[key]) < 20000:
		return
	_out_of_stock_said[key] = now
	var title := "%s is out of %s!" % [who, Market.title(ing)] if who != "" else "Out of %s!" % Market.title(ing)
	# Fair to beginners: everyone waiting gets extra patience while you restock.
	var waiting := 0
	for c in customers_root.get_children():
		if c.get("state") == 1:  # WAITING
			c.patience += OUT_OF_STOCK_GRACE
			waiting += 1
	hud.notify(title, "Buy more at the Market (back door or M), then claim the crates in the delivery area.%s" % (
		"\nYour %d waiting customer%s will wait %d s longer." % [waiting, "" if waiting == 1 else "s", int(OUT_OF_STOCK_GRACE)] if waiting > 0 else ""),
		PixelArt.food_icon(ing, false, false), Color(0.85, 0.3, 0.2))


## MARKET sign above the back door, and a glow when the manager is next to it.
func _decorate_back_door() -> void:
	for n in _door_extras:
		if is_instance_valid(n):
			n.queue_free()
	_door_extras.clear()
	var door := get_station("BACK_DOOR")
	if door == null:
		return
	var sign_tex := PixelArt.find(["res://assets/market/market_sign.png"])
	if sign_tex:
		var sg := Sprite2D.new()
		sg.texture = sign_tex
		sg.scale = Vector2(3, 3)
		sg.z_index = 2
		sg.position = door.global_position + Vector2(0, -door.size.y / 2.0 - 30)
		add_child(sg)
		_door_extras.append(sg)
	var glow_tex := PixelArt.find(["res://assets/market/back_door_glow.png"])
	if glow_tex:
		var gl := Sprite2D.new()
		gl.name = "BackDoorGlow"
		gl.texture = glow_tex
		gl.scale = Vector2(door.size.x / glow_tex.get_width() * 1.1, door.size.y / glow_tex.get_height() * 1.6)
		gl.position = door.global_position
		gl.z_index = 1
		gl.visible = false
		add_child(gl)
		_door_extras.append(gl)
		if not manager.focus_changed.is_connected(_on_focus_for_glow):
			manager.focus_changed.connect(_on_focus_for_glow)


func _on_focus_for_glow(target: Node) -> void:
	for n in _door_extras:
		if is_instance_valid(n) and n.name == "BackDoorGlow":
			n.visible = target is Station and target.station_id == "BACK_DOOR"


# --- Chef Miso quests (Quest Log): checked while staff programs run -------------

const MisoQuests := preload("res://data/help/miso_quests.gd")
var _miso_k := -1          # quest being watched (index in this level's list)
var _miso_level := 0
var _miso_runs := {}       # staff name -> run_count when that quest started
var _miso_timer := 0.0
var _miso_hinted := {}    # staff name -> run_count already given a hint
var _miso_active := false  # the current quest has been given (not mid-tour)
var _miso_ok := {}         # staff name -> run_count seen meeting the quest once


## The current Chef Miso quest is done when any staff member's NEW run (Run
## pressed after the quest became current) uses its C idea.
func _check_miso_quest(delta: float) -> void:
	if not tutorials_enabled or GameState.practice_mode:
		return
	_miso_timer -= delta
	if _miso_timer > 0.0:
		return
	_miso_timer = 0.25
	var lv: int = GameState.restaurant_level
	var q: Dictionary = GameState.current_miso_quest(lv)
	if q.is_empty():
		return
	var k: int = GameState.miso_progress(lv)
	# Only the quest Chef Miso has actually given counts: during the tour (and
	# while he explains a quest) runs are not checked, so no hints for quests
	# the player hasn't seen yet.
	var active: bool = guide == null or not guide.is_running() or guide.current_quest_index() == k
	if k != _miso_k or lv != _miso_level or (active and not _miso_active):
		_miso_k = k
		_miso_level = lv
		_miso_active = active
		_miso_runs = {}
		_miso_ok = {}
		for s in _staff_list():
			_miso_runs[s.staff_name] = s.run_count
		return
	_miso_active = active
	if not active:
		return
	for s in _staff_list():
		if s.run_count <= int(_miso_runs.get(s.staff_name, 0)):
			continue
		var err := bool(s.run_trace.get("error", false))
		var ok: bool = not err and MisoQuests.met(q.check, _trace_of(s))
		if ok and s.is_running() and _miso_ok.get(s.staff_name, -1) != s.run_count:
			# Met while running: wait one more check, so a line that fails right
			# after (cook() in the wrong place) doesn't pass the quest.
			_miso_ok[s.staff_name] = s.run_count
			continue
		if ok:
			if GameState.complete_miso_quest(lv, k):
				hud.clear_notices("Chef Miso: not quite yet")
				if guide and guide.is_touring() and guide.current_step().has("quest_index"):
					return  # Chef Miso's box says "Quest done!" with the quick check
				var left: int = MisoQuests.for_level(lv).size() - (k + 1)
				hud.notify("Chef Miso Quest done!", "%s  ✔%s" % [q.topic, (("   Chef Miso has your next task." if guide and guide.is_touring() else "   Next quest is in your Quest Log.") if left > 0 else "   Level Challenge unlocked!")],
					load("res://assets/ui/windows/tutorial/mentor.png"), Color(0.95, 0.7, 0.25), 5.0)
			return
		# A new Run finished without the quest's C idea: say what's missing
		# (a red error in the Output already explains itself).
		if not s.is_running() and _miso_hinted.get(s.staff_name, -1) != s.run_count:
			_miso_hinted[s.staff_name] = s.run_count
			if err:
				continue
			hud.clear_notices("Chef Miso: not quite yet")
			if guide and guide.is_touring() and guide.has_method("feedback"):
				guide.feedback(MisoQuests.why_not(q.check, _trace_of(s)))
				continue
			hud.notify("Chef Miso: not quite yet", MisoQuests.why_not(q.check, _trace_of(s)),
				load("res://assets/ui/windows/tutorial/mentor.png"), Color(0.55, 0.65, 0.9), 8.0)



## A staff member's last run, plus its code (some quests check what was written,
## like "change EGG to RICE").
func _trace_of(s: Node) -> Dictionary:
	var tr: Dictionary = s.run_trace.duplicate()
	tr["source"] = String(s.program_source)
	return tr


## Pause menu > Replay tutorial: Chef Miso's tour of this level again.
func replay_tutorial() -> void:
	if guide == null or guide.is_running():
		return
	guide.run(GameState.restaurant_level, true)



# --- Shift receipt: every few dishes, a little receipt sums up the shift -------

const SHIFT_DISHES := 5
const SHIFT_IDEAS := [["fn:printf", "printf"], ["decl:int", "int"], ["decl:float", "float"],
	["decl:char", "char"], ["math", "math"], ["incdec", "++"], ["compound", "+="],
	["compare", "compare"], ["if", "if"], ["if_else", "else"], ["else_if", "else if"],
	["logic", "&& ||"], ["switch", "switch"], ["while", "while"], ["do_while", "do/while"],
	["for", "for"], ["array", "arrays"], ["user_call", "functions"]]
var _shift := {}
var _shift_no := 0
var _run_failed := {}   # staff name -> last Run ended with an error


func _shift_new() -> void:
	_shift = {"dishes": {}, "coins": 0, "runs": 0, "fixed": 0, "ideas": {},
		"place": GameState.level_data().display_name}


func _shift_sale(dish: String, coins: int) -> void:
	if _shift.is_empty():
		_shift_new()
	_shift.dishes[dish] = int(_shift.dishes.get(dish, 0)) + 1
	_shift.coins += coins
	var n := 0
	for d in _shift.dishes:
		n += int(_shift.dishes[d])
	if n >= SHIFT_DISHES and not (guide and guide.is_running()):
		_shift_no += 1
		hud.show_receipt(_shift_no, String(_shift.get("place", GameState.level_data().display_name)), _shift)
		_shift_new()


## Called by a staff member when a Run ends: counts programs, bugs fixed (an
## error, then a clean Run) and which C ideas were used.
func on_run_finished(staff: Node) -> void:
	_check_bug_run(staff)
	if _shift.is_empty():
		_shift_new()
	_shift.runs += 1
	var failed: bool = staff.run_trace.get("error", false)
	if not failed and _run_failed.get(staff.staff_name, false):
		_shift.fixed += 1
	_run_failed[staff.staff_name] = failed
	if failed:
		return
	var st: Dictionary = staff.run_trace.get("stats", {})
	for pair in SHIFT_IDEAS:
		if int(st.get(pair[0], 0)) > 0:
			_shift.ideas[pair[1]] = true



# --- Practice kitchen (Lessons > Practice kitchen) ---------------------------------
# No customers, no timer, free ingredients, nothing saved or counted. Staff
# programs are lent out and come back when the player leaves.

const PRACTICE_STARTER := "int main() {\n    // Try anything here: it's free!\n    go_to(FRIDGE);\n    pick_up(RICE);\n    \n    return 0;\n}\n"
var _practice := {}


func enter_practice() -> void:
	if GameState.practice_mode:
		return
	if guide and guide.is_running():
		hud.show_toast("Finish Chef Miso's tutorial first.")
		return
	if not _bug.is_empty():
		_end_bug_quest("")
	GameState.save_now()  # the real restaurant is safe on disk
	var programs := {}
	for st in _staff_list():
		programs[st.staff_name] = st.program_source
		if st.is_running():
			st.stop_program()
	_practice = {"money": GameState.money, "unlimited": GameState.unlimited_ingredients,
		"customers": customers_enabled, "programs": programs, "stats": GameState.to_save()}
	GameState.practice_mode = true
	GameState.unlimited_ingredients = true
	customers_enabled = false
	tutorial_window.close()
	hud.clear_notices("Replay")
	hud.clear_notices("Fix the Bug")
	hud.set_practice(true, leave_practice)
	if not _staff_list().is_empty():
		var st: Staff = _staff_list()[0]
		st.program_source = PRACTICE_STARTER
		_open_programming_panel(st)
		programming_panel.code_edit.text = PRACTICE_STARTER
		programming_panel.console.text = ""
		programming_panel._clear_marks()


func leave_practice() -> void:
	if not GameState.practice_mode:
		return
	for st in _staff_list():
		if st.is_running():
			st.stop_program()
		if _practice.programs.has(st.staff_name):
			st.program_source = _practice.programs[st.staff_name]
	if programming_panel.visible and programming_panel.staff:
		programming_panel.code_edit.text = programming_panel.staff.program_source
	# Put back what practice may have touched (coins, sales counters, stock).
	var snap: Dictionary = _practice.stats
	GameState.money = int(_practice.money)
	GameState.money_changed.emit(GameState.money)
	if snap.has("level_sales"):
		GameState.level_sales = Dictionary(snap.level_sales).duplicate(true)
	if snap.has("inventory"):
		GameState.inventory = Dictionary(snap.inventory).duplicate(true)
		GameState.inventory_changed.emit()
	GameState.unlimited_ingredients = bool(_practice.unlimited)
	customers_enabled = bool(_practice.customers)
	GameState.practice_mode = false
	_practice = {}
	GameState.stats_changed.emit()
	hud.set_practice(false, Callable())
	hud.show_toast("Back in your restaurant. Your staff have their own programs again.")
