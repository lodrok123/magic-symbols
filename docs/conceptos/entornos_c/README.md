# Conceptos de entorno de Magic Symbols

El 19 de diciembre de 2026 se adoptó la **versión C** como referencia visual de la Cueva de Terrafina y Bosque 01. La piedra une los dos niveles. En la cueva revela el trazado de un pasadizo enterrado. En el bosque permite reconocer qué queda de los santuarios.

[Abrir el atlas de 18 capturas](index.html) · [Revisar los conceptos en Godot](../../../tools/revisar_entornos_c.cmd)

## Ruta principal de la demo

**Nueva partida** abre [Terrafina C](../../../escenas/TerrafinaC.tscn). Tras la vagoneta, el relé, el doble encendido y el cristal, la salida lleva a [Bosque 01 C](../../../escenas/Bosque01C.tscn). La entrada del bosque conserva el libro de la cueva y sus dos huecos. La vereda se despeja con un haz de fuego. El cofre de la Piedra del Muro da un engarce para lanzar un muro de fuego de tres glifos en la cortina. Rebote sigue en la laxe. Al entrar en Bosque 02 se completa el repertorio con Rebote y Buscar.

[Recorrido automático de ambos mapas](../../../herramientas/recorrido_demo_c.gd) · [Prueba de enlaces de la demo](../../../herramientas/prueba_ruta_demo.gd). El recorrido usa movimiento por teclado y el lanzador de la elfa. La prueba de enlaces comprueba las salidas por separado. Los comparadores conservan sus propios controles.

## Uso en el proyecto

| Entorno | Escena de referencia | Cómo revisarla |
|---|---|---|
| Cueva de Terrafina | [PasadizoNatural](../../../laboratorios/PasadizoNatural.tscn) | F6 alterna con la base. AvPág recorre las vistas. |
| Bosque 01 | [EntradaBosqueC](../../../laboratorios/EntradaBosqueC.tscn) | Entrar desde la salida de Terrafina en C. |
| Santuarios y puzles del bosque | [SantuarioABC](../../../laboratorios/SantuarioABC.tscn) | F6 alterna A, B y C. Ctrl+7 recorre las vistas. |

El laboratorio de conceptos registra la decisión visual en el primer nivel de revisión. J muestra ejemplos en juego y Z cambia la captura. La evaluación de cada puzle, la progresión y la ruta de la demo se mantienen separadas.

## Cueva de Terrafina · El pasadizo enterrado

La elfa sigue una calzada que sobrevive entre fracturas de la roca. La luz revela cuándo conviene abandonar el camino y cuándo volver a él.

Piedra cálida en la ruta y roca fría en las paredes. La base del muro sigue señalando el límite cuando la cámara rebaja su parte superior.

**Al revisar la escena** — Desde el cruce debe verse el giro hacia la vagoneta. En el cristal deben distinguirse el acceso, la veta y el receptor. Al abrir cada puerta se ve suelo transitable entre las jambas.

### El pasadizo

La caliza clara y las juntas en sombra conducen hacia la puerta. Las paredes húmedas conservan un pie oscuro y un perfil irregular.

![El pasadizo](terrafina.jpg)

### Galería de los gatopedros

La piedra pierde piezas en los márgenes. En los giros conserva una línea continua que se distingue de los raíles.

![Galería de los gatopedros](juego/terrafina.jpg)

### Desvío de la vagoneta

El ámbar y la prolongación de las losas anuncian el giro a la izquierda antes de que se vea el carro.

![Desvío de la vagoneta](via.jpg)

### Desvío del cristal

La luz azul recorre la piedra hasta el mecanismo. Al activarse el receptor, el desvío pierde intensidad y la calzada recupera el protagonismo.

![Desvío del cristal](veta.jpg)

### Relé de braseros

Cada llama ilumina su propio aro. El encuadre permite seguir el avance del fuego sin perder de vista el extremo de la fila.

![Relé de braseros](rele.jpg)

### Puerta cerrada

La hoja rojiza ocupa el hueco entre dos jambas erosionadas. Las plantas se apoyan en la piedra y dejan libre la silueta de la hoja.

![Puerta cerrada](cerrada.jpg)

### Puerta abierta

Al descender la hoja, la luz alcanza el otro lado. El umbral conserva su anchura y el pavimento se ve continuo.

![Puerta abierta](juego/terrafina_cerca.jpg)

## Bosque 01 · El bosque recupera las ruinas

Los árboles delimitan el espacio jugable. En los claros, la piedra desgastada permite reconocer los antiguos santuarios entre raíces, musgo y helechos.

Agrupar los árboles en los límites. Concentrar la vegetación en cantos y juntas y dejar despejados los huecos de tiro. Evitar banderas, emblemas ornamentales y muros invisibles.

**Al revisar la escena** — Desde el camino deben reconocerse las entradas de los santuarios. En Rebote la magia atraviesa los pretiles bajos y la elfa los rodea. Cada raíz encendida se distingue de sus vecinas.

### Santuario de los tres braseros

La piedra rota enmarca la fila y los helechos nacen en las cornisas. El espacio de lanzamiento y la base de cada brasero quedan despejados.

![Santuario de los tres braseros](bosque01.jpg)

### Muro natural

Los troncos y las copas se agrupan en los bordes. El centro del camino queda libre para leer la anchura del paso.

![Muro natural](sendero.jpg)

### Piedra de Muro

Las hiladas bajas se interrumpen en los accesos. La luz y el petroglifo señalan el cofre sin necesidad de banderas.

![Piedra de Muro](muro.jpg)

### Santuario de Rebote

Las piedras verticales y la luz en el suelo reúnen la mirada en el cofre. El musgo crece en la periferia del claro.

![Santuario de Rebote](juego/bosque01.jpg)

### Paso de la magia

Los cantos iluminados señalan los huecos de tiro. Los pretiles que detienen a la elfa permanecen visibles desde arriba.

![Paso de la magia](juego/bosque01_cerca.jpg)

### Contrafuego

Las raíces se trenzan entre sí. Las diferencias de altura dejan a la vista el barril y la puerta del fondo.

![Contrafuego](nudos.jpg)

### Encendido individual

El nudo alcanzado se ilumina y conserva volumen mientras bloquea. La apertura se señala en la puerta cuando el barril explota.

![Encendido individual](llama.jpg)

## De la cueva al bosque · La misma calzada a ambos lados

La última curva de Terrafina anticipa el exterior. Tras el fundido, la piedra, las jambas rotas y los helechos permiten reconocer el mismo lugar.

Mantener la escala de la elfa y el encuadre al cruzar. La cámara baja gradualmente en la vereda. Entre los árboles, las losas se dispersan hasta dejar paso al suelo del bosque.

**Al revisar la escena** — Recorrer la salida hacia la entrada del bosque y continuar hasta las zarzas. Comprobar que la elfa conserva el equipo y que el primer giro se distingue al terminar el fundido.

### Última losa de la cueva

La luz del claro entra entre los apoyos rotos. El verdor empieza antes del cambio de escena.

![Última losa de la cueva](salida.jpg)

### Primer claro del bosque

Las mismas juntas y plantas continúan tras el fundido. La calzada sale de la sombra hacia el claro.

![Primer claro del bosque](entrada.jpg)

### Piedra entre hierba

El trazado gira antes del primer paso estrecho. La hierba ocupa las juntas y borra los márgenes.

![Piedra entre hierba](disolucion.jpg)

### Primeras zarzas

La luz y la apertura entre los árboles conducen a los nudos secos del primer obstáculo.

![Primeras zarzas](vereda.jpg)

## Observación de la transición

En la prueba continua la elfa llegó desde la casilla (76, 8) a (30, 87) y siguió hasta (29, 80) con el equipo inicial. El resumen de nivel y el rótulo de entrada coinciden al llegar y ocultan momentáneamente a la elfa. Esta superposición queda pendiente de revisión.

Las capturas proceden de escenas jugables del laboratorio. El [inventario](fuentes.json) identifica la procedencia de cada imagen.

