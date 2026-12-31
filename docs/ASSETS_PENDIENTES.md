# Clips que necesita cada personaje

Los assets que faltan se piden y se siguen en `arte/meshy/PROMPTS_FALTANTES.md` y en el tablero de tareas; el presupuesto de triángulos, en `arte/meshy/PRESUPUESTO.md`. Este documento guarda solo el **contrato de clips** que comprueba el código.

## 1. Clips mínimos por tipo de personaje

`Pj3D.validar()` los comprueba al cargar cada GLB y avisa por consola (una vez por personaje): que cada clip exista (por rol, ver `Pj3D.SINONIMOS`; las excepciones por personaje están en `Pj3D.CLIPS_DE`), que los clips «en su sitio» no arrastren la cadera más de 0,35 alturas de cadera, y que el modelo mida 0,5–4 unidades tal como viene (si no, es cm contra m). La misma lista está en `Pj3D.MINIMOS` (`jugador/pj_3d.gd`): si se cambia una, se cambia la otra.

| tipo | roles mínimos |
|---|---|
| héroe | idle, walk, run, cast, hit, death, roll, leer, swim |
| goblin | idle, walk, attack, hit, death |
| arquero | los del goblin + walk_back |
| NPC | idle, walk, talk |
| elemental | idle, walk, run, attack, cast, hit, death |
| gólem | idle, walk, attack, hit, death, expuesto, resbalar, levantarse |
| chamán | idle, walk, hit, death, trazar, clavar, lanzar |
| bestia | idle, walk, run, attack, hit, death |

`death`, `roll` y `swim` pueden desplazarse. Los demás se quedan en su sitio, porque es el juego quien mueve al personaje.

### Clips de lanzar por forma

`Pj3D.ANIM_CAST`: proyectil → `MageSoellCast003` · corro → `ChargedGroundSlam` (manos al suelo) · columna → `ChargedSpellCast002` (brazos alzados) · muro → `MageSoellCast002` (brazos abiertos). Sin clip, `Readandwrite`. Se eligieron porque no arrastran la cadera. Los tres gestos a una mano (`CastOneHandFront`, `Up` y `Ground`) están en `woodland_wanderer_suave.glb` y los usa `CastPoints`.
