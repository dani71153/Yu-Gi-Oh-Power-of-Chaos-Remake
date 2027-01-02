# Las trampas de la CPU

Cómo hacía trampa Konami en *Power of Chaos: Yugi the Destiny*. No son cosas de este
remake: el motor es un porte del ejecutable original y las conserva por defecto. Entre
paréntesis va la rutina original; el código está en `game/duel/core/`.

Las que afectan a cada juego se pueden quitar, una por una, en Configuración → **Rival**. Al
final se explica qué cambia. *Kaiba the Revenge* usa el mismo motor: las trampas 2, 3 y 4 también
están en él, y sus diferencias se cuentan en su apartado.

## 1. El corazón de las cartas: Exodia amañado

Al barajar, el motor busca las cinco piezas de Exodia en el mazo de la CPU y sube cada una
a un puesto al azar entre las 20 primeras cartas (`FUN_005426d0` y `FUN_00542630`). Con tu
mazo no lo hace.

Medido con 20 000 barajados y el mismo mazo de 40 cartas en los dos lados:

| | CPU | Jugador |
|---|---|---|
| Las cinco piezas entre las 20 primeras cartas | 75,5 % | 2,5 % |
| Cartas que hay que robar, de media, para tener las cinco | 20,8 | 34,2 |

La trampa no es perfecta: al subir una pieza se puede expulsar a otra ya colocada, y por eso
falla uno de cada cuatro duelos. También se repite cuando un efecto obliga a la CPU a barajar.

Uno de los mazos normales de Yugi (`cpu04`) lleva las cinco piezas, así que esto ocurre en
el juego original sin tocar nada.

## 2. Rayos X: ve tus monstruos boca abajo

Para comparar fuerzas, la CPU pone tus cartas boca arriba en la memoria durante un instante,
lee su ATK y DEF reales y las vuelve a tapar (`FUN_0057d6f0` y `FUN_0057d7d0`). Con ese dato
decide:

- si coloca sus monstruos en ataque o en defensa (`FUN_00581bf0`);
- si le conviene gastar Dark Hole (`FUN_005808c0` y `FUN_00580940`).

**En los ataques juega casi limpio.** Si tu monstruo está boca abajo no mira su DEF: supone
que su monstruo más fuerte puede con él (`FUN_0057e440`). Por eso se estrella contra un muro
tapado. Solo usa la DEF real para desempatar entre dos objetivos (`FUN_0057e540`).

## 3. Te mira la mano... y lo hace mal

Antes de usar Card Destruction, la CPU revisa tu mano buscando piezas de Exodia, Raigeki,
Dark Hole, Monster Reborn, Change of Heart o Mirror Force, para tirártelas
(`FUN_00580940`, paso 4).

Pero la trampa tiene un error. La búsqueda devuelve la posición de la carta, o -1 si no
está, y el código solo comprueba que el resultado no sea 0. Como -1 tampoco es 0, la
respuesta siempre es «sí, tiene algo valioso». Hace trampa para nada: usaría la carta igual.

Afecta a los mazos difíciles (`cpuk` y `cpukk`), que llevan una copia.

## 4. Otra mirada a la mano, solo en Kaiba

Para colocar Magic Jammer o Imperial Order, la CPU comprueba si tienes magias en la mano o
tapadas en la mesa. Para Seven Tools of the Bandit y Royal Decree, si alguna de tus cartas
tapadas es una trampa (`FUN_00581e40`). Esta vez la comprobación funciona. Esas cartas no forman
parte del juego de Yugi, pero sí de 12 de los 19 mazos de Kaiba.

## No es trampa, pero se nota: el rival se adapta

El mazo de Yugi depende de tu racha y de cuántas cartas tengas (`0x437c60`). Si encadenas
victorias pueden tocarte los difíciles; si encadenas derrotas, los fáciles. Con el 90 % de
la colección, uno de cada tres duelos es contra un mazo difícil.

## Qué cambia al quitarlas

Medido con duelos simulados de la IA contra un bot sencillo:

| Ajuste | Qué hace la CPU | Efecto medido |
|---|---|---|
| Piezas de Exodia: *Baraja justa* | Baraja como tú | El deck nuevo de Exodia cambia de lista (más robo y defensa) para no perder fuerza. Con él Yugi gana el 66 % de los duelos; con la lista amañada ganaba el 51 % |
| Cartas boca abajo: *No las ve* | Supone 1200 de ATK y de DEF | Contra un bot que juega tapado cambian entre el 60 y el 85 % de los duelos, con un porcentaje de victorias parecido |
| Card Destruction: *Con criterio* | La usa solo si no tiene nada útil en la mano | En `cpuk`, de usar 29 de 34 copias robadas pasa a 10 de 34 |

Los ajustes van en los bits 16 a 21 de las opciones del duelo, que el original no usa. Una
repetición grabada con la baraja justa se ve bien en este remake, pero no en el juego original.

## Cartas que no sabe usar

Esto no es trampa, sino lo contrario: la IA original lleva cartas que casi nunca juega. El
motivo es el orden de su turno. Mira sus magias **antes** de invocar, cuando aún no tiene a
quién equipar, y tras invocar pasa directa a la batalla (`FUN_00583cf0`). Otras cartas no
tienen ninguna regla que las active.

Con *Juego de Yugi: Usa bien sus cartas* da un repaso más a sus magias tras invocar
(`duel_ai.gd`). Medido con duelos simulados; las cantidades son copias usadas de copias
robadas:

| Carta | Original | Usa bien sus cartas |
|---|---|---|
| Legendary Sword | 7 de 29 | 25 de 28 |
| Book of Secret Arts | 14 de 27 | 24 de 25 |
| Dark Energy | 11 de 23 | 24 de 24 |
| Dragon Treasure | 4 de 13 | 11 de 13 |
| Castle Walls | 0 | 10 de 18 |
| De-Spell contra magias de campo | 0 | 11 de 16 |
| Stop Defense | 0 | 3 de 18 |
| Reverse Trap | 0 | 7 de 53 |

Stop Defense y Reverse Trap salen poco porque solo las gasta cuando le sirven. También
aprende a usar Dragon Capture Jar, y elige mejor cuándo jugar Change of Heart.

La dificultad apenas cambia: en 40 duelos por deck, Yugi gana entre 0 y 5 puntos más. Las cartas que ya usaba bien (Trap Hole, Mirror Force,
Waboku, las de daño directo...) no cambian.

Polymerization sí la sabe usar el original, siempre que tenga los materiales y la fusión en su
deck. Tampoco falla Remove Trap: la juega cuando hay una trampa que destruir.

Con todos los ajustes en Original la IA no cambia: 96 duelos simulados, con 6 decks, salieron
idénticos comando a comando a los de la versión anterior a estos cambios. Con la IA mejorada,
12 de 12 repeticiones reprodujeron el mismo resultado.

## En Kaiba

- **Piezas de Exodia:** ningún mazo de Kaiba las lleva, así que ese ajuste no sale.
- **Tu mano: *No la mira*.** Coloca Magic Jammer e Imperial Order si tienes cartas en la mano, sin
  saber cuáles son.
- **Cartas boca abajo: *No las ve*.** Además de lo de la tabla, coloca sus contratrampas por cualquier
  carta tapada, sin saber de qué tipo es, y elige objetivos sin conocer los monstruos tapados. En el
  original, Man-Eater Bug, Barrel Dragon o Change of Heart van a por el más fuerte aunque esté boca
  abajo (`FUN_00564f30`): les pasa a 17 de los 19 mazos.
- **Card Destruction: *Con criterio*.** Afecta a tres mazos. Pasa de usar 9 de 16 copias a 2 de 16.

Con *Juego de Kaiba: Usa bien sus cartas*, medido en 380 duelos simulados con sus 19 mazos y todos los
ajustes activados:

| Carta | Original | Usa bien sus cartas |
|---|---|---|
| Axe of Despair | 15 de 30 | 28 de 29 |
| Black Pendant | 9 de 19 | 17 de 18 |
| Malevolent Nuzzler | 4 de 6 | 6 de 6 |
| Sword of Deep-Seated | 9 de 28 | 21 de 28 |
| Stim-Pack | 19 de 32 | 25 de 31 |
| Snatch Steal | 19 de 63 | 35 de 63 |
| Block Attack | 2 de 27 | 6 de 24 |
| Megamorph | 11 de 93 | 10 de 93 |
| Mesmeric Control | 6 de 46 | 3 de 46 |

Megamorph no sale más, pero sale mejor. El original la gasta en cuanto va perdiendo, aunque no la
necesite. Ahora dobla a un monstruo propio solo para vencer a uno que no podía o para ganar el duelo, y
si la CPU va ganando se la pone al más fuerte del rival para partirle el ATK por la mitad. Mesmeric
Control se guarda para cuando quedan monstruos débiles que no puede atacar en ese turno, o para dejar
quieto a uno peligroso que está en defensa.

Kaiba gana algo más: del 77 al 80 % de los duelos contra un bot sencillo.

## Kaiba: Estratega

*Juego de Kaiba: Estratega* cambia la forma de decidir. La IA original sigue una lista de reglas
fijas. La Estratega ensaya: antes de usar una magia, invocar, cambiar posiciones, atacar o
responder a tu ataque con una trampa, copia el duelo, prueba cada jugada posible, sigue jugando hasta
que Kaiba completa su turno siguiente y se queda con la que mejor acaba. En esos ensayos tú también
juegas: invocas, atacas, colocas trampas, las activas y lanzas magias. Por eso cuenta con que una carta
tuya boca abajo puede ser una trampa. Está en `game/duel/mind/`, y si no la eliges nada de esa carpeta se carga.

**No hace trampa.** En cada copia baraja lo que Kaiba no puede ver: tu mano, tu mazo y tus cartas tapadas.
También el orden de su propio mazo. Repite cada jugada con varios repartos distintos, los mismos para
todas. Sabe qué cartas te quedan entre todas las ocultas, pero no dónde está cada una. Mientras está
puesta, los otros tres ajustes de trampas quedan en su versión justa.

**A quién y cuándo.** También ensaya a qué carta apunta cada magia, y usa por su cuenta cartas que en el
original solo sabían preguntarle a una persona, como *Darkness Approaches*. Y si con sus monstruos puede
acabar el duelo ese turno, lo ve: los pone en ataque y golpea en el orden que hace falta. De un monstruo
tuyo boca abajo no sabe la defensa; supone una corriente.

Medido con sus 19 mazos contra dos robots que llevan monstruos, magias y trampas, uno con mazo fuerte y
otro con mazo medio. Los duelos y los repartos son los mismos para las dos IA:

| Rival | Usa bien sus cartas | Estratega |
|---|---|---|
| Robot fuerte (342 duelos) | gana el 27,8 % | gana el 50,0 % |
| Robot medio (76 duelos) | gana el 40,8 % | gana el 55,3 % |

Contra el robot fuerte, 83 derrotas pasan a victoria y 7 victorias, a derrota; contra el medio, 14 y 3.
Son las cifras cuando le da tiempo a acabar todos los ensayos, como pasa en un procesador de gama media
de 2022. En uno más lento prueba menos jugadas y se acerca más a la IA de siempre. Un robot no es una
persona: estas cifras comparan las dos IA, no dicen cuánto te costará a ti.

Lo que todavía no hace:

- Piensa una decisión cada vez: no planea de antemano una cadena de varias cartas.
- El rival de los ensayos conoce las trampas y magias más comunes, no todas.
- No aprende de un duelo a otro, y su fuerza depende del mazo que le toque.

## Cómo aprovecharlo

- Contra Exodia no esperes: la CPU suele tener las piezas tras robar unas 20 cartas (con la baraja
  original).
- Coloca boca abajo monstruos con mucha DEF. Puede que la CPU sepa cuánto tienen, pero ataca
  como si no lo supiera.
