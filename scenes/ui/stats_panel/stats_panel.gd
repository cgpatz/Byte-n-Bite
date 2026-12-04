extends "res://scenes/ui/common/art_window.gd"
## Player stats (Tab): the manager's profile card and a ledger of how many of
## each dish has been served. Counts are kept in GameState and saved with the game.
## Art: assets/ui/windows/stats/ (ledger, profile_card, portrait_frame, stat_tile,
## exp_bar_empty/full, stall_icon, title_paper) + recipe_book coin/lock/dish art.

const Kitchen := preload("res://systems/kitchen/kitchen_rules.gd")
const PixelArt := preload("res://scenes/art/pixel_art.gd")
const Progression := preload("res://data/progression/progression.gd")

## The Staff page's Upgrade button was pressed (Game shows the confirm pop-up).
signal staff_upgrade_requested(staff_name: String)

const LEDGER := Vector2(712, 184)
## Ledger rows line up with the ruled lines in ledger.png (art px 16, 30, 44 …).
const FIRST_ROW_Y := 16 * 4
const ROW_H := 14 * 4

var _portrait: TextureRect
var _name: Label
var _manager: Label
var _level: Label
var _exp_text: Label
var _exp_fill: Control
var _restaurant: Label
var _restaurant_name: Label
var _served_total: Label
var _coins_total: Label
var _rows: Control
var _total_exp: Label
var _page := 0
var _page_buttons: Array[Button] = []
const PAGES := ["Restaurant", "Café Drinks", "Café Pastries", "Staff"]
const STAFF_PAGE := 3
## Ledger column headers per page: dishes, or staff.
const DISH_HEADERS := ["Dish", "Served", "Price", "Earned"]
const STAFF_HEADERS := ["Staff", "Bonuses", "Level", "Upgrade"]
var _headers: Array[Label] = []


func _build() -> void:
	Art.panel(frame, "library/board.png", Rect2(152, 40, 1616, 1000), [6, 6, 6, 6], true)
	add_title_card("stats/title_paper.png", "Stats", Vector2(184, 64))
	add_close_button(Vector2(1592, 52))
	close_button.custom_minimum_size = Vector2(152, 56)
	close_button.size = Vector2(152, 56)

	# Profile card.
	Art.panel(frame, "stats/profile_card.png", Rect2(184, 184, 496, 832), [2, 2, 4, 4])
	Art.image(frame, "library/pin_red.png", Vector2(418, 174))
	Art.image(frame, "stats/portrait_frame.png", Vector2(348, 216))
	var window := Control.new()       # inside of the frame (art px 4..36 × 4..50)
	window.clip_contents = true
	window.position = Vector2(364, 232)
	window.size = Vector2(128, 168)
	window.mouse_filter = Control.MOUSE_FILTER_IGNORE
	frame.add_child(window)
	_portrait = TextureRect.new()
	_portrait.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_portrait.mouse_filter = Control.MOUSE_FILTER_IGNORE
	window.add_child(_portrait)
	_name = Art.label(frame, "", Vector2(200, 436), 34, Art.SOFT_TEXT, false, 456, HORIZONTAL_ALIGNMENT_CENTER, Art.serif())
	_manager = Art.label(frame, "", Vector2(200, 478), 20, Art.SOFT_MUTED, false, 456, HORIZONTAL_ALIGNMENT_CENTER)
	Art.panel(frame, "recipe_book/badge_level.png", Rect2(340, 514, 176, 44), [2, 2, 2, 2])
	_level = Art.label(frame, "", Vector2(340, 518), 24, Art.CREAM, true, 176, HORIZONTAL_ALIGNMENT_CENTER)
	Art.label(frame, "EXP", Vector2(228, 566), 19, Art.SOFT_HEAD, true)
	_exp_text = Art.label(frame, "", Vector2(428, 566), 19, Art.SOFT_TEXT, true, 200, HORIZONTAL_ALIGNMENT_RIGHT)
	Art.image(frame, "stats/exp_bar_empty.png", Vector2(228, 600))
	_exp_fill = Control.new()
	_exp_fill.clip_contents = true
	_exp_fill.position = Vector2(228, 600)
	_exp_fill.size = Vector2(0, 28)
	_exp_fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	frame.add_child(_exp_fill)
	Art.image(_exp_fill, "stats/exp_bar_full.png", Vector2.ZERO)
	_total_exp = Art.label(frame, "", Vector2(228, 634), 18, Art.SOFT_MUTED, false, 400, HORIZONTAL_ALIGNMENT_RIGHT)
	Art.image(frame, "stats/stall_icon.png", Vector2(224, 668))
	_restaurant = Art.label(frame, "", Vector2(282, 664), 22, Art.SOFT_TEXT, true)
	_restaurant_name = Art.label(frame, "", Vector2(282, 698), 20, Art.SOFT_MUTED)
	_served_total = _stat_tile(Vector2(220, 748), "dishes served", true)
	_coins_total = _stat_tile(Vector2(444, 748), "coins earned", false)
	_build_change_look()

	# Ledger pages: restaurant dishes, Café drinks, Café pastries.
	for i in PAGES.size():
		# Tabs sit in the title row, left of Close (no overlap); placed in _place_tabs().
		var b := Art.button(frame, PAGES[i], Rect2(712 + i * 212, 56, 200, 56), false, 20)
		b.pressed.connect(func():
			_page = i
			_refresh())
		_page_buttons.append(b)
	# Ledger of dishes.
	Art.image(frame, "stats/ledger.png", LEDGER)
	_headers.append(Art.label(frame, "Dish", LEDGER + Vector2(68, 18), 22, Art.CREAM, true))
	_headers.append(Art.label(frame, "Served", LEDGER + Vector2(536, 18), 22, Art.CREAM, true, 200, HORIZONTAL_ALIGNMENT_CENTER))
	_headers.append(Art.label(frame, "Price", LEDGER + Vector2(764, 18), 22, Art.CREAM, true, 150, HORIZONTAL_ALIGNMENT_CENTER))
	_headers.append(Art.label(frame, "Earned", LEDGER + Vector2(886, 18), 22, Art.CREAM, true, 120, HORIZONTAL_ALIGNMENT_CENTER))
	_rows = Control.new()
	_rows.position = LEDGER
	_rows.mouse_filter = Control.MOUSE_FILTER_IGNORE
	frame.add_child(_rows)
	GameState.stats_changed.connect(_on_stats_changed)
	GameState.staff_upgraded.connect(func(_n, _l, _s): _on_stats_changed())
	GameState.money_changed.connect(func(_m):
		if _page == STAFF_PAGE:
			_on_stats_changed())


func _stat_tile(pos: Vector2, caption: String, dish_icon: bool) -> Label:
	Art.image(frame, "stats/stat_tile.png", pos)
	var icon := TextureRect.new()
	icon.texture = Art.dish_art("EGGSILOG") if dish_icon else Art.tex("recipe_book/coin.png")
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	icon.position = pos + Vector2(70, 12)
	icon.size = Vector2(56, 40)
	frame.add_child(icon)
	var value := Art.label(frame, "0", pos + Vector2(0, 52), 44, Art.GOLD, false, 192, HORIZONTAL_ALIGNMENT_CENTER, Art.serif())
	Art.label(frame, caption, pos + Vector2(0, 118), 18, Art.CREAM, false, 192, HORIZONTAL_ALIGNMENT_CENTER)
	return value


func _on_stats_changed() -> void:
	if visible:
		_refresh()


## The Café tabs only show once the Café exists; the visible tabs are packed
## from the left of the ledger.
func _place_tabs() -> void:
	var x := 712.0
	for i in _page_buttons.size():
		var b: Button = _page_buttons[i]
		var cafe_tab: bool = String(PAGES[i]).begins_with("Café")
		b.visible = not cafe_tab or GameState.cafe_step > 0
		if not b.visible:
			if _page == i:
				_page = 0
			continue
		b.position = Vector2(x, 56)
		x += 212.0


func _refresh() -> void:
	var gs = GameState
	# Profile.
	_name.text = gs.game_name if gs.game_name != "" else "Untitled game"
	_manager.text = "Manager: %s" % (gs.manager_name if gs.manager_name != "" else "Manager")
	_level.text = "Lv %d" % gs.player_level
	var need: int = gs.exp_needed()
	_exp_text.text = ("%d / %d" % [gs.player_exp, need]) if need > 0 else "MAX"
	if need <= 0:
		_exp_text.text = "%d / %d (max)" % [gs.total_exp(), gs.total_exp_to_max()]
	_total_exp.text = "Total EXP earned: %d / %d" % [gs.total_exp(), gs.total_exp_to_max()]
	var ratio := 1.0 if need <= 0 else clampf(float(gs.player_exp) / need, 0.0, 1.0)
	_exp_fill.size.x = roundf(400 * ratio / 4.0) * 4.0
	_restaurant.text = "Restaurant Lv %d" % gs.restaurant_level
	_restaurant_name.text = gs.level_data().display_name
	_served_total.text = str(gs.total_dishes_served())
	_coins_total.text = str(gs.coins_from_sales)
	_show_portrait()
	# Ledger rows.
	for c in _rows.get_children():
		c.queue_free()
	_place_tabs()
	for i in _page_buttons.size():
		Art.set_button_look(_page_buttons[i], i == _page, 20)
	var heads: Array = STAFF_HEADERS if _page == STAFF_PAGE else DISH_HEADERS
	var staff_page := _page == STAFF_PAGE
	for i in _headers.size():
		_headers[i].text = heads[i]
	_headers[1].position.x = LEDGER.x + (200.0 if staff_page else 536.0)
	_headers[1].horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT if staff_page else HORIZONTAL_ALIGNMENT_CENTER
	_headers[2].position.x = LEDGER.x + (695.0 if staff_page else 764.0)
	if _page == STAFF_PAGE:
		var roster: Array = GameState.staff_roster()
		for i in roster.size():
			_add_staff_row(i, roster[i])
		var tip := Label.new()
		_rows.add_child(tip)
		tip.position = Vector2(68, FIRST_ROW_Y + roster.size() * ROW_H + 14)
		tip.size = Vector2(900, 0)
		tip.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		tip.add_theme_font_size_override("font_size", 22)
		tip.add_theme_color_override("font_color", Art.SOFT_MUTED)
		tip.add_theme_constant_override("outline_size", 0)
		tip.text = "Each level: +6% walking speed, 5% faster work, +3% coins on dishes they serve. At Lv 10 pick a role: Chef (cooks faster), Barista (Café brewing faster), Cashier (+20% coins) or Waiter (walks faster, customers wait longer). Upgrade staff here with the button on their row."
		return
	var keys: Array = Kitchen.restaurant_menu()
	if _page > 0:
		keys = []
		for d in Kitchen.cafe_menu():
			if Kitchen.DISHES[d].kind == ("drink" if _page == 1 else "pastry"):
				keys.append(d)
	for i in keys.size():
		_add_row(i, keys[i])


func _add_row(i: int, dish: String) -> void:
	var d: Dictionary = Kitchen.DISHES[dish]
	var y := FIRST_ROW_Y + i * ROW_H
	var row := Control.new()
	row.position = Vector2(0, y)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_rows.add_child(row)
	var locked := Kitchen.available(dish, GameState.restaurant_level, GameState.cafe_step) != ""
	var ty := 12.0
	if locked:
		Art.image(row, "recipe_book/lock.png", Vector2(16, 10))
		Art.label(row, d.title, Vector2(68, ty), 22, Art.SOFT_LOCKED)
		var badge := Panel.new()
		var st := StyleBoxFlat.new()
		st.bg_color = Color("2a1d15")
		st.border_color = Color("57453a")
		st.set_border_width_all(4)
		st.shadow_color = Color(0.62, 0.52, 0.42, 0.6)
		st.shadow_offset = Vector2(0, 4)
		badge.add_theme_stylebox_override("panel", st)
		badge.position = Vector2(516, 8)
		badge.size = Vector2(240, 36)
		badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_child(badge)
		var tag := "Restaurant Lv %d" % d.level
		if d.has("cafe") and GameState.restaurant_level >= d.level:
			tag = "Café locked" if GameState.cafe_step < 1 else "Café set %d" % d.cafe
		Art.label(row, tag, Vector2(516, 13), 17, Art.SOFT_MUTED, true, 240, HORIZONTAL_ALIGNMENT_CENTER)
		Art.label(row, str(d.price), Vector2(764, ty), 22, Art.SOFT_LOCKED, false, 150, HORIZONTAL_ALIGNMENT_CENTER)
		Art.label(row, "–", Vector2(886, ty), 22, Art.SOFT_LOCKED, false, 120, HORIZONTAL_ALIGNMENT_CENTER)
		return
	var count := int(GameState.dishes_served.get(dish, 0))
	var icon := TextureRect.new()
	icon.texture = Art.dish_art(dish)
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	icon.position = Vector2(6, 4)
	icon.size = Vector2(52, 44)
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(icon)
	Art.label(row, d.title, Vector2(68, ty), 22, Art.SOFT_TEXT, true)
	Art.label(row, str(count), Vector2(536, ty - 2), 25, Art.SOFT_TEXT, true, 200, HORIZONTAL_ALIGNMENT_CENTER)
	Art.image(row, "recipe_book/coin.png", Vector2(784, 10))
	Art.label(row, str(d.price), Vector2(828, ty), 22, Art.SOFT_TEXT, true)
	Art.label(row, str(count * int(d.price)), Vector2(886, ty), 22, Art.SOFT_TEXT, true, 120, HORIZONTAL_ALIGNMENT_CENTER)


## One staff member on the Staff page: name, bonuses, level, Upgrade button.
func _add_staff_row(i: int, entry: Dictionary) -> void:
	var n: String = entry.name
	var lv: int = GameState.staff_level(n)
	var spec: String = GameState.staff_spec(n)
	var row := Control.new()
	row.position = Vector2(0, FIRST_ROW_Y + i * ROW_H)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_rows.add_child(row)
	var dot := ColorRect.new()
	dot.color = entry.get("color", Color.WHITE)
	dot.position = Vector2(26, 16)
	dot.size = Vector2(20, 20)
	dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(dot)
	Art.label(row, n, Vector2(68, 12), 24, Art.SOFT_TEXT, true, 130)
	var perks := "no bonus yet" if lv <= 1 and spec == "" else Progression.staff_perks_text(lv, spec) \
		.replace("walking speed", "walk").replace(" faster work", " work").replace(" coins per dish", " coins")
	Art.label(row, perks, Vector2(200, 13), 21, Art.SOFT_MUTED, false, 500)
	Art.label(row, "Lv %d%s" % [lv, (" " + spec) if spec != "" else ""], Vector2(690, 12), 24,
		Art.SOFT_HEAD if lv >= Progression.MAX_STAFF_LEVEL else Art.SOFT_TEXT, true, 160, HORIZONTAL_ALIGNMENT_CENTER)
	var cost: int = GameState.staff_upgrade_cost(n)
	var block: String = GameState.staff_upgrade_block(n)
	var label := "Max" if cost <= 0 else ("Mgr Lv %d" % (lv + 1) if block != "" else ("FREE" if GameState.free_staff_upgrades > 0 else "%d" % cost))
	var b := Art.button(row, label, Rect2(842, 4, 170, 48), cost > 0 and block == "" and GameState.can_upgrade_staff(n), 19)
	b.focus_mode = Control.FOCUS_NONE
	b.disabled = cost <= 0 or block != ""
	b.tooltip_text = block if block != "" else ("Upgrade %s to Lv %d for %d coins" % [n, lv + 1, cost] if cost > 0 else "Max level")
	b.pressed.connect(func(): staff_upgrade_requested.emit(n))


## The manager's picture: first frame (standing, facing down) of manager art.
func _show_portrait() -> void:
	var tex: Texture2D = GameState.manager_texture(GameState.manager_look)
	if tex == null:
		_portrait.texture = null
		return
	var frame_tex: Texture2D = tex
	if int(tex.get_height()) % 4 == 0 and int(tex.get_width()) == PixelArt.FRAME_WIDTH * 4:
		var at := AtlasTexture.new()
		at.atlas = tex
		at.region = Rect2(0, 0, PixelArt.FRAME_WIDTH, tex.get_height() / 4.0)
		frame_tex = at
	var s := frame_tex.get_size()
	var k := maxf(1.0, floorf(minf(128.0 / s.x, 184.0 / s.y)))
	_portrait.texture = frame_tex
	_portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_portrait.stretch_mode = TextureRect.STRETCH_SCALE
	_portrait.size = s * k
	_portrait.position = Vector2((128 - s.x * k) / 2.0, 168 - s.y * k + 16)



# --- Change look: pick another manager character (free, any time) -------------------

const Paper := preload("res://scenes/ui/common/paper.gd")
var _look_pop: PanelContainer
var _look_pick := ""
var _hat_pick := false
var _look_pics: Array = []   # [TextureRect, look]
var _look_btns: Array[Button] = []
var _look_use: Button


func _build_change_look() -> void:
	# Under the two stat tiles, full width of the card (it used to squeeze in
	# beside the portrait frame).
	var b := Art.button(frame, "Change look", Rect2(220, 936, 424, 56), false, 20)
	b.tooltip_text = "Pick another manager character (free, any time)"
	b.pressed.connect(_open_look_picker)


func _open_look_picker() -> void:
	if is_instance_valid(_look_pop):
		_look_pop.queue_free()
	_look_pick = GameState.manager_look
	_hat_pick = GameState.manager_hat and GameState.hat_unlocked()
	_look_pics.clear()
	_look_btns.clear()
	_look_pop = PanelContainer.new()
	_look_pop.add_theme_stylebox_override("panel", Paper.panel(Vector4(36, 44, 36, 28)))
	_look_pop.position = Vector2(560, 290)
	frame.add_child(_look_pop)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 18)
	_look_pop.add_child(v)
	v.add_child(Paper.label("Change look", 36, Paper.RED, true))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	v.add_child(row)
	for entry in GameState.MANAGER_LOOKS:
		var look: String = entry[0]
		var b := Paper.button("", false, 20)
		b.custom_minimum_size = Vector2(150, 200)
		b.set_meta("look", look)
		var col := VBoxContainer.new()
		col.mouse_filter = Control.MOUSE_FILTER_IGNORE
		col.set_anchors_preset(Control.PRESET_FULL_RECT)
		col.alignment = BoxContainer.ALIGNMENT_CENTER
		b.add_child(col)
		var pic := TextureRect.new()
		_look_pics.append([pic, look])
		pic.custom_minimum_size = Vector2(80, 120)
		pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		pic.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
		col.add_child(pic)
		var l := Paper.label(entry[1], 22, Paper.INK, true)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		col.add_child(l)
		b.pressed.connect(func():
			_look_pick = look
			_paint_looks())
		row.add_child(b)
		_look_btns.append(b)
	# Manager Lv 10 reward: the chef hat (works with every look).
	var hat := CheckBox.new()
	hat.text = "Chef hat" if GameState.hat_unlocked() else "Chef hat: unlocks at Manager Lv %d (you're Lv %d)" % [GameState.HAT_LEVEL, GameState.player_level]
	hat.disabled = not GameState.hat_unlocked()
	hat.button_pressed = _hat_pick
	hat.add_theme_font_size_override("font_size", 22)
	hat.toggled.connect(func(on: bool):
		_hat_pick = on
		_paint_looks())
	v.add_child(hat)
	var foot := HBoxContainer.new()
	foot.alignment = BoxContainer.ALIGNMENT_END
	foot.add_theme_constant_override("separation", 12)
	v.add_child(foot)
	var cancel := Paper.button("Cancel", false, 22)
	cancel.custom_minimum_size = Vector2(150, 60)
	cancel.pressed.connect(func(): _look_pop.queue_free())
	foot.add_child(cancel)
	_look_use = Paper.button("Use", true, 22)
	_look_use.custom_minimum_size = Vector2(200, 60)
	_look_use.pressed.connect(_use_look)
	foot.add_child(_look_use)
	_paint_looks()


func _paint_looks() -> void:
	for pair in _look_pics:
		var sheet: Texture2D = GameState.manager_texture(pair[1], 1 if _hat_pick else 0)
		var at := AtlasTexture.new()
		at.atlas = sheet
		at.region = Rect2(0, 0, 16, sheet.get_height() / 4.0)
		(pair[0] as TextureRect).texture = at
	var label := ""
	for b in _look_btns:
		var on: bool = b.get_meta("look") == _look_pick
		Paper.style_button(b, on, 20)
		if on:
			for e in GameState.MANAGER_LOOKS:
				if e[0] == _look_pick:
					label = e[1]
	_look_use.text = "Use %s" % label


func _use_look() -> void:
	GameState.manager_look = _look_pick
	GameState.manager_hat = _hat_pick
	var g := get_tree().get_first_node_in_group("game_root")
	if g and g.get("manager") and g.manager.has_method("apply_look"):
		g.manager.apply_look()
	_show_portrait()
	_look_pop.queue_free()
	GameState.save_now()
