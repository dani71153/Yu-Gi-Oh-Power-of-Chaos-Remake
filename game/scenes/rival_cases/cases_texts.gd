extends RefCounted
## Los maletines de Kaiba: letreros y la frase de cada deck, en los seis idiomas del juego. Los que dicen lo mismo que
## en la lista de Yugi salen de rival_decks_screen.gd; los nombres de los decks, de la tienda (shop_texts.gd).

const Shared := preload("res://scenes/launcher/rival_decks_screen.gd")
const Shop := preload("res://scenes/shop/shop_texts.gd")
const Data := preload("res://scenes/rival_cases/cases_data.gd")
## Orden: es, en, de, fr, it, ja.
const TEXT := {
	"from_game": ["Original", "Original", "Original", "Original", "Originale", "原作"],
	"with_yugi": ["Con cartas de Yugi", "With Yugi's cards", "Mit Yugis Karten", "Avec des cartes de Yugi", "Con carte di Yugi", "遊戯のカード入り"],
	"yours": ["Tuyo · %d cartas", "Yours · %d cards", "Deins · %d Karten", "À vous · %d cartes", "Tuo · %d carte", "自作・%d枚"],
	"easy": ["Dificultad fácil", "Easy", "Leicht", "Facile", "Difficoltà facile", "難易度：初級"],
	"normal": ["Dificultad normal", "Normal difficulty", "Normal", "Difficulté normale", "Difficoltà normale", "難易度：中級"],
	"hard": ["Dificultad difícil", "Hard", "Schwer", "Difficile", "Difficoltà alta", "難易度：上級"],
	"expert": ["Dificultad experta", "Expert", "Experte", "Expert", "Difficoltà esperta", "難易度：達人"],
	"unseen": ["Aún no te has enfrentado a él: sus cartas se verán después.", "You have not faced it yet: its cards will show afterwards.", "Noch nicht gespielt: Die Karten siehst du erst danach.", "Jamais affronté : ses cartes se verront après le duel.", "Non l'hai ancora affrontato: vedrai le carte dopo.", "まだ対戦していません。カードは対戦後に見られます。"],
	"waiting": ["Kaiba lo usará cuando tengas alguna carta de Yugi.", "Kaiba will use it once you own a card from Yugi.", "Kaiba spielt es, sobald du eine Karte von Yugi hast.", "Kaiba l'utilisera quand vous aurez une carte de Yugi.", "Kaiba lo userà quando avrai una carta di Yugi.", "遊戯のカードを1枚でも持つと、海馬が使い始めます。"],
	"own_note": ["Kaiba puede sacártelo en cualquier duelo.", "Kaiba may bring it to any duel.", "Kaiba kann es in jedem Duell spielen.", "Kaiba peut le sortir à tout moment.", "Kaiba può usarlo in qualsiasi duello.", "海馬はどのデュエルでもこのデッキを使えます。"],
	"out_note": ["Está fuera: no te tocará al azar, pero puedes retarlo.", "It is out: never at random, but you can challenge it.", "Draußen: nie zufällig, aber du kannst es herausfordern.", "Retiré : jamais au hasard, mais vous pouvez le défier.", "È fuori: mai a caso, ma puoi sfidarlo.", "除外中：ランダムでは出ませんが、対戦は申し込めます。"],
	"free": ["Tienes todas las cartas de Kaiba. Tu colección no cambia.", "Every Kaiba card is available. Your collection does not change.", "Alle Kaiba-Karten sind verfügbar. Deine Sammlung bleibt gleich.", "Toutes les cartes de Kaiba sont disponibles. Votre collection ne change pas.", "Hai tutte le carte di Kaiba. La tua collezione non cambia.", "海馬の全カードが使えます。あなたのコレクションは変わりません。"],
	"missing_one": ["Falta 1 carta", "1 card missing", "1 Karte fehlt", "1 carte manquante", "Manca 1 carta", "あと1枚必要"],
	"extra_one": ["Sobra 1 carta", "1 card too many", "1 Karte zu viel", "1 carte en trop", "1 carta di troppo", "1枚多すぎます"],
	"label": ["DECK DEL RIVAL", "OPPONENT DECK", "GEGNER-DECK", "DECK ADVERSE", "DECK RIVALE", "相手のデッキ"],
	"save": ["Guardar", "Save", "Speichern", "Enregistrer", "Salva", "保存"],
	"discard": ["Descartar", "Discard", "Verwerfen", "Abandonner", "Scarta", "破棄"],
	"delete_ask": ["¿Borrar el deck «%s»? No se puede recuperar.", "Delete the deck “%s”? This cannot be undone.", "Deck „%s“ löschen? Das lässt sich nicht rückgängig machen.", "Supprimer le deck « %s » ? Cette action est définitive.", "Eliminare il deck «%s»? Non si può annullare.", "デッキ「%s」を削除しますか？元に戻せません。"],
}
## Lo que hace cada deck. Entre llaves, el nombre ingles de una carta que lleva: se escribe en el idioma del juego.
const ABOUT := {
	"kaiba_j": ["Gana tiempo para completar {Destiny Board}.", "Buys time to complete {Destiny Board}.", "Spielt auf Zeit, um {Destiny Board} zu vollenden.", "Gagne du temps pour compléter {Destiny Board}.", "Prende tempo per completare {Destiny Board}.", "時間をかせぎ、{Destiny Board}の完成を狙う。"],
	"kaiba_jj": ["Invoca por ritual a {Relinquished}.", "Ritual summons {Relinquished}.", "Beschwört {Relinquished} durch ein Ritual.", "Invoque {Relinquished} par rituel.", "Evoca {Relinquished} con un rituale.", "{Relinquished}を儀式召喚する。"],
	"kaiba_gensaku": ["El mazo del manga: tres Ojos Azules y {Crush Card}.", "The manga deck: three Blue-Eyes and {Crush Card}.", "Das Manga-Deck: drei Blauäugige und {Crush Card}.", "Le deck du manga : trois Yeux Bleus et {Crush Card}.", "Il deck del manga: tre Occhi Blu e {Crush Card}.", "原作のデッキ：青眼3体と{Crush Card}。"],
	"kaiba_equip": ["{Maha Vailo} y {Swordstalker}, cargados de equipos.", "{Maha Vailo} and {Swordstalker}, loaded with equips.", "{Maha Vailo} und {Swordstalker}, schwer ausgerüstet.", "{Maha Vailo} et {Swordstalker}, chargés d'équipements.", "{Maha Vailo} e {Swordstalker}, carichi di equipaggiamenti.", "{Maha Vailo}と{Swordstalker}を装備で強化する。"],
	"kaiba_hand": ["Te vacía la mano con {Robbin' Goblin} y {White Magical Hat}.", "Empties your hand with {Robbin' Goblin} and {White Magical Hat}.", "Leert deine Hand mit {Robbin' Goblin} und {White Magical Hat}.", "Vide votre main avec {Robbin' Goblin} et {White Magical Hat}.", "Ti svuota la mano con {Robbin' Goblin} e {White Magical Hat}.", "{Robbin' Goblin}と{White Magical Hat}で手札を奪う。"],
	"kaiba_fusion": ["Junta a {Thunder Dragon} y {Versago the Destroyer} para fusionar.", "Brings {Thunder Dragon} and {Versago the Destroyer} together to fuse.", "Verschmilzt {Thunder Dragon} und {Versago the Destroyer}.", "Réunit {Thunder Dragon} et {Versago the Destroyer} pour fusionner.", "Unisce {Thunder Dragon} e {Versago the Destroyer} per la fusione.", "{Thunder Dragon}と{Versago the Destroyer}で融合を狙う。"],
	"kaiba_deck": ["Te deja sin mazo con {Needle Worm} y {Morphing Jar}.", "Runs your deck out with {Needle Worm} and {Morphing Jar}.", "Leert dein Deck mit {Needle Worm} und {Morphing Jar}.", "Épuise votre deck avec {Needle Worm} et {Morphing Jar}.", "Ti esaurisce il deck con {Needle Worm} e {Morphing Jar}.", "{Needle Worm}と{Morphing Jar}でデッキ切れを狙う。"],
	"kaiba_blueeyes": ["Todo para sacar a sus tres Ojos Azules.", "Everything to bring out its three Blue-Eyes.", "Alles für seine drei Blauäugigen.", "Tout pour sortir ses trois Yeux Bleus.", "Tutto per evocare i suoi tre Occhi Blu.", "青眼3体を呼び出すためのデッキ。"],
	"kaiba_inifu": ["Llena la mesa de monstruos pequeños, con tres {Giant Germ}.", "Fills the field with small monsters and three {Giant Germ}.", "Füllt das Feld mit kleinen Monstern und drei {Giant Germ}.", "Remplit le terrain de petits monstres, dont trois {Giant Germ}.", "Riempie il campo di mostri piccoli, con tre {Giant Germ}.", "{Giant Germ}3体など、小型モンスターで場を埋める。"],
	"kaiba_dragon": ["Dos {Barrel Dragon} y equipos para los demás.", "Two {Barrel Dragon} and equips for the rest.", "Zwei {Barrel Dragon} und Ausrüstung für den Rest.", "Deux {Barrel Dragon} et des équipements pour les autres.", "Due {Barrel Dragon} ed equipaggiamenti per gli altri.", "{Barrel Dragon}2体と、ほかを強化する装備。"],
	"kaiba_k": ["Monstruos fuertes, {Delinquent Duo} y {Royal Decree}.", "Strong monsters, {Delinquent Duo} and {Royal Decree}.", "Starke Monster, {Delinquent Duo} und {Royal Decree}.", "Monstres puissants, {Delinquent Duo} et {Royal Decree}.", "Mostri forti, {Delinquent Duo} e {Royal Decree}.", "強力モンスターに{Delinquent Duo}と{Royal Decree}。"],
	"kaiba_kk": ["{Barrel Dragon}, con {Imperial Order} y {Royal Decree}.", "{Barrel Dragon}, with {Imperial Order} and {Royal Decree}.", "{Barrel Dragon} mit {Imperial Order} und {Royal Decree}.", "{Barrel Dragon}, avec {Imperial Order} et {Royal Decree}.", "{Barrel Dragon}, con {Imperial Order} e {Royal Decree}.", "{Barrel Dragon}に{Imperial Order}と{Royal Decree}。"],
	"kaiba_kkk": ["Dos {Barrel Dragon} y dos {Vorse Raider} para pegar fuerte.", "Two {Barrel Dragon} and two {Vorse Raider} to hit hard.", "Zwei {Barrel Dragon} und zwei {Vorse Raider} schlagen hart zu.", "Deux {Barrel Dragon} et deux {Vorse Raider} pour frapper fort.", "Due {Barrel Dragon} e due {Vorse Raider} per colpire forte.", "{Barrel Dragon}2体と{Vorse Raider}2体で攻める。"],
	"yk_bokori": ["{Summoned Skull}, {Vorse Raider} y ataque puro.", "{Summoned Skull}, {Vorse Raider} and pure attack.", "{Summoned Skull}, {Vorse Raider} und reiner Angriff.", "{Summoned Skull}, {Vorse Raider} et de l'attaque pure.", "{Summoned Skull}, {Vorse Raider} e attacco puro.", "{Summoned Skull}と{Vorse Raider}で力押し。"],
	"yk_kongo": ["Un poco de todo, con {Mirror Force} y {Man-Eater Bug}.", "A bit of everything, with {Mirror Force} and {Man-Eater Bug}.", "Von allem etwas, mit {Mirror Force} und {Man-Eater Bug}.", "Un peu de tout, avec {Mirror Force} et {Man-Eater Bug}.", "Un po' di tutto, con {Mirror Force} e {Man-Eater Bug}.", "{Mirror Force}や{Man-Eater Bug}など、何でもあり。"],
	"yk_counter": ["Diez trampas, con {Magic Jammer} y {Mirror Force}.", "Ten traps, with {Magic Jammer} and {Mirror Force}.", "Zehn Fallen, mit {Magic Jammer} und {Mirror Force}.", "Dix pièges, avec {Magic Jammer} et {Mirror Force}.", "Dieci trappole, con {Magic Jammer} e {Mirror Force}.", "{Magic Jammer}や{Mirror Force}など罠が10枚。"],
	"yk_k": ["Se defiende con {Wall of Illusion} y siete trampas.", "Defends with {Wall of Illusion} and seven traps.", "Verteidigt sich mit {Wall of Illusion} und sieben Fallen.", "Se défend avec {Wall of Illusion} et sept pièges.", "Si difende con {Wall of Illusion} e sette trappole.", "{Wall of Illusion}と罠7枚で守る。"],
	"yk_kk": ["{Ushi Oni}, {Raigeki} y {Dark Hole} para limpiar la mesa.", "{Ushi Oni}, {Raigeki} and {Dark Hole} to clear the field.", "{Ushi Oni}, {Raigeki} und {Dark Hole} räumen das Feld.", "{Ushi Oni}, {Raigeki} et {Dark Hole} pour vider le terrain.", "{Ushi Oni}, {Raigeki} e {Dark Hole} per ripulire il campo.", "{Ushi Oni}、{Raigeki}、{Dark Hole}で場を一掃する。"],
	"yk_kkk": ["Dos {Summoned Skull}, dos {Barrel Dragon} y tres {Vorse Raider}.", "Two {Summoned Skull}, two {Barrel Dragon} and three {Vorse Raider}.", "Zwei {Summoned Skull}, zwei {Barrel Dragon}, drei {Vorse Raider}.", "Deux {Summoned Skull}, deux {Barrel Dragon}, trois {Vorse Raider}.", "Due {Summoned Skull}, due {Barrel Dragon} e tre {Vorse Raider}.", "{Summoned Skull}2体、{Barrel Dragon}2体、{Vorse Raider}3体。"],
}


static func _mine(row: Array) -> String:
	return row[maxi(0, Shared.LANGUAGES.find(Assets.lang))] if Shared.LANGUAGES.has(Assets.lang) else row[1]


static func text(key: String) -> String:
	return _mine(TEXT[key]) if TEXT.has(key) else Shared.text(key)


## Lo que le falta o le sobra a un deck de `main` cartas; "" si esta completo.
static func amiss(main: int) -> String:
	var off := Data.MAIN_MIN - main if main < Data.MAIN_MIN else main - Data.MAIN_MAX
	var key := "missing" if main < Data.MAIN_MIN else "extra"
	return "" if off <= 0 else text(key + "_one") if off == 1 else text(key) % off


static func name_of(key: String) -> String:
	return Data.deck_name(key) if Data.is_mine(key) else Shop.deck(Data.short_name(key))


## La frase del deck, con los nombres de sus cartas en el idioma del juego. En español, sin las traducciones mejoradas,
## van como en la propia carta: los de siempre son automaticos («Hombre -eater bicho»).
static func about(key: String, contents: Dictionary) -> String:
	var line := _mine(ABOUT[Data.short_name(key)])
	var language := "eng" if Assets.lang == "s" and not LauncherSettings.improved_card_texts else ""
	for id: int in contents.get("main", []):
		if "{" not in line: break
		line = line.replace("{%s}" % CardDB.name_of(id, "eng").strip_edges(), CardDB.name_of(id, language).strip_edges())
	return line
