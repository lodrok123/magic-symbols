# Química y reacciones de TOTK · Lectura del RomFS local

14 de diciembre de 2026 · [Plan de Magic Symbols](PLAN_REACTIVIDAD_2026-12-14.md) · [Procedimiento](FLUJO_REACTIVIDAD_2026-12-14.md) · [Estudio anterior](R_MENOS_1_TOTK_2026-12-14.md)

**Decisión de diseño.** Empezar por combinar material, capacidad, estado de instancia y consecuencia de mundo. La muestra más clara es el árbol. Su perfil químico no describe por sí solo el resultado de talarlo. Otro componente referencia el tronco y el tocón. Una reacción puede cambiar qué objetos existen, qué rutas dejan libres y qué recursos quedan, además de producir un efecto visible.

### Evidencia y límites

La fuente primaria es el árbol extraído en `Descargas/Games`. Se abre en lectura. El paquete original queda fuera del análisis. La revisión de los datos locales prevalece sobre la muestra de fichas públicas para esta copia. No se asigna una versión del programa por el nombre del archivo. Aquí se estudian configuraciones y relaciones de recursos. No se ejecutó TOTK, no se descompiló código y no se presume la prioridad en tiempo de ejecución de dos directivas en conflicto.

Se distinguen tres niveles. **Leído** significa que existe un valor o un vínculo concreto. **Inferido** significa que varias referencias permiten plantear una explicación. **Propuesto** identifica un comportamiento propio para Magic Symbols que todavía necesita ensayos. Los nombres de campos son localizadores técnicos, no equivalencias físicas universales.

## 1. Qué hay detrás de las carpetas

El directorio Chemical contiene 16 recursos de elementos. El catálogo está distribuido. Hay perfiles en archivos de actores, definiciones comunes en ResidentCommon y parámetros ambientales y tablas de respuesta en Bootup. Contar solo archivos sueltos omitiría buena parte de la química. Contar cada copia de un perfil dentro de un paquete inflaría la variedad real.

El [lector de auditoría](../herramientas/auditoria_romfs.py) descomprime con la biblioteca local Zstandard y los diccionarios de ZsDic. Recorre [contenedores SARC](https://nintendo-formats.com/libs/sead/sarc.html) y lee el subconjunto de [BYML](https://nintendo-formats.com/libs/common/byaml.html) que aparece en las configuraciones estudiadas. No necesita instalar módulos ni extraer los paquetes como archivos permanentes. Conserva recuentos, etiquetas técnicas, ejemplos y errores. El código no interpreta filtros de ejecución de los grafos AINB, mallas, bancos de sonido ni el programa de Nintendo.

**Cómo seguir un objeto.** Abrir su paquete, localizar el ActorParam del mismo nombre, recorrer la cadena de padres y consultar por separado las referencias química, física, reacción y percepción. La aproximación usa el valor más próximo al hijo para cada clave en Components. Una referencia local a un perfil conduce a una lista de objetos y de ahí al material. Contar esa lista antes de deducir cuántas partes distintas hay. Un mismo material puede aparecer varias veces. Las referencias faltantes se contabilizan aparte. El algoritmo describe resolución documental y no sustituye al cargador del juego.

## 2. El estímulo y el material responden a preguntas distintas

### Elementos y entorno

| Evidencia local | Qué permite distinguir | Traslado propuesto |
|---|---|---|
| chemi_fire y lava declaran el mismo tipo Fire y niveles distintos | Familia e intensidad pueden variar por separado | Dos aportes térmicos del mismo sello con distinto coste o duración. Probar sobre seco, mojado y hielo |
| Dos fuentes de luz de pirámide declaran aplicación direccional y tamaños diferentes | La dirección y la extensión pueden parametrizarse | Un glifo de línea recorre un tramo. Un círculo aplica sobre una superficie. Ambos consultan la misma transición del receptor |
| DefaultElectrifyAir y DefaultElectrifyWater se enlazan desde posiciones distintas de la configuración mundial y ambos declaran ElectricWater | El nombre del tipo por sí solo no informa del medio de origen | Conservar el contexto de la descarga. Distinguir red conectada, suelo marcado y actor afectado |
| El mundo declara factores específicos de deshielo y combustión reforzada | Hay parámetros de ajuste ambiental adicionales | Variar el coste de fundir sin eliminar la regla local que impide fundir y evaporar en el mismo impacto |

Los tamaños se dejan en unidades del formato. Un cero no es evidencia de alcance nulo. Hay recursos parciales que omiten el tipo o el nivel. No convertir ausencia en un cero ni en una capacidad universal.

### Materiales y contraejemplos

- **Madera.** En Obj_RaftWood_A_01 el material base incluye productos asociados a fuego y aire cálido. La variante enlaza al padre y habilita una excepción de ignición por rayo. El perfil seleccionado marca prevención de consumo y conserva una petición de retirada por quemado. La convivencia de ambos campos deja abierta su prioridad. Para nuestro puente, distinguir aceptar calor, arder, contagiar por contacto y consumirse. La garantía de cruce debe quedar en la pieza de progresión.
- **Piedra.** El perfil inspeccionado del hidrante incluye un valor de tiempo de ignición aunque el indicador de combustión esté desactivado. Un valor numérico existente no basta para habilitar una transición. Probar que una placa de piedra sin contenido no emite vapor por compartir material con el cuenco.
- **Hielo.** DgnObj_IceBlock remite a un material que declara hielo y conducción, con humectabilidad 0,1 frente a 1 en la madera inspeccionada. No deducir que cualquier superficie congelada conduzca en cualquier contexto. [Terreno3D](../mundo/terreno_3d.gd#L954) tiene reglas propias para agua bajo puente. Mantenerlas y ensayar un bloque conductor explícito en una rama de laboratorio.
- **Árbol en pie.** El material StandingTree es muy escueto. Incluye una marca de sonda y un nombre. La tala se entiende mejor siguiendo otros componentes. Introducir campos ausentes como si se hubieran leído sería incorrecto.

## 3. Cuatro recorridos entre componentes

### A. Árbol → tronco y tocón

**Leído.** Obj_TreeBroadleaf_A_L hereda de Obj_LumberedTreeBase. El padre aporta la referencia química StandingTree. La configuración de tala de la variante referencia dos actores distintos, el tronco y el tocón. El tronco tiene su propia definición de tala con una lista vacía. El tocón enlaza un perfil específico de tocón. No se puede deducir del enlace qué golpes inician la transición, si los dos resultados aparecen siempre o qué conserva el guardado.

**En el proyecto.** [Reactivo3D](../objetos/objetos_3d.gd#L147) separa árbol sacudible y congelable de tronco inflamable. [TroncoPuente3D](../objetos/tronco_puente_3d.gd) resuelve una caída dirigida. Preservar el cruce dirigido. Probar otro árbol opcional con una identidad raíz y dos salidas identificables. El tocón recuerda la tala. El tronco puede activar una placa. Al recargar, las dos piezas deben corresponder al mismo cambio, con una sola cosecha. Si el destino está ocupado, mantener el árbol hasta disponer de destino o elegir un apoyo alternativo válido.

### B. Balsa → material, excepción y flotación

**Leído.** El recorrido hasta Obj_RaftWood_A_01 reúne tres niveles de definición de actor. La variante de perfil químico referencia a otra configuración. El material también tiene su propio padre. La física sigue un controlador aparte. Esto muestra dos herencias que conviene inspeccionar por separado.

**Prueba propia.** Comparar tronco libre, pasarela crítica y objeto decorativo con la misma madera. Ante calor, cada uno debe indicar si cambia, si detiene el proyectil y si puede desaparecer. Un tronco en contacto con agua puede mojar su parte inferior sin apagar un punto seco superior únicamente si la división en partes cambia una decisión visible. Probar primero la versión de una sola parte.

### C. Rueda hidráulica → movimiento y señales

**Leído.** DgnObj_Small_WaterWheel_A_01 deriva de SpurGearSmall y SpurGear. En esa cadena aparecen física, reacción, lógica y emisión perceptiva. No se resolvió una referencia química en sus tres nodos. Es un contraejemplo a exigir química en cada pieza mecánica. No se deduce el cálculo de par del nombre de la rueda.

**En el proyecto.** [Molino3D](../objetos/molino_3d.gd#L669) y [Sistema de poleas](../objetos/mecanismos/sistema_poleas.gd) ya disponen de magnitudes propias. Alimentar el mecanismo con giro transmitido. Dejar que el bucle del eje siga el giro visible. Una rueda libre debe poder sonar sin abrir la puerta. Medir paradas a mitad de carga, inversión y liberación de atasco.

### D. Ocho dispositivos → un perfil común

Se siguió la referencia de hidrante, ventilador, globo, estabilizador, carro, rueda pequeña, batería y bloque flotante. En los ocho se leyó SpObj_DefaultStone, un objeto y **59 claves directas iguales con valores iguales**. El [estudio público previo](R_MENOS_1_TOTK_2026-12-14.md) describía SimpleStone y 60 claves. En la copia local falta IsExternalNotFollow respecto a aquel conjunto. Se verificaron los nombres de las claves entre fuentes y la igualdad interna en cada muestra. No se sabe si la diferencia corresponde a versión, normalización u otra causa. El número de campos no constituye un requisito para nuestro catálogo.

**Consecuencia.** Compartir un perfil no debe compartir contenido ni reloj. [Cuenco y surtidor](../objetos/objetos_3d.gd) ya comparten dos papeles con distinta emisión. Además, el surtidor no figura en la tabla de materiales por tipo revisada, aunque sí aparece entre los papeles. El validador debe distinguir una pieza deliberadamente regida por capacidad de una referencia de material mal escrita.

## 4. Reacción audiovisual, percepción y jugabilidad

El paquete de arranque examinado contiene 292 entradas. Las 66 de Reaction se distribuyen en 33 tablas, 21 tipos, 8 limitadores y 4 configuraciones. Estas últimas incluyen configuración general, impacto, colisión y agua. **No son 66 recetas químicas.**

- El recurso de impacto contiene 56 condiciones. Hay 52 filas con tipo de respuesta y cuatro con desactivación explícita. Los campos que intervienen varían entre filas. No inferir del orden almacenado una prioridad efectiva, ni equiparar ausencia de señal con ausencia de daño.
- La configuración de colisiones distingue capas y subcapas e incluye arrastre, rodadura y aterrizaje. El agua distingue entrada, salida, flotación, movimiento y giro. La reacción de entrada referencia sonido y efecto por separado. Su tabla de efecto hereda de una base acuática asociada a un limitador.
- El limitador de sonido de agua declara máximo 8 y filtrado por distancia y orientación. Esto afecta a una categoría de presentación. No prueba un límite de ocho cuerpos ni ocho cambios del agua.
- En Perception se distinguen modificadores para oído y vista. Ambos tienen 0,7 en la entrada de niebla. Las curvas de lluvia tienen distinta estructura. Aparecen ajustes separados para alerta y descubrimiento entre árboles y para altura y ángulo en hierba. No se midió la fórmula ni se verificó si el vapor de un cuenco usa las reglas de niebla.

**Aplicación a Magic Symbols.** Publicar una transición confirmada con identidad, posición, causa, intensidad y medio. Un observador puede reaccionar al hecho aunque el volumen del usuario sea cero. Los efectos y sonidos se agrupan por zona y causa con [PresupuestoElementos](../presentacion/elementos/presupuesto_elementos.gd) para trabajo visual y con los canales de audio existentes para sonido. El cambio jugable no se descarta al agotar esas cuotas. En [Combate3D](../enemigos/combate_3d.gd#L3321) separar visión confirmada y pista de oído. Probar una pérdida de visión con ruido de caída detrás de la nube. El arquero fijo conserva puesto y el perseguidor solo conoce la procedencia del ruido.

## 5. Censo reproducible de paquetes y referencias

[Informe local agregado](../output/auditoria_zelda_avanzada/romfs_informe.json) · [Lector](../herramientas/auditoria_romfs.py)

Se abrieron 15.049 de 15.049 paquetes de Pack/Actor. No quedaron errores de lectura en la selección de recursos analizada. El recuento incluye plantillas, objetos lejanos y variantes. No equivale al número de entidades simultáneas, objetos únicos del mundo o recompensas posibles. Se leyeron también 1.137 archivos BGYML sueltos en siete carpetas (1.005 Component, 76 Phive, 27 GameParameter, 16 Chemical, 6 WorldMgr, 6 Ecosystem y 1 Perception). De los 1.005 de Component, 948 son de programación de IA. Los 13.157 archivos comprimidos sueltos de Phive quedan fuera del recuento BYML. Los 30 recursos Phive de reacción inspeccionados son de respuesta corporal y animación, una familia distinta de las tablas de arranque.

| Medición | Resultado | Interpretación |
|---|---:|---|
| Actores con cadena de al menos dos definiciones | 7.377 | Profundidad máxima observada de siete definiciones, contando la inicial. FarActorTemplate se resolvió en ResidentCommon |
| Claves distintas de componentes con referencia o valor activo | 158 | Son claves de configuración, no clases ni scripts distintos |
| PhysicsRef / ReactionRef / ChemicalRef | 14.567 / 3.587 / 3.337 | Conjuntos solapados. Hay 2.862 con las tres referencias y 10.513 con física sin las otras dos |
| Referencia química heredada del actor padre | 1.674 | Aproximadamente la mitad de las químicas detectadas. Una búsqueda limitada al hijo las habría omitido |
| Perfil químico local / compartido fuera del paquete | 2.448 / 889 | Las 889 referencias externas apuntan al perfil común de NPC |
| Rutas de perfil elegidas por actores | 294 | Frente a 297 rutas distintas almacenadas dentro de los paquetes de actores. Las bases también se empaquetan |
| Rutas locales de materiales / elementos | 143 / 41 | Deduplicadas por ruta dentro de los paquetes de actores. Excluyen los recursos comunes y archivos sueltos. No sumar sin deduplicar entre orígenes |
| PerceptionEmitterRef / PerceptionReceiverRef | 2.856 / 1.350 | Emitir y percibir son capacidades independientes |
| Actores con referencia a tala | 252 | En las listas directas hay 65 con dos destinos, dos con uno y 185 sin destinos directos |
| Entradas con referencia a emisor químico / molino de viento | 6 / 8 | Dos familias especializadas. No miden todas las fuentes de elementos ni todas las ruedas |

**Controles del recuento.** Se repitió la exploración incorporando el paquete común y luego los vínculos de botín. El total de actores, la composición de referencias y los perfiles se mantuvieron en las dos últimas pasadas. No se hallaron bytes diferentes bajo una misma ruta en las cuatro familias deduplicadas dentro de paquetes de actores. Los perfiles químicos con lista de objetos ausente se siguieron hasta el primer padre que la declarara. No se mezclaron listas de padres e hijos. Se respetó la lista explícitamente vacía.

| Entradas en la lista de objetos del perfil | Antes de seguir el padre del perfil | Tras seguirlo |
|---|---:|---:|
| Sin entradas visibles | 189 | 151 |
| Una | 3.136 | 3.174 |
| Dos | 2 | 2 |
| Tres | 10 | 10 |

De los 151 casos sin entradas, hay 148 con campo ausente y tres con lista vacía. No declarar a esos actores inertes. Una lista puede omitir valores por defecto. Los recuentos de campos, propiedades y materiales en el JSON se refieren a los valores directos salvo las claves que indican resolución efectiva.

**Tres pruebas de que una parte no equivale a un material.** DgnObj_ElectricCable configura dos cuerpos distintos del mismo material. Enemy_Golem_Junior asocia cuerpo y brazos a tres entradas de piedra. SpObj_ElectricBoxGenerator es el único de los doce con dos materiales distintos en las entradas examinadas. Ambos declaran conducción, pero las marcas de prevención y magnetismo difieren. Estos casos justifican una parte si importa dónde se produjo el contacto. La cifra de doce no mide todas las articulaciones, colisiones o piezas físicas del juego.

### Capacidades, productos y estados terminales

Entre las 143 rutas locales de material, 26 declaran padre. Contando únicamente marcas verdaderas escritas en cada recurso, 65 declaran combustión, 35 consumo por fuego, 37 conducción y 20 posibilidad de congelación. En 33 aparecen juntas combustión y consumo. En 32 aparece combustión sin consumo explícitamente activo. En 36 aparecen conducción y producto de electrificación, en 11 hay producto sin conducción explícitamente activa y en uno ocurre lo contrario. La ausencia de una marca escrita no prueba que sea falsa en ejecución.

**Qué importa para Magic Symbols.** Rellenar una tabla de productos no debe dar permiso automático para activar la reacción. Nombrar una pieza tampoco basta para identificar su material. El actor WoodBall_Golf de esta muestra referencia piedra. La fuente de verdad debe poder inspeccionarse al apuntar o en el laboratorio.

## 6. Transformar objetos según la causa

Se siguió DropRef del actor a su componente, de ahí a sus tablas y en ejemplos seleccionados hasta los actores de salida. De 890 referencias se localizaron 880 con motivos en tablas directas, incluyendo filas con motivo omitido. Diez no contienen lista directa. No se reconstruyó la lógica de selección aleatoria, las decisiones de IA ni todas las condiciones heredadas. Se cuenta cada motivo una vez por actor. Pueden coincidir varios en una sola pieza.

| Causa declarada | Actores con ese motivo en tabla directa |
|---|---:|
| Consumido por fuego | 170 |
| Congelado | 79 |
| Derribado | 43 |
| Lluvia | 9 |
| Electricidad | 7 |
| Hervido | 1 |
| Fuego reforzado | 1 |

**Casos trazados.** Item_Fruit_A referencia una salida asada por consumo. Item_FishGet_A referencia destinos distintos al consumirse o congelarse. Item_Enemy_16 enlaza una salida por frío, otra por combustión y su propio identificador por electricidad. Esto exige distinguir una referencia a sí mismo de una orden de procesar infinitamente la misma transición. En el árbol hay además tablas de botín, independientes de los destinos de tala. Los vínculos son evidencia de posibilidades configuradas, no garantía de entrega.

**Comparación local.** [reactivos_mapa.tsv](../nucleo/datos/reactivos_mapa.tsv) ya diferencia colmena con fuego o viento y telaraña con hielo. [Reactivo3D](../objetos/objetos_3d.gd#L936) consulta botín al recoger la pieza helada. Hay una protección ante mochila llena. El bucle agrega cada elemento de una lista antes de marcar la pieza recogida. La fila actual de seda entrega un único producto. Antes de permitir recetas con dos productos hay que probar si puede admitirse el primero y rechazarse el segundo, dejando el primero duplicable al reintentar. Es un riesgo identificado por lectura, no una duplicación observada en campaña.

**Decisión.** Un solo resultado confirmado por instancia y causa. Separar consumo del mundo, objetos resultantes y entrega al inventario. Si la mochila solo acepta parte de una recompensa múltiple, conservar el resto pendiente o reservar el lote completo. Fijar una política antes de generalizar. La [carbonización](../objetos/objetos_3d.gd#L1067) ya distingue progreso visual de consumo. Usar esa separación como punto de partida.

## 7. Fuentes continuas y lectura del viento

Un emisor de frío examinado referencia como padre el perfil de otro emisor y añade una marca de hielo y opciones de intervalo. En otras variantes cambian las marcas de emisión de alarma y condición fija. No se puede inferir la cadencia efectiva de un intervalo a cero. La referencia de una rueda de viento de campo incluye orientación, velocidad de giro y relación entre potencia y velocidad de animación. Otras definiciones de molino están vacías. La ausencia de valores requiere comprobar los valores por defecto antes de interpretar el aparato.

Para Magic Symbols, la misma corriente debe poder orientar hojas, empujar una nube y alimentar una rueda compatible. Cada receptor filtra amplitud y duración. [Campo de gas](../mundo/campo_gas_3d.gd) conserva concentración y pérdidas y [VaporMaterial](../mundo/vapor_material_3d.gd) escribe un vector al recibir viento. Comprobar si el impulso persiste demasiado después de cesar la ráfaga. El indicador de hojas debe mostrar el viento local allí donde está la nube. Girar la cámara o reducir efectos no puede cambiar la dirección del mundo.

## 8. Repetir y verificar

Con Python 3.12 y la biblioteca Zstandard local, ejecutar desde la raíz en PowerShell. Las variables son opcionales si se conservan las ubicaciones utilizadas aquí. El lector imprime JSON agregado y no actualiza la campaña.

```powershell
$env:TOTK_ROMFS = "$HOME\Downloads\Games"
$env:ZSTD_DLL = "C:\Program Files\Git\mingw64\bin\libzstd.dll"
$python = "$HOME\.cache\codex-runtimes\codex-primary-runtime\dependencies\python\python.exe"
& $python -X utf8 -B herramientas/auditoria_romfs.py > "$env:TEMP\romfs_informe.json"
if ($LASTEXITCODE -ne 0) { throw "No se completó el censo" }
$r = Get-Content "$env:TEMP\romfs_informe.json" -Raw -Encoding utf8 | ConvertFrom-Json
$r.counts
$r.errors
$r.unresolved
$r.effective_parts
```

Antes de comparar otra revisión comprobar que los paquetes abiertos coinciden con los detectados, que no hay errores por archivo y que suman las categorías de composición y de partes. Revisar por separado los errores de los grupos de archivos sueltos en extra, las referencias fuera de paquete, las variantes de una misma ruta y los cambios de distribución. Repetir la muestra de ocho dispositivos. No fijar sus números como constantes jugables.
