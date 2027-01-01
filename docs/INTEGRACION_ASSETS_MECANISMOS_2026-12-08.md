# Conjuntos mecánicos con los assets existentes · 8/12/2026

> **HISTÓRICO (27/12/2026).** Documento de su fecha: describe el proyecto como era entonces y puede contradecir lo de hoy. Lo que vale está en `docs/DECISIONES_VIGENTES.md` y en el código. Se conserva porque queda algo suyo sin cerrar o sin recoger en otro sitio.

Encargo de Pablo, tras revisar el banco: «bien. Ahora intégralo con los assets
creados». Se actualizan las tres escenas reutilizables y el mismo laboratorio:
**`laboratorios/LabConjuntosMecanicos.tscn`**. El comando de apertura no cambia.

![Circuito integrado, con agua dentro del canal y del recipiente](../output/integracion_assets_mecanismos_2026-12-08/06_agua_llenando.png)

## Modelos montados

| Asset existente | Integración |
|---|---|
| `arte/meshy/trampas/piezas/pilar_guia.glb` | Pilares del bastidor y apoyos del depósito; escala uniforme, pies sobre el suelo y fuera del recorrido de cargas/reja. |
| `arte/meshy/trampas/piezas/bloque_encaje.glb` | Contrapeso, con sus cinchos y encaje orientado hacia el tirante. |
| `arte/meshy/trampas/piezas/balsa.glb` | Platillos de madera; superficie alineada con los puntos de apoyo de cargas y cuerdas. |
| `arte/meshy/trampas/piezas/bloque_prensa.glb` | Cargas seleccionables sobre los platillos. |
| `arte/meshy/activador_agua/piezas/polea.glb` | Rueda y soporte completos. Solo la rueda se separa para girar; carcasa y soporte permanecen fijos. |
| `arte/meshy/activador_agua/piezas/embudo.glb` | Depósito elevado. El canal empieza exactamente en su caño medido. |
| `arte/meshy/activador_agua/piezas/embudo_bosque.glb` | Recipiente colgante de madera. Su caño es el desagüe y lleva un tapón que se levanta al abrirlo. Se mueve todo el modelo, incluidas sus patas. |
| `arte/meshy/activador_agua/piezas/surco_recto.glb` | Canal inclinado entre depósito y recipiente; recortado en los extremos y con agua adaptada a la rejilla interior medida. |
| Marco y hoja de reja de `PiezaPuzle3D` | Se mantienen sus proporciones originales y se deriva la colisión del tamaño real de la hoja. La cuerda llega al tirante superior de la hoja. |

Se mantienen como geometría de unión las cuerdas, tirantes, ejes, riostras,
travesaño, tapones y válvula. No se han modificado ni reexportado los GLB.
`modelos=false` conserva el montaje de primitivas como alternativa de código;
el laboratorio y las escenas reutilizables usan los modelos por defecto.

Los conductos disponibles son **canales abiertos**: el montaje con assets
usa un acueducto descendente, en lugar de representar esos modelos como una
tubería cerrada. La variante de primitivas conserva el tubo de inspección.
No se añaden codos, ramales o columnas de presión sin necesidad en esta ruta.

## Agua ajustada a los recipientes

`assets_conjuntos.gd` integra los 36 perfiles radiales de cada recipiente y
construye una tabla de 129 niveles/volúmenes. La superficie se obtiene con
`AcueductoMeshy.lamina`; no se superpone un cilindro de agua al interior del
embudo. El caudal utiliza la cota real de la superficie del depósito.

- Depósito: escala uniforme 6,8; capacidad útil aproximada **0,84149 m³**;
  reserva inicial **0,65 m³**.
- Recipiente colgante: escala uniforme 1,4; capacidad útil aproximada
  **0,27893 m³**, correspondiente a su perfil y margen antes del rebose.
- El agua del canal se obtiene de `lamina_rejilla` y se corta por el frente
  y la cola que calculan los paquetes del circuito. No atraviesa la piedra
  ni llena todo el conducto al abrir la válvula.
- Se conserva depósito + agua en tránsito + recipiente + agua drenada.
  Cerrar la válvula permite terminar de salir al agua que ya viajaba.

La tabla de volumen es una integración aproximada del perfil medido, no una
medición volumétrica exacta de cada triángulo. Continúan los límites del modelo
anterior: sin gotas balísticas, presión de redes ramificadas ni aportación
del drenaje a `AguaSim3D`.

## Movimiento y colisiones

La cuerda conserva la relación 1:1 y la carrera de 1,50 m. Las poleas se han
elevado a 4,50 m para mantener espacio sobre la reja completa, evitando
aplastar la hoja para hacerla caber. Los enganches de carga y reja se sitúan a
su altura correspondiente; no tienen que estar a la misma cota para conservar
la longitud total de cuerda.

Las escenas se instancian con escala de raíz 1. Para modificar dimensiones se
ajustan las medidas del montaje y las escalas uniformes de cada modelo; escalar
solo la raíz no recalcula volúmenes del circuito.

## Verificación y archivos

- `herramientas/prueba_conjuntos_mecanicos.gd`: **49 comprobaciones, TOTAL DE
  FALLOS: 0**. Además de las 35 anteriores, verifica soportes completos y fijos,
  escala uniforme de hoja, colisión derivada del modelo, capacidades medidas,
  conexión del caño, lámina dentro del surco y niveles antes del rebose.
- `herramientas/inspeccionar_assets_conjuntos.gd`: mediciones de nueve modelos
  y lámina de inspección `assets.png`; se compararon también poste con brazo y
  pórtico de campana antes de elegir los pilares.
- `herramientas/captura_conjuntos_mecanicos.gd`: **13 capturas**, todas guardadas
  correctamente, en `output/integracion_assets_mecanismos_2026-12-08/`.
  Inspeccionados visualmente el circuito, contrapeso, balanza y vista general.
- La captura usa Compatibility/OpenGL en RTX 3070. Permanece el aviso de caché
  de shaders de `user://`; no hay errores de scripts en la prueba final.

Archivos de implementación: `objetos/mecanismos/assets_conjuntos.gd`,
`conjunto_mecanico_3d.gd`, `geometria_mecanismos.gd`, `circuito_tuberia.gd` y
`laboratorios/lab_conjuntos_mecanicos.gd`. Se conservan las mismas escenas
`ContrapesoReja`, `DepositoCuboReja` y `Balanza`.

La integración se aplica al banco y a las escenas reutilizables. Los mapas
actuales, su parser de reglas y los mecanismos antiguos no se han migrado en
este encargo. Sin commit.
