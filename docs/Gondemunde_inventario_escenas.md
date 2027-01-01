# Gondemunde como hub del bioma ruinas: inventario de escenas anidadas

Propuesta de Claude, 19/12/2026. Parte de `escenas/PruebaRuinasGondemunde.tscn` y de su guion, el PPTX «Ciudadela de Gondemunde» (Ruinas 01, MS-20).

## 1. Qué hay hoy en la escena

- El `.tscn` ocupa 160 bytes: un solo nodo con `gondemunde.gd` (871 líneas). Todo se construye por código al arrancar: geometría, luz, jugadora, cámara y colisiones. En el editor no se ve nada ni se puede mover nada.
- Hereda de `laboratorios/ruinas_rebote.gd` (sillares y shader de piedra) y usa `gondemunde_canteria.gd` para el biselado. Tiene su propio control de la jugadora y su cámara: no lleva Jugador, hechizos, guardado ni Terreno3D.
- Es un **eje recto de sur a norte** de unos 70 m, con estos tramos (z = posición en el eje):

| Tramo | z | Qué es | Malla actual |
|---|---|---|---|
| Camino de carros | +33 → +23 | Calzada, arboleda, márgenes de helecho | `Camino` |
| Portada | +23 | Muralla, arco apuntado, portón de adamantio que se abre al acercarse | `Portada`, `HojaOeste/Este` |
| Barrio mouro | +17 → 0 | 8 casas sin tejado (fachadas), calles laterales, bifurcación | `Viviendas` |
| Manantial y molino | +17 → +11 (x = 3) | Pila con caño, acequia con agua simulada, rueda hundida | dentro de `Viviendas` |
| Fachada de la cárcel | −5 | Dos alas de granito gris con ventanas enrejadas | `Alas`, `Carcel` |
| Corredor de celdas | −7 → −20 | 5 celdas por lado, bóvedas, antorchas; la 3.ª de la izquierda, sellada | `Celdas`, `Boveda0-4` |
| Claustro | −21 → −35 | Arcadas, pozo con agua, árbol joven de Giamonios con raíces | `ArcoPatio`, `Claustro` |
| Umbral de la Mourindade | −35 | Portón clausurado con el sello de hierro y bronce | dentro de `Claustro` |
| Torre da Hedra | x = −10, z = −24 | Telón del horizonte, sin paso | `TorreDaHedra` |
| Laderas | todo | Acantilados, robles y abedules de Pure Nature | piezas sueltas |

**Lo que ya sirve para un hub**
1. Tiene una **bifurcación** (las dos calles del barrio) y dos **puertas selladas** con el mismo signo (celda 3 y Mourindade): ese signo puede ser el lenguaje de «aquí se entra a otra sección».
2. **Cuenta tres capas de historia sin texto**: la sillería pequeña y ocre del pueblo mouro (las casas), el granito gris de la cárcel sumicia levantada encima y la naturaleza que se lo come (hiedra, raíces de Giamonios). Esa lectura es el hilo de toda la zona.
3. La Torre da Hedra se ve desde todo el recorrido: es el objetivo lejano natural.

**Lo que impide usarla como hub tal cual**
1. Es monolítica y procedural: no se puede partir, colocar ni editar por trozos.
2. No está en el bucle del juego: sin jugadora real, sin hechizos ni estados del suelo, sin puertas de cambio de nivel ni estado guardado.
3. Es lineal: todo lleva a la cárcel y del claustro no se sale.
4. Las viviendas son fachadas: no hay interiores que explorar.

## 2. Estructura propuesta

```
Gondemunde (hub)
├─ Camino ─ Portada ─ Barrio (encrucijada) ─ Fachada ─ Corredor ─ Claustro
│              │          ├─ S1 Molino y acequia
│              │          ├─ S2 Terrazas y lagares (víboras)
│              │          └─ S3 Galpones (interiores)
│              │                      ├─ S4 Las cinco celdas
│              │                      └─ S5 Escribanía de la cárcel
│              │                                     ├─ S6 Cisterna bajo el pozo
│              └──────── Torre da Hedra (S7, final) ◄─┘
└─ Umbral de la Mourindade → Ruinas 02
```

El hub se recorre libre. Cada sección es corta (5–10 minutos, uno o dos puzles), sale de una puerta reconocible del hub y **acaba en un atajo que se abre desde dentro y cambia el hub** (vuelve a correr el agua, se enciende una antorcha, cae un muro). Así el sitio abandonado se va «despertando» y la historia se cuenta con lo que cambia, no con carteles.

Encaja con lo decidido el 2/12 (lugares únicos a mano y salas de puzle del generador entre medias): el hub y la sala clave de cada sección son lugares únicos; las salas de relleno las pone el generador con el vestido de ruinas.

## 3. Inventario

### A. Módulos del hub (escenas anidadas dentro de `Gondemunde.tscn`)

| # | Escena | Sale de | Lugar único | Contenido |
|---|---|---|---|---|
| H1 | `gondemunde/Camino.tscn` | `_via`, `_calzada` | no | Llegada desde el bosque, calzada, arboleda. Punto de entrada y de guardado. |
| H2 | `gondemunde/Portada.tscn` | `_entrada` | **sí** | Muralla, arco y portón de adamantio. Umbral narrativo (las diez normas, el biosbardo). |
| H3 | `gondemunde/Barrio.tscn` | `_barrio`, `_ladera` | **sí** | Encrucijada con las casas mouras: aquí nacen S1, S2 y S3. |
| H4 | `gondemunde/FachadaCarcel.tscn` | `_penal` (alas) | **sí** | El granito sumicio sobre el pueblo: el cambio de capa se tiene que notar. |
| H5 | `gondemunde/Corredor.tscn` | `_penal` (celdas, bóvedas) | **sí** | Pasillo con las cinco puertas de celda (S4) y la puerta limpia del símbolo invertido (S5). |
| H6 | `gondemunde/Claustro.tscn` | `_patio` | **sí** | Pozo (S6), árbol de Giamonios, umbral de la Mourindade (Ruinas 02). |
| H7 | `gondemunde/Telones.tscn` | `_hedra`, acantilados lejanos | no | Torre da Hedra, laderas lejanas. Solo vista. |
| H8 | `gondemunde/Ambiente.tscn` | `_iluminar` | no | Cielo, sol, niebla y el paso exterior → interior que ya hace `_seguir`. |

### B. Piezas reutilizables (prefabs, también para las secciones y el generador)

| Pieza | Sale de | Variantes |
|---|---|---|
| `CasaMoura` | `_casa`, `_costado` | alto, ancho, más o menos derrumbe; **con interior** para S3 |
| `PuertaCelda` | `_puerta_celda` | abierta, cerrada, **sellada**, cerradura atascada (quinta celda) |
| `SelloAdamantio` | sello de la celda y de la Mourindade | marcador común de «puerta a otra sección» |
| `PortonAdamantio` | hojas de la portada | se abre por cercanía o por puzle |
| `MuroSilleria` | `_muro` | ocre mouro / gris sumicio / sombra |
| `ArcoApuntado`, `Pilar` | `_arco`, `_poste` | grosor, punta |
| `PilaManantial`, `Acequia`, `Pozo` | `_agua`, `_manantial` | seca / con agua (el atajo de S1 las llena) |
| `RuedaMolino` | `_acabado` | hundida / girando |
| `AntorchaPared` | antorchas de las celdas | apagada / encendible con fuego |
| `MataMargen`, `HiedraColgante` | `_margen`, `_mata`, `_verde` | densidad |
| `RaicesGiamonios` | raíces del árbol | en suelo, rompiendo losas |

### C. Secciones cortas (escenas propias que se cargan desde el hub)

| # | Sección | Entrada en el hub | Qué cuenta | Juego | Vuelta al hub |
|---|---|---|---|---|---|
| S1 | **Molino y acequia** | Rueda hundida del barrio | El pueblo vivía del agua; el molino paró cuando llegó la cárcel | Puzle de cauce con tierra (desviar y tapar), sin hechizo de agua | La acequia y la pila vuelven a correr |
| S2 | **Terrazas y lagares** (27/12: `GondTerrazas`) | Portillo del murete oeste (era «calle este»: ese lado es de La ladera) | Vendimia a medias, cestos abandonados, la plaga de víboras | Exploración libre y combate con víboras | Se abre un paso por la ladera hasta la fachada |
| S3 | **Galpones** | Una o dos casas con interior | Cómo vivían: aperos, hogar frío, diarios | Exploración, coleccionables, savia o tinta | Atajo entre las dos calles |
| S4 | **Las cinco celdas** | Corredor | Quién estuvo preso, con las pintadas; la quinta no se abre | Micropuzle por celda; la quinta pide fuego o tierra | Se libera la celda sellada |
| S5 | **Escribanía de la cárcel** | Puerta limpia del símbolo invertido | Los registros: quién encerró a quién y por qué | Antorchas y haz (fuego) | Llave o sello para el claustro |
| S6 | **Cisterna bajo el pozo** | Pozo del claustro | Las raíces de Giamonios llegan hasta abajo; el origen de la vida que vuelve | Luz, rebote y raíces | Sale junto al árbol del claustro |
| S7 | **Torre da Hedra** | Se abre al final | Por qué estaba prohibida | Final de la zona (jefe o prueba grande) | Fin de Ruinas 01 |
| — | Mourindade | Umbral clausurado | Ruinas 02 (permanencia, MS-344) | — | — |

**Orden de juego:** superado por la decisión del 19/12 (las ruinas van después del Canouro y aquí se gana el **agua**; zonas grandes = cárcel y torre; el resto, zonas pequeñas). El recorrido y los puzles nuevos están en `docs/Gondemunde_inventario_puzles.md`, que manda sobre esta tabla.

## 4. Cómo llevarlo a cabo, por orden

1. **Partir `gondemunde.gd`** en un script por módulo (H1–H8), sin cambiar nada de lo que se ve. Cada módulo pasa a ser un `.tscn` con su script y se **hornea** la malla (como el Bosque 01) para que se vea y se pueda mover en el editor.
2. Cambiar el control propio por el **Jugador del juego** y añadir **puertas de sección** (`SelloAdamantio`) con su carga de escena y un estado guardado por atajo.
3. Montar **una sola sección de prueba completa**, S1 (molino), porque reutiliza la acequia y el agua que ya existen y demuestra el ciclo entrar → puzle → atajo → el hub cambia.
4. El resto de secciones, una a una. Cada puzle pasa antes por el laboratorio de conceptos (regla del 8/12).

## 5. Riesgos

- **Agua**: las ruinas van después del Canouro y aquí se gana el agua (19/12). El molino y el resto de obras del agua se resuelven con ella.
- **Ruinas fuera de la demo**: van después del Canouro, así que este trabajo no compite con la ruta de la demo (cueva, bosques, Sumicio, Canouro).
- **Assets que faltan** (MS-187): víbora, cepos, casas mouras con interior, terrazas de viña y raíces de suelo. S2 depende de la víbora.
- **Rendimiento**: el hub entero cargado (unos 70 m con miles de sillares) habrá que medirlo con el tiempo de render del viewport en cuanto se hornee.
