extends RefCounted
## Lo que se ve cuando se rompe una mesa de Kaiba en 3D («Blindaje roto»; duel_field_damage_kaiba.gd): el suelo
## es grueso, las planchas caen al foso y debajo esta la maquinaria, en marcha. Aqui van sus medidas, donde se
## abre cada hueco y que se mueve en cada modulo; lo pinta duel_damage_pit_kaiba.gdshader.
##
## La maquinaria es un modelo de Blender hecho foto con la camara del duelo, con su altura: se ve con su fondo
## desde cualquier camara. Helices, engranajes y vastagos van sueltos y los mueve el juego. Lo empaqueta todo
## tools/table_pit_kaiba.py.

const Fans := preload("res://scenes/duel/duel_damage_fans_kaiba.gd")
const PATH := "res://assets/damage/pit_%s.webp"
const FILES := ["broken_0", "broken_1", "blow", "day", "lamps", "high", "parts"]
const SMOOTH := ["day", "lamps", "parts"]
## Modulos de 66 x 72 desde la esquina del suelo. F ventilador, G engranajes, P embolos; lo demas no se mueve:
## C placa de circuitos, H proyector, B bobina.
const MODULES := "CFPHGC" + "GHCFBP" + "FBGCPF" + "PCFBGH" + "HGCPFC" + "CFBHGP"
const KINDS := {"F": 1, "G": 2, "P": 3}
const PACES := {"F": 1.0, "G": 0.16, "P": 0.26}
## Huecos de cada mitad: x, y (en la imagen de la mesa), alcance y etapa. Los mapas salen de los mismos.
const HOLES := [[[266, 366, 74, 1.0], [198, 426, 78, 1.0], [390, 426, 76, 2.0], [136, 350, 62, 2.0], [452, 366, 64, 3.0], [300, 452, 60, 3.0],
		[388, 338, 50, 3.9], [138, 482, 50, 3.9], [452, 486, 52, 3.9]],
	[[327, 212, 78, 1.0], [138, 212, 72, 1.0], [392, 150, 74, 2.0], [260, 274, 62, 2.0], [200, 148, 66, 3.0], [454, 218, 62, 3.0],
		[450, 284, 50, 3.9], [300, 120, 50, 3.9], [136, 128, 48, 3.9]]]
const SHEET := Vector4(294.5, 109.5, 404, 224)     # lo que abarca el mapa de una mitad, en ella: centro y tamaño
const PLAY := Vector4(296.5, 300.0, 198.0, 216.0)   # el suelo hundido: centro y semilados, en la imagen de la mesa
const BLOW := 200.0                                 # lado del mapa de un golpe suelto
const BLOW_REACH := 78.0
const NEVER := Vector4(0, 0, 1, 99)                 # impacto que no sale nunca
## (x mesa, y mesa, altura, 1) -> (u*w, v*w, w) de la foto: la camara de Blender.
const PHOTO := [Vector4(0.020979991183, -0.004134336952, -0.002788645215, -4.733430862427),
	Vector4(0.0, 0.017867498100, -0.011242344044, -1.426531314850),
	Vector4(0.0, -0.008290376514, -0.005591928959, 12.574064254761)]


static func read() -> Dictionary:
	var images := {}
	for file: String in FILES:
		var image := Image.new()
		if image.load_webp_from_buffer(FileAccess.get_file_as_bytes(PATH % file)) != OK:
			push_error("No se pudo cargar %s" % (PATH % file))
			continue
		if file in SMOOTH: image.generate_mipmaps()
		if file == "high": image.convert(Image.FORMAT_L8)
		images[file] = image
	return images


## De la imagen de la mesa a las coordenadas de la mitad de `p`, y al reves.
static func half(p: int, at: Vector2) -> Vector2:
	return at - Vector2(0, 300) if p == 0 else Vector2(588, 303) - at


static func dress(sheet: ShaderMaterial, p: int, textures: Dictionary) -> void:
	var h: Basis = DuelCamera.style["to_screen"]
	var eye: Vector3 = Basis(h.x, h.y, DuelCamera.style["up"]).inverse() * -h.z
	var values := {"broken": textures.get("broken_%d" % p), "day": textures.get("day"), "lamps": textures.get("lamps"), "high_": textures.get("high"),
		"parts": textures.get("parts"), "spot": SHEET, "play": PLAY, "eye": eye - Vector3(DuelGeometry.FIELD_X, 0, 0)}
	for axis in 3: values["day_" + "xyw"[axis]] = PHOTO[axis]
	var kinds := PackedInt32Array()
	for letter in MODULES: kinds.append(KINDS.get(letter, 0))
	values["kinds"] = kinds
	var slab := PackedVector4Array()
	var table: String = (Engine.get_main_loop() as SceneTree).root.get_node("LauncherSettings").field
	for tone: Color in load("res://scenes/duel/duel_table_kaiba.gd").TABLES[table].SLAB: slab.append(Vector4(tone.r, tone.g, tone.b, 1.0))
	values["slab"] = slab
	var blows := PackedVector4Array()
	for hole: Array in HOLES[p]:
		var at := half(p, Vector2(hole[0], hole[1]))
		blows.append(Vector4(at.x, at.y, hole[2], hole[3]))
	while blows.size() < 12: blows.append(NEVER)
	values["blows"] = blows
	for key: String in values: sheet.set_shader_parameter(key, values[key])


## Lo que gira o va y viene, con los mismos tirones que los ventiladores de la mesa plana.
static func works() -> Fans:
	var cells := []
	var paces := []
	for i in MODULES.length():
		if not MODULES[i] in PACES: continue
		cells.append(i)
		paces.append(PACES[MODULES[i]])
	return Fans.new(cells, MODULES.length(), paces)
