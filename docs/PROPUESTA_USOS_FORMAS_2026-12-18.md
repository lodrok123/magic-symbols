# Para qué sirve cada forma (propuesta, 18/12/2026)

> **HISTÓRICO (27/12/2026).** Documento de su fecha: describe el proyecto como era entonces y puede contradecir lo de hoy. Lo que vale está en `docs/DECISIONES_VIGENTES.md` y en el código. Se conserva porque queda algo suyo sin cerrar o sin recoger en otro sitio.

Pablo: «Quiero distinguir las formas para que claramente todas tienen un uso».

## El problema

Hoy casi todas las formas hacen lo mismo: llevar el elemento a una cosa. La flecha llega a todo, así que gana casi siempre (la tarjeta «Puzles de fuego: que en torno al 50 % se resuelvan con flecha» y MS-506 vienen de ahí). Toque, flecha y haz se pisan; el muro de fuego todavía no para al jabalí.

## La regla que propongo

**La forma es el verbo y el elemento es el adjetivo.** Cada forma contesta a una pregunta distinta: *¿dónde actúa y cuándo?* Para que se note, cada una necesita:

1. **Un sitio donde solo vale ella**: una pieza del mundo que la pide al verla.
2. **Un sitio donde falla**: el límite que obliga a cambiar de forma.

| Forma | Verbo | Pieza que la pide | Dónde falla |
|---|---|---|---|
| **Toque** (sello solo) | tocar **una** cosa, con precisión y barato | cosas delicadas: mecha, cirio, brote, huevo, tinaja frágil | hay que estar al lado: si está en alto, tras pinchos o lejos, no llega |
| **Flecha** ᛇ | alcanzar **un punto lejos** | diana o campana colgada al otro lado del río, en alto, tras una reja | se para en lo primero que toca (follaje, zarza, enemigo), se apaga en el agua, necesita verlo |
| **Haz** ᛁ horizontal | afectar **toda una línea a la vez** y atravesar | fila de antorchas que se apagan si no se encienden juntas, pasillo de zarzas, enemigos en fila | corto, y dura poco |
| **Muro** ᛁ vertical | **ocupar espacio** a lo ancho y que se quede | jabalí que embiste, arquero que dispara, braseros en fila de lado, cortina de zarzas | no llega lejos; hay que ponerse delante |
| **Muro que avanza** ᛁ vertical + ᛇ | **empujar y barrer** | tronco o roca que hay que mover, alfombra de baba o de ascuas, enemigos al borde de un foso | lento y caro; no sirve contra un solo blanco lejano |
| **Suelo** ᛒ | **preparar antes**: actúa cuando alguien pisa | placa de presión, persecución del jabalí, hueco o agua que cruzar | no hace nada al momento |
| **Pulso** ᚱ | **a tu alrededor**, sin apuntar y a través de lo que no ves | receptor detrás de una pared (MS-491), enemigos que te rodean | lo toca todo, también lo que no quieres encender |
| **Piedra** (tierra sola) | **cubrirte mientras andas** | pasillo bajo fuego de arqueros | no ataca |

Los glifos que modifican el recorrido también tienen su hueco claro: **rebote** = doblar esquinas (ya es el mejor puzle, 17/12); **buscar** = blancos que se mueven (farol móvil del Bosque 02).

## Ideas por forma

### Toque: el gesto de todos los días
- **Objetos frágiles**: tinaja frágil, nido o huevo que la flecha o el haz rompen. Solo el toque los enciende o los riega sin romperlos. Por ejemplo, un huevo que se asa sin quemarse y sirve para la receta (tarjeta «Huevo asado y ámbar»).
- **Elegir uno de una fila**: tres antorchas juntas y hay que encender **solo** la del medio. El haz enciende las tres (falla); la flecha se para en la primera.
- **Lo cotidiano**: encender la hoguera de descanso, cocinar, prender una mecha, regar un brote. Así el toque es la forma barata de explorar, no solo una versión pobre de la flecha.

### Flecha: lejos y en un punto
- **Quitarle la llave maestra.** Que se pare en la **primera** cosa que toca: zarzas, follaje, escudo de goblin. Lo que está detrás de una zarza ya no se resuelve con flecha, sino con haz (que atraviesa) o con rebote (que rodea).
- **Blancos sobre el agua o al otro lado de un barranco**: solo ella llega.
- En combate: arqueros y enemigos que huyen.

### Haz: muchas cosas a la vez
- **Simultaneidad**: braseros o antorchas que se apagan al cabo de 1 s; solo el haz los enciende todos en el mismo instante. Ya existe la fila de antorchas de la cueva (MS-481).
- **Atravesar**: quemar todo un pasillo de zarzas, o llegar a un brasero que está detrás de dos matas.
- En combate: limos que vienen en fila por un pasillo, y daño continuo a un enemigo con escudo.

### Muro: cerrar el espacio
- **Jabalí** (ya decidido para el Bosque 02): el muro es la respuesta. Falta que el muro de fuego lo pare, y es tu decisión pendiente (18/12).
- **Cortar flechas** de arqueros y del dragón: el único escudo de la demo, porque la barrera está fuera.
- **Proteger algo tuyo**: una llama que el viento o una gotera apagan si no la tapas con un muro.
- **A lo ancho**: braseros puestos de lado a tu paso (los tres braseros del santuario, ya aceptado).

### Muro que avanza: empujar
- **Mover cosas**: tronco o roca hasta un hueco para hacer puente, o hasta una placa. Es la única forma que mueve objetos.
- **Barrer**: el muro de agua que avanza apaga toda una alfombra de ascuas; el de fuego quema una alfombra de baba.
- En combate: echar a un grupo de goblins a un foso o separar al chamán de sus guerreros.

### Suelo: emboscar
- **Trampa en la ruta del jabalí o del goblin** que te persigue: se pone y luego se corre.
- **Plataforma** sobre agua o vacío (tierra o hielo): cruzar.
- **Placa de presión mágica**: un suelo que se queda «pisado» mientras dura la trampa.

### Pulso: lo que no ves
- **Receptor detrás de una pared o bajo el suelo**: no hay línea de visión, así que ni flecha ni haz llegan (MS-491 ya lo pedía).
- **Castigo propio**: rodeada de barriles de pólvora, el pulso los enciende todos. Por eso hay que pensar dónde lanzarlo.
- En combate: cuando te rodean.

## Haz o flecha: cuándo elijo cada una (Pablo, 18/12: «las dos pegan horizontalmente»)

**Cómo están hoy** (código del 18/12). Flecha: 2 casillas con un ᛇ y +1 por cada ᛇ más (tope 6); viaja a 4 u/s; se tuerce con rebote y con buscar. Haz: 2, 4 o 6 casillas según las ᛁ; si se sostiene, crece hasta 10 casillas durante 3 s y cobra tinta por segundo; el de fuego atraviesa enemigos y matas. **Tienen el mismo alcance**, y de ahí la duda.

**Propuesta: la flecha GOLPEA y el haz CALIENTA.**

| | Flecha | Haz |
|---|---|---|
| Qué es | Un impacto: pega una vez y empuja | Contacto continuo: su efecto se acumula mientras lo mantienes |
| Distancia | **Lejos** (sube a 8 o más con glifos) | **Cerca**: entre 2 y 4 casillas, sin crecer hasta 10 |
| Recorrido | Se tuerce: rebote, buscar | Recto, sin trucos |
| Qué toca | Lo primero que encuentra | Todo lo que hay en la línea |
| Tiempo | Tarda en llegar: al que se mueve hay que adelantarse | Llega al instante: no falla de cerca |
| Lo que te cuesta | Nada: lanzas y te mueves | **Te quedas quieta** mientras lo sostienes, y gasta tinta |

### Piezas que deciden por la jugadora
Se reconocen por el material:
- **Metal o piedra = golpe → flecha.** Una campana o un gong que hay que hacer sonar, una diana que gira, una palanca o un mazo colgado que hay que empujar, un barril que hay que tirar a un foso. El haz los calienta, pero no los mueve.
- **Cera, hielo o resina = calor → haz.** Sellos de cera, hielo grueso o tapones de resina que solo ceden con **unos segundos de calor seguido**: una barra que se llena mientras el haz los toca y se vacía si lo cortas. Una flecha los chamusca, pero no basta. (Habría que comprobar si ya hay alguna pieza que acumule calor; si no, es una pieza nueva.)
- **Varias cosas en fila al mismo tiempo → haz.** Una flecha solo enciende la primera.
- **Algo lejos, tras una esquina o que se mueve → flecha.**

### En combate
- **Flecha:** el arquero y el chamán, que están lejos; cortarle el conjuro al chamán con el golpe; disparar mientras te mueves.
- **Haz:** los limos y los goblins que se te echan encima en un pasillo (los toca a todos), y los **escudos**: el goblin con escudo de madera para las flechas, pero el haz lo quema en 1 o 2 s. El precio es quedarte quieta: el haz se usa cuando estás a salvo, por ejemplo detrás de un muro.

### El gesto ya ayuda
La flecha es un clic y el haz se mantiene pulsado. Si además el haz es corto y deja quieta a la jugadora, la decisión se siente en la mano: lejos y moviéndome, flecha; cerca y plantada, haz.

### Qué decidir del haz y la flecha
1. ¿Vale «la flecha golpea, el haz calienta»?
2. ¿El haz pasa a ser corto (2 a 4 casillas, sin crecer hasta 10) y la flecha llega más lejos? Cambia los números del 18/10 y del 10/12, y habría que repasar los puzles aceptados con haz largo (la fila de antorchas, las cuatro antorchas del tronco).
3. ¿Piezas nuevas de calor (sello de cera o tapón de resina) y de golpe (campana o gong), una tanda de láminas de cada una?

## Cómo comprobarlo

Una matriz **forma × puzle** en el laboratorio de conceptos: cada puzle dice qué forma pide y cuáles fallan. Objetivo de la demo: **ninguna forma por debajo del 15 % de los puzles y la flecha por debajo del 40 %**. Con el registro de partidas (métricas del Bosque 01) se mide qué forma usa Pablo de verdad.

## Qué decidir

1. ¿Vale la regla «una pieza que solo resuelve ella + un sitio donde falla»?
2. ¿Se para la flecha en lo primero que toca (zarzas, follaje)? Es el cambio que más reparte el juego. Antes de aplicarlo habría que comprobar con el comprobador qué puzles ya aceptados dejarían de resolverse.
3. ¿Objetos frágiles que solo se activan con el toque?
4. ¿Primera tanda de láminas en el laboratorio: una por forma (8 puzles), empezando por toque, haz y muro que avanza, que son las que hoy menos uso tienen?
