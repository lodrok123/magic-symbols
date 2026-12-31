# Magic Symbols — Notas de arquitectura

Lo que **el código hace hoy**, con el porqué. Puesto al día el 31/12/2026. Lo que se quiere que haga está en `docs/DISENO_FUTURO.md`; quién toca qué archivo, en `docs/PROPIETARIOS.md`; las capas y contratos entre módulos, en `docs/ARQUITECTURA_MODULAR.md`. Los números sueltos cambian con cada ajuste: si uno no cuadra, manda la constante citada.

> **La idea que sostiene todo el proyecto: el comportamiento son datos, no
> código.** Un elemento es un `.tres`. Un gesto es una plantilla grabada.
> Una reacción es una etiqueta. Una combinación de glifos no está escrita
> en ninguna parte: emerge de leer juntos unos pocos parámetros.

> **Vocabulario.** **Sello = elemento** (fuego, agua…). **Glifo = forma o
> propiedad** (flecha, barrera…). En el código antiguo la forma se llama
> `sigil` (`Sigils`, `Repertoire.sigils`): es lo mismo que glifo.

---

## Estado

Godot 4.7, física **Jolt**, modelos `.glb` y niveles montados con piezas `.tscn`. La cámara es ortogonal.

| escena | qué es |
|---|---|
| `escenas/Arranque.tscn` | **escena principal** (`project.godot`); carga el menú |
| `escenas/MenuPrincipal.tscn` | menú; «Nueva partida» abre `Niveles.NIVEL_INICIAL`, la Cueva de Terra Fina |
| niveles de la demo | la tabla está en `docs/RUTA_DEMO.md` y en `Niveles.RUTA_DEMO` |
| resto de `escenas/Prueba*.tscn` | niveles y salas de prueba, con F6 |
| `laboratorios/*.tscn` | laboratorios: agua, hechizos, recetas, VFX, personajes, catálogo… |

Casi todas las escenas de nivel son la misma maqueta (`presentacion/prueba_test2.gd`, clase `PruebaTest2`) con otro nivel.

| carpeta | qué hay |
|---|---|
| `nucleo/` | datos y reglas sin escena: runas, glifos, `Hechizo`, daño, tinta, partida, misiones, sonido |
| `magia/` | grimorio, `Lanzador3D`, `HechizoVivo`, previsión del hechizo |
| `mundo/` | terreno, agua, estados del suelo, caminos, niveles y mapas |
| `objetos/` | piezas reactivas y de puzle |
| `enemigos/` | `Combate3D` y sus subclases |
| `jugador/` | la jugadora y todos los personajes animados (`Pj3D`) |
| `presentacion/` | la maqueta, VFX, hierba, luz e interfaz (`ui/`) |
| `escenas/` | escenas jugables, reglas de cada nivel y motor de puzles (`puzle.gd`) |
| `laboratorios/`, `herramientas/` | laboratorios; pruebas, escenarios, capturas y generadores |

El juego fue 2D isométrico hasta el 4/10/2026. Por qué se dejó: `docs/DECISIONES_CHATS.md` §2.

---

## Cómo se juega ahora mismo

Las teclas están en `nucleo/controles.gd` y se pueden reasignar desde la pausa. La tabla completa está en `README.md`.

**Lanzar hechizos.** El libro tiene páginas; en cada una se dibuja un sello (o dos) y hasta 6 glifos. Hay dos maneras de lanzar una página:

- **Rápida, con el libro cerrado:** mantener `1`–`4` apunta con el tiempo al 70 %; al soltar, sale. Más de 0,8 s **sobrecarga**: potencia ×1,5 y tinta ×2.
- **Desde el libro:** al cerrarlo con `T` se entra en el modo lanzar, con el tiempo al 30 %; se apunta y el hechizo sale al soltar el clic.

Un haz se **sostiene** volviendo a pulsar su tecla, 3 s como mucho.

**Las páginas no se gastan**: se quedan recargando el tiempo que digan sus glifos, y cada lanzamiento cuesta tinta. Un mago con un solo hechizo listo no tiene decisiones; con varios preparados, entrar en una sala es elegir con qué entras. Podrían gastarse al usarse, pero el libro casi para el tiempo: rehacer un hechizo gastado no costaría riesgo, costaría tedio.

**Qué tienes en cada nivel** lo decide `Repertoire` a partir de la progresión del nivel (`Lanzador3D.progresion_de`): sellos, glifos, número de páginas y capacidad del libro. El libro solo enseña lo activo.

### El libro

El de todos los niveles es el «avanzado» (`Repertoire.libro`), con el aspecto verde de `LibroRojo`. Arriba está el círculo mágico, con dos medallones de sello y una corona de 6 huecos de glifo. Abajo hay **dos zonas de dibujo**: sellos a la izquierda y glifos a la derecha.

**Lo que decide el significado es DÓNDE dibujas, no qué forma tiene.** Un gesto de la zona de sellos solo se compara con sellos, y uno de la de glifos, solo con glifos. Eso permite que el vocabulario crezca sin que cada gesto nuevo degrade a los demás.

---

## Vocabulario de runas

La hoja de referencia dibujada está en **`docs/runas.png`**.

### Elementos (sellos)

| elemento | etiquetas | materia | multiplicador de daño |
|---|---|---|---|
| fuego | `fuego`, `calor` | plasma | 1,10 |
| agua | `agua` | líquido | 0,80 |
| tierra | `tierra` | sólido | 1,15 |
| viento | `viento` | gas | 0,80 |
| rayo | `rayo`, `electrico` | energía | 1,00 |
| hielo | `hielo`, `frio` | sólido | 0,90 |
| magma | `fuego`, `calor`, `tierra`, `magma` | plasma | derivado |
| naturaleza | `agua`, `tierra`, `naturaleza` | líquido | derivado |

**Dos sellos en una página** se resuelven con una tabla (`nucleo/combos_sellos.gd`): fuego + tierra = magma, agua + tierra = naturaleza, agua + viento = hielo, fuego + viento = rayo; fuego + agua y tierra + viento se anulan y no se cobra tinta. Una pareja fuera de la tabla lanza el primer sello. Se resuelve **antes** de construir el hechizo, así que `Hechizo.construir` sigue recibiendo un solo elemento.

`tiempo` es una runa **cinemática** (`RuneData.cinematico`): la jugadora no la traza y solo la usan eventos de nivel o de guion. El vapor no es un elemento: es un efecto.

### Glifos

Un glifo **nunca decide qué es el hechizo**: eso lo pone el elemento. Cada uno es una lista de modificadores en `Sigils.GLIFOS`. La especificación completa está en `docs/GLIFOS_RECETA.md`.

| id | se ve como | qué toca en `Hechizo` |
|---|---|---|
| `linea_x` | haz | un **haz** recto; cada uno lo alarga |
| `linea_z` | muro | un **muro** delante de la jugadora |
| `altura` | altura | alto, hasta 6 glifos |
| `flecha` | flecha | viaja; cada una más suma alcance e impulso |
| `barrera` | barrera | sólida ante proyectiles; 3 vivas como mucho |
| `repeticion` | repetición | una copia más, hasta 4 |
| `rebote` | rebote | un rebote más, hasta 3; cada uno renueva el vuelo |
| `pulso` | crecer | crece mientras vive |
| `permanencia` | permanencia | 2 s más, hasta 25 |
| `raido` | pulso | resuena: late varias veces |
| `perforar` | perforar | atraviesa un objetivo más, hasta 3 |
| `retorno` | retorno | vuelve a la mano |
| `buscar` | buscar | corrige el rumbo hacia el enemigo |
| `retardo` | carga | tarda y sale más grande y más fuerte |
| `suelo` | suelo | pegado al suelo |
| `posicion` | posición | experimental |

Haz y muro no caben en la misma página. En la demo no entran barrera ni altura (`Repertoire.GLIFOS_FUERA_DE_DEMO`).

---

## El lenguaje de glifos: `Hechizo.construir`

Esta es la pieza de la que más se aprende del proyecto. Escribir a mano qué hace cada combinación mata el sistema: cada glifo nuevo obligaría a decidir qué pasa con todos los anteriores.

**Por eso no hay ni una combinación escrita.** Elemento y glifos hablan el mismo idioma, el de los **modificadores** sobre los campos de `Hechizo` (`nucleo/hechizo.gd`, `docs/HECHIZO_CLASE.md`):

```
{campo, op, valor, tope, desde, salta}
  op: suma (v + valor·n) · multiplica (v · valorⁿ) · fija · minimo
```

Añadir un glifo es añadir una línea a la tabla. Cada elemento trae los suyos en su `.tres`.

### El orden en que se construye

`Hechizo.construir(elemento, contadores, calidad)` es el **único sitio** donde nace un hechizo, y siempre sigue el mismo orden:

1. valores por defecto;
2. modificadores del elemento;
3. modificadores de los glifos: primero los que fijan y suman, después las multiplicaciones;
4. topes, y después los mínimos;
5. la calidad del trazo, que multiplica solo `persiste` y `permanencia`;
6. límites globales (`_limitar`);
7. derivados: figura, niveles, punto de lanzamiento, tinta y recarga.

Los glifos llegan como un **multiconjunto**: el orden en que se dibujaron no existe.

### Lo que cuesta y lo que daña

Un solo sitio: `nucleo/dano.gd` (`docs/DANO_Y_TINTA.md`).

- **Daño base**: 12, 24 o 40, según cuántos glifos de daño lleve (3 o más, medio; 5 o más, alto), por el multiplicador del elemento. Débil ×1,5, resiste ×0,75.
- **Tinta**: 8, 18 o 34 según el número total de glifos, más recargos. Se empieza con 100 y el techo es 300.
- **Recarga de la página**: la del glifo más lento más un recargo por glifo repetido, no la suma.

### Topes

Los parámetros se multiplican entre sí, así que sin topes la combinación más creativa sería también la que tira los fotogramas.

- **Por glifo**, en su propia línea de la tabla.
- **Globales**, al final de `construir()`: semieje horizontal 3, alto 6, distancia 8, vida 25 s, 8 copias, 6 glifos.
- **Por lanzamiento**: 32 hechizos vivos (`MAX_VIVOS`) y 2 niveles de hijos (`MAX_PROFUNDIDAD`).

Los hechizos hijos salen de los **eventos** (`al_nacer`, `al_golpear`, `al_matar`, `al_impactar`, `al_detenerse`, `al_expirar`, `al_rebotar`, `al_viajar`), que solo pueden usar un catálogo cerrado de acciones: `danar_area`, `crear_hijo`, `estado_suelo`, `sonido`, `vfx` y `emitir_pulso`.

---

## Reconocimiento de gestos

### `gesture_recognizer.gd` — el reconocedor **$P**

Algoritmo **$P (Point-Cloud Recognizer)** de Vatavu, Anthony y Wobbrock
(ICMI 2012), portado a GDScript. Licencia **New BSD**.
Original: https://depts.washington.edu/acelab/proj/dollar/

**Por qué $P y no $1.** El $1 es *unistroke*: un gesto, un trazo. En
cuanto un glifo necesita varios (la permanencia son dos, la repetición
tres) deja de servir. El $P trata el gesto como una **nube de puntos sin
orden**: da igual cuántos trazos lo formen, en qué orden los dibujes y en
qué sentido vaya cada uno.

**Parámetros elegidos midiendo, no a ojo:**

- **`NUM_POINTS = 16`**. Con 270 gestos deformados, 16 puntos aciertan el
  95,9% y 32 el 97,0% — pero 32 tarda **seis veces más** (105 ms frente a
  17 ms), y el coste crece con cada plantilla grabada. Un punto de acierto
  no lo compensa.

- **Rechazo por MARGEN, no por parecido.** Lo natural sería descartar por
  debajo de cierto parecido. Con el $P **no funciona, y está medido**: los
  aciertos puntúan 0,91 de media, los fallos 0,87 y un garabato aleatorio
  0,83. Los tres rangos se solapan casi del todo. Lo que sí separa es
  cuánto le saca el primero al segundo: en los aciertos el segundo es un
  103% peor; en fallos y garabatos, un 10–12%. `MIN_MARGIN = 0.30`, con
  un corte propio y más bajo para viento y flecha.

> ⚠️ **Con UN SOLO gesto grabado no se puede reconocer nada.** Antes aquí
> se aceptaba sin más —"es el único candidato posible"— y fue un error
> serio: al renombrar los elementos quedó una única plantilla y el juego
> empezó a leer **cualquier** trazo como esa runa, en silencio. Sin
> segundo candidato no hay margen, y sin margen no hay medida. Ahora
> rechaza y dice por consola qué elementos faltan por grabar.

### `gesture_library.gd` / `.tres` — los gestos como dato

Un gesto es un **dato**, no una heurística. Añadir una forma es dibujarla,
no escribir una función que la detecte.

Cada gesto guarda **varias muestras** (4-5): el mismo trazo sale distinto
rápido que despacio, grande que pequeño.

**Modo de grabación**: dentro del libro, `G` lo activa; `1..9` eligen
gesto y **`← →` recorren la lista entera** — hacen falta porque hay más
grabables que teclas. `Retroceso` borra la última muestra, `Supr` dos
veces borra todas las de ese gesto. `tools/podar_gestos.py` limpia
muestras dispersas y nombres muertos del `.tres`.

Vive dentro del propio libro a propósito: las plantillas se graban **en
las mismas condiciones** en que luego se dibujan. Una herramienta aparte
grabaría gestos que no se parecen a los de la partida real.

> El panel de grabación va **pegado a la esquina superior izquierda**, y
> es una corrección: colgado bajo el anillo (radio 250, centrado en una
> ventana de 648 de alto) las dos últimas líneas caían en y=650 y y=672,
> **fuera de la pantalla**. Las esquinas no dependen de lo alta que sea la
> ventana.

### Cómo se eligieron las formas

Las formas salen de la lámina de 24 runas del futhark de Pablo (`docs/runas_lista_definitiva.png`); qué runa es cada nombre está en `GestureLibrary.BIBLIA`. Dos reglas que se midieron y siguen valiendo:

- **Las formas que se parecen van en familias distintas.** Sellos y glifos nunca se comparan entre sí.
- **El $P no normaliza el giro**, así que la orientación distingue: por eso haz y muro son la misma raya, una horizontal y otra vertical.

Todavía no hay muestras grabadas en `gesture_library.tres` de barrera, retorno, carga ni posición.

> **Casi todos los fallos son RECHAZOS, no confusiones.** El sistema dice
> "no te he entendido" en vez de lanzar el hechizo equivocado. En un juego
> de magia eso es exactamente lo que quieres: fallar es gratis,
> equivocarse de elemento no.

---

## Las piezas del sistema

### `runes.gd` — el vocabulario de tipos

> ⚠️ **Los enum no se reordenan.** Los `.tres` y las escenas guardan el
> **número**, no el nombre. Un elemento nuevo va siempre al final, y los
> valores que ya no se usan se quedan.

### `rune_data.gd` + `.tres` — las propiedades de cada elemento

Un elemento es un `Resource`: nombre, color, silueta, `tags` y su **materia** (`estado`, `persiste`, `empuje`, `pisable`, `deja`), más sus `modificadores`.

Las **`tags`** son la pieza más importante del diseño para el mundo: los objetos no preguntan «¿eres fuego?», preguntan «¿traes `calor`?». Cuando el golpe trae el `Hechizo`, sus propiedades físicas (temperatura, humedad, conductividad…) mandan sobre las etiquetas (`nucleo/materia.gd`).

### `Hechizo` y `HechizoVivo` — datos y ejecución

- **`Hechizo`** (`RefCounted`): datos puros, sin nodos. Longitudes en casillas.
- **`HechizoVivo`** (`magia/hechizo_vivo.gd`, `Node3D`): lo ejecuta en el mundo. Es el único sitio donde se pasa a unidades del motor (× 2,3).

`HechizoVivo.crear` asigna los datos **antes** de `add_child`, y la posición **después**. `child_entered_tree` salta dentro de `add_child`, cuando el hechizo aún no tiene posición: por eso los VFX que lo escuchan dibujan con `call_deferred`.

Lo que el hechizo deja en el mundo (llamas, un volumen, tierra, agua) no cuelga de él: vive aparte y dura lo suyo.

### `Lanzador3D` — del libro al disparo

`Lanzador3D` hereda de `Grimorio` (páginas, glifos, plantillas $P, recarga), que es un `Node3D`. Hereda en vez de componer porque la interfaz busca al lanzador por el grupo `"spellcaster"` y lee sus miembros. **El Lanzador solo conjura**: la ejecución es de `HechizoVivo`.

1. **Trazo → página.** El libro entrega el trazo y `Grimorio.add_gesture` lo reconoce y lo guarda en su hueco.
2. **Página → receta.** Se juntan los glifos (`Receta3D`), se toma la calidad del **peor** trazo y se comprueban la materia y la tinta. Lo que no se puede lanzar se avisa; no se recorta en silencio.
3. **Apuntar.** El ratón solo da la **dirección**: todo nace en la jugadora, porque lanzar lejos trivializaba el puzle. La previsión enseña el resultado (`magia/prevision_hechizo.gd`).
4. **Soltar.** Se cobran la tinta y la recarga **al soltar y no al disparar**: si no, se podía lanzar dos veces en la ventana del conjuro.
5. **Conjurar.** El disparo sale cuando el clip llega a su punto de lanzamiento (`CastPoints`). Mientras, se emite `conjuro_fase("runa" | "voluta" | "forma" | "disparo")` para los VFX.
6. **Disparar.** `Hechizo.construir` → `lanzar_hechizo` → `HechizoVivo.crear`.

### El contrato `on_spell_hit`

**Este es el patrón clave del proyecto.** Combate y puzles usan el mismo mecanismo, y el hechizo nunca tiene una lista de «cosas que existen». El contrato completo está en la cabecera de `magia/lanzador_3d.gd`:

- **Obligatorio:** `on_spell_hit(rune_data, direccion, hechizo = null)` en un `Area3D` de la capa `CAPA_REACTIVO`. `direccion` es horizontal y unitaria, o cero si el hechizo está quieto. Se decide por etiquetas o por `Materia`, nunca por el tipo de runa.
- **Opcionales:** `spell_reacts`, `spell_passes_through`, `spell_flies_over`, `carried_element`, `bloquea_proyectiles`, `refleja_a`, `push`, `nivel_altura`, `punto_activacion`.

Todo golpe pasa por **un único punto**, `Lanzador3D._golpear`.

**El viento lleva llamas:** al cruzar algo que arde recoge su `carried_element()` y prende lo de más allá.

### Cómo encuentra un hechizo lo que toca

El hechizo **pregunta**; no hay un área que espere a que algo entre.

- **Proyectil.** En cada paso consulta las casillas (paredes y suelo), lanza un rayo contra las áreas reactivas y de bloqueo, y mira enemigos y reactivos por distancia. Golpea cada cosa una vez. Donde se para aplica su materia. El alcance se mide **en planta**, porque un arco recorre más en 3D.
- **Volumen quieto.** El elipsoide se rasteriza a casillas y golpea lo que haya en ellas.
- **Haz.** Instantáneo y perforante: 2 casillas, y 2 más por cada glifo, hasta 6 (10 sostenido).

> El proyectil se ve y choca a **la mitad de su tamaño** (`Hechizo.ESCALA_PROYECTIL`, tras el playtest del 21/10: medía más que la jugadora). No cambia el coste ni la zona.

### Qué hace al llegar: el estado de la materia

| estado | qué hace |
|---|---|
| sólido | construye tierra si es `pisable`; si no, bloquea la casilla |
| líquido | añade agua a `AguaSim3D` |
| plasma | zona que hace daño a pulsos |
| energía | descarga que recorre el agua conectada |
| gas | zona de empuje |

Lo que viaja se queda `permanencia` segundos donde llega; lo que nace quieto dura `persiste + permanencia`.

### Lecciones de Godot que salieron aquí

- **Una lambda que captura `self`** da error en el motor si el nodo muere antes, aunque compruebe `is_instance_valid`. Se usan `bind(weakref(...))` y métodos estáticos.
- **Temporizadores que respetan la pausa:** `create_timer(t, false)`.
- **Los pulsos de zona van directos a `receive_damage`**, no pasan por `on_spell_hit`: tienen que consultar el escudo.
- La zona que nace donde se para un proyectil no vuelve a cobrar en el mismo instante a quien ya recibió el golpe.

---

## El mundo: objetos que reaccionan

El hechizo habla con el mundo por **dos puertas**:

- **Los objetos** reciben `on_spell_hit` y reaccionan por etiqueta.
- **El suelo y el agua** son datos por casilla. Reciben una **acción elemental** (`AccionElemental`) por `Mundo3D.aplicar_accion`.

**El mundo no depende de la magia.** Lo que quiere contar sale por las cuatro señales de `Mundo3D`: `casilla_cambio`, `impacto`, `reaccion` y `logro`. Las dos últimas usan catálogos cerrados: un nombre que no esté da un aviso y no se emite.

### El suelo: estados por casilla

**`EstadosSuelo3D`** es el **único dueño** del estado de cada casilla: helada, mojada, electrificada, quemada, segada, escombro, vapor y pegajosa, cada uno con su reloj. Las transiciones son una tabla. Reglas completas, relojes, materiales y topes: **`docs/ESTADOS_SUELO.md`**.

> **Un dato, un dueño** salió de un bug: la maqueta tenía su propia imagen
> de estados que contradecía al juego, y las condiciones de puzle del tipo
> «esta casilla mojada» no se cumplían nunca jugando.

### El agua: `AguaSim3D`

Una **simulación de volumen** («tuberías virtuales», O'Brien-Hodgins). Divide cada casilla en 3×3 trocitos con profundidad, caudal, hielo, manantiales y ríos de nivel fijo. Corre solo dentro de una caja de trabajo y **conserva el volumen**. El hielo se pisa, atrapa lo que flota y corta la corriente; la tierra y las compuertas apartan el agua sin perderla.

> Lecciones: sin una lámina mínima retenida, un manantial se extendía en
> una película de milímetros y el suelo se la bebía; un cauce que no toca
> el borde es una balsa cerrada que desborda; una tinaja con manantial
> infinito inundaba la sala.

### Electricidad: `EmisorRayo3D`

Los emisores (letra `e`) sueltan una descarga cada 4 s que dura 1,6 s y recorre el agua **conectada**, sin diagonales. El hielo la corta; un nexo mojado la conduce. Hace 8 de daño cada 0,4 s y activa los tótems de rayo. El rayo de la jugadora es una descarga que recorre el agua desde donde cae y electrifica el suelo mojado.

### La tierra de la jugadora

`Lanzador3D.construir_tierra` decide dónde se puede. Sube un nivel, dura 25 s y parpadea los últimos 3. **Tope de 8 bloques**: desaparece el más antiguo, nunca el recién creado, para que nunca parezca que la última acción no hizo nada.

### Hierba e incendio

La hierba es un **autómata por casilla dentro de la maqueta** (`PruebaTest2._hf`), no en `mundo/`:

```
FINA ──agua──> CRECIDA
  │              │
  └──fuego───────┴──> PRENDIENDO ──1s──> ARDIENDO ──5s──> CENIZAS
                          │                 │                │
                          └───agua/hielo────┴────────────────┴──> FINA
```

El rayo se salta la fase de prender. El fuego avanza por las vecinas y el viento lo abanica. **Tope: 60 casillas ardiendo**: medio mapa en llamas congeló una GPU integrada. Detalle en `docs/ESTADOS_SUELO.md` §1.2.

### `Reactivo3D` y las piezas de `objetos/`

**`Reactivo3D`** (`objetos/objetos_3d.gd`) es un solo nodo con varios `tipo`: seto, tronco, telaraña, puerta y torre goblin, tótems, fogata y brasero, placa, surtidor… En vez de preguntar por el tipo, cada pieza declara **papeles** (`inflamable`, `propaga_llama`, `apaga`, `mojable`, `pesado`…).

> **Cortafuegos:** el contagio es más rápido que la combustión, así que la
> única forma de frenar un incendio es quitarle combustible.

Las demás tienen su propio script. Las más usadas:

| pieza | qué hace |
|---|---|
| `Barril3D` | calor o rayo encienden la mecha (1,2 s), el agua la apaga; explota en 2,6 u y avisa al grupo `explosionable` |
| `Compuerta3D` | pared en un cauce: abierta deja pasar el agua de la simulación, cerrada la aparta. Se abre por código o con el elemento que se le diga |
| `Cuerda3D` | arde 1 s con calor o rayo; al romperse tiende o cierra lo que sostiene |
| `Enredadera3D` | brota, arde por focos y se deshace; solo el fuego la quema y bloquea mientras vive |
| `Flotador3D` | cuerpo rígido que flota y deriva con la corriente de `AguaSim3D`; el hielo lo atrapa |
| `Molino3D` | gira con corriente (> 0,3 u/s) o 6 s tras un hechizo de agua |
| `NexoRayo3D` | pila: el agua la moja 30 s y entonces conduce; el calor la seca |
| `NivelAgua3D` | detector de profundidad con histéresis; no reacciona a hechizos |
| `PuenteReactivo3D` | fila de losas que emergen al tenderlo |
| `Pulsador3D` | botón (magia, agua o presencia); si el golpe no vale, lo dice («SOLO AGUA»), porque «pulsando este botón no pasa nada» |
| `Surtidor3D` | con agua abre su cauce y echa agua |
| `TroncoEstanque3D` | sube con el agua; a 0,45 u de profundidad se vuelve puente |
| `TroncoPuente3D` | con calor arde y cae cruzando el río |
| `ContadorReactivos3D` | cuenta cuántos de una lista están encendidos |
| `MuroAgrietado3D` | bloque de piedra que tapa su casilla; lo rompen `golpes` impactos de tierra (2 de serie) o una explosión. Las grietas son un shader que crece con cada golpe, y al romperse se deshace por celdas |
| `Lava3D` | charco que no se pisa, alumbra y prende lo inflamable de al lado; agua o hielo lo enfrían en roca transitable (la casilla y sus 4 vecinas). Se entera de cualquier forma de hechizo por `Mundo3D.impacto`. Con `vuelve`, la roca se funde otra vez |

Las piezas de puzle se colocan y se conectan desde el mapa del nivel; la gramática está en la cabecera de `escenas/puzle.gd`.

### Enemigos

**El principio:** usar el elemento adecuado te ayuda a derrotar al enemigo.

#### `Combate3D` — la base de todos

`enemigos/combate_3d.gd` es un `Area3D` con la IA, la vida, las debilidades, los efectos y el botín. Se cuelga **junto a** un modelo `Pj3D`, que no sabe nada de IA, con `Combate3D.equipar`. Es hermano del modelo, no hijo: su posición es la del mundo y cada fotograma se la copia.

| enemigo | archivo |
|---|---|
| goblin guerrero, arquero y asesino, loberno | `combate_3d.gd` |
| chamán, gólem, limo, verraco, gatopedro | `chaman_3d.gd`, `golem_3d.gd`, `limo_3d.gd`, `verraco_3d.gd`, `gatopedro_3d.gd` |
| mouro espectro, ánima y Santa Compaña | `mouro_espectro_3d.gd`, `anima_compana_3d.gd`, `santa_compana_3d.gd` |
| jefes: elemental del bosque, Coca, Canouro | `elemental_jefe.gd`, `coca_3d.gd`, `canouro_v2.gd` |

Un enemigo normal tiene 50 de vida y el elemental, 500.

**IA** (`patrulla` → `persigue` → `busca` → `vuelve`): te ve a 5,75 u con línea de visión, te persigue y vuelve a su puesto si te pierde o te alejas más de 10 u. Si la recta no está libre usa el A* de `Caminos3D`. Un goblin no entra al agua andando.

**Estados y combinaciones.** Mojado, quemando, congelado, lento, enraizado, cegado, con costra… y lo que sale al juntarlos (romper un congelado hace ×2). Tabla en `docs/ESTADOS_SUELO.md` §2. Cada cambio se avisa con `Mundo3D.avisar_reaccion` y la presentación decide cómo se ve.

> Las constantes de «sensación de golpe» (hitstop, destello, temblor) son
> `static var` y no `const` **a propósito**: el laboratorio las afina en
> vivo.

#### Escudo: comportamiento como componente

`Escudo3D` es un nodo hijo que `Combate3D` consulta en un solo punto. Bloquea los disparos de frente y arde con fuego. `escudo_naturaleza_3d.gd` y `coraza_elemento_3d.gd` siguen el mismo patrón: **nodo hijo + una consulta**.

---

## Vista 3D

### La casilla: 2,3 u

El mundo es 3D, pero la lógica piensa en **casillas**, que es como se piensan los puzles. Una casilla mide **`S = 2,3` u** y un bloque de tierra, **`ALTO = S × 0,45`**. La constante está repetida en varios archivos: si cambia, cambia en todos. Los hechizos miden sus longitudes en casillas.

### La cámara

- **Ortogonal.** Sin perspectiva, una casilla mide lo mismo en cualquier punto de la pantalla.
- **Inclinada 45°** desde la vertical (`INCLINACION`; en prueba desde el 27/11, antes 60°). Cada escena puede cambiarla con `inclinacion_camara` y `zoom_camara`.
- **Fija mirando al norte.** El giro con `Z`/`C` solo existe en las escenas con `camara_gira`.
- **Sigue a la jugadora** con suavizado; el zoom es libre.

### Profundidad, oclusión y colisión

- **Lo que tapa a la jugadora se vuelve translúcido** en un círculo de pantalla (`Ocluso3D`): es un descarte con trama, sin mezcla alfa, así que no ordena nada ni rompe la sombra.
- **Colisión:** las piezas llevan un `StaticBody3D` en la capa «MUNDO», con cascos medidos sobre el contorno del modelo (`mundo/colision_pieza.gd`). Hechizos, flechas y línea de visión siguen por casillas.
- **Viento en el decorado:** el material común mece árboles y arbustos; solo mueve lo que se ve.
- **La sombra de los árboles la proyecta una copia reducida** (`MallaReducida3D`), porque la pasada de sombra dibujaba todos los árboles del mapa.
- **`escala_render`**: por debajo de 1, el 3D se dibuja más pequeño y se reescala; el HUD no.

---

## Niveles: una maqueta y sus reglas

Hay **una sola maqueta**, `PruebaTest2`, y cada escena la **configura** con `@export` (`nivel`, `reglas`, `kit`, `zona_luz`, `usar_escena`…) y le cuelga sus reglas. Cómo editar un nivel en Godot: `docs/maqueta_3d/LEEME.md`.

### De dónde sale el plano

Por dentro, un nivel es un plano de letras. La maqueta lo toma del primero de estos sitios que exista:

1. **Un nivel editable** `mundo/datos_nivel/Nivel_<Nombre>.tscn`, con un `GridMap` *Suelo*, *Piezas*, *Borde* y *Marcadores*.
2. **Un mapa en texto** `mundo/datos_nivel/mapas/<nivel>.txt`, con líneas `; pieza`, `; puzle`, `; zona`… Es lo habitual.
3. **Una constante en código**, en los niveles de prueba antiguos.

La leyenda de letras está en `mundo/marcador_3d.gd`. **Hornear** (F9, `mundo/hornear_nivel.gd`) pasa el plano a un `.tscn` editable; si ya existe, aparta el anterior como `_copia_<hora>`.

> En Windows `ResourceLoader.exists` no distingue mayúsculas: un
> `nivel_Bosque.tscn` viejo se cargaba en lugar del bueno. La comprobación
> se hace a mano.

### Qué monta la maqueta

`PruebaTest2._ready` crea el mundo, la luz, el suelo, las letras, el agua, la hierba y la cámara. Después **`Jugador3D.montar`** añade la jugadora, el `Lanzador3D` con su interfaz, los enemigos y el HUD. Al final arrancan las reglas del nivel, que se enganchan por nombre (`reglas`) o como nodo hijo que difiere un `iniciar(get_parent())`.

> **Las constantes de la maqueta son contrato:** `Jugador3D.montar` y
> `Terreno3D.configurar` las leen con `get_script_constant_map`.

### Mapas abiertos

Piezas para los exteriores con regiones (`docs/PLAN_BOSQUE_EOW.md` §8). Todas se escriben en el mapa del nivel; la gramática exacta está en la
cabecera de `escenas/puzle.gd` y la prueba es `herramientas/prueba_mapa_abierto.gd`.

| pieza | línea de mapa | qué hace |
|---|---|---|
| **Rompibles** (`objetos/rompible_3d.gd`) | `; pieza <id> jarron\|caja <x> <y> [botin=oro\|pocion\|nada\|zona\|<objeto>] [cantidad=<n>] [alto=si] [pequena=si] [celdas=<lista>] [modelo=caja]` | Se rompe con un hechizo, un empujón de viento, una explosión o `golpear()`; deja 8 trozos de restos, libera la casilla y suelta el botín de **su zona** (`Rompible3D.BOTIN_ZONA`: oro por rango, poción, probabilidad de esquirla en las ruinas y la cueva). No reaparece: flag `<nivel>.rompible.<id>`, que sobrevive a cambiar de nivel. |
| **Mezcla por zona** | `; zona … mezcla=<s> [id=\|nombre=] [titulo=\|rotulo=] [botin=<fila>]` | Segundos de la mezcla de luz AL ENTRAR en la zona (defecto 1,5 s; exterior 5, sala ≤ 1). |
| **Rótulo de entrada** (`presentacion/rotulo_zona_3d.gd`) | `; zona … rotulo=La_Cueva` | Sale la primera vez; «ya visto» = flag `<nivel>.rotulo.<zona>_visto`. |
| **Luces** | — | Presets `cueva` (casi a oscuras) y `santuario` (verdoso oscuro) en `LuzZona3D.ZONAS`. |
| **Puerta con llave de verdad** | `; pieza <id> puerta <x> <y> llave=<flag> [gasta=si\|no] [abierto=<flag>]` | Solo se abre con la flag puesta y la jugadora delante (tocarla o E); sin llave avisa. `gasta=si` quita la flag. |
| **Cofre con botín** | `; pieza <id> cofre … da=oro:30+seta_asada:2` | Al abrirse da ese botín una vez. |
| **Salida / entrada** (`objetos/salida_nivel_3d.gd`, `nucleo/niveles.gd`) | `; pieza <id> salida <x> <y> a=<Nivel>:<entrada> [celdas=…] [modo=pisar\|usar]` · `; pieza <id> entrada <x> <y> [mira=n\|e\|s\|o]` | Fundido a negro, carga el otro nivel y aparece en la entrada con ese nombre mirando hacia dentro. `<Nivel>` se resuelve en `Niveles.ESCENAS`. Un nivel que no existe avisa y no rompe. |
| **El diario con zona** | — | `PlayLog.zona` (la pone `Zonas3D`) va en todos los eventos; el cruce de zona es el evento `zona`. |

**Qué viaja entre niveles.** `Estado`, `Flags`, `Misiones` y el repertorio son únicos y estáticos: oro, mochila, flags y glifos persisten solos. La vida se pasa
a mano (`Niveles.vida_pendiente`). El nivel de destino se **recarga desde cero** (no se guarda en memoria porque `Terreno3D` y la simulación de agua son estáticos),
así que **lo resuelto tiene que estar en flags**: las piezas de `Puzle3D` ya lo hacen (rompibles, vigía con `flag=`, cofre con `abierto=`, puerta con `abierto=`,
cerrojo con `hasta=`) y una sala limpia NO se repuebla (el vigía retira a sus enemigos al montar si su flag está puesta). Lo que viva en variables de un script
de nivel (tótems encendidos, puerta X, `_entregado` de los cofres) debe escribirse como flag y leerse al montar. Los enemigos sueltos fuera de toda sala vuelven.

### Lo que cuesta

La maqueta tiene unas 9 000 líneas y mezcla cargador, dibujo, shaders en cadenas y la simulación de la hierba. Partirla es el paso M5 de `docs/ARQUITECTURA_MODULAR.md`, sin hacer. Además, las reglas de nivel tocan privados suyos y conviven dos estados de bloqueo: siempre hay que pasar por `_bloquear` / `_liberar`.

- **Los estáticos sobreviven a la escena.** `Terreno3D`, el tope de tierra y las señales de `Estado` se limpian a mano al salir.
- **El motor de física no ve los cuerpos nuevos** hasta uno o dos fotogramas de física.
- **F9 es síncrono y parece una pausa:** no hay que pulsarlo otra vez.

---

## Animación

Cada personaje es **un modelo 3D vivo** que monta **`Pj3D`** (`jugador/pj_3d.gd`).

- `Pj3D.cargar(id)` carga `arte/modelos/<id>.glb`, lo apoya en el suelo, le pone equipo (`Equipo3D`) y arranca en `idle`. Si falta el GLB avisa y devuelve `false`.
- **La jugadora es `jugadora_intermedia`** (`PruebaTest2.PJ_JUGADOR`; las siguientes de la lista son respaldo). La ropa va por piezas (`Ropa3D`) y los clips se traducen desde otros esqueletos (`ClipsFamilia`).
- **Los clips se piden por rol, no por nombre.** `SINONIMOS` traduce cada rol a los nombres de los GLB y `CLIPS_DE` da las excepciones. Los mínimos por personaje: `docs/ASSETS_PENDIENTES.md` §1.
- **Un clip de lanzar por forma** (`ANIM_CAST`), elegidos porque se quedan en su sitio.
- **La máquina de estados es `ArbolAnimPj`**: es lo único que reproduce clips.
- **Proporciones y postura sin volver a exportar:** `ProporcionChibi`, un `SkeletonModifier3D`, corrige después de la animación y vale para todos los clips.
- **El movimiento de raíz se anula donde estorba:** quien mueve al personaje es el juego.
- **La pisada va por distancia**, no por fotogramas.

---

## Efectos visuales

**El juego no decide partículas.** La lógica avisa de lo que pasa y la presentación decide cómo se ve.

Los hechizos de los siete elementos los dibuja `VfxToyJuego` (`presentacion/vfx_toy_juego.gd`) con las piezas de `presentacion/vfx/toy/`. Se enciende en `project.godot` (`magic_symbols/vfx_procedural`). Debajo sigue el dibujo anterior, `VfxElemento3D`, que se calla para esos elementos. Guía vigente: **`docs/VFX_HECHIZOS_VIGENTE_2026-11-13.md`**.

| pieza | qué dibuja | quién la dispara |
|---|---|---|
| `VfxToyJuego` | carga, proyectil, volumen, haz e impacto | el Lanzador y `HechizoVivo` |
| `Vfx3D` | llamas, vapor, ceniza, salpicadura, temblor | reactivos, maqueta y Lanzador |
| `ReaccionesVfx3D` | una reacción con nombre → efecto y sonido | `Mundo3D.reaccion` |
| `Logros3D` | la respuesta a un logro | `Mundo3D.logro` |
| `Realce3D` | borde de luz en lo que reaccionaría al hechizo preparado | el libro y el apuntado |

Reglas que salieron de fallos:

- **Los estallidos cuelgan de `Vfx3D`, no del objeto:** muchos ocurren porque el objeto desaparece, y un hijo se va con su padre.
- **Precalentar:** un velo tapa el primer lanzamiento de cada elemento, para evitar el tirón.
- **Los giros van en `_process`, no en un tween en bucle**, para que mueran con su padre.
- **Un efecto nunca falla porque falte un PNG:** usa un punto suave.
- En GLSL, `smoothstep` con `edge0 > edge1` es indefinido y en Vulkan rompía.

---

## Bloqueo físico vs. detección de hechizos

Son dos cosas distintas y van por capas (`Lanzador3D`):

| capa | constante | qué hay |
|---|---|---|
| 9 | `CAPA_REACTIVO` | `Area3D` con `on_spell_hit`: lo que detecta un hechizo |
| 10 | `CAPA_BLOQUEO` | zonas que paran proyectiles |
| 11 | `CAPA_SOLIDO` | `StaticBody3D`: lo que choca |

- Un objeto deja de reaccionar poniendo `collision_layer = 0`.
- **La jugadora no es un cuerpo físico:** es un `Node3D` que se mueve preguntando a `Terreno3D` (`pisable`, `choca_huella`). La solidez sale de una fuente intercambiable: por casillas o por la colisión real de las piezas.
- Lo que se crea jugando se bloquea con `Terreno3D.bloquear_celda` / `liberar_celda`.

> Con el 90 % de la casilla, la colisión real cerraba pasillos; se cuenta
> solo el 50 % central.

---

## Interfaz y estados de partida

La interfaz vive en `presentacion/ui/`:

| pieza | archivo |
|---|---|
| menú principal y pausa | `menu_principal.gd`, `menu_pausa.gd` |
| libro y páginas | `spellbook.gd`, `libro_rojo.gd`, `page_hud.gd` |
| HUD | `hud_eow.gd`, `barra_hud.gd`, `mision_hud.gd` |
| mochila, misiones y mapa | `bolsa_ui.gd`, `diario_misiones.gd`, `pagina_mapa.gd` |
| síntesis, tienda, almacén | `sintesis_ui.gd`, `tienda_ui.gd`, `almacen_ui.gd` |
| diálogo, muerte, resumen de nivel | `caja_dialogo.gd`, `pantalla_muerte.gd`, `resumen_nivel.gd` |

**El estado de la partida** vive en objetos con instancia estática, no en autoloads: `Estado` (oro, mochila, mejoras), `Misiones`, `Flags` y `Repertoire`.

**Guardado** (`nucleo/partida.gd`): una partida, un archivo, `user://partidas/ranura_<n>.json`. Los puntos de guardado escriben en la ranura actual. La ranura 0 es el autoguardado: al cambiar de nivel, al completar una misión y al salir al menú. «Continuar» carga la más reciente. Un archivo roto avisa y no toca la partida en curso. Los ajustes van en `user://ajustes.cfg`.

**Morir.** `PantallaMuerte` funde a negro y la jugadora reaparece sola en `puntos_inicio` con la vida y la tinta llenas. **No pausa el árbol:** usa tweens que ignoran la escala de tiempo.

**Pausa.** Pausan de verdad la mochila, el diario y el menú, y despausan en `_exit_tree`. El grimorio no: baja `Engine.time_scale`. Ninguna pantalla se abre encima de otra que ya pausa: abrirla la descongelaría.

---

## Arte

La dirección de arte está en `docs/ARTE.md`. Aquí solo se cuenta **cómo llega el arte al juego**.

| qué | dónde queda | quién lo lee |
|---|---|---|
| Personajes, enemigos y bestias (GLB con esqueleto y clips) | `arte/modelos/<id>.glb` | `Pj3D` |
| Equipo | `arte/equipo/` | `Equipo3D` |
| Piezas de escenario de Meshy | `arte/meshy/` | `Pieza3D` |
| Packs comprados (Fab, Cosmos) | `arte/<pack>/`, **fuera de git** | `Pieza3D`; cada uno tiene su `LEEME.md` |
| Piezas listas para el nivel | `arte/piezas/<id>.tscn` | el editor y el horneado |
| Texturas de suelo | `arte/suelo_meshy/` | la maqueta |
| Interfaz e iconos | `presentacion/ui/`, `art/ui/` | HUD y libro |

### El camino de una pieza: Meshy → GLB → `.tscn`

1. **Meshy entrega láminas**: un solo mesh con 10–20 objetos y hasta 2,6
   millones de triángulos. `recibir_assets.py` (`ver` → `lote` →
   `instalar`) las parte en trozos, reduce cada pieza (8 000 triángulos por
   defecto, 12 000 árboles y objetos grandes) y deja un lote en
   `aprobacion3d/`: **nada llega a su sitio sin que Pablo lo vea**.
2. **`Pieza3D`** (`mundo/pieza_3d.gd`) da a cada id su medida en la
   casilla de 2,3 u y su origen (**centro de la base**, a ras de suelo).
3. **`GeneradorPiezas`** (`herramientas/generador_piezas.gd`; en el
   editor, `generar_piezas_editor.gd` con Ctrl+Shift+X) escribe
   `arte/piezas/<id>.tscn`: un `Node3D` con el modelo y un `StaticBody3D`
   en la capa «MUNDO», más los metadatos `bloquea`, `reactivo` e
   `inflamable`. Hierba crecida y telaraña llevan un `Area3D` sin cuerpo.
   **Regenera todas**: una pieza retocada a mano hay que renombrarla antes.
4. **Colisión por contorno** (`mundo/colision_pieza.gd`, 20–21/10): no un
   casco de todo el modelo (rellenaba el hueco de un arco o de una puerta)
   ni una caja, sino cascos medidos en la franja de 0,12 a 1,6 u sobre el
   suelo, partidos por trozos que no se tocan. Modos: `contorno` (lo
   normal), `tronco` (árboles: solo el tronco; bajo la copa se pasa) y
   `ninguna` (lo que se pisa).
5. **El nivel se hornea** a un `.tscn` editable a partir del mapa de letras
   (camino A, 6.10) y se retoca en el editor de Godot.

**Presupuesto:** `arte/meshy/PRESUPUESTO.md`. **Créditos y licencias:** `docs/CREDITOS.md`.

**Godot importa todo lo que haya dentro del proyecto, lo use el juego o no.** Las carpetas de trabajo que no debe importar llevan `.gdignore`.

---

## Decisiones de diseño

- **3D con cámara fija** (4/10/2026). El isométrico 2D se abandonó porque el acabado de los personajes no se acercaba al terreno y las animaciones en sprites eran inviables de mantener.
- **Se descartó la vista lateral tipo Noita:** en lateral el agua tiene que acumularse y caer, y obliga a rediseñar la mitad de las reacciones.
- **Las reacciones viven en el objeto que reacciona**, nunca en el elemento. El fuego no sabe que existe la hierba.
- **Las combinaciones de glifos no se escriben, emergen.** La excepción son las parejas de sellos, que son una tabla de seis filas.
- **Solo se añade lo que da opciones nuevas.**
- **Los niveles configuran una maqueta, no heredan unos de otros.**
- **El hechizo son datos; ejecutarlo es otra pieza.**
- **Un dato, un dueño.** El estado del suelo es de `EstadosSuelo3D`, el agua de `AguaSim3D` y la solidez de `Terreno3D`.
- **Modelos de Meshy, Mixamo y packs en vez de arte dibujado.** El coste aceptado: las animaciones no están hechas a medida y se corrigen en el juego.
- **Un archivo por dueño** (`docs/PROPIETARIOS.md`).

---

## Errores que costaron caros

Los que volverían a morder.

| error | señal | causa |
|---|---|---|
| Hechizos invisibles | nada en pantalla | `add_child()` corre `_ready()` al instante; la dirección se ponía después |
| Enum renumerado | un bloque arranca en otro estado | las escenas guardan el número, no el nombre |
| `preload` de un archivo borrado | el juego no arranca | es un error de **compilación**, no de ejecución |
| Todo se reconoce como una runa | sin aviso ninguno | con una sola plantilla no hay margen que medir |
| Hechizos que mueren al nacer en mapas grandes | nada sale en medio mapa | se borraban por distancia al origen de la escena, no por lo recorrido |
| Un nivel deja de arrancar | «Could not resolve super class» | una sesión reescribió un archivo entero desde una copia vieja. De ahí la regla de cambios parciales |
| Decorado que falta en un mapa | casillas vacías sin motivo | el motor leía una constante de otro nivel |
| Error al llamar a un callback diferido | error aunque se compruebe `is_instance_valid` | la lambda capturaba un nodo muerto. Arreglo: `bind(weakref(...))` |
| Puzles que no se resuelven jugando | «casilla mojada» no se cumple nunca | el estado del suelo tenía dos dueños |
| Goblin con escudo que se derrite | pierde vida cada 0,25 s | los pulsos de zona no pasaban por el escudo |
| Media GPU congelada | el juego se para con un incendio grande | cada casilla con sus efectos. Arreglo: topes |
| Pasillos cerrados sin motivo | no se pasa junto a un pino | la colisión real daba por bloqueada la casilla con un roce |
| La maqueta no carga | «Expected indented block after match pattern block» | unas teclas nuevas se metieron entre un `match` y su cuerpo |

---

## Deuda conocida

- **Partir la maqueta** (M5).
- **Lecturas de privados entre módulos** (`get("_x")`): `docs/ESTRUCTURA_CODIGO_2026-10-30.md`.
- **Código muerto:** `magia/spellcaster.gd`, que solo cargan dos herramientas, y los campos de sprites de `RuneData`.

Las tareas se llevan en el tablero de Pablo, no en este archivo.
