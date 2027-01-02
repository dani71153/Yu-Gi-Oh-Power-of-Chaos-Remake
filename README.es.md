<p align="center">
  <img src="docs/images/logo.webp" width="720" alt="Logo de Yu-Gi-Oh! Power of Chaos, Yugi the Destiny: Millennium Awakening">
</p>

# Yugi the Destiny: Millennium Awakening

[English](README.md) | **Español**

**Millennium Awakening** es un proyecto de fans no oficial: un fork de [Power of Chaos Remake](https://github.com/Johanfer12/Yu-Gi-Oh-Power-of-Chaos-Remake), de **Johanfer12**, que moderniza los duelos de **Yugi the Destiny**: mesa en perspectiva, mano en abanico, efectos propios para las magias y trampas, menús y cartas en alta definición, y rivales con más variedad. También moderniza los de **Kaiba the Revenge**, con un estilo propio: [Azure Protocol](#kaiba-the-revenge-azure-protocol). Las reglas son las del motor original y la presentación clásica sigue disponible en los ajustes.

![Un duelo con la mesa egipcia: las cartas de la mano que se pueden jugar están marcadas](docs/images/duel-table.jpg)

> **Estado:** beta en desarrollo. Descarga `PowerOfChaos.exe` para Windows en [Releases](https://github.com/dani71153/Yu-Gi-Oh-Power-of-Chaos-Remake/releases), ponlo en una carpeta vacía e importa tu copia del juego; también puedes [ejecutarlo desde el código fuente](#ejecutar-desde-el-código-fuente). Si solo quieres jugar al remake original, descárgalo del [proyecto de Johanfer12](https://github.com/Johanfer12/Yu-Gi-Oh-Power-of-Chaos-Remake/releases).

> **Necesitas tu propia copia del juego.** Este repositorio no incluye los archivos de cartas, voces ni música originales; las capturas solo muestran el juego en marcha.

---

## Qué añade este fork

Todo lo de esta sección es para los duelos de **Yugi**. Los de **Kaiba** tienen [su propia sección](#kaiba-the-revenge-azure-protocol), y Joey se mantiene como en el proyecto original.

### Míralo en acción

Grabado en el juego, con las animaciones completas:

| Fusión | Sacrificio |
|---|---|
| ![Gaia y Maldición de Dragón giran en un remolino y se funden](docs/images/effect-fusion.webp) | ![Dos monstruos se vuelven energía y traen al Mago Oscuro](docs/images/effect-tribute.webp) |
| **Fuerza de Espejo** | **Raigeki** |
| ![Una barrera de cristal devuelve el ataque](docs/images/effect-mirror-force.webp) | ![Los rayos caen sobre los monstruos del rival](docs/images/effect-raigeki.webp) |
| **Espadas de la Luz Reveladora** | **Cambio de Corazón** |
| ![Tres espadas de luz caen frente al rival](docs/images/effect-swords.webp) | ![La figura de la carta se lleva a un monstruo rival a tu lado](docs/images/effect-change-of-heart.webp) |

### Monstruos con efecto propio
Ocho monstruos de efecto ahora muestran lo que hacen, y ganar con las cinco piezas de Exodia tiene su propio final:

| Exodia | Kuriboh | Reaper of the Cards |
|---|---|---|
| ![Las cinco piezas forman un sello y Exodia dispara al rival](docs/images/effect-exodia.webp) | ![Una multitud de Kuriboh tapa tus LP y detiene el daño](docs/images/effect-kuriboh.webp) | ![La Parca corta una trampa en dos y se hace ceniza](docs/images/effect-reaper.webp) |
| **Armed Ninja** | **Trap Master** | **The Stern Mystic** |
| ![El ninja lanza su hoz y corta una magia en cruz](docs/images/effect-armed-ninja.webp) | ![Una sierra parte una trampa por la mitad](docs/images/effect-trap-master.webp) | ![El ojo del místico muestra todas las cartas tapadas y luego se cierran](docs/images/effect-stern-mystic.webp) |
| **Man-Eater Bug** | **Hane-Hane** | **Wall of Illusion** |
| ![El insecto sale y devora a un monstruo](docs/images/effect-man-eater-bug.webp) | ![Hane-Hane devuelve un monstruo a la mano de un golpe](docs/images/effect-hane-hane.webp) | ![El atacante se deshace como un espejismo y vuelve a la mano](docs/images/effect-wall-of-illusion.webp) |

### Cada monstruo ataca a su manera
Todos los monstruos de Yugi atacan con un efecto de su familia: sombras, hechizos, tajos, garras, aliento, chispas, mareas, espinas, ráfagas y aplastamientos, a distancia o cuerpo a cuerpo. Nueve estrellas tienen su golpe propio, y la carta destruida se vuelve luz que se rehace en el cementerio:

| Mago Oscuro | Dragón Blanco de Ojos Azules | Al cementerio |
|---|---|---|
| ![El Mago Oscuro se queda junto a su carta y lanza una esfera negra que abre un agujero negro](docs/images/attack-dark-magician.webp) | ![Ojos Azules lanza un chorro blanco que rompe la carta](docs/images/attack-blue-eyes.webp) | ![La carta rota vuela como luz al cementerio y se rehace allí](docs/images/attack-graveyard-light.webp) |

Las estrellas son Mago Oscuro, Cráneo Convocado, Ojos Azules, Gaia el Caballero Feroz, Maldición de Dragón, Gaia el Campeón Dragón, Dragón de Tres Cuernos, Guardián Celta y Kuriboh. Como las magias, los ataques pueden ser completos, cortos, automáticos o desactivados.

### La mesa
- **Cámara inclinada y mano en abanico**, al estilo Master Duel o Duel Links, o a tu medida con un editor.
- **Mesas nuevas**, Egipcia y Limpia, con una versión para cada magia de campo y ambiente en los bordes.
- **La mesa reacciona:** se agrieta cuando bajan los LP, brilla con el atributo de cada monstruo y tiembla al invocar a los más fuertes.
- **Panel de carta nuevo**, con ATK y DEF en grande, y retratos junto a los LP.


### Tres mesas y un campo para cada magia
Elige entre la mesa Egipcia, la Limpia y la Original:

![El mismo duelo en las mesas Egipcia, Limpia y Original](docs/images/tables-es.jpg)

Al activar una magia de campo, la mesa entera cambia. Así se ven la normal, Umi, bosque, montaña, Yami y páramo en la Egipcia:

![La mesa Egipcia con seis campos distintos](docs/images/duel-fields.png)

Y en la Limpia:

![La mesa Limpia con los mismos seis campos](docs/images/duel-fields-clean.jpg)

### Modo Master Duel, modo Duel Links o el de siempre
La cámara y la mano se cambian con un solo ajuste cada una, y se pueden mezclar.

![El mismo duelo al estilo Master Duel, al estilo Duel Links y con la vista original](docs/images/views-es.jpg)

### O elige tu propia cámara
El editor trae seis ángulos de partida. Desde cualquiera puedes inclinar la mesa hasta 50° y girarla hasta 15° a cada lado.

![El mismo duelo desde los seis ángulos: desde arriba, suave, profunda, rasante, lateral izquierda y lateral derecha](docs/images/cameras-es.jpg)

### Los duelos
- **50 magias y trampas con animación**, desde Agujero Oscuro hasta Cambio de Corazón. En modo Automático se ven enteras la primera vez y se acortan al repetirse; un clic las salta.
- **Ocho monstruos de efecto y la victoria con Exodia**, también animados. Siguen el mismo ajuste: completo, corto, automático u original.
- **Ataques, sacrificios y fusiones** con animaciones nuevas; cada monstruo ataca con su propio efecto.
- **Manejo más cómodo:** menú al pulsar una carta, arrastrar para jugarla, elegir casilla, barra de fases con atajos y visor del cementerio.
- **Ayudas a la vista:** qué cartas puedes activar o invocar, a quién afecta cada una y qué equipo lleva cada monstruo.

### Ventanas nuevas
- **Editores de cámara y de mano**, con vista previa al momento.
- **Decks del rival:** míralos, decide cuáles entran en juego y reta al que quieras.
- **Tu retrato:** la ilustración de una carta o una imagen tuya.
- **Cementerio** con filtros, orden y vista de cuadrícula o lista.
- **Panel de carta** en tres estilos: Ficha, Carta grande y Original.

![Seis ventanas: editor de cámara, editor de mano, decks del rival, retrato, cementerio y panel con la carta grande](docs/images/windows-es.jpg)

### Menús y cartas en alta definición
- **Menús, botones, cuadros, puntero y constructor de decks** ampliados al triple, con los bordes limpios. En español, los rótulos del constructor están escritos de nuevo.
- **Las cartas de Yugi con su imagen moderna**, también en las miniaturas.
- **Las cartas de la mano se dibujan enteras**, no recortadas.

Antes, a la izquierda; después, a la derecha:

![Rótulos del constructor de decks, del menú principal y de la lista de cartas: borrosos antes, nítidos después](docs/images/hd-menus.jpg)

![Mago Oscuro y otras cartas de la mano: las originales y las modernas](docs/images/hd-cards.jpg)

Estas imágenes no vienen en el repositorio: cada jugador las crea en su PC a partir de su copia del juego, y las cartas modernas se descargan de YGOPRODeck. Con el juego ya importado:

```powershell
python -m pip install numpy opencv-python Pillow
python tools/hd_textures.py "PoC Data/resources" "PoC Data/packs"
python tools/modern_cards.py "PoC Data/resources" "PoC Data/packs"
```

Después se activan en **General → Texturas** y **General → Cartas**, dentro de los ajustes.

### El rival y los premios
- **Ocho decks nuevos** para la CPU, y un editor para crear los tuyos y retarlos.
- **Duelos más justos, si quieres:** puedes quitar por separado las [ventajas ocultas de la CPU original](docs/TRAMPAS_DE_LA_CPU.md) y hacer que use mejor sus cartas.
- **Premios a tu gusto:** de 1 a 5 cartas por victoria, también por derrota, y primero las que te faltan.

![Pestaña Efectos de los ajustes](docs/images/settings-effects-es.png)

Cada opción se cambia en el **engranaje** del launcher. La [guía de ajustes](docs/LAUNCHER_SETTINGS.md) las explica una por una.

## Kaiba the Revenge: Azure Protocol

<p align="center">
  <img src="docs/images/kaiba-logo.webp" width="720" alt="Logo de Yu-Gi-Oh! Power of Chaos, Kaiba the Revenge: Azure Protocol">
</p>

Los duelos de **Kaiba** tienen su propio estilo, **Azure Protocol**: metal, hologramas y la maquinaria de Kaiba Corporation. Las reglas son las del motor original y, como en Yugi, puedes volver a la presentación clásica en los ajustes.

![Un duelo de Kaiba con Molten Destruction: lava bajo el campo, hundido entre los bordes de metal de la mesa](docs/images/kaiba-duel.jpg)

La cámara inclinada, la mano en abanico, los editores, los menús de carta y las ayudas a la vista también funcionan aquí, con los colores de Kaiba.

### Máquinas, armas y hologramas

| Dragón Blanco de Ojos Azules | Battle Ox |
|---|---|
| ![Ojos Azules sale de su carta y dispara un chorro blanco](docs/images/kaiba-attack-blue-eyes.webp) | ![Battle Ox sale en 3D, levanta la carta rival y la parte con su hacha](docs/images/kaiba-attack-battle-ox.webp) |
| **Fuerza de Espejo** | **Un golpe a la mesa** |
| ![Unas torretas salen de la mesa y disparan a los monstruos que atacan](docs/images/kaiba-mirror-force.webp) | ![El suelo se agrieta y deja ver la maquinaria en marcha](docs/images/kaiba-table-break.webp) |

- **Las 141 magias y trampas de Kaiba tienen animación.** Brazos, torretas, grúas y prensas salen del suelo, hacen su trabajo y se retiran.
- **Los 322 monstruos atacan en 3D**, con un arma propia o de su familia. Si un equipo o un campo los hace más fuertes, sale a pelear el campeón de su familia o el propio monstruo.
- **72 monstruos de efecto** enseñan lo que hacen en la mesa.
- **A tu ritmo:** las magias, las trampas y los ataques pueden verse completos, cortos o automáticos, o quedarse con el estilo original.

### Seis mesas en 3D
El campo está hundido entre los bordes, y cuando bajan los LP la mesa se rompe y enseña lo que lleva dentro. De izquierda a derecha: Torre KC, Arena KC y Mundo virtual; abajo, Estación orbital, Cubo cuántico y Limpio. La mesa original también se puede elegir.

![Las seis mesas de Kaiba con el mismo duelo](docs/images/kaiba-tables.jpg)

### Doce campos que responden a las cartas
Cada magia de campo trae su propio paisaje bajo la mesa. Mientras dura, el terreno reacciona a los monstruos que ganan fuerza, a los ataques, a las casillas que se vacían y a los golpes que agrietan la mesa.

![Los doce campos de Kaiba](docs/images/kaiba-fields.jpg)

Por filas: Umi, Forest, Molten Destruction, Umiiruka, Sogen, Gaia Power, Wasteland, Mountain, Yami, Mystic Plasma Zone, Luminous Spark y Rising Air Current.

### La tienda y los maletines
- **Tienda de cartas:** cada duelo paga créditos. Con ellos compras la carta que quieras o completas un mazo entero; también puedes apuntar las que deseas y vender las copias que te sobran.
- **Maletines:** los 19 decks de Kaiba, con su dificultad y su carta estrella. Elige cuáles entran en juego, reta al que quieras o crea los tuyos.

![La tienda de cartas y los maletines con los decks del rival](docs/images/kaiba-windows-es.jpg)

### Un Kaiba que piensa
Con la IA **Estratega**, Kaiba ensaya varias jugadas antes de decidir y se queda con la que mejor le sale, sin mirar tu mano ni tus cartas tapadas. En nuestras pruebas contra rivales automáticos, con los mismos repartos, ganó 213 de 418 duelos; la IA de siempre, 126.

## Lo que viene del proyecto original

- **Tres juegos en un launcher:** Yugi the Destiny, Kaiba the Revenge y Joey the Passion.
- **Continuar un duelo** donde lo dejaste, con guardado automático.
- **Duelos LAN en Joey** y versión para Android.
- **Packs de recursos** `.zip`, doblajes, mazos y repeticiones. [Guía de packs](docs/CUSTOM_PACKS.md)
- **Seis idiomas** en el launcher.

Este fork se prueba en Windows con Yugi y Kaiba. Android, LAN y Joey no se han comprobado aquí con juegos reales. La sincronización con Google Drive necesita credenciales que no se publican, así que no funciona al ejecutar desde el código.

---

## Ejecutar desde el código fuente

Requiere **Godot 4.7.2**, **Python 3.12 o posterior** y **7-Zip** en `PATH` para importar una ISO:

```powershell
git clone https://github.com/dani71153/Yu-Gi-Oh-Power-of-Chaos-Remake.git
cd Yu-Gi-Oh-Power-of-Chaos-Remake
python -m pip install ./tools
godot --editor --path game
```

Al ejecutar el proyecto, pasa el cursor sobre un juego, elige **ISO** o **Carpeta** para indicar tu copia y pulsa **Compilar**. Cuando termine, haz clic en el logo del juego.

### Ediciones compatibles
Una carpeta instalada necesita `Data.dat` (o una carpeta `data/` descomprimida), `Voice.dat`, `Region.dat` y el `.exe` original, que solo se lee y nunca se ejecuta. Yugi admite las ediciones europea/española y estadounidense; Kaiba y Joey, las inglesas. El disco estadounidense original de Yugi, de 165 cartas, necesita además el disco estadounidense de Kaiba de diciembre de 2003.

### Dónde se guarda todo
| Contenido | Ruta |
|---|---|
| Recursos convertidos | `PoC Data/resources/` |
| Packs `.zip` y texturas HD | `PoC Data/packs/` |
| Partidas, mazos y repeticiones | `PoC Data/saves/` |
| Ajustes del launcher | `PoC Data/content.cfg` |

### Informar de un fallo
Si el fallo es de los duelos modernos, escríbelo en [este fork](https://github.com/dani71153/Yu-Gi-Oh-Power-of-Chaos-Remake/issues). Si también ocurre en la versión original, va mejor en el [proyecto de Johanfer12](https://github.com/Johanfer12/Yu-Gi-Oh-Power-of-Chaos-Remake/issues). No adjuntes archivos del juego.

---

## Créditos y licencias

- **Basado en [Power of Chaos Remake](https://github.com/Johanfer12/Yu-Gi-Oh-Power-of-Chaos-Remake) de Johanfer12** y sus colaboradores: suyos son el motor, el launcher, el importador y la versión para Android.
- **Duelos modernos de Yugi y Kaiba:** [dani71153](https://github.com/dani71153).
- **Licencias:** las herramientas listadas en [NOTICE](NOTICE) se ofrecen bajo [Apache-2.0](LICENSES/Apache-2.0.txt). El resto del código del proyecto original no indica licencia. Los componentes de terceros conservan las suyas: consulta [THIRD_PARTY_NOTICES.md](THIRD_PARTY_NOTICES.md).
- **Proyecto no oficial**, sin afiliación ni respaldo de los titulares de Yu-Gi-Oh! ni de los juegos originales. Las cartas y los personajes que aparecen en las capturas pertenecen a sus titulares.
