# La sala única del haz: conceptos (10/12/2026)

Pablo (chat, 10/12): «Crea varios conceptos para la sala única para haz respetando el PPTX». Es el segundo lugar único de la Cueva de Terra Fina:
la sala donde Mid recibe la **línea horizontal (haz)**, antes de los puzles de haz y del Xigantón (`docs/CONCEPTO_RECORRIDO_TERRAFINA_2026-12-10.md`).

Son conceptos: nada está construido. Al final hay una tabla para comparar y mi recomendación.

## 0. Lo que pide el PPTX (`Downloads\Terra-Fina.pptx`)

Lo que limita y lo que da cada diapositiva para esta sala:

- **Diap. 14 · La sangre de Giamonios.** Las raíces son sus venas; la savia rojiza luminosa aflora en ellas. **Los aprendices de Escriba hacen con
  ella la tinta de sus plumas**: cada palabra escrita guarda un fragmento del poder de la naturaleza. → El glifo puede *escribirse con savia*.
- **Diap. 15 · Mouros y mouras.** Viven bajo tierra, entre túneles, raíces y cámaras de piedra; bóvedas de ladrillo, nichos con velas, el rostro
  con la cascada (ya es la otra sala única). Su magia es **cotidiana: encender una lámpara, abrir una puerta**.
- **Diap. 16 · Los guardianes del metal.** Talleres excavados en la roca con bóvedas, bancos de piedra, cuencos, faroles, cadenas e hilos de oro.
- **Diap. 17 · Las mouras y las runas.** Las runas **no son adornos misteriosos**: sirven para **recordar, orientar, sanar una grieta en la piedra o
  escuchar lo que la tierra necesita**. Tablillas de piedra con runas que brillan en dorado, y un cuenco con luz.
- **Diap. 19 y 23 · El hogar.** Viviendas-cueva con la puerta como túnel en la roca y enladrillado; hilanderas con huso y roca.
- **Diap. 24 · Aprendiz de escriba.** Pluma mágica, **tintero de sangre de Giamonios** y cuaderno de runas.
- **Diap. 36.** Mid solo usa fuego básico, una chispa controlada, y siempre para proteger, nunca para combatir.
- **Diap. 45.** Mid se va de noche por los túneles de los Mouros Viajeros, con la pluma y el libro abierto.

Reglas que salen de ahí para la sala:
1. **Nada de terror ni de magia misteriosa.** La runa se enseña como algo útil y de oficio, no como un poder oscuro.
2. **Un lugar mouro abandonado**, tragado por la cueva y las raíces, que es la historia de la cueva (`IDENTIDAD_CUEVA_TERRAFINA_2026-12-07.md`).
3. **Una sola cosa dorada o roja que brilla** en una sala oscura de piedra cálida: es lo que se lee desde la cámara.
4. **Que no repita la sala de la cara** (rostro, agua, savia en la barba, cofre).

Y la regla de juego: la sala tiene que **enseñar qué hace el haz antes de usarlo**, y dejar usarlo una vez **sin peligro, dentro de la misma
sala**. El haz es una **línea recta hacia delante**, así que la sala tiene que ser **ancha de este a oeste**: con la cámara de siempre, la línea
horizontal se ve horizontal en pantalla.

---

## Concepto 1 · La vena recta (el canal de savia de los escribas)

**Diap. 14 y 24.** Una cámara alargada donde los aprendices de escriba de otro tiempo **recogían la savia para su tinta**. Una raíz de Giamonios
atraviesa el muro oeste, y los mouros le abrieron un **canal recto de piedra** a lo largo de toda la sala. El canal acaba en un **tintero de
piedra** (un cuenco grande) junto al muro este, con un atril y plumas rotas. Hoy el canal está seco y oscuro.

- **El momento.** Mid moja la pluma en el tintero vacío. La raíz late, la savia roja **corre en línea recta por el canal** de oeste a este, llena
  el tintero, sube por la pluma y **se escribe en el libro como ᛁ horizontal**. El glifo nace con la tinta de la que habla el PPTX.
- **Lo que enseña.** El haz es «la savia que corre recta»: sale de ti y avanza en línea.
- **Primer uso, en la sala.** Al otro lado del canal, la boca de salida está tapada por **una fila de raíces secas** pegadas al muro. Fuego + haz a
  lo largo del canal las prende todas de una pasada (es el mismo gesto que `haz_fila_braseros`).
- **Piezas.** El canal (tira de losas con un surco: surco recto del activador de agua, `surco_recto_cueva.glb`, retintado); el tintero (cuenco de
  piedra; la pila de la sala de la cara sirve de base); las raíces (setos `rebrota` de `muro_fuego_raices`). Shader de savia: `savia_venas.gdshader`.
- **Riesgo.** Comparte la savia con la sala de la cara. Para diferenciarla, aquí la savia **corre** y allí solo **late**.

## Concepto 2 · La galería de las tablillas (las runas que orientan)

**Diap. 17.** Una galería larga y baja de bóveda de ladrillo donde las mouras **leían las runas**. Hay dos hileras de **tablillas de piedra**
sobre poyos, todas apagadas, que llevan de una punta a la otra. En el fondo, una tablilla **aún brilla en dorado**.

- **El momento.** Mid lee la última tablilla. La luz dorada **salta de tablilla en tablilla en línea recta** hasta ella y se escribe en el
  libro. Como dice el PPTX, las runas sirven para **orientar**: esta señala el camino.
- **Lo que enseña.** El haz es «una línea que apunta y llega lejos»: lo que está alineado lo recibe todo.
- **Primer uso, en la sala.** La puerta de salida tiene **tres tablillas-cerradura en fila** en la pared. Fuego (o agua) + haz desde el extremo
  las enciende a la vez y la puerta se abre.
- **Piezas.** Tablillas: pieza nueva (losa con runas emisivas; se puede partir de `lm_mural_oculto` / del mural y retocar con Meshy). Bóveda:
  arcos de Lost Cave (`lost_minearch`). Las cerraduras se montan como los receptores o las antorchas de pared que ya sabe golpear el haz.
- **Riesgo.** Pide una pieza nueva (las tablillas), pero es la más clara de leer: una fila de luces doradas.

## Concepto 3 · El taller del orfebre (el hilo de oro)

**Diap. 16.** Un **taller mouro abandonado**: bancos de piedra en hilera, faroles colgados, cuencos y una **hilera de oro**, el banco donde se
estiraba el hilo de oro. Entre dos postes de piedra queda tendido **un hilo de oro recto**, de pared a pared, que brilla un poco.

- **El momento.** Al tocar el hilo, vibra como una cuerda; la luz **recorre el hilo de punta a punta** y pasa al libro. El glifo es el hilo tenso.
- **Lo que enseña.** El haz es «algo tenso y recto que llega de un lado al otro».
- **Primer uso, en la sala.** Los **faroles del taller**, en fila sobre los bancos, se apagan solos a los pocos segundos. Con el haz se encienden
  todos a la vez y abren la reja del almacén: es `haz_fila_braseros` vestido de taller.
- **Piezas.** Bancos, cuencos y faroles: packs (Lost Cave `lost_lantern`, Provençal, Stylescape). Hilo: una cuerda (`cuerda_polea_3d.gd`) teñida
  de oro.
- **Riesgo.** Da mucha identidad (el oficio de los mouros) pero es la que más atrezo pide, y hay que cuidar que el hilo se lea desde la cámara.

## Concepto 4 · El rayo de la bóveda

**Diap. 15 y 45.** Una bóveda de ladrillo de los mouros, a oscuras, con nichos de velas apagadas en las paredes. Por una **grieta alta entra un
solo rayo de luz** que cruza la sala en horizontal y cae sobre un atril de piedra con un libro de escriba abierto.

- **El momento.** Mid apoya su libro en el atril. El rayo **se dobla hacia ella** y se escribe en la página.
- **Lo que enseña.** El haz es «el rayo»: luz recta.
- **Primer uso, en la sala.** Los nichos de velas, en fila en la pared sur, se encienden de una pasada con fuego + haz.
- **Piezas.** El rayo de sol de los puzles (commit 4af2a41c), los arcos y nichos de Lost Cave, un atril (pieza de pack).
- **Riesgo.** El PPTX no dice de dónde vendría esa luz. Si es luz del cielo, recuerda a la Noche de la Fada (la magia que «cayó del cielo»): o se
  aprovecha a propósito, como pista, o es mejor no usarla. Esa decisión de historia es de Pablo.

## Concepto 5 · La puerta de la vivienda-cueva (la hilandera)

**Diap. 19 y 23.** La entrada de una **vivienda-cueva** abandonada: túnel en la roca con enladrillado, un banco y un **huso con su roca**. De
lado a lado de la puerta queda tendida una **hebra hilada** que tapa el paso como un umbral.

- **El momento.** La hebra se suelta del huso, se tensa recta y entra en el libro.
- **Lo que enseña.** Lo mismo que el hilo de oro, en pequeño y doméstico.
- **Primer uso, en la sala.** Dentro de la vivienda, telarañas o raíces en fila que se queman de una pasada.
- **Riesgo.** Es la más pequeña y tierna, pero la menos legible desde la cámara (una hebra es fina) y la menos «única».

---

## Comparación

| | PPTX | Se lee desde la cámara | Enseña el haz | Primer uso en la sala | Piezas nuevas | No repite la sala de la cara |
|---|---|---|---|---|---|---|
| 1 · La vena recta | 14, 24 (la tinta de savia) | **Muy bien** (línea roja en el suelo) | Muy bien | Raíces en fila | Pocas | Regular (savia) |
| 2 · Las tablillas | 17 (runas que orientan) | **Muy bien** (fila de luces doradas) | **Muy bien** | Tablillas-cerradura | Una (tablillas) | **Sí** |
| 3 · El orfebre | 16 (talleres) | Bien (cuidar el hilo) | Bien | Faroles del taller | Atrezo | **Sí** |
| 4 · El rayo de la bóveda | 15, 45 | Muy bien | Bien | Nichos de velas | Pocas | Sí |
| 5 · La hilandera | 19, 23 | Regular (hebra fina) | Bien | Raíces o telarañas | Pocas | Sí |

## Recomendación

**Concepto 2, las tablillas.** Es la que mejor respeta el PPTX (la runa como herramienta para **orientar**, no como misterio). No repite nada de la
sala de la cara. Su fila de luces doradas es el haz explicado sin texto, y prepara el puzle «la fila que se apaga» que va justo después.

**Segunda opción: concepto 1, la vena recta**, si se quiere atar el glifo a la tinta de savia (la idea más fuerte del PPTX para un escriba).
Tiene el problema de compartir la savia con la sala de la cara. Se puede combinar con la 2: las tablillas escritas con savia.

## Lo que decide Pablo

1. Qué concepto (o qué mezcla).
2. Si las tablillas son pieza nueva de Meshy o se apaña con el mural de los puzles.
3. En la 4, si la luz del cielo es una pista de la Noche de la Fada o se evita.
