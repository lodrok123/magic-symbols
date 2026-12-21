# Qué sistemas piden más pulido (21/12/2026)

Análisis de Claude, pedido por Pablo en el chat del 21/12: «analiza los sistemas del proyecto, dime los que requieren más pulido para preparar un plan de acción de mejoras».

**Cómo se relaciona con lo que ya hay.** `docs/PULIDO_2026-12-20.html` es la lista corta de la demo (15 puntos, los 4 urgentes ya hechos el 21/12). Este documento mira **sistema por sistema**: qué parte del juego está madura, cuál está a medias y en qué orden conviene pulirlas. No sustituye esa lista: la ordena por debajo. Cada punto cita las tarjetas del tablero que ya existen; no crea trabajo duplicado.

**Fuentes.** Código de `E:\magic-symbols` (líneas por carpeta, archivos más grandes, qué archivos se han tocado más desde el 14/12), la batería de pruebas del 12/12 (563 pruebas, 122 en rojo), el tablero (212 en «Por hacer», 87 en «Para probar», 36 en «Para revisar»), `DECISIONES_VIGENTES.md`, `RUTA_DEMO.md`, las métricas de tu partida del 17/12 en el Bosque 01 y el playtest de Sumicio del 14/11.

**Lo que no he comprobado.** No he lanzado pruebas ni jugado hoy. La batería es de hace 9 días y desde entonces han cambiado las reglas del haz, la flecha y el muro: algunas rojas estarán arregladas y habrá rojas nuevas.

---

## En una frase

El juego tiene mucho construido y casi todo funciona por separado, pero **el corazón (hechizos + combate) cambió de reglas esta semana y no se ha vuelto a asentar**, y **la herramienta que fabrica los niveles es la parte más frágil del proyecto**. Lo visual va por delante de lo jugable: hay más pilotos de arte que niveles oficiales.

---

## Mapa de sistemas

Nota de 1 (crudo) a 5 (pulido). «Pide pulido» mezcla lo que le falta con lo que pesa en la demo.

| Sistema | Tamaño del código | Pruebas en rojo (12/12) | Nota | Pide pulido | Por qué |
|---|---|---|---|---|---|
| **Hechizos y libro** (dibujo, glifos, lanzar) | `magia/` 15 k líneas + `nucleo/` 15 k; `lanzador_3d.gd` 4,7 k, `hechizo_vivo.gd` 4,1 k | 20 de 82 | 3 | **Muy alto** | Es la mecánica que define el juego y sus reglas cambiaron del 17 al 20/12 |
| **Combate y enemigos** | `enemigos/` 26 k; `combate_3d.gd` 5,8 k (el archivo más tocado) | 11 de 53 | 2,5 | **Muy alto** | «Demasiado fácil, todo con fuego y flecha» sigue igual, y ahora la ruta es solo fuego |
| **Generador de mapas y montaje de niveles** | `herramientas/` 273 k (47 % de todo); `prueba_test2.gd` 9,4 k | 29 de 66 | 2 | **Muy alto** | La parte más rota y la que más deuda arrastra; de ella salen todos los niveles |
| **Ruta de la demo** (enlace de niveles, progresión) | `nucleo/niveles.gd` y salidas | — | 2,5 | **Alto** | 6 de 9 tramos; 2 bosques provisionales; nunca jugada entera; sin build |
| **Primeros minutos e interfaz** | `presentacion/ui/` (libro 2,9 k, menú 2,4 k) | pocas | 2,5 | **Alto** | No hay tutorial; menús partidos esperando tu veredicto |
| **Audio** | `nucleo/sfx*.gd`, `presentacion/sonido_*` | 5 de 29 | 2 | **Alto** | Sin música de exploración; la mayoría de los sonidos elegidos el 6/12 sin enganchar |
| **Rendimiento** | — | — | 3 | Medio | Tirones la primera vez que pasa algo; el punto 1 ya está hecho |
| **Puzles y mecanismos** | `escenas/puzle.gd` 6 k, `objetos/` 38 k | 9 de 36 | 3,5 | Medio | Mucha variedad y laboratorio que funciona; falla la lectura («¿qué tengo que hacer?») |
| **Colisiones** | — | dentro de niveles | 3 | Medio | Bien en lo nuevo; Monte Sumicio sigue con 2.655 casillas sin forma |
| **Gamefeel** (control, respuesta) | `presentacion/sensacion_3d.gd` | — | 3 | Medio | Tanda 1 hecha; tandas 2 y 3 sin empezar |
| **Agua** | `mundo/agua_sim_3d.gd` 2,1 k + render 2,4 k | 5 de 39 | 4 | Bajo hoy | Madura; no entra en la ruta hasta Gondemunde |
| **Arte de entorno** | `presentacion/` 103 k | 6 de 34 | 3,5 | Bajo hoy | Muy trabajado en pilotos; falta llevarlo a los niveles, no inventar más |
| **Animación y personajes** | `jugador/` 18,5 k | pocas | 3,5 | Bajo hoy | Kimodo y Mixamo dan el material; quedan flecos |

---

## Los seis que más pulido piden

### 1. Hechizos y libro — el corazón, recién removido

**Qué pasa.**
- Del 17 al 20/12 cambiaron haz (4 fijo), flecha (4, tope 8), rebote, buscar y muro. El código va detrás: `prueba_reglas_glifos` da 15 fallos y el muro con flecha sin ᛃ aún se para en el primer enemigo.
- 20 de las 82 pruebas de hechizos estaban en rojo ya el 12/12 (golden, barrido, capacidad del libro, glifos dibujables…).
- **Reconocer el dibujo**: el ojo de la ᚱ se lee en 27 de 54 trazos, y nunca has grabado muestras de los glifos (MS-55, MS-429). Dibujar bien y que el libro no lo entienda es el peor fallo posible en este juego.
- En tu partida del 17/12 lanzaste 21 hechizos: 13 haces, 7 muros y 1 rebote. Todo fuego. El repertorio existe, pero el juego todavía no pide variarlo.
- Cada lanzamiento deja un tirón de 25-50 ms.

**Por qué es lo primero.** Todo lo demás (puzles, combate, niveles) se diseña sobre estas reglas. Pulir combate o puzles antes de asentarlas es trabajo que se repite.

**Qué haría.** Congelar las reglas del 20/12, poner en verde las pruebas de hechizos con esas reglas, ajustar el reconocedor con tus muestras y quitar el tirón por hechizo (punto 2 de la propuesta de rendimiento: reutilizar los nodos).
**Tarjetas:** «prueba_reglas_glifos: 15 fallos», «Muro con flecha sin ᛃ», «Pulso (ᚱ raido): el ojo de la R se lee mal», «Pruebas de hechizos que fallan desde antes», «Tirones que quedan al lanzar», MS-55.

### 2. Combate y enemigos — fácil y de una sola respuesta

**Qué pasa.**
- El playtest del 14/11 dijo «demasiado fácil». Sigue abierto y ahora hay más riesgo: hasta el Canouro solo hay fuego.
- Los guerreros tardan unos 8 s en golpear estando a tu lado (MS-475). El golpe F no tiene uso. El gólem no tiene combate. La guardia llega tarde (cabaña).
- `combate_3d.gd` hace de todo para todos los enemigos (5.848 líneas) y es el archivo más tocado de la semana: cada arreglo es caro y rompe cosas (11 pruebas en rojo, varias de ritmo y presión de goblins).
- El Xigantón da tirones al lanzar y cuando ataca.

**Qué haría.** Primero lo barato y medible: ritmo de ataque real y que el enemigo castigue quedarse quieta. Después, que cada tipo de enemigo pida un glifo (el jabalí se para con muro, el arquero a cubierto con rebote, el limo con haz). Eso convierte el repertorio en necesario sin añadir enemigos.
**Tarjetas:** MS-475, MS-53, MS-54, «Golpe F: buscarle un papel», MS-513, «Combate del Xigantón: tirones», MS-487.

### 3. Generador de mapas y montaje de niveles — lo más frágil

**Qué pasa.**
- 29 de las 66 pruebas de niveles en rojo; la regresión del generador tiene 352 fallos de catálogo; 19 mapas ya no salen igual.
- El vestido de la cueva se rebaraja entero con cualquier retoque (MS-439), y una pieza movida a mano no siempre sobrevive (MS-301). Por eso varios niveles están «horneados, no regenerar»: el generador ya no es fiable para retocar.
- `prueba_test2.gd` (9.426 líneas) monta todos los niveles y es una sola pieza. Un nivel de la ruta (`cueva_terra_fina.gd`) hereda de un laboratorio (`piloto_cueva_v5.gd`), y `escenas/` tira de 12 archivos de `laboratorios/` y `herramientas/`. Si se toca un lab, se puede romper la ruta sin darse cuenta.
- Pruebas que se cuelgan: `prueba_proto_bosques` (más de 25 min), `prueba_colisiones_mapa` en la cabaña.

**Por qué importa ahora.** Faltan Bosque 02 y 03 oficiales, Ruinas 02 y el tránsito: todos salen de aquí. Con la herramienta así, cada nivel nuevo cuesta el doble.

**Qué haría.** No rehacerlo. Tres cosas: que lo que se toca a mano sobreviva a regenerar (semilla fija por sala), separar los niveles de la ruta de los labs (copiar lo que usan a `escenas/` o `presentacion/`) y dejar una prueba rápida por nivel de la ruta que no se cuelgue.
**Tarjetas:** MS-439, MS-301, MS-302, «Regresión del generador: 352 fallos», «prueba_proto_bosques no termina», «prueba_colisiones_mapa se cuelga», MS-511.

### 4. Ruta de la demo — existe, pero no se ha recorrido

**Qué pasa.** Se juegan 6 de 9 tramos. Bosque 02 y 03 son provisionales con puzles sustituidos a mano. Ruinas 01 se juega suelta, sin puzles. Ruinas 02 y el tránsito no existen. Nadie ha jugado la ruta del tirón (MS-78) y nunca se ha sacado una build entera.

**Qué haría.** Jugar la ruta actual entera **antes** de construir los tramos nuevos: una partida confirma o descarta media lista. Después, primera build con `preparar_demo` (recortar los packs que la ruta no pisa: hoy el .pck mide unos 5 GB).
**Tarjetas:** MS-78, MS-44, «Demo: primera build real», «Salida de la Cueva del Canouro a Gondemunde», «Ruinas 02: proponer su identidad».

### 5. Primeros minutos e interfaz — nadie enseña a dibujar

**Qué pasa.** El tutorial salió de la ruta el 16/12. La cueva es el primer nivel y no enseña a abrir el libro ni a dibujar el primer sello (MS-74), ni la guardia (MS-526). La partición libro / Bolsa | Equipo y las 19 mejoras de menús esperan tu veredicto. Siguen abiertos los huecos de hechizo, el consumible vacío y la pausa (MS-323).

**Qué haría.** Tres o cuatro momentos guiados en el primer tramo de la cueva (abrir el libro, dibujar fuego, añadir flecha, encender un brasero), sin carteles largos. Montar lo de los menús en cuanto des el veredicto.
**Tarjetas:** MS-74, MS-526, MS-323, «Partir la interfaz», «Revisión de menús con las reglas de Zelda».

### 6. Audio — el foley está, la música no

**Qué pasa.** No hay música de exploración en `audio/` (MS-69). De los 90 sonidos elegidos en la auditoría del 6/12 solo se engancharon unos pocos (MS-415). La mezcla (buses, limitador, distancias, MS-416) y el eco de cueva (MS-336) siguen pendientes.

**Qué haría.** Enganchar lo ya elegido y la mezcla (es trabajo mío, sin decisiones). Para la música, buscar candidatas con licencia para que elijas.
**Tarjetas:** MS-69, MS-415, MS-416, MS-336, MS-70.

---

## Los que pueden esperar

- **Agua**: madura (5 rojas de 39) y fuera de la ruta hasta Gondemunde. Tocarla cuando se monten los puzles de la cárcel.
- **Arte de entorno**: hay pilotos V3, V7, V8, cueva V1-V5 y ruinas V1-V2. El trabajo que falta es **llevarlos a los niveles de la ruta**, no hacer pilotos nuevos. Hasta que la ruta esté cerrada, nada de pilotos.
- **Animación**: flecos de revisión; Kimodo y Mixamo ya dan el material.
- **Puzles**: el sistema está bien. Lo que falta es la lectura (indicador de qué hacer y respuesta a cada acción, MS-492) y revisar los de rebote con la flecha de 4. Va detrás de los hechizos.

## Lo que frena el pulido (no es un sistema, pero pesa)

- **La cola de revisión**: 87 tarjetas en «Para probar» y 36 en «Para revisar». Muchas son pilotos de arte de principios de diciembre (cueva V1-V5, V3, V7). Mientras siga así, no se sabe qué está bien.
- **122 pruebas en rojo** sin separar las que importan a la ruta de las que no.
- **163 cambios sin commit** en `E:\magic-symbols` (varias sesiones trabajando a la vez).

---

## Plan de acción propuesto

Por orden. Cada fase termina en algo que puedes jugar o mirar.

**Fase 0. Despejar (corta, casi toda mía).**
- Criba de «Para probar» y «Para revisar»: pasar a «Hecho» lo superado y dejar una lista de 10 cosas para jugar en el orden de la ruta.
- Batería de pruebas nueva, separando en una tabla «afecta a la ruta» / «no afecta».
- Commit de lo que no esté en manos de otra sesión.

**Fase 1. Asentar el corazón: hechizos.**
- Pruebas de hechizos en verde con las reglas del 20/12.
- Muro con flecha que siga hasta el final.
- Reconocedor ajustado con tus muestras (tú grabas con G unos minutos).
- Sin tirón al lanzar.
→ *Para ti:* una sala de prueba con todos los glifos de la ruta.

**Fase 2. Combate que pida pensar.**
- Ritmo de ataque real y castigo a quedarse quieta.
- Una propuesta corta: qué glifo pide cada enemigo de la ruta (la decides tú).
- Partir `combate_3d.gd` en piezas por enemigo mientras se toca (no antes).
→ *Para ti:* PtCombate con las salas de la ruta.

**Fase 3. Jugar la ruta entera (tú).**
- Partida del tirón de la cueva al Canouro. Luego «mira el playtest» y las métricas.
- De ahí sale qué tocar de verdad en la fase 4.

**Fase 4. Fiabilidad de la herramienta de niveles.**
- Que lo retocado a mano sobreviva a regenerar.
- Niveles de la ruta separados de los labs.
- Una prueba rápida por nivel de la ruta.
→ Esto abre la puerta a hacer Bosque 02 y 03 oficiales, Ruinas 02 y el tránsito sin pelearse con la herramienta.

**Fase 5. Para alguien que no seas tú.**
- Tutorial mínimo en la cueva.
- Menús (tras tu veredicto).
- Música candidata, sonidos elegidos enganchados y mezcla.
- Primera build real.

**Fase 6. Completar la ruta** (Gondemunde con puzles, Ruinas 02, tránsito) y llevar el arte de los pilotos a los niveles oficiales.

---

## Lo que decides tú

1. **¿Vale este orden?** Sobre todo: hechizos → combate → playtest de la ruta → herramienta de niveles, antes de construir los tramos que faltan.
2. **¿Congelamos las reglas de hechizos del 20/12** mientras duran las fases 1 y 2 (nada de cambios de alcance o de glifos salvo que el playtest lo pida)?
3. **¿Parón de pilotos de arte** hasta que la ruta se juegue entera?
