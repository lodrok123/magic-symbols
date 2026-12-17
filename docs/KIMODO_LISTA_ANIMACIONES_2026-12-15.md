# Lista de animaciones para generar con Kimodo (15/12/2026)

Qué clips flojos o ausentes del juego sale más a cuenta generar con Kimodo que rehacer a mano en Blender, para todos los personajes y no solo la jugadora.

## De dónde sale la lista

- **Tus veredictos** del laboratorio de revisión (`revision_animaciones.json`): los «descartada» y «a cambiar» con tu comentario.
- **Huecos** del inventario (`ANIMACIONES_PENDIENTES_2026-12-15.md`, bloque C): acciones sin clip o con clip prestado.
- **Tu criterio sobre Kimodo** (15/12): vale para posturas y acciones de cuerpo entero; no vale para oficios con herramienta ni gestos pequeños.

## Comprobado hoy: un clip de Kimodo sirve en otros personajes

Kimodo genera sobre la jugadora. He traducido cinco clips de la tanda anterior a otros cuatro personajes con el mismo sistema que ya lleva los de Mixamo a los goblins (sin pasar otra vez por Unreal). Fotos en `docs/capturas/kimodo_candidatos/`.

| Personaje | Resultado en fotos fijas |
|---|---|
| Goblin guerrero | Bien: pies en el suelo, la postura se lee. La maza y el escudo se cruzan con el cuerpo cuando los brazos van al pecho |
| Goblin asesino | Bien, con el mismo problema de las dagas |
| NPC (alchemist_elf) | Carga los cinco; no he mirado sus fotos una a una |
| Elemental del bosque | **Mal**: el cuerpo sube por el aire en `huir`. Hay que arreglar el traslado de la cadera antes de generarle nada |

No visto en movimiento. Para repetirlo con otro personaje:

`godot --path . --script res://herramientas/captura_clips_pj.gd -- <id> <clips> res://docs/capturas/kimodo_candidatos 1.5 0.5 "fuente:res://arte/animaciones/kimodo_candidatos.glb|andar"`

## Coste: por qué Kimodo y cuándo no

Son estimaciones mías, no medidas.

| | Blender a mano | Kimodo |
|---|---|---|
| Un clip de cuerpo entero de 3–4 s | medio día a un día, y pide oficio de animador | minutos de generación más unos 20 min de convertir, traer y fotografiar |
| Acierto | lo que se anima es lo que se pide | en la tanda anterior aceptaste 5 acciones de 17: cuenta con generar tres para quedarte una |
| Un clip sirve a | un esqueleto | la jugadora y, traducido, goblins y NPC |

Kimodo **pierde** cuando el fallo es un detalle de un clip que ya vale (una muñeca, un codo, quitar un arma): eso es un retoque por código de minutos. Y no entra donde hay contacto con un objeto (arco, bastón, escudo, herramienta), dedos, cuadrúpedos o criaturas sin forma humana.

## Tanda 1: fallos que ya has señalado tú

| # | Para quién | Qué falla hoy | Qué generar | Prompt |
|---|---|---|---|---|
| 1 | Goblin arquero y guerrero | «No parece que se queme. Faltaría una animación de quemándose»; «debe ser sacudirse el fuego» (MS-451) | Sacudirse el fuego, en el sitio | Ya generado: `sacudirse_fuego`. Falta tu veredicto; foto en goblin hecha. Otra versión: *A person on fire hops in place and frantically slaps their legs and back to put out the flames.* |
| 2 | Goblins | Reposo asustado, huida y celebración no existen | Asustado, huir, celebrar | Ya generados: `idle_asustado`, `huir`, `celebrar`, fuera de los cinco que aceptaste. Si no valen: *A small creature cowers, hunched with arms raised over its head, trembling.* · *A person jumps up and down pumping one fist in the air, cheering.* |
| 3 | Jugadora y goblins | Aturdida se queda en la pose del golpe | Tambaleo en el sitio, en bucle | Generado `aturdido` y `aturdido_v2` (borracho), sin aceptar. Nuevo: *A person stands dazed, knees weak, swaying slowly in place with arms hanging loose.* |
| 4 | Goblin asesino | Golpe recibido y muerte prestados del guerrero | Golpe recibido encogiéndose y muerte de lado | *A person is hit hard in the stomach, doubles over and staggers one step back.* · *A person is struck, spins and collapses sideways to the ground.* |
| 5 | Goblin guerrero | El golpe recibido dura 4,83 s y da media vuelta (nota mía, no tuya) | Golpe recibido corto | El mismo clip del nº 4 |
| 6 | Chamán | `Mixamo_Rezar` descartado: «Brazos dentro del cuerpo» | Invocar con los brazos abiertos | *A person raises both arms wide to the sky and sways, chanting.* Dudoso: sus brazos son muy cortos y lleva bastón |

## Tanda 2: acciones que no existen (jugadora)

| # | Qué falta | Prompt | Riesgo |
|---|---|---|---|
| 7 | Salto: impulso, en el aire, aterrizaje | *A person crouches and jumps straight up, then lands and absorbs the impact with bent knees.* | Hay que partirlo en tres tramos |
| 8 | Caer a un foso y aterrizar | *A person falls from a height and lands hard on their feet, dropping to one knee.* | Bajo |
| 9 | Trepar un borde al salir del foso | *A person grabs a ledge at chest height and climbs up onto it.* | Alto: es contacto con el escenario |
| 10 | Tumbarse (la bajada) y levantarse | *A person kneels down, then lies down on their side.* · *A person lying on the ground gets up to standing.* | Bajo: Kimodo dio la postura pero no la bajada |
| 11 | Tropezar | Ya generado: `tropezar`, sin veredicto | — |
| 12 | Empujón o patada cuerpo a cuerpo (hoy es un conjuro recortado) | *A person shoves forward hard with both hands.* · *A person kicks forward with the right leg.* | Medio |
| 13 | Mojada | `sacudirse_agua` y v2 generados, sin aceptar. Nuevo: *A soaked person shivers, hugging themselves and rubbing their arms.* | Medio |

## Tanda 3: vida de los NPC y la Santa Compaña

Posturas de cuerpo entero para llenar los pueblos; cada una vale para todos los NPC de forma humana.

| # | Qué | Prompt |
|---|---|---|
| 14 | Esperar con los brazos cruzados | *A person stands waiting with arms crossed, shifting weight from one leg to the other.* |
| 15 | Apoyada en una pared | *A person leans back against a wall with one foot up, relaxed.* |
| 16 | Sentada en un banco | *A person sits on a bench, hands on knees, looking around.* |
| 17 | Calentarse las manos en el fuego | *A person crouches and holds both hands out toward a campfire.* |
| 18 | Agacharse a recoger hierbas | *A person kneels on one knee and picks plants from the ground.* |
| 19 | Reverencia y saludo de lejos | *A person bows deeply.* · *A person waves one arm high to greet someone far away.* |
| 20 | Huir mirando atrás | *A scared person runs away looking back over their shoulder.* |
| 21 | Anciano que anda despacio (grandmaster: hoy cruza las piernas) | *An old person walks slowly, hunched, with short steps.* |
| 22 | Reposo natural (ranger: hoy con los brazos en A) | *A person stands relaxed, arms at their sides, breathing and looking around.* |
| 23 | Santa Compaña: procesión | *A person walks very slowly in a procession, head bowed, dragging their feet.* |

## Qué dejo fuera, y por qué

- **Elemental** (correr «No corre», incorporarse con los brazos cruzados): el traslado a su esqueleto falla. Primero arreglarlo; después sí son candidatos.
- **Inquisidor**: «No me gusta el modelo, posiblemente regenere». Esperar al modelo nuevo.
- **Gólem**: su combate está por definir (MS-513).
- **Jabalí**: cuadrúpedo.
- **Oficios** (martillar, barrer, pescar, minar, cocinar): ya probados y rechazados.
- **Arquero disparando, chamán con bastón, parada de escudo**: contacto con un objeto.
- **Retoques de un clip que vale** (muñecas, armas que hay que ocultar al ahogarse): por código.

## Orden que propongo

1. Que mires los seis clips ya generados y sin veredicto (`sacudirse_fuego`, `tropezar`, `idle_asustado`, `huir`, `celebrar`, `aturdido_v2`): no cuestan nada.
2. Tanda 1, lo que falte tras ese veredicto.
3. Tanda 2, empezando por salto, caída y tumbarse.
4. Tanda 3.

Son unas 25 generaciones nuevas, con tres intentos por clip. Kimodo necesita Unreal 5.9 abierto con el proyecto `PruebaKimodo`.
