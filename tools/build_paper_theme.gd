extends SceneTree
## Adds the "Paper Notebook" styles to assets/ui/game_theme.tres so the HUD
## paper panels and buttons can be edited in Godot (double-click the theme):
##   PaperPanel (PanelContainer), PaperButton, PaperButtonGold,
##   PaperIconButton, PaperIconButtonGold (Button), PaperKeyChip (PanelContainer)
## The art is assets/ui/paper_4x/ (the 1x art in assets/design/l1_v2/hud/,
## enlarged 4x so pixels stay crisp). Run again after changing that art:
##   godot --headless --path . --script res://tools/build_paper_theme.gd

const PATH := "res://assets/ui/game_theme.tres"
const DIR := "res://assets/ui/paper_4x/"
const INK := Color("3a2a1e")
const INK_SOFT := Color("6b5442")

var t: Theme


func _init() -> void:
	t = load(PATH)
	var bold: Font = load("res://assets/fonts/DejaVuSans-Bold.ttf")
	# Panel
	t.set_type_variation("PaperPanel", "PanelContainer")
	t.set_stylebox("panel", "PaperPanel", sb("panel_paper_9slice", Vector4(12, 9, 12, 5), Vector4(28, 34, 28, 18)))
	t.set_type_variation("PaperKeyChip", "PanelContainer")
	t.set_stylebox("panel", "PaperKeyChip", sb("key_chip", Vector4(3, 2, 3, 2), Vector4(10, 2, 10, 2)))
	# Text buttons
	for gold in [false, true]:
		var name := "PaperButtonGold" if gold else "PaperButton"
		var base := "text_button_round_gold_" if gold else "text_button_round_"
		var m := Vector4(6, 4, 7, 5)
		var pad := Vector4(18, 6, 22, 12)
		t.set_type_variation(name, "Button")
		t.set_stylebox("normal", name, sb(base + "normal", m, pad))
		t.set_stylebox("hover", name, sb(base + "hover", m, pad))
		t.set_stylebox("pressed", name, sb(base + "pressed", m, pad))
		t.set_stylebox("hover_pressed", name, sb(base + "pressed", m, pad))
		var off := sb(base + "normal", m, pad)
		off.modulate_color = Color(0.82, 0.8, 0.78, 0.55)
		t.set_stylebox("disabled", name, off)
		t.set_stylebox("focus", name, ring())
		_ink(name, bold, 20)
	# Icon buttons
	for gold in [false, true]:
		var name := "PaperIconButtonGold" if gold else "PaperIconButton"
		var base := "icon_button_round_gold_" if gold else "icon_button_round_"
		var m := Vector4(7, 7, 8, 8)
		var pad := Vector4(8, 8, 12, 12)
		t.set_type_variation(name, "Button")
		for st in [["normal", "normal"], ["hover", "hover"], ["pressed", "pressed"], ["hover_pressed", "pressed"], ["disabled", "normal"]]:
			t.set_stylebox(st[0], name, sb(base + st[1], m, pad))
		t.set_stylebox("focus", name, ring())
		_ink(name, bold, 20)
	print("theme saved: ", ResourceSaver.save(t, PATH) == OK)
	quit()


func sb(name: String, m: Vector4, pad: Vector4) -> StyleBoxTexture:
	var s := StyleBoxTexture.new()
	s.texture = load(DIR + name + ".png")
	s.texture_margin_left = m.x * 4
	s.texture_margin_top = m.y * 4
	s.texture_margin_right = m.z * 4
	s.texture_margin_bottom = m.w * 4
	s.content_margin_left = pad.x
	s.content_margin_top = pad.y
	s.content_margin_right = pad.z
	s.content_margin_bottom = pad.w
	return s


func ring() -> StyleBoxFlat:
	var f := StyleBoxFlat.new()
	f.draw_center = false
	f.set_border_width_all(3)
	f.border_color = Color(1, 0.84, 0.35, 0.95)
	f.set_corner_radius_all(8)
	f.set_expand_margin_all(4)
	f.anti_aliasing = false
	return f


func _ink(name: String, font: Font, size: int) -> void:
	for c in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color", "font_hover_pressed_color"]:
		t.set_color(c, name, INK)
	t.set_color("font_disabled_color", name, Color(INK_SOFT, 0.6))
	t.set_color("font_outline_color", name, Color(0, 0, 0, 0))
	t.set_constant("outline_size", name, 0)
	t.set_font("font", name, font)
	t.set_font_size("font_size", name, size)
