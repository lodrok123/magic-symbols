# Primer filtro de combinaciones de la demo

1 de diciembre de 2026 · Godot 4.7.2 · base Git 71e183e5 con cambios locales. Sin cambios de jugabilidad ni commit.

[Abrir revisión con dudas y buscador de recetas](FILTRO_COMBINACIONES_DEMO_2026-12-01.html).

**5.148 recetas revisadas: 0 fallos en 117.416 comprobaciones del banco nuevo, sin errores de script o motor en sus dos ejecuciones completas.** El libro admite 5.146 y rechaza fuego y agua sin glifos. El banco interno también ejecuta esas dos recetas de laboratorio, identificadas por separado: no se presentan como lanzamientos permitidos al jugador.

## Alcance del primer filtro

- Fuego, agua y tierra; seis familias de glifo del universo del libro verde: flecha, línea, rebote, buscar, pulso y suelo. Línea se desdobla en horizontal y vertical: siete variantes internas.
- Todos los multiconjuntos de cero a seis glifos, con repeticiones: C(13,6) = 1.716 por elemento; 5.148 recetas en total. Es el techo de la demo, simulando todos los desbloqueos, no la progresión completa de una partida real.
- Construcción a calidad 0,6 y 1,0; números finitos, tinta y recarga, vida acotada, una copia, copia idéntica y rederivación estable. Comparación de forma, tinta y recarga entre receta de libro y construcción.
- Comprobación adicional del orden inverso de cada multiconjunto. No se enumeran todas las permutaciones: los pares que actualmente cambian la semántica del orden necesitan glifos fuera del universo de demo.
- Ejecución por Lanzador3D.lanzar_hechizo en un mundo nuevo y llano por receta: despacho de suelo, volumen, haz y proyectil; manifestaciones positivas y ningún HechizoVivo duplicado al nacer.
- Vuelo a pasos de 1/60 s hasta terminar, con un máximo de 50 s simulados. Los 1.386 proyectiles terminan por alcance y coinciden con el destino de su previsión dentro de 0,1 casilla. Este mundo no contiene enemigos, braseros ni paredes interiores.
- Las 5.148 páginas se escriben por place_element/place_sigil y se validan por _preparar_pagina: sin pérdida de glifos, orientación o repeticiones; sin cobro, recarga, apuntado o cambio de tiempo por preparar. La ejecución interna y la validación del libro son dos pasadas independientes; no se confirma cada receta mediante entrada física.

**No certifica:** el aspecto o sonido, el ciclo completo de cada una de las 5.148 recetas hasta caducar, todos los impactos sobre todos los objetos o la entrada física de cada combinación. Los temporizadores, trampas y reacciones se contrastan con los escenarios adicionales; sus resultados no se extrapolan a toda la matriz.

## Kits medidos

| Kit | Sellos iniciales | Glifos iniciales | Huecos |
|---|---|---|---:|
| demo | fuego, agua, tierra | flecha, linea, pulso, suelo | 6 |
| demo_inicio | fuego | flecha | 2 |
| proto_bosques | fuego, agua | flecha, linea, rebote, buscar | 6 |

Barrera, altura y levitación están excluidas de los kits de demo. También quedan fuera crecer (id pulso), repetición, retorno, perforar, carga, permanencia, posición, fusiones de dos sellos y anidación. No confundir el pulso resonante (id raido) con crecer (id pulso).

## Resultados adicionales y dudas técnicas

| Prueba | Fallos de aserción | Errores de script | Líneas ERROR del motor |
|---|---:|---:|---:|
| prueba_muro_geometria | 0 | 0 | 0 |
| prueba_glifo_suelo | 0 | 0 | 11 |
| prueba_paleta_linea | 0 | 0 | 7 |
| prueba_pulso | 0 | 0 | 0 |
| prueba_triangulo_demo | 0 | 0 | 7 |
| prueba_glifos_nuevos | 0 | 0 | 0 |
| prueba_libro_demo | 0 | 0 | 7 |
| prueba_demo_sin_glifos | 0 | 0 | 7 |
| prueba_reglas_glifos · diagnóstico a 30 FPS | 18 | 0 | 0 |
| prueba_reglas_glifos · invocación indicada | 0 | 0 | 0 |

La primera ejecución de prueba_reglas_glifos recibió --fixed-fps 30 y dio 18 fallos de tiempo en recetas con barrera/retorno/crecer, fuera del universo actual. Se repitió con la invocación indicada por ese script, sin forzar FPS (reglas_sin_fps.log). No se interpreta el resultado a FPS forzados como una regresión confirmada; se conservan ambos registros. Los cuatro errores de material nulo de la prueba de suelo proceden del renderizador dummy; los demás errores de los escenarios son de limpieza al salir. No se han corregido ni se afirma que sean inocuos durante una partida con ventana.

## Dudas para Pablo

Las siguientes son decisiones o verificaciones pendientes, no errores demostrados por las aserciones. No se han modificado reglas para hacerlas pasar.

### D01 · Qué repertorio llegará realmente a la demo (Alta)

El kit demo da fuego/agua/tierra y flecha/línea/pulso/suelo. Proto_bosques da fuego/agua y flecha/línea/rebote/buscar. Demo_inicio da fuego y flecha. El universo del libro reúne seis familias, pero ningún kit las entrega todas de inicio.

**Cómo comprobar:** Abre una partida nueva en los niveles que formarán la demo. Apunta qué sellos y glifos tienes al entrar y cuáles consigues. Comprueba especialmente cómo se obtienen tierra, pulso y suelo en los prototipos.

**Duda:** ¿Cuál de esos recorridos y recompensas debe llevar la demo? El filtro usa el universo completo como techo, sin afirmar que todas sus recetas se puedan conseguir hoy en una partida.


- [ ] Revisado. Decisión y evidencia: ____________________

### D02 · Fuego y agua con solo el sello (Media)

Las páginas reales rechazan únicamente estos dos casos por falta de glifo. El laboratorio puede construir y ejecutar ambos internamente.

**Cómo comprobar:** Vacía todos los huecos; conserva fuego y después agua. Solicita lanzar desde el libro y con una tecla rápida. Debe aparecer el aviso y no gastar tinta ni disparar.

**Duda:** ¿Mantienes ese rechazo o quieres que tengan una acción básica sin glifos?

- FD-0001: fuego + solo sello · tinta 8 · recarga 0 s · rama volumen_quieto
- FD-0002: agua + solo sello · tinta 8 · recarga 0 s · rama volumen_quieto
- FD-0003: tierra + solo sello · tinta 8 · recarga 0 s · rama volumen_quieto

- [ ] Revisado. Decisión y evidencia: ____________________

### D03 · Buscar sin un proyectil que pueda girar (Alta)

Se aceptan Buscar solo, Línea horizontal + Buscar y Suelo + Buscar. El campo busca se activa; la orientación hacia un objetivo se ejecuta en el vuelo de proyectiles o en órbitas, ausentes en estas recetas.

**Cómo comprobar:** Compara fuego + línea horizontal con y sin Buscar, con un enemigo y un brasero apagado a un lado. Repite con Buscar solo y con suelo. Observa si cambia algo y si el juego explica que no tiene utilidad en esa forma.

**Duda:** ¿Estas combinaciones deben rechazarse, avisar de que Buscar no actúa o adquirir un efecto propio? Por ahora no las doy por errores de implementación.

- FD-4900: fuego + Buscar · tinta 8 · recarga 1.5 s · rama volumen_quieto
- FD-3601: fuego + Línea horizontal + Buscar · tinta 18 · recarga 2 s · rama haz
- FD-5054: agua + Buscar + Suelo · tinta 21 · recarga 2 s · rama suelo

- [ ] Revisado. Decisión y evidencia: ____________________

### D04 · Pulso combinado con Suelo (Alta)

Fuego + Pulso + Suelo guarda resuena=4, pero se despacha por GlifoSuelo, sin HechizoVivo y sin pulso inmediato. En el código de la explosión de la trampa no hay llamada explícita a Pulso3D. Falta confirmar el efecto deseado al pisarla.

**Cómo comprobar:** Planta fuego + suelo junto a una veta/cristal y repite añadiendo Pulso. Haz que un enemigo active la trampa. Comprueba si sale una onda por las vetas, cuándo y cuántas veces. Repite con agua y con una capa de tierra.

**Duda:** ¿El pulso debe salir al plantar, al pisar/explotar o al caducar? Si no debe actuar, ¿conviene avisar antes de cobrarlo?

- FD-5116: fuego + Pulso + Suelo · tinta 25 · recarga 2 s · rama suelo
- FD-5117: agua + Pulso + Suelo · tinta 25 · recarga 2 s · rama suelo
- FD-5118: tierra + Pulso + Suelo · tinta 25 · recarga 2 s · rama suelo

- [ ] Revisado. Decisión y evidencia: ____________________

### D05 · Repetir Suelo cobra más sin crear una segunda capa (Media)

Fuego + Suelo y fuego + Suelo + Suelo producen una manifestación y daño nominal 13,2. La tinta pasa de 11 a 21 y la recarga de 2 a 2,5 s. Suelo es un campo booleano; dos glifos no indican dos trampas.

**Cómo comprobar:** Compara ambas recetas sobre el mismo suelo y observa número de marcas, radio, duración y daño. Hazlo también con agua y tierra. Las trampas esperan 20 s según GlifoSuelo; la vida nominal de la receta no es esa espera.

**Duda:** ¿Debe acumularse algún beneficio al repetir Suelo, impedir la repetición o mantener este coste?

- FD-5131: fuego + Suelo · tinta 11 · recarga 2 s · rama suelo
- FD-5134: fuego + Suelo + Suelo · tinta 21 · recarga 2.5 s · rama suelo

- [ ] Revisado. Decisión y evidencia: ____________________

### D06 · Rebote en muros y formas quietas (Alta)

Línea vertical + Rebote se acepta en los tres elementos. Agua y tierra tienen solidez 1,5; fuego tiene solidez 0. La reflexión defensiva se consulta en las solideces. El mismo glifo puede tener utilidad distinta según el elemento.

**Cómo comprobar:** Coloca cada muro entre una flecha enemiga y la jugadora. Comprueba si el agua y la tierra devuelven el proyectil una sola vez; compara fuego. Repite Rebote solo para valorar qué entiende el jugador.

**Duda:** ¿Qué debería prometer Rebote en un muro de fuego o en una esfera quieta sin solidez? Revisar legibilidad, utilidad y cobro.

- FD-4148: agua + Línea vertical + Rebote · tinta 20 · recarga 2 s · rama volumen_quieto
- FD-4149: tierra + Línea vertical + Rebote · tinta 20 · recarga 2 s · rama volumen_quieto
- FD-4147: fuego + Línea vertical + Rebote · tinta 20 · recarga 2 s · rama volumen_quieto
- FD-4522: fuego + Rebote · tinta 10 · recarga 1.5 s · rama volumen_quieto

- [ ] Revisado. Decisión y evidencia: ____________________

### D07 · Mezclar las dos orientaciones de Línea (Media)

Una línea horizontal genera haz/púas; una vertical genera muro. En empate de cantidades gana el muro. Invertir el orden de dibujo no cambia los datos de las recetas revisadas.

**Cómo comprobar:** Compara una línea horizontal, una vertical, una de cada y dos horizontales + una vertical. Hazlo con fuego, agua y tierra; comprueba que la previsualización y el nombre anticipen la forma que sale.

**Duda:** ¿Es intuitivo que en empate gane el muro? ¿La guía del libro permite distinguir ambas orientaciones?

- FD-2382: tierra + Línea horizontal · tinta 8 · recarga 2 s · rama haz
- FD-3768: tierra + Línea vertical · tinta 8 · recarga 2 s · rama volumen_quieto
- FD-3015: tierra + Línea horizontal + Línea vertical · tinta 18 · recarga 2 s · rama volumen_quieto
- FD-2640: tierra + Línea horizontal + Línea horizontal + Línea vertical · tinta 18 · recarga 2.5 s · rama haz

- [ ] Revisado. Decisión y evidencia: ____________________

### D08 · Repeticiones por encima de los topes (Media)

Rebote y Buscar llegan a nivel 3; Pulso llega a 12 casillas. El banco acepta recetas con cuatro, cinco y seis copias. Un campo saturado no garantiza que coste, daño o recarga también estén saturados.

**Cómo comprobar:** Compara tres y cuatro Rebotes; tres y cuatro Buscar; tres y cuatro Pulsos. Mira el valor efectivo, daño, gasto de tinta, recarga y mensaje del libro. No supongas que todos los atributos quedan iguales.

**Duda:** ¿Se debe permitir pagar por repeticiones que ya no mejoran la propiedad principal, avisar de su tope o bloquearlas?

- FD-4528: fuego + Rebote + Rebote + Rebote · tinta 24 · recarga 2.5 s · rama volumen_quieto
- FD-4531: fuego + Rebote + Rebote + Rebote + Rebote · tinta 40 · recarga 3 s · rama volumen_quieto
- FD-4909: fuego + Buscar + Buscar + Buscar + Buscar · tinta 34 · recarga 3 s · rama volumen_quieto
- FD-5079: tierra + Pulso + Pulso + Pulso + Pulso · tinta 46 · recarga 3.5 s · rama volumen_quieto

- [ ] Revisado. Decisión y evidencia: ____________________

### D09 · Ver la utilidad en situaciones reales (Alta)

Los 1.386 proyectiles del mundo llano sin objetivos terminan por alcance y coinciden con su previsión. Eso no demuestra que busquen bien al enemigo elegido o que un rebote concreto resuelva un puzle. Las pruebas adicionales cubren casos de objetivo, suelo y estados, con un repertorio más amplio.

**Cómo comprobar:** Prueba fuego + flecha + rebote contra una pared; fuego + flecha + buscar con enemigo y brasero lateral; tierra + suelo + flecha + línea desde un borde; agua + suelo con un enemigo entrando y saliendo. Compara apuntado, impacto, coste y número de activaciones.

**Duda:** ¿La receta hace lo que esperabas y puede leerse sin explicación? Comprueba también pulsación larga, cancelación, cambio de página y lanzamiento inteligente.

- FD-2005: fuego + Flecha + Rebote · tinta 22 · recarga 1.5 s · rama proyectil
- FD-2215: fuego + Flecha + Buscar · tinta 20 · recarga 1.5 s · rama proyectil
- FD-1617: tierra + Flecha + Línea horizontal + Suelo · tinta 23 · recarga 2 s · rama suelo
- FD-5132: agua + Suelo · tinta 11 · recarga 2 s · rama suelo

- [ ] Revisado. Decisión y evidencia: ____________________

### D10 · Aspecto, sonido y limpieza al salir (Media)

El banco nuevo no registra errores de motor ni de script. Algunos escenarios de escena completa sí registran fugas RID al salir; el de suelo registra cuatro errores de material nulo del renderizador dummy. El resultado funcional no certifica el acabado visual ni el audio.

**Cómo comprobar:** En el juego con renderizado, repite trampas, muros y pulsos. Espera su caducidad; sal y vuelve a entrar varias veces. Busca efectos o sonidos que continúen, errores en consola y crecimiento de memoria.

**Duda:** ¿Los problemas se reproducen con ventana o quedan limitados al cierre/renderizador headless? Dejar evidencia antes de atribuirles una causa.


- [ ] Revisado. Decisión y evidencia: ____________________

### D11 · Dos sellos en una página quedan fuera de esta demo (Media)

El libro verde en modo demo no permite segundo sello ni anidación. El filtro enumera un elemento por receta; las reacciones entre fuego, agua y tierra se comprobaron de forma sucesiva sobre enemigos.

**Cómo comprobar:** Comprueba que no aparezcan Unión o Anidar en el libro. Para revisar combinaciones elementales, aplica agua y luego fuego; tierra y luego fuego; fuego y luego tierra.

**Duda:** ¿Mantienes un solo sello por página para la demo? Las fusiones simultáneas no están incluidas en las 5.148 recetas.


- [ ] Revisado. Decisión y evidencia: ____________________

## Indicadores para orientar la revisión

Los indicadores se solapan y no cuentan defectos. Por ejemplo, suelo + flecha de tierra es una combinación intencionada y útil aunque se incluya en la categoría de prioridad de suelo.

- suelo_prioriza_otros_glifos: 2373 recetas señaladas para valorar.
- repeticiones_sobre_tope: 324 recetas señaladas para valorar.
- buscar_sin_proyectil: 1386 recetas señaladas para valorar.
- rebote_sin_viaje: 708 recetas señaladas para valorar.

## Reproducir y consultar evidencia

Los scripts nuevos son herramientas/prueba_filtro_demo.gd y herramientas/prueba_filtro_demo_paginas.gd. Ejecutar ambos con Godot de consola, --headless --fixed-fps 30 --path . --script res://herramientas/<nombre>.gd. El argumento de usuario -- --corto limita a dos huecos para verificar el banco (108 recetas), no sustituye el barrido completo.

Configurar APPDATA a una subcarpeta de output/filtro_combinaciones_demo_2026-12-01 antes de ejecutar para que user:// sea escribible. No usar la misma subcarpeta para dos motores simultáneos.

La página de revisión se ha comprobado ejecutando su JavaScript con un DOM simulado: búsqueda por varias palabras, filtro de rechazos, enlaces de recetas, detalles, notas, restauración, copia y exportación. No se ha revisado su renderizado en navegador.

[Matriz completa](../output/filtro_combinaciones_demo_2026-12-01/matriz.json) · [Validación de páginas](../output/filtro_combinaciones_demo_2026-12-01/paginas.json) · [Resumen y dudas](../output/filtro_combinaciones_demo_2026-12-01/revision.json). Los registros .log quedan en esa misma carpeta. El HTML es autónomo y no necesita red. Regenerar el informe con node tools/generar_revision_filtro_demo.cjs.
