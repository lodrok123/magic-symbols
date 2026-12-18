# Física PC2 · plan de investigación y validación

El [estudio de datos locales](README.md) sirve para decidir qué hipótesis probar. Este PC conserva las fuentes de investigación, las distribuciones y el análisis de retorno. El equipo Windows de pruebas recibe los prototipos propios, el proyecto portátil y Godot. No necesita los archivos extraídos de TOTK.

**Las cámaras del alquimista.** La batería incluye 66 ejecuciones. Las tres últimas repiten D01–D40 a distintas frecuencias. [Guía de la mazmorra](CAMARAS_PC2.md). [Guía del molino](MOLINO_PC2.md). [Guía del rebobinado](REBOBINADO_PC2.md). [Guía del Santuario](SANTUARIO_PC2.md). [Guía del taller](TALLER_PC2.md). [Guía de la misión](VALLE_PC2.md). [Guía de magia, terreno y enemigos](INTERACCIONES_PC2.md). Abre LAB_CAMARAS.cmd para la revisión visual o PROBAR_CAMARAS.cmd para generar las 120 mediciones. Consulta los protocolos de [resistencia y colapso](VIADUCTO_PC2.md), [La Fundición](FUNDICION_PC2.md) y [cargas](CARGAS_PC2.md). Los ensayos quedan pendientes de ejecución en el equipo de destino.

Extraer MagicSymbols-Camaras-PC2.zip en una ruta corta. Si ya hay una copia de pruebas, extraer Actualizacion-Camaras-PC2.zip junto a la carpeta MagicSymbols y reemplazar los archivos coincidentes. Mantener el proyecto de desarrollo separado de esa copia.

- **LAB_DEPOSITO.cmd** abre la sala interactiva con botones y teclas. La línea de visión representa un observador de laboratorio. No se controla al personaje de campaña.
- **PROBAR_QUIMICA.cmd** ejecuta las ocho pruebas nuevas por separado. [Código de Q01–Q08](../../herramientas/fisica_pc2/quimica.gd).
- **LAB_VIENTO.cmd** abre el canal y **PROBAR_VIENTO.cmd** lanza 36 mediciones. [Protocolo de viento](VIENTO_PC2.md).
- **LAB_PUENTES.cmd** abre Pasos del río y **PROBAR_PUENTES.cmd** lanza la batería parcial. [Protocolo de puentes](PUENTES_PC2.md).
- **LAB_MONTANA.cmd** abre La Montaña y **PROBAR_MONTANA.cmd** genera 54 mediciones. [Protocolo de materiales](MONTANA_PC2.md).
- **PROBAR_TODO.cmd** ejecuta la batería completa. Una ejecución correcta produce 1155 mediciones físicas y ocho resúmenes de química. Cada registro de química detalla sus comprobaciones individuales.

En la sala, abrir la válvula con 1, esperar la apertura y helar con 2. Activar el desagüe con 3 y observar que la carga permanece. Cerrarlo con 3, pulsar 4 dos veces para fundir y evaporar, 5 para mover la nube y 6 para condensar. La meta es recuperar al menos 35 L en el colector tras ocultar la línea de visión y dejar la reja cerrada. F5 guarda, F9 recupera y R reinicia. El objetivo, la escala de opacidad y la duración de la ráfaga son ajustes iniciales de laboratorio.

## Plan de ejecución

Usar PROBAR_TODO.cmd desde la raíz de la copia extraída. El [lanzador](../../herramientas/fisica_pc2/ejecutar.ps1) abre un proceso aislado por ejecución. Las diez pruebas de partida comprueban balsa, cobertura, propiedades, reactivos, simulación de agua, agua y vapor, flotador, conjuntos mecánicos y los dos escenarios del embarcadero. Las nueve ejecuciones siguientes cruzan tres prototipos con tres frecuencias. Dos repeticiones completan la muestra de tres tiempos de agua. Después se ejecutan las ocho pruebas de química, viento, caminos, puentes y materiales. El menú sigue disponible para jugar manualmente.

| Bloque | Pregunta | Criterio y decisión |
|---|---|---|
| [Carga](../../herramientas/fisica_pc2/carga.gd) | ¿El peso cambia el calado y su posición cambia la inclinación? | Con casco de 0,4 m y densidad relativa 0,5 se esperan 0,20 m en vacío y 0,28 m con un 40 % de carga. Tolerancia de 0,025 m. Si falla en vacío, revisar las sondas antes de ajustar la carga. |
| [Bisagras](../../herramientas/fisica_pc2/bisagras.gd) | ¿Se mantienen los pivotes bajo un impulso lateral? | Comparar 1, 3 y 18 eslabones. El tope es de 45° y se admite hasta 50° durante el movimiento. La separación debe quedar por debajo de 8 cm. Si solo falla la cadena larga, medir acumulación de error antes de aumentar la frecuencia del proyecto. |
| [Transmisión](../../herramientas/fisica_pc2/transmision.gd) | ¿Una reducción permite elevar una carga que antes detenía el torno? | Comprobar avance con y sin carga, bloqueo, recuperación por reducción, freno, veinte reinicios y tres estados del cazo. Si el recorrido parece correcto pero hay deriva, revisar la conservación del recorrido y el reinicio. |
| Agua | ¿Es reproducible el coste observado en el primer PC? | Informar los tres tiempos, la mediana y cualquier desviación del objetivo original de 4 ms. Las lecturas antiguas de 4,80 y 4,19 ms se obtuvieron con otras tareas activas. No son un patrón de rendimiento garantizado. |

Las tolerancias son propuestas de Magic Symbols. Los 18 eslabones constituyen una prueba de esfuerzo inspirada en un conjunto observado de 18 nodos. No se ha reproducido su geometría. El casco usa carga integrada, agua en reposo y cuatro sondas. El torno representa un par constante mediante una masa equivalente que también contribuye a la inercia. El cazo modifica su masa directamente. Aún hay que conectar el par al molino, el cazo a un líquido real y probar carga libre por contacto.

## Análisis al recibir los resultados

El PC de pruebas devuelve únicamente Resultados/Fisica-*.zip. El [analizador](../../herramientas/analizar_pc2.py) lee los CSV sin extraer el contenido ni ejecutar scripts del ZIP. Desde esta carpeta de proyecto se puede invocar con Python 3 y la ruta del ZIP como único argumento. Escribe un informe Markdown junto al archivo recibido.

1. Comprobar el modo en modo.txt. La batería completa debe tener 66 filas diferentes en resumen.csv y 1163 en medidas.csv. La de química debe tener ocho en ambos archivos. La de viento debe tener tres y 36 respectivamente. La de puentes debe tener cuatro y 48. La de cámaras debe tener tres y 120. La del molino debe tener tres y 108. La de rebobinado debe tener tres y 96. La del santuario debe tener tres y 120. La del taller debe tener tres y 120. La del valle debe tener tres y 96. La de interacciones debe tener tres y 108. La de El Viaducto debe tener tres y 96. La de Fundición debe tener tres y 72. La de montaña debe tener tres y 54. La de cargas genera dos registros y dos filas de resumen sin medidas.csv. El analizador también admite las entregas de 21, 29, 32 y 36 pruebas. Si falla la compilación, conservar el registro y marcar los ensayos afectados como pendientes.
2. Separar errores funcionales, errores de ejecución, rendimiento y avisos de cierre. No promediar un fallo físico con un acierto. Revisar cada frecuencia.
3. Comparar primero las 385 filas a 60 Hz. Usar 30 y 120 Hz para detectar dependencia del paso de integración. Una amplitud pequeña entre tres fallos no indica estabilidad aceptable.
4. Antes de integrar un prototipo en campaña, confirmar su comportamiento jugable en pantalla. El ensayo automático no mide presentación, puntería, accesibilidad ni sensaciones de control.
