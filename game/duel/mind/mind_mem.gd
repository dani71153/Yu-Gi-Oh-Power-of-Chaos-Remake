extends DuelMem
## La memoria del duelo con copias y borrados de 8 en 8 bytes. El resultado es el mismo que en
## DuelMem; la Estratega juega cientos de turnos de ensayo y ahí se nota.
## `stamp` cambia cada vez que cambia algo de los dos jugadores (manos, zonas, LP): mientras
## siga igual, lo calculado sobre la mesa sigue valiendo.

const TABLE := 0xa11940          # contador de colocaciones, los dos jugadores y las banderas
const TABLE_END := 0xa133f0

var stamp := 0
var _ticks := 0


func touch() -> void:
	_ticks += 1
	stamp = _ticks


func set_u8(addr: int, value: int) -> void:
	value &= 0xff
	if addr >= TABLE and addr < TABLE_END and bytes[addr - BASE] != value:
		touch()
	bytes[addr - BASE] = value


func set_u16(addr: int, value: int) -> void:
	value &= 0xffff
	if addr >= TABLE and addr < TABLE_END and bytes.decode_u16(addr - BASE) != value:
		touch()
	bytes.encode_u16(addr - BASE, value)


func set_u32(addr: int, value: int) -> void:
	value &= 0xffffffff
	if addr >= TABLE and addr < TABLE_END and bytes.decode_u32(addr - BASE) != value:
		touch()
	bytes.encode_u32(addr - BASE, value)


func clear(addr: int, size: int) -> void:
	if addr < TABLE_END and addr + size > TABLE:
		touch()
	var at := addr - BASE
	var end := at + size
	while at + 8 <= end:
		bytes.encode_s64(at, 0)
		at += 8
	while at < end:
		bytes[at] = 0
		at += 1


func copy(dst: int, src: int, size: int) -> void:
	if dst < TABLE_END and dst + size > TABLE:
		touch()
	if dst > src and dst < src + size:
		super(dst, src, size)   # se pisan hacia delante: con la copia intermedia del original
		return
	var from := src - BASE
	var to := dst - BASE
	var end := from + size
	while from + 8 <= end:
		bytes.encode_s64(to, bytes.decode_s64(from))
		from += 8
		to += 8
	while from < end:
		bytes[to] = bytes[from]
		from += 1
		to += 1
