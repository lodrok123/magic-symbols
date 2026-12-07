# Fuentes externas de animaciones (7/12/2026)

Petición de Pablo (7/12): «busca animaciones y catalógalas por si las necesitamos». Este documento es la parte EXTERNA del catálogo: dónde conseguir más clips y con qué licencia. La parte local (lo que ya hay en el repo y en Descargas) está en `docs/CATALOGO_ANIMACIONES_2026-12-07.tsv`.

No se ha descargado nada. Las licencias se comprobaron en la web el 7/12; donde no se pudo abrir la página legal se dice. No es asesoría legal: antes de comprar o meter algo en el juego, releer la licencia del listado concreto.

## Lo más importante

- **«Quemándose» / pánico / sacudirse el fuego: ninguna fuente gratuita o CC0 revisada lo trae como clip.** Mixamo no se pudo comprobar sin sesión: buscar «fire», «burn», «panic», «scared» en la cuenta de Pablo (10 segundos).
- **Receta práctica:** clip de golpe o de miedo (hit / flinch / scared) + el fuego encima con VFX. Las reacciones de golpe y de empujado abundan.
- **Bucles de NPC** (martillar, pescar, minar, recolectar, talar, arar): lo mejor verificado es Kevin Iglesias, *Human Crafting Animations*, y su versión gratuita.
- **Cuadrúpedos (jabalí):** no hay jabalí CC0 claro. Cerdo de granja y lobo de Quaternius (solo idle, walk, run, death), Meshy (wolf, dog, cattle…) o Truebones de pago (comprobar que tenga cerdo o jabalí).

## Tabla de fuentes

| Fuente | URL | Coste | Licencia | Formato / rig | Qué trae útil | Valoración |
|---|---|---|---|---|---|---|
| Quaternius UAL 1 | https://quaternius.com/packs/universalanimationlibrary.html | Parte gratis | CC0, sin atribución (comprobada) | FBX, GLB, Blend; rig universal | 120+: locomoción en 8 direcciones, nadar, sentarse, muerte, combate, emotes | Ya en el repo (arte/ual) |
| Quaternius UAL 2 | https://quaternius.com/packs/universalanimationlibrary2.html | Parte gratis | CC0 (comprobada) | Igual | 130+: combos, parkour, **granja y pesca**, zombi | Ya en el repo; cubre pesca y campo |
| Quaternius animales | https://quaternius.itch.io/lowpoly-animated-animals · https://opengameart.org/content/lowpoly-animated-farm-animal-pack | Gratis | CC0 | FBX, Blend; rig por animal | Lobo, perro, cerdo, vaca, caballo: idle, walk, run, jump, death | Referencia para el jabalí |
| KayKit Character Animations | https://kaylousberg.itch.io/kaykit-character-animations | Gratis (o lo que quieras pagar); fuente .blend 14,99 $ | CC0 (comprobada) | FBX, glTF; rig propio (hay que retargetear) | 161: general, movimiento, melé, distancia, «Simulation», herramientas | Buen complemento; estilo cercano al chibi |
| Kevin Iglesias: Human Villager (FREE) y Human Crafting | https://kevdev.itch.io/human-villager-animations-free · https://kevdev.itch.io/human-villager-animations | FREE / 25 $ (12,50 en oferta) | Crafting: licencia Single Entity, comercial sí. FREE: la página no lo dice (preguntar al autor) | Packs para Godot, Unreal, Unity y Blender; humanoide (no confirmado si es compatible con Mixamo) | **Talar, arar, pescar, recolectar, martillar, minar, sembrar, regar**; daño y muerte | **El mejor para bucles de NPC** |
| Mixamo | https://www.mixamo.com · FAQ en el foro de Adobe | Gratis con cuenta | Juego comercial sí, sin atribución; **prohibido redistribuir los FBX crudos** y entrenar IA con ellos (FAQ de la preview; la página legal actual dio 403) | FBX, rig Mixamo | Miles: golpes, muertes, zombi, sentarse… | Ya en uso; es el rig de referencia. No subir los FBX crudos a un repo público |
| Rokoko, biblioteca gratuita | https://www.rokoko.com/mocap/free-mocap-assets | Gratis (263 clips) | La web dice uso comercial incluido; no se vio el texto completo | FBX/BVH probables; rig Rokoko | Packs de magia, deporte, baile | Mirar el pack de **magia** para lanzar hechizos |
| MoCap Online | https://mocaponline.itch.io/mocap-online-demo · https://mocaponline.com/pages/license | Demo gratis; packs de pago (Scared! 49,99 $) | Standard: comercial hasta 1 M$; no redistribuir; **IA/ML solo con permiso escrito** | FBX, Unity, Unreal, Blender | Packs Zombie y Ninja con muerte en llamas; pack de miedo | Lo más cercano a «quemándose», de pago y sin probar |
| CMU convertido (rancidmilk) | https://rancidmilk.itch.io/free-character-animations | Gratis | El autor permite usar y modificar, no vender las animaciones; la licencia original de CMU es ambigua | FBX, glTF, Blend; Auto-Rig Pro | 2.000+ clips, con temblores | Mucho volumen, poco pulido; asumir el riesgo de CMU |
| Meshy (animar) | https://docs.meshy.ai/en/api/animation-library | 3 créditos por clip | Plan gratis: CC BY 4.0; de pago: sin atribución | GLB/FBX sobre modelos auto-rigeados por Meshy | ~500: reacciones de golpe, dormir, sentarse, cuadrúpedos (lobo, perro, vaca, ciervo, caballo) | Solo para modelos rigeados en Meshy |
| Truebones | https://truebones.gumroad.com | Zoo 45 $ (lo gratuito parece acabado) | Libre de regalías, comercial sí; no redistribuir crudos; piden crédito (términos de 2019, vistos solo resumidos) | FBX, BVH; rig por animal | 75+ animales | Comprobar si hay cerdo o jabalí antes de comprar |
| HY-Motion 1.0 (Tencent) | https://github.com/Tencent-Hunyuan/HY-Motion-1.0 | Gratis | **Sin comprobar** (fuentes contradictorias) | Esqueleto SMPL (retarget propio) | Texto a movimiento: en teoría «ardiendo, dándose manotazos» | Única vía realista para «quemándose», tras leer su licencia |
| DeepMotion | https://deepmotion.com/faq | Gratis solo personal; de pago desde ~9-15 $/mes | Licencia comercial solo con plan de pago (comprobada) | FBX, BVH, GLB | Vídeo o texto a animación | Para grabar nosotros un «apagarse el fuego» |
| Kenney | https://kenney.nl/assets/animated-characters-retro | Gratis | CC0 | FBX, glTF | Solo idle, jump y run | Demasiado poco |
| Fab / Unreal | https://www.fab.com/category/animation/variety | Mixto | Standard: otro motor sí salvo «UE-Only» y «Reference Only» (la EULA oficial dio 403) | FBX | Mucho; packs de pánico («Frantic Run») | Mirar la licencia de cada listado |

## Lo que no conviene

- **Bandai Namco Research Motion Dataset:** CC BY-NC (no comercial).
- **FBX de CMU en 4TU:** CC BY-NC.
- **ActorCore gratis:** términos contradictorios; exportar fuera de Reallusion pide licencia.
- **DeepMotion, Cascadeur y Plask en plan gratis:** no comercial o sin términos claros.
- **OpenGameArt con CC-BY-SA:** obliga a licenciar igual lo derivado.

## Sin comprobar

Licencia de Epic para animaciones, página legal actual de Adobe y la de CMU, términos de Kevin Iglesias y Truebones en su web, la lista completa de Meshy y la de Mixamo, Sketchfab, y las licencias actuales de Plask y Rokoko Vision.
