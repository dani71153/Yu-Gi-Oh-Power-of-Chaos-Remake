"""Genera el paquete "menus-hd": los menus originales ampliados y con los bordes afilados.

Parte de los recursos ya importados por cada usuario y no los modifica; el resultado es un pack
normal de PoC Data/packs (docs/CUSTOM_PACKS.md) que se activa en Configuracion > Texturas.

    python tools/hd_textures.py <PoC Data/resources> <PoC Data/packs> [yugi | kaiba]

Con el nombre de un juego solo rehace sus imagenes y deja el resto del pack como estaba.

Necesita numpy, opencv-python y Pillow.
"""
import json
import sys
from pathlib import Path

import cv2
import numpy as np
from PIL import Image

import hd_labels

PACK_ID = "menus-hd"
SCALE = 3
PAD = 12
# El logo del selector se dibuja reducido desde su imagen, la onda del clic la calcula un shader y
# las lineas miden un pixel: ampliarlos no aporta nada.
GROUPS = [
    ("yugi/title", {"yugi_logo"}),
    ("yugi/deck_c", {"line_x", "line_y"}),
    ("common/cursor", {"cursor_pow"}),
    ("yugi/list", {"null", "pap_line"}),
    # El fondo de los cuadros perderia el grano de la piedra; el agua y los reflejos se mueven.
    ("yugi/duel/dialog", {"back", "mask"}),
    ("yugi/duel/list", set()),
    ("yugi/duel/list_icon", set()),
    ("yugi/duel/phase", set()),
    ("yugi/duel/phase_name", set()),
    # Las cifras de 8 a 12 pixeles se confunden al afilarlas (el 8 parece un 6).
    ("yugi/duel/font", {"duel_fontl", "duel_fontm", "duel_fontm_b", "duel_fontm_k", "duel_fontm_r", "duel_fontm_y", "duel_fonts"}),
    ("yugi/duel/life", {"lp_water", "lp_water2"}),
    ("yugi/duel/detail", {"line"}),
    ("yugi/duel/help", set()),
    ("yugi/duel/match", set()),
    ("yugi/duel/get", {"card_new_hikari", "card_new_rain", "you_get_ref1", "you_get_ref2"}),
    # Kaiba: los titulos de la demo no se ven y los logos de Konami ya vienen grandes.
    ("kaiba/title", {"title_ke", "title_kg", "#jpn_logo", "#konami"}),
    ("kaiba/deck_c", {"line_x", "line_y"}),
    ("kaiba/list", {"null"}),
    ("kaiba/tutorial", {"null"}),
    ("kaiba/duel/dialog", {"null"}),
    ("kaiba/duel/list", set()),
    ("kaiba/duel/list_icon", set()),
    ("kaiba/duel/phase", {"ph_mask"}),
    ("kaiba/duel/phase_name", set()),
    ("kaiba/duel/font", {"duel_fontl", "duel_fontm", "duel_fontm_b", "duel_fontm_k", "duel_fontm_r", "duel_fontm_y", "duel_fonts"}),
    ("kaiba/duel/life", set()),
    ("kaiba/duel/detail", {"line"}),
    ("kaiba/duel/help", set()),
    ("kaiba/duel/match", set()),
    ("kaiba/duel/get", {"card_new_hikari", "card_new_rain", "you_get_ref1", "you_get_ref2"}),
]
# Fondos tejidos: su trama tiene tanto contraste como un dibujo y no debe afilarse.
WOVEN = {"kabegami_c", "kabegami_c_2"}
# Ventanas con pixeles sueltos del verde clave; en otras imagenes ese verde es un color del dibujo.
KEYED = {"win_mid"}


def shock(image, sigma, steps, blend):
    """Filtro de choque coherente: contrae la transicion de cada borde siguiendo su direccion."""
    for _ in range(steps):
        gray = cv2.cvtColor(image, cv2.COLOR_BGR2GRAY)
        eigen = cv2.cornerEigenValsAndVecs(gray, int(sigma * 2) | 1, 3).reshape(*gray.shape, 3, 2)
        x, y = eigen[:, :, 1, 0], eigen[:, :, 1, 1]
        smooth = cv2.GaussianBlur(gray, (0, 0), sigma)
        gxx = cv2.Sobel(smooth, cv2.CV_32F, 2, 0, ksize=5)
        gxy = cv2.Sobel(smooth, cv2.CV_32F, 1, 1, ksize=5)
        gyy = cv2.Sobel(smooth, cv2.CV_32F, 0, 2, ksize=5)
        bright = x * x * gxx + 2 * x * y * gxy + y * y * gyy < 0
        target = cv2.erode(image, None)
        target[bright] = cv2.dilate(image, None)[bright]
        image = (image * (1 - blend) + target * blend).astype(np.uint8)
    return image


def unsharp(image, sigma, amount):
    return cv2.addWeighted(image, 1 + amount, cv2.GaussianBlur(image, (0, 0), sigma), -amount, 0)


def undither(image):
    """Quita el ajedrezado de un pixel de los botones guardados con pocos colores."""
    kernel = np.outer([1, -2, 1], [1, -2, 1]).astype(np.float32) / 16
    checker = cv2.filter2D(image.astype(np.float32), -1, kernel, borderType=cv2.BORDER_REPLICATE)
    return (image - checker).clip(0, 255).astype(np.uint8)


def enlarge(picture, scale=SCALE, woven=False, keyed=False):
    pixels = np.array(picture.convert("RGBA"))
    if keyed:
        pixels[(pixels[..., 0] == 0) & (pixels[..., 1] > 225) & (pixels[..., 2] == 0), 3] = 0
    color, alpha = pixels[..., 2::-1].copy(), pixels[..., 3]
    empty = (alpha == 0).astype(np.uint8)
    if empty.any() and not empty.all():
        color = cv2.inpaint(color, empty, 3, cv2.INPAINT_TELEA)  # sin restos del color clave
    color = cv2.copyMakeBorder(color, PAD, PAD, PAD, PAD, cv2.BORDER_REPLICATE)
    color = undither(color)
    k = scale / 4
    crisp = cv2.resize(color, None, fx=scale, fy=scale, interpolation=cv2.INTER_LANCZOS4)
    crisp = cv2.GaussianBlur(shock(crisp, 2.2 * k, 4 if k >= 1 else 3, 0.5), (0, 0), 0.7 * k)
    crisp = unsharp(crisp, 3 * k, 0.15)
    texture = cv2.resize(cv2.bilateralFilter(color, 5, 22, 1.6), None, fx=scale, fy=scale, interpolation=cv2.INTER_CUBIC)
    texture = unsharp(texture, 2.5 * k, 0.15 if woven else 0.5)
    # Solo se afilan los bordes marcados (letras y marcos); papiro y piedra conservan su textura.
    gray = cv2.cvtColor(cv2.GaussianBlur(texture, (0, 0), 3 * k), cv2.COLOR_BGR2GRAY).astype(np.float32)
    edge = np.hypot(cv2.Sobel(gray, cv2.CV_32F, 1, 0), cv2.Sobel(gray, cv2.CV_32F, 0, 1)) * k
    weight = np.clip((edge - (34 if woven else 14)) / 26, 0, 1)
    weight = cv2.GaussianBlur(cv2.dilate(weight, np.ones((5, 5))), (0, 0), 2.5 * k)[..., None]
    result = (crisp * weight + texture * (1 - weight)).clip(0, 255).astype(np.uint8)
    result = result[PAD * scale:-PAD * scale, PAD * scale:-PAD * scale]
    if alpha.min() == 255:
        return Image.fromarray(result[..., ::-1])
    if set(np.unique(alpha)) <= {0, 255}:
        soft = cv2.resize(cv2.GaussianBlur(alpha, (0, 0), 0.6), None, fx=scale, fy=scale, interpolation=cv2.INTER_CUBIC)
        alpha = np.clip((soft.astype(np.float32) - 128) * 3 + 128, 0, 255).astype(np.uint8)
    else:
        alpha = cv2.resize(alpha, None, fx=scale, fy=scale, interpolation=cv2.INTER_CUBIC)
    return Image.fromarray(np.dstack([result[..., ::-1], alpha]))


def card_thumbnails(resources, target):
    """Miniaturas al doble, reducidas desde la carta completa: es detalle real, no ampliado.

    A x3 se verian dentadas en la bolsa de cartas, que las dibuja al 70 % y sin mipmaps.
    """
    count = 0
    (target / "common/mini").mkdir(parents=True, exist_ok=True)
    for source in sorted((resources / "common/mini").iterdir()):
        full = next(iter((resources / "common/card").glob(source.stem + ".*")), None)
        if source.suffix.lower() not in (".webp", ".png") or full is None:
            continue
        width, height = Image.open(source).size
        card = Image.open(full).convert("RGB").resize((width * 2, height * 2), Image.LANCZOS)
        card.save(target / "common/mini" / (source.stem + ".webp"), quality=95, method=4)
        count += 1
    return count


def build(resources, packs, game=""):
    target = packs / PACK_ID
    count = card_thumbnails(resources, target) if not game else 0
    for folder, skipped in GROUPS:
        if not folder.startswith(game):
            continue
        for source in sorted((resources / folder).rglob("*")):
            if source.suffix.lower() not in (".webp", ".png") or source.stem in skipped or source.stem.endswith("_mask"):
                continue
            output = (target / source.relative_to(resources)).with_suffix(".webp")
            output.parent.mkdir(parents=True, exist_ok=True)
            picture = Image.open(source)
            name = source.relative_to(resources).with_suffix("").as_posix()
            big = hd_labels.redraw(name, picture, SCALE, undither, enlarge) or enlarge(picture, woven=source.stem in WOVEN, keyed=source.stem in KEYED)
            big.save(output, quality=93, method=4)
            count += 1
    # logical_size: el juego sigue midiendo estas imagenes con el tamaño del original.
    meta = {"name": "Menus HD", "author": "tools/hd_textures.py", "version": "6", "logical_size": "original"}
    (target / "pack.json").write_text(json.dumps(meta, indent=2), encoding="utf-8")
    return count


if __name__ == "__main__":
    if len(sys.argv) not in (3, 4):
        sys.exit(__doc__)
    print(build(Path(sys.argv[1]), Path(sys.argv[2]), *sys.argv[3:]), "imagenes")
