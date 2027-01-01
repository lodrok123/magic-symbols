# Física del juego: revisión y propuesta (21/12/2026)

Petición de Pablo: «revisa si podemos pulir el sistema de físicas […] inspirándonos en juegos parecidos […] más realista para crear puzles solos y reacciones en el mundo».

**Estado:** Pablo aprobó la tanda 1 el mismo 21/12 («Haz la tanda 1») y está montada, sin jugar. El 22/12 pidió llevar la física al juego: se han montado además el barril que rueda, el jabalí dentro de la física y el peso común (sin jugar). El resto de las tandas 2 a 4 sigue siendo propuesta. Lo de «Qué pasa hoy» es lo que se midió antes de ese cambio.

## En corto

- **No faltan piezas, faltan reglas comunes.** Hay balsa, mazo, poleas, vagoneta, torno, puente de tablas, agua con volumen y rocas. Cada una funciona por su cuenta y casi ninguna le pasa el golpe a la de al lado.
- **Lo realista que da puzles es que las cosas se afecten entre sí**, no simularlo todo con un motor físico.
- Propongo **seis reglas** en cuatro tandas. La primera es pequeña y sirve ya en la ruta, donde solo hay fuego.
- Choca con el foco del 16/12 («lo lateral espera a que la ruta se juegue entera»). Recomiendo hacer ahora solo la tanda 1.

## Qué pasa hoy (medido en la Sala del Empuje, sin ventana)

| Prueba | Resultado hoy | Lo que se espera |
|---|---|---|
| Goblin lanzado contra otro goblin | **Lo atraviesa** (los centros pasan a 0,06 u). El otro ni se mueve ni pierde vida | Chocan los dos |
| Goblin lanzado contra una roca pequeña | Se para y pierde 15 de vida. La roca no se mueve | La roca pequeña cede |
| Explosión de barril con una roca pequeña al lado | La roca no se mueve; el goblin del otro lado sale 5,7 u | La roca se aparta |
| Flecha de tierra a una roca | No la mueve. El haz de tierra sí, una casilla | «La flecha golpea»: debería empujarla |
| Fuego (flecha y haz) a un bloque de hielo | No le pasa nada | Se funde |
| Roca pequeña, mediana y piedra, una casilla | 2,6 s las tres | La grande cuesta más |
| Roca empujada andando hacia el agua | No cede. Con las púas sí se hunde | Lo mismo de las dos maneras |
| Roca empujada contra un jarrón | Se para | Lo rompe |
| Objeto lanzado con G con un muro en medio | **Lo atraviesa** | Choca y cae delante |
| Peso en una placa de peso | Roca mediana 2; goblin, barril, jarrón y jugadora 0 | El barril y el goblin pesan |

Del código, sin medir:

- Una roca no rueda por una rampa ni cae de una cornisa: cualquier cambio de altura la para.
- Los barriles no se empujan ni ruedan.
- El cálculo del peso está copiado en varios archivos (`pulsador_3d.gd`, `peso_colgante_3d.gd`, `plataforma_contrapeso_3d.gd`, entre otros). Los pesos son números puestos a mano, no salen del material.
- `nucleo/materiales/catalogo.gd` ya tiene densidad, rozamiento y rebote de cada material. Casi solo lo usan los laboratorios.
- En los mapas de la ruta apenas hay física: Terra Fina tiene dos bloques, dos vagonetas y un barril; `Bosque01Prototipo01`, un barril; `Bosque02Prototipo01`, nada.

## Qué hacen otros juegos

- **Zelda, Breath of the Wild.** Los objetos reaccionan entre sí, no solo ante el jugador, y las soluciones que funcionan en la vida real se entienden sin explicarlas ([TechSpot](https://www.techspot.com/news/102483-nintendo-explains-philosophy-behind-zelda-physics-gdc.html)).
- **Zelda, Tears of the Kingdom.** Los objetos movidos por animación se comportaban como si tuvieran masa infinita y rompían los engranajes; pasaron todo a física. Aun así ajustaron los objetos para que se sintieran bien, no para que fueran exactos ([Game Developer](https://www.gamedeveloper.com/programming/how-nintendo-did-the-impossible-with-tears-of-the-kingdom-s-physics-system)). Nuestras rocas tienen hoy ese mismo problema: nada las mueve salvo la acción prevista.
- **A Monster's Expedition.** Una regla, «el tronco rueda hasta que choca con algo», sostiene el juego entero sin habilidades nuevas ([Game Developer](https://www.gamedeveloper.com/game-platforms/the-relaxing-open-world-puzzle-design-of-i-a-monster-s-expedition-i-)). Es el modelo que más se nos parece: casillas, pocas reglas, resultado previsible.
- **Trine.** El mago crea objetos físicos y casi todo admite varias soluciones ([Game Developer](https://www.gamedeveloper.com/audio/postmortem-frozenbyte-s-i-trine-i-)).
- **Zelda, Echoes of Wisdom.** Que una solución parezca trampa es parte de la gracia ([Nintendo](https://www.nintendo.com/sg/interview/bdge/02.html)).

**No copiaría el «todo es física» de Tears of the Kingdom.** El motor físico que usamos no garantiza el mismo resultado cada vez ([Godot](https://docs.godotengine.org/en/stable/tutorials/physics/using_jolt_physics.html)), y con cámara fija una roca torcida en una esquina deja el puzle sin salida. Lo que resuelve un puzle sigue calculado por nosotros. El motor físico queda para lo que solo se mira: cascotes, trozos, cosas que flotan.

## Las seis reglas

**1. El golpe se transmite.** Lo que va lanzado y choca le pasa el golpe a lo que toca, según su peso.
- Un goblin contra otro: los dos reciben daño y el segundo sale empujado.
- Un goblin contra una roca pequeña: la mueve una casilla.
- Una roca en marcha rompe jarrones y aparta enemigos.

**2. La flecha de tierra y la explosión empujan.** Una casilla, en la dirección del golpe. Cumple la regla del 18/12 («la flecha golpea»). La explosión empuja hacia fuera del barril: dónde lo colocas decide hacia dónde va la roca.

**3. Lo redondo rueda hasta que choca.** Un barril empujado rueda en línea recta hasta una pared, una roca, un enemigo o el agua. Cuesta abajo no hace falta empujarlo. Si pasa por fuego, llega encendido. Las rocas actuales siguen yendo de casilla en casilla: cambiarlas rompería las plantillas ya aceptadas.

**4. Un solo peso para todo.** Una función común que usan placas, balanzas, poleas y puentes. Barril 1, goblin 1, jarrón 0 (1 si está lleno de agua). La jugadora sigue sin contar en las placas de peso, como se decidió el 5/11.

**5. El mundo responde igual lo haga quien lo haga.** La roca empujada andando al agua se hunde como con las púas. Un objeto lanzado choca con el muro. El hielo se funde con fuego.

**6. El peso se nota.** La roca pequeña se empuja más deprisa y la piedra más despacio, con otro sonido y otra postura. Los restos de lo que se rompe caen y ruedan con el motor físico, solo como adorno.

## Puzles que salen de esas reglas

Son ideas, no salas. Si las reglas valen, pasan primero por el laboratorio de conceptos.

| Idea | Reglas | Con solo fuego |
|---|---|---|
| **El barril cuesta abajo.** Una cuerda sujeta un barril en lo alto y abajo hay un muro agrietado. Si quemas la cuerda sin más, llega apagado. Hay que encender antes el brasero del camino | 3 | Sí |
| **La explosión que coloca.** Una roca al otro lado del agua y una placa a una casilla de ella. El barril pequeño se lanza por encima del agua: según dónde caiga, la roca va a la placa o se aleja | 2 | Sí |
| **Bolos.** Un goblin con escudo tapa el paso y otro patrulla delante. Lanzas al segundo contra el primero | 1 | Sí |
| **El guardia pesa.** Una placa de peso tras una reja, sin rocas a mano, y un goblin que te persigue: atráelo encima | 4 | Sí |

## Orden recomendado

| Tanda | Contenido | Tamaño | Riesgo |
|---|---|---|---|
| **1. Choques** (hecha el 21/12, sin jugar) | Goblin contra goblin, goblin contra roca pequeña, explosión empuja rocas, el lanzado choca con el muro, roca al agua andando | Pequeño | Cambia la dificultad de los combates con grupos. Hay que ajustar el daño jugando |
| **2. Rodar** | Barril que rueda, con rampa y cuerda | Medio | Un barril puede quedar perdido: necesita volver a su sitio, como las rocas |
| **3. Peso común** | Función única; pesan barril y goblin | Medio | Puede resolver solas placas ya aceptadas. Repasar las plantillas con placa de peso |
| **4. Flecha de tierra y tacto** | Flecha empuja roca, roca rompe jarrón, hielo se funde, velocidad por peso, restos con física | Medio | La flecha empuja desde lejos: repasar las 33 plantillas con roca, por si se saltan el puzle |

Las tandas 2 a 4 esperarían a que la ruta se juegue entera. La flecha de tierra va al final porque la tierra llega después de Gondemunde.

Cada tanda llevaría sus casos en el laboratorio único de físicas (`laboratorios/fisicas/casos.json`), un interruptor para comparar antes y después, y sus pruebas.

## Lo que no propongo

- Pasar rocas y puzles al motor físico, por lo dicho arriba.
- Construir máquinas pegando piezas: ya se aparcó, y no casa con la cámara ni con el libro.
- Más piezas nuevas de física antes de usar en la ruta las que hay.

## Cómo se midió

Un guion temporal, fuera del repo, puso cada pieza en `PruebaSalaEmpuje.tscn` y leyó posición, vida y casillas. Los goblins estaban sin IA. Falta verlo jugando y con enemigos que se mueven.

Además pasé cuatro pruebas que ya existían. `prueba_lab_fisicas`, `prueba_bloque_enemigos` y `prueba_tierra_sima` salen sin fallos. `prueba_recoger_lanzar` da uno, ajeno a la física: el velo de carga tardó 36 s, más del tope de 30, con el equipo ocupado por otras sesiones.
