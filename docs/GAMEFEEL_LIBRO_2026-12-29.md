# Gamefeel del libro de hechizos (29/12/2026)

Pablo: «Quiero que mejores el gamefeel del libro de hechizos», con seis ideas. Están las seis, en el libro verde de la demo (`presentacion/ui/libro_rojo.gd`). Cada una tiene su interruptor; con todos apagados el libro es el del 28/12.

**Hecho en una sesión en la nube: se ha mirado en capturas, pero nadie lo ha oído ni lo ha jugado.** Los sonidos son los que más necesitan una pasada de Pablo.

## Las seis ideas

| Idea de Pablo | Qué hace ahora | Interruptor |
|---|---|---|
| 4 páginas cerca del final; escalar a 16 | La cuarta página llega en el Bosque del Guardabosques. El libro admite 16, en capítulos de 4. Ver [PAGINAS_LIBRO_ESCALADO_2026-12-29.md](PAGINAS_LIBRO_ESCALADO_2026-12-29.md) | `Niveles.HECHIZOS_RUTA`, `Grimorio.PAGES` |
| Trazos bonitos, mejor sensación al escribir | El trazo es tinta: se curva entre los puntos del ratón, engorda despacio y adelgaza deprisa, nace con una gota y acaba en punta, y recién puesto está más oscuro. Al aceptarse, lo dibujado vuela hasta su sitio y un aro «sella» la runa | `LibroRojo.TRAZO_BONITO`, `VUELO_AL_DESTINO`, `T_SELLADO` |
| Rasgueo de pluma al escribir | La pluma suena mientras se arrastra, con el volumen según la velocidad, y otra vez cuando la runa se escribe en su sitio | `LibroRojo.PLUMA_AL_DIBUJAR`, `SONIDO_ESCRIBIR` |
| Rellenar en orden sello → glifos | Tras el sello, el libro pasa solo al primer hueco, y después al siguiente. Ya no hay que pulsar huecos | `LibroRojo.RELLENO_INTELIGENTE` |
| Sonido sutil al borrar un glifo | Un raspador sobre pergamino, a −20 dB. El glifo se desvanece soltando motas de tinta | `Grimorio.SONIDO_QUITAR_GLIFO`, `LibroRojo.T_BORRADO` |
| Color del elemento en las runas elementales | Cada sello tiene su tinta: en el núcleo, en las notas, en el cuaderno, en la pestaña de su página y en lo que se dibuja en cuanto se reconoce | `LibroRojo.COLOR_ELEMENTO` |

## El relleno inteligente, en detalle

- **Al abrir el libro o pasar de página**, el destino es lo que le falta a la página: el núcleo si no hay sello; si lo hay, el primer hueco libre.
- **Tras escribir el sello**, el destino pasa al primer hueco libre. Antes se quedaba en el núcleo y el dibujo siguiente sustituía al sello.
- **Si se dibuja un glifo con el núcleo elegido**, cae en el primer hueco libre.
- **Si se dibuja un sello con un hueco elegido**, va al núcleo solo si el núcleo está vacío.
- **Tras borrar un glifo**, el destino es ese hueco.
- **Con todos los huecos escritos**, un glifo más se rechaza con «Página llena: borra un glifo (clic derecho) para poner otro».
- La cabecera de la página izquierda dice qué hacer: «Dibuja el sello», «Dibuja un glifo · hueco 2 de 6».

Una regla es conservadora a propósito: **desde un hueco no se sustituye un sello ya escrito**. Sellos y glifos comparten formas (fuego se dibuja igual que retorno; raido se parece a viento), y un glifo mal dibujado no debe cambiar el elemento. Para cambiar de sello se pulsa el núcleo. `LibroRojo.SELLO_SUSTITUYE_DESDE_HUECO = true` lo permite.

## Qué mirar

Capturas en `docs/capturas/libro_gamefeel_2026-12-29/` (1600 × 900, render por software):

- `zoom_antes_despues.png`: el mismo gesto a 3 aumentos, antes y después. En el «antes», el glifo sale gris porque el libro de antes lo rechazaba: tras el sello el destino seguía en el núcleo.
- `03_sello_dibujado_tinta_del_elemento.png`: el fuego recién dibujado, ya en su tinta, con el ✓ en las notas.
- `04_vuelo_al_nucleo.png`: lo dibujado cruzando hacia el núcleo.
- `10_sello_y_dos_glifos_sin_pulsar_huecos.png`: una página escrita sin pulsar ningún hueco; el destino ya está en el hueco 3.
- `11_glifo_borrandose.png`.
- `14_diez_paginas_capitulo_2_y_notas_de_sellos.png`: las seis tintas en las notas y la pestaña con capítulos.
- `17_hud_capitulo_2.png`: el HUD con 10 páginas.

Para repetirlas: `godot --fixed-fps 30 --path . --script res://herramientas/captura_libro_gamefeel.gd -- <carpeta>` (añadiendo `antes` salen con los interruptores apagados).

## Sonidos

| Clave de `Sfx.CATALOGO` | Qué es | De dónde sale |
|---|---|---|
| `pluma_bucle` (ya existía) | La pluma mientras se arrastra | Lo usaba solo el libro viejo; ahora también el verde |
| `pluma_escribe` (nueva) | La runa escribiéndose en su sitio, −17 dB | Los recortes de pluma de `conjuro_arcano`, sin archivos nuevos |
| `borrar` (nueva) | El raspador, −20 dB; al borrar lo dibujado, −25 dB | `audio/gen_sfx_borrar.py`: la grabación de la pluma, invertida y apagada |

Soltar un trazo ya no da el golpe de tiza (`LibroRojo.SONIDO_FIN_TRAZO = "trazo"` lo devuelve). El acierto (`sello_ok`) y el rechazo (`sello_no`) no cambian.

## Pruebas

- Nueva: `herramientas/prueba_libro_gamefeel.gd` (relleno, sonidos, tinta, color y páginas). 0 fallos.
- Actualizadas por el cambio de comportamiento: `prueba_libro_demo.gd` (tras el sello ya no se sigue en la hoja de Sellos), `prueba_grimorio.gd` (16 páginas de tope) y `prueba_input_map.gd` (acción `pagina_4`).
- Fallaban antes de esta tanda y siguen igual (comprobado contra el código anterior): `prueba_libro_rojo` (caso 5, combinar tierra), `prueba_input_map` (caso 13), `prueba_partida` (caso 3) y `prueba_pasar_pagina` (caso 4).

## Decisiones que tocan a Pablo

1. **Oír los tres sonidos** y decir volumen o cambio. Son los únicos cambios que no se han podido comprobar de ninguna forma.
2. **El vuelo de lo dibujado** (0,26 s): ¿ayuda a ver dónde cae o distrae?
3. **La regla conservadora** del sello dibujado en un hueco.
4. **Las tintas de rayo (ocre) y tierra (marrón)**: son las más cercanas a la tinta negra sobre el pergamino. `LibroRojo.LUMA_TINTA_ELEMENTO` (0,40) las aclara u oscurece todas a la vez.
5. Las del documento de páginas: cofre o nivel para la cuarta página, aviso al recibirla y alternativa para 16.
