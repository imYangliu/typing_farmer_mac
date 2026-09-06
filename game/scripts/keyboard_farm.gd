class_name KeyboardFarm
extends RefCounted
## Physical ANSI Mac positions. Input methods do not change these hardware codes.
const LETTERS = "QWERTYUIOPASDFGHJKLZXCVBNM"
const LABELS = ["Q","W","E","R","T","Y","U","I","O","P","A","S","D","F","G","H","J","K","L","Z","X","C","V","B","N","M","1","2","3","4","5","6","7","8","9","0"]
const MAC_CODES = [12,13,14,15,17,16,32,34,31,35,0,1,2,3,5,4,38,40,37,6,7,8,9,11,45,46,18,19,20,21,23,22,26,28,25,29]
const BASE_COUNT = 26
const TOTAL_COUNT = 36
const STEP = 1.30
const KEY_SIZE = 1.12
const SPACE_CODE = 49
const LEGACY_LABELS = ["Q","W","E","R","T","Y","A","S","D","F","G","H","Z","X","C","V","B","N"]

static func position(index: int) -> Vector3:
	# Letter rows deliberately retain the stagger of a real Mac keyboard.
	if index < 10:
		return Vector3(-5.85 + index*STEP, 0.08, -0.05)
	if index < 19:
		return Vector3(-5.52 + (index-10)*STEP, 0.08, 1.38)
	if index < 26:
		return Vector3(-4.87 + (index-19)*STEP, 0.08, 2.81)
	return Vector3(-6.17 + (index-26)*STEP, 0.08, -1.48)

static func index_for_mac(code: int) -> int:
	return MAC_CODES.find(code)

static func mac_for_local(physical_keycode: int) -> int:
	if physical_keycode == KEY_SPACE:
		return SPACE_CODE
	# Godot's physical Latin/numeral key constants match uppercase ASCII.
	if physical_keycode >= KEY_A and physical_keycode <= KEY_Z or physical_keycode >= KEY_0 and physical_keycode <= KEY_9:
		var index: int = LABELS.find(String.chr(physical_keycode))
		return MAC_CODES[index] if index >= 0 else -1
	var extra = {KEY_TAB:48,KEY_BACKSPACE:51,KEY_BACKSLASH:42,KEY_BRACKETLEFT:33,KEY_BRACKETRIGHT:30,KEY_SEMICOLON:41,KEY_APOSTROPHE:39,KEY_COMMA:43,KEY_PERIOD:47,KEY_SLASH:44,KEY_MINUS:27,KEY_EQUAL:24,KEY_QUOTELEFT:50}
	return int(extra.get(physical_keycode,-1))

# ANSI Mac key widths for the statistics view. A physical layout, never typed text.
const STAT_ROWS = [
	[["esc",53,1.3],["F1",122,1],["F2",120,1],["F3",99,1],["F4",118,1],["F5",96,1],["F6",97,1],["F7",98,1],["F8",100,1],["F9",101,1],["F10",109,1],["F11",103,1],["F12",111,1]],
	[["`",50,1],["1",18,1],["2",19,1],["3",20,1],["4",21,1],["5",23,1],["6",22,1],["7",26,1],["8",28,1],["9",25,1],["0",29,1],["−",27,1],["=",24,1],["delete",51,1.7]],
	[["tab",48,1.4],["Q",12,1],["W",13,1],["E",14,1],["R",15,1],["T",17,1],["Y",16,1],["U",32,1],["I",34,1],["O",31,1],["P",35,1],["[",33,1],["]",30,1],["\\",42,1.3]],
	[["caps",57,1.7],["A",0,1],["S",1,1],["D",2,1],["F",3,1],["G",5,1],["H",4,1],["J",38,1],["K",40,1],["L",37,1],[";",41,1],["'",39,1],["return",36,2]],
	[["shift",56,2.2],["Z",6,1],["X",7,1],["C",8,1],["V",9,1],["B",11,1],["N",45,1],["M",46,1],[",",43,1],[".",47,1],["/",44,1],["shift",60,2.5]],
	[["fn",63,1],["ctrl",59,1],["opt",58,1],["cmd",55,1.2],["SPACE",49,4.3],["cmd",54,1.2],["opt",61,1],["←",123,1],["↑",126,1],["↓",125,1],["→",124,1]]
]

static func key_name(code: int) -> String:
	for row_ in STAT_ROWS:
		for key in row_:
			if int(key[1]) == code: return str(key[0])
	return "键 %d" % code
