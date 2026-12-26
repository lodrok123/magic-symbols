# Haz de gas: identidad del elemento (26/12/2026)

Pablo: «Revisaría el gas para que tenga más identidad del elemento sin modificar su comportamiento».

## 1. Qué cambia

Solo el **dibujo** toon de cada elemento. La simulación (gas, velocidad, sólidos, reacción del choque) y la lógica no se tocan.

| elemento | qué fallaba | qué se hace |
|---|---|---|
| **agua** | masa pálida y plana que se lavaba sobre la hierba: se leía como gas teñido | orilla de espuma blanca rota por el flujo, espuma donde el agua se estrella (junto al contacto), destellos duros donde la superficie mira a la luz, fondo más hondo en lo grueso y más opaca |
| **fuego** | un tercio de la llama era amarillo (el gusto de Pablo: rojos y naranjas con contraste) | orilla de brasa más oscura y ancha, cuerpo naranja saturado, el tono claro (naranja claro) solo en lo más caliente; el borde de arriba se rompe más (lenguas que lamen hacia arriba) |
| **viento** | a potencia alta los trazos blancos en zigzag se confundían con un rayo | alma blanca con orilla verde menta en dos escalones; el trazo se alisa a lo largo del haz (±1 celda) |
| **rayo** | en el choque mandaba una mancha azul quieta | el aire cargado parpadea con cada redibujo del trazo y tapa menos |

Hoja: `docs/capturas/vfx_en_juego/haz_gas_identidad/HOJA_ANTES_DESPUES.jpg` (cámara del juego, Bosque 01, RTX 4070 del portátil).

## 2. Cómo se apaga

`magic_symbols/vfx_haz_gas_identidad` en `project.godot` (`true` de serie). Con `false`, el dibujo de antes tal cual.

En el lab del haz de gas (Mayús+F12 en el LabVfxComparativa3D): **Tab** alterna identidad sí / no (no se guarda) y **Z** pasa al elemento siguiente
(fuego → agua → rayo → viento; hielo, magma y tierra salen con el gas de fuego). La reacción del choque pasa a **AvPág / RePág**: en Z / X tapaba la Z del lab
y con el gas puesto no se podía salir del fuego.

Pablo, 26/12, sobre el fuego: «me parece aceptable, parece un lanzallamas que es la referencia».

## 3. Cómo está hecho

- `shaders/vista_comun.glslinc`: un `vec4 ident` más al final del UBO de la vista (`IDENT`). Lo pone `HazGasRaymarch.identidad` desde `HazGas.identidad_on()`.
- `raymarch_toon_agua.glsl`, `raymarch_toon.glsl` (fuego), `raymarch_toon_viento.glsl`, `raymarch_toon_rayo.glsl`: cada bloque nuevo va tras `if (IDENT)` y con la fecha.
- Los colores del agua siguen saliendo de `AguaPaleta` (la espuma es su ESPUMA); los del viento, de su paleta (la orilla es su SOMBRA).

## 4. Medidas

El gas no cambia: `prueba_haz_tamano` da las mismas medidas con la identidad encendida y apagada (chorro, choque a los lados, hacia la jugadora, rejilla), y `prueba_haz_gas_juego` el mismo T del eje, hollín y masa que pasa la cara.

Amarillo en el fuego (`prueba_haz_gas_juego`, píxeles de H 45-70° sobre los de fuego; la prueba pide menos del 1 %):

| caso | antes | ahora |
|---|---|---|
| aire | 37,9 % | 0,08 % |
| muro | 32,0 % | 0,00 % |
| roca | 34,2 % | 0,14 % |
| goblin | 39,0 % | 0,00 % |

Coste (ms de GPU por haz, una medida, básico / máximo): fuego 5,8 / 4,5 (antes 5,5 / 4,7), agua 2,0 / 1,5 (2,0 / 1,5), viento 0,27 / 0,31 (0,27 / 0,28), rayo 0,17 / 0,20 (0,19 / 0,22). Dentro del ruido entre pasadas.

## 5. Pruebas

Con ventana: `prueba_haz_gas_agua` 0 fallos. `prueba_haz_gas_juego` (aire, muro, roca, goblin) 1 fallo, antes 5: quedan «roca: la masa pasa del plano del tope» y, aparte, «largo: el haz se dibuja con gas», que fallan igual con la identidad apagada. `prueba_haz_gas_viento_rayo` 3 fallos, 4 con la identidad apagada (rayo cuerpo ×2 y rayo destello: son de la lógica). `prueba_haz_tamano` 1 fallo intermitente que ya estaba (el chorro básico del fuego mide 0,26 o 0,36 m según la pasada).

Sin ventana, 0 fallos: `prueba_haz_gas_reaccion`, `prueba_haz_gas_juego`, `prueba_haz_gas_agua`, `prueba_haz_gas_viento_rayo`. `prueba_vfx_en_juego` 1 fallo que ya estaba (agua · muro: la expiración).

## 6. Fuego: los mandos del lanzallamas (esto SÍ cambia el gas)

Pablo, tras moverlos en el lab: «estos parámetros para fuego se sienten como un lanzallamas». Pasan a ser los de serie del fuego (`HazGas.params`):

| mando | antes (la demo) | ahora |
|---|---|---|
| Viento (`wind`) | 8 | 18,9 |
| Empuje tras el choque (`push`) | 5 | 7,8 |
| Turbulencia (`turbulence`) | 55 | 43,5 |
| Remolinos (`confine`) | 24 | 46,4 |
| Desgarro fino (`subgrid`) | 8 | 7,8 |
| Viscosidad (`viscosity`) | 0,03 | 0,084 |
| Espesor del humo (`thickness`) | 0,75 | 0,8 |
| Humo del fuego (`sootYield`) | 1,3 | 0,8 |

Agua, viento y rayo ponen sus valores encima y no cambian. Medido en el Bosque 01: el choque contra el muro se abre algo más (a los lados 1,81 → 2,00 m con el haz
máximo, 0,89 → 1,07 m con el básico; la masa que pasa la cara 80,6 → 90,9 %), hay menos hollín (0,13 → 0,04 en el eje al aire) y el chorro mide lo mismo.
Los pesos de la reactividad acotada se afinaron con los valores de antes: conviene volver a mirarlos.

## 7. Pendiente

- Que Pablo lo vea en movimiento: todo lo anterior son fotos fijas.
- El viento es lo que menos cambia. Su zigzag viene del gas (la turbulencia); más identidad pediría tocar el comportamiento o volver a las cintas.
- Los fallos de las pruebas que ya estaban (roca, largo, rayo cuerpo, rayo destello, expiración del agua) no son de este trabajo y siguen sin mirar.

## 8. Agua: propuesta manguera a presion (aceptada por Pablo el 26/12: «Me vale»)

Gif: `docs/capturas/vfx_en_juego/haz_gas_identidad/AGUA_PROPUESTA_MANGUERA.gif` (arriba el agua de antes, abajo la propuesta; basico y maximo).
Se graba con `herramientas/captura_gif_haz_gas.gd` y se monta con `tools/gif_haz_gas.ps1`.

- **Gas** (`HazGas.PARAMS_AGUA`; los de antes en `PARAMS_AGUA_ANTES`): wind 6 -> 12, push 5 -> 8, weight 30 -> 45, cool 0,35 -> 1,1, viscosity 0,15 -> 0,08, turbulence 6 -> 10.
- **Dibujo:** la espuma del golpe mas recogida y solo con el chorro encendido; al soltar, la orilla afloja y el agua se va en turquesa transparente (antes quedaba un fantasma blanco).
- **Medido** (`prueba_haz_gas_agua`, contra el muro): lamina pegada 77 -> 73 %, ancho 2,9 chorros (igual), llega al suelo; 0 fallos.

## 9. Viento: propuesta vendaval (aceptada por Pablo el 26/12: «Me vale»)

Gif: `docs/capturas/vfx_en_juego/haz_gas_identidad/VIENTO_PROPUESTA_VENDAVAL.gif` (arriba el viento de antes, abajo la propuesta).

- **Gas** (`HazGas.PARAMS_VIENTO`; los de antes en `PARAMS_VIENTO_ANTES`): turbulence 22 -> 13, confine 26 -> 16, sootYield (remolino) 2,5 -> 1,5, beamSpeed 30 -> 38, push 5 -> 8. `wind` 30 no se toca (Pablo, 14/11).
- **Shaders del gas:** `VIENTO_HELICE` sin cintas 1,6 -> 1,1 (`gas_comun.glslinc`); pulsos de la rafaga 0,085 -> 0,06 (`gas_fuentes.glsl`): trazos mas largos.
- **Dibujo:** polvo 0,4 -> 0,55 (`toon_viento`). Siguen las lineas finas, sin masa y sin lazos gruesos.
- **Pruebas:** `prueba_haz_gas_viento_rayo` con ventana, 3 fallos, los mismos del rayo de antes (ninguno del viento); sin ventana, 0.

## 10. Rayo: propuesta arco voltaico (aceptada por Pablo el 26/12: «Me vale»)

Gif: `docs/capturas/vfx_en_juego/haz_gas_identidad/RAYO_PROPUESTA_ARCO_VOLTAICO.gif` (arriba el rayo de antes, abajo la propuesta).

- **Solo dibujo** (`HazGas.toon_rayo`; lo de antes en `TOON_RAYO_ANTES`): grosor 0,06 -> 0,085, zigzag 0,34 -> 0,44, brillo 1,25 -> 1,4, saltos 14 -> 11, umbral_arco 0,3 -> 0,5. `RAYO_CHISPAS_CADA` 3 -> 5 (menos chispas). El gas (`PARAMS_RAYO`) no cambia.
- **Pruebas:** `prueba_haz_gas_viento_rayo` con ventana, 3 fallos, los mismos de antes de tocar nada (rayo cuerpo x2 y rayo destello: son de la logica); sin ventana, 0.
