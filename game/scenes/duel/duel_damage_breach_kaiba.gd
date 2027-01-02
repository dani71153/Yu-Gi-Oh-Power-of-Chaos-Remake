extends Node2D
## El hueco que abre un golpe en la mesa de Kaiba en 3D: un ataque directo o uno fuerte en el combate. El suelo
## revienta donde cae, se ve la maquinaria en marcha y las planchas vuelven solas a su sitio. Es otra hoja de
## duel_damage_pit_kaiba.gdshader con un solo impacto, encima de la de su mitad. En la mesa plana, el hueco es
## duel_damage_gash_kaiba.gd.

const Pit := preload("res://scenes/duel/duel_damage_pit_kaiba.gd")
const SPOT := Vector2(294, 88)        # donde cae un ataque directo, en su mitad; FLOOR de duel_attack_kaiba.gd
const OPEN := 0.22
const HOLD := 1.55
const ENDS := 2.35
const FALLEN := 0.62                  # segundos de caida que se desandan al cerrarse
const DEEP := [1.35, 2.5]             # etapa a la que llega: golpe flojo y golpe fuerte
const INSET := 34.0                   # cuanto se aparta del borde del suelo

var _sheet: ShaderMaterial
var _p: int
var _deep := 0.0
var _t := ENDS


## `like`: la hoja de esa mitad; `map`: la rotura de un golpe suelto.
func _init(like: Node2D, p: int, map: Texture2D) -> void:
	transform = like.transform
	_p = p
	var area: ColorRect = like.get_child(0).duplicate()
	_sheet = area.material.duplicate()
	_sheet.set_shader_parameter("ground", _sheet.get_shader_parameter("broken"))
	_sheet.set_shader_parameter("ground_spot", Pit.SHEET)
	_sheet.set_shader_parameter("broken", map)
	_sheet.set_shader_parameter("lone", true)
	_sheet.set_shader_parameter("cells", PackedVector4Array([Pit.NEVER, Pit.NEVER, Pit.NEVER, Pit.NEVER]))
	area.material = _sheet
	add_child(area)
	hide()


## `might`: 0-1; `at`: en la mitad de la mesa de ese jugador.
func open(might: float, at := SPOT) -> void:
	# Lejos del borde: el marco no se rompe.
	var play := Rect2(Pit.half(_p, Vector2(Pit.PLAY.x, Pit.PLAY.y)), Vector2.ZERO).grow_individual(Pit.PLAY.z, Pit.PLAY.w, Pit.PLAY.z, Pit.PLAY.w).grow(-INSET)
	at = at.clamp(Vector2(play.position.x, INSET), play.end)
	_deep = lerpf(DEEP[0], DEEP[1], might)
	_t = 0.0
	var blows := PackedVector4Array([Vector4(at.x, at.y, Pit.BLOW_REACH, 1.0)])
	while blows.size() < 12: blows.append(Pit.NEVER)
	_sheet.set_shader_parameter("blows", blows)
	_sheet.set_shader_parameter("spot", Vector4(at.x, at.y, Pit.BLOW, Pit.BLOW))


func close() -> void:
	_t = ENDS
	hide()


func is_open() -> bool:
	return _t < ENDS


## `turns`: lo que lleva girado cada maquina; `level`: como esta ya esa mitad.
func step(delta: float, clock: float, turns: PackedVector2Array, level: float) -> void:
	_t += delta
	visible = is_open()
	# Al cerrarse se desanda la caida: las planchas suben y encajan.
	var since := _t if _t < HOLD else FALLEN * (1.0 - smoothstep(0.0, 1.0, (_t - HOLD) / (ENDS - HOLD)))
	_sheet.set_shader_parameter("level", _deep * (1.0 - pow(1.0 - clampf(since / OPEN, 0.0, 1.0), 3.0)))
	_sheet.set_shader_parameter("drop", Vector4(0.0, _deep, since, OPEN))
	_sheet.set_shader_parameter("seal", smoothstep(HOLD, HOLD + 0.2, _t))
	_sheet.set_shader_parameter("clock", clock)
	_sheet.set_shader_parameter("power", 1.0 + 1.8 * maxf(1.0 - _t / 0.7, 0.0))
	_sheet.set_shader_parameter("turns", turns)
	_sheet.set_shader_parameter("ground_level", level)
