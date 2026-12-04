extends RefCounted
## Tap-to-explain words: C words in Chef Miso's box are underlined; hovering
## (or tapping) one shows a one-line meaning and a tiny example.
## linkify() marks the FIRST time each word appears in a message.

const WORDS := {
	"variable": ["A named box that holds a value you can change.", "int eggs = 2;"],
	"int": ["A whole number type: 0, 3, -5 (no decimals).", "int plates = 4;"],
	"float": ["A number type with decimals.", "float price = 2.5;"],
	"char": ["One letter or symbol, in single quotes.", "char grade = 'A';"],
	"printf": ["Prints text (the staff member says it in a thought bubble).", "printf(\"Hi!\\n\");"],
	"semicolon": ["The ; that ends every C statement.", "cook();"],
	"if": ["Runs the lines in { } only when the condition is true.", "if (eggs > 0) { cook(); }"],
	"else": ["Runs when the if condition was false.", "} else { wait(1); }"],
	"switch": ["Picks one case by a value (like a menu).", "switch (dish) { case 1: ... }"],
	"condition": ["A yes/no test: true (1) or false (0).", "eggs > 2"],
	"loop": ["Repeats lines more than once.", "while (n < 3) { n++; }"],
	"while": ["Repeats while the condition stays true.", "while (has_order()) { ... }"],
	"for": ["A loop with a counter: start; keep going while; step.", "for (int i = 0; i < 3; i++)"],
	"break": ["Leaves the loop (or switch) right away.", "break;"],
	"array": ["A row of boxes with one name, numbered from 0.", "int items[3];"],
	"index": ["The box number in an array. The first is 0.", "items[0]"],
	"sizeof": ["How many bytes something uses. Array size: sizeof(a) / sizeof(a[0]).", "sizeof(items)"],
	"function": ["A named set of steps you can call again and again.", "void wash_all() { ... }"],
	"parameter": ["A value given to a function when you call it.", "void cook_n(int n)"],
	"return": ["Ends a function and gives a value back.", "return 0;"],
	"main": ["Where every C program starts running.", "int main() { ... }"],
	"comment": ["A note for people; C ignores it.", "// cook the egg"],
}

const LINK_COLOR := "#9ec9ff"
const KEYWORDS := ["if", "else", "for", "while", "int", "char", "float", "break", "return", "main", "switch", "printf", "sizeof", "index"]


## Underlines the first use of each glossary word that is outside BBCode tags,
## [code] blocks and links already made.
static func linkify(bb: String) -> String:
	var out := ""
	var used := {}
	var skip := 0   # inside [code] / [url]
	var bold := 0   # C keywords only count in bold ("for each customer" is English)
	var re := RegEx.new()
	re.compile("\\[(/?)(\\w+)[^\\]]*\\]|[A-Za-z_]+|[^\\[A-Za-z_]+")
	for m in re.search_all(bb):
		var t := m.get_string()
		if t.begins_with("["):
			var tag := m.get_string(2)
			if tag in ["code", "url"]:
				skip += -1 if m.get_string(1) == "/" else 1
				skip = maxi(skip, 0)
			elif tag == "b":
				bold = maxi(0, bold + (-1 if m.get_string(1) == "/" else 1))
			out += t
			continue
		var key := t.to_lower()
		if not WORDS.has(key) and key.ends_with("s") and WORDS.has(key.left(-1)):
			key = key.left(-1)   # variables -> variable
		if skip == 0 and WORDS.has(key) and not used.has(key):
			if key in KEYWORDS and (t != key or bold == 0):
				out += t
				continue
			used[key] = true
			out += "[url=%s][color=%s]%s[/color][/url]" % [key, LINK_COLOR, t]
			continue
		out += t
	return out


static func explain(key: String) -> String:
	var w: Array = WORDS.get(key, [])
	if w.is_empty():
		return ""
	return "[b]%s[/b]: %s\n[color=#f2c14e][code]%s[/code][/color]" % [key, w[0], w[1]]
