# Gatipedro, segunda pasada (28/12/2026): estornudo, copia, sal y jaula

Pablo (28/12) pidió rehacer estas cuatro cosas de MS-1046. Láminas en `laminas/`, recortes ampliados en `recortes/`.

## Qué manda cuando algo se contradice

- El gato del juego y sus clips **no se tocan**. En la lámina 07 el cuerno se curva hacia delante al estornudar; en el modelo curva hacia atrás.
  El agua nace igualmente en la **punta real** del cuerno y cae en arco hacia la llama.
- Las reglas del juego no cambian: mismas casillas mojadas, mismos tiempos, misma velocidad de la copia, mismas casillas que cierra la sal.
- La lámina está dibujada sobre papel claro y el juego es oscuro: mandan los tonos relativos (claro/oscuro) y la forma.
- La jaula **no tiene lámina**: es diseño nuestro. Se le dice a Pablo.

## Estornudo (07)

| Viñeta | Qué se ve | Qué manda |
|---|---|---|
| 04 | Un **chorro continuo**, no gotas sueltas. Sale finísimo de la punta (unos 0,03 u) y se abre hasta unas 6 veces más al caer | Silueta de cola de cometa en arco: sube apenas, y cae casi vertical sobre la llama |
| 04 | Dentro, 6-8 vetas a lo largo, blancas y azul claro; borde azul vivo de línea | Blanco azulado `c5e5f9`, cuerpo `aedbf9`, borde `71bff3` |
| 04 | 8-9 gotas con forma de lágrima saltando a los lados del impacto, y una corona baja de salpicadura | Gotas con contorno azul y brillo blanco, tamaños mezclados |
| 05 | El chorro ya se ha cortado: 3 gotas cayendo de la punta. **Un hilo** de humo gris fino en espiral. Charco plano azul de borde ondulado | Nada de bolas de vapor blancas |
| 06 | 5 gotas sueltas alrededor de la cabeza al sacudirse; el hilo de humo sigue | |

## Copia (08)

| Viñeta | Qué se ve | Qué manda |
|---|---|---|
| 03 | 3-4 volutas violetas con brillo alrededor del cuerpo, como cintas rizadas | `c79bff` con núcleo casi blanco |
| 04 | La copia sale por detrás. Cintas de luz la unen al gato | El gato lila se lee **casi opaco** |
| 04-06 | Se ven los mechones, las manchas, la nariz, el ojo y los anillos del cuerno, en tonos lila | Claros `e8c0eb`-`eabded`, medios `c191e3`, oscuros (cuerno, orejas, punta de la cola, manchas) `9b6fbe` |
| 04-06 | Línea clara fina en el contorno y halo suave alrededor | El halo es difuso, no una segunda silueta |
| 06 | Jirones violetas detrás del cuerpo y a ras de suelo al correr | |

Hoy parece vidrio porque es muy transparente (0,55) y el halo se pinta como una cáscara entera por encima.

## Sal (02)

Medido en `recortes/02_01_sal.png`, con el ancho de la losa = 1:

- **Losa** baja de piedra casi negra, redondeada e irregular, sin labio ni cuenco. Grosor 0,11. Canto partido en 7-8 facetas con arista clara arriba.
  Cara de arriba `4a4542`, canto `35302d`.
- **Montón** de 25-30 grumos redondeados a la vista, encajados, formando un cono irregular: ancho 0,58, alto 0,26. Cada grumo, entre 0,07 y 0,10.
  Luz `fbf5f2`, sombra entre grumos `c6bdb8`. Las junturas se leen.
- **Sueltos** en el suelo, pegados a la losa: 8-10 grumos de 0,03 a 0,08.
- **Raya** (no está en la lámina): los mismos grumos formando un cordón bajo e irregular, de pared a pared de la casilla (2,3 u).
- **Diluida**: los grumos se han deshecho en una pasta gris mojada, hundida y con brillo de agua; se distingue de la seca de un vistazo.

## Jaula (sin lámina)

Jaula-trampa de la gente de Terra Fina: madera vieja con herrajes de hierro oscuro. Misma huella y altura que hoy (1,28 u de lado, 1,36 de alto),
un lado abierto y puerta que cae por dos guías.

- Suelo de tablones separados, con vetas y clavos, y un puñado de paja. Postes biselados y gastados, no prismas lisos.
- Barrotes de hierro forjado con irregularidad; el techo, con pocos barrotes: el gato se tiene que ver desde la cámara alta.
- Puerta en objeto aparte, con travesaño y argolla. Levantada no puede parecer una segunda jaula encima: guías más altas que la jaula solo delante.
- Color de madera del juego (marrón apagado), nunca naranja.

## Rondas

- Sal r1: el montón dejaba ver un núcleo liso, los grumos salían puntiagudos, la losa parecía una tarta desde arriba y la pasta, una rosquilla de cola.
- Sal r2: montón denso y pasta con los grumos hundidos. Quedaba: grumos demasiado esféricos y grises, y la arista de la losa sin leerse.
- Sal r3: grumos de caras blandas y más blancos; arista clara y grietas en V; la pasta separa agua y grumo por altura. Quedaba: arista demasiado ancha y hueco bajo la cima.
- Sal r4 y r5: arista estrecha y desigual, relleno bajo la cima, normales de la sal a 1024.
- Sal r6: el montón era una cúpula y no un cono; perfil más estrecho a media altura y menos grumos (unos 35 a la vista). Es la final.
- Jaula r1: trampa de guillotina (postes delanteros altos, dintel, gancho y rastrillo). La argolla se metía en el dintel, los flejes cruzaban la canal y el hierro salía casi negro.
- Jaula r2: puerta más baja (1,02 u sin la argolla), flejes abiertos por dentro, puntas más grandes y hierro más claro.
- Jaula r3: cuatro barrotes detrás y en la puerta, en vez de cinco, para que se vea el gato y la puerta levantada no se empaste con el techo. Es la final.

- Estornudo r1: chorro y vapor no se veían (recorte por caja en el origen), errores de lambda, y al apagar salían las bolas blancas del jarrón y los bufidos del brasero. Cinta con caja grande, nodos en diccionario, interruptor `sin_vapor` solo para esa llamada y un hilo de humo.
- Estornudo r2: la cámara de lado quedaba tapada por la pared; gato y brasero movidos en la captura. Corona más baja, gotas de la punta más grandes y separadas.
- Estornudo r3: las lágrimas del impacto seguían en el aire en el alivio; duran 0,4 s. Queda: el chorro sale del cuerno curvado hacia atrás y sube en arco porque el brasero es más alto que el gato.
- Copia r1: cáscara lila maciza que tapaba el cuerpo (el halo se pintaba encima). Repintado por claridad, línea fina y halo por detrás.
- Copia r2: cuerpo liso y pálido, como de cristal; el color escribe profundidad, halo empujado hacia atrás, rampa recalibrada con lo medido en el modelo, cuerno y orejas oscurecidos aparte, ojo violeta.
- Copia r3: volutas pequeñas y lentas y jirones finos; agrandados. Queda: más clara y menos contrastada que la lámina, anillos del cuerno casi sin leerse, el halo vela algo el cuerpo y en 08-04 la copia sale en el fotograma 35, así que ya se ve entera y no medio desdoblada.
- Sal y jaula, montadas en el juego (`objetos/sal_3d.gd`, `objetos/jaula_gato_3d.gd`; fotos con `herramientas/capturas_gatipedro_piezas.gd`): los granos esparcidos eran cubos y parecían confeti, ahora son redondos; la luz naranja de la cueva dejaba la losa marrón y la pasta beige, se compensan con un tinte frío; al mojarse, los granos menudos desaparecen en vez de quedarse en negro.

### Después de comparar en el juego y del crítico sin contexto (28/12)

- Copia r4: más contraste y volumen (manchas, anillos del cuerno, orejas), casi opaca; al desvanecerse ya no se queda blanca. Fuera el «~» que flotaba al deshacerse.
- Copia r5: nace detrás y por encima del gato, mirando como él, y baja girando a su rumbo (0,3 s; solo se ve, la posición que se toca no cambia).
  Volutas más finas y rizadas, con motas; jirones finos en vez de «renacuajos».
- Estornudo r4: la punta del cuerno se calculaba con el hueso de la cabeza, pero en el modelo **cuelga de la oreja izquierda** (`Ear1.L` a `Ear4.L`): el agua nacía a media altura.
  Ahora se sigue la punta tal como se dibuja. Chorro algo más abierto y cinco gotas en hilera al cortarse.
- Cuerno (28/12, a petición de Pablo): todo él lleva ahora los pesos de la frente (`PESOS_CUERNO` en `herramientas/blender/gatipedro/comun.py`) y se mueve en bloque.
  Antes se estiraba hasta 1,49 veces en «Capturado»; ahora mide lo mismo en todos los clips nuevos.
- Sin nube de vapor a la vista, el estornudo tampoco deja cobertura de vapor: lo que no se ve no tapa.
- Sal: la raya mojada parecía un tubo; se hunde en el suelo y queda baja y desigual. La mitad de granos sueltos.
- Jaula r4: tabla fija sobre la puerta (quedaba un hueco por el que cabía el gato) y un poco de luz propia, porque las caras sin luz salían negras.

## Lo que queda distinto, y por qué

| Diferencia | Causa |
|---|---|
| El cuerno curva hacia atrás, el chorro sube en arco | Modelo aceptado y brasero más alto que el gato |
| El charco no es azul con borde | Es el suelo mojado común del juego, decidido por Pablo |
| Brasas, aros y chispas un segundo tras apagarse | Es la llama común del brasero al morir |
| No hay trazos dorados de gesto | Se toman como notación del dibujo; no se han añadido |
| La copia es más violeta que la lavanda del papel | En la cueva oscura, la lavanda pálida se leía como cristal |
| Más granos de sal sueltos que en la lámina | Marcan la casilla entera, que es lo que cierra el paso |
| La jaula | Sin lámina: diseño propio |
