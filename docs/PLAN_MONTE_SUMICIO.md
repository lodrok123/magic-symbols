# Plan de nivel · Monte Sumicio

> Puesto al día el 27/12/2026 contra el código y DECISIONES_VIGENTES.

## Qué está montado

| Montado | Trabajo pendiente |
| --- | --- |
| Subida desde el Bosque 02, portón, guardia y escolta hasta la Torre Verde | Acabado visual de la subida y lectura de la Torre desde el sendero. |
| Audiencia y admisión de Mid, en el despacho de la Maestre | — |
| Torre Verde por dentro, en cinco plantas: aula, sala de estudio, biblioteca, celdas (con la cama de Mid) y despacho | Permisos de alumna (biblioteca, mapas) según las asignaturas. |
| Pallozas, con la del gremio del gorro verde, y tienda del este con síntesis | Ampliar los servicios con prácticas de obrador. |
| Cofre del uniforme y, detrás, el cofre legendario de Marimanta con el **sello de agua** | Efectos del atuendo puesto (reconocimiento en campamentos y patrullas). |
| Primer encargo de campo, opcional, con el tintero como premio | Las cuatro asignaturas y sus evaluaciones (hoy solo se citan en los diálogos). |
| Camino a Gondemunde, al este de la cancela, con el agua en el libro | — |

## Recorrido

1. **Subir desde el Bosque 02.** Se llega tras el portón de la muralla (lo abren Tipi y Collo al ver el grimorio de Leonardo). El guardia abre la cancela y escolta a Mid.
2. **Entregar el Grimorio del Guardabosques** a Marimanta, en el despacho. La interpretación de Mid se expresa con pausas, mirada y animación breve, en línea con su mutismo selectivo.
3. **Ingresar en la Torre Verde.** Marimanta acepta a Mid como alumna. Mid recoge el uniforme y después abre el cofre legendario, que da el agua. Sin ella no aparece el camino de Gondemunde.
4. **Encargo de campo (opcional).** «Trabajo de campo» (`nucleo/encargo_marimanta.gd`, flags `montesumicio.encargo.*`): cartografiar el 45 % del Bosque 02 (`BosqueProto02`) y anotar con **E** un helecho y un nido en dos claros. Al volver, Marimanta revisa el grimorio y da el tintero (+20 de tinta máxima). Prueba: `herramientas/prueba_encargo_marimanta.gd`.
5. **Salir.** Hacia Gondemunde por la salida al este de la cancela, o de vuelta al Bosque 02 bajando el camino (salida `a_fraga`).

## Evaluaciones del Nivel I (diseño, sin montar)

| Asignatura | Actividad que hay que diseñar | Aprobación |
| --- | --- | --- |
| Historia I | Acreditar formación religiosa en un Templo autorizado. Visitar dos sociedades chamánicas activas y contrastar una tradición del Titán de la Naturaleza con una fuente histórica. | Apuntes del grimorio y prueba de respuesta cerrada en la Torre. |
| Botánica y Herboristería I | Identificar árboles, arbustos, hongos y plantas, registrar el herbario y practicar la recolección responsable en un obrador local. | Herbario de especies locales, identificación práctica y trabajo en el obrador. |
| Orientación y Cuaderno de Campo | Acreditar dibujo y cartografía, completar una expedición supervisada y recorrer los senderos de la Fraga. Registrar relieve, rastros, hora, clima y lugar. | Expedición y cuaderno con mapa del área y bestiario. El progreso puede contar por tramos descubiertos y especies registradas. |
| Competencia Rúnica I | Acreditar Ética del Druida y resolver dilemas de campo mediante runas elementales. Diseñar pruebas que aprovechen los reactivos y el repertorio que Mid trae de Terra Fina. | Resolver los casos y explicar el uso elegido. |

## Torre Verde, pallozas y camino de piedra

[Lámina de concepto](capturas/monte_sumicio/concepto_torre_pallozas_camino.png). Arriba se ven el exterior y el corte de la Torre. Abajo, una palloza familiar y el camino de piedra. La distribución jugable usa desniveles menores que los del corte de la palloza.

### Editar el exterior en Godot

Abrir `mundo/datos_nivel/Nivel_MonteSumicio.tscn`. El juego toma el terreno y las posiciones de esta escena.

- **Suelo.** Seleccionar el `GridMap` y pintar con **HIERBA**, **TIERRA**, **PIEDRA** o **EMPEDRADO**. Para sustituir un material, elegir la misma planta de la casilla. Cada planta del GridMap es medio escalón de altura.
- **Piezas.** Mover el nodo completo de la palloza, el portón o la torre para que viajen juntos sus elementos. Ajustar la coordenada Y a la superficie de la terraza de destino. Las casas se enlazan a sus interiores por nombre. La palloza del gremio se monta por código (`escenas/monte_sumicio_maqueta.gd`).
- **Marcadores.** `InicioFraga` fija la aparición y el regreso por la Fraga. Los nodos bajo `Escolta` son los puntos del guardia en orden. Revisarlos al cambiar el trazado entre el portón y la torre.
- Guardar la escena y probar con `tools/probar_monte_sumicio.cmd`.

### Torre Verde por dentro

`escenas/interior_torre.gd` y `escenas/InteriorTorre.tscn`: cada planta es una escena editable bajo `Plantas`, con escalera por fundido. La audiencia y los cofres del uniforme y del agua están en el despacho (planta alta); el cofre mágico, en el aula.

### Interiores de las pallozas

Comparten muro circular, puerta baja y cubierta de paja desmontable, con el sistema de cámara y fundido de `InteriorPalloza`.

| Variante | Planta e interacciones |
| --- | --- |
| Familiar | Umbral despejado y Ástrago elevado medio escalón. Hogar y vara de ahumado en el centro, horno y arcas al fondo. Travariza baja junto al umbral, separada por una valla. |
| Gremio de gorro verde | Taller en lugar de cuadra, con mesa, frascos y armario. Equipo y objetos de intercambio a los lados. |
| Tienda del este | Mostrador y exposición a un lado, mesa de síntesis al otro. |

Referencias del PPTX `Monte-Sumicio`: láminas 1–20 para acceso, aldea y rangos, 21–33 para Torre y audiencia, 34–41 para estudios y atuendos, 42–47 para servicios, visitas posteriores, Benvito y la vuelta a la Fraga.
