"""Dibuja «Los maletines»: la lista de decks del rival de Kaiba (game/scenes/rival_cases).

Mismo relieve y mismas ayudas que la tienda (shop_kaiba.py), sin una sola imagen del juego original. En
game/assets/cases, a 3 pixeles por unidad de la pantalla de 800x600:

    room.webp       la camara con la estanteria vacia y la base del maletin abierta, sin letras ni cartas
    wall.webp       solo la pared, para los lados de una pantalla ancha
    lid.webp        la tapa por dentro; lid_out.webp, por fuera: planas, el juego las inclina
    parts.webp      piezas sueltas: ver PARTS

    python tools/rival_cases_kaiba.py [room wall lid lid_out parts]
"""
import sys

import numpy as np

from shop_kaiba import HERE, STEEL as BUTTON, button, glass, keep, loose
from modern_fields import H, SCALE, W, X, Y, fractal, inside, line, mix, ramp, rgb, save, smooth
from modern_fields_kaiba import F, Surface, brushed, chamfer, cut, hexes, pixels
from duel_menu_kaiba import heading, tray

OUT = HERE.parent / "game/assets/cases"
STEEL = ramp("8fa6c0", "f0f5fb", smooth(.2, .85, fractal(81, 120, 5))) * brushed(82, .08)[..., None]
## Piezas de parts.webp, en unidades: x, y, ancho y alto. Son las de PARTS en cases_sheet.gd.
PARTS = {"case": (20, 30, 108, 63), "gap": (160, 30, 108, 62), "shelf": (20, 120, 124, 18), "shelf_on": (170, 120, 124, 18),
         "switch_on": (320, 120, 28, 14), "switch_off": (370, 120, 28, 14), "tab_on": (420, 120, 81, 18),
         "pocket": (300, 30, 46, 65.5), "hinge": (530, 124, 52, 10)}
BASE = (284, 204, 790, 532)              # el maletin abierto
LID = (100, 100, 610, 290)               # la tapa, plana


def corners(s, q, box, size, high=2.5):
    for a in box[::2]:
        for c in box[1::2]: s.plate(np.maximum(q, (abs(X - a) + abs(Y - c)) - size).astype(F), high, 1.2, color=rgb("5b6b80"), metal=.6, gloss=.9)


def case(s, x0, y0, x1, y1):
    """Maletin cerrado visto de frente: asa, cuerpo acanalado, cantoneras, cierres y ventana."""
    cx = (x0 + x1) / 2; h = cut(chamfer(cx - 19, y0 - 9, cx + 19, y0 + 4, 4), chamfer(cx - 14, y0 - 5, cx + 14, y0 + 6, 2)); s.plate(h, 9, 1.8, base=0, color=rgb("a9bbd0"), metal=.45, gloss=.95)
    b = chamfer(x0, y0, x1, y1, 7); s.plate(b, 12, 3, base=-6, color=STEEL, metal=.55, gloss=.9)
    w = chamfer(x0 + 17, y0 + 13, x1 - 17, y1 - 6, 5); s.groove(inside(b + 4) * (1 - inside(w - 3)) * smooth(.82, .97, abs(np.sin((Y - y0) * np.pi / 5.2))), .9, .35); corners(s, b, (x0, y0, x1, y1), 19, 2.2)
    for a in (cx - 33, cx + 33): s.plate(chamfer(a - 6, y0 - 1.5, a + 6, y0 + 8, 2), 4, 1.2, color=rgb("e6edf6"), metal=.6, gloss=.95); s.plate(chamfer(a - 2.4, y0 + 2, a + 2.4, y0 + 5.4, 1), -1.4, .6, color=rgb("0a1626"), metal=0)
    s.plate(w - 2.4, 2.4, 1.2, color=rgb("eef4fb"), metal=.6, gloss=.95); s.plate(w, -4, 1, color=rgb("030914"), metal=0, gloss=.95)
    return np.maximum(inside(b), inside(h))


def switch(s, x, y, on):
    q = chamfer(x, y - 7, x + 28, y + 7, 4); s.plate(cut(q - 1.2, q), 1.2, .8, color=rgb("c3d3e6"), metal=.7, gloss=.95); s.plate(q, -2.5, .8, color=rgb("0b3b2a" if on else "101a2a"), metal=0, gloss=.9)
    if on: s.lamp(inside(chamfer(x + 2, y - 5, x + 15, y + 5, 3)), "22e08a", .55)
    k = x + 20 if on else x + 8; s.plate(chamfer(k - 6, y - 5.4, k + 6, y + 5.4, 3), 4, 1.4, color=rgb("dfe8f2"), metal=.55, gloss=.95); return inside(q - 1.2)


def wall():
    s = Surface(rgb("0b1524")); noise = fractal(33, 140, 5)
    s.paint(np.ones((H, W), F), mix(np.broadcast_to(rgb("101c2e"), (H, W, 3)).astype(F), rgb("223650"), smooth(.3, .9, noise)), .3, .6)
    for x in range(0, 801, 50): s.groove(line(abs(X - x).astype(F), 1.2), 2, .6)
    for y in (150, 330, 500): s.groove(line(abs(Y - y).astype(F), 1.2), 2, .6)
    return s


def room():
    s = wall()
    # estanteria vacia: sus baldas y maletines se deslizan dentro del hueco
    f = chamfer(6, 36, 274, 594, 12); s.plate(f, 10, 3, base=0, color=STEEL, metal=.45, gloss=.85); hole = chamfer(14, 66, 266, 552, 6); s.plate(hole, -18, 1.6, base=8, color=rgb("050b15"), metal=.15, gloss=.5); s.lamp(inside(hole), "1467d8", .05)
    for i in range(3):
        q = chamfer(14 + i * 85, 44, 14 + i * 85 + 81, 62, 5); s.plate(cut(q - 1.2, q), 1.4, 1, color=rgb("8fb0d2"), metal=.7); s.plate(q, -2, 1, color=rgb("071a35"), metal=.05, gloss=.95); s.lamp(line(q + 1.3, .6), "39c6ff", .35)
    button(s, 16, 560, 136, 586, BUTTON); button(s, 144, 560, 264, 586, BUTTON)
    q = chamfer(6, 7, 274, 31, 6); s.plate(cut(q - 1.4, q), 2, 1.2, color=rgb("b9cce0"), metal=.65, gloss=.95); s.plate(q, -3, 1, color=rgb("071327"), metal=.1, gloss=.9)
    # base abierta, con la espuma lisa: los huecos dependen de cuantas cartas lleve el deck
    x0, y0, x1, y1 = BASE; cx = (x0 + x1) / 2
    h = cut(chamfer(cx - 62, y1 - 8, cx + 62, y1 + 15, 7), chamfer(cx - 50, y1 - 12, cx + 50, y1 + 7, 4)); s.plate(h, 10, 3, base=0, color=rgb("9fb2c8"), metal=.45, gloss=.95)
    b = chamfer(x0, y0, x1, y1, 14); s.plate(b, 16, 4.5, base=0, color=STEEL, metal=.5, gloss=.92); corners(s, b, BASE, 34)
    for a in (cx - 150, cx + 150): s.plate(chamfer(a - 20, y1 - 9, a + 20, y1 + 5, 4), 7, 2, color=rgb("e6edf6"), metal=.6, gloss=.95); s.plate(chamfer(a - 9, y1 - 5, a + 9, y1 + 1, 2), -2.5, 1, color=rgb("0a1626"), metal=0); s.lamp(inside(chamfer(a - 6, y1 - 3.4, a + 6, y1 - .8, 1)), "39c6ff", .8)
    q = chamfer(x0 + 9, y0 + 9, x1 - 9, y1 - 12, 8); foam = .5 + .5 * fractal(55, 5, 2); s.plate(q, -9, 1.6, color=rgb("131b28") * (.6 + .8 * foam)[..., None], metal=0, gloss=.12); s.lamp(line(q + 1.2, .8), "39c6ff", .9)
    f = chamfer(282, 556, 792, 592, 8); s.plate(f, 8, 2.4, base=0, color=STEEL, metal=.45, gloss=.85); s.plate(f + 3.5, -5, 1.2, color=rgb("071327"), metal=.1, gloss=.9)
    s.plate(chamfer(292, 5, 708, 35, 8), 6, 2.4, base=0, color=STEEL, metal=.45, gloss=.85); heading(s, 300, 700, 20); s.plate(chamfer(762, 9, 786, 31, 5), 4, 1.6, base=0, color=rgb("dfe8f2"), metal=.55, gloss=.95)
    return s


def lid(outside):
    s = Surface(rgb("000000")); o = chamfer(*LID, 14); s.plate(o, 14, 4, color=STEEL, metal=.5, gloss=.9); x0, y0, x1, y1 = LID
    if outside:
        cx, cy = (x0 + x1) / 2, (y0 + y1) / 2; q = chamfer(cx - 92, cy - 40, cx + 92, cy + 40, 12)
        s.groove(inside(o + 10) * (1 - inside(q - 6)) * smooth(.82, .97, abs(np.sin((Y - y0) * np.pi / 8.6))), 1.6, .45); corners(s, o, LID, 44); s.plate(q - 3, 4, 1.6, color=rgb("eef4fb"), metal=.6, gloss=.95); s.plate(q, -4, 1, color=rgb("061429"), metal=.05, gloss=.95); d, _ = hexes(12); s.lamp(line(d, .35) * inside(q), "2a86d8", .2); s.lamp(line(q + 2, .9), "39c6ff", .9)
    else:
        corners(s, o, LID, 34); glass(s, chamfer(111, 110, 599, 283, 8), -8, "39c6ff", .9)
    a, b, c, d = [int(round(v * SCALE)) for v in (y0, y1, x0, x1)]; return np.dstack([pixels(s.render()[0])[..., :3], (inside(o) * 255).astype(np.uint8)])[a:b, c:d]


def parts():
    s = Surface(rgb("060c17")); m = np.zeros((H, W), F); add = lambda mask: np.maximum(m, mask, out=m); spot = lambda n: (PARTS[n][0], PARTS[n][1], PARTS[n][0] + PARTS[n][2], PARTS[n][1] + PARTS[n][3])
    add(case(s, *spot("case")))
    q = chamfer(*spot("gap"), 7); s.plate(q, -2, 1, color=rgb("0a2f66"), metal=0, gloss=.6); s.lamp(line(q, .9), "39e0ff", 1.); s.lamp(inside(q), "1467d8", .35); s.lamp(line(q + 5, .5), "39c6ff", .5); add(inside(q - .6))
    for n in ("shelf", "shelf_on"):
        x0, y0, x1, y1 = spot(n); on = n == "shelf_on"; f = chamfer(x0, y0, x1, y1, 3); s.plate(f, 9, 1.6, base=0, color=rgb("93a7bf"), metal=.6, gloss=.9); add(inside(f))
        q = chamfer(x0 + 3, y0 + 2.5, x0 + 89, y0 + 15.5, 3); s.plate(q, -2, .8, color=rgb("0a2b57" if on else "061225"), metal=.05, gloss=.95); s.lamp(line(q + 1, .6), "39e0ff" if on else "2a78c0", 1 if on else .4)
    for n in ("switch_on", "switch_off"): x, y = PARTS[n][:2]; add(switch(s, x, y + 7, n == "switch_on"))
    q = chamfer(*spot("tab_on"), 5); s.plate(cut(q - 1.2, q), 1.4, 1, color=rgb("8fb0d2"), metal=.7); s.plate(q, -2, 1, color=rgb("1467c8"), metal=.05, gloss=.95); s.lamp(line(q + 1.3, .6), "39c6ff", .9); add(inside(q - 1.2))
    x0, y0, x1, y1 = spot("pocket"); q = np.maximum(np.maximum(x0 - X, X - x1), np.maximum(y0 - Y, Y - y1)).astype(F); s.plate(q, -5, 1, color=rgb("03070f"), metal=0, gloss=.1); s.lamp(line(q - .3, .35), "39c6ff", .1); add(inside(q - .6))
    x0, y0, x1, y1 = spot("hinge"); q = chamfer(x0, y0, x1, y1, 3); s.plate(q, 4, 2, base=0, color=rgb("8ea1b8"), metal=.5, gloss=.9); s.groove(line(abs(Y - y0 - 7).astype(F), .5) * inside(q + 1.5), 1, .5); add(inside(q))
    return loose(s, m)[:152 * SCALE]


if __name__ == "__main__":
    OUT.mkdir(parents=True, exist_ok=True)
    for job in sys.argv[1:] or ["room", "wall", "lid", "lid_out", "parts"]:
        image = {"room": lambda: pixels(room().render()[0]), "wall": lambda: pixels(wall().render()[0]), "lid": lambda: lid(False), "lid_out": lambda: lid(True), "parts": parts}[job]()
        save(OUT / f"{job}.webp", image, 90); keep(OUT / f"{job}.webp")
