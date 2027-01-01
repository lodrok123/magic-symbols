# Base de datos del juego: objetos, botín, síntesis, guardado y estados del mundo

> Puesto al día el 27/12/2026 contra el código y DECISIONES_VIGENTES.

Nació como plan el 29/10. Las tablas y sus sistemas (F0 a F4) están programados; este documento describe cómo están repartidos. Los números de sección se conservan porque los comentarios del código los citan. **La fuente de verdad son las tablas de `nucleo/datos/`** y el código.

---

## 1. Principios

1. **El comportamiento son datos.** Una fila por objeto, por fuente, por receta, por estado. El código pregunta a la tabla.
2. **TSV** (UTF-8, tabulador, primera línea = nombres de columna): se edita en hoja de cálculo y git enseña el diff. `BD` (`nucleo/bd.gd`) las carga; `BD.errores()` devuelve las filas mal formadas.
3. **Datos fijos ≠ progreso.** Las tablas no cambian al jugar; lo que cambia va a un archivo de partida (§5).
4. **Etiquetas, no ingredientes.** Una receta pide «`vital` ≥ 4 y `calor` ≥ 2», no «seta asada + bayas». Puede llevar un **ancla** (ingrediente fijo).
5. **Lo que no es atrezo se coge o se usa.** Lo que no está en la tabla es decorado.
6. `Objetos.DATOS`, `PLANTAS`, `MINERALES`, `CLAVE`, `CURAN` y `CONSUMIBLES` se **generan** al cargar desde las tablas.

---

## 2. Las tablas (`nucleo/datos/`)

```
objetos.tsv ─────────┬── fuentes.tsv        (objeto → de dónde sale)
   id, etiquetas,    ├── botin_tablas.tsv   (tabla → objeto, peso, min, max)
   potencia, uso,    ├── recetas.tsv        (requiere etiquetas → da objeto | mejora)
   efecto            └── reactivos_mapa.tsv (pieza + elemento → hace, botín, flag)
mejoras.tsv          (id → tope, por_nivel, campo)
estados_mundo.tsv    (id → efectos, protección, dinámico)
tiendas.tsv          (tienda → objeto, precio, existencias)
```

`loot_biomas_prototipo.tsv` añade tablas de botín por bioma (`BD` las carga junto a `botin_tablas.tsv` sin pisarlas).

### 2.1 `objetos.tsv` — el catálogo

| columna | valores | para qué |
|---|---|---|
| `id` | texto | la clave de siempre (`Estado.agregar`) |
| `nombre`, `desc` | texto | bolsa y avisos |
| `categoria` | `hongo` `planta` `raiz` `mineral` `animal` `botin` `consumible` `pigmento` `clave` `ropa` `glifo`… | filtros; la bolsa agrupa en componentes / pociones / clave |
| `calidad` | `comun` `epico` `legendario` | `Objetos.CALIDADES` |
| `pila` | entero | cuántos por hueco (`Objetos.pila`; por defecto 9) |
| `etiquetas` | lista de §2.2 | lo que aporta a una receta |
| `potencia` | número | cuánto aporta cada etiqueta |
| `uso` | `ingrediente`, `equipar`, `pigmento`, `clave`… | qué se hace con él |
| `efecto` | `k=v;k=v` | números de un consumible o de una prenda (`cura=40`, `inmune=veneno;dura=90`) |
| `zona` | `bosque` `cueva` `todas`… | dónde buscarlo |
| `forma`, `color` | formas de `Objetos.dibujar`, hex | icono dibujado cuando no hay PNG |
| `modelo` | id de pieza | botín en el suelo |

### 2.2 Vocabulario de etiquetas (cerrado)

`calor` `frio` `agua` `electrico` `tierra` `viento` `resonante` `vital` `tinta` `raro` `toxico` `proteccion`.

### 2.3 `fuentes.tsv` — de dónde sale cada objeto (una fila por vía)

`fuente` es la vía (`recoger`, `reaccion`, `golpe`, `enemigo`, `cofre`, `tabla`, `receta`, `comprar`…), `de` la pieza o el objeto del que sale, `via` lo que hay que hacerle, `condicion` la expresión `si=` de `Puzle3D`, y `prob` / `min` / `max` la tirada.

### 2.4 `botin_tablas.tsv` — tablas de botín con pesos

`tabla` → filas `objeto, peso, min, max`; `nada` es una fila más. Una fila con `independiente=si` hace tirada propia (el goblin da oro **y** puede dar colmillo). Los cofres admiten `da=tabla:<id>`.

### 2.5 `recetas.tsv` — síntesis (§4) · 2.6 `mejoras.tsv` (§4.2) · 2.7 `reactivos_mapa.tsv` (§3.2) · 2.8 `estados_mundo.tsv` (§6)

---

## 3. Loot y recompensas

### 3.1 Cómo cae el botín

`Botin` (`nucleo/botin.gd`) es la forma común de tirar (`Botin.tirar`) y de soltar (`Botin.soltar`). Los objetos caen al suelo como `BotinObjeto3D` (`objetos/botin_objeto_3d.gd`); con la bolsa llena, se quedan.

### 3.2 Objetos reactivos del mapa

Reaccionar puede **dar algo**. Qué hace cada pieza está en `reactivos_mapa.tsv`. Algunos ejemplos: la hierba segada tira `hierba_segada`; el árbol golpeado, `tronco_golpe`; lo que se consume ardiendo, `seto_quemado`; la colmena y el nido (`objetos/colmena_3d.gd`, `nido_3d.gd`) reaccionan a viento, fuego o tierra; la telaraña helada da seda; la lava enfriada con hielo da obsidiana y con agua, basalto.

### 3.3 Enemigos

Al morir se tira la tabla del enemigo (`tabla_botin`): goblin (oro y colmillo), goblin con escudo quemado (además `goblin_escudo`), limo, chamán, gólem y elemental.

---

## 4. Síntesis

`Sintesis` (`nucleo/sintesis.gd`); la interfaz es `sintesis_ui.gd`.

### 4.1 Cómo funciona una receta

`requiere` es una lista `etiqueta>=n`. Se cumple sumando la `potencia` de los objetos que **el jugador elige** poner; lo que sobra no se devuelve. `ancla` es un ingrediente obligatorio. `oro` es lo que cobra el alquimista. `da` es `objeto:n` o `mejora:<id>`. `donde` ∈ `alquimista`, `hoguera`. `se_conoce` decide cuándo aparece: `siempre`, `al tener los ingredientes`, `flag:<nombre>`, `mejora:<id>>=<n>`, `tener:<objeto>`, `al entrar en una zona con <estado>`. La síntesis tira de la mochila y del cofre mágico.

### 4.2 Recetas y mejoras

Las recetas (consumibles, pigmentos, lanzables, mejoras y ropa) están en `recetas.tsv`. Qué hace cada mejora y su tope, en `mejoras.tsv`; las aplica `Mejoras` (`nucleo/mejoras.gd`).

### 4.3 Ropa

La ropa no sale de recetas (decisión del 24/10): se encuentra en cofres o misiones. Una prenda que ya se tiene se puede **bordar** (`capa_escarcha`, `tunica_salamandra`, `capucha_musgo`): la receta la consume y da la versión mejorada.

### 4.4 Dónde se sintetiza

- **Alquimista:** abre `Sintesis.abrir("alquimista")`.
- **Hoguera** (fogata o brasero encendido): solo las recetas de `donde` = hoguera.

---

## 5. Guardado: una partida, un archivo

`Partida` (`nucleo/partida.gd`) pide a cada sistema su `a_dic()` y escribe `user://partidas/ranura_<n>.json` (versión 3; las secciones están en `nucleo/datos/partida_ejemplo.json`). La ranura 0 es el autoguardado (al cambiar de nivel, completar una misión y salir al menú); los puntos de guardado escriben en la 1; «Continuar» carga la más reciente. Un archivo roto no toca la partida en curso; los archivos viejos (`flags.json`, `misiones.json`) se migran una vez.

`Flags` admite `true`, entero o una cadena corta (`"abierto"`, `"roto"`…). Los nombres tienen tres trozos (`nivel.sala.hecho`).

---

## 6. Estados del mundo (de zona)

`EstadoZona3D` (`mundo/estado_zona_3d.gd`). Se declaran en la línea de zona del mapa (`; zona x0,y0..x1,y1 <luz> estado=calor[,veneno]`) o los pone un puzle (`hace=zona.poner(tormenta,60)`). Estados: `calor`, `frio`, `veneno`, `humedad`, `oscuridad`, `tormenta`, `vendaval` y `resonancia`. **Sus efectos y números están en `estados_mundo.tsv`.** La jugadora tiene una barra de **aguante** para el calor y el frío; el veneno de zona viene de las nubes (`mundo/nube_veneno_3d.gd`).

---

## 7. Arte: los iconos del inventario

`Objetos.dibujar` usa `arte/iconos/<id>.png` si existe y, si no, dibuja el icono por código. Ver `docs/ICONOS_INVENTARIO_2026-11-05.md`. Prompts de modelos: `arte/meshy/PROMPTS_INVENTARIO.md`.

---

## Pruebas

`herramientas/prueba_bd.gd`, `prueba_botin.gd`, `prueba_partida.gd`, `prueba_sintesis.gd`, `prueba_estados_mundo.gd` y los escenarios `escenario_botin.gd`, `escenario_sintesis.gd` y `escenario_estados_mundo.gd`.
