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

## 6. El jefe a 1,9 (27/12/2026)

Decisión de Pablo (chat, 27/12): «ok vamos a 1,9 mide que todas las animaciones no quedan afectadas y no hay colisiones problematicas ahora». La leyenda no da medida: el Canouro de la tradición es un espíritu sin cuerpo descrito, y el perro de la muerte (el Can do Urco) es «enorme».

- **Tamaño:** 1,9 veces el modelo (antes 1,7). Orejas a 2,03 u; la jugadora mide en torno a 1 u. El número vive en `presentacion/canouro_tamano.gd`.
- **Alt+F9** en la pelea enseña el tamaño de antes y vuelve. Solo cambia el cuerpo que se ve.
- **Fotos** de los dos tamaños en el mismo instante (izquierda 1,7, derecha 1,9): `tamano/*.jpg`, con `herramientas/fotos_canouro_tamano.gd`.
- **Medidas:** `tamano/medidas.txt`. Compara 1,7 como estaba con 1,9 como queda. Se rehace con `herramientas/medir_canouro_tamano.gd` (unos 8 minutos, sin ventana).
- **La escena de la cabaña sigue a 1,7:** sus planos y posturas están medidos con ese tamaño. Falta decidir si se rehace.

### Animaciones

- Los 36 gestos escalan exactos con el cuerpo: la pose es idéntica y ninguna medida se sale de la proporción.
- Las plantas se hunden como mucho 0,03 u más que antes (la peor, en el apunta: de 0,18 a 0,20 u).
- El patinaje de los pies ya era grande y baja un poco, porque el cuerpo crece y las velocidades no: del 65–74 % al 61–71 %.

### Ajustado al tamaño

Todo lo que va atado al cuerpo pasa por `Tamano.de_antes()`, que lo deja en la misma proporción que tenía a 1,7.

| Qué | Antes | Ahora |
|---|---|---|
| Alcance del zarpazo y del mordisco | 2,50 | 2,79 |
| Dónde toca el morro el muro de fuego | 1,41 | 1,58 |
| Punto del choque y sus chispas | 1,70 | 1,90 |
| Altura del velo (absorber / mota, furia y final) | 1,03 / 1,00 | 1,15 / 1,12 |
| Arco del zarpazo (delante / alto / tamaño) | 1,65 / 1,15 / 1,5 | 1,84 / 1,29 / 1,68 |
| Polvo del apoyo, del aviso de carga y del impulso | 0,64 / 0,85 / 0,68 | 0,72 / 0,95 / 0,76 |

Lo que se arregla, medido:

| Medida (u) | 1,7 | 1,9 sin ajustar | 1,9 ajustado |
|---|---|---|---|
| El morro pasa del centro del muro al chocar | −0,10 | +0,13 | −0,13 |
| El morro pasa del punto de choque | 0,24 | 0,46 | 0,22 |
| El morro del mordisco se sale del rectángulo de daño | 0 | 0,16 | 0 |
| Chispas del choque, distancia al morro | 0,30 | 0,51 | 0,31 |

### Sin tocar, a propósito

- **Colisión del jefe:** radio 0,88 u. El solape del cuerpo con la jugadora no empeora (unas 0,25 u de máximo a los dos tamaños).
- **Ancho del zarpazo** (1,20), **distancia a la que ataca** (2,05), **radio de la carga** (1,15) y **velocidades:** las manos caben en el rectángulo y cambiar esto cambia la dificultad.

### Lo que queda peor y no se ha arreglado

- El cuerpo sobresale más de su colisión: entre 0,22 y 0,32 u más según el estado (la cola hasta 2,14 u, el morro hasta 1,79).
- La cola entra más en la pared en la fase 2: de 0,33 a 0,56 u en el amago y de 0,26 a 0,48 en la patrulla.
- El morro asoma más sobre el río al rugir: de 0,49 a 0,71 u, y de 0,69 a 0,92 en la furia.
- En el zarpazo derecho el morro se sale de lado del rectángulo: de 0,10 a 0,25 u. El morro no pega en ese ataque.

### Sin comprobar

- Nada de esto se ha visto jugando.
- El recorrido medido tiene un solo choque contra el muro y, en el combate guionizado, un solo mordisco.
- La distancia del arco del zarpazo a la mano no es fiable: la herramienta mueve a la jugadora de golpe y el cuerpo gira después de fijar el ataque.
- Por lo mismo salió algo que conviene probar jugando, igual a los dos tamaños: en 7 de 16 ataques el zarpazo pega con el cuerpo ya vuelto hacia otro lado.

## 7. Ideas para otra tanda

Piden un gesto nuevo hecho en Blender (el camino ya está montado):

- **Escarbar el suelo** antes de la carga.
- **Golpe de suelo con las dos garras**, en vez de la flexión de aterrizaje.
- **Carga y frenada cojas**, si la cojera gusta y se queda corta.
- **Voz propia** (tarjeta «Canouro: integrar su esqueleto y darle voz propia»): hoy ruge con sonidos del jabalí.
