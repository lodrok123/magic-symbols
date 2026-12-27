# Decisiones vigentes de Magic Symbols (al 27/12/2026)

**Qué es esto.** Lo que Pablo ha decidido y sigue valiendo hoy, por tema, en una sola página. Sirve para no volver a preguntar ni a trabajar sobre decisiones que ya se cambiaron.

**Cómo se usa.**
- Si un documento antiguo (GDD, planes, propuestas, conceptos con fecha) dice otra cosa, **manda esta página**.
- El detalle y las citas están en `docs/DIARIO.md` (solo se añade; la fecha de cada punto te lleva a su entrada). Si el diario tiene una decisión **más nueva** que esta página, manda el diario y hay que actualizar esta página.
- **Al anotar una decisión nueva en el diario, actualiza también esta página**: cambia el punto y, si sustituye a otro, pásalo a «Ya no vale» al final.
- Las dudas abiertas están en el tablero, lista «Decide Pablo». Aquí solo se citan las que bloquean algo.

---

## 1. Alcance de la demo y ruta

- **Ruta** (20/12): Cueva de Terra Fina (nivel inicial) → Bosque 01 → Bosque 02 → Monte Sumicio → Bosque 03 (el del Guardabosques, con la cabaña dentro) → Cueva del Canouro → **Ruinas 01 (Gondemunde)** → **Ruinas 02** (ruinas con identidad por definir) → **tránsito al pantano**, que es el **final de la demo**. El pantano en sí queda fuera. Desde el 22/12 se juega entera salvo Ruinas 02, que no existe: Gondemunde lleva directamente al tránsito al pantano, donde sale «Fin de la demo» (montado, sin jugar por Pablo). Qué falta y en qué orden: `docs/RUTA_DEMO.md`.
- **Orden del storyboard** (22/12, rama `playtest/demo-01`): … Bosque 02 → el puesto de Leonardo (Bosque 03) → Cueva del Canouro → Bosque 02, muralla → **Monte Sumicio** → Gondemunde → tránsito al pantano. El Canouro va antes de Monte Sumicio. Sustituye al orden del punto anterior donde choquen.
- **Bosque 03 = la caseta del guardabosques** (23/12, Pablo: «busca meterlas bosque 03 es donde vamos a poner la caseta del guardabosques. Ten en cuenta integrar las notas.»): el Bosque 03 está en el recorrido de la demo. La caseta de Leonardo con su interior, sus notas y las tres salas de cuestas (El calzo, Lo que pesa no sube, La hondonada) van en ese mismo bosque; unión montada el 24/12 en `PuestoLeonardo`, sin jugar por Pablo.
- **Bosque 03: tensión en vez de enemigos** (24/12, Pablo: «Lo que haria seria crear tensión y añadir las notas. Durante el trayecto»): sin enemigos en la primera visita. Las hojas I a III se encuentran por el camino, a la vista y sin puzle delante; la última, en la propia cabaña.
- **Bosque 03 jugado por Pablo** (25/12): la secuencia, la historia y las tres salas de peso valen («funcionan y se entienden»); el combate del Canouro tiene base sólida. El pulido que pide está en `docs/PLAN_BOSQUE03_CANOURO_2026-12-25.md` (propuesta, sin aprobar).
- **Vida de la demo** (24/12, Pablo: «un total de 2 mejoras de vida a lo largo de toda la demo (a depurar en balance)»): dos mejoras, es decir, seis fragmentos de savia. Dos en la cueva de Terra Fina, uno en cada uno de los tres bosques y uno en la Torre de Hedra. En el Bosque 03, el de La hondonada.
- **Primera ronda del playtest** (22/12): acaba en Monte Sumicio, después de vencer al Canouro. Gondemunde entra en la segunda, con el storyboard que prepara Pablo. No cambia la ruta de la demo. Plan por hitos: `Documents\magic-symbols\PLAN_PLAYTEST_DEMO_2026-12-22.md`.
- **Alcance de la demo** (22/12, Pablo: «vamos a montar y pulir hasta goundemounde.»): se monta y se pule **de la cueva de Terra Fina a Gondemunde (Ruinas 01), incluida**; la entrega acaba al salir de Gondemunde con la tierra (el punto exacto lo propone Claude). **Ruinas 02 y el pantano quedan aparcados**: siguen siendo el final deseado de la demo, sin fecha, y no se borra nada de lo montado. Monte Sumicio queda como final de reserva. El **Cementerio Mouro con la Coca del lago** sigue opcional.
- **Puzles sin formas dominantes** (22/12): que pidan crear hechizos determinados y diseñar uno mismo la solución. Se mira en cada puzle y en el nivel entero.
- **Entrega de la demo** (26/12, Pablo: «la última fase 9 no significa hacer la demo, falta todavía trabajo. Pero preparamos su estructura»): las herramientas para sacarla quedan listas (`docs/PROCESO_DEMO.md`); **no se entrega ni se publica nada** hasta que lo diga Pablo. Las exportaciones son internas.
- **Foco** (16/12): hacer los niveles de la cueva y los bosques de la demo e integrarlo todo. Lo lateral (reactividad, física, animación, pilotos) espera a que la ruta se juegue entera. El playtest de la ruta completa espera a tener los bosques 02 y 03 (18/12).
- **Arco de los tres bosques** (19/12): Bosque 01 = usar los glifos; Bosque 02 = combinarlos; Bosque 03 y Canouro = transformación elemental del escenario y dominio del fuego (cada puzle deja el escenario cambiado y el cambio persiste).
- **Elementos de la demo** (20/12): fuego desde la cueva; **agua en Monte Sumicio, después del Canouro** (22/12; antes, en la cárcel de Gondemunde) y **tierra al acabar Ruinas 01** (en la cima de la Torre da Hedra). Hasta el Canouro se juega solo con fuego. Desde el 20/12 la ruta arranca solo con fuego (`Niveles.HECHIZOS_RUTA`) y con esa agua se entra ya en Gondemunde, que tiene puzles de agua desde el principio. Dónde de Sumicio exactamente y qué pasa con el tintero no lo ha dicho Pablo: propuesta, en un paso obligatorio tras la audiencia, y el tintero por el trabajo de campo. Viento, hielo, rayo, magma y naturaleza no entran (18/11).
- **Fuera de la demo**: barrera y altura (28/11; la barrera se retira del juego, 8/12). El pantano (solo entra el tránsito hacia él, 20/12). Gruta Batida aparcada (8/12). Los glifos Copias y Vuelve (20/12; Copias irá al Pantano_01) y Crecer, reservado (19/12).
- **Cámara**: fija, sin giros (4/11). Lo que Pablo juega arranca en cámara A (16/12). En ruinas la cámara sigue a la jugadora (3/12). La cámara por salas suelta el foco a 3,15 u/s (20/12, proporcional al andar).

## 2. Hechizos

- **Regla de formas** (18/12): **la flecha golpea** (impacto único que empuja, lejos, lo primero que toca, se tuerce con rebote y buscar) y **el haz calienta** (contacto continuo que acumula efecto, cerca, toda la línea, recto, te deja quieta mientras lo sostienes).
- **Haz** (18/12, última versión): mide **siempre 4 casillas**. Más ᛁ no lo alargan: dan más efecto al sostenerlo (×1, ×2, ×3). Sostener **no lo alarga**: lo mantiene encendido, cobra tinta y acumula. Por elemento: fuego = calor; agua = llena un sitio (cubo, foso, tinaja); tierra = púas que atraviesan enemigos y empujan toda la fila; viento = ráfaga, sin definir.
- **Flecha** (18/12): una flecha = 4 casillas, +1 por cada flecha más, tope 8 (`Hechizo.TOPE_VUELO_FLECHA`).
- **Rebote** (17/12): cada rebote reinicia el vuelo entero y suma lo que una flecha más. Muros de rebote lisos; el paso de la llama es la pared rota `ss_wall_dmg_02`. Es «el mejor puzle que tenemos».
- **Buscar** (18-19/12): imanta, y más ᚨ imantan más (giro y cono). No alarga el vuelo: cada ᚨ ocupa el hueco de una flecha y elegir entre alcance e imán es parte del puzle.
- **Haz y Muro** son dos glifos (10/12): Haz = línea horizontal (`linea_x`), Muro = línea vertical (`linea_z`). En una página solo cabe uno de los dos, y el libro explica el rechazo.
- **Muro** (17/12): sale en la fila de delante de la jugadora, a lo ancho tantas casillas como rayas (3 rayas = 3 casillas; con un número par, la casilla de más sale hacia el lado más cercano, 20/12). Pegado a la mano, en la casilla de delante. Con flecha viaja: el muro nace delante y avanza (8/12); sin ᛃ **sigue hasta el final de su vuelo** golpeando y empujando lo que cruza, y se planta allí, no en el primer enemigo (20/12).
- **Sin glifos** (7/12): fuego o agua solos hacen un toque en la casilla de delante (tinta 4). Tierra sola = piedra que levita, te escuda de proyectiles y al acabar cae y daña. El escalón es suelo + tierra; tierra + suelo crea el suelo delante sin flecha.
- **Identidad de la tierra** (19/12): pesa, empuja y aguanta; tiende camino sobre el vacío, **nunca sobre el agua**. Todo lo que crea se hunde en el agua (no deja paso ni en agua poco honda) y la desplaza; cruzar agua es del hielo. El tramo de tierra + suelo + flecha solo vale sobre sima o foso seco. Es lo único que pesa al instante. Las diez láminas de `docs/conceptos/tierra_identidad` están aceptadas (19/12), también la losa que te lleva; la de subir el agua espera a que haya agua.
- **Con qué chocan los hechizos** (20/12): con el modelo que se ve, no con la casilla. El **decorado bajo** (helechos, raíces, matas, musgo) no los para: pasan por encima. Lo reactivo (zarzas, arbustos que arden, hierbas que se recogen) sí los recibe. Una pared «#» solo se cruza recortando una esquina.
- **Fuego amigo apagado** (17/12): los hechizos de la jugadora no la dañan.
- **Glifos por hechizo y repertorio** (22/12): un hechizo lleva **6 glifos como máximo**, para controlar lo procedural. Los glifos que se pueden aprender y usar no tienen tope: se crearán más, según tengan sentido al jugar.
- **Primer libro** (17/12): 4 elementos; en la primera ronda, ocho glifos (flecha, haz, muro, raido, suelo, rebote, buscar y Carga). Huecos por página: la cueva empieza con 2 por página y el Xigantón da el tercero.
- **Glifos que se ganan en la ruta** (17/12 y 20/12): cueva = fuego, flecha, haz y **muro** (desde el 20/12, para que el combate del Xigantón lo use); Bosque 01 = rebote (mitad); Bosque 02 = buscar; Bosque 03 = suelo y, en la cabaña, **Carga** (⧖, legado de Leonardo, 19/12); Ruinas 02 = posición y permanencia. **Trazo de Carga** (20/12): una **Z de un trazo** (barra, diagonal, barra); el icono se retoca para que sea esa Z.
- **Casteo** (9/12 y 17/12): el libro se queda abierto y el gatillo es el dedo; entre lanzamientos el libro sigue 1,5 s en la mano y luego vuelve a la cadera.
- **Dibujar** (21/12): un trazo aceptado vale entero; la calidad del trazo no cambia el hechizo, solo el brillo y el sonido. La flecha vale con un solo gancho. El libro escribe el gesto al levantar la pluma si ya no puede ser otra runa conocida, y del sello pasa solo al primer hueco. No hay imán, ni límite de tiempo, ni recetas para elegir de una lista.
- **Dibujar con pulso descuidado** (27/12, medido con dibujos simulados): una esquina redondeada vale en el rombo de Posición, en la Jera de Vuelve y en la Altura (como la C del fuego); la M de Tierra se enseña con la V hasta media altura; Pulso vale también si se le pierde el primer tramo del ojo, pero solo leído tal cual (sin margen, para que una flecha torcida no entre como Pulso). Se sigue sin trazo asistido: el libro endereza el trazo, no lo pega a la runa. La Flecha conserva sus formas de un gancho hasta jugarlo. Ojo: el dibujo «a tu manera» del 22/12 (varias maneras por runa, el palo que se convierte) no está en git (MS-1036).
- **El dibujo fuera del libro** (22/12): abajo, cada página enseña el nombre de su hechizo, las tres a la vez. Al apuntar y lanzar salen las runas de la página con la letra de la jugadora (el fuego que vuela, sin círculo). La runa nueva del cofre legendario la dibuja ella, o se escribe sola con E. El libro recuerda los últimos hechizos lanzados y sirven de guía, no de botón. El mundo lleva las mismas runas gastadas, solo de ambiente y no en los cofres.
- **La ruta pide reescribir** (22/12): un sitio por nivel donde conviene un cuarto hechizo, que se ve antes de tirar y nunca bloquea. Pablo aprobó empezar por el Bosque 01 (la antorcha de los dos rebotes); los demás niveles son propuesta (`PROPUESTA_RUTA_REESCRIBIR_2026-12-22.md`).
- **Categorías del libro** (8/12 y 22/12): sellos en Básicos y Reacciones; glifos en Forma, Lugar, Viaje, Tiempo y Eco. La chuleta se ordena así, y todo glifo nuevo nace con su categoría.
- **Puzles que se dejan resolver** (22/12): varias soluciones y hechizos variados, sin forzar ninguna. Una solución que el diseño no contempló es la señal de que funciona; solo se tapa lo que rompe la progresión o deja sin salida. Y sin formas dominantes: ni la flecha ni ninguna otra lo resuelve todo. Se consigue armonizando hechizos, física y química para que haya que diseñar la solución, no con «solo acepta X».
- **Reglas de física y química de los puzles** (22/12, Pablo: «Sí, móntalas»): todo contesta a cualquier forma; el calor se acumula y se escapa (la cera, con cualquier fuego que dure); una sola llama para todo, sin que un brasero encienda a otro ni la explosión encienda braseros; caja y jarrón lleno pesan 1. Cada una con interruptor. En montaje.
- **El punto de contacto** (22/12): para que una sala no salga solo con flecha no hace falta rehacerla; se cambia el reactivo por uno que pida otro contacto (más extendido o sostenido, para el haz, por ejemplo).
- **La riqueza de los puzles crece con la ruta** (22/12): la cueva puede ser sencilla; conforme se ganan glifos se añade complejidad a las soluciones.
- **Sensación de los golpes** (22/12): la build del playtest sale con ella encendida (valor de fábrica).
- **Una sola forma por hechizo** (22/12): dos glifos geométricos distintos (categoría Forma) no coexisten. Amplía a toda la categoría el «Haz o Muro» del 10/12. Repetir el mismo sí vale (muro de dos o tres rayas).
- **Posición** (11/12 y 26/12): su runa es **Ingwaz (ᛜ), el rombo**, que dejó libre la Barrera; se dibuja en el libro como cualquier glifo. **También bajo los pies** (24/12, variante B de la sala de prueba): elegida, sin radio por glifo ni Altura 2. Montada con interruptor (`Lanzador3D.POSICION_BAJO_PIES`), sin jugar; se prueba con `tools/probar_posicion_pies.cmd`. Medido: para subir a una cornisa no hace falta, tierra + suelo ya basta.
- **Dibujo del glifo de Suelo** (26/12, Pablo: «en vez del simbolo de la runa usaria un fuego en el grid o dejaria el agua mojada»): sin runa; la casilla arde o queda mojada, y en un futuro será la base de columnas de fuego, agua y otros elementos. Elegida la D y montada para fuego y agua con interruptor (`GlifoSueloVfx.CASILLA_VIVA`), sin jugar; se prueba con `tools/probar_posicion_pies.cmd` (X y Y). Los demás elementos siguen con la runa.
- **Runas: qué es cada una** (26/12, tras medir el «Atlas de runas» de Pablo contra el reconocedor del libro; detalle en el diario):
  - **Criterio:** las runas de la jugadora son las sencillas; las complejas quedan para enemigos y cinemáticas. Todas las de la jugadora son de tramos rectos (así las lee el libro).
  - **Carga** sigue siendo la **Z**. Ear (ᛠ) no: con ganchos cortos el libro la lee como Altura.
  - **Hielo = Naudiz (ᚾ)** y **Tierra = Ehwaz (ᛖ)**: oficiales las que ya se dibujaban. Mannaz (ᛗ) queda libre para enemigos o cinemáticas (se parece a Rebote).
  - **Veneno** (enemigos) **= Hagalaz (ᚺ)**, la runa de su icono. Wunjo (ᚹ) se queda sin uso: para el libro es el mismo trazo que Perforar.
  - **Vuelve (Retorno) = Jera (ᛃ) de dos ganchos.** Naturaleza y Luz se quedan sin runa propia hasta que hagan falta.
  - **Tiempo = Othala (ᛟ)**, solo cinemáticas: para el libro es el mismo trazo que el rombo de Posición, así que no puede ser dibujable.
  - Del Futhorc, Æsc y Calc no valen para la jugadora (idénticas a Buscar y a Altura); Yr queda a un paso de Altura. Os, Ac y Gar no chocan.

## 3. Niveles

- **Cueva de Terra Fina** (10/12 y 16/12): línea recta con ramales, medio cueva natural y medio ruinas (las ruinas solo en el camino principal). Sala del rostro con un cofre legendario en un nicho alto; desde el 20/12 el Brazal ya no se gana aquí (va a la cabaña) y el **Muro** se gana en la cueva (qué cofre y qué puzles: propuesta `docs/PROPUESTA_MURO_TERRAFINA_2026-12-20.md`, sin decidir). En la cueva y en la pelea el muro es **de 2 glifos** y sus puzles van con 2 piezas (20/12); un muro de 2 rayas cubre 2 casillas, y la segunda sale hacia el lado que la jugadora tiene más cerca dentro de su casilla (20/12). El jefe se llama **Xigantón** (desde el 19/12; antes «Elemental del bosque») y va al final. La cueva de la ruta (TerrafinaC) se juega con la cámara A desde el 19/12. Desde el 19/12 la sala de la salida de la cueva de la ruta es su arena, la de PtJefeElemental (redonda de 10, dos charcas, ocho braseros, tres columnas de MS-206), con la presentación sentado y el despertar de MS-207; la puerta al Bosque 01 abre al vencerlo y su cofre da el tercer hueco. Puzles pequeños = cofre común. Épicos y legendarios = colocados a mano. Fragmento de tinta: 3 = una mejora de tinta (como la savia).
- **Bosque 01** (17/12): solo fuego. Rebote a la mitad; el muro ya llega de la cueva (20/12). Dos épicos: vida (antorchas del tronco, haz) y tinta (tres braseros, muro). Enemigos: limos de agua y de tierra (el fuego les hace ×2 y no los parte) y goblins neutros (sin resistir fuego ni ser débiles al agua). Muros físicos solo tras el rebote. El prototipo horneado `Bosque01Prototipo01` es para el ajuste fino de Pablo: no se regenera.
- **Bosque 02** (18-19/12): sin canouros. El enemigo nuevo es el jabalí de madera, que se para con un muro. Puzle de buscar = farol que va y viene en una vía. En el portón de leño, guardias de Sumicio que hablan, y la nota en un nido que se lee con E. Se sube a Monte Sumicio por un camino natural (lugar `b2_subida_sumicio`). Encargo de Marimanta: meta del 45 % del mapa, helecho y nido en dos claros (11/12).
- **Fraga de Cailiag** (21/12, storyboard de Pablo): nombre de los tres bosques de la ruta. Los tres van con la cámara A. Al Bosque 03 se entra también desde el Bosque 02, por la valla de la mano roja, tras el ritual del Biosbardo. El portón a Monte Sumicio lo abren Tipi y Collo (el falso peaje), no la nota del nido.
- **Monte Sumicio** (19/12): se llega por la subida desde el Bosque 02 y se vuelve bajándola (ya no hay «[E] Volver a la Fraga»). **El agua se gana aquí, después del Canouro** (22/12). El cofre legendario de Marimanta da hoy en el código un tintero (+20 de tinta máxima), por el cambio del 20/12 que queda sin efecto.
- **Bosque 03, el del Guardabosques** (18-19/12): la cabaña va dentro, al norte. Se entra por una senda secundaria desde Monte Sumicio. Los puzles dan papeles con la historia de Leonardo, el guardabosques. El nivel acaba **dentro de la cabaña**, que te manda a la Cueva del Canouro. Sin enemigos en la primera visita (24/12, ver §1). **Puzles sin flecha y sin agua.** A la cueva se baja por una **trampilla dentro de la cabaña**: es la boca del túnel que Leonardo cavaba hasta la madriguera del Canouro, y eso lo revela la última hoja de su historia. Reunir esa historia es el objetivo del nivel. En la cabaña se gana el **Brazal del Resguardo**, antes de la pelea con el Canouro (20/12). La **torre de vigilancia** del puesto se sube y arriba hay una hoja (19/12).
- **Cueva del Canouro**: ya no es el final de la demo (20/12); tras ella vienen las ruinas. El canouro es enemigo exclusivo de esa cueva (18/12).
- **Ruinas 02** (20/12): en la ruta, tras Gondemunde. Identidad **por definir**. Da posición y permanencia. Tras ella, el tránsito al pantano cierra la demo.
- **Lago de la Coca** (20/12): su combate se va a rediseñar; aparcado hasta que la ruta llegue allí. La excepción de las pozas que se tapan con tierra no se toca mientras tanto.
- **Ruinas de Gondemunde (Ruinas 01)** (19/12): en la historia van **después del Canouro** y de Monte Sumicio. **Se llega ya con agua**, que se gana en Monte Sumicio (22/12; antes, en la quinta celda de la cárcel), y todos sus puzles cuentan con ella desde la entrada; la quinta celda es la bajada a la prisión y no tiene premio todavía. La **gran recompensa de la Torre da Hedra es la tierra**, en la cima; todos los puzles anteriores se resuelven con fuego y agua. La torre es el antiguo depósito de agua, se sube llenándola y se abre con las tres obras (molino, pozo, antorchas). Gondemunde es un hub; zonas grandes = cárcel y Torre da Hedra; el resto, zonas pequeñas acotadas. Los puzles usan agua y salen del abandono del sitio (volver a poner en marcha lo que dejó de funcionar: pozo, acequia, molino). Propuestas: `docs/Gondemunde_inventario_escenas.md` y `docs/Gondemunde_inventario_puzles.md`. Desde el 22/12 (pedido de Pablo; montado, sin jugar): del barrio cuelgan salas pequeñas con recompensa rápida, y la **Prisión Moura** y la **Torre de Hedra** son niveles propios. Identidad de sus puzles: mecanismos y lugares olvidados que el tiempo ha dejado inservibles; los principales, de agua, cada uno con una forma o un glifo distinto. **Dos peleas en la Prisión Moura** (Pablo, 22/12): dos guerreros y un arquero en la nave del aljibe, y uno o dos limos de fuego con el último guardia. **Sin puzles de pesos en la Prisión Moura** (Pablo, 22/12): el de la balanza se cambia por uno de agua. Ninguna sala se puede cruzar sin resolverla, y lo que abre con agua lleva un sensor de nivel al que el agua llega de verdad. `docs/PROPUESTA_GONDEMUNDE_SUBNIVELES_2026-12-22.md`. La demo acaba al cruzar la última reja del patio (22/12, propuesta de Claude dentro del alcance).
- **Casas de Gondemunde** (22/12, Pablo: «añade al resto de casas vacías salas con puzzles de temática agua»; montado, sin jugar): las **ocho casas del barrio se abren**, cada una con una sala corta y cofre común; las cuatro de los lados son de agua. La carbonera está por validar. Jugadas por Pablo el 23/12: el vaso del aljibero se descarta y lo sustituye el cubo del contrapeso (ya aceptado); en el lagar vuelcan dos cubas.
- **Puzles de peso del Bosque 03** (24/12, Pablo: «Aclarar y simplificar»): sin barril de pólvora como peso, menos pesos y camino de tierra hasta la placa. La placa enseña cuánto falta con movimiento y encaje: se hunde con cada peso y un cerrojo baja una muesca.
- **Puerta resuelta, puerta abierta** (23/12, Pablo: «Deja la puerta abierta una vez resuelto un puzzle porque sino te puedes bloquear»): en todos los niveles, la reja de un puzle resuelto no vuelve a cerrarse, ni al salir ni al cargar.
- **Llenar a mano es una solución, no una trampa** (23/12, Pablo: «no habria que tener miedo a que una solucion a un puzzle no sea por ejemplo "usar el mecanismo del agua" […] y directamente llenamos una piscina. Romper el juego tambien es divertido»): vale para el aljibe, los vasos comunicantes y todo puzle con pozo. No se tapa ese atajo.
- **El agua se queda en los pozos** (23/12, Pablo: «Intentemos que el agua deje presencia en pozos de agua»): todo hechizo de agua que cae en una cuenca o cauce hondo deja agua que no se seca, según la tinta que cuesta. En suelo llano se sigue secando.
- **Generador**: lugares únicos del guion hechos a mano y salas de puzle generadas entre medias (2/12). En zonas abiertas, enemigos repartidos por el mapa y además salas dedicadas (11/12).

## 4. Puzles

- Todo puzle nuevo se valida antes en el laboratorio de conceptos (8/12). Solo se monta lo aceptado.
- **Criterio de aceptación** (21/12): varias soluciones, diseñar el hechizo para alcanzarlas y soluciones creativas. **Fuera** lo que no sea lógico a simple vista, los objetos que no se comporten como en el mundo, los objetos mágicos que no se intuyan y el abuso del mismo glifo. Las soluciones tienen que poder hacerse **con los glifos y huecos que hay en ese punto de la ruta** (22/12).
- **Fuera de la ruta** (criba del 21/12): `rele_braseros`, `cristal_receptor`, `rocas_dos_placas`, `puente_aliviadero`, `peso_y_brasero` y `dragon_brasero`. No volver a ponerlos.
- Principios R1–R5 adoptados (16/12; `docs/PRINCIPIOS_PUZLES_2026-12-16.md`).
- **Fuego**: alrededor del 50 % se resuelve con flecha de fuego y el resto pide otra cosa (11/12). *(Claude lo da por sustituido por «sin formas dominantes», 22/12; Pablo no lo ha confirmado.)*
- **Conexiones** (16/12): el surco solo para el agua; el fuego va sin línea; la cuerda solo en puzles de peso; el resto, solo cerrojo. Interruptor de agua = embudo + flotador (7/12).
- **Placas que abren rejas** (11/12): en todos los niveles, con un mecanismo que se entienda a simple vista.
- **Trampa dragón** (20/12): su chorro mantiene su propio alcance (`alcance=`, 3-6), aunque el haz de la jugadora mida 4. La ventana del botón de la sala T5 es de 11,5 s (proporcional al andar de 1,12 u/s).
- **Reactivos** (17/12): manda la tabla general de materiales, aunque cambie puzles ya aceptados. Se revisan jugando, no con fotos (12/12). Montado el 22/12 en seto, tronco y barril.
- **Química del entorno** (Pablo, 22/12: «Se queda»; `docs/QUIMICA_ENTORNO_2026-12-21.md`): las llamas prenden el gas y el gas prende lo que cubre; la explosión del barril prende lo inflamable, pero no enciende braseros; cualquier muro agrietado se parte con fuego y después agua. El incendio (hierba y arbustos) asa setas y prende ramas, resina, cajas y colmenas de al lado. Sin atajos nuevos en la ruta (comprobación automática). Desde el 22/12 también actúa el agua del mapa (inunda, apaga, empapa, levanta vapor, lleva la resina ardiendo), la tierra sofoca y el bejín revienta: hecho por encargo de Pablo, pendiente de su playtest. Una pieza nueva entra con el grupo `quimica3d` y `recibir_fuego`. Once puzles que la usan (`qe_*`), montados en los niveles PtQuimica* y sin validar: no van a niveles oficiales hasta que Pablo los acepte. Un cofre con `fragil=si` revienta con una explosión y pierde el premio; los demás aguantan. Un pretil (`decorado … pretil=si`) para los hechizos y deja pasar lo que se lanza.
- **Receptor de pulso** (17/12): lee el estado «vibra» venga de donde venga.
- **Mecanismos que se entienden por su física** (25/12, Pablo: «Rediseñalos y montalos en el bosque y goundmunde»; montado, sin jugar): lo que se empuja es redondo y encaja en un hueco redondo; lo que pesa cuelga de un marco; el agua es agua. Nada de rótulos, placas de color ni formas provisionales.
- **Cerrojos de Gondemunde** (25/12, Pablo: «el enfoque es correcto pero podemos complicarlo más»; de prueba, sin validar): la puerta enseña qué la cierra con barras que la cruzan, cada una cede por su física (pez con fuego, cuenco con agua) y tienen que estar sueltas a la vez. Un solo hechizo repetido no debe bastar. Nivel `GondCerrojos`, fuera de la ruta. Tras la primera partida (25/12): la pieza enseña el avance antes de ceder (barra a medias) y contesta aunque el golpe no sirva.

## 5. Combate y enemigos

- **Defensa = guardia** (8/12), con el objeto **Brazal del Resguardo** (9/12), que se gana en la cabaña del guardabosques (20/12). Pose de guardia con el brazo izquierdo adelante (10/12).
- **Gemas del Brazal** (21/12): cada elemento necesita su gema, que es el contenedor de la esencia; se incrustan hasta 4. Primero fuego, agua y tierra. El total de gemas (8 a 12) está sin decidir. La gema central es **nacarada y sutil**, con un tinte suave de la esencia activa y sin el elemento animado dentro (22/12).
- **Los enemigos salen al encuentro** y se ven antes de pelear, salvo emboscadas y jefes (11/12).
- **Arqueros**: solo disparan si están en pantalla (17/12).
- **Sima**: caer quita un daño pequeño y te devuelve al borde. Un foso −1 con fondo no hace daño (17/12).
- **Alturas**: a +1 se sube con rampa o con hechizo, no saltando (11/12).
- **Choques** (21/12, montado y sin jugar): lo que sale despedido empuja lo que toca. Un enemigo lanzado golpea a otro (hasta 8 de daño a cada uno) y mueve la roca pequeña; la mediana, solo con un empujón muy fuerte. La explosión aparta las rocas una casilla. Lo lanzado con G choca con muros y puertas cerradas y cae delante. La roca empujada andando al agua se hunde y vuelve a su casilla. El bloque de piedra solo se mueve con las manos o con tierra, como antes. La flecha de tierra que empuja rocas espera: la tierra llega tras Gondemunde.
- **Física en el juego** (22/12, Pablo: «Prepara el sistema de fisicas para ser usado en el juego, no solo en laboratorios»; montado y sin jugar): el barril golpeado (F, un enemigo lanzado o el jabalí) rueda hasta 8 casillas; encendido, explota al chocar; si se pierde o se abandona, vuelve a su sitio. El jabalí aparta enemigos al embestir y la explosión le daña la barda. Barriles, enemigos y jabalí pesan en placas, platos y cestas; la jugadora no. Barriles en seis sitios de combate de la ruta. Tres puzles de barriles montados en el Bosque 02 (Pablo, 22/12: «Monta puzzles integrando la fisica»; sin jugar): la corredoira de la pólvora (cat10), el claro de los tocones (cat13) y la poza (cat5); se prueban con `tools/probar_puzles_fisica.cmd`. Los siguientes pasan antes por el laboratorio (`docs/conceptos/fisica_ruta`).
- **Rampas, terrazas y caídas** (22/12, Pablo: «Prepara tambien el proyecto para admitir caidas por desnivel y un sistema de fisicas a varios niveles»; montado y sin jugar): se escriben en el mapa (`; desnivel`, `; rampa`). Lo pesado baja solo por la cuesta y solo la roca pequeña se sube empujando. Un enemigo tirado por un borde pierde 10 por nivel y queda aturdido; la jugadora, nada en un nivel, 8 por nivel desde el segundo y nunca muere de eso. Los hechizos siguen el suelo un nivel arriba o abajo. Siete puzles en PtCuestas (`docs/conceptos/cuestas`); los siete están en la ruta (Pablo, 22/12: «Sí, los dos» y «mete el resto de salas despues»; sin jugar): El vallecito en el Bosque 01; La cornisa, Desde arriba y El contrapeso en el Bosque 02; El calzo, Lo que pesa no sube y La hondonada en el Bosque 03. Se juegan con `tools/probar_cuestas_bosques.cmd`. Para **ruinas y Gondemunde** (22/12, Pablo: «vamos a aprovechar el bioma ruinas y gondemunde para añadir ese concepto»), otros cinco (`docs/conceptos/cuestas_ruinas`), en el nivel `GondLadera` («La ladera»): se entra por el portillo del murete del este, junto a la casa del barquero (E). Sueltos, en PtCuestasRuinas. Lo que cae de arriba no lo para un escudo.
- **Golpe F**: hoy no tiene uso; hay que buscarle uno o una alternativa (11/12).
- **Gólem**: su combate está por definir (el clip de ataque se descarta).
- **Goblin asesino** (26/12, según la lámina de Pablo; montado, sin jugar): modelo y dos dagas hechos por script de Blender (`herramientas/blender/asesino`). Es el único goblin de Sumicio sin el repintado común: sus colores son los de la lámina. Se le ve al darle la luz o al atacar, como antes.
- **Avisos de ataque**: estilo «tinta», lo parable en naranja (11/12).

## 6. Arte y técnica

- El juego se queda en **Godot** (1/11).
- **Colisiones sin rejilla** (17/12): cada cosa choca con su modelo; la franja anti-colarse solo en lo que cierra un paso de puzle.
- **Borde de la masa del bosque** (20/12): se marca con un seto continuo de poco detalle y una orla de matas y helechos, con el frente en la línea donde para la jugadora. Nada de rocas grises claras para cerrar. Está en prueba, falta jugarlo.
- **Dirección del bosque** (21-22/12): copas, sombras y suelo según el concepto de la Fraga, en todos los bosques y en la cabaña. **Las ruinas se quedan como estaban.** Se sigue iterando: estética de cuento que contraste con las partes oscuras de la historia.
- **Árboles por distancia, modo Rápido** de serie en los bosques (17/12).
- Assets **sin deformar** (2/12) y **sin decimar** (5/12).
- Libro verde (el más reciente) por defecto en todo (10/12).
- Licencias de créditos: todas adquiridas con normalidad (11/12). Hay que citar a Leonardo Calvo (CC BY 4.0).
- **Volumen de los sonidos** (22/12): en partida mandan los dB del catálogo (`nucleo/sfx.gd`, `nucleo/sfx_3d.gd`), con el mismo refuerzo de cerca para todos (`nucleo/voz_3d.gd`). Un reproductor 3D nuevo se crea con `Sfx.Voz3D`, no con `AudioStreamPlayer3D`.
- **Sala y puzle resueltos** (22/12, Pablo eligió la B): arpa y flauta. Una nota por enemigo vencido, la melodía con el último de la sala o del grupo y después se abre la reja; los puzles, la versión corta. Un enemigo suelto conserva las cuerdas del 6/12.
- **Sonidos grabados, no por código** (22/12, lámina contestada): trinos «trino que cae», voz «frase corta de actriz», tinta máxima y brasero de la linde con kalimba, arco «madera y aire», aviso con el cuerpo «tela que se tensa», secado «soplo suave», reja «hierro que cae»; aprobados también toque de reacción, aturdido, daño, empujón, consumido por el fuego, golpe sordo y hoja de madera. Se quedan como estaban el chorro de la tinaja y la bisagra del cofre.
- **Diálogos sin voces** (22/12): de momento, murmullo sutil y cuadros de texto; nada de voces habladas, porque complican el proyecto. Los murmullos de Tipi y Collo están hechos por código: falta que Pablo los escuche.
- **Recoger tinta** (22/12): no suena en cada gota; un sonido de recoger muy sutil, una vez por tanda.
- **Código en capas** (22/12, «Sí, júntala»): puzles, maqueta y enemigos se editan en sus capas (`escenas/puzle/`, `presentacion/maqueta/`, `enemigos/combate/`), no en el archivo de siempre. El juego no usa nada de `laboratorios/` ni de `herramientas/`: lo vigila `prueba_capas`. Mapa en `ARQUITECTURA.md`.
- **Ruina moura abandonada** (25/12, Pablo: «hay un exceso de assets»; montado, sin jugar): por sala, un resto grande, una luz y maleza; como mucho, un resto doméstico. Se cambia en `VESTIDO`, de `herramientas/montar_gondemunde.py`.

## 7. Interfaz

- **Dos pantallas** (20/12): el **libro verde** es solo lo que tiene sentido como anotación: Glifos, Misiones, Mapa, Bestiario y Diario, con sus cintas. **Lo que llevas** (Bolsa y Equipo: atuendos y Brazal del Resguardo) sale del libro a una pantalla propia con dos pestañas, Bolsa | Equipo, en el estilo oscuro del concepto de Equipo de Pablo. La I la abre.
- **Mapa** (22/12, aceptado por Pablo): dibujo natural, a tinta y acuarela sobre la hoja del libro, no cuadros. Lo enseña Marimanta con su encargo y desde entonces vale para todos los niveles; antes no se apunta nada (salvo en las ruinas de interior, que van libres desde el 3/12).
- La página de Equipo es la versión de Pablo (la oscura a pantalla completa), no la metida en el libro (20/12).

---

## Ya no vale

| Antes | Ahora | Desde |
|---|---|---|
| Posición sin runa («la propone Claude», 11/12) | Ingwaz (ᛜ), el rombo | 26/12 |
| El rombo (ᛜ) es la Barrera | El rombo es Posición; la Barrera, retirada, no tiene runa ni trazo | 26/12 |
| Catálogo: Hielo = Hagalaz, Tierra = Mannaz, Veneno = Wunjo | Hielo = Naudiz, Tierra = Ehwaz, Veneno = Hagalaz; Mannaz y Wunjo sin uso | 26/12 |
| Vuelve se dibuja con un «<» provisional; Jera también es Naturaleza y Dagaz también Luz | Vuelve = Jera de dos ganchos; Naturaleza y Luz sin runa propia | 26/12 |
| Bosque 02 → Monte Sumicio → Bosque 03 → Canouro | Bosque 02 → puesto de Leonardo → Canouro → Monte Sumicio (storyboard) | 22/12 |
| La fanfarria (o una gota) en cada gota de tinta | Un sonido de recoger muy sutil por tanda | 22/12 |
| Tinta máxima: brillo cristalino, solo con animación (6/12); trinos y secado, los de siempre (6/12) | Kalimba que sube; trino grabado; soplo suave | 22/12 |
| Abajo solo dice su nombre la página elegida | El nombre en las tres páginas | 22/12 |
| La runa nueva la escribe sola el cofre legendario | La dibuja la jugadora; con E se escribe sola | 22/12 |
| Un trazo torcido acorta la duración del hechizo (`QUALITY_MIN` 0,6) | La calidad del trazo no resta nada | 21/12 |
| Brazal del Resguardo en el cofre de la sala del rostro de la cueva, con la prueba de la guardia dentro | Brazal en la cabaña del guardabosques, antes del Canouro | 20/12 |
| El Muro se gana en el primer tercio del Bosque 01 (piedra del muro) | El Muro se gana en la Cueva de Terra Fina, antes del Xigantón | 20/12 |
| La demo acaba al vencer al Canouro; ruinas fuera de la ruta | La demo sigue por Ruinas 01 (Gondemunde) y Ruinas 02 y acaba en el tránsito al pantano | 20/12 |
| La tierra se da en las ruinas fuera de la ruta; la demo es fuego y tierra | Tierra al acabar Ruinas 01, dentro de la ruta; hasta el Canouro solo fuego | 20/12 |
| El agua, en la quinta celda de la cárcel de Gondemunde; Marimanta solo da tinta | El agua se gana en Monte Sumicio, después del Canouro | 22/12 |
| Copias en el Pantano_01 dentro de la demo (propuesta) | Copias y Vuelve fuera de la demo | 20/12 |
| La bolsa y los atuendos como secciones del libro (2/12: «que para el menú sea el libro») | El libro solo para anotaciones; Bolsa y Equipo en una pantalla propia | 20/12 |
| Equipo metido en el libro, en pergamino (propuesta de Claude del 20/12) | La página oscura a pantalla completa del concepto de Pablo | 20/12 |
| La balanza del carcelero en la Prisión Moura | Descartada; en su sitio, un puzle de agua («El paso inundado», por validar) | 22/12 |
| La ruta trae el sello de agua desde la cueva | El agua se gana en Monte Sumicio, después del Canouro | 19/12 y 22/12 |
| Puzles de agua en el Bosque 03 (puente de zarcillos, muíño seco, leñera) | Bosque 03 sin puzles de agua | 19/12 |
| Puente = suelo + tierra en cualquier hueco, también sobre agua (mapa conceptual, 28/11) | El camino de tierra solo sobre el vacío; en el agua se hunde | 19/12 |
| Haz de 2 a 4 casillas según las ᛁ; haz sostenido que crece hasta 10 | Haz fijo de 4; las ᛁ y el sostén dan calor, no alcance | 18/12 |
| Flecha y haz llegan las dos a 6 casillas | Flecha 4 (+1 por flecha, tope 8); haz 4 | 18/12 |
| Rebote: tramos de unas 3 casillas, tope de vuelo 6 | Con la flecha de 4, los tramos de rebote son unos 5 (repasar los puzles de rebote) | 18/12 |
| «La fila que se apaga» con 8 antorchas y haz sostenido (MS-465) | Ya no se puede resolver; la sustituye la lámina 1 de la tanda haz_y_flecha | 18/12 |
| Púas de tierra que no atraviesan enemigos (regla del 21/11) | Las púas atraviesan y empujan toda la fila | 18/12 |
| Canouros en el Bosque 02 | Canouro solo en su cueva; jabalíes en el Bosque 02 | 18/12 |
| Cabaña del guardabosques como lugar aparte; pelea con el Canouro fuera de la cabaña (hoja ZONAS) | Cabaña dentro del Bosque 03; el nivel acaba dentro; la pelea es en la cueva | 18-19/12 |
| Jabalíes de madera y limos en el Bosque 03 | Ningún enemigo en la primera visita: tensión y notas por el camino | 24/12 |
| Goblins asesinos en el Bosque 03 (hoja ZONAS) | Jabalíes de madera y limos de agua y de tierra | 19/12 |
| Notas del biosbardo dentro de un cofre al encender el farol | Nota en un nido, se lee con E | 19/12 |
| «[E] Volver a la Fraga» en Monte Sumicio | Se vuelve bajando el camino al Bosque 02 | 19/12 |
| Tope de 7 glifos conocidos en la ruta (17/12) | Sin tope de glifos conocidos; 6 como máximo por hechizo | 22/12 |
| Capacidad de la ruta provisional | 7 glifos, decidido | 17/12 |
| El tercer hueco de glifo como recompensa del Bosque 01 | Lo da el Elemental del bosque en la cueva | 17/12 |
| Colisiones por rejilla (franja anti-colarse en todo) | Cada cosa con su modelo | 17/12 |
| Fuego amigo | Apagado | 17/12 |
| Ruta del 11/12 (nivel TerraFina de inicio, demo que acaba en Sumicio y Guardabosques) | Ruta del 16/12, que acaba en el Canouro | 16/12 |
| Jefe «Elemental del bosque» | Xigantón (Pablo, 19/12: «el xiganton (antiguo elemental del bosque)») | 19/12 |
| Un solo glifo «línea» | Dos glifos: Haz y Muro | 10/12 |
| Barrera (glifo y cofres que la daban) | Retirada; en su lugar, la guardia con el Brazal | 8/12 |
| Subir a +1 de un salto | Rampa o hechizo | 11/12 |
| Cámara que gira de 90° en 90° (GDD del 2/11) | Cámara fija | 4/11 |
| Seis elementos en el juego (GDD del 2/11) | Demo con fuego; agua tras el Canouro y tierra tras Ruinas 01 | 18/11, 19/12 y 20/12 |
| Primer libro de 6 glifos (27/10) | 7 glifos | 17/12 |
| Gema central del Brazal con el elemento en movimiento dentro (21/12) | Gemas nacaradas sutiles, sin animación; esencias y escudos iguales | 22/12 |
| La casa del aljibero con un vaso de medida justa (22/12) | El cubo del contrapeso | 23/12 |
| Tres tinajas en el lagar (22/12) | Dos cubas llenas que vuelcan | 23/12 |

El 19/12 se borraron 29 documentos superados, entre ellos los cinco de rutas y kits viejos, los pilotos de arte intermedios, la migración a Unreal y los planes y encargos de octubre. La lista está en la entrada del diario de ese día; siguen en el historial de git. El GDD (`GDD.md`) es del 2/11: vale para la visión, no para los números. Sobre el agua sale la misma losa y se desvanece (veredicto de F1, 19/12); las rocas empujadas se hunden.
