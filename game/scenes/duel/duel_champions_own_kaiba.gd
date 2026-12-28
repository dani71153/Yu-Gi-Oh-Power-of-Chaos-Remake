extends RefCounted
## Lo que comparten los monstruos de Kaiba que atacan ellos mismos sin figura de Blender (Pen K36): el cuerpo de un
## campeon y una hoja curva con filo. Se dan de alta en SELF, de duel_strikes_cards_kaiba.gd.

const Body := preload("res://scenes/duel/duel_champions_kit_kaiba.gd")
const Forge := preload("res://scenes/duel/duel_forge_kaiba.gd")
const S := Forge.S


class Own extends Body.Champion:
	const MODEL := ""                    # sin archivo que leer: el cuerpo se tornea al montarlo


	## Hoja curva en el plano XZ: filo por la curva `a`-`b`-`c` y lomo de grueso `thick` por `d`-`e`-`g`.
	func _crescent(a: Vector2, b: Vector2, c: Vector2, d: Vector2, e: Vector2, g: Vector2, thick: float, many := 26) -> Mesh:
		return f._kept(["crescent", a, b, c, d, e, g, thick, many], func() -> Mesh:
			var tool := Forge._start()
			for i in many:
				var q := []
				var h := []
				for k in 2:
					var u := (i + k) / float(many)
					q.append([a.lerp(b, u).lerp(b.lerp(c, u), u), d.lerp(e, u).lerp(e.lerp(g, u), u)])
					h.append(thick * sqrt(sin(clampf(u, 0.02, 0.98) * PI)))
				for y: float in [1.0, -1.0]:
					var side := [Forge._flat(q[0][0], 0), Forge._flat(q[1][0], 0), Forge._flat(q[1][1], y * h[1]), Forge._flat(q[0][1], y * h[0])]
					Forge.face(tool, side, Forge._toward(side, Vector3(0, y, 0)))
				var out: Vector2 = q[0][1] - q[0][0]
				var wall := [Forge._flat(q[0][1], h[0]), Forge._flat(q[1][1], h[1]), Forge._flat(q[1][1], -h[1]), Forge._flat(q[0][1], -h[0])]
				Forge.face(tool, wall, Forge._toward(wall, Vector3(out.x, 0, out.y)))
			return tool.commit())


	## Curva cerrada y suave por esos puntos.
	static func smooth_(points: Array, steps := 6) -> PackedVector2Array:
		var out := PackedVector2Array()
		var n := points.size()
		for i in n:
			var p := []
			for k in 4: p.append(Vector2(points[(i + k - 1 + n) % n][0], points[(i + k - 1 + n) % n][1]))
			for j in steps: out.append(p[1].cubic_interpolate(p[2], p[0], p[3], j / float(steps)))
		return out
