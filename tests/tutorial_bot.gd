extends Node
## Level 1 tutorial bot: plays the Watch -> Try -> Check tutorial like a beginner
## (2 wrong runs + hints on quest 1, a blank run on quest 3, a line move on
## quest 4), prints runs / hints / seconds per quest, and saves screenshots in
## user://tutorial_bot/. Run TutorialBot.tscn (F6) with a 1920x1080 window.
const GAME := preload("res://scenes/game/Game.tscn")
const MQ := preload("res://data/help/miso_quests.gd")
var out := ""
var shots := 0
func shot(n: String) -> void:
	await get_tree().create_timer(0.5).timeout
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(out + n + ".png")
	print("shot ", n)

func wait(t: float) -> void:
	await get_tree().create_timer(t).timeout

func _ready() -> void:
	out = OS.get_user_data_dir() + "/tutorial_bot/"
	DirAccess.make_dir_recursive_absolute(out)
	# LV=2 (environment) plays the Level 2 tutorial instead, with the earlier levels done.
	var lv := int(OS.get_environment("LV")) if OS.get_environment("LV") != "" else 1
	GameState.reset()
	if lv > 1:
		GameState.restaurant_level = lv
		for e in range(1, lv):
			GameState.guides_done.append(e)
			GameState.tutorials_seen.append(e)
			GameState.quest_progress[str(e)] = MQ.for_level(e).size()
	GameState.manager_name = "Chris"
	GameState.game_name = "Chris's Kitchen"
	var g = GAME.instantiate(); add_child(g)
	await wait(2.5)
	var guide = g.guide
	var pp = g.programming_panel
	var quests: Array = MQ.for_level(lv)
	var t0 := Time.get_ticks_msec()
	var seen := {}
	var guard := 0
	while guide.is_running() and guard < 400:
		guard += 1
		var st: Dictionary = guide.current_step()
		var key := "%d" % guide._i
		var first := not seen.has(key)
		seen[key] = true
		var until := String(st.get("until", ""))
		if guide._step_done:
			# Task done: Chef Miso waits for Space / Next.
			if int(st.get("qn", -1)) == 0 and st.has("quest_index"):
				await shot("t02d_quest_done_wait_next")
			guide._advance()
			await wait(0.3)
			continue
		if until == "":
			if first:
				await wait(1.2)
				if guide._i == 0: await shot("t00_welcome")
				if st.get("load_eggsilog", false): await shot("t90_end")
			guide._advance()
			await wait(0.3)
			continue
		match until:
			"moved":
				g.manager.global_position += Vector2(80, 0)
				await wait(0.4)
			"panel_open":
				g._open_programming_panel(g._staff_list()[0])
				await wait(0.6)
			"demo":
				if first and int(st.qn) in [0, 3] and lv == 1:
					await wait(1.5)
					await shot("t%02d_watch_q%d" % [int(st.qn) * 3 + 1, int(st.qn) + 1])
				await wait(1.0)
			"quiz":
				var q: Dictionary = st.quiz
				if first and int(st.qn) == 0:
					await wait(1.0)
					await shot("L%d_t03_check_q1" % lv)
				var right := String(q.options[int(q.answer)])
				for b in guide._quiz_box.get_children():
					if b.text == right:
						b.pressed.emit()
				await wait(0.8)
				if int(st.qn) == 0:
					await shot("t03b_check_right")
				guide._advance()
				await wait(0.3)
			_:
				if until.begins_with("miso:"):
					var k := int(until.substr(5))
					var q: Dictionary = quests[k]
					if not pp.visible:
						g._open_programming_panel(g._staff_list()[0])
						await wait(0.5)
					await wait(1.2)
					await shot("L%d_q%d_try" % [lv, k + 1])
					if k == 0 and lv == 1:
						# A beginner's mistakes first: run twice without the name.
						for n in 2:
							pp._on_run_pressed()
							await wait(2.5)
						await shot("t02b_stuck_hint_offered")
						guide._toggle_example()
						await wait(0.8)
						guide._toggle_example()
						await wait(0.8)
						await shot("t02c_hint2")
					if k == 2 and lv == 1:
						pp._on_run_pressed()   # blank still there
						await wait(0.6)
						await shot("t08b_blank_message")
					if k == 3 and lv == 1:
						pp.code_edit.set_caret_line(15)
						pp.move_caret_line(true)
						await wait(0.4)
						await shot("t11b_order_moved")
					var code: String = String(q.get("answer", ""))
					if code == "":
						code = "int main() {\n    int eggs = 2;\n    float price = 30.50;\n    printf(\"Eggs: %d  Price: %.2f\\n\", eggs, price);\n    return 0;\n}\n"
					pp.set_locked_frame("")
					pp.code_edit.text = code
					pp._on_run_pressed()
					var w := 0.0
					while not guide._step_done and w < 60.0:
						await wait(0.5)
						w += 0.5
					print("quest ", k + 1, " ", q.topic, " done=", w < 60.0, " in ", w, "s")
				else:
					await wait(0.5)
	print("TUTORIAL END guard=", guard, " time=", (Time.get_ticks_msec() - t0) / 1000.0, "s")
	print("quest progress: ", GameState.miso_progress(lv), "/", quests.size())
	print("stats: ", GameState.tutorial_stats)
	await wait(1.0)
	await shot("t99_after")
	get_tree().quit()
