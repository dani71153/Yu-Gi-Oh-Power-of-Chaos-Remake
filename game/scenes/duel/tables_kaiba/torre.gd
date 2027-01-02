extends RefCounted
## La Torre KC en 3D (Pen de Kaiba, K54): la azotea, con el campo hundido, las bandejas de los montones en la
## primera orilla y la maquinaria en la segunda. La ciudad se ve por fuera y por el cristal de las casillas.
## Aqui solo van sus medidas y sus fotos; el trabajo comun lo hace duel_table_kaiba.gd. Para otra mesa, otro
## archivo como este y su linea en TABLES.

const FILES := "torre"             # assets/tables/torre_*.webp y torre.glb, de tools/sunken_table_kaiba.py
const PLAY := Vector4(296.5, 300.0, 198.0, 216.0)   # el suelo de juego, en la imagen de la mesa: centro y semilados
const LEDGE := 44.0                # altura de la orilla donde van los montones
const LIPS := [Vector2(524, 44), Vector2(558, 74)]   # lo mas alto que queda delante de las cartas: y de la mesa, altura
const LOW := Vector2(-64.0, 168.0) # altura de un cero de torre_high, y lo que mide entera
const GLASS := 0.80                # cuanto tapan las casillas lo de debajo...
const CLEAR := 0.42                # ...y con el paisaje de una magia de campo
const LAMPS := 2.6                 # cuanto mas se ven por el cristal las luces de debajo que lo demas
const TOWN := -1100.0              # altura a la que se ve la foto de la ciudad
const HAZE := Color(0.030, 0.042, 0.066)
## El suelo cortado, cuando se rompe: cristal, blindaje, aislante, chapa de abajo y el reves de la plancha que cae.
const SLAB := [Color(0.40, 0.62, 0.74), Color(0.20, 0.23, 0.28), Color(0.42, 0.22, 0.07), Color(0.27, 0.30, 0.35), Color(0.13, 0.18, 0.23)]
