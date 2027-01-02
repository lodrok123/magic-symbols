# Guía para hacer una skill: personajes modulares, de la lámina al juego

1/1/2027. Pablo: «si todo sale bien crea una guía para crear una skill de todo el proceso». Salió: en una sesión se pasó de una
lámina de un varón y otra de seis prendas a dos cuerpos, seis prendas nuevas para ella, diez pasadas a él y un reparto de vecinos sorteados con los dos
(`docs/capturas/vecinos/reparto.png`). Esta guía recoge el proceso tal como se hizo, con lo que falló por el camino, para
convertirlo en una skill de Claude Code (`.claude/skills/personajes-modulares/SKILL.md`). **No es la skill**: es de dónde sale.

El sistema que alimenta está en `docs/SISTEMA_VECINOS_2027-01-01.md`. Los pedidos de arte, en `arte/meshy/PROMPTS_*.md`.

## Qué tiene que saber hacer la skill

Seis encargos, que son los que llegaron en esta sesión. Cada uno es un procedimiento cerrado con su comprobación.

| Encargo | Entra | Sale |
|---|---|---|
| **A. Un cuerpo nuevo** | lámina de frente, perfil y espalda (pose A, ropa interior lisa) | `arte/modelos/<cuerpo>.glb` riggeado, con las animaciones de la familia |
| **B. Una prenda nueva** | imagen de la prenda SOLA sobre fondo liso | `arte/modelos/ropa_int_<pieza>.glb` + entrada en `ropa.json` |
| **C. El armario para otro cuerpo** | un cuerpo con el mismo esqueleto | `ropa_var_<pieza>.glb` de todas las prendas, sin encajar ninguna a mano |
| **D. Alta en el sistema** | prendas instaladas | pieza en `nucleo/datos/vecinos.json` (ranura, tela teñible, colores por oficio) |
| **E. Un kit por oficio** | lámina con todas las piezas sueltas de un oficio | todas sus prendas instaladas desde UNA generación |
| **F. Una cabeza** | imagen de un busto (una cara) | cabeza de recambio que el sorteo reparte y que cambia de pelo y piel |

Cuándo debe saltar: «crea un personaje / un cuerpo / un habitante», «te paso la ropa», «viste a X», «pásale esta prenda al
varón», «añade esta pieza a los oficios», o una imagen de lámina de personaje o de prendas con intención de meterla en el juego.

## Lo que hace falta antes (entorno)

- **Godot 4** (`GODOT=<ejecutable>`), con `--headless --import --path .` después de cada `.glb` nuevo.
- **Blender**: en la nube no hay; `herramientas/rig/blender_nube.sh` instala `bpy` por pip y se usa igual que `blender -b -P`.
  Variable `BLENDER_NUBE` = carpeta donde dejarlo instalado.
- **Meshy por API** (`herramientas/rig/meshy_generar.py`): la clave NO va en el chat, ni en una variable, ni en el repo. En la
  nube es un secreto de red del entorno para `api.meshy.ai` (lo pide la herramienta de credenciales; el proxy lo añade a cada
  petición) y hay que permitir además `assets.meshy.ai`, de donde se descargan los modelos. En local, `MESHY_API_KEY` en el
  entorno. 30 créditos por modelo con textura.
- Para mirar: `xvfb-run` + Godot con `--rendering-driver vulkan` (las láminas de `herramientas/captura_vecinos.gd`).

## A. Un cuerpo nuevo

1. **Preparar las vistas.** De la lámina, una imagen por vista (frente, perfil, espalda), cuadrada, fondo blanco, sin rótulos ni
   líneas de guía (las líneas de cota que cruzan la figura hay que borrarlas: Meshy las modela). Comprobar el tamaño REAL de la
   imagen antes de recortar: una captura de móvil no mide lo que parece.
2. **Generar.** `python3 herramientas/rig/meshy_generar.py <salida.glb> frente.png perfil.png espalda.png --pose a-pose`
   (varias imágenes = multi-imagen). Sin `--caras`: el cuerpo se pide entero (600 000 triángulos) y se reduce aquí, por zonas.
3. **Reducir por zonas.** `blender -b -P herramientas/rig/decimar_por_zonas.py -- <meshy.glb> <carpeta> <nombre>` → ~30 000
   triángulos con la cara y las manos cuidadas.
4. **Medir las articulaciones.** `blender -b -P herramientas/rig/medir_articulaciones.py -- <decimada.glb> "" <lámina.png>`.
   Las saca de las de `jugadora_intermedia` (afinadas a mano) y de los puntos de referencia de las dos mallas, e imprime las
   tablas `TRONCO`, `EXTREMIDADES`, `MANO_A_CORAZON` y el umbral de la cabeza listas para pegar. **Mirar la lámina**: los puntos
   tienen que caer dentro del cuerpo y en las articulaciones. En el varón solo hubo que mover a mano el hueso de la cabeza.
5. **Riggear.** Copiar `tools/autorig_habitante_varon.py` a `tools/autorig_<cuerpo>.py`, pegar las tablas y lanzarlo con una
   carpeta de capturas como tercer argumento: deja el cuerpo en reposo, brazos arriba, codo y rodilla a 90°, puño y cabeza girada.
   Lo que hay que mirar y lo que se tocó en el varón:
   - costado y axila al levantar el brazo (la frontera tronco/brazo se mide en SU malla: `AXILA`, el centro del hueco);
   - la clavícula y la nuca al girar la cabeza (nada por debajo del cuello sigue a la cabeza);
   - la rodilla (muslo y espinilla se reparten en una banda centrada en el hueso).
6. **Instalar.** Sin carpeta de capturas escribe `arte/modelos/<cuerpo>.glb` (a 1,7 de alto) y `<cuerpo>_encaje.glb`.
7. **Darlo de alta en el juego** (`jugador/pj_3d.gd`): `CUERPO_DE` (de quién toma las tablas de animación y postura), `MALLA_DE`
   (su `.glb` propio), `ROPA_POR_DEFECTO`; y en `jugador/complexion.gd`, su fila de `CUERPOS`.
8. **Comprobar:** de pie y andando, desnudo, en una lámina del juego. Si anda bien sin ropa, el rig está; lo demás es ropa.

## B. Una prenda nueva (sobre `jugadora_intermedia`)

1. **Imagen de la prenda sola** (no puesta en un personaje: Meshy modelaría el personaje). De una lámina con varias, un recorte
   cuadrado por prenda.
2. **Generar:** `python3 herramientas/rig/meshy_generar.py <pieza>_meshy.glb <pieza>.png --caras 20000`.
3. **Config de encaje** `herramientas/rig/ropa_intermedia_<pieza>.json`: el `perfil` son nudos `[alto en la prenda, alto en el
   cuerpo, [ancho, fondo delante, fondo detrás], desplazamiento]`. Alturas útiles del cuerpo (1,7): hombros 1,27 · cintura
   1,05–1,10 · cadera 0,85 · coronilla 1,70. Las seis de los oficios sirven de plantilla (falda, corpiño, mandil, mantón,
   pañuelo, sombrero).
4. **Encajar e instalar de una vez:** `herramientas/rig/instalar_prenda.sh <pieza> <pieza>_meshy.glb [rigido=mixamorig_Head]
   [doble_cara] [zonas=<reglas.json>]`. `rigido=` para lo que va en la cabeza (sombrero, pañuelo): si no, el ala coge peso de
   los hombros y se dobla.
5. **Entrada en `arte/modelos/ropa.json`:** `glb`, `capa` (`medio` o `exterior`), `cuerpo` y **`oculta`**: las zonas con nombre
   del cuerpo y del conjunto que la prenda tapa. Sin `oculta`, la ropa de debajo asoma; con ella no hace falta que la prenda
   envuelva nada. Si la prenda tapa algo que aún no es zona (pasó con el pantalón bajo la falda), se añade la regla a
   `herramientas/rig/zonas_intermedia_conjunto.json` y se vuelve a montar el conjunto; la jugadora tiene que verse igual.
6. **Mirar** la prenda sola y combinada, de frente, tres cuartos, lado y espalda, quieta y andando. Dos o tres pasadas de
   perfil son lo normal: primero la altura, luego el ancho, luego lo que asoma.

## C. El armario para otro cuerpo con el mismo esqueleto

`herramientas/rig/pasar_armario.sh [<pieza>...]` lanza `herramientas/pasar_ropa_a_cuerpo.gd` por cada prenda y la apunta en
`ropa.json` como `<pieza>_var`. Después, **volver a lanzar el autorig del cuerpo**: calcula qué pelo sobresale de cada capucha y
lo apunta en `oculta`. Lo que hace la herramienta y por qué (cada punto fue un fallo visible antes de ser una regla):

- lleva cada vértice del hueso de ella al de él (posición, dirección, largo): la manga sigue a SU brazo;
- lo deja **a la misma distancia de la piel de él** que tenía de la de ella (rayos desde el eje del hueso en los dos cuerpos).
  Sin esto la prenda conserva la silueta del cuerpo de origen: el primer varón vestido tenía cintura y cadera de mujer;
- **siempre por fuera de la piel**, con un margen por capa (2 mm el conjunto, 14 mm la capa `medio`, 20 mm la `exterior`), para
  que la prenda de encima no se cruce con la de debajo. En el cuerpo de origen hay prendas que van por dentro sin que se note;
- la tela suelta (faldón, vuelo de capa) sigue al hueso, no a la piel; en cabeza, cuello y manos no se mide la piel.

Vale para cualquier cuerpo con los 65 huesos de Mixamo. El mouro (`fantasma_elfo_rig`) los tiene, con el prefijo `mixamorig:`
en vez de `mixamorig_`: habría que enseñarle a la herramienta esa equivalencia (ver `docs/PENDIENTES_VECINOS_2027-01-02.md`).

## E. Un kit entero por oficio, en un lote (el cantero, 1/1/2027 noche)

Pablo: «no es necesario integrar la ropa de mid, vamos a crear módulos por profesiones» y «genera por lotes como has hecho con otros
assets. Hazlo con muchos polígonos para no perder detalle y después quitamos nosotros los polígonos optimizando». Es el camino barato y
el que mejor salió: **una lámina con todas las piezas sueltas = una generación = 30 créditos**, en vez de 30 por prenda.

1. **La lámina:** las piezas sueltas, separadas entre sí, cada una hueca y en su postura de uso (la correa dibujada pasando por el
   hombro sale puesta). Al lado, el personaje vestido en tres vistas: es la referencia de cómo debe quedar, no se manda a Meshy.
2. **Generar el panel de las piezas** sin `--caras` (malla densa; el cantero, 1,7 millones de triángulos).
3. **Partir el lote:** `arte/meshy/separar_lamina.py <lote.glb> <carpeta> --lamina <panel con fondo blanco> --ids ...`. Los pares (botas,
   brazales) salen como dos piezas: se usa una y se refleja.
4. **Colocar** cada pieza sobre el cuerpo: `herramientas/rig/colocar_kit.py` con un `kit_<oficio>_<cuerpo>.json`. Tres modos: `caja`
   (túnica, pantalón, cinturón: la caja de la pieza a una caja del cuerpo, con las mangas giradas al brazo), `pie` (bota: suela al suelo,
   puntera adelante) y `hueso` (brazal: un tubo a lo largo de un hueso). Suelda, reduce y **hornea una textura propia por pieza**: el
   atlas del lote mezcla las islas de todas y, sin eso, cada costura coge el color de la pieza vecina (rayas claras sobre el cuero).
5. **Encajar e instalar:** `CUERPO=habitante_varon herramientas/rig/instalar_prenda.sh <oficio>_<pieza> <colocada.glb>`, con
   `"ya_colocada": true` en su config. De dentro afuera: lo de debajo primero, y cada pieza con `sobre` las que tapa.
6. **Zonas del cuerpo:** sin el conjunto base debajo, cada pieza apaga el trozo de piel que tapa (`piel_torso`, `piel_brazo`, `piel_codo`,
   `piel_muslos`, `piel_pies` en `tools/autorig_habitante_varon.py`). Sin eso el brazo asoma por la manga al andar.
7. **Alta** como en D, con ranuras propias (`piernas`, `pies`, `brazos`, `cinto`) y un oficio sin `base`.

Dos avisos que costaron una vuelta: las ventanas de tinte se miden con la textura **en lineal** (es como la ve el shader; medida en
sRGB, la del cantero teñía el bordado y dejaba la tela), y `nucleo/datos/vecinos.json` se edita como texto, no volcándolo desde un
programa (pierde su formato de una línea por receta).

## F. Cabezas de recambio (1/1/2027, noche)

Pablo: «generar caras para multiplicar las posibilidades junto al color del pelo». Una cabeza es una pieza más: apaga la del cuerpo y se
pone en su sitio. Hechas las doce de su lámina (`arte/meshy/entrada/cabezas_varon/`; `docs/capturas/vecinos/cabezas.png`).

1. **Generar: las doce en un modelo, desde la web de Meshy.** Pablo lo hizo con topología inteligente a 25 000 caras: doce cabezas
   separadas y enteras en un FBX (`arte/meshy/entrada/cabezas_varon/lote_12/`). Se parte con `arte/meshy/partir_rejilla.py <modelo>
   <carpeta> 4 3` (cada trozo suelto va a la celda de la rejilla donde cae: una cabeza viene en varios trozos, los ojos aparte).
   Por la API, mis tres lotes (cuatro caras en cuadro, cuatro en fila sobre una peana, pelo y barbas sueltos) dieron UN objeto fundido cada
   vez: iban con el modelo denso (`latest`). «Smart Topology» es otra familia de modelos. El de la web de Pablo es `meshy-t3` (caras
   cuadradas, tope 25 000): por la API, `meshy_generar.py <salida.glb> <lámina.png> --inteligente 25000` (20 créditos, una sola imagen).
   `meshy-t2.5` (15 créditos) NO vale para láminas: separa las caras pero las deja planas, en relieve (probado con las de mujer).
   Probado con la lámina de mujer: por la API salen las doce separadas y con volumen, como en la web. Con 3 000 a 5 800 triángulos y unos 590 px de textura
   por cabeza basta: en el juego no se distinguen de una densa de 14 000.
2. **Colocar:** `colocar_kit.py`, modo `cabeza` (`herramientas/rig/kit_cabezas_varon.json`). Corta el busto por donde acaba el cuello, la
   escala según su tamaño en la lámina (`escala`), apoya el corte en el anillo del cuello del cuerpo (1,36 m en el varón) y cierra el cuello
   hasta él. Y lleva la textura a los colores de partida del cuerpo (pelo naranja, su tono de piel), con la sombra de la cara pintada.
3. **Instalar:** `instalar_prenda.sh cabeza_NN <colocada.glb> rigido_sobre=mixamorig_Head:1.40 material=piel_cara`, con
   `"sin_empuje": true` en su config. En `ropa.json`, `oculta` = `piel_cabeza` + todas las zonas `pelo_fuera_…` del cuerpo.
4. **Alta:** `cabezas` en `nucleo/datos/vecinos.json` ({nombre, cuerpo, prenda, peso}); `cabeza_base` es el peso de quedarse con la del
   cuerpo. Se sortea con dado propio: añadir cabezas no cambia la ropa de nadie.

Por qué cada cosa (todo salió mal una vez):
- **Colores de partida.** El juego cambia pelo y piel midiendo el texel; el castaño y el moreno de Meshy ni se recoloreaban ni casaban con
  el cuello. La imagen horneada de 8 bits está en sRGB: hay que pasarla a lineal para medir.
- **Material `piel…`.** `Pj3D.colorear` solo toca los materiales que empiezan por `piel` o `pelo`, y `Pj3D` les da la luz del cuerpo (plana)
  y el color ya pedido aunque la cabeza se ponga después.
- **Sombra pintada.** Con luz plana, una cara esculpida es un óvalo liso: se hornea luz de arriba y oclusión en la piel, sin bajar de 0,7
  de luz (más oscuro, el shader ya no la tiene por piel y no la tiñe) y desvanecida hacia el cuello para que la costura no se vea.
- **Corte del cuello.** Una cara afilada es tan estrecha bajo la barbilla como el cuello: se corta donde empiezan los hombros, no en el mínimo.
  En las doce va a mano (`corte_en`, justo sobre el cuello de la camisa): con cuello grueso o barba larga el corte automático sube demasiado.
- **Mechas y nuca.** Un mechón claro tiene el color de la piel y al teñir el pelo de negro quedaba de color carne: lo que sale piel pero
  está rodeado de pelo en la cabeza (no en la textura) pasa a pelo; detrás de las orejas y en la coronilla, con menos exigencia.
- **Canas (`"cana": true`).** El pelo gris es más claro que la piel y la regla general los confunde: se separan por saturación y el pelo
  se deja gris, sin el tinte cálido, para que el shader no lo tiña como piel.
- **Sombreado suave.** La sombra pintada sale de las normales: una malla de pocas caras sin suavizar la dejaría a facetas.

Límites de hoy: nadie con sombrero o capucha lleva cabeza de recambio (están encajados sobre la cabeza del cuerpo; `Vecinos.cubre_cabeza`);
solo varón; las canas (pelo sin color) no cambian con el color de pelo del vecino; en la 04 (la más morena) quedan mechas de color
carne al teñirla de oscuro. Todas las de un lote llevan la misma `escala`, para que guarden su tamaño relativo. Una cabeza
sin lámina con que medirla lleva `alto_cabeza` (m del corte a la coronilla) en vez de `escala`, y `corte_en` si el cuello no tiene hombros.

## G. Un cuerpo derivado por código: el grueso (1/1/2027, noche)

Pablo: «Crea también un modelo de personaje más obeso para la cara gorda» y, antes de gastar en Meshy, «¿Podemos crear la variante gorda
por Blender?». Sí: el grueso es el varón ENGORDADO AL CARGAR, con la misma cuenta para la piel y para cada prenda.

- `jugador/silueta.gd` (`Silueta`, silueta «grueso» de `nucleo/datos/siluetas.json`; hasta el encargo I era `FormaGruesa`): el tronco crece desde el eje del cuerpo (sobre todo la barriga, hacia delante) y se desvanece
  a nada en el anillo del cuello; muslos, pantorrillas, brazos y antebrazos se hinchan alrededor de su hueso; manos, pies y cabeza no
  cambian. Cada vértice hace la media, con sus pesos, de lo que le pide cada hueso. Una vez por malla y sesión.
- `Pj3D`: `habitante_grueso` en `CUERPO_DE`, `MALLA_DE` (= la del varón), `FORMA_DE` (= «grueso») y `ROPA_POR_DEFECTO`.
- No hay .glb ni armario grueso: le vale TODA la ropa del varón, y la que venga, sin encajar nada. Las cabezas casan igual (el cuello no se mueve).
- `Vecinos`: una cabeza puede pedir cuerpo (`"personaje": "habitante_grueso"` en `cabezas`); quien la lleva se monta con él. El sorteo
  de cuerpos, la ropa y los colores de nadie cambian. Hoy lo piden las cuatro caras gruesas (02, 05, 07 y 10).
- `herramientas/rig/engordar_glb.py <entrada.glb> <salida.glb> [silueta] [fuerza]`: la misma cuenta sobre un .glb, fuera del juego, para
  abrir el cuerpo (o una prenda) en Blender. Los dos leen los números de `nucleo/datos/siluetas.json`.

Por qué así y no un cuerpo nuevo de Meshy: un cuerpo nuevo hay que riggearlo y encajarle otra vez todo el armario, y cada prenda futura
dos veces. OJO con el precedente: el varón derivado de la mujer por este mismo mecanismo (`FormaVaron`) Pablo lo rechazó («se nota que
está modificada»). Este es otro caso (engordar no cambia de sexo ni de esqueleto), pero la silueta la juzga él: `docs/capturas/vecinos/grueso.png`.

Lo que salió mal y quedó arreglado: el talón bajaba del suelo (lo que queda más allá del extremo de un hueso solo se aparta del eje, no
se alarga); los muslos se cruzaban (cada pierna se queda en su lado). Lo que queda a la vista: el peto del mandil se despega del pecho;
quien lleva sombrero o capucha no lleva cabeza de recambio, así que nunca sale grueso.

## H. Cabezas de recambio sobre el cuerpo de ella (1/1/2027, noche)

El cuerpo de las vecinas es el .glb de la JUGADORA, y su cara va en la superficie `piel` con los brazos: no había nada que apagar.
`jugador/cabeza_aparte.gd` (`CabezaAparte`, `Pj3D.FORMA_DE` = «cabeza_aparte») parte `piel` por el anillo del cuello (1,27 m) al cargar
una vecina y deja la cabeza en `piel_cabeza`, la última superficie. El .glb y la jugadora no se tocan. Basta la altura: en `piel`, entre
el cuello de la camisa y el borde de la melena solo hay cuello.

Las doce cabezas de mujer (`cabeza_m01` … `cabeza_m12`) se instalan como las del varón, sobre jugadora_intermedia, con
`herramientas/rig/kit_cabezas_mujer.json`. Lo que cambia respecto a las del varón, todo en `colocar_kit.py`:
- `melena`: el cuello se busca por delante (`barbilla`, `cara_x`, `cuello_ancho` leídos en una vista de frente con regla), y el pelo que
  cuelga junto a él no se cierra con el cuello. El pelo largo queda cortado a la altura del hombro.
- `cuello`: el cuello del cuerpo a mano, porque la melena de ella cae hasta el anillo. Las medidas son del cuerpo de ENCAJE (1,70 de
  alto; el del juego es 5,1 cm más bajo de espinillas): anillo a 1,321.
- Se tiran los mechones sueltos de la cabeza vecina; la nuca oscura se sube a la luz del pelo; `pelo_por_saturacion`, `todo_pelo_atras`
  y `saturacion_piel` para los casos que fallaban. Detalle y límites: `arte/meshy/entrada/cabezas_mujer/LEEME.md`.

## I. Varias siluetas de un cuerpo y la paleta de piel (1/1/2027, noche)

Pablo: «por Blender, usando a la jugadora, crea varios cuerpos distintos de mujer: más voluptuosa, más gorda, etc.» y «ve generando
distintos tonos de piel tomando de base los tonos de las cabezas».

**Siluetas.** El mecanismo del grueso (encargo G), hecho general: `jugador/silueta.gd` lee de `nucleo/datos/siluetas.json` cuánto crece
o mengua el tronco a los lados, por delante y por detrás (un tanto de base y «bultos» alrededor de una altura: busto, cintura, barriga,
cadera) y cuánto se hincha cada miembro. Una silueta nueva = una entrada en ese json y su personaje en `Pj3D` (`CUERPO_DE`, `FORMA_DE`,
`ROPA_POR_DEFECTO`). Las de ella: `mujer_voluptuosa`, `mujer_rellena`, `mujer_gruesa`, `mujer_robusta`, `mujer_delgada`
(personajes `habitante_mujer_<nombre>`, con `FORMA_DE` = «cabeza_aparte+mujer_<nombre>»: las formas se encadenan con «+»).
- Medir antes el cuerpo: `eje` (la columna de ella va 3 cm adelantada en la cintura; escalar desde z = 0 le hundiría la espalda),
  alturas de busto, cintura y cadera, y dónde empieza a desvanecerse hacia el anillo del cuello.
- Toda la ropa del cuerpo vale para todas sus siluetas, también la que se instale después (los vestidos): se instala UNA vez, sobre el
  cuerpo de serie.
- `Vecinos`: `siluetas` en `vecinos.json` (por cuerpo, personaje -> peso; «» = de serie), con su propio dado. La gruesa no está en el
  sorteo: la piden las caras gruesas (`"personaje"` en la cabeza), que mandan. Un vecino con nombre puede fijar `"silueta"`.
- Lo que cuesta: medio segundo la primera vez que se carga cada silueta (cuerpo y conjunto), y algo más por cada prenda nueva.
- Límites: los hombros y la cadera se ensanchan poco, porque brazos y piernas no se apartan del tronco (siguen en su hueso); en la
  gruesa el brazo queda pegado al costado. No hay silueta que cambie la estatura ni el largo de los huesos: eso es `Complexion`.
- El .glb de una silueta, para Blender: `python3 herramientas/rig/engordar_glb.py arte/modelos/jugadora_intermedia.glb <salida.glb> mujer_gruesa`.

**Piel.** `Complexion.PIELES`: diez tonos. Seis salen de medir la piel iluminada de las caras de las dos láminas (clara, trigueña,
dorada, tostada, canela, cobriza); el tinte es el color de cada una dividido por el de la más clara, en luz lineal. Morena, oscura y
ébano siguen la misma deriva más allá de las láminas, que no pasan de cobriza. OJO: el shader solo tiñe entera la piel cuya textura
tiene saturación entre 0,38 y 0,62; una cabeza de recambio se pinta dentro de ese tramo (`saturacion_piel` en su kit) o sale a
manchas con los tonos oscuros. Las doce del varón se reinstalaron por eso.

## D. Alta en el sistema de vecinos

En `nucleo/datos/vecinos.json`, la pieza: `ranura` (`base`, `falda`, `torso`, `abrigo`, `tocado`), `prenda` (un id, o
`{"mujer": "<x>_int", "varon": "<x>_var"}`), `cuerpos` si no es para todos, `tapa` (ranuras que anula, p. ej. una capucha anula
el tocado), `no_con` (piezas de otra ranura con las que no casa) y **`telas`**: la ventana de color que se tiñe. La ventana se
MIDE en la textura de la prenda (tono y valor del color dominante), no se estima. Después, en cada oficio, su peso en la receta
y los colores que admite.

## Las comprobaciones que cierran el trabajo

```
godot --headless --path . --script res://herramientas/prueba_vecinos.gd       # 37 OK
godot --headless --path . --script res://herramientas/prueba_habitantes.gd    # 41 OK
godot --headless --path . --script res://herramientas/prueba_vestuario.gd     # y jugadora_base, marimanta, mixamo_clips…
xvfb-run -a godot --path . --rendering-driver vulkan --script res://herramientas/captura_vecinos.gd   # reparto.png
```

Y **mirar la lámina**: las pruebas no ven una falda que asoma, un pañuelo alto o un sombrero que flota. Además, siempre que se
toque el conjunto base o el shader, comparar la lámina de la jugadora en pose fija con la de antes.

## Reglas de la casa que la skill debe respetar

- Todo en castellano: código, comentarios, documentos y mensajes.
- Cada archivo tiene dueño (`docs/PROPIETARIOS.md`); lo que se toque de otro se dice en `docs/DIARIO.md`.
- No `git add -A`: Godot, al importar, deja `.uid` sueltos del generador de mapas y toca un `.blend.import`; se descartan.
- Los pedidos a Meshy son piezas sueltas (una por imagen, o un oficio entero en una lámina: encargo E), no personajes vestidos: de un
  personaje vestido la ropa sale soldada al cuerpo y sin lo que queda tapado.
- Un cuerpo derivado deformando otro no vale: Pablo lo rechazó a la primera («se nota que está modificada»). Un cuerpo nuevo se
  pide entero.
- Antes de gastar créditos, decir cuántos. Después, decir cuántos quedan.

## Esqueleto propuesto para `SKILL.md`

```markdown
---
name: personajes-modulares
description: Crea cuerpos y prendas para los habitantes de Terra Fina a partir de láminas (Meshy por API, rig, encaje, paso
  del armario a otro cuerpo y alta en el sistema de vecinos). Úsala cuando Pablo pase una lámina de personaje o de ropa, o
  pida un cuerpo, un atuendo o un oficio nuevo.
---
1. Decidir cuál de los encargos es (A cuerpo, B prenda, C armario, D alta, E kit de oficio en un lote, F cabeza). Pueden ir encadenados.
2. Comprobar el entorno (Godot, Blender, acceso a Meshy y saldo).
3. Seguir el procedimiento del encargo en docs/GUIA_SKILL_PERSONAJES_MODULARES.md, mirando una lámina después de cada paso.
4. Pasar las pruebas, regenerar el reparto y enseñárselo a Pablo.
5. Apuntar en docs/DIARIO.md qué se tocó de otros dueños; commit solo de lo propio.
```

Para que sea una skill de verdad y no un documento, le faltan dos cosas que conviene hacer al crearla: mover a
`scripts/` de la skill un lanzador único (`personaje.sh cuerpo|prenda|armario|alta …`) que encadene los pasos de arriba, y tres
casos de prueba con su lámina esperada (este varón, el mandil y el armario pasado), para saber si un cambio la estropea.

## J. Muchos oficios a la vez: láminas compuestas por tipo (las mouras, 1/1/2027)

Pablo trajo trece oficios con sus seis piezas ya recortadas: «agrupemos lo máximo posible para ahorrar créditos».

1. **Se paga la lámina, no la pieza.** Una generación cuesta 30 créditos con una pieza o con trece. 78 piezas: 6 láminas de trece
   (180 créditos) en vez de 13 de seis (390).
2. **Componer:** `arte/meshy/componer_lamina.py <laminas.json>` toma un recorte por pieza, le quita el fondo rellenando desde los bordes
   (una blusa clara no se confunde con el fondo) y las pega en cuadrícula sobre un fondo liso. Cuadrada (4×4): si Meshy encuadra la
   imagen en un cuadrado, una lámina apaisada desperdicia la mitad.
3. **NO agrupar por tipo con el modelo denso.** Lo hice (trece vestidos en una lámina) y Meshy devolvió UN vestido inventado: 30
   créditos perdidos. El modelo denso (`latest`) toma los objetos parecidos por vistas del mismo y los funde; ya había pasado con las
   caras y estaba apuntado. Con él, cada lámina lleva piezas DISTINTAS (un oficio: vestido, botas, bolsa… como el cantero). Para
   objetos parecidos juntos, el otro modelo: `--inteligente 25000` (`meshy-t3`), con su tope de 25 000 caras para toda la lámina.
4. **Textura a 4K** (`meshy_generar.py --textura 4k`): cuesta lo mismo que a 2K (probado) y es lo único que se reparte entre las piezas.
5. **Los ids los escribe el compositor** (`<lámina>.ids.txt`) contando las cajas como `separar_lamina.py`: un par de botas separadas
   son dos (`_a`, `_b`); unos zapatos que se solapan en el dibujo, una.
6. **Antes de gastar en todas, una de prueba** (esta vez ahorró 150 créditos). Y antes de la prueba, releer qué falló en los lotes
   anteriores: `arte/meshy/entrada/cabezas_varon/LEEME.md` y `arte/meshy/entrada/mouras/LEEME.md`.
7. **Con `meshy-t3` sí salen separadas** (probado el 2/1/2027: trece vestidos, 20 créditos). Tres cosas que pide ese modelo en el kit:
   `"subdividir": 1` (llegan con 2 000 a 6 000 triángulos y se ven a facetas), `"espalda_del_frente": true` donde Meshy pintó la espalda
   con la tela de otra pieza, y en un vestido `"mangas": {"bajo": …}` y `"vuelo"` (la falda también queda por fuera del hombro: sin la
   raya, el giro de la manga se la lleva). Contar con que una o dos piezas de cada lámina salgan con el FRENTE mezclado: esas se repiten.
8. **Instalar un lote entero:** `herramientas/rig/instalar_kit.py <kit.json> <piezas> <trabajo> <pieza>…` coloca, encaja y monta cada
   pieza; `--alta` al final las apunta en `ropa.json`. Cuatro órdenes a la vez, y **por tandas**: lo de debajo antes que lo que lleva
   `"sobre"` (la blusa antes que el corpiño, la falda antes que el delantal). Las 65 prendas de las mouras: unos 45 minutos.
9. **Cómo se coloca cada tipo** (`herramientas/rig/kit_mouras/` es el ejemplo, un archivo por oficio; medidas del cuerpo de ella: cintura 1,07, hombro 1,25, cuello 1,31):
   - vestido, blusa: `caja` de cuello a bajo, a su escala dibujada, con `"mangas": true`. Una blusa se mide CON sus mangas de farol,
     que cuelgan más que el talle: el bajo de la caja va a 0,97, no a la cintura;
   - falda, pantalón, delantal de cintura: `caja` con `"arriba": [0.25, 0.22]` (la cinturilla abraza el talle y lo demás la sigue);
   - bombachos bajo un vestido: `"cortar_sobre"` (solo la pernera; el muslo, que es ancho, atraviesa la falda al mover la pierna);
   - corpiño: `caja` con `ancho` y `fondo` (por su alto sale estrecho); fajín y cinturón: `caja` con `"de"` (manda el aro);
   - botas: `pie`; si el par llegó en una pieza, `"uno_del_par": true`. Zapatos: `"largo_pie"` y `"ancho": 1.65` (el pie de ella es
     ancho: por el alto el zapato sale de niña);
   - bolsas, mochila, carcaj, broche, peineta: `caja` con `centro`, `"rigido": <hueso>` y `"encaje": {"sin_empuje": true}`; lo que va a
     la espalda, `"giro": [0, 0, 180]`.
10. **Probar antes de instalar:** colocar todas las piezas de un oficio y verlas juntas sobre el cuerpo en Blender tarda un minuto;
    instalar, uno por pieza. Los tamaños se afinan ahí. Lo que esa vista NO enseña: lo que la pose del juego saca (el muslo del
    bombacho, la falda entre los pliegues del delantal). Eso se ve en el juego.
11. **La revisión se entrega con el formato del concepto:** por oficio, arriba la lámina de Pablo y abajo lo mismo en el juego (frente,
    perfil, espalda y las seis piezas con su veredicto). Con la cabeza, el pelo y la piel del concepto se compara de un vistazo.
12. **Lo que no salió:** sobre la silueta GRUESA la ropa de capas se descoloca (el delantal flota, el sobrevestido se abre); un delantal
    sobre una falda plisada deja asomar los pliegues aunque se suba el margen; la espalda rehecha con el frente sirve para un vestido,
    no para una capa con dibujo propio detrás.
13. **Pulir lo que ya hay, sin créditos** (llevó las mouras de 3,2 a 5,2):
    - `recorte` y `recorte_espalda`: la textura se vuelve a proyectar desde el dibujo. Solo hay frente y espalda: los costados salen
      estirados. Para evitarlo hay que pedir también el perfil de cada pieza;
    - `a_mano` (`pano_sobre.py`): delantales («pano») y cinturones («cinto») caen sobre la prenda ya puesta en vez de atravesarla;
    - `tapada_por` y `tapada` (`recortar_tapado.py`): se quita lo que otra prenda tapa, con corte limpio; `caja` quita a mano una zona;
    - `oculta_pierna`: esconde el pie o la pierna del cuerpo bajo la bota; `brillo`: apaga el brillo de juguete en la tela;
    - mangas anchas y capas grandes no se arreglan así: necesitan malla nueva.


## K. Un habitante generado YA VESTIDO (piloto: la herrera, 2/1/2027)

Cuando la lámina trae al personaje vestido en tres vistas, sale mucho mejor que vestirlo por prendas: ropa, cuerpo y cara nacen juntos. A cambio, el
módulo es el traje entero. 30 créditos por personaje.

1. **Vistas:** frente, perfil y espalda, cuadradas, fondo blanco, SIN la sombra del suelo ni motas (Meshy las modela).
2. **Generar:** `meshy_generar.py <x>_meshy.glb frente.png perfil.png espalda.png --pose a-pose --textura 4k`.
3. **Reducir:** `decimar_por_zonas.py -- <x>_meshy.glb <carpeta> <x> 46000 zonas.json` (falda, mangas y botas se ven: llevan triángulos).
4. **Hornear:** `hornear_textura.py -- <x>_meshy.glb <carpeta>/<x>.glb <horneada>.glb`. Medio minuto.
5. **Riggear:** medir las articulaciones sobre la foto de frente y de perfil, apuntarlas en `rig.json` y `tools/autorig_vestida.py -- <horneada>.glb
   arte/modelos/<id>.glb rig.json` (con una carpeta al final, capturas en poses). Alta en `CUERPO_DE` y `MALLA_DE` de `jugador/pj_3d.gd`.
6. **Mirar:** `herramientas/captura_vestida.gd`. El clip de andar se pide como `walk`; `andar` encuentra `cargar_andar` (brazos en alto).
