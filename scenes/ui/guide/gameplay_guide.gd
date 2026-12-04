extends CanvasLayer
## RPG-style gameplay tutorial. Chef Miso talks in a dialogue box at the
## bottom of the screen (portrait, name plate, typewriter text) and hands out
## small quests ("Walk up to Jane and press E") that wait until the player has
## really done them. A bouncing arrow points at the thing to use.
##
## Runs on a new game (Level 1, the full walkthrough) and after every
## restaurant upgrade (a short tour of what is new). Finished guides are
## remembered in GameState.guides_done. There is no skipping: every quest must
## be done, and a level's guide only starts after the previous level's guide.
##
## Step: {"say": BBCode} waits for a click / Space / Enter.
##       {"do": quest text, "say": BBCode, "until": condition id, "point": target id}
##       waits until the condition is met.

signal finished

const MENTOR := "res://assets/ui/windows/tutorial/mentor.png"
const MisoQuests := preload("res://data/help/miso_quests.gd")
const BOX_W := 770.0
const Paper := preload("res://scenes/ui/common/paper.gd")
## Put in an empty editor for the "Press Run" quest (a program that surely runs).
const STARTER := "// Chef Miso's first program for you\nint main() {\n    printf(\"Hi, I'm %s! Off to the fridge.\\n\");\n    go_to(FRIDGE);\n    return 0;\n}\n"
const BOX_H := 196.0
## Tallest the box grows for long lines; past this the text scrolls.
const BOX_MAX_H := 420.0

var game: Node
var _steps: Array = []
var _i := -1
var _level := 0
var _waiting_click := false
## The current step's task is done; Chef Miso waits for Space / Next so the
## player can finish reading before the next line replaces this one.
var _step_done := false
var _ran := false
var _zoom_before := 0
var _win_before := Transform2D()
var _rect_before := Rect2()
var _runs_before := {}   # staff name -> run_count when a coding quest started
var _said_before := {}   # staff name -> what their thought bubble said at step start
var _start_pos := Vector2.ZERO
var _walked := 0.0   # distance walked during the "move around" quest, in any direction
var _time := 0.0

var _root: Control
var _box: PanelContainer
var _text: RichTextLabel
var _quest: PanelContainer
var _quest_text: RichTextLabel
var _more: Label
var _step_label: Label
var _arrow: Control
var _type_tween: Tween
var _target_rect := Rect2()
var _point := ""


func _ready() -> void:
	layer = 20
	_root = Control.new()
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_root)
	_build_arrow()
	_build_box()
	_build_quest()
	_root.hide()


func is_running() -> bool:
	return _i >= 0


## The step on screen right now ({} when the guide isn't running).
func current_step() -> Dictionary:
	return _steps[_i] if _i >= 0 and _i < _steps.size() else {}


## The coding quest the guide is on right now (-1 on tour steps).
func current_quest_index() -> int:
	if _i < 0 or _i >= _steps.size():
		return -1
	var st: Dictionary = _steps[_i]
	return int(st.get("quest_index", st.get("quest_index_do", -1)))


## True while Chef Miso's tutorial runs (tour AND coding quests): the
## restaurant holds new customers back until the whole tutorial is over, so
## beginners can learn without pressure. (serve() with nobody waiting puts the
## dish on the counter, which still counts for the quests.)
func is_touring() -> bool:
	return _i >= 0 and _i < _steps.size()


## Plays the guide for a restaurant level; returns when every step is done.
func run(level: int, replay := false) -> void:
	_steps = steps_for(level)
	if replay:
		# Pause menu > Replay tutorial: just the tour (the C quests stay in the Quest Log).
		_steps = _walkthrough(level)
	if _steps.is_empty():
		return
	_level = level
	_ran = false
	for s in game.staff_root.get_children():
		if s.has_signal("running_changed") and not s.running_changed.is_connected(_on_staff_running):
			s.running_changed.connect(_on_staff_running)
	_start_pos = game.manager.global_position
	if not game.programming_panel.opened.is_connected(_on_editor_opened):
		game.programming_panel.opened.connect(_on_editor_opened)
	_root.show()
	set_hidden(_hidden)  # stays hidden / moved for the whole session
	_i = -1
	# Coming back to a level whose coding quests were started: skip the tour
	# and continue with the next unfinished quest.
	var done_q := int(GameState.quest_progress.get(str(level), 0))
	if done_q > 0 and not replay:
		_i = _steps.size() - 2  # all quests done: just the closing line
		var last_q := -1
		for k in _steps.size():
			if _steps[k].has("quest_index"):
				last_q = k
			if _steps[k].get("quest_index", -1) == done_q:
				_i = k - 1
				last_q = -2
				break
		if last_q >= 0:
			_i = last_q  # all quests done: continue with the tour after them
	_next_step()
	await finished


func _on_staff_running(on: bool) -> void:
	if on:
		_ran = true


func _next_step() -> void:
	# Leaving a demo early (Skip demo): stop it.
	if _i >= 0 and _i < _steps.size() and _steps[_i].has("demo") and _demo_staff and _demo_staff.is_running():
		_demo_staff.stop_program()
	_close_quest_stats()
	_i += 1
	if _i >= _steps.size():
		_end()
		return
	var st: Dictionary = _steps[_i]
	_ping_mini()
	if st.has("stage"):
		_step_label.text = "%s  ·  %s" % ["Quest %d" % (int(st.qn) + 1), {"Watch": "① Watch", "Try": "② Try", "Check": "③ Check"}.get(st.stage, st.stage)]
	else:
		_step_label.text = ""  # tour lines: no "3 / 28" counter (it made the tutorial look long)
	_point = st.get("point", "")
	_waiting_click = not st.has("until")
	_step_done = false
	# Quests and demos need the code in view: open the editor if Run folded it.
	if (st.has("quest_index") or st.has("demo")) and not game.programming_panel.visible:
		var s0: Node = game.programming_panel.staff
		if s0 == null or not is_instance_valid(s0):
			for c in game.staff_root.get_children():
				if c is Staff:
					s0 = c
					break
		if s0:
			game.programming_panel.open(s0)
	if st.has("until"):
		if st.get("until") == "moved":
			_start_pos = game.manager.global_position
			_walked = 0.0
		if st.get("until") in ["win_moved", "win_resized"]:
			var wf: Control = _step_window().frame
			_win_before = Transform2D(0.0, wf.scale, 0.0, wf.position)
		if st.get("until") == "zoomed":
			_zoom_before = SettingsManager.code_font_size
		if st.get("until") in ["resized", "editor_moved"]:
			_rect_before = game.programming_panel._current_rect()
		if st.get("until") == "talked":
			_said_before = _speech_texts()
		if st.get("until") == "ran":
			_ran = false
			var ce: CodeEdit = game.programming_panel.code_edit
			if ce.text.strip_edges() == "" or ce.text == game.programming_panel.MAIN_TEMPLATE:
				ce.text = STARTER % _first_staff()
		# "Fix the bug" quests: Chef Miso's broken program goes into the editor;
		# split-up quests start from a half-written program ("starter").
		if String(st.get("broken", "")) != "":
			_load_broken(String(st.broken))
		elif String(st.get("starter", "")) != "":
			_load_broken(String(st.starter))
	# Watch first: the demo program runs (read-only) before the quest.
	var pp = game.programming_panel
	if pp.code_edit:
		pp.code_edit.editable = true
		pp.set_locked_frame("")
	if st.has("demo"):
		_start_demo(String(st.demo))
	elif st.has("quest_index") and pp.visible:
		_apply_frame(st)
	if st.get("setup", "") == "dirty_plates":
		# The wash quest needs something to wash.
		GameState.dirty_plates = maxi(GameState.dirty_plates, 3)
		GameState.plates_changed.emit()
	if st.get("load_eggsilog", false):
		var qs: Array = MisoQuests.for_level(_level)
		for q in qs:
			if q.get("check", "") == "serve" and q.has("answer"):
				_load_broken("// Your Eggsilog program from Quest 4. Press Run for each customer!\n" + String(q.answer))
				if pp.visible:
					pp.set_locked_frame("")
				break
	_start_quest_stats(st)
	_hint_level = 0
	_hint_offered = 0
	_build_quiz(st.get("quiz", {}))
	if _move_box:
		_move_box.visible = String(st.get("mode", "")) == "order"
	# One task, one place: the task is the last line of Chef Miso's box (the
	# old yellow quest banner, the HUD quest card and the Quest Log stay out of
	# the way until the tutorial's coding part is over).
	_quest.hide()
	_set_hud_tour(_i <= _last_quest_step())
	_show_example("")
	_ex_code = String(st.get("example", ""))
	var text: String = st.get("say", st.get("do", ""))
	if st.has("quest_index"):
		var task := String(st.do)
		if not task.contains("Run"):
			task += " Then press [b]Run[/b]."
		text += "\n[color=#ffab96][b]▶ Your task:[/b][/color] " + task
	_type(text)
	_more.text = "Space = next" if _waiting_click else "Do the task to continue"
	if _next_btn:
		_next_btn.visible = _waiting_click
		_skip_btn.visible = true
	if _ex_btn:
		# The hint ladder (Level 1 quests with hints), or the old example peek.
		var hs: Array = st.get("hints", [])
		_ex_btn.visible = not hs.is_empty() or _ex_code != ""
		_ex_btn.text = ("Hint (%d left)" % hs.size()) if not hs.is_empty() else "Show example"
		Paper.style_button(_ex_btn, false, 17)
	if st.has("quiz"):
		_more.text = "Pick an answer"
	if st.has("demo") and _next_btn:
		_next_btn.visible = true
		_next_btn.text = "Skip demo ▸"
		_more.text = "Watch the yellow line"
	elif _next_btn:
		_next_btn.text = "Next ▸"


## The step's task is done (walked, opened the editor, demo over, quest
## passed): don't jump ahead. Say so, and wait for Space or Next.
func _finish_task(st: Dictionary) -> void:
	_step_done = true
	_waiting_click = true
	# Space should press Next, not type into the code editor or a field.
	var focus := _root.get_viewport().gui_get_focus_owner()
	if focus is TextEdit or focus is LineEdit:
		focus.release_focus()
	if _next_btn:
		_next_btn.visible = true
		_next_btn.text = "Next ▸"
		_pop(_next_btn)
	if _ex_btn:
		_ex_btn.visible = false
	if _move_box:
		_move_box.visible = false
	var what := "Quest done!" if st.has("quest_index") else ("Demo over." if st.has("demo") else "Done!")
	_more.text = "✔ %s  Space or Next to continue" % what
	if st.has("quest_index"):
		# Put the "done" right under the text the player was reading.
		_type_keep(_text.text + "\n[color=#9fd98a][b]✔ %s[/b][/color] Press [b]Space[/b] or [b]Next[/b] when you're ready." % what)
	Sfx.play("pop", -4.0)


## Like _type, but without retyping what is already on screen.
func _type_keep(bbcode: String) -> void:
	bbcode = Glossary.linkify(bbcode)
	var shown := _text.get_total_character_count()
	_text.text = bbcode
	if _type_tween:
		_type_tween.kill()
	var n := maxi(1, _text.get_total_character_count())
	_text.visible_ratio = float(shown) / n
	_type_tween = create_tween()
	_type_tween.tween_property(_text, "visible_ratio", 1.0, 0.4)


## Index of the last coding-quest step (-1 if none).
func _last_quest_step() -> int:
	var last := -1
	for k in _steps.size():
		if _steps[k].has("quest_index"):
			last = k
	return last


func _set_hud_tour(on: bool) -> void:
	if game and game.get("hud") and game.hud.has_method("set_tour_mode"):
		game.hud.set_tour_mode(on)


var _ex_code := ""
var _ex_btn: Button


func _toggle_example() -> void:
	var st: Dictionary = current_step()
	var hs: Array = st.get("hints", [])
	if not hs.is_empty():
		_next_hint(st, hs)
		return
	var showing := _example_card != null and _example_card.visible
	_show_example("" if showing else _ex_code)
	_ex_btn.text = "Show example" if showing else "Hide example"


# --- Hint ladder: think -> which command -> the line itself ---------------------

var _hint_level := 0
var _hint_offered := 0   # how many times "Stuck? Try a hint" was offered this quest


func _next_hint(st: Dictionary, hs: Array) -> void:
	if _hint_level >= hs.size():
		return
	_hint_level += 1
	_count_stat("hints")
	var h := String(hs[_hint_level - 1])
	if _hint_level < hs.size():
		_type(_quest_text_for(st) + "\n[color=#f2c14e][b]Hint %d:[/b][/color] %s" % [_hint_level, h])
	else:
		# Last hint: the line(s) themselves, in the example card (with Copy).
		_show_example(h)
		_type(_quest_text_for(st) + "\n[color=#f2c14e][b]Last hint:[/b][/color] here's the line. Type it in yourself (it sticks better than Copy).")
	var left := hs.size() - _hint_level
	_ex_btn.text = ("Hint (%d left)" % left) if left > 0 else "Hint shown"
	_ex_btn.disabled = left <= 0
	Paper.style_button(_ex_btn, false, 17)


## "Not quite yet" feedback after a Run goes into Chef Miso's box (one place to
## look), under the task, instead of a separate notice. If Run folded the
## editor away, it comes back after a moment (the bubble has been seen).
func feedback(text: String) -> void:
	var st: Dictionary = current_step()
	if not st.has("quest_index"):
		return
	_type(_quest_text_for(st) + "\n[color=#c9b08a][b]Not quite yet:[/b][/color] " + text)
	var pp = game.programming_panel
	if not pp.visible:
		await get_tree().create_timer(1.6).timeout
		if current_step() == st and not pp.visible and pp.get("_tab_staff"):
			pp.open(pp._tab_staff)


## Level 1 quests: only the lines to change / fill / order are green and
## editable; the rest of the program is Chef Miso's and stays put.
func _apply_frame(st: Dictionary) -> void:
	var pp = game.programming_panel
	var ed: Array = st.get("editable", [])
	if ed.size() == 2:
		pp.set_locked_range(pp.code_edit.text, int(ed[0]), int(ed[1]))
	elif String(st.get("mode", "")) in ["fill", "write"]:
		pp.set_locked_frame(pp.code_edit.text)


## The editor was opened again (tab or E) during a quest: lock its lines again.
func _on_editor_opened() -> void:
	var st: Dictionary = current_step()
	if st.has("quest_index") and not st.has("demo"):
		_apply_frame(st)


func _quest_text_for(st: Dictionary) -> String:
	var text: String = st.get("say", st.get("do", ""))
	if st.has("quest_index"):
		text += "\n[color=#ffab96][b]▶ Your task:[/b][/color] " + String(st.do)
	return text


## Stuck? After 2 runs that didn't finish the quest, or 75 s without finishing,
## Chef Miso offers the next hint (the button turns gold).
func _check_stuck() -> void:
	var st: Dictionary = current_step()
	var hs: Array = st.get("hints", [])
	if hs.is_empty() or not st.has("quest_index") or _hint_level >= hs.size():
		return
	var runs := _runs_this_quest()
	var secs := _time - _quest_t0
	var want := 0
	if runs >= 2 or secs > 75.0:
		want = 1
	if runs >= 4 or secs > 150.0:
		want = 2
	if want > _hint_offered and want > _hint_level:
		_hint_offered = want
		Paper.style_button(_ex_btn, true, 17)
		_more.text = "Stuck? Try a hint ▸"
		_pop(_ex_btn)


# --- Tutorial stats: runs, hints and seconds per quest (for playtests) --------------

var _quest_t0 := 0.0
var _quest_runs0 := {}


func _start_quest_stats(st: Dictionary) -> void:
	_quest_t0 = _time
	_quest_runs0 = {}
	if game and game.get("staff_root"):
		for c in game.staff_root.get_children():
			if "staff_name" in c:
				_quest_runs0[c.staff_name] = c.run_count


func _runs_this_quest() -> int:
	var n := 0
	if game and game.get("staff_root"):
		for c in game.staff_root.get_children():
			if "staff_name" in c:
				n += c.run_count - int(_quest_runs0.get(c.staff_name, c.run_count))
	return n


func _stat_key() -> String:
	var st: Dictionary = current_step()
	return "L%d Q%d" % [_level, int(st.get("qn", -1)) + 1] if st.has("qn") else ""


func _count_stat(what: String, add := 1) -> void:
	var key := _stat_key()
	if key == "":
		return
	var d: Dictionary = GameState.tutorial_stats.get(key, {"runs": 0, "hints": 0, "secs": 0, "quiz_misses": 0})
	d[what] = int(d.get(what, 0)) + add
	GameState.tutorial_stats[key] = d


## When a Try step ends: store its runs and time.
func _close_quest_stats() -> void:
	var st: Dictionary = current_step()
	if st.get("stage", "") != "Try":
		return
	_count_stat("runs", _runs_this_quest())
	_count_stat("secs", int(_time - _quest_t0))


# --- Quick check: one question after a quest ------------------------------------------

var _quiz_box: HFlowContainer
var _quiz_ok := false
var _move_box: HBoxContainer


func _build_quiz(quiz: Dictionary) -> void:
	_quiz_ok = false
	if _quiz_box == null:
		return
	for c in _quiz_box.get_children():
		c.queue_free()
	_quiz_box.visible = not quiz.is_empty()
	if quiz.is_empty():
		return
	var opts: Array = quiz.get("options", [])
	# Shuffle the answers so the right one isn't always first.
	var order: Array = range(opts.size())
	order.shuffle()
	for idx in order:
		var b := Paper.button(String(opts[idx]), false, 18)
		b.custom_minimum_size = Vector2(0, 50)
		b.pressed.connect(_answer.bind(int(idx), b, quiz))
		_quiz_box.add_child(b)


func _answer(idx: int, b: Button, quiz: Dictionary) -> void:
	if _quiz_ok:
		return
	if idx == int(quiz.get("answer", 0)):
		Paper.style_button(b, true, 18)
		for c in _quiz_box.get_children():
			if c != b:
				(c as Button).disabled = true
		_type("[color=#9fd98a][b]✔ Right![/b][/color] " + String(quiz.get("why", "")))
		Sfx.play("pop", -2.0)
		_quiz_ok = true
		# Let the player read why, then Next.
		var st: Dictionary = current_step()
		st.erase("until")
		_waiting_click = true
		_next_btn.visible = true
		_next_btn.text = "Next ▸"
		_more.text = "Space = next"
	else:
		b.disabled = true
		_count_stat("quiz_misses")
		_type("[color=#ffab96][b]Not quite.[/b][/color] Try another answer.\n" + String(current_step().get("say", "")))


func _load_broken(code: String) -> void:
	var pp = game.programming_panel
	if pp.visible and pp.staff:
		pp.code_edit.text = code
		pp.staff.program_source = code
		return
	for s in game.staff_root.get_children():
		if s is Staff:
			s.program_source = code
			return


## True once a tour ran in this session (the lesson notice then waits for the
## first dish served, so the player gets one next step at a time).
var _ran_tour_this_session := false


func _end() -> void:
	_ran_tour_this_session = true
	if game.programming_panel.code_edit:
		game.programming_panel.code_edit.editable = true
		game.programming_panel.set_locked_frame("")
	_show_example("")
	_set_hud_tour(false)
	if not GameState.guides_done.has(_level):
		GameState.guides_done.append(_level)
	_i = -1
	_point = ""
	_root.hide()
	finished.emit()


# --- Each frame: quest checks, arrow, box placement ---------------------------------

func _process(delta: float) -> void:
	if _i < 0:
		return
	_time += delta
	var st: Dictionary = _steps[_i]
	if st.has("until") and not _step_done and _met(st.until):
		_finish_task(st)
	_check_stuck()
	_place_box()
	_place_example()
	_target_rect = _target(_point)
	_arrow.visible = _target_rect.size != Vector2.ZERO or _target_rect.position != Vector2.ZERO
	_arrow.queue_redraw()


var _demo_staff: Node
var _demo_runs := 0
var _demo_started := 0.0


## Runs Chef Miso's demo program on the first staff member, read-only.
func _start_demo(code: String) -> void:
	var pp = game.programming_panel
	var s: Node = pp.staff if pp.visible and pp.staff else null
	if s == null:
		for c in game.staff_root.get_children():
			if c is Staff:
				s = c
				break
	if s == null:
		return
	_demo_staff = s
	_demo_started = _time
	_demo_runs = s.run_count
	if s.is_running():
		s.stop_program()
		var waited := 0.0
		while s.is_running() and waited < 3.0:
			await get_tree().process_frame
			waited += get_process_delta_time()
	s.program_source = code
	if pp.visible and pp.staff == s:
		pp.code_edit.text = code
		pp.code_edit.editable = false
	_demo_runs = s.run_count
	s.run_program()


func _met(cond: String) -> bool:
	if cond == "demo":
		# Done when the demo run finished (or, as a safety net, after 40 s).
		return _demo_staff == null or (not _demo_staff.is_running() and _demo_staff.run_count > _demo_runs) \
			or _time - _demo_started > 40.0
	if cond == "quiz":
		return _quiz_ok and false  # finished by the Next button after the answer
	if cond.begins_with("miso:"):
		return GameState.miso_progress(_level) > int(cond.substr(5))
	match cond:
		"moved":
			# Any walking counts (WASD or arrows, any direction, even back and
			# forth): add up the distance walked, about one tile is enough.
			var p: Vector2 = game.manager.global_position
			_walked += p.distance_to(_start_pos)
			_start_pos = p
			return _walked > 48.0
		"panel_open":
			return game.programming_panel.visible
		"win_moved":
			return _step_window().frame.position.distance_to(_win_before.origin) > 30.0
		"win_resized":
			return absf(_step_window().frame.scale.x - _win_before.get_scale().x) > 0.04
		"zoomed":
			return SettingsManager.code_font_size != _zoom_before
		"editor_moved":
			return game.programming_panel._current_rect().position.distance_to(_rect_before.position) > 24.0
		"resized":
			var r: Rect2 = game.programming_panel._current_rect()
			return absf(r.size.x - _rect_before.size.x) > 24.0 or absf(r.size.y - _rect_before.size.y) > 24.0
		"talked":
			var now := _speech_texts()
			for k in now:
				if now[k] != "" and now[k] != _said_before.get(k, ""):
					return true
			return false
		"ran":
			return _ran
		"panel_closed":
			return not game.programming_panel.visible
		"market":
			return game.in_market
		"back":
			return not game.in_market
		"lessons_closed":
			return not game.tutorial_window.visible
		"lessons":
			return game.tutorial_window.visible
		"recipe_book":
			return game.recipe_book.visible
		"library":
			return game.library_panel.visible
		"stats":
			return game.stats_panel.visible
	return true


## Screen rect of what the arrow points at (empty = no arrow).
func _target(id: String) -> Rect2:
	if id == "":
		return Rect2()
	var hud = game.hud
	if id == "editor":
		id = "code" if game.programming_panel.visible else "staff"
	if id.begins_with("hud:"):
		var b: Control = hud.window_buttons.get(id.substr(4))
		return b.get_global_rect() if b and b.is_visible_in_tree() else Rect2()
	match id:
		"manager":
			return _world_rect(game.manager, Vector2(0, -24))
		"staff":
			# Still outside? Point at the front entrance first, then at the staff.
			if game.has_method("_level_has_outside") and game._level_has_outside() \
					and not Rect2(0, 0, 512, 512).has_point(game.manager.global_position):
				var ep: Vector2 = game.get_viewport().get_canvas_transform() * Vector2(256, 520)
				return Rect2(ep - Vector2(30, 30), Vector2(60, 60))
			for s in game.staff_root.get_children():
				if s is Node2D and s.visible:
					return _world_rect(s, Vector2(0, -60))
		"win_grip":
			var wg: Control = game.tutorial_window._grip
			return wg.get_global_rect() if wg and wg.is_visible_in_tree() else Rect2()
		"lib_grip":
			var lg: Control = game.library_panel._grip
			return lg.get_global_rect() if lg and lg.is_visible_in_tree() else Rect2()
		"lib_code":
			var lc: Control = game.library_panel._code
			return lc.get_global_rect() if lc and lc.is_visible_in_tree() else Rect2()
		"rb_grip":
			var rg: Control = game.recipe_book._grip
			return rg.get_global_rect() if rg and rg.is_visible_in_tree() else Rect2()
		"grip":
			var gp: Control = game.programming_panel._grip
			return gp.get_global_rect() if gp and gp.is_visible_in_tree() else Rect2()
		"editor_title":
			var tl: Control = game.programming_panel.title
			return tl.get_global_rect() if tl and tl.is_visible_in_tree() else Rect2()
		"code_body":
			# The line to write on: the first empty line inside main() (or
			# after a "// ..." hint), not the whole editor.
			var cb: CodeEdit = game.programming_panel.code_edit
			if cb == null or not cb.is_visible_in_tree():
				return Rect2()
			# Starters mark the spot with an indented empty line ("    ");
			# plain empty lines just separate parts.
			var ln := -1
			var first_blank := -1
			var in_main := false
			for k in cb.get_line_count():
				var raw := cb.get_line(k)
				var t := raw.strip_edges()
				if t.begins_with("int main") or t.begins_with("void main"):
					in_main = true
				elif in_main and (t.begins_with("return") or t == "}"):
					break
				elif in_main and t == "":
					if first_blank < 0:
						first_blank = k
					if raw != "":
						ln = k
						break
			if ln < 0:
				ln = first_blank
			if ln < 0:
				return Rect2()  # nothing left to fill in: the green lines show where
			if ln < 0:
				return cb.get_global_rect()
			var r: Rect2i = cb.get_rect_at_line_column(ln, 0)
			if r.position.x < 0:
				return cb.get_global_rect()
			var lh := float(cb.get_line_height())
			return Rect2(cb.get_global_rect().position + Vector2(r.position) + Vector2(40, 0), Vector2(160, lh))
		"code":
			var ce: Control = game.programming_panel.code_edit
			return ce.get_global_rect() if ce and ce.is_visible_in_tree() else Rect2()
		"run":
			var rb: Control = game.programming_panel.run_button
			return rb.get_global_rect() if rb.is_visible_in_tree() else Rect2()
		"sink":
			var sk = game.restaurant.get_station("SINK") if game.restaurant else null
			return _world_rect(sk, Vector2(0, -40)) if sk else Rect2()
		"board":
			var bd: Control = hud._board
			return bd.get_global_rect() if bd and bd.is_visible_in_tree() else Rect2()
		"special":
			var sp = hud.get("_special")
			return sp.get_global_rect() if sp is Control and sp.is_visible_in_tree() else Rect2()
		"goals":
			var qc = hud.get("_qcard")
			return qc.get_global_rect() if qc is Control and qc.is_visible_in_tree() else Rect2(40, 240, 300, 40)
		"buttons":
			var row: Control = hud.get_node_or_null("WindowButtons")
			return row.get_global_rect() if row else Rect2()
	if id.begins_with("station:"):
		var s: Node2D = game.get_station(id.substr(8))
		if s and s.is_visible_in_tree():
			return _world_rect(s, Vector2(0, -20))
	return Rect2()


func _world_rect(n: Node2D, off: Vector2) -> Rect2:
	var p: Vector2 = n.get_global_transform_with_canvas().origin + off * game.camera.zoom
	return Rect2(p - Vector2(30, 30), Vector2(60, 60))


## The box sits at the lower centre (beside the code editor while it is open).
func _place_box() -> void:
	var vs := _root.get_viewport_rect().size
	# Lower centre of the screen; while the code editor is open, the centre of
	# the free space beside it (so the box never covers the code).
	var left := 0.0
	var right := vs.x
	var pp = game.programming_panel if game else null
	if pp and pp.visible and pp.has_method("window_rect"):
		var r: Rect2 = pp.window_rect()
		if r.position.x - left >= vs.x - r.end.x:
			right = r.position.x
		else:
			left = r.end.x
	var w := _box.size.x if _box.size.x > 0.0 else BOX_W
	var x := clampf((left + right - w) / 2.0, 16.0, maxf(16.0, vs.x - w - 16.0))
	var h := _box_height(vs)
	_place_mini(vs)
	if _dragging:
		return
	if _user_pos != NO_POS:
		# The player dragged the box somewhere: keep it there (inside the screen).
		_box.position = Vector2(clampf(_user_pos.x, 0.0, maxf(0.0, vs.x - w)), clampf(_user_pos.y, 0.0, maxf(0.0, vs.y - h)))
		_quest.position = _box.position + Vector2(130, -62)
		return
	_box.position = _box.position.lerp(Vector2(x, vs.y - h - 16), 0.25)
	_quest.position = Vector2(x + 130, vs.y - h - 16 - 62)


## Taller box for long lines (up to 45% of the screen); beyond that the text scrolls.
func _box_height(vs: Vector2) -> float:
	var room := _text.size.y
	var need := float(_text.get_content_height())
	var target := BOX_H
	if room > 0.0 and need > room:
		target = _box.size.y + (need - room)
	elif room > 0.0 and _box.size.y > BOX_H:
		target = maxf(BOX_H, _box.size.y - (room - need))
	target = clampf(target, BOX_H, maxf(BOX_H, minf(BOX_MAX_H, vs.y * 0.45)))
	if absf(target - _box.custom_minimum_size.y) > 1.0:
		_box.custom_minimum_size.y = target
		_box.size.y = target
	return _box.size.y


# --- Input ---------------------------------------------------------------------------

func _input(event: InputEvent) -> void:
	if _i < 0:
		return
	# Dragging the box: follow the mouse anywhere on screen.
	if _dragging:
		if event is InputEventMouseMotion:
			_user_pos = _box.position + event.relative
			_box.position = _user_pos
		elif event is InputEventMouseButton and not event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
			_dragging = false
			_box.mouse_default_cursor_shape = Control.CURSOR_ARROW
		return
	if not _waiting_click or _hidden:
		return
	var focus := _root.get_viewport().gui_get_focus_owner()
	if focus is TextEdit or focus is LineEdit:
		return
	if event is InputEventKey and event.pressed and not event.echo and event.keycode in [KEY_SPACE, KEY_ENTER, KEY_KP_ENTER]:
		_root.get_viewport().set_input_as_handled()
		_advance()


func _on_box_input(e: InputEvent) -> void:
	# Press + move = drag the box. A click without moving still means "Next".
	if e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT and e.pressed and e.double_click:
		_reset_box_pos()
		return
	if e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT and e.pressed:
		_press_at = e.global_position
		return
	if e is InputEventMouseMotion and _press_at != NO_POS and (e.button_mask & MOUSE_BUTTON_MASK_LEFT) \
			and e.global_position.distance_to(_press_at) > 8.0:
		_press_at = NO_POS
		_dragging = true
		_user_pos = _box.position
		_box.mouse_default_cursor_shape = Control.CURSOR_DRAG
		return
	if e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT and not e.pressed:
		if _press_at == NO_POS:
			return
		_press_at = NO_POS
		if Engine.get_process_frames() - _link_frame < 60:
			return
		if _type_tween and _type_tween.is_running():
			_type_tween.kill()
			_text.visible_ratio = 1.0
		elif _waiting_click:
			_advance()


func _advance() -> void:
	if _type_tween and _type_tween.is_running():
		_type_tween.kill()
		_text.visible_ratio = 1.0
		return
	_next_step()


# --- Building the UI -----------------------------------------------------------------

## Chef Miso's box: paper card docked bottom-LEFT (so the restaurant entrance
## stays visible), portrait, gold name tab, step counter, Skip tour and Next.
var _next_btn: Button
var _skip_btn: Button


func _build_box() -> void:
	_box = PanelContainer.new()
	_box.size = Vector2(BOX_W, BOX_H)
	_box.custom_minimum_size = Vector2(BOX_W, BOX_H)
	_box.add_theme_stylebox_override("panel", Paper.panel(Vector4(22, 30, 26, 14)))
	_box.mouse_filter = Control.MOUSE_FILTER_STOP
	_box.gui_input.connect(_on_box_input)
	_root.add_child(_box)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 16)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_box.add_child(row)
	var frame := PanelContainer.new()
	var fsb := StyleBoxFlat.new()
	fsb.bg_color = Color(Paper.INK, 0.1)
	fsb.set_corner_radius_all(14)
	frame.add_theme_stylebox_override("panel", fsb)
	frame.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(frame)
	var face := TextureRect.new()
	face.texture = load(MENTOR) if ResourceLoader.exists(MENTOR) else null
	face.custom_minimum_size = Vector2(124, 150)   # bigger bust portrait
	face.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	face.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	face.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	face.mouse_filter = Control.MOUSE_FILTER_IGNORE
	frame.add_child(face)
	var v := VBoxContainer.new()
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_theme_constant_override("separation", 4)
	row.add_child(v)
	var head := HBoxContainer.new()
	head.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(head)
	var tab := PanelContainer.new()
	var tsb := StyleBoxFlat.new()
	tsb.bg_color = Paper.GOLD
	tsb.set_corner_radius_all(12)
	tsb.content_margin_left = 14
	tsb.content_margin_right = 14
	tsb.content_margin_top = 0
	tsb.content_margin_bottom = 2
	tab.add_theme_stylebox_override("panel", tsb)
	tab.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tab.add_child(Paper.label("Chef Miso", 20, Paper.DARK, true))
	head.add_child(tab)
	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sp.mouse_filter = Control.MOUSE_FILTER_IGNORE
	head.add_child(sp)
	_step_label = Paper.label("", 17, Paper.INK_SOFT)
	head.add_child(_step_label)
	_text = RichTextLabel.new()
	_text.bbcode_enabled = true
	_text.fit_content = false
	# Long lines: the box grows (up to BOX_MAX_H), then the text scrolls with the
	# mouse wheel or by dragging the scroll bar (works in the web build too).
	_text.scroll_active = true
	_text.scroll_following = true
	_text.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_text.mouse_filter = Control.MOUSE_FILTER_PASS
	_text.add_theme_font_size_override("normal_font_size", 21)
	_text.add_theme_font_size_override("bold_font_size", 21)
	_text.add_theme_color_override("default_color", Paper.INK)
	_text.add_theme_constant_override("line_separation", 2)
	v.add_child(_text)
	_text.meta_underlined = true
	_text.meta_hover_started.connect(func(m): _show_word(String(m)))
	_text.meta_hover_ended.connect(func(_m): _hide_word())
	_text.meta_clicked.connect(func(m):
		_link_frame = Engine.get_process_frames()   # a tap on a word is not "Next"
		_show_word(String(m)))
	_quiz_box = HFlowContainer.new()
	_quiz_box.add_theme_constant_override("h_separation", 10)
	_quiz_box.add_theme_constant_override("v_separation", 8)
	_quiz_box.hide()
	v.add_child(_quiz_box)
	_move_box = HBoxContainer.new()
	_move_box.add_theme_constant_override("separation", 10)
	_move_box.hide()
	var ml := Paper.label("Move the line with the cursor:", 17, Paper.INK_SOFT)
	ml.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_move_box.add_child(ml)
	for up in [true, false]:
		var mb := Paper.button("▲ Up" if up else "▼ Down", false, 18)
		mb.custom_minimum_size = Vector2(110, 48)
		mb.tooltip_text = "Click a green line first (or use Alt + ↑ / ↓)"
		mb.pressed.connect(func():
			if game and game.programming_panel.visible:
				game.programming_panel.move_caret_line(up))
		_move_box.add_child(mb)
	v.add_child(_move_box)
	var foot := HBoxContainer.new()
	foot.add_theme_constant_override("separation", 10)
	v.add_child(foot)
	_more = Paper.label("", 16, Paper.INK_SOFT)
	_more.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_more.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	foot.add_child(_more)
	_ex_btn = Paper.button("Show example", false, 17)
	_ex_btn.custom_minimum_size = Vector2(150, 46)
	_ex_btn.tooltip_text = "Chef Miso's hints: first what to think about, then which command, then the line"
	_ex_btn.pressed.connect(_toggle_example)
	_ex_btn.hide()
	foot.add_child(_ex_btn)
	# Skip lives in the header as a small text link (it used to sit next to Next
	# and looked like it, so players clicked it by mistake), and it asks twice.
	_skip_btn = Button.new()
	_skip_btn.text = "Skip tutorial"
	_skip_btn.flat = true
	_skip_btn.focus_mode = Control.FOCUS_NONE
	_skip_btn.add_theme_font_size_override("font_size", 16)
	for c in ["font_color", "font_focus_color"]:
		_skip_btn.add_theme_color_override(c, Color(Paper.INK_SOFT, 0.8))
	_skip_btn.add_theme_color_override("font_hover_color", Paper.INK)
	_skip_btn.add_theme_color_override("font_pressed_color", Paper.INK)
	_skip_btn.tooltip_text = "Skip Chef Miso's tutorial (his C quests stay in your Quest Log)"
	_skip_btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_skip_btn.pressed.connect(_on_skip_pressed)
	head.add_child(_skip_btn)
	# Hide (−): folds the box into a small "Chef Miso" tab at the bottom left.
	var hide_btn := Paper.button("−", false, 22)
	hide_btn.custom_minimum_size = Vector2(44, 38)
	hide_btn.focus_mode = Control.FOCUS_NONE
	hide_btn.tooltip_text = "Hide Chef Miso's box (click the Chef Miso tab to bring it back)"
	hide_btn.pressed.connect(func(): set_hidden(true))
	head.add_child(hide_btn)
	_box.tooltip_text = "Drag to move Chef Miso's box · double-click to put it back"
	_next_btn = Paper.button("Next ▸", true, 17)
	_next_btn.custom_minimum_size = Vector2(118, 46)
	_next_btn.pressed.connect(_advance)
	foot.add_child(_next_btn)
	var vs := Vector2(1920, 1080)
	_box.position = Vector2(16, vs.y - BOX_H - 16)
	_build_mini()


# --- Tap-to-explain words -------------------------------------------------------------

const Glossary := preload("res://data/help/glossary.gd")
var _word_card: PanelContainer
var _word_text: RichTextLabel
var _link_frame := -1000


func _show_word(key: String) -> void:
	var bb := Glossary.explain(key)
	if bb == "":
		return
	if _word_card == null:
		_word_card = PanelContainer.new()
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color("1d140f", 0.98)
		sb.border_color = Color("9ec9ff")
		sb.set_border_width_all(2)
		sb.set_corner_radius_all(12)
		sb.set_content_margin_all(14)
		_word_card.add_theme_stylebox_override("panel", sb)
		_word_card.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_word_text = RichTextLabel.new()
		_word_text.bbcode_enabled = true
		_word_text.fit_content = true
		_word_text.scroll_active = false
		_word_text.custom_minimum_size.x = 380
		_word_text.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_word_text.add_theme_font_size_override("normal_font_size", 18)
		_word_text.add_theme_font_size_override("bold_font_size", 18)
		_word_text.add_theme_font_size_override("mono_font_size", 18)
		_word_text.add_theme_color_override("default_color", Paper.INK)
		_word_card.add_child(_word_text)
		_root.add_child(_word_card)
	_word_text.text = bb
	_word_card.reset_size()
	_word_card.show()
	var vs := _root.get_viewport_rect().size
	var mp := _root.get_viewport().get_mouse_position()
	_word_card.position = Vector2(clampf(mp.x - 40, 8, vs.x - _word_card.size.x - 8), clampf(mp.y - _word_card.size.y - 18, 8, vs.y - _word_card.size.y - 8))


func _hide_word() -> void:
	if _word_card:
		_word_card.hide()


# --- Move / hide the box -------------------------------------------------------------

const NO_POS := Vector2(-99999, -99999)
## Where the player dragged the box (NO_POS = automatic place). Kept for the session.
static var _user_pos := NO_POS
static var _hidden := false
var _dragging := false
var _press_at := NO_POS
var _mini: Button
var _mini_pulse: Tween


func _build_mini() -> void:
	_mini = Paper.button("Chef Miso  ▴", true, 18)
	_mini.custom_minimum_size = Vector2(190, 48)
	_mini.focus_mode = Control.FOCUS_NONE
	_mini.tooltip_text = "Show Chef Miso's box again"
	_mini.pressed.connect(func(): set_hidden(false))
	_mini.hide()
	_root.add_child(_mini)


func _place_mini(vs: Vector2) -> void:
	if _mini and _mini.visible:
		# Bottom centre, just right of the side rail.
		_mini.position = Vector2(150, vs.y - _mini.size.y - 16)


## Hide or show Chef Miso's box. While hidden, Space does nothing, and the
## tab glows when he has something new to say.
func set_hidden(on: bool) -> void:
	_hidden = on
	_box.visible = not on
	_hide_word()
	if _example_card:
		_example_card.visible = _example_card.visible and not on
	_mini.visible = on
	_mini.text = "Chef Miso  ▴"
	if _mini_pulse:
		_mini_pulse.kill()
	_mini.modulate = Color.WHITE
	if not on and _example_code != "":
		_show_example(_example_code)


func _ping_mini() -> void:
	if not _hidden or _mini == null:
		return
	_mini.text = "Chef Miso  •  new"
	if _mini_pulse:
		_mini_pulse.kill()
	_mini_pulse = create_tween().set_loops()
	_mini_pulse.tween_property(_mini, "modulate", Color(1.25, 1.25, 1.25), 0.5)
	_mini_pulse.tween_property(_mini, "modulate", Color.WHITE, 0.5)


func _reset_box_pos() -> void:
	_user_pos = NO_POS
	_dragging = false


var _skip_armed := false


## First click: "Really skip? Click again" (3 s). Second click: skip.
func _on_skip_pressed() -> void:
	if not _skip_armed:
		_skip_armed = true
		_skip_btn.text = "Really skip? Click again"
		_skip_btn.add_theme_color_override("font_color", Paper.RED)
		await get_tree().create_timer(3.0).timeout
		if _skip_armed:
			_disarm_skip()
		return
	_disarm_skip()
	_skip_tour()


func _disarm_skip() -> void:
	_skip_armed = false
	_skip_btn.text = "Skip tutorial"
	_skip_btn.add_theme_color_override("font_color", Color(Paper.INK_SOFT, 0.8))


## Skip tour: jump to Chef Miso's first coding quest, or end the tour if the
## quests are already under way (they stay in the Quest Log).
func _skip_tour() -> void:
	if _i < 0:
		return
	for k in range(_i + 1, _steps.size()):
		if _steps[k].has("quest_index") and not _steps[_i].has("quest_index"):
			var done_q := GameState.miso_progress(_level)
			# Skip straight to the first unfinished quest.
			for j in range(k, _steps.size()):
				if int(_steps[j].get("quest_index", -1)) >= done_q:
					_i = j - 1
					_next_step()
					return
	_end()


func _build_quest() -> void:
	_quest = PanelContainer.new()
	_quest.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.98, 0.9, 0.62)
	sb.border_color = Color(0.55, 0.36, 0.12)
	sb.set_border_width_all(3)
	sb.set_corner_radius_all(10)
	sb.content_margin_left = 18
	sb.content_margin_right = 18
	sb.content_margin_top = 8
	sb.content_margin_bottom = 8
	_quest.add_theme_stylebox_override("panel", sb)
	_quest_text = RichTextLabel.new()
	_quest_text.bbcode_enabled = true
	_quest_text.fit_content = true
	_quest_text.autowrap_mode = TextServer.AUTOWRAP_OFF
	_quest_text.scroll_active = false
	_quest_text.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_quest_text.add_theme_font_size_override("normal_font_size", 23)
	_quest_text.add_theme_font_size_override("bold_font_size", 23)
	_quest_text.add_theme_color_override("default_color", Color(0.25, 0.14, 0.06))
	_quest.add_child(_quest_text)
	_root.add_child(_quest)
	_quest.hide()


func _build_arrow() -> void:
	_arrow = Control.new()
	_arrow.set_anchors_preset(Control.PRESET_FULL_RECT)
	_arrow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_arrow.draw.connect(_draw_arrow)
	_root.add_child(_arrow)


## A pulsing ring around the target and a bouncing arrow pointing at it
## (from below for things at the top of the screen, from above otherwise).
func _draw_arrow() -> void:
	var r := _target_rect
	if r.size == Vector2.ZERO:
		return
	var c := r.get_center()
	var pulse := 0.5 + 0.5 * sin(_time * 5.0)
	var ring := StyleBoxFlat.new()
	ring.draw_center = false
	ring.border_color = Color(1, 0.85, 0.3, 0.55 + 0.4 * pulse)
	ring.set_border_width_all(5)
	ring.set_corner_radius_all(16)
	if _point == "code_body":
		_arrow.draw_style_box(ring, r.grow(2.0 + pulse * 2.0))
		return  # an arrow would cover the code above; the glowing ring is enough
	_arrow.draw_style_box(ring, r.grow(8.0 + pulse * 5.0))
	var bob := sin(_time * 6.0) * 10.0
	var up := c.y < 300.0
	var tip := Vector2(c.x, (r.end.y + 18 + bob) if up else (r.position.y - 18 - bob))
	var d := -1.0 if up else 1.0   # arrow body extends away from the tip
	var body := PackedVector2Array([tip, tip + Vector2(-26, -34 * d), tip + Vector2(-11, -34 * d),
		tip + Vector2(-11, -70 * d), tip + Vector2(11, -70 * d), tip + Vector2(11, -34 * d), tip + Vector2(26, -34 * d)])
	var outline := body.duplicate()
	outline.append(tip)
	_arrow.draw_colored_polygon(body, Color(1, 0.78, 0.25))
	_arrow.draw_polyline(outline, Color(0.35, 0.18, 0.05), 4.0, true)


func _type(bbcode: String) -> void:
	_hide_word()
	_text.text = Glossary.linkify(bbcode)
	_text.visible_ratio = 0.0
	if _type_tween:
		_type_tween.kill()
	_type_tween = create_tween()
	var n := maxi(1, _text.get_total_character_count())
	_type_tween.tween_property(_text, "visible_ratio", 1.0, clampf(n / 55.0, 0.3, 3.0))


func _pop(c: Control) -> void:
	c.pivot_offset = c.size * 0.5
	c.scale = Vector2(0.8, 0.8)
	var tw := create_tween()
	tw.tween_property(c, "scale", Vector2.ONE, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


# --- The scripts ---------------------------------------------------------------------

## The window a move / resize quest is about (step "win": "library", default Lessons).
func _step_window() -> Control:
	var st: Dictionary = _steps[_i] if _i >= 0 and _i < _steps.size() else {}
	return game.library_panel if st.get("win", "") == "library" else game.tutorial_window


## What each staff member's printf thought bubble says right now.
func _speech_texts() -> Dictionary:
	var out := {}
	for s in game.staff_root.get_children():
		var b = s.get("_speech")
		if b != null and "staff_name" in s:
			out[s.staff_name] = b.text
	return out


func _player_name() -> String:
	var n: String = GameState.manager_name
	return n if n.strip_edges() != "" else "Chef"


func _first_staff() -> String:
	for s in game.staff_root.get_children():
		if "staff_name" in s:
			return s.staff_name
	return "your cook"


## The level's tour with Chef Miso's hands-on coding quest for each new C topic
## (at the "quests_here" marker, or after the tour's lesson step).
func steps_for(level: int) -> Array:
	if GameState.short_tour:
		return _short_tour(level)
	var tour := _walkthrough(level, true)
	var quests: Array = MisoQuests.for_level(level)
	var who := _first_staff()
	var qsteps: Array = []
	for k in quests.size():
		var q: Dictionary = quests[k]
		var head := "[b]Quest %d of %d: %s[/b]\n" % [k + 1, quests.size(), q.topic]
		# 1 Watch: a short demo run before the player tries it.
		if q.has("demo") and not GameState.short_tour:
			qsteps.append({"demo": q.demo.code, "point": "code", "until": "demo", "lock": true, "stage": "Watch", "qn": k,
				"say": head + String(q.demo.say).replace("{who}", who)})
		# 2 Try: change / fill / order / write / fix, with Chef Miso's hint ladder.
		var hints: Array = []
		for h in q.get("hints", []):
			hints.append(String(h).replace("{who}", who).replace("{name}", _player_name()))
		qsteps.append({"quest_index": k, "example": q.example, "point": "code_body", "customer": q.get("customer", ""), "broken": q.get("broken", ""), "starter": q.get("starter", ""),
			"mode": q.get("mode", ""), "editable": q.get("editable", []), "hints": hints, "stage": "Try", "qn": k, "setup": q.get("setup", ""),
			"do": String(q.do).replace("{who}", who), "until": "miso:%d" % k,
			"say": head + String(q.say).replace("{who}", who)})
		# 3 Check: one quick question.
		if q.has("quiz"):
			qsteps.append({"quiz": q.quiz, "until": "quiz", "stage": "Check", "qn": k,
				"say": head + "[color=#9fd98a][b]✔ Quest done![/b][/color] Quick check: " + String(q.quiz.q)})
	var out: Array = []
	var placed := false
	for st in tour:
		if st.has("quests_here"):
			out.append_array(qsteps)
			placed = true
		else:
			out.append(st)
	if not placed and not qsteps.is_empty():
		out.append({"do": "Close the Lessons window when you're ready to code.", "say": "Now let's [b]practise[/b]! For each new C idea I'll give you a small coding quest. Close the Lessons window when you're ready ([b]T[/b] opens it again any time).", "until": "lessons_closed"})
		out.append_array(qsteps)
		out.append({"say": "Every C quest for this level is done. Great coding, chef! ★"})
	return out


## "I know some C": a quick tour; Chef Miso's C quests wait in the Quest Log.
func _short_tour(level: int) -> Array:
	var who := _first_staff()
	var log_step := {"say": "Your [b]Quest Log[/b] (left side, [b]G[/b]) lists Chef Miso's C quests one at a time, then the [b]Level Challenge[/b] and the restaurant goals. Press [b]Show example[/b] there if you need a hint.", "point": "goals"}
	if level == 1:
		return [
			{"do": "Move with [b]WASD[/b] or the [b]arrow keys[/b].", "say": "Welcome, chef! I'm [b]Chef Miso[/b]. You're the cat in the apron: walk with [b]WASD[/b] or the [b]arrow keys[/b].", "until": "moved", "point": "manager"},
			{"do": "Walk to %s and press [b]E[/b]." % who, "say": "Go in through the [b]front door[/b] and walk up to [b]%s[/b] (you can talk across the counter), then press [b]E[/b] to open the code editor." % who, "until": "panel_open", "point": "staff"},
			{"do": "Drag the editor's [b]title bar[/b] to move it.", "say": "Windows can go anywhere: hold the mouse on the editor's [b]title bar[/b] and drag it.", "until": "editor_moved", "point": "editor_title"},
			{"do": "Drag the [b]corner grip[/b] (bottom right) to resize the editor.", "say": "Drag the [b]corner grip[/b] at the bottom right to make it bigger or smaller. Every window (Lessons, Recipe Book...) works the same way.", "until": "resized", "point": "grip"},
			{"say": "Write C and press [b]Run[/b]; printf output shows in %s's thought bubble. Buy ingredients at the Night Market ([b]M[/b])." % who},
			{"say": "Your [b]Quest Log[/b] ([b]G[/b]) has Chef Miso's C quests, the Level Challenge and the goals. [b]Lessons[/b] ([b]T[/b]) explain every C idea. Have fun!", "point": "goals"},
		]
	var full := _walkthrough(level)
	var out: Array = []
	for st in full:
		if not st.has("until"):
			out.append(st)
		if out.size() >= 2:
			break
	out.append(log_step)
	return out


func _walkthrough(level: int, keep_marker := false) -> Array:
	var all := _walkthrough_steps(level)
	if keep_marker:
		return all
	return all.filter(func(st): return not st.has("quests_here"))


func _walkthrough_steps(level: int) -> Array:
	var who := _first_staff()
	match level:
		1:
			# Dec 2: as short as possible. Walk, open the editor, then learn by
			# doing (each quest is Watch -> Try -> Check). The Market, orders and
			# upgrades are explained the first time they matter.
			return [
				{"say": "Welcome to [b]Byte n' Bite[/b], chef! I'm [b]Chef Miso[/b]. Your staff cook whatever you [b]program[/b] them to do in C. Every lesson is the same: [b]watch[/b], [b]try[/b], [b]check[/b]."},
				{"do": "Move with [b]WASD[/b] or the [b]arrow keys[/b].", "say": "You're the cat in the apron, the [b]Manager[/b]. Take a little walk with [b]WASD[/b] or the [b]arrow keys[/b].", "until": "moved", "point": "manager"},
				{"do": "Walk to %s and press [b]E[/b]." % who, "say": "Go in through the [b]front door[/b] and walk up to [b]%s[/b], your cook (you can talk across the counter). Press [b]E[/b] to open her program." % who, "until": "panel_open", "point": "staff"},
				{"quests_here": true},
				{"load_eggsilog": true, "say": "You did it! Customers are coming: they all order [b]Today's Special[/b]. I put your [b]Eggsilog[/b] program back in %s's editor: press [b]E[/b] on her and [b]Run[/b] it for each customer. Stuck later? [b]Lessons[/b] ([b]T[/b]) explain every C idea." % who, "point": "special"},
			]
		2:
			# Dec 3: like Level 1, short intro, then Watch -> Try -> Check quests.
			return [
				{"say": "Welcome to the [b]Small Diner[/b]! [b]John[/b] joins your kitchen. Customers now choose from the [b]whole menu[/b], so your staff must [b]decide[/b] what to cook. That's what [b]if / else[/b] is for."},
				{"say": "New customers show a [b]?[/b] bubble: [b]take_order()[/b] asks them and returns the dish they want. Food can [b]burn[/b] now: [b]is_burnt()[/b] tells you, [b]trash()[/b] throws it away."},
				{"quests_here": true},
				{"say": "Decisions done! Customers are coming: use [b]take_order()[/b] and [b]if / else[/b] to cook what each one wants (new dishes are in the Recipe Book, [b]R[/b]). [b]Lessons[/b] ([b]T[/b]) has the whole chapter.", "point": "goals"},
			]
		3:
			return [
				{"say": "Welcome to the [b]Neighborhood Cafe[/b]! It's busier now, so your staff should keep working [b]all shift long[/b] instead of one dish per Run. That's what [b]loops[/b] are for."},
				{"quests_here": true},
				{"say": "Loops done! Try a waiter that loops [b]take_order()[/b] + [b]post_order()[/b], and a cook that loops [b]check_counter()[/b]. [b]stock()[/b], [b]doneness()[/b] and [b]flip()[/b] help too. [b]Lessons[/b] ([b]T[/b]) explains them.", "point": "board"},
			]
		4:
			# Dec 4: short intro, then Watch -> Try -> Check quests (like Levels 1-3).
			return [
				{"say": "Welcome to the [b]Busy Eatery[/b]! Big dishes need many ingredients, and [b]arrays[/b] keep a whole list of values in one variable."},
				{"quests_here": true},
				{"say": "Arrays done! [b]recipe()[/b] + [b]cook_station()[/b] in one loop can cook any dish, and [b]orders(list)[/b] copies the waiting tickets. [b]Lessons[/b] ([b]T[/b]) has the whole chapter.", "point": "goals"},
			]
		5:
			return [
				{"say": "Welcome to the [b]Grand Restaurant[/b]! Programs get long here, so you'll write your [b]own functions[/b] and reuse them."},
				{"say": "Big kitchens run on [b]plates[/b]: each dish takes a clean one from the [b]DISH_RACK[/b], and served plates come back dirty to the [b]SINK[/b].", "point": "sink"},
				{"quests_here": true},
				{"say": "Functions done! Save the ones you like in your [b]Library[/b] ([b]L[/b]) so every staff member can use them. That's every C idea, chef. Congratulations! ★", "point": "hud:library"},
			]
	return []


# --- Coding quests: example card and progress -------------------------------------

var _example_card: PanelContainer
var _example_text: RichTextLabel
var _example_code := ""


## The example code for the current coding quest, above the dialogue box,
## with a Copy button.
func _show_example(code: String) -> void:
	_example_code = code
	if _example_card == null:
		_example_card = PanelContainer.new()
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color(0.1, 0.08, 0.07, 0.97)
		sb.border_color = Color(0.93, 0.72, 0.38)
		sb.set_border_width_all(3)
		sb.set_corner_radius_all(10)
		sb.content_margin_left = 16
		sb.content_margin_right = 16
		sb.content_margin_top = 10
		sb.content_margin_bottom = 10
		_example_card.add_theme_stylebox_override("panel", sb)
		var v := VBoxContainer.new()
		v.add_theme_constant_override("separation", 6)
		_example_card.add_child(v)
		var head := HBoxContainer.new()
		v.add_child(head)
		var t := Label.new()
		t.text = "Example"
		t.add_theme_font_size_override("font_size", 18)
		t.add_theme_color_override("font_color", Color(1, 0.8, 0.45))
		t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		head.add_child(t)
		var copy := Button.new()
		copy.text = "Copy"
		copy.focus_mode = Control.FOCUS_NONE
		copy.add_theme_font_size_override("font_size", 16)
		copy.pressed.connect(func():
			DisplayServer.clipboard_set(_example_code)
			copy.text = "Copied!"
			get_tree().create_timer(1.2).timeout.connect(func(): copy.text = "Copy"))
		head.add_child(copy)
		_example_text = RichTextLabel.new()
		_example_text.bbcode_enabled = false
		_example_text.fit_content = true
		_example_text.autowrap_mode = TextServer.AUTOWRAP_OFF
		_example_text.scroll_active = false
		_example_text.custom_minimum_size = Vector2(380, 0)
		_example_text.add_theme_font_override("normal_font", preload("res://scenes/ui/common/ui_art.gd").mono())
		_example_text.add_theme_font_size_override("normal_font_size", 17)
		_example_text.add_theme_color_override("default_color", Color(0.85, 0.95, 0.78))
		v.add_child(_example_text)
		_root.add_child(_example_card)
	_example_card.visible = code != "" and not _hidden
	if code != "":
		_example_text.text = code
		_example_card.reset_size()


func _place_example() -> void:
	if _example_card == null or not _example_card.visible:
		return
	_example_card.reset_size()
	var q_top := _quest.position.y if _quest.visible else _box.position.y
	var y := q_top - _example_card.size.y - 10
	if y < 10.0:  # box dragged near the top: show the example under it
		y = _box.position.y + _box.size.y + 10
	_example_card.position = Vector2(_box.position.x + BOX_W - _example_card.size.x - 10, y)
