extends RefCounted
## La Torre KC en 3D (Pen de Kaiba, K54): la azotea, con el campo hundido, las bandejas de los montones en la
## primera orilla y la maquinaria en la segunda. La ciudad se ve por fuera y por el cristal de las casillas.
## Aqui solo van sus medidas y sus fotos; el trabajo comun lo hace duel_table_kaiba.gd. Para otra mesa, otro
## archivo como este y su linea en TABLES.

const FILES := "torre"             # assets/tables/torre_*.webp y torre.glb, de tools/sunken_table_kaiba.py
const PLAY := Vector4(296.5, 300.0, 198.0, 216.0)   # el suelo de juego, en la imagen de la mesa: centro y semilados
const LEDGE := 44.0                # altura de la orilla donde van los montones
const ROOF := 74.0                 # y del borde de fuera
const LIPS := [Vector2(524, 44), Vector2(558, 74)]   # lo mas alto que queda delante de las cartas: y de la mesa, altura
const LOW := Vector2(-64.0, 168.0) # altura de un cero de torre_high, y lo que mide entera
const GLASS := 0.80                # cuanto tapan las casillas lo de debajo...
const CLEAR := 0.42                # ...y con el paisaje de una magia de campo
const TOWN := -1100.0              # altura a la que se ve la foto de la ciudad
const HAZE := Color(0.030, 0.042, 0.066)
## (x mesa, y mesa, altura, 1) -> (u*w, v*w, w) de cada foto: las camaras de Blender.
const PHOTO := [Vector4(0.011803176254, -0.004145188257, -0.002795964479, 0.096266269684),
	Vector4(0.0, 0.008785602637, -0.007689616643, 1.680995941162),
	Vector4(0.0, -0.008290376514, -0.005591928959, 12.574064254761)]
const ABOVE := [Vector4(0.001449275296, 0.0, 0.0, -0.260869562626),
	Vector4(0.0, 0.001449275296, 0.0, 0.065217405558),
	Vector4(0.0, 0.0, 0.0, 1.0)]
const BELOW := [Vector4(0.006463190541, -0.004145188257, -0.002795964479, 2.897088527679),
	Vector4(0.0, 0.002686728258, -0.006380204577, 4.954161643982),
	Vector4(0.0, -0.008290376514, -0.005591928959, 12.574064254761)]
