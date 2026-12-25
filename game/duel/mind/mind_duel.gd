extends "res://duel/mind/mind_base.gd"
## Kaiba «Estratega»: antes de invocar, cambiar posiciones o atacar, prueba las jugadas posibles
## en copias del duelo (mind_job.gd) y hace la mejor. Mientras piensa la mesa sigue viva.
## Solo se crea si se elige en el lanzador; el resto de duelos usa Duel.

const Job := preload("res://duel/mind/mind_job.gd")
const Sim := preload("res://duel/mind/mind_sim.gd")

var threads := 2                # 0 = pensar de golpe (pruebas)
var rounds := [[0, 2], [5, 2], [3, 4], [2, 4]]   # mind_job.gd
var limit_ms := {SUMMON: 1500, POSITIONS: 800, ATTACK: 800}
var thoughts := 0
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
	if kind == 0:
		return super()
	var key := table_key(kind)
	if plan_key == key and not plan.is_empty():
		return super()
	if _job != null and _job.key != key:
		stop_thinking()
	if _job == null:
		_think(kind, key)
	if not _job.finished():
		return 0
	plan = _job.best()
	plan_key = key
	thoughts += 1
	_job = null
	return super()


func _think(kind: int, key: int) -> void:
	if _names.is_empty():
		_names = Sim.copied_names(self)
	_job = Job.new()
	_job.kind = kind
	_job.key = key
	_job.photo = Sim.photo(self, _names)
	_job.seed_value = key ^ m.u16(0xa133f0)
	_job.limit_ms = limit_ms[kind]
	_job.rounds = rounds
	_job.start(threads)


## También al salir del duelo: los hilos no deben seguir cuando se cierra el juego.
func stop_thinking() -> void:
	if _job != null:
		_job.cancel()
	_job = null


func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE and _job != null:
		_job.cancel()   # aquí ya no se puede llamar a funciones propias
