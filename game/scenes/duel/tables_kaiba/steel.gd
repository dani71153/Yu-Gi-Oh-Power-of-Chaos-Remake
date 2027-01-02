extends RefCounted
## La mesa Limpia en 3D (Pen de Kaiba, K55): una sola pieza de metal satinado, sin juntas ni cristal. Con una
## magia de campo las casillas se aclaran para dejar ver su paisaje.
## Solo sus medidas; el trabajo comun lo hace duel_table_kaiba.gd. Que es cada cosa, en torre.gd.

const FILES := "steel"
const PLAY := Vector4(296.5, 300.0, 198.0, 216.0)
const LEDGE := 44.0
const LIPS := [Vector2(526, 44), Vector2(557, 74), Vector2(589, 75)]
const LOW := Vector2(-64.0, 168.0)
const GLASS := 1.0
const CLEAR := 0.45
const LAMPS := 0.0
const TOWN := -240.0
const HAZE := Color(0.030, 0.040, 0.056)
const SLAB := [Color(0.30, 0.40, 0.50), Color(0.16, 0.21, 0.27), Color(0.07, 0.09, 0.12), Color(0.20, 0.25, 0.31), Color(0.11, 0.15, 0.20)]
const HOLE := [Vector4(33, 43, 9, 0), 0.0]   # hueco de sus casillas, como en HOLES de duel_relief_alive_kaiba.gd
