# Concepto · El pasadizo de Terra Fina (6/12/2026)

Petición de Pablo: salas obligatorias, una sala con un glifo legendario que dé la **barrera** antes del jefe (el elemental de bosque), otra
recompensa que sea la **línea** legendaria, puzles que enfaticen las dos, restos de ruina y piedra mezclados con vegetación, y la sensación
de «un pasadizo en unas ruinas que no se usa», muy oscuro, alumbrado solo por antorchas y cristales.

Del PPTX (`Terra-Fina.pptx`, diapositiva 45): Mid abandona Terra Fina de noche por los túneles de los Mouros Viajeros. La ilustración enseña
la boca: un arco de sillería cubierto de hiedra. El nivel es ese túnel.

## Cómo jugarlo

```
E:\magic-symbols\tools\probar_pasadizo_terrafina.cmd
```

Se empieza con **fuego + flecha** (kit nuevo `pasadizo`, dos páginas). La línea y la barrera se ganan dentro.

## Recorrido (de sur a norte)

| # | Sala | Tipo | Qué pide | Qué enseña |
|---|---|---|---|---|
| 1 | Boca de Terra Fina | Ruina | Nada | El tono: arco, hiedra, dos antorchas |
| 2 | Sala de los braseros | Ruina · **obligatoria** | Encender los dos braseros (fuego + flecha) | Repaso; abre la reja |
| 3 | Cámara de la línea | Cueva de cristales, sin fuego · **obligatoria** | Abrir el cofre legendario | **Línea legendaria** |
| 4 | Dos sellos de un trazo | Ruina · **obligatoria** | Los dos sellos a la vez: se apagan a los 0,6 s | El **haz** (fuego + línea horizontal) |
| 5 | Galería de las raíces | Cueva · **obligatoria** | Tres limos en fila en un paso de una casilla | El haz atraviesa a los tres |
| 6 | Santuario de la barrera | Ruina con cristales · **obligatoria** | Abrir el cofre legendario (abre la reja) | **Barrera legendaria** |
| 7 | Paso de las saeteras | Ruina · **obligatoria** | Dos pasillos batidos por un mascarón | La **barrera** como escudo |
| 8 | Arena del elemental | Cueva | El jefe (la arena de `PtJefeElemental`) | La barrera de fuego lo aturde |

Opcionales: el **nicho de las ofrendas** (al oeste de la 3, jarrones) y la **despensa de los Viajeros** (al este de la 6, cofre épico con
pociones para el jefe).

Las salas alternan ruina (suelo de losa, pilares, sillares caídos, antorchas) y cueva (tierra, cristales y plantas que brillan). En las de
cueva no hay fuego: solo alumbran los cristales.

## Los dos glifos

- **Línea.** En cuanto se gana, la sala siguiente la exige: dos sellos que se rearman en 0,6 s. Flecha a flecha no da tiempo y una flecha
  a lo largo de la fila solo da al primero; el haz da a los dos. Después, la galería la premia en combate.
- **Barrera.** El cofre abre la reja del santuario y lo primero que hay detrás son las saeteras. Cada tramo es un pasillo de una casilla en
  línea con su mascarón: se levanta la barrera delante de él y se sale por el lado, a su sombra. Luego, contra el jefe, la barrera de fuego
  lo aturde.

## Lo que salió de las pruebas (y cambió el diseño)

`herramientas/prueba_pasadizo_terrafina.gd`, 15 comprobaciones, 0 fallos. Por el camino:

- **La flecha de fuego se apaga al cruzar agua.** El brasero «al otro lado de la poza» no se podía encender: quitada la poza.
- **Una línea alcanza 2 casillas.** Con tres sellos hacían falta dos líneas: son dos sellos.
- **La barrera nace donde se apunta** (hasta 3 casillas) y cruzada a la puntería: para tapar una saeta hay que mirar al mascarón.
- **Pegada al mascarón no tapa nada** y **aguanta 4 saetas**: los pasillos se alargaron y la cadencia bajó a 1,5 s y 1,2 s.

## Decisiones tomadas para montarlo

- **Kit nuevo `pasadizo`** (`magia/lanzador_3d.gd`): fuego + flecha, dos páginas, tres glifos por página. No es un kit de demo: en los de demo
  la barrera está apagada por la decisión del 27/11 y el cofre no la entrega. Tu petición de hoy la tomo como decisión nueva para este nivel;
  el interruptor de la demo no se ha tocado.
- **«Línea legendaria»** = el glifo línea en un cofre legendario (`glifo=linea`). No hay otro concepto con ese nombre en el proyecto.
- **Jefe:** la pieza y la arena de `PtJefeElemental`, sin cambios.
- **Luz:** las antorchas son braseros encendidos del mapa; `escenas/pasadizo_luces.gd` pone una luz pequeña en cada cristal y planta luminosa.
- No se toca `Cueva_Terrafina` (el nivel de la ruta) ni la cueva de prueba del piloto de arte.

## No comprobado

- **No está jugado a mano.** Los hechizos de la prueba se lanzan por código: no prueba el gesto ni la puntería.
- **El combate:** ni los limos de la galería ni el jefe se han peleado aquí. La reja de la galería depende de que caigan los tres.
- **Que el libro deje montar** fuego + línea y fuego + barrera con comodidad en dos páginas.
- **Las saeteras a pie:** probado quieta en el pasillo. Con cadencia de 1,5 s puede que se cruce corriendo y pagando una saeta.
- **La cámara:** es la de siempre y sigue a la jugadora; las salas de 11 casillas no caben enteras en pantalla. La arena del jefe usa aquí
  esa misma cámara, no la suya de sala.
- **La salida** lleva a `Bosque_01:inicio`, que no existe (MS-262): al cruzarla avisa y no hace nada.
- **Arte:** es un concepto. Los restos de ruina y las plantas están repartidos por reglas, sin componer; los pilares son oscuros y algunos
  tapan. El aspecto del piloto de arte (V1/V2) no está aplicado.

## Archivos

| Archivo | Qué es |
|---|---|
| `tools/mapa_pasadizo_terrafina.py` | Escribe el mapa (cambiar aquí y volver a lanzar) |
| `mundo/datos_nivel/mapas/PasadizoTerraFina.txt` | El mapa |
| `escenas/PruebaPasadizoTerraFina.tscn`, `escenas/pasadizo_luces.gd` | La escena y las luces de cristales |
| `magia/lanzador_3d.gd` | Kit `pasadizo` (una entrada nueva) |
| `herramientas/prueba_pasadizo_terrafina.gd` | Prueba de los puzles |
| `herramientas/captura_pasadizo_terrafina.gd` | Lectura del mapa, piezas y una foto por sala |
| `tools/probar_pasadizo_terrafina.cmd` | Lanzador |
| `docs/capturas/pasadizo_terrafina_2026-12-06/` | Fotos por sala (sin commit) |
