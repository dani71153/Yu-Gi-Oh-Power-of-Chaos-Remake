"""Dibuja las mesas tematicas del duelo de Kaiba (Configuracion > Kaiba > Mesa > Campo).

Todo sale de formulas (altura, material y luz): ni una imagen del juego original. Por cada mesa hay dos
archivos en game/assets/fields: <mesa>_normal.webp y <mesa>_frame.webp, la misma con las casillas y el
exterior transparentes. Las magias de campo son suelos comunes (floor_<terreno>.webp) que
duel_modern_field.gd pone debajo de ese marco.

    python tools/modern_fields_kaiba.py [arena ... floor_umi ...]     sin nada, las 6 mesas y los 13 suelos

Necesita NumPy, Pillow, OpenCV y la fuente Bahnschrift de Windows.
"""
import sys

import cv2
import numpy as np
from PIL import Image, ImageDraw, ImageFilter, ImageFont

import modern_fields
from modern_fields import (CELLS, COLUMNS, H, OUT, PILES, SCALE, TABLE, W, X, Y, ambient, arc, box, clean, disc, drawn, fractal,
                           inside, light, line, mix, noise, ramp, rgb, save, smooth, stroke)

FONT = "C:/Windows/Fonts/bahnschrift.ttf"
XR, YR = 590 - X, 600 - Y      # el campo es simetrico girado media vuelta
F = np.float32


# --- relieve -----------------------------------------------------------------------------------

def soft(a, radius):
    return cv2.GaussianBlur(a.astype(F), (0, 0), radius * SCALE)


def chamfer(x0, y0, x1, y1, cut, corners="abcd", px=None, py=None):
    """Rectangulo con esquinas cortadas (a arriba-izq, b arriba-der, c abajo-der, d abajo-izq)."""
    px = X if px is None else px; py = Y if py is None else py
    d = np.maximum(np.maximum(x0 - px, px - x1), np.maximum(y0 - py, py - y1))
    for name, sx, sy, cx, cy in (("a", -1, -1, x0, y0), ("b", 1, -1, x1, y0), ("c", 1, 1, x1, y1), ("d", -1, 1, x0, y1)):
        if name in corners: d = np.maximum(d, ((px - cx) * sx + (py - cy) * sy + cut) * 0.7071)
    return d.astype(F)


def union(*ds): return np.minimum.reduce(ds)
def cut(a, b): return np.maximum(a, -b)
def both(fn): return np.minimum(fn(X, Y), fn(XR, YR))
def ring(x, y, r): return (np.hypot(X - x, Y - y) - r).astype(F)


def horn(points, r0, r1, power=1.0, samples=170):
    """Cuerno o garra: circulos que menguan a lo largo de una curva. Devuelve (distancia, altura 0..1)."""
    p = np.array(points, float); t = np.linspace(0, 1, samples); n = len(p) - 1
    from math import comb
    c = sum(comb(n, i) * (1 - t)[:, None] ** (n - i) * t[:, None] ** i * p[i] for i in range(n + 1))
    r = r0 + (r1 - r0) * t ** power
    d = np.full((H, W), 99, F); m = r0 + 4
    x0, x1 = [int(np.clip(v * SCALE, 0, W)) for v in (c[:, 0].min() - m, c[:, 0].max() + m)]
    y0, y1 = [int(np.clip(v * SCALE, 0, H)) for v in (c[:, 1].min() - m, c[:, 1].max() + m)]
    sx, sy = X[y0:y1, x0:x1], Y[y0:y1, x0:x1]; best = np.full(sx.shape, 99, F); dome = np.zeros(sx.shape, F)
    for (cx, cy), rr in zip(c, r):
        q = np.hypot(sx - cx, sy - cy)
        best = np.minimum(best, q - rr); dome = np.maximum(dome, np.sqrt(np.maximum(rr * rr - q * q, 0)))
    d[y0:y1, x0:x1] = best; h = np.zeros((H, W), F); h[y0:y1, x0:x1] = dome
    return d, h


def text(items, face="Bold"):
    """items: (texto, x, y, alto, giro)."""
    k = SCALE; image = Image.new("L", (W, H), 0)
    for words, x, y, size, turn in items:
        f = ImageFont.truetype(FONT, int(size * k * 2)); f.set_variation_by_name(face)
        l, t, r, b = f.getbbox(words); tile = Image.new("L", (r - l + 8, b - t + 8), 0)
        ImageDraw.Draw(tile).text((4 - l, 4 - t), words, font=f, fill=255)
        tile = tile.resize((max(1, tile.width // 2), max(1, tile.height // 2)), Image.LANCZOS).rotate(turn, expand=True, resample=Image.BICUBIC)
        image.paste(255, (int(x * k - tile.width / 2), int(y * k - tile.height / 2)), tile)
    return np.asarray(image) / 255.0


class Surface:
    def __init__(s, color):
        s.z = np.zeros((H, W), F); s.color = np.broadcast_to(np.asarray(color, F), (H, W, 3)).copy()
        s.metal = np.zeros((H, W), F); s.gloss = np.full((H, W), 0.3, F); s.glow = np.zeros((H, W, 3), F)
        s.window = np.full((H, W), .78, F)      # por donde asoma el suelo de una magia de campo

    def paint(s, mask, color=None, metal=None, gloss=None):
        if color is not None: s.color += (np.asarray(color, F) - s.color) * mask[..., None]
        if metal is not None: s.metal += (metal - s.metal) * mask
        if gloss is not None: s.gloss += (gloss - s.gloss) * mask

    def plate(s, d, height, bevel=1.5, base=None, **mat):
        """Pieza de altura `height` con canto `bevel`. Con `base` aplana lo que hay debajo."""
        t = np.clip(-d / bevel, 0, 1); m = inside(d).astype(F)
        rise = height * (t if height > 0 else np.sqrt(t))
        s.z = s.z + rise if base is None else s.z * (1 - m) + (base + rise) * m
        s.window *= 1 - m; s.paint(m, **mat); return m

    def groove(s, mask, depth, dark=0.6):
        s.z -= mask.astype(F) * depth; s.color *= (1 - dark * mask)[..., None]; s.metal *= 1 - 0.5 * mask

    def bolts(s, spots, r=1.7, color=(0.75, 0.8, 0.86)):
        for x, y in spots:
            y0, y1, x0, x1 = [int(np.clip(v * SCALE, 0, n)) for v, n in ((y - r - 2, H), (y + r + 2, H), (x - r - 2, W), (x + r + 2, W))]
            q = np.hypot(X[y0:y1, x0:x1] - x, Y[y0:y1, x0:x1] - y); view = (slice(y0, y1), slice(x0, x1))
            m = np.clip((r - q) * SCALE + .5, 0, 1); rim = np.clip((0.7 - abs(q - r - .5)) * SCALE, 0, 1)
            a = (x * 7 + y * 3) % 3.14; slot = np.clip((0.35 - abs((X[view] - x) * np.sin(a) - (Y[view] - y) * np.cos(a))) * SCALE, 0, 1) * m
            s.z[view] += np.sqrt(np.maximum(r * r - q * q, 0)) * .8 - rim * .7 - slot * .8
            s.color[view] += (np.array(color) - s.color[view]) * m[..., None]; s.color[view] *= (1 - .6 * slot - .35 * rim)[..., None]
            s.metal[view] = np.maximum(s.metal[view], m)

    def dim(s, mask):
        s.glow *= (1 - mask.astype(F))[..., None]; s.window *= 1 - mask.astype(F)

    def open(s, glass):
        """Las casillas dejan ver el suelo; su canto de luz y lo que se ponga encima, no."""
        s.window = np.maximum(s.window, inside(glass + 2.2) * .80).astype(F)

    def lamp(s, mask, color, power=1.0):
        s.glow += mask.astype(F)[..., None] * rgb(color).astype(F) * power

    def render(s, relief=1.0, bloom=0.8, warm=(1.0, 1.0, 1.0)):
        z = s.z
        gx, gy = np.gradient(z, axis=1) * SCALE * relief, np.gradient(z, axis=0) * SCALE * relief
        n = 1 / np.sqrt(gx * gx + gy * gy + 1); nx, ny = -gx * n, -gy * n
        lx, ly, lz = -0.42, -0.62, 0.66
        diff = np.clip(nx * lx + ny * ly + n * lz, 0, 1)
        shade = np.zeros_like(z)               # sombra arrojada
        for step in range(1, 15):
            dx, dy = int(round(step * SCALE * .56 * .7)), int(round(step * SCALE * .83 * .7))
            shade = np.maximum(shade, np.clip((np.roll(z, (dy, dx), (0, 1)) - z - step * .7 * .8) * .9, 0, 1))
        shade = soft(shade, .5)
        ao = np.ones_like(z)
        for radius, force in ((1.2, .28), (4, .16), (10, .08)): ao -= np.clip((soft(z, radius) - z) * force, 0, .5)
        ao = np.clip(ao, .12, 1)
        sheen = .5 + .5 * np.sin((X * .8 + Y * 1.15) / 46 + 2.2 * fractal(5, 170, 2)) 
        r = 2 * n * ny; q = 2 * n * nx         # reflejo de un estudio con dos focos alargados
        env = .30 + .34 * sheen + 1.05 * smooth(.25, .75, -r - .35 * q) - .30 * smooth(.2, .9, r) + .28 * smooth(.55, .95, r * .5 + q)
        half = np.array([lx, ly, lz + 1]); half = half / np.linalg.norm(half)
        power = 12 + 90 * s.gloss
        spec = np.clip(nx * half[0] + ny * half[1] + n * half[2], 0, 1) ** power * s.gloss * (1 - .8 * shade)
        spec *= np.clip(np.hypot(gx, gy) * 3, .12, 1)
        lit = (.34 + .95 * diff * (1 - .75 * shade)) * ao
        m = s.metal[..., None]
        out = s.color * (lit[..., None] * (1 - m) + (np.clip(env, .04, 1.6) * (1 - .6 * shade) * ao)[..., None] * 1.12 * m)
        out = (out + spec[..., None] * (.55 + .6 * m)) * np.array(warm)
        halo = np.stack([soft(s.glow[..., c], 2.2) * .8 + soft(s.glow[..., c], 7) * .9 for c in range(3)], -1)
        out = out + s.glow + halo * bloom
        out = np.clip(np.where(out > .8, .8 + .2 * np.tanh((out - .8) / .2 * .8), out), 0, 1)
        bright = out.max(-1); detail = smooth(.10, .38, bright - soft(bright, 5))   # las lineas de luz se quedan
        return out, 1 - s.window * (1 - .75 * detail)


def brushed(seed, amount=.10, across=False):
    a = noise(seed, 1.1, 60, 1) if not across else noise(seed, 1.1, 1, 60)
    b = noise(seed + 1, .7, 25, 1) if not across else noise(seed + 1, .7, 1, 25)
    return 1 + amount * ((a - .5) * 1.4 + (b - .5))


def circuits(seed, bounds, count, step=6, width=.55, pads=1.3):
    rng = np.random.default_rng(seed); x0, y0, x1, y1 = bounds; lines, dots = [], []
    dirs = [(1, 0), (1, 1), (0, 1), (-1, 1), (-1, 0), (-1, -1), (0, -1), (1, -1)]
    for _ in range(count):
        x, y = rng.integers(0, (x1 - x0) // step) * step + x0, rng.integers(0, (y1 - y0) // step) * step + y0
        d = rng.integers(4) * 2; bus = rng.integers(1, 4); path = [(x, y)]
        for _ in range(rng.integers(3, 7)):
            n = rng.integers(1, 6); x += dirs[d][0] * n * step; y += dirs[d][1] * n * step; path.append((x, y)); d = (d + rng.choice((-1, 1))) % 8
        for b in range(bus):
            q = [(a + b * 2.1, c + b * 2.1 * (1 if (path[1][0] - path[0][0]) * (path[1][1] - path[0][1]) <= 0 else -1)) for a, c in path]
            lines.append(q); dots += [q[0], q[-1]]
    return drawn(lambda dr, k: [stroke(dr, k, q, width) for q in lines] + [disc(dr, k, a, b, pads, .5) for a, b in dots])


def hexes(size):
    """Distancia al borde de una reja hexagonal y numero de celda."""
    a = X / size; b = Y / size; h = 1.7320508
    ax, ay = (a + .5) % 1 - .5, (b + h / 2) % h - h / 2
    bx, by = a % 1 - .5, b % h - h / 2
    pick = ax * ax + ay * ay < bx * bx + by * by
    gx, gy = np.where(pick, ax, bx), np.where(pick, ay, by)
    ident = np.round((a - gx) * 2) * 131 + np.round((b - gy) / h * 2) * 977
    return (.5 - np.maximum(abs(gx), abs(gx) * .5 + abs(gy) * .8660254)) * size, ident


def cells(fn): return union(*[fn(*c) for c in CELLS]).astype(F)
MONSTER = ((Y > 190) & (Y < 410)).astype(F)
def pile_boxes(grow=0, fn=None, only=None):
    fn = fn or (lambda *b: box(*b, 3))
    return union(*[fn(x - 29 - grow, y - 40 - grow, x + 29 + grow, y + 40 + grow) for k, x, y in PILES if only is None or k == only]).astype(F)


def pile_icons(width=1.4):
    def go(dr, k):
        for kind, x, y in PILES:
            if kind == "deck":
                for i in range(3): stroke(dr, k, [(x - 11 + i * 3, y - 13 + i * 3), (x + 5 + i * 3, y - 13 + i * 3), (x + 5 + i * 3, y + 9 + i * 3), (x - 11 + i * 3, y + 9 + i * 3), (x - 11 + i * 3, y - 13 + i * 3)], width * .8)
            elif kind == "grave":
                stroke(dr, k, [(x, y - 17), (x + 13, y - 9), (x + 13, y + 5), (x, y + 17), (x - 13, y + 5), (x - 13, y - 9), (x, y - 17)], width)
                stroke(dr, k, [(x, y - 9), (x, y + 8)], width); stroke(dr, k, [(x - 6, y - 3), (x + 6, y - 3)], width)
            elif kind == "field":
                for q in (15, 9): stroke(dr, k, arc(x, y, q, q, 0, 360), width * .8)
                for a in np.radians(range(0, 360, 90)): stroke(dr, k, [(x + 6 * np.cos(a), y + 6 * np.sin(a)), (x + 19 * np.cos(a), y + 19 * np.sin(a))], width)
            else:
                for sgn in (-1, 1): stroke(dr, k, arc(x + sgn * 5, y, 10, 10, 0, 360), width)
    return drawn(go)


def kc(x, y, s, w):
    """Monograma propio: K y C de trazo recto dentro de un hexagono."""
    def go(dr, k):
        stroke(dr, k, [(x - s * .62, y - s * .5), (x - s * .62, y + s * .5)], w)
        stroke(dr, k, [(x - s * .08, y - s * .5), (x - s * .52, y), (x - s * .08, y + s * .5)], w)
        stroke(dr, k, [(x + s * .66, y - s * .5), (x + s * .3, y - s * .5), (x + s * .1, y - s * .26), (x + s * .1, y + s * .26), (x + s * .3, y + s * .5), (x + s * .66, y + s * .5)], w)
    return drawn(go)


# --- mesas ----------------------------------------------------------------------------------------

def arena():
    s = Surface(rgb("0c1420"))
    # hangar bajo la mesa: reja hexagonal, tuberias
    d, _ = hexes(11); s.z += smooth(.4, 1.6, d) * -1.5; s.paint(smooth(1.6, .4, d), rgb("2a3a4e"), .7)
    s.color *= (.55 + .5 * fractal(12, 160, 3))[..., None]
    steel = brushed(11, .14)
    # cuerpo: planchas blancas de titanio en tres niveles
    body = chamfer(21, 52, 567, 551, 22)
    s.plate(body, 7, 3, base=0, color=rgb("a3b4c8"), metal=.9, gloss=.7)
    s.z -= line(body + 5.2, 1.6) * 2.2; s.lamp(line(body + 5.2, 1.0), "2f9dff", .9)
    white = union(chamfer(29, 60, 559, 543, 19))
    s.plate(white, 2.5, 1.2, color=rgb("e9f1fa"), metal=.42, gloss=.7)
    s.color *= (1 + (steel - 1) * inside(white))[..., None]
    # juntas entre planchas y placas atornilladas
    seams = drawn(lambda dr, k: [stroke(dr, k, [(px if side else 590 - px, py if side else 600 - py) for px, py in q], .8) for side in (0, 1) for q in (
        [(110, 60), (110, 72), (122, 84)], [(222, 60), (230, 68), (360, 68), (368, 60)], [(478, 60), (478, 72), (466, 84)],
        [(29, 92), (95, 92)], [(29, 188), (44, 190), (95, 190)], [(29, 292), (95, 292)], [(501, 90), (559, 90)], [(495, 190), (559, 190)], [(495, 284), (559, 284)])])
    s.groove(seams, 1.3, .7)
    for tag, x, y, w, h in (("t", 170, 72, 84, 13), ("t", 420, 72, 84, 13)):
        p = both(lambda a, b: chamfer(x - w / 2, y - h / 2, x + w / 2, y + h / 2, 4, "abcd", a, b))
        s.plate(p, -2.4, .8, color=rgb("162234"), metal=.5, gloss=.5)
        slats = both(lambda a, b: -np.where((abs(a - x) < w / 2 - 4) & (abs(b - y) < h / 2 - 2.5), 1.0, 0) * smooth(-.2, .5, np.sin((a + b * .7) * 1.35)))
        slats = -slats; s.z += slats * 2.2; s.paint(slats, rgb("8494a8"), .9)
    # banda central con el nombre
    p = both(lambda a, b: chamfer(236, 59, 354, 79, 7, "cd", a, b)); s.plate(p, 2.2, 1.4, color=rgb("22324a"), metal=.7, gloss=.7)
    words = text([("KAIBA CORPORATION", 295, 69, 8.6, 180), ("KAIBA CORPORATION", 295, 531, 8.6, 0)])
    s.z -= words * .6; s.paint(words, rgb("e8f3ff"), 0); s.lamp(words, "7cc8ff", .5)
    # franja de peligro en los laterales
    haz = both(lambda a, b: box(0, 0, 1, 1, 0) * 0 + np.maximum(abs(a - 60) - 27, abs(b - 74) - 5.5)).astype(F)
    m = s.plate(haz, -.8, .5); st = smooth(-.15, .15, np.sin((X + Y) * .72)) ; s.paint(m, ramp("131a24", "e0b13c", st), .25, .4)
    # pozo del tablero
    well = chamfer(93, 83, 497, 517, 14); s.plate(cut(chamfer(88, 78, 502, 522, 17), well), 3.5, 1.6, color=rgb("93a5ba"), metal=1, gloss=.8)
    m = s.plate(well, 0, 1, base=4, color=rgb("36465a"), metal=.95, gloss=.6)
    s.color *= (1 + (brushed(21, .2, True) - 1) * m)[..., None]
    # nervios entre casillas y conductos de la franja central
    ribs = union(*[np.maximum(abs(X - x + 39) - 1.5, np.minimum(abs(Y - 190), abs(Y - 410)) - 97) for x in COLUMNS[1:]]).astype(F); s.plate(ribs, 1.6, .8, color=rgb("8ea1b8"), metal=1, gloss=.8)
    hub = union(*[chamfer(x - 39 - 9, y - 9, x - 39 + 9, y + 9, 6) for x in COLUMNS[1:] for y in (190, 410)]); s.plate(hub, 2.6, 1.2, color=rgb("c3d1e0"), metal=.8, gloss=.8); s.groove(line(hub + 2.6, .7), .8, .6)
    for y in (293.5, 306.5): s.plate(np.maximum(abs(Y - y) - 2.6, abs(X - 295) - 190).astype(F), 2.4, 2.2, color=rgb("6d8098"), metal=1, gloss=.9)
    flow = np.maximum(abs(Y - 300) - 1.3, abs(X - 295) - 188).astype(F); s.lamp(inside(flow) * smooth(-.6, 0, np.sin(X * .9)), "3fb0ff", .8)
    for x in (152, 217, 373, 438): s.plate(chamfer(x - 5, 290, x + 5, 310, 2.5), 3.6, 1.2, color=rgb("b9c8d9"), metal=.9, gloss=.9)
    # casillas: cristal hundido con la esquina escalonada
    def notched(x0, y0, x1, y1):
        d = box(x0 + 3.5, y0 + 3.5, x1 - 3.5, y1 - 3.5, 1)
        for cx in (x0 + 3.5, x1 - 3.5):
            for cy in (y0 + 3.5, y1 - 3.5): d = cut(d, np.maximum(abs(X - cx) - 13, abs(Y - cy) - 4.5).astype(F))
        return np.maximum(d, -union(*[(abs(X - cx) + abs(Y - cy) - 13.5) * .7071 for cx in (x0 + 3.5, x1 - 3.5) for cy in (y0 + 3.5, y1 - 3.5)]))
    glass = cells(notched)
    s.plate(np.maximum(glass - 2.6, glass * 0 - 9), 0, 1)
    rim = cut(glass - 2.4, glass); s.plate(rim, 1.6, .9, color=rgb("a9bbd0"), metal=1, gloss=.9)
    tint = ramp("0d2c57", "1d6fb4", smooth(.3, .75, fractal(31, 70, 4)))
    tint = tint * (1 - MONSTER)[..., None] + ramp("3b1430", "a8405a", smooth(.3, .75, fractal(33, 70, 4))) * MONSTER[..., None]
    m = s.plate(glass, -3.2, .9, color=tint * .55, metal=0, gloss=.95)
    s.open(glass)
    trace = circuits(41, (98, 84, 492, 516), 210); chips = circuits(47, (98, 84, 492, 516), 90, 12, 1.1, 2.2)
    warm = MONSTER * m; cold = (1 - MONSTER) * m
    for mask, power in ((trace, .42), (chips, .30)): s.lamp(mask * cold, "4fb8ff", power); s.lamp(mask * warm, "ff8d9a", power)
    scan = .5 + .5 * np.sin(Y * 3.1); s.glow *= (1 - .22 * scan)[..., None]
    edge = line(glass + 1, .9); s.lamp(edge * cold / np.maximum(m, .01), "57c4ff", .75); s.lamp(edge * warm / np.maximum(m, .01), "ff7f8f", .75)
    glare = smooth(.0, 1, 1 - abs(((X - 95) % 78 + (Y % 100) * .55) - 52) / 13) * m; s.lamp(glare, "cfe6ff", .055)
    # tornillos en los cruces y en la mesa
    s.bolts([(x - 39, y) for x in COLUMNS[1:] for y in (190, 410)], 1.9)
    s.bolts([(cx if side else 590 - cx, cy if side else 600 - cy) for side in (0, 1) for cx, cy in ((36, 67), (102, 66), (118, 66), (218, 72), (372, 72), (486, 66), (554, 78), (34, 97), (90, 97), (34, 183), (92, 196), (34, 197), (34, 283), (92, 283), (498, 98), (556, 98), (556, 183), (498, 197), (556, 197), (498, 283), (556, 283))], 1.6)
    # muelles de los mazos
    for kind, x, y in PILES:
        o = chamfer(x - 33, y - 43.5, x + 33, y + 43.5, 7); i = box(x - 29, y - 40, x + 29, y + 40, 2)
        s.plate(cut(o, i), 2.2, 1.2, color=rgb("5e7088"), metal=1, gloss=.8)
        m = s.plate(i, -2.6, 1, color=rgb("101d30"), metal=.35, gloss=.8)
        s.lamp(line(i + 2.4, .8), "39a8ff", .6)
        for sy in (-1, 1):
            c = np.maximum(abs(X - x) - 11, abs(Y - y - sy * 42) - 3.2).astype(F); s.plate(c, 2.4, 1.1, color=rgb("d5dfeb"), metal=.9, gloss=.9)
    icon = pile_icons(); s.lamp(icon, "6cc6ff", .55)
    # lentes a los lados y reactor en el centro
    for cx in (60, 530):
        r = ring(cx, 300, 0) 
        s.plate(r - 11, 2.5, 1.5, color=rgb("8ea0b5"), metal=1, gloss=.9); lens(s, cx, 300, 7.5, "1f8cff")
    reactor(s, 295, 300, 31)
    return s.render(1.0, .75)


def lens(s, x, y, r, color, power=1.0):
    q = ring(x, y, r); m = inside(q); u = np.clip(-q / r, 0, 1)
    s.z = s.z * (1 - m) + (2 + 2.6 * np.sqrt(np.clip(1 - (1 - u) ** 2, 0, 1))) * m
    s.paint(m, rgb(color) * .35, 0, 1.0)
    s.lamp(m * (.15 + .85 * u ** 1.6), color, .75 * power); s.lamp(m * smooth(.6, 1, u), "e8f6ff", .55 * power)


def reactor(s, x, y, r):
    q = ring(x, y, 0); a = np.arctan2(Y - y, X - x); s.dim(inside(q - r))
    s.plate(q - r, 5, 2, base=4, color=rgb("b4c4d6"), metal=.95, gloss=.85)
    s.groove(line(q - r + 4, 1.0), 1.4, .7)
    teeth = smooth(-.1, .1, np.sin(a * 24)) * inside(abs(q - r + 7.6) - 2.2); s.z -= teeth * 2; s.paint(teeth, rgb("16202e"), .6)
    s.bolts([(x + (r - 2) * np.cos(t), y + (r - 2) * np.sin(t)) for t in np.radians(range(15, 375, 30))], 1.0)
    hole = q - r + 11.5; s.plate(hole, -5, 1.6, color=rgb("0a1a33"), metal=.3, gloss=.9)
    inner = r - 11.5
    blades = smooth(-.2, .5, np.sin(a * 9 + q * .28)) * inside(hole); s.z += blades * 1.8; s.paint(blades, rgb("3c5878"), .9)
    s.lamp(line(q - inner + 1.2, 1.0), "55c2ff", .9); s.lamp(np.exp(-(q / inner * 2.0) ** 2) * inside(hole), "2f9dff", .9)
    s.lamp(np.exp(-(q / inner * 5) ** 2), "ffffff", .8)


def city(seed):
    """Ciudad de noche vista desde lo alto: fachadas con ventanas, azoteas y avenidas."""
    rng = np.random.default_rng(seed); k = SCALE; im = Image.new("RGB", (W, H), (5, 8, 16)); dr = ImageDraw.Draw(im); glow = Image.new("RGB", (W, H)); dg = ImageDraw.Draw(glow)
    for gx in range(-10, 600, 34):
        for i in range(110): 
            y = rng.uniform(0, 600); c = [(255, 190, 110), (255, 225, 180), (225, 60, 50)][rng.choice(3, p=[.45, .35, .2])]; ox = 1.5 if c[1] < 100 else -1.5
            dg.ellipse([(gx + ox) * k, y * k, (gx + ox) * k + 3, y * k + 4], fill=c)
    for gy in range(-10, 640, 38):
        for i in range(110):
            x = rng.uniform(0, 570); c = [(255, 190, 110), (255, 225, 180), (225, 60, 50)][rng.choice(3, p=[.45, .35, .2])]
            dg.ellipse([x * k, (gy + (1.5 if c[1] < 100 else -1.5)) * k, x * k + 4, gy * k + 3 + (1.5 if c[1] < 100 else -1.5) * k], fill=c)
    im = Image.fromarray(np.clip(np.asarray(im) + np.asarray(glow) * .9 + np.asarray(glow.filter(ImageFilter.GaussianBlur(7))) * 1.8, 0, 255).astype(np.uint8)); dr = ImageDraw.Draw(im)
    blocks = []
    for gy in range(-10, 640, 38):
        for gx in range(-10, 600, 34):
            for part in range(rng.integers(1, 4)):
                w, d = rng.uniform(9, 20), rng.uniform(8, 17); x = gx + 4 + rng.uniform(0, 27 - w); y = gy + 5 + rng.uniform(0, 30 - d); blocks.append((y + d, x, y, w, d, rng.uniform(6, 34) * (1.4 if rng.random() < .12 else 1)))
    for _, x, y, w, d, h in sorted(blocks):
        tone = rng.uniform(.7, 1.25); wall = tuple(int(c * tone) for c in (17, 25, 42)); roof = tuple(int(c * tone) for c in (34, 47, 72))
        dr.rectangle([x * k, (y + d - h) * k, (x + w) * k, (y + d) * k], fill=wall)
        warm = [(255, 208, 130), (150, 205, 255), (235, 242, 255)][rng.choice(3, p=[.45, .35, .2])]; p = rng.uniform(.25, .7)
        for wy in np.arange(y + d - h + 1.2, y + d - .8, 1.9):
            for wx in np.arange(x + .9, x + w - 1, 1.6):
                if rng.random() < p:
                    b = rng.uniform(.35, 1); dr.rectangle([wx * k, wy * k, wx * k + 2, wy * k + 2], fill=tuple(int(c * b) for c in warm))
        top = y - h; dr.rectangle([x * k, top * k, (x + w) * k, (top + d) * k], fill=roof, outline=tuple(min(255, int(c * 1.7)) for c in roof))
        if rng.random() < .7: a, b = x + rng.uniform(1.5, w * .5), top + rng.uniform(1.5, d * .4); dr.rectangle([a * k, b * k, (a + w * .3) * k, (b + d * .3) * k], fill=tuple(int(c * .55) for c in roof), outline=tuple(min(255, int(c * 1.4)) for c in roof))
        if rng.random() < .18: dr.ellipse([(x + w / 2) * k - 3, (top + 1.5) * k - 3, (x + w / 2) * k + 3, (top + 1.5) * k + 3], fill=(255, 60, 60))
    a = np.asarray(im).astype(F) / 255; return a


def torre():
    town = city(5); bright = np.clip(town - .34, 0, 1)
    s = Surface(town); s.color[:] = town * .55; s.lamp(np.ones((H, W), F), "000000", 0); s.glow += bright * .9
    dark = brushed(31, .22) 
    deck = lambda: ramp("1b232f", "3a4656", smooth(.25, .8, fractal(35, 100, 5)))
    # plataforma: acero oscuro con pasarelas; entre medias se ve la ciudad
    body = chamfer(21, 52, 567, 551, 34)
    holes = union(*[chamfer(x - 24, y - 7, x + 24, y + 7, 5) for x in (60, 530) for y in (300,)], both(lambda a, b: chamfer(118, 60, 212, 76, 6, "abcd", a, b)), both(lambda a, b: chamfer(378, 60, 472, 76, 6, "abcd", a, b)))
    solid = cut(body, holes); m = s.plate(solid, 9, 2.4, base=0, color=deck(), metal=.75, gloss=.55); s.glow *= (1 - m)[..., None]; s.color *= (1 + (dark - 1) * m)[..., None]
    # vigas en celosia sobre los huecos
    truss = union(*[np.where(abs(Y - cy) < 8, abs(((X - cx) + (Y - cy) * sg + 200) % 16 - 8) * .7071 - .8, 9) for cx, cy, sg in ((165, 68, 1), (165, 68, -1))], *[np.where(abs(Y - 532) < 8, abs(((X - 425) + (Y - 532) * sg + 200) % 16 - 8) * .7071 - .8, 9) for sg in (1, -1)]).astype(F)
    truss = np.maximum(truss, holes); t = s.plate(truss, 2.4, .8, base=6, color=rgb("7a8aa0"), metal=1, gloss=.8); s.glow *= (1 - t)[..., None]
    s.plate(cut(holes - 2.6, holes), 2, 1.1, color=rgb("8c9db3"), metal=1, gloss=.8)
    # baranda exterior con balizas
    rail = cut(body, body + 4.5); s.plate(rail, 3.2, 1.6, color=rgb("8b9cb2"), metal=1, gloss=.85)
    dash = both(lambda a, b: np.where((a + b) % 13 < 7, 1.0, 0)) ; s.paint(line(body + 7.6, 2.0), ramp("12171f", "f0b429", dash), .1, .4)
    plates = drawn(lambda dr, k: [stroke(dr, k, [(p if side else 590 - p, q if side else 600 - q) for p, q in w], .7) for side in (0, 1) for w in ([(98, 52), (98, 84)], [(228, 52), (228, 84)], [(362, 52), (362, 84)], [(492, 52), (492, 84)], [(21, 93), (95, 93)], [(21, 190), (95, 190)], [(21, 284), (95, 284)], [(495, 93), (567, 93)], [(495, 190), (567, 190)], [(495, 284), (567, 284)])])
    s.groove(plates, 1.2, .7)
    tread = smooth(.55, .8, abs(np.sin(X * .8 + Y * .8)) * (np.sin(X * .4 - Y * .4) > 0) + abs(np.sin(X * .8 - Y * .8)) * (np.sin(X * .4 - Y * .4) <= 0)); s.z += tread * .2 * m * inside(-(chamfer(88, 78, 502, 522, 17))) * inside(-pile_boxes(4))
    well = chamfer(95, 85, 495, 515, 12); s.plate(cut(chamfer(87, 77, 503, 523, 17), well), 3.6, 1.8, color=rgb("a7b7ca"), metal=1, gloss=.9)
    w = s.plate(well, 0, 1, base=8, color=rgb("26303e"), metal=.9, gloss=.7)
    # casillas: suelo de cristal, la ciudad debajo
    glass = cells(lambda a, b, c, d: chamfer(a + 3, b + 3, c - 3, d - 3, 11)); s.plate(cut(glass - 2.3, glass), 2, 1.1, color=rgb("b4c4d8"), metal=1, gloss=.95)
    g = s.plate(glass, -4.5, 1, metal=0, gloss=1)
    s.open(glass)
    tone = rgb("7fb4ff") * (1 - MONSTER)[..., None] + rgb("ffc680") * MONSTER[..., None]
    s.color = mix(s.color, town * .42 * (.45 + .75 * tone) + tone * .045, g); s.glow += bright * g[..., None] * .36 * (.4 + .7 * tone)
    s.glow += line(glass + 1.1, .9)[..., None] * tone * .8
    glare = np.clip(1 - abs(((X - 95) % 78 + (Y % 100) * .6) - 55) / 11, 0, 1) + .6 * np.clip(1 - abs(((X - 95) % 78 + (Y % 100) * .6) - 76) / 4, 0, 1); s.lamp(glare * g, "cfe2ff", .06)
    s.bolts([(x - 39, y) for x in COLUMNS[1:] for y in (92, 190, 288, 312, 410, 508)], 1.5)
    for kind, x, y in PILES:
        i = box(x - 29, y - 40, x + 29, y + 40, 2); o = chamfer(x - 32.5, y - 43.5, x + 32.5, y + 43.5, 8)
        s.plate(cut(o, i), 2.4, 1.2, color=rgb("93a4ba"), metal=1, gloss=.9); s.plate(i, -2.6, 1, color=rgb("0f1722"), metal=.4, gloss=.8)
        mark = np.maximum(line(i + 4, 1.6), 0) * (np.minimum(abs(X - x), abs(Y - y)) > 9); s.paint(mark, rgb("f0b429"), 0, .3); s.lamp(mark, "f0b429", .22)
    icon = pile_icons(1.7); s.paint(icon, rgb("e9eef5"), 0, .3); s.lamp(icon, "bcd4f0", .3)
    # rotulos pintados en el acero
    words = text([("KAIBA CORP. TOWER", 295, 68, 8.4, 180), ("KAIBA CORP. TOWER", 295, 532, 8.4, 0)]); s.paint(words, rgb("f2f6fb"), 0, .3); s.lamp(words, "cfe2ff", .30)
    for x, y in ((40, 74), (550, 74), (40, 529), (550, 529), (106, 68), (484, 68), (106, 532), (484, 532)): 
        s.plate(ring(x, y, 5.6), 1.6, 1, color=rgb("6f8096"), metal=1, gloss=.9); lens(s, x, y, 3.6, "ff3030", 1.0)
    # helipuerto en el centro
    q = ring(295, 300, 0); s.dim(inside(q - 33)); s.plate(q - 33, 5, 2, base=8, color=rgb("28323f"), metal=.7, gloss=.6); s.plate(cut(q - 33, q - 30), 1.4, .8, color=rgb("a7b7ca"), metal=1, gloss=.9)
    s.paint(line(q - 26, 2.4), rgb("f0b429"), 0, .3); s.lamp(line(q - 26, 2.4), "f0a020", .12)
    s.lamp(sum(np.exp(-((np.hypot(X - 295 - 30 * np.cos(t), Y - 300 - 30 * np.sin(t))) / 1.1) ** 2) for t in np.radians(range(0, 360, 30))), "8fe0ff", 1.1)
    e = kc(295, 300, 21, 4.2); s.paint(e, rgb("f2f6fb"), 0, .3); s.lamp(e, "cfe2ff", .45)
    return s.render(1.0, .7)


CROSS = [(x - 39, y) for x in COLUMNS[1:] for y in (190, 410)]


def either(fn): return np.maximum(fn(X, Y), fn(XR, YR))   # para mascaras; both() es para distancias


def seams2(paths, width=.8):
    return drawn(lambda dr, k: [stroke(dr, k, [(a, b) if side else (590 - a, 600 - b) for a, b in q], width) for side in (0, 1) for q in paths])


def virtual():
    s = Surface(rgb("030a1e"))
    # ciberespacio: columnas de datos y panales de luz
    far = fractal(201, 150, 5); s.color = ramp("020716", "0a2a66", smooth(.35, .75, far))
    d, ident = hexes(17); lot = (np.sin(ident * 12.9898) * 43758.5453) % 1
    s.lamp(line(d, .5) * (.12 + .5 * smooth(.45, .7, far)), "2a86ff", .6); s.lamp(smooth(.8, 1, lot) * inside(1.2 - d), "1c6cff", .28)
    rng = np.random.default_rng(3)
    def rain(dr, k):
        for _ in range(170):
            x, y = rng.integers(0, 95) * 6 + 3, rng.uniform(-20, 600)
            for i in range(rng.integers(4, 14)):
                if rng.random() < .75: dr.rectangle([x * k, (y + i * 3.6) * k, (x + 1.5) * k, (y + i * 3.6 + 2.2) * k], fill=int(255 * (1 - i / 15) * .6))
    s.lamp(drawn(rain), "49c4ff", .55)
    # cuerpo: vidrio azul con canto de boton brillante
    body = chamfer(21, 52, 567, 551, 30, "ac"); body = np.maximum(body, chamfer(21, 52, 567, 551, 9, "bd"))
    s.dim(inside(body)); grad = np.clip((Y - 52) / 499, 0, 1); grad = abs(grad * 2 - 1)
    m = s.plate(body, 7, 3.2, base=0, color=ramp("0b2a78", "1a5fd0", grad), metal=.45, gloss=.95)
    s.lamp(line(body + 1.2, 1.1), "7fe6ff", .75); s.groove(line(body + 6.5, .8), 1.2, .6)
    s.lamp(line(body + 8.6, .7), "ffcf4a", .6)
    trace = circuits(207, (24, 54, 566, 548), 150, 6, .5, 1.2); s.groove(trace * m, .9, .45); s.lamp(trace * m, "3fb4ff", .20)
    db, ib = hexes(12); rb0 = (np.sin(ib * 45.164) * 43758.5453) % 1; s.z += m * (np.clip(db / 1.2, 0, 1) * 1.1 + rb0 * 1.5); s.color *= (1 - m * (.30 + .30 * rb0))[..., None]
    s.paint(m * smooth(.93, .94, rb0) * inside(1 - db), rgb("bfe2ff"), .9, 1); s.lamp(m * smooth(.80, .81, rb0) * (rb0 < .9) * inside(2.2 - db), "2fa0ff", .4)
    rail = both(lambda a, b: np.maximum(np.maximum(24 - a, a - 28.5), abs(b - 300) - 205)).astype(F); s.plate(rail, 3, 1.8, base=8, color=rgb("9fc4ea"), metal=1, gloss=1); s.groove(inside(rail) * smooth(.55, .8, np.sin(Y * 1.1)), 1.2, .6)
    for x in (93.5, 496.5):
        for y in (190, 300, 410): c0 = chamfer(x - 6, y - 9, x + 6, y + 9, 4); s.plate(c0, 5, 1.8, base=8, color=rgb("b9d6f2"), metal=1, gloss=1); s.lamp(inside(np.maximum(abs(X - x) - 1.2, abs(Y - y) - 5)), "7fe6ff", .9)
    # pestanas inclinadas de los frisos, como botones
    def slant(x0, x1, y0, y1, lean, px, py): 
        u = px - (py - (y0 + y1) / 2) * lean
        return np.maximum(np.maximum(x0 - u, u - x1) * .9, np.maximum(y0 - py, py - y1)).astype(F)
    for x0, x1, tone, glow in ((104, 214, "5a22b8", "c08bff"), (376, 486, "0f7a4a", "6dffb4")):
        t = both(lambda a, b: slant(x0, x1, 60, 77, -.55, a, b)); s.plate(t, 2.6, 2, base=7, color=rgb(tone), metal=.35, gloss=1)
        s.dim(inside(t)); s.lamp(line(t + .8, .8), glow, .7)
        chev = either(lambda a, b: np.where((abs(b - 68.5) < 5) & (a > x0 + 16) & (a < x1 - 16), 1.0, 0) * smooth(-.1, .25, np.sin((a + abs(b - 68.5)) * .62))); s.lamp(chev * inside(t), glow, .42)
    t = both(lambda a, b: slant(226, 364, 57, 80, -.55, a, b)); s.plate(t, 4, 2.4, base=7, color=ramp("0a3fa8", "2f9bff", np.where(Y < 300, np.clip((80 - Y) / 23, 0, 1), np.clip((Y - 520) / 23, 0, 1))), metal=.35, gloss=1); s.dim(inside(t)); s.lamp(line(t + 1, .9), "ffd95e", .8)
    words = text([("VIRTUAL DUEL SYSTEM", 295, 68.5, 9, 180), ("VIRTUAL DUEL SYSTEM", 295, 531.5, 9, 0)]); s.paint(words, rgb("ffffff"), 0); s.lamp(words, "cfeeff", .55)
    # pozo: suelo de panales
    well = chamfer(92, 82, 498, 518, 18, "ac"); s.plate(cut(chamfer(87, 77, 503, 523, 20, "ac"), well), 4, 1.9, color=rgb("5cb8ff"), metal=.8, gloss=1)
    w = s.plate(well, 0, 1, base=3, color=rgb("06143a"), metal=.2, gloss=.9); s.dim(w)
    d2, id2 = hexes(9); r2 = (np.sin(id2 * 78.233) * 43758.5453) % 1; s.z += w * (smooth(0, 1, d2) * .8 + r2 * .8); s.color = mix(s.color, rgb("1450b0"), w * r2 * .45); s.lamp(w * line(d2, .45), "2f8cff", .30)
    # casillas: pantallas holograficas con dos esquinas cortadas
    glass = cells(lambda a, b, c, e: np.maximum(chamfer(a + 3, b + 3, c - 3, e - 3, 15, "ac"), chamfer(a + 3, b + 3, c - 3, e - 3, 4, "bd")))
    s.plate(cut(glass - 2.6, glass), 2.6, 1.3, base=4, color=ramp("3b8df0", "a9dcff", smooth(.2, .8, fractal(210, 60, 3))), metal=.85, gloss=1)
    up = smooth(0, 1, np.select([Y < 190, Y < 300, Y < 410], [(Y - 92) / 96, (Y - 192) / 96, (Y - 312) / 96], (Y - 412) / 96))
    spell = ramp("12103f", "4a2ea6", up); mon = ramp("052a5c", "0f86d8", up)
    g = s.plate(glass, -2.4, 1, base=3.4, color=spell * (1 - MONSTER)[..., None] + mon * MONSTER[..., None], metal=0, gloss=1); s.glow *= (1 - g)[..., None]
    s.open(glass)
    s.color *= (1 - .42 * g)[..., None]
    cy, vi = MONSTER * g, (1 - MONSTER) * g
    d3, id3 = hexes(13); r3 = (np.sin(id3 * 39.425) * 43758.5453) % 1
    for mask, c in ((cy, "55dcff"), (vi, "a884ff")):
        s.lamp(mask * line(d3, .5), c, .22); s.lamp(mask * smooth(.72, 1, r3) * inside(1 - d3), c, .20); s.lamp(line(glass + 1.2, 1) * mask / np.maximum(g, .01), c, .85)
    scan = smooth(.6, 1, .5 + .5 * np.sin(Y * 2.4)); s.glow *= (1 - .2 * scan * g)[..., None]
    # mira en cada casilla y rombo dorado en los cruces
    marks = drawn(lambda dr, k: [stroke(dr, k, [((a + c) / 2 + sx * 15, (b + e) / 2 + sy * 22 - sy * 7), ((a + c) / 2 + sx * 15, (b + e) / 2 + sy * 22), ((a + c) / 2 + sx * 15 - sx * 7, (b + e) / 2 + sy * 22)], .8) for a, b, c, e in CELLS for sx in (-1, 1) for sy in (-1, 1)]); s.lamp(marks * g, "e8fbff", .38)
    gem = union(*[(abs(X - x) + abs(Y - y) - 6.2) * .7071 for x, y in CROSS]); s.plate(gem, 3, 3, base=5, color=rgb("ffc93c"), metal=.8, gloss=1); s.lamp(np.clip(-gem / 5, 0, 1) ** 2, "fff0b0", .5)
    bar = np.maximum(abs(Y - 300) - 5.5, abs(X - 295) - 192).astype(F); s.plate(bar, 2.2, 1.8, base=4, color=rgb("123f9c"), metal=.4, gloss=1); s.dim(inside(bar)); s.lamp(line(bar + .8, .7), "5fd0ff", .7)
    s.lamp(inside(bar + 2) * smooth(.2, .5, np.sin(abs(X - 295) * .42 + abs(Y - 300) * .42)), "38b6ff", .55)
    glare = np.clip(1 - abs(((X - 95) % 78 + (Y % 100) * .6) - 50) / 13, 0, 1); s.lamp(glare * g, "dff4ff", .06)
    for kind, x, y in PILES:
        i = chamfer(x - 29, y - 40, x + 29, y + 40, 8, "ac"); s.plate(cut(i - 3, i), 3, 1.5, base=7, color=rgb("67bfff"), metal=.85, gloss=1)
        m = s.plate(i, -2.4, 1, base=7, color=ramp("06184a", "0d3b94", np.clip((Y - y + 40) / 80, 0, 1)), metal=.1, gloss=1); s.dim(m); s.lamp(line(i + 2, .8), "ffcf4a" if kind == "deck" else "55c8ff", .7)
    s.lamp(pile_icons(1.5), "bfeaff", .7)
    for x in (60, 530): 
        for r, c in ((13, "55d0ff"), (9, "ffcf4a")): s.lamp(line(np.maximum(abs(X - x) + abs(Y - 300) - r, 0 * X - 99) * .7071, 1.1), c, .7)
        s.lamp(np.exp(-((abs(X - x) + abs(Y - 300)) / 5) ** 2), "eaffff", .9)
    # emblema: dos anillos enlazados sobre un disco de luz
    q = ring(295, 300, 0); a = np.arctan2(Y - 300, X - 295); s.dim(inside(q - 33)); s.plate(q - 33, 5, 2.6, base=5, color=rgb("1c62d8"), metal=.6, gloss=1); s.plate(q - 28, -3, 1.4, color=rgb("04123a"), metal=0, gloss=1)
    s.lamp(line(q - 30.5, 1.2), "ffd95e", .9); s.lamp(line(q - 25, 1) * smooth(-.2, 0, np.sin(a * 16)), "59d6ff", .9); s.lamp(np.exp(-(q / 14) ** 2), "2a8cff", .6)
    left, right = ring(287.5, 300, 11.5), ring(302.5, 300, 11.5); over = Y < 300
    ra, rb = np.clip((2.1 - abs(left)) * SCALE, 0, 1), np.clip((2.1 - abs(right)) * SCALE, 0, 1); ga, gb = np.clip((3.3 - abs(left)) * SCALE, 0, 1), np.clip((3.3 - abs(right)) * SCALE, 0, 1)
    s.lamp(ra * np.where(over, 1, 1 - gb), "4fc4ff", .62); s.lamp(rb * np.where(over, 1 - ga, 1), "ffb93a", .62)
    return s.render(1.0, .85)


def earth():
    """La Tierra desde la orbita: esfera con mar, tierra, nubes, atmosfera y noche. Devuelve color y luz."""
    cx, cy, R = 200.0, 560.0, 470.0; dx, dy = (X - cx) / R, (Y - cy) / R; r2 = dx * dx + dy * dy; r = np.sqrt(r2); ball = np.clip((1 - r) * R * SCALE + .5, 0, 1)
    z = np.sqrt(np.clip(1 - r2, 0, 1)); k = np.arcsin(np.clip(r, 0, 1)) / np.maximum(r, 1e-4)
    mx, my = ((dx * k * .72 + .25) * W * .8 + W * .1).astype(F), ((dy * k * .72 + 1.0) * H * .8).astype(F)
    warp = lambda a: cv2.remap(a.astype(F), mx, my, cv2.INTER_LINEAR, borderMode=cv2.BORDER_REFLECT)
    bx, by = fractal(341, 80, 5) - .5, fractal(343, 80, 5) - .5; mx2, my2 = (mx + bx * 330).astype(F), (my + by * 330).astype(F); swirl = lambda a: cv2.remap(a.astype(F), mx2, my2, cv2.INTER_LINEAR, borderMode=cv2.BORDER_REFLECT)
    fine = fractal(345, 9, 4); land = warp(fractal(311, 150, 9)) + (fine - .5) * .05; height = warp(fractal(331, 40, 7)); cl = swirl(fractal(351, 105, 9, 1.6, .9)); cl2 = swirl(fractal(371, 26, 6, 1.5, .9)) * .8 + fine * .2; core = smooth(.50, .74, fractal(391, 16, 5)); roads = np.exp(-((fractal(393, 34, 4) - .5) / .008) ** 2) * smooth(.4, .6, fractal(394, 60, 3)); town = core * (.12 + .9 * smooth(.45, .95, noise(395, .55))) * .75 + roads * (.10 + .5 * smooth(.4, .9, noise(396, .5)))
    is_land = smooth(.515, .53, land); sea = ramp("04122e", "0d3a66", smooth(.3, .52, land)); sea = mix(sea, rgb("1f6c84"), smooth(.485, .515, land) * .4)
    ground = mix(ramp("1c3320", "6d6244", smooth(.35, .62, height)), rgb("b9ab8e"), smooth(.6, .78, height) * .6)
    color = mix(sea, ground, is_land); clouds = smooth(.50, .78, cl * .62 + cl2 * .38); color = color * (1 - .35 * np.roll(clouds, (9, 7), (0, 1)))[..., None]; color = mix(color, rgb("c3cede") * (.72 + .4 * cl2)[..., None], clouds * .8)
    day = np.clip(dx * -.80 + dy * -.42 + z * .20, 0, 1); lit = smooth(0, .5, day)
    color = color * (.035 + 1.0 * lit)[..., None] * (1 - np.array([0, .10, .22]) * (smooth(.0, .3, day) * (1 - smooth(.3, .6, day)))[..., None]) + (town * is_land * (1 - smooth(0, .18, day)) * (1 - clouds * .8))[..., None] * rgb("ffb45a") * 1.5 + ((1 - lit) * (.35 + .65 * fine) * (.55 + .9 * is_land + 1.2 * clouds))[..., None] * rgb("1c3a70") * .42
    rim = np.clip(1 - z, 0, 1) ** 4; color = color + (rim * (.15 + lit))[..., None] * rgb("6fb8ff") * .9
    halo = np.exp(-np.clip(r - 1, 0, 9) * R / 9) * (1 - ball) * (.25 + .75 * smooth(-.6, .5, -dx - dy))
    rng = np.random.default_rng(8); pts = [(rng.uniform(0, 570), rng.uniform(0, 600), rng.uniform(.18, .75) * (2 if rng.random() < .03 else 1), rng.uniform(.3, 1)) for _ in range(900)]
    stars = drawn(lambda dr, q: [dr.ellipse([(x - a) * q, (y - a) * q, (x + a) * q, (y + a) * q], fill=int(255 * b)) for x, y, a, b in pts])
    neb = smooth(.45, .85, fractal(401, 170, 6)); space = ramp("01020a", "1c1a4e", neb) + smooth(.6, .9, fractal(411, 120, 5))[..., None] * rgb("3a1650") * .6
    s_only = space + (stars * .9)[..., None]
    return np.clip(s_only, 0, 1), np.clip(space * (1 - ball)[..., None] + color * ball[..., None] + halo[..., None] * rgb("58aaff") * .95 + (stars * (1 - ball))[..., None], 0, 1.2)


def orbital():
    sky, view = earth(); s = Surface(sky * .25); s.metal[:] = 0; s.glow += sky * .6
    ceramic = ramp("dfe5ec", "fbfdff", smooth(.2, .8, fractal(301, 120, 5)))
    def pod(px, py): return np.minimum(box(21, 52, 567, 551, 34), 99)
    body = box(21, 52, 567, 551, 34); m = s.plate(body, 11, 8, base=0, color=ceramic, metal=.06, gloss=.85); s.dim(m)
    # losetas termicas y paneles grises
    tile = np.minimum(abs((X - 295) % 13 - 6.5), abs((Y - 300) % 13 - 6.5)); zone = np.maximum(smooth(.5, .53, fractal(303, 70, 2)), 0) * inside(body + 9); s.groove(line(6.5 - np.maximum(abs((X - 295) % 13 - 6.5), abs((Y - 300) % 13 - 6.5)), .45) * zone, .45, .28)
    s.groove(line(body + 9, .9), 1.4, .65)
    s.groove(seams2([[(100, 61), (100, 84)], [(222, 61), (222, 78)], [(368, 61), (368, 78)], [(490, 61), (490, 84)], [(30, 94), (92, 94)], [(30, 190), (92, 190)], [(30, 281), (92, 281)], [(498, 94), (558, 94)], [(498, 190), (558, 190)], [(498, 281), (558, 281)]]), 1.4, .65)
    # paneles solares en los frisos
    for x0, x1 in ((108, 214), (376, 482)):
        p = both(lambda a, b: np.maximum(np.maximum(x0 - a, a - x1), abs(b - 68.5) - 7.5)).astype(F); s.plate(cut(p - 2, p), 1.6, .9, color=rgb("aeb9c6"), metal=1, gloss=.9)
        n = s.plate(p, -1.4, .7, color=ramp("0a1c5c", "2b4fc4", smooth(.2, .9, .5 + .5 * np.sin(X * .21 + Y * .35))), metal=.55, gloss=1)
        grid = either(lambda a, b: np.maximum(line((a - x0) % 7.571 - .2, .5), line(abs(b - 68.5), .6))); s.paint(grid * n, rgb("e8c675"), .9)
    p = both(lambda a, b: np.maximum(abs(a - 295) - 64, abs(b - 68) - 8)).astype(F); p = np.maximum(p, both(lambda a, b: (abs(a - 295) + abs(b - 68) - 67) * .7071).astype(F)); s.plate(p, -1.6, .8, color=rgb("14202e"), metal=.4, gloss=.9)
    words = text([("KC ORBITAL STATION", 295, 68, 8.8, 180), ("KC ORBITAL STATION", 295, 532, 8.8, 0)]); s.paint(words, rgb("ffffff"), 0); s.lamp(words, "9fe0ff", .6)
    blue = both(lambda a, b: np.maximum(np.maximum(30 - a, a - 90), abs(b - 88.5) - 1.6)).astype(F); s.paint(inside(blue), rgb("1f6fe0"), 0)
    tiny = text([(w, x, y, 4.2, t) for w, x, y, t in (("AIRLOCK 01", 52, 79, 0), ("O2 / N2", 540, 79, 0), ("O2 / N2", 52, 521, 180), ("AIRLOCK 02", 540, 521, 180))], "SemiBold"); s.paint(tiny, rgb("33465c"), 0)
    # asideros amarillos
    for flip in (0, 1):
        for x in (47, 543):
            a, b = (x, 66) if not flip else (590 - x, 534); dd, hh = horn([(a - 10, b), (a, b), (a + 10, b)], 1.5, 1.5, samples=90); mm = inside(dd); s.color *= (1 - .5 * soft(np.roll(mm, (9, 5), (0, 1)).astype(F), .7) * (1 - mm))[..., None]
            s.z = np.where(dd < 0, 14 + hh * 1.4, s.z); s.paint(mm, rgb("f4b81e"), 0, .9); s.bolts([(a - 11.5, b), (a + 11.5, b)], 2)
    # ventanal: juntas negras y aros blancos; debajo, la Tierra
    well = box(93, 83, 497, 517, 16); s.plate(cut(box(86, 76, 504, 524, 21), well), 4, 3, base=11, color=rgb("c4ced9"), metal=.9, gloss=.95); s.groove(line(well - 3.4, .8), 1, .6)
    w = s.plate(well, 0, 1, base=7, color=rgb("e6ebf1"), metal=.12, gloss=.8)
    ribs = union(*[abs(X - x + 39) - .5 for x in COLUMNS[1:]], abs(Y - 190) - .5, abs(Y - 410) - .5).astype(F); s.groove(line(ribs, .8) * w, 1, .5)
    glass = cells(lambda a, b, c, e: box(a + 3.5, b + 3.5, c - 3.5, e - 3.5, 13)); s.plate(cut(glass - 3, glass - .8), 1.6, 1, color=rgb("8f9cab"), metal=1, gloss=.95); s.plate(cut(glass - .8, glass), -1.5, .5, color=rgb("0a0f16"), metal=0, gloss=.6)
    g = s.plate(glass, -5, 1.2, base=6, color=view * .12, metal=0, gloss=1); s.glow *= (1 - g)[..., None]
    s.open(glass)
    s.glow += view * (g * .72)[..., None]
    tone = rgb("7fd4ff") * (1 - MONSTER)[..., None] + rgb("ffb056") * MONSTER[..., None]; s.glow += line(glass + 1.3, 1)[..., None] * tone * .85
    glare = np.clip(1 - abs(((X - 95) % 78 + (Y % 100) * .6) - 55) / 11, 0, 1) + .6 * np.clip(1 - abs(((X - 95) % 78 + (Y % 100) * .6) - 76) / 4, 0, 1); s.lamp(glare * g, "ffffff", .035)
    s.bolts(CROSS, 2.2)
    band = np.maximum(abs(Y - 300) - 6, abs(X - 295) - 190).astype(F); s.plate(band, -1.8, .9, color=rgb("1a2634"), metal=.5, gloss=.8); s.lamp(inside(band + 2.6) * smooth(-.3, .1, np.sin((X - 295) * .7)) , "5cc8ff", .7)
    for kind, x, y in PILES:
        i = box(x - 29, y - 40, x + 29, y + 40, 6); s.plate(cut(i - 3.4, i), 2.4, 1.8, base=10, color=rgb("b3bfcc"), metal=1, gloss=.95)
        m = s.plate(i, -2.6, 1, base=10, color=rgb("16212e"), metal=.3, gloss=.9); s.lamp(line(i + 2.3, .8), "7fd4ff", .5); s.groove(line(i + 5, .4), .4, .4)
    s.lamp(pile_icons(1.4), "d5f0ff", .55)
    for x in (60, 530): s.plate(ring(x, 300, 13), 2, 1.4, color=rgb("a7b4c2"), metal=1, gloss=.9); s.bolts([(x + 11 * np.cos(t), 300 + 11 * np.sin(t)) for t in np.radians(range(0, 360, 45))], .9); lens(s, x, 300, 7.5, "2f9dff")
    # puerto de atraque
    q = ring(295, 300, 0); a = np.arctan2(Y - 300, X - 295); s.dim(inside(q - 34)); s.plate(q - 34, 5, 3, base=8, color=rgb("eef2f6"), metal=.1, gloss=.9); s.groove(line(q - 28, .8), 1, .6)
    haz = inside(abs(q - 25.2) - 1.9); s.paint(haz, ramp("151b22", "f4b81e", smooth(-.1, .1, np.sin(a * 18))), 0, .4)
    s.plate(cut(q - 22.5, q - 18.5), 2, 1.3, color=rgb("a9b6c4"), metal=1, gloss=1); s.bolts([(295 + 31 * np.cos(t), 300 + 31 * np.sin(t)) for t in np.radians(range(0, 360, 30))], 1.2)
    hole = q - 18.5; s.plate(hole, -4, 1, color=rgb("08111c"), metal=.2, gloss=1); s.lamp(line(q - 16.5, 1), "5cc8ff", .9)
    petals = np.min([abs(np.sin(a - t + q * .05)) * q for t in np.radians((0, 60, 120))], 0); s.groove(np.clip((.7 - petals) * SCALE, 0, 1) * inside(hole + 3), .8, .5); s.paint(inside(hole + 3), rgb("33475e"), .9)
    e = kc(295, 300, 11.5, 2.6); s.paint(e, rgb("ffffff"), 0); s.lamp(e, "9fe0ff", .8)
    return s.render(.95, .6)


def blocks(size, seed, lift):
    """Reja de cubos de alturas distintas: altura con canto, azar por cubo."""
    i, j = np.floor((X - 295) / size), np.floor((Y - 300) / size); r = (np.sin(i * 127.1 + j * 311.7 + seed) * 43758.5453) % 1; r2 = (np.sin(i * 269.5 + j * 183.3 + seed) * 43758.5453) % 1
    edge = size / 2 - np.maximum(abs((X - 295) % size - size / 2), abs((Y - 300) % size - size / 2)); return (r * lift + np.clip(edge / 1.0, 0, 1) * 1.6).astype(F), r.astype(F), r2.astype(F), edge.astype(F)


def adrift(seed):
    """Cubos a la deriva, vistos en oblicuo, sobre un remolino de luz."""
    q = np.hypot(X - 295, Y - 300); a = np.arctan2(Y - 300, X - 295)
    swirl = .5 + .5 * np.sin(a * 3 + q / 26 + 5 * fractal(501, 130, 5)); base = ramp("07030f", "3b1570", smooth(.35, .95, swirl * .6 + .4 * fractal(503, 90, 5))) + (smooth(.72, 1, swirl) * .35)[..., None] * rgb("7a3a80") * .5
    im = Image.fromarray((np.clip(base, 0, 1) * 255).astype(np.uint8)); dr = ImageDraw.Draw(im); rng = np.random.default_rng(seed); k = SCALE
    items = sorted(((rng.uniform(1.5, 12) if rng.random() < .8 else rng.uniform(12, 19)), rng.uniform(0, 570), rng.uniform(0, 600), rng.uniform(0, 1.57)) for _ in range(420))
    for size, x, y, turn in items:
        near = .45 + size / 19 * .75; top = [(x + size * .7 * np.cos(turn + t), y + size * .7 * np.sin(turn + t) * .86) for t in (0, 1.571, 3.142, 4.712)]; drop = size * .95
        for n in range(4):
            p, r = top[n], top[(n + 1) % 4]
            if r[0] < p[0]:
                lum = (.35 + .4 * (p[1] - r[1] > 0)) * near; dr.polygon([(p[0] * k, p[1] * k), (r[0] * k, r[1] * k), (r[0] * k, (r[1] + drop) * k), (p[0] * k, (p[1] + drop) * k)], fill=tuple(int(min(255, c * lum)) for c in (86, 54, 128)), outline=tuple(int(min(255, c * near * .8)) for c in (190, 140, 80)))
        dr.polygon([(a_ * k, b_ * k) for a_, b_ in top], fill=tuple(int(min(255, c * near)) for c in (74, 58, 118)), outline=tuple(int(min(255, c * near)) for c in (255, 208, 120)))
    return np.asarray(im).astype(F) / 255


def cubo():
    sky = adrift(9); s = Surface(sky * .5); s.glow += sky * .26
    gold = ramp("a8742a", "ffe2a0", smooth(.2, .8, fractal(511, 70, 4)))
    # el borde de la mesa se deshace en cubos
    h, r, r2, e = blocks(11, 3.0, 7); lx, ly = (np.floor((X - 295) / 11) + .5) * 11 + 295, (np.floor((Y - 300) / 11) + .5) * 11 + 300
    out = np.maximum(np.maximum(21 - lx, lx - 567), np.maximum(52 - ly, ly - 551)); keep = (out < 0) & ((out < -13) | (r2 < .72)) | ((out < 9) & (r2 > .82)); m = (keep * np.clip(e * SCALE, 0, 1)).astype(F)
    s.dim(keep); s.color = np.where(keep[..., None], 0.02, s.color)
    s.z = np.where(keep, 5 + h, 0); s.paint(m, ramp("15101f", "4a3c66", r), .55, .85); s.metal[:] = np.where(keep, .55, 0)
    s.paint(m * (r2 > .9), gold, 1, 1); s.paint(m * ((r2 > .82) & (r2 <= .9)), rgb("efe9ff"), .2, .9)
    seam = keep * np.clip((.55 - e) * SCALE, 0, 1); s.lamp(seam * smooth(.45, .75, fractal(521, 70, 4)), "ff7ad0", .55)
    ins = keep * (r > .7) * line(e - 2.6, .5); s.paint(ins, rgb("e8c675"), 1)
    # marco de oro grabado
    well = box(94, 84, 496, 516, 1); s.dim(inside(box(86, 76, 504, 524, 1))); s.plate(cut(box(86, 76, 504, 524, 1), well), 5, 1.6, base=11, color=gold, metal=1, gloss=.95)
    key = either(lambda a, b: np.maximum(np.where(abs(b - 80) < 3, 1.0, 0) * smooth(-.1, .2, np.sin(a * .8)), np.where((abs(a - 90) < 3) & (b > 84) & (b < 516), 1.0, 0) * smooth(-.1, .2, np.sin(b * .8)))) * inside(cut(box(87.5, 77.5, 502.5, 522.5, 1), well - 1.5)); s.groove(key, .8, .55)
    w = s.plate(well, 0, 1, base=5, color=rgb("191226"), metal=.6, gloss=.9); s.dim(w); h2, q1, q2, e2 = blocks(4.0, 8.0, 1.6); s.z += w * h2 * .8; s.color *= (1 - .45 * w * q1)[..., None]
    s.lamp(w * np.clip((.4 - e2) * SCALE, 0, 1) * smooth(.55, .75, fractal(523, 60, 4)), "b46bff", .5)
    # casillas: obsidiana con cubos dentro de cubos
    glass = cells(lambda a, b, c, f: box(a + 3, b + 3, c - 3, f - 3, .5)); s.plate(cut(glass - 2.5, glass), 2.6, 1, base=7, color=gold, metal=1, gloss=1)
    neb = smooth(.3, .8, fractal(531, 70, 6)); deep = ramp("0c0618", "46208a", neb) * (1 - MONSTER)[..., None] + ramp("1a0716", "8c2c5e", neb) * MONSTER[..., None]
    g = s.plate(glass, -4, 1, base=6, color=deep * .6, metal=0, gloss=1); s.glow *= (1 - g)[..., None]
    s.open(glass)
    tone = rgb("a37bff") * (1 - MONSTER)[..., None] + rgb("ff86b8") * MONSTER[..., None]
    lines = drawn(lambda dr, k: [(stroke(dr, k, [((a + c) / 2 + z * u, (b + f) / 2 + z * v) for u, v in ((0, -1), (.866, -.5), (.866, .5), (0, 1), (-.866, .5), (-.866, -.5), (0, -1))], .7), [stroke(dr, k, [((a + c) / 2, (b + f) / 2), ((a + c) / 2 + z * u, (b + f) / 2 + z * v)], .7) for u, v in ((0, 1), (.866, -.5), (-.866, -.5))]) for a, b, c, f in CELLS for z in (30, 15)])
    s.glow += (lines * g * .42)[..., None] * tone; s.glow += (line(glass + 1.2, 1))[..., None] * tone * .8
    rng = np.random.default_rng(4); motes = drawn(lambda dr, k: [dr.rectangle([x * k, y * k, (x + z) * k, (y + z) * k], fill=int(255 * v)) for x, y, z, v in zip(rng.uniform(96, 494, 420), rng.uniform(86, 514, 420), rng.uniform(.5, 2.0, 420), rng.uniform(.2, .9, 420))]); s.glow += (motes * g * .5)[..., None] * (tone * .6 + .4)
    def cube(x, y, z, lift=6):
        """Cubo de tres caras en isometrica con grabado y nucleo de luz."""
        u, v = X - x, Y - y; hexa = np.maximum(abs(u) - z * .866, (abs(u) * .5 + abs(v) * .866) - z * .866)
        mm = inside(hexa); ang = np.arctan2(v, u); face = np.where((ang > -np.pi * 5 / 6) & (ang < -np.pi / 6), 0, np.where((ang >= -np.pi / 6) & (ang < np.pi / 2), 1, 2))
        drop = soft(np.roll(mm, (int(z * .5), int(z * .3)), (0, 1)), z * .12) * (1 - mm); s.color *= (1 - .7 * drop)[..., None]; s.glow *= (1 - .7 * drop)[..., None]
        s.dim(mm); s.z = s.z * (1 - mm) + 12 * mm; tint = np.choose(face, (1.15, .55, .8))[..., None] * gold; s.paint(mm, tint, .35, .9)
        axes = ((0, 1), (.866, -.5), (-.866, -.5)); pairs = {0: (1, 2), 1: (0, 1), 2: (0, 2)}
        for f, (i, j) in pairs.items():
            (ax, ay), (bx, by) = axes[i], axes[j]; det = ax * by - ay * bx; p, q = (u * by - v * bx) / det / z, (v * ax - u * ay) / det / z; on = (face == f) * mm
            rim = np.minimum(np.minimum(p, q), np.minimum(1 - p, 1 - q)) * z; s.groove(on * line(rim - z * .1, z * .035), .5, .7)
            cq = np.maximum(abs(p - .5), abs(q - .5)); s.groove(on * line((cq - .27) * z, z * .04), .5, .75); s.lamp(on * inside((cq - .13) * z), "ffd9f0", .9); s.lamp(on * np.exp(-(cq / .2) ** 4), "ff6cc0", .5)
            s.lamp(on * line(np.minimum(p, q) * z, z * .05), "fff0c8", .6)
    for x, y in CROSS: cube(x, y, 5.6)
    band = np.maximum(abs(Y - 300) - 5, abs(X - 295) - 190).astype(F); s.plate(band, 2, 1.2, base=6, color=gold, metal=1, gloss=.95); s.groove(line(band + 2.2, .6), .7, .6); s.lamp(inside(band + 3.4) * smooth(0, .3, np.sin((X - 295) * .55)), "ff9ad6", .9)
    for kind, x, y in PILES:
        i = box(x - 29, y - 40, x + 29, y + 40, .5); s.plate(cut(i - 3.6, i), 3, 1.2, base=13, color=gold, metal=1, gloss=1); m = s.plate(i, -4, 1, base=13, color=rgb("170d28"), metal=.1, gloss=1); s.dim(inside(i - 3.6)); s.lamp(line(i + 2.4, .8), "c08bff", .6)
    s.lamp(pile_icons(1.4), "ffd9a0", .6)
    for x in (60, 530): cube(x, 300, 12.5)
    for x, y in ((56, 71), (534, 529), (534, 71), (56, 529)): cube(x, y, 12)
    p = both(lambda a, b: np.maximum(abs(a - 295) - 70, abs(b - 65.5) - 7.5)).astype(F); s.dim(inside(p - 2)); s.plate(p, 2.5, 1.2, base=13, color=rgb("1a1128"), metal=.4, gloss=.9); s.plate(cut(p - 2, p), 3.4, .9, base=13, color=gold, metal=1, gloss=1)
    words = text([("QUANTUM DIMENSION", 295, 65.5, 8.6, 180), ("QUANTUM DIMENSION", 295, 534.5, 8.6, 0)]); s.paint(words, rgb("ffe9bf"), 0); s.lamp(words, "ffc0e6", .45)
    s.lamp(np.exp(-(np.hypot(X - 295, Y - 300) / 34) ** 2), "c05cff", .5); cube(295, 300, 33)
    return s.render(1.0, .75, (1.02, 1.0, 1.03))


# --- suelos de las magias de campo ---------------------------------------------------------------

def specks(seed, count, low, high, near_edge=False):
    rng = np.random.default_rng(seed); spots = []
    while len(spots) < count:
        x, y = rng.uniform(0, 570), rng.uniform(0, 600)
        if near_edge and rng.random() > max(abs(x - 295) / 200, abs(y - 300) / 215) ** 3: continue
        spots.append((x, y, rng.uniform(low, high), rng.uniform(.4, 1)))
    return drawn(lambda dr, k: [dr.ellipse([(x - r) * k, (y - r) * k, (x + r) * k, (y + r) * k], fill=int(255 * a)) for x, y, r, a in spots])


def petals(seed, count, tones):
    """Petalos sueltos, mas espesos hacia el borde del tablero."""
    rng = np.random.default_rng(seed); layers = []
    for tone in tones:
        def go(dr, k):
            for _ in range(count):
                x, y = rng.uniform(40, 550), rng.uniform(60, 545)
                if rng.random() > .10 + max(abs(x - 295) / 215, abs(y - 300) / 230) ** 4: continue
                turn, size = rng.uniform(0, 6.28), rng.uniform(2.6, 5.4); u = np.linspace(0, 6.28, 22)
                px, py = size * np.cos(u), size * .62 * np.sin(u) * (1 - .35 * np.cos(u))
                dr.polygon([((x + a * np.cos(turn) - b * np.sin(turn)) * k, (y + a * np.sin(turn) + b * np.cos(turn)) * k) for a, b in zip(px, py)], fill=int(rng.uniform(170, 255)))
        layers.append((drawn(go), tone))
    return layers


def ridge(seed, cell, width, stretch=1.0):
    """Red de lineas finas que se ramifican."""
    return np.exp(-(abs(fractal(seed, cell, 6, stretch, 1) - fractal(seed + 40, cell, 5, 1, stretch)) / width) ** 2)


def ground(kind):
    if kind in ("mori", "kouya", "yama", "sougen", "umi", "yami"): return ambient(kind, (98, 88, 492, 512))
    flow = fractal(601, 130, 6)
    if kind == "sanctu":
        cloud = smooth(.38, .72, fractal(611, 95, 7, 1.7, 1)); base = mix(ramp("4f86bd", "9cc3e2", Y / 600), rgb("e6ecf4") * (.72 + .28 * fractal(613, 30, 5))[..., None], cloud * .85) * .82
        beam = smooth(.45, .9, noise(615, 34, .8, 40)); base = light(base, "ffe9b0", np.roll(beam, 0) * (1 - Y / 700) * .16)
        for mask, tone in petals(7, 190, ("b83a5e", "d9607f", "f3a7b8")):
            base = base * (1 - .3 * soft(np.roll(mask, (6, 4), (0, 1)), .8) * (1 - mask))[..., None]; base = mix(base, rgb(tone) * .95, mask)
        return base
    if kind == "gaia":      # raices de un arbol enorme que cruzan el musgo desde las esquinas
        base = ramp("0d1a10", "4f6e2e", smooth(.28, .75, flow) * .6 + .4 * noise(621, 1.6)); rng = np.random.default_rng(21); z = np.zeros((H, W), F)
        for turn in range(26):
            a = turn / 26 * 6.283 + rng.normal(0, .08); x, y = 295 + 410 * np.cos(a), 300 + 410 * np.sin(a); way, wide, path = a + np.pi + rng.normal(0, .25), rng.uniform(6, 15), [(x, y)]
            for _ in range(rng.integers(7, 14)): way += rng.normal(0, .28); x += 30 * np.cos(way); y += 30 * np.sin(way); path.append((x, y))
            t = np.linspace(0, len(path) - 1, 120); wave = 3 * np.sin(t * 2.3 + turn); px, py = np.interp(t, range(len(path)), [q[0] for q in path]) + wave, np.interp(t, range(len(path)), [q[1] for q in path]) - wave
            px, py = np.convolve(np.pad(px, 6, "edge"), np.ones(13) / 13, "valid"), np.convolve(np.pad(py, 6, "edge"), np.ones(13) / 13, "valid")
            _, dome = horn(list(zip(px, py)), wide, 1.0, .8); z = np.maximum(z, dome)
        root = np.clip(z * 1.5, 0, 1); grain = z + .5 * noise(633, 1.5); lit = np.clip(.5 - (np.gradient(soft(grain, .5), axis=1) * .6 + np.gradient(soft(grain, .5), axis=0)) * -1.1, 0, 1)
        bark = ramp("20130b", "a07a4e", lit * (.6 + .5 * noise(635, 2.2))); moss = smooth(.5, .75, fractal(637, 34, 4)) * smooth(.3, .8, lit); bark = mix(bark, rgb("5f8a35"), moss * .55)
        base = base * (1 - .65 * soft(np.roll(root, (10, 7), (0, 1)), 2.2) * (1 - root))[..., None]; base = mix(base, bark, root)
        return light(base, "d6ff7a", (specks(8, 70, .5, 1.4) + soft(specks(8, 70, .5, 1.4), 3)) * .7)
    if kind == "water":
        swell = fractal(641, 60, 6, 2.6, .8); wave = .5 + .5 * np.sin(Y / 9 + swell * 15); base = ramp("032446", "1f86b8", wave * .7 + .3 * flow)
        foam = smooth(.80, .98, wave) * smooth(.42, .68, fractal(643, 18, 5, 1.8, 1)); lace = ridge(645, 26, .03) * smooth(.45, .9, wave)
        return light(light(base, "bfeeff", foam * .55 + lace * .22), "ffffff", specks(9, 120, .3, .8) * smooth(.6, .9, wave) * .7)
    if kind == "burn":
        crust = ramp("120809", "4a2620", smooth(.25, .75, fractal(651, 40, 7))) * (.8 + .4 * noise(653, 1.2))[..., None]; crack = ridge(655, 85, .020); heat = smooth(.35, .7, fractal(659, 140, 4))
        base = crust + (soft(crack, 5) * (.35 + .9 * heat))[..., None] * rgb("ff4a10") * .8
        base = mix(base, ramp("ff5a12", "ffe27a", smooth(.3, .9, crack)), smooth(.25, .8, crack) * (.55 + .45 * heat))
        return light(base, "ffb050", (specks(10, 130, .3, 1.1) + soft(specks(10, 130, .3, 1.1), 2)) * .7)
    if kind == "desert":     # Rising Air Current: cielo abierto y corriente que sube
        base = ramp("1c4f8e", "79b2dd", smooth(.2, .8, 1 - Y / 640 * .5 - .3 * flow)); cloud = smooth(.52, .8, fractal(661, 90, 7, 2.4, .8)); base = mix(base, rgb("dbe7f1") * .88, cloud * .75)
        lift = Y + 26 * np.sin(X / 74) + 60 * fractal(663, 150, 3); rng = np.random.default_rng(23); track = rng.random(700)
        lane = np.interp(np.clip(lift, 0, 699), np.arange(700), np.convolve(track, np.ones(3) / 3, "same")); gust = smooth(.62, .85, lane) * smooth(.45, .7, fractal(667, 120, 3, 2.6, .5))
        return light(base, "f2fbff", gust * .42 + soft(gust, 2) * .18)
    if kind == "shine":
        q = np.hypot(X - 295, Y - 300); a = np.arctan2(Y - 300, X - 295); rays = np.random.default_rng(12).random(180); fan = np.interp((a + np.pi) / (2 * np.pi) * 179, np.arange(180), np.convolve(np.r_[rays[-1], rays, rays[0]], (.25, .5, .25), "valid"))
        base = ramp("70747c", "e9e6da", smooth(.2, .7, fan) * .8 + .2 * flow); base = light(base, "ffe9a8", np.exp(-(q / 150) ** 2) * .28 + smooth(.62, .8, fan) * .16)
        return light(base, "ffffff", (specks(13, 160, .3, 1.2) + soft(specks(13, 160, .3, 1.2), 2.2)) * .5) * .88
    base = ramp("0b0418", "4c1d86", smooth(.32, .78, fractal(671, 100, 6, 1.4, 1))); rng = np.random.default_rng(14)      # dark: Mystic Plasma Zone
    def bolts(dr, k):
        for _ in range(26):
            x, y = rng.uniform(40, 550), rng.uniform(40, 560); turn = rng.uniform(0, 6.28); path = [(x, y)]
            for _ in range(rng.integers(10, 24)):
                turn += rng.normal(0, .55); x += 6.5 * np.cos(turn); y += 6.5 * np.sin(turn); path.append((x, y))
                if rng.random() < .16: stroke(dr, k, [(x, y)] + [(x + n * 5 * np.cos(turn + 1) + rng.normal(0, 2), y + n * 5 * np.sin(turn + 1) + rng.normal(0, 2)) for n in range(1, 6)], .5)
            stroke(dr, k, path, 1.0)
    bolt = drawn(bolts); return light(light(base, "3f7dff", soft(bolt, 5) * 1.5 + soft(bolt, 1.5) * .8), "e4efff", bolt * .95)


def steel():
    """La mesa limpia de Yugi en acero azulado: sin ojo y con el emblema en el centro."""
    original, modern_fields.pile_mark = modern_fields.pile_mark, lambda *_: None      # sin los signos egipcios de los mazos
    base = clean("normal", False); modern_fields.pile_mark = original; base = mix(base, rgb("bfe3ff"), pile_icons(1.2) * .55); grey = base.mean(-1)[..., None]; base = (base * .45 + grey * .55 * rgb("9cc4ea") * 1.7) * .95
    table = box(*TABLE, 14); s = Surface(base); s.dim(inside(table)); s.window = np.maximum(s.window, inside(table + 5) * .62).astype(F)
    q = (np.maximum(abs(X - 295) * .866 + abs(Y - 300) * .5, abs(Y - 300)) - 19).astype(F); s.dim(inside(q - 2)); mark = kc(295, 300, 13, 2.4)
    base = mix(base, rgb("0b1828"), inside(q)); base = light(mix(base, rgb("cfe4f7"), line(q, 1.4)), "57b4ff", soft(line(q, 1.4) + mark, 2.4) * .8); base = np.clip(mix(base, rgb("f2f8ff"), mark), 0, 1)
    bright = base.max(-1); return base, 1 - s.window * (1 - .9 * smooth(.06, .22, bright - soft(bright, 5)))


def floor(kind):
    """Suelo de una magia de campo: apagado fuera de la mesa, con la sombra que esta deja."""
    base = ground(kind); out = 1 - inside(box(*TABLE, 24))
    shadow = soft(np.roll(1 - out, (18, 9), (0, 1)), 8) * out
    return base * (1 - .30 * out)[..., None] * (1 - .6 * shadow)[..., None]


TABLES = {"arena": arena, "torre": torre, "virtual": virtual, "orbital": orbital, "cubo": cubo, "steel": steel}
FLOORS = ("mori", "kouya", "yama", "sougen", "umi", "yami", "sanctu", "gaia", "water", "burn", "desert", "shine", "dark")


def pixels(image):
    return (np.clip(image, 0, 1) * 255 + .5).astype(np.uint8)


def main(names):
    for name in names or [*TABLES, *(f"floor_{kind}" for kind in FLOORS)]:
        if name in TABLES:
            image, frame = TABLES[name]()
            save(OUT / f"{name}_normal.webp", pixels(image), 90)
            save(OUT / f"{name}_frame.webp", pixels(np.dstack([image, frame])), 90)
        else:
            save(OUT / f"{name}.webp", pixels(floor(name.split("_")[1])), 86)
        print(name, flush=True)


if __name__ == "__main__":
    main(sys.argv[1:])
