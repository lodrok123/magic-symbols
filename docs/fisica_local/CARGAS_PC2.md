# Cargas y humedad · Protocolo del segundo PC

Ejecuta `PROBAR_CARGAS.cmd` o usa **C** en el menú. El modo `cargas` genera dos registros a 60 Hz y un resumen. En la batería completa `completo_interacciones` son las ejecuciones 07 y 08. Las 13 comprobaciones nuevas se leen en los registros. Se mantienen 48 procesos y 503 filas de medición en la batería completa. Si falta un identificador de éxito, el lanzador marca la ejecución como incompleta aunque el proceso devuelva cero.

## Comparación visual

1. Abre `INICIAR.cmd`, elige **7** y pulsa **3** dentro de la sala. Reinicia el conjunto y pulsa **Frenar / soltar balanza** hasta ver «Frenada».
2. Pon una pieza a la izquierda y tres a la derecha. Pulsa **Material izq.** una vez para pasar de piedra a metal. Los dos lados deben marcar 3,000 unidades de carga. Suelta el freno y comprueba el equilibrio.
3. Pulsa **Mojar** a la izquierda. El metal cambia de color sin ganar masa. Moja una vez la derecha. Las piedras pasan a 3,060 y se pierde la indicación de equilibrio aunque el rozamiento sostenga las piezas.
4. Moja otra vez la derecha. Con 3,120 unidades ese lado debe bajar. Seca dos veces. Recuperar la masa original deja la balanza libre en su posición actual. Pulsa **R** para volver al centro.

## Implementación y controles

La [balanza](../../objetos/mecanismos/conjunto_mecanico_3d.gd) trata cada platillo como un lote de piezas iguales. Cambiar material sustituye el lote por otro seco. Cambiar cantidad conserva la humedad del lote. La tara de cada plato es 0,8 y una piedra seca vale una unidad. La fricción equivale a 0,08 unidades. B01–B03 verifican el freno y las masas, B04–B06 la humedad y el inicio del movimiento, B07–B08 el secado y el reinicio. Consulta las [pruebas de mecanismos](../../herramientas/prueba_conjuntos_mecanicos.gd).

En los [flotadores](../../objetos/flotador_3d.gd), el agua aplicada mediante hechizo aumenta proporcionalmente la masa y la densidad efectiva. La inmersión por sí sola conserva la calibración del nivel. El calor retira media dosis de humedad. Los cuerpos atrapados en hielo ignoran estos cambios hasta liberarse. La balanza y los flotadores limitan esta interacción a mojar y secar. La combustión y la fusión quedan fuera de este ensayo.

Las [pruebas de flotación](../../herramientas/prueba_flotador.gd) verifican previsión sin efectos secundarios (F01), saturación del tronco a densidad 0,945 (F02), incremento de la fracción sumergida superior a 0,12 tras cuatro segundos (F03), caja hueca independiente (F04) y retorno a masa y densidad secas (F05).

Devuelve el ZIP de Resultados. Si la lectura o el color fallan, añade una captura con ambos platillos. Ejecución y comprobación visual pendientes en el segundo PC.
