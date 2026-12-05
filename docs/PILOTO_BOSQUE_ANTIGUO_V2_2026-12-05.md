# Bosque antiguo · Piloto de arte V2

**Hay una [V3](PILOTO_ARTE_V3_2026-12-05.md) (5/12, tarde).** El lanzador `tools/probar_piloto_arte.cmd` abre ahora la V3; con `v2` abre esta.

5 de diciembre de 2026. Segunda composición solicitada por Pablo para acercarse mucho más a **Tiny Glade y Kena**, utilizando los packs de bosque ya disponibles. La escena actual del lanzador `tools/probar_piloto_arte.cmd` es esta V2.

[Galería de V1 frente a V2](capturas/piloto_bosque_antiguo_2026-12-05/index.html). Puede elegirse también el laboratorio original como imagen anterior. Las comparaciones mantienen la misma cámara A4; la panorámica adicional utiliza el preajuste A2.

## Qué cambia respecto al primer piloto

La composición adopta un **bosque antiguo con un santuario de piedra**. Las arboledas ocupan también el interior del mapa y dividen la gran explanada en claros conectados. El recorrido pasa entre masas de vegetación y roca, cruza el río y asciende hacia un arco que enmarca la estatua.

- **Árboles y profundidad:** cuatro variantes de grandes árboles de Fantasy Forest, combinadas con robles y olmos de Meadows. Se alternan fustes, escalas y copas intermedias. Las raíces se entierran y apoyan en grupos de helechos y hojarasca.
- **Volumen de terreno:** diez montículos suaves, de 0,26 a 0,40 u, modelados con la misma función que calcula el apoyo de los pies. Usan `Terreno3D.realces`; no cambian las rampas de la escalera. Hierba, plantas, troncos y rocas se apoyan a la altura correspondiente.
- **Sotobosque:** grupos más grandes de arbustos, helechos de dos variantes, hierbas de Fantasy Forest, flores, setas y madera caída. Se mantienen huecos en el recorrido y espacios de juego entre las masas.
- **Roca y musgo:** cinco variantes de roca de Fantasy Forest, con textura de musgo del pack, cobertura por orientación y variación de mundo. La normal se transforma y normaliza antes de evaluar la pendiente. Los peldaños y restos de calzada reciben menos musgo para conservar su lectura.
- **Suelo:** menor ruido fino, manchas amplias más contenidas, contacto oscuro bajo árboles y roquedos, sendero más estrecho y restos de pavimento parcialmente enterrados. La mezcla de arte se aplica antes de quemado, mojado y hielo.
- **Materiales:** shaders locales para follaje, corteza y piedra. Las hojas conservan luz directa, sombra y un relleno suave propio. La sombra terrestre se ajusta en la copia del shader de suelo; el uniforme global compartido con el agua permanece intacto.
- **Cámara entre árboles:** el follaje cercano utiliza recorte alfa alrededor de la protagonista si entra en primer plano, conservando su sombra. La colocación de los troncos también se revisa desde los giros de cámara.
- **Destino y apoyos:** arco de Lost Cave, estatua, faroles y vegetación elevada alrededor de la llegada. El talud conserva un revestimiento continuo detrás de las masas de roca.
- **Ribera terrestre:** arena menos amarilla, grupos asimétricos de plantas y cantos sobre tierra seca. El perfil en U, el fondo y el lecho del río se conservan.

Los recursos proceden de **Pure Nature Fantasy Forest / Meadows, Stylescape HD, Lost Cave y Fantasy Environment**. No ha sido necesario incorporar un pack nuevo.

## Uso y comparación

Ejecutar `tools/probar_piloto_arte.cmd` o abrir `laboratorios/PilotoArteEntorno.tscn` y pulsar F6 en Godot.

| Tecla | Acción |
|---|---|
| Ctrl + F1 | Alternar V2 y laboratorio original con ArteBosque activo |
| Ctrl + 1…5 | Claro, puente, escalera, bosque y santuario |
| Ins / Supr | Modo de cámara / preajuste |
| Esc | Liberar cursor en cámara A |

La V1 se conserva en `laboratorios/PilotoArteEntornoV1.tscn` y en su galería original. El juego principal sigue utilizando sus escenas habituales.

## Validación

`herramientas/captura_bosque_antiguo.gd` carga la escena real y captura siete posiciones antes/después, panorámica A2, cámara ortográfica, estados del suelo y HUD. La ejecución termina con **FALLOS: 0**, sin errores de script o shader.

Se comprueban los materiales del agua y todos sus parámetros inmediatamente antes/después de cada alternancia, la misma instancia de renderer, la simulación existente y las rampas sin cambios. No se editan los archivos de agua, lecho u orilla natural, ni la iluminación global o el posprocesado.

Las pruebas incluyen movimiento real hasta el puente, cruce y ascenso a la terraza de 3,105 u; colisión del tronco nuevo; registro de relieve y apoyo correcto de los pies; Ins, Ctrl + F1 y las cinco visitas. LabCamaraA usa solidez por casillas: el piloto registra también huellas de los nuevos cuerpos y las retira al volver a la base. Los cuerpos de troncos y rocas usan aproximaciones cilíndricas, con colisión de física y huella lógica coordinadas.

Registros: `output/piloto_bosque_antiguo_2026-12-05/capturas.log` y manifiesto de la galería. Las capturas son de 1600 × 900, Godot 4.7.2, Forward+ y RTX 3070. Las ondas y animaciones avanzan entre fotos.

## Rendimiento local

El decorado se agrupa en **333 lotes por recurso, material y zona**. `herramientas/medir_bosque_antiguo.gd` mide 120 fotogramas por vista y acabado tras otros 120 de asentamiento, sin VSync, límite de FPS ni `--fixed-fps`, con combate detenido y ventana de 1600 × 900 en la RTX 3070. Son intervalos de pared entre fotogramas, no tiempo de GPU aislado.

| Vista | Laboratorio: mediana / p95 | V2: mediana / p95 | Llamadas de dibujo: laboratorio → V2 |
|---|---|---|---|
| Claro | 6,02 / 11,42 ms | 9,18 / 13,91 ms | 622 → 897 |
| Escalera | 5,43 / 10,94 ms | 8,17 / 12,58 ms | 575 → 742 |
| Bosque | 4,96 / 8,46 ms | 6,11 / 9,64 ms | 341 → 485 |

La composición más densa aumenta el coste frente al laboratorio. Todas las muestras p95 quedan por debajo de 16,67 ms en esta medición breve, con las condiciones indicadas; no garantiza 60 FPS en combate, otros equipos o todos los niveles. Datos completos en `output/piloto_bosque_antiguo_2026-12-05/rendimiento.json`.

## Alcance

La composición sigue siendo un piloto para LabCamaraA. El sendero, las masas y los montículos están definidos para este mapa; su traslado al generador requiere reglas equivalentes por sala y bioma. Los avisos previos del catálogo de siete IDs sin pieza siguen presentes; todos los recursos elegidos para la nueva composición resuelven por ruta.

Los VFX conservan su implementación actual. El límite visual pendiente más claro está en la calidad y el acabado de algunos recursos de follaje, así como en generalizar la composición y comprobar su coste en el equipo mínimo; no se presenta esta escena como equivalente al nivel de producción de Kena.

Referencias: [Tiny Glade, Pounce Light](https://pouncelight.games/tiny-glade/), [Kena: Path to Village Intro, Kem Yaralioglu](https://kem1995.artstation.com/projects/eaOvew). [Diagnóstico original](PLAN_ARTE_ENTORNO_2026-12-05.md).
