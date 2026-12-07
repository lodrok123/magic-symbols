# Catálogo de animaciones (7/12/2026)

Petición de Pablo (7/12): «busca animaciones y catalógalas por si las necesitamos».

## Archivos

| Qué | Dónde |
|---|---|
| Todo lo que tenemos (repo, clips hechos por código y Descargas): una fila por clip y archivo | `docs/CATALOGO_ANIMACIONES_2026-12-07.tsv` (664 filas, 347 clips distintos) |
| Índice del espejo de Mixamo, **sin descargar**: sirve para saber qué bajar de mixamo.com | `docs/CATALOGO_ANIMACIONES_2026-12-07_espejo_mixamo.tsv` (2.446 clips) |
| Dónde conseguir más y con qué licencia | `docs/FUENTES_ANIMACIONES_2026-12-07.md` |
| Regenerarlo | `python herramientas/catalogo_animaciones.py` (opciones en su cabecera) |

Columnas del TSV: categoria, clip, fuente, archivo, rig, duracion_s, licencia, usado_en, notas. Se abre en Excel. Para quedarse con una categoría, filtrar la columna A. La categoría sale del nombre del clip con reglas, revisadas a mano en lo local pero no en el índice de Mixamo. «usado_en» es una búsqueda de texto: con nombres genéricos (Idle, Walk) pone «probable».

## Qué hay por categoría (filas / clips distintos)

| Categoría | Filas | Distintos |
|---|---|---|
| Locomoción | 136 | 53 |
| Cuadrúpedo | 130 | 34 |
| Reposo / idle | 70 | 32 |
| Conjuro / magia | 52 | 30 |
| Emote / social | 47 | 29 |
| Interacción (cofre, palanca, recoger, empujar) | 46 | 34 |
| Ataque cuerpo a cuerpo | 31 | 29 |
| Trabajo de NPC | 25 | 20 |
| Reacción a golpe | 23 | 15 |
| Ataque a distancia / arco | 21 | 20 |
| Caída / muerte | 17 | 9 |
| Ahogarse / agua | 16 | 9 |
| Levantarse | 10 | 10 |
| Aturdido | 3 | 3 |
| Quemarse / fuego | 3 | 3 |

Por fuente: modelos del juego con clips dentro 288 filas (un clip se repite en varios modelos), Meshy 162, UAL de Quaternius 86 (CC0), Mixamo 32, descargas sueltas 32, lobo/zorro 30, clips hechos por código 23, objetos propios 11.

## Candidatas a «quemándose» (arquero, decisión de Pablo del 7/12)

1. **ElectrocutionReaction** (4,71 s, Meshy): sacudida de cuerpo entero. **Ya está dentro de `goblin_archer_chibi.glb`** y de `goblin_warrior_chibi.glb`, sin uso. Es lo más rápido de probar.
2. **hit_fire** (4,71 s, Meshy «Hit_Fire_Reaction»), en `elemental_bosque.glb`: el único clip de fuego. Mismo rig de 28 huesos que los goblins chibi, así que se puede pasar al arquero.
3. **BrazoArdiendo** (1,2 s, por código en `enemigos/escudo_3d.gd`): alza el brazo y agita la mano. Es solo de brazo.
4. En Mixamo, sin descargar: Being_Electrocuted, Terrified, Swatting_Bugs, Shaking_It_Off, Writhing_In_Pain, Pain_Gesture. No hay ninguno que se llame «fire» o «burn».

Ninguna fuente libre trae un «arder y apagarse» de verdad (ver el documento de fuentes). La receta es una sacudida o un manotazo más el fuego encima con VFX.

## Huecos

- **Quemarse:** solo hit_fire y Electrocution. La ManoQuemada del guerrero está marcada «mal» en la revisión de animaciones.
- **Aturdido:** casi vacío. Falta un tambaleo de pie (Stumbling/Dizzy, que está en Mixamo).
- **Ahogarse:** solo los goblins. Para personas no hay pánico en el agua ni salir trepando.
- **NPC de aldea:** hay tejer, amasar, mostrador, escribir, talar, cavar, plantar, regar, cosechar y sentarse. Faltan martillar, barrer, pescar, minar, dormir y cocinar. Lo recomendado: Kevin Iglesias, *Human Crafting*.
- **Jabalí:** usa los 12 clips del lobo. No tiene embestida, hocicar ni bufido propios. Hay ladrar, aullar y morder sin usar en `Descargas\exported-model.glb`, de licencia desconocida.
- **Gólem:** todo hecho por código. No tiene reacción a elementos (es inmune).
- **Goblins:** falta un idle asustado o de huida y un gesto de celebrar.
- **Jugadora:** bien cubierta. Falta reaccionar a quemarse o mojarse, tropezar y descansar sentada.
- **NPC en general:** faltan llorar, reír, asustarse y huir. Scared y Terrified están en Mixamo.

## Licencias (cautela)

- UAL es CC0.
- Meshy: CC BY 4.0 en el plan gratuito, sin atribución en el de pago. No consta qué plan se usó (pregunta en «Decide Pablo»).
- Mixamo permite uso comercial, pero no subir los FBX crudos. Los clips del espejo de Hugging Face son «solo para probar» (decisión del elemental): lo definitivo se baja con la cuenta de Pablo.
- `Wolf-Blender-2.82a.glb` y `exported-model.glb` están solo en Descargas y no consta su licencia.
