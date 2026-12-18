# Revisión de Monte Sumicio · 11/12/2026

Hecha sobre la rama `claude/monte-sumicio-editable` (HEAD `673aaf2db`), sin cambiar nada del juego. Fuentes: el código del nivel (`escenas/monte_sumicio_*.gd`, `nucleo/encargo_marimanta.gd`), `docs/PLAN_MONTE_SUMICIO.md`, el tablero, las cinco pruebas del nivel y fotos nuevas con la cámara del juego en `docs/capturas/revision_sumicio_2026-12-11/` (se rehacen con `herramientas/captura_recorrido_sumicio.gd`, que necesita ventana).

## Lo que funciona (comprobado hoy)

- `prueba_gremio_sumicio`, `prueba_torre_plantas` y `prueba_encargo_marimanta`: 0 fallos.
- Guardia, cancela, escolta, audiencia, cofre del uniforme y encargo: bien en la prueba del recorrido (pasos 0 a 6).
- Con la E de verdad junto al helecho, se anota en el herbario. La meta del mapa se puede alcanzar: recorriendo las 425 casillas pisables de Bosque 02 se llega al 71 %.
- Los textos ya van en la caja de pergamino y la Torre ya tiene sus cinco plantas con escalera.

## A. Fallos y cabos sueltos de código (arreglos pequeños)

**Arreglados el 11/12 (A1 a A6)**, con las pruebas del nivel en 0 fallos. Fotos de la comprobación: `10_despacho_audiencia_continuar.png` y `11_despacho_encargo_continuar.png`. Siguen abiertos A7 y A8.

| # | Qué pasa | Dónde |
|---|---|---|
| A1 | **La prueba de regresión del plan está desfasada: 6 fallos.** La prueba recorre 3 casillas por fotograma, pero el nivel solo cartografía cada 0,1 s, así que se salta casillas y se queda en el 51 %. Arrastra después los fallos del helecho, del nido y de la vuelta. No es un fallo del juego: hoy no avisa de nada. | `herramientas/prueba_recorrido_sumicio.gd:183` |
| A2 | **El objetivo desaparece dentro de la Torre.** En las plantas 1 a 4 el texto del objetivo se cambia por el nombre de la planta. Justo en el despacho se pierden «Entrega el grimorio a Marimanta» y «Recoge el uniforme del cofre». | `escenas/monte_sumicio_visita.gd:185-187` |
| A3 | **Oro de prueba en la partida real.** La admisión da 15 de oro «para esta escena aislada», pero es la escena del juego. | `monte_sumicio_visita.gd:643-644` |
| A4 | **La cámara gira con Z/C en Sumicio.** Contradice la cámara fija decidida el 4/11. | `escenas/PruebaMonteSumicio.tscn` (`camara_gira = true`) |
| A5 | ~~La narración inicial no se va~~: **error de esta revisión**, se esconde sola a los 12 s (`dura_s`); las fotos se hicieron en pocos segundos. Lo que sí faltaba: el encargo y la entrega, que tienen varias frases, no enseñaban «[E] continuar»; la audiencia sí. | `monte_sumicio_visita.gd:653, 661` |
| A6 | **Un árbol de seis no choca con su tronco.** | `prueba_colisiones_sumicio`, punto 1.3 |
| A7 | **La segunda visita es igual que la primera.** La fase `REGRESO` no cambia nada respecto a `LIBRE`. Los tres vecinos y el caco dicen siempre la misma frase. | `monte_sumicio_visita.gd:164, 321` |
| A8 | **Documentación desfasada.** El plan y la tarjeta MS-66 dicen que la Torre solo tiene la planta baja, pero ya tiene cinco (commits `b0863081e` y `aef7c7578`). | `docs/PLAN_MONTE_SUMICIO.md`, MS-66 |

## B. Lo que se ve (fotos de hoy con la cámara del juego)

1. **La subida no cuenta la llegada.** Es una franja ancha de tierra y césped (fotos 01 a 03). No tiene el paso de helechos y musgo a roca, y la Torre no asoma por encima de la empalizada, aunque el plan pide las dos cosas. Nada anuncia el pueblo hasta que se ve la cancela.
2. **La plaza es un mar de tierra cuarteada vacía** (foto 05). Falta un punto focal (hórreo, cruceiro, fuente o lavadero) y el suelo se lee seco, no de monte gallego húmedo.
3. **El color está fuera de la dirección actual.** La hierba es verde lima muy saturado y la paja, amarillo limón. Es lo que corrige el aspecto de los pilotos V7 y V8. La tarjeta «Estilo común en el juego» ya avisa de que Sumicio no lo tiene.
4. **Las pallozas son idénticas.** Desde fuera, la tienda y el gremio no se distinguen de las casas: no hay cartel, puesto ni gorros verdes (foto 08_casa_3). El atrezo del pack SH (cajas rosadas, cuencos claros) está colocado en espejo a los dos lados de la puerta, se ve artificial y no casa con lo castreño.
5. **El pueblo está vacío.** Fuera solo están el guardia, el caco y un caminante. Las rutinas de PNJ del plan (rateros, cacos de verde, druidas de rojo) todavía no existen.
6. **Detrás de la Torre hay un rincón muerto**, donde la jugadora solo se ve como silueta (foto 07). Se puede cerrar o darle uso (un huerto o el acceso a la cueva del Biosbardo).
7. **El rótulo «Guardia» es enorme** y tapa la cancela (foto 04).
8. **En el despacho se ven dos rótulos encimados** en la pared del fondo («Planta 4 · despacho de Marimanta» y otro detrás). Cuando el diálogo ocupa tres líneas, tapa la pista de la derecha («[E] Hablar con Marimanta»; foto 11).

## C. Diseño del encargo (misión principal 01, la que da el sello de agua)

- **El helecho y el nido están a 4 o 5 casillas de la llegada** (24,3): se anotan sin explorar. Se podrían repartir por el bosque y señalarlos con la flecha del borde, que ya existe.
- **El 60 % del mapa pide recorrer casi todo el bosque.** El máximo alcanzable es el 71 %, así que hay que pisar más o menos el 85 % de lo pisable. Es pesado para unas misiones que, según el playtest del 14/11, deben ser suaves. Lo anoto como pregunta en el tablero.

## Orden recomendado

1. ~~Arreglos A1 a A6~~: hechos el 11/12.
2. **Decidir la meta del encargo** y mover el helecho y el nido (C).
3. **Pase de arte del pueblo** (B1 a B4): aspecto del piloto, subida con transición y la Torre a la vista, un punto focal en la plaza y una identidad para la tienda y el gremio. Conviene esperar a lo que decidas en «Bosque del juego: ¿llevo el aspecto del piloto V7 a un nivel?».
4. **Vida** (A7, B5): frases que cambien tras el encargo y dos o tres PNJ con rutina.
