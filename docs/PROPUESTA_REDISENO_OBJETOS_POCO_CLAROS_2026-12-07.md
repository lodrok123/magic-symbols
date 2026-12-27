# Rediseño de objetos poco claros: propuesta inicial (7/12/2026)

> **HISTÓRICO (27/12/2026).** Documento de su fecha: describe el proyecto como era entonces y puede contradecir lo de hoy. Lo que vale está en `docs/DECISIONES_VIGENTES.md` y en el código. Se conserva porque queda algo suyo sin cerrar o sin recoger en otro sitio.

Pablo, 7/12: «rediseña objetos que no sean claros. Se me ocurren los interruptores para agua, pero seguro que hay más».

Parte de lo ya hecho y decidido, para no repetirlo:
- `arte/meshy/PROMPTS_ACTIVADORES.md` (3/12): regla «un activador dice con su FORMA qué pide y qué mueve». Ya están en las
  ruinas la campana, las dos losas, el torno y los braseros con muescas (MS-296, para jugar).
- Tus playtests del 6/12 (DIARIO): la pila «parece una charca en una piedra» (MS-305); «Cambia las llamas» y «El brasero de los
  pinchos» piden un indicador; «Todo con agua» no da feedback; el receptor pedía fuego sin decirlo; «no sé con qué tierra puedo
  activarlo» en la placa (ya arreglado: pesa cualquier tierra).
- Regla tuya del 6/12: las pilas «solo deberían entender que están mojadas»; no se fuerza un glifo concreto.
- Sigue abierta en «Decide Pablo» la pregunta del lenguaje «esta pieza manda sobre aquella» (marca compartida, hilo o color).
  Esta propuesta no la vuelve a hacer: la usa donde hace falta y funciona con cualquiera de las respuestas.

**Criterio para decidir que un objeto «no es claro».** Desde la cámara del juego, sin rótulo, la jugadora tiene que poder decir:
1. **qué le pide** (qué elemento o gesto),
2. **qué mueve** (a qué está unido),
3. **en qué estado está** (reposo, a medias, hecho) y, si caduca, **cuánto le queda**.

Cada objeto de la lista falla en al menos una de las tres. Prioridad = lo que más aparece en las plantillas × lo que más te ha
confundido jugando.

---

> **Actualización (7/12, decisión de Pablo):** el interruptor de agua NO es el cigoñal: es **embudo + flotador**
> (`arte/meshy/PROMPTS_ACTIVADOR_AGUA.md`). Y la unión activador → objetivo es el **surco** con lo que pide dentro, que acaba
> en un cerrojo por condición (`arte/meshy/PROMPTS_CONEXIONES.md`). El apartado 1 de abajo queda como historia.

## 1. Interruptor de agua → **el cigoñal** (prioridad 1)

**Qué falla hoy.** Tres dibujos distintos para lo mismo y ninguno dice «agua»: botón azul con pedestal (bosque, pantano), pila
de ofrenda (ruinas: una piedra con hueco, «una charca en una piedra») y la pila de los módulos combinados. Está en 14 plantillas
y en todas las salas combinadas con `pila`. Además la pila tiene ventana (`rearme=6`): se «desactiva» sola y nada lo explica.

**Propuesta: un balancín con cubo.** El cigoñal (la pértiga de los pozos gallegos y castellanos) es un mecanismo que ya se
entiende solo: un brazo largo sobre un poste, un cubo en un extremo y un contrapeso o una cadena en el otro.
- **Reposo:** el cubo, vacío y con la boca abierta hacia la jugadora, está ARRIBA; el otro brazo está abajo, sujetando la cadena
  que va a lo que mueve (la reja, la compuerta). Se lee: «esto se llena».
- **Al mojarlo** (cualquier agua: flecha, línea, ola, lluvia del pilar, una corriente que caiga dentro): el cubo se llena
  (lámina de agua visible), pesa y BAJA despacio; el otro brazo sube y la cadena tira. La reja sube a la vez que la cadena.
- **La ventana se ve:** el cubo tiene una **fuga** (un chorrito por una grieta del fondo). Mientras gotea, se vacía y vuelve a
  subir poco a poco. El tiempo que le queda es la altura del cubo: no hace falta cuenta atrás. Sin ventana (`rearme=0`), el cubo
  no gotea y se queda abajo.
- **A medias:** con poca agua baja un poco y vuelve a subir (respuesta a la primera gota). Esto da feedback aunque la jugadora
  aún no acierte, que es lo que faltó en «Todo con agua».
- **Qué mueve:** la cadena sale del brazo y llega, por el suelo o por poleas en la pared, hasta lo que abre. Si está lejos, se
  usa lo que decidas en la pregunta abierta (marca compartida o hilo).

**Por bioma (mismo gesto, otro material):**
| Bioma | Poste y brazo | Cubo | Cadena |
|---|---|---|---|
| Ruinas | poste de piedra tallada, brazo de madera ámbar (la del barril) | caldero de bronce verdoso, como la campana | cadena de hierro |
| Bosque | horquilla de tronco, pértiga de rama pelada | cubo de duelas de madera con aros | cuerda |
| Cueva | estalagmita como poste, brazo de hueso o madera vieja | cuenco de piedra | cadena con algún cristal |
| Pantano | igual que el bosque, con el poste hundido en barro | odre o calabaza | cuerda |

**Por qué este y no otro.** Alternativas que he descartado (en papel, sin probarlas):
- *Pila con caño* (la de PROMPTS_ACTIVADORES): sigue siendo un recipiente quieto; lleno o vacío se distingue poco desde arriba.
- *Noria pequeña de cangilones*: legible, pero se confunde con el `molino` (que pide corriente, no una flecha).
- *Mascarón que bebe y escupe*: diegético, pero una cara puede leerse como enemigo o trampa (ya hay mascarón de flechas).
- *Flor que se abre con agua* (bosque): bonita, pero no dice qué mueve. Sirve para el bancal (punto 6), no como interruptor.

**Código.** Mismo `pulsador modo=agua`: cambia solo el dibujo (`_dibujar` en `objetos/pulsador_3d.gd`) y se añaden la bajada,
la fuga y la cadena. Las plantillas no cambian. Hace falta un modelo de Meshy por bioma (al final va el de ruinas; los otros tres, si das el visto bueno).

---

## 2. Los botones rojos de «cualquier magia» que quedan (prioridad 2)

**Qué falla.** Fuera de las ruinas sigue el botón rojo, y en 7 plantillas más (dragon_agua_reja, placa_y_boton,
rg_galeria_partida, rv20, rv23, vagoneta_aguja, vagoneta_boton). Desde el 4/12 no lleva rótulo, así que es un botón que no dice
qué pide.

**Propuesta.** Lo ya decidido en PROMPTS_ACTIVADORES, llevado a los otros biomas: campana en ruinas (hecho), **carillón de
tablas colgado de una rama** en el bosque, **geoda resonante** en la cueva (ya existe). Y revisar las 7 plantillas una a una:
si el puzle pide en realidad un elemento, se pone el activador de ese elemento (brasero, cigoñal, losa).

---

## 3. Placas fuera de las ruinas (prioridad 2)

**Qué falla.** La losa con huellas y la de peso con argolla solo están en las ruinas. En bosque y pantano la placa es la de runa
de MS-209, que no dice si basta con pisarla o hace falta algo pesado. Está en 26 plantillas.

**Propuesta.** Mismo gesto, material del bioma: **trampilla de tablas con huellas de barro** (pisar) y **trampilla grande con
el cerco de una roca marcado en el musgo** (peso). Cueva: basalto, igual que las ruinas.

---

## 4. Tótem contador (prioridad 3)

**Qué falla.** Dice que hay que encender braseros, pero no **cuántos faltan**.

**Propuesta.** El tótem lleva **una cuenca por brasero** (tres braseros = tres cuencas talladas en fila) y cada brasero
encendido enciende la suya. Se lee «van 2 de 3» de un vistazo, y si uno se apaga se apaga su cuenca.

---

## 5. Estatuas del santuario de la cueva y receptores de pulso (prioridad 3)

**Qué falla.** Las tres lechuzas son iguales, con la misma gema turquesa; lo único distinto es la luz de colores del suelo, que
se confunde con la iluminación de la sala. En tu playtest el receptor «pedía fuego sin decirlo» (ya acepta cualquier pulso, pero
el receptor sigue sin decir que escucha un pulso).

**Propuesta.**
- **Receptor:** forma de **oído**: una caracola o cuerno de piedra con ondas talladas alrededor; al recibir un pulso, las ondas
  se iluminan de dentro hacia fuera. Dice «algo que suena / vibra», no «algo que se golpea» (eso ya es la campana).
- **Estatuas con orden:** la gema de cada una lleva el **color del elemento** que pide (si pide elemento) y el pedestal, las
  **muescas del orden**, como los braseros de secuencia. Fuera la luz de colores en el suelo como única pista.

---

## 6. Cosas que esperan agua sin decirlo: bancal y mural (prioridad 4)

**Qué falla.** El bancal es «tierra» y no se ve que espera agua; el mural con barro se lee a medias.

**Propuesta.**
- **Bancal:** tierra **agrietada y clara** (seca) con **brotes mustios** doblados. Al regarla oscurece y los brotes se levantan
  antes de germinar. Mismo lenguaje que el suelo mojado (charcos oscuros).
- **Mural:** barro que **gotea y cuarteado**, con un trozo del relieve asomando limpio en una esquina (deja ver que debajo hay
  algo y que el barro se quita).

---

## 7. Mecanismos que se atascan (prensa, mazo, pinchos) (prioridad 4)

**Qué falla.** Nada dice «aquí cabe tierra para atascarlo». Ahora tierra + suelo lo atasca (6/12), pero la jugadora tiene que
adivinarlo.

**Propuesta.** Enseñarlo con el escenario en vez de con la pieza: en la primera sala con prensa, **una prensa rota ya atascada
por una roca** (decorado, sin mecánica) junto a la que funciona. Y en el pilar-guía de la prensa, el **tope de hierro roto**
que ya proponía PROMPTS_ACTIVADORES.

---

## 8. Reja con cerradura (prioridad 5)

**Qué falla.** La reja modelada lleva una cerradura a la vista (pendiente de mirar en MS-209): invita a buscar una llave que no
existe.

**Propuesta.** Quitar la cerradura del modelo y poner en su lugar el **enganche de la cadena** (por donde tira el cigoñal, la
losa o el torno). Una reja con cerradura queda solo para las que de verdad piden llave.

---

## Lo que no entra (ya está en marcha o no es un objeto)

- **Suelo pegajoso de la baba** (MS-205): es un estado del suelo, no un objeto; ya tiene su tarjeta.
- **Detector de nivel**: en curso (MS-275, banda y testigo).
- **Secuencia de braseros** en ruinas: hecha con muescas; falta solo llevarla a bosque y cueva (mismo gesto).
- **Prensa**: la anticipación ya se rehízo el 7/12 (para jugar).

## Qué necesito de ti

1. ¿Vale el **cigoñal** para el interruptor de agua, con la fuga como ventana? Si sí, genero los prompts de Meshy de los cuatro
   biomas (abajo, el de ruinas) y lo monto primero en «Brasero y pila» y «Todo con agua», que son las que te fallaron.
2. De los puntos 2 a 8, cuáles pasan, cuáles no y en qué orden.

## Prompt de Meshy: `cigonal_ruinas` (800–1 500 tris, 1024)

> A small stone shaduf (well sweep) for a puzzle: a short square carved stone post, waist-high to a small character, with a
> long beam of amber-brown wood pivoting on an iron pin at its top. At the front end of the beam hangs an EMPTY bronze bucket
> with a wide open mouth, green-brown aged bronze, a small crack near its bottom. At the back end, an iron ring where a chain
> will be attached. Beam tilted so the bucket end is UP. 2.0 units long, 0.6 wide, 1.6 high. Origin at the center of the base
> of the post.

más el bloque `[ESTILO RUINAS]` de PROMPTS_ACTIVADORES. El cubo y el brazo van como piezas aparte (o se separan en Blender) para
que el juego los gire; la cadena y el agua las pone el motor.
