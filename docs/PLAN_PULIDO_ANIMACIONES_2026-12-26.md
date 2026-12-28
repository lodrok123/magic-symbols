# Plan de pulido de animaciones (26/12/2026)

Revisión hecha sobre `demo/puzles-por-bioma` (54da73e0, 26/12), que es lo más reciente: `main` solo le lleva dos commits, los de las acciones de Mid. Sustituye como lista de trabajo a `ANIMACIONES_PENDIENTES_2026-12-15.md`, que ya está desfasado (ver el final).

**Cómo se ha revisado.** Lectura del código, medición de los clips dentro de los GLB y tiras de 8 fotogramas dibujadas fuera de Godot. **No se ha jugado ni abierto Godot**: las correcciones que el juego aplica por código no salen en las tiras. Lo que depende de verlo en movimiento está marcado «confirmar en juego».

## 0. Estado (26/12, fase 0 y fase 1 hechas en `demo/puzles-por-bioma`)

| Qué | Cómo ha quedado | Para volver atrás |
|---|---|---|
| Acciones de Mid | Las 44, fusionadas desde `main` | — |
| Salto del loberno | Se agazapa con `Creep`, vuela con el tramo aéreo de `Gallop_Jump` y cae con el final de `Jump_ToIdle` | `LobernoSalto.CLIPS_PROPIOS = false` |
| Jabalí aturdido | Tras el golpe, la cabeza caída hasta que se recupera | — |
| Goblin guerrero y espadachín | Sin arma ni escudo mientras se ahogan | quitar su fila de `Pj3D.EQUIPO_OCULTO_EN` |
| Golpe F | Empujón con el grimorio de verdad, que sale del cinto y vuelve; mismo daño y mismos tiempos | `Pj3D.GOLPE_GRIMORIO = false` |
| Salir despedido | Empieza al momento: si había otra mezcla a medias, seguía andando hasta 0,2 s (opción `ya` de `ArbolAnimPj.pedir`) | — |
| Vecinos de Monte Sumicio | Cada uno empieza el reposo por un punto distinto; el leñador lleva hacha | — |

Para el loberno se planeó `Idle_2_HeadLow`; se cambió porque en los 0,55 s del aviso apenas baja la cabeza.
Prueba: `herramientas/prueba_pulido_animaciones.gd`. Capturas: `docs/pulido_animaciones_2026-12-26/fase1_*.jpg` (dibujadas por software y sin decorado).
### Más acciones de Mid en el juego (fase 2, primera parte)

Todas se apagan juntas con `Pj3D.REACCIONES_MID = false`. No cambian daño, tiempos ni control. Código: `jugador/reacciones_mid.gd`.

| Acción de Mid | Cuándo se ve | Retoque |
|---|---|---|
| `11_02_bloqueo` | La guardia para un golpe, estando quieta | ×2,4 |
| `11_03_contrahechizo` | Guardia perfecta, estando quieta | ×1,5 y empieza cerca del empujón |
| `12_02_conjuro_interrumpido` | Un golpe normal con el libro abierto: se tambalea sin soltarlo. No cancela el conjuro | ×1,7 |
| `03_07_aterrizaje_carrera` | Toca suelo corriendo y enlaza con la zancada | — |

**Se quedan en el laboratorio:**

- `03_06_aterrizaje_fuerte`: probado; el aterrizaje actual se agacha mucho más.
- El resto del salto: el juego ya tiene despegue, aire y aterrizaje.
- `04` a `09` (conjuros): el juego lanza con `CasteoLibro3D`; meterlos sería sustituirlo, y muchos se parecen demasiado.
- `10` (reposos): se mueven unos 3°, no se ven.
- `11_01`, `11_04`, `12_03` y `12_04`: transiciones que no se distinguen, o una demostración encadenada.

**Nadar:** sin tocar. Pablo no ha decidido que se pueda (26/12). Mid no trae ninguna acción de nadar.

### Oficios de Monte Sumicio (fase 3)

Las faenas de las pallozas no salían de los clips de los modelos, sino de `escenas/rutinas_pallozas.gd`. No se entendían por tres motivos: los brazos miden un 22 % de la altura y no llegaban a la mesa, varios trabajaban de espaldas a la cámara, y el gesto era un vaivén sin principio ni final. Ahora cada faena es una historia corta, con espalda y cadera, y el bucle cierra sin salto. Código: `escenas/faenas_pallozas.gd`. Se apagan todas con `BUCLES := false` en `rutinas_pallozas.gd`.

| Dónde | Bucle nuevo |
|---|---|
| Iria | Detrás de la mesa y de frente: cuatro empujones girando la masa, la levanta y la golpea, echa harina |
| Casa de Iria | Horno: entra la masa cruda, sale el pan dorado y va al cesto. Caldero: remueve a dos manos y prueba |
| Brais | Da tres vueltas de cuerda a la gavilla, tres tirones y la lanza al montón |
| Casa de Brais | Forraje con horca, del montón al pesebre. **El ordeño pasa a ser cepillar la vaca**: el animal lo tapaba entero |
| Sabela | Devana un ovillo que crece y lo lanza al cesto |
| Casa de Sabela | Rueca: una mano en la rueda y la otra estira la hebra. Telar: la lanzadera cruza de mano a mano y dos golpes de peine |
| Tendera | Machaca, muele, va al cajón y echa la hierba al mortero |
| Gremio | Pesa un saquito y la balanza se vence; pule la espada y mira el brillo; acerca la lupa al ojo |
| Los pequeños | Dejan la carga en el suelo, se secan la frente y la vuelven a coger |
| Escriba de la torre | Cuatro renglones que aparecen en el pergamino, piensa, moja la pluma y pasa la hoja (`escriba_sumicio.gd`) |
| Guarda de los corrales | Clava una estaca con un mazo; antes escarbaba con las manos (`mazo_sumicio.gd`) |

Sin tocar: el recolector (su clip se entiende) y los dos artesanos de las monturas (tienen su propio ajuste de manos).
Prueba: `herramientas/prueba_faenas_pallozas.gd`. Capturas: `docs/pulido_animaciones_2026-12-26/oficios_*.jpg`. Las cajas grises de las capturas son sustitutos de los packs comprados, que no están en el repositorio.

### Bestias con identidad (fase 4)

Loberno y jabalí comparten esqueleto y clips con el resto de la familia del lobo. Encima del clip va ahora una capa de postura propia (`presentacion/pose_bestia_3d.gd`): las pezuñas quedan clavadas donde las deja el clip y el cuerpo se mueve sobre ellas. Se apaga entera con `PoseBestia3D.ACTIVA = false`. No cambian daño, tiempos ni recorrido.

| Bestia | Momento | Qué se ve |
|---|---|---|
| Jabalí | Aviso (0,6 s) | Peso atrás, testuz baja y dos pasadas de pezuña con polvo. Escarba la pata que ve la cámara; al final se encoge para salir |
| Jabalí | Embestida | Testuz por delante y orejas atrás. Si alcanza a la jugadora, tirón de cabeza hacia arriba |
| Jabalí | Se pasa sin chocar | Clava las manos y levanta polvo; antes pasaba de golpe del galope al reposo |
| Jabalí | Choque (2 s aturdido) | Se hunde contra el muro, sale despedido hacia arriba, cae de manos, se mece con la cabeza colgando y se la sacude al recuperarse |
| Loberno | Vendido tras el salto (1,2 s) | Las manos se comen el golpe, jadea con la cabeza colgando y se sacude antes de levantarse. Antes, a los 0,54 s ya estaba en reposo |

**Víbora** (26/12, Pablo: «la vibora es un enemigo de goundemounde»). `pt_vibora_provisional.gd` y `pt_vibora_modelo.gd`, interruptor `VIVA`:

- **Al sol:** respira, saca la lengua y, entre 7,5 y 5 casillas, levanta la cabeza y sigue a quien se acerca. A 5 se entierra, como antes.
- **Tendida (2,6 s):** la cabeza rebota al caer, jadea por los costados, a media ventana intenta levantarse y al final se recoge: avisa de que se acaba.
- **Al recibir:** un latigazo de 0,45 s de la nuca a la cola, con la boca abierta. La quemadura y el veneno lo dan flojo y no lo encadenan.
- **Al morir:** 1,1 s retorciéndose hasta caer panza arriba, y luego 1 s de desvanecerse. Si muere en su piedra, ya no sale un agujero debajo.

Daño, tiempos de ataque y sitio donde se le puede dar, iguales fotograma a fotograma (`herramientas/prueba_vibora_viva.gd`, 28 comprobaciones). Láminas: `docs/pulido_animaciones_2026-12-26/bestias_vibora_*.jpg`.

**El nivel (27/12):** Las terrazas secas, `GondTerrazas`, con tres bancales (1, 2 y 3 víboras). Animación nueva: la retirada, reptando y a la vista hasta enroscarse en su piedra; y la mordida desde la piedra, sin salir de la tierra. Prueba: `herramientas/prueba_gond_terrazas.gd`. Falta jugarlo. Sus archivos ya no se proponen para excluir de la demo (`CONSERVAR` en `herramientas/recursos_ruta.py`).
Prueba: `herramientas/prueba_bestias_identidad.gd`. Capturas: `docs/pulido_animaciones_2026-12-26/bestias_*.jpg`, sin decorado.

**Falta jugarlo**: ritmo, peso y cómo se ve con la cámara y la luz del juego.

## 1. Lo más flojo, por orden

Prioridad = lo que se nota × si sale en la ruta de la demo.

| # | Modelo · acción | Qué falla | Prueba | En la ruta |
|---|---|---|---|---|
| 1 | **Loberno · salto** | Es su ataque principal y no pide ningún clip: se agazapa quieto en reposo y vuela con el galope, subido por código. Su GLB trae `Gallop_Jump` sin usar | `enemigos/loberno_salto.gd` | Bosque 01 (1) y 02 (3) |
| 2 | **Jugadora · golpe F** | Usa un conjuro recortado (`MageSoellCast001`, 0,7–1,8 s) acelerado. Se lee como magia, no como golpe | `pj_3d.gd`, `GOLPE_ROL`; pedido en `PENDIENTES.md` | Todos los niveles |
| 3 | **Jabalí · aturdido** | Está aturdido 2 s, pero el clip dura 0,67 s y después vuelve al reposo: parece recuperado justo cuando hay que pegarle | `verraco_3d.gd`, `_poner_clip` | Bosque 02 (2, de madera) |
| 4 | **Oficios de Sumicio · amasar, tejer, escribir** | Casi estatuas: ningún hueso pasa del 13 % de la altura del cuerpo y ninguno se mueve con velocidad apreciable | tira `oficios_sumicio.jpg` | Interiores de Monte Sumicio |
| 5 | **Leñador de Sumicio · `chop`** | No hay hacha y se dobla hasta parecer una reverencia. Señalado el 6/12, sin corregir | misma tira; `monte_sumicio_oficios.gd:441` | Plaza de Monte Sumicio |
| 6 | **Goblin guerrero · empujado y ahogarse** | Empujado: `prueba_empujado_goblin` sigue con 2 fallos (causa sin mirar). Ahogarse: maza y escudo se meten en la cabeza; el chamán y el asesino ya ocultan su equipo, él no | diario 26/12; `EQUIPO_OCULTO_EN` | Bosque 02, Gondemunde |
| 7 | **Víbora** (nueva) | Al sol es una pose fija; tendida, 2,6 s inmóvil; al morir se estira y se desvanece. El ataque sí está trabajado | `pt_vibora_provisional.gd`, `_dibujar_cuerpo` y `morir` | No, nivel de prueba |
| 8 | **Jabalí · embestida y bufido** | Clips del lobo: `Attack` apenas baja la cabeza y no hay embestida propia | tira `bestias_y_vibora.jpg` | Bosque 02 |

**Problema de familia.** Loberno, canouro común, lince y jabalí comparten el mismo juego de clips de lobo. Por eso se mueven igual. El Canouro jefe no entra aquí: tiene su propia biblioteca (`canouro_acciones.res`).

**Fuera de la ruta, esperar:** gólem (combate sin definir), inquisidor (sin reposo, habla ni parada), Santa Compaña, ranger, y grandmaster, moura viajera y Pedro Chosco, que ninguna escena usa todavía.

## 2. Los últimos assets

| Asset | Estado de la animación |
|---|---|
| **Mid, 44 acciones** (24/12) | Solo en `main` y solo en el laboratorio. El juego no las usa. Ver abajo |
| **Goblin asesino** (26/12) | Bien: cortes alineados con las hojas y muerte corregida. Falta jugarlo. Queda la daga que baja 0,11 bajo el suelo al morir. 72.688 triángulos, frente a 16.886 del anterior |
| **Víbora** (26/12) | Buen modelo. Reposo vivo, herida y muerte, hechos el 26/12 |
| **Tipi y Collo** (22/12) | Lo mejor de lo reciente: gestos propios y bucles que cierran. Reposos muy quietos |
| **Raposa** (22/12) | Bien. Sin trabajo pendiente |
| **Canouro en la cabaña** (25/12) | Escena rehecha, pendiente de que la veas |

### Las 44 acciones de Mid

**Lo bueno:** los bucles cierran, no hay tirones, cada acción trae marcado el fotograma del impacto y encajan en el esqueleto actual (los huesos comunes no han cambiado; solo se añaden tres de pelo).

**Lo flojo** (tira `mid_acciones.jpg`):

- **Piernas casi quietas.** En 9 de los 15 gestos por forma y elemento, ninguna articulación de la pierna gira más de 8°. El peso no acompaña al brazo.
- **Demasiado parecidas.** Flecha y barrera no se separan más de 18° en ningún hueso; viento y lanzar normal, 22°; flecha y lanzar normal, 24°. Con la jugadora a unos 100 px en pantalla, serán el mismo gesto.
- **Bloqueo y conjuro interrumpido** apenas se leen: son reacciones y deberían ser lo más exagerado.

**Ojo:** el juego ya lanza con `CasteoLibro3D` (libro y dedo, decidido el 9/12). Meter los conjuros de Mid sería sustituirlo o mezclarlo. En cambio, las de defensa cubren huecos reales.

## 3. Plan de acción

Tamaño: **S** = un cambio acotado · **M** = varios clips o archivos · **L** = animación nueva.

### Fase 0 · Una sola base
- [ ] **S** Llevar los dos commits de Mid de `main` a `demo/puzles-por-bioma`. Comprobado: se fusionan sin conflictos.
- [ ] **S** Jugar y validar lo ya hecho: asesino, `clavar` del chamán, Canouro en la cabaña.

### Fase 1 · Arreglos rápidos con lo que ya hay
- [ ] **S** Loberno: `Gallop_Jump` en el vuelo, ajustado a 0,35 s, y `Idle_2_HeadLow` al agazaparse.
- [ ] **S** Jabalí: pose de aturdido en bucle los 2 s completos (cabeza baja y balanceo).
- [ ] **S** Guerrero: ocultar maza y escudo al ahogarse, y quitar el primer fotograma de `Empujado`.
- [ ] **M** Golpe F: `Mid_12_01_empujon_grimorio`, con el impacto en su fotograma 17 y más zancada.

**Hecho cuando:** `prueba_empujado_goblin` da 0 fallos, el daño del golpe F cae en el fotograma del impacto y las pruebas del loberno siguen igual.

### Fase 2 · Mid: menos gestos y más claros
- [x] **M** Enganchar primero lo que falta: conjuro interrumpido, contrahechizo y bloqueo, exagerados.
- [ ] **M** Reducir los conjuros a 4 familias de silueta: **frente** (flecha, haz, línea), **alza** (muro, pilar, barrera), **suelo** (suelo, tierra) y **abre** (área, esfera). El elemento cambia ritmo y efectos, no la pose.
- [ ] **M** Dar peso a las piernas: paso o flexión antes del impacto y retroceso después.

**Hecho cuando:** en una captura con la cámara del juego distingues las 4 familias sin efectos.

### Fase 3 · Monte Sumicio vivo
- [x] **M** Rehacer amasar, tejer y escribir, y las demás faenas de interior. Hecho por código, sin clips nuevos (ver el apartado 0).
- [ ] **S** Leñador: hacha en la mano y limitar la flexión de la espalda.
- [x] **S** Desfasar los reposos: cuatro modelos comparten el mismo de 15,3 s y arrancan a la vez.

### Fase 4 · Bestias con identidad
- [x] **L** Jabalí: escarbar, embestir con la testuz y choque. Por código, sobre los clips que ya tenía (ver el apartado 0).
- [x] **M** Loberno: aterrizaje y recuperación en el segundo que queda vendido.
- [x] **L** Víbora: respiración al sol, sacudida al recibir y muerte propia.

### Para todas las fases
- Interruptor para comparar antes y después, como en la marcha.
- Revisar a velocidad normal y con la cámara del juego, no solo de cerca.
- El instante del daño no cambia salvo que se decida.

## 4. Lo que necesito que decidas

1. **¿Los conjuros de Mid sustituyen al casteo con libro?** Recomiendo que no: quedarse con el libro y usar de Mid la defensa, las interrupciones y el golpe F.
2. ~~¿La víbora entra en la demo?~~ Sí, como enemigo de Gondemunde (26/12). Queda decidir en qué mapa.
3. **¿Se adelanta esto?** `DECISIONES_VIGENTES.md` deja la animación para cuando la ruta se juegue entera. La Fase 1 es corta y toca combate de la ruta; el resto puede esperar.

## 5. Ya resuelto (no volver a abrir)

Seguía apuntado como pendiente el 15/12 y el código ya lo tiene: salto, aire y aterrizaje de la jugadora (clips de UAL, 18/12) · golpe grande · aturdida · goblins al quemarse, aturdirse y recibir golpes (Kimodo, 16/12) · golpe y muerte propios del asesino · `clavar` del chamán rehecho, a falta de tu visto bueno · salto del bucle de `hablar`.
