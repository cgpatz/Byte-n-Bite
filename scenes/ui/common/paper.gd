extends RefCounted
## "Paper Notebook" HUD style (Level 1 v2 design): rounded paper buttons and
## panels from assets/design/l1_v2/hud/. The art is 1 texture px = 1 art px and
## is shown at 4x, so every texture is scaled up once with Nearest (crisp
## pixels, whole-number scale) and used as a 9-slice StyleBoxTexture.

const DIR := "res://assets/design/l1_v2/hud/"
const Art := preload("res://scenes/ui/common/ui_art.gd")
const K := 4  # art px -> screen px

# Soft look (Nov 30 redesign): dark-wood panels, cream text, gold = the one main button.
# The names stay from the paper era so every caller keeps working:
# INK = main text, INK_SOFT = secondary text, FACE = a raised box on a panel.
const INK := Color("f6ecd7")
const INK_SOFT := Color("c9b08a")
const FACE := Color("45352b")
const FACE_HOVER := Color("57453a")
const GOLD := Color("f2c14e")
const RED := Color("ffab96")
const GREEN := Color("9fd98a")
const PANEL := Color(0.169, 0.110, 0.075, 0.94)
const DARK := Color("2a1c13")  # text on gold, and on cream things (tickets, bubbles)
# Old paper-ink colours (BBCode in data files) -> their soft-look colour.
const _MAP := {"3a2a1e": "f6ecd7", "6b5442": "c9b08a", "336f24": "9fd98a", "4f8a3a": "9fd98a",
	"8a4b12": "f2c14e", "b8322b": "ffab96", "76604d": "a8957c", "3d2112": "f6ecd7"}

static var _cache := {}


## The texture scaled 4x with Nearest (cached).
static func tex(name: String, k := K) -> Texture2D:
	var key := "%s@%d" % [name, k]
	if _cache.has(key):
		return _cache[key]
	var path := DIR + name + ".png"
	if not ResourceLoader.exists(path):
		return null
	var src: Texture2D = load(path)
	var img := src.get_image()
	if img.is_compressed():
		img.decompress()
	img.resize(img.get_width() * k, img.get_height() * k, Image.INTERPOLATE_NEAREST)
	var t := ImageTexture.create_from_image(img)
	_cache[key] = t
	return t


## 9-slice box: margins in art px (left, top, right, bottom), content padding in screen px.
static func box(name: String, m: Vector4, pad := Vector4(16, 8, 16, 8)) -> StyleBox:
	var t := tex(name)
	if t == null:
		var f := StyleBoxFlat.new()
		f.bg_color = FACE
		f.border_color = INK
		f.set_border_width_all(4)
		f.set_corner_radius_all(14)
		return f
	var sb := StyleBoxTexture.new()
	sb.texture = t
	sb.texture_margin_left = m.x * K
	sb.texture_margin_top = m.y * K
	sb.texture_margin_right = m.z * K
	sb.texture_margin_bottom = m.w * K
	sb.content_margin_left = pad.x
	sb.content_margin_top = pad.y
	sb.content_margin_right = pad.z
	sb.content_margin_bottom = pad.w
	return sb


## The paper panel (taped corners, ruled lines). Its art and margins come
## from the "PaperPanel" style in the project theme (edit it in Godot); only the
## inner padding is set here, because each card needs its own.
static func panel(pad := Vector4(28, 34, 28, 18)) -> StyleBox:
	var t := ThemeDB.get_project_theme()
	if t and t.has_stylebox("panel", "PaperPanel"):
		var sb: StyleBox = t.get_stylebox("panel", "PaperPanel").duplicate()
		sb.content_margin_left = pad.x
		sb.content_margin_top = pad.y
		sb.content_margin_right = pad.z
		sb.content_margin_bottom = pad.w
		return sb
	return box("panel_paper_9slice", Vector4(12, 9, 12, 5), pad)


## Rounded paper (or gold) text button: the "PaperButton" / "PaperButtonGold"
## styles of the project theme (edit them in Godot). Only the font size is set here.
static func style_button(b: Button, gold := false, font_size := 20) -> Button:
	for k in ["normal", "hover", "pressed", "hover_pressed", "disabled", "focus"]:
		b.remove_theme_stylebox_override(k)
	for c in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color", "font_hover_pressed_color", "font_disabled_color"]:
		b.remove_theme_color_override(c)
	b.remove_theme_constant_override("outline_size")
	b.theme_type_variation = &"PaperButtonGold" if gold else &"PaperButton"
	b.add_theme_font_size_override("font_size", font_size)
	b.focus_mode = Control.FOCUS_NONE
	return b


static func button(text: String, gold := false, font_size := 20) -> Button:
	var b := Button.new()
	b.text = text
	return style_button(b, gold, font_size)


## Rounded square icon button (84 x 80 on screen) with a 12x12 icon at 4x.
static func icon_button(icon: String, gold := false) -> Button:
	var b := Button.new()
	b.theme_type_variation = &"PaperIconButtonGold" if gold else &"PaperIconButton"
	b.custom_minimum_size = Vector2(68, 64)
	b.focus_mode = Control.FOCUS_NONE
	b.icon = tex("icon_%s_12" % icon)
	b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	b.vertical_icon_alignment = VERTICAL_ALIGNMENT_CENTER
	b.expand_icon = false
	return b


## A small key chip ("M", "Tab"...) like a keyboard key.
static func key_chip(key: String, font_size := 14) -> PanelContainer:
	var p := PanelContainer.new()
	p.theme_type_variation = &"PaperKeyChip"
	p.custom_minimum_size = Vector2(44, 28)
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var l := Label.new()
	l.text = key
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size", font_size)
	l.add_theme_color_override("font_color", INK)
	l.add_theme_constant_override("outline_size", 0)
	l.add_theme_constant_override("line_spacing", 0)
	p.add_child(l)
	return p


## Rounded paper speech bubble (the E prompt).
static func bubble(pad := Vector4(14, 8, 14, 8)) -> StyleBox:
	return box("bubble_round_9slice", Vector4(3, 3, 3, 3), pad)


## 12x12 HUD icon at 4x as a TextureRect.
static func icon(name: String) -> TextureRect:
	var r := TextureRect.new()
	r.texture = tex("icon_%s_12" % name)
	r.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	r.custom_minimum_size = Vector2(48, 48)
	r.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
	r.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return r


static func label(text: String, font_size := 20, color := INK, bold := false) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", font_size)
	l.add_theme_color_override("font_color", color)
	l.add_theme_constant_override("outline_size", 0)
	if bold:
		l.add_theme_font_override("font", preload("res://scenes/ui/common/ui_art.gd").bold_font())
	return l


# --- Re-skinning older UI to the soft look ----------------------------------------

## A colour made light enough to read on the dark panels (light colours stay).
static func ink_of(c: Color) -> Color:
	var hex := c.to_html(false).to_lower()
	if _MAP.has(hex):
		return Color(_MAP[hex])
	if c.get_luminance() >= 0.45:
		return c
	if c.s < 0.18:
		return INK
	return Color.from_hsv(c.h, c.s * 0.6, 0.9, c.a)


static var _bb_color := RegEx.create_from_string("\\[color=#([0-9a-fA-F]{6})\\]")


## The same BBCode with every dark [color=#rrggbb] lightened for the dark panels.
static func ink_bb(bb: String) -> String:
	var out := ""
	var at := 0
	for m in _bb_color.search_all(bb):
		out += bb.substr(at, m.get_start() - at)
		out += "[color=#%s]" % ink_of(Color("#" + m.get_string(1))).to_html(false)
		at = m.get_end()
	return out + bb.substr(at)


## Plain soft box (for pop-ups and cards): dark-wood face, rounded, no border.
static func flat(pad := 12.0, face := Color("3a2a20"), radius := 14) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = face
	sb.set_corner_radius_all(maxi(radius, 12))
	sb.set_content_margin_all(pad)
	sb.shadow_color = Color(0, 0, 0, 0.25)
	sb.shadow_size = 4
	sb.shadow_offset = Vector2(2, 3)
	return sb


## Program output / message box: a slightly lighter rounded box on the panel.
static func receipt(pad := 10.0) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.965, 0.925, 0.843, 0.08)
	sb.set_corner_radius_all(14)
	sb.set_content_margin_all(maxf(pad, 14.0))
	return sb


## True for a dark box that holds code (a mono-font label): those stay dark.
static func _is_code_box(n: Node) -> bool:
	for c in n.get_children():
		if (c is Label or c is RichTextLabel) and c.has_theme_font_override("font" if c is Label else "normal_font"):
			var f: Font = c.get_theme_font("font" if c is Label else "normal_font")
			if f == preload("res://scenes/ui/common/ui_art.gd").mono():
				return true
	return false


## Walks a node tree and moves it to the paper look: wood panels and dark flat
## boxes become paper, buttons become paper buttons (meta "paper_gold" = gold),
## light text becomes ink. Nodes in `skip` (and their children) and code boxes
## are left as they are.
static func paperize(root: Node, skip: Array = []) -> void:
	if root == null or root in skip:
		return
	if root is Button and not (root is CheckBox or root is CheckButton or root is OptionButton):
		if not root.has_meta("paper_skip"):
			var fs: int = (root as Control).get_theme_font_size("font_size")
			style_button(root, root.has_meta("paper_gold"), clampi(fs, 12, 24))
		return
	if root is CheckBox or root is CheckButton:
		root.add_theme_color_override("font_color", INK)
		root.add_theme_color_override("font_hover_color", INK)
		root.add_theme_color_override("font_pressed_color", INK)
		root.add_theme_constant_override("outline_size", 0)
	elif root is Label:
		if not (root.get_parent() is PanelContainer and _is_code_box(root.get_parent())):
			root.add_theme_color_override("font_color", ink_of(root.get_theme_color("font_color")))
			root.add_theme_constant_override("outline_size", 0)
	elif root is RichTextLabel:
		if not (root.get_parent() is PanelContainer and _is_code_box(root.get_parent())):
			root.add_theme_color_override("default_color", ink_of(root.get_theme_color("default_color")))
			root.add_theme_constant_override("outline_size", 0)
	elif root is PanelContainer or root is PopupPanel:
		var key := "panel"
		if root is PanelContainer and root.theme_type_variation == &"WoodPanel":
			root.theme_type_variation = &""
			root.add_theme_stylebox_override(key, panel(Vector4(24, 30, 24, 16)))
		else:
			var sb: StyleBox = root.get_theme_stylebox(key)
			if sb is StyleBoxFlat and sb.bg_color.get_luminance() < 0.3 and sb.bg_color.a > 0.3 and not _is_code_box(root):
				var f := flat(maxf(sb.content_margin_left, 8.0))
				root.add_theme_stylebox_override(key, f)
	for c in root.get_children():
		paperize(c, skip)
