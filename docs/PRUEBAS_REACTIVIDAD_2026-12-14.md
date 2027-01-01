# Auditoría de reactividad · 14 de diciembre de 2026

> **HISTÓRICO (27/12/2026).** Documento de su fecha: describe el proyecto como era entonces y puede contradecir lo de hoy. Lo que vale está en `docs/DECISIONES_VIGENTES.md` y en el código. Se conserva porque queda algo suyo sin cerrar o sin recoger en otro sitio.

[Plan](PLAN_REACTIVIDAD_2026-12-14.md) · [Investigación y fuentes](INVESTIGACION_BOTW_TOTK_2026-12-14.md) · [Registros locales de las ejecuciones](../output/auditoria_zelda/)

Godot 4.7.2 estable, Windows, ejecución sin interfaz sobre el árbol de trabajo basado en `0ae9c80c`. Se aisló APPDATA en `output/auditoria_zelda` para separar los datos de las pruebas. No se modificó la lógica del juego. Los resultados son de casos preparados. La campaña desde el menú, el renderizado y el rendimiento en la máquina objetivo quedan pendientes.

## Ejecuciones

Se cuenta cada línea que empieza por OK una vez por script en su configuración de referencia. Los avisos de diferencias se contabilizan aparte. Las repeticiones de previsión y puente sin frecuencia fija no se suman. Los nombres enlazan con el escenario reproducible.

| Prueba | Líneas OK | Fallos declarados | Observación |
|---|---:|---:|---|
| [Propiedades](../herramientas/prueba_materia_propiedades.gd) | 74 | 0 | Predicados, estados y tabla |
| [Reactivos 1](../herramientas/prueba_materia_reactivos.gd) | 26 | 0 | Compatibilidad del contrato |
| [Reactivos 2](../herramientas/prueba_materia_reactivos_2.gd) | 37 | 0 | 13 diferencias informativas |
| [Reactivos 3](../herramientas/prueba_materia_reactivos_3.gd) | 54 | 0 | Un error de script. Resultado parcial |
| [Suelo](../herramientas/prueba_reacciones_entorno_suelo.gd) | 47 | 0 | Incluye límites de estados |
| [Objetos](../herramientas/prueba_reacciones_entorno_objetos.gd) | 107 | 0 | Incluye cuenco y surtidor |
| [Enemigo](../herramientas/prueba_reacciones_entorno_enemigo.gd) | 86 | 0 | Cuatro errores de material en el renderizador sin interfaz |
| [Previsión](../herramientas/prueba_prevision_reaccion.gd) | 51 | 0 | 30 fps fijos. Dos errores de material en el renderizador sin interfaz |
| [Tronco puente](../herramientas/prueba_tronco_puente.gd) | 40 | 0 | 30 fps fijos, Bosque 01 y montaje sintético |
| [Giro del molino](../herramientas/escenario_molino_giro.gd) | 25 | 0 | 30 fps fijos, Q9 del laboratorio de agua |
| **Total de referencia** | **547** | **0** | **Un error de script y seis mensajes de error del renderizador** |

El [registro del molino](../output/auditoria_zelda/escenario_molino_giro_30.log) distingue tres respuestas. Con impulso de hechizo habilitado se alcanzaron 2,97 rad/s y hubo señal. Con agua circulando, la magnitud estable fue 3 rad/s y el cierre del grifo tardó 12,6 s de simulación en parar la rueda. Sin la opción de hechizo, el golpe alcanzó 1,93 rad/s, se detuvo a los 3,4 s y no activó la señal. El [registro del puente](../output/auditoria_zelda/prueba_tronco_puente_30.log) comprueba el cruce de la jugadora y del goblin, además de la geometría. No son mediciones del tiempo de ejecución en el equipo.

## Diferencias reproducidas

[prueba_materia_reactivos_2.gd](../herramientas/prueba_materia_reactivos_2.gd) compara tres receptores, dos estados y seis elementos. Entre seto y tronco hay 16 coincidencias y 8 diferencias. En barril hay 7 coincidencias y 5 diferencias. **23 coincidencias y 13 diferencias en 36 combinaciones seleccionadas**. Son avisos expresamente informativos. En seto y tronco se compara la acción. En barril se compara si acepta el impacto frente a la existencia de una respuesta del material. No extrapolar la proporción a todos los objetos del juego.

| Id | Pieza y estado | Entrada | Decisión efectiva en la prueba | Tabla genérica | Política propuesta para R2 |
|---|---|---|---|---|---|
| D01 | Seto sano | Agua | Ninguna | Crece | Reservar crecimiento para brotes. Probar humedad opcional en R5 |
| D02 | Seto sano | Hielo | Ninguna | Congela | Probar señal de escarcha sin cambiar colisión |
| D03 | Seto sano | Rayo | Prende | Ninguna | Conservar ignición como excepción explícita |
| D04 | Seto sano | Viento | Ninguna | Agita | Probar movimiento de hojas sin interceptar |
| D05 | Tronco sano | Agua | Ninguna | Moja | Probar humedad en una variante libre, sin alterar cruces obligatorios |
| D06 | Tronco sano | Hielo | Ninguna | Escarcha | Señal visual opcional. Mantener el comportamiento de paso |
| D07 | Tronco sano | Rayo | Prende | Chamusca | Mantener ignición del papel actual y reflejarla al apuntar |
| D08 | Tronco sano | Tierra | Ninguna | Astilla | Reservar para madera rompible marcada |
| D09 | Barril apagado | Agua | No acepta | Moja | Conservar la decisión específica del objeto |
| D10 | Barril apagado | Hielo | No acepta | Escarcha | Considerar solo una señal de superficie |
| D11 | Barril apagado | Tierra | No acepta | Astilla | Conservar el papel actual |
| D12 | Barril encendido | Hielo | No acepta | Apaga | Registrar la excepción y revisar su previsión en laboratorio |
| D13 | Barril encendido | Viento | No acepta | Aviva | Mantener el comportamiento y explicitar la diferencia |

La prueba usa el tipo `tronco` de Reactivo3D. El tronco puente dirigido es otra clase. Validar por separado. Estas propuestas no son decisiones ya implantadas. Una señal decorativa nunca debería anunciar un cambio de estado inexistente.

## Incidencias que condicionan la lectura

1. **R0 prioritario.** [prueba_materia_reactivos_3](../herramientas/prueba_materia_reactivos_3.gd) imprime cero fallos pero Godot registra `Invalid call. Nonexistent 'String' constructor` en [TrampaPared3D._ready, línea 122](../objetos/trampa_pared_3d.gd#L122). Ahí se convierte el resultado de consultar `estilo`. [MundoFalso](../herramientas/prueba_puzle.gd) no declara esa propiedad en la clase revisada. Es una causa probable que debe aislarse con un mundo sin estilo y otro con estilo de ruinas. Exigir inicialización completa y ausencia de errores de script antes de dar esta prueba por limpia.
2. En escenas completas hay mensajes de material nulo del renderizador de prueba `dummy`, avisos de UID con ruta alternativa y avisos de recursos de presentación. Separar por origen y contrastar en ejecución gráfica antes de descartarlos. El código de salida por sí solo resulta insuficiente.
3. [Objetos del entorno](../herramientas/prueba_reacciones_entorno_objetos.gd) mide unos 9 s para la nube del cuenco y comprueba vaciado y recarga. Los 4 s de [EstadosSuelo3D](../mundo/estados_suelo_3d.gd) describen un marcado individual. La pieza vuelve a marcar. No sustituir la duración observada por la constante.
4. La prueba de previsión comprueba que la representación concuerda con la previsión calculada. No garantiza por sí sola que todos los impactos reales concuerden con ella. Esa segunda comparación corresponde a R2.

## Reproducción en PowerShell

Desde la raíz, elegir el nombre del script sin extensión. Usar una ruta de perfil distinta por ejecución si se comparan partidas. El ejemplo usa 30 fps fijos para los escenarios. Para las pruebas de materia y entorno se omitió `--fixed-fps 30` y se usó un límite de 1800 fotogramas.

```powershell
$prueba = 'prueba_prevision_reaccion'
$directorio = Join-Path $PWD "output/auditoria_zelda/repetir/$prueba"
New-Item -ItemType Directory -Force $directorio | Out-Null
$anterior = $env:APPDATA
try {
    $env:APPDATA = $directorio
    $log = Join-Path $directorio 'resultado.log'
    $argumentos = "--headless --fixed-fps 30 --path . --log-file `"$log`" --script res://herramientas/$prueba.gd --quit-after 3600"
    $motor = Start-Process -FilePath '.\tools\Godot_v4.7.2-stable_win64.exe' -WindowStyle Hidden -ArgumentList $argumentos -PassThru -Wait
    $motor.ExitCode
    Select-String -Path $log -Pattern '^FALLOS|^COMPROBACIONES|^SCRIPT ERROR|^ERROR:|^AVISO DIFERENCIA'
} finally {
    $env:APPDATA = $anterior
}
```

Para automatizar la aceptación exigir un resumen terminal válido, cero fallos, cero errores de script y clasificación explícita de los errores del motor. El límite de fotogramas puede cortar una ejecución sin que haya concluido la prueba.

## Segunda serie · Validación de los ocho expedientes

[Expedientes](EXPEDIENTES_REACTIVIDAD_2026-12-14.md) · [Flujo de trabajo](FLUJO_REACTIVIDAD_2026-12-14.md) · [Resultados locales](../output/auditoria_zelda_avanzada/)

Godot 4.7.2, sin interfaz, 30 fps fijos, límite de 5400 fotogramas y APPDATA aislado por prueba. Las repeticiones e instrumentos de diagnóstico se excluyen del recuento. Los archivos .log son evidencias locales y pueden no viajar con un checkout de Git.

| Escenario | Correctas | Fallos | Qué valida |
|---|---:|---:|---|
| [Contacto de fuego](../output/auditoria_zelda_avanzada/prueba_contacto_fuego.log) | 21 | 0 | Contacto frente a proximidad, papel mojable, receptor seco y controles |
| [Partida entera](../output/auditoria_zelda_avanzada/prueba_partida_entera.log) | 24 | 0 | Tiempo restante del suelo, escarcha, exclusión del hielo de agua y lectura anterior |
| [IA y obstáculos](../output/auditoria_zelda_avanzada/prueba_ia_fuego_obstaculos.log) | 27 | 1 | La entidad evita el fuego. El plazo de llegada en el claro abierto falla. **14/12:** plazo de 60 s andando, decidido con Pablo; pasa 29/0 y llega a los 40,9 s |
| [Conjuntos mecánicos](../output/auditoria_zelda_avanzada/prueba_conjuntos_mecanicos.log) | 49 | 0 | Equilibrio, topes, agua en tránsito, montaje y rearme |
| [Laboratorio agua y vapor](../output/auditoria_zelda_avanzada/prueba_agua_vapor_completo.log) | 25 | 0 | Balance experimental, versiones de textura, partículas y superficie |
| **Serie avanzada** | **146** | **1** | Cinco escenarios nuevos. Sin contar los de la primera serie |

### A00 · Diagnóstico de persecución alrededor del fuego

**Reproducción.** Caso 3 de [la prueba original](../herramientas/prueba_ia_fuego_obstaculos.gd). Primera ejecución, [repetición](../output/auditoria_zelda_avanzada/repeticion/prueba_ia_fuego_obstaculos.log) y [traza del propio escenario](../output/auditoria_zelda_avanzada/traza/prueba_ia_fuego_obstaculos.log) coinciden. El goblin parte de (3,4), el objetivo está en (7,4) y la barrera ocupa (5,3), (5,4) y (5,5). Se obtiene camino por la fila 6. El goblin llega a (4,5) al terminar la ventana, sin entrar en el fuego ni huir. La traza muestra movimiento continuado, de modo que la celda final por sí sola no demuestra un atasco.

**Medición adicional.** Se añadió instrumentación a una [copia aislada](../output/auditoria_zelda_avanzada/medicion_ia.gd) bajo output. Las [24 muestras](../output/auditoria_zelda_avanzada/medicion_ia.log) recogen escala temporal 1, multiplicador 1, estado persigue, velocidad base de carrera 2,61954 y avance real 0,31185 u/s. [Combate3D](../enemigos/combate_3d.gd#L2287) reemplaza la carrera por la marcha walk02 para el modelo goblin_warrior_chibi en persecución. [v_base](../enemigos/combate_3d.gd#L1239) usa zancada y duración del clip.

**Cota independiente del algoritmo de navegación.** Separación inicial de 4 × 2,3 = 9,2 unidades. El criterio exige quedar a 1,2 + 0,6 = 1,8. Incluso en línea recta hay que recorrer 7,4 unidades. Con la marcha medida en 12 s solo se recorren 3,7422. El mínimo ideal es 23,73 s antes de considerar el rodeo. La zona de fuego de ensayo dura 30 s por defecto, de modo que prolongar únicamente el tiempo de observación podría dar un falso positivo cuando el fuego desaparezca.

**Decisión propuesta.** Separar la prueba geométrica, la prueba de progreso con el peligro activo y la expectativa de ritmo de juego de 12 s. Mantener el requisito histórico visible hasta decidir si la marcha pausada sigue siendo la intención. No acelerar a todos los enemigos ni relajar el plazo global como consecuencia de este diagnóstico. Para una prueba de navegación parametrizada, obtener duración de ruta de referencia, margen de giro y duración del peligro antes de iniciar. Conservar el pasillo sin salida como control.

**Control de marcha completado.** En una [segunda copia](../output/auditoria_zelda_avanzada/control_marcha_ia.gd) se mantuvo el fuego 90 s, se permitió observar hasta 65 s y se registró la velocidad base de walk02. El [registro](../output/auditoria_zelda_avanzada/control_marcha_ia.log) muestra 0,31185 u/s y llegada entre 40,53 y 41,04 s de simulación, intervalo determinado por las muestras cada 15 fotogramas. Recorrió (3,4) → (4,5) → (4,6) → (5,6) → (6,6) → (6,5), sin pisar el muro ni huir. El control terminó con cero fallos. La navegación funciona en este montaje y el plazo original continúa incumplido. La decisión pendiente es si la marcha elegida permite la experiencia de persecución deseada.

## Tercera serie · Transformaciones y economía tras revisar el RomFS

[Investigación](ROMFS_REACTIVIDAD_TOTK_2026-12-14.md) · [Plan RF01–RF11](PLAN_REACTIVIDAD_2026-12-14.md). Godot 4.7.2 sin interfaz, 30 fps fijos, perfiles locales aislados. Sin cambios en las reglas ni en las expectativas de las pruebas.

| Ejecución | Líneas OK | Fallos declarados | Salida |
|---|---:|---:|---:|
| [Botín](../output/auditoria_zelda_avanzada/prueba_botin.log) | 81 | 0 | 0 |
| [Síntesis](../output/auditoria_zelda_avanzada/prueba_sintesis.log) | 120 | 7 | 1 |

> **14/12:** contrato acordado con Pablo (mochila 12, +4 y máximo 24; la capucha oculta el pelo que la pueda atravesar). Con las expectativas ajustadas, la prueba pasa 130/0.

La prueba de botín confirma el caso unitario de seda, las alternativas del seto quemado y que la telaraña quemada no concede carbón. Incluye una consulta deliberada de tabla inexistente. No cubre la transferencia de dos productos de una sola pieza con aceptación parcial seguida de recarga.

### Diagnóstico de síntesis

- [La prueba](../herramientas/prueba_sintesis.gd) contiene seis aserciones con capacidades antiguas en las líneas 255, 257, 388, 400, 534 y 540. [Estado](../nucleo/estado.gd#L17) ya define base 12 y máximo 24. [Mejoras](../nucleo/mejoras.gd#L94) aplica cuatro por nivel en esta configuración. La prueba aún espera base 8, primera mejora 12 o máximo 20. El caso de guardado introduce base 10 y espera 14, pero la reconstrucción actual limita la base inferior a 12 y registra 16. Distinguir la migración de partidas antiguas de las partidas nuevas y decidir su contrato antes de ajustar expectativas.
- La séptima aserción, líneas 337–338, exige que la capucha oculte exactamente pelo. [La configuración](../arte/modelos/ropa.json) incluye también pelo_bajo. [Ropa3D](../jugador/ropa_3d.gd) consulta los datos de la prenda base. Separar las subcondiciones de existencia, modelo y zonas de ocultación para no esconder fallos simultáneos.
- Las siete discrepancias son compatibles con datos de referencia desactualizados. No demuestran por sí mismas un fallo de transformación, ni autorizan a declarar las pruebas superadas. Repetir después de acordar el contrato. No se modificaron las pruebas originales.

**Siguiente control propuesto RF09.** Reservar un único hueco libre y configurar dos productos incompatibles en un receptor de ensayo. Recoger, guardar, cargar, liberar espacio y reintentar dos veces. Comprobar la suma de inventario y saldo pendiente por identidad del objeto. La prueba solo pasa si al final se obtiene exactamente la cantidad prevista de cada producto y la pieza queda consumida una sola vez.
