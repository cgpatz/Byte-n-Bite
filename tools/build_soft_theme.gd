extends SceneTree
## "Soft" UI look (Nov 30 redesign, draft 4 in the game's own colours):
## dark-wood rounded panels, cream text, gold for the one main button.
## Rewrites these styles in assets/ui/game_theme.tres (all flat, no art, so they
## are easy to edit in Godot: double-click the theme, pick a type):
##   Button (default), WoodPanel, WoodPlank, StartButton, LineEdit, HSlider,
##   PaperPanel, PaperButton, PaperButtonGold, PaperIconButton(Gold), PaperKeyChip,
##   SoftCard (new: a lighter box inside a panel), SoftChip (new: pill).
## The old wood/paper theme is kept as assets/ui/game_theme_wood_backup.tres.
##   godot --headless --path . --script res://tools/build_soft_theme.gd

const PATH := "res://assets/ui/game_theme.tres"
const BACKUP := "res://assets/ui/game_theme_wood_backup.tres"

const PANEL := Color(0.169, 0.110, 0.075, 0.94)   # #2b1c13
const BTN := Color("45352b")
const BTN_HOVER := Color("57453a")
const BTN_PRESSED := Color("3a2c23")
const CREAM := Color("f6ecd7")
const SOFT := Color("c9b08a")
const GOLD := Color("f2c14e")
const GOLD_HOVER := Color("f7cf6a")
const GOLD_PRESSED := Color("d9a83a")
const DARK := Color("2a1c13")

var t: Theme


func _init() -> void:
	t = load(PATH)
	if not FileAccess.file_exists(ProjectSettings.globalize_path(BACKUP)):
		ResourceSaver.save(t.duplicate(true), BACKUP)
	var bold: Font = load("res://assets/fonts/DejaVuSans-Bold.ttf")
	var regular: Font = load("res://assets/fonts/DejaVuSans.ttf")

	# Panels
	for name in ["WoodPanel", "PaperPanel"]:
		t.set_type_variation(name, "PanelContainer")
		t.set_stylebox("panel", name, flat(PANEL, 20, Vector4(32, 28, 32, 28), true))
	t.set_type_variation("WoodPlank", "PanelContainer")
	t.set_stylebox("panel", "WoodPlank", flat(PANEL, 30, Vector4(20, 10, 20, 10), true))
	t.set_type_variation("SoftCard", "PanelContainer")
	t.set_stylebox("panel", "SoftCard", flat(Color(CREAM, 0.08), 16, Vector4(20, 16, 20, 16)))
	t.set_type_variation("SoftChip", "PanelContainer")
	t.set_stylebox("panel", "SoftChip", flat(PANEL, 30, Vector4(18, 8, 18, 8), true))
	t.set_type_variation("PaperKeyChip", "PanelContainer")
	t.set_stylebox("panel", "PaperKeyChip", flat(Color(CREAM, 0.14), 6, Vector4(8, 1, 8, 1)))

	# Buttons: default + PaperButton are the same normal button; gold = the one main action
	for name in ["Button", "PaperButton"]:
		button(name, BTN, BTN_HOVER, BTN_PRESSED, CREAM, 14, Vector4(22, 10, 22, 10))
	for name in ["PaperButtonGold", "StartButton"]:
		if name == "StartButton":
			t.set_type_variation(name, "Button")
		button(name, GOLD, GOLD_HOVER, GOLD_PRESSED, DARK, 14, Vector4(24, 10, 24, 10))
	button("PaperIconButton", BTN, BTN_HOVER, BTN_PRESSED, CREAM, 18, Vector4(10, 10, 10, 10))
	button("PaperIconButtonGold", GOLD, GOLD_HOVER, GOLD_PRESSED, DARK, 18, Vector4(10, 10, 10, 10))
	for name in ["Button", "PaperButton", "PaperButtonGold", "StartButton", "PaperIconButton", "PaperIconButtonGold"]:
		t.set_constant("outline_size", name, 0)
		t.set_font("font", name, bold)
	t.set_font_size("font_size", "Button", 22)
	t.set_font_size("font_size", "PaperButton", 20)
	t.set_font_size("font_size", "PaperButtonGold", 20)
	t.set_font_size("font_size", "StartButton", 26)
	t.set_constant("h_separation", "Button", 10)

	# Text
	t.set_color("font_color", "Label", CREAM)
	t.set_constant("outline_size", "Label", 0)
	t.set_color("font_color", "HeaderLabel", CREAM)
	t.set_constant("outline_size", "HeaderLabel", 0)
	t.set_font_size("font_size", "HeaderLabel", 40)
	t.set_font("font", "HeaderLabel", bold)
	for c in ["font_color", "font_hover_color", "font_pressed_color"]:
		t.set_color(c, "CheckBox", CREAM)
	t.set_constant("outline_size", "CheckBox", 0)

	# Fields and sliders
	var field := flat(Color(0, 0, 0, 0.3), 12, Vector4(16, 10, 16, 10))
	var field_focus := field.duplicate()
	field_focus.set_border_width_all(3)
	field_focus.border_color = GOLD
	t.set_stylebox("normal", "LineEdit", field)
	t.set_stylebox("focus", "LineEdit", field_focus)
	t.set_color("font_color", "LineEdit", CREAM)
	t.set_color("font_placeholder_color", "LineEdit", Color(SOFT, 0.7))
	t.set_color("caret_color", "LineEdit", GOLD)
	t.set_font("font", "LineEdit", regular)
	var track := flat(Color(CREAM, 0.15), 6, Vector4(0, 6, 0, 6))
	var fill := flat(GOLD, 6, Vector4(0, 6, 0, 6))
	t.set_stylebox("slider", "HSlider", track)
	t.set_stylebox("grabber_area", "HSlider", fill)
	t.set_stylebox("grabber_area_highlight", "HSlider", fill)

	print("theme saved: ", ResourceSaver.save(t, PATH) == OK)
	quit()


func flat(c: Color, r: int, pad: Vector4, shadow := false) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = c
	s.set_corner_radius_all(r)
	s.content_margin_left = pad.x
	s.content_margin_top = pad.y
	s.content_margin_right = pad.z
	s.content_margin_bottom = pad.w
	s.anti_aliasing = true
	if shadow:
		s.shadow_color = Color(0, 0, 0, 0.35)
		s.shadow_size = 10
		s.shadow_offset = Vector2(0, 6)
	return s


func button(name: String, n: Color, h: Color, p: Color, text: Color, r: int, pad: Vector4) -> void:
	t.set_stylebox("normal", name, flat(n, r, pad))
	t.set_stylebox("hover", name, flat(h, r, pad))
	t.set_stylebox("pressed", name, flat(p, r, pad))
	t.set_stylebox("hover_pressed", name, flat(p, r, pad))
	var off := flat(Color(n, 0.4), r, pad)
	t.set_stylebox("disabled", name, off)
	var ring := StyleBoxFlat.new()
	ring.draw_center = false
	ring.set_border_width_all(3)
	ring.border_color = Color(GOLD, 0.9) if n != GOLD else Color(CREAM, 0.9)
	ring.set_corner_radius_all(r + 2)
	ring.set_expand_margin_all(3)
	t.set_stylebox("focus", name, ring)
	for c in ["font_color", "font_hover_color", "font_focus_color", "font_hover_pressed_color", "font_pressed_color"]:
		t.set_color(c, name, text)
	t.set_color("font_disabled_color", name, Color(text, 0.45))
	t.set_color("icon_normal_color", name, Color.WHITE)
