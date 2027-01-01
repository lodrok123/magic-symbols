# Créditos de Magic Symbols

Tarjeta MS-73 (7/12/2026). Inventario de todo lo de terceros que usa el juego, sacado de `audio/LICENCIAS.md`, los LEEME de `arte/`, las licencias que vienen con cada paquete y `docs/DIARIO.md`. Lo que no consta en esos sitios se dice «licencia sin documentar» y no se inventa.

La pantalla de créditos del juego (menú de pausa, fila «Créditos») lee `nucleo/datos/creditos.txt`, que se genera desde este archivo con `python tools/generar_creditos.py`. Si se toca este documento, hay que volver a generarlo.

## Atribución obligatoria

Estas obras exigen citar al autor (CC BY 4.0). Es la parte que no se puede quitar de la pantalla de créditos.

- Sonido de hechizos: «Magic Spell Full Pack», de Leonardo Calvo (www.leonardocalvocomposer.com), licencia CC BY 4.0 (https://creativecommons.org/licenses/by/4.0/). Archivos `audio/lc_*.ogg` y `audio/lc_*.wav`. Texto de atribución recomendado: «Magic Spell Full Pack, de Leonardo Calvo (CC BY 4.0); sonidos recortados y pasados a mono». Los archivos están modificados (recortados, pasados a mono, mezclados con otros en algunos casos): hay que decirlo, como arriba.

Meshy no exige atribución: el plan es de pago (Pablo, MS-348, 11/12/2026).

## Arte 3D

- Stylized Lost Cave: StylArts (artista Laima Vaitkus), comprado en Cosmos de Leartes el 24/11/2026. Licencia *Individual* de Cosmos: uso comercial con menos de 100.000 $ de facturación al año; prohíbe redistribuir los assets sueltos y entrenar IA. Piezas `lost_*`. Fuera de git (`arte/lostcave/LEEME.md`).
- Stylescape: Ruins (piezas `ss_*`): pack de Unreal comprado en Fab, licencia estándar de Fab. Fuera de git (`arte/stylescape/LEEME.md`). El nombre del autor no consta en el repo.
- Stylescape HD (piezas `shd_*`, 224): pack de Unreal 5.6 de Fab (el proyecto se llama «StylescapeNwiro»), licencia estándar de Fab. Fuera de git (`arte/stylescape_hd/LEEME.md`).
- Fantasy Environment (piezas `fe_*`, 29; el proyecto se llama «East Gate of Stratholme»): Fab, licencia estándar. Decisión de Pablo MS-225 (5/12/2026): se usa como los demás packs y puede entrar en builds. Fuera de git (`arte/fantasy_env/LEEME.md`). El nombre del autor no consta en el repo.
- Pure Nature, de BK (Fab; piezas `pn_*`): siete packs (Asian Valley, Fantasy Forest, Islands, Jungle, Meadows, Mountains y Savanna), 579 piezas. Licencia estándar de Fab. Fuera de git (`arte/pure_nature/LEEME.md`).
- Stylized Rocks - Stones, de lala_vfx (LeLu): pack gratuito; `arte/rocas_lelu/`. El autor permite su uso; la propia nota del repo dice que hay que comprobar la página de descarga si se redistribuye fuera del juego.
- Kenney (https://kenney.nl, Kenney Vleugels), CC0: Mini Forest, Rune Pack, UI Pack Adventure y Fantasy UI Borders, en `assets/kenney_*`.
- Modelos y piezas generados con Meshy (`arte/meshy/`, `arte/modelos/`, `arte/suelo_meshy/`, `arte/equipo/`): obras propias de Pablo generadas con la herramienta. Plan de pago, sin atribución obligatoria (MS-348).
- Tipi y Collo, modelos de Meshy aportados por Pablo con los gestos del portón adaptados al nuevo esqueleto. El saco y la Raposa (`arte/porton_fraga/`, `arte/raposa/`): hechos para el proyecto en Blender, por código, con Codex (21 y 22/12/2026). En el registro de esa sesión no constan descargas ni piezas de packs, y los modelos originales de Blender no llevan texturas. Los conceptos se hicieron con el generador de imágenes de Codex.

## Texturas

- Texturas del terreno (hierba Meadows Grass01 y las capas de arena, tierra, etc. que prepara `tools/preparar_suelo_landscape.py`): capas del Landscape de Pure Nature, de BK (Fab), licencia estándar de Fab. Fuera de git.
- Texturas de ruido para efectos (`assets/vfx/lelu_noise/`): pack gratuito de LeLu VFX (2025). Su nota dice que se pueden usar en juegos de afición o comerciales sin créditos.
- Nubes de humo `whitePuff` (`assets/vfx/kenney_puff/`): Kenney Smoke Particles, CC0.
- Texturas de las piezas Lost Cave, Stylescape y demás: las de cada pack (ver Arte 3D).

## Animación

- Universal Animation Library 1 y 2 (`arte/ual/`): Quaternius (https://quaternius.com), CC0, sin atribución obligatoria. Licencia comprobada en la web el 7/12/2026 (`docs/FUENTES_ANIMACIONES_2026-12-07.md`).
- Mixamo (Adobe, https://www.mixamo.com): clips y esqueleto «mixamorig» de los personajes y enemigos. Condiciones de Adobe: juego comercial sí, sin atribución; prohibido redistribuir los FBX crudos y entrenar IA con ellos (según la FAQ; la página legal actual dio 403 el 7/12/2026). Por eso los FBX crudos no van a un repo público.
- Animaciones de lobo para el jabalí: retargeteadas desde `Wolf-Blender-2.82a` (ver «Licencia sin documentar»).

## Sonido

- Magic Spell Full Pack, de Leonardo Calvo, CC BY 4.0 (`audio/lc_*`, `audio/lc_rev_*`): ver «Atribución obligatoria».
- Sonniss GDC 2026 Game Audio Bundle (https://gdc.sonniss.com/, licencia https://sonniss.com/gdc-bundle-license/): uso libre y comercial en juegos, sin atribución; prohibido distribuir los sonidos sueltos y entrenar IA. No se citan por obligación sino por cortesía. Librerías usadas: 344 Audio, Epic Stock Media, SoundBits (Vox Bestiae), InMotionAudio, Cinematic Sound Design, Alexander Kopeikin (100 kHz Designed Ice), Ivo Vicic (Campfire - Bonfire FX), CB_Sounddesign (Applicable Sounds) y Just Sound Effects (Highlands of Norway). Archivos `audio/sn_*`, que no están en git.
- Kenney RPG Audio, Impact Sounds, Interface Sounds y UI Audio (https://kenney.nl), CC0: `audio/kenney_*` y derivados.
- OpenGameArt, CC0: rubberduck (30 CC0 SFX loops), kdd (pasos), AntumDeluge (Fire Crackling), JaggedStone (Magic Spell SFX), faxcorp (Electricity Game Sound Pack) y bart (Ice Spells). Maullidos y ronroneo de «cat purr meow» y «meow» (OpenGameArt, CC0; el autor no consta en `audio/LICENCIAS.md`). Archivos `audio/oga_*`.
- Freesound, CC0: brktkrgll (856167), P_Chester (465260) y otros cuatro clips (194905 de marcoman89, 507864 de Nickh69, 641757 de eZZin y 318615 de jephwallace). Archivos `audio/fs_*`.
- Sonidos de síntesis propia (`tools/gen_sfx.py`, `audio/gen_sfx_hechizos.py` y otros): sin licencia externa.

## VFX

- reeboo_hit_spark, de REEBOO Labs, licencia MIT (`presentacion/vfx/toy/reeboo_hit_spark/LICENSE`).
- Force Field VFX in three.js, de lejrimostfa (https://github.com/lejrimostfa/force-field-vfx-threejs), licencia MIT: de ahí es el port a Godot de `laboratorios/haz_gas/` (`laboratorios/haz_gas/LICENSE_force_field_vfx.txt`).
- Texturas de ruido y rocas de LeLu VFX: ver Texturas y Arte 3D.
- Kenney Smoke Particles, CC0: ver Texturas.

## Fuentes tipográficas

No hay archivos `.ttf` ni `.otf` en el repositorio: el juego usa la fuente por defecto del motor (Godot Engine).

## Herramientas y motor

- Godot Engine 4.7 (https://godotengine.org), licencia MIT.
- Blender, con el addon RockForm (ver «Licencia sin documentar» sobre el addon).
- Unreal Engine 5, solo para exportar los packs de Fab a FBX y texturas (los assets resultantes llevan la licencia de cada pack).

## Licencias confirmadas por Pablo (MS-348, 11/12/2026)

Pablo: «Todas las licencias han sido adquiridas con normalidad, no hay problema en su uso». Cubre estos cuatro casos, que antes estaban en «Licencia sin documentar»:

- Pack Provencal («Fantasy Provencal», Leartes Studios; `arte/provencal/`, piezas `prov_*`): licencia adquirida. No exige atribución por lo que consta; el contrato no está copiado en el repo.
- Pack «SH assets» (`arte/sh_assets/`, piezas `sh_*`, 64 objetos de atrezo y la casa; Monte Sumicio los usa), flores incluidas (`flor_amarilla`, `flor_blanca`, `rosal`, flor en espiga y lirios): licencia adquirida. El autor sigue sin anotar en `arte/sh_assets/LEEME.md`.
- Audio de los vídeos de referencia facilitados por Pablo: `agua_flujo_referencia_loop.wav` (y `rev_llenado.wav`), `madera_rotura.wav` (y `elemental_aviso.wav`, `elemental_enredadera_fin.wav`), `derrumbe_piedra_muerte.wav` (y `tierra_fin.wav`) y `elemental_beber_loop.wav`: uso confirmado.
- Plan de Meshy: de pago («adquiridas con normalidad»), así que los modelos y animaciones de Meshy no exigen atribución.

## Licencia sin documentar

No se ha encontrado la licencia o el autor en el repo ni en los documentos. Antes de publicar el juego hay que aclararlo o sustituir el contenido.

- Maullidos y ronroneo `oga_gato_*`: página de OpenGameArt citada, autor sin anotar.
- Esqueleto y animaciones de lobo `Wolf-Blender-2.82a` (esqueleto «alemán»): origen y licencia sin anotar.
- Dataset de clips Mixamo (Linzhan/Mixamo-Animations-Characters) usado para elegir clips: su licencia propia no está anotada; los clips son de Mixamo (condiciones de Adobe, arriba).
- Shaders Norn adaptados a Godot (`presentacion/elementos/norn/`, commit e057f26b961dcdab327f138689d92c53608f4272) y texturas «Epic Toon FX» que enlazan sus prefabs: no consta repositorio, autor ni licencia.
- Addon RockForm de Blender (instalado con parche propio, `herramientas`): licencia sin anotar. No viaja con el juego, pero se usa para producir rocas.
- Pack Fantasy Environment: la nota antigua `arte/fantasy_env/LEEME.md` aún dice «licencia sin confirmar»; la decisión MS-225 (5/12/2026) la aclara (Fab, estándar). Autor sin anotar.
- Carpetas `assets/kenney_*`: sin archivo de licencia dentro; se atribuyen a Kenney (CC0) porque todos los packs de Kenney lo son, pero no hay copia del texto en la carpeta.
- Tipi y Collo: Pablo adjuntó a Codex tres imágenes de referencia (la raza sumicio, las vistas de Collo y las de Tipi). Su origen no está anotado; falta que Pablo lo confirme. Las imágenes no viajan dentro de los modelos.

## Lo que exige atribución, resumen

1. Obligatorio: Leonardo Calvo, Magic Spell Full Pack, CC BY 4.0. Texto: «Magic Spell Full Pack, de Leonardo Calvo (CC BY 4.0); sonidos recortados y pasados a mono».
2. Meshy: no hace falta (plan de pago, MS-348).
3. Cortesía (no obligatoria): Kenney, Quaternius, Sonniss y sus librerías, LeLu VFX, OpenGameArt y Freesound.
4. Copia del aviso de licencia MIT: REEBOO Labs (reeboo_hit_spark) y lejrimostfa (haz de gas); los textos están en los archivos de licencia indicados arriba y deben acompañar a la distribución del código.
