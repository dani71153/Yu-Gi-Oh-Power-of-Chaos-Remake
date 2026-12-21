"""Dibuja los campos modernos del duelo de Yugi (Configuracion > Duelo > Campo).

Todo sale de formulas: ni una imagen del juego original. Cada estilo tiene la mesa normal y una por
magia de campo, con las casillas en las mismas coordenadas que las imagenes fie_* (570x600).

    python tools/modern_fields.py [estilo_terreno ...]     p. ej. egyptian_mori clean_normal

Sin argumentos genera las 14 en game/assets/fields. Necesita NumPy y Pillow.
Junto a cada mesa va un parche (bare_*) del centro sin el ojo tallado, para duel_millennium_eye.gd.
"""
import sys
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageFilter

OUT = Path(__file__).resolve().parents[1] / "game/assets/fields"
SCALE = 3
WIDTH, HEIGHT = 570, 600
W, H = WIDTH * SCALE, HEIGHT * SCALE
QUALITY = 90
# Los nombres de duel_field_visual.gd, con el color de los detalles de cada ambiente.
TERRAINS = {"normal": "ffd97a", "mori": "a8e070", "kouya": "ffc877", "yama": "d6e6f5", "sougen": "e0ec8a", "umi": "8fe6ff", "yami": "c58bff"}

TABLE = (21, 52, 567, 551)
INNER = (95, 85, 495, 515)
COLUMNS = (139, 217, 295, 373, 451)
ROWS = ((92, 188), (192, 288), (312, 408), (412, 508))
CELLS = [(x - 37, top, x + 37, bottom) for top, bottom in ROWS for x in COLUMNS]
PILES = [("deck", 530, 460), ("deck", 60, 140), ("grave", 530, 360), ("grave", 60, 240),
         ("field", 60, 360), ("field", 530, 240), ("fusion", 60, 460), ("fusion", 530, 140)]
Y, X = np.mgrid[0:H, 0:W].astype(np.float32) / SCALE


# --- ruido, mascaras y color -------------------------------------------------------------------

def rgb(value):
    return np.array([int(value[i:i + 2], 16) for i in (0, 2, 4)]) / 255.0


def smooth(low, high, value):
    t = np.clip((value - low) / (high - low), 0, 1)
    return t * t * (3 - 2 * t)


def noise(seed, cell, stretch_x=1.0, stretch_y=1.0):
    grid = np.random.default_rng(seed).random((int(HEIGHT / (cell * stretch_y)) + 3, int(WIDTH / (cell * stretch_x)) + 3))
    return np.asarray(Image.fromarray(grid.astype(np.float32)).resize((W, H), Image.BICUBIC))


def fractal(seed, cell, octaves=5, stretch_x=1.0, stretch_y=1.0):
    total = sum(noise(seed + o, cell / 2 ** o, stretch_x, stretch_y) / 2 ** o for o in range(octaves))
    return total / sum(1 / 2 ** o for o in range(octaves))


def blur(mask, radius):
    image = Image.fromarray(np.clip(mask * 255, 0, 255).astype(np.uint8))
    return np.asarray(image.filter(ImageFilter.GaussianBlur(radius * SCALE))) / 255.0


def drawn(paint):
    """Mascara de lo que dibuje paint(draw, escala), con los bordes suavizados."""
    image = Image.new("L", (W * 2, H * 2), 0)
    paint(ImageDraw.Draw(image), SCALE * 2)
    return np.asarray(image.resize((W, H), Image.LANCZOS)) / 255.0


def ramp(dark, light, amount):
    return rgb(dark) + (rgb(light) - rgb(dark)) * amount[..., None]


def mix(base, color, mask):
    return base + (np.asarray(color, dtype=np.float32) - base) * mask[..., None]


def light(base, color, mask):
    return base + mask[..., None] * rgb(color)


def box(x0, y0, x1, y1, radius):
    """Distancia al borde de un rectangulo redondeado; negativa dentro."""
    qx = abs(X - (x0 + x1) / 2) - (x1 - x0) / 2 + radius
    qy = abs(Y - (y0 + y1) / 2) - (y1 - y0) / 2 + radius
    return np.hypot(np.maximum(qx, 0), np.maximum(qy, 0)) + np.minimum(np.maximum(qx, qy), 0) - radius


def inside(distance):
    return np.clip(0.5 - distance * SCALE, 0, 1)


def line(distance, width):
    return np.clip((width / 2 - abs(distance)) * SCALE + 0.5, 0, 1)


# --- simbolos ----------------------------------------------------------------------------------

def stroke(draw, k, points, width):
    draw.line([(x * k, y * k) for x, y in points], fill=255, width=max(1, int(width * k)), joint="curve")


def arc(x, y, rx, ry, start, end):
    return [(x + rx * np.cos(t), y + ry * np.sin(t)) for t in np.linspace(np.radians(start), np.radians(end), 120)]


def disc(draw, k, x, y, radius, width=0):
    bounds = [(x - radius) * k, (y - radius) * k, (x + radius) * k, (y + radius) * k]
    if width: draw.ellipse(bounds, outline=255, width=int(width * k))
    else: draw.ellipse(bounds, fill=255)


def eye(draw, k, x, y, size, width):
    across = np.linspace(-1, 1, 120)
    stroke(draw, k, [(x + size * u, y - size * 0.42 * (1 - u * u) ** 1.25) for u in across], width)
    stroke(draw, k, [(x + size * u, y + size * 0.34 * (1 - u * u) ** 1.25) for u in across], width)
    stroke(draw, k, [(x + size * 1.04 * u, y - size * 0.2 - size * 0.42 * (1 - u * u) ** 1.1) for u in across], width * 1.5)
    disc(draw, k, x, y, size * 0.25, width)
    disc(draw, k, x, y, size * 0.11)


def ankh(draw, k, x, y, s, width):
    stroke(draw, k, arc(x, y - s * 0.38, s * 0.25, s * 0.34, 0, 360), width)
    stroke(draw, k, [(x, y - s * 0.05), (x, y + s * 0.75)], width * 1.2)
    stroke(draw, k, [(x - s * 0.38, y + s * 0.08), (x + s * 0.38, y + s * 0.08)], width * 1.2)


def scarab(draw, k, x, y, s, width):
    stroke(draw, k, arc(x, y + s * 0.12, s * 0.32, s * 0.42, 0, 360), width)
    stroke(draw, k, arc(x, y - s * 0.34, s * 0.22, s * 0.16, 180, 360), width)
    stroke(draw, k, [(x, y - s * 0.28), (x, y + s * 0.54)], width)
    for side in (-1, 1):
        for near, far in ((-0.1, -0.32), (0.12, 0.12), (0.34, 0.5)):
            stroke(draw, k, [(x + side * s * 0.3, y + s * near), (x + side * s * 0.52, y + s * (near - 0.06)), (x + side * s * 0.62, y + s * far)], width)


def water(draw, k, x, y, s, width):
    for row in (-0.28, 0, 0.28):
        stroke(draw, k, [(x + s * u, y + s * row + s * (0.1 if i % 2 else -0.1)) for i, u in enumerate(np.linspace(-0.6, 0.6, 9))], width)


def pyramid(draw, k, x, y, s, width):
    stroke(draw, k, [(x - s * 0.6, y + s * 0.5), (x, y - s * 0.5), (x + s * 0.6, y + s * 0.5), (x - s * 0.6, y + s * 0.5)], width)
    stroke(draw, k, [(x, y - s * 0.5), (x + s * 0.18, y + s * 0.5)], width)


def sun(draw, k, x, y, s, width):
    stroke(draw, k, arc(x, y, s * 0.3, s * 0.3, 0, 360), width)
    for angle in np.radians(range(0, 360, 45)):
        stroke(draw, k, [(x + s * r * np.cos(angle), y + s * r * np.sin(angle)) for r in (0.42, 0.62)], width)


def small_eye(draw, k, x, y, s, width):
    eye(draw, k, x, y + s * 0.1, s * 0.62, width)


GLYPHS = [ankh, small_eye, scarab, water, pyramid, sun]


def pile_mark(draw, k, kind, x, y, width):
    if kind == "deck":
        for size in (1.0, 0.6):
            stroke(draw, k, [(x, y - 22 * size), (x + 15 * size, y), (x, y + 22 * size), (x - 15 * size, y), (x, y - 22 * size)], width)
    elif kind == "grave":
        ankh(draw, k, x, y - 3, 24, width)
    elif kind == "field":
        sun(draw, k, x, y, 30, width)
    else:
        for turn in range(3):
            stroke(draw, k, [(x + (4 + 14 * t) * np.cos(t * 5 + turn * 2.094), y + (4 + 14 * t) * np.sin(t * 5 + turn * 2.094)) for t in np.linspace(0, 1, 60)], width)


# --- materiales --------------------------------------------------------------------------------

def gold():
    shine = (0.5 + 0.5 * np.sin((X * 0.9 + Y * 0.6) / 27 + 3 * fractal(5, 120, 2))) ** 1.6
    return ramp("8a5f22", "ffe39a", shine)


def stone(seed, dark, bright, vein, vein_alpha):
    base = ramp(dark, bright, smooth(0.25, 0.75, fractal(seed, 150, 7))) * (0.93 + 0.14 * fractal(seed + 20, 9, 3))[..., None]
    crack = fractal(seed + 40, 130, 6, 1, 1.5) - 0.5
    slope = np.hypot(np.gradient(crack, axis=0), np.gradient(crack, axis=1)) * SCALE
    thin = 1 - smooth(0.15, 0.8, abs(crack) / np.maximum(slope, 0.0025))   # veta del mismo grosor en toda su longitud
    return mix(base, rgb(vein), thin * smooth(0.42, 0.62, fractal(seed + 60, 110, 3)) * vein_alpha)


def bevel(base, distance, bright, dark, width):
    toward = -(np.gradient(distance, axis=1) * 0.6 + np.gradient(distance, axis=0) * 0.8) * SCALE
    edge = line(distance, width * 2)
    return np.clip(base + (edge * (np.clip(toward, 0, 1) * bright - np.clip(-toward, 0, 1) * dark))[..., None], 0, 1)


def engrave(base, mask, color):
    shadow = np.roll(mask, (int(0.7 * SCALE), int(0.5 * SCALE)), (0, 1))
    base = base * (1 - 0.55 * shadow * (1 - mask))[..., None]
    return base * (1 - mask[..., None]) + color * mask[..., None]


def ambient(kind, bounds):
    """Suelo de cada magia de campo. `bounds`: zona cuyos bordes se adornan."""
    rng = np.random.default_rng(7)
    left, top, right, bottom = bounds
    ground = fractal(101, 120, 6)

    def motes(base, count, color, low, high, alpha):
        spots = list(zip(rng.uniform(left, right, count), rng.uniform(top, bottom, count), rng.uniform(low, high, count), rng.uniform(0.4, 1, count)))
        mask = drawn(lambda draw, k: [draw.ellipse([(x - r) * k, (y - r) * k, (x + r) * k, (y + r) * k], fill=int(255 * a)) for x, y, r, a in spots])
        return light(base, color, (mask + blur(mask, 4) * 1.4) * alpha)

    if kind == "mori":
        base = ramp("0b2416", "2f6a34", smooth(0.3, 0.75, ground))
        for depth, color in enumerate(("143d22", "1d4f29", "2b6630", "3f8238", "5fa044")):
            def leaves(draw, k):
                for _ in range(330):
                    side, t, deep = rng.integers(4), rng.random(), abs(rng.normal(0, 16 + depth * 5))
                    x, y = [(left + t * (right - left), top + deep), (left + t * (right - left), bottom - deep),
                            (left + deep, top + t * (bottom - top)), (right - deep, top + t * (bottom - top))][side]
                    angle, length = rng.uniform(0, 6.28), rng.uniform(5, 10)
                    u = np.linspace(0, 1, 9)
                    half = length * 0.3 * np.sin(np.pi * u)
                    px, py = x + np.cos(angle) * length * u, y + np.sin(angle) * length * u
                    edge = [(px - np.sin(angle) * half, py + np.cos(angle) * half), ((px + np.sin(angle) * half)[::-1], (py - np.cos(angle) * half)[::-1])]
                    draw.polygon([(a * k, b * k) for ex, ey in edge for a, b in zip(ex, ey)], fill=int(rng.uniform(150, 255)))
            mask = drawn(leaves)
            base = base * (1 - 0.5 * np.roll(blur(mask, 1.2), (3 * SCALE // 2, SCALE), (0, 1)))[..., None]
            base = mix(base, rgb(color), mask)
        rays = np.convolve(np.random.default_rng(4).random(26), [0.25, 0.5, 0.25], "valid")
        across = np.clip((X + Y * 0.45 - 100) / 570, 0, 0.999)
        rays = np.interp(across.ravel(), np.linspace(0, 1, 24), rays).reshape(across.shape)
        base = light(base, "d8f08a", smooth(0.5, 0.85, rays) * (1 - Y / 560) * 0.34)
        base = motes(base, 46, "f2ffa0", 0.5, 1.3, 0.8)
    elif kind == "umi":
        gap = abs(fractal(120, 60, 4, 2.2, 0.7) - fractal(150, 46, 4, 2, 0.8))
        base = ramp("06304f", "1583ad", smooth(0.3, 0.7, ground))
        base = light(base, "9cf0ff", (1 - smooth(0, 0.07, gap)) * 0.24 + (1 - smooth(0, 0.22, gap)) * 0.2)
        base = motes(base, 40, "d8ffff", 0.5, 1.6, 0.5)
    elif kind == "yami":
        edge = np.maximum(abs(X - 295) / 195, abs(Y - 300) / 210)
        base = ramp("07030f", "3d1263", smooth(0.42, 0.78, fractal(160, 110, 6, 1.4, 0.8)))
        base = light(base, "8f2a86", smooth(0.5, 0.8, fractal(180, 80, 5)) * smooth(0.5, 1.1, edge) * 0.8)
        base = motes(motes(base, 90, "d9b8ff", 0.25, 0.8, 0.9), 10, "b060ff", 1, 1.8, 0.6)
    elif kind == "yama":
        height = fractal(200, 170, 8)
        coarse = height[::3, ::3]
        relief = np.gradient(coarse, axis=1) * 0.7 + np.gradient(coarse, axis=0)
        lit = np.clip(0.5 - np.asarray(Image.fromarray(relief.astype(np.float32)).resize((W, H), Image.BICUBIC)) * 60 * SCALE, 0, 1)
        snow = smooth(0.36, 0.74, height + 0.1 * fractal(222, 14, 4) - 0.05) * smooth(0.25, 0.85, lit)
        base = mix(ramp("1d2430", "8793a3", lit), rgb("c9d8e8"), snow * 0.6)
        base = mix(base, rgb("b9cfe4"), smooth(0.5, 0.8, fractal(230, 120, 4, 2.5, 1)) * 0.35)
    elif kind == "sougen":
        blades = noise(240, 1.2, 1, 9) * 0.6 + noise(241, 2.2, 1, 7) * 0.4
        base = ramp("24471b", "9cb843", smooth(0.2, 0.85, blades) * 0.6 + 0.4 * smooth(0.3, 0.7, ground))
        base = light(base, "ffe98a", smooth(0.55, 0.75, fractal(260, 130, 3, 3, 0.8)) * 0.2)
        base = motes(base, 60, "fff4b0", 0.5, 1.1, 0.7)
    else:
        dunes = 0.5 + 0.5 * np.sin(Y / 5.2 + fractal(280, 90, 4) * 22 + X / 90)
        base = ramp("5a3416", "d09a55", dunes * 0.55 + 0.45 * smooth(0.3, 0.7, ground)) * (0.9 + 0.2 * noise(285, 1.2))[..., None]
        base = light(base, "ffdba0", smooth(0.55, 0.8, fractal(290, 120, 4, 4, 0.6)) * 0.22)
    return np.clip(base, 0, 1)


# --- estilos -----------------------------------------------------------------------------------

def shadow_under(base, radius, strength):
    x0, y0, x1, y1 = TABLE
    return base * (1 - strength * blur(inside(box(x0 + 2, y0 + 6, x1 + 2, y1 + 8, radius)), 6))[..., None]


def egyptian(kind, carved=True):
    plain = kind == "normal"
    accent = rgb(TERRAINS[kind])
    metal = gold()
    table = box(*TABLE, 9)
    base = shadow_under(stone(1, "0e0b14", "2a2433", "6b5a86", 0.25) * 0.75, 9, 0.75)
    base = base + (stone(300, "191424", "3a3149", "c9a24a", 0.5) - base) * inside(table)[..., None]
    base = bevel(base, table, 0.35, 0.6, 1.6)
    base = engrave(base, np.maximum(line(table + 4, 2.0), line(table + 7.5, 0.6)), metal)

    inner = box(*INNER, 5)
    glow = np.exp(-(((X - 295) / 210) ** 2 + ((Y - 300) / 170) ** 2) * 1.3)
    if plain: floor = light(stone(500, "100c19", "2b2340", "d4ab4f", 0.6) * (0.72 + 0.45 * glow)[..., None], "8a5cff", glow * 0.1)
    else: floor = ambient(kind, (98, 88, 492, 512)) * (0.8 + 0.25 * glow)[..., None]
    area = inside(inner)
    base = (base + (floor - base) * area[..., None]) * (1 - 0.6 * area * blur(1 - area, 5))[..., None]

    trim = metal if plain else metal * 0.45 + accent * 0.55
    for index, cell in enumerate(CELLS):
        edge = box(*cell, 3)
        fill = inside(edge)[..., None]
        if plain: base = base * (1 - 0.25 * fill) + fill * rgb("3a2a12" if 5 <= index < 15 else "171a3a") * 0.35
        else: base = base * (1 - 0.3 * fill) + fill * accent * 0.12
        base = engrave(bevel(base, edge, 0.1, 0.4, 1.0), line(edge, 1.1), trim)
        corners = drawn(lambda draw, k: [stroke(draw, k, [(x, y + 8 * down), (x, y), (x + 8 * right, y)], 1.5)
                                         for x, right in ((cell[0] + 4, 1), (cell[2] - 4, -1)) for y, down in ((cell[1] + 4, 1), (cell[3] - 4, -1))])
        base = mix(base, accent, corners * 0.75)

    center = drawn(lambda draw, k: eye(draw, k, 295, 300, 66, 2.2) if carved else None)
    base = base + (blur(center, 7) * 0.33)[..., None] * accent
    base = engrave(base, center * 0.92, metal if plain else metal * 0.4 + accent * 0.6)
    base = engrave(base, line(inner, 2.2), metal)
    base = engrave(base, drawn(lambda draw, k: [stroke(draw, k, [(x0, y), (x1, y)], 1) for y in (291, 309) for x0, x1 in ((98, 224), (366, 492))]), metal)

    def friezes(draw, k):
        for i, x in enumerate(np.linspace(112, 478, 20)):
            GLYPHS[i % 6](draw, k, x, 68.5, 11, 0.9)
            GLYPHS[(i + 3) % 6](draw, k, x, 532.5, 11, 0.9)
        for i, x in enumerate((112, 134, 156, 178, 200)):
            GLYPHS[i](draw, k, x, 300, 11, 0.8)
            GLYPHS[(i + 2) % 6](draw, k, 590 - x, 300, 11, 0.8)
    base = engrave(base, drawn(friezes) * 0.75, metal * 0.85)
    for mark, x, y in PILES:
        edge = box(x - 29, y - 40, x + 29, y + 40, 3)
        base = bevel(base * (1 - 0.45 * inside(edge))[..., None], edge, 0.1, 0.45, 1)
        base = engrave(base, np.maximum(line(edge, 1.3), line(edge + 4, 0.5)), metal)
        base = engrave(base, drawn(lambda draw, k: pile_mark(draw, k, mark, x, y, 1.3)) * 0.8, metal * 0.8)
    return engrave(base, drawn(lambda draw, k: [scarab(draw, k, x, 300, 17, 1.1) for x in (60, 530)]), metal)


def clean(kind, carved=True):
    table = box(*TABLE, 14)
    base = shadow_under(stone(700, "0a0e16", "141b28", "2a3850", 0.2), 14, 0.6)
    down = smooth(52, 551, Y)[..., None]
    sides = rgb("2b1826") * (1 - down) + rgb("12263f") * down
    if kind == "normal":
        top = sides * (0.94 + 0.12 * fractal(710, 14, 3))[..., None]
        top = light(top, "7fa8d8", np.exp(-(((X - 295) / 260) ** 2 + ((Y - 300) / 120) ** 2)) * 0.16)
        top = top + (smooth(0.86, 0.97, 0.5 + 0.5 * np.cos(X / 6.5) * np.cos(Y / 6.5)) * 0.018)[..., None]
    else:
        # El ambiente cubre toda la mesa, apagado y con un resto del color de cada lado.
        top = ambient(kind, TABLE) * 0.62 + sides * 0.28
    area = inside(table)
    base = base + (top - base) * area[..., None]
    if kind != "normal": base = base * (1 - 0.5 * area * blur(1 - area, 8))[..., None]
    base = mix(bevel(base, table, 0.3, 0.4, 1.2), rgb("9fb6d0"), line(table + 0.8, 1.0) * 0.8)

    def zone(base, cell, strength):
        tint = rgb("ff8f9c" if cell[1] < 300 else "7fc8ff")
        edge = box(*cell, 6)
        fill = inside(edge)[..., None]
        base = base * (1 - (0.32 if kind == "normal" else 0.4) * fill) + fill * 0.05 * tint
        base = base + (blur(line(edge, 1.2), 2.4) * 0.5 * strength)[..., None] * tint
        return mix(base, tint * 0.5 + 0.5, line(edge, 0.9) * 0.75 * strength)
    for index, cell in enumerate(CELLS): base = zone(base, cell, 1.0 if 5 <= index < 15 else 0.7)
    for mark, x, y in PILES:
        base = zone(base, (x - 29, y - 40, x + 29, y + 40), 0.7)
        base = mix(base, rgb("ffc7cd" if y < 300 else "bfe3ff"), drawn(lambda draw, k: pile_mark(draw, k, mark, x, y, 1.0)) * 0.4)
    middle = drawn(lambda draw, k: [stroke(draw, k, [(98, 300), (250, 300)], 1), stroke(draw, k, [(340, 300), (492, 300)], 1)] + ([eye(draw, k, 295, 300, 34, 1.4)] if carved else []))
    return mix(light(base, "b9d8ff", blur(middle, 4) * 0.9), rgb("eef6ff"), middle * 0.9)


# Parte de la mesa que ocupa el ojo con su resplandor (duel_modern_field.gd, BARE).
BARE = (200, 234, 390, 350)


def save(path, pixels, quality):
    Image.fromarray(pixels).save(path, quality=quality, method=6)
    # Godot lo exporta tal cual; duel_modern_field.gd lo abre sin pasar por el importador.
    Path(f"{path}.import").write_text('[remap]\n\nimporter="keep"\n', encoding="utf-8", newline="\n")


def paint(style, terrain, carved=True):
    return (np.clip(STYLES[style](terrain, carved), 0, 1) * 255 + 0.5).astype(np.uint8)


STYLES = {"egyptian": egyptian, "clean": clean}


def main(names):
    OUT.mkdir(parents=True, exist_ok=True)
    for name in names or [f"{style}_{terrain}" for style in STYLES for terrain in TERRAINS]:
        style, terrain = name.split("_")
        save(OUT / f"{name}.webp", paint(style, terrain), QUALITY)
        x0, y0, x1, y1 = (v * SCALE for v in BARE)
        save(OUT / f"bare_{name}.webp", paint(style, terrain, False)[y0:y1, x0:x1], 94)
        print(name, (OUT / f"{name}.webp").stat().st_size // 1024, "KB")


if __name__ == "__main__":
    main(sys.argv[1:])
