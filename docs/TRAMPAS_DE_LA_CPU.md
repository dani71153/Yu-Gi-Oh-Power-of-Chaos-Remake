# Las trampas de la CPU

Cómo hacía trampa Konami en *Power of Chaos: Yugi the Destiny*. No son cosas de este
remake: el motor es un porte del ejecutable original y las conserva tal cual. Entre
paréntesis va la rutina original; el código está en `game/duel/core/`.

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

## Cómo aprovecharlo

- Contra Exodia no esperes: la CPU suele tener las piezas tras robar unas 20 cartas.
- Coloca boca abajo monstruos con mucha DEF. Puede que la CPU sepa cuánto tienen, pero ataca
  como si no lo supiera.
