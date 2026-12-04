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
	# Level 1 (Dec 2): every quest is Watch -> Try -> Check.
	#   demo  = Watch: Jane runs a working program first, line by line.
	#   mode  = how much help the Try part gives, fading over the level:
	#           "change" one thing in working code -> "fill" a blank (____) ->
	#           "order" mixed-up lines -> "write" a line yourself -> "fix" bugs.
	#   editable = [first, last] code lines the player may change (0-based).
	#   hints = Chef Miso's hint ladder: what to think about -> which command ->
	#           the line itself ({name} = the player's name).
	#   quiz  = Check: one quick question after the quest.
	1: [
		{"topic": "Make Jane talk", "check": "printf", "mode": "change", "editable": [1, 1],
			"demo": {"say": "[b]Watch first.[/b] {who} runs a one-line program: [b]printf[/b] makes her say the words in quotes.",
				"code": "int main() {\n    printf(\"Good morning!\\n\");\n    return 0;\n}\n"},
			"say": "Your turn! Change the words in the quotes so {who} greets [b]you[/b].",
			"starter": "int main() {\n    printf(\"Good morning!\\n\");\n    return 0;\n}\n",
			"hints": ["Only the words inside the quotes change. Keep the quotes, the [b]\\n[/b] and the [b];[/b].",
				"Put your name in the text, like [b]Hi, I'm {name}![/b]",
				"printf(\"Hi, I'm {name}!\\n\");"],
			"example": "printf(\"Hi, I'm Chris!\\n\");",
			"answer": "int main() {\n    printf(\"Hi, I'm Manager!\\n\");\n    return 0;\n}\n",
			"quiz": {"q": "What does [b]\\n[/b] at the end of the text do?", "options": ["Starts a new line", "Prints the letter n", "Ends the program"], "answer": 0,
				"why": "[b]\\n[/b] means \"new line\": the next text starts on the line below."},
			"do": "Change the text so {who} greets you by name."},
		{"topic": "Fetch an ingredient", "check": "fetch_rice", "mode": "change", "editable": [1, 2],
			"demo": {"say": "[b]Watch:[/b] [b]go_to(FRIDGE);[/b] walks {who} to the fridge, then [b]pick_up(EGG);[/b] takes an egg. Follow the yellow line.",
				"code": "int main() {\n    go_to(FRIDGE);\n    pick_up(EGG);\n    return 0;\n}\n"},
			"say": "Same program, one change: make {who} fetch [b]rice[/b] instead of an egg.",
			"starter": "int main() {\n    go_to(FRIDGE);\n    pick_up(EGG);\n    return 0;\n}\n",
			"hints": ["What she takes is inside the brackets of [b]pick_up( )[/b].",
				"Ingredient names are ALL CAPS: [b]RICE[/b].",
				"go_to(FRIDGE);\npick_up(RICE);"],
			"example": "go_to(FRIDGE);\npick_up(RICE);",
			"answer": "int main() {\n    go_to(FRIDGE);\n    pick_up(RICE);\n    return 0;\n}\n",
			"quiz": {"q": "Why does [b]go_to(FRIDGE);[/b] come before [b]pick_up(RICE);[/b]?", "options": ["She must be at the fridge to take food from it", "C reads the lines from the bottom up", "The order doesn't matter"], "answer": 0,
				"why": "Lines run [b]top to bottom[/b], one at a time, like the steps of a recipe."},
			"do": "Change [b]EGG[/b] to [b]RICE[/b]."},
		{"topic": "Cook it", "check": "cook", "mode": "fill",
			"demo": {"say": "[b]Watch:[/b] {who} takes an egg to the [b]GRILL[/b], and [b]cook();[/b] cooks whatever she is holding.",
				"code": "int main() {\n    go_to(FRIDGE);\n    pick_up(EGG);\n    go_to(GRILL);\n    cook();\n    return 0;\n}\n"},
			"say": "Rice cooks in the [b]RICE_COOKER[/b]. I wrote everything except one line: fill in the blank.",
			"starter": "int main() {\n    go_to(FRIDGE);\n    pick_up(RICE);\n    go_to(RICE_COOKER);\n    ____\n    return 0;\n}\n",
			"hints": ["One command cooks whatever {who} is holding, at the station she is standing at.",
				"It's [b]cook()[/b]: nothing inside the brackets, and a [b];[/b] at the end.",
				"cook();"],
			"example": "go_to(RICE_COOKER);\ncook();",
			"answer": "int main() {\n    go_to(FRIDGE);\n    pick_up(RICE);\n    go_to(RICE_COOKER);\n    cook();\n    return 0;\n}\n",
			"quiz": {"q": "What does [b]cook();[/b] cook?", "options": ["Whatever she is holding", "Everything in the fridge", "A random dish"], "answer": 0,
				"why": "[b]cook()[/b] works on what's in her hands, at the station she is standing at."},
			"do": "Replace [b]____[/b] with the line that cooks the rice."},
		{"topic": "Plate and serve", "check": "serve", "customer": "EGGSILOG", "mode": "order", "editable": [10, 15],
			"demo": {"say": "[b]Watch:[/b] cooked food goes on the plate at the [b]ASSEMBLY[/b] with [b]plate();[/b]",
				"code": "int main() {\n    go_to(FRIDGE);\n    pick_up(EGG);\n    go_to(GRILL);\n    cook();\n    go_to(ASSEMBLY);\n    plate();\n    return 0;\n}\n"},
			"say": "A customer wants [b]Eggsilog[/b] (rice + egg)! The rice part is done, but the 6 egg lines got mixed up. Put them in order.",
			"starter": "int main() {\n    // Rice (done for you)\n    go_to(FRIDGE);\n    pick_up(RICE);\n    go_to(RICE_COOKER);\n    cook();\n    go_to(ASSEMBLY);\n    plate();\n\n    // Egg: these 6 lines are mixed up!\n    cook();\n    go_to(ASSEMBLY);\n    pick_up(EGG);\n    plate();\n    go_to(GRILL);\n    go_to(FRIDGE);\n\n    assemble(EGGSILOG);\n    serve();\n    return 0;\n}\n",
			"hints": ["The egg needs the same 3 steps as the rice: [b]fetch[/b], [b]cook[/b], [b]plate[/b].",
				"Start with [b]go_to(FRIDGE);[/b] and [b]pick_up(EGG);[/b]. Eggs cook on the [b]GRILL[/b].",
				"go_to(FRIDGE);\npick_up(EGG);\ngo_to(GRILL);\ncook();\ngo_to(ASSEMBLY);\nplate();"],
			"example": "go_to(FRIDGE);\npick_up(EGG);\ngo_to(GRILL);\ncook();\ngo_to(ASSEMBLY);\nplate();",
			"answer": "int main() {\n    go_to(FRIDGE);\n    pick_up(RICE);\n    go_to(RICE_COOKER);\n    cook();\n    go_to(ASSEMBLY);\n    plate();\n    go_to(FRIDGE);\n    pick_up(EGG);\n    go_to(GRILL);\n    cook();\n    go_to(ASSEMBLY);\n    plate();\n    assemble(EGGSILOG);\n    serve();\n    return 0;\n}\n",
			"quiz": {"q": "What has to happen right before [b]serve();[/b]?", "options": ["assemble(EGGSILOG); turns the plate into a dish", "go_to(FRIDGE);", "Nothing"], "answer": 0,
				"why": "[b]assemble()[/b] makes the dish from what's on the plate; [b]serve()[/b] carries it out."},
			"do": "Put the 6 egg lines in order: click a line, then [b]▲[/b] / [b]▼[/b] (or [b]Alt + ↑ / ↓[/b])."},
		{"topic": "int variables", "check": "int", "mode": "fill",
			"demo": {"say": "[b]Watch:[/b] a [b]variable[/b] is a labelled box. [b]eggs[/b] holds 5, and [b]%d[/b] in the text is replaced by its value.",
				"code": "int main() {\n    int eggs = 5;\n    printf(\"Eggs left: %d\\n\", eggs);\n    return 0;\n}\n"},
			"say": "Now the rice: fill in the blank so {who} says how much rice is left.",
			"starter": "int main() {\n    int rice = 3;\n    printf(\"Rice left: %d\\n\", ____);\n    return 0;\n}\n",
			"hints": ["[b]%d[/b] is a hole in the text. The value after the comma fills it.",
				"The variable is called [b]rice[/b].",
				"printf(\"Rice left: %d\\n\", rice);"],
			"example": "int rice = 3;\nprintf(\"Rice left: %d\\n\", rice);",
			"answer": "int main() {\n    int rice = 3;\n    printf(\"Rice left: %d\\n\", rice);\n    return 0;\n}\n",
			"quiz": {"q": "[b]int rice = 3;[/b]  What does [b]printf(\"%d\", rice);[/b] print?", "options": ["3", "rice", "%d"], "answer": 0,
				"why": "[b]%d[/b] is replaced by the VALUE in the box, not its name."},
			"do": "Replace [b]____[/b] with the variable's name."},
		{"topic": "float prices", "check": "float_changed", "mode": "change", "editable": [1, 1],
			"say": "[b]float[/b] holds numbers with decimals, like prices, and [b]%.2f[/b] prints them with 2 decimals. Raise the Eggsilog price!",
			"starter": "int main() {\n    float price = 30.50;\n    printf(\"Eggsilog costs %.2f\\n\", price);\n    return 0;\n}\n",
			"hints": ["Only the number after the [b]=[/b] changes.",
				"Keep the dot: [b]35.75[/b], not 35,75.",
				"float price = 35.75;"],
			"example": "float price = 35.75;\nprintf(\"Eggsilog costs %.2f\\n\", price);",
			"answer": "int main() {\n    float price = 35.75;\n    printf(\"Eggsilog costs %.2f\\n\", price);\n    return 0;\n}\n",
			"quiz": {"q": "What does [b]%.2f[/b] print for 35.5?", "options": ["35.50", "35", "35.5000"], "answer": 0,
				"why": "[b].2[/b] means \"2 digits after the dot\"."},
			"do": "Change the price to [b]35.75[/b]."},
		{"topic": "char letters", "check": "char", "mode": "write",
			"say": "[b]char[/b] holds ONE letter in single quotes, like [b]'L'[/b] for a large order. Print it with [b]%c[/b]. This time you write the lines.",
			"starter": "int main() {\n    // Make a char called size that holds 'L',\n    // then printf it with %c\n    \n    return 0;\n}\n",
			"hints": ["A char is one letter in [b]single[/b] quotes: [b]'L'[/b].",
				"Two lines: [b]char size = 'L';[/b] then a printf with [b]%c[/b] and [b]size[/b] after the comma.",
				"char size = 'L';\nprintf(\"Size: %c\\n\", size);"],
			"example": "char size = 'L';\nprintf(\"Size: %c\\n\", size);",
			"answer": "int main() {\n    char size = 'L';\n    printf(\"Size: %c\\n\", size);\n    return 0;\n}\n",
			"quiz": {"q": "Which one is a correct char?", "options": ["'L'", "\"Large\"", "L"], "answer": 0,
				"why": "A char is exactly ONE letter in single quotes."},
			"do": "Make [b]char size = 'L';[/b] and print it with [b]%c[/b]."},
		{"topic": "Math", "check": "math", "mode": "fill",
			"say": "C does math with [b]+ - * /[/b]. Two plates of Eggsilog at 30 coins each: let C work out the total.",
			"starter": "int main() {\n    int price = 30;\n    int plates = 2;\n    int total = price * ____;\n    printf(\"Total: %d coins\\n\", total);\n    return 0;\n}\n",
			"hints": ["[b]*[/b] means \"times\". What do you multiply the price by?",
				"The number of plates is stored in [b]plates[/b].",
				"int total = price * plates;"],
			"example": "int total = 30 * 2;\nprintf(\"Total: %d coins\\n\", total);",
			"answer": "int main() {\n    int price = 30;\n    int plates = 2;\n    int total = price * plates;\n    printf(\"Total: %d coins\\n\", total);\n    return 0;\n}\n",
			"quiz": {"q": "What is [b]7 % 3[/b]?", "options": ["1", "2", "21"], "answer": 0,
				"why": "[b]%[/b] gives the remainder: 7 = 3 + 3 + [b]1[/b]."},
			"do": "Replace [b]____[/b] so the total is price times plates."},
		{"topic": "Counting with ++", "check": "incdec", "mode": "write",
			"say": "Keep score: [b]served++;[/b] adds 1 to [b]served[/b]. Write that one line yourself.",
			"starter": "int main() {\n    int served = 0;\n    // Jane served a customer: add 1 to served\n    \n    printf(\"Served: %d\\n\", served);\n    return 0;\n}\n",
			"hints": ["[b]++[/b] after a variable adds 1 to it.",
				"Write [b]served++;[/b] on the empty line.",
				"served++;"],
			"example": "int served = 0;\nserved++;\nprintf(\"Served: %d\\n\", served);",
			"answer": "int main() {\n    int served = 0;\n    served++;\n    printf(\"Served: %d\\n\", served);\n    return 0;\n}\n",
			"quiz": {"q": "[b]served[/b] is 4. After [b]served++;[/b] it is...", "options": ["5", "4", "6"], "answer": 0,
				"why": "[b]++[/b] adds exactly 1."},
			"do": "Add 1 to [b]served[/b] with [b]++[/b]."},
		{"topic": "Fix the bug!", "check": "fixbug", "mode": "fix",
			"say": "Real coders fix bugs all the time. My helper's receipt program has [b]2 bugs[/b]. Press [b]Run[/b], read the red error, fix it, run again.",
			"broken": "// Chef Miso's helper wrote this. It has 2 bugs!\nint main() {\n    int eggs = 2\n    float price = 30.50;\n    printf(\"Eggs: %d  Price: %d\\n\", eggs, price);\n    return 0;\n}\n",
			"hints": ["Press Run first: the red error in the Output names the line.",
				"Line 3 needs a [b];[/b] at the end. A float prints with [b]%.2f[/b], not %d.",
				"int eggs = 2;\nprintf(\"Eggs: %d  Price: %.2f\\n\", eggs, price);"],
			"example": "// Hints:\n// 1. Every statement ends with ;\n// 2. A float prints with %.2f, not %d",
			"do": "Fix the 2 bugs so {who} prints the eggs AND the price."},
	],
	# Levels 2-3 (Dec 3): Watch -> Try -> Check like Level 1 (see the notes there).
	2: [
		{"topic": "Comparing values", "check": "compare_true", "mode": "change", "editable": [1, 1],
			"demo": {"say": "[b]Watch:[/b] [b]eggs > 2[/b] asks a question. C answers [b]1[/b] for yes (true) and [b]0[/b] for no (false).",
				"code": "int main() {\n    int eggs = 3;\n    printf(\"More than 2 eggs? %d\\n\", eggs > 2);\n    return 0;\n}\n"},
			"say": "Here {who} has only 1 egg, so the answer is 0. Change the number of eggs so the answer becomes [b]1[/b].",
			"starter": "int main() {\n    int eggs = 1;\n    printf(\"More than 2 eggs? %d\\n\", eggs > 2);\n    return 0;\n}\n",
			"hints": ["The question is [b]eggs > 2[/b]: is eggs bigger than 2?",
				"Change the 1 in [b]int eggs = 1;[/b] to a number bigger than 2.",
				"int eggs = 5;"],
			"example": "int eggs = 3;\nprintf(\"%d\\n\", eggs > 2);",
			"answer": "int main() {\n    int eggs = 5;\n    printf(\"More than 2 eggs? %d\\n\", eggs > 2);\n    return 0;\n}\n",
			"quiz": {"q": "Which one [b]compares[/b] eggs with 3?", "options": ["eggs == 3", "eggs = 3", "eggs := 3"], "answer": 0,
				"why": "Two equals signs [b]==[/b] compare. One [b]=[/b] stores a value."},
			"do": "Make the answer 1 (true)."},
		{"topic": "if", "check": "if_ran", "mode": "fill",
			"demo": {"say": "[b]Watch:[/b] [b]if[/b] runs its block only when the condition is true. eggs is 0, so {who} says it.",
				"code": "int main() {\n    int eggs = 0;\n    if (eggs == 0) {\n        printf(\"No eggs!\\n\");\n    }\n    return 0;\n}\n"},
			"say": "The rice is gone. Fill in the condition so {who} warns you when [b]rice is 0[/b].",
			"starter": "int main() {\n    int rice = 0;\n    if (____) {\n        printf(\"Out of rice! Buy more.\\n\");\n    }\n    return 0;\n}\n",
			"hints": ["The condition is a question with a yes / no answer.",
				"Ask \"is rice equal to 0?\" with two equals signs.",
				"if (rice == 0) {"],
			"example": "int rice = 0;\nif (rice == 0) {\n    printf(\"Out of rice! Buy more.\\n\");\n}",
			"answer": "int main() {\n    int rice = 0;\n    if (rice == 0) {\n        printf(\"Out of rice! Buy more.\\n\");\n    }\n    return 0;\n}\n",
			"quiz": {"q": "rice is 5. Does [b]if (rice == 0) { ... }[/b] run its block?", "options": ["No: 5 == 0 is false", "Yes, always", "Only once"], "answer": 0,
				"why": "The block runs only when the condition is true."},
			"do": "Replace [b]____[/b] with the condition [b]rice is 0[/b]."},
		{"topic": "if / else", "check": "else", "mode": "fill",
			"say": "[b]else[/b] is the \"otherwise\" block: exactly one of the two runs. Fill in the missing word.",
			"starter": "int main() {\n    int eggs = 0;\n    if (eggs > 0) {\n        printf(\"Cook the eggs\\n\");\n    } ____ {\n        printf(\"Buy more eggs\\n\");\n    }\n    return 0;\n}\n",
			"hints": ["One word means \"otherwise\" in C.",
				"It's [b]else[/b].",
				"} else {"],
			"example": "if (eggs > 0) {\n    printf(\"Cook the eggs\\n\");\n} else {\n    printf(\"Buy more eggs\\n\");\n}",
			"answer": "int main() {\n    int eggs = 0;\n    if (eggs > 0) {\n        printf(\"Cook the eggs\\n\");\n    } else {\n        printf(\"Buy more eggs\\n\");\n    }\n    return 0;\n}\n",
			"quiz": {"q": "eggs is 0. Which line prints?", "options": ["Buy more eggs", "Cook the eggs", "Both lines"], "answer": 0,
				"why": "0 > 0 is false, so the [b]else[/b] block runs instead."},
			"do": "Replace [b]____[/b] with the missing word."},
		{"topic": "How many plates?", "check": "quantity", "mode": "write",
			"say": "Some customers order 2 or 3 plates! [b]order_quantity()[/b] tells you how many. Write the [b]if[/b] yourself this time.",
			"starter": "int main() {\n    int order = take_order();\n    int n = order_quantity();\n    // if n is 2 or more, printf \"Big order!\"\n    \n    return 0;\n}\n",
			"hints": ["\"2 or more\" is [b]n >= 2[/b].",
				"if (n >= 2) { ... } with a printf inside the braces.",
				"if (n >= 2) {\n    printf(\"Big order!\\n\");\n}"],
			"example": "int order = take_order();\nint n = order_quantity();\nif (n >= 2) {\n    printf(\"Big order!\\n\");\n}",
			"answer": "int main() {\n    int order = take_order();\n    int n = order_quantity();\n    if (n >= 2) {\n        printf(\"Big order!\\n\");\n    }\n    return 0;\n}\n",
			"quiz": {"q": "n is 3. Is [b]n >= 2[/b] true?", "options": ["Yes", "No", "Only when n is 2"], "answer": 0,
				"why": "[b]>=[/b] means \"greater than or equal\": 3 is greater than 2."},
			"do": "Write an [b]if[/b] that prints [b]Big order![/b] when n is 2 or more."},
		{"topic": "else if", "check": "elseif", "mode": "fill",
			"say": "More than two choices? [b]else if[/b] checks another condition. The first true one wins. Fill in the blank.",
			"starter": "int main() {\n    int order = HOTSILOG;\n    if (order == EGGSILOG) {\n        printf(\"Fry an egg\\n\");\n    } ____ (order == HOTSILOG) {\n        printf(\"Grill a hotdog\\n\");\n    } else {\n        printf(\"Ask the chef\\n\");\n    }\n    return 0;\n}\n",
			"hints": ["It's two words: \"otherwise, if...\".",
				"Write [b]else if[/b] before the condition.",
				"} else if (order == HOTSILOG) {"],
			"example": "int order = HOTSILOG;\nif (order == EGGSILOG) {\n    printf(\"Fry an egg\\n\");\n} else if (order == HOTSILOG) {\n    printf(\"Grill a hotdog\\n\");\n} else {\n    printf(\"Ask the chef\\n\");\n}",
			"answer": "int main() {\n    int order = HOTSILOG;\n    if (order == EGGSILOG) {\n        printf(\"Fry an egg\\n\");\n    } else if (order == HOTSILOG) {\n        printf(\"Grill a hotdog\\n\");\n    } else {\n        printf(\"Ask the chef\\n\");\n    }\n    return 0;\n}\n",
			"quiz": {"q": "order is TOCILOG. Which line prints?", "options": ["Ask the chef", "Fry an egg", "Grill a hotdog"], "answer": 0,
				"why": "Neither condition is true, so the last [b]else[/b] runs."},
			"do": "Replace [b]____[/b] so the second check runs when the first one is false."},
		{"topic": "&& and ||", "check": "logic_or", "mode": "change", "editable": [3, 3],
			"say": "[b]&&[/b] means AND (both must be true), [b]||[/b] means OR (one is enough). There's no egg, so nothing prints. Change it so {who} cooks if there's rice [b]or[/b] eggs.",
			"starter": "int main() {\n    int rice = 2;\n    int eggs = 0;\n    if (rice > 0 && eggs > 0) {\n        printf(\"Something to cook!\\n\");\n    }\n    return 0;\n}\n",
			"hints": ["Right now BOTH must be above 0. You want \"one is enough\".",
				"Swap [b]&&[/b] for [b]||[/b] (two vertical bars, above Enter).",
				"if (rice > 0 || eggs > 0) {"],
			"example": "int rice = 2;\nint eggs = 0;\nif (rice > 0 || eggs > 0) {\n    printf(\"Something to cook!\\n\");\n}",
			"answer": "int main() {\n    int rice = 2;\n    int eggs = 0;\n    if (rice > 0 || eggs > 0) {\n        printf(\"Something to cook!\\n\");\n    }\n    return 0;\n}\n",
			"quiz": {"q": "[b]rice > 0 && eggs > 0[/b] is true when...", "options": ["both are above 0", "one of them is above 0", "never"], "answer": 0,
				"why": "[b]&&[/b] needs BOTH sides true; [b]||[/b] needs just one."},
			"do": "Change [b]&&[/b] to [b]||[/b]."},
		{"topic": "switch", "check": "switch", "mode": "write",
			"say": "[b]switch[/b] matches one value against [b]case[/b] labels, and [b]default:[/b] catches everything else. This switch has no default yet: add one.",
			"starter": "int main() {\n    int order = TOCILOG;\n    switch (order) {\n        case EGGSILOG:\n            printf(\"Fry an egg\\n\");\n            break;\n        \n    }\n    return 0;\n}\n",
			"hints": ["[b]default:[/b] runs when no case matches, like a final else.",
				"On the empty line: [b]default:[/b], then a printf, then [b]break;[/b]",
				"default:\n    printf(\"Ask the chef\\n\");\n    break;"],
			"example": "int order = TOCILOG;\nswitch (order) {\n    case EGGSILOG:\n        printf(\"Fry an egg\\n\");\n        break;\n    default:\n        printf(\"Ask the chef\\n\");\n        break;\n}",
			"answer": "int main() {\n    int order = TOCILOG;\n    switch (order) {\n        case EGGSILOG:\n            printf(\"Fry an egg\\n\");\n            break;\n        default:\n            printf(\"Ask the chef\\n\");\n            break;\n    }\n    return 0;\n}\n",
			"quiz": {"q": "What does [b]break;[/b] do in a switch?", "options": ["Stops, so the next case doesn't run too", "Restarts the program", "Throws the dish away"], "answer": 0,
				"why": "Without [b]break;[/b] C keeps going into the next case."},
			"do": "Add a [b]default:[/b] that prints something and ends with [b]break;[/b]."},
	],
	3: [
		{"topic": "while", "check": "while5", "mode": "change", "editable": [2, 2],
			"demo": {"say": "[b]Watch:[/b] [b]while[/b] repeats its block as long as the condition is true. [b]i++[/b] counts up, so it stops after 3 rounds.",
				"code": "int main() {\n    int i = 0;\n    while (i < 3) {\n        printf(\"Round %d\\n\", i);\n        i++;\n    }\n    return 0;\n}\n"},
			"say": "Busy shift! Change the loop so {who} does [b]5 rounds[/b] (Round 0 to Round 4).",
			"starter": "int main() {\n    int i = 0;\n    while (i < 3) {\n        printf(\"Round %d\\n\", i);\n        i++;\n    }\n    return 0;\n}\n",
			"hints": ["The loop keeps going while [b]i < 3[/b]. Which number decides when it stops?",
				"Change 3 to 5.",
				"while (i < 5) {"],
			"example": "int i = 0;\nwhile (i < 5) {\n    printf(\"Round %d\\n\", i);\n    i++;\n}",
			"answer": "int main() {\n    int i = 0;\n    while (i < 5) {\n        printf(\"Round %d\\n\", i);\n        i++;\n    }\n    return 0;\n}\n",
			"quiz": {"q": "What happens if you forget [b]i++;[/b]?", "options": ["The loop never ends", "It runs once", "It runs 3 times anyway"], "answer": 0,
				"why": "i stays 0, so [b]i < 5[/b] is always true. (The game stops loops that never end.)"},
			"do": "Make the loop run 5 rounds."},
		{"topic": "do / while", "check": "do_while", "mode": "fill",
			"say": "[b]do / while[/b] runs the block FIRST, then checks, so it always runs at least once. Fill in the blank.",
			"starter": "int main() {\n    int cups = 0;\n    do {\n        cups++;\n        printf(\"Coffee cup %d\\n\", cups);\n    } ____ (cups < 3);\n    return 0;\n}\n",
			"hints": ["The check comes after the block, with the same word as a normal loop.",
				"It's [b]while[/b], and the line ends with [b];[/b]",
				"} while (cups < 3);"],
			"example": "int cups = 0;\ndo {\n    cups++;\n} while (cups < 3);\nprintf(\"%d\\n\", cups);",
			"answer": "int main() {\n    int cups = 0;\n    do {\n        cups++;\n        printf(\"Coffee cup %d\\n\", cups);\n    } while (cups < 3);\n    return 0;\n}\n",
			"quiz": {"q": "A [b]do / while[/b] loop always runs at least...", "options": ["once", "zero times", "twice"], "answer": 0,
				"why": "The block runs before the condition is checked."},
			"do": "Replace [b]____[/b] to finish the do / while."},
		{"topic": "for", "check": "for", "mode": "fill",
			"demo": {"say": "[b]Watch:[/b] [b]for[/b] keeps the start ([b]int i = 0[/b]), the condition ([b]i < 3[/b]) and the step ([b]i++[/b]) on one line.",
				"code": "int main() {\n    for (int i = 0; i < 3; i++) {\n        printf(\"Plate %d\\n\", i);\n    }\n    return 0;\n}\n"},
			"say": "Your turn: fill in the condition so {who} sets [b]4 tables[/b] (0 to 3).",
			"starter": "int main() {\n    for (int t = 0; ____; t++) {\n        printf(\"Set table %d\\n\", t);\n    }\n    return 0;\n}\n",
			"hints": ["The middle part says how long to keep going.",
				"Keep going while t is less than 4.",
				"for (int t = 0; t < 4; t++) {"],
			"example": "for (int t = 0; t < 4; t++) {\n    printf(\"Set table %d\\n\", t);\n}",
			"answer": "int main() {\n    for (int t = 0; t < 4; t++) {\n        printf(\"Set table %d\\n\", t);\n    }\n    return 0;\n}\n",
			"quiz": {"q": "How many times does [b]for (int i = 0; i < 3; i++)[/b] run?", "options": ["3", "2", "4"], "answer": 0,
				"why": "i is 0, 1, 2: three rounds. At 3, [b]i < 3[/b] is false."},
			"do": "Replace [b]____[/b] with the condition."},
		{"topic": "Nested loops", "check": "nested", "mode": "write",
			"say": "A loop inside a loop: the inner one runs fully for every round of the outer one. Write the inner loop for the seats.",
			"starter": "int main() {\n    for (int t = 1; t <= 2; t++) {\n        // a for loop for seats s = 1 to 3 that prints \"Table t seat s\"\n        \n    }\n    return 0;\n}\n",
			"hints": ["The inner loop looks like the outer one, with [b]s[/b] instead of t.",
				"for (int s = 1; s <= 3; s++) { ... } with a printf of t and s inside.",
				"for (int s = 1; s <= 3; s++) {\n    printf(\"Table %d seat %d\\n\", t, s);\n}"],
			"example": "for (int t = 1; t <= 2; t++) {\n    for (int s = 1; s <= 3; s++) {\n        printf(\"Table %d seat %d\\n\", t, s);\n    }\n}",
			"answer": "int main() {\n    for (int t = 1; t <= 2; t++) {\n        for (int s = 1; s <= 3; s++) {\n            printf(\"Table %d seat %d\\n\", t, s);\n        }\n    }\n    return 0;\n}\n",
			"quiz": {"q": "The outer loop runs 2 times, the inner 3 times. How many lines print?", "options": ["6", "5", "3"], "answer": 0,
				"why": "3 seats for each of the 2 tables: 2 × 3 = 6."},
			"do": "Write the inner [b]for[/b] loop for the seats."},
		{"topic": "break and continue", "check": "break_continue", "mode": "fill",
			"say": "[b]break;[/b] leaves a loop early. There are only 3 meals left: stop serving when [b]i[/b] goes past the stock.",
			"starter": "int main() {\n    int stock = 3;\n    for (int i = 1; i <= 10; i++) {\n        if (i > stock) {\n            ____\n        }\n        printf(\"Serve customer %d\\n\", i);\n    }\n    return 0;\n}\n",
			"hints": ["One word leaves the loop right away.",
				"It's [b]break;[/b] (with the ;).",
				"break;"],
			"example": "for (int i = 1; i <= 10; i++) {\n    if (i > 3) {\n        break;\n    }\n    printf(\"Serve customer %d\\n\", i);\n}",
			"answer": "int main() {\n    int stock = 3;\n    for (int i = 1; i <= 10; i++) {\n        if (i > stock) {\n            break;\n        }\n        printf(\"Serve customer %d\\n\", i);\n    }\n    return 0;\n}\n",
			"quiz": {"q": "What does [b]continue;[/b] do?", "options": ["Skips to the next round", "Ends the loop", "Ends the program"], "answer": 0,
				"why": "[b]continue;[/b] skips the rest of this round; [b]break;[/b] ends the whole loop."},
			"do": "Replace [b]____[/b] so the loop stops."},
	],
	# Levels 4-5 (Dec 4): Watch -> Try -> Check like Levels 1-3.
	4: [
		{"topic": "Arrays", "check": "array_hotdog", "mode": "change", "editable": [2, 2],
			"demo": {"say": "[b]Watch:[/b] an [b]array[/b] is a shelf with numbered slots. [b]items[0][/b] is the FIRST slot (counting starts at 0), so {who} takes the rice.",
				"code": "int main() {\n    int items[] = {RICE, EGG, HOTDOG};\n    go_to(FRIDGE);\n    pick_up(items[0]);\n    return 0;\n}\n"},
			"say": "Your turn: change the slot number so {who} takes the [b]HOTDOG[/b] (the third slot).",
			"starter": "int main() {\n    int items[] = {RICE, EGG, HOTDOG};\n    go_to(FRIDGE); pick_up(items[0]);\n    return 0;\n}\n",
			"hints": ["Slots count 0, 1, 2. Which number is the third one?",
				"The hotdog is in slot [b]2[/b]: items[2].",
				"go_to(FRIDGE); pick_up(items[2]);"],
			"example": "int items[] = {RICE, EGG, HOTDOG};\ngo_to(FRIDGE);\npick_up(items[2]);",
			"answer": "int main() {\n    int items[] = {RICE, EGG, HOTDOG};\n    go_to(FRIDGE); pick_up(items[2]);\n    return 0;\n}\n",
			"quiz": {"q": "[b]items = {RICE, EGG, HOTDOG}[/b]. What is [b]items[1][/b]?", "options": ["EGG", "RICE", "HOTDOG"], "answer": 0,
				"why": "Slot 0 is RICE, slot [b]1[/b] is EGG, slot 2 is HOTDOG."},
			"do": "Change [b]items[0][/b] so she takes the HOTDOG."},
		{"topic": "One loop, whole dish", "check": "array_cook", "customer": "HOTSILOG", "mode": "order", "editable": [6, 11],
			"say": "Hotsilog written step by step takes 18 lines. With two arrays (WHAT to fetch, WHERE to cook it) one loop does every ingredient. The 6 lines inside the loop got mixed up: put them in order.",
			"starter": "int main() {\n    int items[]   = {RICE, EGG, HOTDOG};\n    int cookers[] = {RICE_COOKER, GRILL, GRILL};\n\n    for (int i = 0; i < 3; i++) {\n        // these 6 lines are mixed up!\n        plate();\n        go_to(cookers[i]);\n        pick_up(items[i]);\n        go_to(ASSEMBLY);\n        cook();\n        go_to(FRIDGE);\n    }\n\n    assemble(HOTSILOG);\n    serve();\n    return 0;\n}\n",
			"hints": ["Each round does the usual steps for ONE ingredient: fetch, cook, plate.",
				"Start with [b]go_to(FRIDGE);[/b] then [b]pick_up(items[i]);[/b], then go to [b]cookers[i][/b].",
				"go_to(FRIDGE);\npick_up(items[i]);\ngo_to(cookers[i]);\ncook();\ngo_to(ASSEMBLY);\nplate();"],
			"example": "go_to(FRIDGE);\npick_up(items[i]);\ngo_to(cookers[i]);\ncook();\ngo_to(ASSEMBLY);\nplate();",
			"answer": "int main() {\n    int items[]   = {RICE, EGG, HOTDOG};\n    int cookers[] = {RICE_COOKER, GRILL, GRILL};\n\n    for (int i = 0; i < 3; i++) {\n        go_to(FRIDGE);\n        pick_up(items[i]);\n        go_to(cookers[i]);\n        cook();\n        go_to(ASSEMBLY);\n        plate();\n    }\n\n    assemble(HOTSILOG);\n    serve();\n    return 0;\n}\n",
			"quiz": {"q": "In the round where [b]i = 1[/b], what does [b]pick_up(items[i])[/b] take?", "options": ["EGG", "RICE", "HOTDOG"], "answer": 0,
				"why": "i = 1 means slot 1 of items, which is EGG."},
			"do": "Put the 6 lines inside the loop in order: click a line, then [b]▲[/b] / [b]▼[/b] (or [b]Alt + ↑ / ↓[/b])."},
		{"topic": "Let the array count itself", "check": "sizeof", "mode": "fill",
			"say": "Typing [b]4[/b] breaks the day you add an ingredient. [b]sizeof(items) / sizeof(items[0])[/b] counts the slots for you: total size divided by the size of one slot.",
			"starter": "int main() {\n    int items[] = {RICE, EGG, HOTDOG, TOCINO};\n    int n = sizeof(items) / ____;\n    printf(\"This recipe has %d items\\n\", n);\n    return 0;\n}\n",
			"hints": ["Divide the whole array's size by the size of ONE slot.",
				"One slot is [b]items[0][/b], so its size is [b]sizeof(items[0])[/b].",
				"int n = sizeof(items) / sizeof(items[0]);"],
			"example": "int items[] = {RICE, EGG, HOTDOG, TOCINO};\nint n = sizeof(items) / sizeof(items[0]);\nprintf(\"This recipe has %d items\\n\", n);",
			"answer": "int main() {\n    int items[] = {RICE, EGG, HOTDOG, TOCINO};\n    int n = sizeof(items) / sizeof(items[0]);\n    printf(\"This recipe has %d items\\n\", n);\n    return 0;\n}\n",
			"quiz": {"q": "Why count with [b]sizeof[/b] instead of typing 4?", "options": ["It stays right when you add an item", "It runs faster", "C won't compile without it"], "answer": 0,
				"why": "Add a fifth ingredient and the loop still covers every slot."},
			"do": "Replace [b]____[/b] with the size of one slot."},
		{"topic": "Let the kitchen fill the arrays", "check": "recipe", "mode": "fill",
			"demo": {"say": "[b]Watch:[/b] [b]recipe(DISH, items)[/b] fills the array with the dish's ingredients and returns how many.",
				"code": "int main() {\n    int items[8];\n    int n = recipe(HOTSILOG, items);\n    printf(\"Hotsilog needs %d items\\n\", n);\n    return 0;\n}\n"},
			"say": "Now one loop can make [b]any[/b] dish. [b]cook_station(ING)[/b] says where an ingredient cooks ([b]NOTHING[/b] = served fresh). Fill in the blank.",
			"starter": "int main() {\n    int items[8];\n    int n = recipe(HOTSILOG, items);\n    for (int i = 0; i < n; i++) {\n        go_to(FRIDGE);\n        pick_up(items[i]);\n        int where = ____;\n        if (where != NOTHING) {\n            go_to(where);\n            cook();\n        }\n        go_to(ASSEMBLY);\n        plate();\n    }\n    assemble(HOTSILOG);\n    serve();\n    return 0;\n}\n",
			"hints": ["Ask the kitchen where THIS ingredient cooks.",
				"Call [b]cook_station()[/b] with the ingredient in this round: items[i].",
				"int where = cook_station(items[i]);"],
			"example": "int items[8];\nint n = recipe(HOTSILOG, items);\nfor (int i = 0; i < n; i++) {\n    go_to(FRIDGE);\n    pick_up(items[i]);\n    int where = cook_station(items[i]);\n    if (where != NOTHING) {\n        go_to(where);\n        cook();\n    }\n    go_to(ASSEMBLY);\n    plate();\n}",
			"answer": "int main() {\n    int items[8];\n    int n = recipe(HOTSILOG, items);\n    for (int i = 0; i < n; i++) {\n        go_to(FRIDGE);\n        pick_up(items[i]);\n        int where = cook_station(items[i]);\n        if (where != NOTHING) {\n            go_to(where);\n            cook();\n        }\n        go_to(ASSEMBLY);\n        plate();\n    }\n    assemble(HOTSILOG);\n    serve();\n    return 0;\n}\n",
			"quiz": {"q": "[b]cook_station(CHEESE)[/b] gives [b]NOTHING[/b]. What does that mean?", "options": ["Cheese is served fresh, no cooking", "There's no cheese left", "It's an error"], "answer": 0,
				"why": "NOTHING means no station cooks it, so it goes straight on the plate."},
			"do": "Replace [b]____[/b] so [b]where[/b] is the station for this ingredient."},
		{"topic": "2D arrays", "check": "array2d_burger", "mode": "change", "editable": [2, 2],
			"say": "A [b]2D array[/b] has rows and columns: [b]menu[row][col][/b]. Row 0 is breakfast, row 1 is lunch. Change it so {who} reads out [b]HAMBURGER[/b].",
			"starter": "int main() {\n    int menu[2][2] = {{EGGSILOG, HOTSILOG}, {TOCILOG, HAMBURGER}};\n    printf(\"Today: %s\\n\", menu[0][0]);\n    return 0;\n}\n",
			"hints": ["HAMBURGER is in the second row, second column.",
				"Rows and columns both start at 0: it's [b]menu[1][1][/b].",
				"printf(\"Today: %s\\n\", menu[1][1]);"],
			"example": "int menu[2][2] = {{EGGSILOG, HOTSILOG}, {TOCILOG, HAMBURGER}};\nprintf(\"%s\\n\", menu[1][1]);",
			"answer": "int main() {\n    int menu[2][2] = {{EGGSILOG, HOTSILOG}, {TOCILOG, HAMBURGER}};\n    printf(\"Today: %s\\n\", menu[1][1]);\n    return 0;\n}\n",
			"quiz": {"q": "In the same menu, what is [b]menu[1][0][/b]?", "options": ["TOCILOG", "HOTSILOG", "EGGSILOG"], "answer": 0,
				"why": "Row 1 is {TOCILOG, HAMBURGER}; column 0 is TOCILOG."},
			"do": "Change [b]menu[0][0][/b] so it prints HAMBURGER."},
	],
	5: [
		{"topic": "Your own function", "check": "func", "mode": "fill",
			"demo": {"say": "[b]Watch:[/b] a [b]function[/b] is a named set of steps. main() [b]calls[/b] greet(), and its lines run.",
				"code": "void greet() {\n    printf(\"Welcome!\\n\");\n}\n\nint main() {\n    greet();\n    return 0;\n}\n"},
			"say": "I wrote [b]open_shop()[/b] for you. Fill in the blank so main() calls it.",
			"starter": "void open_shop() {\n    printf(\"The Grand Restaurant is open!\\n\");\n}\n\nint main() {\n    ____\n    return 0;\n}\n",
			"hints": ["Calling a function = its name, brackets, semicolon.",
				"Write [b]open_shop();[/b]",
				"open_shop();"],
			"example": "void open_shop() {\n    printf(\"The Grand Restaurant is open!\\n\");\n}\n\nint main() {\n    open_shop();\n    return 0;\n}",
			"answer": "void open_shop() {\n    printf(\"The Grand Restaurant is open!\\n\");\n}\n\nint main() {\n    open_shop();\n    return 0;\n}\n",
			"quiz": {"q": "What happens when main() runs [b]open_shop();[/b]?", "options": ["The lines inside open_shop run", "open_shop is deleted", "Nothing until the program ends"], "answer": 0,
				"why": "A call jumps into the function, runs it, then comes back."},
			"do": "Replace [b]____[/b] with a call to open_shop()."},
		{"topic": "Parameters", "check": "params", "mode": "fill",
			"say": "A [b]parameter[/b] lets one function work on different values: [b]fetch(int item)[/b] fetches whatever you pass in. Make {who} fetch an [b]EGG[/b].",
			"starter": "void fetch(int item) {\n    go_to(FRIDGE);\n    pick_up(item);\n}\n\nint main() {\n    fetch(____);\n    return 0;\n}\n",
			"hints": ["The value in the brackets becomes [b]item[/b] inside the function.",
				"Pass the ingredient name: [b]EGG[/b].",
				"fetch(EGG);"],
			"example": "void fetch(int item) {\n    go_to(FRIDGE);\n    pick_up(item);\n}\n\nint main() {\n    fetch(EGG);\n    return 0;\n}",
			"answer": "void fetch(int item) {\n    go_to(FRIDGE);\n    pick_up(item);\n}\n\nint main() {\n    fetch(EGG);\n    return 0;\n}\n",
			"quiz": {"q": "In [b]fetch(EGG);[/b], what is [b]item[/b] inside the function?", "options": ["EGG", "the word item", "nothing"], "answer": 0,
				"why": "The argument EGG is copied into the parameter item."},
			"do": "Replace [b]____[/b] so she fetches an egg."},
		{"topic": "Return values", "check": "return", "mode": "fill",
			"say": "A function can [b]return[/b] an answer to whoever called it. Finish [b]price_of()[/b]: Eggsilog is 30, everything else 40.",
			"starter": "int price_of(int dish) {\n    if (dish == EGGSILOG) {\n        return 30;\n    }\n    return ____;\n}\n\nint main() {\n    printf(\"Hotsilog costs %d\\n\", price_of(HOTSILOG));\n    return 0;\n}\n",
			"hints": ["The last return is for every dish that isn't Eggsilog.",
				"Everything else costs [b]40[/b].",
				"return 40;"],
			"example": "int price_of(int dish) {\n    if (dish == EGGSILOG) {\n        return 30;\n    }\n    return 40;\n}\n\nint main() {\n    printf(\"%d\\n\", price_of(HOTSILOG));\n    return 0;\n}",
			"answer": "int price_of(int dish) {\n    if (dish == EGGSILOG) {\n        return 30;\n    }\n    return 40;\n}\n\nint main() {\n    printf(\"Hotsilog costs %d\\n\", price_of(HOTSILOG));\n    return 0;\n}\n",
			"quiz": {"q": "What does [b]return[/b] do?", "options": ["Sends a value back and leaves the function", "Prints the value", "Repeats the function"], "answer": 0,
				"why": "After return, the function is done and the caller gets the value."},
			"do": "Replace [b]____[/b] with the price of every other dish."},
		{"topic": "Wash the dishes", "check": "wash_fn", "mode": "write", "setup": "dirty_plates",
			"say": "Served plates come back dirty to the [b]SINK[/b], and every dish needs a clean one. There are dirty plates now: write the loop inside [b]wash_all()[/b].",
			"starter": "void wash_all() {\n    go_to(SINK);\n    // while there are dirty plates, wash() one\n    \n}\n\nint main() {\n    wash_all();\n    return 0;\n}\n",
			"hints": ["Keep washing while [b]dirty_plates()[/b] is more than 0.",
				"while (dirty_plates() > 0) { wash(); }",
				"while (dirty_plates() > 0) {\n    wash();\n}"],
			"example": "void wash_all() {\n    go_to(SINK);\n    while (dirty_plates() > 0) {\n        wash();\n    }\n}\n\nint main() {\n    wash_all();\n    return 0;\n}",
			"answer": "void wash_all() {\n    go_to(SINK);\n    while (dirty_plates() > 0) {\n        wash();\n    }\n}\n\nint main() {\n    wash_all();\n    return 0;\n}\n",
			"quiz": {"q": "Why put the washing in its own function?", "options": ["Write it once, call it from any program", "It washes faster", "C requires it"], "answer": 0,
				"why": "Any staff program can now just call wash_all();"},
			"do": "Write a loop that calls [b]wash()[/b] while there are dirty plates."},
		{"topic": "Your Library", "check": "library", "mode": "fill",
			"say": "Functions saved in your [b]Library[/b] ([b]L[/b], with [b]Use[/b] ticked) can be called from every staff program. Slot 1 already has [b]fetch_and_cook()[/b]: call it with [b]RICE[/b].",
			"starter": "int main() {\n    // fetch_and_cook() lives in your Library (L), slot 1\n    fetch_and_cook(____);\n    return 0;\n}\n",
			"hints": ["It works like your own fetch(): pass the ingredient.",
				"Write [b]RICE[/b] in the brackets. (Error? Open the Library with L and tick Use on slot 1.)",
				"fetch_and_cook(RICE);"],
			"example": "int main() {\n    fetch_and_cook(RICE);   // lives in a Library slot\n    return 0;\n}",
			"answer": "int main() {\n    // fetch_and_cook() lives in your Library (L), slot 1\n    fetch_and_cook(RICE);\n    return 0;\n}\n",
			"quiz": {"q": "Who can call a Library function that has [b]Use[/b] ticked?", "options": ["Every staff member", "Only Jane", "Nobody until Level 6"], "answer": 0,
				"why": "That's the point of the Library: write once, every program can use it."},
			"do": "Replace [b]____[/b] so slot 1's function cooks rice."},
	],
}


static func for_level(level: int) -> Array:
	return QUESTS.get(level, [])


## The program's code without spaces (the game adds it to the trace as "source").
static func _src(trace: Dictionary) -> String:
	return String(trace.get("source", "")).replace(" ", "")


## Everything printf printed in the run.
static func _printed(trace: Dictionary) -> String:
	var all := ""
	for p in trace.get("printfs", []):
		all += String(p.get("text", ""))
	return all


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
		"fetch_rice":
			return met("fetch", trace) and _src(trace).contains("pick_up(RICE)")
		"compare_true":
			return _n(trace, "compare") >= 1 and _printed(trace).contains("? 1")
		"if_ran":
			return _n(trace, "if") >= 1 and not printfs.is_empty()
		"logic_or":
			return _n(trace, "logic") >= 1 and not printfs.is_empty() and _src(trace).contains("||")
		"while5":
			return _n(trace, "while") >= 1 and _printed(trace).contains("Round 4")
		"array_hotdog":
			return _n(trace, "array") >= 1 and _n(trace, "index") >= 1 and _src(trace).contains("items[2]")
		"array2d_burger":
			return _n(trace, "array2d") >= 1 and _src(trace).contains("menu[1][1]")
		"float_changed":
			return met("float", trace) and not _src(trace).contains("= 30.50")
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
		"compare_true":
			return "Make eggs bigger than 2, so eggs > 2 is true and prints 1."
		"if_ran":
			if _n(trace, "if") == 0:
				return "Keep the if (...) { } and put a condition in the brackets."
			return "The if didn't run its block: the condition should be true when rice is 0 (rice == 0)."
		"logic_or":
			return "Use || (OR) between the two checks, so one in stock is enough."
		"while5":
			return "The loop should print Round 0 to Round 4: change the 3 in while (i < 3)."
		"array_hotdog":
			return "Slots count from 0: the hotdog is items[2]."
		"array2d_burger":
			return "HAMBURGER is row 1, column 1: menu[1][1]."
		"fetch_rice":
			if _n(trace, "fn:pick_up") == 0:
				return "Almost! Keep go_to(FRIDGE); and pick_up(...); in the program."
			return "Almost! Change EGG to RICE inside pick_up( )."
		"float_changed":
			return "Change the number after the = to 35.75 (keep the dot and the ;)."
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
