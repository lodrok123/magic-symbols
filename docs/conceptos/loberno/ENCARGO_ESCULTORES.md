# Encargo común de los escultores del loberno

Rehacemos el modelo 3D del loberno (bestia lobo-zorro, enemigo del juego Magic Symbols, Godot) por script de Blender 5.2,
para que sea **exactamente** el de la lámina de Pablo. Tú esculpes una parte.

## Antes de escribir nada

1. Lee `docs/conceptos/loberno/PLAN_AGENTES.md` entero (qué es la bestia, contrato de medidas, reparto, reglas).
2. Mira la lámina `docs/conceptos/loberno/lamina.webp` y los recortes ampliados de `output/loberno/ref/*_x3.png`.
   Mira también `output/loberno/capturas/contrato_lado.png` (articulaciones sobre la vista de lado).
3. Lee `herramientas/blender/loberno/prueba_taller.py` (ejemplo de uso) y la cabecera y firmas de
   `herramientas/blender/loberno/taller.py`. No modifiques `taller.py`: si le falta algo, ponlo en tu archivo;
   si tiene un fallo, rodéalo en tu archivo y cuéntalo en el informe.

## Cómo se trabaja

- Windows: usa la herramienta PowerShell (Bash no funciona en esta máquina). Blender se lanza solo así:
  `powershell -ExecutionPolicy Bypass -File herramientas\blender\loberno\lanzar.ps1 herramientas\blender\loberno\<tu>.py`
- Tu único archivo de código es `herramientas/blender/loberno/<parte>.py`; guarda `output/loberno/partes/<parte>.blend`
  con `T.guardar_parte("<parte>")`. Capturas en `output/loberno/capturas/<parte>_*.png`. Nada más. Sin git.
- Borrador (`T.CALIDAD = 2`) mientras iteras; la entrega, en final (`CALIDAD = 1`).
- **Itera mirando.** Tras cada cambio: render de lado, tres cuartos por detrás, frente, tres cuartos por delante y cámara
  de juego, y míralos (herramienta Read) junto al recorte ampliado. Haz como mínimo seis rondas de mirar y corregir
  antes de entregar. El número de parecido de silueta no vale como prueba: una postura equivocada dio 0,90 en otro modelo.
- Hay otros dos escultores a la vez (partes `cabeza`, `cuerpo`, `cola`). Cuando existan sus `.blend`, ejecuta
  `herramientas\blender\loberno\montar.py` y mira cómo casa tu parte con las suyas; ajusta tu frontera, no la de ellos.

## El pelaje: lo que hace que sea este bicho y no otro

En la prueba del taller los mechones salieron como púas sueltas, cruzadas y de punta. **Eso es lo contrario de la lámina.**
En la lámina:

- Cada mechón es una **hoja ancha y plana**, de punta redondeada-aguda, con un surco central suave. Largo ≈ 2,5–4 × ancho.
- Están **acostados** sobre el cuerpo y **solapados como tejas** en filas ordenadas que siguen el flujo del pelo
  (de la cabeza hacia la cola, y hacia abajo en los costados). Solo la punta se despega un poco.
- El tamaño cambia por zonas: grandes y largos en melena, pechera, flecos y cola; medianos en cruz y paletilla;
  **casi lisos** en lomo trasero, costado, muslo y cara (ahí el pelo es corto: superficie suave con relieve leve,
  no mechones sueltos); las patas oscuras, lisas con relieve fino.
- La silueta se rompe en dientes suaves de mechón solo donde la lámina lo hace: melena, mejillas, pechera, detrás del
  codo, vientre, detrás del muslo, cola.

Para el horneado posterior, separa en dos objetos: `<Parte>_mechones_silueta` (los grandes que rompen el contorno, que
serán geometría en el juego) y `<Parte>_mechones_relieve` (los acostados, que se hornearán en la textura). El cuerpo
de debajo, cerrado y sin agujeros.

Color: por vértice, con los colores de `T.COLORES` (medidos de la lámina). Los cambios de color entre zonas son
degradados cortos que siguen los mechones, nunca una raya recta. Juzga el color en EEVEE.

## Informe final (texto, breve)

Qué has hecho, qué capturas mirar (rutas), en qué se parece menos a la lámina todavía (de más a menos grave, sin
maquillarlo), puntos de unión con las otras partes (posiciones), número de triángulos, y fallos del taller si los hay.
