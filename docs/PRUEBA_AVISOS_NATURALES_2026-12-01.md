# Prueba de tres avisos naturales — 1/12/2026

Pablo autoriza probar la dirección propuesta a partir de las referencias de God of War Ragnarök y The Last of Us: preparación corporal/material con identidad de enemigo. Se activa una prueba reversible para el goblin guerrero, el gólem y el limo. No es una aprobación definitiva de timbre.

- **Goblin:** exhalación de criatura (SoundBits, Sonniss), 0,32 s, tono relativo 1,08.
- **Gólem:** tramo activo de fricción de grava/piedra del arrastre CC0 existente; compresión suave de sus picos para hacer audible el roce, 0,35 s.
- **Limo:** compresión de material (InMotionAudio, Sonniss) y textura húmeda invertida del golpe de limo existente, 0,32 s. Es un montaje para sugerir succión.

El nivel está aplicado al PCM, con objetivo RMS de −25 dBFS y límite de pico de −12 dBFS. Los picos, RMS efectivos y ganancias de cada clip figuran en `output/prueba_avisos_naturales_2026-12-01/propuestas.json`. Las entradas del catálogo usan 0 dB/tono 1 para reproducir ese nivel de prueba. Si faltan los derivados Sonniss, el respaldo contiene el aviso anterior con sus −13 dB ya aplicados.

`AvisoAtaque3D.PROBAR_AVISOS_NATURALES` está en true. False restaura el aviso anterior para los tres. El sonido natural procede del enemigo que prepara el ataque, aunque el aviso visual marque otra posición. No cambia la ventana de impacto. Arqueros, asesinos, canouros y otros enemigos quedan fuera de esta prueba; el elemental conserva EB05 C.

Escucha y notas: [comparación anterior/prueba](PRUEBA_AVISOS_NATURALES_2026-12-01.html). No se ha registrado una aprobación final ni se ha creado un commit.

Validación: `prueba_avisos_naturales.gd` comprueba rutas, posición del emisor, duración, ausencia del aviso genérico duplicado, recuperación del anterior al desactivar la prueba y conservación del elemental y arqueros. También se ejecutan `prueba_sfx_elemental.gd` y `prueba_sfx_aprobados.gd`. Registros en `output/prueba_avisos_naturales_2026-12-01/`.
