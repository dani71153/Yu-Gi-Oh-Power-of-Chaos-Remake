extends RefCounted
## Un campo de Kaiba. Cada magia de campo tiene su archivo en esta carpeta, con todo lo suyo: el paisaje, los
## colores, lo que flota y lo que hace con las cartas. Aqui esta lo que vale si un campo no dice otra cosa.
##
## El trabajo comun lo hacen dos motores, que preguntan a estos archivos: duel_relief_kaiba.gd (`relief`), el
## paisaje bajo la mesa, y duel_relief_alive_kaiba.gd (`alive`), lo que pasa sobre ella. Para cambiar un campo
## basta con su archivo; para uno nuevo, otro archivo y su linea en LANDS (duel_relief_kaiba.gd).

const STILL := "vec3 sway(vec3 p, vec3 k) { return vec3(0.0); }\n"

var terrain := ""                  # su nombre en duel_field_visual.gd, NAMES

# --- el paisaje --------------------------------------------------------------------------------

var life := ""                     # shader: `haze`, `sway` (corre los puntos del relieve) y `alive` (pinta la foto)
var deep := 0.9                    # luz bajo la mesa
var tone := Color.WHITE            # color de la onda que lo trae
var stain := Color(0, 0, 0, 0)     # tiñe las luces del cristal de las casillas; alfa, cuanto
var sea := {}                      # con agua: los datos de WATER
var sky := false                   # con las nubes de clouds.webp
var motes := []                    # lo que flota: los datos de MOTES, `many` y `add`
var fire := []                     # en hexagonos, lo que arde: color y fuerza
var mist := []                     # en hexagonos, la niebla: color y alturas


## Monta el paisaje en `root` y devuelve sus materiales.
func build(relief: Node2D, root: Node3D, common: Dictionary) -> Array:
	return relief.landscape(self, root, common) + relief.adrift(motes, root, common)


## Los shaders que conviene preparar al poner la mesa.
func shaders(relief: Node2D) -> Array: return relief.landscape_codes(self)


## En cada fotograma, despues de dar la hora a sus materiales.
func stir(_relief: Node2D, _paints: Array, _delta: float) -> void: pass


# --- las cartas --------------------------------------------------------------------------------

var lives := false                 # si responde a las cartas
var rug := ""                      # shader del suelo de una casilla: `rug_high` y `rug` (RUGS)
var ends := 0.0                    # segundos que tarda en llenarse la casilla que se vacia
var soak := 0                      # lo que entra en las grietas (duel_damage_armor_kaiba.gdshader): 1 agua, 2 lava, 3 niebla, 4 luz, 5 plasma
var soak_tone := Color.WHITE       # y el color de las tres ultimas; al agua solo la tiñe
var floats := Vector2.ZERO         # cuanto flota la carta que favorece: reposo y vaiven


## Mas shaders que preparar, los de sus efectos.
func codes(_alive: Node2D) -> Array: return []


## Un golpe en la mesa: `power` de 0 a 1. La onda por el paisaje ya la pone `alive`.
func blow(_alive: Node2D, _at: Vector2, _power: float) -> void: pass


## Cae un monstruo pesado.
func thud(_alive: Node2D, _at: Vector2, _weight: float) -> void: pass


## Una casilla se queda vacia; `at`, el centro de su hueco. El suelo (`rug`) ya empieza a llenarla.
func fill(_alive: Node2D, _at: Vector3) -> void: pass


## En cada fotograma, con el campo puesto: lo que va por su cuenta sobre la mesa.
func live(_alive: Node2D, _delta: float) -> void: pass


## Lo que lleva, ademas del suelo, la casilla que se abre. `shape`, su hueco (HOLES).
func dress(_alive: Node2D, _cell: Dictionary, _shape: Array) -> void: pass
