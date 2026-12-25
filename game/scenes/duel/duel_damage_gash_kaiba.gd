extends Node2D
## El hueco que abre un ataque directo en la mesa de Kaiba (LauncherSettings.direct_look; Pen de Kaiba,
## K24; duel_field_damage_kaiba.gd): se abre de golpe, deja ver lo de debajo y se cierra solo. Es otra hoja
## con el dibujo del daño de la mesa y un solo impacto, encima de la de su mitad.

const SPOT := Vector2(294, 88)        # en su mitad de la mesa; FLOOR de duel_attack_kaiba.gd
const REACH := 70.0
const WINDOW := Vector2(342, 131)     # el trozo de maquinaria que asoma: entre dos ventiladores
const HALF := Vector2(570, 300)
const OPEN := 0.10
const HOLD := 1.45
const ENDS := 2.05
const DEEP := [2.0, 3.0]              # etapa del daño a la que llega: golpe flojo y golpe fuerte
const FAR := Vector4(0, 0, 1, 99)     # impacto o casilla que no sale nunca

var _sheet: ShaderMaterial
var _deep := 0.0
var _t := ENDS


## `like`: la hoja de esa mitad; `map`: la rotura (`broken`) o los hexagonos (`births`) de este impacto.
func _init(like: Node2D, p: int, look: String, map: Texture2D) -> void:
	transform = like.transform
	var area: ColorRect = like.get_child(0).duplicate()
	_sheet = area.material.duplicate()
	area.material = _sheet
	add_child(area)
	hide()
	if look == "system":
		_sheet.set_shader_parameter("births", map)
		return
	var blows := PackedVector4Array([Vector4(SPOT.x, SPOT.y, REACH, 1.0)])
	while blows.size() < 12: blows.append(FAR)
	_sheet.set_shader_parameter("broken", map)
	_sheet.set_shader_parameter("blows", blows)
	_sheet.set_shader_parameter("cells", PackedVector4Array([FAR, FAR, FAR, FAR]))
	_sheet.set_shader_parameter("shift", (WINDOW if p == 0 else HALF - WINDOW) - SPOT)


## `might`: 0-1.
func open(might: float) -> void:
	_deep = lerpf(DEEP[0], DEEP[1], might)
	_t = 0.0


func close() -> void:
	_t = ENDS
	hide()


func is_open() -> bool:
	return _t < ENDS


## `turns`: los ventiladores de esa mitad, si los hay.
func step(delta: float, clock: float, turns: PackedVector2Array) -> void:
	_t += delta
	visible = is_open()
	var open_ := ease(clampf(_t / OPEN, 0.0, 1.0), 0.4) * (1.0 - ease(clampf((_t - HOLD) / (ENDS - HOLD), 0.0, 1.0), 1.6))
	_sheet.set_shader_parameter("level", _deep * open_)
	_sheet.set_shader_parameter("clock", clock)
	if turns.is_empty(): return
	_sheet.set_shader_parameter("power", 1.0 + 1.8 * maxf(1.0 - _t / 0.7, 0.0))
	_sheet.set_shader_parameter("turns", turns)
