extends Control
## A short animated clip for a kitchen function (C Lessons > Kitchen Functions):
## Jane acts out a tiny program in a mini kitchen (fridge, grill, assembly,
## serving counter) while the line being run is shown underneath. Loops.
##   var clip := KitchenClip.new(); clip.play("cook")
## has_clip(id) says whether a function has one.

const ART := 5.0   # 1 art pixel = 5 px
const FLOOR_Y := 175.0
const STATIONS := {
	"FRIDGE": [70.0, "res://assets/stations/L1/fridge.png"],
	"GRILL": [260.0, "res://assets/stations/L1/grill.png"],
	"ASSEMBLY": [470.0, "res://assets/stations/L1/assembly.png"],
	"COUNTER": [800.0, "res://assets/stations/L1/serving_counter.png"],
	"TRASH": [640.0, ""],
}
const SHEET := "res://assets/character/staff/jane_sheet.png"
const EGG := "res://assets/food/ingredients/egg.png"
const EGG_COOKED := "res://assets/food/ingredients/egg_cooked.png"
const RICE := "res://assets/food/ingredients/rice_cooked.png"
const DISH := "res://assets/food/dishes/eggsilog.png"

## Each clip: lines of code, each with what Jane does.
const CLIPS := {
	"go_to": [["go_to(FRIDGE);", "walk", "FRIDGE"], ["go_to(GRILL);", "walk", "GRILL"], ["go_to(ASSEMBLY);", "walk", "ASSEMBLY"]],
	"pick_up": [["go_to(FRIDGE);", "walk", "FRIDGE"], ["pick_up(EGG);", "hold", EGG], ["printf(\"Got it\");", "say", "Got it"]],
	"cook": [["go_to(FRIDGE);", "walk", "FRIDGE"], ["pick_up(EGG);", "hold", EGG], ["go_to(GRILL);", "walk", "GRILL"], ["cook();", "cook", EGG_COOKED]],
	"plate": [["pick_up(EGG); ... cook();", "hold", EGG_COOKED], ["go_to(ASSEMBLY);", "walk", "ASSEMBLY"], ["plate();", "plate", EGG_COOKED]],
	"assemble": [["go_to(ASSEMBLY);", "walk", "ASSEMBLY"], ["plate();  // egg + rice on the plate", "plates", ""], ["assemble(EGGSILOG);", "assemble", DISH]],
	"serve": [["assemble(EGGSILOG);", "hold", DISH], ["go_to(COUNTER);", "walk", "COUNTER"], ["serve();", "serve", ""]],
	"trash": [["cook();  // oops, burnt!", "hold", EGG_COOKED], ["go_to(TRASH);", "walk", "TRASH"], ["trash();", "trash", ""]],
	"wait": [["go_to(GRILL);", "walk", "GRILL"], ["wait(2);", "wait", ""], ["go_to(FRIDGE);", "walk", "FRIDGE"]],
	"holding": [["pick_up(EGG);", "hold", EGG], ["printf(\"%d\", holding());", "say", "EGG"]],
}

var _id := ""
var _line := 0
var _t := 0.0
var _x := 70.0
var _target_x := 70.0
var _held: Texture2D
var _on_station := {}     # station -> texture shown on it
var _bubble := ""
var _facing := 0
var _frame := 0
var _sheet: Texture2D
var _code: Label
var _textures := {}


static func has_clip(id: String) -> bool:
	return CLIPS.has(id)


func _init() -> void:
	custom_minimum_size = Vector2(900, 290)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	clip_contents = true
	_code = Label.new()
	_code.position = Vector2(16, 246)
	_code.add_theme_font_override("font", preload("res://assets/fonts/DejaVuSansMono.ttf") if ResourceLoader.exists("res://assets/fonts/DejaVuSansMono.ttf") else null)
	_code.add_theme_font_size_override("font_size", 24)
	_code.add_theme_color_override("font_color", Color("f2c14e"))
	add_child(_code)


func play(id: String) -> void:
	_id = id
	_sheet = _tex(SHEET)
	_restart()
	set_process(CLIPS.has(id))


func _restart() -> void:
	_line = -1
	_x = STATIONS.FRIDGE[0] + 60.0
	_target_x = _x
	_held = null
	_on_station.clear()
	_bubble = ""
	_next_line()


func _next_line() -> void:
	var lines: Array = CLIPS.get(_id, [])
	_line += 1
	_t = 0.0
	_bubble = ""
	if _line >= lines.size():
		_line = -2   # short pause, then loop
		_code.text = ""
		return
	var l: Array = lines[_line]
	_code.text = "▶ " + String(l[0])
	match String(l[1]):
		"walk":
			_target_x = float(STATIONS[l[2]][0])
		"hold":
			_held = _tex(l[2])
		"cook":
			_on_station["GRILL"] = _held
			_held = null
		"plate":
			_on_station["ASSEMBLY"] = _held
			_held = null
		"plates":
			_on_station["ASSEMBLY"] = _tex(RICE)
		"assemble":
			_on_station["ASSEMBLY"] = null
			_held = _tex(l[2])
		"serve":
			_on_station["COUNTER"] = _held
			_held = null
		"trash":
			_held = null
		"say":
			_bubble = String(l[2])


func _process(delta: float) -> void:
	_t += delta
	var lines: Array = CLIPS.get(_id, [])
	if _line == -2:
		if _t > 1.2:
			_restart()
		queue_redraw()
		return
	var l: Array = lines[_line]
	var walking := absf(_target_x - _x) > 1.0
	if walking:
		var step := signf(_target_x - _x) * 220.0 * delta
		_x = _target_x if absf(step) >= absf(_target_x - _x) else _x + step
		_facing = 3 if _target_x > _x else 2
		_frame = int(_t * 8.0) % 4
	else:
		_facing = 1 if String(l[1]) in ["cook", "plate", "assemble", "plates", "serve", "trash"] else 0
		_frame = 0
		# "cook" swaps the raw egg for the cooked one halfway, then Jane takes it.
		if String(l[1]) == "cook" and _t > 0.8 and _on_station.get("GRILL") != null:
			_on_station["GRILL"] = _tex(l[2])
		var hold := 1.1 if String(l[1]) != "wait" else 2.0
		if _t > hold:
			if String(l[1]) == "cook":
				_held = _on_station.get("GRILL")
				_on_station.erase("GRILL")
			_next_line()
	queue_redraw()


func _draw() -> void:
	# Floor and back wall.
	draw_rect(Rect2(0, 0, size.x, FLOOR_Y + 10), Color("3a2a20"))
	draw_rect(Rect2(0, FLOOR_Y + 10, size.x, 50), Color("57453a"))
	for k in STATIONS:
		var path: String = STATIONS[k][1]
		var sx: float = STATIONS[k][0]
		if path == "":
			# The trash bin (simple box).
			draw_rect(Rect2(sx - 18, FLOOR_Y - 40, 36, 44), Color("5e5f68"))
			draw_rect(Rect2(sx - 22, FLOOR_Y - 46, 44, 8), Color("9398a3"))
		else:
			var t := _tex(path)
			if t:
				var sz := t.get_size() * ART * (0.5 if k == "COUNTER" else 1.0)
				draw_texture_rect(t, Rect2(Vector2(sx - sz.x / 2.0, FLOOR_Y - sz.y + 8), sz), false)
		var on: Texture2D = _on_station.get(k)
		if on:
			draw_texture_rect(on, Rect2(Vector2(sx - 22, FLOOR_Y - 116), Vector2(44, 44)), false)
		draw_string(get_theme_default_font(), Vector2(sx - 70, 24), k, HORIZONTAL_ALIGNMENT_CENTER, 140, 18, Color("c9b08a"))
	# Jane (16 x 24 frames, rows: down, up, left, right).
	if _sheet:
		var fw := _sheet.get_width() / 4.0
		var fh := _sheet.get_height() / 4.0
		var src := Rect2(_frame * fw, _facing * fh, fw, fh)
		var dst := Rect2(Vector2(_x - fw * ART / 2.0, FLOOR_Y + 52 - fh * ART), Vector2(fw, fh) * ART)
		draw_texture_rect_region(_sheet, dst, src)
		if _held:
			draw_texture_rect(_held, Rect2(Vector2(_x - 22, FLOOR_Y + 52 - fh * ART - 40), Vector2(44, 44)), false)
	if _bubble != "":
		var b := Rect2(Vector2(_x + 30, FLOOR_Y - 120), Vector2(140, 40))
		draw_rect(b, Color("f6ecd7"))
		draw_string(get_theme_default_font(), b.position + Vector2(10, 27), _bubble, HORIZONTAL_ALIGNMENT_LEFT, 120, 18, Color("2a1c13"))


func _tex(path: String) -> Texture2D:
	if path == "":
		return null
	if not _textures.has(path):
		_textures[path] = load(path) if ResourceLoader.exists(path) else null
	return _textures[path]
