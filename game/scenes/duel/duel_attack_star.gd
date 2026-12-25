extends "res://scenes/duel/duel_monster_flips.gd"
## Ataques propios de los monstruos (LauncherSettings.monster_attacks; no existe en el original;
## Yugi y Kaiba, con el ataque moderno). La dirige duel_attack_fx.gd, que es su padre.
##
## Completo: la carta se queda en su casilla y ataca la figura recortada de su ilustracion. Corto:
## la carta embiste como siempre y solo cambia el golpe. El resultado ya es firme cuando la figura
## sale; antes, mientras se apunta o el motor resuelve trampas, solo asoma su sombra.
##
## Pasos de `_it`: "shade" (sombra), "fly" (embestida de la figura), "lunge" (embiste la carta),
## "blow" (golpe) y "leave" (se retira). Los golpes por familias los añade duel_attack_families.gd.

const STARS := {83: ["reap", RIPPLE]}
const CHARGE := 14                  # tics de la embestida de la figura
const CHARGE_DIRECT := 18
const SPAN := [0.85, 0.6]           # segundos de la carta partida: completo y corto
const LINGER := 0.42                # la figura se queda tras el golpe
const RETREAT := 0.34               # y vuelve a su carta
const SMOKE := Color(0.17, 0.1, 0.26, 0.6)
## Ataque directo de cada lado: sitio del tajo, su tamaño, sitio de la figura y su tamaño.
const LOOM := [[Vector2(525, 150), 2.0, Vector2(588, 205), 290.0], [Vector2(512, 420), 2.7, Vector2(592, 330), 400.0]]
const DUSK := Color(0.55, 0.4, 0.8)     # la figura mientras es sombra
const EYES := [Vector2(-0.035, -0.1), Vector2(0.03, -0.093)]

var style := "auto"                 # "auto", "full", "short" u "off"
var _shown := {}                    # cartas que ya atacaron enteras en este duelo


func _init() -> void:
	super()
	name = "AttackStar"


func attach(visual: Node2D) -> void:
	_visual = visual
	reset()


func reset() -> void:
	_it = {}
	_shown.clear()
	_refresh()


func busy() -> bool:
	return not _it.is_empty()


## Segundos desde el impacto hasta que su golpe llega a donde apunta (el cristal en el directo).
func hit_delay() -> float:
	return 0.0


## Esta carta tiene golpe propio.
func marks(card: int) -> bool:
	return style != "off" and _kind_of(card) != ""


## Figura o familia de una carta; "" = ataque de siempre.
func _kind_of(card: int) -> String:
	return STARS[card][0] if STARS.has(card) else ""


func _tone_of(card: int) -> Color:
	return STARS[card][1]


## Su golpe levanta lascas de la mesa.
func gritty(_card: int) -> bool:
	return false


## Y esta vez sale su figura.
func leads(card: int) -> bool:
	return STARS.has(card) and (style == "full" or (style == "auto" and not _shown.has(card)))


## Tics de la embestida; 0 = la de siempre.
func ticks(card: int, target: int) -> int:
	if leads(card): return CHARGE if target >= 0 else CHARGE_DIRECT
	return 0


## Ataca desde su casilla: la carta solo se levanta y el golpe viaja.
func ranged(_card: int) -> bool:
	return false


## Embiste pero se para antes de tapar al rival: el golpe se ve sobre la carta entera.
func melee(_card: int) -> bool:
	return false


# --- pasos, los marca duel_attack_fx.gd --------------------------------------------------------

func _call(p: int, z: int, card: int, full: bool) -> void:
	_it = {"kind": _kind_of(card), "tone": _tone_of(card), "card": card, "texture": CardDB.card_texture(card), "p": p, "z": z,
		"at": DuelGeometry.zone(p, z), "full": full, "seed": randi(), "step": "shade", "power": 0.0, "f": 0.0, "go": -1.0}


func shade(p: int, z: int, card: int) -> void:
	if _it.get("step", "") == "shade" and int(_it["p"]) == p and int(_it["z"]) == z: return
	_call(p, z, card, true)


## `prey`: el golpe, en pantalla; `near`: tamaño de la mesa alli.
func fly(p: int, z: int, card: int, prey: Vector2, near: float, direct: bool) -> void:
	shade(p, z, card)
	_it.merge({"step": "fly", "prey": prey, "near": near, "direct": direct}, true)
	_shown[card] = true


## `how`: "cut" (destruye), "held" (la defensa aguanta), "lost" (pierde) o "direct".
func blow(how: String, p: int, z: int, card: int, prey: Vector2, near: float) -> void:
	if _it.get("step", "") not in ["fly", "lunge"]: _call(p, z, card, false)
	_it.merge({"step": "blow", "how": how, "hit": prey, "near": near, "go": 0.0}, true)
	if not _it.has("direct"): _it["direct"] = how == "direct"
	if _it["direct"]:
		_it["hit"] = LOOM[p][0]
		_it["near"] = LOOM[p][1]


## La carta que se parte. `fallen`: el atacante cae a la vez.
func sever(quad: PackedVector2Array, card: int, fallen: bool) -> void:
	_it["rest"] = quad
	_it["front"] = CardDB.card_texture(card)
	_it["grey"] = _drained(_it["front"])
	_it["halves"] = _split(quad, SLASH)
	_it["seed"] = randi()
	_it["fallen"] = fallen


## La carta embiste: el golpe propio llega al chocar.
func lunge(p: int, z: int, card: int, prey: Vector2, near: float, direct: bool) -> void:
	_call(p, z, card, false)
	_it.merge({"step": "lunge", "prey": prey, "near": near, "direct": direct}, true)


## No hay golpe: el ataque se anulo o una trampa rompio la carta.
func leave() -> void:
	if _it.get("step", "") == "lunge": _it = {}
	elif _it.get("step", "") in ["shade", "fly"]: _it["step"] = "leave"


func _process(delta: float) -> void:
	if _visual == null: return
	if not _it.is_empty(): _advance_star(NativeClock.ticks(delta) / NativeClock.HZ)
	if busy() or _drawn: _refresh()


func _advance_star(delta: float) -> void:
	_time += delta
	match str(_it["step"]):
		"shade": _it["power"] = move_toward(_it["power"], 1.0, delta * 5.0)
		"fly", "lunge":
			var active: Dictionary = _visual.active
			_it["f"] = clampf(_tick() / maxf(float(active.get("frames", 1)), 1.0), float(_it["f"]), 1.0) if active.get("mode", "") == "strike" else 1.0
		"blow":
			_it["go"] += delta / (attack.direct.pace() if attack != null and attack.direct != null else 1.0)
			if float(_it["go"]) > _ending(): _it = {}
		"leave":
			_it["power"] = float(_it["power"]) - delta * 5.0
			if float(_it["power"]) <= 0.0: _it = {}
	# La sombra asoma por detras de la carta; la figura y el golpe van por encima de todo.
	z_index = 1 if _it.get("step", "") in ["fly", "lunge", "blow"] else 0
	# En el ataque directo el golpe va sobre la carta grande y el cristal (duel_direct_fx.gd, z 95).
	var over: bool = _it.get("direct", false) and _it.get("step", "") == "blow"
	_shine.z_as_relative = not over
	_shine.z_index = 96 if over else 0


## Cuando acaba el golpe, en segundos.
func _ending() -> float:
	return maxf(LINGER + RETREAT if _it["full"] else 0.4, _span() if _it.has("rest") else 0.0)


func _span() -> float:
	return SPAN[0 if _it["full"] else 1]


# --- figura ------------------------------------------------------------------------------------

## Sitio y tamaño de la figura: asomada en su carta y ante el rival.
func _perch() -> Array:
	var near := _near(_it["at"])
	return [_spot(_it["at"]) + Vector2(34, -64) * near, 138.0 * near]


func _stand() -> Array:
	if _it["direct"]: return [LOOM[_it["p"]][2], LOOM[_it["p"]][3]]
	var near: float = _it["near"]
	var prey: Vector2 = _it["prey"]
	# En un ataque directo a la mesa (Kaiba) la figura es mas grande: que no la corte el borde.
	var top := 70.0 * maxf(near, 1.0) + 30.0 if attack != null and attack.on_floor() else 70.0
	return [Vector2(prey.x + 20.0 * near, maxf(prey.y - 54.0 * near, top)), 167.0 * near]


func _draw_shade() -> void:
	var power := smoothstep(0.0, 1.0, float(_it["power"]))
	var perch := _perch()
	var size: float = perch[1]
	var at: Vector2 = perch[0] + Vector2(0, 26.0 * (1.0 - power) + 2.0 * sin(_time * 3.0))
	_cutout(_it["kind"], at, Vector2(size, size) * (0.8 + 0.2 * power), 0.0, Color(DUSK, 0.95 * power))
	for eye: Vector2 in EYES: _blob(_face, at + eye * size, Vector2(9, 6), Color(0.6, 0.98, 1.0, power * (0.75 + 0.25 * sin(_time * 6.0))))


func _draw_flight() -> void:
	var f: float = _it["f"]
	var perch := _perch()
	var stand := _stand()
	var born := smoothstep(0.0, 0.3, f)
	_dust(perch[0], Vector2(48, 40), f, 14, 40, SMOKE)
	for k in range(2, -1, -1):
		var go := smoothstep(0.0, 0.62, maxf(f - 0.07 * k, 0.0))
		var wind := smoothstep(0.6, 0.95, f)
		var size := lerpf(perch[1], stand[1], go)
		var at := (perch[0] as Vector2).lerp(stand[0], go) + Vector2(30.0 * sin(go * PI), -12.0 * wind * size / 167.0)
		if k > 0 and go >= 1.0: continue
		_cutout(_it["kind"], at, Vector2(size, size), 0.12 * sin(go * PI) - 0.35 * wind, Color(DUSK.lerp(Color.WHITE, born), [1.0, 0.3, 0.15][k] * lerpf(0.92, 1.0, born)))


## La figura durante el golpe: sigue el tajo, rebota en el escudo o se deshace, y vuelve a su carta.
func _draw_striker() -> void:
	var go: float = _it["go"]
	var stand := _stand()
	var size: float = stand[1]
	var k := size / 167.0
	var swing := smoothstep(0.0, 0.1, go)
	var turn := -0.35 + 0.8 * swing
	var at: Vector2 = stand[0] + Vector2(62, 6) * k * swing
	if _it["how"] == "held":
		var kick := sin(clampf(go / 0.3, 0.0, 1.0) * PI)
		turn = -0.35 + 0.5 * swing - 0.35 * kick
		at = stand[0] + Vector2(24, -18) * k * kick
	if _it["how"] == "lost" or _it.get("fallen", false):
		var gone := smoothstep(0.02, 0.34, go)
		_cutout(_it["kind"], at + Vector2(0, 14) * gone, Vector2(size, size) * (1.0 + 0.12 * gone), turn, Color(Color.WHITE.lerp(Color(0.3, 0.2, 0.42), gone), 1.0 - gone))
		_dust(at, Vector2(80, 70) * k, go / 0.7, 26, 48.0 * k, SMOKE)
		return
	var back := smoothstep(LINGER, LINGER + RETREAT, go)
	var perch := _perch()
	size = lerpf(size, perch[1], back)
	_cutout(_it["kind"], at.lerp(perch[0], back), Vector2(size, size), turn * (1.0 - back), Color(Color.WHITE.lerp(DUSK, back), 1.0 - smoothstep(0.35, 1.0, back)))


# --- dibujo ------------------------------------------------------------------------------------

func _draw() -> void:
	pass


func _draw_light() -> void:
	if _it.is_empty(): return
	match str(_it["step"]):
		"shade", "leave": _blob(_light, _perch()[0], Vector2(170, 150) * _near(_it["at"]), Color(_it["tone"], 0.5 * float(_it["power"])))
		"fly": _blob(_light, _it["prey"], Vector2(190, 160) * float(_it["near"]), Color(_it["tone"], 0.55 * float(_it["f"])))
		"blow": _blob(_light, _it["hit"], Vector2(210, 175) * float(_it["near"]), Color(_it["tone"], 0.6 * _fade(_it["go"], 0.5)))


func _draw_face() -> void:
	if _it.is_empty(): return
	match str(_it["step"]):
		"shade", "leave": _draw_shade()
		"fly": _draw_flight()
		"blow":
			if _it.has("rest"): _draw_severed(_it["rest"], _it["halves"], 0.3 + 0.7 * clampf(float(_it["go"]) / _span(), 0.0, 1.0), _it["near"])
			if _it["full"]: _draw_striker()


func _draw_shine() -> void:
	if _it.get("step", "") != "blow" or _it["how"] == "lost": return
	var go: float = _it["go"]
	var near: float = _it["near"] * (0.62 if _it["how"] == "held" else 1.0)
	_draw_slash(_it["hit"], near, smoothstep(-0.02, 0.055, go), 1.0 - smoothstep(0.13, 0.36, go))
	var flash := 1.0 - smoothstep(0.02, 0.18, go)
	if flash > 0.0: _blob(_shine, _it["hit"], Vector2(150, 120) * near, Color(0.86, 0.7, 1.0, 0.75 * flash))
	_sparks_from(_it["hit"], SLASH.normalized(), go / 0.5, 34, 120.0 * near)
