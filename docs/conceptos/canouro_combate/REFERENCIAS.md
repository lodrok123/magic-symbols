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

## 5. Ideas para otra tanda

Piden un gesto nuevo hecho en Blender:

- **Un mordisco de verdad.** Hoy los dos ataques de cerca son zarpazos; con la mandíbula que ya tiene pediría poco.
- **Escarbar el suelo** antes de la carga (las patas no se pueden mover a mano).
- **Cojera** en la fase 3, como Sif: que la patrulla y la carga se vean heridas.
- **Golpe de suelo con las dos garras**, en vez de la flexión de aterrizaje.
- **Voz propia** (tarjeta «Canouro: integrar su esqueleto y darle voz propia»): hoy ruge con sonidos del jabalí.
