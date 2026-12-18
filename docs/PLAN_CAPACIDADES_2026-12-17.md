# Revisión ambiciosa y plan de implantación de capacidades (17/12/2026)

Sigue a `docs/AUDITORIA_CAPACIDADES_2026-12-17.md` y a la lámina `docs/capturas/lamina_capacidades/LAMINA_CAPACIDADES.png`.
Pablo (17/12): «prepara una revisión más ambiciosa. Prepara un plan para implementar lo que más impacto puede mejorar junto a lo que es barato de implementar».

## 1. Qué cambia respecto a la auditoría

La auditoría revisaba **funciones sueltas** («¿tenemos SSIL?»). Esta revisión mira **resultados**: qué le falta a lo que ve y oye la jugadora en la ruta de la demo (cueva de Terra Fina → bosques → Sumicio → Guardabosques → Canouro).

El plan agrupa las funciones en **paquetes** que persiguen un resultado medible. Un ajuste barato entra en el paquete donde rinde, no por separado. Cada paquete termina con la lámina regenerada, la GPU medida y una sala para jugar.

Se respeta lo ya decidido:
- Cámara fija.
- Nada de sombra azul o turquesa en el bosque (Pablo, 10/12).
- Fuego sin amarillo.
- Referencias del bosque: Tiny Glade, Hob, Trine 4 y Ori (5/12).
- Un solo lab de VFX y un solo lab de físicas.
- No decimar assets.
- La demo solo tiene fuego, agua y tierra.

## 2. Diagnóstico medido (capturas de la lámina, cámara A)

Medido sobre `base.png` de cada escena, en luminancia de 0 a 255.

| | Bosque (Demo de novedades) | Cueva (Terra Fina, prototipo) |
|---|---|---|
| Luminancia media / desviación | 110 / 56 | **40 / 16** |
| Píxeles oscuros (<64) / medios / claros (>192) | 30 % / 64 % / 6 % | **96 % / 4 % / 0 %** |
| Cuarto superior (fondo) / cuarto inferior (primer plano) | **54 / 142** | 23 / 45 |
| Jugadora / su entorno inmediato | **147 / 165** | 65 / 50 |
| Saturación media | 0,54 | 0,30 |

**Qué dicen los números:**
1. **El bosque tiene la profundidad al revés.** El fondo es casi tres veces más oscuro que el primer plano. En las referencias (Tiny Glade, Ori), lo lejano se aclara y se aviva con el aire. Aquí el fondo es una pared oscura de copas. *Lo arreglan la perspectiva aérea, la niebla de altura, el polvo en la luz y las sombras de nubes en el primer plano.*
2. **La jugadora se pierde en el bosque:** es más oscura que el claro que la rodea (147 frente a 165). Leerla depende de la forma, no del valor. *Lo arreglan un contraluz de personaje y un claro menos quemado (LUT y relleno).*
3. **La cueva es un pozo:** el 96 % de la imagen está por debajo de 64 y no hay ni un píxel claro. No hay focos que guíen la vista. Las antorchas y el verde de las raíces son manchas pequeñas. *Lo arreglan focos con cookies, polvo en los haces, niebla volumétrica local, un relleno frío bajo y una LUT de cueva.* Además, la cueva es la primera zona de la demo y tiene el problema de los 60 fps (MS-496).
4. **El coste no es el freno.** Ningún ajuste de la lámina subió la GPU más de 0,3 ms, y eso está dentro del ruido (la media varía ±1,5 ms entre pasadas iguales: hay que usar la mediana). El freno es **afinar**: la niebla pasó de invisible a lechosa sin término medio, y FSR no ahorra nada. Hace falta medir mejor antes de construir.
5. **La LUT de prueba de la lámina tiñe las sombras de verde azulado.** Eso choca con la decisión del 10/12. La de verdad tiene que oscurecer sin virar a azul.

## 3. Los paquetes (cada uno junta lo barato con lo de más impacto)

Trabajo: XS = menos de 1 h · S = medio día · M = 1-2 días · L = 3-5 días. La mejora es la estimada en la auditoría, de 0 a 5.

### F0 · Medir bien antes de tocar (1-2 días) · **requisito de todo lo demás**
| Pieza | Por qué | Trabajo |
|---|---|---|
| **Medidor de look**: `captura_lamina_capacidades.gd` + `lamina_capacidades.py` sacan las cifras de la tabla de arriba (fondo/primer plano, jugadora/entorno, % de oscuros) y la **mediana** de la GPU de 3 pasadas | Que cada paquete tenga un objetivo con número, no «se ve mejor» | S |
| **Por qué FSR no ahorra**: separar el coste por pasadas (sombras, SSAO, MSAA, agua, partículas) con la regla «ocultar y ver que la cifra cambia» | Si la GPU no está en los píxeles, FSR no sirve, y MS-496 se resuelve por otro lado | S-M |
| **Si CicloDia3D pisa la niebla** (la escribe cada fotograma «si el mapa la usa») | Sin esto, la niebla de F1 no se puede afinar | XS |
| Horneado de shaders al exportar, rangos de visibilidad en el vestido | Baratos, quitan tirones y bajan el coste | S + S |

**Listo cuando:** la lámina muestra las cifras de look y la GPU en mediana, y se conoce la pasada que más pesa en la cueva.

### F1 · «Aire» en el bosque (3-4 días) · mejora 4
Objetivo medido: **fondo ≥ 0,8 × primer plano** (hoy 0,38) y **jugadora separada de su entorno al menos 30 niveles** (hoy 18), sin bajar de 60 fps.
| Pieza | Trabajo | Mejora |
|---|---|---|
| Niebla de altura + perspectiva aérea **por zona** en `LuzZona3D`, afinada con el medidor | XS-S | 4 |
| Sombras de nubes animadas con el viento común (`Ocluso3D.VIENTO_DIR`; el vendaval de `Microclima3D` las acelera) | S-M | 4 |
| Polvo en suspensión en los claros con sol | S | 3 |
| Contraluz de personaje (rim) y relleno suave en los presets de zona | S | 3 |
| LUT del bosque: menos quemado en los claros, **sin sombra azul** | S-M | 4 |
| Ajustes baratos de sombra: mezcla de cascadas, PCSS suave, alpha-to-coverage en hojas, SMAA | XS | 2-3 |

**Se ve en:** la lámina regenerada (bosque) y una partida en la Demo de novedades.

### F2 · Cueva legible (3-4 días) · mejora 4, y es la primera zona de la demo
Objetivo medido: **oscuros < 75 %** (hoy 96 %), **al menos un foco claro por pantalla** (píxeles > 160) y **60 fps** (cierra MS-496 junto con F0).
| Pieza | Trabajo | Mejora |
|---|---|---|
| Focos con cookie (rejas, grietas, raíces) que dibujan formas en el suelo | S | 3 |
| Polvo y niebla volumétrica local **solo dentro de los haces** (`FogVolume`), no en toda la sala | S-M | 4 |
| Relleno frío bajo y LUT de cueva (levantar los negros sin aplanar) | S-M | 4 |
| SSIL solo en salas con fuente de color fuerte (lava, raíces verdes), **si el medidor lo justifica** | S | 2-3 |
| Proyección de caja en la sonda de la sala con agua | XS | 2 |

### F3 · Suelo que no se repite (3-5 días) · mejora 4
Dentro del camino de los materiales por familia (MS-318), en el shader común, no material a material.
| Pieza | Trabajo | Mejora |
|---|---|---|
| Anti-tiling por muestreo hexagonal en los suelos de bosque y cueva | S-M | 4 |
| Mezcla por altura entre capas del suelo (hierba, tierra, piedra) | M | 3 |
| Normales de detalle de cerca | S | 2 |
| Normales ponderadas al importar (scripts de Blender) | S | 2 |
| *(Ambicioso)* desgaste por curvatura en las piedras: horneado de curvatura en Blender + máscara | M + M | 2-3 |

### F4 · Sonido de lugar (2-3 días + la música) · mejora 4 · **puede ir en paralelo**
| Pieza | Trabajo | Mejora |
|---|---|---|
| Zonas de reverberación (cueva, ruinas de interior, bosque abierto) con `Area3D` | S | 4 |
| Ducking: bajar el ambiente en combate, jefe y muerte (MS-336) | S | 3 |
| Música por capas con `AudioStreamInteractive` (exploración → tensión → combate) | M | 4 |
| Doppler en los proyectiles que pasan cerca | XS | 1 |

**Bloqueo:** la música por capas necesita la música de exploración partida en capas (MS-69). El sistema se puede montar antes con capas de prueba.

### F5 · Golpes con peso (5-8 días) · mejora 4 · **puede ir en paralelo**
Casos en `laboratorios/fisicas/casos.json` y en PtCombate2. No se crean labs nuevos.
| Pieza | Trabajo | Mejora |
|---|---|---|
| Ragdoll de goblins al morir (Jolt), mezclado con el final del clip de muerte de Kimodo | M-L | 4 |
| Fractura prefracturada de muros agrietados y piezas que se rompen (Cell Fracture → `RigidBody3D`) | M | 4 |
| Colisión de partículas con el suelo (chispas, gotas, astillas) | S | 3 |
| Motion warping: que el golpe F y la embestida encajen con el enemigo | M | 3 |
| Ventanas de cancelación por clip | M | 3 |

### F6 · Lo ambicioso, con puerta de decisión (4-6 días, experimental)
Cada pieza se prueba en **una sala**. Si no gana con claridad en la lámina y en una partida, se archiva.
| Pieza | Trabajo | Mejora | Puerta |
|---|---|---|---|
| LightmapGI horneado en una sala del generador (paso del lote) | L | 4 | ¿Se ve mejor que SSIL y aguanta la magia que cambia la luz (braseros, fuego)? |
| Reflejo plano en un estanque de lucimiento | M | 3 | ¿Cuesta menos de 1 ms de mediana? |
| Pivot Painter en una especie de árbol (copas que se mecen por rama) | M-L | 3 | ¿Lo nota Pablo jugando? |

## 4. Orden, calendario y dependencias

```
F0 Medir ──► F2 Cueva ──► F1 Bosque ──► F3 Suelo ──► F6 Ambicioso
              (primera zona y MS-496)
F4 Sonido   ── en paralelo desde el principio (no toca el render)
F5 Golpes   ── en paralelo desde el principio (combate y física)
```

- **La cueva va antes que el bosque:** es lo primero que ve quien juega la demo, tiene el peor diagnóstico (96 % oscuro) y comparte el trabajo de fps de MS-496.
- **F4 y F5 son independientes del render:** cada uno puede ir en su propia sesión sin pisar archivos.
- **Total:** unos 20-30 días de trabajo. En serie, el camino del render (F0 → F2 → F1 → F3) son unos 10-15 días. F4 y F5 caben en paralelo dentro de ese tiempo.

## 5. Cómo se comprueba cada paquete

1. La lámina regenerada con antes y después, las cifras de look y la mediana de la GPU de 3 pasadas.
2. Las cifras objetivo del paquete cumplidas (tabla de F1 y F2).
3. 60 fps en la cueva y en el bosque con la cámara A.
4. Una sala jugable para Pablo («Para probar»). Lo que solo se ve en fotos va a «Para revisar».
5. La batería de pruebas sin rojas nuevas.

## 6. Riesgos

- **La niebla y la LUT son de gusto:** pueden acabar en «A cambiar» varias veces. Por eso van con números y lámina, y en pasos pequeños.
- **La luz de la magia** (fuego, braseros, rayo) no entra en lo horneado: LightmapGI puede no servir. Por eso F6 va con puerta.
- **Ragdoll con los clips de Kimodo:** el paso del clip a la física puede verse brusco. Hay que probarlo en el lab de físicas antes de llevarlo a las salas.
- **FSR o el rendimiento:** si F0 descubre que el coste está en las sombras o en el agua, el plan de fps cambia (cascadas más cortas, sombras de copia reducida), no el de look.

## 7. Lo que queda fuera, y por qué

- Unidades físicas, autoexposición, nubes volumétricas y estrellas: la cámara no los ve, o habría que volver a afinar toda la luz.
- Terrain3D: rompe el diseño por casillas.
- Motion matching y VRS: no compensan.
- Todo el trazado de rayos, Nanite y DLSS: Godot no lo trae (ver la sección C de la auditoría).

## 8. Resultado de la ejecución (17/12/2026)

Todo vive en `presentacion/capacidades_3d.gd` (Capacidades3D), que se monta solo en todos los niveles. En el juego, **Ctrl+F6** apaga y enciende las mejoras para comparar. `MS_CAPACIDADES=0` las quita. Prueba: `herramientas/prueba_capacidades.gd`, 21 comprobaciones, 0 fallos. Lámina: `docs/capturas/lamina_capacidades/LAMINA_CAPACIDADES_DESPUES.png`.

**F0 · medir.** Hechas tres herramientas: `herramientas/medidor_look.py`, el modo `diag` / `diag_mm` / `piezas` de `captura_lamina_capacidades.gd` (mediana de 3 ventanas) y `herramientas/diag_multimesh.gd`. Lo que salió:
- **Cueva:** el techo de sombra (`TechoSombra`) eran 436 536 losetas sueltas y costaba 15 ms en las salas con techo (20,7 ms en total). Ahora cada tira de losetas de una fila es una caja estirada: 846 instancias, la misma sombra, 5,9 ms. Arreglado en `prueba_test2.gd`.
- **Bosque:** las sombras son el 45 % de la GPU (9,9 → 5,4 ms sin ellas) y el MultiMesh del vestido otro tanto. Por eso FSR no ahorra: el coste no depende de la resolución. Quitar la sombra a los árboles de fuera del mapa no cambió nada, así que esa pieza queda apagada. Los rangos de visibilidad no sirven aquí porque cada lote cubre todo el mapa; habría que trocear los lotes por zonas, y eso va en tarjeta.
- El ciclo de día no pisa la niebla (leído en el código).
- El horneado de shaders queda activado en `export_presets.cfg`. Ese archivo está fuera de git.

**F2 · cueva.** Un haz de luz por sala sobre su foco (25): un foco con cookie de grieta, un cono de luz aditivo y polvo. La bruma volumétrica salía como humo gris y se cambió por el cono. LUT de cueva: en la sala de salida, los oscuros bajan del 81 % al 39 %, sin azul. Realce de la jugadora. Coste: +0,1 ms. Sin SSIL: no lo justificaba. Sin box projection: no hay sondas que lo necesiten.

**F1 · bosque.** LUT que no quema los claros (7 % → 2 %, sin sombra azul). Sombras de nubes que corren con `Ocluso3D.VIENTO_DIR`. Realce de la jugadora. La niebla empieza detrás de la jugadora, con perspectiva aérea; en esta cámara casi no se nota (fondo/cerca 0,53 → 0,58). Mezcla de cascadas, sombra algo blanda, SMAA y alpha-to-coverage. Coste: +1,3 ms (10,3 → 11,6).

**F3 · suelo.** Embaldosado hexagonal en el shader del suelo (`hex_tiling`): ≈ 0,8 ms en el bosque. No hechos: el *height blend* (las mezclas ya usan el relieve de la textura), las *detail normals* y el desgaste por curvatura, que pide horneados de Blender.

**F4 · sonido.** Reverberación del bus Mundo según el estilo: cueva, ruinas y bosque. *Ducking*: los ambientes (`Sfx3D.ambiente`, grupo `sfx_ambiente`) bajan 7 dB con un enemigo en combate a 14 u. No hechos: la música por capas, porque no hay música (MS-69), y el Doppler, porque no hay sonidos que se muevan deprisa.

**F5 · golpes.** Golpe guiado: la F sale hacia el enemigo que está a 2,6 u o menos y a 50° o menos. No mueve a la jugadora. Cascotes con física al romper un muro agrietado. No hechos: el ragdoll, porque cambia una muerte ya animada por elemento y pide huesos físicos por modelo; el *motion warping* con desplazamiento, porque necesita el choque con paredes; las ventanas de cancelación, porque ya hay buffer de pulsación y hay que jugarlo primero; y la colisión de partículas. Todo eso va en tarjetas.

**F6 · puerta.**
- LightmapGI: Godot solo lo hornea desde el editor, no desde un script, y los niveles se montan desde letras al cargar. La puerta no pasa.
- Reflejo plano: es una segunda pasada de cámara, y la geometría y las sombras ya son el 90 % del coste del bosque. Se estima en +3-5 ms, lejos del límite de 1 ms. No se ha medido; la puerta no pasa.
- Pivot Painter: hace falta hornear en Blender. Queda aparcado.

**Rebakeo.** `crear_cueva_terrafina_v3.gd` sale «igual»: las mejoras se montan al cargar, no en el mapa. El lote `bosque_piloto` sí cambiaba: regenerarlo quitaba `modelo=epico` de un cofre, así que se devolvió a como estaba. Las mejoras se ven igual en todos los bosques.

**Pruebas que fallaban antes.** `prueba_sensacion` (14), `prueba_sensacion_4` (7) y `prueba_limo_combate` (2) fallan igual con las mejoras apagadas, así que no vienen de este trabajo.