extends "res://duel/mind/mind_base.gd"
## Kaiba «Estratega»: antes de usar una magia, invocar, cambiar posiciones o atacar, prueba las jugadas posibles
## en copias del duelo (mind_job.gd) y hace la mejor. Mientras piensa la mesa sigue viva.
## Solo se crea si se elige en el lanzador; el resto de duelos usa Duel.

const Job := preload("res://duel/mind/mind_job.gd")
const Sim := preload("res://duel/mind/mind_sim.gd")

var threads := clampi(OS.get_processor_count() / 3, 2, 4)   # 0 = pensar de golpe (pruebas)
var budget := 120               # ensayos por decisión, como mucho
var limit_ms := {SPELL: 1200, SUMMON: 1500, POSITIONS: 800, ATTACK: 800, RESPONSE: 800}
var turn_ms := 3000             # lo que puede pensar en un turno entero; después, lo justo
var least_ms := 150
var thoughts := 0
var _spent := 0
var _spent_turn := -1
var _job: Job
var _names := PackedStringArray()


static func create(data_dir: String, game_id: String = "kaiba") -> Duel:
	var base := Duel.create(data_dir, game_id)
	if base == null:
		return null
	var duel: Duel = load("res://duel/mind/mind_duel.gd").new(base.cards)
	duel.rules_game = base.rules_game
	duel.native_version = base.native_version
	duel.m.bytes = base.m.bytes
	return duel


func f583cf0() -> int:
	var kind := decision()
	return super() if kind == 0 or _decided(kind) else 0


## En el turno del jugador: ¿activa una trampa ahora o la guarda?
func f569c30() -> int:
	return super() if _answers().is_empty() or _decided(RESPONSE) else 0


## Verdadero cuando ya hay jugada para esta mesa. Si no, la piensa y hay que volver a preguntar en
## el siguiente fotograma.
func _decided(kind: int) -> bool:
	var key := table_key(kind)
	if plan_key == key and not plan.is_empty():
		return true
	if _job != null and _job.key != key:
		stop_thinking()
	if _job == null:
		_think(kind, key)
	if not _job.finished():
		return false
	plan = _job.best()
	plan_key = key
	thoughts += 1
	_spent += _job.took
	_job = null
	return true


func _think(kind: int, key: int) -> void:
	if _names.is_empty():
		_names = Sim.copied_names(self)
	if _spent_turn != m.u16(0xa133f0):
		_spent_turn = m.u16(0xa133f0)
		_spent = 0
	_job = Job.new()
	_job.kind = kind
	_job.key = key
	_job.photo = Sim.photo(self, _names)
	_job.seed_value = key ^ m.u16(0xa133f0)
	_job.limit_ms = clampi(turn_ms - _spent, least_ms, limit_ms[kind])
	_job.budget = budget
	_job.start(threads)


## También al salir del duelo: los hilos no deben seguir cuando se cierra el juego.
func stop_thinking() -> void:
	if _job != null:
		_job.cancel()
	_job = null


func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE and _job != null:
		_job.cancel()   # aquí ya no se puede llamar a funciones propias
