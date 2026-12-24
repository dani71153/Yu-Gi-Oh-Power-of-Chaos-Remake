extends Node2D
## Color de atributo (LauncherSettings.attribute_glow; no existe en el original; solo Yugi): la
## casilla de cada monstruo boca arriba se enciende con su atributo al invocarlo o voltearlo.
## Va en la mesa, debajo del daño y de las cartas, en las coordenadas del campo (570x600).

const Shade = preload("res://scenes/duel/duel_attribute_glow.gdshader")
const AREA := Vector2(200, 220)
const BURST := 0.9
const OUT := 0.45

## Por jugador y casilla: {node, material, object, kind, power, burst}.
var _cells := []
var _clock := 0.0
var _started := false              # lo que ya estaba en la mesa se enciende sin destello


func _init() -> void:
	name = "AttributeGlow"


func _ready() -> void:
	for p in 2:
		_cells.append([])
		for z in 5:
			var node := ColorRect.new()
			node.mouse_filter = Control.MOUSE_FILTER_IGNORE
			node.size = AREA
			# Centro de la casilla dibujada; la carta va 8 px mas cerca del centro de la mesa.
			node.position = Vector2(DuelGeometry.zone(p, z).x - DuelGeometry.FIELD_X, 360 if p == 0 else 240) - AREA / 2.0
			var material := ShaderMaterial.new()
			material.shader = Shade
			material.set_shader_parameter("area", AREA)
			material.set_shader_parameter("shade", 0.72 if LauncherSettings.field == "original" else 0.0)
			material.set_shader_parameter("numbers", 1.0 if p == 0 else -1.0)
			node.material = material
			node.visible = false
			add_child(node)
			_cells[p].append({"node": node, "material": material, "object": {}, "kind": 0, "power": 0.0, "burst": 1.0})


func reset() -> void:
	_started = false
	for side: Array in _cells:
		for cell: Dictionary in side:
			cell.merge({"object": {}, "kind": 0, "power": 0.0, "burst": 1.0}, true)
			cell["node"].visible = false


## Compara la mesa que se ve con lo encendido. Una carta boca abajo no enseña nada.
func watch(duel: Duel, visual: Node2D) -> void:
	for p in _cells.size():
		for z in 5:
			var cell: Dictionary = _cells[p][z]
			var object: Dictionary = visual.table.field[p][z]
			# En pleno giro o cambio de posicion conserva su luz; en vuelo aun no ha llegado.
			if object.has("moving"):
				if not is_same(object, cell["object"]): _turn_off(cell)
				continue
			if object.is_empty() or not bool(object.get("face", false)) or int(object.get("card", -1)) < 0 or visual._shattered_at(p, z) or visual._taken_at(p, z) or _arriving(visual.active, p, z):
				_turn_off(cell)
				continue
			var kind := _attribute(duel, p, z, int(object["card"]))
			if is_same(object, cell["object"]) and kind == cell["kind"]: continue
			cell["object"] = object
			cell["kind"] = kind
			if kind == 0: continue
			cell["burst"] = 0.0 if _started else 1.0
			cell["material"].set_shader_parameter("kind", kind)
	_started = true


## Una invocacion especial con su propia capa (Kaiba): la carta aun baja por el portal.
static func _arriving(active: Dictionary, p: int, z: int) -> bool:
	return active.has("special_tag") and int(active["p"]) & 1 == p and int(active.get("zone", 0)) == z


func _turn_off(cell: Dictionary) -> void:
	cell["object"] = {}
	cell["kind"] = 0


## El actual del motor (un equipo puede cambiarlo); el de la carta si la memoria ya va por delante.
static func _attribute(duel: Duel, p: int, z: int, card: int) -> int:
	var index := duel.f401ad0(card) & 0xfff
	if (duel.m.u16(DuelMem.zone(p, z)) & 0xfff) != index: return (duel.f401a20(index) >> 29) & 7
	var help := duel.help_index
	var value: int = duel.f545e70(p, z)
	duel.help_index = help
	return value & 7


func _process(delta: float) -> void:
	_clock = fmod(_clock + delta, 600.0)
	for side: Array in _cells:
		for cell: Dictionary in side:
			var on: bool = cell["kind"] != 0
			cell["power"] = move_toward(cell["power"], 1.0 if on else 0.0, delta / (0.2 if on else OUT))
			cell["burst"] = minf(cell["burst"] + delta / BURST, 1.0)
			var node: ColorRect = cell["node"]
			node.visible = cell["power"] > 0.0
			if not node.visible: continue
			var material: ShaderMaterial = cell["material"]
			material.set_shader_parameter("power", cell["power"])
			material.set_shader_parameter("burst", cell["burst"])
			material.set_shader_parameter("clock", _clock)
