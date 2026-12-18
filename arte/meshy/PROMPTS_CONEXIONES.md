# Conexiones entre activador y objetivo: el surco (7/12/2026)

Pablo (chat, 7/12): «también diseña el asset que conecte elementos para que quede claro». Va con el activador de agua
(`PROMPTS_ACTIVADOR_AGUA.md`) y responde a la pregunta abierta «¿qué lenguaje visual para "esta pieza manda sobre aquella"?»
por la vía de la **conexión física** (la opción B, el hilo), hecha pieza del mundo y no dibujo de interfaz.

## 1. La idea en una frase

**Del activador sale un surco por el suelo hasta lo que mueve, y por el surco viaja lo mismo que pide el activador.**
El agua corre por el surco del embudo, el fuego corre por el surco del brasero, la cadena se tensa en el surco de la losa y el
pulso viaja por la veta. Así la conexión dice a la vez **qué manda sobre qué** y **qué hace falta**, y su estado se ve: un surco
lleno es una condición cumplida.

```
 brasero ══ fuego que corre ══╗
                              ╠══> [cerrojo de fuego ][cerrojo de agua] REJA
 embudo  ~~ agua que corre ~~═╝
```

## 2. Una pieza, tres contenidos

El surco es **la misma pieza** para todo (una canaleta baja de piedra en el suelo). Lo que cambia es lo que el juego pone dentro:

| Activador | Lo que corre por el surco | Vacío (reposo) | Lleno (cumplido) | Al caducar |
|---|---|---|---|---|
| Embudo de agua | agua (lámina) | seco, fondo claro | lámina de agua que avanza desde el activador | se seca desde el activador hacia el objetivo |
| Brasero | aceite que arde | fondo oscuro y brillante de aceite | llamitas que corren por el surco (FuegoToy pequeño) y se quedan encendidas mientras arde el brasero | se apagan desde el activador |
| Losa (pisar o peso), torno, campana | cadena | cadena floja, eslabones quietos | la cadena se tensa y se desliza hacia el objetivo (se ven correr los eslabones) | vuelve floja |
| Receptor de pulso (cueva) | pulso | la **veta** que ya existe, apagada | la luz del pulso viaja por la veta | se apaga |

- El contenido avanza a una velocidad que se pueda seguir con la vista (≈ 3 casillas por segundo): la jugadora ve la causa ir
  hacia el efecto.
- Vacío, el surco tiene que leerse como una línea pero sin llamar la atención (tono del suelo, un poco más oscuro). Lleno,
  contrasta con el color del elemento del mundo (agua = el agua del mundo; fuego = rojos y naranjas, nunca amarillo).
- El de agua es el **canal** del activador de agua: el mismo surco, algo más ancho.

## 3. El final de la conexión: un cerrojo por condición

Cada surco termina en un **cerrojo** en el marco de lo que abre (reja, compuerta, puerta), uno por condición de la regla. El
cerrojo lleva en su extremo la boca de su elemento, para que también ahí se lea qué le llega:

| Cerrojo | Boca | Se abre cuando |
|---|---|---|
| de agua | la columna con flotador (ya diseñada) | el flotador sube |
| de fuego | un cuenco pequeño de bronce donde muere el surco | se enciende el cuenco |
| de cadena | una polea en el marco | la cadena tira |
| de pulso | un cristal engastado | se ilumina |

Cada cerrojo se abre por su cuenta (pestillo que se desliza con un «clac»). La reja sube cuando están todos abiertos. Esto
da la **respuesta a medias** que faltó en «Todo con agua» y en «Cambia las llamas»: con una condición cumplida ya se ve un
surco lleno y un cerrojo abierto. Si hay que cumplirlas a la vez y una caduca, se ve cuál se está vaciando.

## 4. Reglas de trazado

- El surco va por el suelo, por casillas de paso: **se pisa** y no para hechizos ni empujes. Sube por el muro solo en el
  último tramo, hasta el cerrojo.
- Camino más corto con pocas curvas; prefiere los bordes de la sala para no cruzar el centro. Dos surcos no se cruzan: si
  tienen que hacerlo, uno pasa por un **puente de piedra pequeño** sobre el otro.
- Activadores lejanos (más de 6 casillas) o en otra sala: el surco entra en el muro y **reaparece** junto al objetivo, con
  la misma boca a la salida. (La marca compartida, opción A, queda solo para este caso si hace falta.)
- Un activador que mueve varias cosas: el surco se **bifurca** (pieza en T).
- Lo traza el juego a partir de la regla `; puzle … hace=objetivo.accion` y de las piezas que nombra: las plantillas no
  cambian. Si el trazado no encuentra camino, la prueba de puzles lo marca como fallo.

## 5. Código

- Pieza nueva `objetos/surco_3d.gd`: tramos, codos, T y puente; contenido (agua, aceite, cadena) y su avance.
- `escenas/puzle.gd`: al montar las reglas, traza un surco por cada par (activador, objetivo) y lo engancha a las señales
  (`pulsado`/`soltado`, `encendido`/`apagado`, `activado`).
- La reja gana los cerrojos (`objetos/…puerta…`), uno por condición.
- La veta de la cueva ya existe y ya conduce el pulso: solo se usa como surco de pulso.

## 6. Prompts para Meshy

Mismo método que `PROMPTS_ACTIVADORES.md` (bloque de estilo del bioma al final, frente +Z, origen en el centro de la base,
casilla = 2,3 u). Sin agua, sin fuego, sin cadena: los pone el juego.

**`surco_ruinas_recto`** (200–500 tris, 512)
> A straight section of a narrow open stone groove set flush into a stone floor: a shallow carved U-shaped gutter with worn,
> slightly raised edges, like an ancient channel for water or oil. Empty. 2.3 units long, 0.3 wide, 0.08 high. Origin at the
> center of the base.

**`surco_ruinas_codo`**, **`surco_ruinas_t`**, **`surco_ruinas_puente`**: el mismo surco girando 90°, en T, y un puente de
piedra bajo y corto (0,5 u de alto) que pasa por encima de otro surco.

**`cerrojo_marco_ruinas`** (400–800 tris, 1024)
> A heavy forged iron bolt lock mounted on the side of a stone gate frame: a rectangular iron housing with a thick sliding
> bolt that goes into the gate, and below it an empty socket where a small part will be attached. Charcoal iron with soft
> grey highlights. 0.4 units wide, 0.25 deep, 0.6 high. Origin at the center of the back face.

**`boca_fuego_bronce`** (200–400 tris, 512)
> A small round bronze bowl with a short lip on one side where a floor groove ends, mounted on a small iron bracket. Aged
> green-brown bronze. Empty. 0.35 units wide. Origin at the center of the bracket.

**`polea_marco`** (200–400 tris, 512)
> A small iron pulley wheel in a forked iron bracket, to be mounted on a gate frame. 0.3 units wide. Origin at the center of
> the bracket base.

Bosque: el surco es una **canaleta de tablas** hundida en la tierra; cueva: la **veta** para el pulso y un surco natural en el
basalto para lo demás. Se generan después de ruinas.

## 7. Orden de trabajo propuesto

1. Montar el surco y los cerrojos con piezas simples, junto con el embudo + flotador, en «Brasero y pila» (fuego + agua) y
   «Todo con agua». Jugarlo.
2. Pablo genera en Meshy las piezas de ruinas; se cambian por las simples.
3. Llevarlo al generador (todas las plantillas con reglas) y a bosque y cueva.

## 8. Piezas de la lógica visible (16/12/2026)

Decisión de Pablo sobre la lámina `docs/conceptos/logica_visible` (DIARIO, 16/12): la pieza `logica` se enseña en el marco de la
reja con el mismo cerrojo de la sección 3. Hoy el pasador y la clepsidra son cajas y conos provisionales
(`objetos/conexiones_puzle_3d.gd`, `_dibujar_logica`); se ven en `tools\probar_logica_demo.cmd` (salas 3 y 4).
Inventario hecho: en los packs no hay reloj de arena ni perno que valgan.

| Pieza | Para qué | Estado |
|---|---|---|
| `pasador_cerrojo` | memoria: cae con un «clac» y clava el cerrojo; se ve encima antes de resolver | HECHO (16/12, `activador_agua/piezas/pasador.glb`) |
| `clepsidra_marco_ruinas` | reloj de una entrada que no es agua; la arena la mueve el juego | HECHO (16/12, `activador_agua/piezas/clepsidra.glb`) |
| números I, II, III del orden | junto a cada cerrojo de la escalera (hoy, texto flotante) | calca hecha en casa, no Meshy |
| boca colectora del cerrojo común (O, NO) | varios surcos que llegan a un solo cerrojo | A VALORAR tras el playtest de PtLogica |

**`pasador_cerrojo`** (100–250 tris, 512)
> A short forged iron locking pin with a round ring head, like a cotter pin for a heavy gate bolt. Charcoal iron with soft
> grey highlights, slightly worn. 0.07 units thick, 0.35 units long. Standing upright. Origin at the center of the ring head.

**`clepsidra_marco_ruinas`** (400–800 tris, 1024)
> A small hourglass in a sturdy dark wooden frame with three posts and round wooden caps, mounted on a short iron bracket
> to hang on a stone gate frame. The glass is a separate clear part and EMPTY: no sand inside (the game draws the sand).
> Warm dark wood, charcoal iron. 0.3 units wide, 0.65 units high. Origin at the center of the bracket's back face.

Las dos con el bloque [ESTILO RUINAS] de `PROMPTS_ACTIVADORES.md` al final. Bosque y cueva, después de ruinas (como el resto
de esta hoja).

