# Revisión del nivel «agua jugable»: A (actual), B (referencia) y Echoes of Wisdom · 3/12/2026

Pablo: «revisa el nivel probar agua jugable, compáralo con lo tuyo y el Echoes y analiza qué podemos hacer para mejorar el agua».

Nivel: `escenas/PruebaAguaReferencia.tscn` (`tools/probar_agua_jugable.cmd`), de otra sesión de hoy; guía en [LAB_AGUA_REFERENCIA_2026-12-03.md](LAB_AGUA_REFERENCIA_2026-12-03.md). Dos piscinas: vadeo (0,20 u) y honda (0,80 u, con caja, tronco y piedra).
- **A** = el agua oficial (BaseElementos → AguaBase3D), con lo de hoy: destellos, cáusticas como luz, estela, olas sin mosaico.
- **B** = el acabado del laboratorio de referencia: dos mapas de micro-normales, brillo del sol físico (GGX) roto por esas normales, absorción por profundidad, espuma temporal.
- **Echoes**: [lago Hylia](https://cdn.wikimg.net/en/zeldawiki/images/8/80/EoW_Lake_Hylia.png) (Zelda Wiki). Ver también [COMPARATIVA_AGUA_INDUSTRIA_2026-12-03.md](COMPARATIVA_AGUA_INDUSTRIA_2026-12-03.md).

Fotos (mismas tomas para A y B, con las dos luces, 3 fotogramas, recortes ×2 de cada piscina y una vadeando): `C:\Users\pablo\Documents\magic-symbols\revision_agua_2026-12-03\ab_jugable\` — nombres `<luz>_<A|B>_<vista|vadeo|honda>_f<n>.png` y `<luz>_<A|B>_vadeando.png`. Herramienta: `herramientas/captura_agua_jugable_ab.gd`.

## 1. Lo que hay que saber antes de comparar: la luz

El nivel **gira el sol** a −55°/165° («luz de ensayo») para que su reflejo caiga dentro de la cámara. Con la **luz del bosque** (la del juego, el sol del lado de la cámara) el reflejo sale fuera de cuadro. B se diseñó con la luz de ensayo y A no.

| | Luz del juego (bosque) | Luz de ensayo |
|---|---|---|
| **A** | Turquesa saturado, cáusticas suaves, estrellas de destello. **Manchas blancas lechosas** grandes. | Igual, con más manchas blancas |
| **B** | **Apagada**: lecho oscuro con un velo gris azulado, sin ningún brillo | Centelleo de muchos puntitos blancos (lo que gustó) |

Las **manchas blancas de A** las he aislado una por una: no son cáusticas, ni espuma, ni estela, ni cortinas, ni el fondo. Son el **brillo especular del sol** del agua filtro (`filtro_espec` 0,55, exponente 60) sobre las olas grandes: un reflejo ancho y blando que el glow del nivel aún ensancha más. Ya estaba antes de hoy; no lo trae ningún cambio de hoy. Apagando `filtro_espec` desaparecen.

**Conclusión de la luz:** el centelleo de B depende de que el sol esté enfrente; en el juego no lo está, y B se queda sin lo que la hacía mejor. A tiene el problema contrario: su brillo es grande y difuso.

## 2. A, B y Echoes punto por punto

| Rasgo | Echoes | A (actual) | B (referencia) |
|---|---|---|---|
| **Brillo** | Decenas de chispas diminutas y nítidas, por toda la superficie, salga el sol de donde salga | Pocas estrellas grandes + manchas lechosas del especular | Muchos puntitos nítidos **solo con el sol enfrente**; con la luz del juego, nada |
| **Agua somera** (piscina de 0,2 u) | Lo más vistoso: turquesa claro y luminoso | **No se lee como agua**: cantos oscuros | **No se lee como agua**: cantos oscuros |
| **Agua honda** | Azul saturado, fondo visible | Turquesa saturado, fondo visible: lo más cercano a Echoes | Gris azulado apagado |
| **Lecho** | Cantos claros y ya azulados | Cantos oscuros gris-marrón (LechoRio3D) | Los mismos |
| **Orilla** | Contorno natural, línea fina clara | Paredes rectas del foso: franja oscura | Igual |
| **Rizado** | Rizado fino que hace temblar el fondo | Olas suaves grandes | Micro-normales: buen rizado fino |
| **Cáusticas** | No | Red suave visible en lo hondo | Muy suaves |
| **Vadeo** | — | Estela en V (a esta distancia de cámara apenas se ve en la piscina somera) | Espuma temporal en las pisadas |

Lo que ya es mejor en A: el color hondo, la simulación (llenado, corriente, hielo, estela), las cáusticas suaves. Lo que es mejor en B: el rizado fino y la idea de que el brillo salga de micro-normales.

## 3. Qué haría (de más a menos impacto)

1. **Brillo estilizado que no dependa del sol** (lo más importante). Usar las micro-normales de B, pero con un **sol virtual** solo para el brillo, colocado siempre de forma que su reflejo caiga en cámara, y un exponente muy alto: salen chispas diminutas y densas como en Echoes **con la luz del juego**. A la vez, **quitar el especular ancho** de A (`filtro_espec` → casi 0), que es el que hace las manchas lechosas. Nuestras estrellas de destello pueden quedarse pocas y más pequeñas, o integrarse en esto. Coste medio.
2. **Que el agua somera se vea**. Entre 0,02 y ~0,4 u, aclarar y teñir de turquesa claro lo que se ve (dispersión somera) y un **filo claro** en la orilla, en vez de dejar el lecho oscuro casi sin tocar. Es la diferencia más grande con Echoes en charcos, vados y piscinas para vadear. Coste bajo.
3. **Lecho más claro y azulado bajo el agua**. Los cantos gris-marrón oscurecen todo el agua; en Echoes el lecho ya es azul claro. Teñir lo visto con una rampa por profundidad (claro y turquesa en lo somero, azul en lo hondo), o una paleta de lecho más clara. Coste bajo.
4. **Mantener el color hondo de A**, no el de B. B en lo hondo es gris; A es turquesa saturado y está más cerca.
5. **Orillas**: línea fina clara y anillo de suelo mojado (como Ocarina). Y en los mapas, pozas con contorno natural en vez de cajas cuadradas: las paredes rectas del foso se leen como piscina municipal. Coste bajo (shader) + diseño de niveles.
6. **Escala en pantalla**. La cámara del juego está más lejos que la de Echoes: chispas, estela y rizado se quedan en uno o dos píxeles. Medir sus tamaños en píxeles de pantalla y no solo en unidades del mundo (estela más ancha, chispas de 2-3 px).
7. **Conservar de B**: micro-normales (con la refracción limitada a las olas grandes, como hace B) y la espuma temporal de las pisadas, que ayuda a ver el vadeo.

**Propuesta concreta:** un modo **C** en este mismo nivel = A (color, simulación, cáusticas, estela) + micro-normales de B + brillo con sol virtual + agua somera visible + lecho teñido. Así se compara A/B/C con la luz del juego, sin girar el sol.

## 4. Límites

- Comparación con capturas fijas; Echoes visto solo en una captura de la wiki (otra escala de cámara).
- No he medido rendimiento. No he tocado el nivel ni el código de la otra sesión: solo una herramienta de captura nueva.
- Las manchas blancas se han aislado en la piscina honda de este nivel; no he revisado ríos con corriente.

## 5. Resultado del modo C (montado el 3/12 tras «Sí, monta el C»)

- Código: presentacion/elementos/agua_acabado_c.gdshaderinc (uniformes c_*, apagado por defecto: A no cambia), enganchado en los tres fragmentos del agua oficial. En el nivel: Alt+V / «Comparar A/B/C» pasa por A → B → C (laboratorios/agua_efecto_referencia/agua_jugable.gd, poner_modo).
- C = agua oficial + chispas con sol virtual (micro-normales de B) + especular ancho casi a 0 (filtro_espec 0,06; quita las manchas lechosas) + destellos de estrella al 35 % + lecho teñido + agua somera aclarada.
- **Piscina honda, luz del juego:** azul saturado, fondo visible y chispas finas repartidas: la lectura de Echoes, sin girar el sol. Fotos bc_jugable/bosque_C_*.
- **Agua somera:** en PruebaPiscina (0,2 u) pasa de cantos grises casi sin agua a turquesa claro con chispas y los cantos visibles. Fotos bc_jugable/somera_A_f* y somera_C_f* (herramientas/captura_piscina_c.gd).
- **Fallo encontrado (no es de C):** en PruebaAguaReferencia la superficie de la piscina de 0,20 u **no se dibuja** con ningún modo (A, B ni C; tampoco en las capturas originales). Con el agua oculta la imagen es idéntica, y quitando las piezas del foso se ve el cielo. A partir de ~0,6 u sí se dibuja. Probado y descartado: quitar bordes/estable y llenarla con un manantial. En PruebaPiscina la misma lámina sí se dibuja. Por eso «el agua somera no se ve» de la sección 2 era en parte este fallo. Queda como tarjeta.
- Ajustes: c_chispa_nitidez (900; más = menos y más pequeñas), c_chispa_fuerza (2,2), c_chispa_dir (dirección del reflejo virtual), c_somero_* y c_lecho_*.
- Sin medir: rendimiento (el contador bajó de 56 a 35-41 fps en la captura con C, pero coincide con generar los mapas de normales en ese momento; no es una medida). Sin probar en ríos con corriente ni en la cueva (c_hay_sol = 0 para quitar las chispas sin sol).
