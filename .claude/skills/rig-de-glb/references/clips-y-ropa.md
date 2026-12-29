# Clips y ropa

Contenido: 1 De dónde sale un clip · 2 Cómo entra al juego · 3 Trampas de los clips · 4 Ropa · 5 Cosas en la mano

## 1. De dónde sale un clip

Mira primero si ya está: `captura_clips_pj` con `?` como lista imprime los clips de un personaje, y las galerías los enseñan en movimiento (`laboratorios/LabGaleriaUAL3D.tscn`, `LabJugadora3D`, `LabHumanoide3D`).

| Hace falta | Fuente | Nota |
|---|---|---|
| Andar, correr, golpe, morir de una raza | la familia (`ClipsFamilia.FUENTES`) | lo normal: no se busca nada |
| Oficio, gesto, rutina de NPC, conjuro | UAL 1 y 2 de Quaternius, `arte/ual/` | licencia CC0; proponer antes que Mixamo |
| Lo que UAL no tenga | Mixamo | los definitivos se bajan de mixamo.com, no del espejo de investigación. Los descarga Pablo |
| Postura o reacción de cuerpo entero (sentarse, llorar, asustarse) | Kimodo | no vale para oficios con herramienta ni gestos pequeños. Se genera en el sobremesa |
| Cuadrúpedo | los 17 del Wolf | Mixamo no tiene |
| Gesto propio del personaje (mordisco, cojera) | Blender, sobre su esqueleto | ejemplo: el Canouro |

## 2. Cómo entra al juego

1. Varios FBX a un GLB de solo esqueleto: `herramientas/mixamo_clips_a_glb.gd` (la orden, en su cabecera). Vale para Mixamo y Kimodo; `bucle:<clip>` saca un bucle de una postura mantenida. UAL ya está convertido con `tools/ual_a_mixamo.py`.
2. Fuente nueva en `jugador/clips_familia.gd`: constante `FUENTE_…` y su línea en `FUENTES`, bajo el id del modelo. La cabecera del archivo explica cada campo.
3. Si el clip hace un papel del juego (`walk`, `drink`, `roll`), el nombre de destino es el de `Pj3D.SINONIMOS`. Si es una alternativa, un nombre que no contenga ninguna de esas palabras: la búsqueda es por «contiene» y lo cogería sin querer.
4. El instante que importa (soltar, golpear) se mide y va en `Pj3D.INSTANTE_CLIP`.
5. Importa con `tools\gd_claude.ps1 -Importar` y mira la hoja con `captura_clips_pj`.

## 3. Trampas de los clips

- **Un personaje sin línea en `FUENTES` carga con cero clips y se queda clavado, sin ningún error.**
- `referencia` es el clip que fija la altura de los pies: tiene que estar de pie y apoyado. Sin ella, flota o se hunde.
- Mixamo «in place» trae la cadera desviada: `centrar`.
- UAL trae pista de dedos con otro reposo: `alinear_extra: DEDOS_ALINEAR`, o los dedos se meten en la palma.
- Kimodo trae un hueso raíz de Unreal; si no se funde, la escala de la cadera sale mal. Lo hace el conversor. En el elemental el cuerpo sale volando: no se usa.
- Con el Idle bien y el andar mal, mide la zancada antes de tocar pesos.

## 4. Ropa

La ropa son piezas aparte sobre el **mismo** esqueleto del cuerpo, con los pesos heredados del cuerpo.

- `herramientas/rig/encajar_ropa.py` encaja la prenda (separa de la piel, pasa pesos) con una config `herramientas/rig/ropa_*.json`; `herramientas/montar_ropa_glb.gd` la monta. Todo seguido, para la jugadora: `tools\encajar_ropa_intermedia.ps1`. **Lleva escrita la ruta `E:\magic-symbols` del sobremesa** y parte de prendas que están fuera de git: en el portátil no corre.
- Un solo factor de escala por prenda. Lo que no encaje se empuja o se remodela, no se estira.
- Orden de dentro a fuera: cada prenda se empuja fuera de las de debajo (`sobre`).
- Holgura de sobra en codos, axilas e ingles. Mírala con los brazos arriba y en zancada, no en reposo.
- Falda y túnica: con el peso entero de las piernas se parten en dos; se atenúa.
- Pablo quiere la capa y la capucha del uniforme en una sola pieza.
- `prueba_ropa_capa` tiene cinco fallos aceptados. Mira si son los mismos antes de culpar a tu cambio.

## 5. Cosas en la mano

- **Escudo:** `enemigos/agarre_escudo_3d.gd`. El eje de codo a puño cruza el disco por dentro; colgado por delante del brazo, flota.
- **Libro:** `jugador/brazo_libro_3d.gd`. La mano izquierda es del libro: un clip que mueva los dos brazos lo tapa.
- **Arma:** el origen en el puño, como la que sustituye.
- Se colocan después de la animación, con la pose final del fotograma. Medirlas con la pose del clip engaña.
