"""Packs a 3D Kaiba table for the game: python tools/sunken_table_kaiba.py <folder with the Blender output> <table> [sharp]

The folder holds what the Blender script leaves there: s_foto.png (the table alone, from the duel camera), s_alto.png
(height of every point of that photo), s_cenital.png (the table from above), s_ciudad.png (what lies below it) and
malla.npz (the simplified model). With "sharp", what lies below keeps its full size (the Earth, the
stands). Writes game/assets/tables/<table>_*.webp and <table>.glb, read by duel_table_kaiba.gd.
"""
import json
import struct
import sys
from pathlib import Path

import cv2
import numpy as np

OUT = Path(__file__).resolve().parent.parent / "game" / "assets" / "tables"
KEEP = '[remap]\n\nimporter="keep"\n'


def filled(image: np.ndarray) -> np.ndarray:
    """Colour without transparency: what is empty takes the colour of its nearest edge, so no dark halo is left."""
    solid = (image[..., 3:] > 200).astype(np.float32)
    levels = [(image[..., :3].astype(np.float32) * solid, solid)]
    while min(levels[-1][0].shape[:2]) > 2:
        color, weight = levels[-1]
        size = (max(color.shape[1] // 2, 1), max(color.shape[0] // 2, 1))
        levels.append((cv2.resize(color, size, interpolation=cv2.INTER_AREA), cv2.resize(weight, size, interpolation=cv2.INTER_AREA)[..., None]))
    back = levels[-1][0] / np.maximum(levels[-1][1], 1e-4)
    for color, weight in reversed(levels[:-1]):
        back = cv2.resize(back, (color.shape[1], color.shape[0]), interpolation=cv2.INTER_LINEAR)
        back = np.where(weight > 0.02, color / np.maximum(weight, 1e-4), back)
    return np.clip(back + 0.5, 0, 255).astype(np.uint8)


def save(name: str, image: np.ndarray, quality: int) -> None:
    path = OUT / name
    path.write_bytes(cv2.imencode(".webp", image, [cv2.IMWRITE_WEBP_QUALITY, quality])[1].tobytes())
    Path(str(path) + ".import").write_text(KEEP, encoding="utf-8", newline="\n")
    print(name, image.shape, path.stat().st_size // 1024, "KB")


def glb(points: np.ndarray, parts: list[np.ndarray]) -> bytes:
    """One mesh with a surface per part, in table units; the game gives it its own materials."""
    chunks = [points.tobytes()] + [part.astype("<u2").tobytes() for part in parts]
    chunks = [chunk + b"\0" * (-len(chunk) % 4) for chunk in chunks]
    starts = [sum(len(chunk) for chunk in chunks[:i]) for i in range(len(chunks))]
    scene = {
        "asset": {"version": "2.0"}, "scene": 0, "scenes": [{"nodes": [0]}], "nodes": [{"mesh": 0, "name": "table"}],
        "meshes": [{"primitives": [{"attributes": {"POSITION": 0}, "indices": i + 1} for i in range(len(parts))]}],
        "buffers": [{"byteLength": sum(map(len, chunks))}],
        "bufferViews": [{"buffer": 0, "byteOffset": start, "byteLength": len(chunk)} for start, chunk in zip(starts, chunks)],
        "accessors": [{"bufferView": 0, "componentType": 5126, "count": len(points), "type": "VEC3",
                       "min": points.min(0).tolist(), "max": points.max(0).tolist()}]
        + [{"bufferView": i + 1, "componentType": 5123, "count": int(part.size), "type": "SCALAR"} for i, part in enumerate(parts)],
    }
    head = json.dumps(scene, separators=(",", ":")).encode()
    head += b" " * (-len(head) % 4)
    body = b"".join(chunks)
    total = 12 + 8 + len(head) + 8 + len(body)
    return struct.pack("<III", 0x46546C67, 2, total) + struct.pack("<II", len(head), 0x4E4F534A) + head + struct.pack("<II", len(body), 0x004E4942) + body


def main() -> None:
    source, table = Path(sys.argv[1]), sys.argv[2]
    OUT.mkdir(parents=True, exist_ok=True)
    shot = cv2.imread(str(source / "s_foto.png"), cv2.IMREAD_UNCHANGED)
    save(f"{table}_shot.webp", filled(shot), 92)
    # From above it is also the flat image some effects cut pieces from: glass half clear, nothing outside.
    above = cv2.imread(str(source / "s_cenital.png"), cv2.IMREAD_UNCHANGED)
    alpha = np.where(above[..., 3] > 235, 255, np.where(above[..., 3] > 200, 130, 0)).astype(np.uint8)
    save(f"{table}_above.webp", np.dstack([filled(above), np.maximum(alpha, 1)]), 90)
    high = cv2.imread(str(source / "s_alto.png"), cv2.IMREAD_UNCHANGED)[..., 2].astype(np.float32) / 257
    high = cv2.resize(np.round(high).astype(np.uint8), (high.shape[1] // 2, high.shape[0] // 2), interpolation=cv2.INTER_NEAREST)
    save(f"{table}_high.webp", cv2.cvtColor(high, cv2.COLOR_GRAY2BGR), 101)     # over 100: lossless
    # Out of focus, so half the size is usually enough: what matters is the table.
    town = cv2.imread(str(source / "s_ciudad.png"))[..., :3]
    if sys.argv[3:] != ["sharp"]:
        town = cv2.GaussianBlur(cv2.resize(town, None, fx=0.5, fy=0.5, interpolation=cv2.INTER_AREA), (0, 0), 0.8)
    save(f"{table}_town.webp", town, 90)
    mesh = np.load(source / "malla.npz")
    points, corners, kind = (np.round(mesh["v"] * 8) / 8).astype("<f4"), mesh["i"].reshape(-1, 3), mesh["k"]
    glass = kind[corners[:, 0]] == 1
    path = OUT / f"{table}.glb"
    path.write_bytes(glb(points, [corners[~glass], corners[glass]]))
    Path(str(path) + ".import").write_text(KEEP, encoding="utf-8", newline="\n")
    print(path.name, len(points), "points", len(corners), "triangles", path.stat().st_size // 1024, "KB")


if __name__ == "__main__":
    main()
