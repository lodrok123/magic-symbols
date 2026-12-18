# El Valle de los Elementos · Misión de integración

Abre **LAB_VALLE.cmd** o pulsa **L** en INICIAR.cmd. El personaje de capa roja empieza en el círculo dorado del sur. Cruza el río, pulsa **E** junto al cristal azul de las ruinas y vuelve al círculo dorado. Pulsa **E** otra vez para terminar. El resumen muestra las rutas de ida y vuelta, el tiempo de juego y los rescates.

## Primera partida

1. Muévete con **WASD** o las flechas. El norte está arriba. Pulsa **H** para ocultar o recuperar las pistas. **P** pausa y **R** empieza otra expedición.
2. Acércate a la franja naranja de un paso desde cualquiera de las dos orillas. El panel inferior indica el objetivo de las runas. Selecciona la runa con su número o el botón correspondiente. Las teclas 1 a 7 son agua, tierra, fuego, hielo, viento, rayo y naturaleza.
3. Al ponerse verde la franja, cruza por su centro. Si un paso se cierra durante el cruce, vuelves a la última orilla y conservas el cristal si ya lo recogiste. Puedes usar una ruta distinta para salir.
4. Para una partida corta, ve al paso del extremo izquierdo, pulsa **4** y cruza. Recoge el cristal en el centro de las ruinas. Regresa por el puente central usando **1** y **3** justo antes de cruzar. Completa la salida con **E**.

## Soluciones de izquierda a derecha

| Paso | Acciones | Señal que debes observar |
|---|---|---|
| Vado | **4** sobre el río | Aparecen placas de hielo durante 12 s. El fuego las derrite antes. |
| Raíces | **1**, **7** | La tierra húmeda germina y la pasarela vegetal se extiende en un segundo. |
| Pilar | **3** y esperar, o **2** dos veces | La madera pierde resistencia. Al romperse, el pilar gira y forma un paso. **1** permite apagarlo antes de que ceda. |
| Vigía, sigilo | **1**, **3** | El vapor oculta el puente 4 s. También puedes combinar hielo y viento para crear una ventisca breve. |
| Vigía, combate | **1**, **6**, **5** | Usa viento durante los 0,65 s de aturdimiento eléctrico. El vigía abandona el puesto y el puente queda libre. Si fallas, espera a que pase la descarga y vuelve a usar rayo sobre la zona mojada. |
| Compuerta | **1**, **6** y esperar | El conductor mojado alimenta la bobina y el carro mueve la reja. Otro rayo corta la alimentación. Si se secó la pieza, vuelve a mojarla. |
| Contrapeso | **2**, **5**, **2**, **5** | Cada ráfaga coloca una roca en el platillo. Una sola no basta. La plataforma sube al alcanzar el peso necesario. |

El vigía descubre al personaje en un puente sin cobertura. La alerta sube más rápido durante la huida con el cristal. Si se completa, se registra un rescate. Durante la pausa no transcurre tiempo de misión.

## Alcance técnico

La [escena 3D](../../laboratorios/ValleDeLosElementos.tscn) se abre como misión independiente. La [interfaz](../../laboratorios/valle/valle.gd) lee controles y muestra pistas. El [paisaje](../../laboratorios/valle/paisaje.gd) representa la lógica con geometría procedural, indicadores de paso, cambios de altura y efectos de lanzamiento.

La [partida](../../laboratorios/valle/partida.gd) usa el catálogo de runas y un reloj de [suelo](../../mundo/estados_suelo_3d.gd) local. Reutiliza la reacción eléctrica de [Combate3D](../../enemigos/combate_3d.gd), la [resistencia estructural](../../nucleo/materiales/elemento_estructural.gd), el [electroimán](../../objetos/mecanismos/fundicion.gd) y la [polea](../../objetos/mecanismos/sistema_poleas.gd). El integrador subdivide los pasos hasta 1/120 s. El movimiento se limita a las orillas y al ancho de cada paso. La detección del vigía es local al puente y la magia selecciona el paso próximo. El escenario usa su propio personaje y no escribe progreso en la campaña.

## Pruebas automáticas y revisión visual

Abre **PROBAR_VALLE.cmd** o pulsa **B** en el menú. El [ensayo](../../herramientas/fisica_pc2/valle.gd) repite 32 casos por frecuencia a 30, 60 y 120 Hz. Los recorridos mueven al personaje paso a paso, sin trasladarlo directamente al altar.

| Casos | Criterios |
|---|---|
| L01–L07 | Las siete soluciones llevan al altar. Recoger el cristal aún no concede la victoria. |
| L08–L14 | Siete regresos por alternativas distintas, sin rescates y con victoria en el círculo dorado. |
| L15–L20 | Alcance de las runas, agua sin congelar, rescate al fundirse el hielo, semilla seca, apagado e impactos. |
| L21–L27 | Detección, caducidad de la nube, resistencia del vigía al viento sin descarga, fin del aturdimiento, conductor seco, corte eléctrico y carga insuficiente. |
| L28–L32 | Rescate de vuelta con cristal, salida sin cristal, pausa, representación del hielo y reinicio de la escena. |

El modo valle espera 3 procesos y 96 filas. En completo_camaras son los procesos 49–51 de un total de 66 y 1163 filas. Compara los tiempos de recorrido por frecuencia. Devuelve el ZIP de Resultados. Añade una captura del resumen final y anota resolución de pantalla, rutas, controles, legibilidad de pistas y cualquier paso que parezca abierto pero impida avanzar. Las pruebas sin ventana no evalúan la composición visual ni la respuesta del teclado físico. Validación en el segundo PC pendiente.
