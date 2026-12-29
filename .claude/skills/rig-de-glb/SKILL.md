---
name: rig-de-glb
description: Cómo poner esqueleto, pesos, ropa y animaciones a un modelo GLB para Magic Symbols y dejarlo andando en el juego sin que la malla se estire. Úsala SIEMPRE que haya que riggear, rigear, poner huesos o animar un GLB, FBX o modelo de Meshy, encajar ropa, capa o arma a un personaje, traer o repartir clips (Mixamo, UAL de Quaternius, Kimodo, Wolf), o arreglar un personaje que se deforma, patina, flota, dobla mal un codo o una rodilla, tiene picos o atraviesa la ropa, aunque Pablo solo diga «anímalo», «se ve raro al andar» o «el brazo se estira». Para esculpir el modelo desde un dibujo, la skill es lamina-a-resultado.
---

# Rig de un GLB

Casi todos los rigs rechazados fallaron por lo mismo: se copió un esqueleto sin recolocarlo en la anatomía nueva, o se fio de los pesos automáticos. Los de Blender dan 0 en mallas con piezas sueltas, que son casi todas las de Meshy, y el autorig de Meshy para cuadrúpedos está descartado. Aquí los huesos se miden, los pesos salen de la geometría y los clips se heredan de la familia.

La herramienta es `herramientas/rig/comun/rig.py`, siempre con el lanzador que reparte los turnos de Blender:

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File herramientas\blender\comun\lanzar.ps1 herramientas\rig\comun\rig.py -Argumentos "mirar arte/meshy/x.glb"
```

## Pasos

1. **`mirar <glb>`**. Antes de nada: ¿trae varios modelos en una malla (pasa con los de lámina de vistas)?, ¿hacia dónde mira?, ¿apoya los pies en 0?, ¿ya tiene huesos? Mira la imagen con Read.
2. **Elige familia.**

   | Es | Esqueleto | Clips |
   |---|---|---|
   | Humanoide | 65 huesos `mixamorig`, los de su raza | los de la familia, por `ClipsFamilia` |
   | Cuadrúpedo | Wolf de `emberheart.glb`, cada hueso recolocado | los 17 del Wolf |
   | Objeto con partes que se mueven | `rigido`: una pieza por hueso | a mano, cortos |

3. **`ficha <glb> <nombre>`** estima las articulaciones, y **`huesos <nombre>`** las dibuja encima. Son una estimación pensada para goblins de cabeza grande: en tres personajes reales falló entre un 1 y un 9 % del alto, y donde más, en hombro y codo, porque el ancho de hombros no se mide. Mira la hoja de frente y de lado y corrige `ficha.json` hasta que cada articulación caiga en el centro del miembro. Con falda o túnica, revisa también cadera y columna. A un elfo o a un humano hay que ponérselas a mano.
4. **`rigear <nombre>`**, y a la vez **`poses <nombre>`** y **`revisar <nombre>`**. Mira las posturas extremas: lo rojo se estira. Arregla la causa y no el síntoma, y repite: cada vuelta es medio minuto. **Todo lo que cuelga o es rígido (falda, bolso, trenza, coroza, capa) necesita su regla en la ficha**, porque la herramienta no lo detecta y se va con el brazo o la pierna de al lado. En Doña Comba, dos reglas (falda entera y bolso, a la cadera) bajaron «brazos arriba» de 371 aristas estiradas a 136, y la aprobada tiene 151.

   `revisar` sin ningún FALLO no quiere decir que se deforme bien: eso solo se ve en `poses.png`. Para saber si el número es bueno, pasa `poses` a un personaje aprobado parecido y compara.
5. **Clips y ropa:** `references/clips-y-ropa.md`.
6. **Al juego:** apartado 8 de `.claude/skills/lamina-a-resultado/references/modelo.md` (importar, `Pj3D.MODELO_DE`, verlo en un nivel real) y las comprobaciones de abajo.

Los guiones de personajes ya aprobados (`tools/autorig_*.py`, `herramientas/rig/rigar_*.py`, `herramientas/blender/*/rig.py`) no se cambian. Si la herramienta común no llega, copia el más parecido. No regeneres un aprobado sin comparar antes: el 28/12, `tools/autorig_anciano_sumicio.py` ya no daba el `anciano_sumicio.glb` que está en el juego, sino uno peor.

Lo que la herramienta no hace: medir la mano (los dedos se copian de `goblin_base`), colas en bípedos, alas, ni armas pegadas a la malla. Lo que sale está probado en Blender, no en el juego.

## Leer el defecto

| Se ve | Suele ser |
|---|---|
| Pico que sale del talón o de la bocamanga | Un poco de peso de la cadera (basta un 2 %) |
| La malla se estira entera | Esqueleto copiado sin recolocar |
| El brazo sube y la manga se queda | La manga heredó el peso de la capa |
| Brazos siempre estirados | La muñeca se movió al regenerar: compara con el rig anterior |
| Rodillas siempre dobladas | La postura de reposo del origen se cuela en la traducción de clips |
| El pie patina | La zancada del clip no va a la velocidad del juego |
| Un vértice sale volando | Sin peso, o colgado de un hueso lejano |
| Cuello o cintura en escalón | Frontera de pesos dura: falta mezcla |

## Comprobar en Godot

Con la skill `probar-godot`. Las que valen aquí:

- `prueba_rigging_postura`: rodillas, columna, pies en el suelo y si patina.
- `prueba_rigs_autorig`: pies, mangas, muñeca y lados. Añade tu personaje a su tabla.
- `medidas_pesos_rig` (`-Extra "<id>"`): auditoría de pesos.
- `captura_clips_pj` (`-Ventana -Extra "<id> idle,walk,run"`): hoja de cada clip tal como lo pinta el juego.

`prueba_esqueleto` no es de esto: comprueba el esqueleto de los niveles.

Una hoja de fotos no enseña el ritmo. El andar lo da por bueno Pablo en el juego: hasta entonces, «sin jugar».

## Reglas

- **Nada se estira en un solo eje**, ni el cuerpo ni la ropa: se ve en la textura.
- **Cada raza tiene sus proporciones.** Los goblins se quedan como están, y sus seis dedos son rasgo de raza.
- Conserva el alto y el eje del modelo que sustituyes: así no cambian el combate ni la marcha.
- No decimes por norma: manda el detalle.
- Guarda el GLB anterior como vuelta atrás antes de cambiarlo.
