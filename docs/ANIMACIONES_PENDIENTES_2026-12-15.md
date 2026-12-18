# Animaciones: qué falta y qué se puede mejorar (15/12/2026)

Barrido de los documentos de animación, de los comentarios del código (`jugador/pj_3d.gd`, `jugador/clips_familia.gd`, `jugador/jugador_3d.gd`, `enemigos/`) y de tus veredictos del laboratorio de revisión (`revision_animaciones.json`). Es un inventario leído, no jugado: cada punto cita dónde está escrito, y no se ha vuelto a comprobar en partida.

## A. Ya tenemos el clip: solo falta engancharlo

| Qué | Clip que ya está | Dónde iría |
|---|---|---|
| Golpe grande a la jugadora | `Mixamo_GolpeGrande` (validado por ti, sin uso) | hoy todo golpe usa FacePunchReaction |
| Muerte de espaldas | `Mixamo_MorirAtras` (sin revisar) | alternativa a la muerte actual |
| Goblins: grito al ver a la jugadora o al ganar | `Mixamo_GritoGuerra` (validado, sin uso) | alerta o celebración |
| Goblins: reacción al rayo | `ElectrocutionReaction` (viene en su GLB) | hoy no se usa |
| Santa Compaña: letanía | `Mixamo_Rezar` (corregido, sin uso) | propuesta del 21/11 |
| Jabalí: comer, sentarse, acechar | `Eating`, `Sit`, `Creep` (en su GLB) | rutina del verraco fuera de combate |
| NPC y escenas | los nueve `kim_*` de Kimodo | sentada, tumbada, llorar, asustarse, reír |
| Romper un objeto con la mano | `UAL_Romper` (validado) | aún no existe el objeto |

## B. Correcciones que pediste y siguen sin aplicar

| Personaje · clip | Tu comentario | Estado |
|---|---|---|
| Chamán · clavar | «Sigue mal. Los brazos desaparecen» | a cambiar, sin corrección posterior |
| Chamán · lanzar | «haz que quede con el puño cerrado» | sin aplicar |
| Moura viajera · Idle | «giro de cabeza menos pronunciado» | sin aplicar |
| Jugadora · cargar_idle | «Separa los brazos de la cabeza» | nota en un clip aceptado |
| Jugadora · CastOneHandGround | «Separa más el brazo izquierdo» | nota en un clip aceptado |
| Guerrero · golpe (SlapReaction) | dura 4,83 s y da media vuelta | sin recortar |
| Guerrero · Empujado | salto de cadera en el primer fotograma | sin corregir |
| Guerrero · Drowning | la maza y el escudo se meten en la cabeza | sin ocultar el equipo |
| Guerrero · ManoQuemada, Idle002 | corregidos en la segunda pasada | falta que los vuelvas a validar |
| Grandmaster · walking | piernas cruzadas | sin aplicar |
| Ranger · Idle | brazos en A | sin aplicar |
| Jugadora · abrir_cofre | — | sin veredicto |

**Corrección del 15/12, al aplicarlo:** `cargar_idle` y `CastOneHandGround` de la jugadora ya estaban corregidas y validadas (estado 1 en el laboratorio); no había nada que hacer. Las de guerrero, grandmaster y ranger son notas del catálogo del 6/12, no peticiones de Pablo. Hechas: puño del chamán en «lanzar» y giro de la moura. Sin hacer: «clavar» del chamán (hay que rehacerlo).

## C. No existe ningún clip

**Jugadora**
- Salto, caída y aterrizaje: en el aire se queda con la pose que tenía; al caer solo se aplasta por código.
- Golpe cuerpo a cuerpo propio: usa un conjuro recortado.
- Aturdida (guardia rota, rayo): se queda en la pose del golpe.
- Quemarse, mojarse, tropezar: sin rol. Kimodo ya generó `sacudirse_fuego` y `tropezar`, sin veredicto tuyo.
- Trepar al salir de un foso: solo se mueve.
- Tumbarse: Kimodo dio la postura, no la bajada.

**Enemigos**
- Arquero quemándose (MS-451): hay dos propuestas por código sin enganchar.
- Inquisidor: reposo, hablar y parada de escudo.
- Jabalí: embestida, hocicar y bufido propios (usa los del lobo).
- Gólem: su combate está por definir (MS-513) y no reacciona a los elementos.
- Elemental: no tiene golpe recibido que se vea ni muerte en modo dormido.
- Goblins: reposo asustado o huida, y celebrar.
- Asesino: golpe, muerte y ahogarse prestados del guerrero.

**NPC**
- Oficios: martillar, barrer, pescar, minar, cocinar (Kimodo no vale para esto: Mixamo o UAL).
- Huir.
- Santa Compaña: campanilla, desvanecerse, deslizarse.

## Qué haría primero

1. **Bloque A**: son clips que ya están en el repo; es trabajo de engancharlos y probar.
2. **Bloque B**: son correcciones que ya decidiste.
3. **Tanda de Kimodo para la jugadora** con lo que es de cuerpo entero: salto, caída y aterrizaje, trepar un borde, tumbarse y levantarse, tambaleo de aturdida. Los goblins no tienen todavía retarget en Unreal.
