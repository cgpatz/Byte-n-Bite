extends Node
## Live gameplay state for the current run. Saved/loaded by SaveManager later.

signal money_changed(amount: int)
signal restaurant_level_changed(level: int)
signal seating_changed
## Player (manager) EXP/level changed.
signal player_exp_changed(level: int, exp_now: int, needed: int)
## Reached a new player level. rewards = text lines ("+100 coins", "Carla joins your staff").
signal player_leveled_up(level: int, rewards: Array)
## Staff members joined or left (new restaurant/player level). joined = names.
signal staff_roster_changed(joined: Array)
## A dish was served (stats changed).
signal stats_changed
## The Café was unlocked or a Café recipe was bought (Restaurant Level 5).
signal cafe_changed(step: int)
## A staff member was upgraded (new level, specialization or "").
signal staff_upgraded(staff_name: String, level: int, spec: String)

const MAX_RESTAURANT_LEVEL := 5
const MAX_STAFF := 6
const START_MONEY := 20
## Number of Library slots (separate sets of saved code).
const LIBRARY_SLOTS := 6

## Starter code for the Library (the player's shared functions).
const DEFAULT_LIBRARY := """// My Library: functions written here can be called
// from EVERY staff member's program.
// Example: call fetch_and_cook(EGG); in any program.

void fetch_and_cook(int item) {
    go_to(FRIDGE);
    pick_up(item);
    if (item == RICE) {
        go_to(RICE_COOKER);   // rice cooks only in the rice cooker
    } else {
        go_to(GRILL);
    }
    cook();
    go_to(ASSEMBLY);
    plate();
}
"""
const Progression := preload("res://data/progression/progression.gd")
const Kitchen := preload("res://systems/kitchen/kitchen_rules.gd")
const Market := preload("res://systems/market/market_rules.gd")
const BugQuests := preload("res://data/help/bug_quests.gd")
## Grand Restaurant table slots inside the Café room (used once the Café opens).
const CAFE_TABLE_SLOTS := 4

const LEVELS: Array[RestaurantLevelData] = [
	preload("res://data/levels/level_1.tres"),
	preload("res://data/levels/level_2.tres"),
	preload("res://data/levels/level_3.tres"),
	preload("res://data/levels/level_4.tres"),
	preload("res://data/levels/level_5.tres"),
]

## Name of this game/save (shown on the Load Game screen) and the manager's name.
var game_name := ""
var manager_name := "Manager"
## The manager's look, picked on the New Game screen (assets/character/...).
## "cat" is the original manager; the others are in assets/character/managers/.
const MANAGER_LOOKS := [
	["cat", "Neko"], ["shiba", "Shiba"], ["panda", "Panda"],
	["bunny", "Bunny"], ["frog", "Frog"], ["bear", "Bear"],
]
var manager_look := "cat"
## The Manager Lv 10 reward: a chef hat on the manager (Stats > Change look).
var manager_hat := false
const HAT_LEVEL := 10
var _hat_cache := {}


func hat_unlocked() -> bool:
	return player_level >= HAT_LEVEL


## Walk sheet for a manager look (the cat when the look is unknown).
## hat: -1 = as saved (only once unlocked), 0 = no hat, 1 = with the hat.
func manager_texture(look: String, hat := -1) -> Texture2D:
	var base: Texture2D = null
	if look != "cat":
		var p := "res://assets/character/managers/%s_sheet.png" % look
		if ResourceLoader.exists(p):
			base = load(p)
	if base == null:
		base = load("res://assets/character/manager_sheet.png")
	var want := hat == 1 or (hat == -1 and manager_hat and hat_unlocked())
	if not want or base == null:
		return base
	if not _hat_cache.has(look):
		_hat_cache[look] = _with_hat(base)
	return _hat_cache[look]


## Draws a small white chef hat on top of the head in every frame of a
## 4 x 4 walk sheet (the head = first row that is at least 6 px wide).
static func _with_hat(base: Texture2D) -> Texture2D:
	var img := base.get_image()
	img.convert(Image.FORMAT_RGBA8)
	var fw := img.get_width() / 4
	var fh := img.get_height() / 4
	var outline := Color("2a1c13")
	var white := Color("f6f2ea")
	var shade := Color("c9c2b6")
	for fy in 4:
		for fx in 4:
			var ox := fx * fw
			var oy := fy * fh
			var head := -1
			var cx := 0.0
			for y in fh:
				# Longest solid run in the row (two ears side by side don't count).
				var best := 0
				var best_end := 0
				var run := 0
				for x in fw:
					run = run + 1 if img.get_pixel(ox + x, oy + y).a > 0.5 else 0
					if run > best:
						best = run
						best_end = x
				if best >= 6:
					head = y
					cx = best_end - (best - 1) / 2.0
					break
			if head < 0:
				continue
			# 10 px puff (4 rows) over an 8 px band (2 rows), resting on the head.
			var band_y := head - 1
			var left := int(round(cx - 4.5))
			var rows := [
				[band_y - 5, 1, 8], [band_y - 4, 0, 10], [band_y - 3, 0, 10], [band_y - 2, 0, 10],
				[band_y - 1, 1, 8], [band_y, 1, 8],
			]
			for r in rows:
				var y: int = r[0]
				if y < 0:
					continue
				for i in int(r[2]):
					var x: int = left + int(r[1]) + i
					if x < 0 or x >= fw:
						continue
					var edge: bool = i == 0 or i == int(r[2]) - 1 or r == rows[0]
					var c := outline if edge else (shade if r == rows[4] or (r == rows[3] and i > 6) else white)
					img.set_pixel(ox + x, oy + y, c)
			# Band bottom line.
			for i in 8:
				var x2: int = left + 1 + i
				if band_y + 1 < fh and x2 >= 0 and x2 < fw:
					img.set_pixel(ox + x2, oy + band_y + 1, outline)
	var out := ImageTexture.create_from_image(img)
	# Same "_sheet.png" naming so PixelArt treats it as a 4 x 4 walk sheet.
	out.resource_path = base.resource_path.replace("_sheet.png", "_hat_sheet.png")
	return out

## Stats: dishes served per dish name ({"EGGSILOG": 3}) and coins earned from sales.
var dishes_served := {}
var coins_from_sales := 0
## Customers who left because their food took too long.
var customers_lost := 0
## Today's Special: until take_order() unlocks (Restaurant Level 2), every
## customer orders this one dish, so beginners know what to cook.
var todays_special := "EGGSILOG"
signal special_changed(dish: String)
const SPECIAL_UNTIL_LEVEL := 2
## Restaurant levels whose C lesson the player has seen.
var tutorials_seen: Array = []
## Lesson quick-check answers: page titles answered correctly (a star each).
var lesson_stars: Array = []
## Lesson pages finished (Try it run + quick check right); Next unlocks on these.
var lesson_pages_done: Array = []
## Gameplay walkthroughs (RPG tutorial) already finished, by restaurant level.
var guides_done: Array = []
## Chef Miso's C coding quests finished per restaurant level: {"1": 3} = first 3 done.
var quest_progress := {}
## Tutorial playtest numbers per quest ("L1 Q3": {runs, hints, secs, quiz_misses}).
var tutorial_stats := {}
## Chosen on New Game: true = "I know some C" (Chef Miso gives a short tour).
var short_tour := false
## Level challenges finished, e.g. ["1:count", "1:receipt"] (systems/challenges/level_challenges.gd).
var challenges_done: Array = []
signal challenge_completed(level: int, id: String)
## Level goals (sell N dishes, earn a profit): sales made at each level and the
## goals reached, e.g. {"1": {"dishes": {"EGGSILOG": 4}, "profit": 120}} and ["1:profit"].
var level_sales := {}
var goals_reached: Array = []
signal goal_reached(level: int, id: String)
const LevelGoals := preload("res://systems/goals/level_goals.gd")
const LevelChallenges := preload("res://systems/challenges/level_challenges.gd")
## Library: the player's own C functions, usable in every staff member's program.
var library_slots: Array = new_library()
## Each staff member's C program, by name (so programs survive saving).
var staff_programs := {}
## Ingredients in the kitchen ({"RICE": 10}). pick_up() uses one; Market
## orders arrive as crates in the delivery area and are added when claimed.
var inventory := Market.START_INVENTORY.duplicate()
## What the Market has for sale right now (random, renewed every few minutes).
var market_stock := {}
var market_restock_left := 0.0
## Market orders on their way: [{"cart": {"RICE": 10}, "left": secs, "total": secs, "waiting": bool}]
var deliveries: Array = []
## Crates waiting in the delivery area: [{"ing": "RICE", "n": 10}]
var crates: Array = []
## Tests / Admin: ingredients never run out (not saved).
var unlimited_ingredients := false
## Practice kitchen (Lessons > Practice kitchen): nothing is saved or counted.
var practice_mode := false
signal inventory_changed
signal market_changed
signal deliveries_changed
## A delivery reached the delivery area (its crates are now in `crates`).
signal delivery_arrived(cart: Dictionary)

## Staff levels and Lv 10 specializations by name ({"Jane": 3}, {"Jane": "Chef"}).
var staff_levels := {}
var staff_specs := {}
## Café progress: 0 = locked, 1 = open (Macchiato), up to 10 = full Café menu.
var cafe_step := 0
## Dishwashing (Restaurant Level 5): every restaurant dish needs a clean plate
## from the DISH_RACK (taken at assemble()); serving it leaves a dirty plate at
## the SINK, and wash() makes it clean again. Café drinks and pastries don't use plates.
const PLATES_FROM := 5
const START_CLEAN_PLATES := 8
const START_DIRTY_PLATES := 3  # left by the last owner: something to wash right away
signal plates_changed
var clean_plates := START_CLEAN_PLATES
var dirty_plates := START_DIRTY_PLATES


func plates_on() -> bool:
	return restaurant_level >= PLATES_FROM


## True when this dish is eaten off a plate (restaurant dishes, not Café items).
func uses_plate(dish: String) -> bool:
	return plates_on() and Kitchen.DISHES.has(dish) and not Kitchen.DISHES[dish].has("cafe")

var money := START_MONEY:
	set(value):
		money = value
		money_changed.emit(money)

var restaurant_level := 1:
	set(value):
		restaurant_level = clampi(value, 1, MAX_RESTAURANT_LEVEL)
		restaurant_level_changed.emit(restaurant_level)
		_check_roster()

## Player (manager) level 1–10 and EXP toward the next level.
var player_level := 1
var player_exp := 0
## Names of staff currently on the team (see Progression.STAFF).
var _roster_names: Array = ["Jane"]

## True during an Admin Run (editor-only test game with the admin panel).
var admin_mode := false

## Chairs at each bought table, in table-slot order. Size = tables owned.
## Seating starts at 1 table with 1 chair, and resets to that on every restaurant upgrade.
const START_SEATING: Array[int] = [1]
## A new game's Tiny Stall opens with 2 small tables, so two customers can come
## in at once (chairs are still there to buy).
const NEW_GAME_SEATING: Array[int] = [1, 1]
var table_chairs: Array[int] = NEW_GAME_SEATING.duplicate()


func _ready() -> void:
	if market_stock.is_empty():
		market_stock = Market.roll_stock(null, restaurant_level)
		market_restock_left = Market.RESTOCK_SECONDS


func reset() -> void:
	game_name = ""
	manager_name = "Manager"
	manager_look = "cat"
	manager_hat = false
	dishes_served = {}
	coins_from_sales = 0
	customers_lost = 0
	tutorials_seen = []
	lesson_stars = []
	lesson_pages_done = []
	guides_done = []
	quest_progress = {}
	tutorial_stats = {}
	short_tour = false
	challenges_done = []
	level_sales = {}
	goals_reached = []
	todays_special = "EGGSILOG"
	library_slots = new_library()
	staff_programs = {}
	staff_levels = {}
	staff_specs = {}
	inventory = Market.START_INVENTORY.duplicate()
	market_stock = Market.roll_stock(null, restaurant_level)
	market_restock_left = Market.RESTOCK_SECONDS
	deliveries = []
	crates = []
	cafe_step = 0
	free_staff_upgrades = 0
	clean_plates = START_CLEAN_PLATES
	dirty_plates = START_DIRTY_PLATES
	table_chairs = NEW_GAME_SEATING.duplicate()
	money = START_MONEY
	player_level = 1
	player_exp = 0
	restaurant_level = 1
	seating_changed.emit()
	cafe_changed.emit(cafe_step)
	player_exp_changed.emit(player_level, player_exp, exp_needed())
	_apply_manager_perks()


# --- Saving (local save slots, SaveManager) ----------------------------------

## Gameplay state written to the save file.
func to_save() -> Dictionary:
	return {
		"game_name": game_name, "manager_name": manager_name, "manager_look": manager_look, "manager_hat": manager_hat,
		"money": money, "restaurant_level": restaurant_level,
		"player_level": player_level, "player_exp": player_exp,
		"table_chairs": table_chairs,
		"dishes_served": dishes_served, "coins_from_sales": coins_from_sales,
		"library_slots": library_slots, "staff_programs": staff_programs,
		"staff_levels": staff_levels, "staff_specs": staff_specs,
		"inventory": inventory, "market_stock": market_stock, "market_restock_left": market_restock_left,
		"deliveries": deliveries, "crates": crates,
		"cafe_step": cafe_step, "customers_lost": customers_lost,
		"clean_plates": clean_plates, "dirty_plates": dirty_plates, "free_staff_upgrades": free_staff_upgrades,
		"tutorials_seen": tutorials_seen, "lesson_stars": lesson_stars, "lesson_pages_done": lesson_pages_done, "guides_done": guides_done, "quest_progress": quest_progress, "tutorial_stats": tutorial_stats, "short_tour": short_tour, "challenges_done": challenges_done, "level_sales": level_sales, "goals_reached": goals_reached, "todays_special": todays_special,
	}


## Short summary for the Load Game screen.
func save_meta() -> Dictionary:
	return {
		"game_name": game_name, "manager_name": manager_name,
		"restaurant_level": restaurant_level, "player_level": player_level,
		"money": money, "staff": staff_roster().size(),
	}


func from_save(d: Dictionary) -> void:
	reset()
	game_name = str(d.get("game_name", ""))
	manager_name = str(d.get("manager_name", "Manager"))
	manager_look = str(d.get("manager_look", "cat"))
	manager_hat = bool(d.get("manager_hat", false))
	var chairs: Array[int] = []
	for c in d.get("table_chairs", START_SEATING):
		chairs.append(int(c))
	table_chairs = chairs if not chairs.is_empty() else START_SEATING.duplicate()
	money = int(d.get("money", START_MONEY))
	player_level = clampi(int(d.get("player_level", 1)), 1, Progression.MAX_PLAYER_LEVEL)
	player_exp = int(d.get("player_exp", 0))
	dishes_served = {}
	var served: Dictionary = d.get("dishes_served", {})
	for k in served:
		dishes_served[str(k).replace("EGSILOG", "EGGSILOG")] = int(served[k])
	coins_from_sales = int(d.get("coins_from_sales", 0))
	customers_lost = int(d.get("customers_lost", 0))
	todays_special = str(d.get("todays_special", "EGGSILOG")).replace("EGSILOG", "EGGSILOG")
	if not Kitchen.DISHES.has(todays_special):
		todays_special = "EGGSILOG"
	challenges_done = []
	for g in d.get("challenges_done", d.get("goals_done", [])):  # older saves: goals_done
		challenges_done.append(str(g))
	level_sales = JSON.parse_string(JSON.stringify(d.get("level_sales", {})).replace("EGSILOG", "EGGSILOG"))
	goals_reached = []
	for g in d.get("goals_reached", []):
		goals_reached.append(str(g))
	tutorials_seen = []
	for t in d.get("tutorials_seen", []):
		tutorials_seen.append(int(t))
	lesson_stars = Array(d.get("lesson_stars", [])).duplicate()
	lesson_pages_done = Array(d.get("lesson_pages_done", [])).duplicate()
	guides_done = []
	for t in d.get("guides_done", d.get("tutorials_seen", [])):
		guides_done.append(int(t))
	quest_progress = Dictionary(d.get("quest_progress", {})).duplicate()
	tutorial_stats = Dictionary(d.get("tutorial_stats", {})).duplicate(true)
	short_tour = bool(d.get("short_tour", false))
	library_slots = new_library()
	if d.has("library_slots"):
		var saved: Array = d.library_slots
		for i in mini(saved.size(), LIBRARY_SLOTS):
			var s: Dictionary = saved[i]
			library_slots[i] = {"name": str(s.get("name", "Slot %d" % (i + 1))),
				"code": str(s.get("code", "")), "enabled": bool(s.get("enabled", true))}
	elif d.has("library_code"):  # older saves had a single Library
		library_slots[0].code = str(d.library_code)
	staff_programs = {}
	var progs: Dictionary = d.get("staff_programs", {})
	for k in progs:
		staff_programs[str(k)] = str(progs[k])
	var lvls: Dictionary = d.get("staff_levels", {})
	for k in lvls:
		staff_levels[str(k)] = clampi(int(lvls[k]), 1, Progression.MAX_STAFF_LEVEL)
	var specs: Dictionary = d.get("staff_specs", {})
	for k in specs:
		if str(specs[k]) in Progression.STAFF_SPECIALIZATIONS:
			staff_specs[str(k)] = str(specs[k])
	cafe_step = clampi(int(d.get("cafe_step", 0)), 0, Kitchen.CAFE_STEPS)
	free_staff_upgrades = maxi(0, int(d.get("free_staff_upgrades", 0)))
	clean_plates = maxi(0, int(d.get("clean_plates", START_CLEAN_PLATES)))
	dirty_plates = maxi(0, int(d.get("dirty_plates", START_DIRTY_PLATES)))
	plates_changed.emit()
	_load_market(d)
	restaurant_level = int(d.get("restaurant_level", 1))
	seating_changed.emit()
	cafe_changed.emit(cafe_step)
	player_exp_changed.emit(player_level, player_exp, exp_needed())
	_apply_manager_perks()


## Saves to the current slot (does nothing in Admin Runs or without a slot).
func save_now() -> bool:
	if admin_mode or practice_mode or SaveManager.current_slot < 0:
		return false
	return SaveManager.save_game(SaveManager.current_slot, to_save(), save_meta())


## A fresh Library: slot 1 has the example, the others are empty.
static func new_library() -> Array:
	var slots: Array = []
	for i in LIBRARY_SLOTS:
		slots.append({"name": "Slot %d" % (i + 1), "code": "", "enabled": true})
	slots[0].name = "Basics"
	slots[0].code = DEFAULT_LIBRARY
	return slots


# --- Stats -------------------------------------------------------------------------

## cost = what the dish's ingredients cost at the Market, so the level's
## "profit" goal counts real profit (price - ingredients).
func record_sale(dish: String, price: int, cost := 0) -> void:
	dishes_served[dish] = int(dishes_served.get(dish, 0)) + 1
	coins_from_sales += price
	_count_level_sale(dish, maxi(0, price - cost))
	stats_changed.emit()


func total_dishes_served() -> int:
	var n := 0
	for k in dishes_served:
		n += int(dishes_served[k])
	return n


# --- Player level & EXP -----------------------------------------------------------

func exp_needed() -> int:
	return Progression.exp_to_next(player_level)


## Adds EXP (from a sale or a quest) and handles level-ups and their rewards.
func add_exp(amount: int, _source := "") -> void:
	if amount <= 0 or player_level >= Progression.MAX_PLAYER_LEVEL:
		return
	player_exp += amount
	while player_level < Progression.MAX_PLAYER_LEVEL and player_exp >= exp_needed():
		player_exp -= exp_needed()
		player_level += 1
		money += Progression.LEVEL_COINS.get(player_level, 0)
		if player_level in Progression.FREE_STAFF_UPGRADE_AT:
			free_staff_upgrades += 1
		var lines: Array = Progression.reward_lines(player_level)
		if player_level == HAT_LEVEL:
			lines.append("Chef hat unlocked (Stats > Change look)")
		player_leveled_up.emit(player_level, lines)
	if player_level >= Progression.MAX_PLAYER_LEVEL:
		player_exp = 0
	player_exp_changed.emit(player_level, player_exp, exp_needed())
	_check_roster()
	_apply_manager_perks()


## EXP for serving a dish worth `price` coins.
func add_sale_exp(price: int) -> int:
	var amount := Progression.sale_exp(price)
	add_exp(amount, "sale")
	return amount


## EXP for finishing a quest ("easy" | "normal" | "hard").
func add_quest_exp(difficulty := "normal") -> int:
	var amount: int = Progression.QUEST_EXP.get(difficulty, 80)
	add_exp(amount, "quest")
	return amount


## Admin/testing: jump straight to a player level (no coin rewards).
func set_player_level(level: int) -> void:
	player_level = clampi(level, 1, Progression.MAX_PLAYER_LEVEL)
	player_exp = 0
	player_exp_changed.emit(player_level, player_exp, exp_needed())
	_check_roster()
	_apply_manager_perks()


## Free staff upgrades earned at Manager Lv 5 and 10 (saved).
var free_staff_upgrades := 0


## Manager-level perks that live outside GameState (the Market discount).
func _apply_manager_perks() -> void:
	Market.discount_pct = Progression.market_discount(player_level)


# --- Staff roster -----------------------------------------------------------------

## Staff entries on the team now: [{"name", "color", ...}], Jane first.
func staff_roster() -> Array:
	return Progression.staff_for(restaurant_level, player_level)


func staff_level(staff_name: String) -> int:
	return int(staff_levels.get(staff_name, 1))


func staff_spec(staff_name: String) -> String:
	return str(staff_specs.get(staff_name, ""))


## Coins for this staff member's next level (0 = max level).
func staff_upgrade_cost(staff_name: String) -> int:
	return Progression.staff_upgrade_cost(staff_level(staff_name))


func can_upgrade_staff(staff_name: String) -> bool:
	var cost := staff_upgrade_cost(staff_name)
	return cost > 0 and staff_upgrade_block(staff_name) == "" and (money >= cost or free_staff_upgrades > 0)


## Why this staff member can't be trained further right now ("" = they can,
## coins aside): the manager level caps staff levels.
func staff_upgrade_block(staff_name: String) -> String:
	var lv := staff_level(staff_name)
	if lv >= Progression.MAX_STAFF_LEVEL:
		return "%s is already max level." % staff_name
	if lv >= Progression.staff_level_cap(player_level):
		return "Reach Manager Lv %d to train %s to Lv %d (earn EXP by serving dishes and finishing quests)." % [lv + 1, staff_name, lv + 1]
	return ""


## Pays and levels up a staff member. Reaching Lv 10 needs a role
## (Chef / Barista / Cashier / Waiter).
func upgrade_staff(staff_name: String, spec := "") -> bool:
	if not can_upgrade_staff(staff_name):
		return false
	var next := staff_level(staff_name) + 1
	if next >= Progression.MAX_STAFF_LEVEL and not spec in Progression.STAFF_SPECIALIZATIONS:
		return false
	if free_staff_upgrades > 0:
		free_staff_upgrades -= 1  # a Manager Lv 5 / 10 reward: no coins needed
	else:
		money -= staff_upgrade_cost(staff_name)
	staff_levels[staff_name] = next
	if next >= Progression.MAX_STAFF_LEVEL:
		staff_specs[staff_name] = spec
	staff_upgraded.emit(staff_name, next, staff_spec(staff_name))
	save_now()
	return true


# --- Inventory and the Market ------------------------------------------------------

func _load_market(d: Dictionary) -> void:
	inventory = {}
	if d.has("inventory"):
		var inv: Dictionary = d.inventory
		for k in inv:
			inventory[str(k)] = maxi(0, int(inv[k]))
	else:
		# Saves from before the Market: start with 15 of every unlocked ingredient.
		for ing in Kitchen.INGREDIENTS:
			if Kitchen.available(ing, int(d.get("restaurant_level", 1)), cafe_step) == "":
				inventory[ing] = 15
	if d.has("market_stock"):
		market_stock = {}
		var ms: Dictionary = d.market_stock
		for k in ms:
			market_stock[str(k)] = maxi(0, int(ms[k]))
	market_restock_left = float(d.get("market_restock_left", Market.RESTOCK_SECONDS))
	deliveries = []
	for dv in d.get("deliveries", []):
		var cart := {}
		for k in dv.get("cart", {}):
			cart[str(k)] = int(dv.cart[k])
		deliveries.append({"cart": cart, "left": float(dv.get("left", 0)), "total": float(dv.get("total", 1)), "waiting": false})
	crates = []
	for c in d.get("crates", []):
		crates.append({"ing": str(c.get("ing", "RICE")), "n": int(c.get("n", 1)), "slot": int(c.get("slot", crates.size()))})


## The first crate spot nobody uses: crates stay where they were dropped.
func _free_crate_slot() -> int:
	var used := {}
	for c in crates:
		used[int(c.get("slot", -1))] = true
	var i := 0
	while used.has(i):
		i += 1
	return i


## How many of an ingredient the kitchen has (stock()).
func stock_of(ing: String) -> int:
	if unlimited_ingredients:
		return 99
	return int(inventory.get(ing, 0))


## Uses one ingredient (pick_up()). False when there is none left.
func take_ingredient(ing: String) -> bool:
	if unlimited_ingredients:
		return true
	if stock_of(ing) <= 0:
		return false
	inventory[ing] = stock_of(ing) - 1
	inventory_changed.emit()
	return true


func add_ingredient(ing: String, n: int) -> void:
	inventory[ing] = int(inventory.get(ing, 0)) + n
	inventory_changed.emit()


## Crates the delivery area holds at this restaurant level.
func crate_capacity() -> int:
	return Market.crate_capacity(restaurant_level)


## Crates already on their way.
func crates_on_the_way() -> int:
	var n := 0
	for dv in deliveries:
		n += Market.crates_for(dv.cart)
	return n


## Why this cart can't be bought, or "" if it can.
func market_order_problem(cart: Dictionary, express := false) -> String:
	if Market.items_in(cart) <= 0:
		return "Pick something to buy first."
	for ing in cart:
		var why := Kitchen.available(ing, restaurant_level, cafe_step)
		if why != "":
			return why
		if int(cart[ing]) > int(market_stock.get(ing, 0)):
			return "The Market only has %d %s right now." % [int(market_stock.get(ing, 0)), ing.capitalize()]
	var crates_n := Market.crates_for(cart)
	if crates_n > crate_capacity():
		return "That's %d crates, but the delivery area holds %d. Buy less or upgrade the restaurant." % [crates_n, crate_capacity()]
	var cost := Market.cost_of(cart) + (Market.EXPRESS_COST if express else 0)
	if money < cost:
		return "Not enough coins: %d needed." % cost
	return ""


## Pays for a Market order and sends it on its way. Returns "" or the problem.
func buy_from_market(cart: Dictionary, express := false) -> String:
	var clean := {}
	for ing in cart:
		if int(cart[ing]) > 0:
			clean[ing] = int(cart[ing])
	var why := market_order_problem(clean, express)
	if why != "":
		return why
	money -= Market.cost_of(clean) + (Market.EXPRESS_COST if express else 0)
	for ing in clean:
		market_stock[ing] = int(market_stock[ing]) - int(clean[ing])
	var t := Market.delivery_seconds(Market.items_in(clean), express)
	deliveries.append({"cart": clean, "left": t, "total": t, "waiting": false})
	market_changed.emit()
	deliveries_changed.emit()
	return ""


## Runs the Market clock: restocks, delivery timers, arrivals. Called by Game.
func tick_market(delta: float) -> void:
	market_restock_left -= delta
	if market_restock_left <= 0.0:
		market_stock = Market.roll_stock(null, restaurant_level)
		market_restock_left = Market.RESTOCK_SECONDS
		market_changed.emit()
	var arrived: Array = []
	for dv in deliveries:
		dv.left = maxf(0.0, dv.left - delta)
		if dv.left <= 0.0:
			var need := Market.crates_for(dv.cart)
			if crates.size() + need <= crate_capacity():
				arrived.append(dv)
			elif not dv.waiting:
				dv.waiting = true
				deliveries_changed.emit()
	for dv in arrived:
		deliveries.erase(dv)
		for nc in Market.split_crates(dv.cart):
			nc["slot"] = _free_crate_slot()
			crates.append(nc)
		delivery_arrived.emit(dv.cart)
	if not arrived.is_empty():
		deliveries_changed.emit()


## The manager claims a crate: its ingredients go into the kitchen.
func claim_crate(i: int) -> Dictionary:
	if i < 0 or i >= crates.size():
		return {}
	var c: Dictionary = crates[i]
	crates.remove_at(i)
	add_ingredient(c.ing, int(c.n))
	deliveries_changed.emit()
	return c


## Customer patience drain multiplier: slower while a Lv 10 Waiter is on staff.
func customer_patience_mult() -> float:
	for st in staff_roster():
		if staff_spec(st.name) == "Waiter":
			return Progression.WAITER_PATIENCE_MULT
	return 1.0


func _check_roster() -> void:
	var names: Array = staff_roster().map(func(s): return s.name)
	if names == _roster_names:
		return
	var joined: Array = names.filter(func(n): return not n in _roster_names)
	_roster_names = names
	staff_roster_changed.emit(joined)


func level_data(level := restaurant_level) -> RestaurantLevelData:
	return LEVELS[clampi(level, 1, MAX_RESTAURANT_LEVEL) - 1]


# --- Restaurant upgrade --------------------------------------------------------

func can_upgrade_restaurant() -> bool:
	return restaurant_level < MAX_RESTAURANT_LEVEL and money >= level_data().upgrade_cost \
		and challenges_left().is_empty() and goals_left().is_empty()


# --- Level goals (sell N dishes, earn a profit) ----------------------------------

func sales_at(level := restaurant_level) -> Dictionary:
	return level_sales.get(str(level), {"dishes": {}, "profit": 0})


func goal_progress(goal: Dictionary, level := restaurant_level) -> int:
	return mini(LevelGoals.progress(goal, sales_at(level)), int(goal.n))


func goal_reached_at(level: int, id: String) -> bool:
	return ("%d:%s" % [level, id]) in goals_reached


## This level's goals not reached yet (the upgrade waits for them).
func goals_left(level := restaurant_level) -> Array:
	var out: Array = []
	for g in LevelGoals.for_level(level):
		if not goal_reached_at(level, g.id):
			out.append(g)
	return out


## Counts a sale toward this level's goals and pays any goal just reached.
func _count_level_sale(dish: String, price: int) -> void:
	var key := str(restaurant_level)
	var s: Dictionary = level_sales.get(key, {"dishes": {}, "profit": 0})
	s.dishes[dish] = int(s.dishes.get(dish, 0)) + 1
	s.profit = int(s.profit) + price
	level_sales[key] = s
	for g in LevelGoals.for_level(restaurant_level):
		if not goal_reached_at(restaurant_level, g.id) and LevelGoals.progress(g, s) >= int(g.n):
			goals_reached.append("%d:%s" % [restaurant_level, g.id])
			money += int(g.coins)
			add_exp(int(g.exp), "goal")
			goal_reached.emit(restaurant_level, g.id)


## Admin: marks a goal reached and pays it (like reaching it by selling).
func complete_goal(level: int, id: String) -> bool:
	var key := "%d:%s" % [level, id]
	if key in goals_reached:
		return false
	var g: Dictionary = LevelGoals.find(level, id)
	if g.is_empty():
		return false
	goals_reached.append(key)
	money += int(g.coins)
	add_exp(int(g.exp), "goal")
	goal_reached.emit(level, id)
	stats_changed.emit()
	return true


## Admin: forget a level's progress of one kind ("quests", "challenges", "goals").
func reset_level_progress(level: int, what: String) -> void:
	var pre := "%d:" % level
	match what:
		"quests":
			quest_progress[str(level)] = 0
		"challenges":
			challenges_done = challenges_done.filter(func(k): return not String(k).begins_with(pre))
		"goals":
			goals_reached = goals_reached.filter(func(k): return not String(k).begins_with(pre))
			level_sales[str(level)] = {"dishes": {}, "profit": 0}
	quests_changed.emit()
	stats_changed.emit()


# --- Quest Log: Chef Miso quests (step by step) -> Level Challenge -> Mastery ------

const MisoQuests := preload("res://data/help/miso_quests.gd")
signal quests_changed


## How many of this level's Chef Miso quests are finished.
func miso_progress(level := restaurant_level) -> int:
	if level < restaurant_level:
		return MisoQuests.for_level(level).size()
	return mini(int(quest_progress.get(str(level), 0)), MisoQuests.for_level(level).size())


## All Chef Miso quests of the level done? (The Level Challenge unlocks then.)
## Admin Runs skip the lock so every tool can be tested.
func miso_done(level := restaurant_level) -> bool:
	return admin_mode or miso_progress(level) >= MisoQuests.for_level(level).size()


## The current Chef Miso quest ({} when all are done).
func current_miso_quest(level := restaurant_level) -> Dictionary:
	var qs: Array = MisoQuests.for_level(level)
	var k := miso_progress(level)
	return qs[k] if k < qs.size() else {}


## Marks Chef Miso quest k finished (small EXP reward). False if already done.
func complete_miso_quest(level: int, k: int) -> bool:
	if miso_progress(level) != k:
		return false
	quest_progress[str(level)] = k + 1
	add_exp(10, "quest")
	quests_changed.emit()
	return true


## Optional Mastery quests (harder, bonus coins and EXP), stored as "1:m_triple".
func mastery_done(level: int, id: String) -> bool:
	return ("%d:m_%s" % [level, id]) in challenges_done


func complete_mastery(level: int, id: String) -> bool:
	var key := "%d:m_%s" % [level, id]
	if key in challenges_done:
		return false
	var g: Dictionary = LevelChallenges.find_mastery(level, id)
	if g.is_empty():
		return false
	challenges_done.append(key)
	money += int(g.coins)
	add_exp(int(g.exp), "challenge")
	quests_changed.emit()
	return true


## Fix-the-Bug quests (optional, data/help/bug_quests.gd), saved in
## challenges_done as "<level>:bug_<id>".
func bug_done(level: int, id: String) -> bool:
	return ("%d:bug_%s" % [level, id]) in challenges_done


func complete_bug(level: int, id: String) -> bool:
	var key := "%d:bug_%s" % [level, id]
	if key in challenges_done:
		return false
	var q: Dictionary = BugQuests.find(id)
	if q.is_empty():
		return false
	challenges_done.append(key)
	money += int(q.coins)
	add_exp(int(q.exp), "challenge")
	quests_changed.emit()
	return true


## This level's challenges not finished yet (the upgrade waits for them).
func challenges_left(level := restaurant_level) -> Array:
	var out: Array = []
	for g in LevelChallenges.for_level(level):
		if not ("%d:%s" % [level, g.id]) in challenges_done:
			out.append(g)
	return out


func challenge_done(level: int, id: String) -> bool:
	return ("%d:%s" % [level, id]) in challenges_done


## Marks a challenge finished and pays its reward. False if it was already done.
func complete_challenge(level: int, id: String) -> bool:
	var key := "%d:%s" % [level, id]
	if key in challenges_done:
		return false
	var g: Dictionary = LevelChallenges.find(level, id)
	if g.is_empty():
		return false
	challenges_done.append(key)
	money += int(g.coins)
	add_exp(int(g.exp), "challenge")
	challenge_completed.emit(level, id)
	return true


func upgrade_restaurant() -> bool:
	if not can_upgrade_restaurant():
		return false
	money -= level_data().upgrade_cost
	# New, bigger restaurant: seating starts over at 1 table / 1 chair.
	table_chairs = START_SEATING.duplicate()
	# The new level's goals start from zero: profit and dish counts reset.
	level_sales[str(restaurant_level + 1)] = {"dishes": {}, "profit": 0}
	restaurant_level += 1
	# The Market restocks for the new menu (its ingredients are never sold out).
	market_stock = Market.roll_stock(null, restaurant_level)
	market_restock_left = Market.RESTOCK_SECONDS
	market_changed.emit()
	seating_changed.emit()
	return true


# --- Seating -------------------------------------------------------------------

func tables_owned() -> int:
	return table_chairs.size()


func total_seats() -> int:
	var n := 0
	for c in table_chairs:
		n += c
	return n


func next_table_cost() -> int:
	return level_data().table_base_cost * tables_owned()


## Tables allowed now (the Grand Restaurant's Café tables wait for the Café).
func table_limit() -> int:
	var cap: int = level_data().table_cap
	if restaurant_level >= MAX_RESTAURANT_LEVEL and cafe_step < 1:
		cap -= CAFE_TABLE_SLOTS
	return cap


func can_buy_table() -> bool:
	return tables_owned() < table_limit() and money >= next_table_cost()


func buy_table() -> bool:
	if not can_buy_table():
		return false
	money -= next_table_cost()
	table_chairs.append(1)  # each new table comes with 1 chair
	seating_changed.emit()
	return true


## Most chairs each table slot can hold (family tables: 6). Set by the game
## when a restaurant loads; empty = use the level's max_chairs_per_table.
var slot_chair_caps: Array[int] = []


func chair_cap(table_index: int) -> int:
	if table_index < slot_chair_caps.size():
		return slot_chair_caps[table_index]
	return level_data().max_chairs_per_table


## Index of the first table that can take another chair, or -1.
func _table_with_room() -> int:
	for i in table_chairs.size():
		if table_chairs[i] < chair_cap(i):
			return i
	return -1


func can_buy_chair() -> bool:
	return _table_with_room() != -1 and money >= level_data().chair_cost


## Chairs for one particular table (the one the manager walked up to).
func can_buy_chair_at(i: int) -> bool:
	return i >= 0 and i < table_chairs.size() and table_chairs[i] < chair_cap(i) \
		and money >= level_data().chair_cost


func buy_chair_at(i: int) -> bool:
	if not can_buy_chair_at(i):
		return false
	money -= level_data().chair_cost
	table_chairs[i] += 1
	seating_changed.emit()
	return true


func buy_chair() -> bool:
	if not can_buy_chair():
		return false
	money -= level_data().chair_cost
	table_chairs[_table_with_room()] += 1
	seating_changed.emit()
	return true


# --- Café (Restaurant Level 5) -------------------------------------------------

## Dishes on the menu right now (restaurant + bought Café recipes).
func current_menu() -> Array:
	return Kitchen.menu(restaurant_level, cafe_step)


## Price of the next Café purchase (opening it, then each recipe), 0 when done.
func next_cafe_cost() -> int:
	if cafe_step >= Kitchen.CAFE_STEPS:
		return 0
	if cafe_step == 0:
		return Kitchen.CAFE_UNLOCK_COST
	return Kitchen.CAFE_STEP_COST[cafe_step + 1]


func can_buy_cafe_step() -> bool:
	return restaurant_level >= MAX_RESTAURANT_LEVEL and cafe_step < Kitchen.CAFE_STEPS \
		and money >= next_cafe_cost()


## Opens the Café, or adds the next recipe(s) to its menu.
func buy_cafe_step() -> bool:
	if not can_buy_cafe_step():
		return false
	money -= next_cafe_cost()
	cafe_step += 1
	cafe_changed.emit(cafe_step)
	stats_changed.emit()
	return true


## Total EXP earned (all levels so far) and the total needed to reach max level.
func total_exp() -> int:
	var n := player_exp
	for i in player_level - 1:
		n += Progression.EXP_TO_NEXT[i]
	return n


func total_exp_to_max() -> int:
	var n := 0
	for e in Progression.EXP_TO_NEXT:
		n += e
	return n


# --- Today's Special (Restaurant Level 1) -----------------------------------------

## True while customers only order Today's Special.
func special_active() -> bool:
	return restaurant_level < SPECIAL_UNTIL_LEVEL


## Picks the next dish on the menu as Today's Special (cycles).
func next_special() -> void:
	var menu: Array = Kitchen.menu(restaurant_level, 0)
	if menu.is_empty():
		return
	var i := menu.find(todays_special)
	todays_special = menu[(i + 1) % menu.size()]
	special_changed.emit(todays_special)
