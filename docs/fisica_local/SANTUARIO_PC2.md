# Santuario del Tiempo · Fase 7

Abre **LAB_SANTUARIO.cmd** o pulsa **H** en INICIAR.cmd. La meta es cargar el cristal, cruzar el abismo, abrir la reja y pulsar **E** junto al altar del norte. Las marcas verdes indican pasos disponibles. Las huellas violetas muestran posiciones anteriores del objeto seleccionado.

## Primera partida por impulso

1. Pulsa **4**, **F**, cuatro veces **Espacio** y **F**. La esfera almacena 48 N·s y al liberarse debe cargar el cristal. Comprueba el cambio de color y el indicador.
2. Pulsa **2** y **G**. Avanza recto con **W** por el puente central. Tienes cuatro segundos antes de que recupere su estado anterior.
3. En la otra orilla, pulsa **5** e **I**. La polea invierte temporalmente la relación entre las cargas. Espera a que suba la reja, cruza y pulsa **E**.

## Alternativa elemental

Ve junto a la madera de la izquierda. Pulsa **6**, **C**, **C**, **N** y **Q**. El bloque mojado pesa 66,15 kg y lleva electricidad. Cruza por el puente restaurado o por la losa izquierda suspendida. Deja el bloque con **Q** en el círculo dorado junto a la reja. El peso levanta el contrapeso y la carga pasa al cristal. Espera unos tres segundos, entra y pulsa **E**.

La piedra de la derecha pesa 65 kg y también abre la reja. Para probar el rotor, selecciona **3**, espera a que el paso se ponga verde y pulsa **F**. Cruza mientras permanece inmóvil. Si pierdes un paso, la sala te devuelve a la orilla de partida con el objeto que llevabas.

## Controles

| Tecla | Acción |
|---|---|
| WASD o flechas | Desplazamiento. |
| 1–7 | Losa, puente, rotor, esfera, reja, madera y piedra, respectivamente. |
| T | Rebobina solo la selección a velocidad doble. Otra pulsación interrumpe el recorrido. Los cambios posteriores sustituyen la parte descartada. |
| F | Detiene la pieza hasta cuatro segundos. Otra pulsación la libera. Durante el rebobinado permite detenerse en el punto actual. |
| G | Recupera la forma inicial de la losa o del puente durante cuatro segundos. Al agotarse el plazo vuelve el estado anterior. |
| I | Invierte el giro del rotor o intercambia las masas de la polea durante cuatro segundos. |
| Espacio | Aplica 12 N·s a la esfera. Suspendida, almacena hasta 48 N·s. |
| Q | Recoge el bloque seleccionado si estás cerca o lo deposita en tierra firme. Debes soltarlo antes de rebobinarlo. |
| C, V, B, N | Agua, fuego, hielo y electricidad para madera o piedra. |
| E, H, P, R | Completar en el altar, cambiar la ayuda, pausar toda la sala y reiniciar. |

## Comprobaciones manuales

- Pisa sin protección la losa izquierda. Tras el rescate pulsa **1**, **T** y espera a que regrese. Si ha pasado demasiado tiempo, usa **G**. Comprueba que el rotor sigue girando mientras la losa retrocede.
- Selecciona la madera, moja y congela. Pulsa T y observa cómo se recuperan temperatura, humedad, color y masa. Un bloque que retrocede no aporta peso a la placa durante su recorrido.
- Detén el rotor cuando se ilumine el paso. Espera sobre el abismo hasta que vuelva a moverse y confirma que el rescate conserva el bloque transportado.
- Repite la entrada al altar con el cristal vacío. La puerta puede abrirse, pero la misión debe seguir activa.

## Arquitectura

El [historial](../../magia/cronica_temporal.gd) conserva hasta 480 muestras por objeto. Registra el estado previo a cada paso local y a determinados cambios instantáneos. A 60 Hz son hasta ocho segundos, algo menos si se encadenan acciones. El recorrido consume dos muestras por paso. El eco de reconstrucción utiliza una copia separada y queda fuera del historial ordinario. La vista previa muestra hasta 32 posiciones separadas por 15 muestras.

La [partida](../../laboratorios/santuario/partida.gd) integra el tiempo en pasos fijos de 1/60 s y conserva el resto entre fotogramas. Reutiliza los estados de material, el soporte estructural y el modelo de poleas. La [escena 3D](../../laboratorios/SantuarioDelTiempo.tscn) y su [presentación](../../laboratorios/santuario/santuario.gd) funcionan como misión independiente. La esfera sigue un carril y las pasarelas usan zonas de paso. El transporte es contextual. El historial no se aplica automáticamente a los cuerpos del taller ni se guarda en campaña. Consulta el [análisis local](TIEMPO_LOCAL.md).

## Pruebas automáticas

Abre **PROBAR_SANTUARIO.cmd** o pulsa la letra **O** en INICIAR.cmd. El [ensayo](../../herramientas/fisica_pc2/santuario.gd) ejecuta S01–S40 con relojes externos de 30, 60 y 120 Hz.

| Casos | Comprobaciones |
|---|---|
| S01–S10 | Historial vacío y lleno, sobrescritura, copias independientes, cambio de rama, límite y liberación de impulso. |
| S11–S20 | Aislamiento, rotura, reconstrucción y vencimiento, inversión del rotor, carga por impacto y conservación de la recompensa. |
| S21–S29 | Estados químicos, alcance, transporte, recuperación de posición, caída, rescate y cruce por losa. |
| S30–S37 | Reja cerrada, inversión, falta de energía, dos soluciones completas, rotor y carga de piedra. |
| S38–S40 | Pausa, correspondencia visual y reinicio. |

El modo santuario espera tres procesos y 120 filas. En completo_camaras son los procesos 55–57, con 66 ejecuciones y 1163 mediciones totales. Adjunta el ZIP de Resultados y anota teclas, frecuencia, recorrido y problemas de legibilidad. La validación en Godot queda pendiente del segundo PC.
