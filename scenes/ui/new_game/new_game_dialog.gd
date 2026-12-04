extends Control
## New Game on ONE screen (UI phase 2): names and C experience on the left,
## the manager cards on the right, Start at the bottom. (It used to be 3 steps;
## the three pages from NewGame.tscn are simply placed side by side.) The LAYOUT and LOOK live in NewGame.tscn and the project theme
## (WoodPanel, HeaderLabel, StartButton = the chosen card); this script only
## switches pages, fills the manager cards and checks the names.

signal confirmed(game_name: String, manager_name: String, new_to_c: bool, look: String)
signal closed

const MAX_LEN := 20
const STEP_NAMES := ["Names", "Your manager", "C experience"]
const EXP_HINTS := {
	true: "Chef Miso teaches you step by step: a guided tour, then small coding quests.",
	false: "A quick tour only. Chef Miso's C quests wait in your Quest Log (G).",
}

@onready var game_name_edit: LineEdit = %GameNameEdit
@onready var manager_name_edit: LineEdit = %ManagerNameEdit
@onready var error_label: Label = %ErrorLabel
@onready var start_button: Button = %StartButton   # "Next", then "Start" on the last step
@onready var back_button: Button = %BackButton
@onready var close_button: Button = %CloseButton
@onready var marker: HBoxContainer = %StepMarker
@onready var step_label: Label = %StepLabel
@onready var look_grid: GridContainer = %LookGrid
@onready var new_to_c_button: Button = %NewToCButton
@onready var know_c_button: Button = %KnowCButton
@onready var exp_hint: Label = %ExpHint
@onready var pages: Array[Control] = [%Page1, %Page2, %Page3]

var step := 0
var _look := "cat"
var _look_buttons: Array[Button] = []
var _new_to_c := true


func _ready() -> void:
	for e: LineEdit in [game_name_edit, manager_name_edit]:
		e.max_length = MAX_LEN
		e.text_changed.connect(func(_t): _refresh())
	manager_name_edit.text_changed.connect(func(t: String):
		game_name_edit.placeholder_text = ("%s's Kitchen" % t.strip_edges()) if t.strip_edges() != "" else "e.g. Chris's Kitchen")
	manager_name_edit.text_submitted.connect(func(_t): game_name_edit.grab_focus())
	game_name_edit.text_submitted.connect(func(_t): _on_next())
	start_button.pressed.connect(_on_next)
	back_button.pressed.connect(_on_back)
	close_button.pressed.connect(close)
	_fill_looks()
	var exp_group := ButtonGroup.new()
	for pair in [[new_to_c_button, true], [know_c_button, false]]:
		var b: Button = pair[0]
		b.button_group = exp_group
		b.button_pressed = pair[1] == _new_to_c
		b.toggled.connect(func(on: bool):
			if on:
				_new_to_c = pair[1]
				exp_hint.text = EXP_HINTS[_new_to_c]
			_paint_choices())
	exp_hint.text = EXP_HINTS[_new_to_c]
	_one_screen()
	_show_step(0)


## Puts the three pages side by side: left = names + C experience, right = manager.
func _one_screen() -> void:
	var holder: Control = pages[0].get_parent()
	var vbox := holder.get_parent()
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 48)
	row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vbox.add_child(row)
	vbox.move_child(row, holder.get_index())
	holder.hide()
	var left := VBoxContainer.new()
	left.add_theme_constant_override("separation", 28)
	left.custom_minimum_size.x = 560
	row.add_child(left)
	for pg in [pages[0], pages[2]]:
		pg.reparent(left)
	pages[1].reparent(row)
	for pg in pages:
		pg.set_anchors_preset(Control.PRESET_TOP_LEFT)
		pg.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		pg.show()
		var gap := pg.get_node_or_null("Gap1")
		if gap:
			gap.custom_minimum_size.y = 4
	(pages[0].get_node("Heading") as Label).text = "Your name and restaurant"
	for b in [new_to_c_button, know_c_button]:
		b.custom_minimum_size.y = 60
	for b in _look_buttons:
		b.custom_minimum_size = Vector2(220, 156)
	marker.hide()
	step_label.text = "Tip: press Enter in the restaurant name box to start."
	var panel := vbox.get_parent() as Control
	panel.custom_minimum_size = Vector2(1460, 0)


## One card per manager look (the first frame of each walk sheet).
func _fill_looks() -> void:
	for c in look_grid.get_children():
		c.queue_free()
	var group := ButtonGroup.new()
	for entry in GameState.MANAGER_LOOKS:
		var look: String = entry[0]
		var b := Button.new()
		b.toggle_mode = true
		b.button_group = group
		b.custom_minimum_size = Vector2(250, 170)
		b.tooltip_text = entry[1]
		b.set_meta("look", look)
		var v := VBoxContainer.new()
		v.mouse_filter = Control.MOUSE_FILTER_IGNORE
		v.set_anchors_preset(Control.PRESET_FULL_RECT)
		v.alignment = BoxContainer.ALIGNMENT_CENTER
		v.add_theme_constant_override("separation", 8)
		b.add_child(v)
		var pic := TextureRect.new()
		var sheet: Texture2D = GameState.manager_texture(look)
		var at := AtlasTexture.new()
		at.atlas = sheet
		at.region = Rect2(0, 0, 16, sheet.get_height() / 4.0)
		pic.texture = at
		pic.custom_minimum_size = Vector2(72, 108)
		pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		pic.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
		v.add_child(pic)
		var l := Label.new()
		l.text = entry[1]
		l.add_theme_font_size_override("font_size", 22)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		v.add_child(l)
		b.button_pressed = look == _look
		b.toggled.connect(func(on: bool):
			if on:
				_look = look
			_paint_choices())
		look_grid.add_child(b)
		_look_buttons.append(b)
	_paint_choices()


## The chosen card uses the gold StartButton style (set in the theme).
func _paint_choices() -> void:
	for b in _look_buttons + [new_to_c_button, know_c_button]:
		if is_instance_valid(b):
			b.theme_type_variation = &"StartButton" if b.button_pressed else &""
			# Card names are child labels: dark on the gold card, cream on wood.
			for l in b.find_children("*", "Label", true, false):
				l.add_theme_color_override("font_color", Color(0.2, 0.11, 0.05) if b.button_pressed else Color(1, 0.93, 0.8))
				l.add_theme_constant_override("outline_size", 0)


func _paint_marker() -> void:
	for c in marker.get_children():
		c.queue_free()
	for i in STEP_NAMES.size():
		if i > 0:
			var line := ColorRect.new()
			line.color = Color(0.55, 0.85, 0.45) if i <= step else Color(0.54, 0.35, 0.2)
			line.custom_minimum_size = Vector2(0, 3)
			line.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			line.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			marker.add_child(line)
		var name_l := Label.new()
		name_l.text = ("✓ " if i < step else "%d · " % (i + 1)) + STEP_NAMES[i]
		name_l.add_theme_font_size_override("font_size", 22)
		var col := Color(0.55, 0.85, 0.45) if i < step else (Color(1, 0.86, 0.52) if i == step else Color(0.95, 0.85, 0.65, 0.7))
		name_l.add_theme_color_override("font_color", col)
		marker.add_child(name_l)


func _show_step(i: int) -> void:
	# One screen: always "step 0" (the name is checked when Start is pressed).
	step = 0
	back_button.text = "Cancel"
	start_button.text = "Start ▸"
	error_label.text = ""
	_refresh()
	if i >= 0:
		manager_name_edit.grab_focus.call_deferred()
	elif step == 1:
		for b in _look_buttons:
			if b.button_pressed:
				b.grab_focus.call_deferred()
	else:
		start_button.grab_focus.call_deferred()


## Next stays disabled until the step is filled in (error prevention).
func _refresh() -> void:
	start_button.disabled = step == 0 and manager_name_edit.text.strip_edges() == ""
	start_button.tooltip_text = "Type your name first" if start_button.disabled else ""


func _on_next() -> void:
	if step == 0:
		if manager_name_edit.text.strip_edges() == "":
			error_label.text = "Please type your name."
			manager_name_edit.grab_focus()
			return
		if game_name_edit.text.strip_edges() == "":
			game_name_edit.text = ("%s's Kitchen" % manager_name_edit.text.strip_edges()).left(MAX_LEN)
	_on_start_pressed()


func _on_back() -> void:
	close()


func _on_start_pressed() -> void:
	var game_name := game_name_edit.text.strip_edges()
	var manager := manager_name_edit.text.strip_edges()
	if manager == "":
		_show_step(0)
		error_label.text = "Please type your name."
		return
	if game_name == "":
		game_name = ("%s's Kitchen" % manager).left(MAX_LEN)
	# A new game starts with the full Quest Log closed (the quest card shows the
	# current quest; G opens the log).
	SettingsManager.goals_open = false
	SettingsManager.save_settings()
	confirmed.emit(game_name, manager, _new_to_c, _look)
	queue_free()


func close() -> void:
	closed.emit()
	queue_free()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		close()
