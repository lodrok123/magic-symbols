# Síntesis elemental

Cada unidad reparte cuatro puntos por grado de potencia. Fuego representa calor y energía, agua humedad y savia, tierra estructura y minerales, viento movimiento y dispersión.
Los pesos son decisiones de diseño. Por ejemplo, la raíz conserva más tierra que la baya, y moler cristal desplaza peso hacia el viento.
Las etiquetas de receta como vital, tóxico o protección siguen siendo independientes.

Primero se suman las unidades. Fuego cancela agua y tierra cancela viento punto por punto.
Si no queda nada la mezcla es neutra. Si un eje supera el doble del otro domina por sí solo.
En los demás casos se usa la combinación de sellos del libro.

| Afinidad | Fuego | Agua | Tierra | Viento |
|---|---:|---:|---:|---:|
| Fuego | 4 | 0 | 0 | 0 |
| Agua | 0 | 4 | 0 | 0 |
| Tierra | 0 | 0 | 4 | 0 |
| Viento | 0 | 0 | 0 | 4 |
| Magma | 2 | 0 | 2 | 0 |
| Naturaleza | 0 | 2 | 2 | 0 |
| Hielo | 0 | 2 | 0 | 2 |
| Rayo | 2 | 0 | 0 | 2 |

Dos piedras y una pluma dejan un punto de potencia de tierra. Una piedra con una pluma queda neutra.
Una resina con una piedra da magma justo en el límite 2 a 1. Dos resinas con una piedra dan fuego.

## Ingredientes y previsión sobre piezas

Aporte por unidad antes de cancelar. Las dos últimas columnas simulan un impacto de la runa resultante en una pieza seca.
## Fabricación de lanzables

En bomba de resina, bola helada y fruto chispa la afinidad decide el producto final.
Se admiten ingredientes extra y se consumen todos. Hay que cumplir los requisitos originales.
Una mezcla neutra conserva el producto base. Las demás recetas graduadas conservan su función y cambian de intensidad.
El nombre y el icono anticipan la entrega. Cada producto ocupa su propia pila y reacciona al caer.

| Añadir a dos resinas | Producto | Efecto al caer |
|---|---|---|
| Nada | Bomba de resina | Prende madera seca |
| Dos piedras | Orbe de magma II | Prende madera húmeda |
| Dos plumas | Fruto chispa II | Electrifica agua y puede alcanzar a la jugadora |
| Tres flores de rocío | Orbe de agua | Moja o apaga |
| Tres flores de rocío y dos plumas | Bola helada | Congela humedad |
| Tres flores de rocío y dos piedras | Orbe de naturaleza | Germina en terreno apto |
| Dos flores de rocío y una piedra | Orbe de tierra | Astilla madera |
| Dos flores de rocío y una pluma | Orbe de viento | Seca barro |

## Intensidad de un lote

Se suman los cuatro valores después de cancelar opuestos. Añadir ingredientes puede bajar el grado.
Cada grado ocupa una pila independiente. La mesa indica los puntos y el resultado antes de gastar.

| Grado | Puntos netos | Potencia y tiempo | Radio adicional | Agua en suelo normal |
|---|---:|---:|---:|---|
| I | 0–23 | ×1 | 0 | 1 casilla, 20 s |
| II | 24–39 | ×1,25 | 1 casilla | 5 casillas, 25 s |
| III | 40 o más | ×1,5 | 2 casillas | 13 casillas, 30 s |

- **Impactos elementales.** Se amplían el daño cuando existe, el volumen de agua añadido o evaporado, el empuje y la duración de estados temporales. Las reacciones instantáneas siguen siendo instantáneas. El rayo también amplía el riesgo para la jugadora.
- **Odre de rocío y saquito de vendaval.** Lanzan agua y viento respectivamente. Conservan su elemento en los tres grados.
- **Humo, baba, luz y miel.** Aumentan alcance y duración. El bulbo gana intensidad luminosa. El tarro cubre hasta 29 casillas si están libres.
- **Tres pociones e infusión.** Escalan la curación y la regeneración cuando corresponde. La mejora permanente de curación se suma después.
- **Bálsamo, antídoto, frescor, abrigo, savia y ambos elixires.** Dura más la protección. El bálsamo sigue absorbiendo un golpe.
- **Sin grados.** Tónico de un frasco, pigmentos, ropa y mejoras permanentes. Repique, raíces e imán aún carecen de interacción al lanzar.

Ejemplo de prueba en la hoguera: dos, tres o cinco resinas producen bombas I, II y III con 10, 12,5 y 15 de daño.
Cinco setas húmedas aportan 40 puntos de agua. Si se añaden cinco asadas, la mezcla queda neutra y la poción vuelve al grado I.

## Consulta de afinidad pura
Para otros estados, usar `prever_mezcla(eleccion, id, humedad, helado, ardiendo)` en [Transformaciones](../nucleo/materiales/transformaciones.gd).
Devuelve también las reglas candidatas de [suelo](TRANSFORMACIONES_FISICAS.md), que dependen de la casilla.

| Ingrediente | Fuego | Agua | Tierra | Viento | Afinidad | Madera | Cristal |
|---|---:|---:|---:|---:|---|---|---|
| Seta | 0 | 2 | 2 | 0 | naturaleza | moja | moja |
| Seta asada | 8 | 0 | 0 | 0 | fuego | prende | funde |
| Seta empapada | 0 | 8 | 0 | 0 | agua | moja | moja |
| Seta helada | 0 | 4 | 0 | 4 | hielo | escarcha | crece |
| Seta electrificada | 4 | 0 | 0 | 4 | rayo | chamusca | carga |
| Esporas | 0 | 0 | 0 | 8 | viento |  |  |
| Seta resonante | 0 | 2 | 2 | 4 | hielo | escarcha | crece |
| Esporas luminosas | 3 | 0 | 0 | 9 | viento |  |  |
| Seta cristalizada | 0 | 6 | 0 | 6 | hielo | escarcha | crece |
| Seta pálida | 0 | 6 | 2 | 0 | agua | moja | moja |
| Flor de luna | 0 | 1 | 0 | 3 | viento |  |  |
| Flor ardiente | 8 | 0 | 0 | 0 | fuego | prende | funde |
| Flor de rocío | 0 | 8 | 0 | 0 | agua | moja | moja |
| Flor cargada | 4 | 0 | 0 | 4 | rayo | chamusca | carga |
| Flor de escarcha | 0 | 4 | 0 | 4 | hielo | escarcha | crece |
| Pétalos al viento | 0 | 0 | 0 | 8 | viento |  |  |
| Lavanda | 0 | 1 | 0 | 3 | viento |  |  |
| Bayas | 0 | 3 | 1 | 0 | agua | moja | moja |
| Helecho | 0 | 2 | 2 | 0 | naturaleza | moja | moja |
| Flor silvestre | 0 | 1 | 0 | 3 | viento |  |  |
| Alga de cueva | 0 | 8 | 0 | 0 | agua | moja | moja |
| Alga seca | 4 | 0 | 4 | 0 | magma | prende_fuerte | funde |
| Alga cargada | 6 | 3 | 0 | 3 | rayo | chamusca | carga |
| Musgo de cueva | 0 | 3 | 1 | 0 | agua | moja | moja |
| Helecho de cueva | 0 | 2 | 2 | 0 | naturaleza | moja | moja |
| Raíz | 0 | 1 | 3 | 0 | tierra | astilla | rompe |
| Raíz carbonizada | 4 | 0 | 4 | 0 | magma | prende_fuerte | funde |
| Raíz hinchada | 0 | 4 | 4 | 0 | naturaleza | moja | moja |
| Raíz magnética | 4 | 0 | 2 | 2 | fuego | prende | funde |
| Cristal de tierra | 0 | 0 | 12 | 0 | tierra | astilla | rompe |
| Resina | 8 | 0 | 0 | 0 | fuego | prende | funde |
| Ámbar | 0 | 0 | 0 | 0 |  |  |  |
| Corteza | 0 | 0 | 8 | 0 | tierra | astilla | rompe |
| Panal | 2 | 2 | 4 | 0 | tierra | astilla | rompe |
| Huevo | 0 | 0 | 0 | 0 |  |  |  |
| Huevo asado | 0 | 0 | 0 | 0 |  |  |  |
| Pluma | 0 | 0 | 0 | 4 | viento |  |  |
| Seda de araña | 0 | 4 | 0 | 4 | hielo | escarcha | crece |
| Carbón | 4 | 0 | 4 | 0 | magma | prende_fuerte | funde |
| Piedra | 0 | 0 | 4 | 0 | tierra | astilla | rompe |
| Mineral de veta | 0 | 0 | 6 | 2 | tierra | astilla | rompe |
| Esquirla de cristal | 0 | 0 | 6 | 2 | tierra | astilla | rompe |
| Basalto | 4 | 0 | 4 | 0 | magma | prende_fuerte | funde |
| Obsidiana | 6 | 0 | 6 | 0 | magma | prende_fuerte | funde |
| Polvo de cristal | 0 | 0 | 3 | 9 | viento |  |  |
| Cristal cargado | 6 | 0 | 0 | 6 | rayo | chamusca | carga |
| Polvo de geoda | 0 | 0 | 6 | 2 | tierra | astilla | rompe |
| Colmillo de goblin | 0 | 0 | 8 | 0 | tierra | astilla | rompe |
| Jirón de escudo | 4 | 0 | 4 | 0 | magma | prende_fuerte | funde |
| Pelaje de loberno | 0 | 4 | 0 | 4 | hielo | escarcha | crece |
| Garra de canouro | 0 | 0 | 2 | 6 | viento |  |  |
| Baba de lesma | 0 | 8 | 0 | 0 | agua | moja | moja |
| Gota de veneno | 0 | 12 | 0 | 0 | agua | moja | moja |
| Pluma de chamán | 0 | 0 | 0 | 12 | viento |  |  |
| Polvo de gólem | 0 | 0 | 12 | 0 | tierra | astilla | rompe |
| Núcleo de eco | 5 | 0 | 0 | 15 | viento |  |  |
| Geoda resonante | 0 | 0 | 12 | 4 | tierra | astilla | rompe |
| Esencia del elemental | 0 | 10 | 10 | 0 | naturaleza | moja | moja |
| Nenúfar | 0 | 3 | 1 | 0 | agua | moja | moja |
| Espadaña | 0 | 2 | 2 | 0 | naturaleza | moja | moja |
| Brote de chispa | 2 | 0 | 0 | 2 | rayo | chamusca | carga |
| Cristal de escarcha | 0 | 2 | 0 | 2 | hielo | escarcha | crece |
