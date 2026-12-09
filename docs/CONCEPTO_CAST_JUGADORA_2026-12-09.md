# Concepto: el cast de la jugadora, «de la página a la mano»

Fecha: 9/12/2026. Estado: propuesta de dirección (animación, VFX, sonido y ritmo). Sin cambios en el juego.

## Qué hay hoy (revisado en el código)

| Pieza | Dónde | Cómo se ve / qué falla |
|---|---|---|
| Apuntar | `Jugador3D.apuntar_lanzar` → `Pj3D.apuntar()` | `readandwrite` en bucle: se lee el libro. Correcto de idea, pero es una pose de **lectura**, no de **preparar**. No transmite carga ni elemento salvo las motas y el aro. |
| Flecha + fuego | `Pj3D.apuntar_conjuro` / `lanzar_conjuro` | Conjuro de Quaternius en 4 fases (entrar, mantener, soltar, salir): el único cast que se siente «de juego de acción». Solo para dos casos. |
| Soltar (resto) | `Pj3D.lanzar` + `CastPoints.VARIACIONES` | Clips prestados a **dos manos** (`MageSoellCast001/2/3`, `ChargedSpellCast002`, `ChargedGroundSlam`) recortados y a ×1,6, con el brazo del libro forzado por `BrazoLibro3D`. Se lee como «gesto genérico de mago» y el brazo del libro pelea con el clip. |
| Duración | `Jugador3D.lanzar_clip` | 0,4–2,5 s (hasta 4 s sostenido); un muro de agua lleva ~3 s (diario, sala del chamán). Pablo pidió «cast más rápido sin quitar fotogramas» (PENDIENTES). |
| Anticipación VFX | `Lanzador3D.RETARDO_CONJURO` | Runa → voluta → forma (~0,45 s). Hoy es un **sustituto**: hilo de luz y esfera brillante. La señal `conjuro_fase` ya existe para colgar el VFX bueno. |
| Libro | `Pj3D.libro_en_manos`, uniforme rojo | Con la skin roja el libro vive en la **cadera derecha** (MS-191). Pendiente: «el libro vuelve al cinto tras el cast». |
| Gamefeel | `Sensacion3D` | Retroceso, zoom 2,5 %, destello de mano, hitstop. Bien encaminado; falta que el **cuerpo** acompañe al golpe. |

Diagnóstico en una frase: **el sistema de tiempos es bueno (fases, cast points, señal), pero la jugadora no tiene un gesto propio**. Lanza con gestos de otro personaje y el libro, que es lo que hace único al juego, va de pasajero.

## La idea

> **Ella no lanza con la mano: lanza con el libro. La mano solo arranca la tinta de la página y la suelta.**

Todo cast cuenta la misma historia corta, siempre en el mismo orden, para que el jugador la aprenda y la *sienta* sin leerla:

1. **El libro se abre de golpe** (la página de ese hechizo brilla con el color del elemento).
2. **Dos dedos arrancan el trazo** de la página: la tinta se levanta como un hilo y se enrosca en la muñeca.
3. **El gesto lo suelta** hacia el sitio del cast point (frente, alto o suelo) y la tinta se convierte en el elemento.
4. **El libro se cierra de un golpe seco** y vuelve a la cadera. Ese «clac» es el punto final del hechizo.

Es la identidad del juego (dibujar glifos en un libro) llevada al cuerpo. Encaja con lo que ya existe: las fases `runa / voluta / forma / disparo` son exactamente los pasos 1–3, y el cierre es el paso que falta.

## Reglas de dirección

1. **El libro siempre en la mano izquierda, abierto hacia fuera.** Nunca a dos manos al soltar. Se acaba la pelea entre `BrazoLibro3D` y los clips: los clips nuevos ya traen el libro.
2. **Tres gestos, no uno por forma.** Uno por **origen** de cast point (`mano_libre`, `manos_alto`, `suelo_delante`); la forma y el elemento los modulan con tiempo y VFX, no con clips nuevos.
3. **Silueta primero.** La figura mide ~75 px (PERSONAJE.md): cada pose clave tiene que leerse en negro sobre gris. Brazo extendido lejos del cuerpo, capucha y capa marcando la dirección.
4. **Disparo rápido, salida larga.** Pulsar → disparo ≤ 0,35 s en proyectiles (≤ 0,5 s en tierra). La lentitud se pone **después** del disparo (recuperación), y la recuperación se cancela al moverse o lanzar otra vez.
5. **El cuerpo vende el golpe.** En el disparo, 2–3 fotogramas congelados (hold), impulso a los muelles de la capa (`CapaMuelles3D`) y paso hacia atrás de 3–5 cm. Sin tocar malla, pelo ni orejas de la base: solo la ropa reacciona.
6. **La tinta es la constante, el elemento es el color.** El hilo, el trazo y el cierre son iguales en todos los elementos; cambian color, textura del hilo y sonido de la suelta.

## Las cuatro fases (objetivo de tiempos, proyectil)

| Fase | Tiempo | Cuerpo | VFX | Sonido |
|---|---|---|---|---|
| **0 · Preparar** (mantener) | bucle | Libro abierto a la altura del pecho, mano derecha sobre la página con dos dedos, peso adelantado, mirada al objetivo. Capa con brisa leve del elemento. Se puede andar (solo tren superior). | Página encendida; 3–4 glifos de la página flotan 1 cm sobre ella; aro de carga en el suelo (ya existe). | Bucle elemental ya aprobado (`AroCarga`). |
| **1 · Arrancar** (runa + voluta) | 0,10–0,15 s | Los dedos tiran de la página hacia el hombro, el torso gira un cuarto atrás (anticipación). | La tinta se levanta como un hilo y se enrosca en la muñeca; la página se apaga. | Rasgado de papel corto + el tono del elemento. |
| **2 · Soltar** (forma + disparo) | 0,08 s + hold 0,05 s | Uno de los **tres gestos** (abajo). Pose extrema congelada 2–3 fotogramas. | El hilo se tensa en línea con el brazo y estalla en el elemento en el punto de origen. Smear de tinta de 1 fotograma detrás de la mano. | Golpe de suelta del elemento; hitstop ya existente. |
| **3 · Cerrar** (recuperación) | 0,25–0,35 s, cancelable desde 0,10 s | El libro se cierra con la mano izquierda, de un golpe, y baja a la cadera; la derecha vuelve al costado. | Un poco de polvo de tinta sale de las tapas al cerrarse. | **«Clac»** del libro: la firma sonora del cast. |

Total jugable: ~0,35 s hasta el disparo y ~0,65 s hasta tener el control completo, frente a 0,6–2,5 s de hoy. Los hechizos sostenidos (haz, muro) congelan la fase 2 en bucle y cierran al acabar.

## Los tres gestos

| Gesto | Origen | Pose clave (lo que se lee en silueta) | Usa hoy |
|---|---|---|---|
| **Empuje** | `mano_libre` (flecha, proyectil, haz) | Brazo derecho recto al frente a la altura del hombro, palma abierta, libro atrás a la izquierda: una diagonal limpia libro → mano. | `MageSoellCast003` / `CastOneHandFront` |
| **Alzar** | `manos_alto` (columna, altura, cielo) | Brazo arriba y algo afuera, palma al cielo, torso arqueado, el libro bajado: la figura se estira en vertical. | `ChargedSpellCast002` / `CastOneHandUp` |
| **Plantar** | `suelo_delante` (corro, muro, suelo, tierra) | Rodilla flexionada, dos dedos clavados en el suelo delante, libro levantado detrás como contrapeso: la figura se hace baja y ancha. | `ChargedGroundSlam` / `CastOneHandGround` |

Los tres empiezan y acaban en la misma pose «Preparar», así cualquier gesto encadena con cualquier otro.

## El elemento como acento (sin clips nuevos)

| Elemento | Ritmo (ya en `RETARDO_CONJURO` / `ESCALA_TIEMPO`) | Hilo de tinta | Acento del cuerpo (aditivo, opcional) |
|---|---|---|---|
| Fuego | normal | brasa que chisporrotea | latigazo de muñeca al soltar |
| Agua | algo más lento | hilo líquido con gotas | la mano sigue el gesto en curva (follow-through) |
| Tierra | lento, pesado | trazo grueso con grava | pisotón en el soltar |
| Rayo | el más corto | zigzag que chasquea | sin anticipación de torso: suelta seca |
| Viento | corto | cinta translúcida | medio giro de cadera, la capa ondea fuerte |
| Hielo | normal, con pausa | trazo que se escarcha | mano quieta 0,1 s antes de soltar (cristaliza) |

Los acentos son capas aditivas pequeñas sobre los tres gestos; si no se hacen, el concepto se sostiene solo con tiempo + VFX + sonido.

## Qué NO cambia

- Lógica del hechizo, costes, recarga y prevision (`PrevisionHechizo`, `PrevisionCasteo3D`).
- La señal `conjuro_fase` y los nombres de los cast points: los clips nuevos se cuelgan de los mismos roles (`cast_mano_frente`, `cast_mano_alto`, `cast_mano_suelo`).
- La base de la jugadora (malla, albedo, pelo, orejas).

## Riesgos

- **Clips nuevos sobre `jugadora_base`**: su reposo en A obliga a traducir los clips (como pasó con `CastOneHandFront`). Hay que generarlos o retocarlos sobre su propio esqueleto.
- **Libro animable**: para abrirse y cerrarse de golpe hace falta el libro con tapas en pivote (el mismo requisito que el cofre legendario).
- **Hold y hitstop juntos** pueden sumar demasiada pausa: medir en el lab con `Sensacion3D` antes de fijar.

## Qué necesitamos

Lámina de bocetos: `docs/LAMINA_CAST_JUGADORA_2026-12-09.html`.

**Decisiones de Pablo (antes de producir nada)**
1. ¿Vale la idea «el libro es el que lanza» (se abre, da la tinta y se cierra de golpe)?
2. ¿El conjuro UAL de flecha + fuego se queda aparte o pasa a los tres gestos?
3. Tiempos objetivo: disparo a ~0,25 s y control a ~0,65 s. ¿Se puede cancelar el cierre al moverse?
4. Haz y muro sostenidos: ¿quieta o andando despacio?

**Animación (sobre el esqueleto de `jugadora_base`)**
- Tres gestos (Empuje, Alzar, Plantar), cada uno en tres trozos: *preparar* (bucle), *arrancar + soltar* (un disparo, con pose extrema al final) y *cerrar*. Son 7 clips, porque *preparar* es común a los tres.
- Libro siempre en la mano izquierda dentro del propio clip; así sobra `BrazoLibro3D`.
- Fuente por decidir: rehacer `CastOneHandFront/Up/Ground` con IK del Pipeline (rápido y controlable), Meshy texto→animación (prompts en `arte/meshy/PROMPTS_CAST.md`, hay que actualizarlos) o a mano en Blender.

**Libro**
- Un libro con tapas que giren sobre un pivote, para abrirlo y cerrarlo de golpe. Hace falta lo mismo para el cofre legendario: conviene hacer una sola pieza para los dos.

**VFX**
- El hilo de tinta: una cinta con parámetros por elemento (color, textura, ruido, partículas).
- Los glifos que flotan sobre la página, el smear de 1 fotograma y el polvo de tinta al cerrar.
- El estallido de cada elemento en el punto de origen (se puede reutilizar `ConjuroVfx3D` / `FasesFuego3D`).

**Sonido**
- Un rasgado corto de papel al arrancar.
- El «clac» del libro al cerrar, con 2 o 3 variantes.
- Los bucles de carga y el golpe de cada elemento ya están aprobados.

**Código (delegado a Sonnet)**
- Fases preparar, arrancar, soltar y cerrar en `Pj3D`/`Jugador3D`, colgadas de `conjuro_fase`.
- Ventana de cancelación, máscara de tren superior para lanzar andando, hold y un impulso a `CapaMuelles3D`.
- El libro vuelve a la cadera al cerrar.
- `RETARDO_CONJURO` con los tiempos nuevos.
- Una prueba que mida el tiempo de pulsar a disparar y de pulsar a tener el control.

---

## Revisión 9/12: lámina v2 y vídeo de Kling

Material en `arte/conceptos/cast_jugadora_2026-12-09/`: `lamina_lanzar_con_el_libro_v2.webp` (lámina pintada), `kling_referencia_tres_gestos.mp4` (12 s, 1280×720), `kling_inicio_capa_roja.png` (fotograma inicial) y `hoja_fotogramas.html` (hoja de fotogramas: servir la carpeta por HTTP y abrirla).

### Qué tomar de cada uno

| Momento | Referencia buena | Nota |
|---|---|---|
| Preparar | lámina, viñeta 1 | **Adoptar:** círculo de glifos flotando sobre la página. Puede enseñar los glifos REALES del hechizo (`Lanzador3D` ya los conoce). |
| Arrancar | lámina, viñeta 2 + vídeo 4,2–4,7 s | La gota de tinta que se estira desde la página y el hilo que va de la página a los dedos. |
| Soltar · Empuje | lámina (Empuje grande) | En el vídeo (1,0–3,1 s) el brazo queda doblado y la bola flota sobre la mano: no sirve. Del vídeo sí vale **la capa volando atrás (2,1 s)**. |
| Soltar · Alzar | **vídeo 5,2–6,3 s** | Brazo recto arriba con el libro bajo, como pedía el concepto. En la lámina sube también el libro: descartado (dos brazos alrededor de la cabeza). |
| Soltar · Plantar | **vídeo 8,4–11,0 s** | Rodilla en el suelo, círculo y púas (decidido el 9/12). |
| Cerrar | lámina, viñeta 4 | En el vídeo solo cierra una vez (7,3 s) y sin golpe. |
| Aros de tinta en la muñeca | lámina (en todas las viñetas) | **Adoptar:** la tinta enroscada se queda en la muñeca desde Arrancar hasta el estallido. |

### Decisiones nuevas que salen de las referencias

- **La tinta es siempre dorada; el elemento sale en el estallido.** La lámina pinta todo el hilo en ámbar y se lee mejor que un hilo de cada color. Es más barato (un solo material de tinta) y cuadra con «la tinta es la constante». El elemento tiñe la página, el estallido y la forma. *(Cambia la tabla «El elemento como acento»: el hilo ya no cambia de color.)*
- **El libro del juego es el rúnico azul** (`Equipo3D.nivel_grimorio` = 2, `grimorio_2.glb`). En la lámina es marrón con un sol y en el vídeo cambia de diseño a mitad. Ninguno de los dos manda: se usa el del juego.
- **El vídeo dura unos 3 s por gesto**; el juego, unos 0,65 s. Del vídeo se toman poses y cómo se mueve la ropa, nunca tiempos.

## Implementación: qué hace falta

Estado comprobado en el código (9/12):
- El personaje del juego es **`jugadora_intermedia`** (commit `ce505a74`), con el mismo esqueleto que `jugadora_base`. La lámina v2 la representa bien.
- **El libro es una malla rígida** (`grimorio_2.glb`: un nodo, sin huesos ni animación). No puede abrirse ni cerrarse.
- **La capa larga roja no tiene muelles** (`ropa.json`: `capa_larga_int` / `capa_roja_v2_int` sin `"muelles": true`; solo `capa` y `capa_verde` de la chibi los llevan). Hoy la capa no puede volar hacia atrás.
- `ConjuroVfx3D` ya tiene `voluta`, `forma` (mano, alto y suelo), `destello` y `onda`, colgados de `conjuro_fase`. `RunaSuelo3D` dibuja un sello circular en el suelo (el del chamán).

### Fase A: prototipo de sensación, sin clips nuevos (se puede empezar ya)
Objetivo: probar ritmo, tinta y «clac» en el juego antes de encargar animación.
1. **Tiempos:** `RETARDO_CONJURO` y el recorte de los cast points actuales a ~0,25 s hasta el disparo. Ventana de cancelación del cierre al moverse o lanzar otra vez.
2. **VFX de tinta (un solo material dorado):** gota y hilo de la página a los dedos (sustituye a `voluta`), aros en la muñeca hasta el disparo, círculo de glifos sobre la página mientras se prepara y polvo de tinta al cerrar.
3. **Sello en el suelo para Plantar:** reutilizar `RunaSuelo3D` con el glifo del hechizo y el color del elemento; las púas ya existen en el tramo de tierra.
4. **Sonido:** rasgado de papel al arrancar y «clac» al cerrar (2–3 variantes).
5. **Prueba:** que mida el tiempo de pulsar a disparar y de pulsar a tener el control.

### Fase B: piezas de arte
6. **Libro animable:** `grimorio_2` con las dos tapas y un bloque de páginas en pivote (abrir, abierto y cerrar de golpe). Hacer la misma pieza para el cofre legendario.
7. **Muelles para la capa larga:** las cadenas de huesos de `CapaMuelles3D` en `ropa_int_capa_roja_v2` (la herramienta `montar_ropa_glb.gd` ya lo hace para la chibi) y un impulso hacia atrás en el disparo.
8. **Clips sobre `jugadora_intermedia`:** Preparar (bucle, común), y Arrancar + Soltar y Cerrar para cada gesto: **7 clips**. El libro va en la izquierda dentro del clip (sobra `BrazoLibro3D`). Referencias: la lámina v2 para Empuje y Plantar, el vídeo para Alzar. Fuente por decidir: IK del Pipeline, Meshy o Blender.

### Fase C: montaje y acabado
9. Fases preparar, arrancar, soltar y cerrar en `Pj3D`/`Jugador3D` con los clips nuevos. Máscara de tren superior para preparar andando. Hold de 2–3 fotogramas. El libro vuelve a la cadera derecha al cerrar (`GRIMORIO_INTERMEDIA_POS`).
10. Retirar el conjuro UAL de flecha + fuego (`Pj3D.CONJURO_UAL`, `Lanzador3D.usa_conjuro_ual`): pasa a Empuje (decidido el 9/12).
11. Acentos por elemento (aditivos, opcionales).

### Decisiones de Pablo (9/12)
- **Tinta:** de momento **una genérica, la misma para todos los elementos** (la dorada de la lámina). No se descarta una por elemento más adelante: el material de tinta se hace con color, textura y ruido como parámetros, para poder variarlo por elemento sin rehacerlo.
- **Plantar: rodilla en el suelo, como en el vídeo** (8,4–11 s). Coste: levantarse alarga la recuperación. El disparo puede seguir a ~0,35 s (tierra es la más lenta), pero el control completo pasa de ~0,65 s a ~0,85–0,95 s. Por eso, en Plantar, el cierre se cancela al moverse en cuanto la rodilla deja el suelo.
- **Conjuro de flecha + fuego → Empuje.** Se retira el conjuro UAL como camino aparte: flecha + fuego usa el gesto Empuje como el resto. Referencia: la pose de la lámina (brazo recto al frente) y, del vídeo, la carga en la mano (1,0–1,6 s) y la capa volando hacia atrás (2,1 s).
