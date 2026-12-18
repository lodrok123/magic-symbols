# Cómo conectar la química y la física de Magic Symbols

Investigación local del 15 de diciembre de 2026. Complementa el [estudio de física](README.md) y el [análisis previo de reactividad](../ROMFS_REACTIVIDAD_TOTK_2026-12-14.md). El objetivo es que un cambio de material produzca una consecuencia que la jugadora pueda observar, aprovechar y revertir.

## Primer puzle propuesto · el depósito y la reja

El agua baja un cubo que levanta una reja. La jugadora hiela el contenido para conservar el peso aunque abra el desagüe. El primer golpe de calor funde el hielo. El siguiente evapora líquido, aligera el cubo y genera una nube que puede ocultarla. Si condensa la nube sobre un recipiente, recupera solo el volumen que ha entrado. Un desvío de agua permite repetir la tentativa si la nube se disipa.

**Lo que ya existe.** [ConjuntoMecanico3D](../../objetos/mecanismos/conjunto_mecanico_3d.gd#L257) convierte el contenido del receptor en masa en cada actualización. [CircuitoTuberia](../../objetos/mecanismos/circuito_tuberia.gd#L83) registra depósito, líquido en tránsito, receptor y drenaje. [SistemaPoleas](../../objetos/mecanismos/sistema_poleas.gd#L33) resuelve el movimiento. La prueba PC2 de transmisión cambia una masa de forma directa. Falta comprobar el ciclo químico con la pieza real.

**Predicción estática.** Tras reiniciar, con los valores por defecto, sin tercera carga, relación 1 y polea libre en reposo, la diferencia de masa es 0,8 + 5V − 2. El rozamiento estático equivale a 0,08. Con V mayor de 0,256 empieza a bajar el cubo. Con V menor de 0,224 empieza a subir si tiene recorrido. Entre ambos límites puede quedarse en reposo. El estado abierto se determina aparte cuando el desplazamiento supera 1,3. No equivalen el inicio del movimiento y la apertura. Comprobar la capacidad calculada a partir de la malla antes de fijar volúmenes del puzle.

**Integración.** Conservar en el circuito la propiedad del contenido. Separar líquido libre y hielo, sumar ambos para el peso y permitir drenar solo el líquido. El calor debe seguir la prioridad de [ReaccionesAgua3D](../../mundo/reacciones_agua_3d.gd#L61). Registrar la cantidad transferida a la nube y descontarla del cubo una vez. [VaporMaterial](../../mundo/vapor_material_3d.gd#L78) hoy devuelve al agua del mundo. Para un cubo, añadir un receptor con capacidad que devuelva el volumen aceptado. Si la nube contiene aportes de varias fuentes, conservar su procedencia o impedir la mezcla en este primer ensayo.

El balance debe sumar depósito, tránsito, líquido del cubo, hielo, vapor restante, drenaje y pérdidas declaradas. La condensación ya aceptada está dentro del receptor y no vuelve a sumarse. Si una parte vuelve al agua exterior, contabilizarla como salida del circuito. No sumar simultáneamente esa salida y el agua exterior al verificar el circuito.

## Datos que cambian las decisiones

La [auditoría cruzada](../../herramientas/auditoria_interaccion_local.py) leyó los 15.049 paquetes locales de actor, los paquetes comunes y las configuraciones externas. [Resultados completos](interacciones.json). Se siguieron referencias de padres con prioridad del valor más próximo, sin intentar reproducir el cargador. De 3.337 actores con referencia química, 3.186 proporcionaron una lista de partes no vacía. Los otros 151 quedan indeterminados en este análisis. La lectura no produjo excepciones ni referencias ausentes en las cadenas recorridas.

Se distinguieron 282 perfiles con 290 partes y 143 rutas de materiales resueltas en el conjunto examinado. Las cifras siguientes no son frecuencias de aparición durante una partida. Un perfil compartido cuenta una vez al estudiar materiales y una vez por actor al estudiar uso. Un campo ausente queda indeterminado.

| Evidencia local | Qué aprender | Aplicación propia |
|---|---|---|
| De 77 materiales con IsBurn activo, 40 tienen IsBurnOut activo, 32 lo desactivan y 5 lo omiten. Hay 24 con IsBurn e IsNoExtinguish activos. | Prender, apagarse y agotarse requieren decisiones independientes. | Una cuerda se consume, un brasero se apaga y un puente esencial puede chamuscarse sin desaparecer. Mantener el contagio por contacto actual. |
| 46 materiales referencian el producto de fuego habitual y 26 el de aire caliente. Son recuentos que pueden solaparse. | Una reacción puede generar más de un efecto de juego. | Una fuente térmica autorizada alimenta un ascenso de aire para mover una tela o aliviar una carga. No toda partícula de fuego empuja. |
| 47 materiales declaran conducción. Entre ellos, 38 niegan magnetismo, 6 lo afirman y 3 lo omiten. Cuatro conductores marcan NoElectrifyWater. | Recibir electricidad, transferirla al agua y responder al magnetismo son decisiones distintas. | Un terminal aislado puede alimentar una puerta sin convertir toda la piscina en parte del circuito. |
| 22 materiales tienen simultáneamente combustión y conducción. | No usar una sola categoría excluyente por objeto. | Una pieza húmeda puede transmitir un pulso y secarse más tarde. Definir qué estado gane si llegan dos efectos en el mismo paso. |
| 23 materiales activan congelación general, cinco la de agua fría y dos la de clima frío. Hay un caso con congelación general desactivada y por agua fría activada. | El medio que origina el cambio importa. | Distinguir impacto de hielo, inmersión y ambiente. Empezar por inmersión frente a impacto, sin implementar estaciones. |
| En 215 de 290 partes está activa la opción de usar la masa rígida principal y en 241 la de volumen principal. | No duplicar fuentes de peso y volumen cuando la pieza ya las proporciona. | Leer el inventario del cubo. No mantener un segundo contador de agua en el receptor de hechizos. |
| En 282 partes el modo de viento es el general. Las otras ocho se reparten entre humo, vela, carro y cancelación. | Una misma corriente puede tener respuestas distintas. | Compartir dirección e intensidad entre gas, vela y tela. El gas se transporta, la vela aplica una fuerza y la tela indica el viento. |

### Dónde situar los sensores

En 205 actores aparece un nombre físico explícito en una parte química. En 159 ese nombre coincide con un sensor de la cadena de controladores. En 132 coinciden además los nombres del conjunto de sensores. En 10 hay coincidencia con un cuerpo. Las coincidencias no son excluyentes. En 46 queda algún nombre sin resolver por igualdad literal. No asumir que una referencia de nombre siempre indica una colisión sólida.

Solo 12 actores resueltos declaran más de una parte en la lista consultada. Uno contiene dos referencias de material distintas, vinculadas por nombre a dos sensores. Esto justifica reservar la división en partes para decisiones reales. En el cubo bastan una boca que recibe agua y calor y un cuerpo que transmite peso. La cuerda puede conservar [su propio comportamiento](../../objetos/cuerda_3d.gd#L211). No añadir sensores nuevos a todo el escenario.

### Tres problemas del juego que merece la pena verificar primero

1. **Conducción compartida.** [NexoRayo3D](../../objetos/nexo_rayo_3d.gd#L146) escribe un booleano por casilla y lo borra al desconectar. [Reactivo3D](../../objetos/objetos_3d.gd#L1019) lo utiliza y [Lava3D](../../objetos/lava_3d.gd#L394) también escribe directamente en el mismo diccionario. Si se admiten dos fuentes superpuestas, retirar una podría cancelar la otra. Verificarlo en una casilla seca y con agua. Si se reproduce, registrar fuentes por identificador estable y casilla, con altas y bajas idempotentes. Mantener [la búsqueda de red](../../magia/hechizo_vivo.gd#L1808) y su presupuesto.
2. **Vapor visible frente a vapor que oculta.** [CoberturaVapor](../../mundo/cobertura_vapor.gd) mide tramos de vapor de suelo. [VaporMaterial](../../mundo/vapor_material_3d.gd) tiene un campo de concentración diferente. El segundo no entra en esa consulta. Proponer un muestreo tridimensional de la línea de visión, recortado al volumen de la nube. Si una única emisión está representada en ambos sistemas, contar una sola contribución. Las partículas decorativas siguen sin dar cobertura. El aire debe poder apartar la nube y devolver la visión.
3. **Condensación desplazada.** [CampoGas3D](../../mundo/campo_gas_3d.gd#L74) transporta concentración con el viento. La condensación actual vierte en la posición global del nodo y reduce todas las celdas proporcionalmente. Tras empujar una nube, el agua puede volver a su origen visual. Medir el centro de concentración antes y después. Para el piloto, usar la intersección del receptor con las celdas de gas, limitar la transferencia a ese volumen y conservar el resto.

## Pruebas que se proponen para el segundo PC

Los [ocho ensayos](../../herramientas/fisica_pc2/quimica.gd) están preparados para el paquete del depósito. Se añaden a las 21 ejecuciones anteriores. Ninguna comprobación siguiente se ha ejecutado en este PC. Q03 comprueba la respuesta de la cuerda sin recorrer una sala de campaña. Q07 usa el indicador de línea de visión del laboratorio. El depósito tiene su propio campo de gas y la condensación espacial se aplica a su colector. El vapor de campaña conserva el comportamiento anterior.

| Caso | Preparación y acción | Criterio observable |
|---|---|---|
| Q01 | Dos conductores en una casilla seca. Desactivar A dos veces y luego B. | Sigue conectada hasta retirar B. Repetir invirtiendo el orden. |
| Q02 | Repetir Q01 con agua bajo el puente y después con hielo. | Distinguir el camino por agua del aportado por cada objeto. El estado final coincide con el de la casilla sin piezas. |
| Q03 | Cuerda seca, mojada, helada y en llamas. Repetir previsión e impacto. | La previsión concuerda con la transición. Un objeto próximo sin contacto no prende por contagio. |
| Q04 | Receptor en reposo a 0,22, 0,24 y 0,26 de volumen. | Dirección inicial según el cálculo, sin exigir apertura instantánea. |
| Q05 | Llenar, helar, abrir desagüe, fundir y evaporar. | El hielo conserva peso. El primer calor no evapora. La presión sobre la polea cambia al salir masa. |
| Q06 | Viento sobre vapor, después frío con receptor casi lleno. | Recuperación limitada por capacidad y proximidad. La parte rechazada permanece en la nube. |
| Q07 | Comparar vapor de suelo, material, ambos de una emisión y partículas solas. | La misma emisión no duplica opacidad. Las partículas solas no impiden la visión. |
| Q08 | Guardar a mitad del ciclo, recargar y repetir 20 veces. | Se conserva el balance descontando pérdidas explícitas. No aparecen recompensas ni señales de apertura duplicadas. |

Registrar causa, fuente, receptor, estado anterior y posterior, masa, líquido, hielo, vapor, pérdidas y cambios de conexión. Comparar por tiempo de simulación. No trasladar a Godot los valores de fotogramas ni los coeficientes del archivo de referencia como si fueran unidades calibradas.

## Física más allá de la flotación y las uniones

Se leyeron 13.193 archivos adicionales de cinco carpetas de Phive, sin fallos de lectura. El [inventario de firmas](binarios.json) detecta nombres de tipos terminados en cero una vez por archivo. El [lector](../../herramientas/auditoria_binarios_phive.py) no cuenta instancias, reconstruye geometría ni identifica la frecuencia de ejecución. Las 36 fichas de Ragdoll de esta inspección son archivos de configuración y no aportaron firmas binarias. Parte de este conjunto ya figuraba en el censo anterior. No sumar ambos totales como si fuesen disjuntos.

| Sistema | Evidencia y límite | Qué cambiar en Magic Symbols | Prueba discriminante |
|---|---|---|---|
| Colisión compuesta | En 3.034 archivos de cuerpos estáticos, 2.833 contienen la firma de malla, 2.206 la de cápsula y 1.780 la de caja. Pueden coincidir en un mismo archivo. | [ColisionPieza](../../mundo/colision_pieza.gd) ya separa contornos a la altura de un personaje. Conservarla para caminar. Para partes móviles añadir formas sencillas por pieza y reservar un sensor independiente para recibir magia. | Un arco debe permitir pasar por debajo y la bandeja superior debe poder recibir agua aunque esté fuera de la franja del personaje. |
| Navegación entre sectores | En 2.470 de 2.560 archivos de navegación conectada aparecen firmas de malla y grafo de grupos. En 2.466 se observa una firma de conexión entre sectores. Los 44 de navegación ordinaria también incluyen malla y grafo. | [Caminos3D](../../mundo/caminos_3d.gd) ya actualiza la cuadrícula por eventos. Cuando un puente bascule, activar el enlace solo con apoyo estable, altura y anchura suficientes. Separar caminos para personajes de distinto tamaño si el mapa lo necesita. | Hacer que un enemigo espere mientras el puente está a medio bajar. Al completar el apoyo debe cruzarlo y dejar de planificar el cruce al levantarlo. Medir refrescos y reconstrucciones. |
| Personaje y superficies | Entre 176 fichas de controlador hay 20 con ajuste de desatasco de bordes, 14 con pendiente máxima y 10 con información de velocidad sobre dinámicos. | Usar la velocidad del punto de apoyo en la transición entre balsa, muelle, hielo y salto. Aplicar el desplazamiento del soporte una vez. | Comparar el centro y la punta de una plataforma que gira. Al bajarse no debe conservar un desplazamiento que se vuelva a aplicar al siguiente paso. |
| Cuerpo congelado | En la familia de 672 configuraciones de Ragdoll hay 41 declaraciones de escala de fricción congelada y 41 de escala de masa congelada. No se deduce el signo del cambio. | Separar rigidez, resistencia al deslizamiento y respuesta al empuje. [Flotador3D](../../objetos/flotador_3d.gd#L113) se inmoviliza al quedar atrapado en agua helada. Un objeto escarchado sobre suelo libre puede seguir moviéndose. | Comparar hielo que rodea la base y simple escarcha. Conservar la masa de una pieza sobre una placa salvo transformación explícita. |
| Ajuste de pies | El censo registra 25 perfiles de ajuste de pies, con capas de consulta, umbrales de contacto y control de cintura. | Utilizar el apoyo físico para colocar pies sobre rampas y tablas que se inclinan. La corrección de animación no debe decidir dónde puede caminar el personaje. | Una tabla se inclina mientras la jugadora permanece quieta. Verificar los dos pies y el centro de colisión por separado. |
| Viento, vela y tela | De 203 perfiles de reacción de tela, 149 declaran arrastre fuerte y 144 un umbral de inicio de viento fuerte. La presencia del campo no confirma que esté activo. | [CampoViento](../../presentacion/vfx/toy/campo_viento.gd) ya calcula flujo alrededor de obstáculos para presentación. Extraer la parte de dirección y obstrucción a una consulta independiente de los gráficos. Mantener la turbulencia visual opcional. Aplicar fuerza sobre el punto de la vela para generar giro en un flotador libre. | Tras una pared, comparar cinta, nube y empuje. Desactivar los efectos gráficos y repetir. La fuerza y la posición final deben coincidir. |
| Reacción al movimiento | La tabla global distingue arrastre, rodadura y aterrizaje. La de agua diferencia entrada, salida, ascenso, descenso, desplazamiento y giro. Es evidencia de canales de respuesta, sin implicar fuerzas distintas. | [Flotador3D](../../objetos/flotador_3d.gd#L186) ya contempla entrada y estela. Separar eventos de giro, reposo y salida, con dos umbrales para evitar repeticiones. | Rotar sin desplazamiento lineal, detener, reanudar y salir del agua. Contar una señal de entrada y otra de salida sin disparos por pequeños rebotes. |

### Orden de integración recomendado

1. Verificar el registro eléctrico y la equivalencia entre previsión y reacción. No modificar una regla global si se puede resolver por pieza.
2. Conectar depósito, cambios de fase y visión en una única sala. Registrar masa, apertura, gas y línea de visión juntos.
3. Hacer que la misma dirección de viento gobierne vela, nube e indicación visual, con la simulación independiente de la calidad gráfica.
4. Integrar apoyo sobre cuerpos móviles y navegación de puentes después de recibir las medidas del segundo PC. Dejar el ajuste de pies y las reacciones de tela para cuando el apoyo y las fuerzas sean estables.
