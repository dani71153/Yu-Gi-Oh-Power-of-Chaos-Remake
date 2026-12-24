"""Dibuja las piezas de los menus de elegir carta y de fusion del duelo de Kaiba.

Mismo relieve que las mesas (modern_fields_kaiba.Surface), sin una sola imagen del juego original. En
game/assets/panel, a 3 pixeles por unidad de la mesa de 800x600; cada lamina lleva PAD unidades de margen
para su sombra y su luz:

    kaiba_menu_window.webp   ventana de elegir carta (526x420); el juego la acorta por el centro
    kaiba_menu_console.webp  consola de fusion (480x406)
    kaiba_menu_reactor.webp  aros del reactor con su haz (380x330) y, debajo, su rotulo (340x30)
    kaiba_menu_visor.webp    visor de materiales (406x66)
    kaiba_menu_bus.webp      conexion de los materiales con la fusion: para tres (78x172) y para dos (78x108)
    kaiba_menu_parts.webp    piezas sueltas: ver PARTS
Las leen duel_pick_menu.gd, duel_fusion_menu.gd y duel_fusion_visor.gd.

    python tools/duel_menu_kaiba.py [window console reactor visor bus parts]
"""
import sys

import numpy as np

from modern_fields import OUT, SCALE, X, Y, fractal, inside, line, mix, ramp, rgb, save, smooth, H, W
from modern_fields_kaiba import F, Surface, brushed, chamfer, cut, hexes, pixels, ring, soft

PANEL = OUT.parent / "panel"
PAD = 14
## Piezas de kaiba_menu_parts: x, y, ancho y alto en unidades (sin contar PAD).
PARTS = {"socket": (20, 20, 217, 68), "button": (270, 20, 146, 34), "arrow": (450, 20, 24, 24), "slot_on": (20, 120, 60, 80),
         "slot_off": (110, 120, 60, 80), "own": (200, 120, 60, 60), "rival": (290, 120, 60, 60)}


def titanium(s, d, height=9, bevel=4):
    s.plate(d, height, bevel, color=ramp("a9bdd4", "eef5fc", smooth(.2, .85, fractal(81, 120, 5))) * brushed(82, .08)[..., None], metal=.42, gloss=.85)


def body(s, x0, y0, x1, y1, corner=14):
    """Carcasa de titanio con cristal oscuro y panal de luz dentro."""
    o = chamfer(x0, y0, x1, y1, corner); titanium(s, o)
    i = chamfer(x0 + 9, y0 + 34, x1 - 9, y1 - 9, corner - 4); s.plate(cut(i - 1.8, i), 2, 1.2, color=rgb("f4f9ff"), metal=.65, gloss=.95)
    n = s.plate(i, -7, 1.2, color=mix(np.broadcast_to(rgb("061429"), (H, W, 3)).astype(F), rgb("0d2f5c"), smooth(.35, .9, fractal(91, 90, 5)) * .7), metal=.05, gloss=.9)
    d, cell = hexes(12); chance = (np.sin(cell * 45.1) * 43758.5) % 1
    s.lamp(line(d, .35) * n, "2a86d8", .13); s.lamp((chance > .93) * inside(1.4 - d) * n, "2a9dff", .10); s.lamp(line(i + 1.6, .9), "2f9dff", .8)
    s.bolts([(x0 + 8, y0 + 17), (x1 - 8, y0 + 17)], 1.6); heading(s, x0 + 44, x1 - 44, y0 + 17); return o


def heading(s, x0, x1, y):
    h = chamfer(x0, y - 11, x1, y + 11, 6); s.plate(cut(h - 1.5, h), 1.4, .9, color=rgb("8fa3bb"), metal=.7)
    s.plate(h, -3, 1, color=rgb("071a35"), metal=.1, gloss=.95); s.lamp(line(h + 1.4, .6), "39b8ff", .6)


def tray(s, q, tone, power=.75):
    s.plate(cut(q - 1.3, q), 1.4, 1, color=rgb("8fb0d2"), metal=.7); s.plate(q, -2, 1, color=rgb("050f20"), metal=0); s.lamp(line(q + 1.4, .7), tone, power); return q


def cutout(s, m, x0, y0, wide, tall):
    """La pieza con su sombra y su resplandor, recortada con PAD de margen."""
    out, _ = s.render(); m = np.clip(m, 0, 1).astype(F); shadow = soft(np.roll(m, (18, 7), (0, 1)), 5) * .7
    halo = np.stack([soft(s.glow[..., c], 4) for c in range(3)], -1) * .9 + s.glow; halo = np.clip(halo, 0, 1); light = halo.max(-1)
    alpha = m + (1 - m) * np.maximum(shadow, light); color = out * m[..., None] + halo / np.maximum(np.maximum(shadow, light), 1e-3)[..., None] * (1 - m)[..., None]
    a, b, c, d = [int(v * SCALE) for v in (y0 - PAD, y0 + tall + PAD, x0 - PAD, x0 + wide + PAD)]
    return pixels(np.dstack([color, alpha]))[a:b, c:d]


def window():
    s = Surface(rgb("0a1424")); o = body(s, 22, 90, 548, 510); return cutout(s, inside(o), 22, 90, 526, 420)


def console():
    """Proyector a la izquierda, sitio de los materiales a la derecha y bandeja de fusiones abajo."""
    s = Surface(rgb("0a1424")); o = body(s, 45, 90, 525, 496); cx, foot = 152, 370
    for r, k in ((62, 1.), (50, .6), (36, .8)):
        e = (np.hypot(X - cx, (Y - foot) * 3.1) - r).astype(F); s.lamp(line(e, 1.), "39c6ff", k)
        if r == 62: s.plate(cut(e - 5, e), 3, 1.5, color=rgb("d5e1ee"), metal=.6, gloss=.95)
    cone = (Y > 168) * (Y < foot) * np.clip(1 - abs(X - cx) / (62 + (foot - Y) * .12), 0, 1); s.lamp(cone * np.clip((Y - 168) / 200, 0, 1) ** 1.5 + (Y >= foot) * np.clip(1 - np.hypot(X - cx, (Y - foot) * 3.1) / 62, 0, 1), "1f8fff", .35)
    tray(s, chamfer(60, 394, 320, 482, 7), "39c6ff", .3); return cutout(s, inside(o), 45, 90, 480, 406)


def reactor():
    s = Surface(rgb("0a1424")); cx, cy = 285, 330; e = np.hypot(X - cx, (Y - cy) * 3.2).astype(F); turn = np.arctan2((Y - cy) * 3.2, X - cx)
    for r, k in ((176, 1.), (150, .5), (112, .9), (60, .7)): s.lamp(line(e - r, 1.2), "39c6ff", k)
    s.lamp((e > 156) & (e < 170) & ((turn * 24 / np.pi) % 2 < 1.2), "2a9dff", .55); s.lamp(np.clip(1 - e / 176, 0, 1) * .6, "1467d8", .5)
    rim = cut(e - 186, e - 177); s.plate(rim, 5, 2, color=rgb("dbe6f2"), metal=.55, gloss=.95)
    cone = (Y > 68) * (Y < cy) * np.clip(1 - abs(X - cx) / (70 + (cy - Y) * .2), 0, 1); s.lamp(cone * np.clip((Y - 68) / 260, 0, 1) ** 1.4 + (Y >= cy) * np.clip(1 - e / 70, 0, 1), "1f8fff", .45)
    h = chamfer(115, 440, 455, 470, 8); s.plate(h - 2.5, 6, 2.4, color=rgb("e2ebf5"), metal=.5, gloss=.95); s.plate(h, -3, 1, color=rgb("071a35"), metal=.1, gloss=.95); s.lamp(line(h + 1.4, .7), "39b8ff", .8)
    m = np.maximum(inside(rim), inside(h - 2.5)); return np.concatenate([cutout(s, m, 95, 70, 380, 330), cutout(s, m, 95, 440, 380, 30)])


def bus():
    """Conducto de acero con canal de luz: tronco, nudo y ramas iguales arriba y abajo."""
    s = Surface(rgb("0a1424")); m = np.zeros((H, W), F); cy, steel = 200, ramp("8ea6c0", "f1f6fc", smooth(.2, .85, fractal(81, 120, 5)))

    def wire(points):
        d = np.full((H, W), 1e3, F)
        for (ax, ay), (bx, by) in zip(points, points[1:]):
            t = np.clip(((X - ax) * (bx - ax) + (Y - ay) * (by - ay)) / ((bx - ax) ** 2 + (by - ay) ** 2), 0, 1)
            d = np.minimum(d, np.hypot(X - ax - t * (bx - ax), Y - ay - t * (by - ay)))
        return d.astype(F)
    for x0, reach, middle in ((100, 76, True), (260, 44, False)):
        hub, end = x0 + 39, x0 + 76
        d = wire([(end - 3, cy - reach), (hub + 9, cy - reach), (hub, cy - reach + 9), (hub, cy + reach - 9), (hub + 9, cy + reach), (end - 3, cy + reach)])
        d = np.minimum(d, wire([(x0 + 5, cy), (end - 3 if middle else hub, cy)]))
        plugs = [chamfer(x0 + 1, cy - 12, x0 + 9, cy + 12, 2)] + [chamfer(end - 7, y - 9, end + 1, y + 9, 2) for y in ([cy - reach, cy, cy + reach] if middle else [cy - reach, cy + reach])]
        node = np.maximum(np.maximum(abs(X - hub), abs(Y - cy)) - 9, (abs(X - hub) + abs(Y - cy)) - 12.5).astype(F)
        d = np.maximum(d, 4.2 - np.minimum.reduce(plugs + [node]))      # el conducto acaba donde empieza cada pieza
        s.plate(d - 4.2, 3, 1.5, color=steel, metal=.6, gloss=.95); s.plate(d - 2.1, -2.4, .8, color=rgb("030c1a"), metal=0); s.lamp(inside(d - .8), "39c6ff", .22)
        for q in plugs + [node]: s.plate(q, 5, 1.7, color=steel, metal=.6, gloss=.95); m = np.maximum(m, inside(q))
        for q in plugs: s.plate(q + 2.4, -2, .8, color=rgb("04122a"), metal=.05, gloss=.95)
        s.plate(node + 3.4, -3, 1, color=rgb("04122a"), metal=.05, gloss=.95); s.lamp(line(node + 3.8, .6), "39c6ff", .7); m = np.maximum(m, inside(d - 4.2))
    return np.concatenate([cutout(s, m, 100, 114, 78, 172), cutout(s, m, 260, 114, 78, 172)], 1)


def visor():
    s = Surface(rgb("0a1424")); o = chamfer(82, 100, 488, 166, 10); titanium(s, o, 8, 3.5)
    i = chamfer(88, 106, 482, 160, 7); s.plate(i, -5, 1.2, color=rgb("061429"), metal=.05, gloss=.9); s.lamp(line(i + 1.4, .8), "2f9dff", .8)
    return cutout(s, inside(o), 82, 100, 406, 66)


def parts():
    s = Surface(rgb("0a1424")); m = np.zeros((H, W), F)

    def at(name):
        x, y, w, h = PARTS[name]; return x + 14, y + 46, x + 14 + w, y + 46 + h      # PAD de margen dentro de la superficie
    x0, y0, x1, y1 = at("socket"); q = chamfer(x0, y0, x1, y1, 7); s.plate(cut(q - 1.4, q), 1.6, 1, color=rgb("8fb0d2"), metal=.7, gloss=.9)
    s.plate(q, -2, 1, color=rgb("0a2144"), metal=.05, gloss=.95); s.lamp(line(q + 1.5, .6), "39ffa8", .7); m = np.maximum(m, inside(q - 1.4))
    x0, y0, x1, y1 = at("button"); b = chamfer(x0, y0, x1, y1, 6); s.plate(b - 2.4, 3, 1.6, color=rgb("e4edf7"), metal=.6, gloss=.95); s.plate(b, 1.6, 2, color=rgb("1787ff"), metal=.15, gloss=1)
    s.lamp(inside(b + 2.5), "1787ff", .10); s.lamp(line(b + .8, .6), "9fe4ff", .5); m = np.maximum(m, inside(b - 2.4))
    x0, y0, x1, y1 = at("arrow"); x, y = (x0 + x1) / 2, (y0 + y1) / 2; a = np.maximum(-(X - x) - 7, (X - x) * .9 + abs(Y - y) * .75 - 7).astype(F)
    s.plate(a - 1.8, 2, 1.2, color=rgb("e9f1fa"), metal=.6, gloss=.95); s.plate(a, 1.5, 1.6, color=rgb("d8127a"), metal=.15, gloss=1); s.lamp(inside(a + 1.5), "d8127a", .5); m = np.maximum(m, inside(a - 1.8))
    for name, tone, power in (("slot_on", "39ffa8", .9), ("slot_off", "39c6ff", .6)):
        x0, y0, x1, y1 = at(name); q = chamfer(x0, y0, x1, y1, 7); s.plate(cut(q - 1.6, q), 2.2, 1, color=rgb("b9cbe0"), metal=.8, gloss=.95)
        s.plate(q, -3, 1, color=rgb("040d1c"), metal=0); s.lamp(line(q + 1.4, .8), tone, power); m = np.maximum(m, inside(q - 1.6))
    for name, tone in (("own", "39c6ff"), ("rival", "ff5a6e")): m = np.maximum(m, inside(tray(s, chamfer(*at(name), 7), tone) - 1.3))
    out = cutout(s, m, 14, 46, 520, 230); return out


JOBS = {"window": window, "console": console, "reactor": reactor, "visor": visor, "bus": bus, "parts": parts}

if __name__ == "__main__":
    for job in sys.argv[1:] or JOBS:
        save(PANEL / f"kaiba_menu_{job}.webp", JOBS[job](), 92); print(job, flush=True)
