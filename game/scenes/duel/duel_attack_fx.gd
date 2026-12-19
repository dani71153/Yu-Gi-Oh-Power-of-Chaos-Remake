extends "res://scenes/duel/duel_fx_layer.gd"
## Ataque moderno (LauncherSettings.attack_style; no existe en el original; solo Yugi): la carta
## se levanta de la mesa, apunta con una flecha, embiste y vuelve a su casilla.
##
## La presentacion marca los tramos y aqui solo se dibujan:
## - objeto de batalla en estado 3: el jugador apunta;
## - "attack": ataque declarado. La carta espera en el aire mientras el motor resuelve trampas y
##   volteos; si el ataque se anula, vuelve a posarse;
## - "strike": embestida. Se encola delante de "battle_result", cuando el resultado ya es firme;
## - "battle_result": impacto. Lo destruido se rompe aqui y no repite la explosion de 0x7a.

const RED := Color(1.0, 0.13, 0.1)
const CYAN := Color(0.3, 0.85, 1.0)

const REST := {"h": 0.0, "pitch": 0.0, "scale": 1.0}
const AIM := {"h": 16.0, "pitch": 0.2, "scale": 1.0}
const HOLD := {"h": 38.0, "pitch": 0.6, "scale": 1.04}
const BURST := 0.5          # destello del impacto
const BREAK := 0.75         # trozos de una carta rota
const WALL := 0.8           # escudo de la defensa
const NOTE := 1.3           # cartel del resultado de la defensa
const GRIT := 1.1            # chispas, lascas y polvo de la mesa en un choque
const PAUSE := 0.1          # parada en el golpe
const BACK := 0.3           # regreso a la casilla

## Ataque directo: la carta sale de la mesa y crece en pantalla. [sitio, escala] al asomar, al
## esperar y en el golpe, y la inclinacion final.
const BIG := Vector2(150, 216)
const CHARGE := [
	[[Vector2(525, 440), 0.55], [Vector2(525, 425), 0.8], [Vector2(525, 205), 0.82], -0.06],
	[[Vector2(525, 170), 0.5], [Vector2(525, 240), 0.85], [Vector2(525, 345), 1.6], 0.1],
]
const RETURN := 0.45        # regreso tras un ataque directo

const TEXT := {
	"s": {"vs": "contra", "win": "Lo destruyes", "lose": "Pierdes tu carta", "tie": "Caen los dos", "hold": "La defensa aguanta", "none": "No pasa nada", "down": "Carta boca abajo"},
	"e": {"vs": "vs", "win": "You destroy it", "lose": "You lose your card", "tie": "Both are destroyed", "hold": "The defense holds", "none": "Nothing happens", "down": "Face-down card"},
	"f": {"vs": "contre", "win": "Vous la détruisez", "lose": "Vous perdez votre carte", "tie": "Les deux sont détruites", "hold": "La défense tient", "none": "Aucun effet", "down": "Carte face cachée"},
	"g": {"vs": "gegen", "win": "Du zerstörst sie", "lose": "Du verlierst deine Karte", "tie": "Beide werden zerstört", "hold": "Die Verteidigung hält", "none": "Nichts passiert", "down": "Verdeckte Karte"},
	"i": {"vs": "contro", "win": "La distruggi", "lose": "Perdi la tua carta", "tie": "Distrutte entrambe", "hold": "La difesa regge", "none": "Non succede nulla", "down": "Carta coperta"},
	"j": {"vs": "対", "win": "破壊できる", "lose": "自分が破壊される", "tie": "相打ち", "hold": "守備が耐える", "none": "変化なし", "down": "裏側のカード"},
}

var _stats: DuelCardStats
## Carta enemiga bajo el puntero: casilla de monstruo 0-4 o -1.
var hovered := Callable()
var shake: Node                    # duel_shake.gd
var direct: Node2D                 # duel_direct_fx.gd

var _mode := ""                    # "", "aim", "hold", "strike", "hit" u "home"
var _p := 0
var _zone := 0
var _object: Dictionary = {}       # el de la mesa (DuelCardTable), para saber si sigue alli
var _texture: Texture2D
var _pose := {}                    # at, h, pitch, roll, scale
var _from := {}                    # postura al empezar el tramo
var _clock := 0.0                  # del tramo
var _time := 0.0
var _defender := 1
var _target := -1                  # casilla atacada; -1 = ataque directo
var _goal := Vector2.ZERO
var _seen: Dictionary = {}         # ultimo evento atendido
var _pointed := -1                 # objetivo al apuntar
var _forecast: Array = []          # [titulo, detalle, color]
var _numbers: Array = []           # ATK y DEF del cartel de la defensa
var _tail: Array = []              # posturas anteriores en la embestida
var _streak: Array = []            # recorrido completo: [desde, hasta]
var _glow := 0.0
var _dark := 0.0

## Efectos sueltos, con su edad en segundos.
var _burst := {}                   # at, tone, size, angle, age
var _grit := {}                    # at (mesa), touch (pantalla), push, power, held, seed, age
var _breaks: Array = []            # {quad, texture, dir, age, seed}
var _wall := {}                    # at, age
var _note: Array = []              # [titulo, detalle, color, sitio, edad]


func _init() -> void:
	super()
	name = "AttackFx"


func setup(visual: Node2D, stats: DuelCardStats) -> void:
	_visual = visual
	_stats = stats
	_visual.on_break = _break_in_air
	reset()


func reset() -> void:
	_release()
	if direct != null: direct.reset()
	if _visual != null: _visual.shattered.clear()
	_burst = {}
	_grit = {}
	_wall = {}
	_breaks.clear()
	_note.clear()
	_seen = {}
	_dark = 0.0
	_refresh()


func busy() -> bool:
	return _mode != "" or not _burst.is_empty() or not _grit.is_empty() or not _wall.is_empty() or not _breaks.is_empty() or not _note.is_empty() or _dark > 0.0


# --- tramos ------------------------------------------------------------------------------------

func _process(delta: float) -> void:
	if _visual == null: return
	# Al ritmo de la simulacion, como el resto del duelo.
	delta = NativeClock.ticks(delta) / NativeClock.HZ
	_time += delta
	_watch()
	_clock += delta / (direct.pace() if direct != null else 1.0)
	if _mode != "": _move(delta)
	var dark := {"strike": 0.22, "hit": 0.22}.get(_mode, 0.0) as float
	_dark = move_toward(_dark, dark, delta * 1.6)
	_glow = move_toward(_glow, 0.0 if _mode in ["", "home"] else 1.0, delta * 6.0)
	_age(delta)
	if direct != null: direct.card = _in_front()
	if busy() or _drawn: _refresh()


func _watch() -> void:
	var battle: Dictionary = _visual._battle
	var active: Dictionary = _visual.active
	var state := int(battle["state"])
	var kind: String = active.get("mode", "")
	if kind in ["attack", "strike", "battle_result"] and not is_same(_seen, active.get("modern_tag")):
		if active.has("modern_tag"):
			_seen = active["modern_tag"]
			match kind:
				"attack": _declare(active)
				"strike": _strike(active)
				"battle_result": _impact(active)
			return
	# Carta que se salvo de la destruccion: vuelve a verse al cerrarse el combate.
	if state <= 2 and not _visual.shattered.is_empty():
		_visual.shattered.clear()
		_visual.table.revision += 1
	match _mode:
		"":
			if state == 3 and int(battle["p"]) == 0 and int(battle["zone"]) in range(5):
				if _take(0, int(battle["zone"])): _enter("aim")
		"aim":
			if state != 3 and state != 4 and state != 5 or int(battle["zone"]) != _zone: _enter("home")
		"hold":
			if state <= 2: _enter("home")
	if _mode in ["aim", "hold", "home"] and not _on_table(): _release()


func _on_table() -> bool:
	return is_same(_visual.table.field[_p][_zone], _object)


## La carta deja de dibujarse en la mesa y pasa a esta capa.
func _take(p: int, z: int) -> bool:
	var object: Dictionary = _visual.table.field[p][z]
	if object.is_empty() or int(object.get("card", -1)) < 0: return false
	if _mode != "" and is_same(object, _object): return true
	_release()
	_p = p
	_zone = z
	_object = object
	_texture = CardDB.card_texture(int(object["card"]))
	_pose = REST.merged({"at": DuelGeometry.zone(p, z), "roll": _rest_roll(), "loom": 0.0, "big_at": Vector2.ZERO, "big": 1.0})
	_visual.airborne = [object]
	_visual.table.revision += 1
	return true


func _release() -> void:
	if _visual != null and not _visual.airborne.is_empty():
		_visual.airborne.clear()
		_visual.table.revision += 1
	_mode = ""
	_object = {}
	_forecast.clear()
	_tail.clear()
	_streak.clear()
	_pointed = -1


func _enter(mode: String) -> void:
	if _mode == "" and mode == "aim": Audio.play_sfx("yugi/voice/internal/card_move.wav")
	_mode = mode
	_clock = 0.0
	_from = _pose.duplicate()
	if mode != "aim": _forecast.clear()


func _rest_roll() -> float:
	return PI if _p == 1 else 0.0


func _declare(event: Dictionary) -> void:
	if not _take(int(event["p"]), int(event["source_zone"])): return
	_defender = int(event["defender"])
	_target = int(event["target_zone"])
	_goal = DuelGeometry.zone(_defender, _target) if _target >= 0 else Vector2(525, 150 if _p == 0 else 450)
	_enter("hold")


func _strike(event: Dictionary) -> void:
	if _mode == "": _declare(event)
	if _mode == "": return
	# Los numeros del cartel se leen antes del golpe: despues la casilla puede quedar vacia.
	_numbers = []
	if _target >= 0 and bool(_visual.table.field[_defender][_target].get("defense", false)):
		var mine := _power(_p, _zone, false)
		var wall := _power(_defender, _target, true)
		if mine >= 0 and wall >= 0: _numbers = [mine, wall]
	_enter("strike")
	_tail.clear()
	_streak = [_pose["at"], float(_pose["h"])]


func _impact(event: Dictionary) -> void:
	if _mode == "": return
	var flags: Array = event.get("result_flags", [0, 0])
	var fallen := (int(flags[_p]) & 2) != 0
	var foe: Dictionary = _visual.table.field[_defender][_target] if _target >= 0 else {}
	var broken := not foe.is_empty() and (int(flags[1 - _p]) & 2) != 0
	var push := (DuelCamera.project(_goal) - DuelCamera.project(DuelGeometry.zone(_p, _zone))).normalized()
	var held := _target >= 0 and not fallen and not broken
	var touch := _lift(_goal, 8.0) if not held else _lift(_goal.lerp(DuelGeometry.zone(_p, _zone), 0.42), 34.0)
	var gap := _gap(event)
	if _target < 0:
		_impact_direct(gap, bool(event.get("final_blow", false)), push)
		return
	if shake != null: shake.clash(gap, held, push)
	_grit = {"at": _goal.lerp(DuelGeometry.zone(_p, _zone), 0.34 if held else 0.15), "touch": touch, "push": -push if held else push,
		"power": 0.3 if held else lerpf(0.45, 1.0, clampf(gap / 2000.0, 0.0, 1.0)), "held": held, "seed": randi(), "age": 0.0}
	_burst = {"at": touch, "tone": CYAN if held else Color(1, 0.5, 0.2), "size": 0.45 if held else 1.0,
		"angle": push.angle() + 1.1, "age": 0.0, "seed": randi()}
	if held:
		_wall = {"at": _goal.lerp(DuelGeometry.zone(_p, _zone), 0.34), "age": 0.0}
		if bool(foe.get("defense", false)) and _numbers.size() == 2:
			var lost: int = event.get("damage", [0, 0])[_p]
			_note = [_text("hold"), "%d %s %d" % [_numbers[0], _text("vs"), _numbers[1]] + (" · −%d LP" % lost if lost > 0 else ""), Color("7fe0ff"), _above(_goal, 118.0), 0.0]
	if broken: _shatter(_quad({"at": _goal, "roll": (PI if _defender == 1 else 0.0) + (PI / 2 if foe.get("defense", false) else 0.0)}), foe, push, _defender, _target)
	if fallen:
		_shatter(_quad(_pose), _object, -push, _p, _zone)
		_release()
	else:
		_enter("hit")
	if broken or fallen: Audio.play_sfx("yugi/voice/internal/card_attacked_brake.wav")


## Sin daño (anulado o absorbido) solo queda un destello.
func _impact_direct(damage: int, final: bool, push: Vector2) -> void:
	if damage > 0:
		if shake != null:
			shake.direct(damage, push, 2.2 if final else 1.0)
			direct.level = shake.level()
		direct.strike(_defender, final)
	else: _burst = {"at": _middle(_card_quad(_pose)), "tone": CYAN, "size": 0.6, "angle": 1.1, "age": 0.0, "seed": randi()}
	_enter("hit")


## Diferencia del choque: el daño o, contra una defensa, lo que separa las cifras.
func _gap(event: Dictionary) -> int:
	var lost: Array = event.get("damage", [0, 0])
	return maxi(maxi(int(lost[0]), int(lost[1])), absi(_numbers[0] - _numbers[1]) if _numbers.size() == 2 else 0)


func _shatter(quad: PackedVector2Array, object: Dictionary, push: Vector2, p: int, z: int) -> void:
	_breaks.append({"quad": quad, "texture": CardDB.card_texture(int(object["card"])), "dir": push, "age": 0.0, "seed": randi()})
	_visual.shattered.append([p, z, object])
	_visual.table.revision += 1


## Una trampa destruye al atacante mientras espera: se rompe donde esta. true = ya se ha dibujado.
func _break_in_air(p: int, z: int) -> bool:
	if _mode not in ["hold", "strike", "hit", "home"] or p != _p or z != _zone or not _on_table(): return false
	_shatter(_card_quad(_pose), _object, Vector2(0, -0.6), p, z)
	_release()
	return true


func _move(delta: float) -> void:
	var home := DuelGeometry.zone(_p, _zone)
	match _mode:
		"aim":
			_ease_to(AIM, home + Vector2(0, 8), delta * 14.0)
			_aim()
		"hold":
			# De pie hacia la camara y un poco atras, cogiendo impulso.
			_ease_to(HOLD, home + Vector2(0, 24 if _p == 0 else -24), delta * 11.0)
			_pose["h"] += sin(_time * 5.0) * 6.0 * delta
		"strike" when _target < 0: _charge()
		"strike":
			var t := clampf((float(_visual.frame) + _visual.between()) / maxf(float(_visual.active.get("frames", 1)), 1.0), 0.0, 1.0) if _visual.active.get("mode", "") == "strike" else 1.0
			var stop := _stop_point()
			var run := t * t
			_tail.append(_pose.duplicate())
			if _tail.size() > 14: _tail.pop_front()
			var start: Vector2 = _from["at"]
			_pose["at"] = start.lerp(stop, run) - (stop - start).normalized() * 10.0 * sin(minf(t * 3.0, 1.0) * PI) * (1.0 - t)
			_pose["h"] = lerpf(_from["h"], 34.0, run) + 14.0 * sin(run * PI)
			_pose["pitch"] = lerpf(_from["pitch"], 0.2, run)
			_pose["roll"] = lerp_angle(_from["roll"], _heading(), run * 0.9)
			_pose["scale"] = 1.06
		"hit":
			if not _tail.is_empty() and _clock > PAUSE * 0.5: _tail.pop_front()
			if _clock >= PAUSE: _enter("home")
		"home":
			if not _tail.is_empty(): _tail.pop_front()
			var t := clampf(_clock / (RETURN if float(_from["loom"]) > 0.0 else BACK), 0.0, 1.0)
			var k := t * t * (3.0 - 2.0 * t)
			_pose["at"] = (_from["at"] as Vector2).lerp(home, k)
			_pose["h"] = lerpf(_from["h"], 0.0, k) + 16.0 * sin(k * PI) * minf(float(_from["h"]) / 30.0, 1.0)
			_pose["pitch"] = lerpf(_from["pitch"], 0.0, k)
			_pose["roll"] = lerp_angle(_from["roll"], _rest_roll(), k)
			_pose["scale"] = lerpf(_from["scale"], 1.0, k)
			_pose["loom"] = float(_from["loom"]) * (1.0 - k)
			if t >= 1.0: _release()


## Sale de la mesa, espera un momento delante de la camara y se lanza.
func _charge() -> void:
	var active: Dictionary = _visual.active
	var total := float(active.get("frames", 1))
	var wait := float(_visual.DIRECT_WAIT)
	var tick := clampf(float(_visual.frame) + _visual.between(), 0.0, total) if active.get("mode", "") == "strike" else total
	var path: Array = CHARGE[_p]
	var rise := ease(minf(tick / wait, 1.0), 0.35)
	var run := clampf((tick - wait) / maxf(total - wait, 1.0), 0.0, 1.0)
	run *= run
	_pose["loom"] = smoothstep(0.0, 1.0, minf(tick / (wait * 0.6), 1.0))
	_pose["big_at"] = (path[0][0] as Vector2).lerp(path[1][0], rise).lerp(path[2][0], run)
	_pose["big"] = lerpf(lerpf(path[0][1], path[1][1], rise), path[2][1], run)
	_pose["roll"] = lerp_angle(_from["roll"], path[3], _pose["loom"])
	_tail.append(_pose.duplicate())
	if _tail.size() > 8: _tail.pop_front()


## Esquinas de la carta: en la mesa, en pantalla o a medio camino.
func _card_quad(pose: Dictionary) -> PackedVector2Array:
	var loom: float = pose.get("loom", 0.0)
	if loom <= 0.0: return _quad(pose)
	return _between(_quad(pose), Paint.quad(pose["big_at"], BIG * float(pose["big"]), pose["roll"]), loom)


## Lo que duel_direct_fx.gd debe dibujar por encima de todo.
func _in_front() -> Dictionary:
	if _mode == "" or float(_pose["loom"]) <= 0.0: return {}
	return {"p": _p, "quad": _card_quad(_pose), "texture": _texture, "tone": direct.RED if _p == 1 else _tone(int(_object["card"])),
		"trail": _tail.map(_card_quad), "rush": float(_pose["loom"])}


func _ease_to(pose: Dictionary, at: Vector2, speed: float) -> void:
	var k := 1.0 - exp(-speed)
	for key in pose: _pose[key] = lerpf(_pose[key], pose[key], k)
	_pose["at"] = (_pose["at"] as Vector2).lerp(at, k)
	_pose["roll"] = lerp_angle(_pose["roll"], _rest_roll(), k)


func _heading() -> float:
	return (_goal - DuelGeometry.zone(_p, _zone)).angle() + PI / 2


## Donde se detiene: casi encima del objetivo, o ante el escudo si la defensa va a aguantar.
func _stop_point() -> Vector2:
	var home := DuelGeometry.zone(_p, _zone)
	var flags: Array = _visual.active.get("result_flags", [0, 2])
	var survives := (int(flags[0]) & 2) == 0 and (int(flags[1]) & 2) == 0
	return _goal.lerp(home, 0.74 if survives else 0.3)


func _age(delta: float) -> void:
	if not _burst.is_empty():
		_burst["age"] += delta
		if _burst["age"] > BURST: _burst = {}
	if not _grit.is_empty():
		_grit["age"] += delta
		if _grit["age"] > GRIT: _grit = {}
	if not _wall.is_empty():
		_wall["age"] += delta
		if _wall["age"] > WALL: _wall = {}
	if not _note.is_empty():
		_note[4] += delta
		if _note[4] > NOTE: _note.clear()
	for i in range(_breaks.size() - 1, -1, -1):
		_breaks[i]["age"] += delta
		if _breaks[i]["age"] > BREAK: _breaks.remove_at(i)


# --- prevision ---------------------------------------------------------------------------------

static func _text(key: String) -> String:
	return TEXT.get(Assets.lang, TEXT["e"])[key]


func _power(p: int, z: int, defense: bool) -> int:
	var shown: Array = _stats.shown(p, z) if _stats != null else []
	return int(shown[2 if defense else 1]) if shown.size() == 3 else -1


## Solo compara los valores que se ven en la mesa: no adivina efectos, trampas ni cartas ocultas.
func _aim() -> void:
	_pointed = hovered.call() if hovered.is_valid() else -1
	_forecast.clear()
	if _pointed < 0: return
	var foe: Dictionary = _visual.table.field[1][_pointed]
	var mine := _power(0, _zone, false)
	if foe.is_empty() or mine < 0:
		_pointed = -1
		return
	if not bool(foe.get("face", false)):
		_forecast = ["%d  %s  ?" % [mine, _text("vs")], _text("down"), Color("b9aacb")]
		return
	var defense := bool(foe.get("defense", false))
	var other := _power(1, _pointed, defense)
	if other < 0: return
	var gap := mine - other
	var result := "win" if gap > 0 else "hold" if defense and gap < 0 else "none" if defense else "tie" if gap == 0 else "lose"
	var tail := ""
	if gap < 0: tail = " · %s −%d LP" % [Art.duelist_name(0), -gap]
	elif gap > 0 and not defense: tail = " · %s −%d LP" % [Art.duelist_name(1), gap]
	_forecast = ["%d  %s  %d" % [mine, _text("vs"), other], _text(result) + tail,
		Color("ffd14d") if gap > 0 else Color("7fe0ff") if defense else Color("ff8a75")]


# --- dibujo ------------------------------------------------------------------------------------

func _draw() -> void:
	if _dark > 0.0: draw_rect(Rect2(DuelGeometry.FIELD_X, 0, 570, 600), Color(0.02, 0.0, 0.05, _dark))
	if not _grit.is_empty(): _draw_dust()
	if _mode == "" or float(_pose["loom"]) > 0.0: return
	var ground := _pose.duplicate()
	ground["h"] = 0.0
	ground["pitch"] = float(_pose["pitch"]) * 0.6
	Paint.shade(self, _quad(ground), Vector2(2, 4), 0.65 * clampf(float(_pose["h"]) / 14.0, 0.0, 1.0))


func _draw_light() -> void:
	if _mode == "aim":
		for z in 5:
			if z != _pointed and not _visual.table.field[1][z].is_empty(): Paint.glow(_light, _foe_quad(1, z, 1.12), RED, 0.35 * _glow)
	if _mode != "" and float(_pose["loom"]) <= 0.0:
		var quad := _quad(_pose)
		var near := _near(_pose["at"])
		var tone := Color(RED, 0.7 * _glow * (0.9 + 0.1 * sin(_time * 7.0)))
		_blob(_light, (quad[0] + quad[2]) / 2.0, Vector2(190, 200) * near, tone)
		_blob(_light, DuelCamera.project(_pose["at"]), Vector2(150, 90) * near, tone)
	if _mode in ["strike", "hit"] and _target >= 0 and _streak.size() == 2:
		var from := _lift(_streak[0], float(_streak[1]) * 0.6)
		var to := _lift(_pose["at"], _pose["h"])
		var side := (to - from).normalized().orthogonal()
		var power := 0.75 * (1.0 if _mode == "strike" else _fade(_clock, PAUSE))
		for k in [-26, -13, 0, 13, 26]:
			var tone := RED if absi(k) > 13 else GOLD
			_blend(_light, [from + side * k * 1.6, to + side * (k + 3.5), to + side * (k - 3.5)], [Color(tone, 0), Color(tone, power), Color(tone, power)])
	if not _burst.is_empty() and _wall.is_empty():
		_rng.seed = _burst["seed"]
		var power := _fade(_burst["age"], BURST)
		var reach_out := (1.0 - power * power) * 0.5 + 0.7
		for i in 22:
			var angle := _rng.randf() * TAU
			var reach: float = _rng.randf_range(90, 210) * reach_out * _burst["size"]
			var spread := _rng.randf_range(0.02, 0.07)
			_blend(_light, [_burst["at"], _burst["at"] + Vector2.from_angle(angle - spread) * reach, _burst["at"] + Vector2.from_angle(angle + spread) * reach],
				[Color(1, 0.75, 0.35, 0.75 * power), Color(1, 0.2, 0.05, 0), Color(1, 0.2, 0.05, 0)])


func _foe_quad(p: int, z: int, grow: float) -> PackedVector2Array:
	var sideways: bool = _visual.table.field[p][z].get("defense", false)
	return _quad({"at": DuelGeometry.zone(p, z), "scale": grow, "roll": PI / 2 if sideways else 0.0})


func _draw_face() -> void:
	var loomed := _mode != "" and float(_pose["loom"]) > 0.0
	for i in (0 if loomed else _tail.size()):
		Paint.card(_face, _quad(_tail[i]), _texture, Color(1, 0.75, 0.6, 0.04 + 0.2 * float(i + 1) / _tail.size()))
	for piece in _breaks: _draw_break(piece)
	if not _grit.is_empty(): _draw_chips()
	if _mode == "aim" and _pointed >= 0: _draw_reticle(1, _pointed, _glow)
	elif _mode in ["hold", "strike"] and _target >= 0 and not _visual.table.field[_defender][_target].is_empty(): _draw_reticle(_defender, _target, _glow)
	if not _wall.is_empty(): _draw_wall(_face, 0.35)
	if _mode != "" and not loomed:
		var quad := _quad(_pose)
		var tone := GOLD if _mode in ["strike", "hit", "home"] else RED
		Paint.glow(_face, quad, tone, _glow)
		Paint.card(_face, quad, _texture)
		Paint.glow(_face, quad, tone, 0.45 * _glow)
	if _mode in ["aim", "hold"]: _draw_arrow()
	if _mode == "aim" and not _forecast.is_empty(): _draw_note(_forecast[0], _forecast[1], _forecast[2], _above(DuelGeometry.zone(1, _pointed), 96.0), _glow)
	if not _note.is_empty(): _draw_note(_note[0], _note[1], _note[2], _note[3], _fade(_note[4], NOTE, 0.75))


func _draw_note(title: String, detail: String, tone: Color, at: Vector2, alpha: float) -> void:
	var width := maxf(Art._width(Art.font(), title, 16), Art._width(Art.font(), detail, 12)) + 24.0
	# El cartel entero dentro de la mesa.
	at.x = clampf(at.x, DuelGeometry.FIELD_X + width / 2.0 + 4.0, 796.0 - width / 2.0)
	var box := Rect2(at - Vector2(width / 2.0, 0), Vector2(width, 44))
	Art.box(_face, box, Color(0.07, 0.02, 0.05, 0.94 * alpha), Color(tone, alpha), 7, 1)
	Art.label(_face, title, box.position + Vector2(width / 2.0, 14), 16, Color(CREAM, alpha), 0.5)
	Art.label(_face, detail, box.position + Vector2(width / 2.0, 32), 12, Color(tone, alpha), 0.5)


## Flecha que se curva sobre la mesa hasta el objetivo, o hasta el puntero si no hay ninguno.
func _draw_arrow() -> void:
	var from := DuelGeometry.zone(_p, _zone)
	var to := _goal
	if _mode == "aim": to = DuelGeometry.zone(1, _pointed) + Vector2(0, 8) if _pointed >= 0 else _visual.pointer
	from += (to - from).normalized() * 16.0
	var length := from.distance_to(to)
	if length < 40.0 or (_mode == "aim" and to.y > from.y + 10.0): return
	const CUT := 24
	var arc := 46.0 * clampf(length / 150.0, 0.25, 1.0)
	# Hacia la carta de enfrente se abre a un lado; si no, quedaria de canto.
	var bow := (to - from).normalized().orthogonal() * -44.0 * (1.0 - minf(absf(to.x - from.x) / 70.0, 1.0))
	var middle: Array = []
	var width: Array = []
	for i in 33:
		var t := i / 32.0
		var at := from.lerp(to, t) + bow * sin(t * PI)
		middle.append(_lift(at, 8.0 + arc * sin(pow(t, 0.8) * PI)))
		width.append(_near(at) * lerpf(8.0, 15.0, t))
		if i < CUT: _face.draw_circle(DuelCamera.project(at) + Vector2(3, 5), 5, Color(0, 0, 0, 0.1 * _glow))
	for pass_at in [[1.5, Color(0.25, 0, 0, 0.55)], [1.05, Color(0.78, 0.03, 0.04, 0.95)], [0.5, Color(1.0, 0.33, 0.22, 0.9)]]:
		_ribbon(middle, width, CUT, pass_at[0], Color(pass_at[1], pass_at[1].a * _glow))
	var tip: Vector2 = middle[32]
	var base: Vector2 = middle[CUT]
	var ahead := (tip - base).normalized()
	var side := ahead.orthogonal() * float(width[CUT]) * 2.3
	var back := base - ahead * 8.0
	for layer in [[1.2, Color(0.25, 0, 0, 0.6 * _glow)], [1.0, Color(0.86, 0.04, 0.05, _glow)]]:
		var k: float = layer[0]
		var tone: Color = layer[1]
		_blend(_face, [tip + ahead * 30.0 * (k - 1.0), back + side * k, base, back - side * k], [tone, tone, tone, tone])
	var bright := Color(1, 0.28, 0.2, _glow)
	_blend(_face, [tip - ahead * 5.0, base + side * 0.42, base + ahead * 3.0, base - side * 0.42], [Color(1, 0.5, 0.35, _glow), bright, bright, bright])


func _ribbon(middle: Array, width: Array, last: int, wide: float, color: Color) -> void:
	for i in last:
		var side_a: Vector2 = (middle[i + 1] - middle[maxi(i - 1, 0)]).normalized().orthogonal() * width[i] * wide
		var side_b: Vector2 = (middle[mini(i + 2, middle.size() - 1)] - middle[i]).normalized().orthogonal() * width[i + 1] * wide
		var a := Color(color, color.a * lerpf(0.15, 1.0, float(i) / last))
		var b := Color(color, color.a * lerpf(0.15, 1.0, float(i + 1) / last))
		_blend(_face, [middle[i] + side_a, middle[i] - side_a, middle[i + 1] - side_b, middle[i + 1] + side_b], [a, a, b, b])


func _draw_reticle(p: int, z: int, alpha: float) -> void:
	var quad := _foe_quad(p, z, 1.2 + 0.03 * sin(_time * 6.0))
	Paint.glow(_face, quad, RED, alpha)
	var middle := (quad[0] + quad[2]) / 2.0
	for i in 4:
		var corner := quad[i]
		var out := (corner - middle) * 0.1
		_face.draw_polyline(PackedVector2Array([corner + (quad[(i + 1) % 4] - corner) * 0.28 + out, corner + out, corner + (quad[(i + 3) % 4] - corner) * 0.22 + out]), Color(1, 0.85, 0.8, alpha), 3.0, true)


func _draw_break(piece: Dictionary) -> void:
	var quad: PackedVector2Array = piece["quad"]
	var texture: Texture2D = piece["texture"]
	if texture == null: return
	_rng.seed = piece["seed"]
	var t := ease(clampf(piece["age"] / BREAK, 0.0, 1.0), 0.4)
	var alpha := _fade(piece["age"], BREAK, 0.45)
	var middle := (quad[0] + quad[2]) / 2.0
	var place := func(uv: Vector2) -> Vector2: return quad[0].lerp(quad[1], uv.x).lerp(quad[3].lerp(quad[2], uv.x), uv.y)
	var heart := Vector2(_rng.randf_range(0.4, 0.6), _rng.randf_range(0.45, 0.65))
	# Trece cuñas desde un centro, cada una en tres trozos; las esquinas se recortan al borde.
	var rim: Array[Vector2] = []
	var inner: Array[Vector2] = []
	for i in 13:
		var ray := Vector2.from_angle(i * TAU / 13.0 + _rng.randf_range(-0.14, 0.14))
		rim.append((Vector2(0.5, 0.5) + ray * 0.5 / maxf(absf(ray.x), absf(ray.y))).clamp(Vector2.ZERO, Vector2.ONE))
		inner.append(heart.lerp(rim[i], _rng.randf_range(0.35, 0.6)))
	for i in 13:
		var j := (i + 1) % 13
		for shard: Array in [[heart, inner[i], inner[j]], [inner[i], rim[i], rim[j]], [inner[i], rim[j], inner[j]]]:
			var at: Vector2 = place.call((shard[0] + shard[1] + shard[2]) / 3.0)
			var away := at - middle + Vector2(_rng.randf_range(-7, 7), _rng.randf_range(-7, 7))
			var fly: Vector2 = away * t * _rng.randf_range(1.2, 3.2) + piece["dir"] * t * _rng.randf_range(14, 62) + Vector2(0, -26.0 * t * _rng.randf() + 46.0 * t * t)
			var spin := _rng.randf_range(-1.8, 1.8) * t
			var points := PackedVector2Array()
			for uv: Vector2 in shard: points.append(at + fly + ((place.call(uv) as Vector2) - at).rotated(spin))
			var tint := Color(1, 1, 1, alpha)
			_face.draw_primitive(points, PackedColorArray([tint, tint, tint]), PackedVector2Array(shard), texture)
			points.append(points[0])
			_face.draw_polyline(points, Color(1, 0.75, 0.4, 0.75 * alpha), 1.1, true)


## Panal de pie entre las dos cartas: se enciende desde el punto del golpe hacia fuera.
func _draw_wall(canvas: CanvasItem, fill: float) -> void:
	var near := _near(_wall["at"])
	var middle := _lift(_wall["at"], 30.0)
	var radius := 17.0 * near
	var wave := float(_wall["age"]) / WALL * 1.4 + 0.1
	var alpha := _fade(_wall["age"], WALL, 0.4)
	for row in range(-4, 5):
		for column in range(-5, 6):
			var off := Vector2(column * radius * 1.5, (row + 0.5 * (absi(column) % 2)) * radius * 1.732)
			var far := Vector2(off.x / (86.0 * near), off.y / (64.0 * near)).length()
			if far > 1.0 or far > wave * 2.4: continue
			var at := middle + Vector2(off.x, off.y * 0.92 + off.x * off.x * 0.0016)
			var power := clampf(1.15 - absf(far - wave) * 1.7, 0.16, 1.0) * (1.0 - far * 0.45) * alpha
			var points := PackedVector2Array()
			for i in 6: points.append(at + Vector2.from_angle(i * TAU / 6.0) * radius * 0.94 * Vector2(1, 0.92))
			canvas.draw_colored_polygon(points, Color(CYAN, fill * power))
			points.append(points[0])
			canvas.draw_polyline(points, Color(CYAN, 0.28 * power), 5.0, true)
			canvas.draw_polyline(points, Color(0.8, 0.97, 1, power), 1.5, true)


## Polvo a ras de mesa: sale en corro desde el choque, se frena y se deshace.
func _draw_dust() -> void:
	_rng.seed = _grit["seed"]
	var power: float = _grit["power"]
	var age: float = _grit["age"]
	var t := ease(age / GRIT, 0.3)
	var alpha := minf(age / 0.06, 1.0) * _fade(age, GRIT, 0.3)
	var near := _near(_grit["at"])
	for i in int(lerpf(16, 52, power)):
		var way := Vector2.from_angle(_rng.randf() * TAU)
		var reach := _rng.randf_range(22, 125) * lerpf(0.55, 1.0, power) * t
		var spot: Vector2 = _lift(_grit["at"] + way * reach + _grit["push"] * 26.0 * power * t, _rng.randf_range(0, 16) * t)
		var size := _rng.randf_range(38, 84) * near * lerpf(0.45, 1.25, t)
		var shade := _rng.randf_range(0.75, 1.0)
		_blob(self, spot, Vector2(size, size * 0.68), Color(0.78 * shade, 0.68 * shade, 0.54 * shade, _rng.randf_range(0.4, 0.75) * alpha))


## Lascas de piedra: saltan de la mesa, botan una vez y se quedan quietas antes de borrarse.
func _draw_chips() -> void:
	_rng.seed = int(_grit["seed"]) + 2
	var power: float = _grit["power"]
	var age: float = _grit["age"]
	var alpha := _fade(age, GRIT, 0.6)
	var near := _near(_grit["at"])
	for i in int(lerpf(5, 24, power)):
		var way: Vector2 = (Vector2.from_angle(_rng.randf() * TAU) + _grit["push"] * 0.7) * _rng.randf_range(70, 190) * lerpf(0.5, 1.0, power)
		var jump := _rng.randf_range(90, 230) * lerpf(0.6, 1.0, power)
		var land := 2.0 * jump / 760.0
		var fly := minf(age, land * 1.5)
		var height := jump * fly - 380.0 * fly * fly
		if age > land:
			var again := fly - land
			height = maxf(jump * 0.5 * again - 380.0 * again * again, 0.0)
		var at: Vector2 = _grit["at"] + way * (minf(fly, land) + maxf(fly - land, 0.0) * 0.4)
		var size := _rng.randf_range(2.4, 6.5) * near
		var turn := _rng.randf() * TAU + fly * _rng.randf_range(-16, 16)
		var spot := _lift(at, height)
		var shade := _rng.randf_range(0.5, 0.95)
		_face.draw_circle(DuelCamera.project(at) + Vector2(1, 1.5), size * 0.7, Color(0, 0, 0, 0.35 * alpha))
		var edge := [spot + Vector2.from_angle(turn) * size, spot + Vector2.from_angle(turn + 2.0) * size * 0.8, spot + Vector2.from_angle(turn + 4.1) * size * 0.95]
		var dark := Color(0.4 * shade, 0.34 * shade, 0.3 * shade, alpha)
		_blend(_face, edge, [Color(0.86 * shade, 0.76 * shade, 0.6 * shade, alpha), dark, dark])


## Chispas con estela, en abanico hacia donde va el golpe; caen y se apagan.
func _draw_sparks() -> void:
	_rng.seed = int(_grit["seed"]) + 3
	var power: float = _grit["power"]
	var age: float = _grit["age"]
	var heading: float = (_grit["push"] as Vector2).angle()
	for i in int(lerpf(20, 70, power)):
		var speed := _rng.randf_range(200, 900) * lerpf(0.6, 1.0, power)
		var velocity := Vector2.from_angle(heading + _rng.randfn(0.0, 0.95)) * speed + Vector2(0, -90)
		var life := _rng.randf_range(0.35, 1.0)
		var wide := _rng.randf_range(1.2, 2.6)
		var cold: bool = _grit["held"] and _rng.randf() < 0.6
		if age >= life: continue
		var left := 1.0 - age / life
		var head := _flight(velocity, age)
		var tail := _flight(velocity, maxf(age - 0.07, 0.0))
		var side := (head - tail).normalized().orthogonal() * wide
		var tone := CYAN if cold else Color(1.0, lerpf(0.3, 0.8, left), lerpf(0.05, 0.4, left))
		_blend(_shine, [tail, head + side, head - side], [Color(tone, 0), Color(tone, minf(left * 1.6, 1.0)), Color(tone, minf(left * 1.6, 1.0))])
		_blob(_shine, head, Vector2.ONE * wide * 8.0, Color(tone, 0.6 * left))
		_shine.draw_circle(head, wide * 0.6, Color(1, 0.96, 0.85, left))


func _flight(velocity: Vector2, t: float) -> Vector2:
	return _grit["touch"] + velocity * (1.0 - exp(-3.2 * t)) / 3.2 + Vector2(0, 260.0 * t * t)


func _draw_shine() -> void:
	if not _wall.is_empty(): _draw_wall(_shine, 0.2)
	if not _grit.is_empty(): _draw_sparks()
	if _burst.is_empty(): return
	var age := float(_burst["age"]) / BURST
	var power := 1.0 - age
	var at: Vector2 = _burst["at"]
	var tone: Color = _burst["tone"]
	var size: float = _burst["size"] * (0.75 + 0.35 * ease(age, 0.3)) * (0.4 + 0.6 * power)
	_blob(_shine, at, Vector2(230, 210) * size, Color(tone, 0.8 * power))
	_blob(_shine, at, Vector2(95, 85) * size, Color(1, 0.95, 0.85, power))
	for ray in [[_burst["angle"], 1.0], [_burst["angle"] + 1.35, 0.55]]:
		var reach := Vector2.from_angle(ray[0]) * 165.0 * size * float(ray[1])
		var side := reach.orthogonal().normalized() * 6.0 * size * power
		for way in [1.0, -1.0]:
			_blend(_shine, [at + side, at - side, at + reach * way], [Color(1, 0.95, 0.8, power), Color(1, 0.95, 0.8, power), Color(tone, 0)])
	_rng.seed = int(_burst["seed"]) + 1
	for i in 46:
		var spot := at + Vector2.from_angle(_rng.randf() * TAU) * _rng.randf_range(18, 150) * float(_burst["size"]) * ease(age, 0.35)
		_blob(_shine, spot, Vector2.ONE * _rng.randf_range(5, 14), Color(tone if not _wall.is_empty() else GOLD, 0.8 * power))
		_shine.draw_circle(spot, _rng.randf_range(0.6, 1.7), Color(1, 0.97, 0.9, power))
