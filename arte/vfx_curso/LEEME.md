# Texturas de VFX del curso (placeholders)

Material de un curso comprado por Pablo (`Textures.zip`, 10/12/2026). **Decisión de Pablo:** se usan como
placeholders donde sirvan; si un efecto necesita algo mejor o más nuestro, se genera una textura propia y se sustituye.

- **No va a git.** Se regenera desde el zip con:
  `python tools/preparar_vfx_curso.py "C:\Users\pablo\Downloads\Textures.zip"`
- Hojas de contacto para ver todas de un vistazo: `arte/vfx_curso/_hojas/*.jpg` (Godot no las importa).
- Antes de que algo salga en una build pública, mirar las condiciones del curso. Los ruidos de Luos
  (`ruidos/luos_*`) son de otro autor: se pueden usar, pero **no editar el archivo** (sí teñirlos o deformarlos en el shader).
- Casi todo viene en blanco y negro: el color lo pone el shader con la paleta de cada elemento
  (ver la memoria «Colores de VFX del mundo»). Los arcoíris de `formas/t_rainbow*` no son estilo del juego;
  sirven solo como degradados de prueba.

## Qué sirve para qué

| Carpeta | Qué hay | Para qué en Magic Symbols |
|---|---|---|
| `ruidos/sbs/<familia>` | 17 familias de 14 ruidos a 512 px (CC0, Screaming Brain Studios) | Erosión, disolución y distorsión en shaders |
| — `voronoi`, `cracks`, `craters` | celdas, grietas, cráteres | tierra: suelo que se agrieta, piedra escudo, impacto |
| — `swirl`, `streak`, `melt`, `milky` | remolinos, vetas, manchas blandas | agua: corrientes, charcos que ondulan, salpicadura |
| — `perlin`, `super_perlin`, `turbulence` | nubes suaves | fuego y humo: borde de la llama, humo que se deshace |
| — `vein`, `manifold`, `techno` | redes finas | rayo/energía, runas que se encienden |
| `ruidos/basicos` | 7 ruidos generales | distorsión de UV de uso general |
| `ruidos/luos_*` | degradados, máscaras y normales de ruido | refracción y relieve del agua, calor sobre el fuego |
| `formas` | `t_flare*`, `t_starflare*` (destellos), `t_ring*` (anillos), `t_voronoinoise*`, `t_gradientnoise*`, `t_hexagon*` | destello al lanzar, anillo de onda expansiva en el impacto, escudo de hexágonos |
| `patrones` | 11 máscaras + 11 normales: pinchos, vetas diagonales, celdas, grietas, abanico, cono, gota | grieta de suelo (0003), cono de llama (0006), estela del proyectil (0008), refracción del agua (nrm) |
| `sprites` | Kenney Particle Pack (CC0): humo, llama, chispa, estrella, círculo, tajo, estela, remolino, tierra | partículas sueltas: `slash_*`/`twirl_*` para golpes, `dirt_*` para tierra, `smoke_*`, `star_*` |
| `rayos` | rayos dibujados a mano + 2 animaciones de 4-5 fotogramas | placeholder del rayo (reacción, no elemento base) |

Lo descartado del zip: Kenney Prototype (cuadrículas de maqueta), sprites con fondo negro (repetidos),
el plugin de Unreal VFExtra (`.uasset`) y los zip/rar anidados (repetidos).
