extends RefCounted
## Que ataque lleva cada monstruo de Kaiba (reparto al pie de la pagina K33 del Pen de Kaiba, y K34): su arma,
## el campeon de su familia si la carta esta potenciada, y sus colores. Lo usa duel_attack_machines_kaiba.gd.

const Rigs := preload("res://scenes/duel/duel_monsters_attack_kaiba.gd")
const Warriors := preload("res://scenes/duel/duel_strikes_warriors_kaiba.gd")
const Mages := preload("res://scenes/duel/duel_strikes_mages_kaiba.gd")
const Magician := preload("res://scenes/duel/duel_strikes_magician_kaiba.gd")
const Skull := preload("res://scenes/duel/duel_strikes_knight_kaiba.gd")
const Sea := preload("res://scenes/duel/duel_strikes_sea_kaiba.gd")
const Fiends := preload("res://scenes/duel/duel_strikes_fiends_kaiba.gd")
const Insects := preload("res://scenes/duel/duel_strikes_insects_kaiba.gd")
const Beasts := preload("res://scenes/duel/duel_strikes_beasts_kaiba.gd")
const Dragons := preload("res://scenes/duel/duel_strikes_dragons_kaiba.gd")
const Birds := preload("res://scenes/duel/duel_strikes_birds_kaiba.gd")
const Plants := preload("res://scenes/duel/duel_strikes_plants_kaiba.gd")
const Rocks := preload("res://scenes/duel/duel_strikes_rocks_kaiba.gd")
const Thunder := preload("res://scenes/duel/duel_strikes_thunder_kaiba.gd")
const Zombies := preload("res://scenes/duel/duel_strikes_zombies_kaiba.gd")
const Machines := preload("res://scenes/duel/duel_strikes_machines_kaiba.gd")
const Fire := preload("res://scenes/duel/duel_strikes_fire_kaiba.gd")
const Relics := preload("res://scenes/duel/duel_strikes_relics_kaiba.gd")
const Drakes := preload("res://scenes/duel/duel_strikes_drakes_kaiba.gd")
const Talons := preload("res://scenes/duel/duel_strikes_talons_kaiba.gd")
const Bare := preload("res://scenes/duel/duel_strikes_bare_kaiba.gd")
const Light := preload("res://scenes/duel/duel_champions_light_kaiba.gd")
const Abyss := preload("res://scenes/duel/duel_champions_abyss_kaiba.gd")
const Wild := preload("res://scenes/duel/duel_champions_wild_kaiba.gd")
const Heights := preload("res://scenes/duel/duel_champions_sky_kaiba.gd")
const Earth := preload("res://scenes/duel/duel_champions_earth_kaiba.gd")
const Tempest := preload("res://scenes/duel/duel_champions_storm_kaiba.gd")
const Core := preload("res://scenes/duel/duel_champions_core_kaiba.gd")
const Horseman := preload("res://scenes/duel/duel_champions_rider_kaiba.gd")
const Brutes := preload("res://scenes/duel/duel_champions_brutes_kaiba.gd")
const Arcane := preload("res://scenes/duel/duel_champions_arcane_kaiba.gd")
const Fighters := preload("res://scenes/duel/duel_champions_warriors_kaiba.gd")
const Winged := preload("res://scenes/duel/duel_champions_winged_kaiba.gd")
const Titans := preload("res://scenes/duel/duel_champions_titans_kaiba.gd")

const RIGS := {"hydra": Rigs.Hydra, "ember": Rigs.Ember, "guns": Rigs.Guns, "drill": Rigs.Drill,
	"sword": Warriors.Sword, "axe": Warriors.Axe, "pikes": Warriors.Pikes, "astro": Mages.Astro, "bow": Mages.Bow, "tome": Mages.Tome,
	"wand": Magician.Wand, "mage": Magician.Mage, "reaver": Skull.Reaver, "knight": Skull.Knight,
	"torpedo": Sea.Torpedo, "kraken": Sea.Kraken, "shark": Sea.Shark, "grasp": Fiends.Grasp, "eye": Fiends.Eye, "scythe": Fiends.Scythe,
	"swarm": Insects.Swarm, "spider": Insects.Spider, "beetle": Insects.Beetle, "paw": Beasts.Paw, "ram": Beasts.Ram, "lash": Beasts.Lash,
	"wyrm": Dragons.Wyrm, "white": Dragons.White, "serpent": Dragons.Serpent, "drake": Dragons.Drake,
	"falcon": Birds.Falcon, "wings": Birds.Wings, "disc": Birds.Disc, "bloom": Plants.Bloom, "seed": Plants.Seed, "trap": Plants.Trap,
	"wrecker": Rocks.Wrecker, "spikes": Rocks.Spikes, "fist": Rocks.Fist, "tesla": Thunder.Tesla, "rail": Thunder.Rail, "storm": Thunder.Storm,
	"undead": Zombies.Undead, "lantern": Zombies.Lantern, "bike": Zombies.Bike, "volley": Machines.Volley, "drones": Machines.Drones,
	"flamer": Fire.Flamer, "meteor": Fire.Meteor,
	"ruin": Relics.Ruin, "tops": Relics.Tops, "cogs": Relics.Cogs, "prism": Relics.Prism, "magma": Drakes.Magma, "howl": Drakes.Howl, "cub": Drakes.Cub, "raptor": Talons.Raptor, "blade": Talons.Blade,
	"moon": Bare.Moon, "drop": Bare.Drop, "verdict": Bare.Verdict, "flock": Bare.Flock,
	"paladin": Light.Paladin, "seraph": Light.Seraph, "triton": Abyss.Triton, "archfiend": Abyss.Archfiend, "moth": Wild.Moth, "rex": Wild.Rex,
	"overlord": Heights.Overlord, "phoenix": Heights.Phoenix, "ent": Earth.Ent, "colossus": Earth.Colossus, "raijin": Tempest.Raijin, "lich": Tempest.Lich,
	"mecha": Core.Mecha, "ifrit": Core.Ifrit,
	"rider": Horseman.Rider, "raider": Brutes.Raider, "genie": Brutes.Genie, "ox": Horseman.Ox, "gate": Arcane.Gate, "maw": Arcane.Maw, "cosmos": Arcane.Cosmos,
	"judge": Fighters.Judge, "rabid": Horseman.Rabid, "greatmoth": Winged.Wing, "sisters": Winged.Sisters, "launcher": Titans.Spider, "zoa": Titans.Zoa, "metalzoa": Titans.Metal, "coil": Titans.Coil}

## Arma -> internal_id de CardDB de quienes la llevan.
const CARDS := {
	# Guerreros
	# sword: Dream Clown, Beautiful Headhuntress, The Little Swordsman of Aile, Princess of Tsurugi, Sonic Maid, Swordstalker, Queen's Double, Hibikime, Performance of Sword, Skull Guardian
	"sword": [119, 233, 261, 265, 298, 377, 634, 648, 700, 703],
	# axe: Swamp Battleguard, Battle Steer, Kojikocy, Garoozis, Rabid Horseman, The Judgement Hand, Wodan the Resident of the Forest, Stuffed Animal, Mushroom Man #2, Lava Battleguard, Hungry Burger, Mother Grizzly
	"axe": [11, 13, 65, 67, 91, 164, 234, 353, 552, 553, 701, 1119],
	# pikes: Guardian of the Labyrinth, Protector of the Throne, Millennium Shield, Gate Guardian, Giltia the D. Knight, Oscillo Hero, Empress Judge, Warrior of Tradition, Invader of the Throne, The Fiend Megacyber
	"pikes": [235, 279, 361, 373, 388, 558, 571, 617, 640, 1350],
	# Magos y hadas
	# astro: Saggi the Dark Clown, Kazejin, Musician King, Cosmo Queen, Relinquished, Ancient Lamp, Thousand-Eyes Idol, Thousand-Eyes Restrict
	"astro": [33, 371, 494, 707, 730, 1243, 1333, 1334],
	# bow: Time Wizard, Goddess with the Third Eye, White Magical Hat, Dancing Elf, Magician of Faith, Goddess of Whim, Hoshiningen, Dark Witch, Shining Friendship, Lady of Faith, Maiden of the Moonlight, The Unhappy Maiden, Senju of the Thousand Hands, Shining Angel
	"bow": [15, 108, 113, 394, 427, 428, 491, 581, 607, 611, 630, 1044, 1109, 1117],
	# tome: Illusionist Faceless Mage, Masked Sorcerer, Dark Elf, Witch of the Black Forest, Witch's Apprentice
	"tome": [41, 219, 550, 573, 627],
	# wand: Dark Magician
	"wand": [2034],
	# reaver: Skull Knight
	"reaver": [706],
	# Agua
	# torpedo: Catapult Turtle, Flying Penguin, Yado Karu, Frog The Jam, Giant Turtle Who Feeds on Flames, Hyosube, Crab Turtle
	"torpedo": [88, 360, 496, 548, 592, 646, 709],
	# kraken: Jellyfish, Roaring Ocean Snake, Water Omotics, Beastking of the Swamps, Takriminos, Suijin, Water Magician, Turu-Purun, Giant Red Seasnake, Ameba, Fire Kraken, Star Boy, Weather Report, Twin Long Rods #2
	"kraken": [70, 222, 248, 257, 352, 372, 429, 443, 446, 483, 518, 523, 582, 605],
	# shark: Penguin Knight, Ooguchi, Deepsea Shark, Bottom Dweller, 7 Colored Fish, Tongyo, High Tide Gyojin
	"shark": [198, 397, 436, 438, 439, 542, 623],
	# Demonios
	# grasp: La Jinn the Mystical Genie of the Lamp, Zoa, Ushi Oni, Three-Headed Geedo
	"grasp": [378, 390, 400, 745],
	# eye: Sangan, Castle of Dark Illusions, Crass Clown, Mask of Darkness, Tainted Wisdom, Big Eye, Bickuribox, Hiro's Shadow Scout, Giant Germ, Kuriboh
	"eye": [47, 82, 94, 101, 161, 170, 384, 610, 1114, 1901],
	# scythe: King of Yamimakai, Versago the Destroyer, Dragon Seeker, The Bistro Butcher, Whiptail Crow
	"scythe": [84, 268, 499, 522, 649],
	# Insectos
	# swarm: Killer Needle, Great Moth, Minar, Bladefly, Flying Kamakiri #1
	"swarm": [52, 56, 533, 608, 1120],
	# spider: Larvae Moth, Cocoon of Evolution, Petit Moth, Jirai Gumo, Leghul, Needle Worm, Hunter Spider
	"spider": [55, 71, 277, 366, 396, 561, 613],
	# beetle: Hercules Beetle, Giant Flea, Cockroach Knight, Kuwagata Alpha, Kwagar Hercules
	"beetle": [51, 54, 478, 479, 532],
	# Bestias, dinosaurios y reptiles
	# paw: Prevent Rat, Milus Radiant, Giant Rat, Nimble Momonga
	"paw": [254, 526, 1108, 1115],
	# ram: Mystic Horseman, Ancient One of the Deep Forest, Pale Beast, Little Chimera, Mystical Sheep #1, Gazelle the King of Mythical Beasts
	"ram": [90, 574, 596, 597, 641, 746],
	# lash: Two-Headed King Rex, Armored Lizard, Crawling Dragon #2, Ancient Lizard Warrior
	"lash": [31, 50, 80, 629],
	# Dragones
	# wyrm: Thousand Dragon, Ryu-Ran
	"wyrm": [68, 725],
	# serpent: Crawling Dragon, Yamadron, Seiyaryu, Serpent Night Dragon, Mikazukinoyaiba, Hyozanryu
	"serpent": [93, 356, 357, 705, 710, 736],
	# drake: Sky Dragon, Tyhone #2
	"drake": [423, 554],
	# white: Blue-Eyes White Dragon
	"white": [2000],
	# hydra: Blue-Eyes Ultimate Dragon
	"hydra": [379],
	# ember: Red-Eyes B. Dragon, Red-Eyes Black Metal Dragon
	"ember": [81, 741],
	# Aladas
	# falcon: Winged Dragon, Guardian of the Fortress #2, Takuhee, Sonic Bird
	"falcon": [551, 580, 1122],
	# wings: Harpie Lady, Faith Bird, Queen Bird, Peacock, Blue-Winged Crown
	"wings": [61, 124, 467, 490, 635],
	# disc: Spirit of the Books, Punished Eagle, Niwatori
	"disc": [116, 464, 537],
	# Plantas
	# bloom: Rainbow Flower, Queen of Autumn Leaves
	"bloom": [487, 637],
	# seed: Bean Soldier, Trent
	"seed": [510, 636],
	# trap: Griggle, Mystic Tomato
	"trap": [546, 1123],
	# Rocas
	# wrecker: Morphing Jar, Cyber Jar
	"wrecker": [590, 1106],
	# spikes: Labyrinth Wall, Muka Muka
	"spikes": [365, 515],
	# fist: Rock Ogre Grotto #1, Destroyer Golem
	"fist": [27, 453],
	# Trueno
	# tesla: Electric Lizard, Twin-Headed Thunder Dragon
	"tesla": [609, 612],
	# rail: Sanga of the Thunder, Electric Snake
	"rail": [370, 462],
	# storm: Oscillo Hero #2, Thunder Dragon
	"storm": [44, 424],
	# Zombis
	# undead: Three-Legged Zombies, Corroding Shark
	"undead": [358, 538],
	# lantern: Pumpking the King of Ghosts, Yaranzo, Shadow Ghoul
	"lantern": [98, 350, 367],
	# bike: Armored Zombie, Dokurorider
	"bike": [95, 718],
	# Maquinas
	# drill: Metalzoa, Steel Scorpion, Giga-Tech Wolf, Metal Fish, Cyber Saurus
	"drill": [391, 393, 411, 437, 507],
	# volley: Cyber Soldier of Darkworld, Megasonic Eye, Labyrinth Tank, Launcher Spider, Mechanicalchaser, Blast Juggler, Cannon Soldier, Dharma Cannon, UFO Turtle
	"volley": [296, 354, 369, 389, 414, 416, 511, 543, 1110],
	# drones: Jinzo #7, Guardian of the Throne Room, Mechanical Snail
	"drones": [421, 512, 584],
	# guns: Barrel Dragon
	"guns": [742],
	# Fuego
	# flamer: Dragon Piper
	"flamer": [39],
	# meteor: Jigen Bakudan
	"meteor": [731],
	# Exclusivos: uno por carta, con diseño propio (Pen K39)
	# ruin (reloj roto): Invitation to a Dark Sleep
	"ruin": [1332],
	# magma (dragon de malaquita): Blackland Fire Dragon
	"magma": [9],
	# tops (peonzas): Disk Magician
	"tops": [642],
	# raptor (rapaz de hierro): Ryu-Kishin Powered
	"raptor": [376],
	# howl (dragon de eco): Parrot Dragon
	"howl": [382],
	# cub (cria de ambar, Pen K40): Baby Dragon
	"cub": [3],
	# blade (brazo de roca con mandoble): Giant Soldier of Stone
	"blade": [73],
	# cogs (engranajes): Gadget Soldier
	"cogs": [1409],
	# prism (prisma): Maha Vailo
	"prism": [492],
	# Sin figura (Pen K42): el arma de cuatro que tambien atacan ellos mismos (SELF); se elige con `body_look`
	# moon (media luna): Vorse Raider
	"moon": [837],
	# drop (guillotina): Battle Ox
	"drop": [25],
	# verdict (dos mazas): Judge Man
	"verdict": [32],
	# flock (tres aves de cuchillas): Harpie Lady Sisters
	"flock": [62],
}
## type_id -> arma de una carta que no este en CARDS, y campeon de esa familia.
const TYPES := {1: "wyrm", 2: "undead", 3: "grasp", 4: "flamer", 5: "kraken", 6: "wrecker", 7: "drill", 8: "shark", 9: "lash", 10: "swarm", 11: "paw", 12: "axe",
	13: "bloom", 14: "torpedo", 15: "sword", 16: "falcon", 17: "bow", 18: "astro", 19: "tesla", 20: "lash"}
const CHAMPIONS := {1: "overlord", 2: "lich", 3: "archfiend", 4: "ifrit", 5: "triton", 6: "colossus", 7: "mecha", 8: "triton", 9: "rex", 10: "moth", 11: "rex", 12: "paladin",
	13: "ent", 14: "triton", 15: "paladin", 16: "phoenix", 17: "seraph", 18: "seraph", 19: "raijin", 20: "rex"}
## Quien sale en persona en vez del campeon de su familia; vacio, conserva su ataque aunque este potenciado.
const OWN := {"wand": "mage", "reaver": "knight", "white": "", "hydra": "", "ember": "", "guns": ""}

## Monstruos con ataque propio: atacan ellos mismos, potenciados o no. Mystic Horseman, Rabid Horseman y Battle Ox, con su figura
## de Blender (guias/modelos.md); los demas, torneados: Vorse Raider, La Jinn, Gate Guardian, Relinquished y Cosmo Queen
## (Pen K36); Judge Man, Great Moth, Harpie Lady Sisters, Launcher Spider, Zoa, Metalzoa y Serpent Night
## Dragon (Pen K37).
const SELF := {90: "rider", 837: "raider", 378: "genie", 25: "ox", 373: "gate", 730: "maw", 707: "cosmos",
	32: "judge", 91: "rabid", 56: "greatmoth", 62: "sisters", 389: "launcher", 390: "zoa", 391: "metalzoa", 705: "coil"}

const PERSONS := ["rider", "raider", "genie", "ox", "gate", "maw", "cosmos", "judge", "rabid", "greatmoth", "sisters", "launcher", "zoa", "metalzoa", "coil", "mage", "knight", "paladin", "seraph", "triton", "archfiend", "moth", "rex", "overlord", "phoenix", "ent", "colossus", "raijin", "lich", "mecha", "ifrit"]
const BARE := ["moon", "drop", "verdict", "flock"]       # solo el arma de quien tiene figura propia; siempre derechas
const PLAIN := ["guns", "drill"]                        # sin vestido
const BODIED := ["hydra", "ember", "white", "wyrm"]     # cuerpo entero segun LauncherSettings.dragon_look

const TONES := {"hydra": Color(0.45, 0.80, 1.0), "ember": Color(1.0, 0.36, 0.06), "guns": Color(1.0, 0.30, 0.14), "drill": Color(1.0, 0.70, 0.15),
	"sword": Color(0.30, 0.78, 1.0), "axe": Color(1.0, 0.26, 0.10), "pikes": Color(1.0, 0.74, 0.24), "astro": Color(0.72, 0.36, 1.0), "bow": Color(1.0, 0.80, 0.34), "tome": Color(0.18, 1.0, 0.62),
	"wand": Color(0.56, 0.16, 1.0), "mage": Color(0.62, 0.18, 1.0), "reaver": Color(1.0, 0.10, 0.16), "knight": Color(1.0, 0.10, 0.16),
	"torpedo": Color(0.20, 0.72, 1.0), "kraken": Color(0.10, 0.82, 0.90), "shark": Color(0.16, 0.60, 1.0), "grasp": Color(0.62, 0.20, 1.0), "eye": Color(1.0, 0.10, 0.22), "scythe": Color(0.62, 0.50, 1.0),
	"swarm": Color(0.66, 1.0, 0.16), "spider": Color(1.0, 0.16, 0.12), "beetle": Color(0.30, 1.0, 0.52), "paw": Color(1.0, 0.52, 0.10), "ram": Color(1.0, 0.62, 0.16), "lash": Color(1.0, 0.36, 0.08),
	"wyrm": Color(0.20, 1.0, 0.45), "white": Color(0.45, 0.80, 1.0), "serpent": Color(0.60, 0.22, 1.0), "drake": Color(1.0, 0.34, 0.06),
	"falcon": Color(0.40, 1.0, 0.80), "wings": Color(0.36, 0.86, 1.0), "disc": Color(1.0, 0.50, 0.12), "bloom": Color(0.35, 1.0, 0.30), "seed": Color(0.55, 1.0, 0.22), "trap": Color(0.62, 1.0, 0.16),
	"wrecker": Color(1.0, 0.62, 0.18), "spikes": Color(1.0, 0.46, 0.10), "fist": Color(0.20, 0.86, 1.0), "tesla": Color(1.0, 0.86, 0.22), "rail": Color(0.42, 0.52, 1.0), "storm": Color(0.46, 0.66, 1.0),
	"undead": Color(0.36, 1.0, 0.22), "lantern": Color(0.22, 0.86, 1.0), "bike": Color(0.22, 0.60, 1.0), "volley": Color(1.0, 0.34, 0.08), "drones": Color(0.22, 1.0, 0.42),
	"flamer": Color(1.0, 0.40, 0.08), "meteor": Color(1.0, 0.38, 0.06),
	"ruin": Color(0.62, 0.40, 1.0), "tops": Color(0.20, 0.95, 0.85), "cogs": Color(1.0, 0.70, 0.16), "prism": Color(1.0, 0.86, 0.45), "magma": Color(1.0, 0.42, 0.06), "howl": Color(0.35, 1.0, 0.30), "cub": Color(1.0, 0.55, 0.12), "raptor": Color(1.0, 0.16, 0.30), "blade": Color(1.0, 0.72, 0.34),
	"moon": Color(0.70, 0.28, 1.0), "drop": Color(1.0, 0.20, 0.07), "verdict": Color(0.28, 0.46, 1.0), "flock": Color(0.24, 0.80, 1.0),
	"paladin": Color(1.0, 0.42, 0.12), "seraph": Color(1.0, 0.80, 0.42), "triton": Color(0.16, 0.60, 1.0), "archfiend": Color(1.0, 0.08, 0.36), "moth": Color(1.0, 0.66, 0.14), "rex": Color(1.0, 0.40, 0.06),
	"overlord": Color(0.46, 0.30, 1.0), "phoenix": Color(0.10, 1.0, 0.74), "ent": Color(0.42, 1.0, 0.20), "colossus": Color(1.0, 0.70, 0.18), "raijin": Color(0.40, 0.62, 1.0), "lich": Color(0.16, 1.0, 0.56),
	"mecha": Color(0.18, 0.80, 1.0), "ifrit": Color(1.0, 0.26, 0.03),
	"rider": Color(0.62, 1.0, 0.30), "raider": Color(0.70, 0.28, 1.0), "genie": Color(0.20, 1.0, 0.42), "ox": Color(1.0, 0.20, 0.07), "gate": Color(1.0, 0.62, 0.10),
	"maw": Color(0.36, 0.30, 1.0), "cosmos": Color(0.42, 0.45, 1.0), "judge": Color(0.28, 0.46, 1.0), "rabid": Color(1.0, 0.34, 0.08), "greatmoth": Color(0.62, 1.0, 0.12), "sisters": Color(0.24, 0.80, 1.0),
	"launcher": Color(1.0, 0.34, 0.08), "zoa": Color(1.0, 0.30, 0.06), "metalzoa": Color(0.52, 0.28, 1.0), "coil": Color(0.36, 0.34, 1.0)}
## Los dragones, cada uno de su color: Ryu-Ran; Yamadron, Seiyaryu, Hyozanryu, Mikazukinoyaiba y
## Crawling Dragon; Sky Dragon.
const TINTS := {725: Color(1.0, 0.36, 0.06),
	356: Color(1.0, 0.42, 0.08), 357: Color(1.0, 0.80, 0.36), 736: Color(0.50, 0.90, 1.0), 710: Color(0.34, 0.45, 1.0), 93: Color(0.95, 0.70, 0.25),
	423: Color(0.30, 0.85, 1.0)}

## Segundos desde el golpe a que la carta rota sale volando como luz, en los que tardan en acabar con ella.
const FREES := {"grasp": 0.30, "undead": 0.90, "lantern": 0.60, "kraken": 0.50, "eye": 0.48, "trap": 0.35, "wand": 0.26, "triton": 0.30, "archfiend": 0.32, "moth": 0.36,
	"rex": 0.36, "ent": 0.34, "lich": 0.44, "mecha": 0.32, "ifrit": 0.46, "rider": 0.36, "ox": 0.62, "maw": 0.42, "rabid": 0.36, "greatmoth": 0.60, "raptor": 0.42}

## La misma carta con otro numero, por la ilustracion del otro juego.
const TWINS := {0: 2000, 34: 2034, 1210: 2034, 57: 1901, 2387: 387, 2389: 389}

static var _by_card := {}


static func weapon(card: int) -> String:
	if _by_card.is_empty():
		for kind: String in CARDS:
			for one: int in CARDS[kind]: _by_card[one] = kind
	var known: int = TWINS.get(card, card)
	if _by_card.has(known): return _by_card[known]
	return TYPES.get(int(CardDB.by_id(card).get("type_id", 0)), "") if card >= 0 else ""


## Quien ataca en persona por esa carta: ella misma si tiene ataque propio o, si esta potenciada, su campeon; "" = nadie.
static func person(card: int, risen: bool) -> String:
	var own: String = SELF.get(TWINS.get(card, card), "")
	return own if own != "" or not risen else champion(card)


## Quien ataca por una carta potenciada: su campeon, ella en persona o el arma de siempre.
static func champion(card: int) -> String:
	var kind := weapon(card)
	if OWN.has(kind): return OWN[kind] if OWN[kind] != "" else kind
	return CHAMPIONS.get(int(CardDB.by_id(card).get("type_id", 0)), kind)


static func tone(kind: String, card: int) -> Color:
	return TINTS[card] if TINTS.has(card) and kind not in PERSONS else TONES[kind]


## Ritmo de la version corta de un ataque: [hasta que segundo, a que velocidad]. Vacio: todo al doble.
static func brief_of(rig: String, short: bool) -> Array:
	return RIGS[rig].get_script_constant_map().get("BRIEF", []) if short else []


static func pace(brief: Array, t: float) -> float:
	for part: Array in brief:
		if t < float(part[0]): return part[1]
	return brief[-1][1]


## Lo que tarda de verdad en ir del segundo `a` al `b` del ataque.
static func lasts(rig: String, a: float, b: float, speed: float) -> float:
	var brief := brief_of(rig, speed > 1.0)
	if brief.is_empty(): return (b - a) / speed
	var total := 0.0
	for part: Array in brief:
		if a >= b: break
		var to := minf(float(part[0]), b)
		if to > a:
			total += (to - a) / float(part[1])
			a = to
	return total + maxf(b - a, 0.0) / float(brief[-1][1])
