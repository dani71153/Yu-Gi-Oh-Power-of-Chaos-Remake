extends RefCounted
## Los ventiladores que se ven por los huecos de la mesa de Kaiba («Blindaje roto»; duel_field_damage_kaiba.gd).
## Giran, pero la maquinaria esta rota: se traban de golpe, tiemblan contra lo que los sujeta, saltan una o
## dos aspas y se sueltan. Cuanto peor esta la mesa, mas a menudo. Las aspas las pinta el shader.

const CELLS := [92, 3, 108, 5, 50, 21, 112, 53, 54, 55, 100, 116, 57, 13, 103, 29]   # los da tools/field_damage_kaiba.gd
const GRID := 120                        # 15 x 8 modulos
const BLADE := TAU / 7
const SPIN := [6.5, 12.0]                # radianes por segundo
const STEP := 0.05                       # tope por fotograma: un tiron largo no los hace saltar

var turns := PackedVector2Array()        # por modulo: angulo y cuanto roza (0-1)
var _fans: Array[Dictionary] = []
var _rng := RandomNumberGenerator.new()


## La maquinaria de las mesas en 3D (duel_damage_pit_kaiba.gd) trae sus modulos y a que paso va cada uno.
func _init(cells := CELLS, grid := GRID, paces := []) -> void:
	_rng.randomize()
	turns.resize(grid)
	for i in cells.size():
		var pace: float = paces[i] if i < paces.size() else 1.0
		var top := _rng.randf_range(SPIN[0], SPIN[1]) * pace
		_fans.append({"cell": cells[i], "pace": pace, "angle": _rng.randf() * TAU, "top": top, "speed": top, "left": _rng.randf_range(0.6, 4.0), "stuck": 0.0, "rub": 0.0, "hops": 0})


## Un golpe fuerte los traba a todos a la vez.
func jolt() -> void:
	for fan: Dictionary in _fans: _jam(fan, _rng.randf_range(0.5, 1.5))


func _jam(fan: Dictionary, time: float) -> void:
	fan.merge({"stuck": time, "speed": 0.0, "rub": 1.0, "hops": _rng.randi_range(0, 3)}, true)


## `level`: etapa del daño, 1-4.
func step(delta: float, level: float) -> void:
	delta = minf(delta, STEP)
	for fan: Dictionary in _fans:
		var shake := 0.0
		if fan["stuck"] > 0.0:
			fan["stuck"] -= delta
			# El motor sigue empujando: tiembla mas al trabarse y justo antes de soltarse.
			shake = 0.055 * sqrt(fan["pace"]) * sin(fan["stuck"] * 97.0) * (0.35 + 0.65 * fan["rub"])
			fan["rub"] = move_toward(fan["rub"], 0.25, delta * 2.2)
			if fan["hops"] > 0 and _rng.randf() < delta * 3.5:
				fan["hops"] -= 1
				fan["rub"] = 1.0
				fan["speed"] = _rng.randf_range(0.6, 1.4) * BLADE / 0.09 * fan["pace"]   # se le escapa un aspa y vuelve a clavarse
			fan["speed"] = move_toward(fan["speed"], 0.0, delta * 120.0)
			if fan["stuck"] <= 0.0:
				fan["speed"] = fan["top"] * 0.3
				fan["left"] = _rng.randf_range(0.5, 5.5) / maxf(level, 1.0)
		else:
			fan["rub"] = move_toward(fan["rub"], 0.0, delta * 3.0)
			fan["speed"] = move_toward(fan["speed"], fan["top"] * (1.0 - 0.12 * level) * (1.0 + 0.10 * sin(fan["angle"])), delta * 14.0)
			fan["left"] -= delta
			if fan["left"] <= 0.0: _jam(fan, _rng.randf_range(0.2, 0.55 + 0.35 * level))
		fan["angle"] = fposmod(fan["angle"] + fan["speed"] * delta, TAU)
		turns[fan["cell"]] = Vector2(fan["angle"] + shake, fan["rub"])
