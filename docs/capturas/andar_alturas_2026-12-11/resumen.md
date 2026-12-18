# Andar entre niveles y por escaleras: medida (11/12/2026)

Herramienta: `herramientas/medir_andar_alturas.gd` (solo mide; no toca nada del juego).
Cómo se hizo (por limitaciones de esta máquina, una Intel UHD 620 donde la escena va a ~2 fotogramas/s con ventana):
- Medición SIN ventana (`--headless --fixed-fps 60`), un fotograma = 1/60 s. Se registra por fotograma renderizado (la jugadora se mueve en `_process`).
- Como sin ventana los MultiMesh no guardan sus transformaciones, el suelo del nivel 0 (un MultiMesh de cajas de casilla) se volcó antes CON ventana a `mm_<escena>.json`. Los demás triángulos (cajas, terrazas, ParedAltura, GridMap de Sumicio…) salen de las mallas en headless.
- Las capturas SÍ son con ventana, pero NO repiten el recorrido: se coloca a la jugadora quieta en la posición/altura/rol medidos en ese fotograma y se fotografía (cámara del juego y cámara propia a 2,5 u de lado).
- Suelo dibujado = rayo vertical desde y+2,5 contra los triángulos visibles de la región (excluidos: jugadora/personajes, hierba, decorado, sombras, agua, efectos, adornos de borde, guijarros, MultiMesh de más de 12 triángulos por instancia).
- Sondas de «cuerpo metido»: a 0,25 u delante/detrás/izq/der, rayo desde y+3,0; metido = superficie dibujada más de 0,15 u por encima de los pies.
- Columnas de la tabla: pies−dibujado positivo = pies por encima de lo dibujado (flota); negativo = pies por debajo (hundido). Las alturas son absolutas (el nivel 0 tiene y = 1,035).

## LIMITACIÓN IMPORTANTE de las escaleras
El pack Lost Cave no está en este repo (`arte/lostcave/piezas/lost_stair_b.tscn` no existe; salen errores de carga). La malla de las escaleras NO se dibuja aquí: en los bloques 2×2 de las escaleras solo hay lo que haya debajo (el suelo del nivel 0 o los cajones del piso). Por eso, dentro de esos bloques, «pies−dibujado» sale +1,5…+2,07 (es la ausencia del peldaño, no un fallo). Se da aparte el valor «fuera del bloque». **No se pudo medir si los pies siguen bien el peldaño real.** Sí se midió el suelo lógico (la rampa) y la continuidad de la altura.

## Escena: escaleras

Ejes medidos: W=(0.0, -1.0) D=(1.0, 0.0). Índice de triángulos del último recorrido: triángulos 1704 en 68 mallas (excluidas: { "nombre:flecha": 3, "nombre:sombra": 2, "jugadora": 8, "nombre:agua": 1, "nombre:arteborde": 61, "nombre:artefondo": 1, "nombre:artecomposiciones": 9 }).

| recorrido | llegó (s) | pies−dibujado máx (flota) | pies−dibujado mín (hundido) | Δy máx/fot. en suelo | vy máx en suelo (u/s) | trepando (s) / clips | aire (fot.) / clips | metido (fot. / máx u) | pos final (celda, nivel) |
|---|---|---|---|---|---|---|---|---|---|
| 1a_esc1_sube_andando | sí (5.73) | +2.068 t=3.68 (12,10) | -0.005 t=3.70 (12,9) | 0.013 t=2.25 (12,10) | 0.75 | 0.00 s / - | 0 / - | 0 / 0.000 - | (27.65, 3.11, 19.67) (12, 8) n2 |
| 1b_esc1_sube_corriendo | sí (3.17) | +2.065 t=2.07 (12,10) | -0.005 t=2.08 (12,9) | 0.024 t=0.63 (12,11) | 1.41 | 0.00 s / - | 0 / - | 0 / 0.000 - | (27.65, 3.11, 19.53) (12, 8) n2 |
| 2a_esc1_baja_andando | sí (7.17) | +2.068 t=2.25 (12,10) | -0.005 t=0.02 (12,8) | 0.013 t=2.30 (12,10) | 0.75 | 0.00 s / - | 0 / - | 0 / 0.000 - | (27.65, 1.03, 30.93) (12, 13) n0 |
| 2b_esc1_baja_corriendo | sí (3.93) | +2.051 t=1.32 (12,10) | -0.005 t=0.02 (12,8) | 0.024 t=2.10 (12,11) | 1.41 | 0.00 s / - | 0 / - | 0 / 0.000 - | (27.65, 1.03, 31.07) (12, 13) n0 |
| 3a_esc2_sube_andando | sí (8.60) | +2.060 t=5.12 (8,6) | -0.005 t=8.03 (8,3) | 0.013 t=2.42 (8,7) | 0.75 | 0.00 s / - | 0 / - | 0 / 0.000 - | (18.45, 5.18, 8.18) (8, 3) n4 |
| 3b_esc2_sube_corriendo | sí (4.70) | +2.060 t=2.83 (8,6) | -0.060 t=4.47 (8,3) | 0.024 t=2.12 (8,6) | 1.41 | 0.00 s / - | 0 / - | 0 / 0.000 - | (18.45, 5.18, 8.03) (8, 3) n4 |
| 4a_lado_fila_baja_este | sí (5.72) | +0.447 t=0.85 (11,11) | +0.000 t=0.02 (10,11) | 0.150 t=0.82 (11,11) | 9.00 | 0.00 s / - | 0 / - | 0 / 0.000 - | (33.21, 1.03, 26.45) (14, 11) n0 |
| 4b_lado_fila_alta_oeste | NO (-1.00) | +0.000 t=0.02 (13,10) | +0.000 t=0.02 (13,10) | 0.000 - | 0.00 | 0.00 s / - | 0 / - | 0 / 0.000 - | (29.92, 1.03, 24.15) (13, 10) n0 |
| 4c_lado_fila_alta_oeste_salto | sí (4.28) | +1.529 t=0.95 (12,10) | +0.000 t=0.02 (13,10) | 0.000 - | 0.00 | 0.00 s / - | 44 / walk|Walking×44 | 0 / 0.000 - | (24.29, 1.03, 24.15) (10, 10) n0 |
| 5a_sale_fila_alta_este | sí (4.28) | +1.529 t=0.02 (12,10) | +0.000 t=1.17 (13,10) | 0.023 t=1.77 (13,10) | 1.35 | 0.00 s / - | 21 / walk|Walking×21 | 0 / 0.000 - | (35.51, 1.03, 24.15) (15, 10) n0 |
| 5b_sale_fila_alta_oeste | sí (4.28) | +1.529 t=0.02 (11,10) | +0.000 t=1.17 (10,10) | 0.000 - | 0.00 | 0.00 s / - | 21 / walk|Walking×21 | 0 / 0.000 - | (19.69, 1.03, 24.15) (8, 10) n0 |

Otros datos por recorrido: suelo lógico − dibujado (en suelo), máx / mín; mayor Δy por fotograma contando aire; y mín/máx; fotogramas sin triángulo bajo los pies.

| recorrido | lógico−dibujado máx | lógico−dibujado mín | Δy máx/fot. (con aire) | y mín … máx | fotogramas sin dibujo | fotogramas | pies−dibujado fuera del bloque |
|---|---|---|---|---|---|---|---|
| 1a_esc1_sube_andando | +2.068 | -0.005 | 0.013 t=2.25 (12,10) | 1.035 … 3.105 | 0 | 380 | fuera del bloque (sin escalera dibujada): máx +0.000, mín -0.005 |
| 1b_esc1_sube_corriendo | +2.065 | -0.005 | 0.024 t=0.63 (12,11) | 1.035 … 3.105 | 0 | 226 | fuera del bloque (sin escalera dibujada): máx +0.000, mín -0.005 |
| 2a_esc1_baja_andando | +2.068 | -0.005 | 0.013 t=2.30 (12,10) | 1.035 … 3.105 | 0 | 467 | fuera del bloque (sin escalera dibujada): máx +0.000, mín -0.005 |
| 2b_esc1_baja_corriendo | +2.051 | -0.005 | 0.024 t=2.10 (12,11) | 1.035 … 3.105 | 0 | 273 | fuera del bloque (sin escalera dibujada): máx +0.000, mín -0.005 |
| 3a_esc2_sube_andando | +2.060 | -0.005 | 0.013 t=2.42 (8,7) | 3.105 … 5.175 | 0 | 553 | fuera del bloque (sin escalera dibujada): máx -0.005, mín -0.005 |
| 3b_esc2_sube_corriendo | +2.060 | -0.060 | 0.024 t=2.12 (8,6) | 3.105 … 5.175 | 0 | 319 | fuera del bloque (sin escalera dibujada): máx -0.005, mín -0.060 |
| 4a_lado_fila_baja_este | +0.447 | -0.000 | 0.150 t=0.82 (11,11) | 1.035 … 1.482 | 0 | 380 | fuera del bloque (sin escalera dibujada): máx +0.297, mín +0.000 |
| 4b_lado_fila_alta_oeste | +0.000 | +0.000 | 0.000 - | 1.035 … 1.035 | 0 | 361 | fuera del bloque (sin escalera dibujada): máx +0.000, mín +0.000 |
| 4c_lado_fila_alta_oeste_salto | +1.529 | +0.000 | 0.134 t=0.57 (13,10) | 1.035 … 2.569 | 0 | 294 | fuera del bloque (sin escalera dibujada): máx +0.000, mín +0.000 |
| 5a_sale_fila_alta_este | +1.529 | +0.000 | 0.128 t=1.15 (13,10) | 1.035 … 2.564 | 0 | 294 | fuera del bloque (sin escalera dibujada): máx +0.093, mín +0.000 |
| 5b_sale_fila_alta_oeste | +1.529 | +0.000 | 0.128 t=1.15 (10,10) | 1.035 … 2.564 | 0 | 294 | fuera del bloque (sin escalera dibujada): máx +0.000, mín +0.000 |

Capturas de los peores momentos (juego = cámara del juego; perfil = cámara propia a 2,5 u de lado):
- flotando en 4a_lado_fila_baja_este (fotograma 221, valor 0.297): `escaleras_flotando_i221_juego.png`, `escaleras_flotando_i221_perfil.png`
- salto_y en 4a_lado_fila_baja_este (fotograma 48, valor 0.150): `escaleras_salto_y_i48_juego.png`, `escaleras_salto_y_i48_perfil.png`

- **1a_esc1_sube_andando**: Escalera 1 subiendo recta, andando (fila 12 → piso de la fila 9)
- **1b_esc1_sube_corriendo**: Escalera 1 subiendo recta, corriendo
- **2a_esc1_baja_andando**: Escalera 1 bajando recta, andando (piso → fila 13)
- **2b_esc1_baja_corriendo**: Escalera 1 bajando recta, corriendo
- **3a_esc2_sube_andando**: Escalera 2 subiendo (nivel 2 → 4), andando
- **3b_esc2_sube_corriendo**: Escalera 2 subiendo, corriendo
- **4a_lado_fila_baja_este**: Entrar de lado en la fila baja: de (10,11) andando al este hasta (14,11)
- **4b_lado_fila_alta_oeste**: Entrar de lado en la fila alta: de (13,10) andando al oeste hasta (10,10), sin saltar
- **4c_lado_fila_alta_oeste_salto**: Igual que 4b pero saltando antes de entrar
- **5a_sale_fila_alta_este**: Salir por el lado desde la fila alta (12,10) al este hasta (15,10) (cae 1 nivel)
- **5b_sale_fila_alta_oeste**: Salir por el lado desde la fila alta (11,10) al oeste hasta (8,10) (cae 1 nivel)
## Escena: alturas

Ejes medidos: W=(0.0, -1.0) D=(1.0, 0.0). Índice de triángulos del último recorrido: triángulos 21316 en 22 mallas (excluidas: { "jugadora": 8, "nombre:agua": 33, "nombre:sombra": 1 }).

| recorrido | llegó (s) | pies−dibujado máx (flota) | pies−dibujado mín (hundido) | Δy máx/fot. en suelo | vy máx en suelo (u/s) | trepando (s) / clips | aire (fot.) / clips | metido (fot. / máx u) | pos final (celda, nivel) |
|---|---|---|---|---|---|---|---|---|---|
| 6a_pared_mas1_sin_salto | NO (-1.00) | +0.000 t=0.02 (7,7) | -1.080 t=2.23 (7,6) | 0.000 - | 0.00 | 0.00 s / - | 0 / - | 242 / 1.080 t=2.08 (7,6) | (17.25, 1.03, 13.82) (7, 6) n0 |
| 6b_pared_mas1_con_salto | sí (7.17) | +0.000 t=0.02 (7,7) | -0.379 t=4.75 (7,4) | 0.000 - | 0.00 | 0.00 s / - | 70 / walk|Walking×70 | 28 / 0.418 t=4.52 (7,4) | (17.25, 3.11, 5.87) (7, 2) n2 |
| 6c_borde_mas1_este | sí (7.17) | +0.000 t=4.03 (9,4) | -0.462 t=1.90 (7,4) | 0.000 - | 0.00 | 0.00 s / - | 17 / walk|Walking×17 | 85 / 0.746 t=3.93 (9,4) | (26.33, 1.03, 10.35) (11, 4) n0 |
| 6d_borde_mas2_sur | sí (5.73) | +0.000 t=2.67 (12,4) | -0.044 t=2.23 (12,3) | 0.000 - | 0.00 | 0.00 s / - | 25 / walk|Walking×25 | 11 / 0.782 t=2.50 (12,4) | (28.75, 1.03, 14.83) (12, 6) n0 |
| 6e_esquina_mas1_diagonal | sí (5.60) | +0.005 t=4.52 (8,5) | -0.045 t=4.40 (8,5) | 0.000 - | 0.00 | 0.00 s / - | 17 / walk|Walking×17 | 17 / 1.014 t=4.82 (9,6) | (21.86, 1.03, 15.06) (9, 6) n0 |
| 6f_esquina_fuera_nivel0 | sí (2.35) | +0.000 t=1.17 (9,6) | -1.022 t=0.98 (9,5) | 0.000 - | 0.00 | 0.00 s / - | 0 / - | 178 / 1.080 t=1.65 (8,6) | (19.24, 1.03, 14.09) (8, 6) n0 |

Otros datos por recorrido: suelo lógico − dibujado (en suelo), máx / mín; mayor Δy por fotograma contando aire; y mín/máx; fotogramas sin triángulo bajo los pies.

| recorrido | lógico−dibujado máx | lógico−dibujado mín | Δy máx/fot. (con aire) | y mín … máx | fotogramas sin dibujo | fotogramas | pies−dibujado fuera del bloque |
|---|---|---|---|---|---|---|---|
| 6a_pared_mas1_sin_salto | +0.000 | -1.080 | 0.000 - | 1.035 … 1.035 | 0 | 360 | fuera del bloque (sin escalera dibujada): máx +0.000, mín -1.080 |
| 6b_pared_mas1_con_salto | +0.000 | -0.379 | 0.134 t=4.77 (7,4) | 1.035 … 3.604 | 0 | 467 | fuera del bloque (sin escalera dibujada): máx +0.000, mín -0.379 |
| 6c_borde_mas1_este | +0.000 | -0.462 | 0.104 t=3.97 (9,4) | 1.035 … 2.070 | 0 | 467 | fuera del bloque (sin escalera dibujada): máx +0.000, mín -0.462 |
| 6d_borde_mas2_sur | +0.000 | -0.044 | 0.153 t=2.65 (12,4) | 1.035 … 3.105 | 0 | 381 | fuera del bloque (sin escalera dibujada): máx +0.000, mín -0.044 |
| 6e_esquina_mas1_diagonal | +0.005 | -0.045 | 0.104 t=4.80 (9,6) | 1.035 … 2.070 | 0 | 373 | fuera del bloque (sin escalera dibujada): máx +0.005, mín -0.045 |
| 6f_esquina_fuera_nivel0 | +0.000 | -1.022 | 0.000 - | 1.035 … 1.035 | 0 | 178 | fuera del bloque (sin escalera dibujada): máx +0.000, mín -1.022 |

Capturas de los peores momentos (juego = cámara del juego; perfil = cámara propia a 2,5 u de lado):
- metido en 6a_pared_mas1_sin_salto (fotograma 124, valor 1.080): `alturas_metido_i124_juego.png`, `alturas_metido_i124_perfil.png`
- hundido en 6a_pared_mas1_sin_salto (fotograma 133, valor 1.080): `alturas_hundido_i133_juego.png`, `alturas_hundido_i133_perfil.png`
- metido en 6f_esquina_fuera_nivel0 (fotograma 98, valor 1.080): `alturas_metido_i98_juego.png`, `alturas_metido_i98_perfil.png`

- **6a_pared_mas1_sin_salto**: Andar al norte contra la pared del +1 sin saltar (de (7,7) hacia (7,2))
- **6b_pared_mas1_con_salto**: Andar al norte con salto: 0 → +1 → +2
- **6c_borde_mas1_este**: Del +1 al este por el borde: de (6,4) a (11,4) (cae 1)
- **6d_borde_mas2_sur**: Del +2 al sur a nivel 0: de (12,2) a (12,6) (cae 2)
- **6e_esquina_mas1_diagonal**: En el +1, en diagonal hacia la esquina redondeada (8,5) y fuera
- **6f_esquina_fuera_nivel0**: Por fuera en el nivel 0, a 0,3 u de la cara este y de la cara sur, rodeando la esquina (8,5)
## Escena: sumicio

Ejes medidos: W=(0.0, -1.0) D=(1.0, 0.0). Índice de triángulos del último recorrido: triángulos 138202 en 32 mallas (excluidas: { "nombre:hierba": 1, "jugadora": 8 }).

| recorrido | llegó (s) | pies−dibujado máx (flota) | pies−dibujado mín (hundido) | Δy máx/fot. en suelo | vy máx en suelo (u/s) | trepando (s) / clips | aire (fot.) / clips | metido (fot. / máx u) | pos final (celda, nivel) |
|---|---|---|---|---|---|---|---|---|---|
| 7a_rampa_sube | sí (2.10) | -0.020 t=0.17 (17,15) | -0.035 t=0.72 (17,15) | 0.010 t=0.73 (17,15) | 0.59 | 0.00 s / - | 0 / - | 0 / 0.000 - | (40.25, 3.11, 33.63) (17, 14) n2 |
| 7b_rampa_baja | sí (2.10) | -0.020 t=0.72 (17,15) | -0.035 t=1.58 (17,15) | 0.010 t=0.75 (17,15) | 0.59 | 0.00 s / - | 0 / - | 0 / 0.000 - | (40.25, 2.59, 36.77) (17, 15) n1 |
| 7c_rampa_sube_corriendo | sí (1.23) | -0.020 t=0.17 (17,15) | -0.035 t=0.50 (17,15) | 0.018 t=0.53 (17,15) | 1.11 | 0.00 s / - | 0 / - | 0 / 0.000 - | (40.25, 3.11, 33.48) (17, 14) n2 |
| 7d_cuna_sube_diagonal | sí (2.00) | -0.000 t=1.42 (10,15) | -0.145 t=0.52 (10,15) | 0.150 t=0.52 (10,15) | 9.00 | 0.00 s / - | 0 / - | 10 / 0.332 t=0.50 (10,15) | (25.99, 3.11, 33.81) (11, 14) n2 |
| 7e_cuna_baja_diagonal | sí (2.00) | +0.107 t=1.70 (10,15) | -0.020 t=0.02 (11,14) | 0.150 t=1.70 (10,15) | 9.00 | 0.00 s / - | 0 / - | 10 / 0.329 t=1.72 (10,15) | (23.88, 2.59, 35.92) (10, 15) n1 |

Otros datos por recorrido: suelo lógico − dibujado (en suelo), máx / mín; mayor Δy por fotograma contando aire; y mín/máx; fotogramas sin triángulo bajo los pies.

| recorrido | lógico−dibujado máx | lógico−dibujado mín | Δy máx/fot. (con aire) | y mín … máx | fotogramas sin dibujo | fotogramas | pies−dibujado fuera del bloque |
|---|---|---|---|---|---|---|---|
| 7a_rampa_sube | -0.020 | -0.035 | 0.010 t=0.73 (17,15) | 2.551 … 3.105 | 0 | 163 | fuera del bloque (sin escalera dibujada): máx -0.020, mín -0.035 |
| 7b_rampa_baja | -0.020 | -0.035 | 0.010 t=0.75 (17,15) | 2.588 … 3.105 | 0 | 162 | fuera del bloque (sin escalera dibujada): máx -0.020, mín -0.035 |
| 7c_rampa_sube_corriendo | -0.020 | -0.035 | 0.018 t=0.53 (17,15) | 2.551 … 3.105 | 0 | 110 | fuera del bloque (sin escalera dibujada): máx -0.020, mín -0.035 |
| 7d_cuna_sube_diagonal | -0.000 | -0.020 | 0.150 t=0.52 (10,15) | 2.588 … 3.122 | 0 | 156 | fuera del bloque (sin escalera dibujada): máx -0.000, mín -0.145 |
| 7e_cuna_baja_diagonal | -0.000 | -0.020 | 0.150 t=1.70 (10,15) | 2.588 … 3.124 | 0 | 157 | fuera del bloque (sin escalera dibujada): máx +0.107, mín -0.020 |

Capturas de los peores momentos (juego = cámara del juego; perfil = cámara propia a 2,5 u de lado):
- metido en 7d_cuna_sube_diagonal (fotograma 29, valor 0.332): `sumicio_metido_i29_juego.png`, `sumicio_metido_i29_perfil.png`
- salto_y en 7d_cuna_sube_diagonal (fotograma 30, valor 0.150): `sumicio_salto_y_i30_juego.png`, `sumicio_salto_y_i30_perfil.png`

- **7a_rampa_sube**: Monte Sumicio: rampa de media planta, subiendo (casilla (17, 15))
- **7b_rampa_baja**: Monte Sumicio: la misma rampa bajando
- **7c_rampa_sube_corriendo**: Monte Sumicio: la misma rampa subiendo, corriendo
- **7d_cuna_sube_diagonal**: Monte Sumicio: esquina saliente con cuña, en diagonal subiendo
- **7e_cuna_baja_diagonal**: Monte Sumicio: la misma cuña bajando en diagonal

## Notas de lectura
- La columna «fuera del bloque (sin escalera dibujada)» solo tiene sentido en la escena de escaleras; en alturas y Sumicio es igual al total.
- «Δy máx/fotograma en suelo» 0,150 = 9 u/s × 1/60 s: es el tope de `move_toward` de `_vertical`; significa que la altura saltó a ese tope varios fotogramas seguidos (un escalón de 0,447 u en 4a, y la cuña de Sumicio en 7d/7e).
- En los recorridos con caída (5a, 5b, 6c, 6d, 6e) el clip durante el aire es el mismo que andando (`walk` / clip «Walking»); `_animar` no cambia de clip en el aire. `trepando` no se activó en ningún recorrido (0,00 s): ningún desnivel medido superó la tolerancia 0,55 u por encima de los pies.
- Capturas: carpeta de este resumen, `<escena>_<tipo>_i<fotograma>_juego.png` y `_perfil.png`. Todas se colocan a la jugadora quieta en la posición medida (no repiten el recorrido).
- CSV por fotograma en `csv/`.
