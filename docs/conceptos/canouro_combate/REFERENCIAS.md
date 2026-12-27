# Canouro: referencias y pulido de la animación de combate (26/12/2026)

Encargo de Pablo: «Vamos a pulir la animación del canouro cuando pelea, prepara referencias y pule su combate. Propón ideas e impleméntalas en el combate para playtestear».

Vale para el combate de tres fases (`CANOURO.cmd` y la Cueva del Canouro de la ruta). No toca la sala antigua `CanouroFase1`.

## 1. Cómo está hoy

Las medidas de los 33 gestos están en `hoy/clips.txt`. Sus tiras (10 instantes; arriba de lado, abajo como se ve en el juego) no van en git porque pesan 12 MB: se sacan en `hoy/` en medio minuto con `herramientas/tiras_canouro_combate.gd` (la orden está en su cabecera).

Lo que se repite en casi todos:

| Qué | Dónde se ve | Medida |
|---|---|---|
| La cola es un palo horizontal | Guardia, zarpazo, acecho, fijar rumbo, rugido, frenada | Solo se mueve en los galopes y en la herida |
| Las orejas no se mueven nunca | Todos | Ninguna pista las anima fuera de los saltos |
| Boca cerrada al atacar | Salto, carga, golpe de suelo, amago, patrulla | 20 de 33 gestos no tienen pista de mandíbula |
| No te mira con la cabeza | Guardia, patrulla, apuntar | Todos los gestos miran al frente |
| La guardia es una estatua | `C01_Guardia` | La cabeza se mueve 9 cm en 2,2 s |
| El aviso es una rampa lenta, sin acento | `C13_Acecho` (3,6 s), `C20_Fijar_rumbo` (1,8 s) | Bajan el cuerpo a velocidad constante y nada más |
| El zarpazo no pesa | `C03`, `C04` | La pata está arriba 0,13 s y a los 0,15 s de pegar ya está de pie |
| El golpe de suelo no golpea | `C15_Golpe_suelo` | Es una flexión de aterrizaje; se levanta enseguida |

Lo que ya está bien y no se toca: el choque con el muro y su recuperación (`C25` a `C28`, sincronizados fotograma a fotograma), la derrota (`C29`), los galopes y saltos, y la presentación en la guarida (`C30` a `C33`).

Con la cámara del juego (36° sobre el horizonte) lo que sube y baja se lee poco. Se lee lo que cambia la silueta en planta: cabeza que gira, cola, cuerpo que avanza, boca abierta.

## 2. Referencias

Juegos con un cuadrúpedo como jefe y qué se toma de cada uno:

| Referencia | Qué hace | Qué se toma aquí |
|---|---|---|
| Sif, el gran lobo gris (Dark Souls) | Al final cojea y falla sus propios golpes: la animación cuenta cuánta vida le queda | La fase 3 ya se llama «Desesperación»: jadeo, cola caída y orejas gachas cuando está abierto |
| Zinogre y Odogaron (Monster Hunter) | Cada ataque tiene una postura de aviso propia: hombro atrás antes del placaje, sentado sobre las patas antes del coletazo. Animados a mano con animales de zoo y documentales | Un aviso distinto por ataque: zarpazo = pata arriba y cabeza ladeada; salto = cola en látigo; carga = cabeza baja que niega |
| Jefes de Psychonauts 2 | Todo ataque es aviso, golpe y recuperación, tres piezas separadas | El zarpazo pasa a tener las tres: sube, pega seco, se queda clavado |
| Artículo «Enemy attacks and telegraphing» | El aviso llega a la vez por animación, sonido y efecto | El rugido y el polvo ya existían; faltaba la parte del cuerpo |

Animales:

| Animal | Gesto | Dónde se usa |
|---|---|---|
| Lobo y hiena | Orejas pegadas atrás y cola rígida justo antes de morder; orejas erguidas y cola suelta cuando solo vigilan | Orejas como termómetro: erguidas = vigila, gachas = va a pegar o le duele |
| Gato | Meneo de grupa antes de saltar | El esqueleto no deja mover la grupa (los pies van aparte), así que el meneo lo hace la cola |
| Toro | Baja la cabeza y la sacude antes de embestir | Fijar rumbo: cabeza baja barriendo de lado a lado, y rugido en el último medio segundo |
| Perro cansado | Jadea con la boca abierta y la cabeza baja | Los 2 a 5 s en que queda sin velo |

Regla de animación de cuadrúpedos: cadera y pecho son dos pelotas que botan desfasadas, y cabeza y cola van todavía un poco más tarde. Ese retraso es lo que hoy falta.

Enlaces: [Sif](https://darksouls.wiki.fextralife.com/Sif) · [Zinogre](https://monsterhunterwiki.org/wiki/Zinogre_(MHRS)) · [las animaciones de Monster Hunter](https://kotaku.com/monster-hunters-animations-make-you-a-better-player-1822776242) · [Psychonauts 2, maniobras](https://www.gamedeveloper.com/marketing/using-a-modular-system-of-maneuvers-to-design-i-psychonauts-2-i-s-boss-fights-in-a-hurry) · [avisos de ataque](https://gamedeveloper.com/design/enemy-attacks-and-telegraphing) · [animar cuadrúpedos](https://gamedeveloper.com/art/animating-four-legged-beasts). Son lecturas, no vídeos troceados: si quieres láminas fotograma a fotograma de alguno, dime cuál.

## 3. Ideas

Cinco reglas para este jefe:

1. **Un aviso por ataque**, distinto en silueta y visible desde arriba.
2. **Lento antes, seco al pegar, quieto después.** El instante del daño no se mueve.
3. **Cola, orejas y cabeza llegan tarde** a todo lo que hace el cuerpo.
4. **Siempre te mira**, salvo cuando ataca o le duele.
5. **La boca cuenta el estado:** cerrada vigila, entreabierta amenaza, abierta ataca, jadeando está vendido.

Por gesto:

| Momento | Hoy | Con el pulido |
|---|---|---|
| Guardia y avance (fase 1) | Estatua que mira al frente | Te sigue con la cabeza, cola con vaivén, orejas que se sacuden, gruñe si te acercas |
| Zarpazo | Sube y baja la pata de corrido | Sube rápido, aguanta arriba con la cabeza ladeada y la boca abierta, pega seco avanzando el cuerpo, se queda clavado 0,2 s; polvo y un temblor corto |
| Acecho antes del salto (fase 2) | Se agacha 3,6 s a velocidad constante | Orejas a medias y cola lenta; en los últimos 0,75 s cola en látigo, orejas gachas y enseña los dientes; levanta el morro justo antes de saltar |
| Golpe de suelo | Flexión y arriba | Se aplasta al caer, aguanta abajo, se levanta despacio; temblor |
| Rugido | Cabeza arriba, quieta | La cabeza tiembla mientras ruge, orejas atrás, cola alzada |
| Patrulla por la orilla | Galopa mirando al frente | Galopa mirándote |
| Fijar rumbo (fase 3) | Se agacha 1,8 s | Cabeza baja que barre de lado a lado; en el último medio segundo ruge |
| Carga | Boca cerrada | Boca abierta, orejas pegadas, cabeza baja |
| Sin velo (cegado, caído, aturdido) | Cabeza baja, quieto | Jadea, cola caída, orejas gachas: se lee que es tu turno |
| Herida, mota, choque | El gesto y ya | Cola y orejas dan un latigazo con el golpe |

## 4. Lo que está hecho

Todo lo de la tabla anterior está en el juego, en una capa encima de los gestos (`presentacion/canouro_pulido.gd`). Los gestos de Blender no se han tocado, ni los tiempos del combate, ni el instante de ningún daño.

- **Probarlo:** `CANOURO.cmd`. **Alt+F7** quita y pone el pulido en plena pelea, para comparar.
- **Hojas de antes y después** (fila gris = hoy, fila verde = con el pulido; de lado, como en el juego y desde arriba): `despues/GUARDIA.jpg`, `ZARPAZO.jpg`, `FIJA.jpg` (acecho), `GARRA.jpg` (golpe de suelo), `RUGIDO.jpg`, `PATRULLA.jpg`, `FIJA_CARGA.jpg` y `EXPUESTO.jpg`.
- **Ajustar:** las constantes y la tabla `ESTADOS` de arriba de `canouro_pulido.gd` (cuánto gira la cabeza, cuánto abre la boca, cola, orejas) y `RITMOS` en `canouro_actuacion.gd` (cuánto aguanta la pata arriba y cuánto se queda clavado). Cada parte tiene su interruptor: `RITMO`, `COLA`, `OREJAS`, `MIRADA`, `BOCA`, `GESTOS`, `EMPUJE` y `TEMBLOR`.
- **Temblor de cámara,** solo en tres golpes: el zarpazo al suelo (flojo), la caída del salto y el choque con el muro. Nada rítmico.
- **Límite del esqueleto:** las patas no se pueden mover a mano (los pies van en huesos aparte), así que la capa solo gira cuello, cabeza, mandíbula, orejas y cola, y desplaza el cuerpo entero.
- **Lo flojo:** las orejas gachas se notan poco (más de 20° y se curvan como cuernos) y el acecho antes del salto cambia menos que el resto.

Comprobado con `prueba_canouro_pulido` (28 comprobaciones), `prueba_canouro_completo` y `prueba_canouro_ruta` (igual que antes del cambio), y con el combate entero en ventana. **Falta jugarlo.**

## 5. Gestos nuevos hechos en Blender (27/12/2026)

Tres gestos nuevos, del 34 al 36. Los 33 que había siguen idénticos. No cambia la jugabilidad: mismos tiempos, mismos daños y mismas áreas. Con Alt+F7 tampoco salen.

| Gesto | Qué hace | Cuándo sale |
|---|---|---|
| `C34_Mordisco` | Las cuatro patas clavadas. Se echa atrás con la cabeza alta y la boca abierta 39°, golpea bajo y estirado cerrándola de golpe, y sacude la cabeza | Uno de cada tres ataques de cerca (zarpazo, zarpazo, mordisco). En la fase 3, siempre que remata una carga |
| `C35_Galope_cojo` | Galopa a tres patas: la mano delantera derecha no toca el suelo y el cuerpo da un bandazo hacia la izquierda en cada zancada | Fase 3, al recolocarse antes de cargar |
| `C36_Apunta_cojo` | De pie con el peso en la izquierda y la derecha en el aire; la apoya con cuidado y la retira de un respingo | Fase 3, mientras te apunta (la segunda carga no) |

La carga, fijar rumbo y la frenada no cojean: al embestir se olvida del dolor. Con el mordisco no salen las marcas ni el arco de garra; el rectángulo de peligro sí.

- **Tiras:** `gestos_nuevos/C34_Mordisco.jpg`, `C35_Galope_cojo.jpg` y `C36_Apunta_cojo.jpg`. Sano arriba y cojo abajo: `gestos_nuevos/COMPARA_galope.jpg` y `COMPARA_apunta.jpg`.
- **Interruptores:** `MORDISCO` y `COJERA` en `presentacion/canouro_pulido.gd`.
- **Abrirlo en Blender:** `output/canouro_gestos/canouro_gestos.blend`, con la IK de las cuatro patas montada (se mueven los huesos `ctl_*`). No va en git: se rehace con los pasos de abajo.
- **Ajustar un gesto:** los valores están arriba de `herramientas/blender/canouro_gestos/gestos.py`, con nombre y unidades.

Rehacerlo de cero, desde la raíz del repo (`<G>` es `tools\Godot_v4.7.2-stable_win64.exe`):

1. `<G> --headless --path . --script res://herramientas/exportar_gestos_canouro.gd` saca el jefe y sus gestos a `output/canouro_gestos/`.
2. `powershell -ExecutionPolicy Bypass -File herramientas\blender\canouro_gestos\lanzar.ps1` hace los gestos en Blender.
3. `<G> --headless --path . --script res://herramientas/importar_gestos_canouro.gd` los mete en `presentacion/canouro_acciones.res` y comprueba que los antiguos no cambian.
4. `<G> --path . --script res://herramientas/tiras_canouro_combate.gd -- gestos` saca las tiras (necesita ventana; `-- compara` saca las de sano y cojo).

El camino de ida y vuelta por Blender deforma menos de 0,02 mm y 0,07°.

**Lo flojo:**

- La mano coja va abierta hacia fuera, algo forzada de anatomía. Recogida bajo el pecho no se veía desde la cámara alta.
- Vista desde su lado izquierdo, la pata mala queda tapada y solo se lee el bandazo.
- En mitad del galope (patas recogidas) se parece al galope sano.
- Las patas del mordisco ruedan un poco al adelantarse el cuerpo: los dedos no se mueven, el centro de la planta sí (hasta 0,13 u).

Comprobado con `prueba_canouro_gestos` y `prueba_canouro_pulido` (sin fallos), `prueba_canouro_completo` (solo falla a ratos «Reaparecen las motas», que ya fallaba) y `prueba_canouro_ruta` (pasa sus comprobaciones, pero el ejecutable cae al cerrarse por algo ajeno a estos gestos). **Falta verlo en movimiento.**

## 6. Prueba de tamaño (27/12/2026)

Pregunta de Pablo: si subirlo un poco le daría más legitimidad. La leyenda no da medida: el Canouro de la tradición es un espíritu sin cuerpo descrito, y el perro de la muerte (el Can do Urco) es «enorme», con forma de becerro en Lourizán.

- **Hoy:** 1,7 veces el modelo. Lomo a 1,36 u, orejas a 1,82 u; la jugadora mide en torno a 1 u.
- **En prueba:** 1,9. **Alt+F9** en la pelea lo cambia y lo devuelve. No es el tamaño por defecto.
- **Solo cambia el cuerpo que se ve.** La colisión, las áreas de daño, los avisos y los tiempos siguen en 1,7; el combate de prueba da los mismos resultados a los dos tamaños.
- **Fotos** del mismo instante a los dos tamaños (izquierda 1,7, derecha 1,9): `tamano/entrada.jpg`, `garra.jpg`, `acecho.jpg`, `trampa.jpg`, `caida.jpg`, `muro.jpg`, `quemado.jpg` y `mota.jpg`. Se rehacen con `herramientas/fotos_canouro_tamano.gd`.
- **Lo que se ve:** de cerca gana presencia (se cierne sobre la jugadora); con la cámara lejos casi no cambia.
- **Si se queda en 1,9,** falta ajustar a ese tamaño la colisión (hoy en su tope de 0,88 u), el alcance del zarpazo y del mordisco, y los efectos colocados a mano.

## 7. Ideas para otra tanda

Piden un gesto nuevo hecho en Blender (el camino ya está montado):

- **Escarbar el suelo** antes de la carga.
- **Golpe de suelo con las dos garras**, en vez de la flexión de aterrizaje.
- **Carga y frenada cojas**, si la cojera gusta y se queda corta.
- **Voz propia** (tarjeta «Canouro: integrar su esqueleto y darle voz propia»): hoy ruge con sonidos del jabalí.
