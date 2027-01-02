extends RefCounted
## Una decisión pensada en segundo plano: prueba cada jugada varias veces con repartos distintos
## de lo que no se ve y se queda con la que mejor acaba de media. Todas las jugadas se prueban
## con los mismos repartos, para compararlas en igualdad. Es una carrera: en cada vuelta se retira
## la que ya va claramente por detrás, y los ensayos se gastan en las que siguen igualadas.

const Sim := preload("res://duel/mind/mind_sim.gd")
const MARGIN := 0.004           # la jugada de siempre solo se cambia si se gana algo de verdad
const DOUBT := 0.5              # cuántas veces el error de la media hay que superar para cambiarla
const BEHIND := 1.5             # a cuántos errores de la mejor se retira una jugada
const SPREAD := 0.05            # lo que baila como poco un ensayo: con tres repartos iguales aún no se sabe
const DEALS := 3                # repartos por vuelta y jugada; el doble cuando quedan dos

var kind := 0
var key := 0
var photo := {}
var seed_value := 0
var limit_ms := 2000
var budget := 120               # ensayos como mucho, entre todas las jugadas
var depth := 30                 # y repartos como mucho por jugada
var plays: Array[Dictionary] = []
var scores: Array[PackedFloat32Array] = []   # por jugada, un valor por reparto (NAN = sin acabar)

var started := 0                # cuándo empezó a pensar (ms)
var took := 0                   # lo que tardó
var _ready := false
var _alive: Array[int] = []      # las jugadas que aún pueden ganar
var _tasks: Array[Vector2i] = []
var _running := 0
var _over := false
var _lock := Mutex.new()
var _threads: Array[Thread] = []
var _stop := false


## Con 0 hilos piensa aquí mismo y no mira el reloj (pruebas repetibles).
func start(threads: int) -> void:
	started = Time.get_ticks_msec()
	if threads <= 0:
		limit_ms = 0
		_work()
		return
	for i in threads:
		var thread := Thread.new()
		_threads.append(thread)
		thread.start(_work, Thread.PRIORITY_LOW)


func finished() -> bool:
	for thread in _threads:
		if thread.is_alive():
			return false
	_join()
	return true


func cancel() -> void:
	_stop = true
	_join()


func _join() -> void:
	for thread in _threads:
		thread.wait_to_finish()
	_threads.clear()


func stopped() -> bool:
	return _stop


## Entre las que siguen en pie, comparadas con los mismos repartos. Con cartas ocultas las notas
## bailan mucho: la de siempre solo se cambia si la ventaja supera ese baile.
func best() -> Dictionary:
	var shared := 1 << 20
	for i in _alive:
		shared = mini(shared, _finished(i))
	if _alive.is_empty() or shared == 0:
		return plays[0]
	var chosen := _alive[0]
	for i in _alive:
		if _mean(i, shared) > _mean(chosen, shared):
			chosen = i
	if chosen != 0 and 0 in _alive:
		var gain := _mean(chosen, shared) - _mean(0, shared)
		var spread := 0.0
		for n in shared:
			spread += pow(scores[chosen][n] - scores[0][n] - gain, 2)
		if gain <= maxf(MARGIN, DOUBT * sqrt(spread / shared / maxi(1, shared - 1))):
			chosen = 0
	return plays[chosen]


## Repartos seguidos ya probados con esa jugada: si se acaba el tiempo a media vuelta, hay huecos.
func _finished(i: int) -> int:
	for n in scores[i].size():
		if is_nan(scores[i][n]):
			return n
	return scores[i].size()


func _mean(i: int, count := 0) -> float:
	var values := scores[i].slice(0, count) if count > 0 else scores[i]
	var sum := 0.0
	for v in values:
		sum += v
	return sum / maxi(1, values.size())


func _late() -> bool:
	return limit_ms > 0 and Time.get_ticks_msec() - started > limit_ms


func _work() -> void:
	var sim: Sim = Sim.new(photo.cards)
	sim.stopped = stopped
	while not _stop:
		_lock.lock()
		if not _ready:
			_ready = true
			plays = sim.choices(photo, kind)
			for i in plays.size():
				scores.append(PackedFloat32Array())
				_alive.append(i)
			_queue_round()
		if _tasks.is_empty() and _running == 0 and not _over:
			_drop()
			_queue_round()
		if _over or _late():
			_over = true
			_lock.unlock()
			break
		if _tasks.is_empty():
			_lock.unlock()
			OS.delay_msec(1)   # otro hilo termina la vuelta
			continue
		var task: Vector2i = _tasks.pop_front()
		_running += 1
		_lock.unlock()
		var value := sim.rehearse(photo, plays[task.x], seed_value + task.y * 7919)
		_lock.lock()
		if not _stop:
			scores[task.x][task.y] = value   # cada hilo acaba cuando acaba: el reparto manda el sitio
		_running -= 1
		_lock.unlock()
	sim.stopped = Callable()
	took = maxi(took, Time.get_ticks_msec() - started)


## Retira las que van claramente por detrás, y las que dan siempre lo mismo que otra.
func _drop() -> void:
	var order := _alive.duplicate()
	order.sort_custom(func(a: int, b: int) -> bool: return _mean(a) > _mean(b) if _mean(a) != _mean(b) else a < b)
	var top: int = order[0]
	var kept: Array[int] = []
	for i: int in order:
		var twin := kept.find_custom(func(k: int) -> bool: return scores[k] == scores[i])
		if twin >= 0:
			if i == 0:
				kept[twin] = 0   # si da igual, la de siempre
			continue
		var count := scores[i].size()
		var gap := _mean(top) - _mean(i)
		var spread := 0.0
		for n in count:
			spread += pow(scores[top][n] - scores[i][n] - gap, 2)
		if gap <= BEHIND * sqrt((spread / maxi(1, count - 1) + SPREAD * SPREAD) / count):
			kept.append(i)
	_alive = kept


func _queue_round() -> void:
	if _alive.size() < 2:
		_over = true   # ya está claro
		return
	var first := scores[_alive[0]].size()
	var more := DEALS if _alive.size() > 2 else DEALS * 2
	budget -= more * _alive.size()
	if first > 0 and budget < 0 or first >= depth:
		_over = true
		return
	for n in more:
		for i: int in _alive:
			scores[i].append(NAN)
			_tasks.append(Vector2i(i, first + n))
