# Gamefeel del libro de hechizos (29/12/2026)

Pablo: «Quiero que mejores el gamefeel del libro de hechizos», con seis ideas. Están las seis en el libro verde (`presentacion/ui/libro_rojo.gd` y sus capas).

**Se hizo en la nube (commit `0c3053887`) y se trasladó el 31/12 al código en capas. Mirado en capturas; sin oír y sin jugar.** El libro de esta rama ya tenía desde el 21/12 su tinta, el vuelo de la letra de la jugadora, el destello al llegar y la pluma que suena al dibujar (`TintaViva`). Eso se conserva, y las segundas versiones que traía el commit no han entrado.

## Las seis ideas

| Idea de Pablo | Qué hace ahora | Interruptor |
|---|---|---|
| 4 páginas cerca del final; escalar a 16 | La cuarta página llega en Monte Sumicio. El libro admite 16, en capítulos de 4. Ver [PAGINAS_LIBRO_ESCALADO_2026-12-29.md](PAGINAS_LIBRO_ESCALADO_2026-12-29.md) | `Niveles.HECHIZOS_RUTA`, `Grimorio.PAGES` |
| Trazos bonitos, mejor sensación al escribir | El trazo se curva entre los puntos del ratón, nace con una gota y acaba en punta. Lo demás (grosor por velocidad, secado, vuelo, destello) es lo del 21/12 | `TintaViva.TRAZO_BONITO` |
| Rasgueo de pluma al escribir | Mientras se dibuja, la pluma del 21/12. Al escribirse la runa en su sitio, otro rasgueo en lugar de la tiza | `LibroRojo.SONIDO_ESCRIBIR` |
| Rellenar en orden sello → glifos | Tras el sello, el libro pasa solo al primer hueco, y después al siguiente. Un glifo dibujado con el núcleo elegido va a su hueco | `LibroRojo.RELLENO_INTELIGENTE` |
| Sonido sutil al borrar un glifo | Un raspador sobre pergamino, a −20 dB. El glifo se desvanece soltando motas de tinta | `Grimorio.SONIDO_QUITAR_GLIFO`, `LibroRojo.T_BORRADO` |
| Color del elemento en las runas elementales | Cada sello tiene su tinta: en el núcleo, en las notas, en el cuaderno, en la pestaña de su página y en lo que se dibuja en cuanto se reconoce. Los glifos siguen en negro | `LibroRojo.COLOR_ELEMENTO`, paleta `COLOR_SELLO` |

## El relleno inteligente, en detalle

- **Al abrir el libro o pasar de página**, el destino es lo que le falta a la página: el núcleo si no hay sello; si lo hay, el primer hueco libre.
- **Tras escribir el sello**, el destino pasa al primer hueco libre (ya era así desde el 21/12, `SALTO_A_GLIFOS`).
- **Si se dibuja un glifo con el núcleo elegido**, cae en el primer hueco libre. Si la página aún no tiene sello, el libro vuelve a pedirlo. Una raya en diagonal no se desvía: es un sello mal hecho.
- **Si se dibuja un sello con un hueco elegido**, va al núcleo solo si el núcleo está vacío.
- **Tras borrar un glifo**, el destino es ese hueco.
- **Con todos los huecos escritos**, un glifo más se rechaza con «Página llena: borra un glifo (clic derecho) para poner otro».
- La cabecera de la página izquierda dice qué hacer: «Dibuja el sello», «Dibuja un glifo · hueco 2 de 6».

Una regla es conservadora a propósito: **desde un hueco no se sustituye un sello ya escrito**. Sellos y glifos comparten formas (fuego se dibuja igual que retorno; raido se parece a viento), y un glifo mal dibujado no debe cambiar el elemento. Para cambiar de sello se pulsa el núcleo. `LibroRojo.SELLO_SUSTITUYE_DESDE_HUECO = true` lo permite, salvo con el agua: su trazo también se lee como la flecha, y en un hueco manda el glifo.

## Qué mirar

Capturas en `docs/capturas/libro_gamefeel_2026-12-29/` (1600 × 900, del juego en esta rama; la carpeta no va en git, solo está en el portátil):

- `03_sello_dibujado_tinta_del_elemento.png`: el fuego recién dibujado, ya en su tinta, con el ✓ en las notas.
- `10_sello_y_dos_glifos_sin_pulsar_huecos.png`: una página escrita sin pulsar ningún hueco; el destino ya está en el hueco 3.
- `14_diez_paginas_capitulo_2_y_notas_de_sellos.png`: las seis tintas en las notas y la pestaña con capítulos.
- `17_hud_capitulo_2.png`: el HUD con 10 páginas.

Las veinte se repiten con `powershell -File tools\gd_claude.ps1 -Ventana -Extra "<carpeta>" captura_libro_gamefeel` (con `antes` detrás de la carpeta salen con los interruptores apagados).

## Sonidos

| Clave de `Sfx.CATALOGO` | Qué es | De dónde sale |
|---|---|---|
| `pluma_bucle` (ya existía) | La pluma mientras se arrastra | Sin cambios: la del 21/12 |
| `pluma_escribe` (nueva) | La runa escribiéndose en su sitio, −17 dB | Los recortes de pluma de `conjuro_arcano`, sin archivos nuevos |
| `borrar` (nueva) | El raspador, −20 dB; al borrar lo dibujado, −25 dB | `audio/gen_sfx_borrar.py`: la grabación de la pluma, invertida y apagada |

Soltar un trazo ya no da el golpe de tiza (`LibroRojo.SONIDO_FIN_TRAZO = "trazo"` lo devuelve). El acierto (`sello_ok`) y el rechazo (`sello_no`) no cambian.

## Pruebas

- Nueva: `herramientas/prueba_libro_gamefeel.gd` (relleno, borrado, sonidos, tinta, color y páginas), adaptada a esta rama. 0 fallos.
- Actualizadas: `prueba_grimorio.gd` (16 páginas de tope), `prueba_input_map.gd` (acción `pagina_4`) y `prueba_atril.gd`.

## Decisiones que tocan a Pablo

1. **Oír los dos sonidos nuevos** (escribir la runa y borrar) y decir volumen o cambio. Son los únicos cambios que no se han podido comprobar de ninguna forma.
2. **La regla conservadora** del sello dibujado en un hueco.
3. **Las tintas de rayo (ocre) y tierra (marrón)**: son las más cercanas a la tinta negra sobre el pergamino. Se cambian en `COLOR_SELLO`.
4. Las del documento de páginas: cofre o nivel para la cuarta página, aviso al recibirla y alternativa para 16.
