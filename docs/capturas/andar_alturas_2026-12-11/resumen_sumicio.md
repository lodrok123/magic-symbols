## Escena: sumicio

> **HISTÓRICO (27/12/2026).** Documento de su fecha: describe el proyecto como era entonces y puede contradecir lo de hoy. Lo que vale está en `docs/DECISIONES_VIGENTES.md` y en el código. Se conserva porque queda algo suyo sin cerrar o sin recoger en otro sitio.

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
