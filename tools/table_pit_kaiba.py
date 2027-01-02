"""Packs what is seen through the holes of a sunken Kaiba table: python tools/table_pit_kaiba.py [folder with the Blender output]

The folder holds what the Blender script of the machinery leaves there, all but the last from the duel camera:
t_dia.png (the machinery lit from outside), t_luces.png (only its own lamps), t_alto.png (height of every point) and
t_piezas.png (the parts that move, loose and from above). Without a folder only the maps of the breakage are drawn.

Those maps are like the ones of field_damage_kaiba.py (R distance to the crack, G when it is born, B when the piece
falls, A how much light it takes), but with bigger pieces and only inside the sunken floor: what does not break is the
frame. HOLES is the same list as in duel_damage_pit_kaiba.gd. Writes game/assets/damage/pit_*.webp.
"""
import sys
from pathlib import Path

import cv2
import numpy as np
from PIL import Image

import field_damage_kaiba as web
from sunken_table_kaiba import filled

OUT = Path(__file__).resolve().parent.parent / "game/assets/damage"
KEEP = '[remap]\n\nimporter="keep"\n'
SHEET = (92.5, -2.5, 404, 224)               # corner and size of what the map of a half covers, in its half
BLOW = 200                                   # side of the map of a single blow
# x, y (in the picture of the table), reach, stage: each one over a machine.
HOLES = [[(266, 366, 74, 1), (198, 426, 78, 1), (390, 426, 76, 2), (136, 350, 62, 2), (452, 366, 64, 3), (300, 452, 60, 3),
          (388, 338, 50, 3.9), (138, 482, 50, 3.9), (452, 486, 52, 3.9)],
         [(327, 212, 78, 1), (138, 212, 72, 1), (392, 150, 74, 2), (260, 274, 62, 2), (200, 148, 66, 3), (454, 218, 62, 3),
          (450, 284, 50, 3.9), (300, 120, 50, 3.9), (136, 128, 48, 3.9)]]


def keep(path):
    Path(str(path) + ".import").write_text(KEEP, encoding="utf-8", newline="\n")
    print(path.name, path.stat().st_size // 1024, "KB")


def settle(half):
    """What is left loose in the middle of a hole falls with the rest."""
    for stage in (1, 2, 3, 4):
        count, label, stats, _ = cv2.connectedComponentsWithStats((half.hole > stage).astype(np.uint8), connectivity=4)
        frame = 1 + int(np.argmax(stats[1:, cv2.CC_STAT_AREA]))
        for i in range(1, count):
            if i != frame:
                half.hole[label == i] = stage - half.rng.uniform(.02, .3)


def breakage(name, size, seed, blows):
    web.W, web.H = int(size[0] * web.K), int(size[1] * web.K)
    web.RINGS, web.FALLS = [.17, .33, .50, .74, 1.0], [-.60, -.50, -.16, 1.35, 9]
    half = web.Half(seed)
    for blow in blows:
        half.blow(*blow)
    settle(half)
    path = OUT / f"pit_{name}.webp"
    Image.fromarray(half.map(), "RGBA").save(path, lossless=True, exact=True, quality=80, method=4)
    keep(path)


def photo(name, image, quality):
    path = OUT / f"pit_{name}.webp"
    path.write_bytes(cv2.imencode(".webp", image, [cv2.IMWRITE_WEBP_QUALITY, quality])[1].tobytes())
    keep(path)


def main():
    for p in (0, 1):
        spots = [(x, y - 300) if p == 0 else (588 - x, 303 - y) for x, y, _, _ in HOLES[p]]
        breakage(f"broken_{p}", SHEET[2:], 21 + p, [(x - SHEET[0], y - SHEET[1], r, s) for (x, y), (_, _, r, s) in zip(spots, HOLES[p])])
    breakage("blow", (BLOW, BLOW), 31, [(BLOW / 2, BLOW / 2, 78, 1)])
    if len(sys.argv) < 2:
        return
    source = Path(sys.argv[1])
    day, lamps, high, parts = (cv2.imread(str(source / f"t_{name}.png"), cv2.IMREAD_UNCHANGED) for name in ("dia", "luces", "alto", "piezas"))
    photo("day", day[..., :3], 92)
    photo("lamps", lamps[..., :3], 88)
    photo("high", cv2.cvtColor(np.round(high[..., 2] / 257.0).astype(np.uint8), cv2.COLOR_GRAY2BGR), 101)     # over 100: lossless
    parts = parts[: parts.shape[0] // 2]
    photo("parts", np.dstack([filled(parts), np.maximum(parts[..., 3], 1)]), 92)


if __name__ == "__main__":
    main()
