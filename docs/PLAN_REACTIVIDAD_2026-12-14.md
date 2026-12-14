# Plan de reactividad de Magic Symbols

**Revisión con datos locales del RomFS.** [Informe de química, componentes y relaciones](ROMFS_REACTIVIDAD_TOTK_2026-12-14.md) · [Censo local](../output/auditoria_zelda_avanzada/romfs_informe.json) · [Protocolo de pruebas](FLUJO_REACTIVIDAD_2026-12-14.md). Las decisiones siguientes actualizan el alcance del piloto. El código de juego se conserva.

**Primer incremento recomendado.** Combinar el piloto de cobertura del cuenco con un caso de recompensa por transformación, usando la telaraña existente. Se comprueba así una consecuencia temporal y otra persistente sin construir un motor nuevo. Validar la telaraña helada en laboratorio o retorno, sin exigir hielo en la ruta inicial.
14 de diciembre de 2026 · Propuesta técnica y de diseño · [Investigación comparada](INVESTIGACION_BOTW_TOTK_2026-12-14.md) · [Pruebas y diferencias](PRUEBAS_REACTIVIDAD_2026-12-14.md)

**Revisión avanzada del 14/12.** [Ocho expedientes y código de referencia](EXPEDIENTES_REACTIVIDAD_2026-12-14.md) · [Flujo de producción, pruebas y decisiones](FLUJO_REACTIVIDAD_2026-12-14.md). Esta revisión conserva R0–R6 como piloto y añade R7–R10 para trasladar los resultados a la campaña.

**Objetivo jugable.** Al ver una nube entre ella y un arquero, la jugadora puede deducir si está a cubierto. Al ver un molino girando, entiende si transmite fuerza. Al repetir un hechizo sobre el mismo material, puede anticipar la respuesta y reconocer una excepción de puzle.

### Cambios de prioridad tras revisar los repositorios y el código local

1. **R0 incorpora navegación y tiempo.** El [diagnóstico A00](PRUEBAS_REACTIVIDAD_2026-12-14.md) muestra una ruta válida y una marcha de 0,31185 u/s. El plazo de 12 s es inviable incluso sin obstáculos. Separar la llegada con fuego activo del ritmo deseado de persecución. En paralelo, contrastar protección de hierba por reloj de pared y humedad de objeto por tiempo de juego antes de generalizar la propagación.
2. **R1 separa dos observadores.** El arquero de puesto sirve para medir ocultación y puntería. Un goblin móvil sirve para búsqueda, desvíos y recuperación de contacto. El ensayo largo confirmó el rodeo. La decisión pendiente es si la marcha actual ofrece el ritmo deseado.
3. **R2 añade partes solo por demanda.** Comparar la política actual de los 36 pares con las variantes mojables. Probar contenido y recipiente en el cuenco. Exigir un segundo uso en el molino antes de crear una infraestructura transversal.
4. **R3 y R5 separan magnitud, duración y propietario.** Probar carga de vapor sobre agua reiniciada y fin de una descarga cuando queda otra activa. Los límites de representación nunca deciden qué recompensa se da.
5. **R4 conserva la física restringida.** La revisión pública de TOTK no contiene un solucionador reutilizable de mecanismos. Validar transmisión con las poleas y el circuito del proyecto.
6. **R6 exige una segunda zona.** Verificar que la misma regla se aprende en el bosque y se transfiere a una sala de cueva sin condiciones especiales por nombre de mapa. Registrar cualquier excepción de progresión.

## R−1 · Contraste de la copia local y decisiones de arquitectura

**Actualización con RomFS.** Se resolvieron 15.049 raíces de actor y 3.337 referencias químicas. El perfil local de los ocho dispositivos contiene 59 campos directos, frente a los 60 de la fuente pública anterior. Hay 12 actores con más de una entrada en la lista química resuelta. Esta medida se limita a ese campo y no cuenta cuerpos físicos. Mantener el modelo de una sola pieza por defecto y habilitar partes bajo demanda. Sigue sin analizarse el ejecutable.

[Informe de la fase R−1, evidencias y siete casos de aceptación](R_MENOS_1_TOTK_2026-12-14.md). Los cuatro archivos de contenido de la copia local superan la comprobación de coherencia por huella. No se obtuvo un ejecutable legible ni se descompilaron funciones. La parte de análisis binario queda pendiente. Como fuente independiente, ocho fichas públicas de TOTK coinciden en los 60 campos del perfil químico comparado, aunque su función y su vida máxima pueden diferir.

**Decisión para la siguiente entrega.** Mantener perfiles de material compartidos, papeles configurables y estado local independiente. Registrar en la previsión qué papel acepta o rechaza cada respuesta. Conservar las reglas de progreso en el mapa. No crear una jerarquía nueva de objetos hasta demostrar que los papeles resultan insuficientes.

| Entrega afectada | Cambio tras R−1 | Puerta de salida |
|---|---|---|
| R0 | Añadir RM01–04 a los 36 pares históricos sin cambiar el recuento de referencia | Comparar piedra con papeles distintos, dos instancias del mismo tipo, dos emisores de vapor y la variante mojable |
| R2 | Probar RM05 al introducir partes. Diagnosticar por separado perfil, papel, estado, intercepción y salida | Un impacto solapado consume una vez. Mantener el contrato anterior si las partes no ofrecen un segundo uso |
| R3 y R6 | Probar RM06–07 con recarga en orden distinto y calidad visual reducida | El contenido sigue al marcador correcto y la calidad gráfica no condiciona la simulación |
| R10 | Añadir al validador la detección de perfiles desconocidos, referencias de partes ausentes y estado mutable compartido | Probar primero un montaje roto deliberadamente y después una pieza válida sin editar el lanzador |

## R−1.1 · Cambios derivados de la lectura del RomFS

### Contrato que ensayaremos

1. **Resolver configuración.** Identidad estable de nivel y marcador, perfil de material, papeles y excepciones de instancia. Las partes opcionales tienen identidad local. Resolver al montar el nivel, con diagnóstico de referencias rotas y ciclos. Mantener el comportamiento previo si una pieza funciona solo por su papel.
2. **Consultar.** Normalizar la fuente con [Materia](../nucleo/materia.gd). Distinguir capacidad, estado y umbral. Una cantidad de calor o un producto asociado no habilitan por sí mismos una transición. Distinguir valor ausente, lista vacía y rechazo explícito. Mostrar el motivo al inspeccionar.
3. **Confirmar.** Aplicar una vez en el dueño del estado y emitir un resultado con causa, parte, versión previa y posterior, motivo terminal, transferencias y destinatarios. Solo las transiciones efectivas pueden crear objetos o activar progreso. Una nueva consulta al apuntar jamás concede botín.
4. **Distribuir.** La física recibe magnitudes, la IA recibe indicios y la presentación recibe avisos agrupables. Una solicitud de sonido perdida no cancela un efecto. Los límites de una categoría gráfica no determinan el número de casillas afectadas.
5. **Restaurar.** Primero identidad y objetos persistentes, después estados y relaciones, al final cachés y señales visuales. Evitar reproducir el acontecimiento original al reconstruir la escena. Registrar los productos pendientes si no entran en la mochila.

### Casos para incorporar a las entregas existentes

| Id · fase | Implementación propuesta y punto de partida | Control de aceptación |
|---|---|---|
| RF01 · R0 | Inspector de configuración sobre Reactivo3D. Mostrar valor de serie, cambios de papeles, origen del material y decisión final | Cuenco, surtidor, placa y seto mojable. Distinguir material ausente permitido de identificador mal escrito. Comprobar RM01–04 |
| RF02 · R0/R2 | Separar puede arder, propaga por contacto, se consume y genera producto. Usar madera libre, tronco puente y fogata | Al quemar madera libre comprobar una transición. La pieza de cruce conserva su solución. La fogata no fabrica carbón en cada paso |
| RF03 · R1/R7 | Nube intermedia y ruido independiente. Registrar último avistamiento y pista de oído por separado | Ruido lateral con objetivo oculto. El móvil investiga el origen del ruido. El fijo no abandona el puesto. Silenciar no cambia la conducta |
| RF04 · R2 | Resolver por parte únicamente donde el impacto cambia el resultado. Empezar con cuenco y contenido. Segundo uso en palas y eje o en dos extremos de un conductor | Un área que toca dos partes consume una vez. Un efecto de superficie compatible puede verse aunque no intercepte el hechizo |
| RF05 · R2/R5 | Añadir un motivo de transformación a la consulta de [Botin](../nucleo/botin.gd) preservando [las filas existentes](../nucleo/datos/reactivos_mapa.tsv). Piloto de telaraña y colmena | Fuego y hielo en la telaraña producen resultados excluyentes. Viento y fuego en colmena no dan dos premios. Repetir con orden invertido y recarga |
| RF06 · R3 | Separar entrar en agua, permanecer, flotar, salir y cambiar de fase. Leer profundidad y estado anterior con histéresis en el borde | Una entrada y una salida por cruce. Flotar diez segundos no repite la entrada. Desactivar salpicaduras no altera masa ni visibilidad |
| RF07 · R4 | Comparar respuesta visual al viento con trabajo transmitido en molino. Conservar señal de régimen y umbral de carga | La veleta indica viento sin abrir la puerta. La rueda puede girar libre. Solo el giro útil mueve la carga |
| RF08 · R5 | Ensayar bloque conductor opcional, cable con dos contactos y receptor mojado. Mantener primero las reglas actuales de hielo | Dos contactos de un mismo pulso no duplican activación. Dos fuentes independientes conservan duración. No extender el resultado a toda la superficie helada |
| RF09 · R5/R6 | Transformación persistente con productos. Primero una telaraña de prueba con dos entregas, luego un árbol secundario con tocón y tronco | Mochila casi llena, restauración entre recogidas, destino bloqueado y segunda visita. Ningún producto perdido o duplicado. Sin bloquear rutas críticas |
| RF10 · R6/R8 | Limitar solo la presentación en una escena con muchas entradas de agua y fuego. Comparar ruido, hojas, humo y respuesta lógica | Misma traza lógica con calidad baja y alta, cuatro giros y sonido silenciado. En ningún caso el trabajo pendiente crece sin límite |
| RF11 · R9/R10 | Validar la misma regla en bosque y cueva. Identificar herencia circular, actor de salida ausente, receta de retorno a sí misma y activador sin destinatario | Una salida al propio tipo se estabiliza sin nueva causa. Rechazar ciclos automáticos ilimitados. No activar un requisito de sello antes de obtenerlo |

### Secuencia de integración y alcance

- **Primera revisión.** RF01, matriz RM y prueba de botín existente. Registrar las siete discrepancias de síntesis antes de conectar recompensas nuevas con recetas. Mantener la referencia de 36 pares sin mezclarla con las variantes.
- **Segunda revisión.** RF03 sobre V01–V10 y RF05 con una recompensa existente. Compartir la inspección de causas. Verificar los dos casos de manera independiente.
- **Tercera revisión.** RF02, RF04 y RF09 en laboratorio. Añadir partes únicamente si se observa una decisión que no puede expresarse con el receptor único. No incorporar un sistema genérico de herencia múltiple.
- **Cuarta revisión.** RF06–08 con S01, F03 y K01. Probar balance de masa, contactos simultáneos y límites. No promover la transición si falla el control negativo.
- **Promoción.** RF10 y RF11 tras dos encuentros reales. Mantener las rutas de referencia como alternativa hasta que estén verificadas la legibilidad y la persistencia.

Estas pruebas amplían la estimación anterior. R0–R6 conserva su cifra histórica como referencia para el piloto original. Estimar de nuevo tras la segunda revisión, separando las horas de diagnóstico, código, contenido y pruebas. RF07–11 no son requisitos para probar el cuenco.

## 1. Orden de entrega

Estimaciones de ingeniería y pruebas para una persona familiarizada con el proyecto. Son intervalos de planificación sin medición de productividad. Excluyen arte final, grabaciones, traducción y reclutamiento para pruebas. Revisar al cerrar R1. Cada fila debe poder integrarse y revertirse por separado.

| Entrega | Depende de | Jornadas | Qué se entrega y cómo se acepta |
|---|---|---:|---|
| R0 · Reproducción | — | 1–2 | Fijar los 36 pares y el recorrido sin kit de pruebas. Identificar las 13 excepciones actuales por nombre. Ninguna diferencia nueva sin motivo |
| R1 · Pantalla de vapor | R0 | 2–4 | Piloto del cuenco en Bosque 02. La cobertura intermedia corta la visión y permite recuperar contacto al disiparse. Sin cambiar colisiones |
| R2 · Previsión y objeto | R0 | 3–5 | Seto, tronco y barril. Las 36 previsiones coinciden con la política aprobada, con comprobación del impacto y de los objetos de detrás |
| R3 · Agua y vapor móvil | R1, R2 | 3–5 | El campo desplazado produce cobertura donde está y condensa sin duplicar agua. Prueba de carga de partida anterior |
| R4 · Transmisión | R0, R2 | 3–5 | Variante de molino y carga en laboratorio. Dos vías de activación en variante, compatibilidad del estanque original y prueba a diferentes frecuencias |
| R5 · Propagación y entorno | R2, R3 | 3–5 | Dos cadenas nuevas verificadas, con trazas por causa, sin ciclos ni recompensas duplicadas |
| R6 · Integración y ajuste | R1–R5 | 2–4 | Recorrido de campaña con retorno, rendimiento comparado, prueba de lectura y decisión de promoción por sistema |

La estimación inicial de 17–30 jornadas para R0–R6 cubría el piloto original. Reservar 1–3 jornadas adicionales para validar el ritmo de persecución, los relojes y las pruebas de control. Reestimar con esos datos. R7–R10 quedan fuera de esa cifra y dependen de la transferencia entre escenas. La primera decisión de inversión llega con R0 y R1. Si la cobertura intermedia no mejora las decisiones del jugador, revisar tamaño y contraste de la nube antes de extenderla.

## 2. R0 · Construir una referencia reproducible

1. Abrir partida nueva por menú con perfil aislado. Registrar escena, sellos y glifos efectivos. Revisar la sustitución de `demo_inicio` en [el arnés](../herramientas/escenario_base.gd). Exigir una prueba que falle si el kit de inicio se convirtió en `pruebas`.
2. Localizar por nombre `cuenco_camp`, `arquero_fijo_01`, `cuerda_molino` y `molino_estanque` en [Bosque 02](../mundo/datos_nivel/mapas/Bosque_02.txt). Las declaraciones actuales sitúan cuenco y arquero en (31,28) y (34,29). Hay comentarios de una distribución previa. Usar los nodos montados para calcular los puntos de prueba.
3. Guardar una captura por giro de cámara, una traza y el estado de misión antes y después. Medir sin cambios primero. El laboratorio debe incluir acceso directo al caso y restauración limpia, sin escribir la partida normal.
4. Añadir a [la comparación existente](../herramientas/prueba_materia_reactivos_2.gd) un conjunto de excepciones esperadas por tupla (tipo, estado, entrada, decisión efectiva, respuesta genérica). Fallar ante adiciones o desapariciones inesperadas aunque el total siga siendo 13. Comparar por separado si la pieza interceptó y qué cambió.
5. Conservar código y datos de campaña sin cambios en esta entrega. Usar las pruebas de este informe como referencia, no como sustituto del recorrido.

## 3. R1 · El cuenco y el arquero

**Escena.** Mostrar al arquero con línea despejada. La jugadora calienta el cuenco desde un lateral. Puede avanzar por detrás del vapor sin pisarlo o rodear el campamento sin gastarlo. El arquero fijo pierde el blanco y permanece en su puesto. El perseguidor móvil investiga la última posición conocida. Al salir de la cobertura vuelven a detectarla si aún cumple sus condiciones normales. La ruta sigue siendo válida con fuego y flecha.

**Cambio mínimo.** Crear una consulta de visibilidad exclusiva de percepción en [Combate3D](../enemigos/combate_3d.gd) o un ayudante puro. Respetar el orden de cegado, vapor en extremos, distancia, oscuridad y excepción del jefe. Conservar [linea_libre](../mundo/terreno_3d.gd) para geometría. Compartir su recorrido de celdas si puede hacerse sin cambiar resultados de otros consumidores. No usar la cámara como observador.

- Primera versión con vapor de suelo. Tras descartar objetivos lejanos o detrás de una pared, recorrer las celdas interiores una vez. Ignorar celdas tocadas solo en un vértice. Computar la longitud real cubierta en el plano horizontal. Acumular longitud dividida por tamaño de casilla. Probar como umbral inicial una casilla completa y ajustar con vídeo. Los extremos conservan el veto original.
- Separar rastro de búsqueda y detección. Mientras esté oculta, la posición real de la jugadora no debe actualizar el último avistamiento. Revisar el momento en que se autoriza el siguiente disparo. Un proyectil ya lanzado conserva su trayectoria.
- Activar primero por opción de laboratorio. Registrar el motivo de pérdida de vista y dibujar en depuración los segmentos que han contribuido. Si el seguimiento alterna en el borde, ensayar dos umbrales de entrada y salida por pareja observador–objetivo y purgar la memoria al salir de zona.
- Hacer legible el cambio mediante orientación, pausa y búsqueda. Conservar la silueta de la jugadora visible para quien juega. Revisar desde cuatro giros y con sonido silenciado.

| Caso | Montaje | Resultado exigido |
|---|---|---|
| V01 | Sin vapor, mismo nivel y radio válido | Detecta |
| V02 | Vapor solo en cualquiera de los extremos | Mantiene la pérdida de vista original |
| V03 | Nube central densa, extremos libres | Pierde contacto sin requerir entrar en la nube |
| V04 | Nube lateral o roce de esquina | Mantiene contacto |
| V05 | La jugadora cambia de dirección oculta | El móvil investiga el último punto visto. El fijo no se desplaza. Ninguno sigue la posición oculta |
| V06 | Nube disipada, pared aún en medio | Sigue sin detectar |
| V07 | Luz, oscuridad, jefe y columna | Mantiene las excepciones anteriores registradas en R0 |
| V08 | Jugadora cruza con cámara girada o sonido apagado | Mismo resultado lógico. La pérdida de contacto se entiende |
| V09 | Cuenco agotado, segundo impacto y posterior recarga | Sin nube nueva en vacío. Tras llenarlo vuelve a funcionar |
| V10 | Guardar, salir y volver durante la nube | Se respeta la política de duración definida. Sin temporizadores duplicados |

## 4. R2 · Una decisión para previsión e impacto

Usar [Materia](../nucleo/materia.gd) para normalizar la fuente y el receptor para interpretar su función. Mantener `spell_reacts`, `reaccion_a` y `on_spell_hit` como puntos de entrada compatibles. La propuesta interna devuelve un resultado de solo lectura con acción, motivo, estado previsto, intercepción y señal visual. En la primera iteración puede ser un diccionario local con claves comprobadas por pruebas. No exige migrar todos los objetos.

```text
decidir(fuente, receptor, estado)
    normalizar propiedades una vez
    resolver restricciones previas, incluido un rechazo explícito
    consultar función de la pieza
    si la pieza delega, consultar el respaldo de material permitido
    devolver cambio, intercepta, señal y motivo

apuntar → decidir sobre estado actual → mostrar efecto inmediato conocido
impactar → decidir de nuevo → aplicar una vez → publicar cambios efectivos
```

Distinguir rechazo de delegación. En [Reactivo3D](../objetos/objetos_3d.gd) una cadena vacía y un valor nulo ya pueden tener significados distintos. Evitar que un rechazo de un objeto congelado caiga por accidente en la tabla general. Si el objetivo cambia entre apuntar e impactar, registrar el cambio de estado y recalcular. Los efectos meramente visuales que dejan pasar el hechizo se disparan por proximidad al recorrido, sin fingir un impacto bloqueante.

**Pruebas de contrato.** Clonar el estado inicial. Consultar dos veces y verificar ausencia de mutación, botín y señales. Aplicar una vez en la copia y comparar. Probar además fuente sin etiquetas, derivada, agua fría, vapor caliente y objetivo mojado. Poner un segundo receptor detrás. Comprobar que una excepción visual no cambia el destino. Añadir la razón de excepción a la herramienta de inspección. Promover una familia por cambio.

## 5. R3 · Una nube móvil comprensible

Extender [LabElementosIntegrados](../laboratorios/LabElementosIntegrados.tscn) en la estación de vapor recuperable. Separar masa y cobertura óptica.

1. En [VaporMaterial](../mundo/vapor_material_3d.gd), exponer una lectura espacial de concentración usando la transformación real del campo. Probar coordenadas con viento lateral y bordes bloqueados. Para cada celda afectada, calcular opacidad a la altura de los ojos. Actualizar solo cuando cambie el campo o su transformación. Invalidar la huella antigua al moverse o desaparecer.
2. En la consulta de R1 combinar el vapor de suelo y el campo con el máximo por tramo durante el piloto. Evita contar dos veces una misma emisión. Ignorar partículas decorativas. Verificar por separado nubes superpuestas. No tocar el radio de veneno.
3. Pasar frío y viento por `Materia.enfria` y `Materia.sopla` con compatibilidad de runas antiguas. Ejercitar las dos vías antes de retirar comprobaciones de etiquetas. Un empuje sólido no transporta vapor.
4. Comparar condensación actual en el origen con una variante sobre celdas ocupadas. Distribuir por concentración y capacidad. Descontar únicamente lo aceptado en cada destino. Si está lleno, mantener el resto en el campo. Aplicar la variante solo si la previsualización y el retorno de agua coinciden.
5. En un dominio cerrado medir agua líquida + hielo contado una sola vez + vapor pendiente + pérdidas acumuladas + salidas − entradas. Debe conservar el valor inicial. Medir primero el error numérico de referencia. Probar diez ciclos y carga intermedia. Nunca sumar la cantidad recuperada si ya está en el agua.

**Salida.** Desplazar, condensar, guardar y cargar la nube deja agua y cobertura en los lugares esperados. Sin conversión de vapor puramente visual en recurso. Conservar las partidas que carezcan de `vapores`. Frío y viento siguen siendo variantes de laboratorio o de regreso.

## 6. R4 · Hacer visible la transmisión del molino

Probar en [LabConjuntosMecanicos](../laboratorios/LabConjuntosMecanicos.tscn) junto al [escenario de giro](../herramientas/escenario_molino_giro.gd). Mostrar simultáneamente caudal, giro libre, giro transmitido, carga y posición de la reja.

**Ajuste derivado de la medición.** En Q9 la corriente estable fue de 5,55 u/s y la rueda alcanzó el límite de 3 rad/s. El cálculo del propio escenario da 2,96 rad/s para la mitad de esa velocidad de corriente. La separación es de solo un 1,3 %. Mostrar la diferencia entre medio caudal y caudal completo en ese tramo será difícil. Ensayar primero corrientes proyectadas de 1 y 2 u/s en el banco, donde los objetivos calculados son 1,067 y 2,133 rad/s. Comprobar si el jugador distingue los regímenes antes de tocar el límite global. Q9 y el estanque de Bosque 02 tienen configuraciones distintas.

- **Control de campaña.** Pulsador de agua → compuerta → manantial → rueda → bandera del atajo. Verificar por separado la pila, el desvío de cuerda y el cofre con condición eléctrica. La persistencia del atajo no concede los demás premios.
- **Variante opcional.** Contrastar caudal sostenido con impulso dirigido mantenido sobre las palas. Probar la opción de hechizo ya disponible. Un golpe aislado anima la rueda libre. Señalar enganche mediante una marca que acompaña al eje y un cambio visible en el tirante.
- **Acoplamiento.** Medir el ángulo transmitido integrando velocidad angular efectiva por tiempo. Convertir a recorrido con el radio del torno. Definir explícitamente si existe trinquete. En el piloto solo avanza en el sentido útil. Limitar recorrido y detener la transmisión ante atasco. El modelo de poleas o el torno gobierna la carga en cada variante, nunca ambos a la vez. Si se modela resistencia de la carga, descontarla del par disponible.
- **Pruebas.** Flujo nulo, inverso, cercano al umbral, liberación de resina, golpe aislado, entrada sostenida, carga excesiva, guardar a mitad y restaurar tras el desbloqueo. Comparar a 30, 60 y 120 fotogramas por segundo con el mismo paso físico. Una señal por cambio de estado, sin temblor continuo ni recompensa repetida.

Si la vía alternativa evita una lección obligatoria, colocarla en un retorno opcional. Mantener el modo anterior como predeterminado.

## 7. R5 · Cadenas acotadas y consecuencias

| Cadena propuesta | Regla y señal observable | Control negativo |
|---|---|---|
| Seto con papel mojable → dos dosis de calor → combustión → cuerda en contacto | Reutilizar las dosis existentes. La novedad es transmitir por contacto confirmado y mostrar por qué el primer calor seca. La cuerda cambia una vez | Separación, cortafuegos o cuerda apagada a tiempo impiden la transición. El seto predeterminado conserva su papel |
| Compuerta → agua bajo puente → receptor mojado → activador | El emisor ambiental recorre el camino conectado. La superficie pisable sigue diferenciada del agua inferior | Cortar el agua interrumpe el circuito si no hay conductor alternativo. Una veta de pulso aislada no conduce rayo por defecto |
| Extensión opcional de cosecha | Regar un brote marcado y volver después produce una cosecha con identidad estable | Un seto crítico nunca se regenera cerrando el paso. Cambiar de zona no multiplica la cosecha |

Reutilizar [AccionElemental](../mundo/accion_elemental.gd) y [Mundo3D](../mundo/mundo_3d.gd). Instrumentar antes de insertar una cola. Si hay reentrada, reservar una cola local para efectos secundarios. Procesar por paso físico y orden estable de receptor. Registrar causa raíz, padre, paso, celda, receptor estable, estado previo, salida y coste. Deduplicar por causa, paso, destino, transición y versión de estado. No colapsar dos aportes de agua independientes. Mantener los efectos físicos fuera de los avisos audiovisuales.

Limitar trabajo por paso y diferir el excedente con su identificador. Detectar ciclos A→B→A y registrar la cadena. No descartar silenciosamente aperturas ni cambios de volumen. Restaurar en un límite de paso consistente o guardar las transiciones pendientes de forma idempotente. Descartar referencias a nodos de zonas descargadas. Solo encender trazas detalladas en desarrollo.

## 8. R6 · Qué medir antes de integrar

**Protocolo propuesto.** Misma máquina, compilación, resolución, cámara, ruta y semilla. Calentar 10 s y registrar cinco pasadas de 60 s por escenario. Separar reposo, campamento, molino, incendio y estrés con varias nubes. Comparar con R0. Medir CPU de física, IA y presentación por separado, GPU en ejecución gráfica, memoria, celdas activas, lecturas de visibilidad, profundidad de cola y tiempo hasta la última consecuencia. Registrar mediana y percentil 95 por pasada. Las pruebas sin interfaz no proporcionan estas cifras.

| Criterio de promoción | Umbral inicial propuesto |
|---|---|
| Coherencia | 36/36 casos cumplen la política acordada, con las excepciones registradas. Cero divergencias inexplicadas entre previsión y efecto en estado idéntico |
| Estabilidad | Diez repeticiones por cadena con mismo resultado final. Sin duplicación de estado, masa ni premios tras recargar |
| Coste | Investigar si el percentil 95 del tiempo de fotograma sube más del 5 % frente al control. Ninguna cola crece indefinidamente en reposo |
| Lectura | En una prueba exploratoria con cinco personas, al menos cuatro explican la cobertura y distinguen giro de transmisión tras dos intentos sin texto de ayuda |
| Libertad | El campamento admite rodeo y cobertura. La variante del molino admite dos fuentes. La ruta inicial se completa con el repertorio de la partida real |
| Compatibilidad | Cargar una partida sin vapores, una con nube, una con desvío hecho y otra con atajo ya abierto. Sin repetir recompensa ni restablecer bloqueos |

En sesión de juego preguntar «¿Qué crees que ocurrirá?» antes del lanzamiento y «¿Qué te hizo cambiar de plan?» después. Registrar falsas expectativas por material, orientación y señal. Si una persona resuelve de una forma inesperada, conservarla cuando respete costes, progreso y posibilidad de retorno.

**Cierre.** Por cada piloto guardar una traza, un vídeo corto de antes y después, la medición comparada y una decisión de conservar, ajustar o retirar. Activar por mapa. Si falla una condición, desactivar solo la variante afectada y mantener las pruebas. No ampliar al resto del bosque hasta comprobar que lo aprendido en el campamento se transfiere a un segundo encuentro.

## 9. Segunda etapa · De dos pilotos a una campaña reactiva

Cada entrega se reestima al comprobar la anterior. Estas son propuestas de contenido. Evitar convertir una habilidad de regreso en requisito de partida nueva.

| Entrega | Requisito | Primera escena y ampliación | Condición para publicarla en campaña |
|---|---|---|---|
| R7 · Rumor y búsqueda | R1, navegación validada | Caída del tronco atrae al goblin móvil. En la cueva, la caída de una piedra ofrece otra distracción | Sin visión investiga la fuente y pierde interés. Silenciar el juego no altera el comportamiento. El arquero fijo conserva su puesto |
| R8 · Microclima y vegetación | R3 y R5 | El vendaval orienta hojas y vapor. Un brote opcional reacciona al riego y ofrece una cosecha | La pista de viento predice el desplazamiento en los cuatro giros. Sin crecimiento en rutas críticas ni cosecha repetida al cargar |
| R9 · Mecanismos y retorno | R4 y R6 | Probar en la cueva una carga de agua y una alternativa de peso. En el retorno al bosque enseñar el efecto de una compuerta ya abierta | Llegar con repertorio mínimo y resolver de dos maneras con repertorio ampliado. Carga parcial, vuelta y restauración mantienen acceso y premio único |
| R10 · Autoría y expansión | Dos usos reales de cada familia que se generalice | Catálogo de partes y papeles, validador de mapas e inspector de causas sobre laboratorios existentes | Una pieza nueva se configura con datos, prueba negativa y política de guardado sin tocar el lanzador. El validador detecta una referencia rota y una ruta sin herramientas disponibles |

### Ensayo de transferencia propuesto

1. **Aprender en el campamento.** Ver cuenco, vapor y pérdida de puntería. Poder rodear la zona. Comprobar si la jugadora anticipa dónde termina la cobertura.
2. **Combinar en el estanque.** Distinguir rueda libre y eje acoplado. Permitir reiniciar el experimento sin deshacer una recompensa ya conseguida.
3. **Aplicar en Terra Fina.** Montar una sala de ensayo aislada del recorrido en revisión. Un recipiente y un mecanismo de peso comparten agua. Usar parte para cubrir el paso deja menos para la carga. Incluir una fuente renovable y una salida de recuperación. Exigir balance de volumen antes de hacer que esos dos usos compitan.
4. **Volver al bosque.** Una consecuencia estable cambia la ruta de regreso. La vegetación secundaria puede recuperarse sin cerrar el atajo. Una reacción de un habitante de Sumicio puede depender de la misma bandera, sin pagar una segunda recompensa.

### Criterio de inversión

Primero demostrar una decisión nueva para la jugadora y repetirla en dos contextos. Después generalizar la pieza. Antes de autorizar un sistema global, comparar su coste con una regla local sobre las mismas escenas. Mantener fuera del presupuesto base las construcciones libres, la simulación térmica por todo el mapa y la fauna autónoma. Revisar esta decisión si aparece un puzle concreto que requiera esas capacidades.
