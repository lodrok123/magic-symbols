# Propuesta: el tablero repartido por entregas (31/12/2026)

> **Qué es.** Una propuesta de Claude para la tarea I-9 del [plan de la demo](PLAN_DEMO_2026-12-29.md): a qué entrega va cada tarjeta de «Para probar (playtest)», «Para revisar» y «Por hacer». Pablo corrige lo que no cuadre.
> **Qué no es.** No está decidido y **no se ha movido ni tocado ninguna tarjeta**. Las listas «Decide Pablo» y «En curso» no entran («En curso» está vacía).
> Hecha leyendo las tarjetas, el plan, la ruta y las decisiones, con el tablero tal como estaba el 31/12. No se ha jugado nada para hacerla.

## 1. Resumen

Son 263 tarjetas y todas tienen propuesta. En 35 la entrega es dudosa.

| Entrega | Para probar | Para revisar | Por hacer | Total |
|---|---|---|---|---|
| Entrega I. Estabilización y medición | 3 | 2 | 37 | 42 |
| Entrega II. Cueva de Terra Fina | 26 | 9 | 9 | 44 |
| Entrega III. Bosque 01 | 30 | 7 | 9 | 46 |
| Entrega IV. Bosque 02 | 11 | 6 | 11 | 28 |
| Entrega V. Leonardo y Canouro | 9 | 1 | 13 | 23 |
| Entrega VI. Monte Sumicio y el agua | 6 | 0 | 5 | 11 |
| Entrega VII. Gondemunde | 18 | 9 | 7 | 34 |
| Entrega VIII. Pulido y versión candidata | 12 | 6 | 6 | 24 |
| Después de la demo | 5 | 1 | 5 | 11 |
| **Total** | **120** | **41** | **102** | **263** |

**Cómo se ha repartido:**

- Una tarjeta va a la entrega del nivel donde se nota por primera vez. Si toca varios niveles, a la primera entrega que la necesita.
- Lo que arregla fallos de todo el juego, pruebas o herramientas, y lo que mide, va a la I.
- Aprender a dibujar, el libro y el manejo básico del combate van a la II, porque se estrenan en la cueva.
- Menús, sonido general, animación de la jugadora y tirones por optimizar van a la VIII.
- El signo **?** delante del motivo indica que la entrega es dudosa.

## 2. Lo que Pablo tiene que mirar

### Dudas que cambian el reparto

1. **¿Terra Fina entra en la demo?** El plan pone el tutorial de los Gatipedros en la Entrega II, dentro de TerraFina, pero ese nivel está fuera de la ruta y la cueva no tiene salida hacia él. De eso dependen MS-1130, MS-1131 y MS-1127. Propuesta: Entrega II, como dice el plan.
2. **Las salas de tierra (MS-741 a MS-745).** Son diez salas de prueba, y la tierra se gana casi al final, en la cima de la Torre de Hedra. Propuesta: Entrega VII, para elegir de ahí las primeras aplicaciones de tierra. Lo que no se elija pasa a «Después de la demo».
3. **Tres cosas apagadas que no salen en la tabla de interruptores del plan (§2).** Son los glifos sueltos (MS-1020), el haz que gira hacia el ratón (MS-1132) y las ascuas y el charco (MS-757). Cada una necesita una entrega en la que se encienda o se descarte. Propuesta: el haz que gira, en la II; las otras dos, en la III.
4. **La música de exploración (MS-69) no aparece en el plan.** Propuesta: Entrega VIII. Si se quiere en la primera ronda de playtest, tiene que adelantarse a la VI.
5. **Las tres reglas de física y química que faltan (MS-875).** Pablo las aprobó el 22/12, pero el plan no las nombra y cambian puzles de toda la ruta. Propuesta: Entrega III, para que estén antes de rehacer el Bosque 02. MS-879, la revisión de la que salieron, va a la IV.

### Dudas menores

- **Primera ronda de playtest (MS-860 y MS-861).** Es un hito entre la VI y la VII, sin entrega propia. Van a la VI. El ensayo general (MS-852) va a la VIII, aunque el plan antiguo lo ponía antes de la ronda.
- **Druida (MS-1053 y MS-1054).** Ningún nivel de la ruta lo lleva. Van a la IV, con el chamán; si no entra, pasan a «Después de la demo». El veneno lo pone hoy el druida, así que MS-199 depende de lo mismo.
- **Salas de combate sueltas (MS-371, MS-372, MS-373, MS-375 y MS-409).** No están en la ruta. Van a la entrega donde podrían usarse: la de limos, a la II; las de goblins, a la III.
- **Reparto de enemigos (MS-1101).** El plan lo pone en la II, pero la propuesta habla de todos los niveles.
- **Láminas de varios niveles (MS-786 y MS-444).** Van a la primera entrega en la que queda algo por decidir.
- **Bosque 02 (MS-747 y MS-799).** Falta decidir si el prototipo sirve de base para el oficial y si vuelve el muíño, que se quitó por ser de agua.
- **Mecanismos nuevos (MS-998).** Están en los bosques y en Gondemunde. Van a la VII, donde hay más.
- **Raíces y arbustos (MS-776 y MS-878).** Se notan ya con el Xigantón, pero casi todo está en los bosques. Van a la III.
- **Fuera de la demo, por confirmar:** once puzles de química (MS-734), ocho láminas para el haz (MS-795) y el repaso de la hoja maestra (MS-27).

### Parecen hechas

- **MS-1111** (hondero): la prueba pasa dos veces seguidas. El plan dice que solo falta que Pablo la cierre.
- **MS-1112** (pruebas de la ruta): el barrido da los trece niveles en verde desde el 30/12.
- **MS-1094** (texto de Carga) y **MS-1106** (errores al borrar un objeto resaltado): arregladas el 31/12, commits `76bd2635a` y `9b3d73e62`.
- **MS-1117** (largo del haz): Pablo eligió 2 casillas el 29/12 y está encendido.
- **MS-793** (decisiones en una página): el documento existe y se usa. Lo que no cuadra con el código está en MS-1059.
- **MS-57** (VFX que faltan): están en el código. Solo queda mirar si los estratos de tierra casan con los pedruscos.
- **MS-874** (muralla de Sumicio): arreglada el 22/12. Falta recorrerla desde una partida nueva.
- **MS-835** y **MS-873** (cargas al viajar): no se han repetido entre el 28 y el 30/12. En MS-873 queda por decidir un tope de espera.

### Repetidas, se pueden juntar

- **El plan viejo por hitos** (MS-868, MS-869, MS-821, MS-825, MS-830, MS-872, MS-834, MS-852, MS-860 y MS-876) cubre lo mismo que las ocho entregas. Antes de cerrarlas hay que pasar al plan nuevo lo que solo digan ellas.
- **MS-863 y MS-865:** las dos piden bosques oficiales en la ruta. En MS-865 solo falta ya el Bosque 02.
- **MS-1086, MS-1087 y MS-1109:** la IA, los escudos y el daño se juegan juntos en MS-1128. Sus salas siguen sirviendo para comparar.
- **MS-1004 y MS-1068:** comparten las colisiones invisibles de la ruta.
- **MS-825, MS-826 y MS-827:** los enganches del Bosque 01.
- **MS-803 y MS-882:** los lugares únicos del bosque. **MS-776 y MS-878:** raíces y arbustos.

### Superadas en parte por algo posterior

- **MS-815 y MS-739:** ponen el Brazal en la cabaña. Desde el 31/12 está decidido que se gana tras vencer al Canouro.
- **MS-814:** el trazo y el cofre de Carga ya están. Queda un uso contra el Canouro.
- **MS-774:** da el muro en el Bosque 01. Desde el 20/12 se gana en la cueva.
- **MS-1101:** es anterior a la decisión del 30/12 de dejar la cueva solo con limos.
- **MS-409:** nació con goblins más rápidos. Desde el 30/12 el guerrero no corre y lleva escudo siempre.
- **MS-795:** sus ocho láminas cuentan con el haz de 4 casillas. Hoy mide 2.
- **MS-1081:** habla de 60 cofres. El recuento del 30/12 da 64.
- **MS-1102 (lámina 2) y MS-1103 (lámina 1):** sobran, porque Las dos tomas ya está rehecha y aceptada. En **MS-1123** queda solo Las tres pilas.
- **MS-788:** «Las raíces de dos» ya está montada y validada. **MS-778:** sobra el vaso del aljibero, descartado el 23/12.
- **MS-782, MS-725 y MS-995:** los puzles de la Torre de Hedra están aceptados desde el 29/12. Queda el resto de Gondemunde.
- **MS-723 y MS-732:** la propuesta de MS-1114, sin contestar, quitaría del Bosque 02 «Desde arriba», «La corredoira de la pólvora» y «El claro de los tocones». Conviene contestarla antes de jugarlas.

## 3. Las tablas

En la columna «Lista», **Probar** es «Para probar (playtest)», **Revisar** es «Para revisar» y **Hacer** es «Por hacer».

### Entrega I. Estabilización, medición y decisiones

| Tarjeta | Título corto | Lista | Motivo |
|---|---|---|---|
| MS-740 | Hechizos sin colisiones fantasma | Probar | Arreglo general, para todos los niveles |
| MS-1117 | Haz con menos alcance: 2, 3 o 4 casillas | Probar | Decisión de esta entrega. Parece hecha |
| MS-1118 | Ramas unidas: jugar la copia con los guiones en capas | Probar | Confirma que la unión no rompió nada |
| MS-793 | Decisiones vigentes en una sola página | Revisar | Parece hecha |
| MS-1119 | Plan de acción de la demo: ocho entregas | Revisar | Es el plan que ordena todo lo demás |
| MS-868 | Plan de la entrega pulida (22/12) | Hacer | Repetida: lo sustituye el plan de ocho entregas |
| MS-885 | Pruebas, rendimiento y fugas del juego integrado | Hacer | |
| MS-884 | Métricas de las acciones de Pablo al jugar | Hacer | Falta leer su próxima partida |
| MS-873 | La carga de Monte Sumicio se atasca a veces | Hacer | Ya no se repite. Queda el tope de espera |
| MS-869 | Hito 0: base, hilo de la ruta y build de ensayo | Hacer | Repetida con esta entrega |
| MS-1089 | Pruebas del Canouro: una pisa el autoguardado | Hacer | Una prueba escribe en la partida real |
| MS-1004 | Muros invisibles de los doce destinos | Hacer | Se cruza con MS-1068 |
| MS-818 | Coste de las cinco salas nuevas de cuestas | Hacer | Es una medida |
| MS-824 | Sellos, libro y logros suenan en la esquina del mapa | Hacer | Fallo de todo el juego |
| MS-835 | La precarga del nivel siguiente falla a veces | Hacer | No se repite. Causa sin encontrar |
| MS-840 | Reja con un barril dentro: abrir y volver a cerrar | Hacer | Fallo de puzles físicos |
| MS-841 | La mecha del barril pequeño dura la mitad | Hacer | Un ajuste de sensación cambia una regla |
| MS-843 | Primer haz de la partida: confirmar el tirón | Hacer | Es una medida |
| MS-854 | `output/` se importa y la capucha lee de ahí | Hacer | Borrar esa carpeta rompería la capucha |
| MS-855 | La prueba de la ruta no ve puertas cerradas | Hacer | Falta comprobar que no se llega antes de tiempo |
| MS-856 | Repetir la medición de tirones de la ruta | Hacer | Es una medida |
| MS-857 | Química del entorno: volver a medir la matriz | Hacer | Es una medida |
| MS-858 | Registro: qué rompió un muro y uso de palancas | Hacer | Completa las métricas |
| MS-859 | Medir el dibujo nuevo con la primera partida | Hacer | Sale de la partida de referencia |
| MS-866 | Que las brasas no se salten puzles en la ruta | Hacer | Comprobación de la cueva y los tres bosques |
| MS-1024 | Guardar la medición de combinaciones como prueba | Hacer | |
| MS-1065 | Fallos que señalan las pruebas: hechizos | Hacer | |
| MS-1067 | Fallos que señalan las pruebas: enemigos | Hacer | |
| MS-1068 | Fallos que señalan las pruebas: niveles y colisiones | Hacer | Se cruza con MS-1004 |
| MS-1069 | Fallos de herramientas y laboratorios | Hacer | Una parte se arregló el 31/12 |
| MS-1070 | Pruebas en rojo que quedan | Hacer | |
| MS-1071 | Visto de paso en la limpieza | Hacer | Los dos comandos de la ruta se arreglaron el 31/12 |
| MS-1096 | Una prueba cuenta las flechas de la ráfaga anterior | Hacer | |
| MS-1098 | Papeles que no cuadran con el juego | Hacer | |
| MS-1100 | Dos pruebas rápidas en rojo | Hacer | Queda la foto de recetas del muro |
| MS-1106 | Errores al borrar un objeto resaltado | Hacer | Parece hecha |
| MS-1108 | Los animales no patrullan en su prueba | Hacer | |
| MS-1111 | Hondero: falla el punto 10 de su prueba | Hacer | Parece hecha |
| MS-1112 | Pruebas de la ruta hasta el Canouro en rojo | Hacer | Parece hecha |
| MS-1115 | Cinco errores de escritura en plantillas | Hacer | |
| MS-1121 | La pasarela de raíces no arde en su comprobación | Hacer | El fallo es del banco de pruebas, no del juego |
| MS-1136 | Al apuntar no entra en el modo de lanzar | Hacer | |

### Entrega II. Cueva de Terra Fina

| Tarjeta | Título corto | Lista | Motivo |
|---|---|---|---|
| MS-862 | Chuleta por categorías y una sola forma por hechizo | Probar | El libro se estrena aquí |
| MS-1046 | Gatipedro: lo que no sale como en las láminas | Probar | Va con el tutorial de los Gatipedros |
| MS-1075 | Al Xigantón no se le puede empujar | Probar | |
| MS-1080 | El hueco de glifo es el premio del Xigantón | Probar | |
| MS-728 | Dibujar hechizos: las tres tandas del 21/12 | Probar | Aquí se aprende a dibujar |
| MS-738 | Que la forma del hechizo cambie lo que pasa | Probar | Todo sale con fuego, desde la cueva |
| MS-746 | Xigantón: presentación, arena y tercer hueco | Probar | |
| MS-762 | Nombres de hechizo y cambiarlos en el libro | Probar | |
| MS-368 | Un solo corte del lanzamiento | Probar | Manejo básico |
| MS-371 | Sala de limos entre columnas, pasable con fuego | Probar | **?** La cueva es solo de limos, pero la sala no está en la ruta |
| MS-378 | Muro que avanza: línea vertical y flecha | Probar | Los dos glifos se tienen ya en la cueva |
| MS-383 | Identidad de la cueva: el pasadizo enterrado | Probar | |
| MS-385 | Cofre legendario: ajustes de la ceremonia | Probar | El primero es el del Muro |
| MS-403 | Las teclas 1, 2 y 3 cambian de página | Probar | |
| MS-414 | Tinta en dos gotas y savia más generosa | Probar | Se nota en los primeros combates |
| MS-417 | Sensación, tanda 2: claridad | Probar | Avisos de «no puedes» y rechazos del libro |
| MS-419 | Carga en la mano mientras apuntas | Probar | |
| MS-425 | Toque básico de fuego y agua sin glifos | Probar | |
| MS-432 | Casteo con el libro: cada hechizo con su gesto | Probar | |
| MS-433 | Escena completa de la cueva | Probar | |
| MS-770 | Luz de cueva y bosque, suelo, sonido y golpes | Probar | La cueva es el primer sitio donde se compara |
| MS-1006 | Sensación al lanzar | Probar | |
| MS-1109 | Balance del combate R1 a R6: sala de prueba | Probar | Incluye el aviso del Xigantón. Va con MS-1128 |
| MS-1124 | Copia de la cueva con la piedra al tono de la roca | Probar | |
| MS-1130 | Terra Fina: plaza y Casa de Mid | Probar | **?** TerraFina está hoy fuera de la ruta |
| MS-1132 | El haz mantenido gira hacia el ratón | Probar | **?** Apagado. Si se enciende, hay que repasar puzles |
| MS-1127 | Tutorial de los Gatipedros: cuatro conceptos | Revisar | |
| MS-783 | Dibujo del libro: tres cambios por decidir | Revisar | Primero se juega MS-728 |
| MS-788 | Tanda de puzles del Muro para la cueva | Revisar | «Las raíces de dos» ya está montada |
| MS-792 | Cada glifo se dibuja como su runa | Revisar | |
| MS-801 | Cueva: seis piezas de Meshy en el vestido | Revisar | |
| MS-441 | Grimorio articulado: el libro del cinto se abre | Revisar | |
| MS-805 | Flecha de fuego: núcleo naranja | Revisar | |
| MS-1101 | Reparto de enemigos por la ruta | Revisar | **?** El plan lo pone aquí, pero habla de todos los niveles |
| MS-1131 | Hoja de hogar de Meshy: nueve piezas y la cama | Revisar | **?** Depende de MS-1130 |
| MS-821 | Hito 1: Cueva de Terra Fina | Hacer | Repetida con esta entrega |
| MS-822 | Vagoneta: cambiar el botón de magia por la palanca | Hacer | El mapa sigue con el botón |
| MS-823 | La cueva suena a bosque con pájaros | Hacer | |
| MS-844 | Xigantón: tirones al lanzar y cuando ataca | Hacer | |
| MS-847 | Cueva: un parón de 414 ms y picos en dos sitios | Hacer | |
| MS-62 | Fuentes de luz de la cueva | Hacer | |
| MS-63 | Musgo sobre las rocas y piezas de la cueva | Hacer | |
| MS-74 | Tutorial mínimo de dibujar el primer sello | Hacer | |
| MS-1036 | El dibujo «a tu manera» no está en git | Hacer | Hay que buscarlo en el sobremesa |

### Entrega III. Bosque 01

| Tarjeta | Título corto | Lista | Motivo |
|---|---|---|---|
| MS-1020 | Sello con un solo glifo de apoyo | Probar | **?** Apagado en la ruta. Rebote y Pulso llegan aquí |
| MS-1120 | Dos salas rehechas para el haz de 2 casillas | Probar | |
| MS-729 | La antorcha de los dos rebotes pide reescribir | Probar | |
| MS-733 | Tus runas fuera del libro | Probar | Se prueba junto al cofre de Rebote |
| MS-735 | Melodía de sala y puzle resueltos | Probar | Aquí hay dos salas con reja para oírla |
| MS-736 | Barriles que ruedan, choques y jabalí | Probar | Los primeros barriles de combate están aquí |
| MS-739 | Ruta solo con fuego: puzles sustituidos | Probar | Lo del Brazal ya no vale |
| MS-752 | Arqueros: solo disparan si están en pantalla | Probar | Los goblins se estrenan aquí |
| MS-755 | Goblins: se sacuden el fuego y se tambalean | Probar | |
| MS-757 | Ascuas y charco, antes de encenderlos | Probar | **?** Apagado y sin sitio en el plan |
| MS-765 | Arquero: nueva postura de reposo | Probar | |
| MS-766 | Alturas: subir solo con rampa o hechizo | Probar | La primera cuesta es El vallecito |
| MS-372 | Sala de arqueros a cubierto, más compacta | Probar | **?** Candidata, fuera de la ruta |
| MS-373 | Emboscada de goblins, más pequeña | Probar | **?** Candidata, fuera de la ruta |
| MS-375 | Sala de guerreros y tirador, con resina y barriles | Probar | **?** Candidata, fuera de la ruta |
| MS-384 | Recogibles nuevos: resina, ramas, bejín y otros | Probar | Casi todos son de bosque |
| MS-325 | Agujas de pino que salían como estrellas moradas | Probar | |
| MS-326 | Pétalos y hojas del aire: que no tapen la acción | Probar | |
| MS-409 | Jugar el combate nuevo: PtCombate2 | Probar | **?** Sala de prueba, superada en parte |
| MS-768 | Acabado de bosque V1 a V10 | Probar | |
| MS-769 | Acabado de bosque V11 a V15 | Probar | |
| MS-771 | Goblins neutros, limos débiles al fuego y huecos | Probar | |
| MS-773 | Estilo pintado de serie en los bosques | Probar | |
| MS-774 | Bosque 01: prototipo jugable | Probar | El muro ya no se gana aquí |
| MS-1039 | Dibujo descuidado: Posición, Tierra y Pulso | Probar | El Pulso llega en este bosque |
| MS-1085 | Loberno nuevo, desde la lámina | Probar | El primero de la ruta está aquí |
| MS-1041 | El libro anuncia lo que el hechizo no hace | Probar | Se nota al ganar Rebote |
| MS-1086 | IA de goblins, primera tanda | Probar | Va con MS-1128 |
| MS-1087 | Escudos: bloqueo de la bola y del chorro | Probar | Va con MS-1128 |
| MS-1128 | Combate con todo encendido | Probar | El plan prueba aquí a los goblins |
| MS-1015 | Goblin asesino nuevo, desde la lámina | Revisar | El mapa de este bosque lleva uno |
| MS-776 | Conceptos de raíces y arbustos | Revisar | **?** También se ven en la pelea del Xigantón |
| MS-786 | Los puzles flojos, rehechos: once láminas | Revisar | **?** Son de varios niveles. Lo primero, la mecha de zarza |
| MS-787 | Seto liso y orla verde en el borde del bosque | Revisar | |
| MS-798 | Flores y setas nuevas en la hierba | Revisar | |
| MS-320 | Combustión: carbón con brasas | Revisar | Se ve al quemar setos |
| MS-809 | Arena del camino deformada junto a la tierra | Revisar | |
| MS-878 | Raíces y arbustos: modelos nuevos | Hacer | **?** Sigue a MS-776 |
| MS-875 | Montar las cuatro reglas de física y química | Hacer | **?** Faltan tres y el plan no las nombra |
| MS-825 | Hito 2: Bosque 01 | Hacer | Repetida con esta entrega |
| MS-826 | La salida de la primera zona engancha | Hacer | |
| MS-827 | Doce sitios donde andando recto te paras | Hacer | |
| MS-828 | Contrafuego: se salta tirando al barril | Hacer | |
| MS-829 | Dar luz a la antorcha escondida | Hacer | |
| MS-475 | Los guerreros tardan unos 8 s en golpear | Hacer | Medirlo con la IA nueva |
| MS-833 | Lluvia: gotas como barras blancas | Hacer | Sale en los tres bosques |

### Entrega IV. Reconstrucción del Bosque 02

| Tarjeta | Título corto | Lista | Motivo |
|---|---|---|---|
| MS-723 | Salas de cuestas de los bosques | Probar | De las cuatro que quedan, tres son de aquí |
| MS-732 | Tres puzles de barriles | Probar | Contestar antes MS-1114 |
| MS-737 | Bosques 01 y 02 con el storyboard y el Biosbardo | Probar | El ritual del Biosbardo es de aquí |
| MS-747 | Bosque 02: primer prototipo jugable | Probar | **?** Falta decidir si sirve de base para el oficial |
| MS-756 | Golpe grande de la jugadora y el jabalí hocica | Probar | El jabalí es el enemigo de este bosque |
| MS-775 | Murmullo de Tipi y Collo | Probar | Aparecen aquí por primera vez |
| MS-1050 | Chamán de apoyo y druida | Probar | |
| MS-1088 | La tapadera al rojo | Probar | El escudo de metal se introduce aquí |
| MS-1099 | El goblin de la tapadera, con su cuerpo nuevo | Probar | |
| MS-1113 | Editor visual de salas de enemigos | Probar | Herramienta para montar estas salas |
| MS-1116 | El peso tras la ventana: sala suelta | Probar | |
| MS-784 | Un sitio por nivel que pida reescribir un hechizo | Revisar | El Bosque 01 ya tiene el suyo |
| MS-796 | El farol detrás de la ventana | Revisar | Puzle de Buscar |
| MS-799 | El muíño de la ribera, rehecho | Revisar | **?** Se quitó de la ruta por ser de agua |
| MS-803 | Lugares únicos del bosque, 1 a 9 | Revisar | |
| MS-443 | Paredes de altura: acabado C | Revisar | Aún no está en el juego. Aquí hay tres salas de cuestas |
| MS-444 | Conceptos 22 a 42, fuego y agua del bosque | Revisar | **?** Los de agua no caben antes de Sumicio |
| MS-882 | Lugares del bosque: lo que falta | Hacer | |
| MS-879 | Física, química y hechizos armonizados | Hacer | **?** Los bosques quedaron a medio medir |
| MS-816 | Cabeceras de mapa con los puzles viejos | Hacer | Importa si se regenera el mapa |
| MS-817 | Cuestas y caídas: lo que falta por comprobar | Hacer | |
| MS-830 | Hito 3: Bosque 02 y la noche del Biosbardo | Hacer | Repetida con esta entrega |
| MS-836 | Rellenar los huecos de los siete puzles quitados | Hacer | La mayoría de los que quedan son de aquí |
| MS-837 | Repasar puzles con la flecha de 4 casillas | Hacer | Queda el farol que se mueve |
| MS-863 | Cueva y Bosques 01 y 02 oficiales | Hacer | Repetida con MS-865, aunque más amplia |
| MS-865 | Cambiar los bosques provisionales de la ruta | Hacer | Solo falta el Bosque 02 |
| MS-1053 | Druida goblin: modelo propio | Hacer | **?** Ningún nivel de la ruta lleva druida |
| MS-1054 | Druida en el generador y en las salas | Hacer | **?** Lo mismo |

### Entrega V. Leonardo y Canouro

| Tarjeta | Título corto | Lista | Motivo |
|---|---|---|---|
| MS-1082 | Canouro a 1,9 | Probar | |
| MS-1083 | Canouro: mordisco y cojera | Probar | |
| MS-1084 | Canouro: animación de combate pulida | Probar | |
| MS-992 | Glifo de Suelo: la casilla arde o queda mojada | Probar | El plan lo decide aquí |
| MS-994 | Jugar el aserradero: carros y balanza | Probar | |
| MS-989 | Escena de las vigas, con el Canouro de verdad | Probar | |
| MS-365 | Al cruzar un puente ya no se pisa agua | Probar | El puesto de Leonardo tiene un puente de ese tipo |
| MS-387 | Guardia: flecos | Probar | La guardia se enseña aquí |
| MS-434 | Pose de guardia con el Brazal a la vista | Probar | |
| MS-1093 | Suelo y Carga: salas para practicarlos | Revisar | Falta decidir si la Carga sigue en la demo |
| MS-874 | La muralla de Sumicio no se abre en partida nueva | Hacer | Arreglada. Se comprueba en la vuelta a la muralla |
| MS-872 | Hito 5: el Canouro y el amanecer | Hacer | Repetida con esta entrega |
| MS-997 | Casa de Leonardo: sus luces no alumbran | Hacer | |
| MS-988 | Grimorio y brazalete en un solo hallazgo | Hacer | |
| MS-990 | Hojas de Leonardo escritas a mano | Hacer | |
| MS-991 | Bosque 03 y cabaña: ambiente sombrío | Hacer | |
| MS-993 | Las tres salas de peso como en las láminas | Hacer | |
| MS-814 | Carga en la cabaña: cofre y trazo | Hacer | Queda un uso contra el Canouro |
| MS-815 | Mover el Brazal a la cabaña y el Muro a la cueva | Hacer | Superada en parte: el Brazal va tras el Canouro |
| MS-820 | El panel de misión tapa media pantalla | Hacer | Visto en las salas del Canouro |
| MS-50 | Canouro: esqueleto y voz propia | Hacer | |
| MS-864 | Cabaña del guardabosques: piezas que faltan | Hacer | |
| MS-1094 | El texto de Carga no dice lo que hace el juego | Hacer | Parece hecha |

### Entrega VI. Monte Sumicio y el agua

| Tarjeta | Título corto | Lista | Motivo |
|---|---|---|---|
| MS-221 | Agua: dormir lo que está quieto | Probar | El agua se gana aquí |
| MS-199 | El agua lava el veneno y la baba | Probar | **?** El veneno lo pone el druida, que no está en la ruta |
| MS-760 | Monte Sumicio ampliado | Probar | |
| MS-761 | Monte Sumicio: fase 1 del pueblo | Probar | |
| MS-539 | Torre Verde por dentro | Probar | |
| MS-437 | Monte Sumicio: arreglos A1 a A6 | Probar | |
| MS-834 | Hito 6: la muralla y Monte Sumicio | Hacer | Repetida con esta entrega |
| MS-860 | Hito 8: la ronda | Hacer | **?** La ronda va justo después de esta entrega |
| MS-861 | Material de la ronda | Hacer | **?** Tiene que estar listo al acabar esta entrega |
| MS-54 | Dar a agua y tierra un papel propio en combate | Hacer | Va con el balance del agua frente al fuego |
| MS-28 | Mapa conceptual: recompensas de cada nivel | Hacer | Quedan los precios de la librera y la economía |

### Entrega VII. Gondemunde

| Tarjeta | Título corto | Lista | Motivo |
|---|---|---|---|
| MS-1123 | Las dos tomas y Las tres pilas | Probar | Queda jugar Las tres pilas |
| MS-1001 | Jugar los cerrojos nuevos | Probar | El plan los decide aquí |
| MS-999 | Mirar Gondemunde con menos decorado | Probar | |
| MS-998 | Jugar los mecanismos nuevos | Probar | **?** También están en los bosques |
| MS-995 | Cocinas, caldera, pasarela y tres atajos | Probar | Queda lo que no es la torre |
| MS-724 | Cinco puzles de pesos, rampas y caídas | Probar | Es La ladera. Ruinas 02 está aparcada |
| MS-725 | Las ocho casas, la Prisión Moura y la Torre | Probar | Queda lo que no es la torre |
| MS-726 | Química del agua: siete piezas nuevas | Probar | Hasta tener agua se nota poco |
| MS-741 | Tierra: la losa que te lleva sobre la sima | Probar | **?** Candidata para las primeras aplicaciones de tierra |
| MS-742 | Tierra: la tierra hundida sube el agua | Probar | **?** Lo mismo |
| MS-743 | Tierra: la balanza y el ascensor | Probar | **?** Lo mismo |
| MS-744 | Tierra: la columna que cae de puente | Probar | **?** Lo mismo |
| MS-745 | Tierra: simas, piedra que encaja y muro que cae | Probar | **?** Lo mismo |
| MS-748 | El haz con agua y con tierra: cinco salas | Probar | |
| MS-753 | Sima: daño pequeño y vuelta al borde | Probar | Se nota en las pasarelas de tablas |
| MS-423 | Embudo, flotador y surcos con cerrojo | Probar | Los embudos están en la Torre de Hedra |
| MS-426 | Tierra sola: piedra que levita y te escuda | Probar | La tierra se gana aquí |
| MS-1097 | El cebo: sala de Suelo con un goblin | Probar | Está montada en la Prisión Moura |
| MS-1002 | Víbora hocicuda | Revisar | |
| MS-778 | Seis salas nuevas para Gondemunde | Revisar | |
| MS-781 | Puzles de agua: qué pulir | Revisar | Solo la parte de Gondemunde |
| MS-782 | Las diecinueve salas de Gondemunde | Revisar | Las de la torre ya están aceptadas |
| MS-785 | Runas gastadas en el suelo y los muros | Revisar | Se ven sobre todo aquí |
| MS-454 | Ruinas: musgo menos saturado y madera más oscura | Revisar | |
| MS-806 | Surco solo para el agua, fuego sin línea | Revisar | |
| MS-1102 | Tres puzles donde la distancia cuenta | Revisar | Quedan la 1 y la 3 |
| MS-1103 | Paredes que doblan el tiro | Revisar | Quedan la 2, la 3 y la 4 |
| MS-876 | Hito 9: Gondemunde dentro de la demo | Hacer | Repetida con esta entrega |
| MS-849 | Comprobaciones que faltan tras el playtest | Hacer | |
| MS-850 | Que ni la flecha ni el haz resuelvan casi todo | Hacer | Hay que volver a medir con el haz de 2 |
| MS-57 | VFX que faltan de los tres elementos | Hacer | Parece hecha. Queda mirar la tierra |
| MS-185 | Mojado, quemado y helado sobre las losas | Hacer | |
| MS-187 | Ruinas 01: piezas que faltan según el concepto | Hacer | La víbora ya existe |
| MS-1133 | El pozo vuelve seco al continuar la partida | Hacer | |

### Entrega VIII. Pulido integral y versión candidata

| Tarjeta | Título corto | Lista | Motivo |
|---|---|---|---|
| MS-1081 | Reparto de premios en los cofres de la ruta | Probar | Es la pasada de premios pendiente |
| MS-730 | Sonidos elegidos en la lámina, en combate | Probar | Mezcla de sonido |
| MS-749 | Animación de salto de la jugadora | Probar | |
| MS-750 | Abrir el modo de apuntar sin tirón | Probar | |
| MS-758 | Frenadas, medias vueltas y arranques | Probar | |
| MS-759 | Pisadas por pie, zancada y apuntar andando | Probar | |
| MS-322 | Polvo al andar y salpicaduras en lo mojado | Probar | |
| MS-75 | Quitar el HUD de depuración y la paleta F1 | Probar | Repasar que no quede nada de laboratorio |
| MS-396 | Avisos, guardia y golpes más altos | Probar | Mezcla de sonido |
| MS-398 | Arreglos de la revisión de sonido del 7/12 | Probar | Mezcla de sonido |
| MS-285 | Jugadora nueva: cabeza más erguida | Probar | |
| MS-180 | Jugadora nueva como jugadora del juego | Probar | |
| MS-777 | Trece piezas 3D nuevas | Revisar | Sustituyen piezas provisionales |
| MS-789 | Partir la interfaz: libro y Bolsa con Equipo | Revisar | |
| MS-790 | Revisión de menús: 19 mejoras en 4 tandas | Revisar | |
| MS-802 | Maqueta del HUD nuevo | Revisar | |
| MS-453 | Revisión de sonido: láminas y 44 mejoras | Revisar | |
| MS-808 | Piezas que no casan con el estilo: inventario | Revisar | |
| MS-845 | Un fotograma lento por hechizo | Hacer | Rendimiento |
| MS-846 | Crear cada haz de gas cuesta 300 a 500 ms | Hacer | Rendimiento |
| MS-852 | Hito 7: ensayo general | Hacer | **?** El plan antiguo lo ponía antes de la ronda |
| MS-853 | Primera build real | Hacer | La ligera ya salió. Quedan licencias y jugarla entera |
| MS-69 | Música de exploración para los tres biomas | Hacer | **?** No aparece en el plan |
| MS-1066 | Fallos que señalan las pruebas: objetos e inventario | Hacer | Son prendas, iconos y textos que faltan |

### Después de la demo

| Tarjeta | Título corto | Lista | Motivo |
|---|---|---|---|
| MS-1013 | Posición: casillas al alcance marcadas | Probar | Posición es de Ruinas 02, que está aparcada |
| MS-734 | Once puzles con la química del entorno | Probar | **?** Sin validar. Podrían entrar como opcionales |
| MS-429 | Grabar muestras de glifos con G | Probar | Herramienta que no sale en la build |
| MS-1032 | Dibujar Posición y Vuelve | Probar | Ninguno de los dos entra en esta demo |
| MS-1040 | Escalera de tierra con Altura | Probar | Altura no entra en la demo |
| MS-795 | Ocho puzles con reactivos para el haz | Revisar | **?** Pensados para el haz de 4 casillas |
| MS-27 | Hoja maestra: repasar las columnas doradas | Hacer | **?** Es un documento y no frena ninguna entrega |
| MS-867 | Mundo reactivo, fases siguientes | Hacer | Es contenido nuevo que espera al muestrario |
| MS-1033 | Atlas de runas: redibujar cuatro runas | Hacer | Es un documento de Pablo, no del juego |
| MS-1034 | Restos tras mover el rombo a Posición | Hacer | Casi todo es de fuera de la ruta |
| MS-1092 | Skills de puzles y de modelo desde lámina | Hacer | Herramienta de trabajo. Se revisa hacia el 11/01/2027 |
