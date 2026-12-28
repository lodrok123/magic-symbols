# Modelo 3D desde una lámina

Contenido: 1 Taller · 2 Contrato de medidas · 3 Reparto de un personaje · 4 Encargo de escultor · 5 Pelo, escamas y superficies · 6 Horneado · 7 Esqueleto · 8 Meterlo en el juego · 9 Ejemplos hechos

## 1. Taller

`herramientas/blender/comun/taller.py` trae esculpir por distancias, tubos, mechones, relieve de pelo, colores, materiales, cámaras y comparador. Lee su cabecera y saca las firmas con `python herramientas\blender\comun\firmas.py [texto]`, no el archivo entero. Si le falta algo, ponlo en el archivo de tu pieza; si sirve para más modelos, súbelo al taller al terminar y pasa `prueba_comun.py`.

Blender se lanza siempre con `comun\lanzar.ps1`: deja correr tres a la vez como mucho y el portátil no se queda sin memoria. Borrador (`TALLER_CALIDAD=2`) para iterar, final para entregar. Los valores de serie vienen de una bestia de 2,7 de alto: en piezas pequeñas baja `voxel`, `ao_distancia` y `grano`.

Las cadenas anteriores (`asesino/`, `loberno/`, `vibora/`, `cofre_raro/`, `tapadera/`…) tienen su propio taller y rehacen modelos aprobados: no las cambies al común.

## 2. Contrato de medidas

Va en `PLAN.md`, y todos los agentes trabajan con él:

- Ejes: Z arriba, pies en `z = 0`, mira a **-Y**, su izquierda es **+X**.
- Un arma u objeto de mano se esculpe como está en el dibujo, pero al hornear se pone como el que sustituye: origen en el puño, misma orientación y mismo largo. Mídelo en el GLB actual.
- Fórmula de píxel a unidad para cada vista recta, y tabla de articulaciones o puntos clave con X, Y, Z.
- Si sustituye a un modelo, el eje, el alto y el esqueleto son los del que hay: así no cambian el combate ni la marcha.
- Colores medidos en la lámina, con nombre. Nadie escribe un hex a mano.
- Postura de modelado neutra, con dedos, brazos y piernas separados entre sí. La postura del dibujo es cosa de la animación.

Antes de modelar algo largo (serpiente, cola, tentáculo), cuenta sus «gruesos» en cada vista: en la víbora no coincidían y se tuvo que decidir cuál mandaba.

**No se deforma.** Ninguna pieza se estira o aplasta en un solo eje para que encaje: Pablo lo ve en la textura. Se remodela, se recorta o se hunde.

## 3. Reparto de un personaje

| Paso | Quién | Entrega |
|---|---|---|
| Ficha, recortes, contrato | tú | `ficha.json`, `PLAN.md` |
| Bulto entero en gris (capa 1) | un escultor | una masa simple con las proporciones buenas; de ahí salen las fronteras |
| Partes: cabeza / torso y brazos / piernas / pelo, armas | 2-4 escultores a la vez | un `.blend` por parte |
| Montaje y correcciones | tú | hoja comparada y lista de correcciones por parte |
| Crítica | `critico-lamina` | diferencias por gravedad |
| Horneado y esqueleto | Sonnet | GLB |
| Godot | Sonnet | modelo puesto, pruebas y capturas |

Escribe las fronteras con cifras (dónde acaba la cabeza y empieza el cuerpo) y quién tapa la costura: los huecos y escalones salen siempre ahí.

## 4. Encargo de escultor

El agente `escultor-lamina` ya sabe cómo se trabaja. El encargo solo lleva lo propio:

- Tema, parte, su archivo de código y su `.blend`.
- Qué vistas mandan para su parte y con qué ruta de recorte.
- Fronteras con las otras partes.
- Dos o tres frases de **qué lo hace ser este bicho y no otro** en esa parte, sacadas de mirar el recorte.
- En las rondas de corrección: lista de más a menos grave, cada punto con lo que hay, lo que debería haber y una cifra; y **qué está bien y no se toca**. Sin esa última lista, cada ronda estropea algo ya bueno.

## 5. Pelo, escamas y superficies

Lo que salió mal a la primera y cómo se arregló:

- **Pelo en mechones:** a la primera parecen pétalos, alcachofa o púas. Mechones estrechos y afilados (largo ≥ 3,5 × ancho), tamaños mezclados, acostados siguiendo el flujo, con sombra en la raíz. Donde el pelo es corto, relieve y no mechones sueltos.
- **Escamas:** losas encajadas, no tejas superpuestas.
- **Cambios de color:** en dientes de mechón o con degradado corto; nunca una raya recta.
- **Metal:** el relieve va en la malla y en las normales, y el brillo tiene que moverse al girar. Pablo rechazó un brillo pintado fijo («textura pintada»).
- **Trapo enrollado y vendas:** pocas masas grandes con pliegues y cruces tallados. Barrer muchas tiras iguales da aros de muelle.
- **Metal viejo:** rayas finas, desconchones y mellas puestos donde los tiene el dibujo. Un ruido uniforme se lee como nube.
- **Líquidos y gel:** nacen fundidos con la pieza, sin escalón ni borde duro al empezar.
- **Ojos:** en material aparte si el juego va a encenderlos.
- **Triángulos:** libres en la escultura; en el juego manda el detalle, no se decima por norma.

## 6. Horneado

De la escultura a malla de juego con UV y texturas de color y normales. Compara escultura y malla horneada en la misma hoja: ahí se pierden la cara y las manchas pequeñas. No hornees luz con dirección si la pieza gira; solo oclusión y desgaste.

## 7. Esqueleto

- **Bípedo:** 65 huesos `mixamorig`, los mismos de la familia, para heredar los clips. Punto de partida: `riggear` de `tools/autorig_tendera.py`, o `herramientas/blender/asesino/rig.py`.
- **Cuadrúpedo:** esqueleto Wolf con cada hueso recolocado en la anatomía nueva: `herramientas/rig/rigar_jabali.py`, o `herramientas/blender/loberno/rig.py`. Copiarlo sin recolocar estira la malla.
- Los pesos automáticos de Blender dan 0 en mallas con piezas sueltas. Un GLB de Meshy hecho desde una lámina de vistas puede traer varios modelos en una sola malla: sepáralos primero.
- Clips que falten: UAL y Mixamo para oficios y gestos, Kimodo para cuerpo entero. Búscalos antes de animar a mano.
- Comprueba las posturas extremas (correr, golpear, caer) y mide dónde se estira.

## 8. Meterlo en el juego

1. Hornea a `output/`; pasa a `arte/` solo lo que vaya a quedarse. Antes de sustituir un GLB, conserva el anterior en el repo como vuelta atrás.
2. Importa con `tools\gd_claude.ps1 -Importar`. **Godot no reescribe las texturas que ya sacó de un GLB**: con modelo nuevo e imágenes viejas, sale descolocado. Reescríbelas junto a la pieza como hace `herramientas/blender/tapadera/atlas.py`.
3. Personajes: `Pj3D.MODELO_DE` en `jugador/pj_3d.gd`; `ALTO_CUERPO` y `CENTRO_Z` si orejas, cuernos o cola cambian la caja del modelo.
4. **Míralo en un nivel real, equipado con `Combate3D`.** En el visor el color es bueno y en el nivel salía rojo y oscuro: se suman el repintado de Sumicio (`SUMICIOS` en `pj_3d.gd`) y los tintes de combate. Modelo de guion: `herramientas/captura_loberno_fraga.gd` (necesita ventana).
5. Si al cambiar o borrar un modelo sale «material is null», mira `presentacion/soltar_materiales.gd`.
6. Dos capturas para la hoja: de cerca y a tamaño real de pantalla. La cámara es alta: una cara perfecta que no se lee desde arriba no está terminada.

## 9. Ejemplos hechos

| Caso | Mira |
|---|---|
| Bípedo con ropa y armas | `docs/conceptos/asesino_sumicio/PLAN_AGENTES.md` |
| Cuadrúpedo con pelo y cuatro rondas de correcciones | `docs/conceptos/loberno/` (`PLAN_AGENTES.md`, `CORRECCIONES_R1.md` a `R4`) |
| Objeto con partes móviles y cámara de tres cuartos | `docs/conceptos/cofre_raro/PLAN.md` |
