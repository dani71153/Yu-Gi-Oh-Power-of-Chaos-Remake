"""Dibuja los mapas de rotura de la mesa de Kaiba (Configuracion > Mesa > Daño en el campo > Blindaje roto).

No son imagenes acabadas sino mapas para duel_damage_armor_kaiba.gdshader. Media mesa (570x300, 4 pixeles por
punto) por jugador: R distancia a la grieta (/12), G etapa en que nace (/5), B etapa en que se cae la pieza
(/5) y A cuanta luz coge la pieza. BLOWS es la misma lista de duel_field_damage_kaiba.gd.

    python tools/field_damage_kaiba.py

Genera game/assets/damage/kaiba_broken_0.webp, _1.webp y kaiba_gash.webp (el hueco de un ataque directo, con
un solo impacto: SPOT de duel_damage_gash_kaiba.gd). Necesita NumPy, OpenCV y Pillow. La maquinaria de debajo
la dibuja tools/field_damage_kaiba.gd.
"""
import math
import random
from pathlib import Path

import cv2
import numpy as np
from PIL import Image

OUT = Path(__file__).resolve().parent.parent / "game/assets/damage"
K = 4
W, H = 570 * K, 300 * K
BLOWS = [(178, 106, 64, 1.0), (494, 34, 54, 1.0), (334, 110, 74, 2.0), (97, 30, 58, 2.0), (412, 206, 64, 2.0),
         (256, 16, 60, 3.0), (256, 206, 66, 3.0), (490, 118, 60, 3.0), (92, 196, 60, 3.0), (412, 56, 62, 3.7),
         (336, 214, 52, 3.8), (178, 10, 52, 3.7)]
GASH = (294, 88, 96, 1.0)                    # el de un ataque directo
RINGS = [.13, .30, .50, .74, 1.0]            # anillos de grietas de cada impacto
FALLS = [.0, .42, 1.02, 1.75, 9]             # lo que tarda en caerse cada anillo: del centro hacia fuera


class Half:
    def __init__(self, seed):
        self.rng = random.Random(seed)
        self.line = np.full((H, W), 255, np.uint8)
        self.birth = np.full((H, W), 9., np.float32)
        self.hole = np.full((H, W), 9., np.float32)
        self.face = np.full((H, W), .5, np.float32)
        self.since = np.full((H, W), 9., np.float32)

    def crack(self, a, b, stage):
        mask = np.zeros((H, W), np.uint8)
        cv2.line(mask, *[(int(x * K), int(y * K)) for x, y in (a, b)], 255, 2)
        on = mask > 0
        self.line[on] = 0
        self.birth[on] = np.minimum(self.birth[on], stage)

    def shard(self, points, fall, light, since):
        mask = np.zeros((H, W), np.uint8)
        cv2.fillPoly(mask, [np.array([[int(x * K), int(y * K)] for x, y in points], np.int32)], 255)
        on = mask > 0
        self.hole[on] = np.minimum(self.hole[on], fall)
        new = on & (self.since > since)
        self.face[new] = light
        self.since[new] = since

    def blow(self, x, y, reach, stage):
        rng = self.rng
        n = rng.randint(12, 16)
        rays = [(i + rng.uniform(-.32, .32)) * math.tau / n for i in range(n)]
        web = [[(x + math.cos(a + rng.uniform(-.05, .05)) * reach * q * rng.uniform(.80, 1.20),
                 y + math.sin(a) * reach * q * rng.uniform(.80, 1.20)) for a in rays] for q in RINGS]
        for j, q in enumerate(RINGS):
            for i in range(n):
                k = (i + 1) % n
                outer = [web[j][i], web[j][k]]
                inner = [(x, y), (x, y)] if j == 0 else [web[j - 1][i], web[j - 1][k]]
                fall = stage + FALLS[j] + rng.uniform(-.25, .45)
                if j >= 2 and rng.random() < .28:
                    fall += 1.2
                self.shard([inner[0], outer[0], outer[1], inner[1]], fall, rng.random(), stage + q * .7)
                self.crack(inner[0], outer[0], stage - .55 + q * .75)
                if rng.random() < [1, 1, .85, .6, .10][j]:
                    self.crack(outer[0], outer[1], stage - .45 + q * .85)
                if j in (2, 3) and rng.random() < .4:
                    self.crack(inner[0], outer[1], stage + .1 + q * .8)
        for i in range(n):                   # grietas largas y finas que salen de la rotura
            if rng.random() >= .55:
                continue
            p, a, s = web[4][i], rays[i], stage + .55
            for _ in range(rng.randint(2, 6)):
                a += rng.uniform(-.35, .35)
                d = rng.uniform(6, 15)
                q = (p[0] + math.cos(a) * d, p[1] + math.sin(a) * d)
                self.crack(p, q, s)
                p, s = q, s + .16

    def map(self):
        away, label = cv2.distanceTransformWithLabels(self.line, cv2.DIST_L2, 5, labelType=cv2.DIST_LABEL_PIXEL)
        table = np.zeros(label.max() + 1, np.float32)
        on = self.line == 0
        table[label[on]] = self.birth[on]
        planes = [away / K / 12, table[label] / 5, self.hole / 5, self.face]
        return (np.clip(np.dstack(planes), 0, 1) * 255).astype(np.uint8)


def save(half, name):
    path = OUT / f"kaiba_{name}.webp"
    # Sin perdida y con `exact`: en el canal alfa va un dato, no transparencia.
    Image.fromarray(half.map(), "RGBA").save(path, lossless=True, exact=True, quality=80, method=4)
    print(path.name, path.stat().st_size // 1024, "KB")


def main():
    for p in (0, 1):
        half = Half(5 + p)
        blows = BLOWS if p == 0 else [(564 - x, y + half.rng.uniform(-4, 4), r, b) for x, y, r, b in BLOWS]
        for blow in blows:
            half.blow(*blow)
        save(half, f"broken_{p}")
    gash = Half(40)
    gash.blow(*GASH)
    save(gash, "gash")


if __name__ == "__main__":
    main()
