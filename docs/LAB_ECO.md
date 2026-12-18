# Eco · percepción y lógica de sala

Ejecuta [LAB_ECO.cmd](../LAB_ECO.cmd) desde Windows. El laboratorio carga el Bosque con datos de usuario separados en `output/eco_app`. La cámara observa la placa y la compuerta del cauce. La protagonista está lejos para aislar la audición.

1. Pulsa **U** para romper una tinaja sobre la placa. Comprueba que el goblin la pisa y la compuerta permanece cerrada.
2. Pulsa **L** para activar el sello mientras la placa esté pisada. También puedes hacerlo antes del impacto.
3. Pulsa **Y** para emitir un impacto en el origen o espera a que el goblin vuelva. La compuerta se cierra un segundo después de soltar la placa.
4. Prueba a apagar y volver a encender el sello en menos de un segundo con la placa pisada. La compuerta debe permanecer abierta. **Fin** sale del laboratorio.

## Avisos de campamento

Pulsa **O** cuando ambos estén tranquilos. La jugadora aparece cerca del primer goblin y el segundo queda cegado durante cinco segundos. Vuelve a pulsar **O** en cuanto el primero la vea. Observa los estados de ambos en el panel. El testigo puede perseguirla y el compañero investiga el último punto comunicado. Si la dejas cerca, ambos podrán verla y atacarla al recuperar la visión.

Un ruido genera una interrogación y una aproximación al 85 % de la velocidad de marcha. Al llegar, el goblin mira a ambos lados hasta dos segundos. Durante los últimos 0,8 segundos baja la prioridad del estímulo y después vuelve a su rutina. El límite total sigue siendo de seis segundos.

El primer avistamiento de un goblin móvil que se delata genera un aviso de seis casillas alrededor del testigo, sujeto a la misma atenuación que los demás sonidos. El aviso prevalece sobre distracciones y permite acercarse a velocidad de marcha normal. El receptor solo puede dar otro aviso si él mismo detecta a la jugadora. El sistema se habilita con la escucha del mapa mediante `eco=si`.

## Qué se ha estudiado

Se inspeccionaron nombres de campos y nodos de los datos extraídos de TOTK. Las cadenas internas permiten localizar conceptos. No determinan el orden de evaluación, las fórmulas ni los valores usados en ejecución.

| Archivo local bajo Descargas/Games | Indicios | Decisión para el prototipo |
|---|---|---|
| Perception/GlobalSetting/Default.game__perception__GlobalSetting.bgyml | HearingRainyNoiseRatio, HearingCaveScaleRatio, SightMistRatioParam | El emisor puede variar el alcance por oyente. Se conserva la visión del juego. |
| Logic/AncientSwitch_WithArea_d934.logic.module.ainb | SensorHitInfo, ActorNum, HoldGeneralDelayBool | Separar detección de presencia y tiempo de cierre. |
| Logic/OperateORFixInputTrueWithReset.module.ainb | OperateOR, OperateAND, Reset | Combinar señales y recordar el resultado hasta el reinicio. |
| Logic/OperateGameDataAddRefCounterWhileTrue.module.ainb | OperateANDPulse, TriggerGameDataAddInt | Distinguir cambios de estado de señales mantenidas para evitar activaciones repetidas. |
| Logic/SwuitchShutter_Logic_ee65.logic.module.ainb | Open, Opened, Closed, EventFinish | Separar la orden de apertura de la presentación de la compuerta. |

## Integración

[Combate3D](../enemigos/combate_3d.gd) recibe una posición de impacto, un radio en unidades del mundo y un multiplicador de audición. La intensidad es 1 menos distancia dividida por alcance. Un impacto débil no desplaza otro más fuerte mientras se investiga. El límite es seis segundos, con hasta dos de espera al llegar. La visión, el cebo y la huida del fuego tienen prioridad. Los valores son de diseño propio.

[LogicaSala](../objetos/mecanismos/logica_sala.gd) recibe nombres únicos y un mínimo de entradas activas simultáneas. Uno equivale a OR, el total a AND. La memoria opcional mantiene la salida hasta reiniciar, momento en que se vuelven a evaluar las entradas físicas. Si hay retardo, la sala debe llamar a avanzar(delta) en cada fotograma. La señal cambio solo se emite al cambiar la salida.

El [escenario](../herramientas/prueba_eco.gd) usa el goblin, Pulsador3D y Compuerta3D reales. La compuerta regula el cauce. La prueba comprueba su estado lógico, sin medir caudal. U crea y rompe una tinaja, Y simula un impacto y L acciona el pulsador mágico. El guardado del circuito y la edición gráfica de conexiones quedan fuera de esta versión.

## Prueba automática en PowerShell

```powershell
$env:APPDATA = "$PWD\output\eco_app"
.\tools\Godot_v4.7.2-stable_win64.exe --headless --fixed-fps 30 --path . --log-file "$PWD\output\eco.log" --script res://herramientas/prueba_eco.gd
```

## Configurar una plantilla

En el texto de la plantilla del generador, adapta las coordenadas. El dique requiere una casilla de cauce. En el laboratorio se prepara una temporalmente.

```text
; pieza placa pulsador 11 33 modo=presencia eco=si salida=dique
; pieza sello pulsador 10 32 modo=magia salida=dique
; pieza dique compuerta 12 32 minimo=2 demora=1
```

- `eco=si` activa una escucha común para los goblins del mapa. Esa placa de presencia admite goblins vivos. Las placas con peso mínimo siguen midiendo peso. Las demás placas conservan sus condiciones.
- `salida` enlaza un pulsador con la compuerta indicada. Evita controlar el mismo dique mediante otras reglas. El circuito establece su estado inicial.
- `minimo` indica el número de entradas simultáneas. Si se omite, hacen falta todas. Con 1 basta cualquiera. `demora` retrasa el cierre en segundos. `memoria=si` mantiene la salida durante la sesión hasta reiniciar el circuito por código.

### Audición

[AudicionSala](../enemigos/audicion_sala.gd) calcula cada escucha por separado. Un obstáculo que bloquee la línea de visión del terreno o un muro mágico reduce el alcance al 45 %. El multiplicador ambiente vale 1 por defecto y se puede ajustar por código. No hay conexión automática al clima.

| Estímulo | Radio base en casillas |
|---|---:|
| Paso en hierba | 0,8 |
| Tierra | 1,1 |
| Roca | 1,5 |
| Madera | 1,9 |
| Agua sin puente | 2,2 |
| Impacto de hechizo contra suelo, muro u objetivo | 3,5 |
| Tinaja frágil | 4 |
| Explosión de barril | 9 |

Correr multiplica el radio de paso por 1,8. La previsión del hechizo y el final de alcance no producen estímulos. La audición es independiente del volumen de sonido del equipo.
