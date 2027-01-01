# Barril de pólvora: explosión y área de efecto

> Puesto al día el 27/12/2026 contra el código y DECISIONES_VIGENTES.

Referencia del barril (`objetos/barril_3d.gd`, `Barril3D`; rodar en `objetos/rodar_3d.gd`). La explosión daña a enemigos y jugadora dentro del área, un círculo en el suelo avisa del alcance mientras arde la mecha y el fuego sale del FuegoToy oficial.

## Qué se ve

**Aviso, mientras arde la mecha** · `AvisoAreaFuego` (`presentacion/vfx/toy/aviso_area_fuego.gd`). Decal de fuego proyectado sobre el terreno (`explosion_suelo.gdshader`), así que sigue los desniveles. Borde rojo-naranja al radio exacto, relleno que crece del centro al borde con la mecha y latido de 1,6 Hz a 9 Hz. Cada barril de una cadena tiene el suyo. La madera parpadea hacia un tinte rojo sin emisión, el cordón de la tapa se acorta, lleva brasa, chispas y luz pequeña en la punta, y suena en bucle el crepitar.

**Explosión** · `ExplosionFuegoToy` (`presentacion/vfx/toy/explosion_fuego_toy.gd`), paramétrica por el radio (el nodo se libera a 1,5 s):

- bola de fuego aplastada (`ImpactoFuegoToy`, estilo B) con destello pequeño;
- un núcleo que sale de un foco a media altura y se abre en todas las direcciones (bocanadas y trazos de chispa), con un aro tumbado y una distorsión del aire (25/11: ya no hay lenguas que suban);
- anillo y resplandor a ras de suelo que llegan hasta el alcance;
- unas brasas enanas que se quedan ardiendo dentro del radio y una bocanada de humo.

Además suena la explosión y hay un golpe de pantalla (`PulsoPantalla3D`). El cuerpo del barril desaparece.

## Los dos tamaños

| | Grande | Pequeño (`tam=pequeno`) |
|---|---|---|
| Alto | 0,95 u | 0,55 u |
| Radio | 2,6 u | 1,6 u |
| Daño a enemigos | 35 (empuje 6000) | 20 (empuje 4500) |
| Daño a la jugadora | 20 (atraviesa la guardia) | 12 |
| Mecha | 1,2 s | 2,4 s |
| Mecha con el toque de fuego | 3,2 s | 4,4 s |
| Se coge | no | sí, con E |

El modelo es el de Meshy «barril» de la lámina `puzle_terrain` (con la calavera), el mismo de `PiezaPuzle3D`. `arte/piezas/barril.tscn` es otro modelo (barril abierto, decorado). Sin el modelo se dibuja con primitivas.

Alcance: en el plano hasta el radio y con `ALTO_AFECTA` = 1,6 u de diferencia de altura.

## Cómo reacciona a los hechizos (manda la tabla de materiales: es madera y pólvora)

| Qué le llega | Efecto |
|---|---|
| fuego o rayo | enciende la mecha (el toque de fuego, mecha larga) |
| sostener el haz de fuego sobre él encendido | se come la mecha (cada segundo quita 2 s más) |
| agua | lo moja y no prende (el primer fuego solo lo seca); encendido, lo apaga |
| hielo | escarcha; el fuego la derrite; encendido, lo apaga |
| tierra | astilla la mecha: explota en la mitad de tiempo |
| viento, encendido | aviva la mecha: le queda la mitad |

También lo encienden algo que arde a su lado (`RADIO_FUEGO`), el gas ardiendo y la explosión de otro barril. Mojado o con escarcha no: la explosión solo lo seca, así que regar uno corta la cadena.

## Qué hace la explosión

- Avisa con `recibir_explosion` al grupo `explosionable` (rocas, muro agrietado, jarrones, cajas…). El grande mide al centro; el pequeño, al punto más cercano de la casilla.
- Enciende los otros barriles del grupo `barriles_polvora` dentro del radio (cadena, cada uno con su mecha y su aviso).
- Daña a los enemigos (`recibir_golpe_cuerpo`: un escudo de frente para el golpe), al jabalí y a la jugadora (respeta su invulnerabilidad).
- Aparta una casilla las rocas empujables que no quedan en diagonal.
- Prende lo inflamable, el gas y la hierba del radio y consume las nubes de veneno (`mundo/quimica_entorno_3d.gd`). No enciende braseros.
- Los enemigos la oyen (`enemigos/audicion_sala.gd`).

## Rodar (22/12)

Un golpe F, un enemigo lanzado contra él o la embestida del jabalí tumban el barril y lo hacen rodar en línea recta hasta 8 casillas, hasta que algo lo para: pared, roca o escalón; otro barril (le pasa el golpe); un enemigo (8 de daño y empujón). Un jarrón o una caja los rompe y sigue. En agua o vacío se pierde y vuelve a su sitio. Encendido, explota donde choca. En mapas con rampas lleva su velocidad cuesta abajo.

Nunca deja un puzle sin salida: el barril del mapa que explota o se pierde vuelve a su casilla, y el que queda tirado vuelve cuando la jugadora se aleja. El grande de un puzle reaparece a los 12 s de explotar mientras su puzle no esté resuelto.

Barriles, enemigos y jabalí pesan en placas, platos y cestas; la jugadora no.

## El pequeño: cogerlo y lanzarlo

Se carga sobre la cabeza (`CargarObjeto3D`, fila `barril_pequeno`; no es «ligero»), así se puede llevar encendido. Ver `RECOGER_LANZAR_2026-11-04.md`.

- La mecha corre también en brazos y en el aire: explota donde esté al acabar, también en las manos de la jugadora.
- Lanzado encendido explota al tocar suelo, pared o enemigo, o al acabar la mecha.
- Lanzado o soltado sin encender no explota; se queda en el suelo.
- Un golpe recibido con él en brazos lo tira.

En el mapa: `; pieza <id> barril x y` y `; pieza <id> barril x y tam=pequeno`. Hay de los dos en `mundo/datos_nivel/mapas/PuzlesFuego.txt`.

## Pruebas

`herramientas/prueba_barril_explosion.gd`. Las capturas de `docs/capturas/barril_explosion/` son de principios de noviembre, anteriores a la explosión de hoy.
