# Animación, storyboard o VFX desde una lámina

El método es el mismo (medir, hoja por viñeta, crítico, diferencias con nombre). Cambia lo que se compara.

## Una viñeta, un instante

1. Haz una tabla en `PLAN.md`: viñeta, qué pasa, segundo de partida, qué manda (silueta, color, cantidad de partículas, dónde nace).
2. Congela el juego en ese instante y pon la cámara **como en el dibujo**. Debajo, el mismo instante con la cámara del juego. Fila: [lámina | captura igual | cámara del juego].
3. Corrige hasta que coincidan silueta, proporción, color y cantidad. Luego mira el movimiento entero: unas viñetas buenas pueden tener un ritmo malo.

Guion de ejemplo, con las hojas ya resueltas: `herramientas/captura_comparadas_chaman_druida.gd` y `docs/conceptos/chaman_druida/hojas/`.

## Animación

- Primero busca el clip (UAL, Mixamo, Kimodo) y ajústalo por posturas; animar a mano por script es lo último.
- Si el esqueleto no llega a la postura del dibujo, di cuánto falta (grados o centímetros). Es una diferencia con causa, no un fallo escondido.
- Las posturas viven en las mismas unidades que el modelo: si cambias el modelo, vuelve a mirar todas las viñetas.
- Comprueba lo que toca el suelo o la mano (pies que patinan, arma que se separa) en varios fotogramas, no en uno.

## VFX

- **Los efectos hechos sin ventana salen mal a la primera** (manchas opacas, cosas invisibles). Pide capturas dentro del juego desde la primera ronda.
- Colores: los del elemento ya creado en el juego. En fuego mandan rojo y naranja con contraste, y el amarillo solo en el núcleo: una entrega demasiado amarilla se devolvió. `FuegoToy` es el único fuego; no hagas otro.
- Forma blanda y deformada, nunca una esfera perfecta ni un borde de papel recortado.
- Amplía `laboratorios/LabVfxComparativa3D.tscn`; no crees otro laboratorio.
- La coreografía manda sobre la textura: qué nace antes, qué se rompe, qué queda en el suelo.

## Comprobar como se va a jugar

Una prueba por pasos no ve lo que se ve jugando un minuto (el Gatipedro cambiaba de estado en cada fotograma). Simula varios segundos seguidos con la escena real y cuenta cambios de estado, errores de script y milisegundos por fotograma. La forma de lanzarlo está en la skill `probar-godot`.
