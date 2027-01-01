extends Node
## Peso de los monstruos (LauncherSettings.slam_force, en %; no existe en el original; Yugi y Kaiba): al llegar
## uno boca arriba a su casilla la mesa tiembla segun su nivel y su ATK, como si la carta cayera con
## fuerza. Los debiles no la mueven; los que van boca abajo tampoco, para no delatarlos.

const TOP_LEVEL := 8.0
const TOP_ATK := 3000.0
const CURVE := 1.7                 # cuanto se reserva el temblor para los grandes
const LIGHTEST := 0.06             # por debajo no se nota: mejor nada
const JUST_NOW := 1.5              # una capa ya dio el golpe y despues llega la carta a la mesa

var shake: Node                    # duel_shake.gd
var hop: Node2D                    # duel_card_hop.gd, o null
var landed := Callable()           # (jugador, casilla, peso 0-1): lo que haga el campo (duel_relief_alive_kaiba.gd)
var _cells := [[{}, {}, {}, {}, {}], [{}, {}, {}, {}, {}]]
var _given := {}                   # golpes dados por las capas: [p, z] -> momento
var _dropped := {}                 # carta soltada con el raton: ya dio su golpe y el juego aun no la coloca
var _clock := 0.0
var _started := false              # lo que ya estaba en la mesa no cae


func _process(delta: float) -> void:
	_clock += delta


func reset() -> void:
	_started = false
	_given = {}
	_dropped = {}
	if hop != null: hop.stop()


## Compara la mesa con la de antes: una carta nueva, quieta y a la vista en su casilla acaba de caer.
func watch(visual: Node2D) -> void:
	for p in 2:
		for z in 5:
			var object: Dictionary = visual.table.field[p][z]
			if is_same(object, _cells[p][z]) or object.has("moving") or visual.aloft(object): continue
			if not object.is_empty() and visual.hides(DuelGeometry.zone(p, z)): continue
			var before := int(_cells[p][z].get("card", -1))
			_cells[p][z] = object
			if not _started or not bool(object.get("face", false)) or int(object.get("card", -1)) in [-1, before]: continue
			if _dropped.get("z", -1) == z and p == 0 and _dropped["card"] == int(object["card"]):
				_dropped = {}
				continue
			if _clock - float(_given.get([p, z], -JUST_NOW)) >= JUST_NOW: land(int(object["card"]), p, z)
	_started = true


## Golpe que marca una capa de animacion (sacrificio y fusion), en su momento justo.
func hit(p: int, z: int, card: int, face: bool) -> void:
	_given[[p, z]] = _clock
	if face: land(card, p, z)


## Una carta soltada con el raton toca la mesa: el golpe va con ella, sin esperar al juego.
func drop(z: int, card: int) -> void:
	_dropped = {"z": z, "card": card}
	land(card, 0, z)


## La carta soltada no se quedo en la mesa: cuando llegue de verdad volvera a golpear.
func undrop() -> void:
	_dropped = {}


func land(card: int, p: int, z: int) -> void:
	var power := weight(card)
	if hop != null: hop.jump(p, z, power, LauncherSettings.slam_force / 100.0)
	if power >= LIGHTEST: shake.land(power)
	if landed.is_valid(): landed.call(p, z, power)


## De 0 a 1, mitad por nivel y mitad por ATK.
static func weight(card: int) -> float:
	var data: Dictionary = CardDB.by_id(card)
	var level := clampf((float(data.get("level", 0)) - 1.0) / (TOP_LEVEL - 1.0), 0.0, 1.0)
	return pow((level + clampf(float(data.get("atk", 0)) / TOP_ATK, 0.0, 1.0)) / 2.0, CURVE)
