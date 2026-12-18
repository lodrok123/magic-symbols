# Taller de Vínculos · Fases 6 y 8

Abre **LAB_VINCULOS.cmd** o pulsa **G** en INICIAR.cmd. La sala incluye dos barras metálicas, una piedra, dos bloques de madera, una tabla y un cristal. El reto consiste en alimentar el receptor B desde la fuente A y colocar 60 kg sobre la placa. Mantén ambas condiciones un segundo y cruza la puerta.

## Primera solución

1. Empiezas con la barra 1 seleccionada. Pulsa **B**, **Tab** y **J**. La marca azul indica la referencia y el aro dorado muestra el conjunto que controlas. Debe pesar 62,4 kg.
2. Pulsa **F**, **Q** una vez y **W** ocho veces, con pulsaciones cortas y sin Mayús. Las dos barras deben quedar sobre los contactos A y B. Pulsa **F** para soltarlas y espera a que se asienten.
3. Haz clic en el centro de la barra 1, sobre A, y pulsa **4**. Comprueba que se iluminan las dos barras y que el panel indica circuito activo.
4. Selecciona la piedra 3. Repite **F**, **Q**, ocho pulsaciones de **W** y **F**. La placa debe marcar 65 kg. Espera a que suba la puerta.
5. Con las flechas, lleva al personaje de capa roja hasta la salida del fondo. Usa **Espacio** para saltar sobre las barras o rodéalas. Comprueba que aparece el mensaje final. **R** restablece el taller.

Prueba otra solución con **U** en lugar de J. La resonancia transmite energía a distancia. Ahora mueve cada barra por separado. También puedes colocar la tabla sobre la placa y apilar un bloque de madera encima, centrado sobre ella. La masa combinada en seco es de 70 kg.

## Controles de manipulación

| Teclas | Función |
|---|---|
| Clic o Tab | Seleccionar una pieza libre. Suelta el conjunto antes de cambiar. |
| F | Suspender o soltar la pieza y las piezas unidas físicamente. |
| WASD, Q y E | Mover medio metro en el plano, elevar o bajar. Mantén Mayús para pasos de 0,1 m. |
| G, Z y C | Cambiar eje Y, X o Z, girar 90° en cada sentido. Mayús reduce el giro a 15°. Eleva antes de girar. |
| V | Desplazar el conjunto suspendido hasta el origen de la pieza seleccionada si el camino está libre. Conserva orientación y estado actual. |
| T | Fijar la pieza seleccionada al mundo o liberarla. Un conjunto admite un anclaje. |
| M y N | Atraer o repeler el metal libre respecto al personaje. |
| 1, 2, 3 y 4 | Agua, frío, calor y alternancia de fuente eléctrica. El metal conduce en seco. La película húmeda también conduce mientras no esté congelada. |
| Flechas y Espacio | Caminar y saltar. Las piezas físicas pueden servir de plataformas. |
| H y R | Alternar la guía y reiniciar el escenario. |

## Símbolos de ensamblaje

Marca la primera pieza con **B**, selecciona la segunda y pulsa el símbolo. Para retirar un enlace concreto marca uno de sus extremos, selecciona el otro y usa **X**. Sin marca, X retira todos los enlaces de la pieza elegida. El anclaje se libera con T.

| Símbolo | Comportamiento |
|---|---|
| J · Unión | Bloquea las tres traslaciones y los tres giros entre piezas próximas. |
| K · Bisagra | Permite giro alrededor del eje Z inicial dentro de ±60°. |
| U · Resonancia | Comparte calor y electricidad por el enlace sin arrastrar la otra pieza. |
| L · Vínculo | Transmite desplazamiento mediante una fuerza amortiguada. |
| Y · Inversión | Transmite el desplazamiento en sentido opuesto. |
| O · Equilibrio | Aplica fuerzas verticales opuestas para reducir la diferencia de altura. |

Para inspeccionar la bisagra reinicia, pulsa B, Tab, K y F. Eleva cuatro pasos con Q y pulsa T. Una barra debe quedar anclada y la otra debe oscilar. Para probar L, Y u O repite la selección inicial con uno de esos símbolos. Levanta solo una barra y desplázala alejándola de la otra. Observa el sentido de respuesta y la amortiguación.

## Detalles técnicos y límites

El [componente de ensamblaje](../../objetos/mecanismos/ensamblaje_magico.gd) usa cuerpos rígidos, colisiones de caja, articulaciones de seis grados de libertad y bisagras de Godot. Las uniones físicas forman árboles. Se rechazan ciclos, parejas duplicadas y contactos con más de 9 cm de separación entre cajas envolventes. Las uniones físicas también conectan la [red térmica y eléctrica](../../nucleo/materiales/red_ambiental.gd).

En suspensión se congelan los cuerpos, se retiran las articulaciones y se valida cada transformación conjunta alrededor del centro de masa. Se muestrea el trayecto con intervalos máximos de 8 cm y 0,045 radianes. Las cajas alineadas con los ejes pueden rechazar movimientos ajustados de objetos inclinados. Al soltar se reconstruyen las articulaciones y vuelve a actuar la física. Los volúmenes de material son efectivos para piezas huecas y no coinciden necesariamente con el volumen visual.

La energía se limita a 100 y se recupera a 9 unidades/s al soltar. El coste por segundo es 0,8 más la masa en kg multiplicada por (0,018 + 0,006 por la distancia al personaje en metros). La traslación, el giro y los pulsos magnéticos tienen coste adicional. El límite de transporte es 165 kg. El agua cambia la masa del material absorbente y puede forzar la suelta.

La [escena del taller](../../laboratorios/taller_vinculos.gd) usa un personaje y una reserva de energía locales. La placa cuenta solo piezas depositadas y estables, incluidas las apiladas sobre el centro. La apertura se mantiene hasta reiniciar. Este montaje es independiente del inventario y los guardados de campaña. El retorno es espacial. La fase temporal queda pendiente.

## Pruebas y devolución

Abre **PROBAR_VINCULOS.cmd** o pulsa **K** en INICIAR.cmd. El [ensayo](../../herramientas/fisica_pc2/taller.gd) repite los siguientes controles a 30, 60 y 120 Hz con cuerpos de Godot y esperas por pasos físicos.

| Casos | Criterios |
|---|---|
| A01–A10 | Inventario, masa, suspensión, ascenso, giro en tres ejes, límites y coste por distancia. |
| A11–A18 | Agotamiento, recarga, barrido de obstáculos, retorno, humedad, hielo y respuesta magnética. |
| A19–A27 | Unión, centro de masa, elevación y giro del conjunto, error de separación menor de 8 cm, desmontaje, alcance, anclaje y ángulo de bisagra. |
| A28–A34 | Resonancia eléctrica, transferencia de calor, desconexión, vínculo, inversión, equilibrio y apilado. |
| A35–A40 | Controles de montaje, contactos A y B, lectura de placa, apertura, reinicio y rechazo de exceso de peso. |

El modo taller espera 3 procesos y 120 filas. En completo_camaras son los procesos 52–54 de un total de 66 con 1163 mediciones. Devuelve el ZIP de Resultados. Añade una captura de la puerta, el resultado del salto y las teclas exactas si aparecen vibraciones, penetración, pérdida de piezas o problemas de selección. La validación en Godot está pendiente del segundo PC.
