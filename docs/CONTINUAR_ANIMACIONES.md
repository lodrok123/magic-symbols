# Continuar la revisión de animaciones en otro PC

15 de diciembre de 2026 · Magic Symbols · Godot 4.7.2 estable · rama `demo/puzles-por-bioma`

La próxima tarea es revisar la sensación de juego con Pablo y registrar defectos visibles antes de ampliar el sistema. Trabajar en español. Se han integrado A0, A1, el enlace de A2, B1, B2 y la dirección de piernas de C. El usuario quiere probarlos en el otro PC. No hay una nueva fase de desarrollo aprobada.

## Preparar el otro equipo

En un clon existente abrir CMD en la raíz y comprobar `git status -sb`. Con cambios locales, preservarlos antes de cambiar de rama. Con el árbol limpio ejecutar

```cmd
git fetch origin
git switch demo/puzles-por-bioma
git pull --ff-only origin demo/puzles-por-bioma
git log -1 --oneline
```

Si la rama local aún no existe y Git no la reconoce automáticamente, usar `git switch --track origin/demo/puzles-por-bioma`. Si las ramas divergen, comparar el historial sin forzar ni borrar trabajo. El script BAJAR_DE_GITHUB.cmd de esta revisión apunta a main.

Abrir project.godot en Godot 4.7.2 y esperar la importación inicial. Los lanzadores buscan primero tools\godot_local.txt (una línea con la ruta absoluta al ejecutable sin comillas, local a cada PC), luego el ejecutable de Godot 4.7.2 en la carpeta superior y finalmente en PATH. No necesitan la copia de Zelda. El código y los perfiles se han hecho para los modelos de Magic Symbols.

## Orden de revisión manual

1. Ejecutar `REVISAR_MAGIA.cmd` o F6 sobre [PruebaBosque](../escenas/PruebaBosque.tscn), que utiliza el kit de pruebas. T abre el libro. Preparar fuego y flecha en una página, cerrar con T, mantener su tecla 1, 2 o 3 y apuntar con el ratón.
2. Dejar la mirada fija. Recorrer con WASD los ocho rumbos y pasar de reposo a marcha varias veces. Revisar mangas, agarre izquierdo, índice sobre la página, cruce de pies, deslizamiento y cambios bruscos de dirección. Repetir girando la cámara. La máscara nueva se activa con el gesto frontal del libro abierto. El gesto alto y el de suelo tienen su propia ruta.
3. Soltar la página en marcha. Probar movimiento y otra página durante la recuperación de un hechizo normal. Ctrl y C son voltereta y guardia por defecto. El umbral para marcha y página es 0,10 s de juego desde la confirmación, sin contar la pausa de impacto. Probar también el haz sostenido y la cancelación del apuntado. Verificar que se guarda un solo libro, no se duplica el hechizo y no queda la mano fija.
4. Con E recoger una carga, E para lanzarla o Q para depositarla. Comparar piedra ligera y jarrón transportado. Un golpe antes de soltar puede tirar la carga. Después de soltar ya pertenece al vuelo.
5. Ejecutar `REVISAR_PISADAS.cmd` o F6 sobre [Bosque 01](../escenas/PruebaBosque01_v01.tscn). Alternar Shift andando, frenar, girar, chocar con pared y cruzar tierra, hierba, puente, orilla y agua. Escuchar si las pisadas al caminar son demasiado frecuentes. Hubo 84 emisiones frente a 47 en la ruta comparativa completa. No se modificó el volumen.

Registrar escena, posición, dirección de cámara, página, acción anterior, FPS, captura y resultado esperado/observado. Las pruebas sin ventana no sustituyen la comprobación de la pose final con los modificadores de esqueleto activos.

## Qué leer y dónde cambiarlo

- [Resultados A0–A2](RESULTADOS_APOYOS_MS_2026-12-15.md) incluye órdenes de prueba. Jugador3D.pasos_por_fase vuelve a distancia si se desactiva. Pj3D.enlazar_zancada controla A2. Los perfiles de jugador/apoyos_pie.gd solo cubren Walking y Running completos de jugadora_intermedia. ArbolAnimPj conserva el control de reproducción. Usar tiempo del recorte ya escalado.
- [Resultados B1–C](RESULTADOS_GRIMORIO_MS_2026-12-15.md) incluye órdenes, métricas y límites. Lanzador3D confirma el disparo. CasteoLibro3D.nace es visual. El visor de ventanas es opcional en captura_cast_fase_a.gd. CargarObjeto3D entrega el objeto antes de emitir la señal.
- Pj3D.mascara_apuntar vale 2 para brazos y clavículas, 1 para brazos, 0 para locomoción anterior. Pj3D.paso_direccional desactiva solo la corrección de piernas al ponerlo a false. Mantener el filtro por encima de locomoción y antes de IK. El ajuste de muñeca se limita a la página. El paso direccional usa desplazamiento efectivo tras colisión.
- [Evidencias guardadas](qa/animacion_2026-12-15/) incluye CSV, mediciones y capturas [anterior](qa/animacion_2026-12-15/mascara_0.png) y [actual](qa/animacion_2026-12-15/mascara_2.png). Los scripts regeneran sus resultados en output/apoyos y output/animacion_b. Crear esas carpetas si se invocan herramientas externas que redirigen logs antes de iniciar Godot.
- [Plan original](PLAN_ANIMACION_MS_2026-12-15.md), [estudio técnico de TOTK](ESTUDIO_ANIMACION_TOTK_2026-12-15.md) y [primera inspección](ANIMACION_TOTK_2026-12-15.md). La fuente fue una extracción local de recursos, sin evaluador del motor. Conservar la separación entre mediciones, hipótesis y soluciones propias. No incorporar recursos de Nintendo.

## Pendiente y límites

Las suites funcionales pasaron en el primer equipo. Persisten avisos de recursos sin liberar al cerrar escenarios grandes. Comprobar tanto FALLOS como SCRIPT ERROR. El primer equipo tenía cambios locales ajenos en colisiones de jugador_3d.gd, prueba_puzle.gd y material de otros trabajos que no viajan en este commit. Si cambia un choque contra una terraza, comprobar esa diferencia antes de atribuirlo a la animación.

Queda deslizamiento lateral. No se han implementado finales de frenada por pie, IK de terreno ni manos ancladas a bloques. El ajuste de rodilla de C resuelve la altura del ciclo, no la topografía. Faltan pruebas visuales en hielo, giros extremos, desniveles y combinaciones de ropa. Las métricas se refieren a los huesos y sus objetivos, no a intersecciones de malla ni latencia audible.

Ideas posteriores, por orden propuesto y sin compromiso de implementación: arranques, frenadas y giros; adaptación al terreno y pelvis; contacto con objetos y bloques; atención y mirada; gestos de reposo; lenguaje corporal por elemento; reacciones; extensión selectiva a enemigos. Priorizar lo que se vea en la partida.
