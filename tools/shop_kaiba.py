"""Dibuja la tienda de cartas de Kaiba (game/scenes/shop) y empaqueta sus animaciones.

Mismo relieve que las mesas (modern_fields_kaiba.Surface), sin una sola imagen del juego original. En
game/assets/shop, a 3 pixeles por unidad de la pantalla de 800x600:

    list.webp, deck.webp     las dos paginas enteras, sin letras ni cartas
    parts.webp               piezas sueltas: ver PARTS
    panel_*.webp             ventanas que salen encima, con PAD unidades de margen: ver PANELS
    chips.webp               la ficha de los creditos girando: 24 pasos en 8 columnas
    print_head.webp, print_rail.webp   cabezal y railes de la impresora
    vault.webp, case.webp    camara acorazada y maletin: WebP animados que lee shop_reel.gd

    python tools/shop_kaiba.py list deck parts panels       dibuja el metal
    python tools/shop_kaiba.py frames CARPETA               empaqueta los fotogramas de Blender de CARPETA
"""
import io
import struct
import sys
import types
from pathlib import Path

import numpy as np
from PIL import Image

HERE = Path(__file__).resolve().parent
# Las mesas miden 570x600; estas paginas, toda la pantalla.
fields = types.ModuleType("modern_fields"); fields.__file__ = str(HERE / "modern_fields.py"); sys.modules["modern_fields"] = fields
exec(compile((HERE / "modern_fields.py").read_text(encoding="utf8").replace("WIDTH, HEIGHT = 570, 600", "WIDTH, HEIGHT = 800, 600"), fields.__file__, "exec"), fields.__dict__)
from modern_fields import H, SCALE, W, X, Y, fractal, inside, line, mix, ramp, rgb, save, smooth
from modern_fields_kaiba import F, Surface, chamfer, cut, hexes, pixels, soft
from duel_menu_kaiba import PAD, heading, titanium, tray

OUT = HERE.parent / "game/assets/shop"
CELL = (57, 82.6)                       # carta de la lista
STEEL, BLUE = "22436e", "1787ff"
## Piezas de parts.webp: x, y, ancho y alto en unidades. Las dos primeras van sin margen y con el borde fundido.
PARTS = {"cell_on": (4, 4, 71, 120), "tab_on": (90, 4, 84.4, 22),
         "buy_red": (200, 24, 228, 38), "buy_off": (470, 24, 228, 38), "mini": (740, 24, 24, 24),
         "steel": (200, 92, 168, 28), "blue": (400, 92, 168, 28), "entry": (600, 92, 170, 38),
         "slot": (20, 160, 106, 146), "slot_gold": (154, 160, 106, 146), "row": (290, 160, 488, 40),
         "tray": (290, 232, 314, 20), "wallet": (290, 282, 226, 92)}
## Ventanas: ancho, alto y centro de la cabecera.
PANELS = {"reward": (620, 418), "loss": (620, 246), "decks": (540, 452), "ask": (400, 172)}


def cell(i): return 279 + i % 7 * 72.6, 77 + i // 7 * 117.4


def glass(s, q, deep=-5, tone="2f9dff", power=.7, size=12, rim=1.6):
    s.plate(cut(q - rim, q), 2, 1.2, color=rgb("f4f9ff"), metal=.65, gloss=.95)
    n = s.plate(q, deep, 1.2, color=mix(np.broadcast_to(rgb("061429"), (H, W, 3)).astype(F), rgb("0d2f5c"), smooth(.35, .9, fractal(91, 90, 5)) * .7), metal=.05, gloss=.9)
    d, number = hexes(size); chance = (np.sin(number * 45.1) * 43758.5) % 1
    s.lamp(line(d, .35) * n, "2a86d8", .13); s.lamp((chance > .93) * inside(1.4 - d) * n, "2a9dff", .10); s.lamp(line(q + 1.5, .8), tone, power); return n


def button(s, x0, y0, x1, y1, tone=BLUE, edge="9fe4ff"):
    b = chamfer(x0, y0, x1, y1, 6); s.plate(b - 2.2, 3, 1.6, color=rgb("e4edf7"), metal=.6, gloss=.95); s.plate(b, 1.6, 2, color=rgb(tone), metal=.15, gloss=1)
    s.lamp(line(b + .8, .6), edge, .5)


def tag(s, x, y, w, on, h=15.5):
    """Placa de metal con su pantalla para el precio."""
    q = chamfer(x, y, x + w, y + h, 3.5); s.plate(q, 7, 1.5, color=rgb("dfe8f2" if on else "9fb2c8"), metal=.6, gloss=.95)
    r = chamfer(x + 3, y + 2.6, x + w - 3, y + h - 2.6, 2.4); s.plate(r, -2.4, .8, color=rgb("0a3f86" if on else "061225"), metal=0, gloss=.95)
    s.lamp(line(r + .8, .6), "39e0ff" if on else "2a78c0", 1. if on else .4)


def frame(s):
    """Lo comun de las dos paginas: marco, cabecera, saldo, volver y la bandeja de abajo."""
    o = chamfer(3, 3, 797, 597, 16); titanium(s, o, 9, 4); heading(s, 200, 560, 22); s.bolts([(16, 40), (784, 40), (16, 586), (784, 586)], 1.8)
    q = chamfer(604, 9, 786, 35, 7); s.plate(cut(q - 1.8, q), 2, 1.2, color=rgb("f4f9ff"), metal=.65, gloss=.95); s.plate(q, -4, 1, color=rgb("051a30"), metal=0, gloss=.95)
    s.lamp(line(q + 1.6, .8), "39e0ff", .8); s.lamp(inside(q), "0f4f9a", .25)
    s.plate(chamfer(12, 552, 788, 590, 6), -4, 1, color=rgb("0a1830"), metal=.2, gloss=.8)
    button(s, 24, 11, 118, 33, STEEL); button(s, 20, 559, 176, 583, STEEL); button(s, 184, 559, 340, 583, STEEL)


def list_page(pick=-1, tab=-1):
    s = Surface(rgb("0a1424")); frame(s); g = chamfer(12, 44, 264, 546, 10); glass(s, g, -7)
    cx, foot = 138, 246; e = lambda r: (np.hypot(X - cx, (Y - foot) * 3.6) - r).astype(F)
    s.plate(cut(e(100), e(92)), 3.5, 1.6, color=rgb("d5e1ee"), metal=.6, gloss=.95); s.plate(e(92), -3, 1, color=rgb("04101f"), metal=.1, gloss=.95)
    for r, k in ((88, 1.), (72, .5), (54, .8)): s.lamp(line(e(r), 1.), "39c6ff", k)
    cone = (Y > 52) * (Y < foot) * np.clip(1 - abs(X - cx) / (88 + (foot - Y) * .14), 0, 1)
    s.lamp(cone * np.clip((Y - 40) / 200, 0, 1) ** 1.4 + (Y >= foot) * np.clip(1 - np.hypot(X - cx, (Y - foot) * 3.6) / 88, 0, 1), "1f8fff", .42)
    s.lamp(line(abs(Y - 322).astype(F), .5) * (X > 24) * (X < 252), "39c6ff", .5)
    for y in (414, 436): tray(s, chamfer(24, y, 252, y + 18, 4), "39c6ff", .3)
    for a, b in ((24, 50), (226, 252)): button(s, a, 464, b, 486, STEEL)
    q = chamfer(56, 464, 220, 486, 4); s.plate(q, -3, 1, color=rgb("061225"), metal=.05, gloss=.95); s.lamp(line(q + 1, .6), "2a78c0", .6)
    button(s, 24, 498, 252, 536)
    for i in range(6):
        x0 = 272 + i * 86.2; q = chamfer(x0, 44, x0 + 82.4, 64, 5); s.plate(cut(q - 1.3, q), 1.4, 1, color=rgb("8fb0d2"), metal=.7)
        s.plate(q, -2, 1, color=rgb("1467c8" if i == tab else "071a35"), metal=.05, gloss=.95); s.lamp(line(q + 1.3, .6), "39c6ff", .9 if i == tab else .35)
    bay = chamfer(272, 70, 788, 546, 8); s.plate(cut(bay - 1.6, bay), 2, 1.2, color=rgb("f4f9ff"), metal=.65, gloss=.95); s.plate(bay, -11, 1.4, color=rgb("070f1c"), metal=.25, gloss=.6)
    d, _ = hexes(11); s.lamp(line(d, .35) * inside(bay), "2a86d8", .07)
    for j in range(4):                          # cada fila va en su carril, con la luz debajo
        y = 77 + j * 117.4; r = chamfer(275, y + CELL[1] + 5, 785, y + CELL[1] + 21, 3)
        s.plate(r, 5, 1.4, color=ramp("7d90a8", "c9d6e4", smooth(.2, .85, fractal(70 + j, 90, 4))), metal=.6, gloss=.9)
        s.lamp((Y < y + CELL[1] + 5) * (Y > y - 4) * (X > 276) * (X < 784) * np.clip((Y - y) / CELL[1], 0, 1) ** 2, "1467d8", .28)
    for i in range(28):
        x, y = cell(i); tag(s, x - 3, y + CELL[1] + 5.2, CELL[0] + 6, i == pick)
        if i == pick:
            q = chamfer(x - 4, y - 4, x + CELL[0] + 4, y + CELL[1] + 3.5, 4); s.plate(cut(q - 1.4, q), 7, 1.2, color=rgb("eef6ff"), metal=.6, gloss=.95); s.lamp(line(q - 1, 1.6), "39e0ff", 1.2)
    button(s, 640, 559, 664, 583, STEEL); button(s, 756, 559, 780, 583, STEEL); return s


def deck_page():
    s = Surface(rgb("0a1424")); frame(s); glass(s, chamfer(12, 44, 562, 546, 10), -7); glass(s, chamfer(570, 44, 788, 546, 10), -7)
    for j in range(4): y = 92 + j * 110.5; s.lamp((Y < y + 74) * (Y > y - 2) * (X > 22) * (X < 550) * np.clip((Y - y) / 74, 0, 1) ** 2, "1467d8", .16)
    for y in (214, 236, 258): tray(s, chamfer(584, y, 774, y + 18, 4), "39c6ff", .3)
    s.lamp(line(abs(Y - 292).astype(F), .5) * (X > 584) * (X < 774), "39c6ff", .5)
    button(s, 584, 404, 774, 436, STEEL); button(s, 584, 446, 774, 484); button(s, 584, 496, 774, 524, STEEL); return s


def loose(s, mask):
    """Todo lo dibujado, con transparencia fuera de `mask` salvo por su sombra y su resplandor."""
    out, _ = s.render(); m = np.clip(mask, 0, 1).astype(F); shadow = soft(np.roll(m, (18, 7), (0, 1)), 5) * .7
    halo = np.clip(np.stack([soft(s.glow[..., c], 4) for c in range(3)], -1) * .9 + s.glow, 0, 1); light = halo.max(-1)
    alpha = m + (1 - m) * np.maximum(shadow, light); return pixels(np.dstack([out * m[..., None] + halo / np.maximum(np.maximum(shadow, light), 1e-3)[..., None] * (1 - m)[..., None], alpha]))


def crop(image, x, y, w, h, feather):
    """Trozo de una pagina con el borde fundido: se pone encima de la pagina sin que se note el corte."""
    a, b, c, d = [int(round(v * SCALE)) for v in (x, y, w, h)]; piece = image[b:b + d, a:a + c, :3]; n = feather * SCALE
    yy, xx = np.mgrid[0:d, 0:c]; edge = np.minimum(np.minimum(xx, c - 1 - xx), np.minimum(yy, d - 1 - yy)); return np.dstack([piece, (np.clip(edge / n, 0, 1) * 255).astype(np.uint8)])


def parts():
    s = Surface(rgb("0a1424")); m = np.zeros((H, W), F); box = lambda n, c: chamfer(PARTS[n][0], PARTS[n][1], PARTS[n][0] + PARTS[n][2], PARTS[n][1] + PARTS[n][3], c)
    def push(n, tone, edge="9fe4ff"): x, y, w, h = PARTS[n]; button(s, x, y, x + w, y + h, tone, edge); np.maximum(m, inside(box(n, 6) - 2.2), out=m)
    push("buy_red", "a11420", "ff9a8c"); push("buy_off", "1a2738", "5f7c9a"); push("mini", STEEL); push("steel", STEEL); push("blue", BLUE)
    q = box("entry", 8); titanium(s, q, 7, 3); i = q + 5; s.plate(cut(i - 1.4, i), 1.6, 1, color=rgb("f4f9ff"), metal=.65, gloss=.95); s.plate(i, -4, 1, color=rgb("06244a"), metal=.05, gloss=.95)
    s.lamp(line(i + 1.5, .8), "39e0ff", .9); s.lamp(inside(i), "0f4f9a", .35); np.maximum(m, inside(q), out=m)
    for n, tone, k in (("slot", "39c6ff", .5), ("slot_gold", "ffc94a", 1.)):
        q = box(n, 6); y = PARTS[n][1]; s.plate(q, -4, 1.2, color=rgb("04101f"), metal=.1, gloss=.9); s.lamp(line(q + 1, .9), tone, k); s.lamp(inside(q) * np.clip((Y - y) / 146, 0, 1) ** 2, "1467d8", .3); np.maximum(m, inside(q), out=m)
    q = box("row", 7); s.plate(cut(q - 1.3, q), 1.6, 1, color=rgb("b9cce0"), metal=.7); s.plate(q, -3, 1, color=rgb("07182f"), metal=.05, gloss=.95); s.lamp(line(q + 1.4, .7), "39c6ff", .5); np.maximum(m, inside(q - 1.3), out=m)
    tray(s, box("tray", 4), "39c6ff", .3); np.maximum(m, inside(box("tray", 4) - 1.3), out=m)
    q = box("wallet", 8); s.plate(cut(q - 1.6, q), 2, 1.2, color=rgb("f4f9ff"), metal=.65, gloss=.95); s.plate(q, -3, 1, color=rgb("051a30"), metal=0, gloss=.95); s.lamp(inside(q), "0f4f9a", .3); s.lamp(line(q + 1.6, .8), "39e0ff", .9); np.maximum(m, inside(q - 1.6), out=m)
    sheet = loose(s, m); on = pixels(list_page(3, 0).render()[0]); x, y = cell(3)
    for name, piece in (("cell_on", crop(on, x - 7, y - 7.6, *PARTS["cell_on"][2:], 2.4)), ("tab_on", crop(on, 271, 43, *PARTS["tab_on"][2:], .8))):
        a, b = [int(round(v * SCALE)) for v in PARTS[name][:2]]; sheet[b:b + piece.shape[0], a:a + piece.shape[1]] = piece
    return sheet[:392 * SCALE]


def panel(name):
    w, h = PANELS[name]; x0, y0 = (800 - w) / 2, (600 - h) / 2; s = Surface(rgb("070d18")); o = chamfer(x0, y0, x0 + w, y0 + h, 16); titanium(s, o, 9, 4)
    heading(s, 400 - w * .28, 400 + w * .28, y0 + 20); glass(s, chamfer(x0 + 12, y0 + 42, x0 + w - 12, y0 + h - 12, 10), -7); s.bolts([(x0 + 13, y0 + 20), (x0 + w - 13, y0 + 20)], 1.7)
    a, b, c, d = [int(round(v * SCALE)) for v in (y0 - PAD, y0 + h + PAD, x0 - PAD, x0 + w + PAD)]; return loose(s, inside(o))[a:b, c:d]


def keep(path):
    Path(str(path) + ".import").write_bytes(b'[remap]\n\nimporter="keep"\n'); print(path.name, path.stat().st_size // 1024, "KB", flush=True)


def reel(files, box, out, quality=80, fps=60):
    """Une fotogramas en un WebP animado en el que cada uno es una imagen entera del recorte `box`."""
    w, h = box[2] - box[0], box[3] - box[1]; body = b""
    chunk = lambda tag, data: tag + struct.pack("<I", len(data)) + data + b"\0" * (len(data) & 1); u24 = lambda v: struct.pack("<I", v)[:3]
    for file in files:
        raw = io.BytesIO(); Image.open(file).convert("RGBA").crop(box).save(raw, "WEBP", quality=quality, alpha_quality=90, method=6); raw = raw.getvalue(); at, data = 12, b""
        while at < len(raw):
            size = struct.unpack("<I", raw[at + 4:at + 8])[0]
            if raw[at:at + 4] in (b"ALPH", b"VP8 ", b"VP8L"): data += chunk(raw[at:at + 4], raw[at + 8:at + 8 + size])
            at += 8 + size + (size & 1)
        body += chunk(b"ANMF", u24(0) + u24(0) + u24(w - 1) + u24(h - 1) + u24(round(1000 / fps)) + b"\x02" + data)
    body = b"WEBP" + chunk(b"VP8X", b"\x12\0\0\0" + u24(w - 1) + u24(h - 1)) + chunk(b"ANIM", b"\0\0\0\0\0\0") + body
    out.write_bytes(b"RIFF" + struct.pack("<I", len(body)) + body); keep(out)


def frames(folder):
    for name, source, box in (("vault", "puerta", (0, 80, 970, 820)), ("case", "maletin", (230, 10, 970, 826))): reel(sorted((folder / source).glob("*.png")), box, OUT / f"{name}.webp")
    chips = [Image.open(folder / f"piezas/ficha_{i:02d}.png").convert("RGBA") for i in range(24)]; w, h = chips[0].size; chips = [c.crop((int(w * .17), int(h * .17), int(w * .83), int(h * .83))).resize((104, 104), Image.LANCZOS) for c in chips]
    sheet = Image.new("RGBA", (104 * 8, 104 * 3)); [sheet.paste(c, (i % 8 * 104, i // 8 * 104)) for i, c in enumerate(chips)]
    for name, image in (("chips", sheet), ("print_head", Image.open(folder / "piezas/barra.png").convert("RGBA")), ("print_rail", Image.open(folder / "piezas/rail.png").convert("RGBA"))):
        image.save(OUT / f"{name}.webp", quality=88, method=6); keep(OUT / f"{name}.webp")


if __name__ == "__main__":
    OUT.mkdir(parents=True, exist_ok=True); jobs = sys.argv[1:] or ["list", "deck", "parts", "panels"]
    if jobs[0] == "frames": frames(Path(jobs[1])); sys.exit()
    for job in jobs:
        if job == "panels":
            for name in PANELS: save(OUT / f"panel_{name}.webp", panel(name), 92); keep(OUT / f"panel_{name}.webp")
        else:
            image = parts() if job == "parts" else pixels({"list": list_page, "deck": deck_page}[job]().render()[0])
            save(OUT / f"{job}.webp", image, 90 if job != "parts" else 92); keep(OUT / f"{job}.webp")
