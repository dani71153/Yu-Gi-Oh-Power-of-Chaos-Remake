"""Dibuja el daño del campo en los duelos de Yugi (Configuracion > Mesa > Daño en el campo).

No son imagenes acabadas sino mapas para duel_field_damage.gdshader: cada punto guarda a que distancia
esta de su grieta y en que nivel de daño nace (0-4), y con eso el shader las hace crecer y cerrarse.
Cada mitad de la mesa (570x300, y 300-600) tiene las suyas; la del rival (_1) se dibuja girada 180
grados alrededor de CENTER.

    python tools/field_damage.py

Genera game/assets/damage. Necesita NumPy y Pillow.
"""
import math
import random

import numpy as np
from PIL import Image, ImageFilter

from modern_fields import GLYPHS, H, HEIGHT, OUT as FIELDS, SCALE, W, blur, drawn

OUT = FIELDS.parent / "damage"
K = 2                                   # pixeles por punto de la mesa
CENTER = (294, 301.5)                   # duel_field_damage.gd gira la mitad del rival alrededor de aqui
REACH = 16.0                            # distancia maxima guardada a una grieta
GAP = 8.0                               # y a la junta de una losa
LEVELS = 4.0
HALF = (0, 300, 570, 600)
BURST = (-150, -150, 150, 150)
# Arranque de cada grieta: x, y, angulo, nivel en el que empieza, y lo que mide en cada nivel siguiente.
STARTS = [(26, 546, -.75, 0), (563, 520, -2.75, 0), (26, 405, .25, 0), (563, 318, 2.5, 0), (215, 549, -1.3, 1),
          (420, 549, -1.75, 1), (26, 322, .6, 1), (563, 430, 3.3, 1), (310, 549, -1.9, 2), (120, 549, -1.0, 2)]
LENGTHS = {0: (130, 230, 290, 340), 1: (140, 190, 250), 2: (110, 170)}
# Losas partidas: x, y, radio en el nivel 3 y en el 4 (0 = aun no existe).
SLABS = [(340, 475, 66, 95), (80, 465, 46, 66), (490, 350, 0, 56)]


def smooth(low, high, value):
    t = np.clip((value - low) / (high - low), 0, 1)
    return t * t * (3 - 2 * t)


def grid(area):
    y, x = np.mgrid[0:(area[3] - area[1]) * K, 0:(area[2] - area[0]) * K].astype(np.float32)
    return (x + .5) / K + area[0], (y + .5) / K + area[1]


def tile(seed, size, cells, octaves):
    """Ruido que se repite sin costuras."""
    total = np.zeros((size, size), np.float32)
    for o in range(octaves):
        n = cells * 2 ** o
        points = np.random.default_rng(seed + o).random((n, n)).astype(np.float32)
        image = Image.fromarray(np.tile(points, (3, 3))).resize((size * 3, size * 3), Image.BICUBIC)
        total += np.asarray(image)[size:2 * size, size:2 * size] / 2 ** o
    low, high = np.percentile(total, (1, 99))
    return np.clip((total - low) / (high - low), 0, 1)


def wobble(seed, shape):
    small = np.random.default_rng(seed).random((shape[0] // 40 + 3, shape[1] // 40 + 3)).astype(np.float32)
    return (np.asarray(Image.fromarray(small).resize((shape[1], shape[0]), Image.BICUBIC)) - .5) * 10


# --- grietas -----------------------------------------------------------------------------------

def walk(rng, x, y, angle, length, birth, factor, inside, out, depth=0):
    """Camina desde (x, y) y apunta tramos (x, y, nivel en que nace, grosor relativo), con sus ramas."""
    points = [(x, y, birth(0), factor)]
    heading, walked, branch = angle, 0.0, rng.uniform(22, 50)
    while walked < length:
        step = rng.uniform(5, 17)
        heading += (angle - heading) * .35 + rng.uniform(-.75, .75)
        x += step * math.cos(heading)
        y += step * math.sin(heading)
        walked += step
        if not inside(x, y): break
        points.append((x, y, birth(walked), factor))
        if walked > branch and depth < 2:
            branch = walked + rng.uniform(34, 70)
            start = birth(walked)
            size = (length - walked) * rng.uniform(.3, .65)
            # Una rama acaba de crecer a la vez que la grieta de la que sale.
            span = max(birth(length) - start, .05)
            walk(rng, x, y, heading + rng.choice((-1, 1)) * rng.uniform(.5, 1.15), size,
                 lambda s, start=start, span=span, size=size: start + span * min(s / size, 1), factor * .65, inside, out, depth + 1)
    out.append(points)


def half_cracks(seed):
    out = []
    for i, (x, y, angle, first) in enumerate(STARTS):
        lengths = (0,) + LENGTHS[first]
        levels = [first + n for n in range(len(lengths))]
        walk(random.Random(seed * 100 + i), x, y, angle, lengths[-1], lambda s, a=lengths, b=levels: float(np.interp(s, a, b)),
             1.0 if first == 0 else .8, lambda x, y: 24 < x < 564 and 303 < y < 549, out)
    return out


def width(level, birth, factor):
    """Grosor de una grieta; el shader usa la misma cuenta."""
    return 2.4 * np.maximum(level - birth, 0) ** .8 * factor


def distances(paths, area):
    """Distancia a la grieta que manda en cada punto, su nacimiento y su grosor."""
    xs, ys = grid(area)
    best = np.full(xs.shape, 1e9, np.float32)
    dist, birth, factor = np.full(xs.shape, REACH, np.float32), np.full(xs.shape, LEVELS, np.float32), np.ones(xs.shape, np.float32)
    for points in paths:
        for (x0, y0, b0, f0), (x1, y1, b1, _) in zip(points, points[1:]):
            left, right = (int((v - area[0]) * K) for v in (min(x0, x1) - REACH, max(x0, x1) + REACH))
            top, bottom = (int((v - area[1]) * K) for v in (min(y0, y1) - REACH, max(y0, y1) + REACH))
            cut = np.s_[max(top, 0):max(bottom + 1, 0), max(left, 0):max(right + 1, 0)]
            px, py = xs[cut] - x0, ys[cut] - y0
            dx, dy = x1 - x0, y1 - y0
            t = np.clip((px * dx + py * dy) / (dx * dx + dy * dy), 0, 1)
            d = np.hypot(px - t * dx, py - t * dy)
            b = b0 + (b1 - b0) * t
            # Gana la grieta cuyo borde queda mas cerca cuando todas estan abiertas.
            rank = d - width(LEVELS, b, f0) / 2
            near = (rank < best[cut]) & (d < REACH)
            for target, value in ((best, rank), (dist, d), (birth, b), (factor, np.full_like(d, f0))):
                target[cut] = np.where(near, value, target[cut])
    return dist, birth, factor


# --- losas -------------------------------------------------------------------------------------

def slabs(spots, seed, area, birth_at):
    """Losas partidas: distancia a la junta, luz de cada cara y nivel en que se hunden."""
    xs, ys = grid(area)
    rng = np.random.default_rng(seed)
    points = []
    for x, y, radius in spots:
        for _ in range(26):
            angle, away = rng.random() * math.tau, radius * rng.random() ** .6 * 1.5
            points.append((x + away * math.cos(angle), y + away * math.sin(angle) * .85))
    points = np.array(points, np.float32)
    wob = wobble(seed, xs.shape)
    first, second, index = np.full(xs.shape, 1e9, np.float32), np.full(xs.shape, 1e9, np.float32), np.zeros(xs.shape, int)
    for i, (px, py) in enumerate(points):
        d = np.hypot(xs - px + wob, ys - py + wob)
        near = d < first
        second = np.where(near, first, np.minimum(second, d))
        index = np.where(near, i, index)
        first = np.where(near, d, first)
    tone, tilt = rng.uniform(-1, 1, len(points))[index], rng.uniform(-1, 1, (len(points), 2))[index]
    middle = points[index]
    face = tone * .55 + ((xs - middle[..., 0]) * tilt[..., 0] + (ys - middle[..., 1]) * tilt[..., 1]) / 26
    # Cada losa cede entera: nace cuando el golpe llega a su centro, un poco antes o despues.
    edge = birth_at(xs + wob * .6, ys + wob * .6)
    return second - first, np.clip(face, -1, 1), np.where(edge > LEVELS - .05, LEVELS, np.clip(edge + tone * .12, 0, LEVELS))


def half_birth(x, y):
    result = np.full(x.shape, LEVELS, np.float32)
    for sx, sy, third, fourth in SLABS:
        d = np.hypot(x - sx, (y - sy) / .85)
        known = [(0, 2.15), (third, 2.8), (fourth, 3.8)] if third else [(0, 3.1), (fourth, 3.8)]
        result = np.minimum(result, np.interp(d, [k[0] for k in known] + [fourth + 8], [k[1] for k in known] + [LEVELS]))
    return result


# --- golpe -------------------------------------------------------------------------------------

def burst_cracks():
    out = []
    for i in range(8):
        length = 125 * random.Random(6 + i).uniform(.65, 1.05)
        walk(random.Random(6 * 50 + i), 0, 0, i * math.tau / 8 + .3, length, lambda s, size=length: 2.2 * min(s / size, 1), 1.1,
             lambda x, y: abs(x) < 135 and abs(y) < 135, out)
    return out


def burst_birth(x, y):
    return np.interp(np.hypot(x, y / .85), (0, 60, 68), (.15, 1.5, LEVELS))


# --- salida ------------------------------------------------------------------------------------

def soft(mask, radius):
    """Desenfoque a un cuarto de resolucion (radio en puntos de la mesa)."""
    image = Image.fromarray(np.clip(mask * 255, 0, 255).astype(np.uint8))
    image = image.filter(ImageFilter.GaussianBlur(radius * K))
    return np.asarray(image.resize((image.width // 4, image.height // 4), Image.BOX)) / 255.0


def core(level, crack, slab):
    dist, birth, factor = crack
    gap, _, born = slab
    w = width(level, birth, factor)
    open_crack = np.clip((w / 2 - dist) * K + .5, 0, 1) * (w > .05)
    return np.maximum(open_crack, (1 - smooth(1.2, 3.6, gap)) * smooth(0, .35, level - born))


def save(name, *channels):
    data = (np.clip(np.dstack(channels) if len(channels) > 1 else channels[0], 0, 1) * 255 + .5).astype(np.uint8)
    path = OUT / f"{name}.webp"
    Image.fromarray(data).convert("RGB").save(path, lossless=True, quality=100, method=6)
    # Godot lo exporta tal cual; duel_field_damage.gd lo abre sin pasar por el importador.
    path.with_name(path.name + ".import").write_text('[remap]\n\nimporter="keep"\n', encoding="utf-8", newline="\n")
    print(path.name, path.stat().st_size // 1024, "KB")


def save_maps(tag, crack, slab, levels):
    dist, birth, factor = crack
    gap, face, born = slab
    save("cracks_" + tag, dist / REACH, birth / LEVELS, factor / 1.25)
    save("slabs_" + tag, gap / GAP, face * .5 + .5, born / LEVELS)
    cores = [core(level, crack, slab) for level in levels]
    save("glow_" + tag, *[soft(c, 11) for c in cores])
    save("haze_" + tag, *[soft(c, 24) * 3 for c in cores])


def marks(side):
    """Friso de jeroglificos de la mesa egipcia que se enciende: trazo y resplandor."""
    top = side == 1
    letters = drawn(lambda draw, k: [GLYPHS[(i + 3 * (not top)) % 6](draw, k, x, 68.5 if top else 532.5, 11, 1.1)
                                     for i, x in enumerate(np.linspace(112, 478, 20))])
    layers = []
    for mask in (letters, blur(letters, 4) * 1.6):
        image = Image.fromarray(np.clip(mask * 255, 0, 255).astype(np.uint8))
        if top:
            turned = Image.new("L", (W, H))
            turned.paste(image.rotate(180), (round((CENTER[0] * 2 - 570) * SCALE), round((CENTER[1] * 2 - HEIGHT) * SCALE)))
            image = turned
        image = image.crop([v * SCALE for v in HALF]).resize((570 * K, 300 * K), Image.LANCZOS)
        layers.append(np.asarray(image) / 255.0)
    save("marks_%d" % side, layers[0], layers[1], np.zeros_like(layers[0]))


def main():
    OUT.mkdir(parents=True, exist_ok=True)
    for side, seed in enumerate((3, 8)):
        save_maps(str(side), distances(half_cracks(seed), HALF), slabs([(x, y, r) for x, y, _, r in SLABS], seed + 20, HALF, half_birth), (2, 3, 4))
        marks(side)
    save_maps("hit", distances(burst_cracks(), BURST), slabs([(0, 0, 60)], 31, BURST, burst_birth), (2.2, 2.2, 2.2))
    save("smoke", tile(70, 256, 3, 5))


if __name__ == "__main__":
    main()
