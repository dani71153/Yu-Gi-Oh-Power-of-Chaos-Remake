"""Dibuja las pieles del panel izquierdo y las barras de fases del duelo de Kaiba.

Todo sale de formulas con el mismo relieve que las mesas (modern_fields_kaiba.Surface): ni una imagen del
juego original. En game/assets/panel, a 3 pixeles por unidad de la mesa de 800x600:

    kaiba_<piel>.webp        la columna entera (230x600) con la vida apagada
    kaiba_<piel>_life.webp   las franjas de LP (66 de alto): encendida, baja apagada y baja encendida,
                             cada una con la del rival y la del jugador
    kaiba_digits.webp        cifras de pantalla: las diez y, debajo, su resplandor
    kaiba_phase_<barra>.webp barra de fases de 460x34: por jugador, en reposo, recorrida, fase actual y
                             fase a la que se puede pasar
Lo leen duel_kaiba_skin.gd y duel_phase_kaiba.gd, que recortan lo que toca.

    python tools/duel_panel_kaiba.py [classic hologram quantum digits capsule rail track]
"""
import sys

import numpy as np

from modern_fields import OUT, SCALE, H, W, X, Y, box, drawn, fractal, inside, line, mix, ramp, rgb, save, smooth, stroke
from modern_fields_kaiba import F, Surface, blocks, brushed, chamfer, cut, hexes, pixels, ring, soft, union

PANEL = OUT.parent / "panel"
SIDES = ((33, 1), (567, 0))           # altura del centro de los LP: rival y jugador
STRIP = 66


# --- pieles del panel -----------------------------------------------------------------------------

SEGMENTS = {"0": "abcdef", "1": "bc", "2": "abged", "3": "abgcd", "4": "fgbc", "5": "afgcd", "6": "afgedc", "7": "abc", "8": "abcdefg", "9": "abcdfg"}


def digits(dr, k, value, x, y, w=14, h=14.4, gap=9, th=3.4, on=255):
    """Cifras de siete segmentos con las puntas en bisel."""
    o = .12
    for i, c in enumerate(value):
        x0 = x + i * (w + gap); x1, m = x0 + w, y + h / 2

        def across(yy):
            dr.polygon([(a * k, b * k) for a, b in ((x0 + o + th * .1, yy), (x0 + th * .6 + o, yy - th / 2), (x1 - th * .6 - o, yy - th / 2),
                                                    (x1 - o - th * .1, yy), (x1 - th * .6 - o, yy + th / 2), (x0 + th * .6 + o, yy + th / 2))], fill=on)

        def down(xx, a0, b0):
            dr.polygon([(a * k, b * k) for a, b in ((xx, a0 + o), (xx + th / 2, a0 + th * .6 + o), (xx + th / 2, b0 - th * .6 - o),
                                                    (xx, b0 - o), (xx - th / 2, b0 - th * .6 - o), (xx - th / 2, a0 + th * .6 + o))], fill=on)
        for s in SEGMENTS[c]:
            {"a": lambda: across(y), "g": lambda: across(m), "d": lambda: across(y + h), "f": lambda: down(x0, y, m), "b": lambda: down(x1, y, m),
             "e": lambda: down(x0, m, y + h), "c": lambda: down(x1, m, y + h)}[s]()


def capsule(cy, x1=152, tip=199, hh=17, ht=8, cx=31):
    h = np.interp(X, [cx, x1, tip], [hh, hh, ht]); d = np.maximum(np.maximum(abs(Y - cy) - h, X - tip), cx - X)
    return np.where(X < cx, np.hypot(X - cx, Y - cy) - hh, d).astype(F)


def classic(low, on):
    """Carcasa blanca con la capsula de vida del original: 38 dientes de luz alrededor y flecha del turno."""
    s = Surface(rgb("c3d3e6")); s.color = ramp("a9bdd4", "e9f2fb", smooth(.2, .85, fractal(81, 120, 5))) * brushed(82, .10)[..., None]
    s.metal[:] = .38; s.gloss[:] = .75; s.z[:] = 6
    seams = [[(0, 64), (150, 64), (158, 58), (230, 58)], [(0, 536), (150, 536), (158, 542), (230, 542)], [(176, 0), (176, 24)], [(202, 28), (230, 28)],
             [(202, 38), (230, 38)], [(176, 576), (176, 600)], [(202, 562), (230, 562)], [(202, 572), (230, 572)], [(0, 120), (6, 126), (6, 474), (0, 480)]]
    s.groove(drawn(lambda dr, k: [stroke(dr, k, p, 1.) for p in seams]), 2, .5)
    # borde dentado a la derecha
    tooth = np.interp((Y - 66) % 52, [0, 8, 26, 34, 52], [219.5, 226, 226, 219.5, 219.5]); e = ((X - tooth) * .85).astype(F)
    s.plate(np.maximum(-e, -99), -5, 1.4, color=rgb("16233a"), metal=.5, gloss=.8)
    s.plate(np.maximum(np.maximum(e, -(e + 3.2)), 65 - Y).astype(F), 2.6, 1.4, color=rgb("f4f9ff"), metal=.7, gloss=.95)
    s.lamp(line(e - 2.6, 1.0) * (Y > 60) * (Y < 540), "2f9dff", .9)
    # marco de la carta
    w = chamfer(9, 69, 214, 531, 7); s.plate(cut(w - 4, w), 4.5, 2.2, color=rgb("f1f7ff"), metal=.65, gloss=.95)
    n = s.plate(w, -4, 1.2, color=rgb("0a1830"), metal=.1, gloss=.9); s.color *= (1 - .22 * n * (np.sin(Y * 2.1) > 0))[..., None]
    s.lamp(line(w + 1.5, .9), "2f9dff", .5); s.bolts([(168, 9), (168, 591)], 1.6)
    for cy, p in SIDES:
        c = capsule(cy); end, r, straight = 150, 24, 119
        # pista de la vida: se vacia por arriba y lo ultimo que queda es el final de abajo, como en el original
        turn = np.arctan2(Y - cy, 31 - X) + np.pi / 2; arc = straight + r * np.pi; total = arc + straight
        path = np.where(X < 31, straight + r * turn, np.where(Y < cy, end - X, arc + X - 31))
        track = np.maximum(abs(c - 7) - 4.6, X - end - 1.5).astype(F)
        s.plate(cut(track - 1.8, track), 2.2, 1.2, color=rgb("eef5fd"), metal=.6, gloss=.95); s.plate(track, -3, 1, color=rgb("0b1a33"), metal=.2, gloss=.8)
        step = total / 38; dash = ((path % step) < step * .62) * inside(abs(c - 7).astype(F) - 3.) * (X < end); s.paint(dash, rgb("16305c"), .1, 1)
        if on:
            s.lamp(dash, "ff3f34" if low else "2b7dff", .95); s.lamp(dash * inside(abs(c - 5.6).astype(F) - .8), "ffd0c8" if low else "bfe6ff", .5)
        # capsula, pantalla y cifras apagadas
        s.plate(c, 8, 7, base=6, color=rgb("ffffff") * 1.12, metal=.16, gloss=1); s.dim(inside(c)); s.groove(line(c + 3.2, .6) * (X > 150), .8, .35)
        lcd = chamfer(50, cy - 11, 150, cy + 11, 2.5); s.plate(cut(lcd - 1.6, lcd), -1.2, .8, color=rgb("9fb4cc"), metal=.7)
        n = s.plate(lcd, -6, 1, color=rgb("06182c"), metal=0, gloss=1); s.color *= (1 - .35 * n * (np.sin(Y * 2.6) > 0))[..., None]
        ghost = drawn(lambda dr, k: digits(dr, k, "8888", 63, cy - 7.2, on=60)); s.glow += (ghost * .10)[..., None] * rgb("ff6a5a" if low else "7fe9ff")
        # flecha del turno
        a = np.maximum(156 - X, (X - 156) * .52 + abs(Y - cy) - 7.6).astype(F); s.plate(a - 1.4, -2, 1, color=rgb("8fa3bb"), metal=.6)
        s.plate(a, 2.6, 2.4, color=rgb("d8127a" if on else "6d3a58"), metal=.2, gloss=1)
        if on: s.lamp(inside(a + 1), "ff3f9d", .55)
        # hueco del retrato y placa del nombre
        o = ring(31, cy, 14.4); s.plate(cut(o - 1.5, o), 1.6, 1, color=rgb("b9cbe0"), metal=.9, gloss=1); s.plate(o, -3, 1, color=rgb("0a1830"), metal=0)
        s.plate(chamfer(178, cy - 25 if p else cy + 11, 224, cy - 11 if p else cy + 25, 3), -2.4, .8, color=rgb("0c1d38"), metal=.1, gloss=.9)
    return s


def hologram(low, on):
    """Pantallas de luz azul: retrato en hexagono y vida en 24 barras inclinadas."""
    s = Surface(rgb("04101f")); s.color = ramp("030b17", "08243f", smooth(.3, .8, fractal(91, 90, 5))); s.metal[:] = 0; s.gloss[:] = .8
    d, i = hexes(13); s.lamp(line(d, .4), "1f78c8", .16); s.lamp(((np.sin(i * 45.1) * 43758.5453) % 1 > .9) * inside(1.4 - d), "2a9dff", .14)

    def neon(d, color, width=1., power=1.):
        s.lamp(line(d, width), color, power); s.lamp(line(d, width * 4), color, power * .12)
    w = chamfer(8, 68, 222, 532, 14, "ac"); n = inside(w); s.color = mix(s.color, rgb("06182b"), n * .75); s.glow *= (1 - .6 * n)[..., None]
    neon(w + 1, "39b8ff", 1.1, .9); neon(w + 5, "39b8ff", .5, .35); s.lamp(n * (np.sin(Y * 2.1) > .2), "2a9dff", .018)
    s.lamp(((Y % 10) < .9) * (X > 224.5) * (X < np.where((Y % 50) < .9, 229.5, 227.2)) * (Y > 70) * (Y < 530), "7fe6ff", .7)
    s.lamp(drawn(lambda dr, k: [stroke(dr, k, p, 2.2) for p in ([(198, 65), (225, 65), (225, 94)], [(5, 506), (5, 535), (32, 535)])]), "c9f4ff", .9)
    for cy, p in SIDES:
        color = "ff5a4a" if low else "39c6ff"
        b = chamfer(6, cy - 27, 224, cy + 27, 11, "bd" if p else "ac"); n = inside(b)
        s.color = mix(s.color, rgb("071d33"), n * .8); s.glow *= (1 - .7 * n)[..., None]; neon(b + 1, color, 1.1, .9)
        hx = (np.maximum(abs(X - 34), abs(X - 34) * .5 + abs(Y - cy) * .866) - 20).astype(F); neon(hx, color, 1.3, 1.); neon(hx - 3.2, color, .6, .4)
        for i in range(24):
            q = np.maximum(abs((X - 64 - i * 6.3) + (Y - cy - 17) * .55) - 2.1, abs(Y - cy - 17) - 3.6).astype(F)
            s.lamp(inside(q), color if on else "12385a", .95 if on else .6)
    return s


def quantum(low, on):
    """Cubos oscuros con marcos de oro: vida en 20 cristales."""
    gold = ramp("a8742a", "ffe2a0", smooth(.2, .8, fractal(511, 70, 4))); s = Surface(rgb("0a0612"))
    h, r, r2, e = blocks(10, 3., 7); m = np.clip(e * SCALE, 0, 1).astype(F); s.z = 5 + h; s.paint(m, ramp("15101f", "43345c", r), .55, .85); s.metal[:] = .5
    s.paint(m * (r2 > .94), gold, 1, 1); s.lamp(np.clip((.5 - e) * SCALE, 0, 1) * smooth(.5, .75, fractal(521, 70, 4)), "ff7ad0", .5)
    glass = mix(np.broadcast_to(rgb("150d26"), (H, W, 3)).astype(F), rgb("3a1f6e"), smooth(.4, .9, fractal(533, 80, 5)) * .6)

    def frame(d):
        s.dim(inside(d - 4)); s.plate(cut(d - 4, d), 6, 2, base=12, color=gold, metal=1, gloss=.95)
        s.plate(d, -2, 1, base=11, color=glass, metal=.1, gloss=.9); s.lamp(line(d + 2.5, .6), "a37bff", .5)

    def cube(x, y, z):
        u, v = X - x, Y - y; hx = np.maximum(abs(u) - z * .866, (abs(u) * .5 + abs(v) * .866) - z * .866).astype(F); mm = inside(hx); an = np.arctan2(v, u)
        f = np.where((an > -np.pi * 5 / 6) & (an < -np.pi / 6), 0, np.where((an >= -np.pi / 6) & (an < np.pi / 2), 1, 2)); s.dim(mm); s.z = s.z * (1 - mm) + 18 * mm
        s.paint(mm, np.choose(f, (1.2, .55, .85))[..., None] * gold, .35, .9); s.lamp(line(hx + 1.3, .6), "ffe6b8", .5); s.lamp(line(hx - 1.6, .7), "ff9ad8", .6)
    frame(box(11, 71, 219, 529, 2))
    for cy, p in SIDES:
        frame(box(11, cy - 23, 219, cy + 23, 2)); o = box(17, cy - 17, 51, cy + 17, 1); s.plate(cut(o - 2, o), 2, 1, color=gold, metal=1, gloss=.95)
        for i in range(20):
            q = box(60 + i * 7.7, cy + 9.5, 65.6 + i * 7.7, cy + 15.1, .4)
            s.plate(q, 2.6 if on else -1.2, 1.2, color=rgb("ff5a4a" if low else "c06bff") if on else rgb("1c1230"), metal=.1, gloss=1)
            if on: s.lamp(inside(q + .9), "ff6a5a" if low else "d79bff", .75)
    for x, y in ((9, 69), (221, 69), (9, 531), (221, 531)): cube(x, y, 7)
    return s


def skin(fn):
    def column(low, on): return pixels(fn(low, on).render()[0])[:600 * SCALE, :230 * SCALE]
    strips = []
    for low, on in ((0, 1), (1, 0), (1, 1)):
        image = column(low, on); strips += [image[:STRIP * SCALE], image[-STRIP * SCALE:]]
    write(f"kaiba_{fn.__name__}", column(0, 0)); write(f"kaiba_{fn.__name__}_life", np.concatenate(strips))


def screen_digits():
    """Celdas de 24x26 con la cifra a 5 del borde: arriba el trazo y abajo su halo, en blanco."""
    core = drawn(lambda dr, k: [digits(dr, k, str(i), 5 + i * 24, 5.8) for i in range(10)])
    glow = np.clip(soft(core, 1.4) * .75 + soft(core, 3) * .7, 0, 1)
    alpha = np.concatenate([a[:26 * SCALE, :240 * SCALE] for a in (core, glow)]); write("kaiba_digits", np.dstack([np.full((*alpha.shape, 3), 255, np.uint8), pixels(alpha)]))


# --- barra de fases -------------------------------------------------------------------------------

CX, CY = 295, 300
AREA = (33, 283, 493, 317)            # lo que cubre cada franja, en coordenadas del campo
TONES = (("2b8dff", "bfe6ff", "0b2c5c"), ("ff4a44", "ffd6cc", "4a0f14"))      # tu azul, el rival rojo
GOLD = "ffcf5a"
STATES = ("idle", "done", "now", "next")
RAIL = [CX - 153 + i * 50 for i in range(3)] + [CX + 53 + i * 50 for i in range(3)]
CAPSULE = [CX + (i - 2.5) * 58 for i in range(6)]
TRACK = [107 + i * 46.5 for i in range(4)] + [336.5 + i * 46.5 for i in range(4)]


def turn_plate(s, p, white=False):
    c1, _, c3 = TONES[p]; d = chamfer(37, 287.5, 83, 312.5, 6); s.dim(inside(d)); e = d + 2.8
    s.plate(d, 5, 2.2, base=6, color=rgb("f4f8ff" if white else "dbe5f1"), metal=.2 if white else .55, gloss=1)
    s.plate(e, -3, 1, color=rgb(c3), metal=.05, gloss=1); s.lamp(line(e + .7, .7), c1, .9); return d


def rail(s, p, state):
    """Rail mecanizado con teclas retroiluminadas y una lente plana en el centro."""
    c1, c2, c3 = TONES[p]; body = chamfer(103, 289, 487, 311, 7); s.plate(body, 7, 2.4, base=5, color=rgb("e4ecf6"), metal=.5, gloss=.95)
    s.color *= (1 + (brushed(11, .10) - 1) * inside(body))[..., None]; s.groove(line(body + 2.6, .5), .9, .55); now = state == "now"
    for k, x in enumerate(RAIL):
        corners = "ac" if k < 3 else "bd"; d = chamfer(x - 22.5, 291.6, x + 22.5, 308.4, 4.5, corners); s.plate(cut(d - 1.1, d), -.9, .6, color=rgb("8ea2ba"), metal=.9)
        s.plate(d, -3.6, 1, color=rgb(c3 if now else "0a1626"), metal=.15, gloss=1); s.dim(inside(d)); q = chamfer(x - 20, 293.6, x + 20, 306.4, 3.2, corners)
        s.plate(q, 2.6, 1.8, color=ramp(c3, c1, np.clip((Y - 292) / 16, 0, 1)) if now else rgb("1a2c44"), metal=.25 if now else .45, gloss=1)
        if now: s.lamp(inside(q) * np.clip((Y - 293) / 15, 0, 1) ** 1.5, c1, .55); s.lamp(line(d + .7, 1.1), c2, .95)
        else: s.lamp(line(d + .7, {"idle": .6, "done": .8, "next": .9}[state]), GOLD if state == "next" else c1, {"idle": .22, "done": .6, "next": .85}[state])
    hx = np.maximum(abs(Y - CY) - 10.6, (abs(X - CX) * .8 + abs(Y - CY) * .6) - 22).astype(F); s.dim(inside(hx)); s.plate(hx, 3, 2.6, color=rgb("c3d2e4"), metal=1, gloss=1)
    s.bolts([(CX - 23, CY), (CX + 23, CY), (110, 300), (480, 300)], 1.4)
    r = np.hypot((X - CX) / 2., Y - CY); lens = (r - 7.6).astype(F); s.plate(cut(lens - 1.2, lens), -.8, .6, color=rgb("4a5d74"), metal=1)
    s.plate(lens, -3, 1.4, color=rgb("04101f"), metal=0, gloss=1); s.dim(inside(lens)); a = np.arctan2((Y - CY) * 2, X - CX)
    s.lamp(inside(lens) * np.exp(-(r / 3.) ** 2), "ffffff", .95); s.lamp(inside(lens) * np.exp(-(r / 6.) ** 2), c1, .9); s.lamp(line(r - 5.6, .7) * (np.sin(a * 12) > -.2), c1, .9)
    s.lamp(inside(np.maximum(abs(Y - CY) - .5, abs(X - CX) - 15)), c2, .7)
    return union(body, turn_plate(s, p)), window(X, RAIL, 25)


def track(s, p, state):
    """Una sola pantalla de vidrio con las fases encadenadas en flecha y el emblema de luz en el centro."""
    c1, c2, c3 = TONES[p]; body = chamfer(103, 289.2, 487, 310.8, 5); s.plate(body, 5, 1.8, base=5, color=rgb("3c4f68"), metal=.85, gloss=.95)
    gl = chamfer(105.6, 291.6, 484.4, 308.4, 3.6); s.plate(gl, -2.8, 1, color=rgb("061222"), metal=.1, gloss=1); s.dim(inside(gl)); s.lamp(line(gl + .8, .6), c1, .5)
    s.lamp(inside(gl) * (np.sin(Y * 3.1) > .1), c1, .03); u = X - (6 - abs(Y - CY) * .75); mids = []
    for k in range(6):
        i = k if k < 3 else k + 1; a, b = TRACK[i] + 1.3, TRACK[i + 1] - (4.3 if k == 5 else 1.3); mids.append((TRACK[i] + TRACK[i + 1]) / 2)
        d = np.maximum(np.maximum(a - u, u - b), abs(Y - CY) - 6.9).astype(F)
        if state == "now": s.lamp(inside(d) * (.35 + .65 * np.clip((Y - 292) / 15, 0, 1)), c1, .62); s.lamp(line(d + .8, .9), c2, .8)
        elif state == "done": s.lamp(inside(d), c1, .27); s.lamp(line(d + .6, .6), c1, .6)
        elif state == "next": s.lamp(line(d + .7, .9), GOLD, .95); s.lamp(inside(d), GOLD, .10)
        else: s.lamp(line(d + .6, .5), c1, .42)
    h = np.maximum(abs(Y - CY) - 10.4, (abs(X - CX) * .86 + abs(Y - CY) * .5) - 38).astype(F); s.dim(inside(h)); s.plate(h, 4, 2.4, color=rgb("dfe9f5"), metal=.6, gloss=1)
    s.plate(h + 3.2, -3, 1, color=rgb(c3), metal=.1, gloss=1); s.lamp(line(h + 4, .8), c1, .9)
    return union(body, h), window(u, mids, 23.2)


def capsule_bar(s, p, state):
    """A juego con la piel Clasica: capsula blanca, dientes de luz y flecha rosa que señala la fase."""
    c1, _, c3 = TONES[p]; st = (np.hypot(np.maximum(abs(X - CX) - 180, 0), Y - CY) - 11).astype(F); s.plate(st, 3, 1.2, base=5, color=rgb("0c1c36"), metal=.4, gloss=.9)
    plate = turn_plate(s, p, True); s.dim(inside(st)); dash = (X % 6.2 < 4.0) * inside((abs(st + 2.2) - 1.35).astype(F))
    if state in ("done", "now"): s.lamp(dash, c1, .95)
    else: s.lamp(dash, "24456f" if p == 0 else "6a2a30", .8)
    b = (np.hypot(np.maximum(abs(X - CX) - 178, 0), Y - CY) - 7.6).astype(F); s.dim(inside(b)); s.plate(b, 5, 3.6, base=8, color=rgb("ffffff") * 1.08, metal=.16, gloss=1)
    for x in CAPSULE:
        d = chamfer(x - 24.5, 294.2, x + 24.5, 305.8, 2.4); now = state == "now"; s.plate(cut(d - .9, d), -.6, .6, color=rgb("9fb4cc"), metal=.7)
        s.plate(d, -4, .9, color=rgb(c3 if now else "06182c"), metal=0, gloss=1); s.dim(inside(d)); s.color *= (1 - .3 * inside(d) * (np.sin(Y * 2.9) > 0))[..., None]
        if now:
            s.lamp(inside(d), c1, .38); a = np.maximum((x - 22) - X, (X - (x - 22)) * .55 + abs(Y - CY) - 4.6).astype(F); s.dim(inside(a))
            s.plate(a, 1.6, 1.4, color=rgb("ff2f92"), metal=.1, gloss=1); s.lamp(inside(a + .4), "ff4fa6", .7)
        elif state == "next": s.lamp(line(d + .8, .8), GOLD, .9)
    # la fase y la puerta siguiente solo cambian su tecla: los dientes ya los enciende la franja recorrida
    keys = window(X, CAPSULE, 27.5) * np.clip((8.2 - abs(Y - CY)) / 1.5, 0, 1)
    return union(st, plate), keys


def window(u, mids, half):
    """Donde la fase actual sustituye a la franja en reposo, difuminado en el borde de cada tecla."""
    return np.max([np.clip((half - abs(u - x)) / 2.5, 0, 1) for x in mids], 0).astype(F)


def bar(fn, name):
    rows = []; x0, y0, x1, y1 = [v * SCALE for v in AREA]
    for p in (0, 1):
        for state in STATES:
            s = Surface(rgb("26354a")); s.z[:] = 4; body, keys = fn(s, p, state); out, _ = s.render(1.0, .75); m = inside(body)
            shadow = soft(np.roll(m, (10, 5), (0, 1)), 2.4) * .6; halo = np.stack([soft(s.glow[..., c] * m, 5) for c in range(3)], -1) * .8; light = np.clip(halo.max(-1), 0, 1)
            alpha = m + (1 - m) * np.maximum(shadow, light); color = out * m[..., None] + halo / np.maximum(np.maximum(shadow, light), 1e-3)[..., None] * (1 - m)[..., None]
            if state in ("now", "next"): alpha = alpha * keys
            rows.append(pixels(np.dstack([color, alpha]))[y0:y1, x0:x1])
    write(f"kaiba_phase_{name}", np.concatenate(rows))


def write(name, image):
    save(PANEL / f"{name}.webp", image, 92)


JOBS = {"classic": lambda: skin(classic), "hologram": lambda: skin(hologram), "quantum": lambda: skin(quantum), "digits": screen_digits,
        "capsule": lambda: bar(capsule_bar, "capsule"), "rail": lambda: bar(rail, "rail"), "track": lambda: bar(track, "track")}

if __name__ == "__main__":
    for job in sys.argv[1:] or JOBS:
        JOBS[job](); print(job, flush=True)
