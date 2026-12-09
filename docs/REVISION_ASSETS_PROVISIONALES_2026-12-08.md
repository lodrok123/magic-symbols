# Assets provisionales o hechos con código (8/12/2026)

Petición de Pablo (chat, 8/12): «Revisa todos los assets que están con elementos provisionales o con código».

## Cómo se ha revisado

- Se ha buscado en el código del juego (`objetos/`, `enemigos/`, `jugador/`, `magia/`, `mundo/`, `presentacion/`, `nucleo/`) lo que lleva la marca «provisional», «placeholder» o «primitivas», y las mallas que se crean en código (`BoxMesh`, `SphereMesh`, `SurfaceTool`…). Salen 596 mallas en 191 archivos. La mayoría son VFX, que se hacen con código a propósito.
- Muchos objetos tienen modelo y, solo si falta el GLB, se dibujan con primitivas. En esos casos se ha comprobado en disco si el GLB existe:
  - las 26 piezas de `PiezaPuzle3D`, en las láminas de `arte/meshy/puzle/`;
  - las 17 piezas de `PiezaFuego3D`, en `arte/meshy/fuego/`;
  - los 222 ids de `Pieza3D`, en `arte/piezas/`, `arte/meshy/` y las bibliotecas.
- No se ha abierto Godot: lo que dice «se ve con primitivas» sale del código y de los archivos que hay en disco, no de capturas.

## A. Se ven hoy con primitivas o con código porque no hay modelo

| Asset | Dónde | Qué se ve hoy | Uso |
|---|---|---|---|
| **Savia** (botín) | `enemigos/combate_3d.gd:4918` | Esfera roja con dos aros dorados y un brote | Combate, en todos los niveles. Ya hay tarjeta: «Savia: modelo propio…» |
| **Atril de préstamo** | `objetos/atril_prestamo_3d.gd:123` | Primitivas: no hay ningún atril importado | PtCombate3 |
| **Lanzables en vuelo** (fruto, bulbo, bomba, cebo, tarro de baba…) | `objetos/lanzable_3d.gd:4-6, 100` | Bola del color del objeto. Humo, baba y cebo se quedan en el suelo como «formas sencillas» | Todos los lanzables |
| **Marca del jarrón cargado** | `objetos/jarron_cargado.gd:31` | Aro y tapón de primitivas del color del contenido, encima del jarrón | PtCombate4 |
| **Marca del rompible** | `objetos/rompible_3d.gd:75` | Marca provisional del contenido | Rompibles con contenido |
| **Tinaja frágil** | `objetos/tinaja_fragil_3d.gd:37` | Cerámica azul con la boca abierta y agua visible, de primitivas | Puzles de agua |
| **Puente de raíces** | `objetos/puente_raices_3d.gd:25, 376` | Zarcillos generados por código (`ZarcillosMalla`) y hojas que son esferas aplastadas. Faltan `zarcillos_arranque/tramo/anclaje.glb` | Puzles `puente estilo=raices` |
| **Mural tapado de barro** | `objetos/mural_puzle_3d.gd:100` | Losa, grabado y costra de barro de primitivas | Puzle del mural (fuego) |
| **Dragón jefe** | `objetos/dragon_jefe_3d.gd:4, 30` | Todo de primitivas: cuerpo, patas, alas, cabeza. Es el banco de pruebas de jefe | Solo SalaDragon |
| **Limo** | `enemigos/limo_visual_3d.gd` | Gelatina hecha por código, sin modelo Pj3D | Está en curso: «Limo de tinta viva» |
| **18 piezas del pantano** | `mundo/pieza_3d.gd:110` | Caja magenta translúcida con el id: `arbol_muerto, barca_rota, caldero_bruja, charca_burbujas, cipres_calvo, farolillo_pantano, flor_carnivora, hongo_estante, isla_hierba, jaula_colgante, lianas_colgantes, pasarela_codo, pasarela_rota, pilote, puente_cuerda, raices_arco, seta_luminosa, totem_pantano` | Solo `Pantano.txt` (38 usos). Ya hay tarjeta: MS-59 |
| **Gota de tinta** | `presentacion/gota_tinta_3d.gd:9` | Hecha en código a propósito: es el concepto de Pablo del 24/11 | Correcto: no es provisional |

## B. Tienen el modelo puesto, pero queda algo provisional

| Asset | Qué falta | Dónde |
|---|---|---|
| **Elemental jefe** | El montículo donde espera son arbustos y raíces del bosque apilados («montículo provisional»). La pista de audio del despertar es el audio del vídeo de referencia | `enemigos/elemental_jefe.gd:227, 347, 1130` |
| **Puente rúnico** | `losa_albedo.png` y `losa_emision.png` son texturas provisionales | `objetos/puente_reactivo_3d.gd:18` |
| **Verraco** | Nada. El comentario de la línea 44 dice que la barda «sigue siendo de cajas», pero `barda_madera/piedra(_grietas).glb` existen y se usan. El comentario se ha quedado viejo | `enemigos/verraco_3d.gd:44` |
| **Molino** | El 8/12 Pablo dijo que el disco «parece una pieza provisional». Ya se cambió el cuenco, pero falta comprobar que deja de parecerlo | `objetos/molino_3d.gd:208` |

## C. Tienen modelo y las primitivas solo son respaldo (están bien)

Si falta el GLB, estos objetos se dibujan con primitivas. Se ha comprobado que el GLB existe, así que hoy se ven con su modelo:

- `PiezaPuzle3D`: las 26 piezas (pulsador, placa, compuerta, reja, poste, barril, pila, roca, molino, tapón de hielo).
- `PiezaFuego3D`: las 17 piezas (caldera, antorchas, cuerda, contador, fogata, baldosa falsa, escudo del goblin).
- `Pieza3D`: 204 de los 222 ids. Solo faltan las 18 del pantano.
- Enemigos: la coca (los cuatro GLB) y el verraco (el jabalí y la barda).
- Objetos: la trampa del dragón (`trampa_dragon.glb`), las trampas mecánicas de ruinas (9 GLB), los activadores (7 GLB), la colmena, el nido, la seta del respiradero (`setas_pantano.tscn`, que es otra pieza y sí existe), la rueda del molino, la aguja, la balsa, la cuerda, el tronco del estanque y el cristal de pulso.

Hay un riesgo con todos ellos: en otra máquina sin los packs que están fuera de git (Lost Cave, Stylescape…), volverían a verse cajas y cilindros sin avisar.

## D. Provisionales que no son modelos

| Qué | Dónde | Nota |
|---|---|---|
| Textos de las fichas de glifo | `nucleo/fichas_glifo.gd:8` | Los decide Pablo |
| Runas de magma y naturaleza | `nucleo/combos_sellos.gd:27` | Hoy solo cuentan fuego, agua y tierra |
| Silueta de la mochila | `presentacion/ui/bolsa_ui.gd:54` | Color gris hasta que exista `mochila_silueta.png`, que no está en el repo |
| Diario de misiones | `presentacion/ui/diario_misiones.gd:11` | Dibujado en código con la paleta de la mochila |
| SFX | `aviso_ataque_3d.gd:56` (dos sonidos), `sfx_3d.gd:92` (el bufido del verraco, sin escuchar) y `sfx.gd:220` (el volumen de `recoger`) | Los decide la revisión de SFX, que ya tiene tarjeta |
| Barrera del agua | `presentacion/vfx/toy/agua_toy.gd:10` | Es un elipsoide marcador. Se retira con la barrera, que está en curso |
| Atlas de hojas del viento | `presentacion/vfx_elementos/viento.gd:220` | Placeholder generado. El viento no está en la demo |
| Agua de los packs de Unreal | `presentacion/fab_ue/materiales_ue.gd:262` | Azul provisional a propósito: en el juego manda el agua del mundo |

## Recomendación

Por orden de lo que más se ve en la demo:

1. **La savia**: sale en todos los combates.
2. **Los lanzables y las marcas de jarrón y rompible**: con un modelo de jarrón tapado por contenido se quitan las dos marcas.
3. **El atril** y **la tinaja frágil**: aparecen en salas que Pablo tiene que jugar.
4. **El puente de raíces**: generar en Meshy los tres GLB de zarcillos, que el código ya busca.
5. **El montículo y el audio del elemental**.

El pantano (MS-59) y el dragón jefe pueden esperar: el pantano no es jugable todavía y el dragón solo sale en su sala de pruebas.
