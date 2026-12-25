extends "res://scenes/duel/duel_spell_fx.gd"
## Activacion de magias y trampas en el juego de Kaiba (Pen de Kaiba, K13). LauncherSettings.spell_look:
## "projector" escanea la casilla, construye la carta linea a linea y la deshace en cubos;
## "circuit" manda corriente por los canales de la mesa y la carta sube como un chip.
## Las trampas son siempre una alerta roja: aviso, fallo de señal y marco. Sin cadenas. Con
## LauncherSettings.trap_look "cell" (Pen, K14) no pasan por el centro: crecen sobre su casilla.
##
## Dark Hole y Trap Hole se dibujan aqui (Pen, K17); Mirror Force, en duel_turrets_kaiba.gd (K18); las cinco grandes, en
## duel_spell_stars_kaiba.gd; las nueve sueltas, en duel_spell_tricks_kaiba.gd; Stop Defense y Block
## Attack, en duel_spell_families_kaiba.gd, con las demas familias. El resto de cartas (barridos,
## negaciones, control, mano, continuas...), en duel_spell_exclusive_kaiba.gd (K16). Los monstruos con
## efecto, en duel_monster_machines_kaiba.gd (K23).

const Digital := preload("res://scenes/duel/duel_digital.gd")
const KaibaStars := preload("res://scenes/duel/duel_spell_stars_kaiba.gd")
const KaibaTricks := preload("res://scenes/duel/duel_spell_tricks_kaiba.gd")
const KaibaFamilies := preload("res://scenes/duel/duel_spell_families_kaiba.gd")
const KaibaMonsters := preload("res://scenes/duel/duel_monster_machines_kaiba.gd")
const KaibaExclusive := preload("res://scenes/duel/duel_spell_exclusive_kaiba.gd")
const Turrets := preload("res://scenes/duel/duel_turrets_kaiba.gd")
const VOID := Color(0.55, 0.35, 1.0)
const LONG := 50                   # tics de la entera y de la corta
const BRIEF := 18
const IN_CELL := 34                # trampa entera sin salir de su casilla
const HEART := Vector2(525, 296)   # centro de la carta grande
const WIDTH := 174.0
const NEGATE := 960                # Negate Attack: su escudo para el golpe
const SHIELD := 1.0
const ANTI := 1022                 # Anti Raigeki
const DEFENSE := 20                # Mirror Force entera: tics de mas para el radar y las miras
const ENGINE_WAIT := 15.0          # tics del motor entre la activacion y la primera carta rota
const ENGINE_GAP := 7.0            # y entre una y otra

var look := "projector"
var trap_look := "center"
var _staying := false              # la que se activa es una trampa que se queda en su casilla
var turrets: Node2D                # Mirror Force
var exclusive: Node2D              # las maquinas de K16
var _holo: Node2D
var _swell := 0.0                  # el agujero crece mientras traga
var _shield := {}                  # {middle, near, age}


func _init() -> void:
	super()
	_holo = _layer(_draw_holo, false)
	_holo.material = Digital.light_material()
	move_child(_holo, _shine.get_index())
	turrets = Turrets.new()
	turrets.z_index = 0
	add_child(turrets)
	exclusive = KaibaExclusive.new()
	add_child(exclusive)


func _star_layer() -> Node2D:
	return KaibaStars.new()


func _family_layer() -> Node2D:
	return KaibaFamilies.new()


func _trick_layer() -> Node2D:
	return KaibaTricks.new()


func _monster_layer() -> Node2D:
	return KaibaMonsters.new()


func setup(visual: Node2D) -> void:
	exclusive._visual = visual
	exclusive.tempo = tempo
	for crew: Node2D in [exclusive, monsters]:
		crew.families = families
		crew.attack = attack
		crew.style = style
	exclusive.peers = [monsters]
	monsters.peers = [exclusive]
	visual.on_portrait = monsters.before_portrait
	super(visual)


func reset() -> void:
	_shield = {}
	turrets.reset()
	exclusive.reset()
	_swell = 0.0
	super()


func idles() -> bool:
	return monsters.idles()


func busy() -> bool:
	return super() or not _shield.is_empty() or exclusive.busy()


func skip() -> bool:
	if not super(): return false
	exclusive.hurry()
	return true


func _notice(event: Dictionary) -> int:
	if event["mode"] == "chain_disable": _silence(int(event.get("p", 0)) & 1, clampi(int(event.get("zone", 0)), 0, 10))
	var ticks: int = exclusive.notice(event)
	return ticks if ticks > 0 else super(event)


## Una carta negada deja lo que estuviera haciendo.
func _silence(p: int, z: int) -> void:
	var object: Dictionary = _visual.table.field[p][z]
	for layer: Node2D in [stars, tricks]:
		if is_same(layer._it.get("object"), object): layer.reset()
	if is_same(families._it.get("object"), object): families._drop()
	if is_same(_effect.get("object"), object): _effect = {}


func _refresh() -> void:
	super()
	_holo.queue_redraw()


func _process(delta: float) -> void:
	_swell = move_toward(_swell, 0.0 if _falling.is_empty() else 1.0, delta * tempo * 3.0) if not _hole.is_empty() else 0.0
	if not _shield.is_empty():
		_shield["age"] += NativeClock.ticks(delta) / NativeClock.HZ * tempo / SHIELD
		if _shield["age"] > 1.0: _shield = {}
	super(delta)
	turrets.advance(NativeClock.ticks(delta) / NativeClock.HZ * tempo, _wall)


func _activate(event: Dictionary, z: int, trap: bool) -> int:
	_staying = trap and trap_look == "cell"
	# Anti Raigeki se lleva la tormenta: sus marcas no tapan la carta que se activa.
	if int(event.get("card", -1)) == ANTI: stars.reset()
	var known := _seen.has(int(event.get("card", -1)))
	var ticks := super(event, z, trap)
	if ticks > 0: exclusive.call_up(int(event["card"]), int(event.get("p", 0)) & 1, z, ticks > AGAIN, 1.0 if style == "full" or (style == "auto" and not known) else 2.0)
	if ticks > 0 and _effect.get("kind", "") == "mirror" and float(_effect["speed"]) <= 1.0: ticks += _paced(DEFENSE)
	return ticks


func _span_of(full: bool) -> int:
	return (IN_CELL if _staying else LONG) if full else BRIEF


## Trampa entera que crece sobre su casilla.
func _in_cell() -> bool:
	return _staying and _act.get("trap", false) and _act.get("full", false)


func _veil() -> float:
	return 0.5 if _in_cell() else super()


func _cue() -> float:
	return 0.74 if _act.get("full", false) else 0.6


func _accent(trap: bool) -> Color:
	return Digital.ALERT if trap else Digital.CYAN


func _begin_effect() -> void:
	super()
	if int(_act["object"].get("card", -1)) == NEGATE and not _act.get("shielded", false):
		_act["shielded"] = true
		_raise_shield()


## El panal corta el paso entre el atacante, que espera en el aire, y su objetivo.
func _raise_shield() -> void:
	var foe := 1 - int(_act["p"])
	var battle: Dictionary = _visual._battle
	if int(battle["state"]) < 3 or int(battle["p"]) != foe or int(battle["zone"]) not in range(5): return
	var at := DuelGeometry.zone(foe, int(battle["zone"])).lerp(Vector2(525, 300), 0.35)
	at.y = 300.0
	_shield = {"middle": _lift(at, 26.0), "near": _near(at), "age": 0.0}


# --- tramos de la activacion -------------------------------------------------------------------

static func _span(u: float, from: float, to: float) -> float:
	return smoothstep(from, to, u)


func _cell_quad() -> PackedVector2Array:
	return _quad(_rest(_act["p"], _act["z"], {}))


## La carta en el aire: de su casilla al centro. Con "circuit" y las trampas, tambien la vuelta.
func _raised() -> PackedVector2Array:
	var u: float = _act["u"]
	if not _act["full"]: return _lifted()
	if _in_cell(): return _grown()
	var from := _quad({"at": _rest(_act["p"], _act["z"], {})["at"], "h": 16.0, "roll": 0.0 if _act["p"] == 0 else PI})
	# El rival activa del reves: al subir se endereza para que se lea.
	if _act["p"] == 1: from = PackedVector2Array([from[2], from[3], from[0], from[1]])
	var up := _span(u, 0.12, 0.42)
	if _returns(): up *= 1.0 - _span(u, 0.76, 0.98)
	return _between(from, Digital.facing(HEART, WIDTH), up)


## Crece un poco sobre la casilla y vuelve. La del rival se endereza mientras falla la señal.
func _grown() -> PackedVector2Array:
	var u: float = _act["u"]
	var back := _span(u, 0.74, 0.98)
	var up := _span(u, 0.12, 0.40) * (1.0 - back)
	var rest := _rest(_act["p"], _act["z"], {})
	var roll := float(rest["roll"]) * (back if u > 0.5 else 1.0 - _span(u, 0.14, 0.34))
	return _quad({"at": rest["at"], "h": 26.0 * up, "scale": 1.0 + 0.36 * up, "roll": roll})


func _returns() -> bool:
	return _act["trap"] or look == "circuit"


## 0-1: parte de arriba que aun es luz.
func _unbuilt() -> float:
	var u: float = _act["u"]
	if not _act["full"]: return 1.0 - _span(u, 0.06, 0.5)
	return 1.0 - _span(u, 0.16, 0.44) if look == "projector" else 0.0


## Fuerza del marco que rodea la carta grande.
func _framed() -> float:
	var u: float = _act["u"]
	return _span(u, 0.38, 0.48) * (1.0 - _span(u, 0.70, 0.78)) if _act["full"] else 0.0


func _airborne() -> float:
	var u: float = _act["u"]
	return _span(u, 0.06, 0.14) if _act["full"] else 1.0


# --- dibujo ------------------------------------------------------------------------------------

func _draw_act_light(power: float) -> void:
	var u: float = _act["u"]
	var at := Digital.cell(_act["p"], _act["z"])
	var tone := _accent(_act["trap"])
	_blob(_light, _spot(at), Vector2(230, 170), Color(tone, 0.4 * power))
	if _act["held"] and _act["full"]: _blob(_light, _middle(_raised()), Vector2(520, 560) * _framed() * (0.45 if _in_cell() else 1.0), Color(tone, 0.42 * _framed()))
	if _act["trap"]: _draw_warning(at, u, power)
	elif look == "circuit": _draw_traces(at, u, power)
	else: _draw_projector(at, u, power)


## Esquinas que se abren sobre la casilla y una raya que la recorre.
func _draw_projector(at: Vector2, u: float, power: float) -> void:
	var open := ease(clampf(u / 0.16, 0.0, 1.0), 0.4)
	Digital.lit_cell(_light, at, Digital.CYAN, power * open, 0.34)
	var stay := power * (1.0 - _span(u, 0.55, 0.75)) * (1.0 if _act["full"] else 0.7)
	for i in 3 if _act["full"] else 1: _corners(at, 1.06 + 0.13 * i * open, 11.0 * i * open, Color(Digital.CYAN.lightened(0.3), stay * (1.0 - 0.28 * i)))
	if not _act["full"]: return
	var sweep := clampf(u / 0.18, 0.0, 1.0)
	if sweep < 1.0:
		var y := lerpf(45.0, -45.0, sweep)
		Digital.neon(_light, PackedVector2Array([_spot(at + Vector2(-34, y)), _spot(at + Vector2(34, y))]), Color(1, 1, 1, power), 2.0)
	if _act["held"]: _cone(at, _raised(), Digital.CYAN, _airborne() * (1.0 - _span(u, 0.72, 0.8)) * power)


## Haz de luz de la casilla a la carta.
func _cone(at: Vector2, q: PackedVector2Array, tone: Color, power: float) -> void:
	if power <= 0.0: return
	var left := _spot(at + Vector2(-30, 0))
	var right := _spot(at + Vector2(30, 0))
	var near := Color(tone, 0.34 * power)
	var far := Color(tone, 0.12 * power)
	_blend(_light, [q[3], q[2], right, left], [far, far, near, near])
	for i in 9: _light.draw_line(q[3].lerp(q[2], i / 8.0), left.lerp(right, i / 8.0), Color(tone, 0.3 * power), 0.9, true)


func _corners(at: Vector2, grow: float, height: float, color: Color) -> void:
	var a := 34.0 * grow
	var b := 45.0 * grow
	for way: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
		var tip := at + way * Vector2(a, b)
		Digital.neon(_light, PackedVector2Array([_lift(tip - Vector2(way.x * 10.0, 0), height), _lift(tip, height), _lift(tip - Vector2(0, way.y * 10.0), height)]), color, 1.7)


## Corriente por los canales: sale al activarse y al final corre de nuevo y se apaga.
func _draw_traces(at: Vector2, u: float, power: float) -> void:
	Digital.lit_cell(_light, at, Digital.CYAN, power, 0.34 + 0.4 * _span(u, 0.76, 0.9))
	var full: bool = _act["full"]
	var out := clampf(u / (0.3 if full else 0.6), 0.0, 1.0)
	var back := _span(u, 0.74, 1.0) if full else 0.0
	for path: Array in _paths(int(_act["p"]), int(_act["z"])):
		Digital.trace(_light, path, 0.0, out * (1.0 if full else 0.6), Digital.CYAN, power * (1.0 - 0.75 * _span(u, 0.42, 0.52) * (1.0 - back)))
		if back > 0.0 and back < 1.0: Digital.trace(_light, path, back - 0.35, back, Color.WHITE, power)
	if back > 0.0:
		var flash := sin(back * PI) * power
		for p in 2:
			for z in 5: Digital.neon(_light, Digital.closed(Digital.octagon(Digital.cell(p, z), 1.02)), Color(Digital.CYAN, 0.75 * flash), 1.2)
	if _act["held"] and full: _wires(at, _raised(), power * _airborne())


## Hilos en escalon de la casilla al borde de abajo de la carta.
func _wires(at: Vector2, q: PackedVector2Array, power: float) -> void:
	for i in 8:
		var f := 0.08 + 0.84 * i / 7.0
		var a := q[3].lerp(q[2], f)
		var b := _spot(at + Vector2(-28.0 + 56.0 * f, -6))
		var mid := (a.y + b.y) / 2.0
		Digital.neon(_light, PackedVector2Array([a, Vector2(a.x, mid - 5.0), Vector2(b.x, mid + 5.0), b]), Color(Digital.CYAN, 0.6 * power), 1.2)


## Recorridos por los canales de la mesa desde una casilla de magias o la de campo.
static func _paths(p: int, z: int) -> Array:
	var out: Array = []
	if z == 10:
		for lane: Array in [[-14.0, 406.0, 408.0], [0.0, 410.0, 564.0], [14.0, 414.0, 720.0]]:
			out.append([Vector2(324, 360.0 + lane[0]), Vector2(330, 360.0 + lane[0]), Vector2(330, lane[1]), Vector2(lane[2], lane[1]), Vector2(lane[2], 505 if lane[2] < 700.0 else 250)])
		out.append([Vector2(324, 346), Vector2(330, 346), Vector2(330, 250)])
	else:
		var x := DuelGeometry.zone(0, z).x
		var left := maxf(x - 117.0, 330.0)
		var right := minf(x + 117.0, 720.0)
		out = [[Vector2(x - 22, 415), Vector2(x - 22, 406), Vector2(330, 406), Vector2(330, 250), Vector2(345, 250)],
			[Vector2(x - 8, 415), Vector2(x - 8, 410), Vector2(left, 410), Vector2(left, 306)],
			[Vector2(x + 8, 415), Vector2(x + 8, 410), Vector2(right, 410), Vector2(right, 306)],
			[Vector2(x + 22, 415), Vector2(x + 22, 406), Vector2(720, 406), Vector2(720, 250), Vector2(705, 250)],
			[Vector2(x - 34, 460), Vector2(left, 460), Vector2(left, 505)],
			[Vector2(x + 34, 460), Vector2(right, 460), Vector2(right, 505)]]
	if p == 0: return out
	# Las casillas del rival van en espejo.
	return out.map(func(path: Array) -> Array: return path.map(func(at: Vector2) -> Vector2: return Vector2(1050, 600) - at))


## Trampa: franjas de aviso, esquinas que cierran la casilla y raya de lectura.
func _draw_warning(at: Vector2, u: float, power: float) -> void:
	var tone := Digital.ALERT
	var blink := 0.75 + 0.25 * sin(_time * 24.0) * (1.0 - _span(u, 0.2, 0.3))
	Digital.lit_cell(_light, at, tone, power, (0.22 + 0.3 * _span(u, 0.14, 0.3)) * blink)
	var stay := power * (1.0 - _span(u, 0.5, 0.72))
	# Se cierran sobre la carta, al reves que las de la magia.
	var shut := 1.0 - ease(clampf(u / 0.14, 0.0, 1.0), 0.4)
	for i in 3 if _act["full"] else 1: _corners(at, 1.05 + 0.13 * i + 0.5 * shut, 12.0 * i, Color(tone.lightened(0.15), stay * (1.0 - 0.28 * i)))
	var march := fposmod(_time * 1.6, 1.0) * 9.0
	for side: float in [-1.0, 1.0]:
		for i in 7:
			var x := -34.0 + i * 9.0 + march
			if x > 26.0: continue
			var y := side * 54.0
			_light.draw_colored_polygon(PackedVector2Array([_spot(at + Vector2(x, y + 4)), _spot(at + Vector2(x + 4.5, y + 4)), _spot(at + Vector2(x + 9, y - 4)), _spot(at + Vector2(x + 4.5, y - 4))]), Color(tone, 0.9 * stay * blink))
	var sweep := clampf(u / 0.16, 0.0, 1.0)
	if sweep < 1.0: Digital.neon(_light, PackedVector2Array([_spot(at + Vector2(-34, lerpf(-45, 45, sweep))), _spot(at + Vector2(34, lerpf(-45, 45, sweep)))]), Color(1, 1, 1, power), 2.0)
	if _act["held"] and _act["full"] and not _in_cell(): _cone(at, _raised(), tone, 0.8 * _airborne() * (1.0 - _span(u, 0.7, 0.8)) * power)


func _draw_act_face(power: float) -> void:
	var u: float = _act["u"]
	var full: bool = _act["full"]
	var rest := _cell_quad()
	var early := bool(_act["trap"]) and u < 0.2
	if full or early: Digital.slice(_face, rest, _card_texture(0, false) if early else _act["texture"], 0.0, 1.0, Color.WHITE if early or u < 0.14 else Color(0.62, 0.82, 0.92) if not _act["trap"] else Color(0.95, 0.6, 0.68))
	else: Paint.shade(_face, rest, Vector2(3, 6), 0.5)
	if full and _airborne() <= 0.0: return
	var q := _raised()
	var alpha := _airborne()
	if _framed() > 0.0: Paint.shade(_face, q, Vector2(4, 8), 0.7 * _framed())
	if _act["trap"]:
		_draw_trap_card(q, u, alpha)
		return
	if look == "projector" and full and u > 0.72:
		var k := (u - 0.72) / 0.28
		Digital.crumble(_face, q, _act["texture"], k * 1.02, 31, _middle(rest), Digital.CYAN)
		return
	var s := _unbuilt()
	Digital.slice(_face, q, _act["texture"], 0.0, s, Color(0.05, 0.12, 0.2, 0.55 * alpha))
	Digital.slice(_face, q, _act["texture"], s, 1.0, Color(1, 1, 1, alpha))
	Paint.glow(_face, q, Digital.CYAN, 0.75 * power * alpha)


## De dorso a cara entre fallos de señal: bandas corridas y colores separados.
func _draw_trap_card(q: PackedVector2Array, u: float, alpha: float) -> void:
	var full: bool = _act["full"]
	var noise := (1.0 - _span(u, 0.34, 0.46)) if full else 1.0 - _span(u, 0.2, 0.45)
	var turned := _span(u, 0.14, 0.4) if full else _span(u, 0.05, 0.35)
	if noise <= 0.0:
		Digital.slice(_face, q, _act["texture"], 0.0, 1.0)
		Paint.glow(_face, q, Digital.ALERT, 0.8)
		return
	var back := _card_texture(0, false)
	_rng.seed = 40 + int(_time * 22.0)
	var from := 0.0
	var wide := q[0].distance_to(q[1])
	while from < 1.0:
		var to := minf(from + _rng.randf_range(0.035, 0.13), 1.0)
		var push := Vector2(_rng.randfn(0.0, 0.07) * wide * noise if _rng.randf() < 0.6 else 0.0, 0)
		var texture: Texture2D = _act["texture"] if _rng.randf() < turned else back
		Digital.slice(_face, q, texture, from, to, Color(1, 1, 1, alpha), push)
		if push != Vector2.ZERO:
			for way: float in [-1.0, 1.0]:
				var a := Digital.spot(q, 0.5 + way * 0.54, from) + push
				var size := Vector2(way * wide * _rng.randf_range(0.05, 0.24) * noise, 2.4)
				_face.draw_rect(Rect2(a, size).abs(), Color(Digital.ALERT if way < 0.0 else Digital.CYAN, 0.9 * alpha))
		from = to
	Paint.glow(_face, q, Digital.ALERT, 0.8 * alpha)


## Parte de la carta que aun es solo luz.
func _draw_holo() -> void:
	if not _act.get("held", false) or _airborne() <= 0.0: return
	var q := _raised()
	var alpha := _airborne()
	if _act["trap"]:
		var noise := 1.0 - _span(_act["u"], 0.34, 0.46)
		if noise > 0.0:
			for way: float in [-1.0, 1.0]: Digital.slice(_holo, q, _act["texture"], 0.0, 1.0, Color(Digital.ALERT if way < 0.0 else Digital.CYAN, 0.45 * noise * alpha), Vector2(6.0 * way * noise, 0))
		return
	var s := _unbuilt()
	if s > 0.0: Digital.slice(_holo, q, _act["texture"], 0.0, s, Color(Digital.CYAN, alpha))


func _draw_act_shine(power: float) -> void:
	if not _act["held"]: return
	var u: float = _act["u"]
	var q := _raised()
	var s := _unbuilt()
	if not _act["trap"] and s > 0.0 and s < 1.0: Digital.scanner(_shine, q, s, Digital.CYAN, _airborne() * power)
	var frame := _framed()
	if _act["full"] and look == "circuit" and not _act["trap"]:
		var pins := _airborne() * (1.0 - _span(u, 0.8, 0.95))
		Digital.pins(_shine, q, Color(Digital.CYAN, 0.9 * pins), 9, 0.055 * q[0].distance_to(q[1]) + 5.0)
		if frame > 0.0: _draw_lines(q, frame)
	if frame <= 0.0:
		if not _act["full"]: Digital.brackets(_shine, q, Color(1, 1, 1, 0.8 * power * (1.0 - _span(u, 0.7, 0.95))), 1.4, 0.2, 0.1)
		return
	var middle := _middle(q)
	var grown := 0.86 + 0.14 * frame
	if _act["trap"]:
		_draw_alert(middle, (q[0].distance_to(q[2]) * 0.62 if _in_cell() else 163.0) * grown, frame, 0.5 if _in_cell() else 1.0)
		Digital.brackets(_shine, q, Color(1, 1, 1, frame), 1.6 if _in_cell() else 2.2)
	elif look == "projector":
		Digital.dial(_shine, middle, 157.0 * grown, _time * 0.9, Color(Digital.CYAN, 0.9 * frame))
		Digital.brackets(_shine, q, Color(1, 1, 1, frame), 2.2)
		var pass_by := fposmod(_time * 0.8, 1.0)
		_shine.draw_line(Digital.spot(q, 0, pass_by), Digital.spot(q, 1, pass_by), Color(Digital.ICE, 0.5 * frame), 1.6, true)


## Hexagono de alerta con franjas en marcha; `fine` adelgaza las franjas.
func _draw_alert(at: Vector2, radius: float, power: float, fine := 1.0) -> void:
	var tone := Color(Digital.ALERT, power)
	Digital.neon(_shine, Digital.hexagon(at, radius), tone, 2.0)
	Digital.neon(_shine, Digital.hexagon(at, radius * 1.09), Color(tone, 0.6 * power), 1.0)
	var rim := Digital.hexagon(at, radius * 1.045)
	var march := fposmod(_time * 1.4, 1.0)
	for side in 6:
		var a := rim[side]
		var ahead := (rim[side + 1] - a)
		var out := ((a + rim[side + 1]) / 2.0 - at).normalized()
		var way := ahead.normalized()
		for i in 9:
			var at_side := a + ahead * (0.3 + 0.4 * (i + march) / 9.0)
			_shine.draw_colored_polygon(PackedVector2Array([at_side - out * 5.0 * fine, at_side + (way * 3.6 - out * 5.0) * fine, at_side + (out * 5.0 + way * 8.0) * fine, at_side + (out * 5.0 + way * 4.4) * fine]), Color(tone, 0.85 * power * sin(PI * (i + march + 0.3) / 9.6)))


## Lineas de circuito de las patillas a los bordes de la mesa, con pulsos.
func _draw_lines(q: PackedVector2Array, power: float) -> void:
	for i in 9:
		var v := 0.08 + 0.84 * i / 8.0
		var spread := (i - 4) * 8.6
		for side: Array in [[-0.03, -1.0, 306.0], [1.03, 1.0, 752.0]]:
			var way: float = side[1]
			var at := Digital.spot(q, side[0], v) + Vector2(way * 14.0, 0)
			var knee := at + Vector2(way * (22.0 + absf(i - 4) * 7.0), 0)
			var turn := knee + Vector2(way * absf(spread), spread)
			var end := Vector2(side[2], turn.y)
			var reach := lerpf(turn.x, end.x, power)
			Digital.neon(_shine, PackedVector2Array([at, knee, turn, Vector2(reach, turn.y)]), Color(Digital.CYAN, 0.6 * power), 1.2)
			var run := fposmod(_time * 1.5 + i * 0.37, 1.0)
			var pulse := lerpf(turn.x, reach, run)
			_shine.draw_line(Vector2(pulse, turn.y), Vector2(lerpf(turn.x, reach, minf(run + 0.16, 1.0)), turn.y), Color(1, 1, 1, power), 2.2, true)


## La mesa tarda un fotograma en volver a dibujar la carta soltada: mientras, la tapa esta.
func _draw_face() -> void:
	super()
	if not _hole.is_empty(): _draw_core()
	if _act.is_empty() or _act["held"] or float(_act["u"]) < 1.0 or float(_act["age"]) > 0.05: return
	var object: Dictionary = _act["object"]
	if is_same(_visual.table.field[_act["p"]][_act["z"]], object) and not object.has("moving"): Paint.card(_face, _cell_quad(), _act["texture"])


func _draw_shine() -> void:
	super()
	_draw_hole_shut()
	for it: Dictionary in _pits: _draw_pit_shine(it)
	if _shield.is_empty(): return
	var age: float = _shield["age"]
	Digital.comb(_shine, _shield["middle"], _shield["near"], age, Digital.ALERT)
	var hit := _fade(age, 0.45)
	_blob(_shine, _shield["middle"], Vector2(150, 110) * (0.6 + 0.4 * hit), Color(1.0, 0.8, 0.86, 0.9 * hit))


# --- Agujero Oscuro: la rejilla de la mesa se hunde ----------------------------------------------

func _draw_under() -> void:
	pass


## Punto de la mesa, hundido hacia el centro.
func _sunk(at: Vector2, deep: float) -> Vector2:
	var far := at.distance_to(CENTER)
	var k := 1.0 / (1.0 + pow(far / 72.0, 2.0))
	return _lift(CENTER + (at - CENTER) * (1.0 - 0.35 * k * maxf(1.0 - far / 235.0, 0.0)), -deep * k)


func _draw_hole_light() -> void:
	var open: float = smoothstep(0.0, 1.0, _hole["open"])
	var reach := 235.0 * open
	var deep := (30.0 + 40.0 * _swell) * open
	if reach < 20.0: return
	_blob(_light, _spot(CENTER), Vector2(520, 400) * open, Color(VOID, 0.22 * open))
	var tone := Color(VOID, 0.42 * open)
	for axis in 2:
		for i in 25:
			var side := (i - 12) * 18.0
			var run := PackedVector2Array()
			for k in 40:
				var along := (k - 19.5) * 12.0
				var at := CENTER + (Vector2(side, along) if axis == 0 else Vector2(along, side))
				var far := at.distance_to(CENTER)
				var inside := far < reach and far > 24.0 and absf(at.x - CENTER.x) < 196.0 and absf(at.y - CENTER.y) < 212.0
				if inside: run.append(_sunk(at, deep))
				if (not inside or k == 39) and run.size() > 1:
					_light.draw_polyline(run, Color(tone, 0.16 * open), 3.4, true)
					_light.draw_polyline(run, tone, 0.9, true)
				if not inside: run.clear()


func _draw_swallowed(it: Dictionary) -> void:
	var age: float = it["age"]
	var pose: Dictionary = (it["pose"] as Dictionary).duplicate()
	pose["h"] = 10.0 * smoothstep(0.0, 0.15, age)
	pose["at"] = (pose["at"] as Vector2).lerp(CENTER, 0.16 * smoothstep(0.0, 0.6, age))
	Digital.crumble(_face, _quad(pose), it["texture"], age, 60 + int(pose["at"].x), _lift(CENTER, -24.0), VOID)


## El hueco negro con su borde: va encima de los cubos que se traga.
func _draw_core() -> void:
	var open: float = smoothstep(0.0, 1.0, _hole["open"])
	var radius := (17.0 + 15.0 * _swell) * open
	if radius < 1.0: return
	var at := _lift(CENTER, -20.0 * open)
	var rim := PackedVector2Array()
	for i in 49: rim.append(at + Vector2.from_angle(i * TAU / 48.0) * radius * Vector2(1.0, 0.72))
	_blob(_face, at, Vector2(radius, radius) * 5.0, Color(VOID, 0.6 * open))
	_rng.seed = 12
	for ring in 4:
		var far := radius * (1.12 + 0.2 * ring)
		for i in 7:
			var from := _rng.randf() * TAU + _time * (3.4 - 0.6 * ring)
			var arc := PackedVector2Array()
			for k in 9: arc.append(at + Vector2.from_angle(from + k * 0.07) * far * Vector2(1.0, 0.72))
			_face.draw_polyline(arc, Color(VOID.lightened(0.55 if i % 3 > 0 else 0.9), (0.95 - 0.2 * ring) * open), 2.2 - 0.4 * ring, true)
	_face.draw_colored_polygon(rim.slice(0, 48), Color(0.0, 0.0, 0.015, open))
	Digital.neon(_face, rim, Color(1, 1, 1, open), 1.4)


func _draw_hole_shut() -> void:
	if _hole.is_empty() or not _hole["closing"]: return
	var shut := sin(clampf(float(_hole["open"]), 0.0, 1.0) * PI)
	var at := _spot(CENTER)
	_shine.draw_line(at - Vector2(190, 0) * shut, at + Vector2(190, 0) * shut, Color(Digital.ICE, shut), 2.0, true)
	Digital.rays(_shine, at, 40, 18.0, 150.0 * shut, VOID.lightened(0.3), 5, shut)
	for i in 3: _ring(_shine, CENTER, (60.0 + 38.0 * i) * (1.4 - 0.4 * float(_hole["open"])), Color(VOID, (0.8 - 0.2 * i) * shut), 1.3)


# --- Trap Hole: la casilla se abre en dos hojas sobre un pozo de rejilla ------------------------

func _pit_open(age: float) -> float:
	return smoothstep(0.24, 0.4, age) * (1.0 - smoothstep(0.76, 0.92, age))


func _draw_pit(it: Dictionary) -> void:
	var age: float = it["age"]
	var at := Vector2((it["at"] as Vector2).x, 240.0 if (it["at"] as Vector2).y < 300.0 else 360.0)
	var open := _pit_open(age)
	var tone := Digital.ALERT
	var alpha := 1.0 - smoothstep(0.9, 1.0, age)
	if open > 0.01:
		var wide := 33.0 * open
		var levels: Array = []
		for k: float in [1.0, 0.8, 0.64, 0.51, 0.41, 0.33, 0.26]:
			var level := PackedVector2Array()
			for v: Vector2 in [Vector2(-wide, -44), Vector2(wide, -44), Vector2(wide, 44), Vector2(-wide, 44)]: level.append(_spot(at + Vector2(0, 6.0 * (1.0 - k)) + v * k))
			levels.append(level)
		Paint.fill(_face, levels[0], Color(0.01, 0.0, 0.015))
		for i in levels.size(): Digital.neon(_face, Digital.closed(levels[i]), Color(tone, 1.0 - 0.13 * i), 1.3 - 0.1 * i)
		for i in 4:
			for part: float in [0.0, 0.33, 0.66]:
				var line := PackedVector2Array()
				for level: PackedVector2Array in levels: line.append(level[i].lerp(level[(i + 1) % 4], part))
				_face.draw_polyline(line, Color(tone, 0.75 if part == 0.0 else 0.4), 0.9, true)
		_blob(_face, _spot(at + Vector2(0, 5)), Vector2(34, 44) * open, Color(tone, 0.8))
	_draw_dropped(it, at, open)
	if open > 0.01:
		# Cantos de acero de las dos hojas.
		for side: float in [-1.0, 1.0]:
			var x := side * 33.0 * open
			Paint.fill(_face, PackedVector2Array([_spot(at + Vector2(x, -44)), _spot(at + Vector2(x + side * 7.0, -44)), _spot(at + Vector2(x + side * 7.0, 44)), _spot(at + Vector2(x, 44))]), Color(0.42, 0.48, 0.55))
			_face.draw_line(_spot(at + Vector2(x, -44)), _spot(at + Vector2(x, 44)), Color.WHITE, 1.1, true)
			for i in 8: _face.draw_line(_spot(at + Vector2(x + side, -42 + i * 11)), _spot(at + Vector2(x + side * 6.0, -37 + i * 11)), Color(1.0, 0.8, 0.3), 1.3, true)
	else: Digital.lit_cell(_face, at, tone, alpha, 0.2)
	var seen := smoothstep(0.0, 0.06, age) * (1.0 - smoothstep(0.24, 0.32, age))
	if seen > 0.0: Digital.caption(_face, "ATK %d" % int(CardDB.by_id(int(it["card"])).get("atk", 0)), _spot(at) - Vector2(0, 52), 15, Color(tone.lightened(0.45), seen))


## El monstruo aguanta el aviso, pierde el suelo y cae girando por el pozo.
func _draw_dropped(it: Dictionary, at: Vector2, _open: float) -> void:
	var age: float = it["age"]
	var fall := clampf((age - 0.36) / 0.38, 0.0, 1.0)
	if fall >= 1.0: return
	var deep := fall * fall
	var pose: Dictionary = (it["pose"] as Dictionary).duplicate()
	pose["at"] = (pose["at"] as Vector2).lerp(at + Vector2(0, 5), minf(fall * 2.0, 1.0))
	pose["scale"] = lerpf(1.0, 0.12, ease(fall, 0.7))
	pose["roll"] = float(pose["roll"]) + 1.7 * deep
	pose["h"] = 6.0 * sin(clampf((age - 0.22) / 0.18, 0.0, 1.0) * PI)
	var q := _quad(pose)
	var shade := 1.0 - 0.75 * deep
	Paint.card(_face, q, it["texture"], Color(shade, shade * 0.9, shade * 0.95, 1.0 - smoothstep(0.88, 1.0, fall)))
	if fall > 0.0: Digital.neon(_face, Digital.closed(q), Color(Digital.ALERT, 1.0 - fall), 1.2)


func _draw_pit_shine(it: Dictionary) -> void:
	var age: float = it["age"]
	var at := Vector2((it["at"] as Vector2).x, 240.0 if (it["at"] as Vector2).y < 300.0 else 360.0)
	var tone := Digital.ALERT
	var seen := smoothstep(0.0, 0.06, age) * (1.0 - smoothstep(0.24, 0.32, age))
	if seen > 0.0:
		var from := Digital.cell(it["from"][0], it["from"][1])
		var way := 1.0 if int(it["from"][0]) == 0 else -1.0
		Digital.trace(_shine, [from - Vector2(0, 46 * way), Vector2(from.x, 300), Vector2(at.x, 300), at + Vector2(0, 46 * way)], 0.0, clampf(age / 0.14, 0.0, 1.0), tone, seen)
		for corner: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
			var tip := at + corner * Vector2(39, 51)
			Digital.neon(_shine, PackedVector2Array([_spot(tip - Vector2(corner.x * 11.0, 0)), _spot(tip), _spot(tip - Vector2(0, corner.y * 11.0))]), Color(tone.lightened(0.2), seen), 1.7)
		Digital.neon(_shine, PackedVector2Array([_spot(at + Vector2(0, -48)), _spot(at + Vector2(0, 48))]), Color(1, 1, 1, seen * smoothstep(0.1, 0.2, age)), 1.3)
	var middle := _spot(at)
	_rng.seed = it["seed"]
	var rush := smoothstep(0.32, 0.4, age) * (1.0 - smoothstep(0.7, 0.8, age))
	for i in 14:
		var x := (i - 6.5) * 4.8
		var life := fposmod(_rng.randf() + _time * 2.4, 1.0)
		var tall := _rng.randf_range(16, 42)
		_shine.draw_line(middle + Vector2(x, 8.0 - 70.0 * life), middle + Vector2(x, 8.0 - 70.0 * life - tall), Color(tone.lightened(0.3 if i % 3 > 0 else 0.9), rush * sin(life * PI)), 1.1, true)
	var shut := clampf((age - 0.8) / 0.2, 0.0, 1.0)
	if shut <= 0.0: return
	var loose := Digital.Batch.new()
	var colors := Digital.palette(it["texture"])
	for i in 46:
		var up := _rng.randf_range(10, 62)
		loose.cube(middle + Vector2(_rng.randfn(0.0, 11.0), -up * ease(shut, 0.4)), _rng.randf_range(1.2, 3.0) * (1.0 - 0.6 * shut), Color(colors[_rng.randi() % colors.size()], 1.0 - shut))
	loose.flush(_shine)
	_ring(_shine, at, 24.0 + 46.0 * ease(shut, 0.4), Color(tone, 1.0 - shut), 1.4)


# --- Mirror Force: las torretas las dibuja duel_turrets_kaiba.gd ---------------------------------

## Suben las torretas. Los que caen son los monstruos en ataque, en el orden de sus casillas.
func _open_wall() -> void:
	super()
	var foe := 1 - int(_wall["p"])
	var battle: Dictionary = _visual._battle
	var victims: Array = []
	for z in 5:
		var object: Dictionary = _visual.table.field[foe][z]
		if int(object.get("card", -1)) < 0 or bool(object.get("defense", false)) or _visual._shattered_at(foe, z) or _visual._taken_at(foe, z): continue
		victims.append([DuelGeometry.zone(foe, z), int(battle["state"]) >= 3 and int(battle["p"]) == foe and int(battle["zone"]) == z])
	var speed: float = _wall["speed"]
	var pace := tempo * speed / NativeClock.HZ
	var wait := 0.0
	if not _act.is_empty(): wait = (1.0 - maxf(float(_act["u"]), 0.0)) * float(_act["span"]) + (_paced(DEFENSE) if speed <= 1.0 else 0)
	turrets.raise(_wall, victims, (wait + ENGINE_WAIT) * pace, ENGINE_GAP * pace, speed > 1.0)


func _take_down(p: int, z: int) -> int:
	var gone: int = exclusive.fell(p, z)
	if gone > 0: return gone
	var shots := _beams.size()
	var taken := super(p, z)
	if _beams.size() > shots: turrets.fire(DuelGeometry.zone(p, z))
	return taken


func _draw_wall() -> void:
	pass


func _draw_beams() -> void:
	pass
