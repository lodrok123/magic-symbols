# Arquitectura modular del 3D: capas y contratos

> Puesto al día el 27/12/2026 contra el código y DECISIONES_VIGENTES.

Las capas del juego y lo que cada módulo del mundo promete al de arriba. El mapa de archivos (qué hay en cada capa de la
maqueta, los puzles, el combate, el Lanzador…) está en `ARQUITECTURA.md`; quién toca qué, en `docs/PROPIETARIOS.md`.

Las etiquetas **M1–M5** que citan los comentarios del código son los pasos de la migración que dio lugar a esto, ya
hechos: M1 `Terreno3D` · M2 `Mundo3D` · M3 `AccionElemental` · M4 `Grimorio` sin herencia 2D · M5 la maqueta partida.

## 0. La regla en una frase

> **Las dependencias solo apuntan hacia abajo:** Presentación → Juego (magia, jugador, enemigos, objetos) → Mundo → Núcleo.
> Y **el mundo no sabe quién lo cambia**: recibe «calor en la casilla (3,26)» o «1 u³ de agua en el punto P», nunca
> «el hechizo de fuego del jugador».

Cuando se cumple, añadir algo al mundo es tocar `mundo/`, sin mover la magia. Es la regla a la que se tiende: hoy quedan
excepciones (por ejemplo, `Hechizo` lee `Terreno3D.casilla`).

## 2. Las capas

| Capa | Carpeta | Qué contiene | Puede depender de |
|---|---|---|---|
| Datos y contenido | `nucleo/` | `Runes`, `RuneData` y sus `.tres`, `Sigils`, `Hechizo`, `Dano`, `Repertoire`, gestos, estado de partida | nada (solo Godot) |
| Mundo | `mundo/` | `Terreno3D` (casillas, alturas, bloqueos), `AguaSim3D`, `EstadosSuelo3D`, `Mundo3D` (fachada y señales), datos de nivel | `nucleo/` |
| Objetos del mundo | `objetos/` | `Reactivo3D` y especializaciones (surtidor, emisor, puentes, barriles…) | `mundo/`, `nucleo/` |
| Juego | `magia/`, `jugador/`, `enemigos/`, `escenas/` (puzles) | `Lanzador3D`, `HechizoVivo`, `Grimorio`, `Jugador3D`, `Combate3D`, `Puzle3D` | `objetos/`, `mundo/`, `nucleo/` |
| Presentación | `presentacion/` | la maqueta, VFX, `Pj3D`, apuntado, interfaz | todo lo de arriba, escuchando señales |

El juego no puede depender de `laboratorios/` ni de `herramientas/`: lo vigila `herramientas/prueba_capas.gd`, que
además lleva la lista de excepciones que quedan.

## 3. Contratos (lo que un módulo promete al de arriba)

Nombres en español y firmas estables: cambiarlas se anota en `docs/DIARIO.md`.

### 3.1 `Mundo3D` (fachada de la capa de mundo, `mundo/mundo_3d.gd`)

```gdscript
var terreno: Terreno3D
var agua: AguaSim3D                 # es Terreno3D.agua_sim (null si el nivel no tiene)
var estados: EstadosSuelo3D         # es Terreno3D.estados
signal casilla_cambio(c: Vector2i, que: String)
signal impacto(punto: Vector3, elemento: String, radio: float)   # dónde y de qué, nunca quién
signal reaccion(nombre: String, punto: Vector3, nodo: Node)      # catálogo cerrado REACCIONES
signal logro(nombre: String, punto: Vector3, nodo: Node)         # catálogo cerrado LOGROS
func aplicar(a: AccionElemental)    # y la estática aplicar_accion
func cargar_datos(mapa, bloqueadas, celdas_canal := {}, giros := {})
```

`que` ∈ «agua», «hielo», «rayo», «fuego», «mojado», «siega», «bloqueo», «altura».

### 3.2 `Terreno3D` (sin nodos, se prueba sin ventana; `mundo/terreno_3d.gd`)

Casillas de `Terreno3D.casilla` = 2,3 u. Funciones estáticas: `celda_de`, `centro_de`, `en_mapa`, `letra_de`, `y_pies`,
`bloqueada`, `pisable`, `linea_libre`…

### 3.3 Cómo cambia el mundo: acciones elementales, no hechizos

`mundo/accion_elemental.gd` (datos puros):

```gdscript
var elemento: String        # "fuego" | "agua" | "hielo" | "rayo" | "viento" | "tierra"
var punto: Vector3; var radio: float; var cantidad: float; var duracion: float
var direccion: Vector3      # viento y proyectiles
var origen: Node            # solo para no golpearse a sí mismo; el mundo no lo lee
var toca_suelo: bool        # ¿deja huella en el estado del suelo?
var factor_sintesis: float
```

`Mundo3D.aplicar_accion(a)` reparte al agua (`ReaccionesAgua3D`) y, si `toca_suelo`, al estado del suelo
(`ReaccionesSuelo3D`). Los objetos reactivos reciben el golpe por su contrato `on_spell_hit` (descrito en la cabecera de
`magia/lanzador_3d.gd`).

### 3.4 Presentación: solo escucha

La presentación pregunta al mundo o escucha sus señales, no guarda su propia copia del estado. La lógica avisa de qué
pasó (`impacto`, `reaccion`, `logro`) y la presentación decide qué se ve y qué suena.

## 5. Reglas de trabajo

1. **Un dato, un dueño.** «¿Hay agua en (x,y)?» lo responde el mundo. Si otro módulo necesita una copia (una letra, una
   textura), la deriva al recibir `casilla_cambio`, nunca la mantiene a mano.
2. **Nada de `get("_x")` ni `call("_x")` entre módulos** en código nuevo: se añade un método público y se anota en el
   diario. Todavía quedan llamadas así en el código.
3. **El mundo no recibe hechizos; recibe acciones elementales.**
4. **Cada módulo nace con su prueba sin ventana** en `herramientas/prueba_<modulo>.gd`.
5. **Mover archivos** con el editor de Godot o con `git mv` más corrección de rutas verificada.
6. **Un archivo grande se parte por responsabilidad**, no por línea (`tools/trocear_gd.py`).
