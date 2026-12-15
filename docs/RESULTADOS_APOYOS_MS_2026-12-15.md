# Pisadas y continuidad de zancada · A0, A1 y A2

15 de diciembre de 2026 · Godot 4.7.2 · [Plan original](PLAN_ANIMACION_MS_2026-12-15.md)

La jugadora intermedia usa marcas de contacto en Walking y Running. Los demás modelos, clips sin perfil y recortes conservan la distancia. El enlace de zancada se limita a la pareja andar ↔ correr. El desplazamiento, la aceleración y la colisión siguen en Jugador3D.

## A0 · Corrección de la hipótesis inicial

El cálculo teórico del plan suponía reproducción a velocidad 1. En el árbol real se midieron 2,05128 para andar y 1,2 para correr, de acuerdo con VEL_CLIP_PJ en [Pj3D](../jugador/pj_3d.gd). Los ciclos efectivos son de unos 508 y 556 ms. Las piernas dan más pasos por segundo andando que corriendo, aunque avanzan menos por paso. Se ha respetado esa decisión de animación. Conviene escuchar en juego si hace falta reducir la intensidad al caminar.

[medir_apoyos.gd](../herramientas/medir_apoyos.gd) carga la jugadora a altura de laboratorio 1, precalienta el árbol y avanza manualmente diez segundos por combinación. Se toma como referencia el cruce descendente de 0,04 por la punta adelantada. El filtro espacial evita confundir la bajada de la punta trasera con una nueva pisada durante doble apoyo. Esta es una referencia geométrica sobre el esqueleto, sin anotación manual de vídeo ni medida de latencia de altavoces.

| Modo | fps | Apoyos | Distancia | Fase | Mediana A → B en fotogramas | P95 A → B |
|---|---:|---:|---:|---:|---:|---:|
| Andar | 30 | 39 | 18 | 39 | 4 → 0 | 8 → 1 |
| Correr | 30 | 36 | 25 | 36 | 3 → 0 | 6 → 0 |
| Andar | 60 | 39 | 18 | 39 | 8 → 0 | 15 → 1 |
| Correr | 60 | 36 | 27 | 36 | 5,5 → 0 | 11 → 0 |

La columna distancia simula el acumulador anterior a velocidad constante. El error A usa la emisión más cercana, de modo que puede reutilizar una emisión vecina. Para B se contrastaron además los pares por orden y lado en el CSV. Los 150 coinciden y el máximo absoluto es un fotograma. Esta comprobación cubre los ciclos estables. El arranque, las transiciones y la frenada no están incluidos en estos 150.

## A1 · Una fuente para cada pisada

[ApoyosPie](../jugador/apoyos_pie.gd) reconoce el modelo, estado, nombre de clip, duración, bucle y recorte. Usa las entradas de cada perfil en fase normalizada y detecta cruces de costura. Al reiniciar reancla la fase. Una pausa no genera impactos. Si el tramo observado supera tres cuartos de ciclo se descarta para evitar ráfagas. Una muestra de fase aislada no permite reconstruir vueltas enteras perdidas por congelaciones prolongadas.

[Jugador3D](../jugador/jugador_3d.gd) comprueba intención y desplazamiento tras choque. Consume la fase incluso sin avanzar y excluye aire, nado y voltereta. La señal pisada indica lado (1 izquierdo, 2 derecho, 0 por distancia), punto, modo y sonido. [Caminar3D](../presentacion/caminar_3d.gd) usa el punto de la punta proyectado a la altura de la jugadora, sin añadir un segundo desplazamiento lateral. En agua se consulta la superficie. No se ha añadido IK ni ajuste de altura por pendiente.

La captura con ventana en Bosque 01 v01 durante A1 pasó las cuatro rutas. Se registraron 47 emisiones de polvo en seco y 44 salpicaduras sin polvo en mojado. Los movimientos de calibración del escenario también producen pisadas. Por eso los recuentos de ruta no son el ensayo de cadencia de la tabla.

## A2 · Enlace de marcha y carrera

[ArbolAnimPj](../jugador/arbol_anim_pj.gd) permite una búsqueda temporal limitada al clip entrante. El cálculo usa la fracción recorrida entre dos impactos homólogos. Así se mantiene la alternancia aunque las marcas no estén exactamente separadas por medio ciclo. No se adelanta el reloj global ni se recorta la animación.

[prueba_transicion_pies.gd](../herramientas/prueba_transicion_pies.gd) compara veinte fases por sentido y modo a 30 y 60 fps. El salto de fase es la mínima distancia circular entre la fase de salida y la de entrada. El segundo indicador estima deslizamiento longitudinal de la punta durante 100 ms con la velocidad nominal de destino, en cuatro entradas por sentido y tasa. Es una aproximación de laboratorio que no reproduce la rampa de velocidad real.

| Cambio | P95 del salto sin → con enlace | Mediana del deslizamiento estimado sin → con enlace |
|---|---:|---:|
| Andar a correr | 45,5 % → 3,81 % | 0,230 → 0,051 |
| Correr a andar | 45,5 % → 3,90 % | 0,097 → 0,045 |

El enlace solo afecta a estos cambios. No se han creado finales de frenada ni alterado la postura de reposo. No se certifican aquí hielo, giro extremo, frenada por pie, pausa de impacto con entrada simultánea ni rendimiento de CPU.

## Regresión y comparación con el modo anterior

Las pruebas de estados y de intervalos a 30 fps y de marcha a 30 y 60 fps finalizaron con cero fallos. La comparación de Bosque 01 v01 a 60 fps sin ventana incluyó los mismos cuatro recorridos con el enlace activado y con el modo anterior. Los conteos de la señal de Jugador3D excluyen los efectos de otros personajes.

| Trayecto | Por distancia | Por fase con enlace |
|---|---:|---:|
| Seco andando | 13 | 28 |
| Seco corriendo | 10 | 14 |
| Mojado andando | 13 | 28 |
| Mojado corriendo | 11 | 14 |

Las 84 emisiones por fase tienen lado asignado. El cambio frente a 47 emisiones anteriores es perceptible en la frecuencia de sonidos y partículas, sobre todo al caminar. No se modificaron los archivos de sonido ni sus volúmenes. Las capturas con ventana corresponden a A1. La comprobación del enlace A2 se hizo por medidas de esqueleto y trazas sin ventana.

## Reproducir y comparar

Ejecutar desde la raíz con Godot en PATH. Los resultados locales se guardan bajo output/apoyos. Con ventana, captura_pasos genera PNG ampliados y CSV. Con --headless guarda solo la traza. Usar carpetas distintas para cada variante.

```powershell
godot --headless --path . --script res://herramientas/medir_apoyos.gd
godot --headless --path . --script res://herramientas/prueba_apoyos.gd
godot --headless --path . --script res://herramientas/prueba_transicion_pies.gd
godot --headless --fixed-fps 30 --path . --script res://herramientas/prueba_caminar.gd
godot --headless --fixed-fps 30 --path . --script res://herramientas/prueba_estados_anim.gd
godot --fixed-fps 30 --path . --script res://herramientas/captura_pasos.gd -- output/apoyos/anterior --distancia
godot --fixed-fps 30 --path . --script res://herramientas/captura_pasos.gd -- output/apoyos/solo_fase --sin-enlace
godot --fixed-fps 30 --path . --script res://herramientas/captura_pasos.gd -- output/apoyos/completo
```

Para aislar A2 poner enlazar_zancada a false en la instancia de Pj3D. Para recuperar también la cadencia anterior poner pasos_por_fase a false en Jugador3D. Los escenarios grandes del bosque emiten avisos de recursos y objetos sin liberar al salir. Los veredictos de las comprobaciones funcionales se leen antes de ese cierre.
