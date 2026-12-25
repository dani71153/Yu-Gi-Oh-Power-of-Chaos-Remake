extends SceneTree
## Dibuja la maquinaria que se ve por los huecos de la mesa de Kaiba («Blindaje roto») desde arriba, con las
## piezas de duel_forge_kaiba.gd: game/assets/damage/kaiba_under.webp y, solo sus luces, kaiba_lights.webp.
## Las aspas de los ventiladores van aparte para que giren (duel_damage_fans_kaiba.gd): kaiba_fan.webp es
## una hélice y kaiba_fans.webp, en blanco, dónde se ve cada una entre tuberías y cables.
##
##     godot --path game --position 5000,5000 -s ../tools/field_damage_kaiba.gd
const F := preload("res://scenes/duel/duel_forge_kaiba.gd")
const OUT := "res://assets/damage/kaiba_%s.webp"
const S := 0.01
var f; var view: SubViewport; var hub: Node3D; var rng := RandomNumberGenerator.new(); var lit := []; var blades := []; var wells := []; var cells := []
func _init() -> void: _run.call_deferred()
func put(mesh: Mesh, mat: Material, x: float, y: float, z: float, basis := Basis.IDENTITY) -> MeshInstance3D: return f.add(mesh, mat, Transform3D(basis, Vector3(x, y, z) * S), hub)
func light(mesh: Mesh, tone: Color, power: float, x: float, y: float, z: float) -> void: lit.append(put(mesh, f.lamp_paint(tone, power), x, y, z))
func propeller(x: float, z: float, black: Material, pale: Material) -> void:
	for i in 7:
		var a := i * TAU / 7
		blades.append(put(f.box(11.5, 1, 4.6, 1), black, x + cos(a) * 7, -48.5, z + sin(a) * 7, Basis(Vector3.UP, -a) * Basis(Vector3.RIGHT, 0.5)))
	blades.append(put(f.tube(4, 3.4, 6, 18), pale, x, -47, z))
	wells.append(put(f.tube(13.4, 13.4, 0.6, 40), f.lamp_paint(Color.WHITE, 1.0), x, -48.4, z))
func frame() -> Image:
	for i in 4: await process_frame
	await RenderingServer.frame_post_draw
	return view.get_texture().get_image()
func _run() -> void:
	await process_frame
	root.unfocusable = true; root.get_node("Game").current_game = "kaiba"
	DuelCamera.style = DuelCamera.fixed("master")
	f = F.new(); root.add_child(f)
	for i in 2: await process_frame
	view = SubViewport.new(); view.size = Vector2i(2280, 1200); view.own_world_3d = true; view.msaa_3d = Viewport.MSAA_4X; view.render_target_update_mode = SubViewport.UPDATE_ALWAYS; root.add_child(view)
	hub = Node3D.new(); view.add_child(hub); rng.seed = 11
	var cam := Camera3D.new(); cam.projection = Camera3D.PROJECTION_ORTHOGONAL; cam.size = 3.0; cam.transform = Transform3D(Basis(Vector3.RIGHT, -PI / 2), Vector3(2.85, 8, 1.5)); hub.add_child(cam); cam.current = true
	var env := Environment.new(); env.background_mode = Environment.BG_COLOR; env.background_color = Color.BLACK
	var sky := Sky.new(); var sm := ShaderMaterial.new(); sm.shader = Shader.new(); sm.shader.code = F.STUDIO; sky.sky_material = sm; env.sky = sky; env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY; env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY; env.ambient_light_energy = 0.6
	var w := WorldEnvironment.new(); w.environment = env; hub.add_child(w)
	var sun := DirectionalLight3D.new(); sun.transform.basis = Basis(Vector3.UP, 0.6) * Basis(Vector3.RIGHT, -0.85); sun.light_energy = 1.5; sun.shadow_enabled = true; hub.add_child(sun)
	var dark = f.metal(Color(0.10, 0.12, 0.16), 0.5, 0.8, 0.6); var mid = f.metal(Color(0.24, 0.28, 0.35), 0.4, 0.7, 0.8); var pale = f.metal(Color(0.55, 0.60, 0.68), 0.35, 0.6, 0.85); var black = f.metal(Color(0.04, 0.045, 0.06), 0.6, 0.3, 0.2); var copper = f.metal(Color(0.85, 0.45, 0.22), 0.28, 0.4, 0.9); var board = f.metal(Color(0.03, 0.17, 0.13), 0.5, 0.4, 0.2)
	put(f.box(640, 4, 360), dark, 285, -60, 150)
	# Modulos de 38 x 37.5.
	for gx in 15:
		for gy in 8:
			var x := 19.0 + gx * 38.0; var z := 18.75 + gy * 37.5; var kind := rng.randi() % 6
			put(f.box(36, 6, 35.5, 2), mid if rng.randf() < 0.4 else dark, x, -56, z)
			match kind:
				0, 1:
					put(f.box(31, 2, 30, 1), board, x, -52, z)
					for i in 9: put(f.box(3 + rng.randi() % 3 * 2.5, 3, 3 + rng.randi() % 3 * 2, 0.4), black, x - 11 + i % 3 * 11 + rng.randf_range(-2, 2), -50, z - 10 + i / 3 * 10 + rng.randf_range(-2, 2))
					for i in 5: put(f.box(rng.randf_range(8, 20), 0.6, 0.7), copper, x + rng.randf_range(-6, 6), -50.8, z - 13 + i * 6.4)
					for i in 4: light(f.box(1.5, 1.2, 1.5, 0.2), [Color(0.1, 0.9, 1.0), Color(1.0, 0.55, 0.1), Color(0.2, 1.0, 0.4)][rng.randi() % 3], 2.2, x + rng.randf_range(-14, 14), -49.6, z + rng.randf_range(-13, 13))
				2:
					put(f.frame(F.ngon(16, 24), F.ngon(13.5, 24), -54, -46, 0.8), pale, x, 0, z)
					cells.append(gx + gy * 15)
					propeller(x, z, black, pale)
				3:
					for i in 9: put(f.box(2.0, 9, 30, 0.3), pale, x - 14 + i * 3.5, -49, z)
				4:
					put(f.box(26, 10, 24, 3), pale, x, -49, z)
					put(f.box(16, 1.4, 5, 0.6), black, x, -43.6, z - 4)
					for i in 4: light(f.box(2.2, 1, 2.2, 0.2), Color(0.1, 0.8, 1.0) if i else Color(1.0, 0.2, 0.1), 2.4, x - 6 + i * 4, -42.8, z - 4)
					for s in [-1, 1]: put(f.prism(F.ngon(1.6, 6), 0, 1.4, 0.3), pale, x + s * 10, -44, z + 8)
				5:
					put(f.tube(12, 12, 8, 26), mid, x, -49, z); put(f.ring(10, 1.6, 30), copper, x, -44.6, z); light(f.tube(4, 4, 2, 20), Color(0.1, 0.8, 1.0), 1.6, x, -44, z)
	# Tuberias gordas y haces de cables por encima.
	for i in 7:
		var z := 14.0 + i * 46.0; var r := rng.randf_range(4.0, 7.0)
		f.rod(Vector3(-20, -38, z) * S, Vector3(590, -38, z) * S, r, [pale, mid, copper][i % 3], hub)
		for k in 9: put(f.tube(r + 1.6, r + 1.6, 5, 24), mid if i % 3 == 0 else pale, 30 + k * 66 + i * 9, -38, z, Basis(Vector3.BACK, PI / 2))
	for i in 9:
		var x := 26.0 + i * 65.0 + rng.randf_range(-10, 10); var r := rng.randf_range(2.6, 4.6)
		f.rod(Vector3(x, -27, -20) * S, Vector3(x, -27, 320) * S, r, [mid, pale, copper][i % 3], hub)
		for k in 6: put(f.tube(r + 1.3, r + 1.3, 4, 20), pale if i % 3 == 0 else mid, x, -27, 20 + k * 55 + i * 6, Basis(Vector3.RIGHT, PI / 2))
	var tones := [Color(0.62, 0.05, 0.05), Color(0.04, 0.20, 0.62), Color(0.75, 0.50, 0.05), Color(0.06, 0.07, 0.09), Color(0.35, 0.38, 0.42)]
	for i in 46:
		var points := []; var a := Vector3(rng.randf_range(-20, 590), -24, rng.randf_range(-20, 320)); var way := rng.randf() * TAU
		for k in 44:
			points.append(a * S); way += rng.randf_range(-0.28, 0.28); a += Vector3(cos(way), 0, sin(way)) * 5.5; a.y = -24 + 7 * sin(k * 0.35 + i)
		f.add(F.hose(points, rng.randf_range(0.9, 1.7), 8), f.metal(tones[i % 5], 0.42, 0.3, 0.15), Transform3D.IDENTITY, hub)
	for n in blades + wells: n.visible = false
	for i in 12: await process_frame
	_save("under", 0.86, await frame())
	for n in hub.find_children("*", "MeshInstance3D", true, false):
		if not n in lit: n.material_override = f.lamp_paint(Color.BLACK, 0.0)
	_save("lights", 0.92, await frame())
	for n in lit: n.material_override = f.lamp_paint(Color.BLACK, 0.0)
	for n in wells: n.visible = true; n.material_override = null
	var seen: Image = await frame()
	seen.resize(1140, 600, Image.INTERPOLATE_LANCZOS)
	_save("fans", 0.9, seen)
	# Una hélice sola, sobre transparente.
	for n in hub.find_children("*", "MeshInstance3D", true, false): n.visible = false
	blades.clear(); propeller(285, 150, black, pale)
	wells.back().visible = false
	view.size = Vector2i(256, 256); view.transparent_bg = true; env.background_mode = Environment.BG_CLEAR_COLOR; cam.size = 0.28
	var one: Image = await frame()
	one.convert(Image.FORMAT_RGBA8); one.fix_alpha_edges(); one.resize(128, 128, Image.INTERPOLATE_LANCZOS); one.save_webp(OUT % "fan", false)
	print("CELLS (duel_damage_fans_kaiba.gd): ", cells)
	quit()
func _save(file: String, quality: float, image: Image) -> void:
	image.convert(Image.FORMAT_RGB8)
	image.save_webp(OUT % file, true, quality)
