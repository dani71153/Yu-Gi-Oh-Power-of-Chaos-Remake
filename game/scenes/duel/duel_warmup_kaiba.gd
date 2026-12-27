extends RefCounted
## Al empezar un duelo de Kaiba se leen en segundo plano las cartas de los dos mazos, los sonidos y
## los dibujos de los efectos. Asi ninguna maquina, retrato o voz lee el disco en mitad del duelo:
## levantar la torre de datos costaba un cuarto de segundo, y mucho mas con el disco dormido. Ademas,
## dos mazos completos y los menus HD no cabian en el cupo normal: se tiraban cartas y se releian.

## De lo que antes hace falta a lo que casi nunca.
const FOLDERS := ["common/cursor", "kaiba/duel/phase_name", "kaiba/duel/effect", "kaiba/bust_up/reaction", "kaiba/duel/card",
	"kaiba/duel/dialog", "kaiba/duel/list", "kaiba/duel/list_icon", "kaiba/duel/chain", "kaiba/duel/life",
	"kaiba/duel/phase", "kaiba/duel/detail", "kaiba/duel/font", "kaiba/bust_up/kaiba_bu", "kaiba/duel/field",
	"kaiba/bust_up/blueeyes", "kaiba/duel/get", "kaiba/duel/help", "kaiba/duel/list/anm"]
const NOT_IN_DUEL := ["m_kaban", "m_tuto", "m_tutome", "m_title"]


static func start(duel: Duel, decks: Array) -> void:
	# Las manos y luego los mazos segun se van a robar; al final, el resto (duelo reanudado, fusiones).
	var cards := []
	for pile: Array in [[DuelMem.P_HAND_N, DuelMem.P_HAND], [DuelMem.P_DECK_N, DuelMem.P_DECK]]:
		for slot in 80:
			for p in 2:
				if slot < duel.m.u8(DuelMem.pl(p) + int(pile[0])):
					cards.append(duel.cards.id_of(duel.m.u16(DuelMem.pl(p) + int(pile[1]) + slot * 4) & 0xfff))
	for deck: Dictionary in decks:
		for pile: String in ["main", "fusion"]: cards.append_array(Array(deck.get(pile, [])))
	var pictures := ["common/card/card_ura.png"]
	for mini in [false, true]:
		for card in cards: pictures.append(CardDB.picture_of(int(card), mini))
	var sounds := []
	var by_folder := {}
	for name: String in Assets.names():
		if not name.begins_with("kaiba/") and not name.begins_with("common/cursor/"): continue
		var folder := name.get_base_dir()
		if folder in FOLDERS:
			if name.get_extension() in ["png", "webp"] and _spoken(name):
				by_folder.get_or_add(folder, []).append(name.get_basename() + ".png")
		elif name.get_extension() in ["wav", "ogg"] and folder.begins_with("kaiba/voice/") and name.get_file().get_basename() not in NOT_IN_DUEL:
			sounds.append("kaiba/voice/%s/%s.wav" % [folder.get_file(), name.get_file().get_basename()])
	for folder: String in FOLDERS: pictures.append_array(by_folder.get(folder, []))
	Assets.warm(pictures, sounds)


## Muchos dibujos llevan texto y estan en cada idioma (yes_s01, start_3a#e, bw_g_moji, e_ba_b): solo
## el que se juega, o el ingles si falta.
static func _spoken(path: String) -> bool:
	var file := path.get_file().get_basename()
	for part: String in file.replace("#", "_").split("_"):
		if part.length() > 3 or part == "" or part[0] not in Assets.LANGUAGES or not (part.length() == 1 or part.substr(1).is_valid_int()): continue
		if part[0] == Assets.lang: return true
		if part[0] != Assets.LANG_FALLBACK: return false
		var at := ("_" + file.replace("#", "_") + "_").find("_" + part + "_")
		return not Assets.exists("%s/%s%s%s.png" % [path.get_base_dir(), file.left(at), Assets.lang, file.substr(at + 1)])
	return true
