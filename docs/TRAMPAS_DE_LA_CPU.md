# Las trampas de la CPU

Cómo hacía trampa Konami en *Power of Chaos: Yugi the Destiny*. No son cosas de este
remake: el motor es un porte del ejecutable original y las conserva por defecto. Entre
paréntesis va la rutina original; el código está en `game/duel/core/`.

Las tres que afectan al juego de Yugi se pueden quitar, cada una por su lado, en
Configuración → **Rival**. Al final se explica qué cambia.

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

## 4. Otra mirada a la mano, sin uso en Yugi

Para colocar Magic Jammer o Imperial Order, la CPU comprueba si tienes magias en la mano
(`FUN_00581e40`). Esta vez la comprobación funciona, pero esas cartas no forman parte del
juego de Yugi.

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

Los ajustes van en los bits 16 a 19 de las opciones del duelo, que el original no usa. Una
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

## Cómo aprovecharlo

- Contra Exodia no esperes: la CPU suele tener las piezas tras robar unas 20 cartas (con la baraja
  original).
- Coloca boca abajo monstruos con mucha DEF. Puede que la CPU sepa cuánto tienen, pero ataca
  como si no lo supiera.
