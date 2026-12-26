# Del Bosque 03 al Canouro: plan de pulido (25/12/2026)

Sale de la partida de Pablo del 25/12 (00:00 a 00:10) y de sus tres láminas. Es una propuesta: no hay código cambiado.

## Lo que se queda como está

- La historia, el orden de la secuencia y la base del combate.
- La mecánica de las tres salas de peso: Pablo confirma que se entienden.

## Lo que se ve en la partida y en el código

| Impresión de Pablo | Lo que hay hoy |
|---|---|
| Se me olvidaban cosas al irme | Tras vencer hay tres recogidas sueltas: brazalete en los restos, libro en el centro y carta en la salida. Entre la caída y la carta pasaron 83 s. El único aviso sale al llegar a la salida y no dice dónde mirar. |
| La presentación es cómica, el animal es pequeño | Es la escena de las vigas. Usa el modelo sin su piel oscura, sin niebla y sin el aumento de 1,7 del combate: sale lila, pequeño y de pie sobre el muro, con los marcadores en pantalla. La entrada de la cueva sí usa el cuerpo bueno (`hoy_vigas.jpg` y `hoy_cueva.jpg`). |
| Al brazalete le falta golpe | Es un panel de texto. Al cerrarlo, el objeto desaparece. No hay animación, cámara ni sonido propio. |
| La letra debe cambiar | Todas las hojas usan el panel y la letra del juego. No hay ninguna fuente manuscrita en el repo. |
| Más sombrío | La casa está oscura, pero vacía y plana: se ven rayos de luz y cielo por encima de los muros, y el fuego del hogar es una lámina amarilla. |

Dos cosas más del registro:

- **No abrió las hojas I, II ni III.** Pasó a una o dos casillas de ellas. La IV la leyó después del Canouro. Sin haber visto la letra limpia, el cambio de letra no se nota.
- **Pasó por «Lo que pesa no sube» sin resolverla** (de 1:58 a 2:44) y siguió. En la partida anterior sí la resolvió.

## Los seis pasos

### 1. Un solo hallazgo: grimorio y brazalete juntos

- Los restos de Leonardo sujetan el grimorio con el brazalete puesto encima. Una sola pulsación de E.
- Escena de 6 a 8 s: la cámara baja, Mid se arrodilla, el hueso cede, el cierre se abre, el brazalete se ajusta en su antebrazo izquierdo y la gema se enciende. Un golpe grave y silencio. Luego la inscripción del padre y el libro.
- Al acabar, la guardia se prueba allí mismo.
- La boca de la cueva no deja paso hasta tenerlo, y el camino de luz va de los restos a la salida. La carta queda como cierre, en la salida.
- Se conservan las dos marcas de partida (`F_GRIMORIO` y `F_BRAZALETE`), así que la muralla y la guardia siguen igual. Una partida guardada con solo uno de los dos tiene que poder recoger el otro.
- **Hecho cuando:** no se puede salir sin las dos cosas y de la caída a la carta se tarda menos de 45 s.

### 2. La escena de las vigas, rehecha

- El mismo cuerpo del combate: piel oscura, ojos encendidos, niebla y escala.
- Primero no se le ve: cruje la viga, cae polvo y se abren dos ojos. Luego baja la cabeza hacia la luz. Se lee el tamaño porque ocupa el encuadre, no porque se estire el modelo.
- Cámara baja, desde detrás de Mid y mirando hacia arriba, con techo oscuro. Sin marcadores en pantalla.
- Baja pesado y despacio, rodea a Mid y se mete en el hogar entre humo. Hoy encoge al 60 % para caber: eso se quita.
- Clips que ya existen: mirada, mueca, acecho y salto del combate.
- En la cueva solo se cambian los restos: huesos, botas y hacha parecen de juguete.
- **Hecho cuando:** se compara antes y después con las mismas ocho fotos.

### 3. Las hojas, escritas a mano

- Papel propio en vez del panel del juego, y dos manos: la de Leonardo y la otra.
- I y II: letra limpia. III: una palabra que no es suya. IV: renglones que se tuercen. V: los tres «No miraré», cada uno peor. Última: empieza con su letra y acaba con la otra.
- Los textos no cambian. Una tecla enseña el texto en letra normal, para quien no pueda leerlo.
- La hoja I se pone en el paso, imposible de saltar. II y III, más a la vista. La última lleva las dos manos juntas para que se entienda aunque falten hojas.
- El grimorio cierra la idea: la primera página, con letra limpia; la última, con la otra.
- Hace falta traer una fuente manuscrita con licencia libre y con acentos y eñe.
- **Hecho cuando:** alguien que lea solo la I y la última nota que han escrito dos manos.

### 4. Ambiente tétrico en el camino y la cabaña

- Paleta de las láminas: noche verde azulada, niebla baja, luna y pocos faroles cálidos, muy separados.
- La luz se apaga según se avanza: faroles encendidos en la llegada, uno que parpadea a medio camino y ninguno junto a la cabaña.
- Cabaña: techo cerrado, fuego de verdad en el hogar, marcas de garras en la puerta y objetos fuera de sitio.
- Sonido: la lluvia se calla al acercarse a la casa.
- No se baja la luz de los puzles: tienen que leerse igual que hoy. Se mide el coste antes y después.

### 5. El glifo de suelo

- Hoy es un aro fino y la runa tumbada, muy apagados.
- Tres versiones en el laboratorio que ya existe, junto a la actual: brasas que dibujan la runa, grieta que se enciende por dentro y onda al activarse.
- Ideas tomadas de `LabVfxLanzables` (doce muestras). `LabVfxRevision3D` solo trae agua, magma y viento.
- Pablo elige una antes de llevarla al juego.

### 6. Las tres salas, montadas como en las láminas

Corregido el 25/12: Pablo aclara que las láminas son ideas de **cómo montar los puzles para que se entiendan mejor**, no decorado. La idea común: cada objeto dice qué hace. Un carro se empuja, un freno se suelta, una balanza se iguala. Hoy son rocas, un seto y una bandeja.

**El calzo**

| Lámina | Hoy | Cambio |
|---|---|---|
| La bola está retenida por una cuña atada | Un seto seco delante de la roca | Cuña de madera con cuerda. El fuego quema la cuerda y la cuña salta |
| Un tejadillo la protege de la lluvia | Nada | Explica por qué arde con lluvia |
| B: empujar la bola de lado y esquivar la cuña | La roca se puede empujar, pero la placa es de una casilla | Placa de tres casillas de ancho, para que valga cualquier carril. Por comprobar en el juego |
| Placa cóncava con tope de tronco | Placa plana | La bola encaja y se ve por qué no sigue |
| Reja con contrapeso | La reja se abre sola | La placa baja, el contrapeso cae y la reja sube, en ese orden |

**La rampa del aserradero** (Lo que pesa no sube)

| Lámina | Hoy | Cambio |
|---|---|---|
| Carro muy cargado, hundido en el barro | Roca mediana que no sube la rampa | Mismo peso y misma regla. Al empujarlo se mueve lo justo y las ruedas patinan |
| Carro ligero que sube | Roca pequeña | Misma regla, con tirador hacia la jugadora |
| Balanza con un carro ya puesto y sitio para otro igual | Bandeja con una roca pequeña | Dos huecos iguales y un fiel que se endereza |

**La hondonada de los carboneiros**

| Lámina | Hoy | Cambio |
|---|---|---|
| Soltar el freno | Hay que empujar la roca hasta el borde | Palanca que suelta el trineo; baja solo. La palanca y la bajada ya existen, falta unirlas |
| Amortiguar la llegada | La roca se para sin más | Virutas y tope de cuerda que lo frenan a la vista. Propuesta: que ocurra solo, sin otra acción |
| Completar la pesada | Bandeja que pide 3 (grande 2, pequeña 1) | Mismo peso. Un trineo de dos sacos y otro de uno; el dial llega al centro con los dos |

- Piezas que ya hay en el repo y se pueden probar: carro de fardos, carro y farol de la cueva, polea, contrapeso de reja, palanca. Faltan la cuña con tejadillo, la balanza grande, los trineos y las carboneras: primero con formas sencillas, para validar el puzle antes de encargar modelos.
- Edificios y noria, al final: ambientan, pero no explican el puzle.
- **Hecho cuando:** Pablo resuelve cada sala sin texto y las pruebas de las salas siguen pasando.

## Orden

Las salas de las láminas van primero, empezando por el aserradero: es la que Pablo dejó sin resolver en la partida completa y la que menos reglas toca. Después 1, 2 y 3, que arreglan la historia; el 4 sigue al 2. El 5 es independiente.
## Láminas y fotos

En `docs/conceptos/bosque03_canouro/`: `lamina_01_calzo.webp`, `lamina_02_aserradero.webp`, `lamina_03_carboneiros.webp`, `hoy_vigas.jpg` y `hoy_cueva.jpg`.
