# Optimización del piloto V7 · desglose y carga (5/12/2026)

Petición de Pablo: optimizar sin sacrificar calidad; «también puedes ir cargando por fases el escenario».

## 1. Corrección de medidas anteriores

Las cifras de coste que venía dando (5,3–8,0 ms, «percentil 95 casi el doble») salían del tiempo entre fotogramas, y la ventana tiene un tope de 145 fotogramas por segundo (6,9 ms) aunque se pida sin límite. No medían el render. Las de este documento son el tiempo real de GPU y de CPU del render (`viewport_get_measured_render_time_*`). `herramientas/medir_piloto_arte_v7.gd` sigue midiendo a la antigua: pendiente de cambiar.

## 2. Desglose por fotograma (1920×1080, vista del sendero)

Total: **6,25 ms de GPU y 1,6 ms de CPU** (≈ 125–160 fotogramas por segundo en esta máquina). Sin tirones: el percentil 95 de GPU es 6,4 ms.

| Partida | GPU (ms) | Notas |
|---|---|---|
| Oclusión ambiental (SSAO) | 1,1 | Ya va a media resolución y calidad media |
| Suavizado de bordes (MSAA ×2) | 1,1 | |
| Agua (superficie + orilla) | 1,3 | No se toca |
| Suelo (base + continuo del piloto) | 0,9–1,2 | |
| Sombras del sol de tarde | 0,7 | De ellas, las copas 0,2 |
| Sombras del sol del agua | 0,1–0,3 | No se toca |
| Coste fijo con la escena vacía | 0,3 | |
| Todo lo demás (árboles, piedra, hierba, flores) | ≈ 0,7 | |

La geometría casi no pesa: ocultar las copas (500 000 triángulos) ahorra 0,12 ms. Tampoco el número de llamadas.

**Conclusión:** no hay ningún derroche grande. Todo lo que pesa es calidad (oclusión, suavizado, sombras, agua). En esta máquina no se gana nada apreciable en fotogramas sin tocar el aspecto, así que no se ha tocado nada del render.

## 3. Carga: de 18,1 s a 11,6 s

Perfil del montaje (antes): relieve 3,3 s · zonas del suelo 2,8 s · composición 1,9 s · hierba 1,3 s · agrupar 0,5 s · base del juego 3,6 s · carga de recursos ≈ 2,4 s · velo de precalentado 1,5 s.

El relieve y las zonas del suelo son cálculos punto a punto en GDScript que siempre dan lo mismo. Ahora se guardan en disco (`user://cache_piloto_v7`: alturas, mallas del suelo continuo e imagen de zonas) y la siguiente apertura los lee: **relieve 3,3 s → 0,01 s; zonas 2,8 s → 0,01 s**. La primera apertura tras cambiar un guion del piloto o el mapa tarda lo de antes (la clave lleva la huella de los guiones V4–V7, del terreno, del mapa y de dónde caen árboles y rocas: nunca se lee un cálculo viejo). `-- sin-cache` lo recalcula todo.

Los datos son los mismos bit a bit (se guardan los arrays y la imagen tal cual). Contratos: 103 correctos, 0 fallos; agua intacta.

Cambios: `piloto_v4` (`_imagen_zonas` aparte), `piloto_v5` (`_calcular_alturas_v5` y `_malla_parche` aparte), `piloto_v7` (la caché). Mismo código, solo separado en funciones.

## 4. Lo que queda y la carga por fases

Quedan 11,6 s: base del juego 3,6 s (código compartido), recursos 2,4 s, composición 1,9 s, velo 1,5 s, hierba 1,3 s, agrupar 0,5 s.

Repartir el montaje en varios fotogramas no acorta el total: solo evita la ventana congelada. Lo que sí acortaría la espera es **cargar por cercanía**: montar primero lo que rodea a la jugadora y el resto mientras ya se juega. No está hecho: la composición del piloto va por temas (bosque, terraza, ribera…), no por zonas, y las herramientas de captura dan por hecho que todo está montado al terminar la carga. Es un trabajo aparte, con riesgo de que se vea aparecer vegetación.

No comprobado: no se ha jugado a mano.
