extends Node
## Stores player settings in user://settings.cfg and applies them on startup.

signal changed

const PATH := "user://settings.cfg"

var master_volume := 1.0
var music_volume := 0.8
var sfx_volume := 0.8
var fullscreen := false
var code_font_size := 16  # code editor font size (Settings)
## Run folds the code editor into its side tab, so the kitchen (and the staff
## thought bubbles) can be seen while the program runs (Settings).
var hide_editor_on_run := true
## Code editor window opacity (Settings): 0.3 = see-through, 1.0 = solid.
var code_opacity := 1.0
## Where the floating code window was left (position + size). Empty = default.
var code_window := Rect2()
## Floating windows (Lessons, Recipe Book, Library, Stats): name -> [x, y, scale].
var windows := {}
## Goals & Challenges list on the HUD: open or closed.
var goals_open := false  # the quest card is enough; "All quests" / G opens the log
## Camera zoom step in the restaurant: 0 = 4x (whole street), 1 = 5x (default), 2 = 6x (close).
var zoom_step := 1
## Quest card (top left) folded to one line.
var quest_collapsed := false
## Order tickets shown under the ORDERS tab.
var orders_open := true


const MUSIC_PLAYER := preload("res://autoload/music_player.gd")


## Bundled fonts (assets/fonts, DejaVu, free licence): the web build has no
## system fonts, so symbols like ★ ▶ ✔ ☐ come from DejaVu Sans as a fallback.
const SYMBOL_FONT := preload("res://assets/fonts/DejaVuSans.ttf")


func _ready() -> void:
	var base := ThemeDB.fallback_font
	if base and not base.fallbacks.has(SYMBOL_FONT):
		var fb := base.fallbacks.duplicate()
		fb.append(SYMBOL_FONT)
		base.fallbacks = fb
	# [b] in rich text: a real bold face (the default fake-bold smears sharp text).
	var th := ThemeDB.get_project_theme()
	if th:
		var bold: Font = preload("res://scenes/ui/common/ui_art.gd").bold_font()
		th.set_font("bold_font", "RichTextLabel", bold)
		th.set_font("bold_italics_font", "RichTextLabel", bold)
	load_settings()
	apply()
	# Background music lives here so it plays in every scene.
	var music := MUSIC_PLAYER.new()
	music.name = "Music"
	add_child(music)


func load_settings() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(PATH) != OK:
		return
	master_volume = cfg.get_value("audio", "master", master_volume)
	music_volume = cfg.get_value("audio", "music", music_volume)
	sfx_volume = cfg.get_value("audio", "sfx", sfx_volume)
	fullscreen = cfg.get_value("display", "fullscreen", fullscreen)
	code_font_size = cfg.get_value("editor", "code_font_size", code_font_size)
	hide_editor_on_run = bool(cfg.get_value("editor", "hide_on_run", hide_editor_on_run))
	code_opacity = cfg.get_value("editor", "code_opacity", code_opacity)
	code_window = cfg.get_value("editor", "code_window", code_window)
	windows = cfg.get_value("editor", "windows", windows)
	goals_open = cfg.get_value("editor", "goals_open", goals_open)
	zoom_step = clampi(int(cfg.get_value("view", "zoom_step", zoom_step)), 0, 2)
	quest_collapsed = bool(cfg.get_value("view", "quest_collapsed", quest_collapsed))
	orders_open = bool(cfg.get_value("view", "orders_open", orders_open))
	# Compact UI (v2): smaller code editor and windows. Old saved sizes and the
	# old default code font size are reset once.
	# Soft UI (Nov 30): the code editor is a drawer on the right; old window spots reset once.
	if not cfg.get_value("editor", "soft_ui", false):
		code_window = Rect2()
		windows = {}
	if not cfg.get_value("editor", "compact_ui", false):
		if code_font_size == 20:
			code_font_size = 16
		code_window = Rect2()
		windows = {}


func save_settings() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("audio", "master", master_volume)
	cfg.set_value("audio", "music", music_volume)
	cfg.set_value("audio", "sfx", sfx_volume)
	cfg.set_value("display", "fullscreen", fullscreen)
	cfg.set_value("editor", "code_font_size", code_font_size)
	cfg.set_value("editor", "hide_on_run", hide_editor_on_run)
	cfg.set_value("editor", "code_opacity", code_opacity)
	cfg.set_value("editor", "code_window", code_window)
	cfg.set_value("editor", "windows", windows)
	cfg.set_value("editor", "goals_open", goals_open)
	cfg.set_value("view", "zoom_step", zoom_step)
	cfg.set_value("view", "quest_collapsed", quest_collapsed)
	cfg.set_value("view", "orders_open", orders_open)
	cfg.set_value("editor", "compact_ui", true)
	cfg.set_value("editor", "soft_ui", true)
	cfg.save(PATH)


func apply() -> void:
	_set_bus_volume("Master", master_volume)
	_set_bus_volume("Music", music_volume)
	_set_bus_volume("SFX", sfx_volume)
	var mode := DisplayServer.WINDOW_MODE_FULLSCREEN if fullscreen else DisplayServer.WINDOW_MODE_WINDOWED
	if DisplayServer.window_get_mode() != mode:
		DisplayServer.window_set_mode(mode)
	changed.emit()


func _set_bus_volume(bus_name: String, linear: float) -> void:
	var idx := AudioServer.get_bus_index(bus_name)
	if idx == -1:
		return
	AudioServer.set_bus_volume_db(idx, linear_to_db(maxf(linear, 0.0001)))
	AudioServer.set_bus_mute(idx, linear <= 0.001)
