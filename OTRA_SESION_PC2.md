# Magic Symbols · Continuación en el segundo PC

**Entrega Cámaras PC2 · Windows x64 · Godot 4.7.2 incluido**

> Esta guía es la del paquete que se entregó. Los `PROBAR_*.cmd` y `INICIAR.cmd` que cita solo existen en ese paquete, no en el repositorio. Desde el repositorio se usan `tools/probar_fisica_todo.cmd` y los `LAB_*.cmd` de la raíz.

La prioridad es revisar D01–D40 en los procesos 64–66 y recorrer las cinco cámaras. Revisa N01–N36 en los procesos 61–63 y completa las dos rutas del molino. Revisa R01–R32 en los procesos 58–60. Después revisa S01–S40 en los procesos 55–57 y completa el Santuario por impulso y por conducción. Revisa A01–A40 en los procesos 52–54. Revisa las combinaciones, la caducidad de las capas y el comportamiento de enemigos en las ejecuciones 46–48. Revisa F01–F05 y B01–B08 en los registros 07 y 08. Se mantienen los ensayos de viento, química, flotación y mecanismos. El segundo PC ejecuta las simulaciones y la revisión jugable. Esta entrega todavía no tiene resultados del segundo PC.

## Para empezar la otra sesión

Puedes copiar este mensaje a la sesión que tenga abierta la carpeta MagicSymbols.

> Lee OTRA_SESION_PC2.md y docs/fisica_local/PLAN_PC2.md. Comprueba si ya existe un informe completo de esta entrega en Resultados. Si falta, ejecuta PROBAR_TODO.cmd y espera al resumen. Revisa los registros y compara 30, 60 y 120 Hz. Distingue fallos funcionales, errores de carga, rendimiento y avisos al cerrar. Conserva los resultados originales antes de modificar código. Indica qué salas has probado en pantalla y cuáles siguen pendientes. Devuélveme el ZIP de resultados y un resumen de incidencias reproducibles.

Si recibiste una actualización, extrae su carpeta MagicSymbols sobre la copia de pruebas y acepta reemplazar los archivos coincidentes. En una instalación nueva, extrae el paquete completo en una ruta corta como `C:\MS`. Comprueba que `project.godot`, `PROBAR_TODO.cmd` y la carpeta `tools` estén juntos. El análisis de referencia no necesita repetirse.

## Qué ejecutar

| Entrada | Alcance | Resultado previsto si termina completa |
|---|---|---|
| `PROBAR_TODO.cmd` | Batería completa, incluidas las catorce parciales | 66 ejecuciones, 1163 filas de medición |
| `PROBAR_CAMARAS.cmd` | D01–D40 a 30, 60 y 120 Hz | 3 ejecuciones, 120 filas |
| `PROBAR_MOLINO.cmd` | N01–N36 a 30, 60 y 120 Hz | 3 ejecuciones, 108 filas |
| `PROBAR_REBOBINADO.cmd` | R01–R32 a 30, 60 y 120 Hz | 3 ejecuciones, 96 filas |
| `PROBAR_SANTUARIO.cmd` | S01–S40 a 30, 60 y 120 Hz | 3 ejecuciones, 120 filas |
| `PROBAR_VINCULOS.cmd` | A01–A40 a 30, 60 y 120 Hz | 3 ejecuciones, 120 filas |
| `PROBAR_VALLE.cmd` | L01–L32 a 30, 60 y 120 Hz | 3 ejecuciones, 96 filas |
| `PROBAR_INTERACCIONES.cmd` | J01–J36 a 30, 60 y 120 Hz | 3 ejecuciones, 108 filas |
| `PROBAR_VIADUCTO.cmd` | E01–E32 a 30, 60 y 120 Hz | 3 ejecuciones, 96 filas |
| `PROBAR_FUNDICION.cmd` | U01–U24 a 30, 60 y 120 Hz | 3 ejecuciones, 72 filas |
| `PROBAR_CARGAS.cmd` | Flotadores y mecanismos a 60 Hz | 2 registros, 13 controles nuevos sin filas de medición adicionales |
| `PROBAR_MONTANA.cmd` | M01–M18 a 30, 60 y 120 Hz | 3 ejecuciones, 54 filas |
| `PROBAR_PUENTES.cmd` | Caminos del juego y P01–P16 a 30, 60 y 120 Hz | 4 ejecuciones, 48 filas |
| `PROBAR_VIENTO.cmd` | V01–V12 a 30, 60 y 120 Hz | 3 ejecuciones, 36 filas |
| `PROBAR_QUIMICA.cmd` | Q01–Q08 en procesos independientes | 8 ejecuciones, 8 resúmenes con detalle en los registros |
| `INICIAR.cmd` | Diecisiete salas manuales y accesos a diagnóstico | Evaluación visual y funcional |

Para una sesión automatizada de PowerShell, desde la raíz de la copia extraída, ejecutar `powershell.exe -NoProfile -File .\herramientas\fisica_pc2\ejecutar.ps1`. Es el mismo lanzador sin la pausa final del CMD. Cada proceso tiene un límite de 15 minutos. El lanzador continúa tras una incidencia. No lanzar las baterías en paralelo si se quiere comparar rendimiento.

## Resumen de las pruebas

| Orden completo | Qué se verifica | Qué mirar en caso de fallo |
|---|---|---|
| 01–10 | Balsa, cobertura, propiedades, reactivos, agua, vapor, flotador, mecanismos y dos recorridos del embarcadero | Distinguir fallos de carga de escena de fallos de reglas. Verificar calado, visión, atraque y desbloqueo del cofre. |
| 11–19 | Carga del casco, cadenas de bisagras y transmisión a tres frecuencias | Revisar calado, escora, separación entre eslabones, topes, inversión de carga y deriva tras reiniciar. |
| 20–21 | Dos repeticiones adicionales del agua | Comparar junto a la ejecución 05. Registrar los tres tiempos y su mediana. |
| 22–29 | Q01–Q08 · conductores superpuestos, puente helado, cuerda, polea, cambios de fase, condensación, cobertura y 20 ciclos de restauración | Verificar que se conserva el agua, que quitar una fuente no cancela otra y que no se duplica la apertura. |
| 30–32 | V01–V12 · viento, vela, banderín y vapor a tres frecuencias | Comparar el sentido, el abrigo parcial y total, el balance de vapor y la independencia respecto a los efectos gráficos. |
| 33 | Control de caminos del juego | Revisar rutas fijas, hielo, altura, bloqueos y tiempos del A*. |
| 34–36 | P01–P16 · soporte, salto y puentes | Comprobar deriva, transferencia de velocidad, desvío inmediato, cruce con ocupantes y cierre. |
| 37–39 | M01–M18 · La Montaña | Revisar masa, reacciones, adherencia, rodadura e impulso. |
| 40–42 | U01–U24 · La Fundición | Comprobar calor, electricidad, magnetismo y clima. |
| 43–45 | E01–E32 · El Viaducto | Revisar reparto de peso, pérdida de apoyos, caída y reparación. |
| 46–48 | J01–J36 · Interacciones | Revisar secuencias de runas, terreno y decisiones de los enemigos. |
| 49–51 | L01–L32 · Valle de los Elementos | Verificar siete idas, siete regresos alternativos, rescates y victoria. |
| 52–54 | A01–A40 · Taller de Vínculos | Revisar transporte, uniones, articulaciones, resonancia, apilado y puerta. |
| 55–57 | S01–S40 · Santuario del Tiempo | Verificar historiales, suspensión, reconstrucción, química y recorridos completos. |
| 58–60 | R01–R32 · Rebobinado | Revisar juntas, agarre, red química y puerta al cambiar el pasado. |
| 61–63 | N01–N36 · Molino | Revisar energía, reducción, combustión y ambas rutas. |
| 64–66 | D01–D40 · Cámaras | Comprobar luz, adhesión, hidráulica, invernadero y las tres soluciones finales. |

Las 1163 filas corresponden a 81 medidas de física, 8 resúmenes químicos, 36 medidas de viento, 48 de plataformas y puentes, 54 de materiales, 72 de Fundición, 96 de El Viaducto, 108 de interacciones, 96 del valle, 120 del taller, 120 del santuario, 96 de rebobinado, 108 del molino y 120 de las cámaras. El control de caminos tiene registro propio. Las frecuencias son pasos de simulación, no imágenes por segundo.

**Referencia histórica del primer PC.** En una versión anterior se registraron 364 comprobaciones superadas de 365. La desviación estaba en el tiempo del agua, con 4,80 y 4,19 ms por paso frente al objetivo inferior a 4 ms. También hubo avisos de recursos al salir de Godot. Estos datos no validan los cambios posteriores del depósito y el viento.

## Revisión manual mínima

Empezar por [Las cámaras del alquimista](docs/fisica_local/CAMARAS_PC2.md) con LAB_CAMARAS.cmd. Después revisar [El molino de las nubes](docs/fisica_local/MOLINO_PC2.md) con LAB_MOLINO.cmd. Después revisar el [rebobinado del Taller](docs/fisica_local/REBOBINADO_PC2.md) con LAB_VINCULOS.cmd y Retroceso. Después revisar el [Santuario del Tiempo](docs/fisica_local/SANTUARIO_PC2.md). Abre LAB_SANTUARIO.cmd. Comprueba los tres cruces y el rebobinado químico. Revisa el [análisis local](docs/fisica_local/TIEMPO_LOCAL.md) antes de ajustar parámetros.

Seguir con el [Taller de Vínculos](docs/fisica_local/TALLER_PC2.md). Abre LAB_VINCULOS.cmd. Enlaza las barras y completa el circuito y la placa. Comprueba también el salto sobre los bloques.

Seguir con [El Valle de los Elementos](docs/fisica_local/VALLE_PC2.md). Abre LAB_VALLE.cmd. Recoge el cristal con E en las ruinas y vuelve al círculo dorado por otro paso. Pulsa E y anota ambas rutas y los rescates.

Seguir con [Interacciones](docs/fisica_local/INTERACCIONES_PC2.md). En LAB_INTERACCIONES.cmd pulsa 1, 6 y Espacio. Repite con R, I, 1, 6 y Espacio.

Seguir por [El Viaducto](docs/fisica_local/VIADUCTO_PC2.md). Pulsa 8 en la sala inicial y observa el fallo en cadena. R repara ambos tramos.

Continuar con [La Fundición](docs/fisica_local/FUNDICION_PC2.md). Pulsar 1 y 5 en la sala y esperar cinco segundos.

Seguir por [Cargas y humedad](docs/fisica_local/CARGAS_PC2.md) desde la opción 7 de `INICIAR.cmd`.

Continuar con [La Montaña](docs/fisica_local/MONTANA_PC2.md). En `LAB_MONTANA.cmd` pulsar 4, 4, 5 y Espacio. Confirmar que solo el carro azul alcanza la meta.

Seguir con **Pasos del río** con `LAB_PUENTES.cmd`. Mover la ficha azul con WASD y saltar desde el borde con Espacio. Alternar giro y elevación con 3 y 4. Bajar el puente sur con 2 y pedir que se levante durante el cruce del enemigo. Después abrir ambos, devolver el enemigo al inicio con 5 y levantar el norte con 1 antes de que lo alcance. Confirmar el desvío al sur.

1. **Canal del Viento** · `LAB_VIENTO.cmd`. Pulsar 3 y 6 para comparar la nube protegida con el banderín expuesto. Volver a pulsar 3 para subir la pantalla. Probar 4 y 5 para girar y recoger la vela, y 7 para ocultar el vapor sin detener el cálculo.
2. **Depósito** · `LAB_DEPOSITO.cmd`. Usar 1, esperar la apertura, pulsar 2, abrir y cerrar con 3, pulsar 4 dos veces, después 5 y 6. Comprobar la recuperación de 35 L y el cierre. Repetir con F5 y F9 durante el ciclo.
3. **Embarcadero** · opción 1 de `INICIAR.cmd`. Probar la puntería real sobre el cuenco, la tinaja y la vela. Confirmar pérdida y recuperación de visión del arquero, deshielo, atraque y apertura con E.

## Qué devolver

Guardar el archivo `Resultados\Fisica-*.zip` de la ejecución completa. Contiene `LEER.txt`, `modo.txt`, `resumen.csv`, los registros y, si se obtuvieron mediciones, `medidas.csv`. El modo completo actual es `completo_camaras`. Si se interrumpió la sesión, conservar la subcarpeta `informe`. No hace falta enviar los perfiles de partida.

El estado RENDIMIENTO puede aparecer aunque el lanzador termine con código 0. Revisar también la columna aviso_cierre. Ante un fallo, anotar identificador, frecuencia, acción, resultado esperado, resultado observado y primer error del registro. Adjuntar captura si es visual. El ZIP automático no incluye las observaciones manuales.

Con Python 3 disponible se puede generar un informe Markdown junto al ZIP mediante `python herramientas\analizar_pc2.py "Resultados\nombre-del-archivo.zip"`. Python es opcional para ejecutar la batería.

## Documentación técnica

- [Plan, tolerancias y lectura de resultados](docs/fisica_local/PLAN_PC2.md)
- [Plataformas, navegación y casos P01–P16](docs/fisica_local/PUENTES_PC2.md)
- [Viento, abrigo, presión y controles V01–V12](docs/fisica_local/VIENTO_PC2.md)
- [Química, sensores, balance de agua y casos Q01–Q08](docs/fisica_local/QUIMICA_Y_CONTACTOS.md)
- [Estudio de física, herencia, uniones y datos agregados](docs/fisica_local/README.md)

Los estudios incluyen propuestas que siguen pendientes. El canal guía la balsa sobre un eje, la tela es una cadena amortiguada y el depósito usa un indicador de visibilidad. El embarcadero sí incluye un arquero. Los datos de investigación describen configuraciones observadas, sin reconstruir el algoritmo interno del juego de referencia.
