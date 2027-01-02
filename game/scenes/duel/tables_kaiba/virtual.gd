extends RefCounted
## El Mundo virtual en 3D (Pen de Kaiba, K55): prismas hexagonales que suben en terrazas y se sueltan por fuera,
## sobre un panal sin fin.
## Solo sus medidas; el trabajo comun lo hace duel_table_kaiba.gd. Que es cada cosa, en torre.gd.

const FILES := "virtual"
const PLAY := Vector4(296.5, 300.0, 198.0, 216.0)
const LEDGE := 44.0
const LIPS := [Vector2(525, 47), Vector2(548, 52), Vector2(565, 60), Vector2(582, 70)]
const LOW := Vector2(-64.0, 168.0)
const GLASS := 0.84
const CLEAR := 0.45
const LAMPS := 1.0
const TOWN := -700.0
const HAZE := Color(0.010, 0.032, 0.100)
const SLAB := [Color(0.30, 0.70, 0.95), Color(0.06, 0.16, 0.42), Color(0.10, 0.40, 0.80), Color(0.08, 0.20, 0.50), Color(0.05, 0.14, 0.36)]
