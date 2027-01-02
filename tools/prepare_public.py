"""Build a new source-only publication directory without copying Git history."""
from __future__ import annotations

import argparse
import hashlib
import json
from pathlib import Path
import shutil
import zipfile

ROOT = Path(__file__).resolve().parents[1]
PROJECT_LICENSE_FILES = {"LICENSES/Apache-2.0.txt", "NOTICE"}
TOP = PROJECT_LICENSE_FILES | {"docs/ANDROID_UPDATES.md", "docs/PRIVACY.md","RELEASE_NOTES.md", "README.md", "README.es.md", "THIRD_PARTY_NOTICES.md", ".gitattributes", "docs/LAUNCHER_SETTINGS.md", "docs/TRAMPAS_DE_LA_CPU.md", "docs/CARD_TRANSLATIONS.md", "docs/CUSTOM_PACKS.md", "game/translations/spanish-card-catalog.json"}
TOOL_TOP = {"tools/pyproject.toml", "tools/hd_textures.py", "tools/hd_labels.py", "tools/modern_cards.py", "tools/modern_fields.py", "tools/modern_fields_kaiba.py", "tools/field_decks_kaiba.py", "tools/duel_panel_kaiba.py", "tools/duel_menu_kaiba.py", "tools/shop_kaiba.py", "tools/rival_cases_kaiba.py", "tools/sunken_table_kaiba.py", "tools/table_pit_kaiba.py", "tools/panel_icons.py", "tools/field_damage.py", "tools/field_damage_kaiba.py", "tools/field_damage_kaiba.gd", "tools/prepare_public.py", "tools/build_windows.py", "tools/importer_entry.py", "tools/trace_logo_contours.py",
            "tools/tests/test_public_import.py", "tools/tests/test_media_import.py",
            "tools/tests/test_compact_import.py", "tools/configure_android_builder.py", "tools/tests/test_android_builder.py", "tools/tests/test_android_toolchain.py", "tools/tests/test_updater.py", "tools/tests/test_card_translations.py", "tools/tests/test_reviewed_card_pack.py",
            "tools/prepare_android_public.py", "tools/public_android/README.md", "tools/public_android/README.es.md",
            ".github/workflows/build-windows.yml", "game/export_presets.cfg",
            # CI builds the APK from the Android snapshot of this same tree (build_android.py).
            "tools/build_android.py", "tools/android/build_apk.py", "tools/android/pack_data.gd", "tools/android/DriveAuthorization.java",
            "game/tests/android_bundle_test.gd", "game/tests/android_engine_bundle_test.gd",
            "game/assets/icons/launcher-adaptive-foreground.svg", "game/assets/icons/launcher-adaptive-background.svg",
            "game/assets/icons/launcher-adaptive-monochrome.svg"}
OWN_ASSETS = {"game/assets/music/launcher_theme.mp3",
              "game/assets/backgrounds/yugi_duel.jpg",
              "game/assets/backgrounds/joey_duel.png",
              "game/assets/backgrounds/kaiba_duel.png"}
# Drawn by tools/modern_fields.py; the .import files tell Godot to export them untouched.
OWN_ASSETS |= {f"game/assets/fields/{style}_{terrain}.webp{suffix}" for style in ("egyptian", "clean")
               for terrain in ("normal", "mori", "kouya", "yama", "sougen", "umi", "yami") for suffix in ("", ".import")}
# The centre of each table without the carved eye, for duel_millennium_eye.gd (same script).
OWN_ASSETS |= {f"game/assets/fields/bare_{style}_{terrain}.webp{suffix}" for style in ("egyptian", "clean")
               for terrain in ("normal", "mori", "kouya", "yama", "sougen", "umi", "yami") for suffix in ("", ".import")}
# Drawn by tools/modern_fields_kaiba.py, exported the same way.
OWN_ASSETS |= {f"game/assets/fields/{name}.webp{suffix}" for suffix in ("", ".import")
               for name in [f"{table}_{part}" for table in ("arena", "torre", "virtual", "orbital", "cubo", "steel") for part in ("normal", "frame", "deck")]
               + [f"floor_{t}" for t in ("mori", "kouya", "yama", "sougen", "umi", "yami", "sanctu", "gaia", "water", "burn", "desert", "shine", "dark")]}
# Drawn by tools/panel_icons.py, exported the same way.
OWN_ASSETS |= {f"game/assets/panel/{name}.webp{suffix}" for suffix in ("", ".import")
               for name in ["atk", "def", "star"] + [f"type_{n:02d}" for n in range(1, 21)]
               + [f"attr_{a}" for a in ("light", "dark", "water", "fire", "earth", "wind", "spell", "trap")]}
# Drawn by tools/duel_panel_kaiba.py, exported the same way.
OWN_ASSETS |= {f"game/assets/panel/kaiba_{name}.webp{suffix}" for suffix in ("", ".import")
               for name in ("classic", "classic_life", "hologram", "hologram_life", "quantum", "quantum_life", "digits", "phase_capsule", "phase_rail", "phase_track")}
# Drawn by tools/duel_menu_kaiba.py, exported the same way.
OWN_ASSETS |= {f"game/assets/panel/kaiba_menu_{name}.webp{suffix}" for suffix in ("", ".import")
               for name in ("window", "console", "reactor", "visor", "bus", "parts")}
# Drawn by tools/field_damage.py, exported the same way.
OWN_ASSETS |= {f"game/assets/damage/{name}.webp{suffix}" for suffix in ("", ".import")
               for name in ["smoke", "marks_0", "marks_1"] + [f"{m}_{t}" for m in ("cracks", "slabs", "glow", "haze") for t in ("0", "1", "hit")]}
# Drawn by tools/field_damage_kaiba.py and tools/field_damage_kaiba.gd.
OWN_ASSETS |= {f"game/assets/damage/kaiba_{name}.webp{suffix}" for suffix in ("", ".import")
               for name in ("broken_0", "broken_1", "gash", "under", "lights", "fan", "fans")}
# Machinery under Kaiba's 3D tables: our own Blender renders and break maps, packed by tools/table_pit_kaiba.py.
OWN_ASSETS |= {f"game/assets/damage/pit_{name}.webp{suffix}" for suffix in ("", ".import")
               for name in ("broken_0", "broken_1", "blow", "day", "lamps", "high", "parts")}
# Modelled in Blender from Blender's CC0 human base mesh and CC0 Poly Haven textures, exported the same way.
OWN_ASSETS |= {f"game/assets/models/{name}{part}{suffix}" for suffix in ("", ".import") for name in ("mystic_horseman", "rabid_horseman", "battle_ox")
               for part in (".glb", "_color.webp", "_relief.jpg")}
# Kaiba's field landscapes: our own Blender renders, height maps, and wave and cloud sheets.
OWN_ASSETS |= {f"game/assets/relief/{name}.webp{suffix}" for suffix in ("", ".import")
               for name in ["waves", "clouds", "city"] + [t + m for t in ("umi", "water", "sougen", "gaia", "burn", "kouya", "yama", "yami", "dark", "shine", "desert") for m in ("", "_map")]}
# Kaiba's card shop, drawn by tools/shop_kaiba.py.
OWN_ASSETS |= {f"game/assets/shop/{name}.webp{suffix}" for suffix in ("", ".import")
               for name in ("case", "chips", "deck", "list", "panel_ask", "panel_decks", "panel_loss", "panel_reward", "parts", "print_head", "print_rail", "vault")}
# Kaiba's rival decks, drawn by tools/rival_cases_kaiba.py.
OWN_ASSETS |= {f"game/assets/cases/{name}.webp{suffix}" for suffix in ("", ".import")
               for name in ("lid", "lid_out", "parts", "room", "wall")}
# Kaiba's 3D tables: our own Blender models and renders, packed by tools/sunken_table_kaiba.py.
OWN_ASSETS |= {f"game/assets/tables/{table}{part}{suffix}" for suffix in ("", ".import") for table in ("arena", "torre", "virtual", "orbital", "cubo", "steel")
               for part in (".glb", "_shot.webp", "_above.webp", "_high.webp", "_town.webp")}
LAUNCHER_ART = {
    "game/assets/icons/launcher.svg",
    "game/assets/icons/launcher.ico",
    "game/assets/fonts/CinzelDecorative-Bold.ttf",
    "game/assets/icons/egypt/ankh.svg",
    "game/assets/icons/egypt/anubis.svg",
    "game/assets/icons/egypt/djed-pillar.svg",
    "game/assets/icons/egypt/eye-of-horus.svg",
    "game/assets/icons/egypt/gold-scarab.svg",
    "game/assets/icons/egypt/great-pyramid.svg",
    "game/assets/icons/egypt/horus.svg",
}
README_SCREENSHOTS = {"docs/images/launcher-library-en.png", "docs/images/launcher-import-en.png", "docs/images/duel-fields.png",
                      "docs/images/settings-effects-en.png", "docs/images/settings-effects-es.png",
                      "docs/images/duel-table.jpg", "docs/images/logo.webp", "docs/images/views-en.jpg", "docs/images/views-es.jpg", "docs/images/tables-en.jpg",
                      "docs/images/tables-es.jpg", "docs/images/windows-en.jpg", "docs/images/windows-es.jpg",
                      "docs/images/duel-fields-clean.jpg", "docs/images/cameras-en.jpg", "docs/images/cameras-es.jpg",
                      "docs/images/hd-menus.jpg", "docs/images/hd-cards.jpg",
                      "docs/images/effect-fusion.webp",
                      "docs/images/effect-tribute.webp", "docs/images/effect-mirror-force.webp",
                      "docs/images/effect-raigeki.webp", "docs/images/effect-swords.webp",
                      "docs/images/effect-change-of-heart.webp", "docs/images/attack-blue-eyes.webp",
                      "docs/images/attack-dark-magician.webp", "docs/images/attack-graveyard-light.webp"} | {
    f"docs/images/effect-{name}.webp" for name in ("exodia", "kuriboh", "reaper", "armed-ninja", "trap-master",
                                                  "stern-mystic", "man-eater-bug", "hane-hane", "wall-of-illusion")} | {
    f"docs/images/kaiba-{name}" for name in ("logo.webp", "duel.jpg", "tables.jpg", "fields.jpg", "windows-en.jpg", "windows-es.jpg", "attack-blue-eyes.webp",
                                             "attack-battle-ox.webp", "mirror-force.webp", "table-break.webp")}


def allowed(relative: Path) -> bool:
    path = relative.as_posix()
    if path in TOP or path in TOOL_TOP or path in OWN_ASSETS or path in LAUNCHER_ART or path in README_SCREENSHOTS:
        return True
    if path == "game/share_smoke.gd":
        return False
    if path.startswith("game/"):
        if any(part in {".godot", "assets", "tests", "artifacts", "temp", "scenarios"} for part in relative.parts):
            return False
        return relative.suffix in {".gd", ".tscn", ".godot", ".gdshader", ".gdshaderinc"}
    if path.startswith("tools/pocx/") and len(relative.parts) == 3:
        return relative.suffix == ".py" or relative.name == "color_key_overrides.json"
    return False


def prepare(output: Path) -> dict:
    output = output.resolve()
    if output == ROOT or output.is_relative_to(ROOT):
        raise ValueError("El destino debe estar fuera del repositorio privado")
    if output.exists():
        raise ValueError("El destino debe ser nuevo; no se sobrescriben archivos")
    selected = sorted(p for p in ROOT.rglob("*") if p.is_file() and allowed(p.relative_to(ROOT)))
    # Reject links before copying to avoid following private content outside this tree.
    for source in selected:
        if source.is_symlink() or not source.resolve().is_relative_to(ROOT):
            raise ValueError(f"Enlace no permitido: {source.relative_to(ROOT)}")
        if source.relative_to(ROOT).as_posix() not in OWN_ASSETS | LAUNCHER_ART | README_SCREENSHOTS:
            source.read_text(encoding="utf-8-sig") # source text or explicitly approved own assets
    output.mkdir(parents=True)
    manifest = {}
    for source in selected:
        relative = source.relative_to(ROOT)
        dest = output / relative
        dest.parent.mkdir(parents=True, exist_ok=True)
        shutil.copyfile(source, dest)
        if relative.as_posix() not in OWN_ASSETS | LAUNCHER_ART | README_SCREENSHOTS:
            dest.write_bytes(dest.read_bytes().replace(b"\r\n", b"\n"))
        manifest[relative.as_posix()] = hashlib.sha256(dest.read_bytes()).hexdigest()
    ignore = ("# Solo fuentes; los recursos y configuraciones privadas nunca se publican\n"
              "data/\nextracted/\nsamples/\nsaves/\nimports/\nartifacts/\nre/\n"
              ".godot/\n__pycache__/\n*.pyc\n*.uid\n*.iso\n*.exe\n*.dat\n*.bin\n"
              "*.pck\n*.apk\n*.keystore\n*.jks\n.env*\n.venv/\n*.egg-info/\n"
              "build/\ndist/\ncontent.cfg\nPoC Data/\nandroid-builder.json\n*.import\n!game/assets/fields/*.import\n!game/assets/panel/*.import\n!game/assets/damage/*.import\n!game/assets/models/*.import\n!game/assets/relief/*.import\n!game/assets/shop/*.import\n!game/assets/cases/*.import\n!game/assets/tables/*.import\n")
    (output / ".gitignore").write_text(ignore, encoding="utf-8", newline="\n")
    manifest[".gitignore"] = hashlib.sha256((output / ".gitignore").read_bytes()).hexdigest()
    (output / ".gitattributes").write_bytes(b"* text=auto eol=lf\n")
    manifest[".gitattributes"] = hashlib.sha256((output / ".gitattributes").read_bytes()).hexdigest()
    report = {"format": 1, "files": manifest, "git_history_included": False,
              "policy": "source and explicit remake asset allowlist; approved launcher screenshots for documentation; no standalone original game assets or native fixtures",
              "documentation_screenshots_requested_by_user": sorted(README_SCREENSHOTS),
              "remake_assets_confirmed_by_user": sorted(OWN_ASSETS),
              "original_launcher_art_created_for_project": sorted(LAUNCHER_ART),
              "derived_logo_outline_geometry_requested_by_user": "game/scenes/launcher/logo_contours.gd",
              "legal_clearance": False}
    (output / "PUBLICATION_MANIFEST.json").write_text(json.dumps(report, indent=2), encoding="utf-8", newline="\n")
    return report


def package(output: Path, report: dict) -> Path:
    """Package exactly the reviewed manifest, excluding editor caches and new files."""
    output = output.resolve()
    archive = output.with_name(output.name + ".zip")
    if archive.exists():
        raise ValueError("El ZIP ya existe; no se sobrescribe")
    for name, expected in report["files"].items():
        if hashlib.sha256((output / name).read_bytes()).hexdigest() != expected:
            raise ValueError(f"Archivo modificado después de preparar la copia: {name}")
    with zipfile.ZipFile(archive, "x", compression=zipfile.ZIP_DEFLATED) as zipped:
        for name in sorted(report["files"]):
            zipped.write(output / name, name)
        zipped.write(output / "PUBLICATION_MANIFEST.json", "PUBLICATION_MANIFEST.json")
    archive.with_name(archive.name + ".sha256").write_text(
        hashlib.sha256(archive.read_bytes()).hexdigest() + "  " + archive.name + "\n", encoding="utf-8")
    return archive


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--out", type=Path, required=True)
    parser.add_argument("--zip", action="store_true", help="crea además un ZIP solo con archivos del manifiesto")
    args = parser.parse_args()
    report = prepare(args.out)
    print(f"Preparados {len(report['files'])} archivos de fuentes en {args.out.resolve()}")
    if args.zip:
        print(package(args.out, report))
