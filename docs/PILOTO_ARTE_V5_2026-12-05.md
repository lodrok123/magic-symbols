# Piloto de arte V5 con relieve continuo

5 de diciembre de 2026. Esta revisión se centra en los dos puntos señalados por Pablo: la planitud del suelo y la falta de relieve dentro de los planos elevados. Conserva la dirección de Tiny Glade y Kena y toma la V4 como base de materiales, bosque y ruinas.

[Comparar V4 y V5 en 16 vistas](capturas/piloto_arte_v5_2026-12-05/index.html). Las dos primeras muestran la loma del claro y el terreno de la terraza desde A4.

## Abrir

`tools/probar_piloto_arte.cmd` abre ahora la V5. El argumento `v4` abre la versión anterior; siguen disponibles `v3`, `v2` y `v1`.

Escena: `laboratorios/piloto_v5/PilotoArteV5.tscn`. Ctrl + F1 muestra la base sin vestir; Ctrl + 1 a 7 visita los rincones. Ins y Supr mantienen los controles de cámara.

## Suelo del bosque y del claro

El suelo pasa de montículos circulares aislados a una superficie continua con lomas elípticas, vaguadas y variación a varias escalas. Los caminos discurren por las zonas bajas y tienen hombros más elevados. Hay puntos de alrededor de 2 u de relieve en la zona baja, con una forma suave y sin meseta central.

Una retícula de 181 × 181 muestras define la altura. La geometría está subdividida aproximadamente cada 0,38 u y se divide en parches para permitir el descarte fuera de cámara. Las normales y la variación de material responden a la pendiente real. La cubierta recibe sombras del bosque y la arquitectura; los taludes y los muros conservan sus volúmenes de sombra.

Árboles, rocas, plantas y losas se apoyan sobre este perfil. La madera caída y la hojarasca se inclinan con el suelo; las raíces adaptan su recorrido a la superficie. La hierba dinámica conserva viento, pisado y estados del juego.

![Loma del claro en V5](capturas/piloto_arte_v5_2026-12-05/15_loma_claro_v5.png)

## Superficies elevadas

La terraza tiene su propio relieve: un lomo hacia el norte, hombros elevados a los lados, ondulaciones menores y un cuenco suave alrededor del recinto ritual. En sus zonas más altas hay alrededor de 1,5 u adicionales sobre el nivel original de la terraza.

La coronación y los apoyos del muro siguen las alturas locales. Las losas se inclinan con la pendiente y los muros del castro se adaptan al terreno bajo sus piezas. Tres afloramientos parcialmente enterrados refuerzan el volumen de los hombros laterales.

La hierba se siembra también sobre la terraza, usando tanto la altura del nivel como la del perfil continuo. El acceso desde la escalera y la entrada del santuario mantienen transiciones suaves y espacio para caminar.

![Relieve de la terraza en V5](capturas/piloto_arte_v5_2026-12-05/16_loma_terraza_v5.png)

## Integración con el juego

La malla y los pies utilizan las mismas muestras y la misma interpolación triangular. La superficie de render lleva un margen vertical de 0,004 u para evitar interferencias con la base. El perfil del terreno se mantiene independiente de los bloques que se levantan durante el juego.

Se añade un perfil de relieve opcional a `Terreno3D`. El apoyo de los enemigos y la altura de impacto de los proyectiles lo consultan cuando está activo. Los rebotes siguen la normal de la ladera. Sin perfil se conserva el comportamiento anterior. Al desactivar o descargar V5, se retira su perfil; una prueba carga después V4 y comprueba su altura y lanzamiento originales.

El aspecto y los recursos de los hechizos se conservan. Los cambios de integración se limitan a su contacto y rebote sobre la nueva superficie.

## Agua y comprobaciones

El perfil excluye las casillas de agua y puente y se desvanece antes de la ribera. La nueva cubierta deja libre la franja inmediata a la orilla. Los materiales, el lecho, el sol original y la simulación del río conservan sus recursos y parámetros.

Las comprobaciones de escena incluyen la correspondencia entre malla y física en puntos interiores de los triángulos, el relieve de ambos niveles, el recorrido completo hasta el santuario, el apoyo de los pies sobre dos lomas, los estados del suelo, las colisiones, las teclas y la conservación del agua. Se añade una prueba de integración con enemigos, proyectiles y regreso a V4.

Resultado: **103 comprobaciones de escena y 18 de integración, todas sin fallos**. El control de color del agua obtiene diferencias medias RGB de **[-0,9; 3,0; 1,7]** y **[4,3; 6,5; 4,6]** sobre 255; ambas zonas cumplen el límite de 8 por canal.

La coincidencia de geometría y apoyo se comprueba en 616 puntos interiores de triángulos, con un error máximo de 0,004 u, correspondiente al margen de la cubierta. La prueba de integración verifica también que una flecha horizontal se detiene contra la loma y que su rebote sigue la normal de la ladera.

Registros y capturas:

- [Manifiesto de capturas y medida del agua](capturas/piloto_arte_v5_2026-12-05/capturas.json).
- [Comprobaciones de escena](../output/piloto_v5_validacion_final.log).
- [Integración y compatibilidad](../output/piloto_arte_v5_2026-12-05/compatibilidad.json).
- [Medición de rendimiento](../output/piloto_arte_v5_2026-12-05/rendimiento.json).

Los ejecutores conservan los avisos de recursos y RIDs al cerrar Godot que ya aparecían en V3 y V4. Estos avisos de cierre no se presentan como resueltos.

## Rendimiento

Medición estática en RTX 3070, Forward+, Vulkan, 1920 × 1080, sin VSync ni límite de fps y con el combate detenido. Son 180 fotogramas por vista después del asentamiento.

| Vista | Mediana | p95 |
|---|---:|---:|
| Entrada | 14,80 ms | 15,79 ms |
| Bifurcación | 16,20 ms | 16,93 ms |
| Puente | 15,55 ms | 16,20 ms |
| Escalera | 10,46 ms | 12,03 ms |
| Santuario | 9,98 ms | 11,72 ms |
| Casa de castro | 14,41 ms | 15,06 ms |
| Claro del brasero | 13,29 ms | 14,21 ms |

Las medianas quedan dentro del presupuesto de 16,7 ms; el p95 de la bifurcación lo supera ligeramente. La V5 añade coste respecto a V4 y no se presenta como una mejora de rendimiento. Esta medición no garantiza 60 fps constantes durante el combate.

## Alcance y archivos

La V5 hereda el vestido de la V4; sus archivos de arte no se sustituyen. El nuevo terreno sigue compuesto para este mapa y para la cámara A4. No se aplica automáticamente al resto de niveles ni al generador.

- `laboratorios/piloto_v5/piloto_arte_v5.gd`: campo de alturas, mallas, apoyo de piezas y adaptación de terrazas.
- `laboratorios/piloto_v5/v5_hierba.gd`: apoyo de la hierba en los distintos niveles.
- `mundo/terreno_3d.gd`: consulta opcional del perfil continuo.
- `enemigos/combate_3d.gd`: apoyo y movimiento sobre el perfil activo.
- `magia/hechizo_vivo.gd`: impactos y rebotes contra las laderas.
- `herramientas/captura_piloto_arte_v5.gd`, `prueba_relieve_v5.gd`, `medir_piloto_arte_v5.gd` y `galeria_piloto_v5.py`: comprobación y revisión visual.
