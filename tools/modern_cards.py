"""Genera el paquete "cartas-modernas": las cartas del juego con sus imagenes actuales.

Cada usuario lo crea en su equipo: las imagenes son de Konami y no forman parte del proyecto. Se
descargan de YGOPRODeck por el codigo o el nombre de cada carta y no se toca ningun
recurso importado. El resultado es un pack normal de PoC Data/packs (docs/CUSTOM_PACKS.md) que se
activa en Configuracion > Cartas.

    python tools/modern_cards.py <PoC Data/resources> <PoC Data/packs>

Si se interrumpe, al repetirlo sigue por las que falten. Necesita Pillow y curl.
"""
import io
import json
import os
import shutil
import subprocess
import sys
import time
import urllib.parse
from pathlib import Path

from PIL import Image, ImageOps

PACK_ID = "cartas-modernas"
SOURCE = "https://images.ygoprodeck.com/images/cards/%d.jpg"
SEARCH = "https://db.ygoprodeck.com/api/v7/cardinfo.php?name="
CARD_SCALE = 3
# A mas tamaño se verian dentadas en la bolsa de cartas, que las dibuja al 70 % y sin mipmaps.
MINI_SCALE = 2
ATTEMPTS = 4
PAUSE = 0.15   # el servidor pide no pasar de 20 descargas por segundo


def find_curl():
    """curl viene con Windows 10, macOS y casi todo Linux, y aguanta mejor las conexiones cortadas."""
    windows = Path(os.environ.get("SystemRoot", "C:/Windows")) / "System32/curl.exe"
    found = str(windows) if windows.exists() else shutil.which("curl")
    if not found:
        raise SystemExit("Hace falta curl para descargar las cartas.")
    return found


def fetch(url, missing):
    """Contenido de la direccion, o None si responde con el codigo `missing`."""
    for attempt in range(ATTEMPTS):
        result = subprocess.run([find_curl(), "-sS", "-m", "60", "--retry", "5", "--retry-max-time", "60", "--retry-all-errors",
            "-w", "%{stderr}%{http_code}", url], stdin=subprocess.DEVNULL, capture_output=True)
        status = result.stderr.decode("ascii", "replace")[-3:]
        if status == missing:
            return None
        if status in ("403", "429"):
            raise SystemExit("El servidor ha rechazado la descarga (%s); prueba mas tarde." % status)
        if result.returncode == 0 and status == "200":
            return result.stdout
        time.sleep(2 * attempt)
    raise SystemExit("Sin conexion con el servidor; repite la orden para continuar.")


def picture_of(code):
    data = fetch(SOURCE % code, "404")
    return None if data is None else Image.open(io.BytesIO(data)).convert("RGB")


def difference(one, other):
    """Distancia entre las ilustraciones de dos cartas, sin contar brillo ni contraste."""
    values = []
    for picture in (one, other):
        art = ImageOps.equalize(picture.convert("L").resize((200, 290)).crop((28, 60, 172, 204)).resize((32, 32)))
        values.append(art.tobytes())
    return sum(abs(a - b) for a, b in zip(*values))


def download(card, original):
    """Imagen de la carta, o None si no la hay. El juego no trae el codigo de algunas cartas
    (ffffffff) o trae el de una promocion que ya no existe: esas se buscan por su nombre y, si
    tienen varias ilustraciones, se toma la mas parecida a la del juego."""
    code = str(card.get("password", ""))
    picture = picture_of(int(code)) if code.isdigit() else None
    if picture is not None:
        return picture
    found = fetch(SEARCH + urllib.parse.quote(card["names"]["eng"].strip()), "400")
    if found is None:
        return None
    versions = [picture_of(image["id"]) for image in json.loads(found)["data"][0]["card_images"]]
    versions = [version for version in versions if version is not None]
    return min(versions, key=lambda version: difference(version, original), default=None)


def save(picture, resources, target, folder, stem, scale):
    original = next((resources / "common" / folder).glob(stem + ".*"))
    width, height = Image.open(original).size
    output = target / "common" / folder / (stem + ".webp")
    output.parent.mkdir(parents=True, exist_ok=True)
    partial = output.with_suffix(".part")
    picture.resize((width * scale, height * scale), Image.LANCZOS).save(partial, "WEBP", quality=92, method=4)
    partial.replace(output)


def build(resources, packs):
    target = packs / PACK_ID
    cards = json.loads((resources / "common/db/cards.json").read_text(encoding="utf-8"))
    cards = cards.get("cards", cards) if isinstance(cards, dict) else cards
    cards = [card for card in (cards.values() if isinstance(cards, dict) else cards) if card.get("image")]
    done, kept = 0, []
    for number, card in enumerate(cards, 1):
        stem = Path(card["image"]).stem.lower()
        # La miniatura se guarda la ultima: si existe, la carta esta completa.
        if not (target / "common/mini" / (stem + ".webp")).exists():
            original = next((resources / "common/card").glob(stem + ".*"))
            picture = download(card, Image.open(original))
            if picture is None:
                kept.append(card["names"]["eng"].strip())
                continue
            save(picture, resources, target, "card", stem, CARD_SCALE)
            save(picture, resources, target, "mini", stem, MINI_SCALE)
            time.sleep(PAUSE)
        done += 1
        if number % 25 == 0:
            print("%d/%d" % (number, len(cards)), flush=True)
    meta = {"name": "Cartas modernas", "author": "tools/modern_cards.py", "version": "1", "logical_size": "original"}
    target.mkdir(parents=True, exist_ok=True)
    (target / "pack.json").write_text(json.dumps(meta, indent=2), encoding="utf-8")
    return done, kept


if __name__ == "__main__":
    if len(sys.argv) != 3:
        sys.exit(__doc__)
    total, missing = build(Path(sys.argv[1]), Path(sys.argv[2]))
    print(total, "cartas modernas")
    if missing:
        print("Siguen con la imagen original:", ", ".join(missing))
