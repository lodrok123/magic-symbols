# Recoger cosas del suelo y lanzarlas

> Puesto al día el 27/12/2026 contra el código y DECISIONES_VIGENTES.

Encargo de Pablo (4/11): «Implementa recoger cosas del suelo y lanzarlas. Básate en cómo se hacen las animaciones en Echoes of Wisdom.»

Código: `jugador/cargar_objeto_3d.gd` (`CargarObjeto3D`), `jugador/brazos_carga_3d.gd` (`BrazosCarga3D`, la pose por capa de respaldo), `objetos/rompible_3d.gd` (`al_coger`, `al_soltar`, `romper_lanzado`).
Prueba: `herramientas/prueba_recoger_lanzar.gd`.

## 1. Cómo funciona

- **E coge y lanza** (`interactuar`), **Q suelta** (`usar_consumible`, que con el objeto en brazos no bebe nada). Cualquier otra interacción manda sobre coger (cofre, puerta con llave, salida, NPC, planta): `hay_otra_interaccion`. La pista `[E] Coger` / `[E] Lanzar` sale por `PistaProximidad`; si el jarrón lleva contenido, lo dice.
- **Qué se coge:** jarrones, cajas y el barril pequeño de pólvora (`BARRIL_EXPLOSION_2026-11-04.md`). Se marca por datos: grupo `cogible` + metadato `cogible` = fila de `CargarObjeto3D.COGIBLES` (velocidad, alcance, daño, empuje, si rompe, altura y escala). Los bloques empujables, los cofres, las puertas y las plantas no se cogen (las plantas van a la bolsa). La fila `piedra` está preparada, pero no hay piedras sueltas en el mundo.
- **Con las manos ocupadas** no corre, no salta, no rueda, no golpea ni lanza hechizos.
- **Velocidad:** sin carga anda a 1,12 u/s; cargando, a **0,70 u/s** como mucho (`VEL_SUELO_CARGAR`, para que los pies no patinen con los pasos cortos del clip).
- **Tamaño:** se ve a tamaño real en brazos (escala 1,0), como en Echoes of Wisdom.
- **Lanzar:** vuelo en arco a 12 u/s hacia donde mira. Alcance en casillas: jarrón 3,5 · caja 3,2 · barril pequeño 3 · piedra 3. Choca con lo que tape la casilla (muros y puertas cerradas incluidos) y cae delante; el agua y los pretiles se sobrevuelan.
- **Impacto:** golpea a quien esté cerca (un escudo de frente lo para), rompe otros jarrones y cajas pegados y aturde 0,8 s (no al elemental ni al gólem). El jarrón y la caja se rompen; el barril se queda en el suelo, o explota si va encendido.
- **Recibir un golpe cargando:** lo que lleva se cae (y se rompe si es de los que rompen).

## 2. Clips

Los clips son de Meshy, en `arte/meshy/jugadora_carga_clips.glb` (los recorta `arte/meshy/clips_carga.py`; los instantes se miden con `arte/meshy/medir_clips_carga.py`). `ClipsFamilia.FUENTE_CLIPS_CARGA` los traduce al esqueleto de la jugadora.

| Rol | Qué es | Instante (`Pj3D.INSTANTE_CLIP`) | En el juego |
|---|---|---|---|
| `levantar` | se agacha, coge y lo sube sobre la cabeza (`dejar_objeto` al revés) | 1,05 s | agarre a los `T_FONDO` 0,33 s |
| `cargar_idle` | quieta con las manos sobre la cabeza (bucle) | — | ×1 |
| `cargar_andar` | un ciclo de paso con las manos arriba (bucle) | — | ×0,8 a ×2,5 según el suelo |
| `lanzar_objeto` | atrás y al frente con las dos manos | 0,41 s | suelta a los `T_SUELTA_CLIP` 0,18 s |
| `dejar_objeto` | baja el objeto, lo deja y se levanta | 1,30 s | apoya a los `T_DEJAR_FONDO` 0,34 s |
| `coger_lanzar` | objetos ligeros: coge con la derecha y lanza de una vez | 0,72 s agarre · 2,13 s suelta | entero en `T_PEQUENO` 1,2 s |

- **Ligeros:** `COGIBLES[tipo].ligero`, o sin la clave un alto ≤ `UMBRAL_LIGERO` (0,36 u). Se cogen y se lanzan sin cargarlos.
- **Las manos no llegan por encima de la cabeza** (la jugadora es chibi): la base del objeto se pone algo por debajo de la coronilla (`HUNDE_EN_CABEZA`) y a medio camino entre las manos y el eje de la cabeza (`EN_EJE_CABEZA`).
- **Respaldo:** si el modelo no trae los cinco clips de cargar (`tiene_clips()`), va la capa procedural `BrazosCarga3D` sobre `agacharse` / `walk` / `idle`.
