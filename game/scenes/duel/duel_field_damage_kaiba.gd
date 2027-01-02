extends Node2D
## Daño del campo en los duelos de Kaiba (LauncherSettings.damage_look; Pen de Kaiba, K22). La mitad de
## cada jugador se estropea en las mismas cuatro etapas que la de Yugi (duel_field_damage.gd): con "armor"
## el cristal blindado se raja y deja ver la maquinaria; con "system" a la proyeccion se le caen los
## hexagonos. Un golpe fuerte revienta el suelo en 3D y recuperar LP lo repara con una linea de luz. Un
## ataque directo en la mesa abre ademas un hueco que se cierra solo (duel_damage_gash_kaiba.gd).
## En las mesas en 3D, «Blindaje roto» es "pit": planchas gruesas que caen y maquinaria con fondo y en marcha
## (duel_damage_pit_kaiba.gd); ahi tambien los golpes fuertes abren su hueco (duel_damage_breach_kaiba.gd).
## Va encima de la mesa y debajo de las cartas, en las coordenadas del campo (570x600).

const Yugi := preload("res://scenes/duel/duel_field_damage.gd")
const Forge := preload("res://scenes/duel/duel_forge_kaiba.gd")
const Blast := preload("res://scenes/duel/duel_damage_blast_kaiba.gd")
const Fans := preload("res://scenes/duel/duel_damage_fans_kaiba.gd")
const Gash := preload("res://scenes/duel/duel_damage_gash_kaiba.gd")
const Pit := preload("res://scenes/duel/duel_damage_pit_kaiba.gd")
const Breach := preload("res://scenes/duel/duel_damage_breach_kaiba.gd")
const LOOKS := {"armor": preload("res://scenes/duel/duel_damage_armor_kaiba.gdshader"), "pit": preload("res://scenes/duel/duel_damage_pit_kaiba.gdshader"), "system": preload("res://scenes/duel/duel_damage_system_kaiba.gdshader")}
const PATH := "res://assets/damage/kaiba_%s.webp"
const HALF := Vector2(570, 300)
const CENTER := Yugi.CENTER              # la mitad del rival es la misma girada aqui
const STRONG_HIT := Yugi.STRONG_HIT
const COSTS := [1070, 1071, 1028, 1030]  # Confiscation, Delinquent Duo, Solemn Judgment y Seven Tools: pagarlas no es un golpe
const GROW := 0.8
const CRUMBLE := 1.1                     # en las mesas en 3D se ve caer cada plancha
const MEND := 1.2
const DARK := 0.5                        # luz de la mesa durante el golpe
## Impactos de cada mitad: x, y, radio, etapa. Los mapas de tools/field_damage_kaiba.py salen de los mismos.
const BLOWS := [[178, 106, 64, 1.0], [494, 34, 54, 1.0], [334, 110, 74, 2.0], [97, 30, 58, 2.0], [412, 206, 64, 2.0], [256, 16, 60, 3.0],
	[256, 206, 66, 3.0], [490, 118, 60, 3.0], [92, 196, 60, 3.0], [412, 56, 62, 3.7], [336, 214, 52, 3.8], [178, 10, 52, 3.7]]
## Casillas que se quedan a oscuras: columna, 1 si es de magias, etapa.
const DEAD_CELLS := [[0, 0, 1.6], [3, 1, 1.7], [4, 0, 2.6], [1, 1, 2.7]]
const HEX := 6.4                         # tambien en duel_damage_system_kaiba.gdshader

var look: String
var table: Texture2D                     # la mesa: da el contorno y lo que llevan pintado los trozos
var stage: Callable                      # () -> Forge: escenario 3D para el golpe

var _loader: Thread
var _clock := 0.0
var _halves := []                        # por jugador: {sheet, holder, level, from, to, time, since, kind, fans, gash}
var _blasts := []                        # {rig, hub, t}
var _forge: Forge
var _hub: Node3D


func _init(which: String) -> void:
	look = which
	name = "FieldDamage"
	texture_filter = TEXTURE_FILTER_LINEAR


func _ready() -> void:
	_loader = Thread.new()
	if _loader.start(_read_all.bind(look)) != OK:
		_loader = null
		_receive(_read_all(look))


func _exit_tree() -> void:
	if _loader != null: _loader.wait_to_finish()
	_loader = null


static func _read_all(which: String) -> Dictionary:
	if which == "pit": return Pit.read()
	if which == "system":
		return {"births_0": _births(_blows_of(0), 71), "births_1": _births(_blows_of(1), 72), "gash": _births([[Gash.SPOT.x, Gash.SPOT.y, Gash.REACH, 1.0]], 73)}
	var images := {}
	for file: String in ["broken_0", "broken_1", "under", "lights", "fans", "fan", "gash"]:
		var image := Image.new()
		if image.load_webp_from_buffer(FileAccess.get_file_as_bytes(PATH % file)) != OK:
			push_error("No se pudo cargar %s" % (PATH % file))
			continue
		if file in ["under", "lights", "fan"]: image.generate_mipmaps()
		images[file] = image
	return images


## Un punto por hexagono: la etapa en que se cae (entre 10), antes cuanto mas cerca de un impacto.
static func _births(blows: Array, seed_: int) -> Image:
	var step := Vector2(0.8660254, 1.5) * HEX
	var size := Vector2i((HALF / step).ceil()) + Vector2i(4, 4)
	var image := Image.create_empty(size.x, size.y, false, Image.FORMAT_RF)
	var random := RandomNumberGenerator.new()
	random.seed = seed_
	for y in size.y:
		for x in size.x:
			var at := Vector2(x - 1, y - 1) * step
			var best := 9.0
			for blow: Array in blows:
				var away := at.distance_to(Vector2(blow[0], blow[1])) / (float(blow[2]) * 1.05)
				best = minf(best, blow[3] - (0.75 if blow[3] < 1.5 else 0.1) + 3.1 * pow(away, 1.35))
			image.set_pixel(x, y, Color((best + (random.randf() - 0.35) * 0.9) / 10.0, 0, 0))
	return image


static func _blows_of(p: int) -> Array:
	return BLOWS.map(func(blow: Array) -> Array: return [blow[0] if p == 0 else 564 - blow[0], blow[1], blow[2], blow[3]])


func _receive(images: Dictionary) -> void:
	var textures := {}
	for file: String in images: textures[file] = ImageTexture.create_from_image(images[file])
	var works: Fans = Pit.works() if look == "pit" else null     # una sola maquinaria para las dos mitades
	for p in 2:
		var holder := Node2D.new()
		var area := ColorRect.new()
		area.mouse_filter = Control.MOUSE_FILTER_IGNORE
		area.size = HALF
		area.position = Vector2(0, 300)
		var sheet := ShaderMaterial.new()
		sheet.shader = LOOKS[look]
		sheet.set_shader_parameter("area", HALF)
		sheet.set_shader_parameter("facing", 1.0 if p == 0 else -1.0)
		sheet.set_shader_parameter("table", table)
		if look == "system": sheet.set_shader_parameter("births", textures.get("births_%d" % p))
		elif look == "pit":
			Pit.dress(sheet, p, textures)
			sheet.set_shader_parameter("cells", _dead_cells(p))
		else:
			sheet.set_shader_parameter("broken", textures.get("broken_%d" % p))
			for file in ["under", "lights", "fans", "fan"]: sheet.set_shader_parameter(file, textures.get(file))
			sheet.set_shader_parameter("blows", PackedVector4Array(_blows_of(p).map(func(blow: Array) -> Vector4: return Vector4(blow[0], blow[1], blow[2], blow[3]))))
			sheet.set_shader_parameter("cells", _dead_cells(p))
		area.material = sheet
		holder.add_child(area)
		if p == 1:
			holder.rotation = PI
			holder.position = CENTER * 2
		holder.visible = false
		add_child(holder)
		var gash: Node2D = Breach.new(holder, p, textures.get("blow")) if look == "pit" else Gash.new(holder, p, look, textures.get("gash"))
		add_child(gash)
		_halves.append({"sheet": sheet, "holder": holder, "level": 0.0, "from": 0.0, "to": -1, "time": 0.0, "since": 99.0, "kind": "", "fans": Fans.new() if look == "armor" else works, "gash": gash})


func _dead_cells(p: int) -> PackedVector4Array:
	var out := PackedVector4Array()
	for cell: Array in DEAD_CELLS:
		var at := DuelGeometry.zone(p, int(cell[0]) + 5 * int(cell[1])) - Vector2(DuelGeometry.FIELD_X, 0)
		if p == 1: at = CENTER * 2 - at
		out.append(Vector4(at.x, at.y - 300, cell[2], out.size() + 1))
	return out


## LP que se ven ahora. Los primeros (al empezar o continuar un duelo) salen sin animacion.
func show_lp(lp: Array) -> void:
	if _halves.is_empty(): return
	for p in 2:
		var half: Dictionary = _halves[p]
		# Hasta que el motor reparte los LP valen cero: eso no es una mesa rota.
		if int(lp[p]) <= 0 and half["to"] < 0: continue
		var target := Yugi.stage(int(lp[p]))
		if target == half["to"]: continue
		if half["to"] < 0:
			half["level"] = float(target)
			half["kind"] = ""
		else:
			# Si la reparacion ya iba por la mitad, se da por hecha.
			if half["kind"] == "mend" and half["time"] > MEND * 0.5: half["level"] = float(half["to"])
			half["kind"] = "" if is_equal_approx(half["level"], target) else "mend" if target < half["level"] else "grow"
		half["from"] = half["level"]
		half["to"] = target
		half["time"] = 0.0
		half["since"] = 0.0 if half["kind"] == "grow" else 99.0


## Golpe fuerte en la mitad de `p`: el suelo revienta en `at` (coordenadas del campo).
func hit(p: int, at: Vector2, damage: int) -> void:
	var force := clampf(1.0 + (damage - STRONG_HIT) / 6000.0, 1.0, 1.3)
	_blow_up(p, at, force, false)
	if look == "pit" and not _halves.is_empty(): _halves[p]["gash"].open((force - 1.0) / 0.3, Pit.half(p, at))


## Ataque directo en la mesa (duel_attack_kaiba.gd): lo mismo con cualquier daño, y el hueco se queda un
## momento. `might`: 0-1.
func strike(p: int, at: Vector2, might: float) -> void:
	_blow_up(p, at, lerpf(0.6, 1.35, might), true)
	if not _halves.is_empty(): _halves[p]["gash"].open(might)


## `struck`: con el golpe propio de un monstruo encima.
func _blow_up(p: int, at: Vector2, force: float, struck: bool) -> void:
	if _halves.is_empty(): return
	if _halves[p]["fans"] != null: _halves[p]["fans"].jolt()
	if not stage.is_valid(): return
	if not is_instance_valid(_hub) or _hub != _forge.guest:
		_blasts.clear()
		_forge = stage.call()
		_hub = _forge.join(DARK) if _forge != null else null
		if _hub == null: return
	var place := _forge.hub(Vector3.ZERO, _hub)
	var whole := _forge.root
	_forge.root = place
	var rig := Blast.new(_forge, at + Vector2(DuelGeometry.FIELD_X, 0), table, look == "system", force, struck)
	_forge.root = whole
	rig.pose(0.0)
	_blasts.append({"rig": rig, "hub": place, "t": 0.0})


## Otro duelo en la misma mesa: los LP siguientes aparecen sin animacion.
func reset() -> void:
	for half: Dictionary in _halves:
		half.merge({"level": 0.0, "to": -1, "kind": "", "since": 99.0}, true)
		half["sheet"].set_shader_parameter("drop", Vector4.ZERO)
		half["gash"].close()
	_clear_blasts()


## Lo que el campo mete por las grietas (duel_relief_alive_kaiba.gd): clase, cuanto ha entrado, el ruido que
## lo mueve y su color. A la proyeccion no le entra nada: no tiene grietas.
func soak(kind: int, amount: float, grain: Texture, tone := Color.WHITE) -> void:
	if look == "system": return
	for half: Dictionary in _halves:
		if kind > 0:
			half["sheet"].set_shader_parameter("soak", kind)
			half["sheet"].set_shader_parameter("soak_tone", Vector3(tone.r, tone.g, tone.b))
		half["sheet"].set_shader_parameter("soaked", amount)
		half["sheet"].set_shader_parameter("ripple", grain)


func _clear_blasts() -> void:
	_blasts.clear()
	if _forge != null and is_instance_valid(_hub) and _hub == _forge.guest: _forge.dismiss()
	_hub = null


func _process(delta: float) -> void:
	if _halves.is_empty():
		if _loader == null or _loader.is_alive(): return
		var images: Dictionary = _loader.wait_to_finish()
		_loader = null
		_receive(images)
	_clock += delta
	if look == "pit" and _halves.any(func(half: Dictionary) -> bool: return half["holder"].visible or half["gash"].is_open()):
		_halves[0]["fans"].step(delta, maxf(_halves[0]["level"], _halves[1]["level"]))
	for half: Dictionary in _halves:
		_animate(half, delta)
		if look == "pit":
			if half["gash"].is_open(): half["gash"].step(delta, _clock, half["fans"].turns, half["level"])
			continue
		if not half["gash"].is_open(): continue
		# Con la mitad entera nadie mas mueve los ventiladores.
		if half["fans"] != null and not half["holder"].visible: half["fans"].step(delta, Gash.DEEP[0])
		half["gash"].step(delta, _clock, half["fans"].turns if half["fans"] != null else PackedVector2Array())
	if not _blasts.is_empty(): _advance(delta)


func _advance(delta: float) -> void:
	if not is_instance_valid(_hub) or _hub != _forge.guest: return _clear_blasts()
	for blast: Dictionary in _blasts:
		blast["t"] += delta
		blast["rig"].now += delta
		if blast["t"] < Blast.ENDS: blast["rig"].pose(blast["t"])
		else: blast["hub"].queue_free()
	_blasts = _blasts.filter(func(blast: Dictionary) -> bool: return blast["t"] < Blast.ENDS)
	if _blasts.is_empty(): _clear_blasts()


func _animate(half: Dictionary, delta: float) -> void:
	var mend := -1.0
	var ember := 1.0
	if half["kind"] != "":
		half["time"] += delta
		var t := clampf(half["time"] / ((CRUMBLE if look == "pit" else GROW) if half["kind"] == "grow" else MEND), 0.0, 1.0)
		if half["kind"] == "mend": mend = t
		else:
			# Cada golpe empuja las grietas: arrancan de prisa y se van frenando.
			half["level"] = lerpf(half["from"], half["to"], 1.0 - pow(1.0 - t, 3.0))
			ember = 1.0 + 1.6 * (1.0 - t)
		if t >= 1.0:
			half["level"] = float(half["to"])
			half["kind"] = ""
			mend = -1.0
	half["holder"].visible = half["level"] > 0.01
	if not half["holder"].visible: return
	var sheet: ShaderMaterial = half["sheet"]
	sheet.set_shader_parameter("level", half["level"])
	sheet.set_shader_parameter("after", float(half["to"]))
	sheet.set_shader_parameter("mend", mend)
	sheet.set_shader_parameter("clock", _clock)
	if look == "system": return
	sheet.set_shader_parameter("power", ember)
	if look == "armor": half["fans"].step(delta, half["level"])
	elif half["since"] < 3.0:
		half["since"] += delta
		sheet.set_shader_parameter("drop", Vector4(half["from"], half["to"], half["since"], CRUMBLE))
	sheet.set_shader_parameter("turns", half["fans"].turns)
