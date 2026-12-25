extends RefCounted
## Una decisión pensada en segundo plano: prueba cada jugada varias veces con repartos distintos
## de lo que no se ve y se queda con la que mejor acaba de media. Todas las jugadas se prueban
## con los mismos repartos, para compararlas en igualdad.

const Sim := preload("res://duel/mind/mind_sim.gd")
const MARGIN := 0.004           # la jugada de siempre solo se cambia si se gana algo de verdad
const BEHIND := 0.12            # una jugada tan por detrás de la mejor ya no se prueba más

var kind := 0
var key := 0
var photo := {}
var seed_value := 0
var limit_ms := 2000
var rounds := []                # [jugadas que siguen en pie, repartos por jugada]; 0 = todas
var plays: Array[Dictionary] = []
var scores: Array[PackedFloat32Array] = []   # por jugada, un valor por reparto

var _round := -1
var _tasks: Array[Vector2i] = []
var _running := 0
var _over := false
var _started := 0
var _lock := Mutex.new()
var _threads: Array[Thread] = []
var _stop := false


## Con 0 hilos piensa aquí mismo y no mira el reloj (pruebas repetibles).
func start(threads: int) -> void:
	_started = Time.get_ticks_msec()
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


func best() -> Dictionary:
	var most := 0
	for values in scores:
		most = maxi(most, values.size())
	var chosen := -1
	for i in plays.size():
		if i > 0 and scores[i].size() * 2 < most:
			continue   # se descartó pronto
		if chosen < 0 or _mean(i) > _mean(chosen) + (MARGIN if chosen == 0 else 0.0):
			chosen = i
	return plays[maxi(chosen, 0)]


func _mean(i: int) -> float:
	var sum := 0.0
	for v in scores[i]:
		sum += v
	return sum / maxi(1, scores[i].size())


func _late() -> bool:
	return limit_ms > 0 and Time.get_ticks_msec() - _started > limit_ms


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


func _queue_round() -> void:
	var order := range(plays.size())
	order.sort_custom(func(a: int, b: int) -> bool: return _mean(a) > _mean(b) if _mean(a) != _mean(b) else a < b)
	var keep: int = rounds[_round][0]
	if keep > 0:
		var top := _mean(order[0])
		var different := []   # dos jugadas con los mismos resultados son la misma
		for i: int in order:
			if _mean(i) > top - BEHIND and different.size() < keep and not different.any(func(k: int) -> bool: return scores[k] == scores[i]):
				different.append(i)
		order = different
		if order.size() < 2:
			_over = true   # ya está claro
			return
	var first := scores[order[0]].size()
	for n in int(rounds[_round][1]):
		for i: int in order:
			_tasks.append(Vector2i(i, first + n))
