# Estilo «pintado»: cómo acercar el juego a la lámina del molino (17/12/2026)

Petición de Pablo (chat, 17/12/2026): «revisa cómo podríamos tener un estilo artístico más próximo a esta imagen (algo tipo pintado)». La referencia es una lámina de un molino de agua en el bosque, con luz de tarde.

Comparo con la captura del bosque piloto con Capacidades3D (`docs/capturas/lamina_capacidades/cap_bosque_piloto/con_capacidades.png`).
Maqueta: `Documents\magic-symbols\revision_estilo_pintado_2026-12-17\maqueta_bosque_antes_despues.jpg`.

## 1. Qué hace que la lámina parezca pintada

Por orden de peso:

1. **Valor y temperatura.** Las sombras son profundas y frías (verde azulado, casi azul de noche). Las luces son cálidas y saturadas (naranja y ocre, no amarillo limón). Hay pocos tonos medios grises.
2. **Formas por masas.** Copas, helechos y musgo son manchas grandes con el borde hecho de pinceladas. No hay contorno negro: los bordes los marcan el cambio de color y una luz cálida que recorta los perfiles.
3. **Material contado con dos o tres manchas.** Las piedras tienen una cara de luz, una de sombra, musgo encima y lunares de liquen claros. La madera, vetas verdes y musgo en los cantos. No hay detalle fino de textura.
4. **Luz moteada.** Las manchas de sol caen sobre el camino y el agua, y el contraluz rodea las hojas.
5. **Encuadre.** Primeros planos oscuros (helechos, rama) cierran los bordes y llevan la vista al centro iluminado.
6. **Agua oscura con reflejos cálidos y espuma blanca**, no turquesa.

## 2. Qué tenemos hoy (bosque con Capacidades3D)

- **Valor plano y lechoso.** Un velo claro aclara todo y las sombras son grises verdosas. Es la diferencia más grande.
- **Las copas son bolas** de hoja pequeña (ya sabemos que Pablo prefiere las de hoja grande, ver «Árboles de hoja grande»).
- El suelo es una mezcla suave de manchas, sin pincelada. Las piedras del borde son lisas, sin musgo ni liquen.
- El agua es turquesa de piscina (la aprobada; ver la pregunta 3).
- No hay primer plano que enmarque.

## 3. Qué da solo un filtro de pantalla (la maqueta)

La maqueta aplica a la captura un filtro Kuwahara (convierte zonas en manchas planas), una gradación de sombra fría y luz cálida, y un ruido de trazo.

- **Lo bueno:** la gradación ya acerca mucho la temperatura de la lámina, y el suelo gana aspecto de óleo.
- **Lo malo:** el filtro fuerte emborrona a la jugadora y las hierbas, deja «cuadraditos» y no inventa lo que no está (musgo, liquen, masas de hoja). Además se va demasiado al amarillo, que a Pablo no le gusta.

**Conclusión:** el aspecto pintado se consigue sobre todo en los materiales, la luz y las formas. El filtro de pantalla es el último 10 %, suave y sin tocar a la jugadora.

## 4. Propuesta por fases (de más efecto por coste a menos)

Todo va en `LAB_BOSQUE_VISUAL.cmd`, con un botón por capa para comparar. No se crea un lab nuevo. Pasa a los niveles igual que el acabado V10, solo en el estilo bosque.

| Fase | Qué | Dónde | Coste |
|---|---|---|---|
| **P1** | **Carta de color «pintado».** Una LUT nueva: sombra fría azul verdosa, luz naranja-ocre, curva en S y fuera el velo lechoso. Sombras tintadas en frío desde el ambiente y la luz V8. | pieza LUT de `Capacidades3D`, `acabado_bosque/luz.gd` | ½–1 día |
| **P2** | **Sombreado en bandas suaves.** Una rampa de 3 tonos (luz / medio / sombra) con borde blando y un contraluz cálido en el perfil, añadidos al parche de shader de Ocluso3D (el mismo enganche de `estilo_comun_3d.gd`, sin sustituir materiales: se conservan quemado, viento y transparencia). | `presentacion/estilo_comun_3d.gd` | 1–2 días |
| **P3** | **Musgo arriba y liquen.** Máscara por normal del mundo: musgo en las caras que miran arriba de piedra y madera, y lunares claros de liquen en triplanar. Es lo que más «lámina» da a las piedras y al granito. | el mismo parche | 1 día |
| **P4** | **Copas a pinceladas.** Los árboles de hoja grande, con tarjetas de hoja en forma de pincelada y las normales apuntando hacia fuera del centro de la copa. Así la copa se ilumina como una sola masa y el borde queda roto. | `arboles_lugar`, shader de follaje | 2–3 días |
| **P5** | **Suelo con trazo.** Una textura de pinceladas que modula el valor del suelo (no el color), siguiendo caminos y bordes. | shader de suelo del acabado V10 | 1 día |
| **P6** | **Luz moteada y encuadre.** Una «galleta» de luz (textura de copas proyectada en el sol) para las manchas de sol. Helechos o ramas oscuras en primer plano, fijos a la cámara en los bordes de la pantalla (la cámara es fija, así que es barato). | `luz.gd`, `diorama.gd` | 1–2 días |
| **P7** | **Filtro final suave.** Kuwahara anisótropo de radio pequeño, más fuerte con la distancia; no actúa sobre la jugadora, los enemigos, los hechizos ni la interfaz (máscara por capa). | nuevo pase de pantalla, como `tilt_shift_3d.gd` | 1–2 días + medir GPU |

P1 a P3 dan, según la maqueta, la mayor parte del cambio. P4 es el salto de forma más visible. P7 es opcional.

**Riesgos:**
- **Legibilidad de los puzles.** El suelo y sus estados (mojado, quemado, helado) tienen que seguir leyéndose. El trazo del suelo solo modula el valor, y P7 no toca esas zonas.
- **Coste de GPU.** P7 y la galleta se miden con `medir_acabado_bosque.cmd`, usando la mediana.
- **Cueva y ruinas** necesitan su propia carta en P1 (las de hoy son del bosque).

## 5. Preguntas para Pablo

1. ¿Empiezo por P1–P3 en el lab del bosque, con un botón para comparar con lo actual?
2. ¿El filtro de pantalla (P7) entra o lo dejamos para el final?
3. El agua de la lámina es oscura con reflejos cálidos, y la del juego es la aprobada (turquesa). ¿Se queda como está o la gradación P1 también puede oscurecerla?
