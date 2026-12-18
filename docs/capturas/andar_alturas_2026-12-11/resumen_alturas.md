## Escena: alturas

Ejes medidos: W=(0.0, -1.0) D=(1.0, 0.0). Índice de triángulos del último recorrido: triángulos 21316 en 22 mallas (excluidas: { "jugadora": 8, "nombre:agua": 33, "nombre:sombra": 1 }).

| recorrido | llegó (s) | pies−dibujado máx (flota) | pies−dibujado mín (hundido) | Δy máx/fot. en suelo | vy máx en suelo (u/s) | trepando (s) / clips | aire (fot.) / clips | metido (fot. / máx u) | pos final (celda, nivel) |
|---|---|---|---|---|---|---|---|---|---|
| 6a_pared_mas1_sin_salto | NO (-1.00) | +0.000 t=0.02 (7,7) | -0.111 t=2.08 (7,6) | 0.000 - | 0.00 | 0.00 s / - | 0 / - | 242 / 1.080 t=2.08 (7,6) | (17.25, 1.03, 14.06) (7, 6) n0 |
| 6b_pared_mas1_con_salto | sí (7.17) | +0.000 t=0.02 (7,7) | -0.379 t=4.75 (7,4) | 0.000 - | 0.00 | 0.00 s / - | 70 / walk|Walking×70 | 28 / 0.418 t=4.52 (7,4) | (17.25, 3.11, 5.87) (7, 2) n2 |
| 6c_borde_mas1_este | sí (7.17) | +0.000 t=4.03 (9,4) | -0.462 t=1.90 (7,4) | 0.000 - | 0.00 | 0.00 s / - | 17 / walk|Walking×17 | 85 / 0.746 t=3.93 (9,4) | (26.33, 1.03, 10.35) (11, 4) n0 |
| 6d_borde_mas2_sur | sí (5.73) | +0.000 t=2.67 (12,4) | -0.044 t=2.23 (12,3) | 0.000 - | 0.00 | 0.00 s / - | 25 / walk|Walking×25 | 11 / 0.782 t=2.50 (12,4) | (28.75, 1.03, 14.83) (12, 6) n0 |
| 6e_esquina_mas1_diagonal | sí (5.60) | +0.005 t=4.52 (8,5) | -0.045 t=4.40 (8,5) | 0.000 - | 0.00 | 0.00 s / - | 17 / walk|Walking×17 | 17 / 1.014 t=4.82 (9,6) | (21.86, 1.03, 15.06) (9, 6) n0 |
| 6f_esquina_fuera_nivel0 | sí (2.35) | +0.000 t=1.17 (9,6) | -1.022 t=0.98 (9,5) | 0.000 - | 0.00 | 0.00 s / - | 0 / - | 178 / 1.080 t=1.77 (8,6) | (19.26, 1.03, 14.12) (8, 6) n0 |

Otros datos por recorrido: suelo lógico − dibujado (en suelo), máx / mín; mayor Δy por fotograma contando aire; y mín/máx; fotogramas sin triángulo bajo los pies.

| recorrido | lógico−dibujado máx | lógico−dibujado mín | Δy máx/fot. (con aire) | y mín … máx | fotogramas sin dibujo | fotogramas | pies−dibujado fuera del bloque |
|---|---|---|---|---|---|---|---|
| 6a_pared_mas1_sin_salto | +0.000 | -0.111 | 0.000 - | 1.035 … 1.035 | 0 | 360 | fuera del bloque (sin escalera dibujada): máx +0.000, mín -0.111 |
| 6b_pared_mas1_con_salto | +0.000 | -0.379 | 0.134 t=4.77 (7,4) | 1.035 … 3.604 | 0 | 467 | fuera del bloque (sin escalera dibujada): máx +0.000, mín -0.379 |
| 6c_borde_mas1_este | +0.000 | -0.462 | 0.104 t=3.97 (9,4) | 1.035 … 2.070 | 0 | 467 | fuera del bloque (sin escalera dibujada): máx +0.000, mín -0.462 |
| 6d_borde_mas2_sur | +0.000 | -0.044 | 0.153 t=2.65 (12,4) | 1.035 … 3.105 | 0 | 381 | fuera del bloque (sin escalera dibujada): máx +0.000, mín -0.044 |
| 6e_esquina_mas1_diagonal | +0.005 | -0.045 | 0.104 t=4.80 (9,6) | 1.035 … 2.070 | 0 | 373 | fuera del bloque (sin escalera dibujada): máx +0.005, mín -0.045 |
| 6f_esquina_fuera_nivel0 | +0.000 | -1.022 | 0.000 - | 1.035 … 1.035 | 0 | 178 | fuera del bloque (sin escalera dibujada): máx +0.000, mín -1.022 |

Capturas de los peores momentos (juego = cámara del juego; perfil = cámara propia a 2,5 u de lado):
- metido en 6f_esquina_fuera_nivel0 (fotograma 105, valor 1.080): `alturas_metido_i105_juego.png`, `alturas_metido_i105_perfil.png`
- hundido en 6f_esquina_fuera_nivel0 (fotograma 58, valor 1.022): `alturas_hundido_i58_juego.png`, `alturas_hundido_i58_perfil.png`
- metido en 6a_pared_mas1_sin_salto (fotograma 124, valor 1.080): `alturas_metido_i124_juego.png`, `alturas_metido_i124_perfil.png`

- **6a_pared_mas1_sin_salto**: Andar al norte contra la pared del +1 sin saltar (de (7,7) hacia (7,2))
- **6b_pared_mas1_con_salto**: Andar al norte con salto: 0 → +1 → +2
- **6c_borde_mas1_este**: Del +1 al este por el borde: de (6,4) a (11,4) (cae 1)
- **6d_borde_mas2_sur**: Del +2 al sur a nivel 0: de (12,2) a (12,6) (cae 2)
- **6e_esquina_mas1_diagonal**: En el +1, en diagonal hacia la esquina redondeada (8,5) y fuera
- **6f_esquina_fuera_nivel0**: Por fuera en el nivel 0, a 0,3 u de la cara este y de la cara sur, rodeando la esquina (8,5)
