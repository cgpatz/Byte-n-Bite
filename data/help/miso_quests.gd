extends RefCounted
## Chef Miso's hands-on C quests: one per C topic, grouped by restaurant level
## (the same order as the lessons). After a level's walkthrough, Chef Miso
## asks the player to USE each new idea in a staff member's real program. The
## gameplay guide (scenes/ui/guide/gameplay_guide.gd) checks the program while
## it runs (the interpreter's counters and printf records) and moves on only
## when it works.
##
## Quest: {"topic", "say" (BBCode), "example" (C code shown in the box),
##         "do" (the quest line; {who} = the staff member), "check" (id handled by met() below)}

const QUESTS := {
	1: [
		{"topic": "Output with printf", "check": "printf",
			"say": "Your first C line! [b]printf[/b] prints text, and the staff member says it. Put the words in double quotes, end with [b]\\n[/b], and greet yourself by name!",
			"example": "printf(\"Good morning!\\n\");",
			"starter": "int main() {\n    // Write your printf line below\n    \n    return 0;\n}\n",
			"do": "Make {who} greet YOU: [b]printf[/b] a line with your name, then press [b]Run[/b]."},
		{"topic": "Fetch an ingredient", "check": "fetch",
			"say": "Staff work through [b]kitchen commands[/b]. First one: walk to a station with [b]go_to()[/b], then grab something with [b]pick_up()[/b]. Station and ingredient names are ALL CAPS. (Station names show above the kitchen while the editor is open.)",
			"example": "go_to(FRIDGE);\npick_up(RICE);",
			"starter": "int main() {\n    // Walk to the fridge and pick up RICE\n    \n    return 0;\n}\n",
			"demo": {"say": "Watch first! {who} runs this little program: [b]go_to(FRIDGE);[/b] walks to the fridge, then [b]pick_up(EGG);[/b] takes an egg. Follow the yellow line in the editor.",
				"code": "int main() {\n    go_to(FRIDGE);\n    pick_up(EGG);\n    return 0;\n}\n"},
			"do": "Make {who} walk to the [b]FRIDGE[/b] and [b]pick_up(RICE)[/b]."},
		{"topic": "Cook it", "check": "cook",
			"say": "Rice is cooked at the [b]RICE_COOKER[/b]. I wrote the first part for you: add the line that cooks it. [b]cook()[/b] cooks whatever the staff member is holding.",
			"example": "go_to(RICE_COOKER);\ncook();",
			"starter": "int main() {\n    go_to(FRIDGE);\n    pick_up(RICE);\n    go_to(RICE_COOKER);\n    // cook it here\n    \n    return 0;\n}\n",
			"demo": {"say": "Watch how cooking works: {who} takes an egg to the [b]GRILL[/b], and [b]cook();[/b] cooks whatever she's holding.",
				"code": "int main() {\n    go_to(FRIDGE);\n    pick_up(EGG);\n    go_to(GRILL);\n    cook();\n    return 0;\n}\n"},
			"answer": "int main() {\n    go_to(FRIDGE);\n    pick_up(RICE);\n    go_to(RICE_COOKER);\n    cook();\n    return 0;\n}\n",
			"do": "Add [b]cook();[/b] so {who} cooks the rice."},
		{"topic": "Plate and serve", "check": "serve", "customer": "EGGSILOG",
			"demo": {"say": "One more thing to watch: cooked food goes on the plate at the [b]ASSEMBLY[/b] with [b]plate();[/b]",
				"code": "int main() {\n    go_to(FRIDGE);\n    pick_up(EGG);\n    go_to(GRILL);\n    cook();\n    go_to(ASSEMBLY);\n    plate();\n    return 0;\n}\n"},
			"say": "A customer wants [b]Eggsilog[/b] (rice + egg)! Cooked food goes on the plate at the [b]ASSEMBLY[/b] with [b]plate()[/b]. The rice part is done for you. The egg cooks on the [b]GRILL[/b].",
			"example": "go_to(GRILL); cook();\ngo_to(ASSEMBLY); plate();\nassemble(EGGSILOG);\nserve();",
			"starter": "int main() {\n    // Rice: done for you\n    go_to(FRIDGE);\n    pick_up(RICE);\n    go_to(RICE_COOKER);\n    cook();\n    go_to(ASSEMBLY);\n    plate();\n\n    // Egg: fetch it, cook it on the GRILL, plate it\n    go_to(FRIDGE);\n    pick_up(EGG);\n    \n\n    // Then assemble(EGGSILOG); and serve();\n    \n    return 0;\n}\n",
			"do": "Finish the egg, then [b]assemble(EGGSILOG);[/b] and [b]serve();[/b]"},
		{"topic": "int variables and %d", "check": "int",
			"say": "A [b]variable[/b] stores a value. [b]int[/b] holds whole numbers; print it with [b]%d[/b] and put the variable after the quotes.",
			"example": "int eggs = 3;\nprintf(\"Eggs: %d\\n\", eggs);",
			"do": "Make an [b]int[/b] variable and print it with [b]%d[/b]."},
		{"topic": "float and %.2f", "check": "float",
			"say": "[b]float[/b] holds decimals, like prices. [b]%.2f[/b] prints it with 2 decimals. Kitchen bonus: when a program serves food, a variable named [b]price[/b] is what the customer pays (up to 25% over the menu).",
			"example": "float price = 30.50;\nprintf(\"Price: %.2f\\n\", price);",
			"do": "Make a [b]float[/b] price and print it with [b]%.2f[/b]."},
		{"topic": "char and %c", "check": "char",
			"say": "[b]char[/b] holds ONE letter in single quotes. Print it with [b]%c[/b].",
			"example": "char size = 'L';\nprintf(\"Size: %c\\n\", size);",
			"do": "Make a [b]char[/b] and print it with [b]%c[/b]."},
		{"topic": "Arithmetic", "check": "math",
			"say": "C does math with [b]+ - * /[/b] and [b]%[/b] (remainder). Use it right inside printf or store the result.",
			"example": "int total = 30 * 2 + 40;\nprintf(\"Total: %d\\n\", total);",
			"do": "Use [b]+ - * /[/b] or [b]%[/b] to calculate something and print it."},
		{"topic": "++ and +=", "check": "incdec",
			"say": "Keep score with shortcuts: [b]served++;[/b] adds 1 and [b]coins += 30;[/b] adds 30. Kitchen bonus: an int named [b]served[/b] is checked against the dishes your staff really served.",
			"example": "int served = 0;\nserved++;\nprintf(\"Served: %d\\n\", served);",
			"do": "Change a variable with [b]++[/b], [b]--[/b] or [b]+=[/b] and print it."},
		{"topic": "Fix the bug!", "check": "fixbug",
			"say": "Real coders spend lots of time fixing bugs. My helper wrote this receipt program, but it has [b]2 bugs[/b]. I put it in the editor: press [b]Run[/b], read the error in the Output, fix it, and run again.",
			"broken": "// Chef Miso's helper wrote this. It has 2 bugs!\nint main() {\n    int eggs = 2\n    float price = 30.50;\n    printf(\"Eggs: %d  Price: %d\\n\", eggs, price);\n    return 0;\n}\n",
			"example": "// Hints:\n// 1. Every statement ends with ;\n// 2. A float prints with %.2f, not %d",
			"do": "Fix the 2 bugs in {who}'s program so it prints the eggs AND the price."},
	],
	2: [
		{"topic": "Comparing values", "check": "compare",
			"say": "[b]== != < > <= >=[/b] compare two values and give 1 (true) or 0 (false). [b]==[/b] compares; one [b]=[/b] stores.",
			"example": "int eggs = 3;\nprintf(\"%d\\n\", eggs > 2);",
			"do": "Compare two values with [b]==[/b], [b]<[/b], [b]>[/b]... and run it."},
		{"topic": "if", "check": "if",
			"say": "[b]if[/b] runs its block only when the condition is true.",
			"example": "int order = take_order();\nif (order == EGGSILOG) {\n    printf(\"Eggsilog!\\n\");\n}",
			"do": "Write an [b]if[/b] statement and run it."},
		{"topic": "if / else", "check": "else",
			"say": "[b]else[/b] runs when the condition is false, so exactly one of the two blocks runs.",
			"example": "if (holding() == NOTHING) {\n    printf(\"Free hands\\n\");\n} else {\n    printf(\"Busy\\n\");\n}",
			"do": "Write an [b]if[/b] with an [b]else[/b] and run it."},
		{"topic": "How many plates?", "check": "quantity",
			"say": "Some customers order more than one plate! After [b]take_order()[/b], [b]order_quantity()[/b] tells you how many (1, 2 or 3). Store it, then let [b]if[/b] decide how many to cook.",
			"example": "int order = take_order();\nint n = order_quantity();\nprintf(\"%d x %s\\n\", n, order);\nif (n >= 2) {\n    printf(\"Big order!\\n\");\n}",
			"do": "Store [b]order_quantity()[/b] in a variable and use it in an [b]if[/b]."},
		{"topic": "else if", "check": "elseif",
			"say": "[b]else if[/b] checks another condition. The first true one wins.",
			"example": "int order = take_order();\nif (order == EGGSILOG) {\n    printf(\"E\\n\");\n} else if (order == HOTSILOG) {\n    printf(\"H\\n\");\n} else {\n    printf(\"?\\n\");\n}",
			"do": "Write an [b]if / else if / else[/b] chain and run it."},
		{"topic": "&& and ||", "check": "logic",
			"say": "Join conditions: [b]&&[/b] (and) needs both true, [b]||[/b] (or) needs one.",
			"example": "int order = take_order();\nif (order == EGGSILOG || order == HOTSILOG) {\n    printf(\"Silog!\\n\");\n}",
			"do": "Use [b]&&[/b] or [b]||[/b] in a condition and run it."},
		{"topic": "switch", "check": "switch",
			"say": "[b]switch[/b] matches one value against [b]case[/b] labels. End each case with [b]break;[/b] and add a [b]default:[/b].",
			"example": "int order = take_order();\nswitch (order) {\n    case EGGSILOG:\n        printf(\"E\\n\");\n        break;\n    default:\n        printf(\"?\\n\");\n}",
			"do": "Write a [b]switch[/b] with a [b]case[/b] and a [b]default[/b] and run it."},
	],
	3: [
		{"topic": "while", "check": "while",
			"say": "[b]while[/b] repeats its block as long as the condition is true. Change something inside so it ends!",
			"example": "int i = 0;\nwhile (i < 3) {\n    printf(\"Round %d\\n\", i);\n    i++;\n}",
			"do": "Write a [b]while[/b] loop that runs at least once."},
		{"topic": "do / while", "check": "do_while",
			"say": "[b]do / while[/b] runs the block first, then checks, so it always runs at least once.",
			"example": "int i = 0;\ndo {\n    i++;\n} while (i < 3);\nprintf(\"%d\\n\", i);",
			"do": "Write a [b]do / while[/b] loop and run it."},
		{"topic": "for", "check": "for",
			"say": "[b]for[/b] keeps start, condition and step together: perfect for counting.",
			"example": "for (int i = 0; i < 3; i++) {\n    printf(\"Plate %d\\n\", i);\n}",
			"do": "Write a [b]for[/b] loop and run it."},
		{"topic": "Nested loops", "check": "nested",
			"say": "A loop inside a loop: the inner loop runs fully for every round of the outer one.",
			"example": "for (int t = 0; t < 2; t++) {\n    for (int s = 0; s < 3; s++) {\n        printf(\"%d-%d\\n\", t, s);\n    }\n}",
			"do": "Put a loop inside another loop and run it."},
		{"topic": "break and continue", "check": "break_continue",
			"say": "[b]break[/b] leaves a loop early; [b]continue[/b] skips to the next round.",
			"example": "for (int i = 0; i < 10; i++) {\n    if (i == 3) {\n        break;\n    }\n    printf(\"%d\\n\", i);\n}",
			"do": "Use [b]break[/b] or [b]continue[/b] inside a loop and run it."},
	],
	4: [
		{"topic": "Arrays", "check": "array",
			"say": "An [b]array[/b] keeps many values in one variable, like a shelf with numbered slots. A recipe is a list, so put its ingredients in one! [b]items[0][/b] is the first slot (indexes start at [b]0[/b]).",
			"example": "int items[] = {RICE, EGG, HOTDOG};\ngo_to(FRIDGE);\npick_up(items[0]);",
			"do": "Make an [b]array[/b] of ingredients and [b]pick_up()[/b] one of them with [b][ ][/b]."},
		{"topic": "One loop, whole dish", "check": "array_cook", "customer": "HOTSILOG",
			"say": "Hotsilog written step by step takes 18 lines. With two arrays, one says WHAT to fetch and one says WHERE to cook it, and a [b]for[/b] loop does every ingredient the same way. I wrote the arrays; you write the loop's inside using [b]items[i][/b] and [b]cookers[i][/b].",
			"example": "go_to(FRIDGE);\npick_up(items[i]);\ngo_to(cookers[i]);\ncook();\ngo_to(ASSEMBLY);\nplate();",
			"starter": "int main() {\n    int items[]   = {RICE, EGG, HOTDOG};\n    int cookers[] = {RICE_COOKER, GRILL, GRILL};\n\n    for (int i = 0; i < 3; i++) {\n        // fetch items[i], cook it at cookers[i], plate it\n        \n    }\n\n    assemble(HOTSILOG);\n    serve();\n    return 0;\n}\n",
			"answer": "int main() {\n    int items[]   = {RICE, EGG, HOTDOG};\n    int cookers[] = {RICE_COOKER, GRILL, GRILL};\n\n    for (int i = 0; i < 3; i++) {\n        go_to(FRIDGE);\n        pick_up(items[i]);\n        go_to(cookers[i]);\n        cook();\n        go_to(ASSEMBLY);\n        plate();\n    }\n\n    assemble(HOTSILOG);\n    serve();\n    return 0;\n}\n",
			"do": "Fill the loop so it cooks and plates [b]items[i][/b], then serve the Hotsilog."},
		{"topic": "Let the array count itself", "check": "sizeof",
			"say": "The [b]3[/b] in [b]i < 3[/b] breaks if you add an ingredient. [b]sizeof(items) / sizeof(items[0])[/b] counts the slots for you, so the loop always fits the list.",
			"example": "int n = sizeof(items) / sizeof(items[0]);\nfor (int i = 0; i < n; i++) {\n    // same steps as before\n}",
			"answer": "int main() {\n    int items[]   = {RICE, EGG, HOTDOG};\n    int cookers[] = {RICE_COOKER, GRILL, GRILL};\n    int n = sizeof(items) / sizeof(items[0]);\n\n    for (int i = 0; i < n; i++) {\n        go_to(FRIDGE);\n        pick_up(items[i]);\n        go_to(cookers[i]);\n        cook();\n        go_to(ASSEMBLY);\n        plate();\n    }\n\n    assemble(HOTSILOG);\n    serve();\n    return 0;\n}\n",
			"do": "Count your array with [b]sizeof[/b] and use it in the loop."},
		{"topic": "Let the kitchen fill the arrays", "check": "recipe",
			"say": "Typing the lists for every dish is slow. [b]recipe(DISH, items)[/b] fills the ingredient array and returns how many, and [b]cook_station(ING)[/b] says where each one cooks ([b]NOTHING[/b] = served fresh). Now one loop makes [b]any[/b] dish!",
			"example": "int items[8];\nint n = recipe(HOTSILOG, items);\nfor (int i = 0; i < n; i++) {\n    go_to(FRIDGE);\n    pick_up(items[i]);\n    int where = cook_station(items[i]);\n    if (where != NOTHING) {\n        go_to(where);\n        cook();\n    }\n    go_to(ASSEMBLY);\n    plate();\n}",
			"answer": "int main() {\n    int items[8];\n    int n = recipe(HOTSILOG, items);\n    for (int i = 0; i < n; i++) {\n        go_to(FRIDGE);\n        pick_up(items[i]);\n        int where = cook_station(items[i]);\n        if (where != NOTHING) {\n            go_to(where);\n            cook();\n        }\n        go_to(ASSEMBLY);\n        plate();\n    }\n    assemble(HOTSILOG);\n    serve();\n    return 0;\n}\n",
			"do": "Use [b]recipe()[/b] and [b]cook_station()[/b] in a loop."},
		{"topic": "2D arrays", "check": "array2d",
			"say": "A [b]2D array[/b] has rows and columns: [b]grid[row][col][/b].",
			"example": "int menu[2][2] = {{EGGSILOG, HOTSILOG}, {TOCILOG, HAMBURGER}};\nprintf(\"%s\\n\", menu[1][0]);",
			"do": "Make a [b]2D array[/b] and read one cell."},
	],
	5: [
		{"topic": "Your own function", "check": "func",
			"say": "Write steps once in a [b]function[/b], then call it by name from main().",
			"example": "void greet() {\n    printf(\"Welcome!\\n\");\n}\n\nint main() {\n    greet();\n    return 0;\n}",
			"do": "Write a function and call it from [b]main()[/b]."},
		{"topic": "Parameters", "check": "params",
			"say": "[b]Parameters[/b] let a function work on different values: [b]void cook_one(int item)[/b].",
			"example": "void cook_one(int item) {\n    go_to(FRIDGE);\n    pick_up(item);\n}\n\nint main() {\n    cook_one(EGG);\n    return 0;\n}",
			"do": "Call your own function with an [b]argument[/b]."},
		{"topic": "Return values", "check": "return",
			"say": "A function can [b]return[/b] a value back to whoever called it.",
			"example": "int price_of(int dish) {\n    if (dish == EGGSILOG) {\n        return 30;\n    }\n    return 40;\n}\n\nint main() {\n    printf(\"%d\\n\", price_of(EGGSILOG));\n    return 0;\n}",
			"do": "Call a function that uses [b]return[/b] to give back a value."},
		{"topic": "Wash the dishes", "check": "wash_fn",
			"say": "Served plates come back dirty to the [b]SINK[/b], and [b]assemble()[/b] needs a clean one from the [b]DISH_RACK[/b]. Write a [b]function[/b] that washes them all with a loop: [b]while (dirty_plates() > 0) { wash(); }[/b]",
			"example": "void wash_all() {\n    go_to(SINK);\n    while (dirty_plates() > 0) {\n        wash();\n    }\n}\n\nint main() {\n    wash_all();\n    return 0;\n}",
			"do": "Write a function that washes the dirty plates with [b]wash()[/b] in a loop, and call it from [b]main()[/b]."},
		{"topic": "Your Library", "check": "library",
			"say": "Functions saved in your [b]Library (L)[/b] (with [b]Use[/b] ticked) can be called by every staff member.",
			"example": "int main() {\n    fetch_and_cook(EGG);   // lives in a Library slot\n    return 0;\n}",
			"do": "Call a function from your [b]Library[/b] in a staff program."},
	],
}


static func for_level(level: int) -> Array:
	return QUESTS.get(level, [])


static func _n(trace: Dictionary, key: String) -> int:
	return int(trace.get("stats", {}).get(key, 0))


## Does this run trace (staff.gd run_trace) complete the quest check?
static func met(check: String, trace: Dictionary) -> bool:
	var printfs: Array = trace.get("printfs", [])
	match check:
		"printf":
			# Friendly twist: the line must include the player's name.
			var all := ""
			for p in printfs:
				all += String(p.get("text", ""))
			return _greets_player(all)
		"fetch":
			return _n(trace, "fn:go_to") + _n(trace, "fn:move_to") >= 1 and _n(trace, "fn:pick_up") >= 1
		"cook":
			return _n(trace, "fn:cook") >= 1
		"serve":
			return int(trace.get("served", 0)) >= 1
		"kitchen":
			return _n(trace, "fn:go_to") + _n(trace, "fn:move_to") >= 1 and _n(trace, "fn:pick_up") >= 1 and _n(trace, "fn:cook") >= 1
		"int", "float", "char":
			for p in printfs:
				for it in p.items:
					if not it.var:
						continue
					if check == "int" and it.conv in ["d", "i"] and it.type == "int":
						return true
					if check == "float" and it.conv == "f" and it.type in ["float", "double"]:
						return true
					if check == "char" and it.conv == "c" and it.type == "char":
						return true
			return false
		"math":
			return _n(trace, "math") >= 1 and not printfs.is_empty()
		"incdec":
			return _n(trace, "incdec") + _n(trace, "compound") >= 1 and not printfs.is_empty()
		"quantity":
			return _n(trace, "fn:order_quantity") >= 1 and _n(trace, "if") >= 1
		"fixbug":
			# Fixed when ONE printf shows an int with %d and a float with %f.
			for p in printfs:
				var has_i := false
				var has_f := false
				for it in p.items:
					if it.var and it.conv in ["d", "i"] and it.type == "int":
						has_i = true
					if it.var and it.conv == "f" and it.type in ["float", "double"]:
						has_f = true
				if has_i and has_f:
					return true
			return false
		"compare":
			return _n(trace, "compare") >= 1
		"if":
			return _n(trace, "if") >= 1
		"else":
			return _n(trace, "if_else") >= 1
		"elseif":
			return _n(trace, "else_if") >= 1
		"logic":
			return _n(trace, "logic") >= 1
		"switch":
			return _n(trace, "switch") >= 1 and _n(trace, "switch_default") >= 1
		"while":
			return _n(trace, "while") >= 1
		"do_while":
			return _n(trace, "do_while") >= 1
		"for":
			return _n(trace, "for") >= 1
		"nested":
			return _n(trace, "nested") >= 1
		"break_continue":
			return _n(trace, "break") + _n(trace, "continue") >= 1
		"array":
			return _n(trace, "array") >= 1 and _n(trace, "index") >= 1
		"array_loop":
			return _n(trace, "array") >= 1 and _n(trace, "for") >= 2 and _n(trace, "index") >= 2
		"array_cook":
			return _n(trace, "array") >= 1 and _n(trace, "for") >= 2 and _n(trace, "index") >= 2 and _n(trace, "fn:cook") >= 2
		"sizeof":
			return _n(trace, "sizeof") >= 1
		"recipe":
			return _n(trace, "fn:recipe") >= 1 and _n(trace, "fn:cook_station") >= 1
		"array2d":
			return _n(trace, "array2d") >= 1 and _n(trace, "index") >= 1
		"func":
			return _n(trace, "user_call") >= 1
		"params":
			return _n(trace, "user_call_args") >= 1
		"return":
			return _n(trace, "user_return") >= 1
		"library":
			return _n(trace, "library_call") >= 1
		"wash_fn":
			return _n(trace, "user_call") >= 1 and _n(trace, "fn:wash") >= 1 and _n(trace, "loop") >= 1
	return false



## A greeting counts if it has any part of the Manager's name ("CG" in
## "CG Patz") or introduces someone ("I'm Sam", "my name is Sam"), since
## beginners often use a nickname.
static func _greets_player(text: String) -> bool:
	var t := text.to_lower()
	for part in _player_name().to_lower().replace(",", " ").split(" ", false):
		if part.length() >= 2 and t.contains(part):
			return true
	var r := RegEx.new()
	r.compile("(i'm|i am|my name is|name's)\\s+[a-z]{2,}")
	return r.search(t) != null and not t.contains("i'm jane! off to the fridge")


static func _player_name() -> String:
	var gs = Engine.get_main_loop().root.get_node_or_null("GameState") if Engine.get_main_loop() else null
	var n: String = gs.manager_name if gs else "Manager"
	return n if n.strip_edges() != "" else "Manager"


## Beginner-friendly feedback after a Run that didn't finish the quest yet:
## what is still missing, in plain words.
static func why_not(check: String, trace: Dictionary) -> String:
	var printfs: Array = trace.get("printfs", [])
	match check:
		"printf":
			if printfs.is_empty():
				return "I didn't see any printf run. Write it inside main() { } and end the line with ;"
			return "Nice printf! Now put your name in the text, like printf(\"Hi, %s!\\n\");" % _player_name()
		"fetch":
			if _n(trace, "fn:go_to") + _n(trace, "fn:move_to") == 0:
				return "Almost! Start with go_to(FRIDGE); so your staff walks to the fridge."
			return "Almost! At the fridge, add pick_up(RICE); to grab the rice."
		"cook":
			return "Almost! After go_to(RICE_COOKER); add cook(); (with the empty brackets and the ;)."
		"serve":
			if _n(trace, "fn:assemble") == 0:
				return "Almost! Plate the rice AND the egg at the ASSEMBLY, then assemble(EGGSILOG); and serve();"
			return "Almost! After assemble(EGGSILOG); add serve(); so the dish goes out."
		"kitchen":
			var miss: Array = []
			if _n(trace, "fn:go_to") + _n(trace, "fn:move_to") == 0:
				miss.append("go_to(FRIDGE);")
			if _n(trace, "fn:pick_up") == 0:
				miss.append("pick_up(RICE);")
			if _n(trace, "fn:cook") == 0:
				miss.append("go_to(RICE_COOKER); cook();")
			return "Almost! Still missing: " + "  ".join(miss)
		"int", "float", "char":
			var spec: String = {"int": "%d", "float": "%.2f", "char": "%c"}[check]
			if printfs.is_empty():
				return "Make the variable, then print it with printf and %s." % spec
			return "Put the VARIABLE after the quotes, like printf(\"%s\\n\", myVariable); (a %s variable with %s)." % [spec, check, spec]
		"math":
			return "Calculate with + - * / or %% (like 30 * 2), and printf the result."
		"incdec":
			return "Change a variable with ++, -- or += (like served++;), then printf it."
		"quantity":
			if _n(trace, "fn:order_quantity") == 0:
				return "Call order_quantity() after take_order(), like int n = order_quantity();"
			return "Now use it in an if, like if (n >= 2) { printf(\"Big order!\\n\"); }"
		"fixbug":
			return "Close! The line should print eggs with %d and price with %.2f, like printf(\"Eggs: %d  Price: %.2f\\n\", eggs, price);"
		"compare":
			return "Compare two values with == != < > <= or >= (like eggs > 2)."
		"if":
			return "Write if (condition) { ... } and press Run."
		"else":
			return "Add an else { ... } right after your if block."
		"elseif":
			return "Between if and else, add: else if (another condition) { ... }"
		"logic":
			return "Join two conditions with && (and) or || (or) inside an if."
		"switch":
			if _n(trace, "switch") > 0:
				return "Good switch! Add a default: label too."
			return "Write switch (value) { case ...: ... break; default: ... }"
		"while":
			return "Write while (condition) { ... } and make sure the condition is true at the start."
		"do_while":
			return "Write do { ... } while (condition);  (note the ; at the end)"
		"for":
			return "Write for (int i = 0; i < 3; i++) { ... }"
		"nested":
			return "Put a second loop INSIDE the { } of your first loop."
		"break_continue":
			return "Inside a loop, use break; to stop it (or continue; to skip a round)."
		"array":
			return "Make an array like int items[] = {RICE, EGG}; then use one slot: pick_up(items[0]);"
		"array_cook":
			if _n(trace, "for") < 2:
				return "Put the steps INSIDE the loop's { } so they run for every ingredient."
			if _n(trace, "index") < 2:
				return "Inside the loop, use items[i] and cookers[i] (with the [i]) so each round takes the next ingredient."
			return "Almost! Each round needs go_to(cookers[i]); cook(); before go_to(ASSEMBLY); plate();"
		"array_loop":
			return "Use a for loop and read list[i] inside it."
		"sizeof":
			return "Use sizeof(list) / sizeof(list[0]) to count the items."
		"recipe":
			if _n(trace, "fn:recipe") == 0:
				return "Call recipe(DISH, items) with an int array, like int items[8];"
			return "Now ask where each one cooks: int where = cook_station(items[i]);"
		"array2d":
			return "Make a 2D array like int g[2][2] and read g[1][0]."
		"func":
			return "Write a function above main() and CALL it inside main(), like greet();"
		"params":
			return "Give your function a parameter (int item) and call it with a value: cook_one(EGG);"
		"return":
			return "Make a function that ends with return value; and call it."
		"library":
			return "Tick Use on a Library slot (L) and call its function in main()."
		"wash_fn":
			if _n(trace, "fn:wash") == 0:
				return "Inside your function: go_to(SINK); then wash(); (with no dirty plates, serve a dish first)."
			if _n(trace, "loop") == 0:
				return "Wash in a loop: while (dirty_plates() > 0) { wash(); }"
			return "Put the washing in your OWN function (void wash_all() { ... }) and call it from main()."
	return "Not quite yet: check the example in your Quest Log."
