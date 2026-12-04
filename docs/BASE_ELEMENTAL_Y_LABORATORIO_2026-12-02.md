# Base elemental integrada y laboratorio visual

2 de diciembre de 2026. Continuación del ensayo aprobado por Pablo. [Galería de las once estaciones](BASE_ELEMENTAL_Y_LABORATORIO_2026-12-02.html).

## Abrir

Doble clic en `E:\magic-symbols\LAB_ELEMENTOS.cmd`, o desde CMD:

```bat
cd /d E:\magic-symbols
LAB_ELEMENTOS.cmd
```

Desde Godot: `laboratorios/LabElementosIntegrados.tscn`, F6. El laboratorio anterior también tiene un botón de acceso. El lanzador separa sus datos de usuario de la partida normal; sus controles no escriben una partida de campaña.

La primera pestaña contiene cinco comparaciones: agua, vapor, nube, chorro y conjunto. La izquierda conserva la presentación anterior, incluidos los materiales anteriores del vapor; la derecha emplea los módulos promovidos. Las trayectorias de gotas y las órdenes sobre las simulaciones son compartidas. CPU del controlador, CPU de la cola y GPU se muestran por separado.

La segunda pestaña contiene seis estaciones interactivas: condensación/baba, líquidos por capas, sólidos fusionados, selector de jefe/destinos, chorro instalado y vapor recuperable real. La última usa `AguaSim3D` y `VaporMaterial`, permite evaporar, condensar, aplicar viento y restaurar el estado. Las primeras estaciones de materiales muestran cantidades y recetas de ensayo; no son una simulación térmica.

## Qué está conectado al juego

| Pieza | Conexión |
|---|---|
| Agua base | `PruebaTest2._montar_agua_fisica` usa `BaseElementos.crear_agua`. Mantiene proveedores, paleta, refracción, hielo, cauce, ondas, topes y configuración de pantano |
| Gotas y chorros | `_asegurar_gotas_agua` usa la nueva subclase de `AguaMetaballs3D`. Conserva `chorro`, `chorro_fisico`, `salpicadura`, `detener`, el emisor `GPUParticles3D`, `caida`, `caudal` y la señal `salpico`. La malla 3D recibe profundidad del mundo |
| Vapor de hoja | `ArteEntorno3D.vapor_emisor` aplica contacto suave a una copia del material. Mantiene duración, posición, tamaño, emisión continua y retorno |
| Vapor procedural | `HumoRegla.montar` aplica el shader suave únicamente a instancias de vapor; conserva la caché original. La combinación reduce opacidad de ambas capas |
| Vapor recuperable | `ReaccionesAgua3D` crea vapor por el volumen realmente retirado del agua. Las emisiones próximas comparten campo. Frío devuelve únicamente el volumen aceptado por `AguaSim3D`; viento cambia el transporte |
| Guardado | `EstadoZona3D` añade la clave opcional `vapores`: posición, campo, bloqueos, viento, inyección, pérdida y recuperación. Los archivos antiguos sin esa clave cargan sin nubes de vapor |

La base nueva se activa de serie en estas entradas. No se han sustituido indiscriminadamente otros laboratorios o llamadas directas a `AguaRender3D.new()` de herramientas antiguas. La nube de **veneno** conserva su lógica y representación propias: no se le aplica el volumen de vapor, para no ampliar accidentalmente su zona de daño.

## Módulos utilizables para contenido nuevo

| Módulo | Uso y alcance |
|---|---|
| `objetos/reactor_elemental_3d.gd` | Componente colocable con `spell_reacts`, `on_spell_hit`, señal `cambio`, inventario y `a_dic/desde_dic`. Modos condensación, baba y capas; colisión del tapón separada del receptor de hechizos y comprobación de ocupación antes de solidificar |
| `nucleo/materiales/inventario_elemental.gd` | Agua/vapor/condensado y baba/sólido/escombro; conservación, límite del receptor y conversiones idempotentes. Receta provisional de baba: 4 → 3 sólido + 1 vapor |
| `nucleo/materiales/liquidos_estratificados.gd` | Conserva identidad y cantidad, ordena por densidad y extrae desde la superficie. Agua, aceite y salmuera son datos de demostración; no se han añadido al catálogo de campaña |
| `presentacion/elementos/solidos_greedy.gd` | Fusiona caras expuestas coplanares del mismo material y produce colisión estática de esa malla. En el bloque del taller: 45 cubos, 540 triángulos de cubos → 20 de superficie fusionada |
| `enemigos/selector_contextual.gd` | Evaluación determinista por distancia, objetivo mojado, historial y recargas estrictas. Espera si no hay ataque legal |
| `enemigos/muestreador_destinos.gd` | Candidatos deterministas con consultas inyectadas de proyección al suelo/navegación y espacio libre. Devuelve vacío si ningún destino cumple |

Estas piezas están implementadas y se ejercitan en el taller; **no se han colocado nuevos puzles ni cambiado los ataques del jefe de campaña**. El reactor ofrece serialización para quien lo coloque, pero aún no se registra automáticamente en el catálogo de piezas ni en el guardado de objetos de un nivel. El muestreador del taller usa suelo y obstáculos de demostración; al conectarlo a un jefe deben proporcionarse las consultas reales de navegación y cápsula.

## Calidad, reutilización y presupuesto

Configuración común: `nucleo/calidad_elementos.gd`. Se puede elegir en la cabecera del laboratorio o al arrancar con `-- calidad-elementos=bajo` (también `medio` y `alto`). Ejemplo: `LAB_ELEMENTOS.cmd -- calidad-elementos=medio`.

| Perfil | Subdivisión de orilla | Trabajos máximos/fotograma | Presupuesto orientativo | Muestras de gas | Chorro | Partículas visuales por gestor |
|---|---:|---:|---:|---:|---:|---:|
| Alto | 3 | 3 | 2,2 ms | 16 | 10 Hz | 128 |
| Medio | 2 | 2 | 1,4 ms | 12 | 7 Hz | 96 |
| Bajo | 1 | 1 | 0,9 ms | 8 | 4 Hz | 64 |

Los perfiles modifican presentación. No cambian cantidades, daño ni las celdas del campo físico de vapor (12³). La referencia A/B de superficie mantiene sus trayectorias y extracción a 10 Hz para comparar formas; la estación «Chorro instalado» sí prueba el componente con el cupo/frecuencia del perfil.

`PresupuestoElementos` centraliza trabajos de geometría, deduplica dueño/clave, envejece prioridades y cancela trabajos al salir de escena. El límite temporal es **orientativo**: cada extracción es indivisible y puede superar por sí sola el presupuesto. La simulación y el render del gas siguen sus propios pasos; la cola no representa toda la CPU del sistema.

`FondoMallas` reutiliza nodos y `ArrayMesh`. El agua intercambia dos texturas, omite subidas sin cambios, conserva triangulación cuando solo cambia la altura y no crea parches para regiones secas. La superficie anterior permanece como respaldo mientras llegan los parches. Las paredes cuantizan su altura a 0,02 unidades para evitar reconstruir por diferencias imperceptibles. Las normales de orilla usan la derivada analítica del campo. Los shaders promovidos son archivos con includes; no se parchea su código en ejecución.

Para comparar con la presentación anterior puede arrancarse el juego con `-- elementos-anteriores`. Es un interruptor de **presentación**: el vapor recuperable y su guardado continúan siendo reglas del mundo.

## Validación y límites

- Pruebas nuevas `prueba_base_elementos` y `prueba_laboratorio_elementos_integrados`: 36 + 21 comprobaciones. Cubren conservación, capacidad, ocupación, serialización, restauración de `EstadoZona`, recargas, destinos rechazados, derivada del campo, regiones parciales, reutilización, cancelación y contratos de los emisores.
- Regresiones: agua/vapor completo, su escena, Norn PoC, laboratorio Norn, humo por regla, agua/hechizos y partida entera. Revisar tanto la salida como errores de script/shader: un contador de fallos a cero no basta por sí solo.
- Arranque real de `PruebaBosque01_v01.tscn`: 180 fotogramas, salida 0, sin errores de script. Logs y capturas técnicas en `output/integracion_elementos_2026-12-02/`.
- Capturas reales de once estaciones en `docs/capturas/elementos_integrados_2026-12-02/`; se comprueban con Vulkan/Forward+ y con Compatibility/OpenGL.

Las orillas y superficies de gotas siguen consumiendo CPU en GDScript. La cola limita cuánto trabajo se inicia, pero no garantiza mantener una tasa de fotogramas ni convierte la versión completa en una optimización general. Cambios rápidos de cobertura pueden mostrar retraso hasta completar sus parches. El campo de vapor es un volumen local finito; no es una simulación de gas de todo el mapa, ni una solución de presión o temperatura. Sus bloqueos consultan alturas del terreno y reciben cambios de casilla; no voxeliza arbitrariamente cada modelo decorativo. El selector y las capas necesitan diseño de contenido antes de incorporarse a la campaña.

La referencia conceptual sigue siendo Norn `main`, commit `e057f26b961dcdab327f138689d92c53608f4272`, ya revisado en los documentos anteriores. La implementación es propia para Godot; no se importan shaders, texturas o meshes de Unity. No se realiza commit ni push.
