# Cómo organiza Tears of the Kingdom la animación del jugador

15 de diciembre de 2026 · Investigación técnica · [Plan para Magic Symbols](PLAN_ANIMACION_MS_2026-12-15.md) · [Primera inspección](ANIMACION_TOTK_2026-12-15.md)

**Decisión recomendada.** Probar primero la sincronización de los apoyos y la continuidad de la zancada. Para el grimorio, conservar la autoridad del lanzamiento y medir la separación de las manos antes de añadir capas. La idea más útil de los datos es distinguir qué pertenece al movimiento grabado, qué depende de la acción y qué debe resolver el juego en ese instante.

## 1. Qué se ha podido verificar

La copia de Downloads/Games contiene recursos extraídos de Tears of the Kingdom. Estudié las tablas de nodos de todos los grafos ASB y reconstruí las conexiones del personaje de referencia (Player), sus eventos de nodo y los de la biblioteca principal Player_Animation. Los resultados proceden de esta copia. El nombre del paquete no garantiza la versión de todos los recursos. No se abrió el NSP.

Uso tres niveles de evidencia. **Medido** indica campos, enlaces o recuentos leídos en los binarios. **Interpretación** indica la explicación compatible con esos datos. **Propuesta** indica una decisión para Magic Symbols. Los nombres de los tipos y la organización de las tablas se contrastaron con el [lector comunitario de ASB y BAEV](https://github.com/dt-12345/asb), en particular [ASB](https://github.com/dt-12345/asb/blob/main/asb.py) y [BAEV](https://github.com/dt-12345/asb/blob/main/baev.py). Es documentación de ingeniería inversa. No se dispone aquí del evaluador original en ejecución.

**Límites.** Se puede demostrar que una rama existe y que conduce a determinadas alternativas. La prioridad efectiva entre ramas, el orden final de evaluación de IK, la interpolación interna, el modo de resolver eventos simultáneos y el coste por fotograma quedan abiertos. No he convertido las coordenadas temporales de Zelda a segundos ni asumido una tasa de reproducción. No se han importado clips, modelos, tablas o código externo al juego.

## 2. Arquitectura y escala

**Medido.** Los 1.034 ASB comparten versión de formato 0x417. Suman 306.766 nodos. Hay 411 archivos de eventos asociados a grafos y 508 asociados a bibliotecas de animación. Las tres cantidades tienen dominios distintos. Un actor puede usar recursos compartidos o prescindir de eventos específicos.

| Familia de nodo | Total | Grafos donde aparece | Player | Para qué sirve en la lectura |
|---|---:|---:|---:|---|
| Animación de esqueleto | 115.798 | 807 | 3.716 | Referencia un movimiento |
| Evento | 49.624 | 401 | 981 | Asocia señales y ventanas |
| Control del tiempo de reproducción | 35.368 | 519 | 613 | Parametriza la reproducción |
| Secuencia | 24.439 | 414 | 183 | Agrupa etapas ordenadas |
| Fotograma inicial | 15.161 | 227 | 130 | Configura la entrada temporal |
| Selector entero | 13.831 | 198 | 590 | Discrimina alternativas |
| Mezcla unidimensional | 10.020 | 209 | 540 | Combina ramas a lo largo de un eje |
| Animación de material | 7.914 | 701 | 240 | Separa propiedades visuales del esqueleto |
| Mezcla por huesos | 6.870 | 101 | 641 | Combina regiones corporales |
| Simultáneo | 6.189 | 545 | 266 | Agrupa ramas concurrentes |
| Aleatorio | 5.621 | 194 | 30 | Ofrece variaciones |
| Etiqueta anterior | 5.386 | 225 | 83 | Incorpora el contexto de procedencia |
| Booleano | 4.286 | 206 | 709 | Activa alternativas discretas |
| Posición relativa de huesos | 1.268 | 110 | 87 | Permite decidir a partir de la pose |
| Resta de animaciones | 171 | 34 | 38 | Permite expresar diferencias entre poses |

La tabla selecciona familias. El inventario completo incluye otras. La frecuencia indica especialización del recurso, nunca tiempo de CPU. Por ejemplo, el grafo del caballo Animal_Horse_A tiene 55 comandos, 721 nodos y 197 controladores temporales. Enemy_Bokoblin_High tiene 158 comandos, 591 nodos y 16 selectores aleatorios. Ninguno de esos dos grafos tiene mezcladores por huesos de tipo 20. PlayerRaulHand tiene 47 nodos, 24 de material y ninguno de animación esquelética. **Consecuencia para el proyecto** — conviene invertir en el control corporal de la protagonista y mantener perfiles sencillos para criaturas y elementos visuales.

### Cómo se relacionan los datos

```text
Petición de acción
 └─ comando → raíz del grafo
     ├─ selección por contexto, parámetros y pose
     ├─ secuencia, ejecución simultánea o mezcla
     │   └─ movimiento esquelético → nombre → eventos del movimiento
     ├─ referencia a evento → identificador del nodo → eventos de la acción
     └─ referencias a controles de reproducción y entrada
```

El esquema describe relaciones de datos. No establece el orden del motor. Una referencia de evento puede estar en un selector o en una hoja. Una misma hoja puede tener ambas fuentes de eventos.

**Player.** Hay 532 comandos y 506 raíces distintas. Se leyeron 9.130 nodos, 8.299 enlaces a hijos, 2.277 enlaces a eventos y 2.331 enlaces temporales. Al recorrer esas tres clases desde todas las raíces aparecen 9.126 nodos distintos. Los otros cuatro son esqueléticos. Pueden tener otra vía de acceso. Los subgrafos se solapan y hay alternativas mutuamente excluyentes.

Los 3.716 nodos esqueléticos contienen 1.620 nombres distintos. En 2.631 nodos, correspondientes a 1.129 nombres, la clave calculada encuentra entrada en la biblioteca principal de eventos. Los demás podrían carecer de eventos o pertenecer a otra biblioteca. Los 981 nodos de evento resuelven a 970 claves distintas. De ellos, 420 reciben más de una referencia. De los 2.277 enlaces de evento, 2.202 salen de nodos esqueléticos y 75 de otros tipos.

**Interpretación.** El clip se reutiliza sin obligar a que todas las acciones que lo usan tengan idénticas reglas. Una huella depende del pie y del terreno. Permitir que otra orden interrumpa una acción depende de su situación en el juego. Esta separación explica por qué conviene evitar un único catálogo que mezcle efectos, permisos y nombres de archivos.

## 3. Seis recorridos del grafo

Los números son índices locales con origen cero, válidos para la copia analizada. El tamaño indica nodos distintos alcanzables siguiendo las tres familias de enlaces, incluidos eventos y controles.

| Entrada | Raíz | Alcance | Nodos esqueléticos | Mezclas 1D | Decisión relevante |
|---|---:|---:|---:|---:|---|
| Move | 89 | 196 | 100 | 51 | Diferenciar salida y movimiento continuo |
| Wait | 0 | 72 | 25 | 2 | Resolver cómo llegar al reposo |
| Jump | 507 | 102 | 32 | 6 | Variar el pie y reutilizar los brazos |
| LockOnMove | 716 | 77 | 47 | 15 | Moverse en relación con la mirada |
| ClimbMove | 3439 | 90 | 40 | 15 | Coordinar varias extremidades |
| CrouchMove | 323 | 38 | 20 | 10 | Reducir el repertorio según la postura |

### 3.1 Salir, girar y mantener la marcha

**Medido.** La secuencia 89 tiene dos hijos, 90 y 170. Ambos consultan etiquetas previas. En la primera parte, 90 puede llegar a 93, una mezcla con dos hijos. El 94 agrupa ocho salidas caminando y el 103 otras ocho corriendo. Sus nombres distinguen giros a izquierda y derecha, variantes cercanas al frente, ángulos intermedios y medias vueltas. Ambos mezcladores usan la misma referencia de parámetro. En la segunda parte, 170 conduce a cuatro mezcladores, entre ellos ramas con ciclos y curvas.

Hay una diferencia incluso dentro de la salida. Los nodos 95, 96 y 97 comparten el evento 115 y el controlador 267. Las dos salidas más frontales 98 y 99 conservan el controlador y carecen de ese enlace al evento. El evento 115 contiene una ventana NoChangeAS de 0 a 6 en la escala original.

**Interpretación.** La estructura permite elegir la intensidad de marcha y la orientación de salida en dos dimensiones mediante mezclas anidadas. Una salida con giro grande puede tener protección temporal específica. No demuestra que el jugador pierda el control durante seis fotogramas. Cambiar de animación y aceptar movimiento son decisiones distintas.

**Aplicación.** Nuestra rampa de velocidad e histéresis ya resuelven la intención de andar o correr. Medir primero el cambio de pie al pasar de un ciclo al otro. Para giros amplios probar el gesto existente solo cuando no perjudique la respuesta. No producir dieciséis arranques antes de probar qué se aprecia con nuestra cámara.

### 3.2 Frenar y volver al reposo

**Medido.** En Wait, el selector 10 compara posiciones de las puntas derecha e izquierda y lleva directamente a 12 y 15, dos finales de carrera diferenciados por lado. El selector 5 compara tobillos y alcanza 6 y 16, variantes de incorporación desde postura agachada. Ambas conectan con el mismo evento 71 de FootIK. El selector 9 contempla además una rama por etiqueta anterior.

**Interpretación.** La transición al reposo puede depender de la geometría de la pose actual. Una comparación espacial puede seguir siendo útil cuando el tiempo del clip es ambiguo por una mezcla. No conocemos qué signo corresponde al pie sustentante. El pie más adelantado puede estar todavía en el aire.

**Aplicación.** Registrar fase, altura y velocidad horizontal de los pies antes de frenar. Probar primero a conservar el apoyo durante el fundido. Si se observa un salto persistente, producir dos finales propios. El control de posición de la jugadora conserva su frenada actual.

### 3.3 Salto y composición corporal

**Medido.** En Jump los selectores 508 y 509 comparan las puntas y conducen a 517 o 545. Una pareja de rutas es 517 → 518 y 545 → 546. Los mezcladores por huesos 518 y 546 usan el mismo grupo de ambos brazos y comparten el hijo 519. El otro hijo cambia entre 510 y 514, con entradas temporales 567 y 566. Las ramas contienen variantes de despegue identificadas por lado. Hay también una alternativa desde reposo.

En el conjunto de Player, entre las 641 mezclas por huesos aparecen 259 etiquetas para ambos brazos, 138 para el derecho, 53 para la mano izquierda, 43 para el brazo izquierdo y 22 para la mitad superior. Hay más grupos específicos. El campo interpretado como factor de mezcla es una constante 1 en los 641 casos. Esto no prueba que la influencia final sea siempre total. Faltan la definición exacta de cada grupo y la evaluación de sus padres.

**Interpretación.** Se puede compartir la función de los brazos entre dos soluciones distintas para las piernas. El hallazgo más útil para el grimorio es la granularidad de la máscara. Empezar por los brazos reduce la interferencia sobre pelvis y columna. Si la página queda fuera de alcance, ampliar a clavículas y después a columna alta.

### 3.4 Moverse mientras se mira a otro lugar

**Medido.** LockOnMove parte de una mezcla 716 y alcanza movimientos frontales, posteriores y laterales, tanto al caminar como al correr. En AutoBuilderMoveLower también aparecen referencias a esos movimientos de marcha. Sus contactos no son intercambiables. En un ciclo de avance el tobillo derecho comienza el apoyo antes que la punta. En la variante hacia atrás observada, la punta derecha entra antes que el tobillo.

**Aplicación.** El ángulo útil se calcula proyectando el desplazamiento horizontal real sobre los ejes frontal y derecho de la orientación de apuntado. Usar persistencia cerca de velocidad cero para evitar cambios de cuadrante. Una máscara de brazos por sí sola no corrige que las piernas avancen visualmente mientras el cuerpo retrocede. Separar la prueba de manos de la prueba de dirección.

### 3.5 Escalada y contactos múltiples

**Medido.** ClimbMove contiene cinco selectores por posición de huesos. El evento 3450 combina una ventana IK de 0 a 19 y un disparo de voz en 20. El 3482 contiene dos intervalos NoChangeAS separados y una regla facial. En la biblioteca de animaciones hay contactos de muñeca y pie etiquetados con pared y escalera. Estas cifras generales no establecen que todos esos contactos pertenezcan a esta rama.

**Aplicación.** La transferencia razonable es el empuje de bloques. Durante el apoyo, expresar el objetivo de cada palma en coordenadas del bloque. Al separarse, retirar la influencia. Si el bloque deja de existir, anular el objetivo. La simulación actual sigue moviendo el bloque. Esta idea no requiere introducir escalada.

### 3.6 Levantar, lanzar y recuperar el control

**Medido.** LiftThrow entra por un selector entero 3185 con 24 enlaces, varios repetidos. Por ejemplo, 3207 apunta al evento 3200 y 3208 al 3201. Las ramas de objeto grande y otros objetos pueden compartir 3201. Los cuatro nodos siguientes separan un disparo puntual de una ventana posterior.

| Evento | Liberación | Inicio de cancelación | Fin almacenado | Separación |
|---|---:|---:|---:|---:|
| 3200 | 8 | 16 | −1 | 8 |
| 3201 | 12 | 28 | −1 | 16 |
| 3202 | 19 | 30 | −1 | 11 |
| 3203 | 11 | 22 | 40 | 11 |

**Interpretación.** La acción puede tener un instante irreversible, un remate visible y un permiso posterior para salir. Las separaciones varían según la rama. El −1 es un valor especial frecuente cuya semántica exacta no se ha verificado. No usar estos tiempos para ajustar nuestro juego.

**Aplicación.** En Magic Symbols ya existe una solución próxima en CargarObjeto3D. La prioridad es verificar que el objeto abandona la mano una sola vez aunque haya interrupción, y que un cambio de velocidad del clip conserva la coincidencia. Mantener el lanzamiento de objetos transportados separado de los consumibles del inventario.

## 4. Dos escalas de eventos y tres decisiones distintas

En el BAEV de nodos del jugador conté 1.058 disparos puntuales y 1.415 registros de intervalo. De estos últimos, 841 tienen fin −1. Hay 90 intervalos de aceptación de entrada, 192 de cancelación de secuencia, 59 de cancelación de salto, 37 de IK de pie y 17 de desactivación de IK de mano. La liberación de objeto aparece como disparo puntual en 15 registros. Un permiso activo y una orden efectiva son cosas distintas. La tabla no demuestra si el motor guarda una pulsación anticipada.

En el BAEV principal de movimientos hay 1.146 claves y 5.431 registros de contacto. De ellos, 5.020 tienen duración positiva y 411 inicio y fin coincidentes. Conviene conservar estos últimos como casos separados al estudiar los datos. No hay evidencia suficiente para tratarlos todos como pisadas.

### Ejemplo cuantitativo de apoyo

| Movimiento | Pie | Tobillo | Punta | Qué se observa |
|---|---|---|---|---|
| Marcha frontal | Derecho | 4,5–10 | 5,5–18,5 | Hay solape entre 5,5 y 10 |
| Marcha frontal | Izquierdo | 16,5–22 | 17,5–24 y 0–6,5 | Posible continuidad a través de la costura |
| Carrera frontal | Derecho | 7–10 | 7–12 | Ambos comienzan juntos |
| Carrera frontal | Izquierdo | 19–22 | 19–24 y 0–0,5 | Apoyo breve al reiniciar |
| Marcha hacia atrás | Derecho | 8,5–20 | 8–19 | Se invierte el orden de entrada |

Se muestran intervalos positivos relevantes en unidades del archivo. En la marcha también hay marcas puntuales. Esta lectura respalda tres decisiones independientes para nuestro juego.

1. **¿Está apoyado el pie?** Usar una ventana continua para la pose. Si se anotan dos zonas del mismo pie, unir sus intervalos solapados y conectar los extremos del ciclo cuando proceda.
2. **¿Acaba de apoyarse?** Emitir una sola transición por entrada elegible. El cruce del final de ciclo no debe crear otro impacto si el apoyo sigue activo. El sonido puede usar una marca calibrada dentro del apoyo si la primera zona que toca apenas carga peso.
3. **¿Qué respuesta corresponde?** Evaluar desplazamiento, suelo real y contexto. La misma marca puede producir hierba, salpicadura o silencio. Una corrección de pie nunca mueve el cuerpo físico.

Esta unión es una propuesta nuestra. El archivo no revela cómo Zelda decide el sonido. Tampoco basta una marca para corregir el deslizamiento espacial. La fase arregla el instante, la longitud de zancada y la velocidad de reproducción gobiernan cuánto recorre el pie.

## 5. Método de auditoría

- Se descomprimieron en memoria los recursos con los diccionarios locales de ZsDic. Para cada ASB se verificó la frontera entre cabeceras y cuerpos mediante 108 + 48 × comandos + 36 × nodos. Se contaron tipos en los 1.034 archivos.
- En Player se leyeron los desplazamientos de cada cuerpo según el tipo. Se siguieron hijos, enlaces de evento y de control temporal con un conjunto de visitados por raíz. Todos los destinos de evento fueron del tipo 10 y los temporales fueron 1.811 de tipo 12 y 520 de tipo 19. El recorrido excluye otras referencias indirectas.
- Para cada evento se convirtió su GUID a texto canónico en minúsculas y se calculó FNV-1a de 32 bits. Para el movimiento se aplicó la misma función al nombre. Se resolvieron las claves de cada BAEV mediante sus índices de nodo, listas de disparos y listas de intervalos. Un hash de 32 bits admite colisiones. No equivale por sí mismo a una prueba de ejecución.
- Se contrastó el conteo inicial de contactos por referencias a cadenas con el recorrido estructural. Ambos dan 5.431. El desglose de partes y superficies figura en la [primera inspección](ANIMACION_TOTK_2026-12-15.md).
- No se interpretaron los 919 BAEV individualmente. El inventario global de ASB, el recorrido de Player y las dos bibliotecas estudiadas en profundidad tienen alcances diferentes. Las observaciones de los demás actores proceden de sus tablas de tipos.

## 6. Qué queda fuera

No hay base en este estudio para afirmar que se use búsqueda de poses por similitud, una técnica concreta de bloqueo de pies, desplazamiento extraído del hueso raíz, predicción de trayectoria o un algoritmo especial de físicas. Tampoco se ha medido latencia real en consola. Las decisiones de ejecución y las pruebas para nuestro juego se detallan en el [plan](PLAN_ANIMACION_MS_2026-12-15.md).
