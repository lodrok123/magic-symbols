# Texturas del curso en los VFX: dónde mejoran (10/12/2026)

Fotos de cerca de las 45 candidatas del lab (Ctrl+T), en dos momentos separados 0,5 s. Hojas: `hoja_<fila>.png`; números: `medidas.json`.
Se rehace con `herramientas/captura_revision_texturas_curso.gd -- <carpeta> todas` y `herramientas/analisis_texturas_curso.py`.
Criterio: guía de VFX (blando, fuego rojo y naranja con amarillo < 20 %, nunca una esfera perfecta, pensado para cámara alta) y tu gusto en fuego.

## Orden: de más mejora a menos

| # | Fila | Recomendación | Por qué |
|---|---|---|---|
| 1 | Fuego · lenguas | **3 turbulence_3** o **10 turbulence_13** | Lenguas desgarradas y curvadas (3) o finas y rotas en la punta (10): es el «ruido en las puntas» que pedías. Amarillo 12 % y 8 %, rojo 20 % y 17 %. |
| 2 | Agua · cáusticas | **3 t_voronoinoise002** | Manchas de luz más grandes y blandas, con más contraste (20 frente a 19): se leen mejor desde la cámara alta. Las de detalle fino (vein, swirl_9) doblan el detalle y desde arriba serán grano. |
| 3 | Fuego · ruido de la bola | **9 t_gradientnoise002** | Conserva lenguas y borde roto, amarillo 6 %, rojo 17 %. Ojo: casi todas las candidatas hacen la bola 1,5–5 veces más grande, porque la textura es más clara. |
| 4 | Tierra · marca | **Ninguna tal cual** | Todas son grietas en un cuadrado entero y se ve el borde. La actual es radial y se funde (2 % en esquinas). Mejora real: marca propia hecha con las grietas CC0 (cracks_4 o cracks_1) y un fundido redondo. |
| 5 | Agua · flujo | **Quedarse con la actual** | No hay diferencia medible: contraste 18,6–19,6 en las diez. |

## Descartes claros
- Fuego, ruido: 4 t_voronoinoise001, 5 perlin_2 y 10 cracks_10 pasan del 20 % de amarillo y lo hinchan (cracks_10 rompe la bola en rayos).
- Fuego, lenguas: 2 turbulence_11, 5 turbulence_6, 6 streak_1 y 7 streak_5 hacen bandas horizontales (el fuego deja de subir), y dos pasan del 20 % de amarillo. 4 vfx_pattern_0000 la deja redonda: va contra «nunca una esfera perfecta».
- Agua, cáusticas: 6 voronoi_3 y 9 manifold_1 apagan los reflejos (contraste 12–13).

## Avisos
- La bola de fuego se dio por cerrada en la ronda 8: cambiarle texturas es reabrirla.
- Estas fotos son de cerca. Desde la cámara del juego el detalle fino se pierde, y eso favorece las texturas de formas grandes.
- Licencia: turbulence, perlin y cracks son CC0 (Screaming Brain). t_gradientnoise y t_voronoinoise vienen del curso: placeholder hasta saber sus condiciones, o hacer una propia parecida.
