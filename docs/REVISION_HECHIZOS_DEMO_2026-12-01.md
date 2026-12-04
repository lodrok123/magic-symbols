# Revisión de hechizos de la demo sin glifos

Fecha: 1 de diciembre de 2026. Godot 4.7.2, Windows, ejecución sin ventana. Base Git: `71e183e5`, con los cambios locales presentes en el espacio de trabajo; no es una validación de una compilación limpia.

## Resultado

**Las seis pruebas terminan con `FALLOS: 0`, sin errores de script.** No se detectaron lanzamientos inesperados en los casos automatizados de rechazo, cancelación, repetición de pulsación y liberación repetida. Queda pendiente la revisión visual, sonora y de entradas físicas en el juego.

Hay una diferencia de contrato que debe quedar visible: **fuego y agua no se pueden lanzar desde una página sin glifos; tierra sí**. La validación de `Lanzador3D._preparar_pagina` rechaza componentes vacíos salvo para tierra. Por tanto, este resultado confirma el rechazo de fuego/agua, no que ambos manifiesten un hechizo sin glifos. Si se esperaba que los tres elementos funcionaran con solo el sello, falta definir y habilitar ese comportamiento.

No se ha cambiado la jugabilidad ni los archivos de hechizos que ya tenían modificaciones locales.

## Comprobaciones ejecutadas

| Prueba | Cobertura | Comprobaciones | Resultado |
|---|---|---:|---|
| `prueba_demo_sin_glifos.gd` (nueva) | Escena `PruebaPtNuevos1`, kit real de demo, tierra desbloqueada para simular su adquisición; páginas normales y rápidas | 39 | 0 fallos |
| `prueba_hechizo.gd` | Construcción y parámetros: 1.001 combinaciones × 6 elementos × 2 calidades | 240.595 | 0 fallos |
| `prueba_hechizo_vivo.gd` | Ejecución, impactos, eventos, límites, caducidad y ciclo de vida | 76 | 0 fallos |
| `prueba_triangulo_demo.gd` | Fuego/agua/tierra sobre enemigos: costra, roto, sofocado, empapado y vapor | 26 | 0 fallos |
| `prueba_agua_hechizos.gd` | Agua añadida, evaporación, simulación y surtidores | 25 | 0 fallos |
| `prueba_libro_demo.gd` | Libro verde de demo, apertura/cierre, pausa, escritura y restricciones | 55 | 0 fallos |

Las pruebas existentes tienen cobertura más amplia y algunas construyen hechizos directamente o usan recetas con glifos; no equivalen a probar todas las interacciones desde una página sin glifos. La nueva prueba pasa por la validación real de las páginas y conserva la gravedad original.

### Fuego y agua

- Preparar el sello sin glifos muestra «A la página 1 le falta algún glifo» y no entra en apuntado.
- Preparar no emite `lanzado` ni cobra tinta.
- Soltar dos veces después del rechazo no genera salidas ni recarga.
- Repetir la pulsación rápida y cancelar no deja un lanzamiento diferido durante la ventana observada.
- El tiempo conserva su escala anterior.
- `lanzar_pagina_ya` también rechaza: no evita la validación del libro.

### Tierra

- El sello solo entra en apuntado sin cobrar ni disparar.
- Cancelar, tanto en modo normal como rápido, restaura el tiempo y no dispara al soltar después.
- Un destino fuera de alcance se rechaza sin cobro, recarga ni señal de lanzamiento.
- Un destino válido produce exactamente una señal de lanzamiento, una manifestación positiva y consumo de tinta.
- Dos liberaciones adicionales no duplican el lanzamiento durante los 60 fotogramas posteriores.

El caso positivo busca un destino admitido cerca del punto real de aparición, usando las reglas de alcance y construcción. El primer intento del banco usó una coordenada fija de otro mapa y se rechazó: se corrigió la preparación de la prueba, sin cambiar las reglas del juego.

## Incidencias y límites

1. **Fugas al cerrar escenas en headless.** Los registros de triángulo, libro y de la nueva prueba contienen avisos de dependencias y recursos sin liberar, y errores de asignaciones RID al salir. No son errores de script ni fallos de las aserciones; tampoco permiten declarar la ejecución completamente limpia. No se ha aislado su causa ni medido si crecen al cambiar repetidamente de escena durante una partida.
2. **Ruta de registro de Godot.** La primera tanda avisó de que no podía escribir `user://logs/godot.log` dentro del entorno restringido. Conservó los resultados en los registros externos del banco. La prueba nueva usa `APPDATA` dentro de `output/` y no presenta ese error. La prueba de agua también se repitió con esa configuración (`sonda.log`), con 0 fallos.
3. **Cobertura manual pendiente.** No se han visto los VFX ni oído los SFX, ni probado el ratón/teclado físico. Tampoco se automatizaron aquí la recarga de nivel durante un conjuro, muerte durante apuntado o todas las combinaciones con el lanzamiento inteligente y las fichas de combate. La prueba nueva desactiva el lanzamiento inteligente y vacía las fichas de combate para medir específicamente las páginas del libro.
4. **Sin garantía universal de ausencia de ejecuciones inesperadas.** La prueba observa señales de salida, cobro, recarga y estado de apuntado; no mide por separado cada posible modificación de vida, suelo, agua o audio tras un rechazo. Las fichas incluyen esas verificaciones manuales y deben permanecer pendientes hasta realizarlas.

## Plantillas entregadas

[Abrir las tres fichas de revisión](PLANTILLAS_REVISION_HECHIZOS_DEMO_2026-12-01.html). Incluyen una ficha para fuego, otra para agua y otra para tierra, resultados pendientes, pasos esperados, notas de incidencias y decisión. Guardan los cambios en el navegador y permiten exportarlos en JSON o imprimirlos. No incorporan automáticamente los resultados del banco.

Para cada incidencia registrar: versión y cambios locales, escena/kit, elemento, modo de lanzamiento, pasos exactos, resultado esperado, observado, frecuencia, gravedad y captura o registro. Repetir los intentos con objetivo vacío, enemigo, objeto reactivo y pared.

## Reproducir

Desde PowerShell, en la raíz del proyecto (ajustar la ruta del ejecutable si cambia):

```powershell
$rutaGodot = (Get-Content tools/godot_local.txt -Raw).Trim()
$godotConsola = Join-Path (Split-Path $rutaGodot) 'Godot_v4.7.2-stable_win64_console.exe'
$env:APPDATA = Join-Path (Get-Location) 'output/revision_hechizos_demo_2026-12-01/appdata'
New-Item -ItemType Directory -Force $env:APPDATA | Out-Null
& $godotConsola --headless --fixed-fps 30 --path . --script res://herramientas/prueba_demo_sin_glifos.gd
```

Cambiar el nombre del script por cualquiera de los otros cinco de la tabla. Revisar también `SCRIPT ERROR` y `ERROR:`, aunque la última línea diga `FALLOS: 0`.

Registros de esta revisión: `output/revision_hechizos_demo_2026-12-01/`. Prueba reutilizable: `herramientas/prueba_demo_sin_glifos.gd`. Sin commit.
