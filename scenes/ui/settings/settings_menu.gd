extends Control
## Settings overlay. Opened from the main menu (and later the pause menu).
## Changes apply live and are saved when the panel closes.

signal closed

@onready var master_slider: HSlider = %MasterSlider
@onready var music_slider: HSlider = %MusicSlider
@onready var sfx_slider: HSlider = %SfxSlider
@onready var fullscreen_check: CheckBox = %FullscreenCheck
@onready var hide_run_check: CheckBox = get_node_or_null("%HideOnRunCheck")
@onready var code_size_slider: HSlider = %CodeSizeSlider
@onready var code_size_value: Label = %CodeSizeValue
@onready var code_preview: Label = %CodePreview
@onready var back_button: Button = %BackButton


func _ready() -> void:
	var s = SettingsManager
	master_slider.value = s.master_volume
	music_slider.value = s.music_volume
	sfx_slider.value = s.sfx_volume
	fullscreen_check.button_pressed = s.fullscreen
	code_size_slider.value = s.code_font_size
	_update_code_preview()

	master_slider.value_changed.connect(_on_master_changed)
	music_slider.value_changed.connect(_on_music_changed)
	sfx_slider.value_changed.connect(_on_sfx_changed)
	fullscreen_check.toggled.connect(_on_fullscreen_toggled)
	if hide_run_check:
		hide_run_check.button_pressed = s.hide_editor_on_run
		hide_run_check.text = "On" if s.hide_editor_on_run else "Off"
		hide_run_check.toggled.connect(func(on: bool):
			SettingsManager.hide_editor_on_run = on
			SettingsManager.save_settings()
			hide_run_check.text = "On" if on else "Off")
	code_size_slider.value_changed.connect(_on_code_size_changed)
	back_button.pressed.connect(close)

	_add_opacity_row()
	_add_value_labels()
	_bigger_checkbox()
	_update_fullscreen_text()
	master_slider.grab_focus()


# --- UI/UX: every slider shows its value, and all sliders line up -------------

var _value_labels := {}


## Puts a "%" value after each volume slider (like Code Text Size has), so all
## four rows read the same way and the sliders share one width and left edge.
## Editor Opacity (the button left the editor header in the soft UI): how much
## of the kitchen shows through the code editor. 100% = solid.
func _add_opacity_row() -> void:
	var grid := code_size_slider.get_parent().get_parent()
	if grid == null or grid.get_node_or_null("OpacityLabel"):
		return
	var at := code_size_slider.get_parent().get_index() + 1
	var l := Label.new()
	l.name = "OpacityLabel"
	l.text = "Editor Opacity"
	grid.add_child(l)
	grid.move_child(l, at)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 16)
	grid.add_child(row)
	grid.move_child(row, at + 1)
	var sl := HSlider.new()
	sl.min_value = 0.3
	sl.max_value = 1.0
	sl.step = 0.05
	sl.value = SettingsManager.code_opacity
	sl.custom_minimum_size = code_size_slider.custom_minimum_size
	sl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sl.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(sl)
	var v := Label.new()
	v.custom_minimum_size = code_size_value.custom_minimum_size
	v.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	v.text = "%d%%" % roundi(sl.value * 100)
	row.add_child(v)
	sl.value_changed.connect(func(x: float):
		SettingsManager.code_opacity = x
		v.text = "%d%%" % roundi(x * 100)
		SettingsManager.changed.emit())


func _add_value_labels() -> void:
	var w := code_size_slider.custom_minimum_size.x
	for sl: HSlider in [master_slider, music_slider, sfx_slider]:
		var row := HBoxContainer.new()
		row.size_flags_horizontal = sl.size_flags_horizontal
		var grid := sl.get_parent()
		grid.add_child(row)
		grid.move_child(row, sl.get_index())
		sl.reparent(row)
		sl.custom_minimum_size.x = w
		sl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var v := Label.new()
		v.custom_minimum_size = code_size_value.custom_minimum_size
		v.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		row.add_child(v)
		_value_labels[sl] = v
		sl.value_changed.connect(func(_x): _show_value(sl))
		_show_value(sl)


func _show_value(sl: HSlider) -> void:
	var span := sl.max_value - sl.min_value
	_value_labels[sl].text = "%d%%" % roundi((sl.value - sl.min_value) / span * 100.0) if span > 0 else ""


## The default check box is 16 px: draw it 2x so it's easy to see and click.
func _bigger_checkbox() -> void:
	for k in ["checked", "unchecked"]:
		var t: Texture2D = fullscreen_check.get_theme_icon(k)
		if t == null:
			continue
		var img := t.get_image()
		if img == null:
			continue
		if img.is_compressed():
			img.decompress()
		img.resize(img.get_width() * 2, img.get_height() * 2, Image.INTERPOLATE_NEAREST)
		fullscreen_check.add_theme_icon_override(k, ImageTexture.create_from_image(img))


## The label says the current state (it used to say "On" even when off).
func _update_fullscreen_text() -> void:
	fullscreen_check.text = "On" if fullscreen_check.button_pressed else "Off"


func _on_master_changed(v: float) -> void:
	SettingsManager.master_volume = v
	SettingsManager.apply()


func _on_music_changed(v: float) -> void:
	SettingsManager.music_volume = v
	SettingsManager.apply()


func _on_sfx_changed(v: float) -> void:
	SettingsManager.sfx_volume = v
	SettingsManager.apply()


func _on_fullscreen_toggled(on: bool) -> void:
	SettingsManager.fullscreen = on
	SettingsManager.apply()
	_update_fullscreen_text()


func _on_code_size_changed(v: float) -> void:
	SettingsManager.code_font_size = int(v)
	_update_code_preview()


func _update_code_preview() -> void:
	code_size_value.text = str(SettingsManager.code_font_size)
	code_preview.add_theme_font_size_override("font_size", SettingsManager.code_font_size)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		close()


func close() -> void:
	SettingsManager.save_settings()
	closed.emit()
	queue_free()

