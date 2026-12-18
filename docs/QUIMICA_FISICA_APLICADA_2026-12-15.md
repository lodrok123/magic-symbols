# Química y física aplicadas a Magic Symbols

15 de diciembre de 2026 · Propuesta de laboratorio

## Sala jugable

Abrir [LAB_EMBARCADERO.cmd](../LAB_EMBARCADERO.cmd). El lanzador usa una carpeta de datos separada en TEMP. El mapa está en [Embarcadero.txt](../mundo/datos_nivel/mapas/Embarcadero.txt) y las opciones de la sala en [embarcadero.gd](../laboratorios/embarcadero.gd).

1. Dispara agua con flecha a la tinaja a la izquierda de la salida. El agua avanza por el canal. La balsa espera si falta profundidad en el tramo siguiente.
2. Usa fuego sobre el cuenco central y sitúate al otro lado de la nube respecto al arquero. El agua permite rellenar el cuenco.
3. Prueba viento en el sentido del recorrido y a contracorriente. La velocidad se limita al intervalo de 0,75 a 2,25 u/s. El impulso se desvanece en dos segundos como máximo. El hielo en la casilla de la balsa o en la siguiente impide avanzar hasta el deshielo.
4. Vuelve al extremo del canal junto al inicio y pulsa E junto al cofre atracado.

Para repetir el ensayo desde la raíz en PowerShell, usar `& .\tools\Godot_v4.7.2-stable_win64.exe --headless --path . --fixed-fps 15 --script res://herramientas/escenario_embarcadero.gd | Out-Host` con APPDATA apuntando a una carpeta de pruebas. El ensayo lanza flechas sin gravedad para aislar las reacciones, aplica el hielo en la simulación y entrega el impacto de viento al receptor mediante el lanzador. La puntería manual y el equilibrio de la sala requieren una partida con imagen.

## Qué trasladar de Zelda

La [presentación de 2017 sobre Breath of the Wild, recogida por Famitsu](https://www.famitsu.com/news/201703/02128158.html) distingue elementos y materiales. Los elementos se modifican entre sí y cambian el estado de los materiales. Dos materiales pueden chocarse físicamente sin que haga falta definir una reacción química para esa pareja. Para el juego, una caja encendida transmite fuego a una cuerda porque emite calor. Una caja fría del mismo tipo solo la empuja si la geometría lo permite.

La [charla de 2024 sobre Tears of the Kingdom, resumida por Game Developer](https://www.gamedeveloper.com/programming/how-nintendo-did-the-impossible-with-tears-of-the-kingdom-s-physics-system) explica el problema de unir piezas cuando una de ellas impone su movimiento al resto. La lección práctica es decidir quién mueve cada pieza. Cuando dos cuerpos libres deben influirse mutuamente, usar fuerzas y restricciones. Cuando una pieza garantiza el paso por una sala, conservar su recorrido y permitir que el entorno module el avance.

El [informe local de configuraciones](ROMFS_REACTIVIDAD_TOTK_2026-12-14.md) documenta por separado material, capacidades y productos de transformación. Es evidencia de relaciones entre datos. El orden de ejecución de TOTK queda sin verificar.

## Primer experimento · el embarcadero

Colocar un cuenco lleno en la orilla, un arquero al otro lado y una balsa con cofre. La jugadora decide cuándo gastar el agua para cubrir su desplazamiento. Si se adelanta, el vapor se disipa antes del cruce. Si espera a que el cofre esté cerca, puede recogerlo mientras el arquero pierde la referencia. Dejar una ruta larga con cobertura fija para poder recuperarse si falla. Verificar primero que el cuenco genera vapor de suelo en la línea de visión.

1. **Aislar la química.** Usar la balsa actual sin cambios. En [CoberturaVapor](../mundo/cobertura_vapor.gd) la cobertura intermedia está desactivada por defecto. El [escenario R0](../herramientas/escenario_r0.gd) la activa. Medir el tramo entre arquero y jugadora al margen de las casillas de ambos. Comparar 0,9 y 1,1 casillas cubiertas con el umbral actual de 1. Comprobar pérdida y recuperación de visión en [Combate3D](../enemigos/combate_3d.gd). Una flecha ya disparada debe atravesar la nube. El cuenco vacío no debe generar otra nube.
2. **Aislar la física.** En una copia de la sala sin arquero, añadir a [Balsa3D](../objetos/balsa_3d.gd) una opción de laboratorio para consultar la corriente de [AguaSim3D](../mundo/agua_sim_3d.gd). Proyectar su componente horizontal sobre la dirección normalizada hacia la siguiente casilla. Probar una velocidad objetivo de `clamp(vel + k * proyeccion, 0.5 * vel, 1.5 * vel)` solo cuando el calado permite avanzar. Empezar con k igual a cero como control y calibrarlo con la corriente medida. Mantener el atraque y el bloqueo por casilla. Esta ayuda garantiza el recorrido incluso a contracorriente. Reservar la deriva libre para [Flotador3D](../objetos/flotador_3d.gd), en salas con colisión de suelo.
3. **Combinar.** Medir el tiempo desde que se forma la nube hasta que vuelve la visión y el tiempo que se tarda en cruzar la zona expuesta. Si la cobertura dura menos que el cruce más rápido, acercar el cuenco o acortar la zona expuesta antes de modificar la duración global del vapor.

| Ensayo | Resultado que se busca |
|---|---|
| Corriente favorable, lateral, nula y contraria con igual calado | La favorable acorta el viaje, la lateral y la nula conservan el tiempo base, la contraria lo alarga |
| Siguiente casilla seca y corriente favorable | La balsa queda varada y reanuda el avance al recuperar profundidad |
| Llegada al muelle y posterior vaciado | Una sola señal de atraque y cofre accesible |
| Vapor decorativo, vapor de suelo y nube disipada | Solo el vapor de suelo intermedio con longitud suficiente corta la visión en esta prueba |
| Salir del laboratorio y entrar en campaña | Se restaura el valor previo de la opción estática de cobertura |

Partir de las pruebas de [cobertura](../herramientas/prueba_cobertura_vapor.gd) y [flotación](../herramientas/prueba_flotador.gd). Añadir una prueba específica de la balsa guiada. Los ensayos de esta tabla son propuestas pendientes de ejecución.

## Segundo experimento · una transformación persistente

Mantener el piloto de telaraña del [plan de reactividad](PLAN_REACTIVIDAD_2026-12-14.md). Probar dos soluciones con costes distintos. El fuego despeja el paso y consume la fibra. El hielo seguido de rotura permite recuperarla. Validar en laboratorio antes de situarlo en una zona donde quizá aún falte la runa. Guardar la causa de la rotura y el estado de recogida para que recargar antes de recoger conserve el producto y recargar después no lo duplique.

Posponer las uniones libres entre objetos hasta tener un puzle que necesite transmitir fuerzas en ambos sentidos. El [tronco del estanque](../objetos/tronco_estanque_3d.gd) ya convierte la profundidad en un paso estable. Mantener esa garantía en la ruta principal.
