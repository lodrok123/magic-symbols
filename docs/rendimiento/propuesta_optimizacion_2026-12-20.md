# Propuesta de optimización sin tocar el aspecto (20/12/2026)

Pablo, 20/12: «Revisa el rendimiento en general, mira a ver qué arreglos podríamos hacer sin afectar [al aspecto]. Busca técnicas aplicables para optimizarlo».

## En una frase

La media va bien (el objetivo de 60 fps se cumple en la ruta). Lo que se nota son los **tirones**: fotogramas sueltos de 30 ms a más de 1 s, casi siempre la primera vez que pasa algo (compilar un material) o al crear muchos nodos de golpe (cada hechizo). Todas las técnicas de abajo, salvo las del apartado 6, dejan el juego exactamente igual de aspecto.

## De dónde salen los datos

- **13/12**, medida buena con la máquina libre (`docs/rendimiento/rendimiento_2026-12-13.md`): GPU de 2,7 a 6,8 ms de media en los seis niveles de la ruta; los tirones del agua ya se quitaron después (MS-586, MS-587).
- **20/12 de madrugada**, perfiles del combate del Xigantón (tarjetas «Tirones que quedan al lanzar» y «Combate del Xigantón»). El vapor (5,4 → 1,0 ms por nube) ya está arreglado y con commit (8b55895fa).
- **20/12 por la tarde**, `medir_tirones.gd` en los siete niveles de la ruta (`output/tirones/ruta_2026-12-20/`). **Aviso:** mientras medía, otras sesiones tenían abiertos de 2 a 8 Godot a la vez y la GPU estaba al 100 % con 6,4 de 8 GB ocupados. Las cifras de GPU de esa tarde no valen (la cabaña sale con 600 ms de GPU, el Canouro con 100 ms de mediana). Sí valen las que se repiten en todos los niveles, porque son de CPU y de compilación:
  - **Primera vez que se apunta** en cada nivel: 25 a 40 materiales compilados en ese fotograma (52 a 70 ms).
  - **Apuntar, cada vez**: 7 a 15 ms de CPU solo en la llamada (46 nodos nuevos).
  - **Primer lanzamiento en el Bosque 01**: un fotograma de 3,6 s (22 materiales y 139 ms de scripts). En la cueva, al entrar en la arena del Xigantón, tres fotogramas de 1,0 a 1,3 s (14 a 19 materiales). Ninguno de los dos se explica por los scripts ni por la GPU: es compilación más algo que se carga en ese momento.

## Lo que propongo, por orden

| # | Problema | Técnica | Qué se gana | Aspecto | Coste |
|---|---|---|---|---|---|
| 1 | La primera vez de cada efecto compila sus materiales en pleno juego | Ampliar el «Preparando efectos…» de la carga | Quita los tirones de 50 ms a 3,6 s de la primera vez | Igual | Bajo |
| 2 | Cada hechizo crea de golpe unos 130 nodos (apuntar, fuego, estela, impacto) | Reutilizar nodos (piscina) y estela con MultiMesh | El fotograma de cada hechizo pasaría de 25–50 ms a unos 11 ms | Igual | Medio |
| 3 | La cueva tiene 4.318 materiales distintos para 4.732 mallas | Uniformes por instancia en el desvanecido de Ocluso3D | Menos CPU de render y menos materiales que compilar en la cueva y los bosques | Igual | Medio |
| 4 | Los enemigos de otras salas siguen pensando y con física | Dormirlos fuera de pantalla o lejos de la jugadora | 0,3–0,7 ms de media y picos de 2–17 ms en combate | Igual | Bajo |
| 5 | Paradas al andar por un sitio concreto (arena del Xigantón, casilla 19,106 de la cueva, Bosque 02) | Cargar en segundo plano antes de llegar | Quita paradas de 0,3 a 1,3 s | Igual | Medio (hay que encontrar qué se carga) |
| 6 | GPU (hoy no hace falta: hay margen) | Ajustar sombras, luces y dibujo lejano | 1 a 2 ms en los bosques | **Hay que mirarlo** | Bajo |

### 1. Compilar todo detrás del velo de carga

Desde Godot 4.4 el motor precompila al cargar los «pipelines» (la versión de cada material para cada uso), pero **solo los de lo que ve durante la carga**. Lo que nace después (un efecto, el aro de apuntar, las raíces del jefe) se compila la primera vez que sale, y eso es el tirón. La documentación de Godot recomienda que todo lo que vaya a usarse aparezca al menos un fotograma durante la carga.

Ya tenemos el velo «Preparando efectos…» (`prueba_test2._precalentar`, que llama a `vfx_estado.precalentar`) y `Lanzador3D._precalentar_apuntado`. Falta meter ahí lo que hoy se compila tarde:

- el aro y el libro de apuntar, la carga de fuego (`FuegoToy`), la estela y los impactos de cada elemento;
- las raíces del Xigantón y la quema de enredaderas (8 a 10 materiales la primera vez);
- el vapor;
- cualquier material de la arena del jefe, si el nivel lo tiene.

La herramienta ya cuenta los materiales compilados en cada fotograma (columna `pipes` de `medir_tirones.gd`). El arreglo está bien hecho cuando la columna da 0 fuera de la carga. Una prueba puede comprobarlo en cada nivel.

Otro aviso de la documentación: si dos vistas usan distinto MSAA, el motor solo recuerda uno y vuelve a compilar al cambiar. Conviene revisar los subviewports (libro, retratos).

### 2. Reutilizar los nodos de cada hechizo (piscina)

Lo medido el 20/12 en cada lanzamiento:

- **Apuntar** crea 46 nodos cada vez (7 a 15 ms).
- **La carga de fuego** se construye dos veces (`FuegoToy._ready` y `empezar_carga`). Montar un `FuegoToy` cuesta de 19 a 100 ms la primera vez.
- **La estela** crea 64 `MeshInstance3D` (las bocanadas). Las motas ya van con MultiMesh.
- **El impacto** crea 19 nodos, y `hechizo_vivo.gd` gasta 18 ms en el fotograma del choque.

La técnica es la de siempre en juegos: crear esas piezas **una vez** (al cargar, detrás del velo) y, en vez de borrarlas, esconderlas y devolverlas a una reserva para el siguiente hechizo. Las bocanadas de la estela pueden ir en un MultiMesh, como las motas: un solo nodo y una sola llamada de dibujo para las 64. El hechizo se ve igual; solo cambia quién crea los nodos y cuándo.

### 3. Un solo material para las piezas que se desvanecen

`ocluso_3d.gd` (`convertir_nodo`) copia el material de cada pieza para poder desvanecerla por separado. Por eso la cueva tiene 4.318 materiales distintos para 4.732 mallas. Con materiales distintos, Godot no puede juntar piezas iguales en una sola llamada de dibujo (lo hace solo cuando comparten malla y material), y cada copia es un material más que preparar.

Godot tiene **uniformes por instancia** (`instance uniform` en el shader y `set_instance_shader_parameter` en el nodo): un valor distinto por pieza con el material compartido. El desvanecido pasaría a ser uno de esos valores. Se ve igual. Hay que comprobar que todos los materiales que convierte Ocluso3D son shaders nuestros (los `StandardMaterial3D` necesitan pasar a shader). Antes de hacerlo, conviene medir cuánto ahorra en la cueva con `contar_materiales_nivel.gd`.

### 4. Dormir a los enemigos lejanos

En la arena del Xigantón, los cuatro gatopedros de otras salas seguían con su física durante el combate: 0,3 a 0,7 ms por fotograma, con picos de 2 a 17 ms. Además, `Combate3D._animar` cuesta unos 3 ms por enemigo (MS-549). Godot trae `VisibleOnScreenEnabler3D`, que apaga el proceso de un nodo mientras no sale en cámara. También vale apagarlo a más de N casillas de la jugadora. Con la cámara fija, «fuera de pantalla» es fácil de saber. Ya hay `_en_pantalla()` en `combate_3d.gd` (18/12: no disparan fuera de pantalla).

En los bucles calientes de GDScript (animar enemigos, campos de gas, agua), poner tipos a todas las variables hace que el motor use instrucciones más rápidas. La mayor parte del código ya los lleva; vale la pena repasar `_animar`.

### 5. Cargar antes de llegar

Hay paradas de 0,3 a 1,3 s andando que no son de scripts ni de GPU:

- la entrada de la arena del Xigantón (casillas 71–79, 8 de TerrafinaC, hoy);
- la casilla 19,106 de la cueva (414 ms, 18/12);
- picos de unos 300 ms repetidos en el Bosque 02 (hoy, con la máquina cargada: hay que repetirla).

Lo normal es que algo se cargue de disco en ese momento: un sonido, una textura, una escena. La técnica es pedirlo antes en segundo plano (`ResourceLoader.load_threaded_request`) y recogerlo cuando haga falta. Primero hay que encontrar qué es, con `perfil_picos.gd` y la máquina libre.

### 6. GPU: lo que sí se podría notar (no hace falta hoy)

El 13/12 la GPU iba sobrada (como mucho 8 ms de 16,7). Si algún día hace falta margen, estas son las técnicas, y cada una se debe mirar en pantalla:

- **Sombra del sol** (0,8–1,2 ms en los bosques). Con la cámara fija desde arriba se ve poca profundidad. Ajustar la distancia máxima de la sombra a lo que ve la cámara y usar 2 cortes en vez de 4 suele dar lo mismo en pantalla, pero hay que comprobarlo.
- **Luces puntuales** (60 en la cueva). Con «Distance Fade», las lejanas se apagan suavemente y dejan de costar.
- **Dibujo lejano** ya hecho para los árboles (modo Rápido). Se puede extender por rangos de visibilidad al decorado por lotes, que es lo que más cuesta en los bosques (1,6–3,2 ms).
- **Oclusión** (`OccluderInstance3D`) en la cueva, para no dibujar lo que tapan los muros. Con la cámara desde arriba se gana menos que en primera persona. Hay que medirlo.

### Lo que no propongo

- **Reducir mallas.** Está decidido que no: los triángulos no pesan.
- **FSR o bajar la resolución.** Medido el 17/12: no ayuda, porque las sombras son el 45 % del coste.
- **Quitar SSAO, MSAA o glow.** Cambian el aspecto y la GPU no lo necesita.

## Siguiente paso

Recomiendo el **1** (compilar todo detrás del velo): es barato, no cambia nada visible y quita los tirones más grandes. Después, el **2** (piscina de nodos de los hechizos), que es el tirón que más se repite jugando. Antes de cada arreglo y después, conviene medir con la máquina libre (ningún otro Godot abierto).

## Cómo repetir las medidas

- Tirones de un nivel: `godot --path . --resolution 1600x900 -s res://herramientas/medir_tirones.gd -- escena=res://escenas/<Escena>.tscn paradas=12 salida=output/tirones/<x>.json`
- La ruta entera: el script de esta tarde recorre TerrafinaC, Bosque01C, PruebaBosqueProto02, PruebaMonteSumicio, PruebaBosqueCabana, PruebaPtCanouroJefe y PruebaRuinas01 (unos 30 minutos).
- Coste medio por nivel: `tools\medir_rendimiento_demo.cmd`.

## Fuentes

- Godot: [Reducing stutter from shader (pipeline) compilations](https://docs.godotengine.org/en/stable/tutorials/performance/pipeline_compilations.html)
- Godot: [Optimizing 3D performance](https://docs.godotengine.org/en/stable/tutorials/performance/optimizing_3d_performance.html) (instanciado automático, MultiMesh, rangos de visibilidad, oclusión)
- Godot: [3D lights and shadows](https://docs.godotengine.org/en/stable/tutorials/3d/lights_and_shadows.html) (cortes de la sombra, distancia, Distance Fade)
- Godot: [Background loading](https://docs.godotengine.org/en/stable/tutorials/io/background_loading.html)
- Godot: [Static typing in GDScript](https://docs.godotengine.org/en/stable/tutorials/scripting/gdscript/static_typing.html)
