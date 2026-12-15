# El Viaducto · Resistencia y colapso

Abre LAB_VIADUCTO.cmd o pulsa **I** en INICIAR.cmd. La marca dorada identifica el apoyo seleccionado. Al empezar hay una caja en el centro del tramo izquierdo y está seleccionado el apoyo central. El panel indica la fuerza actual, la capacidad restante y el daño acumulado por sobrecarga o impactos.

## Experimentos manuales

Cada fila parte del estado inicial. **R** sustituye pilares, cables y tableros por piezas secas, restablece los tramos y reanuda el reloj. Conserva la selección, el número de cajas y su posición. Para recuperar exactamente la configuración inicial, vuelve a abrir la sala.

| Acción | Qué observar |
|---|---|
| Pulsa **8** y espera dos segundos. | Al retirar el pilar central, el cable recibe unos 2256 N frente a su capacidad de 1500 N. Debe ceder en unos 0,8 s y los dos tramos deben inclinarse hacia el centro. |
| Pulsa **1**, **7** y **8**. | Se selecciona el apoyo derecho. Solo debe caer el segundo tramo. |
| Pulsa **3** y después **9** antes de dos segundos. | El pilar se enciende y pierde capacidad. El agua apaga el fuego y detiene la pérdida. La sección dañada se recupera con R. |
| Pulsa **4** y espera siete segundos. | El cable central congelado pasa a 525 N de capacidad. Debe romperse y el pilar debe sostener los dos tramos. |
| Pulsa **6** dos veces. | El primer impacto acumula un 56 % de daño. El segundo rompe el pilar. |
| Pulsa **5** dos veces. | El tablero gana 49 kg. Una tercera dosis no aumenta la masa. |
| Desplaza las cajas con **A** y **D**. Pulsa **T**. | Cambian la inclinación, el tramo cargado y las reacciones en los apoyos. |
| Pulsa **P**, pulsa **2** cinco veces y reanuda con **P**. | Seis cajas provocan sobrecarga. Pulsa **2** una vez más para descargar antes de reparar con **R**. |

## Implementación

El [elemento estructural](../../nucleo/materiales/elemento_estructural.gd) consulta el [estado de material](../../nucleo/materiales/estado_material.gd). La capacidad nominal depende del material, la sección y la longitud. El fuego reduce la sección útil un 19 % del valor inicial por segundo. El hielo multiplica la capacidad por 0,35. Un impacto acumula daño cuadrático en función del impulso y la capacidad. La sobrecarga añade daño mientras la fuerza supere el límite. La rotura queda registrada con su primera causa.

El [modelo del viaducto](../../objetos/mecanismos/viaducto.gd) distribuye el peso de cada tablero de 5 m entre sus extremos. El peso propio se reparte por igual. Cada caja representa 180 kg y su contribución depende de la distancia al apoyo opuesto. El centro recibe las reacciones de ambos tramos. Un pilar y un cable intactos soportan respectivamente el 75 % y el 25 % de la carga. Si falla uno, el otro asume el total. La deformación vertical se aproxima mediante rigidez y relajación.

La [escena 3D](../../laboratorios/el_viaducto.gd) representa cada tablero como un tramo rígido. Si pierde un extremo, gira alrededor del otro. La caída vertical está limitada a 3,3 m. Las cajas permanecen sujetas al tramo. El reparto de cargas es cuasiestático y no incluye impactos de escombros, flexión continua ni colisiones de cuerpos libres. Los parámetros sirven para puzles del juego. La sala es independiente de los puentes y las rutas de enemigos de campaña.

## Batería para el segundo PC

Ejecuta PROBAR_VIADUCTO.cmd o pulsa **E** en el menú. El [ensayo](../../herramientas/fisica_pc2/viaducto.gd) usa el reloj externo de 30, 60 y 120 Hz con subpasos de hasta 1/120 s.

| Casos | Criterios |
|---|---|
| E01–E08 | Sección y longitud, resistencia de materiales, sección nula, impactos y persistencia de la rotura. |
| E09–E15 | Masa seca, suma de fuerzas, apoyo compartido, reparto, signo de la inclinación y simetría. |
| E16–E22 | Absorción, saturación, debilitamiento, apagado, colapso por fuego, hielo y transferencia al pilar. |
| E23–E28 | Redundancia, caída de un tramo, pivote, fallo central entre 0,7 y 0,9 s y parada en el fondo. |
| E29–E32 | Sobrecarga, reparación, pausa y correspondencia entre la escena y el modelo. |

El modo viaducto debe devolver tres ejecuciones y 96 filas. En completo_interacciones son las ejecuciones 43–45 de un total de 48 con 503 mediciones. Conserva el ZIP de Resultados y anota aparte las teclas, el apoyo seleccionado y cualquier fallo visual. La validación en Godot queda pendiente del segundo PC.
