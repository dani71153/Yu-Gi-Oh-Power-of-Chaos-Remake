extends RefCounted
## Desde donde estan hechas las fotos de las mesas en 3D: las mismas tres camaras de Blender para todas.
## El duelo (PHOTO), desde arriba sin perspectiva (ABOVE) y lo de debajo, con mas angulo (BELOW).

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
