# Piloto de arte V6 y revisión de mejoras

5 de diciembre de 2026. Revisión de las tres observaciones de Pablo sobre V5: cubierta vegetal baja de los packs, orilla demasiado oscura y encuentros angulosos en la ribera. Referencias conservadas: Tiny Glade para continuidad y simplicidad de las formas; Kena para masas vegetales, materiales e integración del bosque.

[Comparar V5 y V6](capturas/piloto_arte_v6_2026-12-05/index.html).

## Cambios aplicados

**Cubierta baja.** Se incorporan `shd_mossy_grass_01` de Stylescape y `pn_fantasyforest_grassmoss` de Pure Nature. Son 432 matas repartidas en manchas fuera del centro del sendero, del recinto ritual y de la franja inmediata del agua. Se normalizan por anchura, se reduce su altura y se orientan con la pendiente del terreno. Esta capa pequeña complementa las briznas dinámicas y la vegetación alta.

**Arena y tierra de la orilla.** La mezcla del piloto anterior multiplicaba el color por varios factores oscuros y extendía musgo y humus por la arena. La V6 reduce esas contribuciones y utiliza una tierra más clara y cálida. La sombra de los árboles se conserva; la franja seca mantiene detalle bajo ella.

**Silueta y juntas.** La variación de anchura de la costa se reduce de 0,06–0,88 u a 0,20–0,55 u. El ruido varía más despacio. Cada lado y cada curva de esquina pasa de 6 a 18 segmentos; aumenta también el muestreo del perfil transversal. Las normales de la franja superior se promedian por posición, independientemente de las costuras de UV, para evitar que los encuentros de tramos parezcan aristas de iluminación.

La orilla mantiene inclinación. La malla de playa y talud de ribera cambia, incluida su franja sumergida inmediata; la lámina de agua, el lecho principal, sus materiales y la simulación mantienen sus recursos. La nueva geometría se genera con una copia local del constructor, sin modificar las orillas del resto de niveles.

## Otras mejoras detectadas

Estas son propuestas para la siguiente revisión; no están aplicadas en V6.

1. **Textura base del terreno. Impacto alto.** El dibujo fino del suelo todavía parece pelo o tejido en zonas abiertas. La cubierta baja añade volumen, pero debajo persiste una escala de detalle demasiado pequeña y uniforme. Conviene recuperar manchas de tierra y musgo de tamaño medio y reducir el contraste del grano fino. En Tiny Glade interesa la lectura de superficies amplias y tranquilas.

2. **Piedra y escala del desgaste. Impacto alto.** En muros y menhires aparece una trama fina repetida; las caras grandes conservan poca fractura estructural. La escalera sigue teniendo más detalle de rotura que las piezas del castro. La siguiente mejora sería unificar tamaño de aristas, desconchados y desgaste, con zonas de piedra expuesta que permitan leer el material.

3. **Masas de vegetación. Impacto alto.** El bosque tiene muchos detalles pequeños de peso parecido. Serían útiles conjuntos más claros de una planta dominante, acompañamiento bajo y espacios de descanso, especialmente junto a los hitos. Aumentar la cantidad de instancias por sí sola puede volver a llenar de ruido la cámara A4. De Kena interesa cómo se organiza el sotobosque alrededor de roca, raíces y recorridos.

4. **Ocultación de árboles próximos. Impacto medio alto.** En la poza se reconoce mucho el tramado del tronco cercano a cámara y la desaparición de hojas. El sistema permite ver a la jugadora, pero su transición llama la atención como un efecto técnico. Merece una revisión en movimiento, concentrando la ocultación en la zona que tapa al personaje.

5. **Puente y estribos. Impacto medio alto.** El cuerpo del puente es fino y tiene una textura más detallada que los grandes bloques de sus extremos. La escala y el acabado de los apoyos siguen comunicando piezas de procedencias distintas. El encuentro con el camino también necesita un desgaste más continuo.

6. **Jerarquía del santuario. Impacto medio.** El cian del altar funciona. Alrededor, varios menhires y remates de muro comparten protagonismo y formas muy regulares. Una silueta principal más singular, un desgaste mejor dirigido y vegetación más selectiva reforzarían su identidad castreña sin depender de añadir efectos mágicos.

7. **Ritmo de la ribera. Impacto medio.** La franja terrestre aún mantiene una anchura bastante continua a escala del plano general. La suavidad de las juntas resuelve un problema local; más adelante convendría alternar pequeños entrantes de vegetación, claros de limo y apoyos de roca para dar variedad al recorrido.

Priorizaría después la textura base del suelo y la coherencia de la piedra. Son las dos familias que más superficie ocupan y cuya escala de detalle todavía separa el piloto de las referencias.

## Revisión y alcance

Validación completa: **103 comprobaciones, 0 fallos**. Se revisan 616 puntos de acuerdo entre malla y altura de apoyo, con una desviación máxima de 0,004 u, además de caminar por ambas superficies. La comparación de color del agua permanece dentro del umbral de 8/255 por canal en las dos muestras. Se han regenerado las 14 vistas de la galería frente a V5.

Medición informativa en RTX 3070, Forward+, 1920 × 1080, sin VSync ni límite de FPS, 180 fotogramas por vista y sin combate:

| Vista V6 | Mediana | Percentil 95 | Llamadas de dibujo, mediana |
| --- | ---: | ---: | ---: |
| Entrada | 19,84 ms | 26,18 ms | 1344 |
| Puente | 19,10 ms | 23,67 ms | 1753 |
| Santuario | 17,59 ms | 21,65 ms | 1296 |

En estas condiciones todavía no se alcanzan 60 FPS sostenidos. Antes de seguir aumentando la densidad conviene revisar agrupación, recorte por distancia y coste de transparencia. Esta medición compara V6 con el laboratorio sin vestir; no mide aisladamente el incremento respecto a V5.

Las capturas usan los mismos destinos y preajustes de V5. La herramienta conserva las comprobaciones del relieve, los apoyos y el recorrido, y el control de materiales y color del agua. Los datos se guardan en [el manifiesto](capturas/piloto_arte_v6_2026-12-05/capturas.json); la medición de coste se limita a entrada, puente y santuario y se guarda en [rendimiento.json](../output/piloto_arte_v6_2026-12-05/rendimiento.json).

Los avisos de recursos al cerrar el ejecutor de Godot siguen siendo los ya observados en versiones anteriores. La V6 hereda V5 y mantiene sus perfiles de altura; no se ha rediseñado el aspecto de los hechizos.

Archivos principales: `laboratorios/piloto_v6/piloto_arte_v6.gd`, `orilla_suave.gd`, `HierbaBajaPN.tscn` y `PilotoArteV6.tscn`. La V5 se conserva para comparar.

`tools/probar_piloto_arte.cmd` abre V6 por defecto; el argumento `v5` abre la versión anterior.
