extends "res://scenes/duel/duel_attack_elements.gd"
## Estrellas: ataque unico con figura para nueve monstruos (Pen 152-154 y 192-197). Es la capa que se
## crea (replay_viewer.gd) y amplia duel_attack_elements.gd. Reaper of the Cards sigue en
## duel_attack_star.gd. Sigue los pasos de siempre: sombra, embestida de la figura ("fly"), golpe
## ("blow") y vuelta; con el ataque corto la carta embiste ("lunge") y solo cambia el golpe.
##
## La figura se recorta de la ilustracion de la carta instalada con su contorno (`OUTLINES`).

## internal_id de CardDB -> estrella
const HEROES := {34: "mag", 21: "cal", 0: "dra", 37: "gai", 38: "cur", 36: "cha", 704: "tri", 40: "cel", 57: "kur",
	2000: "dra", 2034: "mag", 1901: "kur"}   # las del juego de Kaiba, con otra ilustracion
const HERO_TONES := {"mag": Color(0.75, 0.3, 1.0), "cal": Color(1.0, 0.92, 0.55), "dra": Color(0.45, 0.75, 1.0), "gai": Color(0.55, 0.68, 1.0),
	"cur": Color(1.0, 0.47, 0.15), "cha": Color(1.0, 0.82, 0.45), "tri": Color(1.0, 0.35, 0.25), "cel": Color(0.45, 1.0, 0.68), "kur": Color(1.0, 0.75, 0.45)}
## Donde espera la figura antes del golpe, desde su sitio ante el rival (en tamaños de figura /167)
const READY := {"mag": Vector2(78, 8), "cal": Vector2(-96, -30), "dra": Vector2(118, -18), "gai": Vector2(150, 0), "cur": Vector2(-170, -30),
	"cha": Vector2(0, -150), "tri": Vector2(0, 118), "cel": Vector2(-60, 40), "kur": Vector2(0, -24)}
## Hacia donde mira la figura en su ilustracion: -1 izquierda, 1 derecha, 0 de frente
const FACING := {"mag": 1.0, "cal": 0.0, "dra": -1.0, "gai": -1.0, "cur": -1.0, "cha": 1.0, "tri": 0.0, "cel": 0.0, "kur": 0.0}
## Las que cruzan la mesa: hacia donde van (Gaia galopa a la izquierda, Curse vuela a la derecha)
const TRAVEL_WAY := {"gai": -1.0, "cur": 1.0}
const SCALE := {"mag": 1.0, "cal": 1.05, "dra": 1.1, "gai": 0.95, "cur": 1.15, "cha": 1.05, "tri": 0.92, "cel": 0.9, "kur": 0.72}
## Parte del golpe (0-1) en que llega a la carta
const HIT_AT := {"mag": 0.32, "cal": 0.12, "dra": 0.22, "gai": 0.14, "cur": 0.2, "cha": 0.1, "tri": 0.1, "cel": 0.08, "kur": 0.1}
const HERO_END := [1.05, 0.6]           # segundos del golpe: completo y corto
const LANCE := Vector2(-0.79, 0.61)     # las lanzas de Gaia, como en su ilustracion
const LANCE_TONE := Color(0.62, 0.74, 1.0)
const CELT_TONES := [Color(0.4, 1.0, 0.65, 0.4), Color(0.8, 1.0, 0.88, 0.9), Color.WHITE]
const STAFF_TIP := {34: Vector2(0.957, 0.452), 2034: Vector2(0.757, 0.757)}   # el orbe del baculo de Dark Magician, en cada ilustracion
## Dark Magician ataca a distancia: espera junto a su propia carta (respecto a `_perch`, y su
## tamaño) y lanza una esfera negra en linea recta (Pen 201).
const MAGE_SIDE := Vector2(-128, 22)
const MAGE_SIZE := 1.0
const MAGE_BELOW := [215.0, -185.0]    # directo: distancia vertical al cristal (propio, rival)
## Ataque directo: la figura, mas pequeña que en la carta grande para que quepa en pantalla, y
## movida donde no tape su golpe en el cristal.
const DIRECT_SCALE := 0.74
const DIRECT_SHIFT := {"cal": Vector2(-150, 80), "cur": Vector2(0, 40)}
const MOUTH := Vector2(0.168, 0.444)        # boca de Blue-Eyes
## Contornos de las figuras, en fracciones de la ilustracion (_temp_claude/contornos.py)
const MAGICIAN := [
	[0.314, 0.011, 0.311, 0.019, 0.302, 0.019, 0.289, 0.030, 0.266, 0.067, 0.249, 0.079, 0.210, 0.130, 0.206, 0.156, 0.189, 0.183, 0.180, 0.214, 0.180, 0.230, 0.206, 0.252, 0.206, 0.267, 0.152, 0.320, 0.139, 0.339, 0.136, 0.392, 0.155, 0.435, 0.187, 0.443, 0.203, 0.457, 0.233, 0.466, 0.254, 0.464, 0.291, 0.495, 0.291, 0.508, 0.275, 0.522, 0.245, 0.517, 0.235, 0.525, 0.220, 0.525, 0.203, 0.519, 0.190, 0.531, 0.169, 0.531, 0.167, 0.539, 0.210, 0.541, 0.219, 0.534, 0.252, 0.539, 0.256, 0.532, 0.272, 0.532, 0.293, 0.541, 0.335, 0.543, 0.344, 0.549, 0.360, 0.674, 0.369, 0.690, 0.378, 0.743, 0.395, 0.767, 0.395, 0.778, 0.376, 0.797, 0.339, 0.804, 0.319, 0.823, 0.279, 0.840, 0.249, 0.866, 0.236, 0.905, 0.235, 0.937, 0.258, 0.939, 0.323, 0.891, 0.356, 0.881, 0.383, 0.883, 0.397, 0.864, 0.417, 0.861, 0.425, 0.869, 0.425, 0.879, 0.402, 0.915, 0.372, 0.946, 0.374, 0.970, 0.443, 0.967, 0.450, 0.977, 0.462, 0.977, 0.482, 0.965, 0.507, 0.965, 0.526, 0.982, 0.545, 0.984, 0.590, 0.956, 0.657, 0.943, 0.692, 0.943, 0.763, 0.972, 0.789, 0.977, 0.801, 0.987, 0.801, 0.994, 0.911, 0.994, 0.904, 0.965, 0.916, 0.953, 0.913, 0.929, 0.952, 0.905, 0.952, 0.884, 0.929, 0.818, 0.893, 0.743, 0.897, 0.717, 0.874, 0.698, 0.872, 0.674, 0.853, 0.655, 0.851, 0.635, 0.833, 0.621, 0.823, 0.590, 0.793, 0.570, 0.653, 0.568, 0.641, 0.558, 0.641, 0.546, 0.655, 0.534, 0.669, 0.534, 0.697, 0.520, 0.708, 0.520, 0.734, 0.536, 0.798, 0.541, 0.817, 0.532, 0.983, 0.513, 1.000, 0.505, 0.999, 0.478, 0.946, 0.455, 0.877, 0.445, 0.771, 0.449, 0.731, 0.462, 0.658, 0.464, 0.648, 0.471, 0.632, 0.471, 0.581, 0.413, 0.501, 0.406, 0.491, 0.394, 0.473, 0.332, 0.508, 0.305, 0.538, 0.307, 0.575, 0.262, 0.577, 0.231, 0.528, 0.180, 0.489, 0.173, 0.494, 0.151, 0.489, 0.127, 0.512, 0.119, 0.515, 0.072, 0.530, 0.057, 0.611, 0.019, 0.614, 0.011],
]
const SKULL := [
	[0.279, 0.042, 0.206, 0.124, 0.137, 0.230, 0.081, 0.368, 0.072, 0.447, 0.049, 0.476, 0.053, 0.493, 0.069, 0.515, 0.065, 0.655, 0.083, 0.755, 0.074, 0.799, 0.100, 0.840, 0.097, 0.890, 0.318, 0.891, 0.307, 0.828, 0.311, 0.775, 0.279, 0.741, 0.288, 0.696, 0.273, 0.679, 0.281, 0.642, 0.295, 0.640, 0.305, 0.683, 0.325, 0.724, 0.383, 0.767, 0.392, 0.767, 0.379, 0.736, 0.379, 0.705, 0.390, 0.691, 0.427, 0.705, 0.477, 0.698, 0.494, 0.703, 0.512, 0.720, 0.514, 0.737, 0.480, 0.727, 0.466, 0.729, 0.441, 0.758, 0.439, 0.770, 0.484, 0.787, 0.503, 0.802, 0.491, 0.840, 0.522, 0.866, 0.515, 0.891, 0.740, 0.891, 0.749, 0.869, 0.740, 0.869, 0.731, 0.852, 0.738, 0.831, 0.734, 0.787, 0.759, 0.772, 0.777, 0.772, 0.782, 0.778, 0.775, 0.838, 0.798, 0.871, 0.801, 0.890, 0.948, 0.891, 0.964, 0.826, 0.964, 0.784, 0.946, 0.736, 0.953, 0.688, 0.937, 0.667, 0.936, 0.640, 0.918, 0.633, 0.918, 0.621, 0.943, 0.570, 0.943, 0.536, 0.989, 0.503, 0.992, 0.467, 0.968, 0.443, 0.959, 0.344, 0.948, 0.315, 0.916, 0.262, 0.872, 0.226, 0.810, 0.223, 0.803, 0.218, 0.743, 0.110, 0.704, 0.054, 0.687, 0.038, 0.590, 0.038, 0.590, 0.079, 0.574, 0.084, 0.560, 0.077, 0.544, 0.103, 0.491, 0.103, 0.478, 0.077, 0.464, 0.077, 0.429, 0.093, 0.383, 0.081, 0.379, 0.067, 0.386, 0.038],
]
const WHITE_DRAGON := [
	[0.215, 0.035, 0.199, 0.055, 0.185, 0.100, 0.146, 0.132, 0.083, 0.213, 0.083, 0.226, 0.037, 0.301, 0.037, 0.322, 0.047, 0.334, 0.054, 0.395, 0.042, 0.438, 0.062, 0.452, 0.065, 0.471, 0.116, 0.510, 0.130, 0.548, 0.130, 0.566, 0.111, 0.609, 0.113, 0.625, 0.129, 0.621, 0.134, 0.606, 0.153, 0.599, 0.164, 0.584, 0.180, 0.575, 0.212, 0.573, 0.222, 0.565, 0.302, 0.568, 0.309, 0.548, 0.355, 0.531, 0.394, 0.532, 0.402, 0.515, 0.441, 0.519, 0.466, 0.512, 0.512, 0.512, 0.544, 0.541, 0.547, 0.573, 0.556, 0.585, 0.545, 0.635, 0.526, 0.642, 0.485, 0.635, 0.478, 0.642, 0.443, 0.637, 0.432, 0.643, 0.411, 0.643, 0.364, 0.676, 0.362, 0.712, 0.372, 0.725, 0.374, 0.756, 0.390, 0.763, 0.434, 0.806, 0.434, 0.826, 0.417, 0.845, 0.383, 0.866, 0.353, 0.900, 0.344, 0.926, 0.360, 0.953, 0.383, 0.949, 0.436, 0.926, 0.471, 0.919, 0.494, 0.900, 0.508, 0.898, 0.530, 0.884, 0.568, 0.888, 0.579, 0.881, 0.611, 0.883, 0.607, 0.873, 0.561, 0.854, 0.558, 0.842, 0.542, 0.833, 0.542, 0.814, 0.556, 0.773, 0.574, 0.756, 0.590, 0.755, 0.613, 0.756, 0.641, 0.778, 0.711, 0.801, 0.752, 0.833, 0.817, 0.867, 0.823, 0.895, 0.800, 0.949, 0.800, 0.994, 0.962, 0.994, 0.971, 0.967, 0.962, 0.903, 0.946, 0.878, 0.943, 0.852, 0.920, 0.823, 0.923, 0.797, 0.937, 0.796, 0.937, 0.789, 0.920, 0.767, 0.890, 0.756, 0.886, 0.741, 0.971, 0.638, 0.976, 0.609, 0.987, 0.597, 0.985, 0.520, 0.971, 0.491, 0.939, 0.455, 0.909, 0.447, 0.879, 0.425, 0.879, 0.401, 0.874, 0.394, 0.879, 0.295, 0.874, 0.278, 0.893, 0.257, 0.915, 0.259, 0.969, 0.312, 0.989, 0.341, 0.994, 0.360, 1.000, 0.365, 1.000, 0.011, 0.726, 0.011, 0.718, 0.033, 0.704, 0.045, 0.658, 0.042, 0.658, 0.031, 0.676, 0.011, 0.272, 0.011, 0.266, 0.019],
]
const FIERCE_KNIGHT := [
	[1.000, 0.069, 0.999, 0.069, 0.969, 0.048, 0.945, 0.060, 0.854, 0.064, 0.824, 0.043, 0.824, 0.033, 0.862, 0.024, 0.862, 0.011, 0.704, 0.011, 0.688, 0.030, 0.688, 0.045, 0.676, 0.054, 0.650, 0.054, 0.643, 0.048, 0.651, 0.011, 0.641, 0.011, 0.620, 0.042, 0.590, 0.040, 0.552, 0.018, 0.551, 0.011, 0.492, 0.011, 0.473, 0.054, 0.452, 0.059, 0.443, 0.054, 0.432, 0.031, 0.432, 0.011, 0.425, 0.011, 0.425, 0.091, 0.369, 0.146, 0.362, 0.223, 0.374, 0.233, 0.372, 0.254, 0.349, 0.279, 0.330, 0.281, 0.312, 0.298, 0.272, 0.373, 0.238, 0.390, 0.238, 0.397, 0.261, 0.414, 0.256, 0.449, 0.224, 0.478, 0.194, 0.486, 0.185, 0.495, 0.182, 0.510, 0.166, 0.513, 0.150, 0.525, 0.070, 0.671, 0.014, 0.758, 0.000, 0.768, 0.000, 0.799, 0.065, 0.736, 0.092, 0.719, 0.113, 0.719, 0.130, 0.729, 0.136, 0.778, 0.171, 0.808, 0.194, 0.808, 0.231, 0.777, 0.259, 0.736, 0.270, 0.736, 0.275, 0.744, 0.316, 0.741, 0.321, 0.744, 0.321, 0.760, 0.349, 0.746, 0.364, 0.746, 0.376, 0.758, 0.371, 0.775, 0.374, 0.831, 0.394, 0.849, 0.427, 0.850, 0.439, 0.859, 0.436, 0.902, 0.441, 0.922, 0.417, 0.943, 0.364, 0.939, 0.321, 0.961, 0.296, 0.985, 0.296, 0.994, 0.432, 0.994, 0.445, 0.980, 0.489, 0.970, 0.498, 0.961, 0.500, 0.949, 0.530, 0.920, 0.586, 0.896, 0.646, 0.837, 0.683, 0.813, 0.703, 0.794, 0.711, 0.773, 0.750, 0.746, 0.750, 0.725, 0.763, 0.707, 0.803, 0.693, 0.828, 0.671, 0.832, 0.630, 0.886, 0.551, 0.886, 0.534, 0.858, 0.513, 0.858, 0.500, 0.872, 0.479, 0.876, 0.426, 0.920, 0.373, 0.918, 0.363, 0.893, 0.360, 0.890, 0.349, 0.842, 0.300, 0.847, 0.250, 0.883, 0.213, 0.980, 0.178, 1.000, 0.175],
]
const CURSE := [
	[1.000, 0.130, 1.000, 0.141, 0.994, 0.141, 0.978, 0.110, 0.923, 0.050, 0.877, 0.026, 0.913, 0.084, 0.913, 0.175, 0.897, 0.213, 0.865, 0.236, 0.853, 0.235, 0.837, 0.201, 0.826, 0.197, 0.821, 0.279, 0.814, 0.300, 0.796, 0.324, 0.775, 0.334, 0.747, 0.360, 0.733, 0.354, 0.724, 0.262, 0.752, 0.189, 0.756, 0.142, 0.749, 0.142, 0.736, 0.185, 0.704, 0.238, 0.692, 0.238, 0.676, 0.225, 0.605, 0.235, 0.567, 0.269, 0.526, 0.334, 0.492, 0.339, 0.475, 0.353, 0.457, 0.351, 0.434, 0.315, 0.434, 0.295, 0.469, 0.240, 0.477, 0.219, 0.469, 0.219, 0.438, 0.252, 0.427, 0.252, 0.422, 0.243, 0.420, 0.158, 0.413, 0.158, 0.404, 0.190, 0.402, 0.307, 0.374, 0.349, 0.349, 0.404, 0.337, 0.406, 0.332, 0.394, 0.332, 0.353, 0.371, 0.276, 0.349, 0.283, 0.286, 0.339, 0.252, 0.339, 0.189, 0.312, 0.146, 0.269, 0.130, 0.231, 0.129, 0.202, 0.118, 0.202, 0.111, 0.195, 0.116, 0.148, 0.137, 0.091, 0.137, 0.079, 0.130, 0.079, 0.092, 0.117, 0.058, 0.165, 0.044, 0.230, 0.030, 0.252, 0.028, 0.320, 0.042, 0.358, 0.069, 0.382, 0.130, 0.413, 0.148, 0.430, 0.152, 0.447, 0.137, 0.460, 0.111, 0.471, 0.035, 0.471, 0.035, 0.478, 0.062, 0.495, 0.092, 0.502, 0.183, 0.500, 0.224, 0.488, 0.300, 0.488, 0.305, 0.491, 0.296, 0.555, 0.270, 0.580, 0.233, 0.587, 0.116, 0.590, 0.084, 0.609, 0.065, 0.649, 0.063, 0.690, 0.051, 0.705, 0.028, 0.763, 0.023, 0.838, 0.030, 0.857, 0.039, 0.859, 0.047, 0.814, 0.062, 0.785, 0.100, 0.744, 0.116, 0.736, 0.152, 0.739, 0.166, 0.729, 0.178, 0.729, 0.190, 0.739, 0.235, 0.739, 0.250, 0.727, 0.254, 0.717, 0.265, 0.717, 0.291, 0.736, 0.311, 0.761, 0.307, 0.790, 0.316, 0.799, 0.309, 0.826, 0.311, 0.855, 0.268, 0.873, 0.233, 0.874, 0.233, 0.881, 0.263, 0.888, 0.321, 0.883, 0.355, 0.867, 0.371, 0.852, 0.401, 0.797, 0.404, 0.778, 0.390, 0.765, 0.390, 0.749, 0.427, 0.703, 0.436, 0.667, 0.401, 0.690, 0.383, 0.686, 0.379, 0.669, 0.422, 0.635, 0.434, 0.611, 0.434, 0.599, 0.447, 0.585, 0.457, 0.585, 0.487, 0.606, 0.480, 0.647, 0.466, 0.650, 0.454, 0.645, 0.454, 0.661, 0.475, 0.684, 0.489, 0.686, 0.512, 0.661, 0.521, 0.637, 0.542, 0.608, 0.547, 0.570, 0.563, 0.543, 0.574, 0.543, 0.588, 0.563, 0.588, 0.577, 0.602, 0.604, 0.602, 0.626, 0.628, 0.662, 0.651, 0.684, 0.660, 0.684, 0.627, 0.613, 0.613, 0.548, 0.616, 0.527, 0.655, 0.529, 0.673, 0.515, 0.688, 0.515, 0.690, 0.500, 0.706, 0.495, 0.708, 0.519, 0.687, 0.522, 0.696, 0.578, 0.726, 0.602, 0.752, 0.602, 0.793, 0.580, 0.830, 0.541, 0.839, 0.520, 0.826, 0.524, 0.791, 0.553, 0.777, 0.551, 0.779, 0.522, 0.771, 0.522, 0.749, 0.566, 0.734, 0.568, 0.724, 0.553, 0.724, 0.481, 0.734, 0.471, 0.789, 0.452, 0.869, 0.449, 0.941, 0.454, 0.971, 0.437, 1.000, 0.440, 1.000, 0.378, 0.992, 0.382, 0.966, 0.361, 0.994, 0.271, 1.000, 0.262, 1.000, 0.262],
]
const CHAMPION := [
	[0.434, 0.028, 0.424, 0.103, 0.422, 0.218, 0.425, 0.226, 0.432, 0.226, 0.438, 0.214, 0.448, 0.214, 0.455, 0.238, 0.418, 0.245, 0.383, 0.278, 0.381, 0.295, 0.395, 0.288, 0.409, 0.293, 0.409, 0.329, 0.388, 0.349, 0.383, 0.385, 0.394, 0.394, 0.388, 0.431, 0.379, 0.440, 0.364, 0.440, 0.337, 0.404, 0.319, 0.402, 0.302, 0.385, 0.254, 0.322, 0.183, 0.190, 0.176, 0.190, 0.192, 0.271, 0.228, 0.351, 0.217, 0.397, 0.190, 0.401, 0.134, 0.377, 0.072, 0.331, 0.024, 0.283, 0.017, 0.283, 0.017, 0.454, 0.173, 0.495, 0.256, 0.529, 0.300, 0.556, 0.302, 0.565, 0.330, 0.573, 0.332, 0.589, 0.325, 0.609, 0.312, 0.608, 0.302, 0.570, 0.289, 0.570, 0.286, 0.578, 0.268, 0.578, 0.268, 0.585, 0.303, 0.647, 0.307, 0.678, 0.295, 0.719, 0.314, 0.717, 0.333, 0.825, 0.358, 0.855, 0.386, 0.874, 0.422, 0.873, 0.452, 0.811, 0.466, 0.816, 0.466, 0.859, 0.475, 0.859, 0.489, 0.775, 0.500, 0.775, 0.530, 0.796, 0.554, 0.799, 0.533, 0.765, 0.533, 0.724, 0.549, 0.702, 0.542, 0.654, 0.556, 0.616, 0.567, 0.616, 0.577, 0.631, 0.602, 0.635, 0.613, 0.647, 0.609, 0.664, 0.583, 0.659, 0.586, 0.679, 0.607, 0.720, 0.602, 0.777, 0.609, 0.797, 0.657, 0.850, 0.685, 0.864, 0.664, 0.813, 0.664, 0.796, 0.669, 0.790, 0.667, 0.751, 0.674, 0.743, 0.669, 0.688, 0.683, 0.657, 0.699, 0.654, 0.717, 0.628, 0.747, 0.616, 0.764, 0.599, 0.814, 0.597, 0.844, 0.577, 0.860, 0.577, 0.952, 0.635, 0.945, 0.584, 0.911, 0.537, 0.860, 0.498, 0.833, 0.467, 0.833, 0.455, 0.869, 0.419, 0.915, 0.425, 0.915, 0.418, 0.890, 0.411, 0.888, 0.399, 0.998, 0.320, 0.998, 0.260, 0.971, 0.262, 0.973, 0.214, 0.966, 0.194, 0.948, 0.172, 0.915, 0.149, 0.895, 0.146, 0.911, 0.214, 0.890, 0.225, 0.881, 0.269, 0.819, 0.356, 0.771, 0.354, 0.770, 0.370, 0.756, 0.372, 0.718, 0.361, 0.694, 0.346, 0.658, 0.346, 0.653, 0.342, 0.653, 0.325, 0.669, 0.267, 0.674, 0.194, 0.666, 0.197, 0.657, 0.236, 0.637, 0.271, 0.623, 0.267, 0.600, 0.228, 0.579, 0.207, 0.568, 0.213, 0.535, 0.211, 0.498, 0.182, 0.487, 0.182, 0.487, 0.218, 0.462, 0.218, 0.452, 0.204, 0.452, 0.190, 0.464, 0.185, 0.480, 0.141, 0.484, 0.086, 0.457, 0.028],
]
const TRI_HORN := [
	[0.259, 0.101, 0.261, 0.161, 0.281, 0.216, 0.284, 0.254, 0.355, 0.325, 0.353, 0.365, 0.333, 0.385, 0.323, 0.385, 0.282, 0.361, 0.259, 0.354, 0.212, 0.354, 0.196, 0.365, 0.169, 0.366, 0.150, 0.392, 0.092, 0.435, 0.063, 0.493, 0.062, 0.508, 0.072, 0.520, 0.077, 0.604, 0.092, 0.637, 0.102, 0.649, 0.109, 0.649, 0.109, 0.613, 0.122, 0.613, 0.146, 0.626, 0.152, 0.561, 0.175, 0.556, 0.183, 0.568, 0.190, 0.568, 0.189, 0.522, 0.231, 0.491, 0.272, 0.488, 0.311, 0.537, 0.305, 0.640, 0.261, 0.679, 0.245, 0.702, 0.242, 0.724, 0.249, 0.731, 0.242, 0.782, 0.228, 0.799, 0.213, 0.808, 0.169, 0.811, 0.136, 0.862, 0.079, 0.890, 0.058, 0.893, 0.026, 0.924, 0.019, 0.939, 0.042, 0.931, 0.060, 0.934, 0.058, 0.961, 0.067, 0.961, 0.084, 0.946, 0.115, 0.949, 0.120, 0.967, 0.102, 0.994, 0.190, 0.994, 0.196, 0.985, 0.295, 0.951, 0.339, 0.956, 0.376, 0.932, 0.402, 0.924, 0.475, 0.919, 0.519, 0.893, 0.549, 0.884, 0.551, 0.869, 0.540, 0.857, 0.521, 0.852, 0.491, 0.823, 0.459, 0.808, 0.464, 0.778, 0.480, 0.763, 0.544, 0.725, 0.662, 0.724, 0.671, 0.729, 0.671, 0.739, 0.643, 0.746, 0.630, 0.758, 0.630, 0.778, 0.644, 0.802, 0.641, 0.886, 0.676, 0.924, 0.734, 0.948, 0.854, 0.949, 0.909, 0.967, 0.937, 0.994, 0.987, 0.980, 0.990, 0.963, 1.000, 0.956, 1.000, 0.948, 0.992, 0.936, 0.992, 0.922, 0.973, 0.917, 0.890, 0.862, 0.890, 0.850, 0.902, 0.826, 0.925, 0.804, 0.932, 0.778, 0.929, 0.715, 0.900, 0.664, 0.902, 0.599, 0.876, 0.570, 0.879, 0.531, 0.862, 0.510, 0.865, 0.442, 0.872, 0.425, 0.870, 0.375, 0.862, 0.361, 0.865, 0.336, 0.858, 0.293, 0.849, 0.279, 0.851, 0.257, 0.839, 0.233, 0.807, 0.206, 0.789, 0.177, 0.743, 0.132, 0.727, 0.127, 0.763, 0.216, 0.763, 0.231, 0.745, 0.250, 0.745, 0.260, 0.770, 0.259, 0.777, 0.274, 0.775, 0.366, 0.761, 0.390, 0.745, 0.390, 0.724, 0.348, 0.697, 0.317, 0.697, 0.307, 0.724, 0.283, 0.743, 0.276, 0.743, 0.269, 0.717, 0.272, 0.685, 0.291, 0.669, 0.291, 0.666, 0.286, 0.671, 0.264, 0.713, 0.223, 0.713, 0.216, 0.673, 0.225, 0.634, 0.252, 0.620, 0.252, 0.613, 0.243, 0.613, 0.231, 0.630, 0.201, 0.653, 0.177, 0.653, 0.170, 0.634, 0.170, 0.628, 0.158, 0.628, 0.139, 0.639, 0.108, 0.630, 0.110, 0.607, 0.151, 0.560, 0.199, 0.544, 0.199, 0.535, 0.175, 0.538, 0.146, 0.531, 0.146, 0.491, 0.190, 0.478, 0.190, 0.471, 0.183, 0.473, 0.132, 0.489, 0.067, 0.480, 0.033, 0.489, 0.011, 0.473, 0.011, 0.439, 0.066, 0.397, 0.182, 0.388, 0.236, 0.378, 0.245, 0.360, 0.242, 0.309, 0.195, 0.279, 0.144, 0.266, 0.101],
]
const CELTIC := [
	[0.321, 0.011, 0.318, 0.019, 0.284, 0.038, 0.261, 0.060, 0.242, 0.107, 0.242, 0.142, 0.249, 0.166, 0.256, 0.166, 0.273, 0.141, 0.318, 0.103, 0.344, 0.103, 0.365, 0.120, 0.362, 0.146, 0.346, 0.166, 0.303, 0.166, 0.293, 0.219, 0.254, 0.221, 0.254, 0.228, 0.302, 0.279, 0.302, 0.291, 0.291, 0.305, 0.291, 0.322, 0.277, 0.344, 0.266, 0.382, 0.249, 0.385, 0.226, 0.360, 0.203, 0.354, 0.176, 0.339, 0.109, 0.339, 0.076, 0.356, 0.074, 0.382, 0.067, 0.390, 0.067, 0.454, 0.072, 0.481, 0.100, 0.508, 0.100, 0.536, 0.058, 0.743, 0.047, 0.751, 0.000, 0.751, 0.000, 0.792, 0.007, 0.794, 0.007, 0.806, 0.000, 0.808, 0.000, 0.994, 0.480, 0.994, 0.482, 0.961, 0.494, 0.949, 0.519, 0.939, 0.530, 0.939, 0.565, 0.958, 0.627, 0.955, 0.657, 0.977, 0.658, 0.994, 0.941, 0.994, 0.941, 0.982, 0.955, 0.965, 0.976, 0.963, 0.976, 0.948, 0.994, 0.926, 1.000, 0.926, 1.000, 0.936, 1.000, 0.679, 0.987, 0.679, 0.957, 0.642, 0.957, 0.625, 0.990, 0.544, 0.990, 0.524, 0.936, 0.416, 0.936, 0.402, 0.950, 0.389, 0.964, 0.356, 0.964, 0.329, 0.948, 0.313, 0.930, 0.307, 0.860, 0.307, 0.821, 0.320, 0.759, 0.365, 0.717, 0.375, 0.696, 0.373, 0.688, 0.344, 0.667, 0.301, 0.666, 0.281, 0.673, 0.274, 0.673, 0.264, 0.710, 0.231, 0.710, 0.225, 0.676, 0.219, 0.662, 0.170, 0.623, 0.175, 0.607, 0.166, 0.597, 0.154, 0.591, 0.132, 0.593, 0.115, 0.609, 0.103, 0.657, 0.103, 0.681, 0.119, 0.718, 0.156, 0.726, 0.156, 0.724, 0.112, 0.688, 0.052, 0.651, 0.023, 0.644, 0.011, 0.602, 0.011, 0.602, 0.036, 0.579, 0.066, 0.565, 0.064, 0.522, 0.011, 0.438, 0.011, 0.402, 0.062, 0.390, 0.072, 0.376, 0.072, 0.358, 0.055, 0.358, 0.040, 0.371, 0.021, 0.371, 0.011],
]
const KURIBOH := [
	[0.854, 0.113, 0.786, 0.084, 0.733, 0.047, 0.699, 0.052, 0.653, 0.072, 0.609, 0.079, 0.605, 0.066, 0.644, 0.021, 0.644, 0.011, 0.547, 0.011, 0.545, 0.047, 0.500, 0.072, 0.484, 0.072, 0.406, 0.040, 0.369, 0.018, 0.333, 0.019, 0.333, 0.028, 0.367, 0.066, 0.369, 0.086, 0.249, 0.089, 0.146, 0.161, 0.102, 0.207, 0.102, 0.214, 0.150, 0.207, 0.152, 0.219, 0.069, 0.291, 0.010, 0.438, 0.010, 0.452, 0.017, 0.452, 0.044, 0.425, 0.056, 0.426, 0.032, 0.507, 0.032, 0.561, 0.046, 0.686, 0.053, 0.686, 0.062, 0.643, 0.074, 0.642, 0.069, 0.710, 0.097, 0.700, 0.107, 0.737, 0.115, 0.744, 0.146, 0.746, 0.178, 0.802, 0.187, 0.801, 0.198, 0.755, 0.210, 0.753, 0.238, 0.797, 0.284, 0.843, 0.286, 0.857, 0.270, 0.861, 0.258, 0.871, 0.258, 0.884, 0.231, 0.922, 0.229, 0.941, 0.265, 0.934, 0.263, 0.958, 0.275, 0.960, 0.311, 0.939, 0.323, 0.939, 0.319, 0.967, 0.351, 0.958, 0.399, 0.958, 0.420, 0.937, 0.452, 0.919, 0.468, 0.919, 0.471, 0.936, 0.480, 0.936, 0.500, 0.902, 0.519, 0.881, 0.530, 0.881, 0.531, 0.912, 0.549, 0.912, 0.556, 0.919, 0.581, 0.924, 0.613, 0.949, 0.644, 0.951, 0.701, 0.975, 0.699, 0.953, 0.752, 0.960, 0.754, 0.939, 0.770, 0.944, 0.787, 0.941, 0.787, 0.927, 0.764, 0.891, 0.759, 0.871, 0.731, 0.859, 0.733, 0.847, 0.771, 0.825, 0.786, 0.794, 0.800, 0.794, 0.803, 0.828, 0.810, 0.828, 0.870, 0.756, 0.888, 0.756, 0.895, 0.777, 0.902, 0.777, 0.930, 0.714, 0.941, 0.714, 0.948, 0.725, 0.957, 0.724, 0.959, 0.654, 0.953, 0.609, 0.943, 0.596, 0.941, 0.546, 0.955, 0.544, 0.996, 0.589, 1.000, 0.589, 1.000, 0.500, 0.980, 0.438, 0.952, 0.397, 0.932, 0.354, 0.920, 0.342, 0.915, 0.322, 0.930, 0.320, 0.985, 0.360, 0.992, 0.360, 0.992, 0.342, 0.936, 0.250, 0.824, 0.166, 0.826, 0.154, 0.899, 0.158, 0.899, 0.151],
]
const MAGICIAN_KAIBA := [
	[0.051, 0.181, 0.064, 0.210, 0.079, 0.227, 0.081, 0.250, 0.047, 0.270, 0.047, 0.277, 0.073, 0.283, 0.106, 0.312, 0.142, 0.323, 0.146, 0.327, 0.147, 0.379, 0.153, 0.383, 0.142, 0.437, 0.122, 0.451, 0.116, 0.465, 0.060, 0.461, 0.060, 0.468, 0.077, 0.477, 0.091, 0.477, 0.116, 0.504, 0.116, 0.526, 0.127, 0.536, 0.139, 0.589, 0.146, 0.596, 0.159, 0.596, 0.163, 0.602, 0.195, 0.602, 0.197, 0.582, 0.210, 0.577, 0.212, 0.557, 0.223, 0.546, 0.235, 0.546, 0.246, 0.554, 0.269, 0.551, 0.305, 0.570, 0.321, 0.585, 0.321, 0.596, 0.256, 0.662, 0.261, 0.711, 0.253, 0.730, 0.324, 0.751, 0.324, 0.855, 0.341, 0.850, 0.348, 0.843, 0.377, 0.844, 0.392, 0.876, 0.397, 0.919, 0.424, 0.952, 0.432, 0.952, 0.441, 0.959, 0.497, 0.961, 0.528, 0.934, 0.540, 0.934, 0.550, 0.944, 0.550, 0.951, 0.557, 0.958, 0.564, 0.958, 0.579, 0.928, 0.582, 0.898, 0.573, 0.893, 0.573, 0.866, 0.579, 0.860, 0.609, 0.860, 0.635, 0.867, 0.650, 0.893, 0.656, 0.893, 0.657, 0.806, 0.669, 0.806, 0.729, 0.844, 0.739, 0.844, 0.779, 0.863, 0.807, 0.865, 0.837, 0.875, 0.880, 0.878, 0.901, 0.885, 1.000, 0.886, 1.000, 0.783, 0.943, 0.777, 0.927, 0.770, 0.908, 0.770, 0.860, 0.757, 0.854, 0.751, 0.835, 0.748, 0.804, 0.715, 0.784, 0.705, 0.776, 0.694, 0.732, 0.695, 0.722, 0.685, 0.690, 0.684, 0.650, 0.664, 0.607, 0.655, 0.607, 0.643, 0.616, 0.635, 0.632, 0.596, 0.696, 0.516, 0.718, 0.497, 0.723, 0.485, 0.718, 0.447, 0.706, 0.429, 0.666, 0.395, 0.666, 0.381, 0.673, 0.379, 0.673, 0.372, 0.656, 0.340, 0.627, 0.303, 0.627, 0.289, 0.635, 0.276, 0.620, 0.259, 0.523, 0.203, 0.418, 0.210, 0.407, 0.198, 0.405, 0.158, 0.415, 0.125, 0.422, 0.118, 0.422, 0.108, 0.412, 0.098, 0.412, 0.089, 0.400, 0.068, 0.398, 0.036, 0.391, 0.026, 0.381, 0.026, 0.369, 0.014, 0.351, 0.013, 0.222, 0.014, 0.190, 0.034, 0.187, 0.138, 0.183, 0.141, 0.182, 0.174, 0.159, 0.174, 0.143, 0.168, 0.089, 0.168],
	[0.226, 0.373, 0.246, 0.379, 0.240, 0.428, 0.209, 0.454, 0.215, 0.465, 0.375, 0.451, 0.375, 0.485, 0.361, 0.554, 0.293, 0.531, 0.215, 0.493, 0.186, 0.460, 0.195, 0.414],
	[0.504, 0.399, 0.533, 0.405, 0.622, 0.454, 0.602, 0.503, 0.567, 0.563, 0.539, 0.563, 0.533, 0.471],
]
const KURIBOH_KAIBA := [
	[0.781, 0.320, 0.762, 0.306, 0.719, 0.292, 0.719, 0.280, 0.732, 0.271, 0.731, 0.264, 0.675, 0.254, 0.606, 0.158, 0.602, 0.161, 0.612, 0.200, 0.610, 0.217, 0.597, 0.217, 0.574, 0.205, 0.527, 0.172, 0.511, 0.172, 0.425, 0.190, 0.331, 0.218, 0.326, 0.224, 0.361, 0.231, 0.362, 0.244, 0.316, 0.259, 0.273, 0.280, 0.261, 0.302, 0.239, 0.362, 0.212, 0.386, 0.192, 0.396, 0.218, 0.404, 0.219, 0.416, 0.182, 0.431, 0.203, 0.458, 0.203, 0.474, 0.170, 0.493, 0.206, 0.530, 0.205, 0.544, 0.187, 0.566, 0.162, 0.582, 0.162, 0.603, 0.150, 0.616, 0.111, 0.625, 0.110, 0.632, 0.129, 0.652, 0.153, 0.662, 0.153, 0.674, 0.146, 0.682, 0.150, 0.688, 0.176, 0.695, 0.192, 0.705, 0.193, 0.730, 0.238, 0.721, 0.252, 0.707, 0.328, 0.708, 0.329, 0.722, 0.309, 0.738, 0.308, 0.747, 0.339, 0.743, 0.410, 0.747, 0.411, 0.763, 0.400, 0.799, 0.438, 0.797, 0.441, 0.819, 0.484, 0.816, 0.491, 0.836, 0.498, 0.836, 0.531, 0.806, 0.547, 0.801, 0.577, 0.758, 0.593, 0.757, 0.616, 0.740, 0.630, 0.740, 0.642, 0.758, 0.636, 0.822, 0.650, 0.819, 0.672, 0.804, 0.683, 0.804, 0.696, 0.827, 0.703, 0.832, 0.729, 0.797, 0.741, 0.797, 0.751, 0.804, 0.756, 0.800, 0.764, 0.738, 0.762, 0.711, 0.739, 0.666, 0.728, 0.662, 0.731, 0.646, 0.742, 0.646, 0.746, 0.659, 0.755, 0.658, 0.788, 0.579, 0.788, 0.529, 0.809, 0.531, 0.812, 0.527, 0.796, 0.415, 0.796, 0.396, 0.807, 0.395, 0.808, 0.389],
]
## Las que cambian de dibujo. El contorno y, si los hay, los huecos entre los brazos.
const OTHERS := {2034: MAGICIAN_KAIBA, 1901: KURIBOH_KAIBA}
## Desde que altura de la ilustracion se funde la figura por abajo
const FADE_FROM := {"cal": 0.7, "tri": 0.8, "kur": 0.9}
const OUTLINES := {"mag": MAGICIAN, "cal": SKULL, "dra": WHITE_DRAGON, "gai": FIERCE_KNIGHT, "cur": CURSE, "cha": CHAMPION, "tri": TRI_HORN, "cel": CELTIC, "kur": KURIBOH}


func _kind_of(card: int) -> String:
	return HEROES[card] if HEROES.has(card) else super(card)


func _tone_of(card: int) -> Color:
	return HERO_TONES[HEROES[card]] if HEROES.has(card) else super(card)


func leads(card: int) -> bool:
	if HEROES.has(card): return style == "full" or (style == "auto" and not _shown.has(card))
	return super(card)


func _hero() -> bool:
	return not _it.is_empty() and HERO_TONES.has(str(_it["kind"]))


func sever(quad: PackedVector2Array, card: int, fallen: bool) -> void:
	super(quad, card, fallen)
	if _it["kind"] == "gai": _it["halves"] = _split(quad, LANCE * 100.0)


func hit_delay() -> float:
	return HIT_AT[_it["kind"]] * _ending() if _hero() else super()


func _stand() -> Array:
	var stand: Array = super()
	if not _it.get("direct", false) or not _hero(): return stand
	return [Vector2(stand[0]) + DIRECT_SHIFT.get(_it["kind"], Vector2.ZERO) * Vector2(1.0, 1.0 if _it["p"] == 0 else -1.0), float(stand[1]) * DIRECT_SCALE]


func _span() -> float:
	return _ending() if _hero() else super()


func _ending() -> float:
	return HERO_END[0 if _it["full"] else 1] if _hero() else super()


## Figura en franjas; se funde un poco por abajo, donde la corta la ilustracion.
func _bands(kind: String) -> Array:
	if not OUTLINES.has(kind): return super(kind)
	var card := int(_it.get("card", -1))
	var key: Variant = card if OTHERS.has(card) else kind
	if not _soft.has(key):
		var out := []
		var shapes := _carved(OTHERS.get(card, OUTLINES[kind]))
		var cuts := [0.0]
		var melt: float = FADE_FROM.get(kind, 0.86)
		for i in 7: cuts.append(lerpf(melt, 1.0, i / 6.0))
		for i in cuts.size() - 1:
			var band := PackedVector2Array([Vector2(-1, cuts[i]), Vector2(2, cuts[i]), Vector2(2, cuts[i + 1]), Vector2(-1, cuts[i + 1])])
			for shape: PackedVector2Array in shapes:
				for part: PackedVector2Array in Geometry2D.intersect_polygons(shape, band):
					var faces := Geometry2D.triangulate_polygon(part)
					if faces.is_empty(): continue
					var force := PackedFloat32Array()
					for spot in part: force.append(1.0 - smoothstep(melt, 1.0, spot.y))
					out.append([part, faces, force])
		_soft[key] = out
	return _soft[key]


## Contorno sin sus huecos: se parte por el centro de cada hueco para que ningun trozo lo rodee.
static func _carved(outline: Array) -> Array:
	var paths := outline.map(func(flat: Array) -> PackedVector2Array:
		var path := PackedVector2Array()
		for i in range(0, flat.size(), 2): path.append(Vector2(flat[i], flat[i + 1]))
		return path)
	var out := [paths[0]]
	for hole: PackedVector2Array in paths.slice(1):
		var middle := 0.0
		for spot in hole: middle += spot.x / hole.size()
		var next := []
		for side: Array in [[-1.0, middle], [middle, 2.0]]:
			var half := PackedVector2Array([Vector2(side[0], -1), Vector2(side[1], -1), Vector2(side[1], 2), Vector2(side[0], 2)])
			for piece: PackedVector2Array in out:
				for part: PackedVector2Array in Geometry2D.intersect_polygons(piece, half): next.append_array(Geometry2D.clip_polygons(part, hole))
		out = next
	return out


func _staff_tip() -> Vector2:
	return STAFF_TIP.get(int(_it.get("card", 34)), STAFF_TIP[34])


# --- la figura ---------------------------------------------------------------------------------

## Sitio, tamaño, giro, color y aplastado de la figura segun el paso.
func _pose() -> Dictionary:
	var kind := str(_it["kind"])
	var perch := _perch()
	var stand := _stand()
	var k: float = stand[1] / 167.0
	var home: Vector2 = stand[0]
	var ready := _ready_at()
	var size: float = stand[1] * SCALE[kind]
	if kind == "mag" and not _it["direct"]: size = float(perch[1]) * MAGE_SIZE
	if _it["step"] == "fly":
		var f: float = _it["f"]
		var go := smoothstep(0.0, 0.75, f)
		var born := smoothstep(0.0, 0.3, f)
		var at := (perch[0] as Vector2).lerp(ready, go)
		if kind == "kur": at.y -= 110.0 * k * sin(go * PI)
		var alpha := 1.0
		if kind == "cel": alpha = lerpf(1.0, 0.12, smoothstep(0.1, 0.4, f))
		# Se da la vuelta al salir de su carta si el golpe va hacia el otro lado.
		var swing := lerpf(1.0, _flip(), smoothstep(0.05, 0.3, f))
		return {"at": at, "size": lerpf(perch[1], size, go), "turn": 0.0, "tint": Color(DUSK.lerp(Color.WHITE, born), alpha), "squash": Vector2(swing, 1.0)}
	var u := _done()
	var hit: Vector2 = _it["hit"]
	var at := ready
	var turn := 0.0
	var alpha := 1.0
	var squash := Vector2.ONE
	var back := smoothstep(0.6, 0.92, u)
	match kind:
		"gai": at = ready.lerp(home + Vector2(-175, 0) * k, ease(smoothstep(0.0, 0.32, u), 0.6))
		"cur": at = ready.lerp(home + Vector2(175, -60) * k, smoothstep(0.0, 0.42, u))
		"cha":
			at = ready.lerp(home + Vector2(0, -12) * k, ease(smoothstep(0.0, HIT_AT[kind], u), 2.2))
			turn = 0.1 * sin(u * 9.0) * (1.0 - back)
		"tri": at = ready + Vector2(0, -34) * k * sin(clampf(u / 0.24, 0.0, 1.0) * PI)
		"mag":
			# Alza el baculo al lanzar y retrocede un poco con el empujon.
			var kick := sin(clampf(u / HIT_AT[kind], 0.0, 1.0) * PI)
			turn = -0.12 * kick
			at = ready + (ready - hit).normalized() * 8.0 * k * smoothstep(HIT_AT[kind] * 0.6, HIT_AT[kind], u) * (1.0 - smoothstep(0.4, 0.6, u))
		"dra": at = ready + Vector2(10, -4) * k * sin(clampf(u / 0.5, 0.0, 1.0) * PI)
		"cel":
			at = home + Vector2(120, -34) * k
			alpha = 0.6 * smoothstep(0.04, 0.12, u) * (1.0 - smoothstep(0.3, 0.5, u))
		"kur":
			var land := hit + Vector2(0, -22) * k
			var squish := sin(clampf(u / 0.22, 0.0, 1.0) * PI)
			squash = Vector2(1.0 + 0.3 * squish, 1.0 - 0.4 * squish)
			var hop := smoothstep(0.2, 0.62, u)
			at = land.lerp(perch[0], hop) - Vector2(0, 90.0 * k * sin(hop * PI))
			size = lerpf(size, perch[1], hop)
			back = smoothstep(0.55, 0.7, u)
	squash.x *= _flip()
	if _it["how"] == "held" and kind != "kur":
		at += (ready - hit).normalized() * 26.0 * k * sin(clampf((u - HIT_AT[kind]) / 0.3, 0.0, 1.0) * PI)
	if _it["how"] == "lost" or _it.get("fallen", false):
		var gone := smoothstep(HIT_AT[kind], HIT_AT[kind] + 0.35, u)
		return {"at": at + Vector2(0, 14) * k * gone, "size": size * (1.0 + 0.1 * gone), "turn": turn, "tint": Color(Color.WHITE.lerp(Color(0.3, 0.2, 0.42), gone), alpha * (1.0 - gone)), "squash": squash}
	if kind != "kur":
		at = at.lerp(perch[0], back)
		size = lerpf(size, perch[1], back)
	return {"at": at, "size": size, "turn": turn * (1.0 - back), "tint": Color(Color.WHITE.lerp(DUSK, back), alpha * (1.0 - smoothstep(0.35, 1.0, back))), "squash": squash}


## Donde espera la figura a dar su golpe: ante el rival o, Dark Magician, junto a su carta.
func _ready_at() -> Vector2:
	var kind := str(_it["kind"])
	if kind == "mag" and not _it["direct"]:
		var perch := _perch()
		return Vector2(perch[0]) + MAGE_SIDE * float(perch[1]) / 138.0
	var stand := _stand()
	if kind == "mag":
		# En el directo, de frente: bajo el cristal, con la punta del baculo en su vertical.
		var size: float = float(stand[1]) * SCALE[kind]
		return Vector2(_it["prey"]) + Vector2(-(_staff_tip().x - 0.5) * size, MAGE_BELOW[_it["p"]])
	var ready: Vector2 = stand[0] + READY[kind] * float(stand[1]) / 167.0
	if kind == "cha": ready.y = maxf(ready.y, 40.0)
	# En un ataque directo a la mesa (Kaiba) la figura es mas grande: que no la corte el borde.
	elif attack != null and attack.on_floor(): ready.y = maxf(ready.y, float(stand[1]) * SCALE[kind] * 0.5)
	return ready


## -1 si la figura va en espejo para mirar hacia su golpe.
func _flip() -> float:
	var kind := str(_it["kind"])
	var face: float = FACING[kind]
	if face == 0.0: return 1.0
	var way: float = TRAVEL_WAY.get(kind, 0.0)
	if way == 0.0:
		var ready := _ready_at()
		way = signf(Vector2(_it.get("prey", _it.get("hit", ready))).x - ready.x)
	return -1.0 if way != 0.0 and way != face else 1.0


func _draw_figure(pose: Dictionary) -> void:
	var size: float = pose["size"]
	_cutout(_it["kind"], pose["at"], Vector2(size, size) * Vector2(pose["squash"]), pose["turn"], pose["tint"])


## Punto de la ilustracion `uv` sobre la figura.
func _on_figure(pose: Dictionary, uv: Vector2) -> Vector2:
	var size: float = pose["size"]
	return Vector2(pose["at"]) + ((uv - Vector2(0.5, 0.5)) * size * Vector2(pose["squash"])).rotated(pose["turn"])


## De donde sale el golpe: la figura (baculo, boca) o, en el corto, la carta que embiste.
func _source(uv: Vector2) -> Vector2:
	if _it["full"] and _it["step"] in ["fly", "blow"]: return _on_figure(_pose(), uv)
	return _attacker_front()


func _draw_hero_shade() -> void:
	var power := smoothstep(0.0, 1.0, float(_it["power"]))
	var perch := _perch()
	var size: float = perch[1]
	var at: Vector2 = perch[0] + Vector2(0, 26.0 * (1.0 - power) + 2.0 * sin(_time * 3.0))
	_cutout(_it["kind"], at, Vector2(size, size) * (0.8 + 0.2 * power), 0.0, Color(DUSK, 0.95 * power))


# --- capas -------------------------------------------------------------------------------------

func _draw_light() -> void:
	if not _hero():
		super()
		return
	_pass = "light"
	var tone: Color = _it["tone"]
	match str(_it["step"]):
		"shade", "leave": _blob(_light, _perch()[0], Vector2(170, 150) * _near(_it["at"]), Color(tone, 0.5 * float(_it["power"])))
		"fly", "lunge": _blob(_light, _it["prey"], Vector2(190, 160) * float(_it["near"]), Color(tone, 0.5 * float(_it["f"])))
		"blow":
			var u := _done()
			var flash := smoothstep(HIT_AT[_it["kind"]] - 0.08, HIT_AT[_it["kind"]], u) * (1.0 - smoothstep(0.5, 1.0, u))
			_blob(_light, _it["hit"], Vector2(240, 200) * _n(), Color(tone, 0.75 * flash))


func _draw_face() -> void:
	if not _hero():
		super()
		return
	_pass = "face"
	match str(_it["step"]):
		"shade", "leave": _draw_hero_shade()
		"fly":
			_hero_fly_face()
			_draw_figure(_pose())
		"lunge": _hero_lunge(true)
		"blow":
			_hero_card()
			_hero_blow_face()
			if _it["full"]: _draw_figure(_pose())


func _draw_shine() -> void:
	if not _hero():
		super()
		return
	_pass = "shine"
	_glows.clear()
	match str(_it["step"]):
		"fly": _hero_fly_shine()
		"lunge": _hero_lunge(false)
		"blow":
			if _it.has("rest") and _it["kind"] == "cur" and _it["how"] == "cut": _draw_burning(_it["rest"], _wreck(), _it["near"])
			_hero_blow_shine()


func _draw_fire() -> void:
	super()
	if not _hero() or _it["kind"] != "cur" or _it["step"] != "blow": return
	var u := _done()
	var n := _n()
	var hit: Vector2 = _it["hit"]
	var row := (ROWS["fire"] + 0.5) / RAMPS.size()
	var power := 1.0 - smoothstep(0.7, 1.0, u)
	# Una linea de llamas que se enciende por donde pasa el dragon, de izquierda a derecha.
	for i in 9:
		var x := (i - 4) / 4.0
		var lit := smoothstep(0.0, 0.08, u - (HIT_AT["cur"] - 0.12 + 0.24 * (x + 1.0) / 2.0))
		var lick := 0.8 + 0.2 * sin(_time * (8.0 + i) + i * 1.9)
		var wide := (50.0 - 14.0 * absf(x)) * n
		_patch(_fire, hit + Vector2(x * 84.0, 24.0 - 4.0 * x) * n, Vector2(wide, wide * 2.2 * lick) * lit * (1.0 - 0.5 * smoothstep(0.55, 0.9, u)), Color(row, 1, 0, power))


func _draw_ether() -> void:
	super()
	if not _hero(): return
	_pass = "ether"
	var kind := str(_it["kind"])
	var step := str(_it["step"])
	if kind == "dra" and step == "blow":
		# El chorro blanco: sale de la boca, se estrecha con la distancia y se apaga al final.
		var u := _done()
		var n := _n()
		var from := _source(MOUTH)
		var hit: Vector2 = _it["hit"]
		var head := smoothstep(0.0, HIT_AT["dra"], u)
		var left := 1.0 - smoothstep(0.42, 0.62, u)
		if left > 0.0:
			var path := _wavy(from, from.lerp(hit, head), 3.0 * n, 2.0, 1.0, 20)
			_stream(_ether, path, 22.0 * n, 14.0 * n, Color(0.35, 0.62, 1.0, 0.9 * left))
			_stream(_ether, path, 11.0 * n, 7.0 * n, Color(0.75, 0.9, 1.0, left))
			_stream(_ether, path, 4.0 * n, 2.6 * n, Color(1, 1, 1, left))
	if kind == "mag" and step == "blow":
		# Estela de humo violeta tras la esfera negra.
		var u := _done()
		var at := HIT_AT["mag"] as float
		var left := 1.0 - smoothstep(at, at + 0.12, u)
		if left > 0.0:
			var path: Array = []
			for i in 12: path.append(_orb_at(maxf(u - 0.012 * (11 - i), 0.0)))
			_stream(_ether, path, 2.0 * _n(), 13.0 * _n(), Color(0.45, 0.15, 0.7, 0.55 * left))


# --- piezas ------------------------------------------------------------------------------------

## La esfera de Dark Magician: de la punta del baculo a la carta, en linea recta.
func _orb_at(u: float) -> Vector2:
	var k := ease(smoothstep(0.0, HIT_AT["mag"], u), 1.4)
	return _source(_staff_tip()).lerp(_it["hit"], k)


## Esfera negra: nucleo oscuro (cara) o borde magenta, halo y remolinos (brillo).
func _dark_orb(at: Vector2, radius: float, alpha: float, face: bool) -> void:
	if alpha <= 0.0 or radius < 0.5: return
	if face:
		_face.draw_circle(at, radius, Color(0.03, 0.0, 0.06, 0.95 * alpha))
		return
	var tone: Color = _it["tone"]
	_blob(_shine, at, Vector2.ONE * radius * 6.0, Color(0.5, 0.15, 0.85, 0.6 * alpha))
	_hoop(at, radius, 1.0, Color(1.0, 0.4, 0.9, alpha), maxf(1.2, radius * 0.18))
	for i in 3:
		var arm := PackedVector2Array()
		for j in 10:
			var q := j / 9.0
			arm.append(at + Vector2.from_angle(_time * 5.0 + i * TAU / 3.0 + q * 2.0) * radius * (1.15 + 0.4 * q) * Vector2(1, 0.8))
		_shine.draw_polyline(arm, Color(tone.lightened(0.3), 0.7 * alpha), 1.2, true)

## Tamaño del golpe en la mesa: 1 con la carta rota, menos contra el escudo o si cae.
func _n() -> float:
	return float(_it["near"]) * _might() / SIZE


## Parte de la carta rota hecha, desde que el golpe llega.
func _wreck() -> float:
	return clampf((_done() - HIT_AT[_it["kind"]]) / 0.55, 0.0, 1.0)


## Desde que llega el golpe, de 0 a 1 en `span` partes.
func _after(span: float) -> float:
	return clampf((_done() - HIT_AT[_it["kind"]]) / span, 0.0, 1.0)


## La carta rival rota a la manera de cada estrella.
func _hero_card() -> void:
	if not _it.has("rest"): return
	var quad: PackedVector2Array = _it["rest"]
	var near: float = _it["near"]
	var f := _wreck()
	var u := _done()
	if u < HIT_AT[_it["kind"]] and _it["kind"] != "gai":
		_draw_whole(quad)
		return
	match str(_it["kind"]):
		"gai": _draw_severed(quad, _it["halves"], 0.3 + 0.7 * f, near)
		"cur": _draw_burning(quad, f, near)
		"cel":
			var apart := ease(f, 0.4)
			for cell: Array in _cells(2, 2):
				var hub: Vector2 = (cell[0] + cell[2]) / 2.0
				var away := (_on_card(quad, hub) - _middle(quad)).normalized()
				_cell(quad, cell[0], cell[2], _it["front"], (away * 22.0 * apart + Vector2(0, 30.0 * f * f)) * near, (hub.x - 0.5) * 0.5 * apart, Color(1, 1, 1, 1.0 - smoothstep(0.55, 1.0, f)))
		"tri":
			if u < HIT_AT["tri"] + 0.16: _draw_whole(quad, Color(1, 0.92, 0.85))
			else: _draw_shards(quad, clampf((u - HIT_AT["tri"] - 0.16) / 0.5, 0.0, 1.0), near, Color(0.5, 0.35, 0.2), 30.0, 1.2)
		"mag": _draw_shards(quad, f, near, Color(0.55, 0.2, 0.7), -10.0, 2.5)
		"cal": _draw_shards(quad, f, near, Color(0.2, 0.2, 0.25), 20.0, 1.2)
		"dra": _draw_shards(quad, f, near, Color(0.75, 0.9, 1.0), -24.0, 1.0)
		"cha": _draw_shards(quad, f, near, Color(0.5, 0.7, 0.4), -6.0, 5.0)
		_: _draw_shards(quad, f, near, Color(0.6, 0.45, 0.3), 30.0, 1.5)


## Rayo de un color (Dark Magician).
func _zap(from: Vector2, to: Vector2, seed: int, wide: float, alpha: float, tone: Color) -> void:
	if alpha <= 0.0: return
	_rng.seed = seed
	var side := (to - from).orthogonal().normalized()
	var line := PackedVector2Array([from])
	for k in range(1, 8): line.append(from.lerp(to, k / 8.0) + side * _rng.randf_range(-1.0, 1.0) * from.distance_to(to) * 0.09)
	line.append(to)
	_shine.draw_polyline(line, Color(tone, 0.3 * alpha), wide * 4.0, true)
	_shine.draw_polyline(line, Color(tone, 0.8 * alpha), wide * 1.5, true)
	_shine.draw_polyline(line, Color(1, 0.92, 1, alpha), wide * 0.55, true)


## Cuerno de Tri-Horned Dragon: oscuro en la base y encendido en la punta.
func _horn(base: Vector2, tip: Vector2, wide: float, alpha: float) -> void:
	if alpha <= 0.0 or base.distance_to(tip) < 2.0: return
	var side := (tip - base).orthogonal().normalized() * wide
	var dark := Color(0.5, 0.36, 0.16, alpha)
	var mid := Color(0.86, 0.7, 0.36, alpha)
	var lit := Color(1.0, 0.95, 0.75, alpha)
	_face.draw_polygon(PackedVector2Array([base + side, base.lerp(tip, 0.55) + side * 0.5, tip, base.lerp(tip, 0.55) - side * 0.5, base - side]), PackedColorArray([dark, mid, lit, mid, dark]))


func _hoop(at: Vector2, radius: float, squash: float, tone: Color, wide: float) -> void:
	if tone.a <= 0.0 or radius < 1.0: return
	var points := PackedVector2Array()
	for i in 41: points.append(at + Vector2(cos(i * TAU / 40), sin(i * TAU / 40) * squash) * radius)
	_shine.draw_polyline(points, Color(tone, tone.a * 0.3), wide * 3.0, true)
	_shine.draw_polyline(points, tone, wide, true)


# --- antes del golpe ---------------------------------------------------------------------------

func _hero_fly_face() -> void:
	var f: float = _it["f"]
	var near: float = _it["near"]
	var pose := _pose()
	match str(_it["kind"]):
		"gai", "tri": _dust(Vector2(pose["at"]) + Vector2(0, 40) * near, Vector2(60, 26) * near, f, 16, 22.0 * near, Color(DIRT, 0.5))
		"cal": _storm(_it["prey"], near, smoothstep(0.3, 1.0, f) * 0.8)
		"cha": _dust(_it["prey"], Vector2(70, 26) * near, smoothstep(0.5, 1.0, f), 12, 20.0 * near, Color(0.6, 0.7, 0.55, 0.4))
		"mag": _dark_orb(_on_figure(pose, _staff_tip()), 0.045 * float(pose["size"]) * smoothstep(0.35, 1.0, f), smoothstep(0.35, 1.0, f), true)


func _hero_fly_shine() -> void:
	var f: float = _it["f"]
	var near: float = _it["near"]
	var pose := _pose()
	var tone: Color = _it["tone"]
	match str(_it["kind"]):
		"mag":
			# Carga la esfera en la punta del baculo, sobre su circulo de runas.
			var charge := smoothstep(0.35, 1.0, f)
			var size: float = pose["size"]
			_dark_orb(_on_figure(pose, _staff_tip()), 0.045 * size * charge, charge, false)
			_draw_rune_ring_shine(Vector2(pose["at"]) + Vector2(0, 0.42) * size, 0.42 * size * smoothstep(0.2, 0.7, f), 0.7 * smoothstep(0.2, 0.7, f), _time * 2.0)
		"dra":
			var mouth := _on_figure(pose, MOUTH)
			var charge := smoothstep(0.35, 1.0, f)
			_blob(_shine, mouth, Vector2(46, 42) * near * charge, Color(tone, 0.85))
			_blob(_shine, mouth, Vector2(18, 16) * near * charge, Color(1, 1, 1, 1))
			_rng.seed = int(_it["seed"]) + 3
			for i in 12:
				var a := _rng.randf() * TAU
				var life := fposmod(_rng.randf() + _time * 2.2, 1.0)
				var spot := mouth + Vector2.from_angle(a) * 60.0 * near * (1.0 - life)
				_shine.draw_line(spot, spot.lerp(mouth, 0.25), Color(0.8, 0.92, 1.0, charge * life), 1.4, true)
		"cal":
			var cloud := _cloud_at(_it["prey"], near)
			if f > 0.6: _bolt(cloud + Vector2(-50, 10) * near, cloud + Vector2(-70, 60) * near, int(_time * 12.0), 1.2 * near, 0.6 * sin(f * 30.0) * smoothstep(0.6, 0.8, f), 1)
		"cel":
			var at: Vector2 = pose["at"]
			for i in 6:
				var o := Vector2(-40 + i * 16, -50 + i * 6) * near
				_shine.draw_line(at + o, at + o + Vector2(70, -140) * near * 0.5, Color(0.8, 1, 0.9, 0.35 * sin(f * PI)), 1.0, true)
		"kur": _shine.draw_circle(pose["at"] + Vector2(0, 30) * near, 3.0, Color(1, 1, 1, 0))


## Mientras la carta embiste (ataque corto): un aviso pequeño de su golpe.
func _hero_lunge(face: bool) -> void:
	var f: float = _it["f"]
	var near: float = _it["near"]
	var tone: Color = _it["tone"]
	var front := _attacker_front()
	if face:
		if _it["kind"] in ["gai", "tri"]: _dust(front + Vector2(0, 30) * near, Vector2(40, 20) * near, f, 10, 18.0 * near, Color(DIRT, 0.45))
		if _it["kind"] == "cal": _storm(_it["prey"], near * 0.7, f * 0.6)
		return
	_blob(_shine, front, Vector2(46, 46) * near * f, Color(tone, 0.6 * f))
	_blob(_shine, front, Vector2(14, 14) * near * f, Color(1, 1, 1, 0.8 * f))


## El circulo de runas, en la capa de brillo.
func _draw_rune_ring_shine(at: Vector2, radius: float, alpha: float, turn: float) -> void:
	if alpha <= 0.0 or radius < 2.0: return
	var tone := Color(Color(_it["tone"]).lightened(0.25), alpha)
	for k: float in [1.0, 0.8]: _hoop(at, radius * k, 0.5, tone, 1.5)
	for start: float in [-PI / 2, PI / 2]:
		var star := PackedVector2Array()
		for i in 4: star.append(at + Vector2.from_angle(start + turn + i * TAU / 3) * radius * 0.8 * Vector2(1, 0.5))
		_shine.draw_polyline(star, tone, 1.2, true)


# --- el golpe ----------------------------------------------------------------------------------

func _hero_blow_face() -> void:
	var u := _done()
	var n := _n()
	var hit: Vector2 = _it["hit"]
	var at := HIT_AT[_it["kind"]] as float
	match str(_it["kind"]):
		"mag":
			# Un hueco oscuro que se traga la carta, con su aro de luz.
			if u < at: _dark_orb(_orb_at(u), lerpf(10.0, 15.0, u / at) * n, 1.0, true)
			var hole := smoothstep(at, at + 0.1, u) * (1.0 - smoothstep(0.55, 0.8, u))
			_face.draw_circle(hit, 20.0 * n * hole, Color(0.04, 0.0, 0.08, 0.9 * hole))
		"cal":
			_storm(hit, n, 1.0 - smoothstep(0.55, 0.95, u))
			_puff(hit + Vector2(0, -6) * n, 70.0 * n * _after(0.6), _time, 0.5 * (1.0 - _after(0.6)), Color(0.25, 0.24, 0.28))
		"gai": _dust(hit + Vector2(40, 26) * n, Vector2(110, 32) * n, smoothstep(0.0, 0.7, u), 22, 26.0 * n, Color(DIRT, 0.55))
		"cha": _dust(hit + Vector2(0, 20) * n, Vector2(120, 40) * n, _after(0.7), 18, 24.0 * n, Color(0.55, 0.62, 0.5, 0.45))
		"tri":
			# Tres cuernos atraviesan la carta desde abajo.
			var push := ease(smoothstep(at - 0.06, at + 0.04, u), 0.5)
			var gone := 1.0 - smoothstep(0.35, 0.55, u)
			for i in 3:
				var x := (i - 1) * 24.0 * n
				_horn(hit + Vector2(x, 46.0 * n), hit + Vector2(x * 1.3, (46.0 - 112.0 * push) * n), 7.5 * n, gone * smoothstep(at - 0.08, at - 0.04, u))
			_dust(hit + Vector2(0, 30) * n, Vector2(80, 30) * n, _after(0.6), 16, 22.0 * n, Color(DIRT, 0.5))
		"kur": _dust(hit + Vector2(0, 8) * n, Vector2(70, 24) * n, _after(0.5), 16, 20.0 * n, Color(0.55, 0.45, 0.35, 0.55))


func _hero_blow_shine() -> void:
	var u := _done()
	var n := _n()
	var hit: Vector2 = _it["hit"]
	var tone: Color = _it["tone"]
	var at := HIT_AT[_it["kind"]] as float
	var flash := smoothstep(at - 0.04, at, u) * (1.0 - smoothstep(at, at + 0.2, u))
	if flash > 0.0: _blob(_shine, hit, Vector2(130, 110) * n, Color(tone, 0.7 * flash))
	match str(_it["kind"]):
		"mag":
			if u < at: _dark_orb(_orb_at(u), lerpf(10.0, 15.0, u / at) * n, 1.0, false)
			_draw_rune_ring_shine(hit, 70.0 * n * smoothstep(at - 0.05, at + 0.1, u), 0.9 * (1.0 - smoothstep(0.5, 0.8, u)), _time * 2.0)
			var burst := _after(0.4)
			if burst > 0.0 and burst < 1.0:
				for i in 12:
					var a := i * TAU / 12.0 + 0.2
					var reach := (70.0 + 30.0 * sin(i * 2.7)) * n * ease(burst, 0.4)
					_zap(hit + Vector2.from_angle(a) * 14.0 * n, hit + Vector2(cos(a), sin(a) * 0.8) * reach, int(_it["seed"]) + i + int(_time * 15.0) % 2, 1.4 * n, 1.0 - burst, tone if i % 2 else Color(0.5, 0.2, 1.0))
			var hole := smoothstep(at, at + 0.1, u) * (1.0 - smoothstep(0.55, 0.8, u))
			_hoop(hit, 21.0 * n, 1.0, Color(1.0, 0.45, 0.95, 0.9 * hole), 1.6 * n)
			_sparks_from(hit, Vector2(0, -1), _after(0.5), 26, 110.0 * n)
		"cal":
			var cloud := _cloud_at(hit, n)
			var strike := smoothstep(at - 0.06, at, u) * (1.0 - smoothstep(0.38, 0.5, u))
			for i in 5:
				var x := (i - 2) * 38.0 * n
				var flick := 0.55 + 0.45 * sin(_time * 50.0 + i * 2.1)
				_bolt(cloud + Vector2(x, 14.0 * n), hit + Vector2(x * 0.25, 0), int(_it["seed"]) + i * 7 + int(_time * 14.0) % 3, (2.4 if i == 2 else 1.5) * n, strike * flick, 3)
			_sparks_from(hit, Vector2(0, -1), _after(0.5), 30, 120.0 * n)
		"dra":
			_blob(_shine, _source(MOUTH), Vector2(40, 36) * n, Color(1, 1, 1, 0.9 * (1.0 - smoothstep(0.35, 0.55, u))))
			var blast := _after(0.5)
			if blast > 0.0 and blast < 1.0:
				_hoop(hit, 90.0 * n * ease(blast, 0.4), 0.6, Color(0.6, 0.85, 1.0, 1.0 - blast), 2.6 * n)
				_hoop(hit, 60.0 * n * ease(blast, 0.4), 0.6, Color(0.9, 0.97, 1.0, 0.8 * (1.0 - blast)), 1.6 * n)
				_blob(_shine, hit, Vector2(70, 60) * n, Color(1, 1, 1, 0.9 * (1.0 - blast)))
			_rays(hit, 22, 30.0 * n, 150.0 * n, _after(0.4))
			_sparks_from(hit, Vector2(0, -1), _after(0.55), 34, 140.0 * n)
		"gai":
			var go := _after(0.3)
			var left := 1.0 - smoothstep(0.3, 0.55, u)
			for side: float in [-1.0, 1.0]:
				var c := hit + LANCE.orthogonal() * side * 12.0 * n
				var a := c - LANCE * 130.0 * n
				var b := c - LANCE * 130.0 * n + LANCE * 270.0 * n * ease(go, 0.5)
				if go > 0.0 and left > 0.0:
					_shine.draw_line(a, b, Color(LANCE_TONE, 0.3 * left), 8.0 * n, true)
					_shine.draw_line(a, b, Color(0.9, 0.95, 1.0, 0.9 * left), 1.8 * n, true)
			_sparks_from(hit, LANCE, _after(0.45), 24, 110.0 * n)
		"cur": _cinders(hit, 90.0 * n, 110.0 * n, 26, smoothstep(0.1, 0.3, u) * (1.0 - smoothstep(0.75, 1.0, u)))
		"cha":
			var grow := smoothstep(0.0, at + 0.1, u)
			var left := 1.0 - smoothstep(0.55, 0.9, u)
			for i in 4: _crescent(hit + Vector2(0, -6.0 * i) * n, (44.0 + 22.0 * i) * n * grow, _time * (5.0 - i * 0.6) + i * 1.6, 3.2 * n, left * (1.0 - i * 0.15))
			_sparks_from(hit, Vector2(0, -1), _after(0.5), 28, 120.0 * n)
		"tri":
			var gone := 1.0 - smoothstep(0.35, 0.55, u)
			var push := ease(smoothstep(at - 0.06, at + 0.04, u), 0.5)
			for i in 3:
				var x := (i - 1) * 24.0 * n
				_blob(_shine, hit + Vector2(x * 1.3, (46.0 - 112.0 * push) * n), Vector2(20, 20) * n, Color(1.0, 0.85, 0.5, 0.8 * gone * push))
			_sparks_from(hit, Vector2(0, -1), _after(0.5), 26, 110.0 * n)
		"cel":
			_draw_slash(hit, n, smoothstep(at - 0.06, at - 0.02, u), 1.0 - smoothstep(at + 0.08, at + 0.26, u), CELT_TONES, Vector2(-62, -58))
			_draw_slash(hit, n, smoothstep(at - 0.02, at + 0.02, u), 1.0 - smoothstep(at + 0.12, at + 0.3, u), CELT_TONES, Vector2(62, -58))
			_sparks_from(hit, Vector2(0, -1), _after(0.4), 20, 90.0 * n)
		"kur":
			var ring := _after(0.4)
			if ring > 0.0 and ring < 1.0:
				for r: float in [70.0, 96.0]: _hoop(hit + Vector2(0, 14) * n, r * n * ease(ring, 0.4), 0.32, Color(1.0, 0.86, 0.66, 0.7 * (1.0 - ring)), 1.6 * n)
