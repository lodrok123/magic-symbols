# Referencias de juegos para mejorar el agua de Magic Symbols

3 de diciembre de 2026 · Dirección · Investigación y propuesta de diseño

La mejora con más recorrido es **conservar la simulación de volumen actual y hacer que cantidad, movimiento y fuerza se entiendan y se comporten de forma coherente**. Magic Symbols ya puede llenar, vaciar, desbordar, congelar, mover flotadores y accionar molinos. El siguiente salto consiste en construir decisiones con esas propiedades y mostrarlas con claridad.

Las referencias más útiles son **Timberborn para gestionar reservas y salidas; From Dust para desviar agua mediante el terreno; Vessel y PixelJunk Shooter para transporte y reacciones; Fluidity para cambios de estado; Echoes of Wisdom para legibilidad espacial**. Uncharted aporta una referencia técnica de presentación. Noita ayuda a pensar en reglas combinables.

El diagnóstico corresponde al código de esta copia de trabajo, incluidos sus cambios sin commit. Las observaciones visuales proceden de capturas del laboratorio del 2/12; el nuevo borde por shader que aparece en el código del 3/12 necesita su propia revisión en movimiento. No se ha realizado un nuevo playtest en esta investigación.

## Qué construye cada juego y qué podemos aprovechar

### Timberborn

**Referencia de volumen, reserva y regulación.** La actualización 6 de 2024 incorporó agua 3D, suelos impermeables, acueductos y compuertas automáticas. Permite combinar agua y construcciones a distintas alturas. Se toma esa versión como referencia concreta, sin presentar sus controles como los de la versión actual. La publicación del estudio documenta esas capacidades, pero no detalla el algoritmo numérico. [Mechanistry, Wonders of Water](https://mechanistry.com/press/wonders-of-water-timberborn-update-6-adds-3d-water-physics-new-skyward-engineering-and-official-mod-support).

**Aplicación propuesta:** una reserva finita debe abastecer dos necesidades incompatibles a la vez: mantener una plataforma elevada y alimentar un molino. Abrir la salida ayuda al molino y baja la plataforma. Ya tenemos las piezas básicas; falta componer la sala y explicar visualmente el intercambio.

**Límite:** nuestra rejilla representa una columna de agua por posición del suelo. Un acueducto con otro río independiente debajo requiere ampliar el modelo. Para la demo conviene separar esos recorridos en planta o conectar depósitos mediante conductos explícitos.

### From Dust

**Referencia de desvío mediante geometría.** El jugador modifica tierra, agua y lava en un mundo simulado. Éric Chahi explica que el diseño evolucionó hacia intervenir directamente sobre el terreno, y que ajustaban reglas generales observando situaciones extremas y patrones indeseados. La entrevista respalda ese método y su interacción; no identifica el solver, por lo que no se le atribuye aquí un modelo de tuberías concreto. [Entrevista a Éric Chahi](https://www.gamedeveloper.com/design/the-core-of-i-from-dust-i-).

**Aplicación propuesta:** colocar tierra o hielo en una bifurcación para llevar agua hacia una rueda sin inundar un brasero. El resultado debería salir de alturas, bloqueos y caudales, no de detectar una combinación de glifos.

**Comparación:** ya existen paredes entre trocitos, cambios de terreno, hielo y límites de caudal. La mejora está en que el agua tome una ruta comprensible y en que el jugador vea el rebose antes de que arruine el intento. No hace falta introducir erosión para obtener ese puzle.

### Vessel

**Referencia de líquido como herramienta activa.** John Krajewski describe criaturas construidas con miles de partículas de fluido: se deforman, atraviesan barreras y combinan materiales. Los puzles se apoyan en esas interacciones. Es una arquitectura centrada en líquido móvil y deformable, más apropiada para masas que se separan que una superficie por alturas. [Artículo del creador en PlayStation Blog](https://blog.playstation.com/archive/2014/02/26/liquid-physics-based-puzzler-vessel-coming-ps3-month/).

**Aplicación propuesta:** trasladar una cantidad limitada entre receptores, con un canal interrumpido que obligue a usar otro estado de la materia. El agua tiene que llegar realmente al destino; el efecto de chorro debe corresponder al volumen transferido.

**Comparación:** nuestros chorros volumétricos mejoran la presentación, pero reconstruir una superficie de gotas no equivale por sí solo a simular todo su transporte y colisión. Mantendría la rejilla para cuencas y usaría paquetes de volumen contabilizados para tramos aéreos. Cambiar todo a partículas obligaría a reconstruir consultas, guardado y pruebas de los puzles.

### PixelJunk Shooter

**Referencia de reacciones claras y construcción eficiente de superficies.** La charla de Q-Games documenta flujo de partículas y diseño basado en mezclar fluidos. [Q-Games, GDC 2010](https://www.gdcvault.com/play/1012358/Go-With-the-Flow-Fluid).

Para Ultimate, Rob Ware explica una representación intermedia en textura y una rejilla de tipos de fluido que permite escoger shaders más simples por zona y omitir zonas vacías. También extrajeron normales de una fase intermedia y mejoraron el antialiasing del borde. Descartaron partículas decorativas adicionales porque su aportación visual no compensaba el ajuste y el coste. Son detalles de esa versión; el original de PS3 repartía trabajo de otra forma. [Rob Ware, análisis técnico de Ultimate](https://www.gamedeveloper.com/programming/optimising-pixeljunk-shooter-and-giving-it-the-ultimate-look).

**Aplicación propuesta:** reforzar la lectura de agua, hielo y vapor con siluetas y transiciones distintas, y concentrar salpicaduras donde sucede una transferencia o un impacto. Nuestra división por regiones y perfiles de calidad ya sigue una dirección compatible. Merece más la pena afinar cobertura y contacto que multiplicar gotas en toda la pantalla.

### Fluidity y Fluidity Spin Cycle

**Referencia de cambios de estado con funciones distintas.** El manual de Spin Cycle presenta agua, hielo y nube de vapor como formas para resolver obstáculos. El agua puede transportar objetos y pasar por huecos; la nube puede volver a agua mediante lluvia. El manual describe las reglas, no el algoritmo que dibuja o simula el líquido. [Manual oficial de Nintendo, apartado 7](https://csassets.nintendo.com/noaext/image/private/t_KA_PDF/manual-3DS-fluidity-spin-cycle-en?_a=DATAg1AAZAA0#page=7).

**Aplicación propuesta:** evaporar parte de un depósito, transportar el vapor con viento y condensarlo en otro receptor. En Magic Symbols el vapor recuperable ya existe: el trabajo nuevo sería componer el recorrido, hacer visible la pérdida y ajustar su dificultad. No se propone volver a implementar la condensación.

El hielo actual inmoviliza el agua de una celda. Un cubo de hielo transportable sería otra capacidad, con inventario, colisión y devolución de volumen propios; no debe confundirse con la costra existente.

### The Legend of Zelda Echoes of Wisdom

**Referencia de espacio y continuidad.** Nintendo explica que los bloques de agua tuvieron que funcionar en vistas lateral y superior, permitir nadar dentro y conectarse en vertical y horizontal sin que el personaje cayera por sus uniones. Es agua con reglas espaciales deliberadas; esa explicación no demuestra una simulación hidráulica conservativa. Los desarrolladores también subrayan que cada eco necesita una función recordable. [Nintendo, Ask the Developer, parte 2](https://www.nintendo.com/en-ca/whatsnew/ask-the-developer-vol-13-the-legend-of-zelda-echoes-of-wisdom-part-2/).

**Aplicación propuesta:** que la silueta del agua, su altura y sus contactos anuncien dónde se puede caminar, nadar o flotar. Para nuestra cámara ortogonal importa más que se lea una marca de nivel o una unión que añadir detalle fino de reflejos. El movimiento de la orilla debe acompañar el llenado sin ocultar una losa todavía transitable.

### Uncharted

**Referencia técnica de presentación.** La charla de Naughty Dog describe generación de mallas y un shader de flujo, además de un sistema de océano específico para la secuencia del crucero de Uncharted 3. Muestra la utilidad de especializar la representación según la situación. [Carlos Gonzalez-Ochoa, GDC 2012](https://www.gdcvault.com/play/1015309/Water-Technology-of).

**Aplicación propuesta:** distinguir cuenca tranquila, canal y caída mediante parámetros y geometría adecuados. Ya tenemos mapa de flujo, refracción, cortinas, espuma y ondas; lo que falta evaluar es su jerarquía visual. Una cuenca que sube lentamente no debería aparentar la misma turbulencia que un desagüe abierto. No usaría el sistema de océano como objetivo para los puzles.

### Noita

**Referencia de reglas combinables.** La charla de Petri Purho documenta simulación de materiales de tipo falling sand a escala de mundo y su convivencia con cuerpos rígidos destructibles. [Nolla Games, GDC 2019](https://www.gdcvault.com/play/1025695/Exploring-the-).

**Aplicación propuesta:** que enfriar, bloquear, conducir y lavar mantengan sus reglas al cambiar de sala. Sirve como referencia de consistencia, no como motivo para pasar nuestro mundo 3D a píxeles. La contabilidad y las pruebas actuales permiten comprobar esas combinaciones con mucha menos complejidad.

## Qué tenemos realmente

| Capacidad | Estado en esta copia | Consecuencia para el diseño |
|---|---|---|
| Volumen y movimiento | `AguaSim3D`: profundidad por trocito, cuatro caudales vecinos, paso fijo de 30 Hz, gravedad, inercia, retención y absorción | Ya permite llenado, rebose y desagüe. El movimiento entre vecinos conserva volumen salvo redondeo; fuentes, absorción y niveles fijos modifican la cantidad |
| Contabilidad | `balance()` contabiliza entradas y salidas, incluidos ajustes de nivel fijo y pérdidas pequeñas | Permite distinguir una fuga de un consumo previsto. Un balance cerrado no significa que no haya pérdidas: significa que están explicadas |
| Vasos estables | `vaso_estable`, `nivel_vaso` y `fraccion_vaso`; mezcla hacia una altura equivalente al volumen, sin sustituir el transporte entre vecinos | Útil en depósitos de llenado; no activarlo indiscriminadamente en canales donde importa el tránsito |
| Decisión reciente | Pablo prefirió el vaso estable tras jugar el ensayo; su aplicación al catálogo está pendiente según el diario del 3/12 | Continuar ese trabajo, sin reabrir la decisión como si estuviera sin tomar |
| Obstáculos | Paredes entre trocitos, compuertas, tierra, hielo y límites de caudal | Base suficiente para rutas alternativas y reservas |
| Mecanismos | Detectores con banda e histéresis; molino con dirección e inercia; flotadores con sondas y arrastre | Ya podemos combinar altura y corriente. El giro y la flotación no son todavía un acoplamiento hidráulico completo |
| Dibujo | `BaseElementos` activa `agua_base_3d.gd`, con regiones, texturas reutilizadas y shaders; orilla GPU habilitada por defecto en el código del 3/12 | La orilla redondeada ya está integrada. Revisar la continuidad temporal del camino nuevo, sin proponer otra integración de lo mismo |
| Vapor | Evaporación sobre agua retirada, campo transportable y condensación recuperable; serialización de nubes | Se puede diseñar una sala de traslado por vapor. El campo es local y no resuelve presión térmica global |
| Guardado | `EstadoZona3D.a_dic()` guarda dinámicos, nubes, vapores y materiales registrados; no incluye la rejilla general de `AguaSim3D` | Antes de puzles largos de cantidades, definir qué agua se restaura y qué se reinicia al volver |

Fuentes locales: [simulación](../mundo/agua_sim_3d.gd), [activación de presentación](../presentacion/elementos/base_elementos.gd), [agua integrada](../presentacion/elementos/agua_base_3d.gd), [orilla GPU](../presentacion/elementos/agua_orilla_gpu.gdshader), [molino](../objetos/molino_3d.gd), [flotador](../objetos/flotador_3d.gd), [detector](../objetos/nivel_agua_3d.gd), [vapor](../mundo/vapor_material_3d.gd) y [guardado de zona](../mundo/estado_zona_3d.gd).

El [mapa de puzles de agua](../mundo/datos_nivel/mapas/PuzlesAgua.txt) ya contiene nivel justo, molino, balsa, reloj de agua y desbordamiento que apaga un brasero. Repetir esas ideas con otro decorado aporta menos que combinar dos propiedades que compitan.

## Mejoras prioritarias

### Una corriente coherente para dibujo y mecanismos

Hay dos fuentes de movimiento. El shader puede sumar la corriente de la simulación y un campo visual propio del río (`proveedor_flujo`, `vel_rio`). `_flujo_rio()` orienta ese campo hacia las salidas; molinos y flotadores consultan `AguaSim3D.corriente_en()`. El sonido también reconoce ríos por su forma porque pueden tener nivel fijo y corriente simulada nula. Es una diferencia de contratos comprobable en el código, no una prueba de que todos los ríos fallen.

**Propuesta:** definir una consulta común de corriente efectiva para los ríos que participen en puzles. La simulación debe mandar en canales que se llenan o se vacían. Cuando un río use flujo prescrito, declararlo como tal, hacer que los consumidores compartan ese dato y anularlo ante hielo o cierre. No sumar sin más el campo decorativo a todos los caudales físicos: podría atravesar una presa y no transportaría volumen por sí solo.

**Coste estimado por alcance: medio.** Afecta a consultas, dibujo, sonido y objetos. Ganancia: que una hoja, las vetas del agua y un molino indiquen la misma dirección. Revisar también el muestreo: hoy la consulta física toma un trocito y el shader suaviza entre varios.

### Cantidades y objetivos que se puedan leer

El detector actual mide profundidad en una casilla y tiene una marca, banda e histéresis. Para un depósito irregular, profundidad local, altura de superficie y fracción de capacidad son datos diferentes. Usar `nivel_vaso` o `fraccion_vaso` cuando el objetivo sea del depósito completo; conservar la profundidad local para un vado o una toma situada a cierta altura.

**Propuesta:** marcas en las paredes, flotador visible y rebosadero reconocible. Una banda objetivo debe representarse como una franja de altura, no sólo como una luz que cambia de color. Enseñar primero un recipiente ancho y otro estrecho para que el mismo volumen produzca subidas distintas.

**Coste: bajo a medio**, según el cambio del detector y el arte necesario. El vaso estable ya aprobado reduce la espera de nivelación, pero debe ensayarse por tipo de cuenca. El diario registra 22,7 frente a 19,1 s en la plantilla de ancho 12: es tiempo hasta el objetivo, no una medida de rendimiento de CPU.

### Afinar el borde en movimiento y la espuma

En la [captura A/B del 2/12](capturas/elementos_integrados_2026-12-02/ab_0.png), la alternativa redondeada tiene una silueta más continua. También se ve una franja blanca muy presente y vetas amplias dentro de una lámina poco profunda. Es una observación de esa imagen, no una evaluación del nuevo borde GPU.

**Propuesta:** comparar llenado lento, vaciado y cierre de compuerta a cámara fija. El nuevo shader ya pondera la cobertura de forma continua con la profundidad e interpola datos: comprobar primero cuánto resuelve. Después ajustar el ancho y la intensidad del menisco, reservar la espuma abundante para caídas e impactos y reducir la agitación del depósito en reposo. Retener una región de dibujo durante su secado no debe dejar agua fantasma visible.

**Coste: bajo para ajuste; medio si exige cambiar cobertura o geometría.** Mantener visibles marcas y objetos sumergidos. Más transparencia puede empeorar la lectura en otros fondos: comparar piedra clara, cueva oscura y vegetación.

### Receptores finitos y transferencias fiables

Para un puzle de cantidad exacta hacen falta reserva inicial, capacidad, entrada, salida y sobrante explícitos. Un nivel fijo repone o retira agua: funciona como frontera de un río, pero invalida una reserva que deba agotarse.

El diario y `_gastar_topes()` señalan un caso a corregir antes: la fuente finita puede apagarse antes de entregar su último paso. La corrección debe limitar el último aporte a la cantidad restante, no añadir agua fuera del balance. También hay limpiezas de cantidades pequeñas que ya están contabilizadas.

**Propuesta:** reutilizar el balance y las capacidades existentes; hacer que cada transferencia aérea reste del origen y añada sólo lo aceptado en destino. Si hay agua en tránsito, debe tener una única representación contable. Elegir un reinicio de sala que restaure cantidades, compuertas y mecanismos juntos. Para persistencia larga, añadir un guardado versionado de la simulación o un estado equivalente de depósitos y conexiones.

**Coste: medio; alto si se incluye persistencia completa.** El guardado del vapor por sí solo no conserva todo el ciclo líquido y gas al salir de la sala.

### Reservar la presión y el agua a varias alturas para contenido que lo necesite

La rejilla actual puede igualar superficies conectadas por un cauce abierto, pero no modela un sifón, una tubería llena a presión o dos capas de agua independientes en la misma posición horizontal. Dibujar un tubo no añade esas capacidades.

Si una sala requiere depósitos conectados por tubos, probar primero un grafo de depósitos y conexiones con cantidades y cotas explícitas. El caudal dependería de la diferencia de altura y la apertura, y transferiría una misma cantidad entre los extremos. Sería una abstracción de juego, no una simulación completa de presión. El solver 3D sólo se justifica si muchas salas necesitan agua superpuesta o cavidades arbitrarias.

**Coste: medio a alto para la red; muy alto para sustituir toda la simulación.** Empezaría con cauces abiertos para obtener decisiones similares con menos trabajo.

## Seis salas que aportarían algo nuevo

Estas son propuestas de contenido para Magic Symbols, no reconstrucciones de niveles de los juegos citados.

| Sala | Decisión y solución posible | Qué reutiliza | Qué añade y qué hay que evitar |
|---|---|---|---|
| Dos vasos y una reserva | Repartir una reserva entre vasos de distinta anchura para alcanzar dos marcas | Volumen, compuertas, detectores y vaso estable | Trasvase y lectura de capacidad. El agua invocada no puede trivializar la reserva: introducir una limitación clara del escenario o diseñar el reto como capacidad de salida |
| Un río y dos destinos | Desviar hacia un molino sin inundar el brasero situado en la otra rama | Terreno, hielo, paredes, molino y fuego | Bifurcación con rebose visible y varias soluciones físicas. Evitar una regla oculta que sólo acepte un glifo |
| El ascensor pierde fuerza | Acumular agua para subir una plataforma y después abrir la salida para accionar un molino | Flotación, nivel, compuerta y molino | Plataforma guiada y tope seguro. El conflicto es reservar altura o gastar caudal; no basta con llenar una vez |
| La carga tiene destino | Transportar un objeto flotante a una toma y detenerlo cambiando el flujo | Flotador físico y compuertas | Llegada verificable, corriente coherente y margen para recuperar errores. La balsa Q12 sigue una ruta: aquí interesa que la ruta resulte del agua |
| Agua al otro lado | Evaporar, empujar con viento y condensar en una cuenca separada | Vapor material, viento, frío y volumen | Receptor y señal de pérdidas. Evitar una pared que pare el agua pero que el hechizo atraviese sin explicación |
| Rebose por etapas | Llenar A hasta que derrame sobre B; estabilizar ambos sin apagar una llama | Depósitos, rebose, detección y fuego | Dos alturas y salida regulable. A diferencia del nivel justo Q8 y del desborde Q13, el excedente cumple una función positiva |

La primera tanda debería ser **dos destinos, dos vasos y agua al otro lado**. Cubre dirección, cantidad y cambio de estado con componentes existentes. La plataforma guiada y el transporte físico se justifican después de confirmar que la corriente se lee y se consulta de forma coherente.

## Cómo comprobar que las mejoras sirven

1. **Ensayo visual repetible.** Misma cámara, luz, cantidad y órdenes; registrar llenado, reposo, vaciado, hielo y reapertura durante ciclos completos. Comparar la orilla CPU con la GPU actual, sin confundir el A/B del 2/12 con el estado del 3/12.
2. **Conservación.** En una reserva impermeable y sin aportes, justificar toda variación. En trasvases, comprobar origen, destino y agua en tránsito; incluir último aporte finito, receptor lleno, evaporación y condensación parcial. La tolerancia debe escalar con volumen y redondeo, no elegirse para ocultar pérdidas.
3. **Coherencia espacial.** Hoja, molino y vetas coinciden en dirección; al helar o cerrar, el movimiento deja de sugerir una ruta disponible. Probar también el giro de cámara de 90 grados.
4. **Ritmo y recuperación.** El jugador reconoce entrada, salida, objetivo y causa del fracaso antes de abrir el libro. Cada intento puede reiniciarse o recuperarse sin agotar un recurso de campaña. Probar el libro al 30 % y una bajada de FPS: el simulador limita los pasos acumulados y el tiempo del reto no debe adelantarse al agua.
5. **Coste separado.** Medir simulación, actualización de orilla y GPU por separado, con mediana y percentil 95 en salas representativas. Los datos del ensayo completo del 2/12 no son un benchmark del nuevo camino GPU ni de campaña.

Pruebas que se pueden ampliar cuando se implemente: `prueba_agua_sim`, `prueba_agua_balance`, `prueba_agua_vaso_estable`, `prueba_agua_flujo` y el comprobador de plantillas. El cierre numérico no sustituye al playtest de lectura y recuperación.

## Orden de trabajo recomendado

| Orden | Cambio | Motivo |
|---|---|---|
| 1 | Completar el trabajo de orilla en curso y extender el vaso estable aprobado a las cuencas adecuadas | Aprovecha decisiones y componentes existentes |
| 2 | Resolver el contrato de corriente en ríos jugables y la entrega final de fuentes finitas | Base fiable para fuerza y cantidades |
| 3 | Mejorar marcas, banda objetivo, rebosaderos y reinicio; montar las tres primeras salas | Permite evaluar el beneficio real para jugar |
| 4 | Persistencia de reservas y transferencias en tránsito si las salas la necesitan | Evita perder o duplicar progreso y materia |
| 5 | Red de conductos o agua en varias capas sólo ante una necesidad demostrada | Mantiene el coste ligado a contenido concreto |

Antecedentes del proyecto: [base elemental integrada](BASE_ELEMENTAL_Y_LABORATORIO_2026-12-02.md), [ensayo completo de agua y vapor](ENSAYO_COMPLETO_AGUA_VAPOR_2026-12-02.md), [análisis previo de Norn](PROPUESTA_NORN_Y_POC_2026-12-02.md) y decisiones del 2–3/12 en [el diario](DIARIO.md). Norn ya aportó balance, vaso estable y presentación; esta propuesta parte de ese trabajo.
