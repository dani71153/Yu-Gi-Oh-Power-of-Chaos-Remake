extends "res://scenes/duel/duel_spell_families.gd"
## Magias y trampas por familias en el juego de Kaiba (Pen de Kaiba). Stop Defense y Block Attack
## (K17) rompen la guardia o la levantan, en 2D. Las demas (K15) son maquinas 3D que salen de la
## mesa: aqui se decide cuando nace cada una, se le da la hora y se escriben las cifras encima.

const Digital := preload("res://scenes/duel/duel_digital.gd")
const Forge := preload("res://scenes/duel/duel_forge_kaiba.gd")
const Board := preload("res://scenes/duel/duel_machines_board_kaiba.gd")
const Life := preload("res://scenes/duel/duel_machines_life_kaiba.gd")
const Lands := preload("res://scenes/duel/duel_machines_land_kaiba.gd")
const Equip := preload("res://scenes/duel/duel_machines_equip_kaiba.gd")
const Relics := preload("res://scenes/duel/duel_magic_equips_kaiba.gd")
const FieldVisual := preload("res://scenes/duel/duel_field_visual.gd")
const ModernField := preload("res://scenes/duel/duel_modern_field.gd")
const Relief := preload("res://scenes/duel/duel_relief_kaiba.gd")
## Tics y segundos de la version entera de cada maquina (ver SPANS).
const PACES := {"equip": 66, "field": 78, "held": 70, "arrives": 0.9, "wave": 0.14,
	"equipped": 1.45, "trapped": 2.0, "arrows": 1.0, "blow": 1.75, "erase": 1.3, "snap": 1.3, "break": 2.45}
const CHARGE := 26                 # tics de mas para que el cañon o el reactor se preparen
const GUARD := 48                  # y para que los escudos hagan su trabajo
const RAISE := 1043                # Block Attack: de ataque a defensa
const HOMES := {false: Life.Cannon.HOME, true: Life.Reactor.HOME}
const DRAIN := {false: [0.05, 0.50], true: [0.15, 0.80]}   # segundos en que cambian los LP: daño, cura
const PACE := 0.42                 # el rotulo final va mas despacio para que se lea
const TO_ATTACK := {"s": "ATAQUE", "e": "ATTACK", "f": "ATTAQUE", "g": "ANGRIFF", "i": "ATTACCO", "j": "攻撃表示"}
const TO_DEFENSE := {"s": "DEFENSA", "e": "DEFENSE", "f": "DÉFENSE", "g": "VERTEIDIGUNG", "i": "DIFESA", "j": "守備表示"}


var forge: Forge                   # escenario 3D
var _rig                           # maquina en marcha, o null


func _init() -> void:
	super()
	spans = PACES
	forge = Forge.new()
	add_child(forge)
	move_child(forge, 0)


func begin(card: int, p: int, z: int, object: Dictionary, speed: float, left: float) -> void:
	super(card, p, z, object, speed, left)
	_it["raise"] = card == RAISE
	_it["card"] = card
	match str(_it["kind"]):
		"sparks", "meteor", "blaze", "heal":
			var extra := _paced(CHARGE, speed)
			_visual.wait_for(extra)
			_it["due"] += extra / NativeClock.HZ
			_it["from"] = left / NativeClock.HZ
			if _it["kind"] != "heal": _it["side"] = 1 - p
			_build_life(p == 1)
		"field":
			Relief.request(FieldVisual.NAMES[_terrain_of(card)])
			if field != null and FieldVisual.modern_style(_visual.game) != "": ModernField.request(ModernField.path(FieldVisual.modern_style(_visual.game), FieldVisual.NAMES[_terrain_of(card)]))


## Terreno que pone cada magia de campo: van seguidos en las dos tandas.
static func _terrain_of(card: int) -> int:
	return card - 328 if card < 1000 else card - 1117


func reset() -> void:
	super()
	forge.close()


func _drop() -> void:
	if _rig != null:
		_rig.close()
		_rig = null
		forge.close()
	super()


# --- maquinas ----------------------------------------------------------------------------------

func _ground() -> Texture2D:
	return FieldVisual.texture_for(_visual.game, field.current_terrain) if field != null else null


## Prepara el escenario; false si aqui no se dibuja (pruebas sin ventana).
func _stage(dark: float) -> bool:
	if _rig != null:
		_rig.close()
		_rig = null
	forge.open(dark)
	return forge.active()


func _build_life(rival: bool) -> void:
	if not _stage(0.40 if _it["kind"] != "heal" else 0.46): return
	var roll := PI if rival else 0.0
	if _it["kind"] == "heal":
		forge.cap = Rect2(Art.LIFE_AT[_it["p"]], _capsule())
		_rig = Life.Reactor.new(forge, _it["at"], _it["texture"], roll, _ground(), _socket(), _life_at())
	else: _rig = Life.Cannon.new(forge, _it["at"], _it["texture"], roll, _ground(), _life_at())


func _capsule() -> Vector2:
	return Vector2(Art.LIFE_SIZE.x * (Art.COMPACT if life != null and life.compact else 1.0), Art.LIFE_SIZE.y)


## Punta de la capsula de LP, donde se enchufa el cable.
func _socket() -> Vector2:
	var size := _capsule()
	return Art.LIFE_AT[_it["p"]] + Vector2(size.x + 4.0, size.y * 0.5)


## Cada equipo tiene su maquina (Relics.make, Equip.GEARS); los de maquinaria, los dos brazos.
func _build_equip() -> void:
	var p: int = _it["cell"][0]
	var z: int = _it["cell"][1]
	if not _stage(0.38): return
	var lying := bool(_it["victim"].get("defense", false))
	var from := Digital.cell(_it["p"], _it["z"])
	var victim: Dictionary = _it["victim"]
	var looks := [_card_texture(int(victim["card"]), bool(victim.get("face", true))), _lying(_it["cell"], victim)["roll"]]
	_rig = Relics.make(int(_it["card"]), forge, _it["to"], _it["tone"], lying, from, looks)
	if _rig == null: _rig = Equip.make(int(_it["card"]), forge, _it["to"], _it["tone"], lying, from)
	if _rig != null: return
	var free := []
	for side: int in [-1, 1]:
		var next := z + (side if p == 0 else -side)
		free.append(next in range(5) and int(_visual.table.field[p][next].get("card", -1)) < 0)
	_rig = Board.Arms.new(forge, _it["to"], Digital.CYAN, lying, free, _ground(), from)


## Cada terreno llega a su manera (Lands.LANDS) y descubre la mesa nueva a su paso.
func _build_land() -> void:
	if not _stage(0.48): return
	var cards := []
	for p in 2:
		for z in 10:
			var object: Dictionary = _visual.table.field[p][z]
			if int(object.get("card", -1)) < 0 or object.has("moving") or _visual.aloft(object): continue
			cards.append({"at": DuelGeometry.zone(p, z), "roll": _lying([p, z], object)["roll"], "texture": _card_texture(int(object["card"]), bool(object.get("face", true))), "object": object, "hop": _hop.bind(object)})
	_rig = Lands.make(int(_it["card"]), forge, _it["at"], _it["tone"], cards)
	field.begin_sweep(_rig.origin())


## Hasta donde se ve la mesa nueva.
func _radius() -> float:
	return _rig.reveal() if _rig is Lands.Land else super()


## Una carta despega o se posa: mientras vuela la dibuja la maquina.
func _hop(up: bool, object: Dictionary) -> void:
	if up:
		_visual.offered.append(object)
		_visual.table.revision += 1
	else: _visual.put_down(object)


func notice(event: Dictionary) -> int:
	var ticks := super(event)
	if ticks > 0 and not _it.is_empty():
		match str(event["mode"]):
			"lp_hold":
				# El motor no mueve los LP hasta despues del retrato: aqui cambian con el impacto,
				# y el duelo espera a que la maquina se guarde y devuelva la carta.
				event["frames"] = _paced(int(float(HOMES[_it["kind"] == "heal"]) * NativeClock.HZ), _it["speed"]) + 5
				event["family_tag"] = {}
				_it["paying"] = event["family_tag"]
				_it["lp"] = _visual._duel_ref.m.u16(DuelMem.pl(_it["side"]))
			"move":
				var cues: Array = Relics.CUES.get(int(_it["card"]), Equip.CUES.get(Equip.GEARS.get(int(_it["card"]), ""), []))
				if not cues.is_empty():
					ticks = _paced(Equip.TICKS, _it["speed"])
					event["sounds"] = cues.map(func(cue: Array) -> Array: return [int(ticks * float(cue[0])), "%s/voice/internal/%s.wav" % [_visual.game, cue[1]]])
				_build_equip()
			"field_change": _build_land()
	return ticks


func take_down(p: int, z: int) -> bool:
	if not super(p, z): return false
	if not _stage(0.38): return true
	var victim: Dictionary = _it["victim"]
	_rig = Board.Turbine.new(forge, _it["to"], _it["tone"], _card_texture(int(victim["card"]), bool(victim.get("face", true))), PI if p == 1 else 0.0, _ground(), _it["at"], DuelGeometry.GRAVE[p])
	return true


func _snap() -> void:
	_it["snapped"] = true
	Audio.play_sfx(_visual.game + "/voice/internal/card_attacked_brake.wav")


func _gained() -> void:
	_visual.wait_for(_paced(GUARD, _it["speed"]))
	if not _stage(0.40): return
	var gain := _gain(_it["cell"][0], _it["cell"][1])
	_rig = Board.Shields.new(forge, _it["to"], RED.lerp(Color(1.0, 0.10, 0.06), 0.7) if _it["kind"] == "rein" else Digital.CYAN, int(_it["cell"][0]) == 1, int(gain[0]) + int(gain[1]) < 0, _it["at"])


## Aqui el monstruo no se levanta: la maquina trabaja a su alrededor.
func _lift_monster(_up: bool) -> void:
	pass


func _advance(delta: float, real: float) -> void:
	if _it["kind"] == "stop" and float(_it["go"]) >= 0.0 and float(_it["speed"]) < 3.0: delta *= PACE
	if _it.has("paying"): _pay()
	super(delta, real)
	if _rig == null or _it.is_empty(): return
	var go: float = _it["go"]
	match str(_it["kind"]):
		"equip":
			if _it.has("told") and _rig is Equip.Gear:
				var gain := _gain(_it["cell"][0], _it["cell"][1])
				_rig.tell(int(gain[0]) + int(gain[1]), go)
			_rig.pose(maxf(float(_it["u"]), 0.0), go)
		"field": _rig.pose(maxf(float(_it["u"]), 0.0))
		"rein", "wall", "despell", "untrap": _rig.pose(maxf(go, 0.0))
		_: _rig.pose(_ready_part(), go)


## Los LP cambian mientras el rayo golpea o el cable descarga.
func _pay() -> void:
	var over := not is_same(_visual.active.get("family_tag"), _it["paying"])
	if over and _visual.active.get("mode", "") != "lp_hold": _it.erase("paying")
	if _visual.active.get("mode", "") == "lp_total": return
	var span: Array = DRAIN[_it["kind"] == "heal"]
	var part := 1.0 if not _it.has("paying") else clampf((float(_it["go"]) - span[0]) / (span[1] - span[0]), 0.0, 1.0)
	_visual.paid_lp[_it["side"]] = maxi(0, int(_it["lp"]) + (int(_it["amount"]) if part >= 1.0 else int(_it["amount"] * part / 10.0) * 10))


## 0-1: preparacion del cañon o del reactor. Empieza cuando la activacion suelta la carta.
func _ready_part() -> float:
	var object: Dictionary = _it["object"]
	var here: bool = is_same(_visual.table.field[_it["p"]][_it["z"]], object) and not object.has("moving")
	if not _it.has("lift"):
		if not here or float(_it["age"]) < float(_it["from"]) or (_visual.aloft(object) and float(_it["go"]) < 0.0): return 0.0
		_it["lift"] = _it["age"]
		_held = object
		_visual.offered.append(object)
		_visual.table.revision += 1
	elif not here or float(_it["go"]) > float(_rig.HOME):
		_put_down()
		_rig.release()
	if float(_it["go"]) >= 0.0: return 1.0
	return clampf((float(_it["age"]) - float(_it["lift"])) / maxf(float(_it["due"]) - float(_it["lift"]), 0.2), 0.0, 1.0)


# --- cifras y luces 2D de las maquinas ---------------------------------------------------------

## Las maquinas ya oscurecen la mesa.
func _dark() -> float:
	return super() if _rig == null else 0.0


func _life_at() -> Vector2:
	return Art.LIFE_AT[int(_it.get("side", _it["p"]))] + _capsule() / 2.0


func _hit_at() -> Vector2:
	return _life_at()


func _text_alpha(since: float, total: float) -> float:
	var age := float(_it["go"]) - since
	return minf(age / 0.08, 1.0) * _fade(age, total, 0.72) if age > 0.0 else 0.0


func _tell_gain(since: float, total: float, tone: Color) -> void:
	var alpha := _text_alpha(since, total)
	if alpha <= 0.0: return
	var gain := _gain(_it["cell"][0], _it["cell"][1])
	var parts := PackedStringArray()
	for i in 2:
		if int(gain[i]) != 0: parts.append("%s %+d" % [["ATK", "DEF"][i], gain[i]])
	if parts.is_empty(): return
	var pop := 1.0 + 0.45 * (1.0 - ease(clampf((float(_it["go"]) - since) / 0.14, 0.0, 1.0), 0.4))
	var bad := int(gain[0]) + int(gain[1]) < 0
	Digital.caption(_face, "   ".join(parts).replace("-", "−"), _spot(_it["to"]) + Vector2(0, 30), int(17 * pop), Color(Color(1.0, 0.62, 0.55) if bad else tone.lerp(Color.WHITE, 0.55), alpha))


func _tell_amount() -> void:
	var alpha := _text_alpha(0.10, 1.25)
	if alpha > 0.0: Digital.tally(_face, int(_it["amount"]), int(_it["side"]), _capsule(), float(_it["go"]) - 0.10, alpha)


## Al paso de la onda, cada monstruo al que el terreno cambia las cifras.
func _tell_field() -> void:
	for mark: Dictionary in _it.get("arrows", []):
		if not mark.has("since"):
			var gone: float = _rig.front - _rig.reaches(mark["at"]) if _rig is Lands.Land else _radius() - (_it["at"] as Vector2).distance_to(mark["at"])
			if gone < 72.0: continue
			mark["since"] = float(_it["go"])
		var age := float(_it["go"]) - float(mark["since"])
		var alpha := minf(age / 0.08, 1.0) * _fade(age, spans["arrows"], 0.65)
		if alpha <= 0.0: continue
		var gain := _gain(mark["cell"][0], mark["cell"][1])
		var parts := PackedStringArray()
		for i in 2:
			if int(gain[i]) != 0: parts.append("%s %+d" % [["ATK", "DEF"][i], gain[i]])
		var tone: Color = _it["tone"] if mark["up"] else Color(1.0, 0.3, 0.25)
		for i in parts.size(): Digital.caption(_face, parts[i].replace("-", "−"), _spot(mark["at"]) + Vector2(0, -8 + 17 * i), 14, Color(tone.lerp(Color.WHITE, 0.55), alpha))


func _light_field() -> void:
	for mark: Dictionary in _it.get("arrows", []):
		if not mark.has("since"): continue
		var tone: Color = _it["tone"] if mark["up"] else Color(1.0, 0.2, 0.15)
		Digital.lit_cell(_light, Digital.cell(mark["cell"][0], mark["cell"][1]), tone, _fade(float(_it["go"]) - float(mark["since"]), spans["arrows"], 0.5), 0.22)


## La carta señalada, mientras el motor resuelve.
func _light_target() -> void:
	if not _it.has("to") or float(_it["go"]) >= 0.0: return
	var grown := ease(clampf(float(_it["aimed"]) / 0.2, 0.0, 1.0), 0.4)
	Digital.lit_cell(_light, Digital.cell(_it["cell"][0], _it["cell"][1]), _it["tone"], grown * (0.8 + 0.2 * sin(_time * 8.0)), 0.18)


func _spin_pose(u: float) -> Dictionary:
	return super(1.0 - u if _it.get("raise", false) else u)


## Escudo de seis placas delante del monstruo; `loose` 0-1 las separa.
func _draw_shield(at: Vector2, loose: float, alpha: float) -> void:
	if alpha <= 0.01: return
	var middle := _lift(at, 6.0)
	var rim := []
	for corner: Vector2 in [Vector2(-1, -1), Vector2(0, -1.18), Vector2(1, -1), Vector2(1, 0.1), Vector2(0, 1), Vector2(-1, 0.1)]: rim.append(middle + corner * Vector2(37, 29))
	_rng.seed = 4
	for i in 6:
		var plate := PackedVector2Array([middle, rim[i], rim[(i + 1) % 6]])
		var push := ((plate[0] + plate[1] + plate[2]) / 3.0 - middle) * loose * 2.6 + Vector2(0, 26.0 * loose * loose * _rng.randf())
		var turn := _rng.randf_range(-1.2, 1.2) * loose
		var hub := (plate[0] + plate[1] + plate[2]) / 3.0
		for k in 3: plate[k] = hub + push + (plate[k] - hub).rotated(turn) * (1.0 - 0.35 * loose)
		Digital.plate(_shine, plate, Color(Digital.CYAN, (0.12 + 0.1 * (i % 2)) * alpha))
		Digital.neon(_shine, Digital.closed(plate), Color(Digital.CYAN, 0.95 * alpha), 1.3)


## El escudo: entero al apuntar y roto en el giro. Con Block Attack, al reves.
func _draw_guard() -> void:
	if not _it.has("to"): return
	var u := maxf(float(_it["u"]), 0.0)
	var go := maxf(float(_it["go"]), 0.0)
	if _it["raise"]:
		var made := smoothstep(0.1, 1.0, u)
		_draw_shield(_it["to"], 1.0 - made, made * _fade(go, 0.35, 0.5))
	else:
		var grown := ease(clampf(float(_it["aimed"]) / 0.2, 0.0, 1.0), 0.4)
		_draw_shield(_it["to"], ease(u, 0.5), 0.8 * grown * (1.0 - smoothstep(0.5, 1.0, u)))
	var hit := sin(clampf(u * 1.6, 0.0, 1.0) * PI) if not _it["raise"] else sin(clampf((u - 0.7) / 0.3 + go * 4.0, 0.0, 1.0) * PI)
	var at := _spot(_it["to"])
	Digital.rays(_shine, at, 22, 16.0, 74.0, SUN if not _it["raise"] else Digital.CYAN, 3, hit)
	_blob(_shine, at, Vector2(120, 110), Color(SUN if not _it["raise"] else Digital.CYAN, 0.6 * hit))


func _draw_spin() -> void:
	var u: float = _it["u"]
	if u >= 0.0 and u < 1.0:
		var hidden := not is_same(_it["back"], _it["front"])
		Paint.shade(_face, _quad({"at": _it["to"], "roll": _spin_pose(u)["roll"]}), Vector2(3, 6), 0.5)
		var quad := _quad(_spin_pose(u))
		if hidden: quad = _squeezed(quad, maxf(absf(cos(smoothstep(0.2, 0.8, u) * PI)), 0.03))
		Paint.card(_face, quad, _it["front"] if u >= 0.5 else _it["back"])
		Digital.neon(_face, Digital.closed(quad), Color(SUN, 1.0), 1.5)
	var go: float = _it["go"]
	if go < 0.0: return
	var alpha := minf(go / 0.05, 1.0) * _fade(go, 0.35, 0.6)
	var at: Vector2 = _it["to"]
	var rest := _quad({"at": at, "roll": _spin_pose(1.0)["roll"]})
	var tone: Color = Digital.CYAN if _it["raise"] else SUN
	Digital.brackets(_face, rest, Color(1, 1, 1, alpha), 1.6)
	Digital.caption(_face, Digital.word(TO_DEFENSE if _it["raise"] else TO_ATTACK), _spot(at) - Vector2(0, 47 if _it["raise"] else 57), 15, Color(tone.lightened(0.2), alpha))


func _draw_spin_light() -> void:
	var u := maxf(float(_it["u"]), 0.0)
	var alpha := minf(float(_it["age"]) / 0.15, 1.0) * _fade(maxf(float(_it["go"]), 0.0), 0.35, 0.4)
	var from := Digital.cell(_it["p"], _it["z"])
	Digital.lit_cell(_light, from, SUN, alpha, 0.34)
	if not _it.has("to"): return
	var home := Vector2(_it["to"].x, 240.0 if int(_it["cell"][0]) == 1 else 360.0)
	var tone: Color = SUN.lerp(Digital.CYAN, smoothstep(0.4, 1.0, u)) if _it["raise"] else Digital.CYAN.lerp(SUN, smoothstep(0.0, 0.5, u))
	Digital.trace(_light, [from, Vector2(from.x, 300), Vector2(home.x, 300), home], smoothstep(0.3, 1.0, u), clampf(float(_it["aimed"]) / 0.2, 0.0, 1.0), SUN, alpha)
	Digital.lit_cell(_light, home, tone, alpha, 0.24)


func _draw_light() -> void:
	match str(_it.get("kind", "")):
		"stop": _draw_spin_light()
		"field": _light_field()
		"rein", "wall", "despell", "untrap": _light_target()


func _draw_face() -> void:
	match str(_it.get("kind", "")):
		"stop": _draw_spin()
		"equip":
			if _it.has("told"): _tell_gain(float(_it["told"]), TEXT, _it["tone"] if _rig is Equip.Gear else Digital.CYAN)
		"field": _tell_field()
		"rein": _tell_gain(0.45, 1.25, RED)
		"wall": _tell_gain(0.45, 1.25, Digital.CYAN)
		"sparks", "meteor", "blaze", "heal": _tell_amount()


func _draw_shine() -> void:
	if str(_it.get("kind", "")) == "stop": _draw_guard()
