# Concepto: animación de casteo con el libro (8/12/2026)

Propuesta de Claude, sin código. Primero se resume lo que ya existe y después cómo meter el libro en el gesto de lanzar.

## 1. Qué hay hoy

### Cómo se lanza (dos entradas)
- **Página rápida** (mantener 1/2/3, el tiempo va al 0,7): apuntas y lanzas al soltar. Es lo que más se usa en combate.
- **Libro abierto** (T/H, el tiempo va al 0,3): dibujas sello y glifos en el libro 2D y después lanzas. Desde el 5/12 también se puede abrir en combate.

### El cuerpo (tres caminos distintos)
| Camino | Cuándo | Qué hace |
|---|---|---|
| Cast points por familia VFX (`magia/cast_points.gd`, 7/12) | casi todo | bola, zona, pilar, muro, barrera, onda y haz eligen su gesto. Son clips a dos manos recortados y acelerados ×1,6, y un modificador (`BrazoLibro3D`) clava el brazo del libro en una pose fija. |
| Conjuro UAL (`Pj3D.CONJURO_UAL`, 25/11) | solo fuego + flecha | entrar → mantener (bucle al apuntar) → soltar → salir. Es el único que tiene un bucle de apuntar de verdad. |
| `readandwrite` | lo demás, al apuntar | lectura en bucle. |

### El libro en 3D
- El modelo es `arte/equipo/grimorio_1..3.glb` (Meshy). Es **una sola pieza cerrada**: no se puede abrir.
- `Pj3D` lo maneja con una máquina de estados: `cinto` → `en_mano_abierto` (apuntando) → `en_mano_cerrado` (lanzando) → `volando` (vuelve a la cadera).
- **«Abierto» y «cerrado» se ven igual**: los dos son el mismo modelo cerrado.
- Al sacarlo, el libro **aparece en la mano creciendo desde el 2 %**, con unas motas; el de la cadera se esconde. Al guardarlo sí vuela de la mano a la cadera.
- MS-191: la pose del brazo del libro con la jugadora nueva sigue sin revisar a ojo.

### Lo que ya anuncia el hechizo
- `Lanzador3D.RETARDO_CONJURO`: **runa → voluta → forma → disparo** (unos 0,45 s). La runa destella en el HUD de páginas, una voluta (hilo de luz) va **del libro a la mano** y la carga crece en la mano. Cada fase emite la señal `conjuro_fase`.
- Fuego, agua y tierra ya llevan **la carga en bucle en la mano** mientras se apunta (7/12).
- Sonidos ya aceptados: `libro_abre`, `pagina`, cierre de libro y `carga_bucle`.

### Piezas que se pueden aprovechar
- `presentacion/libro_ceremonia_3d.gd`: un **libro articulado** (las tapas se abren con `poner_apertura` y la runa se escribe en la página con `inscribir`). Lo usa la ceremonia del cofre legendario, pero está hecho con cajas sin luz.
- `ManoPluma3D`: la mano que escribe en el libro.
- El lab de cast points (Ctrl+P en `LabVfxComparativa3D`): cámara libre, cámara lenta, paso a paso y la carga en bucle.

### Los límites (auditoría de gamefeel del 6/12)
- Lanzar dejaba a la jugadora sin control entre 0,65 y 1,3 s. La tanda 1 ya la suelta en cuanto sale el hechizo; **lo que va antes del disparo debe seguir corto (tope propuesto: 0,45 s)**.
- La cámara es fija y mira a 30° sobre el suelo. A esa distancia el libro (×0,8) se ve pequeño.

## 2. La idea: el libro es la varita

Hoy el libro solo se lleva en la mano: el hechizo sale de la mano y el libro acompaña. La propuesta es que **el hechizo salga del libro** y que la mano solo le dé forma. Así se lee lo propio del juego: escribes una página y esa página es la que dispara.

### El guion (una página rápida, una flecha de fuego)

| # | Fase | Tiempo | Cuerpo | Libro | Ya existe |
|---|---|---|---|---|---|
| 0 | **Desenfundar** (al pulsar la página) | 0,12 s | la mano izquierda se abre, palma arriba (el libro está en la cadera derecha: no se cruza el brazo, el libro va solo) | **salta solo de la cadera a la mano** siguiendo un arco (en lugar de aparecer creciendo) y **se abre mientras sube** | el vuelo de vuelta (`_volar_libro`), al revés |
| 1 | **Apuntar** (bucle) | lo que mantengas | bucle de apuntar con el brazo del libro alto y la palma arriba | abierto y **inclinado hacia la cámara**; la runa de la página brilla en el color del elemento, con una luz pequeña que da en la cara | la carga en la mano derecha y el bucle de UAL |
| 2 | **Runa** (al soltar) | 0,10 s | pequeño tirón de anticipación | la runa de la página **destella** (el mismo destello que en el HUD) | el destello del HUD |
| 3 | **Voluta** | 0,20 s | la mano libre se recoge | la tinta **se levanta de la página** y va a la mano libre | `HiloLuz3D` |
| 4 | **Disparo** | — | el gesto de la familia (cast point) | **el libro se cierra de golpe** («clac») justo en el disparo: ese golpe es el gatillo | los cast points |
| 5 | **Recoger** | 0,3 s | libre desde el disparo (tanda 1) | se queda cerrado en la mano **1,5 s**; si no lanzas otra página en ese tiempo, vuela a la cadera | el vuelo a la cadera |

- **De soltar al disparo (fases 2 a 4):** unos 0,30 s (runa 0,10 + voluta 0,20), dentro del tope de 0,45 s. El desenfundado (0,12 s) va al pulsar, antes de apuntar, así que no se suma a ese tiempo. (Corregido el 9/12: antes ponía 0,42 s porque sumaba también el desenfundado.)
- **Si se encadenan páginas,** el libro no hace el ir y venir: se reabre en la mano (fase 0 sin el vuelo).

### Libro abierto (T/H) para escribir
- La jugadora sostiene el libro abierto a la altura del pecho. La mano derecha escribe con `ManoPluma3D` y en las páginas del libro 3D brilla lo que se dibuja en la pantalla 2D, con la misma `inscribir` de la ceremonia.
- Al cerrar el libro se pasa directamente a la fase 1 (apuntar).

### Por familia
El libro hace siempre lo mismo. Lo que cambia es la mano libre (los cast points por familia ya lo resuelven):
- **bola y haz:** el brazo se estira al frente. El haz mantiene el libro abierto mientras dura y se cierra al acabar.
- **pilar y muro:** las dos manos suben. El libro sube con la mano y se cierra arriba.
- **zona y barrera:** golpe hacia el suelo. El libro se cierra al bajar.
- **onda:** empuje.
- **El elemento solo cambia el color y el tiempo** (tierra ×1,3).

## 3. Cómo lo montaría

1. **Un libro que se abra, con el aspecto del grimorio.**
   - Recomendado: partir el `grimorio_N.glb` en Blender en tapa izquierda, tapa derecha y bloque de páginas, con el pivote en el lomo, y darle la misma API que `LibroCeremonia3D` (`poner_apertura`, `inscribir`).
   - Plan B rápido: usar el libro de la ceremonia, ya articulado, con las texturas del grimorio.
   - Plan C: cambiar entre el modelo cerrado y uno abierto, tapando el cambio con un destello (es el más barato y el que peor queda).
2. **Que «abierto» y «cerrado» se vean distintos.** Los estados ya existen en `Pj3D`: solo falta enganchar `poner_apertura` a la transición y añadir el desenfundado por arco.
3. **Un solo bucle de apuntar para todo.** El de UAL (`conjuro2mantener`) con el brazo del libro, en lugar de tres caminos. El conjuro UAL deja de ser especial de fuego + flecha, y el gesto de soltar lo da siempre el cast point de la familia.
4. **El cierre de golpe como fotograma del disparo.** Se engancha a la fase `disparo` de `conjuro_fase`, con el sonido de cierre ya aceptado.
5. **La pose del brazo del libro** (cierra MS-191): palma arriba y libro inclinado unos 30–40° hacia la cámara para que las páginas se vean desde arriba.
6. **Valores en el panel**: velocidad de apertura, tiempo que se queda en la mano, inclinación, tamaño en mano y la luz de la página.

## 4. Cómo se revisaría
- **En el lab de cast points** (Ctrl+P en el lab de VFX; no se abre un lab nuevo), con un modo «libro»: tecla para la familia, Espacio para apuntar y disparar, y cámara lenta para ver cada fase.
- **Antes de programar**: una tira de 6 fotogramas por fase (storyboard), con la cámara del juego y de cerca.

## 5. Riesgos
- **Las páginas a 30°:** con la cámara fija desde arriba, un libro vertical solo se ve como un canto. Por eso va inclinado hacia arriba.
- **El tamaño:** a ×0,8 la runa de la página son pocos píxeles. Lo que se lee es la luz de la página, no el dibujo. Opción: subir el libro a ×1,0–1,2 solo mientras está en la mano (escala uniforme, sin deformarlo).
- **Clips a dos manos:** el modificador del brazo ya los arregla, pero con el libro abierto los cruces con la otra mano se notarán más. Hay que revisarlos familia por familia.
- **La capa roja** puede tapar el desenfundado desde la cadera derecha. Hay que verlo en el lab.

## 6. Lo que cambia con el vídeo de Pablo (9/12)

Pablo pasó un concepto en vídeo (Kling, Downloads/kling_20261209_VIDEO_Fixed_came_4157_0.mp4, 12 s) con tres variantes, y se han montado en el lab (Ctrl+L en el lab de VFX, o LAB_CAST_LIBRO.cmd):

| Variante | Elemento | Qué pasa |
|---|---|---|
| 1 Frente | fuego | El libro se abre en la mano izquierda y el índice derecho **moja la página**, que se enciende. Tira de la tinta (un hilo de la página al dedo), estira el brazo y **señala**: la bola nace en la punta del dedo. |
| 2 Arriba | agua | Igual hasta tirar de la tinta, pero el brazo **sube** y del dedo sale una columna de agua. |
| 3 Suelo | tierra | El libro se **cierra** y se queda en la mano. Se arrodilla, toca el suelo con el dedo, se dibuja un **círculo rúnico** y brotan púas alrededor. |

Diferencias con la propuesta de arriba:
- **El libro no se cierra de golpe al disparar:** se queda abierto (salvo en suelo) y se cierra al acabar. El gatillo es el dedo que moja la página y señala.
- **La tinta la lleva el dedo,** no una voluta que vuela sola.
- **Al apuntar,** el dedo se queda en la página brillando (fuego y agua), o con la carga en la punta y el libro cerrado (suelo).

Cómo está hecho (solo en el lab, el juego no cambia):
- laboratorios/lab_cast_libro.gd y laboratorios/cast_libro/dedo_senala_3d.gd.
- Dos IK de dos huesos (TwoBoneIK3D): la mano izquierda sostiene el libro y la derecha va a la página.
- Un modificador cierra la mano dejando el índice recto.
- El libro articulado es el de la ceremonia del cofre (cajas lisas), todavía no el grimorio.
- El suelo usa CollectObject.
- Capturas: docs/capturas/lab_cast_libro_2026-12-09/hoja.png.
