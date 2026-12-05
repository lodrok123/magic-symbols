# Piloto de arte del entorno

**Ficha de la V1 archivada.** La escena actual del lanzador es el [bosque antiguo V2](PILOTO_BOSQUE_ANTIGUO_V2_2026-12-05.md). Para ejecutar esta V1, abrir `laboratorios/PilotoArteEntornoV1.tscn` con F6; sus capturas se conservan sin cambios.

5 de diciembre de 2026. Escena jugable sobre LabCamaraA para probar la dirección acordada: **Tiny Glade + Kena: Bridge of Spirits**. El acabado se activa únicamente en esta escena; el juego principal conserva su configuración.

[Abrir la galería de antes y después](capturas/piloto_arte_entorno_2026-12-05/index.html). Contiene siete comparaciones desde la misma cámara y controles de lectura. Son capturas reales de Godot, sin retoque posterior.

## Abrir y comparar

Abrir `laboratorios/PilotoArteEntornoV1.tscn` en Godot y ejecutar esa escena con F6. El lanzador `tools/probar_piloto_arte.cmd` abre ahora la V2 y utiliza `GODOT_EXE` o `tools/godot_local.txt`.

| Tecla | Acción |
|---|---|
| Ctrl + F1 | Alternar entre el laboratorio anterior y el acabado piloto |
| Ctrl + 1 | Claro y sendero |
| Ctrl + 2 | Acceso al puente |
| Ctrl + 3 | Pie de escalera |
| Ctrl + 4 | Borde de bosque |
| Ctrl + 5 | Terraza e hito |
| Ins / Supr | Cambiar modo de cámara / preajuste, como en el laboratorio original |
| Esc | Liberar el cursor en cámara A |

La comparación «base» es el laboratorio anterior **con su revisión ArteBosque activa**. No representa una versión sin ninguna mejora previa. Shift + Ins sigue siendo el control heredado de esa revisión y puede interferir con esta comparación; usar Ctrl + F1 para evaluar el piloto.

## Cambios de arte

- **Suelo:** césped con menos contraste fino y saturación, manchas frías bajo las copas, humus en el borde y sendero de tierra continuo hacia el puente y la terraza. Los estados de quemado, mojado y hielo se aplican después de la mezcla artística y conservan prioridad visual.
- **Hierba:** briznas nuevas, más estrechas y curvadas, distribuidas por manchas y excluidas del recorrido. Reutilizan Hierba3D y sus respuestas al viento, pisado, quemado y crecimiento. El número de triángulos por variante no aumenta.
- **Bosque:** tres variantes de roble, segunda masa de árboles y suelo escénico fuera del mapa, dejando libre la salida del río. Las casillas sólidas del recinto interior conservan un árbol visible.
- **Sotobosque:** grupos de helechos, arbusto, hierba, flores y roca, con huecos entre ellos y exclusiones en los accesos. La mayoría del detalle se concentra en los márgenes para mantener legible el espacio de juego.
- **Talud:** tapa de contorno irregular y falda rocosa continua, acompañadas por bolos parcialmente enterrados, raíces y plantas en la coronación. Sustituyen visualmente las cajas del laboratorio; sus superficies lógicas y rampas se conservan.
- **Piedra:** material mate de contraste comprimido para rocas, peldaños y estatua; musgo en caras superiores y labio del talud. Las losas pequeñas orientan el recorrido y la estatua establece un destino visual.
- **Ribera:** grupos de plantas y cantos colocados sobre tierra seca, sin intervenir en el cauce.

De **Tiny Glade** se toma la continuidad entre materiales y encuentros; de **Kena**, la superposición de bosque, sotobosque y piedra, y el recorrido hacia un hito. Es una primera adaptación con recursos existentes, no una reproducción de sus escenarios ni de su nivel de producción.

**Agua protegida:** no se editan sus archivos, shader, fondo, lecho, color, ondas, espuma ni simulación. Tampoco se modifica la iluminación global o el posprocesado, para conservar su respuesta. La herramienta compara los materiales y todos sus parámetros inmediatamente antes y después de cada alternancia, además de comprobar que se mantiene la misma instancia del renderer.

## Comprobaciones

Herramienta `herramientas/captura_piloto_arte_entorno.gd`, con Godot 4.7.2, Forward+, RTX 3070 y ventana de 1600 × 900:

- Carga del piloto, jugador, lanzador y simulación de agua.
- Capturas base/piloto desde siete posiciones, cámara ortográfica, HUD y estados del suelo.
- Materiales del agua intactos al alternar y misma instancia de renderer.
- Rampas sin cambios; recorrido mediante movimiento real hasta el puente, cruce y ascenso por los peldaños. La llegada conserva la altura de terraza de 3,105 u.
- Cambio heredado de cámara con Ins, comparación con Ctrl + F1 y cinco visitas mediante Ctrl + 1…5.

La ejecución termina con **FALLOS: 0**, sin errores de script o shader. El registro queda en `output/piloto_arte_entorno_2026-12-05/capturas.log`; el manifiesto, en la galería. Las ondas y animaciones avanzan entre fotos, por lo que la comparación no exige igualdad de píxeles.

## Medición de rendimiento

`herramientas/medir_piloto_arte_entorno.gd` mide 120 fotogramas por vista y acabado tras otros 120 de asentamiento. Medición en ventana de 1600 × 900, RTX 3070, Forward+, sin VSync, límite de FPS ni `--fixed-fps`, con combate detenido. Los tiempos son intervalos de pared entre fotogramas, no tiempo de GPU aislado.

| Vista | Base: mediana / p95 | Piloto: mediana / p95 | Llamadas de dibujo: base → piloto |
|---|---|---|---|
| Claro | 4,86 / 9,63 ms | 6,50 / 10,95 ms | 622 → 648 |
| Escalera | 4,79 / 10,32 ms | 5,45 / 9,81 ms | 574 → 593 |
| Bosque | 4,16 / 7,01 ms | 4,77 / 8,11 ms | 343 → 381 |

El decorado añadido se agrupa en **147 lotes MultiMesh por recurso, material y zona de 6 × 6 casillas**, para permitir descarte espacial. El piloto es algo más costoso que la base en estas muestras, aunque envía menos primitivas de geometría. Es una medición local breve: falta comprobar equipo mínimo, combate, recorrido largo y otros mapas antes de fijar un presupuesto. Datos completos en `output/piloto_arte_entorno_2026-12-05/rendimiento.json`.

## Alcance y siguiente traslado

La distribución es determinista y está compuesta para este mapa de prueba. Aún hay que convertir el sendero manual, las exclusiones y la geometría del talud en reglas del generador antes de aplicarlo al resto de niveles. La altura de la hierba con función jugable debe revisarse por tipo de casilla al hacer ese traslado; el piloto no sustituye el sistema de hierba alta del juego.

Se mantienen los avisos previos del catálogo sobre siete IDs sin pieza; el piloto utiliza rutas de recursos que sí resuelven. La revisión de VFX y el acabado específico de ruinas/cuevas siguen perteneciendo a etapas posteriores.

Referencias: [Tiny Glade, Pounce Light](https://pouncelight.games/tiny-glade/), [Kena: Path to the Village, Kem Yaralioglu](https://kem1995.artstation.com/projects/eaOvew). [Diagnóstico y plan general](PLAN_ARTE_ENTORNO_2026-12-05.md).
