# Qué hace creíble un mundo reactivo
## BOTW, TOTK y Magic Symbols · 14 de diciembre de 2026

[Plan de trabajo y pruebas](PLAN_REACTIVIDAD_2026-12-14.md) · [Inventario histórico](INVENTARIO_REACTIVIDAD_MUNDO.md) · [Resultados de la auditoría](PRUEBAS_REACTIVIDAD_2026-12-14.md)

**Decisión recomendada.** Empezar por la visibilidad del vapor en el campamento y por las diferencias entre el material y la función de cada objeto. El primer caso da una interacción que el jugador puede descubrir con fuego. El segundo evita que ampliar el catálogo rompa soluciones conocidas. Reservar la transmisión mecánica para un segundo piloto en el molino.

### Alcance y confianza

Revisión de la copia de trabajo sobre `0ae9c80c`, con cambios locales preexistentes. Los enlaces llevan al código del proyecto. Las fuentes públicas explican principios y ejemplos de Nintendo. Las descripciones de ZeldaMods son observaciones comunitarias, con cobertura desigual entre versiones. No se extrajo código del NSP. Ningún esquema, umbral o fórmula propuesta abajo se atribuye al ejecutable de Nintendo. Las pruebas sin interfaz no demuestran legibilidad, rendimiento gráfico ni progresión completa.

## 1. BOTW · Separar movimiento y cambio de estado

En la [GDC de 2017](https://www.gdcvault.com/play/1024562/Change-and-Constant-Breaking-Conventions-with-The-Legend-of-Zelda-Breath-of-the-Wild), Takuhiro Dohta presentó una división útil. La física resuelve movimiento y contacto. La química decide transiciones. La [crónica técnica de la charla](https://www.thumbsticks.com/gdc-17-breath-of-the-wild-science-lies/) recoge tres reglas del modelo expuesto.

| Relación | Ejemplo | Aplicación propia |
|---|---|---|
| Elemento sobre material | Fuego consume hojas | Un seto recibe calor y entra en combustión si su estado lo permite |
| Elemento sobre elemento | Agua extingue fuego | Reducir la combustión antes de emitir calor secundario |
| Dos materiales sin elemento intermediario | El contacto por sí solo no cambia el estado químico | Dos troncos se empujan. Si uno arde, su calor puede prender al otro |

La tercera regla acota el número de casos especiales. El viento puede producir movimiento y el movimiento crea contactos nuevos. Así se cierra el ciclo. ZeldaMods identifica un [subsistema Chemical](https://zeldamods.org/wiki/Chemical) y [configuración específica](https://zeldamods.org/w_botw/index.php?mobileaction=toggle_view_desktop&title=Content%2FChemical). Es evidencia de separación de datos, insuficiente para deducir frecuencia de actualización, prioridades, radios o fórmulas internas.

**En el proyecto.** [Materia](../nucleo/materia.gd) ya convierte Hechizo y RuneData en temperatura, humedad, conductividad, densidad, empuje, estado y elemento. Acepta etiquetas de respaldo. Calor, humedad, empuje y conducción usan umbrales de 0,5. El frío entra en −0,5. Regar excluye frío y soplar requiere empuje gaseoso. El orden importa. En `reaccion`, una entrada específica de elemento puede adelantarse a la tabla general. Para tela seca, calor y humedad simultáneos pueden prenderla. Para tela ardiendo la humedad la apaga. Ambas expectativas merecen pruebas independientes.

[Reactivo3D](../objetos/objetos_3d.gd) combina reglas previas, papeles y un respaldo limitado para escarcha y metal caliente. La consulta `reaccion_material` usada en la comparación no equivale a la decisión final. Además, `spell_reacts` influye en si un proyectil atraviesa el objeto. Dar una animación de hojas a un seto y devolver siempre verdadero podría impedir acertar a un brasero situado detrás. Separar **respuesta visual**, **intercepción** y **mutación** es el cambio de mayor alcance.

## 2. TOTK · Componer mecanismos a partir de magnitudes

La [entrevista de Nintendo, parte 4](https://www.nintendo.com/us/whatsnew/ask-the-developer-vol-9-the-legend-of-zelda-tears-of-the-kingdom-part-4/) explica cómo ensayaron combinaciones con piezas disponibles y ajustaron casos individuales. El sonido común de unión comunica el éxito incluso cuando cambian los objetos. Una gramática común necesita excepciones cuidadas y señales reconocibles.

En la [charla de GDC 2024](https://www.youtube.com/watch?v=N-dPDsLTrTE) se presentan los problemas de los mecanismos forzados por animación. La [crónica de física de Game Developer](https://www.gamedeveloper.com/programming/how-nintendo-did-the-impossible-with-tears-of-the-kingdom-s-physics-system) detalla tres decisiones.

| Problema | Solución descrita | Traducción a nuestra escala |
|---|---|---|
| Un movimiento impuesto puede comportarse como una masa infinita al chocar | Dar a las piezas móviles una respuesta física compatible | Una reja puede detenerse si encuentra una carga. La posición calculada gobierna colisión y malla |
| Una rueda pierde contacto en terreno desigual | Motor, eje, rueda y suspensión transmiten par y mantienen contacto | Medir exposición de las palas al flujo y separar giro libre, carga y bloqueo |
| Frenar igual en todas las direcciones da entradas en agua poco convincentes | Considerar el área proyectada según el desplazamiento | Probar un tronco libre longitudinal y transversal a la corriente antes de generalizar |

**Conservar las restricciones útiles.** El [tronco puente](../objetos/tronco_puente_3d.gd) tiene caída dirigida y garantiza un cruce. Una prueba de arrastre debe usar otra pieza libre. Para esta última ensayaría v relativa = velocidad del objeto − velocidad del agua, resistencia opuesta a v proporcional a área sumergida proyectada × rapidez² y un límite que impida invertir la velocidad relativa en un paso por puro arrastre. Verificar reposo al igualar velocidades y mayor deriva transversal. Es una aproximación propia de baja prioridad.

**Ya tenemos transmisión física.** [Sistema de poleas](../objetos/mecanismos/sistema_poleas.gd) limita los subpasos a 1/120 s. Calcula desequilibrio como mA − kB·mB − kC·mC e inercia equivalente como mA + kB²·mB + kC²·mC. [Circuito de tubería](../objetos/mecanismos/circuito_tuberia.gd) contabiliza el volumen en tránsito. [Conjunto mecánico](../objetos/mecanismos/conjunto_mecanico_3d.gd) expone contrapeso, agua y balanza. Aprovechar [el banco existente](INTEGRACION_ASSETS_MECANISMOS_2026-12-08.md) para probar la conexión antes de añadir más piezas.

**El caso del molino.** En [Molino3D](../objetos/molino_3d.gd), `on_spell_hit` distingue calor, atasco, vapor, impulso configurado y golpe de agua. En `_physics_process` la corriente se proyecta sobre el plano de las palas. El régimen converge con factor 1 − exp(−Δt/τ). El giro visible y audible incluye el golpe breve. La salida `girando` usa solo el valor absoluto de `_w_agua` con histéresis. Así puede girar sin activar el atajo. Es una distinción jugable valiosa si se ve cuándo engancha el eje. Un modo opcional de trabajo acumulado debe conservar la señal anterior en mapas antiguos.

## 3. Agua, vapor y percepción · El mejor piloto

[AccionElemental](../mundo/accion_elemental.gd) lleva posición, radio, cantidad, duración, dirección, origen y permiso de tocar suelo. [Mundo3D](../mundo/mundo_3d.gd) despacha primero a agua y después, si procede, a suelo. Cantidad puede significar volumen o caudal. Un chorro sostenido no equivale a repetir un impacto por fotograma.

| Capa | Comportamiento leído | Riesgo al ampliar |
|---|---|---|
| [Agua](../mundo/reacciones_agua_3d.gd) | El fuego primero funde. Solo si no fundió evapora el volumen retirado. Reconcilia cobertura de hielo con la simulación | Crear masa dos veces al interpretar el efecto visual de deshielo como evaporación |
| [Suelo](../mundo/reacciones_suelo_3d.gd) | Omite acciones continuas, devuelve un resultado representativo y cuenta celdas cambiadas. Tiene consulta de previsión | Un único rótulo puede ocultar resultados distintos en el área |
| [Estados](../mundo/estados_suelo_3d.gd) | Vapor de suelo de 4 s por defecto, límite de 20 celdas de vapor. Hielo caducado pasa a mojado | Copiar un campo móvil completo al suelo consumiría el límite y podría expulsar otra nube |
| [Vapor material](../mundo/vapor_material_3d.gd) | Campo de concentración, bloqueos, viento, pérdida y recuperación. Condensar descuenta solo el volumen aceptado. Comprueba etiquetas de frío y viento | Un hechizo equivalente sin etiquetas puede fallar. Condensa en el origen del nodo aunque la distribución cambie |
| [Enemigos](../enemigos/combate_3d.gd) | `_ve` comprueba cegado y vapor de suelo en ambos extremos. También aplica distancia, oscuridad y una excepción de jefe | Una nube entre ambos puede parecer cobertura y dejar la línea despejada |
| [Terreno](../mundo/terreno_3d.gd) | `linea_libre` avanza en pasos de ¼ de casilla y examina bloqueo, altura y hielo | Cambiar una consulta geométrica compartida podría bloquear también acciones que deberían cruzar humo |

**Hipótesis verificable.** Con arquero y jugadora fuera de la nube, colocar vapor únicamente en el tramo central. En las funciones revisadas falta esa prueba intermedia de vapor. Registrar la decisión real de la IA antes de modificarla. Una nube visual decorativa, la cobertura temporal del cuenco y la masa recuperable son conceptos distintos. Proyectarlos sobre una consulta óptica común sin convertirlos en tres depósitos de agua.

## 4. Electricidad, viento, vegetación y respuesta del enemigo

- **Electricidad.** [Terreno3D.conduce](../mundo/terreno_3d.gd) incluye agua bajo puente sin hielo y conductores registrados. [Hechizo vivo](../magia/hechizo_vivo.gd) y [emisor](../objetos/emisor_rayo_3d.gd) usan esta consulta. [Pulso](../objetos/pulso_3d.gd) añade vetas y enlaces. [Lanzador3D.electrificar_celda](../magia/lanzador_3d.gd) exige mojado o agua para marcar suelo. Separar conectividad, peligro para quien pisa y activación de un receptor. Un puente puede conducir por debajo sin dañar arriba.
- **Viento.** [Estado de zona](../mundo/estado_zona_3d.gd) ya expone dirección y viento. El impacto al vapor escribe un vector en su campo. Probar viento ambiental más impulso temporal con decaimiento y tope. Evitar sumar dos veces el mismo impulso al recargar. La mecánica avanzada se ensaya en laboratorio.
- **Vegetación.** El suelo mantiene quemado, mojado y siega, y [ReaccionesSuelo3D](../mundo/reacciones_suelo_3d.gd) sincroniza hierba. La tabla vegetal permite crecer y agitarse. El seto de puzle tiene otro papel. Separar un brote cosechable de un bloqueo crítico evita que regar cierre una ruta.
- **IA.** [Combate3D](../enemigos/combate_3d.gd) conserva última posición e investigación. Hacer que la pérdida de vista deje una búsqueda útil antes de añadir huida, navegación nueva o fauna. Verificar también el enemigo que empieza ardiendo y la excepción de la columna del jefe.

## 5. Sonido, lectura y memoria

La [explicación del equipo de sonido de TOTK](https://www.gamedeveloper.com/audio/tears-of-the-kingdom-s-sound-designers-unintentionally-made-a-physics-engine-for-sound-) relaciona intensidad de origen, distancia, absorción y entorno. Para nuestra cámara conviene priorizar qué cambió y dónde. Conservar el bucle del molino por velocidad y reservar una señal corta para el enganche. Usar [el catálogo de reacciones](../mundo/mundo_3d.gd) y [la previsión](../presentacion/prevision_reaccion_3d.gd). Comprobar la cobertura actual antes de incorporar propuestas de la [revisión de sonido](REVISION_SFX_Y_COBERTURA_2026-12-06.html). Una cadena de veinte celdas debe percibirse como una propagación, con énfasis en el cambio decisivo.

La [documentación comunitaria sobre reaparición en BOTW](https://zeldamods.org/w_botw/index.php?mobileaction=toggle_view_desktop&title=Object_respawning) distingue políticas por actor y banderas persistentes incluso con el objeto descargado. En Magic Symbols proponemos tres contratos. Los resultados de progreso usan las banderas del mapa. Los estados continuos relevantes se restauran con su masa y duración restante. Las partículas y consultas derivadas se reconstruyen. [EstadoZona3D](../mundo/estado_zona_3d.gd) ya guarda vapores y materiales y tolera la ausencia de vapores. [Bosque 02](../mundo/datos_nivel/mapas/Bosque_02.txt) ya restaura desvío, compuerta y atajo mediante banderas. Una carga nunca debe volver a pagar la recompensa.

## 6. Clima · Distinguir condiciones, acontecimientos y presentación

La documentación comunitaria de [WorldMgr en BOTW](https://zeldamods.org/wiki/WorldMgr) distingue ajustes por región y gestión de clima, viento, iluminación y tiempo. Describe una selección de región a partir de la cámara. Es un detalle de esa investigación que conviene tratar con cautela al extrapolarlo. En una cámara ortogonal que rota por cuartos de vuelta, el jugador espera que un giro deje intactas las reglas físicas de su casilla.

[EstadoZona3D](../mundo/estado_zona_3d.gd) ya contempla calor, frío, veneno, humedad, oscuridad, tormenta, vendaval y resonancia. Una tormenta puede escoger una casilla mojada próxima y el vendaval cambia de dirección. Esto permite un experimento barato para después de R3. Situar una nube material a caballo entre una zona de viento y otra protegida. Cambiar una sola condición cada vez.

| Intervención | Qué registrar | Señal de incoherencia |
|---|---|---|
| Girar la cámara sin avanzar la simulación | Celda y velocidad del viento, cobertura y dirección indicada por las hojas | Cambia la decisión de la IA por la vista elegida |
| Interrumpir el vendaval durante el transporte | Posición del centro de masa y celdas que siguen bloqueando visión | Queda cobertura en el origen tras marcharse la nube |
| Mojar una única celda elegible antes de la tormenta | Celda seleccionada, aviso ambiental y estado eléctrico | La presentación anuncia otra celda o el aviso causa una segunda descarga |
| Restaurar a mitad del intervalo de cambio | Dirección y tiempo hasta el próximo cambio | El ciclo se reinicia al cargar |

El beneficio sería poder demostrar una reacción avanzada mediante una condición ambiental antes de entregar el sello correspondiente. Introducirla en un secreto de retorno, con un refugio visible y una manera de repetir el ensayo.

## 7. Qué transferir y qué aplazar

La [entrevista de Nintendo sobre reutilizar Hyrule](https://www.nintendo.com/en-gb/News/2023/May/Ask-the-Developer-Vol-9-The-Legend-of-Zelda-Tears-of-the-Kingdom-Chapter-1-2383804.html) ofrece una pauta de producción. Una zona conocida permite reconocer mejor qué ha cambiado. Usar campamento y estanque antes de crear otro mapa. El [kit actual](../magia/lanzador_3d.gd) empieza con fuego, flecha y barrera en [Bosque 02](../nucleo/niveles.gd). El [concepto de Terra Fina](CONCEPTO_RECORRIDO_TERRAFINA_2026-12-10.md) propone enseñar barrera después. Mantener el piloto inicial resoluble con fuego y flecha. Ensayar agua y tierra al obtenerlas y dejar frío, viento y rayo manual fuera de la ruta obligatoria de la demo.

Aplazar ensamblaje libre, simulación térmica continua de todo el mapa, deformación arbitraria del terreno y ecosistema autónomo. Ninguno resuelve las diferencias ya medidas entre lo que se ve, lo que acepta cada objeto y lo que cambia la partida.
