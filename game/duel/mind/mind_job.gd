extends RefCounted
## Una decisión pensada en segundo plano: prueba cada jugada varias veces con repartos distintos
## de lo que no se ve y se queda con la que mejor acaba de media. Todas las jugadas se prueban
## con los mismos repartos, para compararlas en igualdad.

const Sim := preload("res://duel/mind/mind_sim.gd")
const MARGIN := 0.004           # la jugada de siempre solo se cambia si se gana algo de verdad
const BEHIND := 0.12            # una jugada tan por detrás de la mejor ya no se prueba más
const BASE_BEHIND := 0.30       # la de siempre aguanta más: es la referencia
const DOUBT := 1.0              # cuántas veces el error de la media hay que superar para cambiarla

var kind := 0
var key := 0
var photo := {}
var seed_value := 0
var limit_ms := 2000
var rounds := []                # [jugadas que siguen en pie, repartos por jugada]; 0 = todas
var plays: Array[Dictionary] = []
var scores: Array[PackedFloat32Array] = []   # por jugada, un valor por reparto

var started := 0                # cuándo empezó a pensar (ms)
var took := 0                   # lo que tardó
var _round := -1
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
		shared = mini(shared, scores[i].size())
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
		if _round < 0:
			_round = 0
			plays = sim.choices(photo, kind)
			for i in plays.size():
				scores.append(PackedFloat32Array())
			if plays.size() < 2:
				_over = true
			else:
				_queue_round()
		if _tasks.is_empty() and _running == 0 and not _over:
			_round += 1
			if _round < rounds.size():
				_queue_round()
			else:
				_over = true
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
			scores[task.x].append(value)
		_running -= 1
		_lock.unlock()
	sim.stopped = Callable()
	took = maxi(took, Time.get_ticks_msec() - started)


func _queue_round() -> void:
	var order := _alive.duplicate()   # una jugada descartada no vuelve
	if _round == 0:
		order.assign(range(plays.size()))
	order.sort_custom(func(a: int, b: int) -> bool: return _mean(a) > _mean(b) if _mean(a) != _mean(b) else a < b)
	var keep: int = rounds[_round][0]
	_alive = order
	if keep > 0:
		var top := _mean(order[0])
		var different: Array[int] = []   # dos jugadas con los mismos resultados son la misma
		for i: int in order:
			var twin := different.find_custom(func(k: int) -> bool: return scores[k] == scores[i])
			if twin >= 0:
				if i == 0:
					different[twin] = 0
			elif _mean(i) > top - (BASE_BEHIND if i == 0 else BEHIND) and (different.size() < keep or i == 0):
				different.append(i)
		order = different
		_alive = order
		if order.size() < 2:
			_over = true   # ya está claro
			return
	var first := scores[order[0]].size()
	for n in int(rounds[_round][1]):
		for i: int in order:
			_tasks.append(Vector2i(i, first + n))
