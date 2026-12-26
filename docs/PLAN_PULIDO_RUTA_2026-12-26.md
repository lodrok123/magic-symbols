# Plan de pulido de la ruta de la demo (26/12/2026)

Petición de Pablo (chat, 26/12): «Todavía no tengo la máquina pero me gustaría diseñar un plan de acción de los detalles más pulibles de la ruta».

«La máquina» se entiende aquí como el ordenador con tarjeta gráfica, Godot y los packs. La ruta es la de `docs/RUTA_DEMO.md`. No se ha cambiado nada del juego: esto es el plan.

## 1. En corto

1. **Lo primero es cambiar dos niveles, no pulirlos.** La ruta sigue llevando `Cueva_Terrafina` y `BosqueProto01`. Los que has jugado tres veces y afinado son `CuevaTerrafinaPrototipo01` y `Bosque01Prototipo01`. Todo lo que se pula en los dos viejos se tira.
2. **Lo más visible es barato.** La demo enseña textos de laboratorio en el primer nivel y en el último.
3. **Casi toda la primera mitad del plan no necesita la máquina.** El 26/12 el proyecto se importó en la nube (Linux, sin gráfica) y las pruebas de la ruta corrieron allí.
4. **La máquina hace falta para tres cosas:** rendimiento, aspecto y sensación al jugar.

## 2. Fase A · Sin máquina

Por orden. Tamaño: P = pequeño, M = medio, G = grande.

| # | Qué se pule | Qué pasa hoy | Listo cuando | Tam. |
|---|---|---|---|---|
| A1 | **Textos de laboratorio en la cueva** | Al empezar la partida se leen «MODO A persecución · A4 · fov 55°…» y «LUZ 1 · Cueva tenue… Alt+1…8 luz», encima de la vida y la tinta ([foto](capturas/plan_pulido_ruta_2026-12-26/01_cueva_textos_de_laboratorio.jpg)). Salen de `lab_camara_perspectiva_3d.gd` y `cueva_terrafina_luz.gd` | No sale ningún texto de laboratorio en la ruta | P |
| A2 | **Teclas de prueba que quedaron vivas** | En la cueva, Ctrl+1…7 teletransporta de sala y Alt+número cambia la luz (`cueva_terrafina_luz.gd`, `_unhandled_input`): no miran `Repertoire.teclas_de_prueba()`. MS-75 no las cubrió | Las dos calladas en la ruta y comprobadas en `prueba_teclas_demo` | P |
| A3 | **Rótulos del Canouro** | El nivel final se presenta como «PtCanouroJefe», con «con velo / Antorchas: fuego (20 s) · Motes en la bolsa» en la esquina ([foto](capturas/plan_pulido_ruta_2026-12-26/02_canouro_nombre_de_archivo.jpg)) | Rótulo «La cueva del Canouro» y sin texto de esquina; lo que haya que contar lo cuentan las antorchas y los motes | P |
| A4 | **Cambio de los dos niveles** | Ver §3 | `prueba_ruta_demo` en 0 fallos con los niveles nuevos y vueltas atrás correctas | M |
| A5 | **Rótulos de los prototipos** | Cueva: 27 rótulos; Bosque 01: 14. Dicen «(prototipo 16/12)», «El paso a BosqueProto01» y cuentan la solución («Voladura: barril contra el muro», «La antorcha de los dos rebotes»). Les falta `rotulos_limpios`, que los otros niveles sí llevan. En Bosque 02 queda «Bosque 02 (proto)» | Solo nombres de lugar | P |
| A6 | **Hechizos según lo decidido el 17/12** | `Niveles.HECHIZOS_RUTA` da de salida fuego, agua y tierra con cinco glifos. Lo decidido: fuego y flecha, y el resto en cofres | La cueva empieza con fuego + flecha; haz, muro y rebote se ganan | P |
| A7 | **Tercer hueco de glifo** | La ruta arranca con 2 huecos y ningún mapa actual de la ruta tiene el `engarce_glifo` que da el tercero. Solo lo da el jefe de la cueva prototipo | Se arregla solo con A4; se comprueba en la prueba de la ruta | — |
| A8 | **Puzles que piden lo que no tendrás** | Con la decisión del 17/12, estos usan agua: `lugar_muino_ribera`, `cofre_balsa`, `riega_pulsador` y `dos_riegos` (Bosque 02); `estatuas_sellos`, `cofre_balsa` y `braseros_orden` (Guardabosques). `escondite_muro` pide tierra, y `buscar_farol_movil`, un glifo que ya no daría nadie | Cada uno cambiado por otro o con su hechizo dado antes (decisión D1) | M |
| A9 | **Historia que se contradice** | Ver §4 | Los textos cuadran con el mapa y con el orden de la ruta | P |
| A10 | **Prueba que vigile todo esto** | `prueba_ruta_demo` da 48 OK aunque pasen A1, A3 y A7: no mira la pantalla ni los huecos | Falla si hay texto de laboratorio, un nombre de archivo en un rótulo o faltan huecos | P |
| A11 | **Sumicio se puede saltar** | La salida al Guardabosques está fuera de la empalizada, a unas 4 casillas de donde llegas, y se pisa. Se puede pasar de largo del pueblo, Marimanta y el encargo sin enterarse (`monte_sumicio_maqueta.gd`, `_salida_guardabosques`) | La salida se abre tras hablar con Marimanta, o tras el encargo si D1 sale con agua | P |

A1, A2 y A3 van antes que nada: se arreglan aunque el resto cambie.

## 3. A4 en detalle: el cambio de niveles

Ensayado el 26/12 en una copia temporal: niveles nuevos, fuego + flecha y la salida de la cueva apuntando al bosque nuevo. **`prueba_ruta_demo`: 48 OK, 0 fallos.** Esa prueba viaja usando las salidas; no demuestra que los puzles se resuelvan ni que el camino se ande.

Lo que hay que tocar:

- `Niveles`: `NIVEL_INICIAL`, `RUTA_DEMO`, `HECHIZOS_RUTA`, `KIT_COMO_RUTA`.
- Cueva prototipo, `a_salida_2`: va a `BosqueProto01`; pasa a `Bosque01Prototipo01`.
- **Cueva prototipo, `a_salida_1`:** está junto al punto de inicio y lleva a **Monte Sumicio**. En la ruta sería un atajo que se salta los dos bosques. Se quita.
- Bosque 02, `a_salida_1`: vuelve a `BosqueProto01`; pasa a `Bosque01Prototipo01:llegada_b2`.
- Las dos recetas del generador, para que no se deshaga al regenerar.
- `docs/RUTA_DEMO.md`.

Bosque 01 ya está horneado y lo ajustas tú a mano. Aquí solo se tocan sus textos y salidas (`mapas/Bosque01Prototipo01.txt`), no la escena horneada.

## 4. A9 en detalle: la historia

| Dónde | Qué dice | Qué choca |
|---|---|---|
| Marimanta, encargo | «algo más de la mitad del bosque» | La meta es el 45 % (`Cartografia.META`) |
| Marimanta, encargo, recordatorio y misión | La planta y la criatura están «junto a la subida», en el «sendero norte» | El helecho está al oeste (16,47) y el nido al sur (50,73) desde el 16/12 |
| Marimanta, audiencia | El guardabosques, Leonardo, murió a manos del Canouro | En el nivel siguiente, una guardabosques te da la «bienvenida a mi cabaña» |
| Sumicio, llegada | Mid trae el Grimorio del Guardabosques | No he encontrado ningún sitio de la ruta donde lo consiga, y la cabaña va después |
| Guardabosques, última frase | «vuelve por el camino del río» | La salida que sigue la ruta es la cueva, al norte de la cabaña |
| Guardabosques, pistas | «los cauces se llenan con agua y la tierra sostiene…» | Depende de D1: quizá no tengas esos sellos |

**La oportunidad:** al jefe final solo lo nombra Marimanta, una vez. La cabaña está a su puerta y no lo menciona. Si la cabaña fuera la de Leonardo, vacía y con sus notas, arreglaría la contradicción y prepararía al Canouro con el nivel que ya existe.

## 5. Decisiones tuyas

| # | Pregunta | Recomiendo |
|---|---|---|
| D1 | El 17/12 decidiste que la demo va **sin agua**, pero el premio del encargo de Marimanta es **la runa de agua**. ¿Cuál manda? | Que el agua empiece en Sumicio. Conserva el premio y dos puzles del Guardabosques (`cofre_balsa` y `braseros_orden`); quedan por cambiar los cuatro de Bosque 02 y los dos que piden tierra (`estatuas_sellos` y `escondite_muro`). Pide que no se pueda ir al Guardabosques sin la runa: hoy la salida está abierta desde que llegas |
| D2 | ¿Una sola cámara? Hoy la ruta alterna: cueva en perspectiva (cámara A), bosques en ortográfica, Canouro en perspectiva. Con A4 serían cueva y Bosque 01 en A, y Bosque 02 y Guardabosques en ortográfica. MS-309 seguía abierta | Decidirlo el primer día con máquina, jugando Bosque 02 con las dos. Va antes de cualquier retoque de decorado |
| D3 | ¿La guardabosques viva o la cabaña vacía de Leonardo? | Vacía, con notas |

D1 y D3 se pueden contestar ya. D1 desbloquea A8, y D3, parte de A9.

## 6. Fase B · El día que llegue la máquina

**B0 · Montarla.** Esto no está en git y sin ello la ruta se ve incompleta, porque las piezas que faltan se saltan casi sin avisar:

- Packs en `arte/`: `lostcave`, `pure_nature`, `stylescape`, `stylescape_hd`, `fantasy_env`, `sh_assets`, `vfx_curso`. El Bosque 01 horneado usa 48 recursos de dos de ellos (`pure_nature` y `stylescape`).
- Sonidos `audio/sn_*`.
- `export_presets.cfg`, las plantillas de exportación de Godot 4.7.2 y `tools/godot_local.txt`.
- El tablero (`Documents\magic-symbols\tablero`).

**Conviene asegurar ya dónde está la copia de todo eso.** Los packs no se pueden subir a este repositorio: `docs/CONTEXTO.md` dice que es privado, pero GitHub lo da como **público**.

**B1 · Medir antes de tocar.** `tools\medir_rendimiento_demo.cmd` en los seis niveles. Las cifras completas son del 13/12, anteriores al estilo pintado y a las mejoras de luz.

- **Tirón del agua en Bosque 02:** 40 ms cada 5 fotogramas el 13/12, casi todo en `agua_base_3d.gd`. No he visto un arreglo en git desde entonces. Es el primer candidato.
- **Guardabosques:** bajó de 30,9 a 13,6 ms de gráfica el 17/12. Es el nivel con menos margen.
- Si la tarjeta nueva no es una RTX 3070, el objetivo de 60 fps hay que volver a fijarlo.

**B2 · Jugar la ruta entera, de una vez y sin parar.** El 16/12 se enlazó «sin jugar a mano» y no consta que se haya jugado después. El registro de partida ya guarda tiempos, muertes y zonas (`herramientas/metricas_partida.py`). Apunta solo dónde te paras, dónde no sabes adónde ir y dónde algo te saca del juego.

**B3 · Pulir por nivel**, en este orden:

| Orden | Nivel | Qué mirar |
|---|---|---|
| 1 | **Cueva** | Es la primera impresión. Si la luz nueva se lee jugando: el 17/12 el 96 % de la imagen era oscura, y en la sala de salida los oscuros ya bajaron del 81 al 39 % |
| 2 | **Canouro** | Es el final y no consta ningún playtest suyo. Con el velo, si se ve venir la embestida; si se puede ganar solo con flecha y motes; y el cierre, que hoy es un rótulo y 12 s hasta el menú |
| 3 | **Bosque 02** | El menos trabajado: 12 de sus 14 plantillas de puzle no están aceptadas (9 pendientes y 3 con ajustes). Decidir si se rehace corto, como el Bosque 01, en vez de pulirlo |
| 4 | **Guardabosques** | La llegada a la cabaña y el camino a la cueva final |
| 5 | **Sumicio** | La ampliación del 12/12 (cerro, escalinata, corrales) está sin jugar |
| 6 | **Bosque 01** | Tu ajuste fino en el editor |

**B4 · Entre niveles.** Cargas de 15 a 20 s medidas el 13/12: qué se ve mientras tanto. Y el salto de luz, sonido y cámara al llegar.

**B5 · Exportar y probar el `.exe`** fuera del editor. No consta que se haya exportado nunca la ruta nueva.

## 7. Qué no pulir todavía

- `Cueva_Terrafina` y `BosqueProto01`: salen de la ruta con A4.
- Decorado de Bosque 02 y Guardabosques: antes, D1 y D2.
- Más VFX, física o reactivos: el 16/12 decidiste pararlos hasta que la ruta se juegue entera.

## 8. Qué se ha comprobado y cómo

Godot 4.7.2 en la nube, sin gráfica y **sin los packs**, en una copia temporal:

| Prueba | Resultado |
|---|---|
| `prueba_ruta_demo` (ruta actual) | 48 OK, 0 fallos |
| `prueba_ruta_demo` (ensayo de A4) | 48 OK, 0 fallos |
| `prueba_partida_menu` | 125 OK, 0 fallos |
| `prueba_encargo_marimanta` | 28 OK, 0 fallos |
| `prueba_canouro_jefe_fases` | 23 OK, 0 fallos |
| `prueba_huecos_ruta` | 9 OK, 0 fallos |
| `prueba_camino_transitable` (Bosque 02 y Guardabosques) | 7 OK cada una, 0 fallos |
| `prueba_bosque01_prototipo` | 31 OK, **2 fallos**: uno es una pieza de `stylescape_hd` y el otro, 11 piezas sin montar; lo atribuyo a que faltan los packs |

Las dos fotos se sacaron allí con el dibujado de compatibilidad: valen para los textos, no para juzgar luz, agua ni decorado. El rendimiento no se ha medido.
