extends RefCounted
## Maquinas de laboratorio de los monstruos de Kaiba (Pen de Kaiba, K27): el archivador que busca en el
## deck y el tubo que clona a un monstruo. El taller comun es duel_machine_kit_kaiba.gd; quien les da la
## hora, duel_monster_machines_kaiba.gd. Se montan como si trabajaran para el jugador de abajo.

const Kit := preload("res://scenes/duel/duel_machine_kit_kaiba.gd")
const Forge := preload("res://scenes/duel/duel_forge_kaiba.gd")
const Digital := preload("res://scenes/duel/duel_digital.gd")
const S := Forge.S


## Torre de datos (Sangan, Witch of the Black Forest, Senju, Sonic Bird, Thunder Dragon): un archivador
## de acero sube junto al deck, abre los cajones, encuentra la carta y la dispara a la mano. Si hay que
## sacar otra (Thunder Dragon) sigue abierto: `take` por cada una.
class Archive extends Kit:
	const OUT := 0.96                  # la primera sale de su cajon
	const AGAIN := 0.42                # lo que tarda en encontrar otra
	const FLIGHT := 0.50               # del cajon a la mano
	const CLOSES := 0.58               # desde que sale la ultima hasta que se guarda
	const LASTS := 1.04
	const COLS := 4
	const ROWS := 3
	const PICKS := [6, 4, 9]           # cajones de las elegidas
	const FILLED := [0, 2, 3, 5, 8, 11]
	var _tower: Node3D
	var _leds: ShaderMaterial
	var _drawers := []
	var _cards := []                   # [carta, cajon]
	var _picks := []                   # {node, cell, start, goal, trail, halo}
	var _scan: MeshInstance3D
	var _lamp: OmniLight3D
	var _white: OmniLight3D
	var _bits: MultiMeshInstance3D
	var _cable: MeshInstance3D
	var _link: MeshInstance3D
	var _mark: MeshInstance3D
	var _way: Basis                    # las dos miran a quien juega, tambien la del rival


	## `fronts`: cartas del deck que se pueden enseñar; `deck`, donde esta el monton.
	func _init(forge: Forge, place: Vector2, fronts: Array, back: Texture2D, deck: Vector2) -> void:
		super(forge, place, Color(0.15, 0.85, 1.0))
		_way = Basis(Vector3.UP, PI if facing < 0.0 else 0.0)
		_leds = f.lamp_paint(tone, 1.5)
		_tower = f.model(["k27 tower"], _build_tower, Transform3D.IDENTITY, null, [_leds])
		for i in COLS * ROWS: _drawers.append(f.model(["k27 drawer"], _build_drawer, Transform3D.IDENTITY, _tower, [_leds]))
		for i in FILLED.size():
			var card := flying(fronts[i % fronts.size()], back, Vector2(31, 44))
			bright(card, 1.0, 0.8)
			f.root.remove_child(card)
			_tower.add_child(card)
			_cards.append([card, FILLED[i]])
		_scan = laser(1.0, Color(0.8, 1.0, 1.0))
		_bits = cubes(RISE, 120, shades(tone), {"shape": Vector3(56, 20, 130), "power": 0.8}, spot())
		_mark = outline(deck, tone, Vector2(30, 41), 1.6)
		var cable := []
		for k in 21: cable.append(Forge.place(lerpf(deck.x, at.x + 60, k / 20.0), lerpf(deck.y - 40, at.y - 8, k / 20.0), 4 + 14 * sin(PI * k / 20.0)))
		_cable = f.add(Forge.hose(cable, 2.4, 12), black())
		_link = trail(cable, 3.4, tone, 0.5)
		_lamp = f.lamp(spot(0, 60, 70), tone, 0.0, 2.4)
		_white = f.lamp(spot(-30, 170, 120), Color(0.93, 0.96, 1.0), 0.0, 4.6)


	## Una carta elegida: sale de su cajon a la hora `start` y llega a `goal` FLIGHT despues.
	func take(texture: Texture2D, back: Texture2D, goal: Vector2, start: float) -> void:
		var card := flying(texture, back)
		bright(card, 1.0, 1.05)
		card.visible = false
		var cell: int = PICKS[_picks.size() % PICKS.size()]
		var to := Forge.place(goal.x, goal.y, 36)
		_picks.append({"node": card, "cell": cell, "start": start, "goal": to,
			"trail": trail(arc((_stand(1.0) * _slot(cell, 1.0, 1.0)).origin, to, 46.0), 5.0, tone, 0.7), "halo": f.halo(Vector3.ZERO, 120, tone, 0.0)})


	static func _sink(cable: MeshInstance3D, up: float) -> void:
		cable.position.y = lerpf(-24.0, 0.0, minf(up, 1.0)) * S
		cable.visible = up > 0.02


	func _cell(i: int) -> Vector3:
		return Vector3((i % COLS - (COLS - 1) / 2.0) * 32.0, 28.0 + (i / COLS) * 36.0, 17.0)


	## La torre entera; `up` 0, bajo la mesa.
	func _stand(up: float) -> Transform3D:
		return Transform3D(_way * Basis.from_euler(Vector3(-0.42, -0.10, 0)), spot(0, 0, lerpf(-160, 0, up)))


	## La carta de un cajon abierto `out`, dentro de la torre.
	func _slot(i: int, out: float, size: float) -> Transform3D:
		return Transform3D(Basis(Vector3.RIGHT, 1.35) * Basis.from_scale(Vector3.ONE * size), (_cell(i) + Vector3(0, 4.0 + 20.0 * smoothstep(0.4, 1.0, out), 30.0 * out - 12)) * S)


	func _build_tower(n: Node3D) -> void:
		put(n, f.box(146, 10, 48, 6), dark(), 0, 4, 0)
		put(n, f.box(136, 118, 28, 4), f.metal(Color(0.10, 0.13, 0.18), 0.4, 0.4, 0.7), 0, 64, 0)
		for x: float in [-68.0, 68.0]:
			put(n, f.box(9, 122, 36, 3), shell(), x, 65, 0)
			put(n, f.box(2, 106, 1.4, 0.3), f.slot(0), x, 64, 18.4, Basis.IDENTITY, false)
		put(n, f.box(148, 11, 42, 5), shell(), 0, 127, 0)
		put(n, f.box(70, 2, 3, 0.4), f.slot(0), 0, 127, 21.4, Basis.IDENTITY, false)
		for i in 6: put(n, f.box(11, 3, 24, 1), dark(), -52 + i * 20.8, 134, 0)


	## El frente, en Z = 0.
	func _build_drawer(n: Node3D) -> void:
		put(n, f.box(29, 32, 5, 1.6), steel(), 0, 0, 0)
		put(n, f.box(25, 26, 1.4, 0.8), dark(), 0, 0, 2.7)
		put(n, f.box(12, 2.4, 3.4, 0.8), chrome(), 0, -8, 3.4)
		put(n, f.box(5, 1.6, 1.4, 0.3), f.slot(0), 8, 9, 3.0, Basis.IDENTITY, false)
		for x: float in [-13.4, 13.4]: put(n, f.box(1.2, 20, 44, 0.3), steel(), x, -4, -23)
		put(n, f.box(26, 1.2, 44, 0.3), dark(), 0, -14, -23)


	## Cuanto asoma el cajon de una elegida.
	func _opened(pick: Dictionary, t: float) -> float:
		var u: float = t - pick["start"]
		return land(u, -0.38, -0.20, 1.0) * (1.0 - smoothstep(0.32, 0.48, u))


	func pose(t: float) -> void:
		var last := OUT
		for pick: Dictionary in _picks: last = maxf(last, pick["start"])
		power(swell(t, 0.0, 0.2, last + 0.72, last + LASTS))
		var up := land(t, 0.02, 0.32, 0.4) * (1.0 - smoothstep(last + CLOSES, last + 0.94, t))
		_tower.transform = _stand(up)
		_tower.visible = up > 0.02
		_sink(_cable, up)
		for i in COLS * ROWS:
			var born := 0.30 + 0.022 * ((i * 7) % 12)
			var out := land(t, born, born + 0.16, 1.0) * (1.0 - smoothstep(0.96, 1.10, t)) * (1.0 if i in FILLED else 0.28 if i % 3 == 0 else 0.0)
			if i in PICKS: out = 0.0
			for pick: Dictionary in _picks:
				if pick["cell"] == i: out = _opened(pick, t)
			_drawers[i].position = (_cell(i) + Vector3(0, 0, 30.0 * out)) * S
			for one: Array in _cards:
				if one[1] != i: continue
				one[0].visible = out > 0.3
				one[0].transform = _slot(i, out, 1.0)
		var y := lerpf(26, 120, fposmod(t * 1.9, 1.0))
		var frame_ := _stand(up)
		stretch(_scan, frame_ * (Vector3(-66, y, 50) * S), frame_ * (Vector3(66, y, 50) * S))
		var search := swell(t, 0.42, 0.5, 0.88, 0.96)
		for pick: Dictionary in _picks:
			_fly(pick, t - float(pick["start"]))
			search = maxf(search, swell(t - float(pick["start"]), -0.36, -0.28, -0.08, 0.0))
		Forge.dial(_scan, 1.5 * search)
		tune(_link, {"head": fposmod(t * 2.4, 1.5)})
		Forge.dial(_link, 1.6 * swell(t, 0.2, 0.3, last + 0.24, last + 0.44))
		Forge.dial(_mark, 1.5 * swell(t, 0.1, 0.25, last + 0.24, last + 0.44))
		tune(_bits, {"t": t, "on": 0.7 * swell(t, 0.3, 0.5, last + 0.34, last + 0.56)})
		_leds.set_shader_parameter("power", 1.5)
		_lamp.light_energy = 0.12 * up
		_white.light_energy = 1.3 * up


	## `u`: segundos desde que sale del cajon.
	func _fly(pick: Dictionary, u: float) -> void:
		var card: Node3D = pick["node"]
		var home: Transform3D = _stand(1.0) * _slot(pick["cell"], 1.0, 0.62)
		card.visible = u > -0.30 and u < FLIGHT + 0.06
		var go := smoothstep(0.0, FLIGHT, u)
		if u < 0.0: card.transform = _stand(1.0) * _slot(pick["cell"], _opened(pick, u + float(pick["start"])), 0.62)
		else:
			var turned := home.basis.get_rotation_quaternion().slerp(toward(1.0).get_rotation_quaternion(), smoothstep(0.0, 0.24, u))
			card.transform = Transform3D(Basis(turned) * Basis(Vector3.BACK, sin(PI * go) * 0.5) * Basis.from_scale(Vector3.ONE * lerpf(0.62, 1.5, smoothstep(0.0, 0.24, u))), bow(home.origin, pick["goal"], 46.0, go))
		tune(pick["trail"], {"head": go})
		Forge.dial(pick["trail"], 1.8 * swell(u, 0.04, 0.12, 0.44, 0.56))
		pick["halo"].position = card.position - card.basis.y.normalized() * 6.0 * S
		Forge.dial(pick["halo"], 0.30 * swell(u, -0.02, 0.04, 0.44, 0.56))


## Clonacion (Giant Germ, Nimble Momonga): un tubo de cristal sube en la casilla de la copia, se llena de
## liquido y dentro crece el gemelo; al levantarse lo deja en su sitio. Un cable lo une al que cayo.
class Vat extends Kit:
	const FREE := 1.66
	const ENDS := 2.1
	const BUBBLES := 10
	var _leds: ShaderMaterial
	var _base: Node3D
	var _cap: Node3D
	var _glass: MeshInstance3D
	var _fluid: MeshInstance3D
	var _top: MeshInstance3D
	var _card: MeshInstance3D
	var _dust: MultiMeshInstance3D
	var _fog: MultiMeshInstance3D
	var _bubbles := []
	var _cable: MeshInstance3D         # null si nace en la misma casilla
	var _line: MeshInstance3D
	var _scan: MeshInstance3D
	var _mark: MeshInstance3D
	var _lamp: OmniLight3D
	var _white: OmniLight3D
	var _source: Vector2
	var _lying: bool


	func _init(forge: Forge, place: Vector2, source: Vector2, texture: Texture2D, lying: bool) -> void:
		super(forge, place, Color(0.35, 1.0, 0.75))
		_source = source
		_lying = lying
		_leds = f.lamp_paint(tone, 1.5)
		_base = f.model(["k27 vat"], _build_base, Transform3D.IDENTITY, null, [_leds])
		_cap = f.model(["k27 vat cap"], _build_cap, Transform3D.IDENTITY, null, [_leds])
		_card = f.card(texture)
		tune(_card, {"still": 1.0, "dim": 0.9, "edge": tone})
		_glass = f.add(f.tube(33, 33, 92, 40), f.paint(GLASS, {"tone": tone.lerp(Color.WHITE, 0.4), "power": 1.3}), Transform3D.IDENTITY, null, false)
		_fluid = f.add(f.tube(30, 30, 1, 40), f.paint(GLASS, {"tone": tone, "power": 0.75}), Transform3D.IDENTITY, null, false)
		_top = f.add(f.ring(29, 0.8), f.ray_paint(tone.lerp(Color.WHITE, 0.4)), Transform3D.IDENTITY, null, false)
		_dust = cubes(RISE, 200, Array(Digital.palette(texture)), {"shape": Vector3(19, 19, 84), "power": 1.0}, spot(0, 0, 12))
		_fog = smoke(40, spot(0, 0, 4), {"tone": Color(0.75, 0.95, 0.92), "ring": 30.0, "until": 0.3, "life": 0.8, "climb": 12.0, "drift": 40.0, "size": 30.0, "power": 0.30})
		for i in BUBBLES: _bubbles.append(f.add(ball(1.0, 12), f.paint(GLASS, {"tone": Color.WHITE, "power": 2.2}), Transform3D.IDENTITY, null, false))
		if absf(source.x - at.x) > 20.0:
			var side := signf(at.x - source.x)
			var cable := []
			for k in 21: cable.append(Forge.place(lerpf(source.x + side * 24, at.x - side * 30, k / 20.0), at.y + 48, 5 + 9 * sin(PI * k / 20.0)))
			_cable = f.add(Forge.hose(cable, 2.8, 12), black())
			_line = trail(cable, 4.6, tone, 0.6)
		_scan = laser(1.0, tone.lerp(Color.WHITE, 0.5))
		_mark = outline(source, tone, Vector2(35, 46), 1.8)
		_lamp = f.lamp(spot(0, 30, 60), tone, 0.0, 1.8)
		_white = f.lamp(spot(0, 90, 190), Color(0.95, 1.0, 1.0), 0.0, 4.0)


	func _build_base(n: Node3D) -> void:
		f.add(f.prism(Forge.ngon(40, 12), 0, 9, 3), shell(), Transform3D.IDENTITY, n)
		f.add(f.prism(Forge.ngon(35, 12), 8, 13, 1.5), dark(), Transform3D.IDENTITY, n)
		f.add(f.ring(36.4, 1.1, 36), f.slot(0), Transform3D(Basis.IDENTITY, Vector3(0, 9.6, 0) * S), n, false)
		for i in 6: put(n, f.box(12, 9, 9, 2.4), steel(), cos(i * TAU / 6) * 38, 5, sin(i * TAU / 6) * 38, Basis(Vector3.UP, -i * TAU / 6 + PI / 2))


	func _build_cap(n: Node3D) -> void:
		f.add(f.frame(Forge.ngon(38, 12), Forge.ngon(29, 12), 0, 9, 2.6), shell(), Transform3D.IDENTITY, n)
		f.add(f.ring(37, 0.9, 36), f.slot(0), Transform3D(Basis.IDENTITY, Vector3(0, 3, 0) * S), n, false)
		for i in 4:
			var a := PI / 4 + i * PI / 2
			put(n, f.box(8, 12, 8, 2), steel(), cos(a) * 35, 5, sin(a) * 35, Basis(Vector3.UP, -a))
			put(n, f.box(34, 3, 5, 1), dark(), cos(a) * 16, 6, sin(a) * 16, Basis(Vector3.UP, -a))
		f.add(f.tube(8, 6, 8), chrome(), Transform3D(Basis.IDENTITY, Vector3(0, 9, 0) * S), n)


	func pose(t: float) -> void:
		power(swell(t, 0.0, 0.2, 1.7, 2.0))
		var up := land(t, 0.02, 0.30, 0.4) * (1.0 - smoothstep(1.36, 1.58, t))
		var fill := smoothstep(0.30, 0.72, t)
		var solid := smoothstep(0.62, 1.05, t)
		var free := smoothstep(1.10, 1.32, t)
		_base.position = spot(0, 0, lerpf(-16, 0, up))
		_base.visible = up > 0.02
		# La tapa se lleva el cristal hacia arriba.
		var lift := lerpf(8, 102, minf(land(t, 0.02, 0.30, 0.4), 1.0)) + 62.0 * free
		var shown := up > 0.05 and free < 0.99
		_cap.position = spot(0, 0, lift)
		_cap.visible = shown
		var tall := maxf(land(t, 0.02, 0.30, 0.4), 0.02)
		_glass.transform = Transform3D(Basis.from_scale(Vector3(1, tall, 1)), spot(0, 0, lift - 46.0 * tall))
		_glass.visible = shown and tall > 0.1
		tune(_glass, {"power": 1.3 * (1.0 - free)})
		var high := 80.0 * fill * (1.0 - smoothstep(1.02, 1.16, t))
		_fluid.transform = Transform3D(Basis.from_scale(Vector3(1, maxf(high, 0.1), 1)), spot(0, 0, 13 + high / 2))
		_fluid.visible = high > 1.0
		_top.position = spot(0, 0, 13 + high)
		Forge.dial(_top, 1.4 if high > 1.0 else 0.0)
		var down := smoothstep(1.12, 1.40, t)
		var flat := Basis(Vector3.UP, -PI / 2.0 * smoothstep(1.16, 1.42, t) if _lying else 0.0)
		_card.visible = solid > 0.05
		_card.transform = Transform3D(flat * Basis(Vector3.UP, (1.0 - down) * t * 0.47) * toward(lerpf(0.95, 0.0, down)) * Basis.from_scale(Vector3.ONE * lerpf(0.35, 1.0, solid)),
			spot(0, 0, lerpf(56, 15.0 * (1.0 - smoothstep(1.42, 1.62, t)) + 0.6, down)))
		tune(_card, {"dim": lerpf(0.9, f.shade(), smoothstep(1.40, FREE, t))})
		tune(_dust, {"t": t, "on": swell(t, 0.36, 0.5, 0.92, 1.08)})
		tune(_fog, {"t": t - 1.10})
		for k in BUBBLES:
			var u := fposmod(t * (0.9 + 0.1 * (k % 4)) + k * 0.31, 1.0)
			_bubbles[k].transform = Transform3D(Basis.from_scale(Vector3.ONE * (1.2 + 1.2 * (k % 3))), spot(cos(k * 2.4) * 20, sin(k * 2.4) * 20, 14 + high * u))
			_bubbles[k].visible = high > 10.0
		if _cable != null:
			Archive._sink(_cable, up)
			tune(_line, {"head": fposmod((t - 0.2) * 2.2, 1.6)})
			Forge.dial(_line, 1.9 * swell(t, 0.2, 0.28, 0.95, 1.1))
		# La casilla del que cayo se lee de arriba abajo.
		var y := lerpf(-34, 34, fposmod(t * 2.2, 1.0))
		stretch(_scan, Forge.place(_source.x - 25, _source.y + y, 3), Forge.place(_source.x + 25, _source.y + y, 3))
		Forge.dial(_scan, 1.5 * swell(t, 0.1, 0.2, 0.8, 0.95))
		Forge.dial(_mark, 1.6 * swell(t, 0.06, 0.2, 1.0, 1.2))
		_leds.set_shader_parameter("power", 1.0 + 0.3 * fill)
		_lamp.light_energy = 0.07 * up + 0.03 * fill * (1.0 - free)
		_white.light_energy = 0.55 * up
