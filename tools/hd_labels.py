"""Rotulos del constructor de decks escritos de nuevo a alta resolucion.

Sus letras miden 18 pixeles y tienen trazos de uno o dos: ampliarlas solo agranda los cortes. La
letra original es una Palatino estrechada, asi que se borra el texto y se escribe otra vez en el
mismo sitio. Las medidas estan en pixeles del original. Solo en español; sin Palatino instalada
las imagenes se amplian como las demas.
"""
from typing import NamedTuple

import cv2
import numpy as np
from PIL import Image, ImageDraw, ImageFont

FONT = "pala.ttf"
DETAIL = 4  # el texto se dibuja a mas resolucion que la salida y luego se reduce


class Label(NamedTuple):
    words: tuple          # (texto, izquierda, derecha)
    height: float         # alto de las mayusculas
    base: float
    panel: tuple = ()     # fondo del boton (x0, y0, x1, y1); vacio en los titulos dorados
    strength: float = 1   # opacidad: el boton pulsado casi borra el texto


def _back(x, y, strength=1):
    return Label((("ATRÁS", x + 16.3, x + 77.3),), 22, y + 33.2, (x + 15, y + 4, x + 80, y + 33), strength)


def _button(text, left, right, base, strength=1):
    return Label(((text, left, right),), 17.5, base, (int(left) - 1, int(base) - 18, int(right) + 2, int(base) + 2), strength)


_DECK = "yugi/deck_c/"
LABELS = {
    _DECK + "kabegami/kabegami_l_s": (
        Label((("Construcción", 21.7, 124.5), ("de", 128.75, 147), ("Deck", 150.5, 189.2)), 22.75, 39.3),
        _button("EXPORTAR", 23.8, 85.45, 80.85),
        _button("IMPORTAR", 127.8, 189.2, 80.85),
        _back(60, 553),
    ),
    _DECK + "card_koukan/kabegami_l_s": (
        Label((("Intercambiar", 32.2, 128), ("cartas", 133.2, 178.3)), 27, 59.2),
        _back(60, 553),
    ),
    _DECK + "kabegami/export_1_s": (_button("EXPORTAR", 16.8, 78.45, 21.85),),
    _DECK + "kabegami/import_1_s": (_button("IMPORTAR", 15.8, 77.2, 21.85),),
    _DECK + "kabegami/back_1_s": (_back(0, 0),),
    _DECK + "kabegami/back_2_s": (_back(0, 0, 0.5),),
}


def _font():
    try:
        return ImageFont.truetype(FONT, 400)
    except OSError:
        return None


def _mask(font, label, shape, scale, stroke=0):
    """Cobertura del texto de 0 a 1, con cada palabra estirada a sus medidas."""
    pad = 40
    cap = -font.getbbox("E", anchor="ls")[1]
    result = np.zeros((shape[0] * scale, shape[1] * scale), np.float32)
    for text, left, right in label.words:
        box = font.getbbox(text, anchor="ls")
        glyphs = Image.new("L", (box[2] - box[0] + 2 * pad, box[3] - box[1] + 2 * pad))
        ImageDraw.Draw(glyphs).text((pad - box[0], pad - box[1]), text, font=font, fill=255, anchor="ls", stroke_width=stroke)
        sx = (right - left) * scale / (box[2] - box[0])
        sy = label.height * scale / cap
        place = np.float32([[sx, 0, left * scale - pad * sx], [0, sy, label.base * scale - (pad - box[1]) * sy]])
        soft = cv2.GaussianBlur(np.asarray(glyphs), (0, 0), max(0.1, 0.35 / min(sx, sy)))
        result = np.maximum(result, cv2.warpAffine(soft, place, result.shape[::-1]).astype(np.float32) / 255)
    return result


def _erase_button(color, mask, panel):
    """Rellena las letras solo con el color de la piedra del propio boton."""
    x0, y0, x1, y1 = panel
    area = np.s_[y0:y1, x0:x1]
    stone = color[area].astype(np.float32)
    light = stone.mean(2)
    weight = ((mask[area] < 0.1) & (light > np.percentile(light, 25))).astype(np.float32) + 1e-4

    def blur(values):
        return cv2.GaussianBlur(values, (0, 0), 6, borderType=cv2.BORDER_REFLECT)

    fill = blur(stone * weight[..., None]) / blur(weight)[..., None]
    across = np.arange(x1 - x0) + 1
    amount = np.minimum(1, np.minimum(across, across[::-1]) / 6)[None, :, None]
    letters = cv2.GaussianBlur((mask[area] > 0.05).astype(np.float32), (0, 0), 0.8)[..., None] * 1.6
    amount = np.maximum(amount, letters).clip(0, 1)
    color[area] = (stone * (1 - amount) + fill * amount).clip(0, 255)


def _smooth_button(image, panel, scale):
    """Quita las manchas de la ampliacion y deja un grano fino."""
    x0, y0, x1, y1 = (round(v * scale) for v in panel)
    area = np.s_[y0:y1, x0:x1]
    stone = image[area]
    grain = cv2.GaussianBlur(np.random.default_rng(1).normal(0, 1, stone.shape[:2]).astype(np.float32), (0, 0), 1.6)
    smooth = cv2.GaussianBlur(stone, (0, 0), 4) + grain[..., None] * 14
    edge = 9
    inner = np.zeros(stone.shape[:2], np.float32)
    inner[edge:-edge, edge:-edge] = 1
    inner = cv2.GaussianBlur(inner, (0, 0), edge / 2)[..., None]
    image[area] = stone * (1 - inner) + smooth * inner


def _write(image, font, label, shape, scale):
    mask = _mask(font, label, shape, scale * DETAIL, 3 if label.panel else 0)

    def moved(offset):
        return cv2.warpAffine(mask, np.float32([[1, 0, offset], [0, 1, offset]]), mask.shape[::-1])

    def paint(under, rgb, cover, opacity=1.0, blur=0.0):
        if blur:
            cover = cv2.GaussianBlur(cover, (0, 0), blur)
        cover = cv2.resize(cover, None, fx=1 / DETAIL, fy=1 / DETAIL, interpolation=cv2.INTER_AREA)
        cover = cover[..., None].clip(0, 1) * opacity
        return under * (1 - cover) + np.asarray(rgb, np.float32) * cover

    bevel = (mask - moved(5)).clip(0, 1)
    if label.panel:  # grabado en la piedra
        result = paint(image, (255, 236, 120), moved(11), 0.75, 2)
        result = paint(result, (52, 26, 4), mask)
        result = paint(result, (14, 5, 0), bevel, 0.8, 1.5)
    else:  # letras doradas en relieve
        result = paint(image, (8, 4, 0), moved(12), 0.9, 9)
        result = paint(result, (96, 66, 8), moved(3))
        result = paint(result, (226, 186, 48), mask)
        result = paint(result, (255, 246, 128), bevel, 0.85, 1.5)
    return image * (1 - label.strength) + result * label.strength


def redraw(name, picture, scale, undither, enlarge):
    """Imagen ampliada con los rotulos escritos de nuevo, o None si `name` no lleva ninguno."""
    labels = LABELS.get(name)
    font = _font() if labels else None
    if font is None:
        return None
    color = undither(np.array(picture.convert("RGB")))
    shape = color.shape[:2]
    for label in labels:
        mask = cv2.resize(_mask(font, label, shape, 2, 8), shape[::-1], interpolation=cv2.INTER_AREA)
        if label.panel:
            _erase_button(color, mask, label.panel)
        else:
            hole = cv2.dilate((mask > 0.06).astype(np.uint8), np.ones((3, 3)), iterations=2)
            color = cv2.inpaint(color, hole, 3, cv2.INPAINT_TELEA)
    image = np.asarray(enlarge(Image.fromarray(color), scale).convert("RGB"), np.float32).copy()
    for label in labels:
        if label.panel:
            _smooth_button(image, label.panel, scale)
        image = _write(image, font, label, shape, scale)
    return Image.fromarray(image.clip(0, 255).astype(np.uint8))
