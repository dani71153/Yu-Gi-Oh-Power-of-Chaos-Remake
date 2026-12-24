extends "res://scenes/duel/duel_grave_light.gd"
## En el juego de Kaiba la carta rota viaja al cementerio en cubos de datos, y alli un escaner la
## reconstruye de abajo arriba (Pen de Kaiba, K13). Los tiempos son los de duel_grave_light.gd.

const Digital := preload("res://scenes/duel/duel_digital.gd")

var _holo: Node2D


func _init() -> void:
	super()
	_tint = Digital.CYAN
	_warmth = Color(0.85, 0.96, 1.0)
	_holo = _layer(_draw_holo, false)
	_holo.material = Digital.light_material()
	move_child(_holo, _shine.get_index())


func _refresh() -> void:
	super()
	_holo.queue_redraw()


## Los cubos van en el lienzo normal: con luz sumada perderian los colores de la carta.
func _draw_motes(_trip: Dictionary, _t: float, _plan_of: Dictionary, _goal: Vector2, _tone_of: Color) -> void:
	pass


func _draw_face() -> void:
	super()
	var cubes := Digital.Batch.new()
	for trip: Dictionary in _trips:
		var plan := _plan(trip)
		var run: float = (trip["age"] - trip["wait"] - plan["gather"] * 0.5) / (plan["fly"] + plan["gather"] * 0.5)
		if run <= 0.0 or run >= 1.35: continue
		var from: Vector2 = trip["at"]
		var goal := _middle(_grave_quad(trip["p"]))
		var bend := from.lerp(goal, 0.5) - Vector2(0, minf(150.0, 60.0 + from.distance_to(goal) * 0.35) if trip["full"] else 0.0)
		Digital.stream(cubes, CardDB.card_texture(int(trip["card"])), from, bend, goal, smoothstep(0.35, 1.3, run), smoothstep(0.0, 0.95, run), 90 if trip["full"] else 40, 26.0 if trip["full"] else 10.0, 4.6, trip["seed"], Digital.CYAN)
	cubes.flush(_face)


## La parte de la carta que falta por rellenar se ve como luz.
func _draw_holo() -> void:
	for trip: Dictionary in _trips:
		var plan := _plan(trip)
		var after: float = trip["age"] - trip["wait"] - plan["gather"] - plan["fly"]
		if after <= 0.0: continue
		var k := clampf((after - plan["trace"]) / plan["fill"], 0.0, 1.0)
		var top := 1.0 - ease(k, 0.6)
		if top > 0.0: Digital.slice(_holo, _grave_quad(trip["p"]), CardDB.card_texture(int(trip["card"])), 0.0, top, Color(Digital.CYAN, 0.9))
