extends RefCounted
## Fix-the-Bug quests: optional, two per restaurant level, in the Quest Log
## (they open once Chef Miso's quests for the level are done). Clicking one
## opens the code editor for a staff member with a buggy program loaded; the
## quest is done when a Run finishes without errors and the check below passes.
## The staff member's own program is saved first and comes back afterwards.
##
## Quest: {"id", "title", "story" (BBCode: what's wrong, from the player's view),
##         "task" (what a fixed program does), "broken" (the buggy C program),
##         "answer" (a fixed version, for the admin panel and the tests),
##         "hint" (shown after a Run that didn't fix it), "check", "coins", "exp"}

const QUESTS := {
	1: [
		{"id": "b1_semicolons", "title": "The silent receipt", "check": "b1_semicolons", "coins": 30, "exp": 50,
			"story": "Jane's receipt program won't even start. Press [b]Run[/b] and read the red message in the Output.",
			"task": "Fix it so Jane prints [b]Eggs: 2[/b].",
			"hint": "Every statement ends with ;  The Output names the line: check the END of that line and the one above.",
			"broken": "// Jane's receipt. It won't run!\nint main() {\n    int eggs = 2\n    printf(\"Eggs: %d\\n\", eggs)\n    return 0;\n}\n",
			"answer": "int main() {\n    int eggs = 2;\n    printf(\"Eggs: %d\\n\", eggs);\n    return 0;\n}\n"},
		{"id": "b1_station", "title": "The egg that won't cook", "check": "b1_station", "coins": 40, "exp": 60,
			"story": "This Eggsilog program stops halfway: the egg is taken to the wrong station.",
			"task": "Fix it so Jane cooks the egg and assembles the Eggsilog.",
			"hint": "Rice cooks at the RICE_COOKER, but an egg cooks on the GRILL.",
			"broken": "int main() {\n    go_to(FRIDGE);\n    pick_up(RICE);\n    go_to(RICE_COOKER);\n    cook();\n    go_to(ASSEMBLY);\n    plate();\n    go_to(FRIDGE);\n    pick_up(EGG);\n    go_to(RICE_COOKER);   // the bug is on this line\n    cook();\n    go_to(ASSEMBLY);\n    plate();\n    assemble(EGGSILOG);\n    return 0;\n}\n",
			"answer": "int main() {\n    go_to(FRIDGE);\n    pick_up(RICE);\n    go_to(RICE_COOKER);\n    cook();\n    go_to(ASSEMBLY);\n    plate();\n    go_to(FRIDGE);\n    pick_up(EGG);\n    go_to(GRILL);\n    cook();\n    go_to(ASSEMBLY);\n    plate();\n    assemble(EGGSILOG);\n    return 0;\n}\n"},
	],
	2: [
		{"id": "b2_break", "title": "Two orders for one", "check": "b2_break", "coins": 40, "exp": 70,
			"story": "The order is Eggsilog, but Jane says she'll cook a Hotsilog too! A [b]case[/b] is missing something.",
			"task": "Fix it so Jane prints only [b]Cook Eggsilog[/b].",
			"hint": "Without break; a switch keeps running into the next case. End each case with break;",
			"broken": "int main() {\n    int dish = EGGSILOG;\n    switch (dish) {\n        case EGGSILOG:\n            printf(\"Cook Eggsilog\\n\");\n        case HOTSILOG:\n            printf(\"Cook Hotsilog\\n\");\n            break;\n    }\n    return 0;\n}\n",
			"answer": "int main() {\n    int dish = EGGSILOG;\n    switch (dish) {\n        case EGGSILOG:\n            printf(\"Cook Eggsilog\\n\");\n            break;\n        case HOTSILOG:\n            printf(\"Cook Hotsilog\\n\");\n            break;\n    }\n    return 0;\n}\n"},
		{"id": "b2_compare", "title": "Just enough coins", "check": "b2_compare", "coins": 40, "exp": 70,
			"story": "Jane should buy eggs when there are [b]50 coins or more[/b]. There are exactly 50, but she saves them instead.",
			"task": "Fix the condition so Jane prints [b]Buy eggs[/b] with 50 coins.",
			"hint": "> means 'more than'. 'More than OR equal to' is >=",
			"broken": "int main() {\n    int coins = 50;\n    if (coins > 50) {\n        printf(\"Buy eggs\\n\");\n    } else {\n        printf(\"Save coins\\n\");\n    }\n    return 0;\n}\n",
			"answer": "int main() {\n    int coins = 50;\n    if (coins >= 50) {\n        printf(\"Buy eggs\\n\");\n    } else {\n        printf(\"Save coins\\n\");\n    }\n    return 0;\n}\n"},
	],
	3: [
		{"id": "b3_off_by_one", "title": "The missing plate", "check": "b3_off_by_one", "coins": 50, "exp": 80,
			"story": "A table ordered 3 plates, but the loop only counts 2 of them.",
			"task": "Fix the loop so it prints [b]Plate 1[/b], [b]Plate 2[/b] and [b]Plate 3[/b].",
			"hint": "Count the rounds: i starts at 1 and stops BEFORE 3. Make it stop after 3 (i <= 3).",
			"broken": "int main() {\n    for (int i = 1; i < 3; i++) {\n        printf(\"Plate %d\\n\", i);\n    }\n    return 0;\n}\n",
			"answer": "int main() {\n    for (int i = 1; i <= 3; i++) {\n        printf(\"Plate %d\\n\", i);\n    }\n    return 0;\n}\n"},
		{"id": "b3_forever", "title": "The never-ending wash", "check": "b3_forever", "coins": 50, "exp": 80,
			"story": "This loop never stops: Jane says the same thing forever. (Press [b]Stop[/b] if it's running.)",
			"task": "Fix it so the loop counts down [b]3, 2, 1[/b] and then ends.",
			"hint": "Something inside the loop must change, or the condition stays true forever. Add left--; inside the { }.",
			"broken": "int main() {\n    int left = 3;\n    while (left > 0) {\n        printf(\"Washing... %d left\\n\", left);\n    }\n    printf(\"All clean!\\n\");\n    return 0;\n}\n",
			"answer": "int main() {\n    int left = 3;\n    while (left > 0) {\n        printf(\"Washing... %d left\\n\", left);\n        left--;\n    }\n    printf(\"All clean!\\n\");\n    return 0;\n}\n"},
	],
	4: [
		{"id": "b4_range", "title": "One slot too far", "check": "b4_range", "coins": 60, "exp": 90,
			"story": "The recipe list has 3 ingredients, but the loop asks for a 4th one that doesn't exist.",
			"task": "Fix the loop so it prints the 3 ingredients with no error.",
			"hint": "With 3 items the indexes are 0, 1 and 2. Use < 3, not <= 3.",
			"broken": "int main() {\n    int items[] = {RICE, EGG, HOTDOG};\n    for (int i = 0; i <= 3; i++) {\n        printf(\"%s\\n\", items[i]);\n    }\n    return 0;\n}\n",
			"answer": "int main() {\n    int items[] = {RICE, EGG, HOTDOG};\n    for (int i = 0; i < 3; i++) {\n        printf(\"%s\\n\", items[i]);\n    }\n    return 0;\n}\n"},
		{"id": "b4_sizeof", "title": "Twelve ingredients?", "check": "b4_sizeof", "coins": 60, "exp": 90,
			"story": "Hotsilog has 3 ingredients, but this program says [b]12 items[/b].",
			"task": "Fix the count so it prints [b]3 items[/b].",
			"hint": "sizeof(items) counts BYTES (4 per int). Divide by the size of one item: sizeof(items) / sizeof(items[0])",
			"broken": "int main() {\n    int items[] = {RICE, EGG, HOTDOG};\n    int n = sizeof(items);\n    printf(\"%d items\\n\", n);\n    return 0;\n}\n",
			"answer": "int main() {\n    int items[] = {RICE, EGG, HOTDOG};\n    int n = sizeof(items) / sizeof(items[0]);\n    printf(\"%d items\\n\", n);\n    return 0;\n}\n"},
	],
	5: [
		{"id": "b5_param", "title": "Every table is table 1", "check": "b5_param", "coins": 70, "exp": 100,
			"story": "greet() is called for table 3 and table 5, but it welcomes 'table 1' both times.",
			"task": "Fix greet() so it prints [b]Welcome, table 3![/b] and [b]Welcome, table 5![/b]",
			"hint": "The function gets the table number in its parameter. Print the parameter with %d instead of the fixed 1.",
			"broken": "void greet(int table) {\n    printf(\"Welcome, table 1!\\n\");\n}\n\nint main() {\n    greet(3);\n    greet(5);\n    return 0;\n}\n",
			"answer": "void greet(int table) {\n    printf(\"Welcome, table %d!\\n\", table);\n}\n\nint main() {\n    greet(3);\n    greet(5);\n    return 0;\n}\n"},
		{"id": "b5_wash", "title": "Dishes pile up", "check": "b5_wash", "coins": 70, "exp": 100,
			"story": "wash_all() should clean every dirty plate, but it never washes a single one.",
			"task": "Fix the loop condition so Jane washes the dirty plates at the SINK.",
			"hint": "dirty_plates() is never below 0. Wash WHILE there are dirty plates: while (dirty_plates() > 0)",
			"broken": "void wash_all() {\n    go_to(SINK);\n    while (dirty_plates() < 0) {\n        wash();\n    }\n}\n\nint main() {\n    wash_all();\n    return 0;\n}\n",
			"answer": "void wash_all() {\n    go_to(SINK);\n    while (dirty_plates() > 0) {\n        wash();\n    }\n}\n\nint main() {\n    wash_all();\n    return 0;\n}\n"},
	],
}


static func for_level(level: int) -> Array:
	return QUESTS.get(level, [])


static func find(id: String) -> Dictionary:
	for lv in QUESTS:
		for q in QUESTS[lv]:
			if q.id == id:
				return q
	return {}


static func level_of(id: String) -> int:
	for lv in QUESTS:
		for q in QUESTS[lv]:
			if q.id == id:
				return int(lv)
	return 0


static func _n(trace: Dictionary, key: String) -> int:
	return int(trace.get("stats", {}).get(key, 0))


static func _printed(trace: Dictionary) -> String:
	var t := ""
	for p in trace.get("printfs", []):
		t += String(p.get("text", ""))
	return t


## Does a finished, error-free run fix the bug?
static func met(check: String, trace: Dictionary) -> bool:
	if bool(trace.get("error", false)):
		return false
	var out := _printed(trace)
	match check:
		"b1_semicolons":
			return out.contains("Eggs: 2")
		"b1_station":
			return _n(trace, "fn:assemble") >= 1
		"b2_break":
			return out.contains("Cook Eggsilog") and not out.contains("Cook Hotsilog")
		"b2_compare":
			return out.contains("Buy eggs") and not out.contains("Save coins")
		"b3_off_by_one":
			return out.contains("Plate 1") and out.contains("Plate 2") and out.contains("Plate 3")
		"b3_forever":
			return out.contains("1 left") and out.contains("All clean!") and not out.contains("0 left")
		"b4_range":
			return out.contains("RICE") and out.contains("EGG") and out.contains("HOTDOG")
		"b4_sizeof":
			return out.contains("3 items")
		"b5_param":
			return out.contains("table 3") and out.contains("table 5")
		"b5_wash":
			return _n(trace, "fn:wash") >= 1
	return false
