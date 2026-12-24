extends "res://scenes/duel/duel_machine_kaiba.gd"
## Las magias de campo de Kaiba (Pen de Kaiba, K15): una onda sale de la carta de campo y cada casilla,
## una losa de metal, da la vuelta y enseña el terreno nuevo. Las cartas saltan mientras gira la suya.
## La mesa entre casillas la cambia duel_field_visual.gd con la misma onda. Taller comun:
## duel_machine_kaiba.gd; quien la usa, duel_spell_families_kaiba.gd.

const WIDE := 135.0                # lo que ocupa la onda, de la primera losa que gira a la ultima
const LEAD := 62.0
const DEEP := 16.0
const HOP := 84.0
const TILE := """
shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
uniform sampler2D art : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform vec2 at;
uniform float dim = 1.0;
uniform float lit = 0.0;
uniform vec3 tone : source_color;
varying vec2 spot;
varying vec3 up;
void vertex() {
	spot = at + VERTEX.xz * 100.0;
	up = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}
void fragment() {
	vec3 n = normalize(up);
	float day = clamp(dot(n, normalize(vec3(-0.45, 1.0, -0.30))), 0.0, 1.0);
	float glare = pow(clamp(dot(n, normalize(vec3(0.2, 0.75, 0.62))), 0.0, 1.0), 24.0);
	vec3 c = texture(art, (spot - vec2(230.0, 0.0)) / vec2(570.0, 600.0)).rgb;
	ALBEDO = c * mix(dim, 0.25 + 0.75 * day, lit) + (vec3(0.5, 0.6, 0.7) * glare * 0.35 + tone * (1.0 - day) * 0.10) * lit;
}
"""
const RIPPLE := """
shader_type spatial;
render_mode blend_premul_alpha, unshaded, depth_draw_never, shadows_disabled;
uniform float front = 0.0;
uniform vec4 room;
uniform vec3 tone : source_color;
uniform float power = 1.0;
varying vec2 at;
void vertex() { at = VERTEX.xz * 100.0; }
void fragment() {
	float d = length(at) - front;
	float line = exp(-abs(d) * 0.55) + 0.35 * exp(-abs(d) * 0.09) * step(d, 0.0) + 0.5 * exp(-abs(d + 22.0) * 0.9) + 0.25 * exp(-abs(d + 44.0) * 0.9);
	float inside = smoothstep(room.x - 6.0, room.x + 6.0, at.x) * smoothstep(room.z + 6.0, room.z - 6.0, at.x) * smoothstep(room.y - 6.0, room.y + 6.0, at.y) * smoothstep(room.w + 6.0, room.w - 6.0, at.y);
	ALBEDO = mix(tone, vec3(1.0), 0.45 * exp(-abs(d) * 0.9)) * line * inside * power;
	ALPHA = 0.0;
}
"""

var _tiles: Array = []
var _cards: Array = []
var _ripple: MeshInstance3D
var _embers: MultiMeshInstance3D
var _lamps: Array = []
var _home: Array


## `cards`: [{at, roll, texture, hop}] de las casillas ocupadas; `hop` se llama con true al despegar y
## con false al posarse.
func _init(forge: Forge, place: Vector2, color: Color, old: Texture2D, fresh: Texture2D, cards: Array) -> void:
	super(forge, place, color)
	_home = frame_light(place, tone)
	var edge := Forge.octagon(33.0, 43.5, 9.0)
	var top: Mesh = f._kept(["tile top"], func() -> Mesh:
		var tool := Forge._start()
		var inner := Forge.octagon(32.0, 42.5, 8.6)
		for i: int in Geometry2D.triangulate_polygon(inner):
			tool.set_normal(Vector3.UP)
			tool.add_vertex(Forge._flat(inner[i], 0.0))
		return tool.commit())
	for y: float in [140.0, 240.0, 360.0, 460.0]:
		for x: float in DuelGeometry.COLUMNS.slice(0, 5):
			var here := Vector2(x, y)
			var well := f.model(["tile pit", tone], func(n: Node3D) -> void:
				var hole := Forge.octagon(33.5, 44.0, 9.3)
				f.add(f.well(hole, DEEP), f.metal(Color(0.20, 0.25, 0.33), 0.5, 0.8), Transform3D.IDENTITY, n)
				f.add(f.prism(hole, -DEEP - 2.0, -DEEP), f.metal(Color(0.12, 0.15, 0.20), 0.6, 1.0), Transform3D.IDENTITY, n)
				f.add(f.frame(Forge.octagon(35.2, 45.7, 10.0), hole, -1, 1.4, 0.5), f.metal(Forge.SHELL, 0.28, 0.4), Transform3D.IDENTITY, n)
				f.add(f.frame(Forge.octagon(33.8, 44.3, 9.3), Forge.octagon(32.8, 43.3, 9.0), -7.0, -5.4, 0.1), f.glow(tone, 1.8), Transform3D.IDENTITY, n, false),
				Transform3D(Basis.IDENTITY, Forge.place(x, y)))
			var slab := f.hub(Forge.place(x, y))
			f.model(["tile", tone], func(n: Node3D) -> void:
				f.add(f.prism(edge, -2.6, 2.6, 0.8, true), f.metal(Color(0.30, 0.36, 0.45), 0.3, 0.5), Transform3D.IDENTITY, n)
				f.add(f.frame(Forge.octagon(33.4, 43.9, 9.2), Forge.octagon(32.4, 42.9, 8.8), -0.7, 0.7, 0.1), f.glow(tone, 2.2), Transform3D.IDENTITY, n, false), Transform3D.IDENTITY, slab)
			var faces := [f.add(top, f.paint(TILE, {"art": old, "at": here, "tone": tone}), Transform3D(Basis.IDENTITY, Vector3(0, 2.75 * S, 0)), slab, false),
				f.add(top, f.paint(TILE, {"art": fresh, "at": here, "tone": tone}), Transform3D(Basis(Vector3.BACK, PI), Vector3(0, -2.75 * S, 0)), slab, false)]
			well.visible = false
			slab.visible = false
			_tiles.append({"at": here, "well": well, "slab": slab, "faces": faces, "hole": [], "far": here.distance_to(at)})
	for one: Dictionary in cards:
		var sheet := f.card(one["texture"])
		sheet.visible = false
		_cards.append({"node": sheet, "info": one, "far": (one["at"] as Vector2).distance_to(at), "up": false})
	var room := Vector4(236.0 - at.x, 46.0 - at.y, 794.0 - at.x, 522.0 - at.y)
	var plane: Mesh = f._kept(["ripple"], func() -> Mesh:
		var mesh := PlaneMesh.new()
		mesh.size = Vector2(14, 14)
		return mesh)
	_ripple = f.add(plane, f.paint(RIPPLE, {"tone": tone, "room": room}), Transform3D(Basis.IDENTITY, spot(0, 0, 0.6)), null, false)
	_embers = cubes(FRONT, 190, shades(tone, 0.5), {"power": 1.1, "room": room}, spot())
	for i in 5: _lamps.append(f.lamp(Vector3.ZERO, tone, 0.0, 1.1))
	pose(0.0, 0.0, 0.0)


## 0-1: vuelta que lleva una casilla a esa distancia cuando la onda va por `front`.
static func turned(front: float, far: float) -> float:
	return clampf((front + LEAD - far) / WIDE, 0.0, 1.0)


## `charge` 0-1: la carta de campo se enciende; `front`: radio de la onda; `rest` 0-1: se apaga.
func pose(charge: float, front: float, rest: float) -> void:
	f.set_power(smoothstep(0.0, 0.7, charge) * (1.0 - rest))
	dial_frame(_home, charge * (1.0 - rest))
	for tile: Dictionary in _tiles: _pose_tile(tile, turned(front, tile["far"]))
	for card: Dictionary in _cards: _pose_card(card, turned(front, card["far"]))
	tune(_ripple, {"front": front, "power": 1.3 * smoothstep(0.0, 30.0, front) * (1.0 - rest)})
	_ripple.visible = front > 0.5
	tune(_embers, {"front": front, "t": front / 150.0, "on": smoothstep(0.0, 40.0, front) * (1.0 - rest)})
	for i in _lamps.size():
		# Luces repartidas por el arco de la onda que cae dentro de la mesa.
		var ray := Vector2.from_angle(lerpf(-1.25, 1.25, i / 4.0) + (0.0 if at.x < 500.0 else PI))
		var here := at + ray * maxf(front - 10.0, 0.0)
		_lamps[i].position = Forge.place(here.x, here.y, 14)
		_lamps[i].light_energy = 0.32 * float(Rect2(320, 80, 410, 440).has_point(here)) * smoothstep(0.0, 40.0, front) * (1.0 - rest)


func _pose_tile(tile: Dictionary, u: float) -> void:
	var busy := u > 0.0 and u < 1.0
	tile["well"].visible = busy
	tile["slab"].visible = busy
	if busy and tile["hole"].is_empty(): tile["hole"] = f.cut(tile["at"].x, tile["at"].y, 33.5, 44.0)
	elif not busy and not tile["hole"].is_empty():
		f.fill(tile["hole"])
		tile["hole"] = []
	if not busy: return
	var turn := PI * smoothstep(0.08, 0.92, u)
	var slab: Node3D = tile["slab"]
	slab.transform = Transform3D(Basis(Vector3.BACK, -turn), Forge.place(tile["at"].x, tile["at"].y, -2.9 + 44.0 * sin(PI * smoothstep(0.0, 1.0, u))))
	tile["well"].position.y = -1.6 * S * (1.0 - swell(u, 0.0, 0.12, 0.88, 1.0))
	var lit := swell(u, 0.02, 0.22, 0.78, 0.98)
	for face: MeshInstance3D in tile["faces"]: tune(face, {"dim": f.shade(), "lit": lit})


func _pose_card(card: Dictionary, u: float) -> void:
	var node: MeshInstance3D = card["node"]
	var busy := u > 0.0 and u < 1.0
	if busy != card["up"]:
		card["up"] = busy
		(card["info"]["hop"] as Callable).call(busy)
	node.visible = busy
	if not busy: return
	var high := sin(PI * u)
	node.transform = Transform3D(Basis(Vector3.BACK, 0.12 * sin(TAU * u)) * Basis(Vector3.UP, -float(card["info"]["roll"])), Forge.place(card["info"]["at"].x, card["info"]["at"].y, 0.4 + HOP * high))
	tune(node, {"still": 1.0 - 0.75 * high, "dim": f.shade()})


func close() -> void:
	for tile: Dictionary in _tiles:
		if not tile["hole"].is_empty(): f.fill(tile["hole"])
	for card: Dictionary in _cards:
		if card["up"]: (card["info"]["hop"] as Callable).call(false)
	_cards.clear()
	super()
