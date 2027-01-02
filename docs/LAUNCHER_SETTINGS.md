# Ajustes del launcher

El engranaje de abajo abre el menú **General** (volumen, imagen, velocidad, textos, gráficos y
partida), igual para los tres juegos. Cada juego importado tiene su propio engranaje bajo el logo,
con sus pestañas: **Duelo** (interfaz, panel de carta y manejo), **Efectos** (animaciones de robo,
ataque, sacrificio y fusión), **Mesa** (mano, cámara, campo y daño), **Premios** (cartas por duelo)
y **Rival** (mazos de la IA y sus trampas). Los usan Yugi y Kaiba. Kaiba guarda los suyos aparte y,
hasta que los cambies, empieza con una copia de los de Yugi. Joey no tiene engranaje porque aún no
usa ninguno. El silencio se controla con el botón
de sonido exterior, sin una casilla duplicada en ajustes. Se conserva el idioma de la
esquina superior; el selector redundante del panel se ha retirado.

- **Aspecto:** Estirado ocupa la ventana completa; Original sin fondo conserva 4:3
  con bandas negras; Overlay conserva 4:3 y las ilustraciones exteriores actuales
  de cada duelo. Los menús conservan su composición original en el modo Overlay.
- **Fondo personalizado:** en **Importar más recursos**, elige **Importar fondo de
  duelo** y selecciona un PNG, JPEG o WebP. Se activa Overlay y se usa la misma
  imagen alrededor del tablero en los tres juegos. La imagen se escala con recorte
  centrado y conserva sus proporciones. La copia queda en el dispositivo. Usa
  **Restaurar fondo original** para recuperar las ilustraciones de cada juego.
- **FPS:** 30, 60 o Display. Display consulta el monitor actual, usa sincronización
  vertical y actualiza el límite al cambiar de monitor; si no informa frecuencia,
  utiliza 60. Los límites 30/60 desactivan VSync para respetar la selección.
- **Simulación:** Normal o 2×. Se aplica al entrar al juego y escala el tiempo de
  escenas, animaciones y lógica. No cambia los 30 ticks por segundo simulado del
  motor nativo. El launcher permanece a velocidad normal.

- **Juego rápido:** opcional y desactivado por defecto. En los tres juegos omite
  introducción, salida, barridos entre escenas, reacciones de personajes y voces.
  Conserva música, efectos, janken, reglas y resultados. La presentación original
  se recupera al desactivarlo.

- **Traducciones:** Originales o Mejoradas (ES), sólo para nombres y descripciones
  de las 771 cartas de los tres juegos. Parte de fuentes comunitarias públicas
  (YAML Yugi y CDBEsp) y adaptaciones revisadas para conservar los efectos del
  inglés histórico; no se presenta como traducción oficial. La primera activación
  prepara el paquete con una descarga aproximada de 110 MB. Los textos guardados
  funcionan sin conexión y el arranque no inicia descargas. Si la preparación
  falla, se usan los textos importados. Desactivarlo restaura esos textos.
  Ver [fuentes y cobertura](CARD_TRANSLATIONS.md).

- **Campo** (solo Yugi): Egipcio, Limpio u Original. Los dos modernos tienen una mesa por cada
  magia de campo. Las imágenes son propias, las dibuja `tools/modern_fields.py` y van en
  `game/assets/fields`; las casillas no cambian de sitio (`duel_modern_field.gd`).
- **Campo** (Kaiba): Arena KC, Torre KC, Mundo virtual, Estación orbital, Cubo cuántico, Limpio u
  Original. Cada magia de campo cambia el suelo que se ve bajo las casillas y alrededor de la mesa.
  Las imágenes son propias, las dibuja `tools/modern_fields_kaiba.py`. Con la cámara Original un
  escenario (`tools/field_decks_kaiba.py`) llena la pantalla alrededor de la mesa. Mano, Cámara, Barra de fases,
  Panel de carta, Retratos, Daño, Ambiente y Color de atributo también funcionan con Kaiba.
- **Mesa en 3D** (`table_depth`, solo Kaiba, pestaña Mesa; con la cámara inclinada; no en repeticiones): Sí
  (de por defecto) o No. El campo es un modelo en 3D con el suelo de juego hundido y las orillas altas, donde
  descansan los mazos, los cementerios y la magia de campo. La tienen Arena KC, Torre KC, Mundo virtual,
  Estación orbital, Cubo cuántico y Limpio; la Original sigue plana. Con No se ve siempre la mesa plana (`duel_table_kaiba.gd`; cada mesa, en su archivo de
  `tables_kaiba/`). Sus imágenes y su modelo son propios y los empaqueta `tools/sunken_table_kaiba.py` en
  `game/assets/tables`.
- **Color de atributo** (Yugi y Kaiba; no en el tutorial ni la demo): la casilla de cada monstruo boca
  arriba brilla con su atributo, con un destello al invocarlo (`duel_attribute_glow.gd`).
- **Ambiente del campo** (Yugi y Kaiba; no en el tutorial ni la demo): con una magia de campo activa,
  hojas, niebla, burbujas, viento o arena en los bordes, entre la mesa y las cartas
  (`duel_ambient.gd`). En Kaiba, con el relieve del campo puesto, lo que hace es moverlo: olas, lava,
  nubes, pinos; apagado, el paisaje se queda quieto.
- **Relieve del campo** (`land_look`, solo Kaiba, pestaña Mesa; con cualquiera de las mesas de Kaiba Corp,
  no en Limpio ni Original): con una magia de campo, debajo de la mesa aparece su paisaje en 3D y se queda
  hasta que el campo se va. Natural (el de por defecto), Hexágonos (el mismo terreno en una maqueta que
  sube y baja) u Original (solo el suelo dibujado). Forest no lleva un paisaje modelado: se quedan los pinos
  holográficos y el circuito de su entrada, iguales en Natural y en Hexágonos (`duel_relief_kaiba.gd`; cada
  campo, en su archivo de `lands_kaiba/`).
- **Efectos del campo** (`land_life`, solo Kaiba, pestaña Efectos; con el relieve y el ambiente del campo
  puestos): lo que ese paisaje hace con las cartas. Completo (el de por defecto): rodea a los monstruos que
  ganan fuerza, responde a los golpes y a los monstruos pesados, llena las casillas que se vacían y se mete
  por las grietas de la mesa. Suave: solo rodea a los monstruos. No: nada (`duel_relief_alive_kaiba.gd`).
- **Ayudas del cursor** (Yugi y Kaiba; no en el tutorial ni la demo): Modernas u Originales. En
  Modernas, al señalar un campo, un equipo o una carta continua se iluminan los monstruos a los que
  afecta, con lo que esa carta les da o les quita según el motor, y los equipados llevan un sello
  (`duel_aids.gd`). En Originales salen los iconos azules (`duel_affect.gd`).
- **Daño en el campo** (Yugi; no en el tutorial ni la demo): la mitad de cada jugador se
  agrieta con 6000, 4000, 2000 y 1000 LP o menos, una pérdida de 1000 o más parte la piedra y
  al recuperar LP las grietas se sellan con oro. `tools/field_damage.py` genera los mapas de
  `game/assets/damage` y `duel_field_damage.gdshader` los anima (`duel_field_damage.gd`).
- **Daño en el campo de Kaiba** (`damage_look`, en la misma fila de la pestaña Mesa): Blindaje roto (el
  de por defecto: el cristal de la mesa se raja y por los huecos se ve la maquinaria), Fallo del
  sistema (a la proyección se le caen los hexágonos y debajo queda código) u Original (la mesa no se
  daña). Mismos cortes de LP que en Yugi. Un golpe de 1000 o más revienta el suelo en 3D; pagar LP por
  una carta propia no cuenta como golpe. Al recuperar LP una línea de luz lo repara
  (`duel_field_damage_kaiba.gd`). Los mapas y la maquinaria los dibujan `tools/field_damage_kaiba.py`
  y `tools/field_damage_kaiba.gd`. En las mesas en 3D, Blindaje roto abre el suelo de verdad: las planchas
  caen al foso y debajo se ven ventiladores, engranajes, émbolos, placas y cables en marcha; con 1000 LP o
  menos todo pasa a luz de emergencia. Ahí los golpes de 1000 o más y los ataques directos abren además un
  hueco que se cierra solo (`duel_damage_pit_kaiba.gd`, `duel_damage_breach_kaiba.gd`; las imágenes las
  empaqueta `tools/table_pit_kaiba.py`). Quien tenía apagado el daño empieza en Original.
- **Ancho de la mesa** (`table_width`, solo Kaiba, pestaña Mesa; con la cámara inclinada y el aspecto
  Estirado): Completo (el de por defecto), 10 % menos o 18 % menos. Estirado ensancha la mesa un 33 % y
  aplasta las cartas; una mesa más estrecha les devuelve altura. La mano, los LP y los menús no cambian.
- **Mazo** (`deck_look`, solo Kaiba, pestaña Mesa; con la cámara inclinada): Bloque (el de por defecto:
  el mazo, el cementerio y las fusiones son un montón con altura real y se ve el canto de las cartas),
  Bandeja (además descansan en una bandeja de acero con luces que los inclina hacia ti) u Original (la
  pila del juego). Con la cámara original se ve siempre la pila del juego (`duel_pile_kaiba.gd`).
- **Panel de carta** (Yugi y Kaiba): Ficha, Carta grande u Original (`duel_card_panel.gd`). Los
  modernos enseñan ATK y DEF en grande, en verde o rojo si en el campo han cambiado, y los LP en
  recuadros (`DuelLifePoints.modern`). El tutorial y la demo conservan el original porque
  señalan sitios de ese panel. Los iconos son propios, los dibuja `tools/panel_icons.py` y van en
  `game/assets/panel`.
- **Estilo del panel** (solo Kaiba, pestaña Duelo): Clásico (el de por defecto: carcasa blanca con el
  medidor de vida del juego original), Acero, Holograma o Cuántico. Cambia la columna izquierda y los
  LP (`duel_kaiba_skin.gd`); las imágenes son propias, las dibuja `tools/duel_panel_kaiba.py`.
- **Barra de fases** (solo Kaiba, pestaña Mesa): A juego con el panel, Cápsula, Raíl, Pista de datos,
  Separada o Junta. Las tres nuevas caben en el pasillo central sin tocar las casillas; con
  Cápsula y Raíl el turno va abajo a la izquierda, bajo el deck de fusión, y con Pista de datos, dentro de la
  barra (`duel_phase_kaiba.gd`). Yugi conserva la suya.
- **Menú de fusión** (solo Kaiba, pestaña Duelo; en PC): Consola (el de por defecto: el monstruo en
  grande con sus materiales conectados y las demás fusiones debajo), Reactor (las fusiones giran como
  hologramas sobre la mesa) u Original. Con los dos nuevos, un visor arriba enseña los materiales que
  llevas y solo quedan encendidas las cartas que sirven (`duel_fusion_menu.gd`,
  `duel_fusion_visor.gd`). Las imágenes las dibuja `tools/duel_menu_kaiba.py`.
- **Listas de cartas** (Kaiba, pestaña Duelo; en Yugi se llama Cementerio): Vista nueva u
  Original. En Kaiba cambia también las ventanas para elegir u ordenar cartas (Monster Reborn,
  búsquedas en el mazo): todas a la vista, sin deslizar y sin
  el aviso previo («Selecciona en la lista…»). Mantener el clic derecho deja ver la mesa
  (`duel_pick_menu.gd`).
- **Retratos en los LP** (solo Yugi, con el panel moderno): Yugi sale de los datos del juego; el
  del jugador es la ilustración de una carta o una imagen propia, que se copia como
  `portrait.webp` junto a los ajustes (`portrait_picker.gd`). En LAN el rival lleva su inicial.
- **Arrastrar cartas** (Yugi y Kaiba en PC): se suelta una carta de la mano en una casilla para
  jugarla; el clic derecho sin soltarla alterna las acciones que permite el motor
  (`duel_card_drag.gd`). Con «Casillas: Automáticas» también decide la casilla. El clic normal
  no cambia.
- **Robo de turno** (Yugi y Kaiba en PC): Automático, como el original, o Manual: la fase de robo
  espera a que el jugador haga clic en su mazo, tire de la carta o pulse Intro
  (`DuelBase.manual_draw`). Los robos por efecto siguen solos y las repeticiones no cambian.
- **Cartas activables** (Yugi y Kaiba): marca en tu turno las magias (verde) y trampas (rosa) que puedes
  activar en ese momento, en la mano y en la mesa. Borde y sello, Borde, Sello o No. Lo decide el
  motor, con la misma regla que ofrece Activar en el menú de la carta.
- **Enlace de equipo** (Yugi y Kaiba; necesita Ayudas del cursor en Modernas): une el equipo con su
  monstruo al pasar el cursor por cualquiera de los dos. En Yugi es luz: Rayo, Destellos, Trenza o No.
  En Kaiba son datos de casilla a casilla: Conexión (un cable fino), Flujo de datos (una cinta de
  código) o No.
- **Monstruos invocables** (Yugi y Kaiba): Sello o No. Sello azul en los monstruos de la mano que puedes
  invocar; se apaga al gastar la invocación del turno.
- **Animación de robo** (Yugi y Kaiba; no en el tutorial ni la demo): Giro, Destino (enseña en
  grande la carta del turno propio; el resto usa Giro) u Original (`duel_draw_fx.gd`).
- **Ataque** (Yugi y Kaiba; no en el tutorial ni la demo): Moderno u Original (la espada). En Moderno
  la carta se levanta, una flecha señala el objetivo con el resultado previsto según los ATK/DEF a
  la vista (sin contar efectos ni cartas ocultas) y embiste (`duel_attack_fx.gd`). Al chocar dos
  monstruos saltan chispas, lascas y polvo de la mesa, más cuanto mayor es la diferencia.
  El ataque directo llena la pantalla y la rompe como un cristal; si acaba el duelo, a cámara lenta
  (`duel_direct_fx.gd`). En Kaiba lo decide *Ataque directo*.
- **Pestaña Ataque** (solo Kaiba): reúne Ataque, Flecha de ataque, Ataques de monstruo, Campeones,
  Dragones, Ataque directo y Temblor del ataque. En Yugi siguen en Efectos.
- **Ataques de monstruo** (Yugi y Kaiba; con Ataque en Moderno): Automático, Completo,
  Corto o No. Reaper of the Cards ataca con su figura (`duel_attack_star.gd`) y
  67 monstruos golpean según su familia (`duel_attack_families.gd`): Sombra (los demonios envuelven al rival en el Reino de las Sombras, con el ojo de Udjat; a los zombis los ayudan manos que salen de la tumba),
  Hechizo (lanzadores y hadas), que atacan desde su casilla, y Tajo (guerreros) y Garra (bestias,
  dinosaurios y reptiles), que embisten y se paran ante el rival. En Completo la carta se queda en su casilla y ataca su figura; en Corto la carta embiste
  como siempre y solo cambia el golpe; Automático saca la figura la primera vez en cada duelo.
- **Campeones** (`champion_look`, solo Kaiba, pestaña Ataque; con Ataques de monstruo activos): cuando el
  ataque a la vista de una carta supera al original (un equipo, un campo), en vez de su arma sale en
  persona el campeón de su familia, o el propio Dark Magician o Skull Knight. Mystic Horseman,
  Vorse Raider, La Jinn, Battle Ox, Gate Guardian, Relinquished, Cosmo Queen, Judge Man, Rabid Horseman,
  Great Moth, Harpie Lady Sisters, Launcher Spider, Zoa, Metalzoa y Serpent Night Dragon tienen ataque
  propio y atacan siempre en persona, superen o no a su original (cuatro de ellos también pueden
  ir sin el cuerpo: Figuras propias). Se giran (el de por
  defecto: aparece mirándote y se vuelve hacia la carta que ataca), Te miran (se queda de cara a ti) o
  No (la carta usa siempre su arma). Qué arma y qué campeón lleva cada carta está en
  `duel_strikes_cards_kaiba.gd`.
- **Figuras propias** (`body_look`, solo Kaiba, pestaña Ataque; con Ataques de monstruo activos): cómo
  atacan Vorse Raider, Battle Ox, Judge Man y Harpie Lady Sisters. Con Figura (el de por defecto) sale
  el monstruo en persona; con Solo el arma, sin el cuerpo, una media luna de acero que vuelve como un
  bumerán, una guillotina, dos mazas que se cierran o tres aves de cuchillas
  (`duel_strikes_bare_kaiba.gd`), aunque la carta esté potenciada. Con Campeones en No siempre es solo
  el arma.
- **Dragones** (`dragon_look`, solo Kaiba, pestaña Ataque; con Ataques de monstruo activos): cómo salen
  Blue-Eyes Ultimate Dragon, Red-Eyes B. Dragon y Red-Eyes Black Metal Dragon al atacar. Cuerpo de luz
  (el de por defecto: cubos de luz que se vuelven acero y forman el dragón entero, con patas, cola y
  alas) o Compuerta (la carta se abre en dos hojas y suben desde un hangar). Al acabar no queda nada en
  la mesa (`duel_dragon_bodies_kaiba.gd`).
- **Ataque directo** (solo Kaiba, pestaña Ataque; con Ataque en Moderno): En la mesa (el de por
  defecto: el golpe del monstruo revienta el suelo de quien lo recibe, más cuanto mayor es el daño;
  la onda corre hasta sus LP y el hueco se cierra solo), Mesa y pantalla (además se agrietan los
  bordes de la pantalla si te pegan a ti) o Pantalla rota (como en Yugi). El golpe que acaba el
  duelo rompe la pantalla entera con los tres (`duel_attack_kaiba.gd`, `duel_direct_kaiba.gd`). El
  hueco sigue a *Daño en el campo*: en Original no se abre (`duel_damage_gash_kaiba.gd`).
- **Flecha de ataque** (Yugi y Kaiba; con el ataque Moderno): Lanza (dorada), Galones o Rayo (color del
  atributo del atacante). Siempre recta (`duel_attack_arrow.gd`). En Kaiba: Digital (galones de luz
  entre dos raíles), Galones o Rayo (`duel_arrow_kaiba.gd`).
- **Temblor del ataque** (Yugi y Kaiba, con el ataque Moderno): Fuerte, Suave o No. La mesa tiembla
  cuando chocan dos monstruos, según la diferencia, y toda la pantalla en un ataque directo
  (`duel_shake.gd`).
- **Temblor al invocar** (en Yugi, pestaña Mesa; en Kaiba, pestaña Ataque): No o de 25 % a 200 %. La mesa tiembla al caer un
  monstruo boca arriba, según su nivel y su ATK (`duel_slam.gd`).
- **Salto de las cartas** (en Yugi, pestaña Mesa; en Kaiba, pestaña Ataque): con ese temblor, las demás cartas de la mesa dan
  un saltito, más alto cuanto más fuerte es el monstruo (`duel_card_hop.gd`).
- **Barra de fases** (Yugi y Kaiba, pestaña Mesa; con la barra central): Separada deja ver el ojo de la
  mesa entre M1 y BP y pone el turno a la izquierda; Junta, todo en una fila.
- **Ojo del milenio** (solo Yugi, pestaña Mesa; con la barra Separada): en el centro de la mesa.
  Completo brilla si atacas, se pone rojo si te dañan y turquesa con magias y trampas; Corto solo
  cambia la gema en los combates; Original deja la mesa sin él (`duel_millennium_eye.gd`).
- **Magias y trampas** (Yugi y Kaiba; no en el tutorial ni la demo): Automático, Completo, Corto u
  Original. La carta se activa sobre su círculo o su sello (`duel_spell_fx.gd`). Automático la muestra
  entera la primera vez y corta si se repite; una carta que sigue en la
  mesa solo brilla. Un clic la salta. Agujero Oscuro, Trap Hole y Fuerza de Espejo tienen efecto
  propio, que sigue las destrucciones que ordena el motor.
  También Raigeki, Monster Reborn, Swords of Revealing Light, Change of Heart y Pot of Greed
  (`duel_spell_stars.gd`); la olla y las alas de Change of Heart se recortan de la carta instalada y ninguno deja nada en la mesa.
  Otras 33 cartas van por familias (`duel_spell_families.gd`): equipos, campos, daño, curación,
  Reinforcements, Castle Walls, Stop Defense, De-Spell y Remove Trap. Las cifras y las flechas son la
  diferencia real de ATK/DEF que calcula el motor; equipos y curaciones usan la activación corta.
  Ocho monstruos siguen este mismo ajuste (`duel_monster_fx.gd` y `duel_monster_flips.gd`): Man-Eater
  Bug, Hane-Hane, Wall of Illusion, Kuriboh (quita el daño a los LP sin parar el ataque), Trap Master,
  Armed Ninja, Reaper of the Cards y The Stern Mystic. También la victoria con las cinco piezas de Exodia.
  Las nueve restantes tienen efecto propio (`duel_spell_tricks.gd`): Fissure, Card Destruction,
  Graceful Charity, Dragon Capture Jar, Two-Pronged Attack, Anti Raigeki, Spellbinding Circle, Waboku
  (la cúpula vuelve un instante cada vez que para un ataque) y Reverse Trap.
  De-Spell envuelve la carta en una cinta escrita y la borra; Remove Trap la arranca con una cadena;
  el duelo espera a las dos (`wait_for`, en `duel_presentation.gd`).
- **Estilo de magia** (solo Kaiba, pestaña Efectos): Proyector construye la carta línea a línea con un
  haz y la deshace en cubos; Circuito manda corriente por los canales de la mesa y la carta sube como
  un chip. Las trampas son una alerta roja con los dos (`duel_spell_kaiba.gd`). En Kaiba, Ayudas del
  cursor está en la pestaña Mesa.
- **Estilo de trampa** (solo Kaiba, pestaña Efectos): Centro sube la carta al medio de la pantalla;
  Casilla hace la misma alerta sobre su sitio, con la mesa a la vista, y dura menos.
- **Agujero Oscuro** (solo Kaiba, pestaña Efectos): cómo se ve Dark Hole. Con Pozo la mesa se hunde en
  espiral y los monstruos resbalan hasta el agujero del fondo; con Colisionador dos cañones suben a los
  lados y el agujero nace en el aire, donde chocan sus rayos (`duel_magic_hole_kaiba.gd`). Sigue a Magias
  y trampas: en Corto va al doble de rápido y en Original no sale.
- **Velocidad de efectos** (Yugi y Kaiba): Rápida (1,4×), Normal o Pausada (0,65×). Ritmo de las
  animaciones de magias y trampas; los tiempos que marca el motor no cambian.
- **Sacrificio** (Yugi y Kaiba; no en el tutorial ni la demo): Moderno u Original. En Moderno las cartas
  elegidas se levantan sobre un sello, se deshacen en energía del color de su atributo y esa energía
  trae al monstruo; con dos sacrificios la entrada es mayor (`duel_tribute_fx.gd`). En Kaiba se
  deshacen en cubos de datos que construyen al nuevo, y hay además Corto (`duel_tribute_kaiba.gd`). En
  Kaiba este ajuste manda también en las invocaciones especiales, que bajan por un portal, y en los
  monstruos de ritual, que rompen la simulación (`duel_special_kaiba.gd`).
- **Fusión** (Yugi y Kaiba; no en el tutorial ni la demo): Moderno u Original. En Moderno los materiales
  giran sobre un remolino, se funden y el monstruo sale de la silueta (`duel_fusion_fx.gd`). En Kaiba
  se conectan a un reactor, y hay además Corto (`duel_fusion_kaiba.gd`).
- **Cartas por victoria** (Yugi y Kaiba): Original (1 por duelo y 3 por match) o de
  1 a 5: esa cantidad por duelo y el doble por match.
- **Cartas por derrota** (Yugi y Kaiba): Ninguna, como el original, o de 1 a 5 al perder
  un duelo o un match completo. Rendirse no da cartas.
- **Premios** (Yugi y Kaiba): Al azar, como el original, o Nuevas primero, que reparte
  antes las cartas que faltan en la colección y completa con repetidas.
- **Tienda de cartas** (solo Kaiba, pestaña Tienda): Sí o No. Cada duelo da créditos y con ellos se compra
  la carta que se quiera, sin azar: 1.000 al ganar, 400 al perder o empatar, 1.000 más la primera vez que se
  vence a un deck y 200 por acabar con más de 4.000 puntos de vida; rendirse no paga. Las cartas cuestan 100,
  400, 1.000 o 2.000. También se marcan deseadas, que salen primero en los premios; se venden las copias que
  pasan de tres, a mitad de precio; y se completa de una vez un deck propio o uno ya vencido del rival. Se
  entra desde el menú principal, desde construcción de deck y desde el panel del final del duelo, que
  sustituye a YOU GET. Con No, todo queda como en el original.
- **Créditos por duelo** (pestaña Tienda): Normales, Dobles o Triples.
- **Impresión láser**, **Puerta blindada**, **Maletín de Kaiba** y **Aviso sin créditos** (pestaña Tienda): las
  animaciones de comprar una carta, una de 2.000, un mazo entero y de no alcanzar. Completa, Corta o Sin
  animación (el aviso, solo con o sin ella), y cada una con su velocidad: Lenta (0,7×), Normal, Rápida (1,5×)
  o Muy rápida (2,2×). La carta ya es tuya al pulsar: un clic salta la animación.
- **Decks de Yugi** (solo Yugi): Originales; Variados, que mezcla los originales,
  ocho nuevos y los tuyos sin repetir el último; Nuevos y tuyos; o Elegidos, los que se
  pongan «En juego» en la lista de abajo. Los nuevos son magos, dragones, demonios, guerreros,
  mar, bosque, Exodia y quemadura, con cartas del propio juego de Yugi
  (`rival_deck_choice.gd`). La dificultad sigue subiendo o bajando con la colección y la
  racha, como en el original. Un match conserva el mismo deck.
- **Decks de Kaiba** (solo Kaiba): Originales, con la regla del juego; Variados, que mezcla los suyos y los
  tuyos sin repetir el último; o Elegidos, los que tengan puesto «En juego» en sus maletines. Los que
  llevan cartas del juego de Yugi siguen esperando a que tengas cartas de otro juego.
- **Piezas de Exodia** (solo Yugi), **Tu mano** (solo Kaiba), **Cartas boca abajo** y **Card
  Destruction** (Yugi y Kaiba): quitan por separado las
  [trampas de la CPU original](TRAMPAS_DE_LA_CPU.md). Vienen como en el original. Se fijan al empezar cada duelo, se guardan con él y con su repetición, y no se
  aplican en LAN.
- **Juego de Yugi** o **Juego de Kaiba**: Original o *Usa bien sus cartas*, que enseña a la IA a jugar
  las cartas que el original lleva y casi nunca usa (`duel_ai.gd`, detalles en
  [las trampas de la CPU](TRAMPAS_DE_LA_CPU.md#cartas-que-no-sabe-usar)). Se guarda con el
  duelo igual que los tres anteriores.
  En Kaiba hay una tercera opción, *Estratega*: antes de usar una magia, invocar, cambiar
  posiciones, atacar o responderte con una trampa, ensaya las jugadas posibles en copias del duelo
  y hace la que mejor acaba. Su turno dura de uno a tres segundos más, con la mesa en marcha. Juega siempre limpio: los tres ajustes
  anteriores quedan en su versión justa mientras está puesta
  ([cómo funciona](TRAMPAS_DE_LA_CPU.md#kaiba-estratega)).
- **Sus decks**: abre la lista de decks del Rival. En Yugi, `rival_decks_screen.gd`; en Kaiba, los
  maletines (`cases_kaiba.gd`).

## Decks del Rival

La lista reúne los 8 decks originales, los 8 nuevos y los del jugador. En cada uno se ven sus
cartas, se decide si puede tocar al azar («En juego» / «Fuera») y se le puede **retar**
directamente. *Ocultar hasta enfrentarlo* tapa las cartas de un deck del juego hasta terminar
un duelo contra él.

Los decks del juego no se modifican: se duplican. Los propios se crean, importan (`.ydc`),
editan y borran. El editor (`rival_deck_editor.gd`) es el constructor normal con todas las
cartas de Yugi disponibles; no toca la colección ni el deck del jugador. Avisa de las cartas
que la IA no sabría usar con los ajustes actuales. Un deck incompleto se guarda, pero no
entra en juego hasta tener entre 40 y 80 cartas.

Todo se guarda en `rival_decks.json`, junto a la partida. Teclado: arriba/abajo eligen deck,
Enter lo pone en juego o lo quita, izquierda/derecha recorren los botones y Escape cierra.

### Los maletines de Kaiba

Cada deck es un maletín de la sala de mazos de Kaiba Corporation: sus 19 decks y los del jugador,
en las pestañas Todos, Originales y Tuyos. Al elegir uno se abre y enseña sus cartas en la espuma,
con su dificultad, su carta estrella y cómo juega. Hace lo mismo que la lista de Yugi: En juego,
Retar, Duplicar y editar, Nuevo, Importar, Editar, Borrar y *Ocultar hasta enfrentarlo*. El editor
(`rival_deck_editor_kaiba.gd`) deja usar todas las cartas de Kaiba y no toca la colección.

Se guarda aparte, en `rival_decks_kaiba.json`. Ganar a un deck hecho por el jugador paga los
créditos normales de la tienda, pero no el premio de la primera victoria.

## Guardado y controles

Las preferencias se guardan en la sección `launcher` de `PoC Data/content.cfg`,
conservando los otros ajustes, incluso antes de importar recursos. Valores iniciales:
Overlay, Display, velocidad Normal, Juego rápido desactivado y traducciones Originales.
Volumen y silencio mantienen su guardado existente.

Clic sobre un selector avanza su valor, o lo retrocede en su flecha izquierda.
Arriba/abajo eligen fila o las pestañas, izquierda/derecha
cambian el valor, Enter activa la fila y Escape cierra el panel.

La ventana PC se crea maximizada desde `project.godot`, antes del arranque de
escenas. Ya no aparece primero a 1200×900 para maximizarse después. El aspecto
guardado se aplica a las escenas; `--window=ANCHOxALTO` sigue permitiendo forzar
un tamaño para las herramientas.

La navegación aplica el aspecto de destino de forma centralizada; retirar la escena
anterior no puede restaurar otro aspecto después de crear la nueva. La biblioteca
se reconoce como launcher al salir bajo negro, evitando capturar su formato expandido
como si fuera una pantalla original.

## Validación

23 de octubre de 2026, Godot 4.7.2, Windows, ANGLE/D3D11 (RTX 4060):

- `launcher_settings_test.gd`: headless y renderizado; ciclos de selectores, ratón,
  teclado, persistencia, conservación de otras secciones, los tres juegos en cada
  aspecto, coordenadas nativas del puntero, regreso al launcher, FPS/VSync y reloj
  nativo a 30/60 FPS con velocidades 1×/2×.
- `duel_margins_test.gd`: headless y renderizado; fondos, sombreado, entrada,
  redimensionado 4:3/16:9/21:9 y regreso al menú en los tres juegos.
- `startup_window_test.gd`: renderizado en los tres aspectos guardados; modo
  maximizado antes de boot, tamaño estable después y override explícito 1280×720.
  Evidencia en `artifacts/startup-window/`.
- `launcher_exit_test.gd`: renderizado; fundido negro antes del cambio de aspecto
  al abrir los tres juegos.

Las ejecuciones finales terminan con código 0. Evidencia local en
`artifacts/launcher-settings/`: registros y capturas `settings*.png`.

Ejemplo desde PowerShell en la raíz PC (usar siempre almacenamiento de prueba):

```powershell
. '..\ENTORNO.ps1'
& $env:POC_GODOT_EXE --headless --path game --script res://tests/launcher_settings_test.gd -- '--storage=E:/PoW Remake/PortTesting/artifacts/launcher-settings/runtime'
```

Para sondas con ventanas de tamaño fijo, añadir `--windowed` antes de `--script`.

Los FPS son el límite solicitado; no implican una medición de rendimiento garantizado.

## Publicación de shaders y juego rápido

La exportación pública incluye `.gdshaderinc`: el shader del janken y el de la onda
del cursor dependen de `native_scale.gdshaderinc`. Omitirlo deja sin renderizar las
manos giradas pese a que los PNG y la mano del jugador estén presentes. La prueba
`test_public_shaders_include_their_dependencies` revisa los includes de todos los
shaders publicables y exige que sus fuentes existan y estén permitidas.

`janken_hand_visibility_test.gd` compara capturas con y sin la mano del rival,
con renderizado real y recursos del usuario. `quick_play_test.gd` comprueba en
Yugi/Kaiba/Joey la entrada directa al janken, salida al menú, ausencia de barridos,
retratos y esperas de voces, conservación de efectos y persistencia. El modo normal
sigue usando las escenas originales.
