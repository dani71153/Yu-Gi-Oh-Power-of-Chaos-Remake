class_name RivalDeckChoice
extends RefCounted
## Tablas y ramas nativas: Kaiba 438210; Joey 44bbe0.
## `draw` es el MT de interfaz; separado para comprobar cada rama y sus tiradas.

const KAIBA := [
	["kaiba_j", "kaiba_jj", "kaiba_gensaku", "kaiba_equip", "kaiba_hand", "kaiba_fusion", "kaiba_deck", "kaiba_blueeyes", "kaiba_inifu", "kaiba_dragon", "kaiba_k", "kaiba_kk", "kaiba_kkk"],
	["kaiba_deck", "kaiba_inifu", "yk_bokori", "yk_kongo", "yk_counter", "kaiba_fusion", "kaiba_blueeyes", "kaiba_equip", "kaiba_kkk", "kaiba_kk", "yk_k", "yk_kk", "yk_kkk"],
]
const JOEY_CPU := [[0, 1, 2, 3, 4], [3, 4, 10, 11, 12], [10, 11, 12, 13, 14], [13, 14, 15, 20, 21], [20, 21, 22, 23, 24], [23, 24, 25, 26, 27], [25, 26, 27, 28, 29]]
const JOEY_FULL := [
	["0ge1", "0umi", "0val"],
	["1dec", "1red", "1too", "1ins", "1uij", "1umi", "1val"],
	["1fus", "1gam", "1ge1", "1ge2", "1hik", "1mix"],
	["2dec", "2val", "2too", "2ge1", "2hik", "2ins", "2uij"],
	["2fus", "2gam", "2ge2", "2mix", "2red", "2umi"],
	["3all", "3dec", "3yam", "3fus", "3too", "3hnd"],
	["3all", "3dec", "3exo", "3fus", "3grv", "3hnd"],
]


static func kaiba(pct: int, last: int, run: int, mixed: bool, draw: Callable) -> String:
	var pool: Array = KAIBA[int(mixed)]
	var index := -1
	if pct < 40:
		if last == 2 and run >= 2 and (int(draw.call()) & 1) == 0:
			index = 1
		if last == 1:
			if run > 5 and int(draw.call()) % 3 == 0:
				index = 10
			elif run > 3 and (int(draw.call()) & 3) == 0:
				index = 10
	elif pct < 65:
		if last == 2 and run >= 3 and int(draw.call()) % 3 == 0:
			index = int(draw.call()) & 1
		if last == 1:
			if run > 5 and (int(draw.call()) & 1) == 0:
				index = 11 + (int(draw.call()) & 1)
			elif run > 3 and int(draw.call()) % 3 == 0:
				index = 10 + (int(draw.call()) & 1)
	elif pct < 85:
		if last == 2 and run >= 3 and int(draw.call()) % 3 == 0:
			index = 1
		if last == 1:
			if run > 4 and (int(draw.call()) & 1) == 0:
				index = 11 + (int(draw.call()) & 1)
			elif run > 2 and int(draw.call()) % 3 == 0:
				index = 11 + (int(draw.call()) & 1)
	else:
		index = 2 + int(draw.call()) % (10 + int(mixed))
	if index < 0:
		index = 2 + (int(draw.call()) & 7)
	return "kaiba/file/%s.json" % pool[index]


static func joey(level: int, mixed: bool, draw: Callable) -> String:
	if not mixed:
		return "joey/file/cpu_%03d.json" % JOEY_CPU[clampi(level, 1, 7) - 1][int(draw.call()) % 5]
	var pool: Array = JOEY_FULL[clampi(level + 2, 3, 9) - 3]
	return "joey/file/ful_%s.json" % pool[int(draw.call()) % pool.size()]


## 446df0; tablas DWORD 5daf40 y 5daf64. El match solo cambia nivel al decidirse.
## FF inicial: 446f43 lee sin signo; tablas solapadas PE5db360/5db368.
const JOEY_INITIAL_LOSS_THRESHOLDS := {255: 4530096, 257: 4206720}

static func joey_after_result(level: int, mixed: bool, last: int, run: int, decided: bool) -> Vector2i:
	if not decided:
		return Vector2i(level, run)
	var offset := int(mixed) * 2
	var effective := maxi(1, (level & 255) + offset)
	if last == 1:
		if effective < (9 if mixed else 7) and run >= [0, 3, 4, 5, 5, 5, 6, 6, 7][effective]:
			return Vector2i(effective - offset + 1, 0)
	elif effective > offset + 1:
		var thresholds := [0, 0, 3, 4, 4, 4, 4, 3, 2, 2]
		var threshold: int = thresholds[effective] if effective < thresholds.size() else JOEY_INITIAL_LOSS_THRESHOLDS[effective]
		if run >= threshold: return Vector2i((effective - offset - 1) & 255, 0)
	return Vector2i(level, run)

## Decks propios para la IA de Yugi (ajuste "Decks de Yugi"): solo ids internos de cartas de
## su juego, 40 por deck. Equilibrados con duelos simulados de la IA original contra un mismo
## rival: los 01-04 originales ganan el 75-80 %; estos, entre el 50 y el 87 %.
## Ojo: el motor sube las piezas de Exodia de la CPU (docs/TRAMPAS_DE_LA_CPU.md).
const YUGI_PREFIX := "deck:"
const YUGI := {
	# Dark Magician, Neo y Book of Secret Arts sobre Yami.
	"magos": [
		1, 1, 1, 34, 34, 128, 135, 135, 135, 141, 141, 141, 212, 212, 322, 322, 334, 334, 347, 348, 432,
		432, 432, 500, 500, 1001, 1002, 1002, 1008, 1010, 1027, 1048, 1048, 1048, 1050, 1050, 1053, 1053,
		1053, 1056,
	],
	# Blue-Eyes, Tri-Horned y Curse of Dragon sobre Mountain.
	"dragones": [
		0, 0, 6, 6, 6, 38, 38, 38, 73, 73, 96, 96, 96, 199, 199, 199, 295, 295, 314, 331, 331, 336, 347,
		500, 500, 560, 560, 560, 704, 1001, 1002, 1002, 1008, 1010, 1015, 1027, 1048, 1048, 1050, 1056,
	],
	# Summoned Skull y Baron of the Fiend Sword sobre Yami.
	"demonios": [
		5, 5, 5, 21, 21, 83, 118, 118, 135, 135, 135, 168, 168, 168, 193, 193, 280, 280, 302, 302, 334,
		334, 500, 1001, 1001, 1002, 1002, 1005, 1008, 1010, 1015, 1027, 1049, 1049, 1051, 1051, 1051,
		1052, 1052, 1056,
	],
	# Gaia, Ansatsu y Celtic Guardian sobre Sogen.
	"guerreros": [
		2, 2, 2, 26, 26, 26, 37, 37, 40, 40, 40, 126, 126, 159, 213, 223, 292, 292, 300, 300, 332, 332,
		347, 468, 500, 500, 620, 620, 1001, 1001, 1002, 1002, 1008, 1010, 1015, 1015, 1027, 1050, 1050,
		1056,
	],
	# Great White y Spike Seadra sobre Umi.
	"mar": [
		59, 59, 59, 73, 73, 192, 192, 246, 246, 250, 250, 250, 333, 333, 333, 336, 347, 447, 447, 447,
		500, 500, 541, 541, 614, 1001, 1001, 1002, 1002, 1008, 1010, 1027, 1050, 1050, 1053, 1053, 1053,
		1055, 1055, 1056,
	],
	# Uraby, Silver Fang y Man-Eater Bug sobre Forest.
	"bosque": [
		2, 26, 26, 26, 58, 58, 64, 64, 64, 79, 79, 79, 200, 200, 200, 220, 220, 329, 329, 329, 336, 347,
		348, 465, 465, 465, 500, 500, 500, 540, 566, 566, 1001, 1002, 1002, 1008, 1010, 1048, 1050, 1056,
	],
	# las cinco piezas tras monstruos defensivos.
	"exodia": [
		1, 1, 1, 16, 17, 18, 19, 20, 57, 57, 57, 73, 73, 135, 135, 135, 141, 141, 141, 169, 169, 212,
		212, 336, 347, 432, 432, 432, 500, 500, 540, 540, 1002, 1002, 1008, 1027, 1049, 1055, 1055, 1056,
	],
	# Final Flame, Hinotama y Sparks.
	"quemadura": [
		1, 1, 73, 73, 73, 135, 135, 209, 212, 212, 290, 290, 336, 342, 342, 343, 343, 343, 344, 344, 344,
		347, 348, 500, 500, 500, 1002, 1010, 1027, 1048, 1048, 1048, 1049, 1049, 1050, 1050, 1053, 1053,
		1055, 1056,
	],
}
## Exodia con la baraja justa (LauncherSettings.fair_shuffle): mas robo y defensa, porque las
## piezas ya no suben solas. Gana el 66 % en las mismas pruebas.
const EXODIA_FAIR := [
	1, 1, 1, 16, 17, 18, 19, 20, 57, 57, 57, 73, 73, 135, 135, 135, 141, 141, 141, 169, 169, 212, 212,
	336, 347, 432, 432, 432, 500, 500, 540, 540, 968, 1002, 1008, 1010, 1010, 1049, 1055, 1056,
]
## Los que mas y menos ganan: para cuando el original elegiria un mazo dificil (k) o facil (j).
const YUGI_HARD := ["dragones", "demonios", "guerreros"]
const YUGI_EASY := ["bosque", "exodia", "quemadura"]


## `original` es el mazo que saldria en el juego original ("yugi/file/cpu*.json"): marca la
## dificultad segun la coleccion y la racha. Elige entre `enabled` (RivalDecks.enabled) los de
## esa dificultad, o cualquiera si no hay; los del jugador valen para todas. No repite `last`.
static func yugi(original: String, enabled: Array[String], last: String, draw: Callable) -> String:
	var suffix := original.get_file().get_basename().trim_prefix("cpu")
	var names: Array = YUGI.keys()
	var originals := ["01", "02", "03", "04"]
	if suffix.begins_with("k"):
		names = YUGI_HARD
		originals = ["k", "kk"]
	elif suffix.begins_with("j"):
		names = YUGI_EASY
		originals = ["j", "jj"]
	var pool: Array[String] = enabled.filter(func(key: String) -> bool:
		return RivalDecks.is_mine(key) or key.trim_prefix(YUGI_PREFIX) in names \
				or key.get_file().get_basename().trim_prefix("cpu") in originals)
	if pool.is_empty() or pool == [last]: pool = enabled.duplicate()
	if pool.size() > 1: pool.erase(last)
	return original if pool.is_empty() else pool[int(draw.call()) % pool.size()]


## Deck propio guardado en Game.rival_deck; vacio si es un archivo del juego.
static func yugi_deck(path: String, fair_shuffle := false) -> Dictionary:
	var name := path.trim_prefix(YUGI_PREFIX)
	if not path.begins_with(YUGI_PREFIX) or not YUGI.has(name): return {}
	return {"main": EXODIA_FAIR if fair_shuffle and name == "exodia" else YUGI[name], "side": [], "fusion": []}
