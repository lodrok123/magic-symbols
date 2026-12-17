# Auditoría de capacidades: Godot 4.7 + Magic Symbols (17/12/2026)

**Pregunta.** De la lista de técnicas de render, animación, audio y mundo, ¿cuáles no tenemos todavía y cuáles podemos añadir?

**Qué se ha auditado.** No existe un «Studio editor» propio con su renderizador. El «estudio» es lo siguiente:
- **Godot 4.7, renderizador Forward+** (`project.godot`: `config/features = "4.7", "Forward Plus"`).
- **Jolt** para la física (`3d/physics_engine="Jolt Physics"`).
- Las herramientas propias: el generador de mapas (`GENERADOR_MAPAS.cmd`, `herramientas/generador_mapas/`), los laboratorios y los módulos de `presentacion/`.
- El «Play world» son los niveles del juego (`mundo/`, `escenas/`).

`Render Studio/` no entra en la auditoría: son scripts de Blender que renderizan sprites.

**Leyenda.**
- **Presente:** está en el juego.
- **Parcial:** solo en un lab o de forma limitada.
- **Falta:** no está.
- **Motor:** Godot lo trae y basta con activarlo.
- **Técnica:** es práctica de arte, no una función del motor.

Las rutas son relativas a `E:\magic-symbols`. Lo que lleva «(comprobar)» depende de la versión exacta de Godot y no lo he verificado en el editor.

**Método y límites.** Busqué en 2722 archivos `.gd`, `.tscn`, `.tres` y `.gdshader`, y leí las cabeceras de los módulos clave. No he jugado ni abierto el editor. Si algo aparece como «presente», el código lo tiene, pero eso no significa que esté activo en todos los niveles.

---

## A. Falta (o es parcial) y SE PUEDE AÑADIR

### Iluminación
| Punto(s) | Estado | Cómo se añadiría |
|---|---|---|
| **GI en tiempo real**: real-time GI, SDFGI ≈ VXGI ≈ «Lumen-style» en Godot, rebote múltiple, sangrado de color | Parcial: SDFGI y SSIL solo en `laboratorios/lab_comparativa_bosque.gd`. En el juego, el ambiente es un cielo de dos colores (`presentacion/luz_zona_3d.gd`) | Se activa en el `Environment` (`sdfgi_enabled`, `ssil_enabled`). SSIL es lo barato y da el sangrado de color. Godot no tiene DDGI ni Lumen, pero SDFGI es su equivalente en tiempo real. |
| **GI precalculada**: baked GI, lightmaps, light probes, irradiance volumes | Falta | `LightmapGI` (genera también las sondas para lo que se mueve) o `VoxelGI`. **Obstáculo:** los niveles salen del generador; habría que hornear cada nivel después de generarlo, como paso del lote. |
| Evitar fugas de luz | Falta (no hace falta sin GI) | Si se activa SDFGI o VoxelGI, con muros gruesos y ajustando los sesgos de normal. Es técnica más que función. |
| Cielo físico, sol y cielo físicos | Falta: se usa `ProceduralSkyMaterial` | `PhysicalSkyMaterial` (Rayleigh y Mie). La cámara A casi no ve el cielo: sirve solo como fuente de ambiente. |
| HDRI de entorno | Falta | `PanoramaSkyMaterial` con un .hdr. El IBL ya existe (ver B). |
| Bent normals, oclusión del cielo | Falta | Con un shader propio. En un juego cenital y estilizado aporta poco. |
| Luces de área (rect, área, LTC) | Falta | Comprobar si Godot 4.7 trae `AreaLight3D`. Si no, se aproxima con omni o spot con `light_size`. |
| Perfiles IES, gobos, cookies, funciones de luz | Parcial: `light_projector` solo en `laboratorios/piloto_cueva/piloto_cueva_v3.gd` | Proyector de textura en spot y omni (el sol no lo admite). Un IES se convierte a textura de proyector. |
| Unidades físicas (lux, lúmenes, candela), temperatura en Kelvin | Falta | Ajuste del proyecto (`physical_light_units`) y `light_temperature`. **Coste:** hay que volver a afinar todas las zonas de `LuzZona3D` y `CicloDia3D`. No lo recomiendo. |
| **Técnicas:** iluminación motivada, tres puntos, contraluz (rim), relleno (bounce card) | Parcial: luces prácticas (braseros con `OmniLight3D`), rim en materiales, ambiente de dos colores = relleno | Herramienta: preset de «luz de relleno» y «contraluz» por zona en `LuzZona3D.ZONAS`, y una guía corta como la de VFX. |

### Sombras y oclusión
| Punto(s) | Estado | Cómo se añadiría |
|---|---|---|
| Mezcla de cascadas | Falta | `directional_shadow_blend_splits = true` en el sol. |
| PCSS, sombras suaves por tamaño de la luz | Parcial: `shadow_blur` en `luz_zona_3d.gd` | `light_angular_distance` en el sol y `light_size` en omni y spot. Es el PCSS de Godot. |
| Sombras de contacto, sombras en espacio de pantalla, sombras de cápsula | Parcial: manchas falsas bajo los personajes (`jugador/pj_3d.gd`, `escenas/titan_3d.gd`) | Godot 4 no trae sombras de contacto. Se pueden hacer con un `CompositorEffect` (ya hay infraestructura en `laboratorios/haz_gas/`). |
| **Sombras de nubes** (aparece en Sombras y en Atmósfera) | Falta | El sol no admite proyector. Se hace con un ruido que se desplaza en un uniform global (`RenderingServer.global_shader_parameter`, ya usado en `presentacion/ocluso_3d.gd`) o con un `Decal` grande. Para un bosque visto desde arriba aporta mucho. |
| AO precalculada | Parcial: depende de si los packs traen mapa de AO | Ranura `ao_texture` del material, u horneado en Blender. |
| HBAO+, GTAO, AO basada en horizonte | Falta (se usa el SSAO de Godot) | Solo con un `CompositorEffect` propio. El SSAO actual cumple, así que no merece la pena. |
| Oclusión especular, microsombreado | Falta como control | Con un shader propio. Poco valor. |

### Reflejos
| Punto(s) | Estado | Cómo se añadiría |
|---|---|---|
| SSR | Parcial: solo en `laboratorios/agua_efecto_referencia/laboratorio.gd` | `ssr_enabled` en el `Environment`. Hi-Z y SSR estocástico no se pueden elegir: Godot tiene un único SSR. |
| Cubemaps con proyección de caja o corrección de paralaje | Parcial: `ReflectionProbe` en `luz_zona_3d.gd` | `box_projection = true` en la sonda de la sala. |
| Reflejos planos | Falta | `SubViewport` con una cámara espejada (ya se usan muchos `SubViewport`). Cuesta una pasada más: solo para un estanque concreto. |
| Antialiasing especular | Falta | Ajuste del proyecto `screen_space_roughness_limiter`. |

### Materiales y superficies
| Punto(s) | Estado | Cómo se añadiría |
|---|---|---|
| Clear coat, anisotropía | Falta | Motor: `StandardMaterial3D`. |
| SSS, SSS en pantalla, piel | Falta | Motor (`subsurf_scatter`). Para el jabalí o las setas, poco más. |
| Sheen (terciopelo), iridiscencia de capa fina | Falta | Shader propio. |
| Mapas de normal de detalle, texturas de detalle | Falta | Ranura `detail_*` del material, o en los shaders de suelo. |
| Mapas de altura, POM | Parcial: `presentacion/elementos/norn/parametros.gd` | `heightmap_enabled` del material. |
| Mapas de curvatura | Falta | Hornearlos en Blender, como paso del pipeline (no es del motor). |
| Desplazamiento | Falta | `VERTEX` en el shader sobre una malla subdividida. |
| **Anti-tiling**: texture bombing, texturizado estocástico | Falta | Muestreo hexagonal en el shader del suelo. Es barato y útil en los suelos grandes del bosque. |
| Materiales por capas, mezcla por altura | Parcial: mezcla por color de vértice y triplanar en varios shaders | Función común de mezcla por altura en un `.gdshaderinc`. |
| **Envejecimiento**: desgaste de bordes, suciedad, máscaras de mugre | Parcial: musgo y erosión en algunos materiales | Máscara global por curvatura u oclusión en los materiales por familia (MS-318). |
| Acumulación de nieve | Falta | Mezcla en el shader según la normal Y. La demo no tiene nieve (fuego, agua, tierra). |

### Geometría y detalle
| Punto(s) | Estado | Cómo se añadiría |
|---|---|---|
| Rangos de visibilidad, transición de LOD con trama | Parcial: `visibility_range_fade_mode` en `presentacion/arte_bosque.gd` | Ponerlo en el vestido del generador. |
| HLOD | Falta | `visibility_parent` (HLOD nativo de Godot) agrupando el vestido por sala. |
| Impostores, impostores octaédricos, árboles impostores | Parcial: `fondo_imagenes` (imágenes de árboles lejanos, solo en DemoNovedades) | Un horneador propio de impostores octaédricos (`SubViewport` + shader). |
| Oclusión (culling) | Falta | `OccluderInstance3D` y `use_occlusion_culling`. Con la cámara cenital tapa poco: medir antes. |
| Streaming de mundo y de memoria | Parcial: carga en segundo plano (`nucleo/niveles.gd`, `escenas/arranque.gd` con `load_threaded_request`); la hierba por bloques alrededor de la jugadora | Trozos por sala con carga en hilo. |
| **Técnicas:** biselado, normales ponderadas, grupos de suavizado, detalle de silueta | Técnica de Blender | Preset en los scripts de Blender (`herramientas/rig/…`, preparadores de packs) que aplique *Weighted Normal* al importar. |

### Atmósfera y cielo
| Punto(s) | Estado | Cómo se añadiría |
|---|---|---|
| Perspectiva aérea, niebla de altura, niebla exponencial de altura | Falta: la niebla solo se usa en la cueva y en labs | `fog_aerial_perspective` y `fog_height` del `Environment`. |
| Nubes volumétricas | Falta | Raymarch en `CompositorEffect` (ya existe `haz_gas_raymarch`). Con la cámara cenital, casi no se verían: no recomendado. |
| Campo de estrellas, cielo de noche | Parcial: noche y luna en `presentacion/ciclo_dia_3d.gd` | Shader de cielo (`shader_type sky`, no existe ninguno). Con la cámara A no se ve. |
| Sistema de tiempo atmosférico, partículas de lluvia y nieve | Parcial: los estados de zona (tormenta, humedad, vendaval) en `mundo/estado_zona_3d.gd` y `mundo/microclima_3d.gd` | Partículas de lluvia ligadas a la «tormenta», y sombras de nubes ligadas al cielo. |
| Polvo, calima | Parcial: `FogVolume` en los pilotos de ruinas | Partículas de polvo en suspensión por zona. |
| Ondulación por calor | Falta o es parcial (estado «calor») | Shader de refracción de pantalla sobre la lava o el fuego. |

### Agua
| Punto(s) | Estado | Cómo se añadiría |
|---|---|---|
| Océano FFT, olas de Gerstner, olas de orilla | Falta | Shader propio. No hay mar en la demo: solo si aparece una costa. |
| Reflejos en el agua | Parcial: sonda de reflejos, SSR solo en un lab | SSR o reflejo plano en las salas con estanque. |
| Niebla bajo el agua | Falta, no aplica: la cámara nunca se sumerge | — |

### Vegetación y naturaleza
| Punto(s) | Estado | Cómo se añadiría |
|---|---|---|
| Pivot Painter (pivotes horneados para el viento) | Falta | Hornear pivotes en los colores de vértice o en UV2 desde Blender, y leerlos en el shader de viento de `Ocluso3D`. Encaja con «solo se mecen las copas». |
| Alpha-to-coverage | Parcial: `laboratorios/piloto_arte_entorno.gd` | `alpha_antialiasing_mode` en los materiales de hojas (va con el MSAA 4× que ya está activo). |
| Esculpido de terreno, capas de paisaje | Falta: el terreno va por casillas y alturas −1/0/+1/+2 (`mundo/terreno_3d.gd`) | Existe el plugin Terrain3D, pero choca con el diseño por casillas. No recomendado. |

### Posprocesado y cámara
| Punto(s) | Estado | Cómo se añadiría |
|---|---|---|
| Etalonaje con LUT, balance de blancos | Parcial: `adjustment_*` en algunos labs | `adjustment_color_correction` con una LUT 3D por zona: el «color script» del juego. |
| Autoexposición, exposición EV100, cámara física | Falta | `CameraAttributesPractical` o `Physical`. Con una cámara fija y luz afinada a mano no la recomiendo. |
| Exposición local | Falta | `CompositorEffect` propio. Coste alto. |
| Lens flare, flare anamórfico | Falta | Shader de pantalla. Choca con el estilo blando. |
| Desenfoque de movimiento, por objeto | Falta | Godot no lo trae. `CompositorEffect` con vectores de movimiento. |
| Aberración cromática | Parcial: solo en golpes (`presentacion/pulso_pantalla_3d.gd`) | Ya está como efecto puntual, que es lo que conviene. |
| Grano, distorsión de lente | Falta | Una línea en el shader de la viñeta (`presentacion/posproceso_3d.gd`). |
| Enfoque (sharpening) | Parcial: solo con FSR | Ajuste de nitidez de FSR o CAS en un `CompositorEffect`. |
| Cámara de cine, focal y tamaño de sensor | Falta | `CameraAttributesPhysical`. No aporta con la cámara A. |

### Antialiasing y escalado
| Punto(s) | Estado | Cómo se añadiría |
|---|---|---|
| FSR (y reproyección temporal, jitter y vectores de movimiento, que van dentro) | Parcial: `scaling_3d_mode` en `presentacion/prueba_test2.gd` | Ajuste del proyecto. Útil para MS-496 (la cueva no llega a 60 fps). |
| SMAA | Falta | Comprobar que Godot 4.7 ofrece SMAA en `screen_space_aa`. Si está, sustituye a FXAA. |
| TAA | Descartado a propósito (`posproceso_3d.gd`, línea 54: estela en el fuego y los hechizos) | Motor. Se mantiene descartado. |
| Resolución dinámica | Falta | Script que ajuste `scaling_3d_scale` según el tiempo de GPU (ya se mide en `nucleo/playlog_3d.gd`). |

### Animación y personajes
| Punto(s) | Estado | Cómo se añadiría |
|---|---|---|
| IK de pies, colocación de pies | Falta | `TwoBoneIK3D` (u otro modificador IK de la 4.7) con un rayo al suelo. Con el suelo por casillas casi plano, poco valor salvo en escalones. |
| IK de cuerpo entero, control rig | Parcial: modificadores propios (`jugador/brazo_libro_3d.gd`, `jugador/dedo_senala_3d.gd`, `jugador/mano_empuna_3d.gd`) e IK en `jugador/casteo_libro_3d.gd` | Ampliar con los modificadores de la 4.7. |
| Blend spaces, animación aditiva, root motion | Falta | `AnimationNodeBlendSpace2D`, `AnimationNodeAdd2` y `root_motion_track` en `jugador/arbol_anim_pj.gd`. |
| Motion warping | Falta | Script que corrige la posición durante un clip (por ejemplo, un golpe que encaja al enemigo). |
| Motion matching | Falta | Solo con un plugin. No compensa. |
| Ragdoll, animación física | Falta | `PhysicalBoneSimulator3D` con Jolt. Útil para las muertes de goblins. |
| Pelo y groom (no de hebras) | Falta | Cadenas de muelles como las de la capa. |
| Animación facial | Parcial: blend shapes en `jugador/pj_3d.gd` | Clips de morphs. |
| Sombreado de ojos | Falta | Shader propio. Estilo chibi: poco valor. |

### VFX y física
| Punto(s) | Estado | Cómo se añadiría |
|---|---|---|
| Colisión de partículas con el mundo | Falta | `GPUParticlesCollisionHeightField3D`, para chispas y lluvia. |
| Destrucción, fractura | Parcial: muros agrietados que se rompen (`objetos/muro_agrietado_3d.gd`) | Prefracturar en Blender (Cell Fracture) y soltar las piezas como `RigidBody3D` en Jolt. |
| Cuerpo blando | Falta | `SoftBody3D`. Para la baba o el limo, si hace falta. |
| Física de vehículos | Falta | `VehicleBody3D`. No aplica (no hay carros). |

### Gamefeel
| Punto(s) | Estado | Cómo se añadiría |
|---|---|---|
| Coyote time | Falta: no hay salto | Solo si hubiera salto o borde. Hoy no aplica. |
| Cancelar animaciones | Parcial: cancelar el conjuro (`jugador/jugador_3d.gd`, `cast_cancelado`) | Ventanas de cancelación por clip en `arbol_anim_pj.gd`. |
| Vibración del mando | Falta, aparcada a propósito (no hay mando todavía) | `Input.start_joy_vibration` cuando haya mando. |

### Audio
| Punto(s) | Estado | Cómo se añadiría |
|---|---|---|
| Zonas de reverberación | Falta | `Area3D` con `reverb_bus_enable` (cueva frente a bosque). Barato. |
| Música adaptativa | Falta | `AudioStreamInteractive` o `AudioStreamSynchronized` (capas por tensión). |
| Mezcla dinámica | Parcial: buses Mundo y Ocluido, limitador en Master (`nucleo/sfx_3d.gd`) | Bajar el ambiente cuando hay combate (sidechain o ducking por script). |
| Audio procedural | Falta | `AudioStreamGenerator`. |
| Efecto Doppler | Falta | `doppler_tracking` en la cámara y el reproductor. Para proyectiles que pasan cerca. |
| HRTF, reverb por convolución, ambisónicos | Falta | Solo con una extensión externa (Steam Audio para Godot). Ver C. |

### Construcción del mundo
| Punto(s) | Estado | Cómo se añadiría |
|---|---|---|
| World partition, streaming de mundo abierto | Falta: un nivel se carga entero | Trozos por sala con carga en hilo. La demo no lo necesita. |
| Capas de datos (data layers) | Parcial: lotes y recetas del generador | Capas por estado del mundo (antes y después de un evento) en el formato del mapa. |
| Herramientas de splines, generación de caminos | Falta: los caminos van por casillas (`mundo/caminos_3d.gd` es para la IA) | `Path3D` con extrusión para ríos o caminos decorativos fuera de la rejilla. |
| **Técnicas:** composición, líneas guía, jerarquía de valores, color script, legibilidad de silueta, referencia de escala | Técnica | Herramientas posibles: (1) captura en escala de grises por sala en el generador, para la jerarquía de valores (las mediciones de V ya existen en `docs/capturas/look_v1v2/MEDIDAS.txt`); (2) una tira de color por bioma desde `LuzZona3D.ZONAS`, que es el color script; (3) un render de siluetas en negro para la legibilidad. |

### Rendimiento
| Punto(s) | Estado | Cómo se añadiría |
|---|---|---|
| Caché de shaders, precompilación de PSO | Falta como paso del export | Godot 4.4+ compila con ubershaders para evitar tirones. El horneado de shaders al exportar (comprobar en 4.7) se activa en el preset de exportación. |
| Agrupar llamadas de dibujo | Parcial: MultiMesh y mallas fusionadas con `SurfaceTool` | Fusionar el vestido estático por sala desde el generador. |
| Sombreado de tasa variable (VRS) | Falta | `vrs_mode`. Depende de la GPU (la Intel UHD 620 no lo tiene): no recomendado. |

---

## B. YA PRESENTE

**Iluminación:**
- Sol direccional, omni y spot: `presentacion/luz_zona_3d.gd`, `escenas/cueva_terrafina_luz.gd`.
- Iluminación emisiva: `emission` en 133 archivos.
- Ciclo de día con luna: `presentacion/ciclo_dia_3d.gd`.
- IBL por el cielo procedural y la sonda de reflejos: `luz_zona_3d.gd`.
- Ambiente de dos colores por zona (equivale a SH o ambiente hemisférico): `luz_zona_3d.gd`.
- Muchas luces: Forward+ es clustered de serie. Clustered forward, clustered deferred y tiled son la misma idea, y Godot usa la clustered forward.
- Luces prácticas (braseros, hechizos) con `OmniLight3D`.

**Sombras y AO:**
- Mapas de sombra y cascadas (CSM) con desenfoque y opacidad: `luz_zona_3d.gd`.
- Sesgo y sesgo de pendiente: los del motor, por defecto.
- Sombras falsas bajo los personajes.
- SSAO: `presentacion/posproceso_3d.gd`.
- Copias reducidas que solo proyectan sombra: `presentacion/malla_reducida_3d.gd`.

**Reflejos y materiales:**
- Sonda de reflejos, Fresnel, brillos especulares y reflejos con brillo: PBR de Godot.
- PBR metálico y rugosidad con GGX: `StandardMaterial3D`.
- Retroiluminación de hojas, translucidez y vegetación a dos caras: `laboratorios/bosque_follaje.gdshader`, `presentacion/fab_ue/bk_follaje.gdshader`.
- Transmisión y refracción: `presentacion/agua_render_3d.gd`.
- Albedo, normales y rugosidad: los packs y `presentacion/ocluso_3d.gd`.
- Triplanar (41 archivos) y mezcla por color de vértice.
- Texturas tileables, atlas y trim sheets de los packs (LostCave, Stylescape).
- Materiales procedurales con ruido.
- Decals con el nodo `Decal`: `presentacion/vfx_kit_3d.gd`, `objetos/puente_barro_3d.gd`. Los «deferred decals» de Unreal son, en Godot, decals clustered: mismo resultado.
- Mesh decals: quads de charcos y manchas.
- Suelo mojado y charcos (estado «mojado» del suelo), musgo.

**Geometría:**
- LOD automático de malla al importar (motor) y su uso propio: `malla_reducida_3d.gd`.
- Simplificación de mallas con meshoptimizer: `generate_lods`.
- Billboards: tarjetas de hierba en `presentacion/hierba_3d.gd`.
- Instancing con MultiMesh, y bloques jerárquicos de hierba alrededor de la jugadora, que equivalen a «hierarchical instanced meshes».
- Frustum culling por bloque.
- Mipmapping (motor).
- Kit modular y kitbashing: la cabaña del guardabosques, `escenas/pueblo_modular.gd`.

**Atmósfera:**
- Niebla volumétrica de froxels (en Godot son lo mismo): `escenas/cueva_terrafina_luz.gd`.
- `FogVolume`, rayos de luz por la niebla volumétrica y el haz de `FuegoToy`.
- Sistema de viento: `Ocluso3D.VIENTO_DIR`, `presentacion/acabado_bosque/brisa.gd`, `mundo/microclima_3d.gd`.
- Cúpula de cielo: Sky.

**Agua:**
- Simulación de aguas someras: `mundo/agua_sim_3d.gd`.
- Refracción y color según profundidad: `presentacion/agua_render_3d.gd`.
- Espuma y flow map de dos fases: `agua_render_3d.gd`.
- Ondas: `presentacion/agua_ondas_3d.gd`.
- Cáusticas: `presentacion/lecho_rio_3d.gd`.
- Superficies mojadas.

**Vegetación:**
- Viento en los vértices (troncos quietos, copas que se mecen): `Ocluso3D`.
- Instancing de hierba y cobertura del suelo: `hierba_3d.gd`.
- Interacción con la hierba: `hierba_3d.gd` y `mundo/mundo_3d.gd`.
- Dispersión procedural de rocas y restos, y reglas por bioma: el generador de mapas con su «vestido», sus recetas y sus lotes.
- Assets hundidos en el suelo para que se integren con el terreno.

**Posprocesado:**
- Render HDR (Forward+).
- Tonemap Filmic; ACES y AgX probados y descartados con medidas: `posproceso_3d.gd`, líneas 31-35.
- Bloom (glow).
- DOF del diorama con bokeh: `presentacion/acabado_bosque/diorama.gd`.
- Tilt-shift: `presentacion/tilt_shift_3d.gd`.
- Viñeta: `posproceso_3d.gd`.
- Temblor de cámara: `presentacion/sensacion_3d.gd`.

**Antialiasing:** MSAA 4× y FXAA (`posproceso_3d.gd`).

**Animación:**
- Esqueletos.
- Retargeting: `jugador/clips_familia.gd`, flujo Mixamo y Kimodo.
- Máquina de estados y mezcla de animaciones: `jugador/arbol_anim_pj.gd`.
- Animación procedural y movimiento secundario.
- Tela de la capa con cadenas de muelles propias: `jugador/capa_muelles_3d.gd`.
- Blend shapes: `jugador/pj_3d.gd`.

**VFX y física:**
- Partículas por GPU (142 archivos) y por CPU.
- VFX propio tipo Niagara: `VfxKit3D`, `FuegoToy`, `presentacion/vfx_estado_3d.gd`.
- Flipbooks.
- Partículas suaves: `proximity_fade` en `presentacion/vfx/toy/reeboo_hit_spark/vfx_particle.gdshaderinc`.
- Simulación de fluidos (agua) y de gas o humo: `laboratorios/haz_gas/haz_gas_solver.gd`, `presentacion/vfx/toy/haz_gas_juego.gd`.
- Cuerpos rígidos con Jolt.
- Restos, polvo, efectos de impacto y efectos de pantalla: `presentacion/pulso_pantalla_3d.gd`.

**Gamefeel (casi completo):** todo está en `presentacion/sensacion_3d.gd`, `jugador/jugador_3d.gd` y `magia/lanzador_3d.gd`.
- Hitstop compartido.
- Temblor de pantalla.
- Cámara suavizada y adelantada hacia donde se va y se apunta.
- Búfer de entrada de 0,15 s y búfer de recarga.
- Aceleración y frenada.
- Curvas de suavizado con Tween.
- Estirón del proyectil (squash and stretch).
- Anticipación: avisos de ataque, `enemigos/aviso_ataque_3d.gd`.
- Continuación del movimiento: la capa.

**Audio:**
- Audio espacial con `AudioStreamPlayer3D`.
- Oclusión y obstrucción, con el bus «Ocluido» y paso bajo: `nucleo/sfx_3d.gd`.
- Paisajes sonoros de ambiente: `Sfx3D.ambiente`.
- Pasos por superficie.

**Mundo:**
- PCG: el generador de mapas.
- Instancias de nivel: escenas `.tscn` y lugares únicos.

**Técnicas ya apoyadas por herramientas:**
- Vestido de escenario y atrezo: el vestido del generador.
- Narrativa ambiental: los lugares únicos hechos a mano.
- Composición: la cámara A fija.
- Legibilidad: la guía de VFX y `tablero_referencias.html`.

**Rendimiento:**
- Presupuesto por fotograma y perfilado de GPU: `nucleo/playlog_3d.gd`, `herramientas/medir_rendimiento.gd`, tiempo de render medido del viewport.
- Reducción de overdraw: `Ocluso3D` usa trama en vez de transparencia.

---

## C. NO SE PUEDE AÑADIR (sin reescribir el renderizador de Godot o sin extensiones de terceros)

| Punto(s) | Qué lo bloquea |
|---|---|
| **Todo el trazado de rayos y de caminos**: RT por hardware, ray queries, BVH, TLAS/BLAS, RTGI, reflejos, sombras, translucidez y cáusticas RT, path tracing, AO por RT (RTAO), reflejos híbridos con RT de respaldo | El renderizador Forward+ de Godot 4.7 no hace trazado de rayos. Habría que escribir el renderizador sobre `RenderingDevice`. |
| Denoising: SVGF, temporal, estilo NRD | Solo tienen sentido con trazado de rayos. |
| Importance sampling | Es interno del motor (filtrado del cielo). No se controla. |
| Muestreo con ruido azul | Esto **sí** se puede usar en shaders propios (`piloto_cueva_v4.gd` ya usa Poisson). Lo que no se puede es aplicarlo dentro del motor. |
| DDGI, radiance cache, surfel GI, Lumen | No existen en Godot. Sus equivalentes son SDFGI, VoxelGI y LightmapGI (en A). |
| ReSTIR, iluminación estocástica tipo MegaLights, many-light sampling | Muestreo estocástico de luces con trazado de rayos: no existe. Para muchas luces ya está el clustered (en B). |
| Sombras de campo de distancia, AO de campo de distancia | Godot no expone un SDF de la escena para eso (el de SDFGI es interno). |
| Shadow maps virtuales | No existen en Godot. Las cascadas cumplen. |
| Geometría virtual tipo Nanite, meshlets, cluster culling, renderizado dirigido por la GPU, indirect draw, bindless | Arquitectura interna del motor. No se exponen. |
| Teselación por hardware, microdesplazamiento | Godot 4 no tiene etapa de teselación. La alternativa es una malla subdividida con desplazamiento (en A). |
| Texturizado virtual, virtual texturing en tiempo real, streaming de texturas | Godot 4.7 no lo trae. |
| TSR | Es de Unreal. Los equivalentes en Godot son FSR 2 y TAA. |
| DLSS, XeSS, generación de fotogramas | No van en el núcleo de Godot. Solo con extensiones de terceros (riesgo de mantenimiento y licencia). |
| Async compute, render graph | Internos del motor (`RenderingDevice` ya ordena las pasadas). No se controlan desde el juego. |
| HRTF, reverb por convolución, ambisónicos | No los trae el audio de Godot. Solo con Steam Audio como extensión externa. |
| Hebras de pelo (strand hair) | Sin soporte en el motor ni en el estilo del juego. |

---

## Equivalencias agrupadas (cada nombre está contado arriba)

- GI en tiempo real = SDFGI ≈ VXGI ≈ «Lumen-style» en Godot. Lightmaps ≈ baked GI ≈ light probes ≈ irradiance volumes (todo es `LightmapGI`).
- Clustered forward ≈ clustered deferred ≈ tiled lighting: Godot usa clustered forward.
- Niebla volumétrica = niebla de froxels. God rays = light shafts = rayos crepusculares.
- Sombras de nubes aparece en Sombras y en Atmósfera: es una sola cosa.
- Deferred decals ≈ decals (clustered en Godot). Mesh decals es técnica de arte.
- Texture bombing ≈ anti-tiling ≈ texturizado estocástico.
- Tonemap: ACES, curva filmic y AgX son tres opciones del mismo selector.
- LUTs ≈ etalonaje. EV100 ≈ cámara física ≈ apertura, obturador e ISO.
- Reproyección temporal, jitter y vectores de movimiento son piezas internas de TAA, FSR 2 y TSR.
- Lens flare ≈ flare anamórfico. Bloom ≈ glow.
- SSR estocástico y Hi-Z SSR son variantes del mismo SSR.
- Impostores ≈ impostores octaédricos ≈ árboles impostores. Billboards es lo mismo, en simple.
- World partition ≈ streaming de mundo abierto.
- Subsurface scattering ≈ SSS en pantalla (el de Godot es en pantalla) ≈ sombreado de piel.

## Lo que recomiendo, por valor para ESTA demo (cámara A, estilo blando, Intel UHD 620 como mínimo)

1. **Sombras de nubes** en el bosque (uniform global y ruido). Barato, y muy visible desde arriba.
2. **Anti-tiling en los suelos grandes** (muestreo hexagonal). Quita la repetición del bosque y la cueva.
3. **Niebla de altura y perspectiva aérea**, y **SSIL**. Profundidad y sangrado de color sin hornear nada (medir el coste en la cueva, MS-496).
4. **Zonas de reverberación** (cueva frente a bosque) y **música adaptativa por capas**.
5. **LUT por bioma** (color script) y **captura en escala de grises por sala** (jerarquía de valores) como herramientas de revisión.
6. **Ragdoll** de goblins con Jolt y **colisión de partículas** para chispas y lluvia.

## Coste y mejora proyectada de cada punto del bloque A (añadido el 17/12)

**Son estimaciones, no medidas.**
- **Trabajo:** XS = menos de 1 h · S = medio día · M = 1-2 días · L = 3-5 días · XL = más de una semana.
- **GPU:** coste por fotograma estimado en la Intel UHD 620. «Ahorra» = mejora el rendimiento.
- **Mejora:** de 0 a 5, para esta demo con la cámara A y el estilo blando.
- **Veredicto:** Sí = hacerlo · Luego = cuando haya hueco · No = no compensa.

| Cat. | Punto | Trabajo | GPU | Mejora | Veredicto |
|---|---|---|---|---|---|
| Luz | SSIL (sangrado de color) | S | Medio | 3 | Luego (medir en la cueva) |
| Luz | SDFGI | S + afinar | Alto | 3 | No en la UHD 620 |
| Luz | LightmapGI horneado por nivel | L | Nulo | 4 | Luego (choca con la luz que cambia con la magia) |
| Luz | VoxelGI | M | Alto | 3 | No |
| Luz | Cielo físico | S | Nulo | 1 | No |
| Luz | HDRI de ambiente | S | Nulo | 1 | No |
| Luz | Bent normals | L | Bajo | 1 | No |
| Luz | Luces de área | S-M | Medio | 2 | Luego |
| Luz | Cookies e IES (proyector) | S | Bajo | 3 | Sí (rejas, ventanas, hojas en la cueva) |
| Luz | Unidades físicas y Kelvin | L | Nulo | 1 | No |
| Luz | Presets de relleno y contraluz por zona | S | Bajo | 3 | Sí |
| Sombras | Mezcla de cascadas | XS | Bajo | 2 | Sí |
| Sombras | Sombras blandas tipo PCSS | XS | Medio | 2 | Sí |
| Sombras | Sombras de contacto (Compositor) | L | Medio | 2 | No (ya hay manchas falsas) |
| Sombras | **Sombras de nubes** | S-M | Bajo | 4 | **Sí** |
| Sombras | AO horneada en los packs | M | Nulo | 2 | Luego |
| Sombras | GTAO o HBAO | XL | Medio | 1 | No |
| Sombras | Oclusión especular | M | Bajo | 1 | No |
| Reflejos | SSR en salas con agua | S | Medio-alto | 2 | Luego |
| Reflejos | Proyección de caja en la sonda | XS | Nulo | 2 | Sí |
| Reflejos | Reflejos planos | M | Alto | 3 | Luego (solo en un estanque de lucimiento) |
| Reflejos | Limitador de rugosidad | XS | Bajo | 1 | Sí (gratis) |
| Material | Clear coat, anisotropía | S | Bajo | 1 | No |
| Material | SSS (setas, hojas, cera) | S | Medio | 2 | Luego |
| Material | Sheen, iridiscencia (cristales) | M | Bajo | 2 | Luego |
| Material | Normales de detalle | S | Bajo | 2 | Luego |
| Material | POM en losas | S | Medio | 2 | Luego |
| Material | Mapas de curvatura (Blender) | M | Nulo | 2 | Luego (hace falta para el desgaste) |
| Material | Desplazamiento | M | Bajo | 1 | No |
| Material | **Anti-tiling en los suelos** | S-M | Bajo | 4 | **Sí** |
| Material | Mezcla por altura | M | Bajo | 3 | Sí |
| Material | Desgaste por curvatura | M | Bajo | 2 | Luego |
| Material | Nieve | S-M | Bajo | 1 | No (no hay nieve en la demo) |
| Geometría | Rangos de visibilidad en el vestido | S | Ahorra | 3 | Sí |
| Geometría | HLOD (`visibility_parent`) | M | Ahorra | 2 | Luego |
| Geometría | Impostores octaédricos | L | Ahorra | 2 | Luego |
| Geometría | Culling por oclusión | S | CPU | 1 | Medir antes |
| Geometría | Streaming por salas | L | Ahorra | 1 | No para la demo |
| Geometría | Normales ponderadas al importar | S | Nulo | 2 | Sí |
| Atmósfera | **Niebla de altura y perspectiva aérea** | XS-S | Bajo | 4 | **Sí** |
| Atmósfera | Nubes volumétricas | XL | Alto | 1 | No |
| Atmósfera | Estrellas | S | Nulo | 0 | No |
| Atmósfera | Lluvia ligada a la tormenta | M | Medio | 3 | Luego |
| Atmósfera | Polvo en suspensión | S | Bajo | 3 | Sí |
| Atmósfera | Ondulación por calor (lava) | S-M | Medio | 2 | Luego |
| Agua | Gerstner o FFT | M-L | Bajo | 0 | No (no hay costa) |
| Vegetación | Pivot Painter | M-L | Nulo | 3 | Luego |
| Vegetación | Alpha-to-coverage en hojas | XS | Bajo | 3 | Sí |
| Vegetación | Terrain3D | XL | — | Negativa | No |
| Posproceso | **LUT por bioma** | S-M | Nulo | 4 | **Sí** |
| Posproceso | Autoexposición | S | Bajo | 1 | No |
| Posproceso | Exposición local | XL | Medio | 1 | No |
| Posproceso | Lens flare | M | Bajo | 0 | No (choca con el estilo) |
| Posproceso | Desenfoque de movimiento | L | Medio | 1 | No |
| Posproceso | Grano y distorsión | XS | Nulo | 1 | Luego |
| Posproceso | Enfoque CAS | S | Bajo | 2 | Solo si se usa FSR |
| Posproceso | Cámara física | S | Nulo | 0 | No |
| AA | FSR de serie | S | Ahorra | 4 (rendimiento) | Sí, medir la estela de las partículas |
| AA | SMAA (si la 4.7 lo trae) | XS | Bajo | 2 | Sí |
| AA | Resolución dinámica | M | Ahorra | 3 | Luego |
| Animación | IK de pies | M | Bajo | 1 | No (suelo casi plano) |
| Animación | IK de cuerpo entero | L | Bajo | 2 | Luego |
| Animación | Blend spaces | M | Nulo | 3 | Sí |
| Animación | Animación aditiva | M | Nulo | 3 | Sí |
| Animación | Root motion | M | Nulo | 2 | Luego (riesgo con el control actual) |
| Animación | Motion warping (golpes que encajan) | M | Nulo | 3 | Luego |
| Animación | Motion matching | XL | — | 1 | No |
| Animación | **Ragdoll de goblins** | M-L | Bajo | 4 | **Sí** |
| Animación | Pelo con muelles (como la capa) | S-M | Bajo | 2 | Luego |
| Animación | Clips faciales con morphs | M + arte | Nulo | 2 | Luego |
| Animación | Shader de ojos | M | Bajo | 1 | No |
| VFX | Colisión de partículas | S | Bajo-medio | 3 | Sí |
| VFX | Fractura prefracturada | M | Medio | 4 | Sí |
| VFX | SoftBody (baba) | M | Medio | 1 | No |
| Gamefeel | Cancelación por clip | M | Nulo | 3 | Sí |
| Gamefeel | Vibración | S | Nulo | 0 | Cuando haya mando |
| Audio | **Zonas de reverberación** | S | Bajo | 4 | **Sí** |
| Audio | **Música adaptativa por capas** | M + música | Bajo | 4 | **Sí** (bloquea: hace falta la música en capas) |
| Audio | Ducking ambiente/combate | S | Nulo | 3 | Sí |
| Audio | Audio procedural | M | Bajo | 1 | No |
| Audio | Doppler | XS | Nulo | 1 | Luego |
| Mundo | Streaming de mundo abierto | XL | Ahorra | 1 | No para la demo |
| Mundo | Capas de datos (antes y después de un evento) | M | Nulo | 3 | Luego |
| Mundo | Splines para ríos y caminos | M | Nulo | 3 | Luego |
| Mundo | Captura en grises por sala | S | Nulo | 3 | Sí |
| Mundo | Tira de color por bioma | S | Nulo | 3 | Sí |
| Mundo | Render de siluetas | S | Nulo | 2 | Luego |
| Rendimiento | Horneado de shaders al exportar | S | — | 3 (sin tirones) | Sí, antes de la build |
| Rendimiento | Fusionar el vestido estático | M | Ahorra | 3 | Luego |
| Rendimiento | VRS | M | — | 0 | No |

**Lo mejor por mejora/coste (Sí con trabajo XS-S):** niebla de altura · mezcla de cascadas · PCSS · proyección de caja · alpha-to-coverage · SMAA · zonas de reverberación · ducking · polvo · presets de relleno · captura en grises y tira de color. Juntos caben en unos 2-3 días.

**Lo que más mejora (4) con trabajo M o más:** sombras de nubes · anti-tiling · LUT por bioma · ragdoll · fractura · música por capas · LightmapGI.

**Lo que NO recomiendo:**
- Unidades físicas: obliga a reafinar toda la luz.
- Autoexposición.
- Nubes volumétricas y cielo de estrellas: la cámara no los ve.
- Motion matching.
- VRS.
- Terrain3D: rompe el diseño por casillas.
