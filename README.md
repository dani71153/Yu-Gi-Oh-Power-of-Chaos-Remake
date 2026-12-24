<p align="center">
  <img src="docs/images/logo.webp" width="720" alt="Yu-Gi-Oh! Power of Chaos, Yugi the Destiny: Millennium Awakening logo">
</p>

# Yugi the Destiny: Millennium Awakening

**English** | [Español](README.es.md)

**Millennium Awakening** is an unofficial fan project: a fork of [Power of Chaos Remake](https://github.com/Johanfer12/Yu-Gi-Oh-Power-of-Chaos-Remake) by **Johanfer12** that modernizes the duels in **Yugi the Destiny**: a tilted table, a fanned hand, new effects for spells and traps, HD menus and cards, and more varied opponents. The rules are still those of the original engine, and the classic presentation remains available in the settings.

![A duel on the Egyptian table, with the playable cards in hand marked](docs/images/duel-table.jpg)

> **Status:** beta, in development. This fork does not publish an EXE yet; for now, [run it from source](#run-from-source). If you just want to play the original remake, download it from [Johanfer12's project](https://github.com/Johanfer12/Yu-Gi-Oh-Power-of-Chaos-Remake/releases).

> **You need your own copy of the game.** This repository does not include the original card, voice, or music files; the screenshots only show the game running.

---

## What this fork adds

Everything in this section applies to **Yugi** duels. Kaiba and Joey stay as they are in the original project.

### See it in action

Recorded in the game, with full animations:

| Fusion | Tribute Summon |
|---|---|
| ![Gaia and Curse of Dragon spin in a vortex and merge](docs/images/effect-fusion.webp) | ![Two monsters turn into energy that brings Dark Magician](docs/images/effect-tribute.webp) |
| **Mirror Force** | **Raigeki** |
| ![A crystal barrier turns the attack back](docs/images/effect-mirror-force.webp) | ![Lightning strikes the opponent's monsters](docs/images/effect-raigeki.webp) |
| **Swords of Revealing Light** | **Change of Heart** |
| ![Three swords of light fall in front of the opponent](docs/images/effect-swords.webp) | ![The figure from the card carries an opponent's monster to your side](docs/images/effect-change-of-heart.webp) |

### Monsters with their own effects
Eight effect monsters now act out what they do, and winning with the five pieces of Exodia has its own finale:

| Exodia | Kuriboh | Reaper of the Cards |
|---|---|---|
| ![The five pieces form a seal and Exodia fires at the opponent](docs/images/effect-exodia.webp) | ![A crowd of Kuriboh covers your LP and stops the damage](docs/images/effect-kuriboh.webp) | ![The Reaper slices a trap in two and it turns to ash](docs/images/effect-reaper.webp) |
| **Armed Ninja** | **Trap Master** | **The Stern Mystic** |
| ![The ninja throws his sickle and cuts a spell in a cross](docs/images/effect-armed-ninja.webp) | ![A spinning saw splits a trap in half](docs/images/effect-trap-master.webp) | ![The mystic's eye reveals every face-down card, then they close again](docs/images/effect-stern-mystic.webp) |
| **Man-Eater Bug** | **Hane-Hane** | **Wall of Illusion** |
| ![The bug bursts out and devours a monster](docs/images/effect-man-eater-bug.webp) | ![Hane-Hane knocks a monster back to the hand](docs/images/effect-hane-hane.webp) | ![The attacker dissolves like a mirage and returns to the hand](docs/images/effect-wall-of-illusion.webp) |

### Monsters attack in their own way
Every Yugi monster attacks with an effect of its own family: shadows, spells, slashes, claws, breath, sparks, tides, thorns, gusts, and crushing blows, from afar or up close. Nine stars have their own move, and a destroyed card turns into light that rebuilds itself in the graveyard:

| Dark Magician | Blue-Eyes White Dragon | To the graveyard |
|---|---|---|
| ![Dark Magician stays by his card and throws a black sphere that opens a dark hole](docs/images/attack-dark-magician.webp) | ![Blue-Eyes fires a white beam that shatters the card](docs/images/attack-blue-eyes.webp) | ![The broken card flies as light to the graveyard and rebuilds itself there](docs/images/attack-graveyard-light.webp) |

The stars are Dark Magician, Summoned Skull, Blue-Eyes, Gaia The Fierce Knight, Curse of Dragon, Gaia the Dragon Champion, Tri-Horned Dragon, Celtic Guardian, and Kuriboh. Like the spells, attacks can be full, short, automatic, or off.

### The table
- **Tilted camera and fanned hand**, in the style of Master Duel or Duel Links, or set up your own way with an editor.
- **New tables**, Egyptian and Clean, with a version for each field spell and ambience around the edges.
- **A table that reacts:** it cracks as LP drop, glows with each monster's attribute, and shakes when a strong monster lands.
- **New card panel** with large ATK and DEF, plus portraits next to the LP.


### Three tables and a field for each spell
Choose the Egyptian, Clean, or Original table:

![The same duel on the Egyptian, Clean, and Original tables](docs/images/tables-en.jpg)

When you activate a field spell, the whole table changes. Here are normal, Umi, forest, mountain, Yami, and wasteland on the Egyptian table:

![The Egyptian table with six different fields](docs/images/duel-fields.png)

And on the Clean one:

![The Clean table with the same six fields](docs/images/duel-fields-clean.jpg)

### Master Duel mode, Duel Links mode, or the classic view
Camera and hand each have their own setting, so you can mix them.

![The same duel in Master Duel style, Duel Links style, and the original view](docs/images/views-en.jpg)

### Or set up your own camera
The editor includes six starting angles. From any of them you can tilt the table up to 50° and turn it up to 15° either way.

![The same duel from six angles: from above, gentle, deep, low, left side, and right side](docs/images/cameras-en.jpg)

### The duels
- **50 animated spells and traps**, from Dark Hole to Change of Heart. In Automatic mode they play in full the first time and get shorter when repeated; one click skips them.
- **Eight effect monsters and the Exodia victory**, also animated. They follow the same setting: full, short, automatic, or original.
- **New animations** for attacks, tributes, and fusions; every monster attacks with its own effect.
- **Easier controls:** a menu on each card, drag to play, zone selection, a phase bar with shortcuts, and a graveyard viewer.
- **Visual hints:** which cards you can activate or summon, what each card affects, and which equips a monster carries.

### New windows
- **Camera and hand editors** with an instant preview.
- **Rival decks:** browse them, choose which ones are in play, and challenge any of them.
- **Your portrait:** a card illustration or your own picture.
- **Graveyard** with filters, sorting, and grid or list view.
- **Card panel** in three styles: Card sheet, Large card, and Original.

![Six windows: camera editor, hand editor, rival decks, portrait, graveyard, and large card panel](docs/images/windows-en.jpg)

### HD menus and cards
- **Menus, buttons, dialogs, the pointer, and the deck builder** at three times the size, with clean edges. In Spanish, the deck builder labels are also redrawn from scratch.
- **Yugi's cards with their modern images**, thumbnails included.
- **Cards in hand are drawn whole** instead of cropped.

Before on the left, after on the right (Spanish version shown):

![Deck builder, main menu, and card list labels: blurry before, sharp after](docs/images/hd-menus.jpg)

![Dark Magician and other cards in hand: original and modern](docs/images/hd-cards.jpg)

These images are not in the repository: each player builds them on their own PC from their copy of the game, and the modern cards are downloaded from YGOPRODeck. Once the game is imported:

```powershell
python -m pip install numpy opencv-python Pillow
python tools/hd_textures.py "PoC Data/resources" "PoC Data/packs"
python tools/modern_cards.py "PoC Data/resources" "PoC Data/packs"
```

Then turn them on in the settings, under **General → Textures** and **General → Cards**.

### Opponents and prizes
- **Eight new CPU decks**, and an editor to build your own and challenge them.
- **Fairer duels, if you want them:** turn off the original CPU's [hidden advantages](docs/TRAMPAS_DE_LA_CPU.md) one by one (document in Spanish) and let it play its cards better.
- **Prizes your way:** 1 to 5 cards per win, optional cards for losing, and missing cards first.

![Effects tab in the settings](docs/images/settings-effects-en.png)

Change any of these from the **gear** in the launcher. The [settings guide](docs/LAUNCHER_SETTINGS.md) (in Spanish) covers them one by one.

## What comes from the original project

- **Three games in one launcher:** Yugi the Destiny, Kaiba the Revenge, and Joey the Passion.
- **Continue a duel** where you left off, with automatic saves.
- **Joey LAN duels** and an Android version.
- **Asset packs** in `.zip`, voice packs, decks, and replays. [Custom packs guide](docs/CUSTOM_PACKS.md)
- **Six languages** in the launcher.

This fork is tested on Windows with Yugi. Android, LAN, Kaiba, and Joey have not been checked here with real games. Google Drive sync needs credentials that are not published, so it does not work when running from source.

---

## Run from source

Requires **Godot 4.7.2**, **Python 3.12 or later**, and **7-Zip** on `PATH` to import an ISO:

```powershell
git clone https://github.com/dani71153/Yu-Gi-Oh-Power-of-Chaos-Remake.git
cd Yu-Gi-Oh-Power-of-Chaos-Remake
python -m pip install ./tools
godot --editor --path game
```

Run the project, hover over a game, pick **ISO** or **Folder** to select your copy, and click **Build**. When it finishes, click the game's logo.

### Supported editions
An installed folder needs `Data.dat` (or an unpacked `data/` folder), `Voice.dat`, `Region.dat`, and the original `.exe`, which is only read and never executed. Yugi supports the EU/Spanish and US editions; Kaiba and Joey support their English editions. The original 165-card US Yugi disc also needs the December 2003 US Kaiba disc.

### Where everything is stored
| Content | Location |
|---|---|
| Converted resources | `PoC Data/resources/` |
| `.zip` packs and HD textures | `PoC Data/packs/` |
| Saves, decks, and replays | `PoC Data/saves/` |
| Launcher settings | `PoC Data/content.cfg` |

### Reporting a bug
If the bug is in the modern duels, report it in [this fork](https://github.com/dani71153/Yu-Gi-Oh-Power-of-Chaos-Remake/issues). If it also happens in the original version, [Johanfer12's project](https://github.com/Johanfer12/Yu-Gi-Oh-Power-of-Chaos-Remake/issues) is the better place. Do not attach game files.

---

## Credits and licenses

- **Based on [Power of Chaos Remake](https://github.com/Johanfer12/Yu-Gi-Oh-Power-of-Chaos-Remake) by Johanfer12** and contributors, who made the engine, the launcher, the importer, and the Android version.
- **Modern Yugi duels:** [dani71153](https://github.com/dani71153).
- **Licenses:** the tools listed in [NOTICE](NOTICE) are offered under [Apache-2.0](LICENSES/Apache-2.0.txt). The rest of the original project's code does not state a license. Third-party components keep their own; see [THIRD_PARTY_NOTICES.md](THIRD_PARTY_NOTICES.md).
- **Unofficial project**, not affiliated with or endorsed by the rights holders of Yu-Gi-Oh! or the original games. Cards and characters shown in the screenshots belong to their respective owners.
