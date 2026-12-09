# Revisión de mecanismos y conjuntos con lógica física · 8/12/2026

**Actualización:** los conjuntos ya usan los modelos existentes. Ver
[integración de assets, capacidades y verificación actual](INTEGRACION_ASSETS_MECANISMOS_2026-12-08.md).
Las medidas y capturas que siguen describen la primera versión del banco.

Hay tres escenas reutilizables nuevas y un banco de revisión interactivo:
**`laboratorios/LabConjuntosMecanicos.tscn` (F6)**. No sustituye automáticamente
los mecanismos de los mapas actuales. Se han revisado el código de montaje,
las medidas de los assets, las plantillas y las capturas anteriores de pesos.
Los tres conjuntos nuevos se han simulado y renderizado en Godot.

## Conjuntos entregados

| Escena en `objetos/mecanismos/` | Cadena causal | Uso en un puzle |
|---|---|---|
| `ContrapesoReja.tscn` | Retención -> liberación -> cae la carga -> corre la cuerda -> gira cada polea -> sube la reja | Soltar un pestillo con una placa o quemar una retención. La acción pública es `soltar()`; el banco usa un botón de ensayo. |
| `DepositoCuboReja.tscn` | Depósito elevado -> válvula -> agua en tubería -> cubo gana masa -> cubo baja -> reja sube | Dosificar agua; cerrar la válvula; abrir el desagüe para recuperar el estado inicial. El agua ya dentro del tubo sigue saliendo tras cerrar. |
| `Balanza.tscn` | Cargar platillos -> diferencia de masas -> movimiento opuesto -> igualar cargas sobre las marcas | `equilibrio_alcanzado` solo se emite con carga en ambos lados, alturas alineadas y movimiento casi parado. Igualar masas fuera de las marcas no recentra los platos. |

Los controles del banco llaman a las acciones públicas de cada conjunto. Son
controles de inspección, **no una integración con la protagonista, los hechizos,
el inventario o el parser de plantillas**. Las escenas permiten colocar y
examinar cada conjunto completo antes de trasladarlo a una sala del juego.

Controles: **1–3** enfocan un conjunto; **0** muestra todos; **R** rearma todos.
Cada conjunto tiene su propio reinicio y sus controles de carga o válvula.

![Circuito con agua circulando y cubo ganando peso](../output/revision_mecanismos_2026-12-08/06_agua_llenando.png)

## Qué garantiza el montaje nuevo

- Una cuerda continua con dos poleas fijas: si una carga baja 1 m, la otra
  sube 1 m. No hay un multiplicador oculto de recorrido. El recorrido máximo
  es 1,50 m y la longitud de cuerda permanece constante durante el movimiento.
- Las cuerdas llegan tangentes a las gargantas, rodean las ruedas y terminan
  en los tirantes de las cargas. Cada rueda gira `desplazamiento / radio`.
  Los soportes, los ejes y los marcos permanecen quietos.
- La aceleración depende de la diferencia de masas. Hay rozamiento,
  amortiguación y topes; no una interpolación a una posición elegida por tiempo.
  Las masas son relativas, no una calibración de materiales en kilogramos.
- La reja lleva su colisión en la misma carga que la hoja visual. Su señal de
  paso abierto espera a superar 1,30 m de elevación. Los postes quedan fuera
  del paso; el marco conserva su posición.
- El depósito tiene 0,65 m³ iniciales. El área interior es 1,16 × 1,16 m;
  la capacidad útil del cubo corresponde al radio visible de 0,415 m y una
  profundidad de agua de 0,58 m (~0,314 m³).
- El caudal depende del desnivel y de pérdidas aproximadas por longitud y
  uniones. Los paquetes transportan un volumen finito y tienen tiempo de
  tránsito. Se contabiliza depósito + tubería + receptor + agua drenada.
- La ruta hidráulica es descendente. Se rechazan tramos ascendentes y juntas
  sin longitud: estos conjuntos no presuponen una bomba o un sifón.
- La tubería tiene una ventana longitudinal de inspección para ver el agua
  dentro, y la válvula cambia de orientación al abrir. Hay salida visible,
  desagüe y rebose. El agua usa el material del proyecto.

El coste es una composición de más piezas y un modelo propio con pasos
acotados (120 Hz para cargas, 60 Hz para el circuito). Es un modelo reducido:
no simula Navier–Stokes, elasticidad de cuerda, salpicaduras, rotura ni presión
en redes ramificadas. El chorro final representa la entrega al cubo; no se
calculan gotas balísticas individuales ni su momento al impactar. El agua
del desagüe se contabiliza, pero no se inyecta en `AguaSim3D`.

## Assets revisados

| Piezas existentes | Montaje y conclusión |
|---|---|
| `arte/meshy/activador_agua/piezas/polea.glb` | Tiene una rueda separada y eje X. Se reutiliza su rueda en los nuevos conjuntos, con escala calculada desde `garganta_radio = 0,3166`. El soporte nuevo recibe el eje; no se gira la pieza entera para fingir transmisión. |
| Reja de `PiezaPuzle3D` | Marco y hoja se pueden separar. Se reutilizan ambos: marco fijo y hoja sobre la carga B. La hoja se ajusta en altura para que el recorrido disponible despeje el hueco; conserva ancho y material. |
| Embudo y variantes de bosque/cueva | Tienen boca, fondo, caño y perfiles medidos. Son receptores abiertos válidos; su existencia no convierte un cambio de estado en una aportación física de agua. |
| Surcos rectos, codos y variantes | Son **canales abiertos**, no tuberías a presión. Las rejillas medidas sirven para contener visualmente el agua. Para una subida hace falta desnivel de alimentación o una bomba explícita. |
| Surco en T y puente | La geometría permite bifurcar y cruzar recorridos. Hace falta repartir el caudal: duplicar un dibujo de agua por cada objetivo no conserva volumen. |
| Columna, flotador y engranaje | Las piezas móviles existen y se pueden montar con el nivel de agua. El nivel debe alimentarse de volumen real antes de disparar la salida, sin adelantar la apertura de la reja. |
| Cerrojo y cuenco de fuego | Útiles para enclavamientos y un foco de calor. Un cuenco encendido no explica por sí mismo qué mueve el pestillo: necesita dilatación, vapor, contrapeso liberado o una reacción mágica expresada como tal. |
| Torno de activadores | El modelo es aprovechable para enrollar cuerda. Para una transmisión distinta de 1:1 hacen falta tambor, radio y enrollamiento visibles. |

El depósito, la tubería, el cubo, los platillos y los soportes del banco son
geometría nueva de montaje. No se han reemplazado ni reexportado los GLB.
Se han localizado **78 declaraciones de piezas** `colgante`, `molino`,
`mecanismo`, `cuerda` o `puente` en el catálogo; esto no equivale a 78 puzles
distintos ni a 78 salas jugadas.

## Problemas concretos de los montajes antiguos

Estos hallazgos permanecen en el código existente; **no se consideran
corregidos por añadir el banco nuevo**.

| Montaje | Evidencia y consecuencia | Corrección necesaria al migrarlo |
|---|---|---|
| Cesta/cubo colgantes (`peso_colgante_3d.gd`) | `H_ARRIBA = 0,45`, `H_ABAJO = 0,05`: bajan 0,40 m. `SUBE_REJA = 1,50`: la reja sube 1,50 m con poleas fijas, sin aparejo ni tambores que expliquen la diferencia. | Usar recorrido 1:1 como el conjunto nuevo, o montar un tambor diferencial visible y respetar su relación de fuerzas. Cambiar solo el recorrido también cambia la altura a la que se carga la cesta. |
| Contrapeso antiguo | La piedra baja de 1,95 a 0,36 m: 1,59 m, mientras la reja sube 1,50 m. Los extremos de las cuerdas pasan por debajo/encima del centro de la rueda, sin un arco continuo que los una. | Recorrido común, tangencias y cuerda continua. |
| Balanza antigua | La cuerda de los dos platillos tiene además un ramal a la reja, sin un mecanismo que aporte o reparta ese desplazamiento. | Mantener los dos platillos unidos; sacar el resultado por un pestillo o sensor independiente. El conjunto nuevo emite `equilibrio_alcanzado` sin inventar una tercera rama mecánica. |
| Conexiones de puzle (`conexiones_puzle_3d.gd`) | El propio contrato dice «SOLO ES DIBUJO». El agua avanza y el flotador sube después de leer una condición; las reglas pueden haber abierto ya la puerta. | Alimentación y salida físicas, o presentar la conexión como una señal mágica. No prometer retardo hidráulico con una animación que no gobierna la salida. |
| Agua por T | La segunda conexión comparte fuente visual, pero no comparte un presupuesto de volumen. | Nodo de reparto con suma de caudales salientes limitada a la entrada. El circuito nuevo es una sola línea, sin T implícitas. |
| Molino de agua | Ya tiene giro según corriente, sentido correcto e inercia. La señal `girando` no mide trabajo acumulado de elevación. | Conservar la rueda; unirla a un tambor que integre recorrido y a un enclavamiento si la reja debe quedarse abierta. |
| Molino de vapor (`molino_3d.gd`, `lf_molinillo_vapor`) | El engranaje del eje gira con la rueda, pero la segunda rueda y los eslabones de `enlazar()` quedan estáticos. La regla sigue siendo `molino.girando -> rj.abrir`; no establece una elevación física de la reja. El hervor dura 8 s sin gastar un volumen de agua. | Cadena cerrada con dos ramales y engranajes compatibles, giro de ambas ruedas, tambor/carrera de la reja y reserva de agua. |
| Puente suspendido (`lf_puente_suspendido`) | La plantilla documenta que el puente **se despliega** como losas; no es el tablero articulado de la lámina. | Para un puente levadizo: tablero rígido, bisagra, atado fuera del eje y caída por gravedad; colisión asociada al tablero. |
| Prensa, péndulo y roca (`trampa_mecanica_ruinas.gd`) | Son mecanismos cinemáticos de aviso/golpe/recuperación con reglas de atasco. El agua no es su fuente de energía. | Mantener su lógica de peligro; si se presentan como máquinas accionadas por agua o peso, añadir y vincular esa alimentación. No se han modificado sus tiempos ni daño. |

No se han tocado los niveles editados por Pablo ni los archivos de mecanismos
que ya tenían cambios ajenos al comenzar esta revisión. La migración de las
salas existentes queda separada de estas escenas nuevas y debe conservar
alcances, soluciones aceptadas, altura de paso y persistencia de cada sala.

## Cómo reutilizarlo

Instanciar una de las tres `.tscn` completas. Su origen es el suelo; trabaja
en coordenadas locales, por lo que se puede trasladar o girar todo el conjunto.
No escalarlo de forma desigual: las distancias físicas se expresan en metros.

Acciones de `conjunto_mecanico_3d.gd`:

```gdscript
conjunto.soltar()
conjunto.poner_valvula(true)
conjunto.poner_desague(true)
conjunto.cargar_izquierda(2)
conjunto.cargar_derecha(2)
conjunto.reiniciar()
```

`cambio(abierto)` sirve para observar el umbral de recorrido de la reja.
En la balanza se usa `equilibrio_alcanzado` y la propiedad `alineada`.
Para un premio permanente se puede enclavar esa señal; para una condición
reversible se debe consultar `alineada`. No conectar además una regla de
apertura instantánea a la misma reja, porque desharía la cadena causal.

## Verificación

- `herramientas/prueba_conjuntos_mecanicos.gd`: **35 comprobaciones,
  TOTAL DE FALLOS: 0**. Incluye conservación de longitud durante el recorrido,
  fuerzas, topes, inversión, funcionamiento a 30/60/120 Hz, conservación de
  volumen, válvula, tránsito, rebose, desagüe, condición de equilibrio y rearme.
- `herramientas/captura_conjuntos_mecanicos.gd`: 13 PNG de reposo, movimiento,
  apertura, llenado, vaciado e inversión. Inspección visual del circuito,
  contrapeso y balanza; se corrigieron iluminación excesiva y postes dentro
  del paso tras la primera captura.
- Resultados y capturas: `output/revision_mecanismos_2026-12-08/`.
- Render en Compatibility/OpenGL con RTX 3070. El proceso de captura avisa de
  que no puede crear la caché de shaders en `user://`; las 13 capturas se
  guardan con código de resultado 0. No hay errores de scripts en la prueba.
- No se ha jugado una sala con protagonista. No se ha probado la migración
  de los mapas existentes ni se ha hecho commit.

Lanzamiento desde la raíz, con el ejecutable Godot del proyecto:

```text
godot --headless --path . --script res://herramientas/prueba_conjuntos_mecanicos.gd
godot --path . res://laboratorios/LabConjuntosMecanicos.tscn
```
